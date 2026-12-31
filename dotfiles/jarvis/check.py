"""Check the offline speech and UI prerequisites without starting Jarvis."""
import ctypes
import importlib
import os
from pathlib import Path
import shutil
import sys

base = Path.home() / ".local/share"
plugin = base / "noctalia/plugins/jarvis"
models = base / "noctalia-jarvis/models"
errors = []
prefix = Path.home() / "anaconda3/envs/jarvis"
if (Path(sys.prefix) != prefix or not (prefix / "conda-meta/history").is_file()
        or os.environ.get("CONDA_PREFIX") != str(prefix)):
    errors.append(f"Expected the jarvis Conda environment at {prefix}, got {sys.prefix}")

for path in [plugin / f for f in ("plugin.toml", "backend.py", "service.luau",
                                  "desktop.luau", "panel.luau", "settings.luau",
                                  "runtime_control.py", "speech.py")]:
    if not path.is_file():
        errors.append(f"Missing {path.name}")
for model in ("faster-whisper-small.en", "vosk-model-small-en-us-0.15",
              "kokoro-v1.0.onnx", "voices-v1.0.bin", "openwakeword",
              "en_GB-northern_english_male-medium.onnx",
              "en_GB-northern_english_male-medium.onnx.json"):
    if not (models / model).exists():
        errors.append(f"Missing {model}")
for module in ("vosk", "faster_whisper", "ctranslate2", "piper_tts", "kokoro_onnx",
               "onnxruntime", "secretstorage", "caldav", "av"):
    try:
        importlib.import_module(module)
    except Exception as exc:
        errors.append(f"Cannot load {module}: {exc}")
for library in (os.environ.get("PHONEMIZER_ESPEAK_LIBRARY", "libespeak-ng.so.1"),
                "libportaudio.so.2", "libsndfile.so.1", "libstdc++.so.6"):
    try:
        ctypes.CDLL(library)
    except OSError as exc:
        errors.append(f"Cannot load {library}: {exc}")
for cmd in ("pw-record", "pw-play", "noctalia", "umbriel", "ffmpeg", "busctl", "wl-copy"):
    if not shutil.which(cmd):
        errors.append(f"Missing {cmd}")
print("\n".join(errors) if errors else "Jarvis Conda environment, plugin, speech models and tools are present.")
sys.exit(bool(errors))
