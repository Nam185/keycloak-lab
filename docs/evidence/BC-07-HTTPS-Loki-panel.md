# BC-07 · HTTPS lab monitoring and lockout evidence

- Dashboard: Keycloak login monitoring.
- Loki query window: 2026-12-13 10:46:52 to 2026-12-15 10:46:52 (UTC+07:00).
- Failed-login log query returned 0 records (limit 250).
- Failed-login chart query succeeded. Peak sampled count per minute: 0.0.
- Checked-in realm configuration: brute-force protection True, failure threshold 5, maximum wait 300 seconds.
- Temporary lockout, recovery, and a positive failed-login chart result require observed events. The configuration alone does not verify those outcomes.

## Recent successful Keycloak events

| Time (UTC+07:00) | Realm | Event | Client |
| --- | --- | --- | --- |
| 2026-12-15 10:44:39 | lab | LOGIN | gitea |
| 2026-12-14 20:40:46 | lab | LOGIN | gitea |
| 2026-12-14 20:40:20 | lab | LOGIN | grafana |
| 2026-12-14 20:36:20 | lab | LOGIN | gitea |
| 2026-12-14 18:46:15 | lab | LOGIN | grafana |

Rows retain only timestamp, realm, event and client. Transport was verified separately in the HTTPS SSO evidence record.
