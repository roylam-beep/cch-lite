# BACKLOG — 範圍外發現，一件一行

任何 session 都能直接加一行並當輪 commit——這不是收輪專屬的檔。
一行要能自己站住：**做什麼＋在哪個檔＋為什麼**，讀的人不需要回頭找對話。一行 ≤120 字。

**放哪一節只問一句**：不做的話，會有東西壞掉、不安全，或有人被錯的文件誤導嗎？會＝必做，不會＝加分。
加分的項目後來發現會出事，就整行移到必做（編號不變）。

**結案直接刪那一行**，commit 訊息寫編號與結果（例：`fix: … (#12 done)`、`chore(backlog): drop #15，<理由>`）。
不另留歸檔檔；查舊項目用 `git log --grep '#12'`。

下一個編號：51

`tools/check_docs.py` 守：行長、編號不重複、編號不准 ≥「下一個編號」（加一條就把它 +1，舊號永不重用）。
日期欄超過 30 天會印 ⚠️（`BACKLOG_STALE_DAYS` 可改）：必做就排進下一輪，加分就考慮刪掉。

## 必做

bug、安全漏洞、檢查本身壞了、文件寫錯。不設上限，**不准因為多就不記或刪掉**；
提醒門檻 8 條（超過只警告，代表該排一輪專門清）。

| # | 一行 | 日期 |
|---|---|---|
| 35 | guard-bash：`rm $X /x` 的 `$X` 來自環境（同條指令沒設）照放行，可能是 -rf；要不要改成問待使用者定 | 2026-11-21 |
| 36 | #34 經 /cc-root 實跑：根因是拿 CLI 文字推載入來源；改 README 前先讓 guard-bash 印 CLAUDE_PLUGIN_ROOT 實測 | 2026-11-28 |
| 39 | 實測 Antigravity 收到 `force_ask` 是否真的跳確認框（跑 `git commit --amend`），結果記進 decisions | 2026-11-28 |
| 41 | `~/.gemini/config/plugins/` 12-17 被清空，Antigravity 版兩天沒裝沒人發現；查原因（檢查已加進 check-installed.sh） | 2026-12-19 |
| 43 | 13 支 description 有沒加引號的 `EN: `，嚴格 YAML 會解析失敗（quick_validate 實測）；查 Antigravity 讀不讀得到 | 2026-12-20 |
| 44 | 核對 `codex/` 版控範圍並驗證可重建性。目前只追蹤全域約定副本，乾淨工作區缺少外掛與測試。 | 2026-12-20 |
| 45 | `test/test_skills.py:128` docstring 還寫「孤兒檔 ≥2 次把全體斷言加回」，decisions 12-20 已改成只鎖出事那支；對齊 | 2026-12-20 |
| 46 | `/cc-close` ③ 沒有 `handovers/` 就整檔覆寫 `HANDOVER.md`，兩個 session 同日收輪會蓋掉對方交接（12-20 手動保留） | 2026-12-20 |

## 加分

現在能用，做了更好。上限 10 條；滿了先刪最舊的一行（commit 寫 `drop #N`）再加。

| # | 一行 | 日期 |
|---|---|---|
| 42 | evals/ 用預設 3 次跑出基準；cc-explain 兩次小偏差、cc-trim「trim 一下」沒叫到，看要不要改 skill（decisions 12-20） | 2026-12-20 |
| 47 | `cc-skill-audit` 說可審工具定義與腳本，〈找到那支〉卻只收 `SKILL.md` 資料夾或單檔 `.md`，純工具只能貼上 | 2026-12-20 |
| 48 | `commands/cc-map.md:141` 講 eval 的那句沒跟上 `cc-skill-audit.md` 加的「也可用 `claude plugin eval`」 | 2026-12-20 |
| 49 | `tools/skill-usage-count.py` 加「使用者前一句有沒有開口」欄；12-20 用臨時腳本量鎖 cc-setup 的依據，沒留檔 | 2026-12-20 |
| 50 | claude.ai 同步來的 `skill-auditor` 跟 `cc-skill-audit`／`cc-map` 搶同一句話（/cc-map 12-20）；要使用者到 claude.ai 停用 | 2026-12-20 |
