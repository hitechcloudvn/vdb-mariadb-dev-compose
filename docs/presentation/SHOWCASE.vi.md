<p align="center"><img src="images/banner-vi.png" alt="MariaDB cục bộ giống vDB"></p>

# Showcase: MariaDB cục bộ giống vDB

[English](SHOWCASE.md) · **Tiếng Việt** · [Về README](../../README.vi.md)

Các profile Docker Compose và Helm chart nhỏ để phát triển với cấu hình giống vDB MariaDB.

Tải về: [PowerPoint](vdb-mariadb-dev-compose-vi.pptx) · [PDF](vdb-mariadb-dev-compose-vi.pdf)

## Lỗi nên lộ ra ngay trên máy của bạn

| Trước đây | Với dự án này |
| --- | --- |
| Ở máy cá nhân kết nối không TLS, lên dịch vụ thì lỗi | Máy chủ cục bộ cũng từ chối kết nối không mã hoá |
| Tới production mới thử tách đọc/ghi lần đầu | Profile replica có primary và replica GTID chỉ đọc |
| Chuyển sang vDB phải viết lại cấu hình | Cùng dạng DSN: chỉ đổi host, cổng, user, mật khẩu và CA |

## Bốn profile và một chart

<img src="images/features-vi.png" alt="Ba phiên bản cùng lúc; Có TLS ngay từ đầu; Primary và replica; Demo vector; Tài khoản ứng dụng giới hạn; Helm chart cho kind">

## Từ clone đến kết nối đã kiểm tra

<img src="images/flow-vi.png" alt="Tạo chứng chỉ → Chọn profile → Khởi động → Kiểm tra → Phát triển">

## Trong kho mã có gì

| Thành phần | Nhiệm vụ |
| --- | --- |
| compose.yaml | Các dịch vụ và profile, chỉ mở cổng trên 127.0.0.1 |
| conf/vdb.cnf | Charset, collation, sql_mode và cấu hình TLS |
| initdb/ | Tài khoản ứng dụng, user replication, dữ liệu demo vector |
| scripts/ | Tạo chứng chỉ, kiểm tra TLS, replication và vector |
| charts/mariadb-dev | Helm chart cho cluster kind cục bộ |

## Bật máy chủ cục bộ

1. Chạy scripts/gen-certs.sh và chép .env.example thành .env
2. Bật một profile bằng docker compose
3. Chạy scripts/check.sh rồi dùng DSN trong ứng dụng

```bash
git clone \
  https://github.com/hitechcloudvn/vdb-mariadb-dev-compose
cd vdb-mariadb-dev-compose
scripts/gen-certs.sh
cp .env.example .env    # set your own passwords
docker compose --profile v114 up -d --wait
scripts/check.sh mariadb-114
mariadb -h 127.0.0.1 -P 3314 -u app -p \
  --ssl-ca=certs/ca.pem --ssl-verify-server-cert app
```

## Chỉ dùng khi phát triển

- **Không dùng cho production.** Không sao lưu, không HA. Chart dùng StatefulSet một bản, không có anti-affinity
- **Cấu hình có thể khác.** So conf/vdb.cnf với SHOW VARIABLES trên dịch vụ của bạn
- **Tìm kiếm vector cần 11.8.** Dùng profile v118 trên máy và chọn bản 11.8 trên vDB

## Xem trước bài giới thiệu

[<img src="images/deck-vi.png" alt="Xem trước bài giới thiệu">](vdb-mariadb-dev-compose-vi.pdf)
