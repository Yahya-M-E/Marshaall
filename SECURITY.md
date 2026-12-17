# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability in **Marshaall SIEM**, please do **not** open a public GitHub issue. Instead, report it privately via email:

- **Contact:** [hola@yahya.es](mailto:hola@yahya.es)
- **Subject:** `[SECURITY] Marshaall SIEM — <brief description>`

Please include steps to reproduce, affected component (`backend`, `ingest`, `frontend`, `nginx`, `suricata`), and potential impact. You will receive an acknowledgment within 72 hours.

---

## Deployment Hardening Checklist

Before deploying Marshaall outside a local lab environment, ensure the following controls are in place:

1. **Secrets & Credentials**
   - Generate strong random secrets for `API_SECRET` and `INTERNAL_SECRET` (`openssl rand -hex 32`).
   - Change `ADMIN_PASS`, `MYSQL_ROOT_PASSWORD`, and `MYSQL_PASSWORD` in `.env`. Never commit `.env` to version control.
2. **TLS / HTTPS Certificates**
   - Generate fresh local certificates via `./scripts/generate_ssl.sh` (never commit `.key` or `.crt` files), or provision trusted certificates via Let's Encrypt / internal PKI.
   - Verify Nginx enforces `TLSv1.2` / `TLSv1.3` with HSTS and `X-Frame-Options: DENY` (configured in `nginx/default.conf`).
3. **Network Segmentation**
   - Restrict access to the Web UI (`:443`) and Mailpit (`:8025`) to management VLANs or VPN subnets (e.g., behind `pfSense` + `OpenVPN`).
   - Keep MariaDB (`:3306`) and Flask (`:8000`) bound strictly to the internal Docker network (`backend_net`).
4. **Suricata Rule Tuning**
   - Adjust `HOME_NET` in `suricata/suricata.yaml` to match your internal CIDR ranges and tune threshold rules in `suricata/local.rules` to reduce false positives.
