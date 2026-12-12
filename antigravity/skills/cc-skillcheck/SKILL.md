---
name: cc-skillcheck
description: 審 skill 專用（audit／review／審／分析 skill 都走這支）。給一支：SkillEvaluator 的 9 項評分由 agent 自己打（不用 API）＋個資掃描＋跟別支的關係（搶觸發、規則矛盾、轉介接不接得上）＋跟帳號與 repo 規則打不打架＋過去實際怎麼被叫。給 all、目錄或「全 repo 的 skill」：整批只查 skill 之間與對外部規則的關係，不打分。唯讀，只回報不改。EN: audit one skill, score a skill, audit all skills, do my skills overlap or conflict, how is it actually used
---

審使用者指定的對象（名稱、路徑，或整批）。先看字面，不猜：

- **空白**：回一句「要審哪支？給名稱或路徑；要整批給 `all`」然後停，不自己挑。
- **`all`、`plugin:<外掛名>`、一個底下有多支 skill 的目錄，或寫明「全部／全 repo／所有」skill**：走〈整批〉。
- **其餘**（一個名稱，或一支的路徑）：走〈單支〉第 0–5 步。

# 單支

## 0. 找到那支

給的是路徑：直接用（資料夾要含 `SKILL.md`；單檔 `.md` 也收）。
給的是名稱：去掉 `外掛名:` 前綴（`cch-lite:cc-gate` → `cc-gate`），用 `run_command` 找：

```bash
n=<名稱>
find . .agents/skills ~/.gemini/config/skills ~/.gemini/config/plugins ~/.gemini/antigravity/builtin/skills ~/.claude/skills ~/.claude/plugins/cache \
  \( -path "*/$n/SKILL.md" -o -path "*/commands/$n.md" \) -not -path '*/node_modules/*' 2>/dev/null
```

多個結果：當前 repo 裡的優先；其餘是同一支的多個版本，Claude Code 快取那邊取 `~/.claude/plugins/installed_plugins.json`
裡該外掛 `installPath` 底下那份，其他取最新修改或版本號最大的那份；
是不同來源／外掛的同名 skill 就列出來問使用者，停。找不到就照實說，停。
回報第一行寫實際審的檔案路徑。

## 1. 九項評分（由你／agent 自己打，不用 API）

評分標準取自 SkillEvaluator 的 `rubric-eval`（原本要付費 API 當評審，這裡由你當評審）。
讀完整支 skill（含同資料夾的 `scripts/`、`references/`），每項 0–10 分，**7 分以上算過**：

| 權重 | 項目 | 看什麼 |
|---|---|---|
| 3 | 描述清楚 | description 具體，講得出**什麼時候**該用 |
| 3 | 步驟好跟 | 指示有明確動作，照著做不用猜 |
| 3 | 例子 | 例子有用，且涵蓋使用者多種講法 |
| 3 | 觸發模擬 | 自己寫 5 句**該**觸發、3 句**不該**觸發的使用者講法，逐句判 description 會不會接對 |
| 3 | 流程完整 | 從頭到尾哪一步之後會不知道下一步做什麼 |
| 2 | 資訊齊全 | 目的、腳本、參數、前提（要 `gh`、MCP、外部 CLI 卻沒寫＝扣） |
| 2 | 範圍明確 | 邊界清楚，不太寬也不太窄 |
| 2 | 錯誤處理 | 寫到的錯誤情境真實、解法可用，不是套話 |
| 1 | 語氣格式 | 一致、專業 |

總分＝加權平均 ×10；**60 分以上且每項都 ≥7** 才算通過。每項評語要指出 skill 裡的行號或原句，
說不出依據就不給低分。觸發模擬那 8 句要寫進報告。

## 2. 個資

整支 skill（含同資料夾的 `scripts/`、`references/`）分兩步查：

1. **Grep 掃格式**：email、帶使用者名稱的家目錄（`/Users/<名>/`、`/home/<名>/`）、電話號碼、
   金鑰樣式（`sk-`、`AKIA`、`AIza`、`Bearer `、`api_key=`）。
2. **讀一遍找名稱**：客戶名、品牌名、真實人名、廣告帳號 ID。格式掃不到這類，要靠讀。

命中逐條列 `行號＋原文片段`。輸出的「個資」欄只照這兩步的結果填；讀檔時看到人名或客戶名卻填「通過」＝這段沒做完。

## 3. 跟別支的關係

1. **搶觸發**：拿這支的 description 跟本 session `<skills>` 清單裡其他 skill 比。清單上只有名稱、沒附說明的，
   用第 0 步的 `find` 讀它的 frontmatter。只抓**同一句使用者的話，兩支都會接**；用途相近但觸發句分得開的不算。
2. **點名的鄰居**：grep 本文點名的其他 skill 或 agent（`/名稱`、`外掛:名稱`、`subagent_type`、
   「交給」「改用」「走」「用 X」「不負責」），只讀被點名的那幾支，逐個對：
   - **轉介對象在不在**：當前 repo、`.agents/skills`、`~/.gemini/config/skills`、`~/.gemini/config/plugins`、`~/.claude/skills`、session 清單都找不到才算懸空。
     只在別的專案 `.agents/skills/` 或 `.claude/skills/` 裡找得到的寫「只在那個專案能用」，不算懸空。
   - **對方接不接**：對方的 description 真的接這件事，不是也寫「不負責」。
   - **交接對不對得上**：本支寫出或讀取的檔名、欄位，跟對方讀寫的一致。
   - **做法矛盾**：一邊先問、一邊直接做；一邊唯讀、一邊寫入；同一件事兩邊順序相反。

## 4. 跟外部規則打不打架

外部規則＝本 session 載入的全域規則與當前 repo 的 `AGENTS.md`／`GEMINI.md`／`CLAUDE.md`／`.agents/rules/**`／`.claude/rules/**`
（找得到哪些就對哪些）。逐題對：

1. 不可逆或對外的事（刪除、push、發布、寫真實客戶資料）有沒有先取授權。
2. 什麼時候先問、什麼時候直接做。
3. commit 與 push 的做法。
4. 輸出格式：規則檔禁的寫法（例：內部代號、比較表、行數上限）。
5. 會不會寫到 `~/.gemini/config/**`、`~/.claude/**` 等帳號層路徑。

再查本文指定的 `subagent_type`、工具、腳本、MCP 存不存在（工具看 session 清單，腳本用 `find`）。

判法：規則檔明文讓 skill 自訂的（例：「skill 自己定了提問數就照它」）不算衝突。授權、憑證、不可逆這幾條有差一律報。
其餘有差就寫**哪一邊該改**：skill 錯了寫 skill 行號；規則檔過時寫「交 `/cc-root`」。沒有就寫一行「無」。

## 5. 實際怎麼被叫

寫的人想的用法，跟使用者實際打的字常常對不上；這一步拿本機逐字稿對。

```bash
n=<名稱>
# Antigravity 逐字稿中提到 /<名稱> 或該 skill 的紀錄
grep -rhoE "(/$n\b|\"$n\")" ~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl 2>/dev/null | wc -l
# 若同時有 Claude Code 逐字稿也可一併對照
grep -rhoE "$n</command-name>[^<]{0,40}<command-args>[^<]{0,120}" ~/.claude/projects --include='*.jsonl' 2>/dev/null \
  | sed 's/.*<command-args>//' | sort | uniq -c | sort -rn | head -30
grep -rhoE "$n</command-name>" ~/.claude/projects --include='*.jsonl' 2>/dev/null | wc -l
grep -rhoE "\"skill\": ?\"[^\"]*$n\"" ~/.claude/projects --include='*.jsonl' 2>/dev/null | wc -l
```

續接的 session 會重複計，次數只看相對大小；夾著指令字串的雜訊行略過。沒有逐字稿就寫「無紀錄」跳過。
然後對三件事，各一句：

- **參數**：實際打的字，與本文期待的輸入接不接得住（例：說明寫「指定一支」，實際打「全 repo 的 skill」）。
- **誰在叫**：說明寫「主動用」卻幾乎都是手打，或本意只能手打卻沒有提醒限制。
- **拿到的答案**：使用者的下一句是照做，還是追問、重講、抱怨——後者＝輸出格式對不上他要的。

## 單支輸出

```
審：<路徑>
總分 <N>/100（<通過／不通過>）｜個資 <通過／N 條>｜撞 <N> 支｜關係 <N> 條｜外部規則 <N> 條
<九項一項一行：項目 分數/10 — 一句評語 [行號]>
觸發模擬：該接 <5 句，各標 ✓✗>；不該接 <3 句，各標 ✓✗>
實際用法：手打 <N> 次／agent 叫 <N> 次；對不上：<寫的 ↔ 實際打的，最多 3 條，附原句；沒有就寫「無」>
fix：<最該改的，最多 3 條，最嚴重在前，附行號與改法>
撞：/<這支> ↔ /<那支>：「<那句話>」兩邊都接。建議 <哪支 description 加什麼排除語>。
關係：<矛盾 本支:行 ↔ 那支:行／懸空轉介 本支:行 → X／對方不接 本支:行 → X／交接對不上 …；沒有就寫「無」>
外部規則：<本支:行 ↔ 規則檔:行（哪一邊該改）；沒有就寫「無」>
```

「裝了這支，結果有沒有變好」（裝與不裝各跑一次比較）不在這裡做，那要燒好幾倍用量；
要做就另外開對照實驗 eval。

# 整批

只查 skill **之間**與**對外部規則**的關係。不打九項分、不查逐字稿、不派子 agent（整批派子 agent 用量會翻好幾倍）。

## 範圍

- **`all`**：當前 repo 的 skill（`skills/*/SKILL.md`、`.agents/skills/*/SKILL.md`、`.claude/skills/*/SKILL.md`）、
  `~/.gemini/config/skills/*/SKILL.md`、`~/.gemini/config/plugins/*/skills/*/SKILL.md`、`~/.gemini/antigravity/builtin/skills/*/SKILL.md`。
- 也裝了 Claude Code 的話，加上 `~/.claude/skills/*/SKILL.md`，以及 `~/.claude/settings.json` 的 `enabledPlugins`（值為 `true` 的）
  對到 `~/.claude/plugins/installed_plugins.json` 的 `installPath` 底下那份。不要 `find` 整個 `plugins/cache`：舊版本和已停用的外掛都還在裡面。
- **`plugin:<外掛名>`** 只掃那個外掛；**目錄**只掃那個目錄底下的。
- session 清單上有、磁碟找不到的（內建 skill）只用清單上的說明，報告標「只看說明」。
- 範圍外的 skill 仍拿來當比對對象（搶觸發、轉介目標），只是不列成受審對象。

## 步驟（先便宜全掃，再深讀少數）

1. **全掃**：每支只讀 frontmatter（`name`、`description`）；本文只 grep 兩類句子：
   - 轉介：`不負責`、`改用`、`交給`、`走 /`、`用 /`、`subagent_type`
   - 寫入與授權：`commit`、`push`、`發布`、`刪`、`先問`、`~/.claude`
2. **建清單**：
   - 搶觸發：同一句話兩支都會接的配對。
   - 轉介：誰轉給誰。標懸空（找不到；只在別的專案找得到的照單支第 3 步寫）、
     單向（A 說交給 X，X 的說明不接）、漏接（一件事兩邊都說不負責，沒人接）。
   - 外部規則：外部規則檔整批只讀一次；第 1 步命中寫入與授權字樣的段落才讀，對單支第 4 步那五題。
   - 整支重疊（兩支做同一件事、可以刪一支）：只列配對，標「交 `/cc-trim`」，不在這裡判誰留。
3. **深讀**：最可疑的最多 5 對，兩支全文讀完，確認矛盾是真的再寫行號。沒深讀的標「只看說明」。
4. **挑單審**：最多 3 支「值得用單支模式再審」，各一句理由。

## 整批輸出

```
掃：<N> 支（當前 repo <a>／帳號層 <b>／外掛 <c>；只看說明 <M>）
撞觸發：/A ↔ /B：「<那句話>」→ <哪支 description 加什麼排除語>
矛盾：A:<行> ↔ B:<行>：<一句>
懸空轉介：A:<行> → X
單向轉介：A:<行> 說交給 X，X 的說明不接
漏接：<那件事>，兩邊都說不負責
對外部規則：A:<行> ↔ <規則檔>:<行>（<哪一邊該改>）
整支重疊 → /cc-trim：A ↔ B
值得單審：<最多 3 支，各一句理由>
```

每類沒有就寫「無」；超過 10 條只列最嚴重的 10 條，再寫「另 N 條」。

# 邊界

- 唯讀：只回報，不改 skill、不 commit。要改由使用者說一聲。
- 整支可刪、該留哪支走 `/cc-trim`；矛盾的根在規則檔、要改規則檔走 `/cc-root`（本支只指出哪一邊該改）；
  正確性問題與驗收走 `/cc-gate`。

## 防什麼

skill 寫完沒人量：description 接錯話、步驟斷在半路、漏寫前提、夾帶個資，都要等用的時候才撞到；本支在用之前先量一次。
也防：照設計者想的用法寫，對不上使用者實際打的字，卻沒有任何一步拿紀錄來對。
還防：每支單看都及格，放在一起卻搶同一句話、轉介接不上、跟帳號或 repo 規則打架——只審一支看不到。
