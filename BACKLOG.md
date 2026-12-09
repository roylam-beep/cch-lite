# BACKLOG — 範圍外發現，一件一行

**上限 12 條。** 滿了就由收輪整行搬 `docs/archive/ICEBERG.md` ＋一字理由
（done／stale／absorbed／deferred），不改寫。**一行 ≤120 字、編號不重複**，都由
`tools/check_docs.py` 守（清單列與表格列都算）；日期超過 30 天會印 ⚠️，收輪時照著搬（理由 `stale`）。
**安全相關的發現不准因為滿了就不記**：先搬一條最舊的去 ICEBERG 騰位，再加。

任何 session 都能直接加一行並當輪 commit——這不是收輪專屬的檔。
一行要能自己站住：**做什麼＋在哪個檔＋為什麼**，讀的人不需要回頭找對話。

| # | 一行 | 日期 |
|---|---|---|
| 34 | 實測：帳號層 bump 後跑 update 照樣更新快取，同版才印「從資料夾讀」；README 生效表、check-plugin-sync 照此改正 | 2026-11-22 |
| 35 | guard-bash：`rm $X /x` 的 `$X` 來自環境（同條指令沒設）照放行，可能是 -rf；要不要改成問待使用者定 | 2026-11-21 |
| 36 | #34 經 /cc-root 實跑：根因是拿 CLI 文字推載入來源；改 README 前先讓 guard-bash 印 CLAUDE_PLUGIN_ROOT 實測 | 2026-11-28 |
| 37 | `antigravity/hooks/guard-bash.mjs` 與 `hooks/guard-bash.mjs` 判斷邏輯重複約 1,100 行，改一邊另一邊不跟；併成一份 | 2026-11-28 |
| 38 | `antigravity/skills/` 從 0.7.18 改寫，已落後 `commands/`（cc-root 差 87 行）；定怎麼跟版 | 2026-11-28 |
| 39 | 實測 Antigravity 收到 `force_ask` 是否真的跳確認框（跑 `git commit --amend`），結果記進 decisions | 2026-11-28 |
| 40 | `tools/check-plugin-sync.sh` 輸出 `$VER｜$WHERE` 被截斷成亂碼，致 `test/plugin-sync.test.sh` 3/8 項失敗，待修 | 2026-12-09 |
