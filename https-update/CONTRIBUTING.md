# Contributing guide and project status

Read this file and `README.md` before changing anything. It is written so that a teammate, or an AI assistant helping a teammate, can continue the work without extra context.

## 1. Project context

- **Course:** Next-Generation Networks (HUST), midterm project, Topic 12: Keycloak, centralized identity and access management, mapped against **TCVN 11930:2017** (security levels 2–3).
- **Team:** Trần Hoài Nam (20235609), Đặng Đức Thịnh (20235624).
- **Language:** everything is in **English**: report, slides, video narration, README, commit messages, pull requests.
- **Deliverables:** report ≤ 20 pages (written by the team, not AI-generated), this Git repository (both members must understand all of it), demo video ≤ 10 minutes, 15-minute presentation.
- **Grading:** report 50%, presentation 25%, demo 25%.
- **Course requirements:** architecture and comparison with commercial/traditional solutions; reproducible deployment with docker-compose; at least one demo scenario; limitations; a **TCVN 11930:2017 → configuration → evidence** mapping table; attacks only inside the isolated lab.

## 2. Current status

| Item | Status | Owner | How to verify |
|---|---|---|---|
| Keycloak + PostgreSQL in docker-compose, healthchecks | Done | Nam | `docker compose ps` shows `healthy` |
| Realm `lab` with users `admin-lab`, `alice`, `bob` and roles `admin`, `viewer` | Done | Nam | Keycloak admin console, realm `lab` |
| SSO with Grafana (:3000) and Gitea (:3001) via OIDC | Done | Nam | README "SSO test" |
| Conditional MFA: role `admin` must use TOTP, `viewer` does not | Done | Nam | `alice` logs in without OTP; `admin-lab` is asked for OTP |
| Password policy | Done | Nam | Set a weak password for a test user and it is rejected |
| Brute-force detection | Done | Nam | 5 wrong passwords for `bob` → temporary lockout |
| RBAC: Keycloak role `admin` → Grafana Admin, `viewer` → Grafana Viewer | Done | Nam | Grafana → Administration → Users shows the roles |
| HTTPS (self-signed) on Keycloak | Done | Nam | Browser shows a trusted lock on `https://keycloak:8443` |
| Clean-machine re-run, final README | To do | Nam | |
| Keycloak event logging + Loki + Grafana Alloy, dashboard/alert for failed logins | To do | **Thịnh** | |
| Hydra brute-force scenario (`attack/`), logs and screenshots | To do | **Thịnh** | |
| Bulk user/role provisioning script (`scripts/`) | To do | **Thịnh** | |
| TCVN 11930:2017 mapping table (`docs/`) | To do | **Thịnh** | |
| Screenshots/evidence for MFA, password policy, brute force | To do | **Thịnh** | |

## 3. Rules for the realm file (most important)

`keycloak/import/lab-realm.json` holds the **entire** realm. Every export overwrites the whole file, and Git cannot merge two different exports. If two people export from different states, one person's work is lost.

Before any change in the Keycloak admin console:
1. Tell the other member you are about to change the realm.
2. `git pull`, then load the latest realm:
   ```bash
   docker compose down -v
   docker compose up -d
   ```
   Then run the two Gitea setup commands from the README.
3. Make the change and test it.
4. Stop Keycloak, leave PostgreSQL running, and export from a one-off container:
   ```bash
   docker compose stop keycloak
   docker compose run --name keycloak-realm-export --no-deps keycloak export --realm lab --users same_file --file /tmp/lab-realm.json
   docker cp keycloak-realm-export:/tmp/lab-realm.json keycloak/import/lab-realm.json
   docker rm keycloak-realm-export
   docker compose start keycloak
   ```
   Run the copy only after the export succeeds. Review the JSON for local accounts, credentials, and unwanted changes before committing. See the [Keycloak import and export guide](https://www.keycloak.org/server/importExport).
5. Open a pull request and tell the other member.

Never:
- Regenerate a client secret for `grafana` or `gitea`. The secrets are hard-coded in `docker-compose.yml` and the README; a new secret breaks SSO.
- Rename the realm `lab`, the clients `grafana`/`gitea`, or the roles `admin`/`viewer`.
- Commit `.env`.

## 4. Git workflow

- One branch per task, e.g. `feature/loki-logging`, `feature/hydra-attack`, `docs/tcvn-mapping`.
- Merge to `main` through a pull request; the other member reviews.
- Commit messages in English, imperative mood: `Add Loki and Alloy for Keycloak event logs`.
- Changes to `docker-compose.yml` (adding services) are fine on a branch; Git merges them line by line. Only the realm file needs the rule in section 3.

## 5. Lab notes

- Always use `https://keycloak:8443` for Keycloak, never `localhost`. Port 8080 (plain HTTP) is not published. The hosts entry `127.0.0.1 keycloak` is required (see README). Mixing the two names breaks SSO cookies and token exchange.
- Inside containers, `localhost` means the container itself. Containers reach each other by service name (`keycloak`, `grafana`, `gitea`, `postgres`) on the network `keycloak-lab`.
- Grafana `admin` / `admin123` is the local break-glass account; normal users sign in with Keycloak.
- Attack tools (Hydra) must run only inside the Docker network `keycloak-lab`.

## 6. Hints for the remaining tasks

**Logging (Thịnh):**
- Enable events in Keycloak: realm `lab` → Realm settings → Events → user events on, `jboss-logging` listener. This is a realm change, so follow section 3.
- Keycloak then writes events such as `LOGIN_ERROR` to its container log. Add `loki` and `grafana/alloy` services; Alloy reads Docker container logs (mount `/var/run/docker.sock`) and ships them to Loki; add Loki as a Grafana data source.
- Goal: a Grafana panel or alert showing failed logins per user over time.

**Hydra (Thịnh):**
- The browser login form uses dynamic URLs (session code, execution id), which makes a plain `http-post-form` attack unreliable.
- A simpler target is the token endpoint with the password grant: `https://keycloak:8443/realms/lab/protocol/openid-connect/token`. This needs a client with **Direct access grants** enabled (create a dedicated lab client, e.g. `bruteforce-demo`, which is a realm change). Brute-force detection also applies to this endpoint.
- Evidence: Hydra output, Keycloak event `LOGIN_ERROR` / user temporarily locked, the Grafana panel.
- Note the security trade-off in the report: enabling direct access grants is for the lab demo only.

**TCVN 11930:2017 mapping (Thịnh):** columns: clause (number + English summary) → Keycloak configuration (where in the admin console) → evidence (screenshot file in `docs/`, log line).

## 7. Report split

| Chapter | Writer |
|---|---|
| 1. Introduction, objectives, scope | Nam |
| 2a. OAuth 2.0 / OIDC, authorization code flow, tokens, SSO | Nam |
| 2b. Realm, client, user, role, group, session, authentication flow | Thịnh |
| 3. Comparison with commercial and open-source solutions | Thịnh |
| 4. Lab design and deployment | Nam |
| 5. Demo scenarios and results | each member writes the scenarios they own |
| 6. TCVN 11930:2017 mapping | Thịnh |
| 7. Limitations, evaluation, future work | Nam |
| 8. Conclusion, references | Nam |

Scenario ownership for chapter 5: Nam: SSO + centralized logout, RBAC. Thịnh: password policy, brute force with Hydra, MFA, logging.
