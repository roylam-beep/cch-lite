#!/bin/sh
# 發布後跑（bump → push → `claude plugin update` → 重開 session 之後）：本機裝的 cch-lite 載入了沒、跟 repo 一致沒；
# Antigravity 那份（~/.gemini）在不在、跟 repo 一致沒。
# 不放進 run-all.sh：改了 tools/ 還沒 push 時，安裝的那份一定還是舊的，放進去只會把開發中的測試整包卡掉。
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
RC=0
echo "── plugin loads ──"
sh "$ROOT/tools/check-plugin-loads.sh" || RC=1
echo "── plugin sync ──"
sh "$ROOT/tools/check-plugin-sync.sh" || RC=1
echo "── Antigravity 版 ──"
sh "$ROOT/test/check-antigravity-installed.sh" || RC=1
[ $RC = 0 ] && echo "INSTALLED OK" || echo "INSTALLED FAIL（照上面印的指令更新，再重開 session）"
exit $RC
