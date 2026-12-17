# Marshaall SIEM — Documentation Hub

Complete technical documentation for deploying, operating, testing, and simulating threats on **Marshaall SIEM**.

## Architecture & Data Model

- **[Network Architecture Guide](./ARQUITECTURA_RED.md)** — Network topology, port mirroring / TAP capture, host-to-container routing, and Suricata deployment notes.
- **[System Architecture Diagram (Mermaid)](./arquitectura.mmd)** — End-to-end component flow across Suricata, Python Ingest, MariaDB, Flask API, Nginx, and Mailpit.
- **[Database ER Diagram (Mermaid)](./er_diagram.mmd)** — Relational schema covering `users`, `events`, `alert_status`, `alert_comments`, `incidents`, `incident_alerts`, and `incident_comments`.

## Detection, Alerting & Testing Guides

- **[Alerting Quickstart](./QUICKSTART_ALERTAS.md)** — Fast setup for real-time alert notifications and validation.
- **[Alert Generation Guide](./GUIA_GENERACION_ALERTAS.md)** — Generating realistic network alerts, triggering custom Suricata rules (`SID 1000001–1000093`), and verifying ingestion.
- **[Alerting Architecture Summary](./RESUMEN_ALERTAS.md)** — Deduplication windows, rate limiting, and severity routing logic.
- **[Email & Report Testing Guide](./GUIA_TESTING_EMAILS.md)** — Testing SMTP delivery, Mailpit HTTPS UI, and scheduled daily PDF/XML/CSV reports.
- **[Suricata Rules & Sensor Guide](../suricata/README.md)** — Custom ruleset structure (`suricata/local.rules`) and sensor health checks (`suricata/check_suricata.sh`).
