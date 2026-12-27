#!/bin/bash
# Quick checks before every commit: wording, network, layers and private data. Prints what is wrong and exits with 1.
cd "$(dirname "$0")/.." || exit 1
bad=0
report() { if [ -n "$2" ]; then echo "$1"; echo "$2" | cut -c1-200; bad=1; fi; }
sources=(app/Shared "app/LatihanBahu" "app/LatihanBahu Watch App")

report "Kata yang tidak boleh tampil di layar:" \
  "$(grep -rnEi --include='*.swift' '"[^"]*\b(salah|benar|derajat|diagnosis|anda)\b[^"]*"' "${sources[@]}" | grep -vE ':[0-9]+: *//')"
report "Permintaan jaringan:" \
  "$(grep -rnE --include='*.swift' 'URLSession|URLRequest|NWConnection|import Network|WKWebView' "${sources[@]}")"
report "Domain mengimpor teknologi:" \
  "$(grep -rnE --include='*.swift' '^import (CoreMotion|CoreML|WatchKit|WatchConnectivity|SwiftUI|UIKit)' app/*/Domain)"
report "Data mentah atau model di git:" \
  "$(git ls-files --cached | grep -E '^data/raw/|^models/|\.mlpackage/|sets\.csv$|P[0-9]{2}_d[12]_.*\.csv$')"
exit $bad
