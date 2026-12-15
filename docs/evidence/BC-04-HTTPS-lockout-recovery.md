# BC-04 — Temporary lockout and recovery (scenario 5.4)

Environment: integrated HTTPS lab, Keycloak realm `lab`, dedicated viewer account `qa-lockout-54`. Times are UTC+07:00.

| Observation | Result |
| --- | --- |
| Baseline login | `LOGIN` at 2026-12-15T11:12:32+07:00. |
| Invalid password attempts | 5 events with `invalid_user_credentials`. |
| Temporary lockout | Admin API reported the account temporarily locked at 2026-12-15T11:15:29+07:00. 5 subsequent login attempts returned `user_temporarily_disabled`. |
| Loki monitoring | The filtered query returned 10 `LOGIN_ERROR` events for the test account, including 5 temporary-lockout responses. |
| Recovery | After waiting, the test account reached the account page. Keycloak recorded `LOGIN` at 2026-12-15T11:21:57+07:00 and the Admin API reported no active lock. |

Result: PASS. No credentials, tokens or internal identifiers are included.

[Grafana Explore evidence](BC-04-Loki-lockout-events.png) and [failed-login chart](BC-07-Grafana-failed-logins.png).
