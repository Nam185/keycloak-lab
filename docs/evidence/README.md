# Demo evidence for scenarios 5.3–5.6

| Scenario | Evidence | Observed result |
| --- | --- | --- |
| 5.3 Password policy | [BC-03](BC-03-password-policy-live.md) and [Keycloak screenshot](BC-03-weak-password-rejected.png) | Six invalid password cases and password reuse rejected in realm `lab`. |
| 5.4 Temporary lockout | [BC-04](BC-04-HTTPS-lockout-recovery.md) | Manual HTTPS lab test. Five invalid passwords, five responses during lockout, and a successful recovery login. |
| 5.5 Conditional MFA | [Admin TOTP prompt](BC-06-admin-totp-prompt.png), [viewer account after sign-in](BC-06-alice-signed-in.png), and [viewer authenticator status](BC-06-alice-otp-not-configured.png) | The admin test account completed TOTP sign-in. The viewer test account signed in without a TOTP prompt. |
| 5.6 Centralized logging | [BC-04](BC-04-HTTPS-lockout-recovery.md) and [BC-07](BC-07-HTTPS-Loki-panel.md) | Loki returned ten matching errors in the lockout run. The Grafana one-minute chart peaked at ten on 15 December 2026. The earlier BC-07 snapshot covers a separate window with no failed test events. |
| HTTPS SSO | [Observed browser flow](HTTPS-SSO-evidence.md) | Grafana and Gitea shared the Keycloak HTTPS browser session. |

The lockout run was performed interactively. The [Grafana dashboard capture](BC-07-Grafana-failed-logins.png) shows the chart peak. The [Loki Explore capture](BC-04-Loki-lockout-events.png) shows five invalid-credential events and five temporary-lock responses. The Explore query retained only time, event type and error reason in the displayed rows.

[Manual procedure for scenario 5.4](scenario-5.4-manual.md)

The admin TOTP capture shows an empty code field. In a separate Guest session, the viewer account reached the account console without an OTP challenge. Its security page showed that no authenticator was configured. Both viewer screenshots exclude the profile name and email. See the [HTTPS browser verification](HTTPS-SSO-evidence.md) for both application captures.
