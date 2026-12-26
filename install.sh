#!/bin/bash

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
CFG="$HOME/.config/sholat"
DATA_DIR="$HOME/.local/share/sholat"

mkdir -p "$BIN" "$CFG" "$DATA_DIR"

for file in sholat-setup sholat-next sholat-sync sholat-reset-cache sholat-common rover-mouse; do
    cp "$SCRIPT_DIR/$file" "$BIN/$file"
done
cp "$SCRIPT_DIR/data/locations.tsv.gz" "$DATA_DIR/locations.tsv.gz"

chmod +x "$BIN/sholat-setup" "$BIN/sholat-next" "$BIN/sholat-sync" "$BIN/sholat-reset-cache" "$BIN/rover-mouse"

echo "✔ sholat-linux terinstall"
echo
echo "Langkah selanjutnya:"
echo "1. Jalankan: sholat-setup"
echo "2. Tambahkan 'sholat-next' ke panel"
echo "3. Opsional: jadwalkan 'sholat-sync --quiet' dengan cron/systemd timer"
