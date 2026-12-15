# HTTPS single sign-on evidence

- Lab baseline: main, commit 18253da.
- On Windows, the integrated Compose stack reported all six services healthy. Its verification script confirmed the Keycloak issuer and both application redirects used HTTPS.
- In a fresh Edge InPrivate window, Grafana redirected to the Keycloak realm lab at https://keycloak:8443. The operator completed the Keycloak sign-in and Grafana Home opened.
- In a new tab in the same InPrivate window, the Gitea Keycloak sign-in endpoint opened the authenticated Gitea dashboard directly, with no second password or TOTP prompt.
- Grafana Home and Gitea Dashboard screenshots are in the Codex conversation. No local PNG is included.
