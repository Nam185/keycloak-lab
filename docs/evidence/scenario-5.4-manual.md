# Run scenario 5.4: Brute-force detection and temporary lockout

## Prepare the HTTPS lab

1. Start the lab and the logging overlay using the [repository setup](../../README.md). Verify that Keycloak, Grafana, Loki, and Alloy are healthy. Use the trusted local HTTPS certificate.
2. In the Keycloak Admin Console, select realm `lab` and check **Realm settings → Security defenses → Brute force detection**. The tested configuration enabled temporary lockout, set the failure threshold to five, used a 60-second wait increment, and capped the wait at five minutes.
3. In **Users**, create or select a dedicated lab test account such as `qa-lockout-54`. Give it the realm role `viewer` and set a compliant password. Keep the administrator console and Grafana open in a separate browser session.

## Observe baseline, lockout, and recovery

1. Open the [Keycloak Account Console](https://keycloak:8443/realms/lab/account/) in an Edge Guest window. Sign in as the test account, confirm the account page opens, note the time, and sign out.
2. In the same Guest window, use the test account and submit a known invalid password manually. Stop when a temporary lock is confirmed or the configured threshold is reached. The browser can display a generic invalid-credentials message, so check Keycloak events for the specific outcome.
3. In the Admin Console, use the test account's **Events** tab and inspect the relevant `LOGIN_ERROR` records. A record with `user_temporarily_disabled` is evidence that Keycloak rejected a request while the account was locked. Record timestamps and any observed lock status. A generic invalid-credentials event alone establishes only a failed sign-in.
4. Wait for the temporary lock to expire. Sign in once using the correct password and verify both the Account Console and a new `LOGIN` event. Record the recovery time.

## Verify monitoring in Grafana

Open **Dashboards → Keycloak login monitoring**, set an absolute time range covering the test, and capture the **Failed logins in the last minute** graph. The value is a rolling count, so it falls after events leave the one-minute window. The **Failed login events** panel shows the underlying events. In Explore, select **Keycloak Loki** and narrow the query to your dedicated account:

```logql
{app="keycloak"} |= "LOGIN_ERROR" |= "qa-lockout-54"
```

The exact count depends on the test run. The [recorded run](BC-04-HTTPS-lockout-recovery.md) observed five invalid-credential events and five lockout responses. Before sharing evidence, crop or mask passwords, tokens, TOTP codes and QR codes, personal email addresses, real IP addresses, and internal account or session identifiers.
