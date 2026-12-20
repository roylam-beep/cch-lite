# rounds — 每輪做完了什麼，一輪一段，新的在上

歷史落點。**只寫已發生的事**：改了什麼、驗了什麼、綠或紅、沒跑就寫沒跑。
待辦不寫這裡（那是 `BACKLOG.md`），未完成的交接不寫這裡（那是 `handovers/`）。

## 2026-12-20｜Claude 側：對照 Codex 版補保護、`cc-skillqa` 改寫成 `cc-skill-audit`、`cc-setup` 上鎖（`84ee200`…`f898eea`，0.7.36 → 0.7.39）

- 範圍：只記同一個 session 的 commit——`84ee200`、`b1b905c`、`c25cb61`、`07f26f5`、`e3d8963`、`fc50733`、`d20e12f`、`f898eea`；同區間其他 session 的 commit 不在這段。另有帳號層 `~/.claude/CLAUDE.md` 加〈先沿用，保持簡單〉一節（`git -C ~/.claude show 79da185`）。
- `84ee200`：6 支 skill 各加一行保護、`/cc-map` 用量腳本搬到 `tools/skill-usage-count.py`、新增 `evals/` 6 題（0.7.36）。
- `c25cb61`～`fc50733`：`/cc-skillqa` 改名 `/cc-skill-audit`，以 Codex 版 `gpt-skill-audit` 為基礎改寫（0.7.39）。派 `/cc-gate` 兩輪：第一輪 2 條缺陷加幾處漏寫，修完第二輪 `passes with nothing to fix`。
- `d20e12f`、`f898eea`：`/cc-setup` 設 `disable-model-invocation: true`；裝上後同 session 用 Skill 工具試叫，被擋。
- 驗證：`sh test/run-all.sh` ALL GREEN、`claude plugin validate --strict` 通過；已 push 到 `f898eea`；本機兩份安裝更新到 0.7.39／0.7.39-agy.1，`sh test/check-installed.sh` 回 `INSTALLED OK`。
  沒跑：改寫後的 `claude plugin eval`（一次都沒重跑）、實際叫 `/cc-skill-audit`（含 `--score`、`--deep`）、使用者自己打 `/cch-lite:cc-setup`、Antigravity 實機。
- 檢討（決策見 `docs/decisions.md`〈skill 家族成員〉2026-12-20 的三條）：
  - C 改寫 `cc-skill-audit` 動手前沒先定行數上限（README 規矩 4 本來就有，是沒照做）：109 行 → 126 行，收輪退格後 124 行。
  - C 寫「某工具在這台機器跑不起來」之前要 `which -a`：PATH 上第一個 `python3` 沒有 PyYAML，`/usr/bin/python3` 有；`/cc-gate` 抓到才更正。
  - C 「模型叫了幾次」分不出是亂叫還是使用者用講的，要對使用者前一句；這次用臨時腳本量，沒留檔（BACKLOG #49）。

教訓升格：A 0／B 0／C 3｜退格 8

## 2026-12-20｜Codex v0.10.0 全域版與 v0.10.1 候選版（`main`，收輪前 `d20e12f`）

- 舊交接的 `e4690f3` 在本機無法解析，只記可核對的 Codex 工作。全域約定副本見 `cf34740`、`6597374`、`252372e`。同期 Claude 與 Antigravity 變更另計。
- v0.10.0 開發時已註冊市集曾自動更新，先還原 v0.9.3，再按明確授權安裝 v0.10.0。收輪回查全域仍啟用 v0.10.0，28 份外掛檔案與已測版本一致。候選版在 `codex/preview/`，未安裝，未改全域約定。
- v0.10.1 修正技能分工及 Python 選擇。Astra 在 15／65 個候選技能的兩組環境，未點名分別命中 95/95、47/47。整組規則衝突與逐支稽核各重測共 4 次，均選對。24 次稽核涵蓋 32 次目錄驗證，皆實際執行官方驗證器。
- 限制：隔離測試停用外掛載入，單打名稱兩組都只有 6/13，點名混合題均為 0/2。改用完整技能連結各 13/13、混合題各 2/2。全域 v0.10.0 相同的 7 支僅手動技能用名稱測得 7/7。未驗 v0.10.1 安裝後的名稱解析及桌面 GUI。
- 套件檢查 5/5，候選 ZIP 解壓後通過相同檢查。逐題報告與 ZIP 在本機 `scratch/cch-lite-codex-0.10.1-astra.md`、`scratch/cch-lite-codex-0.10.1.zip`。本次收輪重查套件、版本與檔案，沿用實測報告，未另跑模型或其他平台整包測試。
- A：市集隔離與分工原則見 `docs/decisions.md`〈Codex 版〉。B：`codex/test_codex.py` 已涵蓋自動選用名單與官方驗證器缺席時的處理。C：未註冊環境的名稱與完整連結須分開計分。

教訓升格：A 2／B 1／C 1｜退格 0

## 2026-11-06｜hook 精簡＋cc-trim 改名＋cc-skillcheck 去外部依賴（`5bf6ed8..` 0.7.1）

- `c40c7ee` 刪 `hooks/session-start.sh`、`hooks/plan-approved.mjs` 與測試；`guard-bash.mjs` 命中改印 `permissionDecision: "ask"`、exit 0。
- `63a4d88` `/cc-audit` → `/cc-trim`（`/cc-root` 定案，見 `docs/decisions.md` 〈skill 家族成員〉2026-11-06）。
- `e488624` `cc-skillcheck` 拿掉 SkillEvaluator／uvx 機器打分段，個資改 Grep＋讀檔兩步（另一 session 的 `/cc-root`，使用者在該 session 說「執行」）。
- 驗證：`main` 上 `sh test/run-all.sh` ALL GREEN（含 plugin sync）；已 push `5bf6ed8..e488624`。本機帳號層、另一個專案層、本 repo 專案層三份安裝都更新到 0.7.1。
- 檢討：
  - A `claude plugin update` 不帶 `--scope` 只更新當前目錄的專案層 → README〈改了 command 就生效〉表格。
  - C zsh 把行首 `=word` 當指令路徑展開（`echo =====` 報 not found）；BSD `grep -o` 在逐字稿長行上抓不到，改用 `python3 -I` 解析。
  - C 逐字稿只數 `<command-name>` 會漏掉經 Skill 工具叫起的次數（`cc-skillcheck` 分析時發現）。

教訓升格：A 1／B 0／C 2｜退格 1
