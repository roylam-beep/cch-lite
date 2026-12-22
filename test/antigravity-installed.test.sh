#!/bin/sh
# test/check-antigravity-installed.sh 的測試：HOME 指到暫存目錄真的跑，不碰真的 ~/.gemini。四項：
#   1. 沒有 ~/.gemini → 跳過，退 0
#   2. 有 ~/.gemini、外掛資料夾不在（12-17 那種清空）→ 退 1，印出補裝指令
#   3. 跟 repo 一致 → 退 0
#   4. 少一個檔 → 退 1，印出差在哪
set -e
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAIL=0
ok()  { echo "  ✔ $1"; }
bad() { echo "  ✘ $1"; FAIL=1; }
run() { RC=0; OUT="$(HOME="$TMP" sh "$ROOT/test/check-antigravity-installed.sh" 2>&1)" || RC=$?; }
DST="$TMP/.gemini/config/plugins/cch-lite"

run; [ $RC = 0 ] && echo "$OUT" | grep -q "跳過" && ok "沒有 ~/.gemini → 跳過" || bad "沒有 .gemini：$RC $OUT"

mkdir -p "$TMP/.gemini/config/plugins"
run; [ $RC = 1 ] && echo "$OUT" | grep -q "不存在" && echo "$OUT" | grep -q "rsync" && ok "資料夾被清空 → FAIL＋補裝指令" || bad "清空：$RC $OUT"

mkdir -p "$DST"; cp -R "$ROOT/antigravity/." "$DST/"
run; [ $RC = 0 ] && echo "$OUT" | grep -q "AGY_INSTALLED OK" && ok "一致 → OK" || bad "一致：$RC $OUT"

rm "$DST/plugin.json"
run; [ $RC = 1 ] && echo "$OUT" | grep -q "plugin.json" && ok "少檔 → FAIL 並列出" || bad "少檔：$RC $OUT"

[ "$FAIL" = 0 ] && echo "AGY_INSTALLED_TEST OK（4 項）" || { echo "AGY_INSTALLED_TEST FAIL"; exit 1; }
