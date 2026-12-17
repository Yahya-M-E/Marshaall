#!/usr/bin/env bash
set -euo pipefail

# Generate a self-signed TLS certificate for local Marshaall deployment (Nginx + Mailpit)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSL_DIR="${SCRIPT_DIR}/../nginx/ssl"
CERT_FILE="${SSL_DIR}/marshaall.crt"
KEY_FILE="${SSL_DIR}/marshaall.key"

mkdir -p "${SSL_DIR}"

if [[ -f "${CERT_FILE}" && -f "${KEY_FILE}" && "${1:-}" != "--force" ]]; then
  echo "[OK] TLS certificate already exists in ${SSL_DIR}. Use --force to regenerate."
  exit 0
fi

openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "${KEY_FILE}" \
  -out "${CERT_FILE}" \
  -subj "/C=ES/ST=Spain/L=SOC/O=Marshaall SIEM/CN=marshaall.local" \
  -addext "subjectAltName=DNS:marshaall.local,DNS:localhost,IP:127.0.0.1"

chmod 600 "${KEY_FILE}"
chmod 644 "${CERT_FILE}"

echo "[OK] Self-signed TLS certificate generated:"
echo "     Cert: ${CERT_FILE}"
echo "     Key:  ${KEY_FILE}"
