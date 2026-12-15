# Thinh's implementation notes

These notes cover the lab's realm security settings and Keycloak log collection. The base Compose file provides Keycloak, PostgreSQL, Grafana, and Gitea. Use the logging overlay to add Alloy and Loki.

## Step 2 — Realm security

After importing realm `lab`, open PowerShell at the repository root. Use the local Keycloak administrator account when prompted. Run `Plan` to review the current and proposed settings, then `Apply` and `Check` to apply and verify them.

```powershell
.\scripts\Set-LabRealmSecurity.ps1 -Mode Plan
.\scripts\Set-LabRealmSecurity.ps1 -Mode Apply
.\scripts\Set-LabRealmSecurity.ps1 -Mode Check
```

| Control | Lab setting |
| --- | --- |
| Password policy | At least 12 characters with uppercase, lowercase, a digit, and a special character. Reject the username and reuse of the previous five passwords. Maximum password age is 90 days. |
| SSO sessions | Idle timeout of 15 minutes and maximum lifespan of eight hours. Check Grafana and Gitea local sessions separately. |
| Failed authentication | Threshold of five failures. Temporary wait increases in 60-second steps up to 300 seconds. Attempts less than one second apart trigger a minimum wait of 60 seconds. |

The script updates these fields through the Admin REST API and reads the realm back to verify them. Review the plan before applying changes to a shared realm. Capture the password policy, failed-authentication, and session settings. Use designated test accounts and record observed results. [Keycloak Admin REST API](https://www.keycloak.org/docs-api/26.4.7/rest-api/)

## Step 3 — Collect Keycloak events

Keycloak sends logs to Alloy over TCP syslog. Alloy forwards them to Loki with the `app=keycloak` label. The collection services stay on the internal Compose network. Loki uses a persistent volume with a configured retention period of 31 days.

```powershell
docker compose -f docker-compose.yml -f logging/compose.logging.yml config --quiet
docker compose -f docker-compose.yml -f logging/compose.logging.yml up -d
```

In Keycloak, open **Realm settings → Events** for realm `lab`. Verify that user events are enabled and that the `jboss-logging` listener collects the relevant events, including `LOGIN`, `LOGIN_ERROR`, and `LOGOUT`. Compare an ordinary sign-in or sign-out event across Keycloak and Loki.

In Grafana, use the provisioned **Keycloak Loki** data source and **Keycloak login monitoring** dashboard. In Explore, query `{app="keycloak"}` to find Keycloak logs. Save the timestamp and a screenshot or query result under evidence ID `BC-07`. Remove sensitive account and session identifiers from shared evidence.

## Coordinate with Nam

| When | Owner | Information to share |
| --- | --- | --- |
| Before validating realm import and security settings | Nam | PR or commit containing `keycloak/import/lab-realm.json` and the sample account roles. |
| Before changing role-based MFA | Nam and Thinh | Role that requires MFA and the designated accounts for both login paths. |
| Before validating the Grafana logs | Nam | Grafana integration revision and confirmation that Grafana joins the lab network. |
| After validation | Thinh | Reviewed configuration, PR, and redacted screenshots or logs. |

Keycloak skips startup import when the realm already exists. Use a separate test environment or fresh test volume to verify startup import. [Keycloak realm import and export](https://www.keycloak.org/server/importExport)

## Bulk provisioning of lab accounts

Prepare a local CSV with the columns `Username,Role`. Use `viewer` for ordinary test accounts. The `admin` role requires `-AllowAdminRole`.

```powershell
.\scripts\New-LabUsers.ps1 -CsvPath .\lab-users.csv -WhatIf
.\scripts\New-LabUsers.ps1 -CsvPath .\lab-users.csv -Server https://keycloak:8443
```

Use the HTTPS address once the team switches to HTTPS and its certificate is trusted by your machine. For the local HTTP lab, omit `-Server` to use the loopback endpoint. Supply a short-lived Keycloak Admin API access token at the hidden prompt. The script creates disabled accounts, verifies realm role assignments, and skips usernames that already exist. If role assignment fails, inspect the disabled account and finish the mapping in Keycloak before enabling it. Set credentials and enable the accounts in Keycloak when they are ready for use. [Keycloak Admin REST API](https://www.keycloak.org/docs-api/26.4.7/rest-api/)

HTTPS verification passed against the isolated preview of the HTTPS branch (f200658). Windows PowerShell validated the lab certificate and issuer at `https://keycloak:8443/realms/lab`. The script created two disabled test accounts with the `viewer` realm role, skipped the existing `bob` account, and created no duplicates when the same CSV was rerun. This run covered Keycloak and PostgreSQL.
