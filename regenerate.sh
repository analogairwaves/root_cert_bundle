#!/usr/bin/env bash
# Regenerate x509_crt_bundle.bin from components/door_http/ca_cert.pem.
# Run from this directory:
#   cd cert_bundle && ./regenerate.sh
#
# Needs the IDF Python venv on PATH (or pass via $PYTHON) -- the
# gen_crt_bundle.py script requires the `cryptography` package which the
# IDF venv already ships.
set -euo pipefail

PYTHON="${PYTHON:-python}"
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$HERE/.." && pwd)"
PEM="$REPO_ROOT/components/door_http/ca_cert.pem"
GEN="${IDF_PATH:?Set IDF_PATH to your esp-idf checkout}/components/mbedtls/esp_crt_bundle/gen_crt_bundle.py"

if [[ ! -f "$PEM" ]]; then
    echo "PEM source not found: $PEM" >&2
    exit 1
fi
if [[ ! -x "$GEN" && ! -f "$GEN" ]]; then
    echo "gen_crt_bundle.py not found at: $GEN" >&2
    exit 1
fi

cd "$HERE"
"$PYTHON" "$GEN" --input "$PEM" --max-certs 20
# gen_crt_bundle writes a file literally named `x509_crt_bundle` (no .bin
# extension). Rename to keep the .bin convention used by README + firmware.
mv -f x509_crt_bundle x509_crt_bundle.bin

ls -la x509_crt_bundle.bin
echo "Done. Push with:"
echo "    git add cert_bundle/x509_crt_bundle.bin"
echo "    git commit -m 'Update cert bundle (regenerated from ca_cert.pem)'"
echo "    git push origin ota_devkit"
