#!/bin/sh
# 防什麼：Antigravity 版裝在 ~/.gemini/config/plugins/cch-lite/，沒有版控也沒有更新指令；
# 12-17 那個資料夾被整個清空，兩天沒人發現（BACKLOG #41）。發布後跟 check-installed.sh 一起跑。
# 沒有 ~/.gemini（這台沒裝 Antigravity、CI）→ 跳過，退 0；有 ~/.gemini 但外掛不在、或跟 repo 不同 → 紅。
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
DST="$HOME/.gemini/config/plugins/cch-lite"
FIX="rsync -a --delete --exclude .DS_Store \"$ROOT/antigravity/\" \"$DST/\""
[ -d "$HOME/.gemini" ] || { echo "AGY_INSTALLED 跳過（這台沒有 ~/.gemini）"; exit 0; }
if [ ! -d "$DST" ]; then
  echo "AGY_INSTALLED FAIL：$DST 不存在——Antigravity 裡沒有 cch-lite（保護與 cc-* 都沒有）"
  echo "→ $FIX"; echo "  然後在 Antigravity 開新對話"; exit 1
fi
DIFF="$(diff -rq -x .DS_Store "$ROOT/antigravity" "$DST" 2>&1)"
if [ -n "$DIFF" ]; then
  echo "AGY_INSTALLED FAIL：裝著的 Antigravity 版跟 repo 不一致"
  printf '%s\n' "$DIFF" | head -10
  echo "→ $FIX"; echo "  然後在 Antigravity 開新對話"; exit 1
fi
echo "AGY_INSTALLED OK（$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$DST/plugin.json")，與 repo 一致）"
