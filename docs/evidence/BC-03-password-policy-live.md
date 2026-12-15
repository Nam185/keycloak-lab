# Password policy laboratory test

Realm: `lab`

| Test | Result |
| --- | --- |
| Under 12 characters | Rejected as expected |
| Missing uppercase | Rejected as expected |
| Missing lowercase | Rejected as expected |
| Missing digit | Rejected as expected |
| Missing special character | Rejected as expected |
| Matches the account username | Rejected as expected |
| Two different compliant passwords | Accepted |
| Reuse of an earlier password | Rejected as expected |

The disposable account was disabled after the test. The configured password age is 90 days. This run did not wait for password aging.

Realm policy: `length(12) and upperCase(1) and lowerCase(1) and digits(1) and specialChars(1) and notUsername and passwordHistory(5) and forceExpiredPasswordChange(90)`

[Keycloak rejection screenshot](BC-03-weak-password-rejected.png) shows the special-character rule with both password fields blank.
