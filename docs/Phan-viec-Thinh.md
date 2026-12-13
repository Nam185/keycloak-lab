# Phần triển khai của Thịnh

Phần này gồm cấu hình bảo mật realm và đường thu nhật ký Keycloak. Các giá trị bên dưới dùng cho lab của nhóm. File `docker-compose.yml` gốc chứa Keycloak và PostgreSQL. Thêm `logging/compose.logging.yml` khi cần chạy Alloy và Loki.

## Bước 2 — Chính sách cho realm `lab`

Sau khi import realm của Nam, mở PowerShell tại gốc repo. Dùng tài khoản quản trị cục bộ của Keycloak và nhập mật khẩu tại hộp thoại. Dùng `Plan` để xem giá trị đang có và thay đổi dự kiến. Dùng `Apply` sau khi rà kết quả, rồi `Check` để xác minh lại.

```powershell
.\scripts\Set-LabRealmSecurity.ps1 -Mode Plan
.\scripts\Set-LabRealmSecurity.ps1 -Mode Apply
.\scripts\Set-LabRealmSecurity.ps1 -Mode Check
```

| Cấu hình | Giá trị lab |
| --- | --- |
| Mật khẩu | Từ 12 ký tự, có chữ hoa, chữ thường, chữ số và ký tự đặc biệt. Tránh trùng tên đăng nhập và 5 mật khẩu trước. Tuổi mật khẩu tối đa 90 ngày. |
| Phiên SSO | Không hoạt động 15 phút, thời hạn tối đa 8 giờ. Đối chiếu riêng thời gian chờ của phiên cục bộ ở Grafana và Gitea. |
| Giới hạn xác thực | Ngưỡng 5 lần thất bại, khóa tạm thời theo bội số 60 giây, tối đa 300 giây. Nếu hai lần xác thực thất bại cách nhau dưới 1 giây, thời gian chờ tối thiểu là 60 giây. |

Script cập nhật các trường trên bằng Admin REST API, giữ các quy tắc mật khẩu ngoài danh sách quản lý, rồi đọc lại realm để xác nhận giá trị. Xem `Plan` trước nếu nhóm đã đặt chính sách ở realm. Ghi lại ảnh Password Policy, Brute Force Detection và Sessions sau khi áp dụng. Dùng tài khoản thử để kiểm tra chính sách mật khẩu và ghi kết quả thực tế. [Keycloak Server Administration Guide](https://www.keycloak.org/docs/26.4.7/server_admin/) · [Admin REST API](https://www.keycloak.org/docs-api/26.4.7/rest-api/)

## Bước 3 — Thu nhật ký

Keycloak gửi nhật ký qua syslog TCP tới Alloy. Alloy chuyển các dòng có nhãn `app=keycloak` tới Loki. Compose chỉ mở các dịch vụ thu log bên trong mạng `lab`. Loki lưu dữ liệu vào volume và cấu hình thời gian lưu 31 ngày.

```powershell
docker compose -f docker-compose.yml -f ../compose.local.yml -f logging/compose.logging.yml config --quiet
docker compose -f docker-compose.yml -f ../compose.local.yml -f logging/compose.logging.yml up -d
```

Trong realm `lab`, kiểm tra **Realm settings → Events**. Bật lưu user events để xem lịch sử xác thực trong Admin Console, kiểm tra listener `jboss-logging`, rồi giữ sự kiện `LOGIN`, `LOGIN_ERROR` và `LOGOUT` trong danh sách cần thu. Có thể tạo một phiên đăng nhập và đăng xuất hợp lệ để đối chiếu cùng sự kiện giữa Keycloak và Loki. Dùng tài khoản đã định danh là tài khoản thử khi thu bằng chứng.

Trong Grafana, datasource Loki dùng URL `http://loki:3100` khi Grafana ở cùng mạng Compose `lab`. Dùng **Dashboards → New → Import** để nhập `logging/keycloak-dashboard.json` và chọn datasource Loki của lab. Dashboard có biểu đồ số lỗi trong một phút và danh sách nhật ký lỗi. Trong Explore, `{app="keycloak"}` hiển thị toàn bộ nhật ký Keycloak. Lưu ảnh dashboard hoặc truy vấn cùng thời điểm sự kiện và mã `BC-07`. [Keycloak logging](https://www.keycloak.org/server/logging) · [Alloy Syslog](https://grafana.com/docs/alloy/latest/reference/components/loki/loki.source.syslog/) · [Loki retention](https://grafana.com/docs/loki/latest/operations/storage/retention/) · [Import Grafana dashboard](https://grafana.com/docs/grafana/latest/dashboards/build-dashboards/import-dashboards/)

## Phối hợp với Nam

| Khi nào | Ai cần cung cấp | Thông tin cần có |
| --- | --- | --- |
| Trước khi kiểm tra import và áp dụng chính sách | Nam → Thịnh | Link commit hoặc PR chứa `keycloak/import/lab-realm.json`, tên tài khoản thử và vai trò mẫu. File import đặt theo quy ước `<realm>-realm.json` của Keycloak. |
| Trước khi áp dụng MFA theo vai trò | Nam và Thịnh | Chốt tên role yêu cầu MFA, tài khoản thử có role và tài khoản thử đối chứng. |
| Trước khi kiểm tra nhật ký trên Grafana | Nam → Thịnh | Link commit hoặc PR triển khai Grafana, xác nhận service Grafana được nối vào mạng `lab`. |
| Sau khi áp dụng trên lab và thu bằng chứng | Thịnh → Nam | Kết quả kiểm tra, commit hoặc PR với cấu hình đã rà soát và đường dẫn ảnh hoặc log đã che thông tin nhạy cảm. |

Keycloak bỏ qua import lúc khởi động khi realm đã tồn tại. Kiểm tra import trên môi trường thử riêng hoặc volume sạch dành cho bài kiểm tra. [Keycloak realm import/export](https://www.keycloak.org/server/importExport)
