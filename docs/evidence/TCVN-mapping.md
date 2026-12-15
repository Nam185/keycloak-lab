# Khung đối chiếu TCVN 11930:2017 cho lab Keycloak

**Cấp độ đối chiếu** — Chờ giảng viên xác nhận. Phạm vi dự kiến gồm xác thực, kiểm soát phiên và nhật ký ở các thành phần có trong lab. Các mã điều khoản dưới đây minh họa **cấp độ 2**. Tra lại điều khoản của cấp độ được xác nhận trước khi chốt kết quả. [Toàn văn TCVN 11930:2017](https://files.thuvienphapluat.vn/uploads/DOC2HTM/TC_916781.htm) · [Danh mục tiêu chuẩn quốc gia](https://tieuchuan.vsqi.gov.vn/tieuchuan/view?sohieu=TCVN+11930%3A2017)

## Current validation results

Evidence reviewed on 14 December 2026. The clause references use the project's provisional Level 2 mapping. The instructor still needs to confirm the applicable assurance level. The observations apply to the lab test scope.

| Clause | Control | Observed result | Evidence |
| --- | --- | --- | --- |
| 6.2.3.1(a) | Application authentication | Verified for Grafana and Gitea. Verified on the integrated HTTPS lab. Grafana used the Keycloak HTTPS issuer. Gitea reused the session with no second password or TOTP prompt. | [HTTPS SSO](HTTPS-SSO-evidence.md) · [Loki events](BC-07-Loki-query-evidence.md) |
| 6.2.3.1(c) | Password safety | Partially verified in realm `lab`. Six invalid passwords and reuse were rejected. Two compliant passwords were accepted. The 90-day expiry is configured and remains untested. | [BC-03](BC-03-password-policy-live.md) |
| 6.2.3.1(d) | Failed authentication limits | Verified in the HTTPS lab. Keycloak temporarily locked the designated test account after five invalid passwords. A later successful login confirmed recovery. | [BC-04](BC-04-HTTPS-lockout-recovery.md) |
| 6.2.3.2(a) | Secure remote administration | Pending HTTPS verification in Step 4. | — |
| 6.2.3.2(b) | Idle session expiry | Configuration inspected. Keycloak SSO idle timeout is 15 minutes and maximum lifespan is 8 hours. Actual expiry in Keycloak and the connected applications remains pending. | [Handoff](README.md) |
| 6.2.3.3(a) | Access and administration logging | Partially verified. Loki returned successful login events for Grafana and Gitea. The failed-login chart query executed successfully and returned zero counts. The log query found zero LOGIN_ERROR records over 48 hours. A later controlled test returned 10 matching LOGIN_ERROR events in Loki, including five temporary-lockout responses. Administration and configuration-change events remain pending. [BC-04](BC-04-HTTPS-lockout-recovery.md) | [BC-07](BC-07-Loki-query-evidence.md) · [HTTPS panel query](BC-07-HTTPS-Loki-panel.md) |
| 6.2.3.3(b) | Log retention | Retention remains pending. | — |
| Supplementary | Role-based TOTP | The operator confirmed that the admin account completed TOTP sign-in and that the viewer account signed in without a TOTP prompt. Clause mapping is pending confirmation of the assurance level. | [BC-06 and final outcome](README.md) |

[BC-07 rendered evidence](BC-07-Loki-evidence-view.html)
