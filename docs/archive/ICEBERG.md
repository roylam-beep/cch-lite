# ICEBERG — 從 BACKLOG 逐出的項目

BACKLOG 滿載時整行搬進來，**不改寫**，加一字理由：
`done`（已做）／`stale`（過期）／`absorbed`（被別的改動吸收）／`deferred`（還想做，沒排到）。

**撈回規則**：只有 `deferred` 與 `stale` 可以撈回 BACKLOG，且要重寫成當下仍成立的一行。
`done` 與 `absorbed` 不撈回。

| # | 一行 | 理由 | 逐出日 |
|---|---|---|---|
| 8 | `hooks/guard-bash.mjs` 展不開變數：`rm -rf $T`（$T 在 scratchpad）被 fail-closed 誤擋 | done | 2026-11-01 |
| 9 | `.claude/**` 被當敏感路徑擋 Edit，連 repo 層也擋，逼 agent 改用 python 寫入＝完全繞過守衛 | done | 2026-11-01 |
| 20 | `cc-setup.md` 沒寫 `.claude/` 被 `.gitignore` 排除時怎麼辦；測試 repo 安裝靠 agent 臨場 `git add -f` 才進版控 | done | 2026-11-06 |
| 21 | `test/test_skills.py` 只掃 `commands/cc-*.md`，`commands/html-explain.md` 不受任何契約檢查 | absorbed | 2026-11-10 |
| 40 | `tools/check-plugin-sync.sh` 輸出 `$VER｜$WHERE` 被截斷成亂碼，致 `test/plugin-sync.test.sh` 3/8 項失敗，待修 | done | 2026-12-09 |
| 37 | `antigravity/hooks/guard-bash.mjs` 與 `hooks/guard-bash.mjs` 判斷邏輯重複約 1,100 行，改一邊另一邊不跟；併成一份 | done | 2026-11-28 |
| 38 | `antigravity/skills/` 從 0.7.18 改寫，已落後 `commands/`（cc-root 差 87 行）；定怎麼跟版 | done | 2026-11-28 |
