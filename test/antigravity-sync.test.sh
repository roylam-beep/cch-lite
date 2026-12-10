#!/bin/sh
# 防什麼：主版 commands/<n>.md 改了，antigravity/skills/<n>/SKILL.md 沒跟，悄悄落後（BACKLOG #38：
# 0.7.18 匯入後兩週落後 7–86 行沒人發現）。只印警告、不擋 commit（2026-12-10 使用者拍板）。
#
# 記錄檔 test/antigravity-synced.txt 一行一支：`<名稱> <主版 cksum>`＝Antigravity 那支最後對齊的是主版哪個內容。
# 放在 test/ 而不是 antigravity/：那包會 rsync 到安裝處，記錄檔不該跟過去。
# 補齊某支之後跑 `sh test/antigravity-sync.test.sh --record <名稱>…`（不帶名稱＝全部）更新記錄。
# 紅的只有記錄檔本身壞掉：記了不存在的 skill（死指標）。
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
REC="$ROOT/test/antigravity-synced.txt"
sum() { cksum < "$ROOT/commands/$1.md" | cut -d' ' -f1; }

if [ "$1" = "--record" ]; then
  shift
  [ $# -gt 0 ] || set -- $(cd "$ROOT/antigravity/skills" && ls)
  touch "$REC"
  for n in "$@"; do
    [ -f "$ROOT/commands/$n.md" ] && [ -f "$ROOT/antigravity/skills/$n/SKILL.md" ] ||
      { echo "✘ ${n}：主版或 Antigravity 版不存在，不記"; exit 1; }
    grep -v "^$n " "$REC" > "$REC.tmp"; echo "$n $(sum "$n")" >> "$REC.tmp"
    sort "$REC.tmp" > "$REC"; rm -f "$REC.tmp"
    echo "→ 記下 $n 已對齊主版"
  done
  exit 0
fi

[ -f "$REC" ] || { echo "ANTIGRAVITY_SYNC FAIL：沒有 test/antigravity-synced.txt"; exit 1; }
RC=0; LAG=""
while read -r n s; do
  [ -n "$n" ] || continue
  if [ ! -f "$ROOT/commands/$n.md" ] || [ ! -f "$ROOT/antigravity/skills/$n/SKILL.md" ]; then
    echo "ANTIGRAVITY_SYNC FAIL：記錄檔記了 ${n}，但主版或 Antigravity 版不存在"; RC=1; continue
  fi
  [ "$(sum "$n")" = "$s" ] || LAG="$LAG $n"
done < "$REC"
for d in "$ROOT"/antigravity/skills/*/; do
  n="$(basename "$d")"
  grep -q "^$n " "$REC" || LAG="$LAG ${n}(沒記錄)"
done
[ $RC -eq 0 ] || exit 1
if [ -n "$LAG" ]; then
  echo "ANTIGRAVITY_SYNC ⚠ 主版改過、Antigravity 版還沒跟：$LAG"
  echo "  補完那支後跑：sh test/antigravity-sync.test.sh --record <名稱>"
else
  echo "ANTIGRAVITY_SYNC OK（$(grep -c . "$REC") 支都對齊主版）"
fi
