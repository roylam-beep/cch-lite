#!/bin/sh
# tools/skill-usage-count.py 的測試：用假的 HOME 造逐字稿，確認數的是「真的叫了」，不是「提到了」。
# 防什麼：/cc-map 的用量數字是併、刪判決的參考；把引用、子 agent、被截斷的行也算進去，數字會虛高好幾倍。
# 五項：手打算、自叫算、只是提到不算、subagents/ 不算、--args 才印參數（且把家目錄換成 ~）。
# 另守兩份逐字相同：antigravity/tools/ 那份是複本，/cc-map 兩版跑的要是同一支。
set -e
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
PY="$ROOT/tools/skill-usage-count.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAIL=0
ok()  { echo "  ✔ $1"; }
bad() { echo "  ✘ $1"; FAIL=1; }

P="$TMP/.claude/projects/demo"
mkdir -p "$P/subagents"
cat > "$P/a.jsonl" <<EOF
{"type":"user","message":{"content":"<command-name>/cch-lite:cc-map</command-name><command-args>$TMP/secret-client</command-args>"}}
{"type":"user","message":{"content":[{"type":"text","text":"<command-name>/cc-map</command-name><command-args></command-args>"}]}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"cch-lite:cc-gate"}}]}}
{"type":"user","message":{"content":"上次你叫了 <command-name>/cc-trim</command-name> 對吧，還有 \"Skill\" 工具"}}
{"type":"assistant","message":{"content":[{"type":"text","text":"我建議跑 /cc-trim，或用 \"Skill\" 叫 cc-root"}]}}
這一行不是 JSON，裡面有 "Skill" 和 <command-name>/cc-close</command-name>
EOF
cat > "$P/subagents/b.jsonl" <<'EOF'
{"type":"user","message":{"content":"<command-name>/cc-map</command-name>"}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Skill","input":{"skill":"cc-gate"}}]}}
EOF

OUT="$(HOME="$TMP" python3 -I "$PY")"
echo "$OUT" | grep -q "^cc-map	手打 2	自叫 0$"  && ok "手打兩次（帶外掛前綴、content 是陣列）都算" || bad "手打沒數對：$OUT"
echo "$OUT" | grep -q "^cc-gate	手打 0	自叫 1$" && ok "模型叫 Skill 工具算自叫" || bad "自叫沒數對：$OUT"
echo "$OUT" | grep -Eq "cc-trim|cc-root|cc-close" && bad "只是提到、或壞掉的行被算進去：$OUT" || ok "只是提到、非 JSON 的行不算"
echo "$OUT" | grep -q "^掃 1 個逐字稿" && ok "subagents/ 底下的不掃" || bad "掃了 subagents/：$OUT"
echo "$OUT" | grep -q "secret-client" && bad "沒加 --args 卻印出參數" || {
  A="$(HOME="$TMP" python3 -I "$PY" --args cc-map)"
  echo "$A" | grep -q "1× ~/secret-client" && echo "$A" | grep -q "1× （空白）" && ! echo "$A" | grep -q "cc-gate" \
    && ok "--args 才印參數、家目錄換成 ~、指定名稱只列那支" || bad "--args 輸出不對：$A"
}
cmp -s "$PY" "$ROOT/antigravity/tools/skill-usage-count.py" \
  && ok "antigravity/tools/ 那份逐字相同" || bad "antigravity/tools/skill-usage-count.py 跟主版不同或不存在"
grep -q 'tools/skill-usage-count.py' "$ROOT/commands/cc-map.md" && ! grep -q "^import json" "$ROOT/commands/cc-map.md" \
  && ok "cc-map.md 叫的是這支，本文沒有第二份腳本" || bad "cc-map.md 沒指到這支，或本文又抄了一份"

[ "$FAIL" = 0 ] && echo "SKILL_USAGE_COUNT_TEST OK（7 項）" || { echo "SKILL_USAGE_COUNT_TEST FAIL"; exit 1; }
