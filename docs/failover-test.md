# 절체 시험 절차

| 번호 | 시험 | 기대 결과 |
|---|---|---|
| 1 | Active의 keepalived 중지 | Standby가 VIP를 인계 |
| 2 | Active의 서비스 중지 | 상태 점검 실패 후 VIP 이동 |
| 3 | Active의 네트워크 단절 | Standby가 VIP를 인계 |
| 4 | Active 재기동 | 설정한 정책대로 복귀 또는 유지 |
| 5 | 절체 중 접속 유지 | 서비스 중단 시간이 기준 이내 |

각 시험 전후에 양쪽 서버에서 `healthcheck.sh`를 실행하고 결과를 남깁니다.
