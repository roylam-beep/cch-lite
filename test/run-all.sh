#!/bin/sh
# 本 repo 的快閘（commit 前跑這支）。任何一項紅就整支紅。
# 內容：plugin manifest 嚴格驗證、安裝檢查兩支工具的測試（實際比對本機安裝改到 test/check-installed.sh，發布後跑）、文件／死指標閘（含英文別名與可設定清單）、skill 契約、pre-commit、guard-bash 的單元測試。
set -e
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"
echo "── claude plugin validate --strict ──"
# 兩份 manifest 都要逐檔驗。`validate .` 在兩者都存在時只驗 marketplace，plugin.json 會被跳過。
if command -v claude >/dev/null 2>&1; then
  claude plugin validate .claude-plugin/plugin.json --strict
  claude plugin validate .claude-plugin/marketplace.json --strict
else
  echo "PLUGIN_VALIDATE 跳過（沒有 claude 指令，CI 本來就沒有）"
fi
# 本機裝的那份是否載入、是否跟上 repo（tools/check-plugin-loads.sh、check-plugin-sync.sh）不在這裡跑：
# 改了 hooks/ 還沒 push 時它必紅（兩層都從 GitHub 裝，push 後才 update 得到），會把後面的測試整包卡掉。
# 發布後跑 `sh test/check-installed.sh`（README「改了 hook 要 bump」）。這裡只跑那兩支工具自己的測試。
echo "── plugin loads／sync 工具測試 ──"
out=$(sh test/plugin-loads.test.sh 2>&1) || { echo "$out"; exit 1; }
echo "$out" | tail -1
out=$(sh test/plugin-sync.test.sh 2>&1) || { echo "$out"; exit 1; }
echo "$out" | tail -1
out=$(sh test/antigravity-installed.test.sh 2>&1) || { echo "$out"; exit 1; }
echo "$out" | tail -1
echo "── shell 變數緊貼全形字 ──"
sh test/shell-var-utf8.test.sh
echo "── check_docs ──"
python3 tools/check_docs.py .
echo "── check_docs 別名與設定 ──"
sh test/check-docs-config.test.sh
echo "── check_docs（Antigravity 版）──"
python3 antigravity/tools/check_docs.py .
CHECK_DOCS_PY="$ROOT/antigravity/tools/check_docs.py" sh test/check-docs-config.test.sh
echo "── Antigravity skill 跟版（只警告）──"
sh test/antigravity-sync.test.sh
echo "── test_skills ──"
python3 test/test_skills.py
sh test/test-skills-hash.test.sh
echo "── skill-usage-count（/cc-map 的用量腳本）──"
out=$(sh test/skill-usage-count.test.sh 2>&1) || { echo "$out"; exit 1; }
echo "$out" | tail -1
echo "── install-hooks／cc-setup 指令 ──"
sh test/install-hooks.test.sh
sh test/cc-setup-cmd.test.sh
sh test/cc-setup-gitignore.test.sh
echo "── pre-commit ──"
sh test/pre-commit.test.sh
echo "── harness workflow ──"
sh test/harness-workflow.test.sh
echo "── marketplace-repo ──"
out=$(sh test/marketplace-repo.test.sh 2>&1) || { echo "$out"; exit 1; }
echo "$out" | tail -1
echo "── guard-bash ──"
out=$(node test/guard-bash.test.mjs 2>&1) || { echo "$out"; exit 1; }
echo "$out" | grep -E "(tests|pass|fail) [0-9]"
echo "── guard-bash（Antigravity 版的輸出契約）──"
out=$(node test/guard-bash-antigravity.test.mjs 2>&1) || { echo "$out"; exit 1; }
echo "$out" | grep -E "(tests|pass|fail) [0-9]"
echo "ALL GREEN"
