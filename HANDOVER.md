基準：d20e12f @ 2026-12-20T23:04:15+08:00

# HANDOVER

## ① 狀態

Codex 全域仍為 v0.10.0，v0.10.1 只在本機候選區。下一輪只處理 #44，確認換工作區能否重建 Codex 套件。版本、測試與限制見 `docs/archive/rounds.md` 的 2026-12-20 Codex 紀錄。

沒有 `handovers/` 支線單。舊交接的 #23、#30 已由 `d384b92` 修正、`832f522` 結案，不再重開。原文保留於 `git show ae699db:HANDOVER.md`。本輪沒有變更 Claude 或 Antigravity 的待辦與實作。

## ② 工作區

- 收輪前 `main` 與本機 `origin/main` 同為 `d20e12f`，未查遠端即時狀態。本次只提交收輪文件，不推送。
- 收輪前 `README.md` 有 Codex 說明尚未提交。`git ls-files -- codex` 只有 `codex/global/AGENTS.md`，另有 63 個未追蹤檔案。`scratch/` 由 Git 忽略。請保留這些本機內容。
- 已啟用市集在 `codex/plugins/`。候選版外掛與選用規則在 `codex/preview/`，未驗證安裝後的名稱叫用及桌面操作。用 `codex --disable hooks plugin list -m cch-lite-local --json` 重查啟用版本。

## ③ 下一輪 kickoff

```text
【開工：#44 核對 Codex 版能否從 Git 重建】
先跑 git status -sb、git log --oneline -5、git ls-files -- codex、git ls-files -o --exclude-standard -- codex。
基準為 d20e12f，若已變動，以目前內容為準。先讀 BACKLOG.md、codex/AGENTS.md、codex/README.md。
比對 Git 與工作區是否都有正式市集、候選版、對應的全域約定及測試入口，保留既有修改。
完成條件：講清楚哪些檔案需要納入版控，從乾淨的本機副本執行 cd codex && python3 -B test_codex.py -v，
並確認全域版本與設定未變。無法從 Git 重建就列出缺件，保留 #44。
本交接不授權安裝、變更全域設定、推送或發布。不加 Hook，不改其他平台。
```
