#!/usr/bin/env bash
# アプリに同梱する丸ゴシック（Zen Maru Gothic・SIL Open Font License）を取得し、
# JIS第1水準漢字・かな・英数記号とアプリ内の文字だけに絞って assets/fonts に置く。
# 同梱することで、Web版でも漢字が□にならず、端末によらず同じ見た目になる。
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/fonts .fonts_src
for w in Medium Bold Black; do
  [ -f ".fonts_src/ZenMaruGothic-$w.ttf" ] || curl -fsSL -o ".fonts_src/ZenMaruGothic-$w.ttf" \
    "https://github.com/google/fonts/raw/main/ofl/zenmarugothic/ZenMaruGothic-$w.ttf"
done
python3 -m pip install --quiet fonttools
python3 tool/subset_fonts.py
ls -la assets/fonts
