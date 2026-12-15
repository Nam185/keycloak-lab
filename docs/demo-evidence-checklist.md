# Demo evidence checklist

| Scenario | Observed evidence | Remaining validation |
| --- | --- | --- |
| 5.3 Password policy | BC-03 records six rejected invalid passwords, two accepted compliant passwords, and rejection of password reuse in realm `lab`. | Capture the policy screen and a rejection with the password field masked. The 90-day expiry has only been checked in configuration. |
| 5.4 Temporary lockout | The live realm settings showed a failure threshold of five and a maximum temporary wait of five minutes. | Record a temporary lockout and recovery from a controlled test account or approved existing test evidence. |
| 5.5 MFA by role | The operator confirmed that `admin-lab` completed TOTP sign-in and that `alice` signed in without TOTP. | Capture both login paths. Exclude QR codes and one-time codes. |
| 5.6 Loki monitoring | BC-07 records successful Grafana and Gitea login events. A direct Explore capture displayed only timestamp, event, realm, and client. | Save the direct capture with the submission evidence. The failed-login panel remains unverified. |

Local evidence is indexed by the project's TCVN matrix. Use only observed results when completing the report. Mark the assurance level as provisional until the instructor confirms it.
