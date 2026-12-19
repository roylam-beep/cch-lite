#!/bin/sh
# 裝著的 plugin 真的載入成功了嗎？
#
# 為什麼需要這支：`claude plugin validate --strict` **驗不出載入期的錯誤**。
# 實測（2026-09-04）：`plugin.json` 宣告 `"hooks": "./hooks/hooks.json"` 時 validate 全綠，
# 但 `hooks/hooks.json` 是標準路徑、runtime 會自動載入，再宣告一次＝
# `Duplicate hooks file detected` → **整個 plugin failed to load**，四個 hook 全部沒跑，
# 而且除了 `claude plugin list` 之外沒有任何地方看得出來。
# 這個 bug 活了一輪才被第二個 repo 的 doctor 抓到。
#
# 讀 `claude plugin list --json`（2026-12-19 實測欄位：id、scope、version、enabled、errors），不 grep 文字：
# 舊版只找 `failed to load` 字樣，停用（disabled）會被當成 OK、`claude` 執行失敗會被當成「沒裝」，
# 兩種都退 0——hook 根本沒跑，快閘照樣綠（2026-12-19 外部審查實測）。
# 只有「有一筆 enabled、沒有一筆帶 errors」才算 OK。`<名>@synced` 那筆是 claude.ai 同步來、
# 被本機設定蓋掉的複本，不算（它的 errors 是「ignored: locked by managed settings」，不是載入失敗）。
#
# 沒有 `claude` 指令就跳過（CI 本來就沒有），退 0；有 `claude` 但讀不出清單＝無法驗證，退 1。
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
command -v claude >/dev/null 2>&1 || { echo "PLUGIN_LOADS 跳過（沒有 claude 指令，CI 本來就沒有）"; exit 0; }
ERR="$(mktemp)"; trap 'rm -f "$ERR"' EXIT
JSON="$(claude plugin list --json 2>"$ERR")" || {
  echo "PLUGIN_LOADS FAIL：\`claude plugin list --json\` 執行失敗，無法驗證載入狀態"
  head -5 "$ERR"; exit 1; }
RC=0
for PJ in "$ROOT/.claude-plugin/plugin.json" "$ROOT"/plugins/*/.claude-plugin/plugin.json; do
  [ -f "$PJ" ] || continue
  NAME="$(sed -n 's/.*"name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$PJ" | head -1)"
  MSG="$(printf '%s' "$JSON" | python3 -c '
import json, sys
name = sys.argv[1]
try:
    rows = json.load(sys.stdin)
    assert isinstance(rows, list)
except Exception:
    print("FAIL：`claude plugin list --json` 的輸出不是預期的清單，無法驗證"); sys.exit(1)
mine = [r for r in rows if isinstance(r, dict) and str(r.get("id", "")).startswith(name + "@")
        and not str(r.get("id", "")).endswith("@synced")]
if not mine:
    print("SKIP"); sys.exit(0)
broken = [r for r in mine if r.get("errors")]
if broken:
    print("FAIL：%s 載入失敗——hook 與 command 全部沒生效" % name)
    for r in broken:
        print("  %s（%s）：%s" % (r.get("id"), r.get("scope"), "；".join(map(str, r["errors"]))))
    sys.exit(1)
on = [r for r in mine if r.get("enabled") is True]
if not on:
    print("FAIL：%s 有裝但停用（%s）——hook 沒在跑。要啟用：claude plugin enable %s" % (
        name, "、".join("%s %s" % (r.get("id"), r.get("scope")) for r in mine), mine[0].get("id")))
    sys.exit(1)
print("OK（%s enabled：%s）" % (name, "、".join("%s %s" % (r.get("scope"), r.get("version")) for r in on)))
' "$NAME")" || RC=1
  case "$MSG" in
    SKIP) echo "PLUGIN_LOADS 跳過（$NAME 沒裝在本機）" ;;
    *) printf 'PLUGIN_LOADS %s\n' "$MSG" ;;
  esac
done
exit $RC
