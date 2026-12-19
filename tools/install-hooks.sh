#!/bin/sh
# 把 templates/hooks/ 底下的 git hook 裝進當前 repo 的 .git/hooks/。
# 用複本不用 symlink（原則 5）；已存在且內容相同就跳過；
# 內容不同則先備份成 `<名>.bak`（已有 .bak 就改 `<名>.bak.<時間戳>`，再撞就加 `.1`、`.2`…，不蓋舊備份）
# 並印出備份路徑，再覆寫。
# 只寫進當前 repo（工作樹或 git 目錄底下）：`core.hooksPath` 指到 repo 外（多個 repo 共用的 hook 目錄）時
# 只回報、不寫，免得改到別的專案（2026-12-19 外部審查實測 git 會回傳那個外部路徑）。
# 內容相同但沒有執行權限的，補上權限（git 會靜默跳過不可執行的 hook，等於沒裝）。
set -e
SRC="${CLAUDE_PLUGIN_ROOT:-$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)}/templates/hooks"
ROOT="$(git rev-parse --show-toplevel)"
DST="$(git rev-parse --git-path hooks)"
real() { python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$1"; }
RDST="$(real "$DST")"; RTOP="$(real "$ROOT")"; RGIT="$(real "$(git rev-parse --git-common-dir)")"
case "$RDST/" in
  "$RTOP"/*|"$RGIT"/*) ;;
  *) echo "⚠ 沒裝 git hook：hook 目錄 $RDST 在這個 repo 外面（core.hooksPath＝$(git config core.hooksPath || echo 未設)），"
     echo "  可能是好幾個 repo 共用的，不替你改。要裝就自己把 $SRC 底下的檔複製過去，或先 \`git config --unset core.hooksPath\`。"
     exit 0 ;;
esac
mkdir -p "$DST"
for f in "$SRC"/*; do
  n="$(basename "$f")"
  if [ -f "$DST/$n" ] && cmp -s "$f" "$DST/$n"; then
    if [ -x "$DST/$n" ]; then echo "= $n 已是最新"; else chmod +x "$DST/$n" && echo "→ $n 內容是最新，補上執行權限"; fi
    continue
  fi
  if [ -f "$DST/$n" ]; then
    B="$DST/$n.bak"
    if [ -e "$B" ]; then
      B="$DST/$n.bak.$(date +%Y%m%d%H%M%S)"; I=0; T="$B"
      while [ -e "$T" ]; do I=$((I+1)); T="$B.$I"; done; B="$T"
    fi
    cp "$DST/$n" "$B" || { echo "✘ $n 備份到 $B 失敗，不覆寫"; exit 1; }
    echo "⚠ $n 內容不同，已備份到 $B"
  fi
  rm -f "$DST/$n"  # 原本是 symlink 時換掉連結本身，不寫穿到連結指向的檔
  cp "$f" "$DST/$n" && chmod +x "$DST/$n" && echo "→ 裝上 $n"
done
echo "裝在 ${DST}（不進版控；真身在 ${SRC}）"
