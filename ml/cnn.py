"""Small 1D-CNN over 4 s of wrist motion. Run directly to export the exercise model to Core ML."""
import time
from pathlib import Path

import numpy as np
import torch
from torch import nn


class Net(nn.Module):
    """Input (batch, 200 samples, 6 channels) -> class probabilities."""

    def __init__(self, classes, mean, std):
        super().__init__()
        self.register_buffer("mean", torch.tensor(mean, dtype=torch.float32))
        self.register_buffer("std", torch.tensor(std, dtype=torch.float32))
        self.f = nn.Sequential(
            nn.Conv1d(6, 32, 9, padding=4), nn.ReLU(), nn.MaxPool1d(4),
            nn.Conv1d(32, 64, 5, padding=2), nn.ReLU(), nn.MaxPool1d(4),
            nn.Conv1d(64, 64, 3, padding=1), nn.ReLU(), nn.AdaptiveAvgPool1d(1),
            nn.Flatten(), nn.Dropout(0.4), nn.Linear(64, classes))

    def logits(self, x):
        return self.f(((x - self.mean) / self.std).transpose(1, 2))

    def forward(self, x):
        return torch.softmax(self.logits(x), 1)


def train(X, y, classes, seed=0, epochs=25):
    torch.manual_seed(seed)
    net = Net(classes, X.mean((0, 1)), X.std((0, 1)))
    X, y = torch.tensor(X, dtype=torch.float32), torch.tensor(y)
    loss, opt = nn.CrossEntropyLoss(), torch.optim.Adam(net.parameters(), 2e-3, weight_decay=1e-4)
    for _ in range(epochs):
        for i in torch.randperm(len(X)).split(64):
            opt.zero_grad()
            loss(net.logits(X[i]), y[i]).backward()
            opt.step()
    return net.eval()


def predict(net, X):
    with torch.no_grad():
        return net(torch.tensor(X, dtype=torch.float32)).numpy()


if __name__ == "__main__":
    import coremltools as ct

    from data import EXERCISES
    from evaluate import exercise_windows
    _, y, _, X = exercise_windows()
    net = train(X, y, len(EXERCISES))
    sample = torch.tensor(X[:1], dtype=torch.float32)
    model = ct.convert(torch.jit.trace(net, sample), inputs=[ct.TensorType("motion", sample.shape)],
                       outputs=[ct.TensorType("probabilities")], minimum_deployment_target=ct.target.watchOS10)
    model.user_defined_metadata["classes"] = ",".join(EXERCISES)
    out = Path(__file__).resolve().parents[1] / "models/ShoulderExercise.mlpackage"
    out.parent.mkdir(exist_ok=True)
    model.save(str(out))
    idx = np.random.default_rng(0).choice(len(X), 200, replace=False)
    ref, t = predict(net, X[idx]), time.perf_counter()
    got = np.concatenate([model.predict({"motion": X[i:i + 1].astype(np.float32)})["probabilities"] for i in idx])
    ms = (time.perf_counter() - t) / len(idx) * 1000
    kb = sum(f.stat().st_size for f in out.rglob("*") if f.is_file()) / 1024
    print(f"{out.name}: {kb:.0f} KB, {ms:.2f} ms per window on this Mac, max difference {np.abs(ref - got).max():.4f}")
    assert np.abs(ref - got).max() < 0.02
