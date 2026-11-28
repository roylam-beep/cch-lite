# templates/ — `/cc-setup` 安裝時複製進 repo 的骨架

**這裡是骨架的 SSOT**（一條規則只能有一份）。`/cc-setup` 只複製，不重打字。
複製一律 per-repo 實體檔，**不 symlink**——symlink 讓「編輯本 repo」變成
「編輯所有 repo」，且斷鏈時不會報錯。

| 樣板 | 複製到 | 已存在時 |
|---|---|---|
| `AGENTS.md` | `<repo>/AGENTS.md` | 不動 |
| `BACKLOG.md` | `<repo>/BACKLOG.md` | 不動 |
| `handovers/README.md` | `<repo>/handovers/README.md` | 不動 |
| `docs/archive/rounds.md` | `<repo>/docs/archive/rounds.md` | 不動 |
| `docs/archive/ICEBERG.md` | `<repo>/docs/archive/ICEBERG.md` | 不動 |
| `.agents/rules/implementation.md` | 同路徑 | 不動 |
| `hooks/pre-commit` | `<repo>/.git/hooks/pre-commit` | 內容相同不動；不同則備份成 `.bak` 後覆寫 |
| `../tools/check_docs.py` | `<repo>/scripts/check_docs.py` | 不動 |
| `.github/workflows/harness.yml` | 同路徑 | 不動（ruleset 見 W4.5） |

`<…>` 是待填佔位。**建了空殼＝一筆待辦**：`/cc-setup` 收尾要明列，並寫進
`BACKLOG.md` 一行，不准靜默（`cc-setup/SKILL.md` W4.1）。
