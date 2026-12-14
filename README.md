# keycloak-lab

Lab Keycloak – Quản lý định danh và xác thực tập trung (đối chiếu TCVN 11930:2017).
Môn Mạng thế hệ mới – Đề tài 12.

## Yêu cầu
- Docker + Docker Compose v2
- RAM trống ~2GB

## Chạy
```bash
cp .env.example .env      # sửa mật khẩu nếu muốn
docker compose up -d
```

Keycloak khởi động mất khoảng 30–60 giây.

## Kiểm tra
```bash
docker compose ps
curl http://localhost:9000/health/ready
```
- `docker compose ps`: cả `kc-postgres` và `keycloak` phải ở trạng thái `healthy`.
- `curl`: trả về `"status": "UP"`.
- Giao diện quản trị: http://localhost:8080 (tài khoản lấy trong `.env`).

### Cấu hình OIDC cho Gitea (chạy 1 lần sau `docker compose up -d`)
Trên Windows, thêm `127.0.0.1 keycloak` vào `C:\Windows\System32\drivers\etc\hosts`, sau đó chạy:
```powershell
docker exec -u git gitea gitea admin user create --admin --username gitea-admin --password ChangeMe_Gitea123 --email admin@lab.local --must-change-password=false
docker exec -u git gitea gitea admin auth add-oauth --name keycloak --provider openidConnect --key gitea --secret e17vP7kNhrZVBg1rEBB1Ae3EGOZriPWW --auto-discover-url http://keycloak:8080/realms/lab/.well-known/openid-configuration
```

## Dừng / xóa sạch
```bash
docker compose down        # dừng, giữ dữ liệu
docker compose down -v     # dừng và xóa dữ liệu Postgres
```

## Cấu trúc
```
keycloak-lab/
├── docker-compose.yml
├── .env.example
├── keycloak/import/   # realm-export.json, tự import khi khởi động
├── apps/              # cấu hình Grafana, Gitea (SSO)
├── logging/           # Loki + Alloy
├── attack/            # script Hydra (chỉ dùng trong lab)
├── scripts/           # tạo user, export/import realm
└── docs/              # ảnh chụp, bằng chứng, bảng TCVN
```
