"""Convertit le BS-RoFormer de dé-réverbération d'anvuew (poids GPL-3.0) en Core ML.
Même découpe que Mel-Band RoFormer : STFT et iSTFT en Swift, le modèle ne fait que le réseau.
usage : python convert.py <dossier-poids> <dossier-sortie> [essai.wav]"""
import sys, json, inspect, yaml, numpy as np, torch
from pathlib import Path
from bs_roformer import BSRoformer

src, out = Path(sys.argv[1]), Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
class L(yaml.SafeLoader): pass
L.add_constructor("tag:yaml.org,2002:python/tuple", lambda l, n: tuple(l.construct_sequence(n)))
cfg = yaml.load((src / "config.yaml").read_text(), Loader=L)
ok = inspect.signature(BSRoformer.__init__).parameters
model = BSRoformer(**{**{k: v for k, v in cfg["model"].items() if k in ok}, "flash_attn": False})
state = torch.load(src / "dereverb_bs_roformer_anvuew_sdr_22.5050.ckpt", map_location="cpu", weights_only=True)
model.load_state_dict(state.get("state_dict", state)); model.eval()

CHUNK, HOP, BINS = cfg["audio"]["chunk_size"], cfg["model"]["stft_hop_length"], 1025
FRAMES = CHUNK // HOP + 1

class Core(torch.nn.Module):
    def __init__(self, m): super().__init__(); self.m = m
    def forward(self, x):                      # x : (1, T, F)
        x = self.m.band_split(x)               # (1, T, bandes, d)
        b, t, f, d = x.shape
        for time_t, freq_t in self.m.layers:
            x = x.permute(0, 2, 1, 3).reshape(f, t, d); x = time_t(x)
            x = x.reshape(1, f, t, d).permute(0, 2, 1, 3).reshape(t, f, d); x = freq_t(x)
            x = x.reshape(1, t, f, d)
        x = self.m.final_norm(x)
        return self.m.mask_estimators[0](x)    # (1, T, F) : masques complexes (re, im entrelacés)

core = Core(model).eval()
n = BINS * 2 * 2
json.dump({"freqIndices": list(range(BINS * 2)), "bandsPerFreq": [1.0] * BINS}, open(out / "bands.json", "w"))

def spectrum(audio):                           # (2, CHUNK) -> (1, T, F), ordre fréquence, canal, re/im
    s = torch.stft(audio, n_fft=2048, hop_length=HOP, win_length=2048, window=torch.hann_window(2048), return_complex=True)
    return torch.view_as_real(s).permute(2, 1, 0, 3).reshape(1, FRAMES, n).contiguous()

if len(sys.argv) > 3:
    import soundfile
    a = torch.from_numpy(soundfile.read(sys.argv[3], dtype="float32", always_2d=True)[0].T)
    if a.shape[0] == 1: a = a.repeat(2, 1)
    a = torch.nn.functional.pad(a, (0, max(0, CHUNK - a.shape[1])))[:, :CHUNK]
else:
    torch.manual_seed(0); a = torch.randn(2, CHUNK) * 0.1
x = spectrum(a)
with torch.no_grad():
    ref = core(x)
    # La découpe du réseau doit redonner exactement le modèle complet.
    s = torch.view_as_complex(x.reshape(FRAMES, BINS * 2, 2).contiguous()) * torch.view_as_complex(ref.reshape(FRAMES, BINS * 2, 2).contiguous())
    y = torch.istft(s.reshape(FRAMES, BINS, 2).permute(2, 1, 0), n_fft=2048, hop_length=HOP, win_length=2048, window=torch.hann_window(2048))
    full = model(a[None])[0]
    k = y.shape[1]
    print("RESULT écart découpe / modèle complet :", float((y - full[:, :k]).abs().max()))
    traced = torch.jit.trace(core, x, check_trace=False)
print("entrée", n, "trames", FRAMES, "trace ok", flush=True)

import coremltools as ct
ml = ct.convert(traced, inputs=[ct.TensorType(name="x", shape=x.shape, dtype=np.float32)],
                outputs=[ct.TensorType(name="mask", dtype=np.float32)], convert_to="mlprogram",
                minimum_deployment_target=ct.target.macOS14,  # Les normes restent en 32 bits, comme pour Mel-Band.
                compute_precision=ct.transform.FP16ComputePrecision(
                    op_selector=lambda op: op.op_type not in ("l2_norm", "reduce_l2_norm", "reduce_sum_square")),
                compute_units=ct.ComputeUnit.CPU_AND_GPU)
ml.license = "GPL-3.0 (anvuew)"
ml.save(str(out / "DereverbBSRoformer.mlpackage"))
m = np.asarray(ml.predict({"x": x.numpy()})["mask"])
u, v = ref.numpy().ravel(), m.ravel()
print("RESULT écart Core ML / PyTorch : SNR", round(float(10 * np.log10((u @ u) / ((u - v) @ (u - v)))), 1), "dB")
