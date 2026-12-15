"""Convertit Mel-Band RoFormer (poids Kimberley Jensen, MIT) en Core ML.
La STFT, le regroupement par bandes mel et la iSTFT restent en Swift ; le modèle ne fait que le réseau.
usage : python convert.py <dossier-modele> <dossier-sortie>"""
import sys, json, yaml, numpy as np, torch
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from melband.mel_band_roformer import MelBandRoformer

src, out = Path(sys.argv[1]), Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
cfg = yaml.load((src / "vocals_mel_band_roformer.yaml").read_text(), Loader=yaml.FullLoader)
model = MelBandRoformer(**{**cfg["model"], "flash_attn": False})
state = torch.load(src / "vocals_mel_band_roformer.ckpt", map_location="cpu", weights_only=True)
model.load_state_dict(state.get("state_dict", state)); model.eval()

FRAMES = 801   # 352 800 échantillons, pas de 441, STFT centrée

class Core(torch.nn.Module):
    def __init__(self, m): super().__init__(); self.m = m
    def forward(self, x):                      # x : (1, T, F)
        x = self.m.band_split(x)               # (1, T, bandes, d)
        b, t, f, d = x.shape
        for time_t, freq_t in self.m.layers:
            x = x.permute(0, 2, 1, 3).reshape(f, t, d); x = time_t(x)
            x = x.reshape(1, f, t, d).permute(0, 2, 1, 3).reshape(t, f, d); x = freq_t(x)
            x = x.reshape(1, t, f, d)
        return self.m.mask_estimators[0](x)    # (1, T, F) : masques complexes (re, im entrelacés)

core = Core(model).eval()
n = sum(2 * f * 2 for f in model.num_freqs_per_band.tolist())
json.dump({"freqIndices": model.freq_indices.tolist(), "bandsPerFreq": model.num_bands_per_freq.tolist()},
          open(out / "bands.json", "w"))
torch.manual_seed(0)
x = torch.randn(1, FRAMES, n) * 100    # ordre de grandeur d'une STFT non normalisée
with torch.no_grad():
    ref = core(x)
    traced = torch.jit.trace(core, x, check_trace=False)
print("entrée", n, "trace ok", flush=True)

import coremltools as ct
ml = ct.convert(traced, inputs=[ct.TensorType(name="x", shape=x.shape, dtype=np.float32)],
                outputs=[ct.TensorType(name="mask", dtype=np.float32)], convert_to="mlprogram",
                minimum_deployment_target=ct.target.macOS14, # Les normes restent en 32 bits : en 16 bits la somme des carrés déborde et le masque tombe à zéro.
                compute_precision=ct.transform.FP16ComputePrecision(
                    op_selector=lambda op: op.op_type not in ("l2_norm", "reduce_l2_norm", "reduce_sum_square")),
                compute_units=ct.ComputeUnit.CPU_AND_GPU)
ml.license = "MIT (Kimberley Jensen)"
ml.save(str(out / "MelBandRoformer.mlpackage"))
y = ml.predict({"x": x.numpy()})["mask"]
a, b = ref.numpy().ravel(), np.asarray(y).ravel()
print("RESULT écart Core ML / PyTorch : SNR", round(10 * np.log10((a @ a) / ((a - b) @ (a - b))), 1), "dB")
