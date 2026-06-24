
## Files

| File | What |
|---|---|
| `x509_crt_bundle.bin` | Compact bundle (big-endian u16 count + per-cert subject/key records). 4,251 bytes for 10 roots. Sorted by subject — required for mbedTLS binary search. |
| `regenerate.sh` | Helper that re-runs IDF's `gen_crt_bundle.py` against `components/door_http/ca_cert.pem` in the firmware repo and overwrites the .bin here. |

## Firmware fetch URL

```
https://raw.githubusercontent.com/analogairwaves/root_cert_bundle/main/x509_crt_bundle.bin
```

Wired in `components/door_cert_bundle/door_cert_bundle.h:CERT_BUNDLE_URL`
of the firmware repo. Override at build time with
`idf.py build -DCERT_BUNDLE_URL=...` if needed.

## Workflow to update

1. Edit the source PEM in the firmware repo
   (`components/door_http/ca_cert.pem`) — add/remove PEM-formatted roots.
2. Regenerate the binary:
   ```bash
   cd petdoor-cert-bundle
   IDF_PATH=/path/to/esp-idf ./regenerate.sh
   ```
   The script runs `gen_crt_bundle.py` and writes
   `x509_crt_bundle.bin` here.
3. Commit + push:
   ```bash
   git add x509_crt_bundle.bin
   git commit -m "Update bundle"
   git push origin main
   ```
4. Reboot devices (or wait for the next IP-up trigger). They log:
   ```
   I door_cert_bundle: Cert bundle HTTP GET ... status=200 content_len=4251
   I door_cert_bundle: Cert bundle installed (size=4251 bytes)
   I door_cert_bundle: Cached bundle (4251 bytes) persisted to NVS
   ```

Future HTTPS handshakes (sign-in, OTA download, MQTT-over-WSS, etc.)
use the new bundle. On the next boot the NVS cache wins so the device
does not need a working GitHub connection to start with the latest
trust store.

## Trust model (devkit MVP)

This relies **only on TLS-verifying the GitHub raw host** with the
firmware's embedded bootstrap bundle. No signature on the bundle file
itself yet. A compromise of `raw.githubusercontent.com` (or a MITM
breaking GitHub's TLS chain) could push a malicious bundle.

For production: add an out-of-band Ed25519 signature next to the .bin
(separate `.sig` file in this repo, signing key kept offline), and
have the firmware reject unsigned / mis-signed bundles. Not done in
this revision.

## Recovery

If a bad bundle ends up cached on a device and HTTPS stops working:
- 3-button factory reset on the door wipes NVS, including the cert
  cache. The device falls back to the embedded bundle and re-fetches.
- Or call `door_cert_bundle_clear_cache()` from a custom MQTT command
  (not wired in this revision but the API is ready in
  `components/door_cert_bundle/door_cert_bundle.h`).
