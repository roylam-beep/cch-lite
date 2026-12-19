# cch-lite

Claude Code 專用的**輕量**開發治理層（harness）：skill 家族、hook、閘、安裝器，包成一個 plugin。
開發、SEO、行銷 repo 通用；流程要快，多留空間給模型自己發揮。
目標一句話：**任何 repo 裝上它，開發流程長得一樣，而且每條規則都說得出它防的是哪個失敗。**

前身是 `roylam-beep/cc-harness`（凍結在 0.5.2，歷史與 review 都留在那裡）。2026-10-29 拆出：
不帶規格總表與工單層，規劃用 Claude Code 內建 plan mode，驗收照 plan 在背景跑。
派工曾另成 `roylam-beep/rr-dispatcher`，2026-11-29 起停用、帳號層已移除。

## 目錄

```
.claude-plugin/plugin.json      plugin 宣告（version 是快取的 key，見「改了要 bump」）
.claude-plugin/marketplace.json marketplace 宣告（GitHub 或本機目錄都從這裡裝）
commands/cc-*.md                skill 家族（**唯一一份**，帳號層已清空）
agents/reviewer.md              唯讀審查子 agent（`cch-lite:reviewer`），/cc-gate 派它
hooks/hooks.json                plugin 掛哪些 hook 以這檔為準
hooks/guard-bash.mjs            PreToolUse(Bash) 入口：不可逆指令與遠端寫入跳確認框，使用者按允許才跑（fail open）
hooks/guard-bash-core.mjs       上面那支的判斷核心；antigravity/hooks/ 有一份逐字複本
templates/                      /cch-lite:cc-setup 安裝進 repo 的骨架（複製，不 symlink）
tools/check_docs.py             文件水位與死指標六類判定（pre-commit 掛這支）
tools/install-hooks.sh          把 templates/hooks/ 裝進當前 repo 的 .git/hooks/
tools/check-plugin-loads.sh     plugin 真的載入了嗎（validate 驗不出載入期錯誤）
tools/check-plugin-sync.sh      跑著的 hook 是不是當前版本
tools/skill-usage-count.py      /cc-map 第 2 步數 skill 被叫幾次的腳本；antigravity/tools/ 有一份逐字複本
test/run-all.sh                 本 repo 的整包閘（只驗 repo 內容）
test/check-installed.sh         發布後驗本機安裝：載入了、跟 repo 一致
evals/                          讓模型實際做題的測試題（`claude plugin eval`；會花用量，不進 run-all.sh）
antigravity/                    Antigravity 版外掛的整包複本（見下方「Antigravity 版」），Claude Code 不讀它
docs/decisions.md
```

## Antigravity 版

`antigravity/` 是裝在 `~/.gemini/config/plugins/cch-lite/` 那份外掛的版控真身（目前版本看 `antigravity/plugin.json` 的 `version`，這裡不抄；2026-11-28 從 0.7.18 原樣匯入，12-10 補到跟主版一致）。
**以 repo 這份為準**：要改就改這裡，再同步過去；直接改安裝的那份，下次同步會被蓋掉。

```bash
diff -r antigravity ~/.gemini/config/plugins/cch-lite          # 兩邊一不一樣
rsync -a --delete antigravity/ ~/.gemini/config/plugins/cch-lite/   # repo → 安裝處
```

改完在 Antigravity 開新對話才算數。`sh test/check-installed.sh` 會比對這份在不在、跟 repo 一不一致（12-17 這個資料夾曾被整個清空，BACKLOG #41）。新機器除了複製資料夾還要不要另外啟用外掛：[需確認]。

### 防什麼

Antigravity 版只存在某一台機器的設定資料夾裡、沒有版控：改壞了退不回去，重新產生時修過的地方會整包消失。
`test/guard-bash-antigravity.test.mjs` 另外守兩條：兩份 `guard-bash-core.mjs` 逐字相同；hook 每次都要印出帶 `decision` 的答案（由來見 `docs/decisions.md`）。
主版 skill 改了、Antigravity 那支還沒跟：`sh test/antigravity-sync.test.sh` 印警告；補完跑 `sh test/antigravity-sync.test.sh --record <名稱>`。

## 安裝（別的機器、別人）

```bash
claude plugin marketplace add roylam-beep/cch-lite
claude plugin install cch-lite@cch-lite
```

裝完重開 session，在要用的 repo 打 `/cch-lite:cc-setup` 鋪骨架。前提：

- macOS 或 Linux（hook 用 POSIX `sh`），PATH 上有 `node`、`git`、`python3`（沒有 `python3` 時 pre-commit 會放行，CI 照跑）。
- 只支援 GitHub：CI 範本用 `gh` 或 GitHub MCP。
- 設了 `CLAUDE_CONFIG_DIR` 的話，hook 與 `check_docs.py` 會改讀那個目錄。

## 怎麼跑

```bash
sh test/run-all.sh                                  # 整包閘（push 前）；只驗 repo 內容
sh test/check-installed.sh                          # 發布後（push → plugin update）驗本機裝的那份：載入了、跟 repo 一致；Antigravity 那份也比
python3 tools/check_docs.py .                       # 快閘（已裝成 pre-commit）
sh tools/install-hooks.sh                           # 裝 git hook
claude plugin eval . --runs 1 --max-cost-usd 4 --no-publish   # 改了 commands/ 之後想看模型有沒有照做才跑：6 題，裝與不裝外掛各一次（2026-12-20 實跑約 1.2 美元；單次結果會抖，要比較就拿掉 --runs 1 用預設 3 次）
```

## 改了 command 通常就生效；改了 hook 要 bump

同一個 plugin 兩種行為（實測，見 `docs/decisions.md`）：

| 改了什麼 | 怎麼生效 |
|---|---|
| `commands/`、`templates/` 的本文 | 通常下一次呼叫就生效；同 session 已叫過的 skill 再叫仍可能是舊本文（2026-11-21 改完 cc-gate 後同 session 第一次叫也是舊的，原因未查）。要保證就重開 session |
| `commands/` **新增或刪除檔** | 同 hook：要 bump（清單從快取列，實測 2026-09-23） |
| `hooks/`、`tools/` | 見下方兩層：都要先 bump、push → `claude plugin update` → 重開 session |

兩層都從 GitHub 裝（2026-12-14 起；之前帳號層讀本機資料夾，見下方「帳號層不要登記本機資料夾」）：

| 層 | marketplace 來源 | 怎麼生效 |
|---|---|---|
| 帳號層 | 組織管理設定宣告 GitHub `roylam-beep/cch-lite`（`known_marketplaces.json` 標 `declaredByManagedSettings`；`installed_plugins.json` 的 scope 是 `managed`） | **先 bump、push**，再跑 `claude plugin marketplace update cch-lite` → `claude plugin update cch-lite@cch-lite --scope managed`（印「updated from 0.7.33 to 0.7.34 for scope managed. Restart to apply changes」），再重開 session。沒 push，拿到的還是舊的 |
| 專案層 | 該專案 `.claude/settings.json` 的 `extraKnownMarketplaces` 指向 GitHub `roylam-beep/cch-lite` | **先 push**，再在該專案目錄跑 `claude plugin update cch-lite@cch-lite --scope project`（印「updated from 0.7.11 to 0.7.14 … Restart to apply changes」），再重開 session。沒 push，這層拿到的還是舊的 |

原因：兩層的 marketplace 都是 GitHub，只會讀抓下來的副本，不看本機資料夾。
帳號層的 marketplace clone 在 `~/.claude/plugins/marketplaces/cch-lite`，`claude plugin list --json` 回報的 `installPath` 是 `~/.claude/plugins/cache/cch-lite/cch-lite/<version>`（2026-12-14 實測 0.7.34）。
hook 執行時的 `CLAUDE_PLUGIN_ROOT` 是不是就是這個 `installPath`，還沒在 session 裡實測（BACKLOG #36）。
`sh tools/check-plugin-sync.sh` 照 `installPath` 逐筆比對，哪一層的複本跟 repo 不一致就紅，並印出該跑的那一行。
它和 `check-plugin-loads.sh` 由 `sh test/check-installed.sh` 一起跑，**發布後**跑；不放進 `run-all.sh`，因為還沒 push 時必紅。
在本 repo 目錄裡不帶 `--scope` 只會更新專案層那份（`.claude/settings.json` 有啟用），帳號層不會動（實測 2026-11-06）。

**帳號層不要登記本機資料夾**：`~/.claude/settings.json` 的 `extraKnownMarketplaces` 若再寫 cch-lite 的 `directory` 來源，會跟組織管理設定的 GitHub 來源衝突，
`claude plugin list` 顯示「Marketplace cch-lite is added but ignored」、`cch-lite@cch-lite` 載入失敗，`claude plugin update` 回「Plugin not found」（2026-12-14 實際發生過）。
這時 claude.ai 同步來的 `cch-lite@synced` 會頂上，版本可能比 repo 舊。修法：拿掉那筆 `directory` 登記，再照上表帳號層那列更新。

## 規矩（本 repo 自己的，四條）

1. 不放憑證、真實帳號 ID、客戶名。
   所以本 repo **可以有 remote**——這是它跟 `~/.claude` 最大的差別。
2. 每支 skill、每道 gate、每條規則進來時寫一節 `## 防什麼`：一句話講它防的失敗。
   說不出來就不進。
   次數只當線索：看的是抓到什麼、使用者下一句，不單看叫了幾次——叫了幾次不等於有沒有用（`docs/decisions.md`）。
3. **欄位語意一律實測，不照文件或名稱推。** frontmatter 欄位、設定鍵、hook 事件，
   要先有一次可重現的實測（headless 跑一遍，或從 binary 讀出程式路徑）才准寫進規則。
   反例：`allowed-tools` 名字像白名單、官方 schema 也寫「Tools available to the model」，
   實測卻完全不收斂工具——照名字推就會做出一個假的閘。
4. **計畫先寫死新增行數上限，超過就停下來砍。** review-loop 沒設上限膨脹到 +2,534 行整條作廢；
   重做設 180 行，實際 +126（`docs/decisions.md` 2026-09-27）。

## 版控

`main` 單線，remote 是 `roylam-beep/cch-lite`（public）。
push 一律當輪問使用者，不延續上一輪的授權。
