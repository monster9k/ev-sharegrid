#!/usr/bin/env sh
# Tải các file lớn đã đưa ra khỏi Git (CSV 100k, PDF báo cáo, JSON benchmark) từ GitHub Release,
# kiểm SHA-256 theo scripts/large_files.sha256.
#
#   sh scripts/fetch_large_files.sh            # tải tất cả
#   sh scripts/fetch_large_files.sh data/      # chỉ file có đường dẫn bắt đầu bằng data/
#
# Ghi đè nguồn tải bằng EVSG_ASSETS_URL (mặc định: release data-assets-v1 của repo monster9k).
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root" || exit 2

base=${EVSG_ASSETS_URL:-https://github.com/monster9k/ev-sharegrid/releases/download/data-assets-v1}
manifest=scripts/large_files.sha256

if command -v sha256sum >/dev/null 2>&1; then
  hash_of() { sha256sum "$1" | cut -d' ' -f1; }
else
  hash_of() { shasum -a 256 "$1" | cut -d' ' -f1; }
fi

matches() {
  [ $# -eq 0 ] && return 0
  for prefix in "$@"; do
    case "$path" in "$prefix"*) return 0 ;; esac
  done
  return 1
}

status=0
while read -r sum path; do
  path=$(printf '%s' "$path" | tr -d '\r')
  [ -n "$path" ] || continue
  matches "$@" || continue
  if [ -f "$path" ] && [ "$(hash_of "$path")" = "$sum" ]; then
    echo "  ok      $path"
    continue
  fi
  asset=$(printf '%s' "$path" | sed 's#/#__#g')
  mkdir -p "$(dirname "$path")"
  tmp="$path.part"
  if ! curl -fsSL --retry 3 -o "$tmp" "$base/$asset"; then
    echo "  LỖI     không tải được $asset" >&2
    rm -f "$tmp"; status=1; continue
  fi
  if [ "$(hash_of "$tmp")" != "$sum" ]; then
    echo "  LỖI     sai SHA-256: $path" >&2
    rm -f "$tmp"; status=1; continue
  fi
  mv "$tmp" "$path"
  echo "  tải về  $path"
done < "$manifest"
exit "$status"
