def should_fallback_to_cpu_for_complex_ops(device): return False
import contextlib
def autocast_disabled(*a, **k): return contextlib.nullcontext()
