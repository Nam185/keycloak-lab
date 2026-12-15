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

## Keycloak login monitoring
Start the lab with the logging overlay (Alloy + Loki):
```powershell
docker compose -f docker-compose.yml -f logging/compose.logging.yml up -d
```
Keycloak sends its event log over syslog to Alloy, which forwards it to Loki with the label `app=keycloak` (31-day retention). Grafana provisions the **Keycloak Loki** data source and the **Keycloak login monitoring** dashboard automatically. In Explore, run `{app="keycloak"} |= "LOGIN"` after signing in to confirm ingestion.

## Scripts
All scripts run in PowerShell from the repository root against `https://keycloak:8443` and need a trusted lab certificate.

**Realm security settings** (`scripts/Set-LabRealmSecurity.ps1`): applies and verifies the password policy, SSO session timeouts and brute-force detection through the Admin REST API.
```powershell
.\scripts\Set-LabRealmSecurity.ps1 -Mode Plan
.\scripts\Set-LabRealmSecurity.ps1 -Mode Apply
.\scripts\Set-LabRealmSecurity.ps1 -Mode Check
```

**Bulk user provisioning** (`scripts/New-LabUsers.ps1`): creates disabled accounts from a CSV (`Username,Role`) and assigns the realm role. `admin` requires `-AllowAdminRole`. Get a short-lived admin token from realm `master` with the `admin-cli` client:
```powershell
Copy-Item .\scripts\lab-users.example.csv .\lab-users.csv
.\scripts\New-LabUsers.ps1 -CsvPath .\lab-users.csv -WhatIf
$server = 'https://keycloak:8443'
$credential = Get-Credential -Message 'Keycloak master administrator'
$tokenResponse = Invoke-RestMethod -Uri "$server/realms/master/protocol/openid-connect/token" -Method Post -ContentType 'application/x-www-form-urlencoded' -Body @{ grant_type = 'password'; client_id = 'admin-cli'; username = $credential.UserName; password = $credential.GetNetworkCredential().Password }
$accessToken = ConvertTo-SecureString $tokenResponse.access_token -AsPlainText -Force
.\scripts\New-LabUsers.ps1 -CsvPath .\lab-users.csv -Server $server -AccessToken $accessToken
```
Set passwords and enable the accounts in Keycloak when they are ready for use.

## Updating the realm configuration
`keycloak/import/lab-realm.json` holds the whole realm and is imported only when the realm does not exist yet (an existing PostgreSQL volume keeps its data). After changing settings in the admin console, export the realm with Keycloak stopped:
```bash
docker compose stop keycloak
docker compose run --name keycloak-realm-export --no-deps keycloak export --realm lab --users same_file --file /tmp/lab-realm.json
docker cp keycloak-realm-export:/tmp/lab-realm.json keycloak/import/lab-realm.json
docker rm keycloak-realm-export
docker compose start keycloak
```
Review the JSON for credentials before committing. Test a new import with `docker compose down -v`.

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
├── logging/           # Alloy + Loki overlay, Grafana data source and dashboard
├── scripts/           # realm security settings, bulk user provisioning
└── docs/evidence/     # test records, screenshots, TCVN 11930 mapping, scenario 5.4 procedure
```

## Security note
Client secrets and passwords in this repository are lab-only values. In production they must be kept out of version control (environment files or a secrets manager), and Keycloak must run in production mode behind HTTPS.

