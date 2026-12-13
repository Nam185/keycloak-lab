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
