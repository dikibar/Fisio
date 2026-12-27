"""Small 1D-CNN over 4 s of wrist motion. ml/recognise.py exports it to Core ML."""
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
