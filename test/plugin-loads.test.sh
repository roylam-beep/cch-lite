#!/bin/sh
# tools/check-plugin-loads.sh 的測試：PATH 前面放一支假的 `claude`，吐指定的 JSON，真的跑那支。七項：
#   1. enabled、沒 errors → 退 0，印 OK
#   2. 停用（enabled: false）→ 退 1，印「停用」（舊版會印 OK）
#   3. 帶 errors（載入失敗）→ 退 1，印錯誤內容
#   4. `claude` 執行失敗 → 退 1，印「無法驗證」（舊版會當成沒裝、退 0）
#   5. 輸出不是 JSON 清單 → 退 1，印「無法驗證」
#   6. 只有 `@synced` 那筆被蓋掉的複本 → 當成沒裝，退 0
#   7. 沒有 `claude` 指令 → 跳過，退 0
set -e
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAIL=0
ok()  { echo "  ✔ $1"; }
bad() { echo "  ✘ $1"; FAIL=1; }
BIN="$TMP/bin"; mkdir -p "$BIN"
fake() {  # $1 要吐的 stdout；$2 退出碼（預設 0）
  printf '%s' "$1" > "$TMP/out"
  printf '#!/bin/sh\ncat "%s"\necho "fake stderr" >&2\nexit %s\n' "$TMP/out" "${2:-0}" > "$BIN/claude"
  chmod +x "$BIN/claude"
}
run() { RC=0; OUT="$(PATH="$BIN:/usr/bin:/bin" sh "$ROOT/tools/check-plugin-loads.sh" 2>&1)" || RC=$?; }

fake '[{"id":"cch-lite@cch-lite","scope":"managed","version":"9.9.9","enabled":true}]'
run; [ $RC = 0 ] && echo "$OUT" | grep -q "PLUGIN_LOADS OK" && ok "enabled → OK" || bad "enabled：$RC $OUT"

fake '[{"id":"cch-lite@cch-lite","scope":"managed","version":"9.9.9","enabled":false}]'
run; [ $RC = 1 ] && echo "$OUT" | grep -q "停用" && ok "停用 → FAIL" || bad "停用：$RC $OUT"

fake '[{"id":"cch-lite@cch-lite","scope":"user","enabled":false,"errors":["Duplicate hooks file detected"]}]'
run; [ $RC = 1 ] && echo "$OUT" | grep -q "Duplicate hooks" && ok "載入失敗 → FAIL 並印錯誤" || bad "載入失敗：$RC $OUT"

fake '' 1
run; [ $RC = 1 ] && echo "$OUT" | grep -q "無法驗證" && ok "claude 執行失敗 → FAIL" || bad "執行失敗：$RC $OUT"

fake 'not json'
run; [ $RC = 1 ] && echo "$OUT" | grep -q "無法驗證" && ok "輸出不是 JSON → FAIL" || bad "不是 JSON：$RC $OUT"

fake '[{"id":"cch-lite@synced","scope":"synced","enabled":false,"errors":["ignored: plugin is locked by managed settings"]}]'
run; [ $RC = 0 ] && echo "$OUT" | grep -q "跳過" && ok "只有 @synced 複本 → 當成沒裝" || bad "synced：$RC $OUT"

rm -f "$BIN/claude"
run; [ $RC = 0 ] && echo "$OUT" | grep -q "沒有 claude 指令" && ok "沒有 claude → 跳過" || bad "沒有 claude：$RC $OUT"

[ "$FAIL" = 0 ] && echo "PLUGIN_LOADS_TEST OK（7 項）" || { echo "PLUGIN_LOADS_TEST FAIL"; exit 1; }
