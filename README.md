<div align="center">

<img src="./frontend/imagenes/logotipo.png" alt="Marshaall SIEM Logo" width="160" />

# 🛡️ Marshaall SIEM

**Self-Hosted Real-Time Network Threat Detection & Incident Management Platform for SMEs**

[![CI](https://github.com/Yahya-M-E/Marshaall/actions/workflows/ci.yml/badge.svg)](https://github.com/Yahya-M-E/Marshaall/actions/workflows/ci.yml)
[![Python 3.12](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white)](https://www.python.org/)
[![Flask 3.0](https://img.shields.io/badge/Flask-3.0-000000?style=flat-square&logo=flask&logoColor=white)](https://flask.palletsprojects.com/)
[![Suricata 7.x](https://img.shields.io/badge/Suricata-7.x_IDS/IPS-E55B2D?style=flat-square)](https://suricata.io/)
[![MariaDB 11](https://img.shields.io/badge/MariaDB-11-003545?style=flat-square&logo=mariadb&logoColor=white)](https://mariadb.org/)
[![Docker Compose](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white)](https://docs.docker.com/compose/)
[![Nginx HTTPS](https://img.shields.io/badge/Nginx-TLS_1.2%2F1.3-009639?style=flat-square&logo=nginx&logoColor=white)](https://nginx.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-15803D?style=flat-square)](./LICENSE)

*🇬🇧 English · [🇪🇸 Leer en Español](./README.es.md)*

</div>

---

## Overview

**Marshaall** is a lightweight, self-hosted **SIEM (Security Information and Event Management)** and **NIDS** platform designed to provide small and mid-sized organizations with real-time network threat visibility, structured alert triage, incident case management, and automated reporting—without enterprise licensing overhead.

It combines native **Suricata 7.x** deep packet inspection (`42 custom detection rules` across `9 attack categories`) with a containerized Python ingestion pipeline, a **33-endpoint Flask REST API**, a **MariaDB 11** relational store, a zero-framework Vanilla JS SOC dashboard, and an **Nginx HTTPS** reverse proxy.

---

## Key Capabilities

| Area | What Marshaall Delivers |
| :--- | :--- |
| **Real-Time IDS Detection** | Native **Suricata 7.x** inspecting mirrored LAN/TAP traffic with **42 custom rules** (`SID 1000001–1000093`) mapped to **MITRE ATT&CK**. |
| **Resilient Log Ingestion** | Dedicated Python ingestor (`ingest/app.py`) tailing `eve.json` with atomic offset persistence, batch DB inserts, auto-reconnect, and real-time alert forwarding. |
| **Alert Triage & Case Management** | Full SOC lifecycle: alert statuses (`nueva` → `investigacion` → `cerrada`), analyst assignment, comment threads, N:M incident correlation, tags, and severity tracking (`1–5`). |
| **Automated Correlation & Analytics** | Built-in correlation engine (`/api/correlation/suggestions`) plus live KPIs: events/minute, top offending IPs, severity distribution, attack categories, targeted ports, and threat intel summary. |
| **Real-Time Alerting & Reports** | SMTP alerts with configurable deduplication windows (`ALERT_DEDUP_WINDOW`) and rate limiting (`ALERT_MAX_EMAIL_PER_MIN`), plus scheduled daily reports via **APScheduler** and **WeasyPrint** (`PDF`, `XML+XSL`, `HTML`, `CSV`). |
| **Security & Access Control** | JWT authentication (`PyJWT`), Role-Based Access Control (`admin`, `analista`, `viewer`), internal shared-secret verification (`X-Internal-Secret`), and **Nginx TLS 1.2/1.3** with HSTS, `X-Frame-Options: DENY`, and `X-Content-Type-Options: nosniff`. |

---

## System Architecture

```mermaid
graph TB
    subgraph HOST["HOST — Ubuntu Server / WSL2"]
        direction TB
        SURICATA["Suricata 7.x<br/>Native Host Sensor<br/>42 Custom Rules (--pcap)"]
        EVE[("eve.json<br/>/var/log/suricata/")]
        SURICATA -->|"writes JSON events"| EVE

        subgraph DOCKER["Docker Compose — 5 Containers (backend_net)"]
            direction LR
            INGEST["Ingest<br/>Python 3.12<br/>Tail eve.json + Offset"]
            MARIADB[("MariaDB 11<br/>Port 3306<br/>utf8mb4 · 7 tables")]
            BACKEND["Backend API<br/>Flask 3.0 + Gunicorn<br/>33 REST Endpoints<br/>PDF / XML / CSV Reports"]
            NGINX["Nginx Alpine<br/>HTTPS :443 (TLS 1.2/1.3)<br/>Static Dashboard + /api/*"]
            MAILPIT["Mailpit<br/>SMTP :1025<br/>HTTPS Web UI :8025"]
        end
    end

    subgraph EXTERNAL["Client LAN"]
        SWITCH["Network Switch<br/>Port Mirroring / TAP"]
        BROWSER["Security Analyst<br/>Web Browser"]
    end

    SWITCH -->|"mirrored traffic"| SURICATA
    EVE -->|"read-only bind mount"| INGEST
    INGEST -->|"batch INSERT (PyMySQL)"| MARIADB
    INGEST -->|"POST /api/notify-alert<br/>X-Internal-Secret"| BACKEND
    BACKEND -->|"SELECT / INSERT"| MARIADB
    BACKEND -->|"SMTP :1025<br/>Alerts + Daily Reports"| MAILPIT
    NGINX -->|"proxy_pass :8000"| BACKEND
    BROWSER -->|"HTTPS :443"| NGINX
```

<details>
<summary><strong>📊 View Database Entity-Relationship Diagram (7 Tables)</strong></summary>

```mermaid
erDiagram
    users {
        INT id PK
        VARCHAR_50 username UK
        VARCHAR_255 password_hash
        ENUM role "admin | analista | viewer"
        TINYINT active "1 = active"
        TIMESTAMP created_at
    }

    events {
        BIGINT id PK
        DATETIME_6 ts
        VARCHAR_50 event_type "alert | flow | dns"
        VARCHAR_45 src_ip
        VARCHAR_45 dest_ip
        VARCHAR_16 proto "TCP | UDP | ICMP"
        VARCHAR_255 signature
        TINYINT severity "1=High 2=Medium 3=Low"
        BIGINT flow_id
        INT src_port
        INT dest_port
        VARCHAR_100 category
        LONGTEXT raw_json
    }

    alert_status {
        BIGINT event_id PK, FK
        ENUM status "nueva | investigacion | cerrada"
        VARCHAR_50 assigned_to
        TIMESTAMP updated_at
        VARCHAR_50 updated_by
    }

    alert_comments {
        BIGINT id PK
        BIGINT event_id FK
        VARCHAR_50 author
        TEXT body
        TIMESTAMP created_at
    }

    incidents {
        BIGINT id PK
        VARCHAR_200 title
        TEXT description
        TINYINT severity "1-5"
        ENUM status "abierto | en_progreso | cerrado"
        VARCHAR_50 created_by
        VARCHAR_500 tags
        TIMESTAMP created_at
        TIMESTAMP updated_at
    }

    incident_alerts {
        BIGINT incident_id PK, FK
        BIGINT event_id PK, FK
        TIMESTAMP added_at
        VARCHAR_50 added_by
    }

    incident_comments {
        BIGINT id PK
        BIGINT incident_id FK
        VARCHAR_50 author
        TEXT body
        TIMESTAMP created_at
    }

    events ||--o| alert_status : "1:0..1 triage state"
    events ||--o{ alert_comments : "1:N comments"
    events }o--o{ incident_alerts : "N:M correlation"
    incidents }o--o{ incident_alerts : "N:M correlation"
    incidents ||--o{ incident_comments : "1:N notes"
```

</details>

---

## Detection Coverage & MITRE ATT&CK Mapping

Custom signatures in [`suricata/local.rules`](./suricata/local.rules) (`42 active rules`, tuned with per-source thresholds to prevent alert flooding):

| # | Attack Category | SID Range | Rules | Signatures Covered | MITRE ATT&CK |
| :-: | :--- | :---: | :-: | :--- | :--- |
| 1 | **Port Scanning** | `1000001–1000005` | 5 | SYN, NULL, XMAS, FIN scans, ICMP Ping Sweep | `TA0043` · `T1046` |
| 2 | **Denial of Service (DoS)** | `1000020–1000022` | 3 | ICMP Flood, TCP SYN Flood, UDP Flood | `TA0040` · `T1498` |
| 3 | **Brute Force** | `1000030–1000033` | 4 | SSH (`:22`), FTP (`:21`), RDP (`:3389`), HTTP `POST /login` | `TA0006` · `T1110` |
| 4 | **Web Scanners & Pentest Tools** | `1000040–1000047` | 8 | Nikto, sqlmap, DirBuster, gobuster, wfuzz, Nmap NSE, Metasploit, Cobalt Strike / Burp / ZAP | `TA0043` · `T1595.002` |
| 5 | **SQL Injection (SQLi)** | `1000050–1000054` | 5 | `UNION SELECT`, Boolean `OR 1=1`, Comment Evasion, `DROP/ALTER/DELETE`, Blind `SLEEP/BENCHMARK` | `TA0001` · `T1190` |
| 6 | **Cross-Site Scripting (XSS)** | `1000060–1000063` | 4 | `<script>`, URL-encoded `%3Cscript`, DOM handlers (`onerror`/`onload`), `javascript:` URI | `TA0001` · `T1059.007` |
| 7 | **LFI & Path Traversal** | `1000070–1000074` | 5 | `/etc/passwd`, `../`, `/etc/shadow`, `/proc/self/environ`, Windows `..\` | `TA0001` · `T1083` |
| 8 | **RCE & Webshells** | `1000080–1000083` | 4 | Shellshock (`CVE-2014-6271`), URI Command Injection, PHP RFI, Webshells (`c99`, `r57`, `wso`, `weevely`) | `TA0002` · `T1059` / `T1505.003` |
| 9 | **Sensitive Services & C2** | `1000090–1000093` | 4 | External SMB (`:445`), External MySQL (`:3306`), Reverse Shell Ports (`4444/5555/31337`), Telnet (`:23`) | `TA0008` · `T1021` / `T1571` |

---

## REST API Reference (33 Endpoints)

<details>
<summary><strong>🔌 Expand Complete API Endpoint Table</strong></summary>

| Module | Method & Endpoint | Description |
| :--- | :--- | :--- |
| **Health & Auth** | `GET /api/health` | Service health check (API, MariaDB, Ingest freshness) |
| | `POST /api/login` · `GET /api/me` | JWT authentication and current session metadata |
| **Events & Alerts** | `GET /api/events` | Paginated, filterable Suricata events stream |
| | `GET /api/alerts` · `GET /api/alerts/<id>` | Alert listing and full raw JSON inspection |
| | `PATCH /api/alerts/<id>/status` | Triage transition (`nueva`, `investigacion`, `cerrada`) & assignment |
| | `POST /api/alerts/<id>/comments` | Add analyst investigation notes to an alert |
| **Incidents** | `GET /api/incidents` · `POST /api/incidents` | List or open security incidents |
| | `GET /api/incidents/<id>` · `PATCH /api/incidents/<id>` | Inspect or update incident status, severity, tags |
| | `POST /api/incidents/<id>/alerts` · `DELETE .../alerts/<event_id>` | Link or unlink correlated alerts (N:M) |
| | `POST /api/incidents/<id>/comments` | Append incident investigation timeline entries |
| **Correlation & Analytics** | `GET /api/correlation/suggestions` | Automated grouping suggestions for related alerts |
| | `GET /api/stats/summary` · `/events_per_minute` | High-level SOC KPIs and event velocity time series |
| | `GET /api/stats/top_ips` · `/top_ports` | Top source/destination IPs and targeted ports |
| | `GET /api/stats/severity_distribution` · `/attack_types` · `/threat_intel` | Severity breakdown, attack categorization, and threat intel |
| **Users (RBAC)** | `GET /api/users` · `POST /api/users` · `PATCH /api/users/<id>` | Manage SOC accounts (`admin`, `analista`, `viewer`) |
| **Reports & Alerts** | `GET /api/reports/events.{pdf,xml,html,csv}` · `/style.xsl` | On-demand export in PDF (WeasyPrint), XML+XSL, HTML, and CSV |
| | `GET /api/test-email` · `POST /api/notify-alert` | SMTP verification & internal real-time alert webhook |

</details>

---

## Quick Start

### Prerequisites

- **Docker Engine** & **Docker Compose v2**
- **OpenSSL** (for local TLS certificate generation)
- **Suricata 7.x** on the Linux host (Ubuntu Server / WSL2) for live network capture

### 1. Clone & Configure Environment

```bash
git clone https://github.com/Yahya-M-E/Marshaall.git
cd Marshaall

# Create local environment file and replace placeholder secrets
cp .env.example .env
```

### 2. Generate Local TLS Certificates

Private keys are intentionally excluded from version control. Generate a local self-signed certificate for Nginx and Mailpit:

```bash
chmod +x scripts/generate_ssl.sh
./scripts/generate_ssl.sh
```

### 3. Launch the Stack

```bash
docker compose up -d --build

# Verify container health and logs
./scripts/verificar_sistema.sh
docker logs marshaall-backend -f
```

Access the interfaces:
- **Marshaall SOC Dashboard:** `https://localhost` *(HTTP `:80` redirects automatically to HTTPS `:443`)*
- **Mailpit Email Testing UI:** `https://localhost:8025`

### 4. Start Suricata & Run Attack Simulations (Optional Lab Demo)

```bash
# Start native Suricata with custom rules
sudo ./scripts/start_suricata_marshaall.sh

# Populate synthetic events or run end-to-end attack simulation
./scripts/generar_eventos_prueba.sh
./scripts/demo_completa.sh
```

> ⚠️ Use [`scripts/kali_ataques.sh`](./scripts/kali_ataques.sh) strictly in isolated lab environments you own or have explicit authorization to test.

---

## Testing

Marshaall includes unit tests (mocked SMTP), API integration tests, and load tests:

```bash
# Unit tests (no database or SMTP server required)
pytest backend/tests/test_emailer.py -v

# API integration tests (against running stack)
pytest backend/tests/test_api.py -v

# Throughput / load benchmark
python backend/tests/load_test.py
```

---

## Project Structure

```text
Marshaall/
├── backend/              # Flask 3.0 REST API (33 endpoints), SMTP emailer, WeasyPrint PDF reports, pytest suite
├── ingest/               # Python Suricata eve.json tailer, offset persistence & batch MariaDB writer
├── frontend/             # Vanilla JS SOC dashboard, login view, dark UI & branding assets
├── db/init/              # MariaDB 11 SQL schema (001_schema.sql, 002_evolution.sql)
├── nginx/                # Hardened TLS 1.2/1.3 reverse proxy config & local SSL mount directory
├── suricata/             # Suricata 7.x configuration, 42 custom rules (local.rules) & sensor checks
├── scripts/              # Deployment, SSL generation, verification, DB utilities & lab attack simulation
├── docs/                 # Network architecture, alerting guides, email testing & Mermaid diagrams
├── .github/workflows/    # GitHub Actions CI (unit tests, Python/Bash syntax, Docker Compose validation)
├── docker-compose.yml    # 5-container service orchestration
└── .env.example          # Environment variable template
```

---

## Documentation

Browse the **[Documentation Hub (`docs/README.md`)](./docs/README.md)** for deep dives:

- [Network Architecture (`docs/ARQUITECTURA_RED.md`)](./docs/ARQUITECTURA_RED.md)
- [Alerting Quickstart (`docs/QUICKSTART_ALERTAS.md`)](./docs/QUICKSTART_ALERTAS.md)
- [Alert Generation Guide (`docs/GUIA_GENERACION_ALERTAS.md`)](./docs/GUIA_GENERACION_ALERTAS.md)
- [Alerting Summary (`docs/RESUMEN_ALERTAS.md`)](./docs/RESUMEN_ALERTAS.md)
- [Email & Reporting Testing Guide (`docs/GUIA_TESTING_EMAILS.md`)](./docs/GUIA_TESTING_EMAILS.md)
- [Suricata Rules & Sensor Notes (`suricata/README.md`)](./suricata/README.md)
- [Security Policy & Hardening Checklist (`SECURITY.md`)](./SECURITY.md)

---

## Author & License

Designed and built by **Yahya Mortahil Elaaouad** — Systems Administration & Defensive Cybersecurity.

[![Portfolio](https://img.shields.io/badge/Portfolio-yahya.es-111827?style=flat-square&logo=googlechrome&logoColor=white)](https://yahya.es/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-yahya--mortahil--elaaouad-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://linkedin.com/in/yahya-mortahil-elaaouad)
[![GitHub](https://img.shields.io/badge/GitHub-Yahya--M--E-181717?style=flat-square&logo=github&logoColor=white)](https://github.com/Yahya-M-E)

Released under the [MIT License](./LICENSE).
