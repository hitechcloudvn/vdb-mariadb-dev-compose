<p align="center"><img src="docs/presentation/images/banner-vi.png" alt="MariaDB cục bộ giống vDB: Các profile Docker Compose và Helm chart nhỏ để phát triển với cấu hình giống vDB MariaDB"></p>

# MariaDB cục bộ giống vDB

[English](README.md) · **Tiếng Việt**

MariaDB trên máy lập trình viên, cùng phiên bản chính và quy tắc với HiTechCloud vDB MariaDB: chỉ nhận kết nối TLS, `utf8mb4_uca1400_ai_ci`, `sql_mode` nghiêm ngặt và tài khoản ứng dụng bị giới hạn quyền. Một profile riêng bật primary cùng read replica GTID để thử tách đọc/ghi. Helm chart tối giản làm việc tương tự trên Kubernetes cục bộ (kind).

> Dự án độc lập của HiTechCloud. Không phải sản phẩm chính thức của, và không được MariaDB Foundation hay MariaDB plc bảo trợ. MariaDB là nhãn hiệu của MariaDB plc / MariaDB Foundation.

**Showcase**: [tính năng, luồng xử lý, thành phần](docs/presentation/SHOWCASE.vi.md) · **Bài giới thiệu**: [PowerPoint](docs/presentation/vdb-mariadb-dev-compose-vi.pptx), [PDF](docs/presentation/vdb-mariadb-dev-compose-vi.pdf)

<p align="center"><img src="docs/presentation/images/features-vi.png" alt="Bốn profile và một chart: Ba phiên bản cùng lúc; Có TLS ngay từ đầu; Primary và replica; Demo vector; Tài khoản ứng dụng giới hạn; Helm chart cho kind"></p>

## Cách hoạt động

<p align="center"><img src="docs/presentation/images/flow-vi.png" alt="Tạo chứng chỉ → Chọn profile → Khởi động → Kiểm tra → Phát triển"></p>

## Bắt đầu nhanh

```sh
git clone https://github.com/hitechcloudvn/vdb-mariadb-dev-compose && cd vdb-mariadb-dev-compose
scripts/gen-certs.sh                 # CA cục bộ + chứng chỉ máy chủ trong ./certs (chỉ cho dev)
cp .env.example .env && $EDITOR .env # đặt mật khẩu
docker compose --profile v114 up -d --wait
scripts/check.sh mariadb-114         # đăng nhập TLS, đăng nhập không mã hoá bị từ chối
mariadb -h 127.0.0.1 -P 3314 -u app -p --ssl-ca=certs/ca.pem --ssl-verify-server-cert app
```

| Profile | Service | Phiên bản | Cổng trên máy |
|---|---|---|---|
| `v1011` | `mariadb-1011` | MariaDB 10.11 LTS | 3310 |
| `v114` | `mariadb-114` | MariaDB 11.4 LTS | 3314 |
| `v118` | `mariadb-118` | MariaDB 11.8 LTS + demo MariaDB Vector (`vector_demo.docs`) | 3318 |
| `replica` | `primary`, `replica` | primary 11.4 + replica GTID (TLS, chỉ đọc) | 3324, 3325 |

Các cổng chỉ mở trên `127.0.0.1`. Đổi tag/cổng trong `.env`.

DSN của ứng dụng (khi chuyển sang vDB chỉ đổi host, cổng và CA):

```text
# cục bộ
mariadb://app:<password>@127.0.0.1:3314/app?ssl-ca=certs/ca.pem
# vDB MariaDB (host, cổng, tài khoản, CA lấy trong cổng khách hàng https://my.hitechcloud.vn)
mariadb://<user>:<password>@<your-vdb-host>:3306/app?ssl-ca=vdb-ca.pem
```

vDB MariaDB cung cấp 11.8 LTS, 11.4 LTS và 10.11 LTS; MariaDB Vector cần 11.8. Profile `v118`
giúp bạn phát triển tìm kiếm vector cục bộ; trên vDB hãy chọn dịch vụ 11.8.

## Cấu hình có sẵn

* `conf/vdb.cnf`: `character_set_server=utf8mb4`, `collation_server=utf8mb4_uca1400_ai_ci`,
  `sql_mode` nghiêm ngặt mặc định của MariaDB được ghi rõ, `require_secure_transport=ON`,
  file TLS. Hãy so với dịch vụ của bạn (`SHOW VARIABLES`) và điều chỉnh nếu cần.
* `initdb/app/10-app.sh`: cơ sở dữ liệu `APP_DB` và tài khoản `APP_USER` có `REQUIRE SSL`,
  chỉ có quyền trên cơ sở dữ liệu đó.
* Profile `replica`: bật binlog + GTID trên primary, tài khoản `repl` (`REQUIRE SSL`, không
  được replicate), replica kết nối với `MASTER_SSL=1` và xác minh chứng chỉ của primary;
  `read_only=ON`. `scripts/check.sh primary replica` ghi một dòng trên primary rồi kiểm tra
  dòng đó, `Slave_IO/SQL_Running`, TLS và `Seconds_Behind_Master` (`MAX_LAG_SECONDS`, mặc
  định 5).

## Helm chart (kind)

```sh
kind create cluster
kubectl create secret generic dev-certs --from-file=certs/ca.pem --from-file=certs/server.pem --from-file=certs/server-key.pem   # TLS, tuỳ chọn
helm install dev charts/mariadb-dev \
  --set auth.rootPassword=... --set auth.password=... --set auth.replicationPassword=... \
  --set replica.enabled=true --set image.tag=11.4   # thêm --set tls.existingSecret=dev-certs để bật TLS
kubectl port-forward svc/dev-mariadb-dev-primary 3306
```

Chỉ dùng cho phát triển: StatefulSet một bản sao, không sao lưu, không anti-affinity.

## CI

[![CI](https://github.com/hitechcloudvn/vdb-mariadb-dev-compose/actions/workflows/ci.yml/badge.svg)](https://github.com/hitechcloudvn/vdb-mariadb-dev-compose/actions/workflows/ci.yml)

* `docker compose config` cho mọi profile, shellcheck
* khởi động từng profile; đăng nhập TLS có xác minh, đăng nhập không mã hoá bị từ chối,
  replication kèm kiểm tra độ trễ, truy vấn MariaDB Vector trên 11.8
* `helm lint`, `helm template | kubeconform -strict` (có và không có replica/TLS)

## Giấy phép

Apache-2.0, xem [LICENSE](LICENSE).

## Tài liệu dự án

[Giấy phép](LICENSE) · [Thông báo pháp lý](NOTICE) · [Chính sách bảo mật](SECURITY.md) · [Đóng góp](CONTRIBUTING.md) · [Quy tắc ứng xử](CODE_OF_CONDUCT.md) · [Hỗ trợ](SUPPORT.md) · [Nhật ký thay đổi](CHANGELOG.md)
