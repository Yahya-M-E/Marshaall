<div align="center">

<img src="./frontend/imagenes/logotipo.png" alt="Logotipo de Marshaall SIEM" width="160" />

# 🛡️ Marshaall SIEM

**Plataforma SIEM y NIDS Autoalojada para Detección de Amenazas y Gestión de Incidentes en Tiempo Real**

[![CI](https://github.com/Yahya-M-E/Marshaall/actions/workflows/ci.yml/badge.svg)](https://github.com/Yahya-M-E/Marshaall/actions/workflows/ci.yml)
[![Python 3.12](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white)](https://www.python.org/)
[![Flask 3.0](https://img.shields.io/badge/Flask-3.0-000000?style=flat-square&logo=flask&logoColor=white)](https://flask.palletsprojects.com/)
[![Suricata 7.x](https://img.shields.io/badge/Suricata-7.x_IDS/IPS-E55B2D?style=flat-square)](https://suricata.io/)
[![MariaDB 11](https://img.shields.io/badge/MariaDB-11-003545?style=flat-square&logo=mariadb&logoColor=white)](https://mariadb.org/)
[![Docker Compose](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white)](https://docs.docker.com/compose/)
[![Nginx HTTPS](https://img.shields.io/badge/Nginx-TLS_1.2%2F1.3-009639?style=flat-square&logo=nginx&logoColor=white)](https://nginx.org/)
[![Licencia: MIT](https://img.shields.io/badge/Licencia-MIT-15803D?style=flat-square)](./LICENSE)

*[🇬🇧 Read in English](./README.md) · 🇪🇸 Español*

</div>

---

## Descripción General

**Marshaall** es una plataforma **SIEM (Security Information and Event Management)** y **NIDS** ligera y autoalojada, diseñada para dotar a pequeñas y medianas empresas de visibilidad de amenazas de red en tiempo real, triaje estructurado de alertas, gestión de incidentes y reportes automatizados sin costes de licenciamiento enterprise.

Integra **Suricata 7.x** en modo nativo (**42 reglas de detección personalizadas** distribuidas en **9 categorías de ataque**) con un pipeline de ingesta en Python, una **API REST en Flask con 33 endpoints**, persistencia relacional en **MariaDB 11**, un dashboard SOC en Vanilla JS y un proxy inverso **Nginx con HTTPS (TLS 1.2/1.3)**.

---

## Capacidades Principales

| Módulo | Funcionalidad |
| :--- | :--- |
| **Detección IDS en Tiempo Real** | **Suricata 7.x** nativo analizando tráfico espejado (Port Mirroring / TAP) con **42 reglas propias** (`SID 1000001–1000093`) mapeadas a **MITRE ATT&CK**. |
| **Pipeline de Ingesta Resiliente** | Servicio Python (`ingest/app.py`) que lee `eve.json` con persistencia atómica de offset, inserción por lotes en MariaDB, reconexión automática y disparo de alertas en tiempo real. |
| **Triaje y Gestión de Incidentes** | Flujo completo de SOC: estados de alerta (`nueva` → `investigacion` → `cerrada`), asignación a analistas, comentarios, correlación N:M de alertas en incidentes, etiquetas y severidades (`1–5`). |
| **Correlación y Analítica SOC** | Motor de sugerencias de correlación (`/api/correlation/suggestions`) y métricas en vivo: eventos/minuto, top IPs, distribución por severidad, tipos de ataque, puertos atacados y resumen de threat intel. |
| **Alertas SMTP y Reportes** | Notificaciones por correo con ventana de deduplicación (`ALERT_DEDUP_WINDOW`) y rate limiting (`ALERT_MAX_EMAIL_PER_MIN`), más reportes diarios programados con **APScheduler** y **WeasyPrint** (`PDF`, `XML+XSL`, `HTML`, `CSV`). |
| **Seguridad y Control de Acceso** | Autenticación JWT (`PyJWT`), RBAC (`admin`, `analista`, `viewer`), secreto compartido interno (`X-Internal-Secret`) y **Nginx TLS 1.2/1.3** con HSTS, `X-Frame-Options: DENY` y `X-Content-Type-Options: nosniff`. |

---

## Arquitectura del Sistema

```mermaid
graph TB
    subgraph HOST["HOST — Ubuntu Server / WSL2"]
        direction TB
        SURICATA["Suricata 7.x<br/>Sensor Nativo<br/>42 Reglas Propias (--pcap)"]
        EVE[("eve.json<br/>/var/log/suricata/")]
        SURICATA -->|"escribe eventos JSON"| EVE

        subgraph DOCKER["Docker Compose — 5 Contenedores (backend_net)"]
            direction LR
            INGEST["Ingest<br/>Python 3.12<br/>Tail eve.json + Offset"]
            MARIADB[("MariaDB 11<br/>Puerto 3306<br/>utf8mb4 · 7 tablas")]
            BACKEND["Backend API<br/>Flask 3.0 + Gunicorn<br/>33 Endpoints REST<br/>Reportes PDF / XML / CSV"]
            NGINX["Nginx Alpine<br/>HTTPS :443 (TLS 1.2/1.3)<br/>Dashboard + /api/*"]
            MAILPIT["Mailpit<br/>SMTP :1025<br/>UI Web HTTPS :8025"]
        end
    end

    subgraph EXTERNAL["Red Local — LAN"]
        SWITCH["Switch de Red<br/>Port Mirroring / TAP"]
        BROWSER["Analista SOC<br/>Navegador Web"]
    end

    SWITCH -->|"tráfico espejado"| SURICATA
    EVE -->|"bind mount solo lectura"| INGEST
    INGEST -->|"INSERT por lotes (PyMySQL)"| MARIADB
    INGEST -->|"POST /api/notify-alert<br/>X-Internal-Secret"| BACKEND
    BACKEND -->|"SELECT / INSERT"| MARIADB
    BACKEND -->|"SMTP :1025<br/>Alertas + Reportes"| MAILPIT
    NGINX -->|"proxy_pass :8000"| BACKEND
    BROWSER -->|"HTTPS :443"| NGINX
```

---

## Cobertura de Detección y Mapeo MITRE ATT&CK

Firmas personalizadas definidas en [`suricata/local.rules`](./suricata/local.rules) (**42 reglas activas** con umbrales por IP origen para evitar tormentas de alertas):

| # | Categoría de Ataque | Rango SID | Reglas | Firmas Detectadas | MITRE ATT&CK |
| :-: | :--- | :---: | :-: | :--- | :--- |
| 1 | **Escaneo de Puertos** | `1000001–1000005` | 5 | SYN, NULL, XMAS, FIN scan, ICMP Ping Sweep | `TA0043` · `T1046` |
| 2 | **Denegación de Servicio (DoS)** | `1000020–1000022` | 3 | ICMP Flood, TCP SYN Flood, UDP Flood | `TA0040` · `T1498` |
| 3 | **Fuerza Bruta** | `1000030–1000033` | 4 | SSH (`:22`), FTP (`:21`), RDP (`:3389`), HTTP `POST /login` | `TA0006` · `T1110` |
| 4 | **Scanners Web y Pentesting** | `1000040–1000047` | 8 | Nikto, sqlmap, DirBuster, gobuster, wfuzz, Nmap NSE, Metasploit, Cobalt Strike / Burp / ZAP | `TA0043` · `T1595.002` |
| 5 | **SQL Injection (SQLi)** | `1000050–1000054` | 5 | `UNION SELECT`, booleano `OR 1=1`, evasión por comentarios, `DROP/ALTER/DELETE`, blind `SLEEP/BENCHMARK` | `TA0001` · `T1190` |
| 6 | **Cross-Site Scripting (XSS)** | `1000060–1000063` | 4 | `<script>`, `%3Cscript` codificado, manejadores DOM (`onerror`/`onload`), `javascript:` | `TA0001` · `T1059.007` |
| 7 | **LFI / Directory Traversal** | `1000070–1000074` | 5 | `/etc/passwd`, `../`, `/etc/shadow`, `/proc/self/environ`, Windows `..\` | `TA0001` · `T1083` |
| 8 | **RCE y Webshells** | `1000080–1000083` | 4 | Shellshock (`CVE-2014-6271`), inyección de comandos en URI, PHP RFI, webshells (`c99`, `r57`, `wso`, `weevely`) | `TA0002` · `T1059` / `T1505.003` |
| 9 | **Servicios Sensibles y C2** | `1000090–1000093` | 4 | SMB externo (`:445`), MySQL externo (`:3306`), puertos reverse shell (`4444/5555/31337`), Telnet (`:23`) | `TA0008` · `T1021` / `T1571` |

---

## Inicio Rápido

### 1. Clonar y Configurar Variables de Entorno

```bash
git clone https://github.com/Yahya-M-E/Marshaall.git
cd Marshaall

cp .env.example .env
# Edita .env y sustituye las contraseñas y secretos de ejemplo
```

### 2. Generar Certificados TLS Locales

Las claves privadas están excluidas del control de versiones por seguridad. Genera certificados autofirmados localmente:

```bash
chmod +x scripts/generate_ssl.sh
./scripts/generate_ssl.sh
```

### 3. Levantar la Plataforma

```bash
docker compose up -d --build
./scripts/verificar_sistema.sh
```

Accesos locales:
- **Dashboard SOC Marshaall:** `https://localhost`
- **Interfaz Web Mailpit (testing de emails):** `https://localhost:8025`

### 4. Pruebas Automatizadas

```bash
# Tests unitarios del módulo de notificaciones (sin BD ni SMTP real)
pytest backend/tests/test_emailer.py -v

# Tests de integración de la API REST
pytest backend/tests/test_api.py -v
```

---

## Documentación

Consulta el índice completo en **[`docs/README.md`](./docs/README.md)**:

- [Arquitectura de Red (`docs/ARQUITECTURA_RED.md`)](./docs/ARQUITECTURA_RED.md)
- [Quickstart de Alertas (`docs/QUICKSTART_ALERTAS.md`)](./docs/QUICKSTART_ALERTAS.md)
- [Guía de Generación de Alertas (`docs/GUIA_GENERACION_ALERTAS.md`)](./docs/GUIA_GENERACION_ALERTAS.md)
- [Resumen del Sistema de Alertas (`docs/RESUMEN_ALERTAS.md`)](./docs/RESUMEN_ALERTAS.md)
- [Guía de Testing de Emails (`docs/GUIA_TESTING_EMAILS.md`)](./docs/GUIA_TESTING_EMAILS.md)
- [Política de Seguridad y Checklist de Hardening (`SECURITY.md`)](./SECURITY.md)

---

## Autor y Licencia

Desarrollado por **Yahya Mortahil Elaaouad** — Administración de Sistemas y Ciberseguridad Defensiva.

[![Portfolio](https://img.shields.io/badge/Portfolio-yahya.es-111827?style=flat-square&logo=googlechrome&logoColor=white)](https://yahya.es/)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-yahya--mortahil--elaaouad-0A66C2?style=flat-square&logo=linkedin&logoColor=white)](https://linkedin.com/in/yahya-mortahil-elaaouad)
[![GitHub](https://img.shields.io/badge/GitHub-Yahya--M--E-181717?style=flat-square&logo=github&logoColor=white)](https://github.com/Yahya-M-E)

Distribuido bajo licencia [MIT](./LICENSE).
