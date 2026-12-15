# Keycloak login monitoring evidence

Dashboard: Keycloak login monitoring
Grafana data source: Keycloak Loki (loki)

Query: `{app="keycloak"} |= "LOGIN"`

| Timestamp as logged | Event | Realm | Client |
| --- | --- | --- | --- |
| 2026-12-14 13:40:46 | LOGIN | lab | gitea |
| 2026-12-14 13:40:20 | LOGIN | lab | grafana |

Existing LOGIN_ERROR records returned in the query window (maximum 250): 0.
Only timestamps, event names, realm and client names were retained. No account, token or session identifiers were exported.
