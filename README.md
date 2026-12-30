# linux-ha-toolkit

VRRP로 이중화한 리눅스 서버를 점검하고, 릴리즈 파일의 무결성을 확인하는 Bash 스크립트입니다.

## 구성

| 파일 | 기능 |
|---|---|
| `scripts/healthcheck.sh` | 디스크, 메모리, 서비스, 포트, VIP 역할 점검 |
| `scripts/release-manifest.sh` | 릴리즈 폴더의 SHA256 목록 생성과 검증 |
| `config/healthcheck.conf.example` | 점검 기준 예시 |
| `config/keepalived.conf.example` | VRRP 설정 예시 |
| `docs/failover-test.md` | 절체 시험 절차 |

## 사용법

```bash
cp config/healthcheck.conf.example healthcheck.conf
bash scripts/healthcheck.sh -c healthcheck.conf

bash scripts/release-manifest.sh create ./release
bash scripts/release-manifest.sh verify ./release
```

`healthcheck.sh` 종료 코드: `0` 정상, `1` 이상 항목 있음, `2` 실행 오류.
cron이나 모니터링 도구에서 바로 쓸 수 있습니다.

## 시험

```bash
bash tests/run.sh
```

## 요구 사항

Bash 4 이상, coreutils, iproute2(`ip`, `ss`), 서비스 점검 시 systemd

예시의 IP는 문서용 대역(192.0.2.0/24)입니다.
