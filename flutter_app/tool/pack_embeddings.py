"""Rebuild the offline model with Python 3 and NumPy from pinned Model2Vec files."""
import hashlib
import json
import struct
from pathlib import Path
from urllib.request import urlopen

import numpy as np

REVISION = "389b9f64be5aa4ae7a6bc6fe95ef20ce485ae5da"
BASE = f"https://huggingface.co/minishlab/potion-base-2M/resolve/{REVISION}"
ASSETS = Path(__file__).resolve().parents[1] / "assets"


def download(name, expected):
    with urlopen(f"{BASE}/{name}", timeout=90) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError(f"Unexpected {name} checksum")
    return data


tokens = download("tokenizer.json", "e67e803f624fb4d67dea1c730d06e1067e1b14d830e2c2202569e3ef0f70bb50")
model = download("model.safetensors", "f95ffde02ad06f63ae38eb9d400038cd5ccaf8411ec3cb650c6025113f96cbb8")
vocab = json.loads(tokens)["model"]["vocab"]
words = sorted(vocab, key=vocab.get)
header_size, = struct.unpack_from("<Q", model)
header = json.loads(model[8:8 + header_size])["embeddings"]
assert header["dtype"] == "F32" and header["shape"] == [len(words), 64]
vectors = np.frombuffer(model, dtype="<f4", offset=8 + header_size).reshape(-1, 64)

# Keep a per-token scale so averaging preserves the model's relative word weights.
scales = np.abs(vectors).max(axis=1).astype("<f4") / 127
scales[scales == 0] = 1
quantized = np.rint(vectors / scales[:, None]).astype("i1")
with (ASSETS / "potion.bin").open("wb") as out:
    out.write(scales.tobytes())
    out.write(quantized.tobytes())
(ASSETS / "vocab.txt").write_text("\n".join(words), encoding="utf-8")
