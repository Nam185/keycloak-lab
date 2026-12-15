# Demo evidence checklist

| Scenario | Observed evidence | Remaining validation |
| --- | --- | --- |
| 5.3 Password policy | BC-03 records six rejected invalid passwords, two accepted compliant passwords, and rejection of password reuse in realm `lab`. | Capture the policy screen and a rejection with the password field masked. The 90-day expiry has only been checked in configuration. |
| 5.4 Temporary lockout | The account was temporarily locked after five invalid passwords, and later signed in successfully. [BC-04](evidence/BC-04-HTTPS-lockout-recovery.md) records the observed results. | [Manual reproduction procedure](evidence/scenario-5.4-manual.md). |
| 5.5 MFA by role | The operator confirmed that `admin-lab` completed TOTP sign-in and that `alice` signed in without TOTP. | Capture both login paths. Exclude QR codes and one-time codes. |
| 5.6 Loki monitoring | BC-07 records successful Grafana and Gitea login events. A direct Explore capture displayed only timestamp, event, realm, and client. | Save the direct capture with the submission evidence. A later manual test produced ten failed-login events and a Grafana chart peak of ten. See [BC-04](evidence/BC-04-HTTPS-lockout-recovery.md). |

Local evidence is indexed by the project's TCVN matrix. Use only observed results when completing the report. Mark the assurance level as provisional until the instructor confirms it.
