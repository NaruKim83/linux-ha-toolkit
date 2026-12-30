#!/usr/bin/env bash
# 이중화 서버 점검. 종료 코드: 0 정상, 1 이상 있음, 2 실행 오류
set -uo pipefail

usage() { echo "사용법: $0 -c <설정 파일>"; }

conf=""
while getopts "c:h" opt; do
  case "$opt" in
    c) conf="$OPTARG" ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
[[ -r "$conf" ]] || { usage >&2; exit 2; }

DISK_MAX=85 MEM_MAX=90 DISKS="/" SERVICES="" PORTS="" VIP="" ROLE="active"
# shellcheck source=/dev/null
source "$conf" || exit 2

failed=0
report() { # 결과 항목 상세
  printf '%-5s %-22s %s\n' "$1" "$2" "$3"
  if [[ "$1" == FAIL ]]; then failed=1; fi
}

for d in $DISKS; do
  used=$(df -P "$d" 2>/dev/null | awk 'NR==2 {sub("%","",$5); print $5}')
  if [[ -z "$used" ]]; then report FAIL "disk $d" "확인 불가"
  elif (( used > DISK_MAX )); then report FAIL "disk $d" "${used}% (기준 ${DISK_MAX}%)"
  else report OK "disk $d" "${used}%"; fi
done

mem=$(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{if(t) printf "%d",(t-a)*100/t}' /proc/meminfo)
if [[ -z "$mem" ]]; then report FAIL memory "확인 불가"
elif (( mem > MEM_MAX )); then report FAIL memory "${mem}% (기준 ${MEM_MAX}%)"
else report OK memory "${mem}%"; fi

for s in $SERVICES; do
  if systemctl is-active --quiet "$s" 2>/dev/null; then report OK "service $s" active
  else report FAIL "service $s" "실행 중이 아님"; fi
done

if [[ -n "$PORTS" ]]; then
  if ! listening=$(ss -Hltn 2>/dev/null | awk '{sub(/.*:/,"",$4); print $4}'); then
    report FAIL ports "ss 실행 불가"
  else
    for p in $PORTS; do
      if grep -qx "$p" <<<"$listening"; then report OK "port $p" LISTEN
      else report FAIL "port $p" "LISTEN 아님"; fi
    done
  fi
fi

if [[ -n "$VIP" ]]; then
  if ! addrs=$(ip -o addr show 2>/dev/null); then
    report FAIL "vip $VIP" "ip 실행 불가"
  else
    has=no; grep -qF " $VIP/" <<<"$addrs" && has=yes
    case "$ROLE:$has" in
      active:yes) report OK "vip $VIP" "active, VIP 있음" ;;
      standby:no) report OK "vip $VIP" "standby, VIP 없음" ;;
      active:no)  report FAIL "vip $VIP" "active인데 VIP 없음" ;;
      standby:yes) report FAIL "vip $VIP" "standby인데 VIP 있음" ;;
      *) echo "ROLE은 active 또는 standby여야 합니다: $ROLE" >&2; exit 2 ;;
    esac
  fi
fi

exit "$failed"
