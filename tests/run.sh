#!/usr/bin/env bash
# 실제 서버 상태와 무관하게 시험하도록 df, ss, ip, systemctl을 가짜 명령으로 대체합니다.
set -uo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir "$t/bin" "$t/rel"; fails=0
expect() { # 이름 기대코드 명령...
  local name="$1" want="$2" got; shift 2
  "$@" >"$t/out" 2>&1; got=$?
  if [[ $got -eq $want ]]; then echo "PASS $name"
  else echo "FAIL $name (기대 $want, 실제 $got)"; cat "$t/out"; fails=1; fi
}
cat > "$t/bin/df" <<'X'
#!/bin/sh
printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/x 100 40 60 40%% /\n'
X
printf '#!/bin/sh\necho "LISTEN 0 128 0.0.0.0:22 0.0.0.0:*"\n' > "$t/bin/ss"
printf '#!/bin/sh\necho "2: eth0 inet 192.0.2.10/24 scope global eth0"\n' > "$t/bin/ip"
printf '#!/bin/sh\n[ "$3" = good ]\n' > "$t/bin/systemctl"
chmod +x "$t"/bin/*; export PATH="$t/bin:$PATH"
hc() { printf 'MEM_MAX=100\n%s\n' "$1" > "$t/c"; bash "$root/scripts/healthcheck.sh" -c "$t/c"; }

expect "전체 정상"            0 hc 'SERVICES=good PORTS=22 VIP=192.0.2.10 ROLE=active'
expect "디스크 초과"          1 hc 'DISK_MAX=30'
expect "서비스 중단"          1 hc 'SERVICES=bad'
expect "포트 없음"            1 hc 'PORTS=5060'
expect "standby가 VIP 보유"   1 hc 'VIP=192.0.2.10 ROLE=standby'
expect "비슷한 IP는 구분"     0 hc 'VIP=192.0.2.1 ROLE=standby'
expect "잘못된 ROLE"          2 hc 'VIP=192.0.2.10 ROLE=x'
expect "설정 파일 없음"       2 bash "$root/scripts/healthcheck.sh" -c "$t/none"

m="$root/scripts/release-manifest.sh"
echo a > "$t/rel/a b.txt"; echo b > "$t/rel/b"
expect "목록 생성"            0 bash "$m" create "$t/rel"
expect "검증 정상"            0 bash "$m" verify "$t/rel"
echo c > "$t/rel/extra"
expect "추가 파일 감지"       1 bash "$m" verify "$t/rel"
rm "$t/rel/extra"; echo x >> "$t/rel/b"
expect "변조 감지"            1 bash "$m" verify "$t/rel"
exit "$fails"
