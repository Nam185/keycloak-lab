# keycloak-lab

Centralized Identity and Access Management with Keycloak, mapped against TCVN 11930:2017 (security levels 2–3).
Next-Generation Networks course – midterm project, Topic 12.

## Lab components

| Service | URL | Role |
|---|---|---|
| Keycloak | https://keycloak:8443 | Identity Provider (realm `lab`) |
| PostgreSQL | internal only | Keycloak database |
| Grafana | http://localhost:3000 | Service Provider 1 (OIDC) |
| Gitea | http://localhost:3001 | Service Provider 2 (OIDC) |

All containers share the Docker network `keycloak-lab`.

## Prerequisites
- Docker and Docker Compose v2
- About 4 GB of free RAM
- A hosts entry so the browser and the containers reach Keycloak under the same name:
  - Windows (PowerShell as Administrator):
    ```powershell
    Add-Content -Path C:\Windows\System32\drivers\etc\hosts -Value "127.0.0.1 keycloak"
    ```
  - Linux / macOS:
    ```bash
    echo "127.0.0.1 keycloak" | sudo tee -a /etc/hosts
    ```

- A self-signed TLS certificate for Keycloak (run once from the repository root; files go to `certs/`, which is not committed):
  ```powershell
  docker run --rm -v "${PWD}/certs:/certs" --entrypoint sh alpine/openssl -c "openssl req -x509 -newkey rsa:2048 -nodes -days 365 -keyout /certs/keycloak.key -out /certs/keycloak.crt -subj /CN=keycloak -addext subjectAltName=DNS:keycloak,DNS:localhost,IP:127.0.0.1 -addext basicConstraints=critical,CA:TRUE -addext extendedKeyUsage=serverAuth && chmod 644 /certs/keycloak.key"
  ```
- Trust the certificate in the browser:
  - Windows (PowerShell, current user, no admin needed; accept the security prompt, then restart the browser):
    ```powershell
    Import-Certificate -FilePath .\certs\keycloak.crt -CertStoreLocation Cert:\CurrentUser\Root
    ```
  - Linux (Debian/Ubuntu):
    ```bash
    sudo cp certs/keycloak.crt /usr/local/share/ca-certificates/keycloak-lab.crt && sudo update-ca-certificates
    ```
  Grafana and Gitea trust it automatically through the mounted `certs/keycloak.crt`.

## Quick start
```bash
cp .env.example .env
docker compose up -d
```
Keycloak takes about 30–60 seconds to become ready. The realm `lab` (users, roles, OIDC clients) is imported automatically from `keycloak/import/lab-realm.json`.

### One-time Gitea setup
Run once after the first `docker compose up -d`:
```bash
docker exec -u git gitea gitea admin user create --admin --username gitea-admin --password ChangeMe_Gitea123 --email admin@lab.local --must-change-password=false
docker exec -u git gitea gitea admin auth add-oauth --name keycloak --provider openidConnect --key gitea --secret e17vP7kNhrZVBg1rEBB1Ae3EGOZriPWW --auto-discover-url https://keycloak:8443/realms/lab/.well-known/openid-configuration
```
The name `keycloak` must stay unchanged: it is part of the redirect URI registered in Keycloak (`/user/oauth2/keycloak/callback`).

## Verification
```bash
docker compose ps
curl https://localhost:9000/health/ready
curl https://keycloak:8443/realms/lab/.well-known/openid-configuration
```
On Windows PowerShell, use `curl.exe` instead of `curl`.

- `docker compose ps`: `kc-postgres` and `keycloak` are `healthy`; `grafana` and `gitea` are `running`.
- Health endpoint returns `"status": "UP"`.
- Discovery document contains `"issuer":"https://keycloak:8443/realms/lab"`.

### SSO test
1. Open a private browser window and go to http://localhost:3000, click **Sign in with Keycloak**, log in as `alice`.
2. In a new tab, open http://localhost:3001 and sign in with Keycloak.
3. Expected: Gitea logs `alice` in without asking for a password again.

## Accounts

| Account | Where | Role |
|---|---|---|
| `admin` | Keycloak admin console (master realm) | Keycloak administrator, password in `.env` |
| `admin-lab` | realm `lab` | `admin` (TOTP required) |
| `alice`, `bob` | realm `lab` | `viewer` |
| `admin` / `admin123` | Grafana local admin | break-glass account |
| `gitea-admin` | Gitea local admin | created by the setup command above |

## Updating the realm configuration
Whenever you change settings in the Keycloak admin console:
1. `git pull` first.
2. Make the change, export realm `lab` to `keycloak/import/lab-realm.json`.
3. Commit and open a pull request.

## Stop / reset
```bash
docker compose down        # stop, keep data
docker compose down -v     # stop and delete all volumes (clean reset)
```

## Repository layout
```
keycloak-lab/
├── docker-compose.yml
├── .env.example
├── keycloak/import/   # lab-realm.json, imported at startup
├── logging/           # Loki + Alloy (planned)
├── attack/            # Hydra brute-force scripts, lab use only (planned)
├── scripts/           # user provisioning, realm export/import (planned)
└── docs/              # screenshots, evidence, TCVN 11930 mapping (planned)
```

## Security note
Client secrets and passwords in this repository are lab-only values. In production they must be kept out of version control (environment files or a secrets manager), and Keycloak must run in production mode behind HTTPS.

## Keycloak login monitoring

From the repository root, start the lab with the logging overlay:

```powershell
docker compose -f docker-compose.yml -f logging/compose.logging.yml up -d
```

Grafana provisions the Loki data source and the **Keycloak login monitoring** dashboard automatically. In Explore, run `{app="keycloak"} |= "LOGIN"` after signing in to confirm ingestion.

The realm export applies on first import. An existing PostgreSQL volume keeps its current realm data, so validate new realm imports using a separate disposable lab database.
