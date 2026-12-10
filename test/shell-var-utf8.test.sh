#!/bin/sh
# 防什麼：`$VAR` 後面直接接全形字元（`$VER｜`、`$DST（`）。macOS 的 /bin/sh（bash 3.2）在 UTF-8 語系下
# 會把全形字的前幾個位元組當成變數名的一部分，變數被吃掉、印出亂碼（BACKLOG #40，2026-12-10 實測
# LC_ALL=en_US.UTF-8 重現；LC_ALL=C 不會）。寫成 `${VAR}` 就沒事。掃所有受版控的 .sh，註解行不算。
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"
HIT="$(git ls-files '*.sh' | xargs perl -ne 'print "$ARGV:$.: $_" if !/^\s*#/ && /\$[A-Za-z_][A-Za-z0-9_]*[\x80-\xff]/; close ARGV if eof')"
if [ -n "$HIT" ]; then
  echo "SHELL_VAR_UTF8_TEST FAIL：變數後面直接接非 ASCII 字元，改成 \${VAR}："
  printf '%s\n' "$HIT"
  exit 1
fi
echo "SHELL_VAR_UTF8_TEST OK"
