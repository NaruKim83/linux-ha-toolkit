#!/usr/bin/env bash
# 릴리즈 폴더의 SHA256 목록을 만들거나 검증합니다.
set -euo pipefail

usage() { echo "사용법: $0 create|verify <폴더>" >&2; exit 2; }
[[ $# -eq 2 && -d "$2" ]] || usage
mode="$1"
cd "$2"

list_files() { find . -type f ! -path ./SHA256SUMS -print0 | LC_ALL=C sort -z; }

case "$mode" in
  create)
    [[ -n "$(find . -type f ! -path ./SHA256SUMS -print -quit)" ]] || { echo "파일이 없습니다." >&2; exit 1; }
    tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
    list_files | xargs -0 sha256sum -- > "$tmp"
    cat "$tmp" > SHA256SUMS
    echo "SHA256SUMS 생성: $(wc -l < SHA256SUMS)개 파일" ;;
  verify)
    [[ -f SHA256SUMS ]] || { echo "SHA256SUMS가 없습니다." >&2; exit 1; }
    rc=0
    sha256sum --quiet -c SHA256SUMS || rc=1
    # 목록에 없는 파일도 이상으로 처리합니다.
    while IFS= read -r -d '' f; do
      grep -qF -- "  $f" SHA256SUMS || { echo "목록에 없는 파일: $f"; rc=1; }
    done < <(list_files)
    [[ $rc -eq 0 ]] && echo "검증 정상"
    exit "$rc" ;;
  *) usage ;;
esac
