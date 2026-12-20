基準：ae52f70 @ 2026-12-20T23:43:08+08:00

# HANDOVER

## ① 狀態

**Claude 側**（本次收輪；做了什麼見 `docs/archive/rounds.md` 最上面那段）：repo 在 0.7.40，收輪時動了 `commands/cc-skill-audit.md` 本文，還沒 push，本機兩份安裝還是 0.7.39。沒有做到一半的工作。沒驗的三件：改寫後的 `/cc-skill-audit` 沒被實際叫過、`claude plugin eval` 沒重跑、使用者自己打 `/cch-lite:cc-setup` 沒試（模型叫它會被擋，已驗）。

**Codex 線**（另一個 session 在 `0f933d9` 收輪時寫的，以下兩段與 ③ 的 kickoff 是它的原文，沒改）：

Codex 全域仍為 v0.10.0，v0.10.1 只在本機候選區。下一輪只處理 #44，確認換工作區能否重建 Codex 套件。版本、測試與限制見 `docs/archive/rounds.md` 的 2026-12-20 Codex 紀錄。

沒有 `handovers/` 支線單。舊交接的 #23、#30 已由 `d384b92` 修正、`832f522` 結案，不再重開。原文保留於 `git show ae699db:HANDOVER.md`。本輪沒有變更 Claude 或 Antigravity 的待辦與實作。

## ② 工作區

- 分支 `main`。待推的 commit 用 `git log --oneline @{u}..HEAD` 看（本次收輪的 commit 沒 push）。
- 已安裝的版本用 `claude plugin list | grep -A3 'cch-lite@cch-lite'` 與 `grep '"version"' ~/.gemini/config/plugins/cch-lite/plugin.json` 重查；跟 repo 對不對得上跑 `sh test/check-installed.sh`。
- 收輪前 `README.md` 有 Codex 說明尚未提交。`git ls-files -- codex` 只有 `codex/global/AGENTS.md`，另有 63 個未追蹤檔案。`scratch/` 由 Git 忽略。請保留這些本機內容。
- 已啟用市集在 `codex/plugins/`。候選版外掛與選用規則在 `codex/preview/`，未驗證安裝後的名稱叫用及桌面操作。用 `codex --disable hooks plugin list -m cch-lite-local --json` 重查啟用版本。

## ③ 下一輪 kickoff

下一輪唯一目標仍是 Codex 線的 #44。Claude 側沒有排定目標，候選在 `BACKLOG.md`（#42、#43、#45–#50）。

```text
【開工：#44 核對 Codex 版能否從 Git 重建】
先跑 git status -sb、git log --oneline -5、git ls-files -- codex、git ls-files -o --exclude-standard -- codex。
基準為 d20e12f，若已變動，以目前內容為準。先讀 BACKLOG.md、codex/AGENTS.md、codex/README.md。
比對 Git 與工作區是否都有正式市集、候選版、對應的全域約定及測試入口，保留既有修改。
完成條件：講清楚哪些檔案需要納入版控，從乾淨的本機副本執行 cd codex && python3 -B test_codex.py -v，
並確認全域版本與設定未變。無法從 Git 重建就列出缺件，保留 #44。
本交接不授權安裝、變更全域設定、推送或發布。不加 Hook，不改其他平台。
```
