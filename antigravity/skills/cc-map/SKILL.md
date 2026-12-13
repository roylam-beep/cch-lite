---
name: cc-map
description: 一堆 skill 與 harness 檔放在一起時的邊界與衝突審查，並給每支 skill 判決：不動、改、併、拆、刪。看 skill、規則檔（CLAUDE.md／AGENTS.md／rules）、hook、權限設定、子 agent 之間打不打架、轉介接不接得上、有沒有漏接。使用者說「分析這堆 skill」「全 repo 的 skill」「skill 之間有沒有衝突／重疊」「哪些可以合併／刪／拆」「要做到互斥不重疊」「harness 有沒有打架」時用；可只看一支對全體，或指定範圍。單支 skill 寫得好不好用 /cc-skillqa；檔內哪幾段可刪用 /cc-trim。唯讀，只回報不改。EN: map skill boundaries and conflicts, merge or split skills, harness conflict check
---

審使用者指定範圍的邊界與衝突。先看字面，不猜：

- **空白**：本 repo 全部 harness 檔。帳號層規則與已啟用外掛只當比對對象，不列成受審。
- **一個 skill 名稱**（可帶 `外掛名:` 前綴）：這一支對全體，加跑第 2 步的〈單支用量對照〉。
- **路徑、目錄，或 `hooks`／`rules`／`skills`／`agents`**：只審那一塊，其餘當比對對象。
- **`account`**：帳號層也列成受審（見〈範圍〉）。
- **`plugin:<外掛名>`**：只審那個外掛。

## 範圍

**harness 檔預設清單**：`AGENTS.md`、`GEMINI.md`、`CLAUDE.md`、`.agents/rules/**`、`.claude/rules/**`、`skills/*/SKILL.md`、`.claude/skills/*/SKILL.md`、
`.agents/skills/*/SKILL.md`、`commands/*.md`、`agents/*.md`、`.claude/settings*.json`（hooks、permissions、enabledPlugins）、
外掛的 `hooks/hooks.json` 與它執行的腳本、`.mcp.json`。

目標用別的檔名當規則或人設（例：`SOUL.md`、`config.yaml`、`_shared/*.md`），或使用者點名了檔案：照實讀，不硬套上面清單。

**帳號層**：本 session 載入的全域規則，`~/.gemini/config/skills/*/SKILL.md`、`~/.gemini/config/plugins/*/skills/*/SKILL.md`、`~/.gemini/antigravity/builtin/skills/*/SKILL.md`；
也裝了 Claude Code 的話，加上 `~/.claude/{CLAUDE.md,skills,commands,agents,output-styles}` 底下找得到的。

**Claude Code 外掛**（有裝才看）：讀 `~/.claude/settings.json` 的 `enabledPlugins`（值為 `true` 的）對到 `~/.claude/plugins/installed_plugins.json` 的 `installPath`，
只掃那個路徑下的 `skills/*/SKILL.md` 與 `commands/*.md`。不要 `find` 整個 `plugins/cache`：舊版本和已停用的外掛都還在裡面。
另掃 `~/.claude/plugins/synced/*/`：claude.ai 同步來的 skill 不在 `enabledPlugins`，卻一樣會搶觸發。

session `<skills>` 清單上有、磁碟找不到的（內建 skill）只用清單上的說明，標「只看說明」。

## 步驟（先便宜全掃，再深讀少數）

### 1. 全掃

- skill、command、子 agent：只讀 frontmatter（`name`、`description`、`allowed-tools`、`disable-model-invocation`、`tools`）。
  本文只 grep 兩類句子：
  - 轉介：`不負責`、`改用`、`交給`、`走 /`、`用 /`、`subagent_type`
  - 寫入與授權：`commit`、`push`、`發布`、`刪`、`先問`、`~/.claude`、Bash 指令
- 規則檔與 settings：整份讀一次。
- hook：讀 matcher 與它執行的腳本。腳本只看得懂檔頭說明時，寫「只看檔頭，未讀判斷邏輯」。

### 2. 用量（加分項，不是判決前提）

Antigravity 沒有可靠的叫用紀錄可數：Antigravity 自己的 skill 整步跳過，寫「無紀錄」。
也裝了 Claude Code、受審的是 Claude Code 的 skill，才用下面這段腳本（用 `run_command` 跑）。

**a. 次數**：用這段固定腳本，一次掃完本機逐字稿。不要臨場改寫或換成 grep：字串 grep 會把引用、子 agent、送出去的請求內容都算進去，數字會差到好幾倍。

```bash
python3 -I - <名稱…> <<'EOF'
import json, os, re, sys, glob, collections
want_args = "--args" in sys.argv
names = {n.split(":")[-1].lstrip("/") for n in sys.argv[1:] if n != "--args"}
root = os.path.expanduser("~/.claude/projects")
cmd_re = re.compile(r"<command-name>/?([^<\s]+)</command-name>")
arg_re = re.compile(r"<command-args>(.*?)</command-args>", re.S)
home = os.path.expanduser("~")
hand, auto = collections.Counter(), collections.Counter()
args = collections.defaultdict(collections.Counter)
files = 0
for p in glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True):
    if "/subagents/" in p:
        continue
    files += 1
    with open(p, encoding="utf-8", errors="replace") as f:
        for line in f:
            if '"Skill"' not in line and "<command-name>" not in line:
                continue
            try:
                e = json.loads(line)
            except ValueError:
                continue
            c = (e.get("message") or {}).get("content")
            if e.get("type") == "user":
                if isinstance(c, list):
                    c = "".join(x.get("text", "") for x in c if isinstance(x, dict) and x.get("type") == "text")
                if not isinstance(c, str) or not c.lstrip().startswith("<command-"):
                    continue
                m = cmd_re.search(c)
                if not m:
                    continue
                n = m.group(1).split(":")[-1]
                if names and n not in names:
                    continue
                hand[n] += 1
                if want_args:
                    a = arg_re.search(c)
                    a = (a.group(1).strip() if a else "").replace(home, "~")[:80]
                    args[n][a or "（空白）"] += 1
            elif e.get("type") == "assistant" and isinstance(c, list):
                for x in c:
                    if isinstance(x, dict) and x.get("type") == "tool_use" and x.get("name") == "Skill":
                        n = str((x.get("input") or {}).get("skill", "")).split(":")[-1].lstrip("/")
                        if n and (not names or n in names):
                            auto[n] += 1
print(f"掃 {files} 個逐字稿（不含 subagents/）")
for n in sorted(set(hand) | set(auto) | names, key=lambda k: -(hand[k] + auto[k])):
    print(f"{n}\t手打 {hand[n]}\t自叫 {auto[n]}")
    for a, k in args[n].most_common(10):
        print(f"    {k}× {a}")
EOF
```

`<名稱…>` 填受審的 skill 名稱（不帶前綴），空白＝全部。口徑：手打＝使用者訊息以 `<command-` 開頭的斜線指令；
自叫＝模型呼叫 `Skill` 工具；子 agent 的逐字稿不算。續接的 session 會重複計，次數只看相對大小。
**整批只報次數，不加 `--args`**：參數會帶出別專案的路徑與客戶名。

**b. 單支用量對照**（只在參數是一個 skill 名稱時跑）：加 `--args` 跑一次，對三件事各一句。
引用參數前，先把客戶名、品牌名、別專案路徑抹掉。

- **參數**：實際打的字，`argument-hint` 與本文接不接得住（例：說明寫「指定一支」，實際打「全 repo 的 skill」）。
- **誰在叫**：說明寫「主動用」卻幾乎都是手打，或設了 `disable-model-invocation` 卻被期待自動接。
- **拿到的答案**：抽兩三筆，看使用者的下一句是照做，還是追問、重講、罵——後者＝輸出格式對不上他要的。

沒有逐字稿（cloud 常見）就寫「無紀錄」跳過。

### 3. 常駐成本

每支 description 字數（`wc -m`）、合計、最長 5 支。description 每個 session 都載入，這是併、拆、改的附帶數字，不是判決主軸。

### 4. 建清單

**衝突**（任兩類之間都算）：

- 規則 ↔ 規則：`AGENTS.md`、`GEMINI.md`、`CLAUDE.md`、`.agents/rules/**`、`.claude/rules/**`、全域規則，同一件事講法相反。
- 規則 ↔ skill：先問 vs 直接做、commit 與 push 的做法、輸出格式（規則禁的寫法）、會不會寫到帳號層路徑。
- hook ↔ 規則：規則說有機器守、hook 沒掛；hook 擋掉規則叫你做的事。
- 權限 ↔ 規則或 skill：skill 叫的指令被 `permissions.deny` 擋、規則要求的動作沒放行。
- skill ↔ 子 agent 或工具：`subagent_type`、腳本、MCP 不存在，或子 agent 的 `tools` 不夠它要做的事；
  讀得到工具 schema 時，skill 教的參數名與格式跟工具實際收的對不對得上。
- 同一事實兩處寫不同值。
- 搶觸發：同一句使用者的話，兩支都會接。用途相近但觸發句分得開的不算。

**互補缺口**：

- 懸空轉介：轉介對象在當前 repo、帳號層、已裝外掛、session 清單都找不到。只在別的專案找得到的寫「只在那個專案能用」。
- 單向轉介：A 說交給 B，B 的說明不接這件事。
- 漏接：一件事每支都說不負責。

**description 共通問題**：過半數受審 skill 有同一種毛病（沒寫什麼時候用、沒有排除語、過長）時列一條。

### 5. 深讀

最可疑的最多 5 對，兩邊全文讀完，確認是真的才寫行號。沒深讀的標「只看說明」。

### 6. 判決

**每支 skill 一個**：

- **刪**：工作已被另一支完整涵蓋。寫被誰涵蓋。
- **沒人用**：用量 0 次、但沒被涵蓋——只列，不判刪。本機看不到雲端排程或其他工具的呼叫，沒紀錄不等於沒人用。
- **併**：觸發句大半重疊，或一支只是另一支的薄包裝。寫留哪支。
- **拆**：一支有幾種不相干的用法，實際只用其中一種；或 description 得列兩組不相干的觸發句。
- **改**：行號＋改法（含 description 加什麼排除語）。
- **不動**：一句寫查過什麼。

**規則檔與 hook**：寫改哪一邊（行號）；段落重複可刪 → `/cc-trim`；整份要重寫 → `/cc-root`。

**哪一邊該改**：規則檔明文讓 skill 自訂的（例：「skill 自己定了提問數就照它」）不算衝突。授權、憑證、不可逆這幾條有差一律報。
其餘有差就寫哪一邊該改：skill 錯了寫 skill 行號；規則檔過時寫「交 `/cc-root`」。

### 7. 挑單審

最多 3 支「值得跑 `/cc-skillqa`」，各一句理由。

## 輸出

```
讀了：<規則檔清單>｜只看說明：<M> 支｜用量：<有紀錄／無紀錄／部分>
掃：<N> 支 skill／<a> 份規則／<b> 個 hook（常駐 description 合計 <X> 字）
併：/A + /B → 留 /A。依據：<重疊的觸發句／薄包裝>。省 <Y> 字
拆：/C → C1（…）＋C2（…）。依據：<實際只用到哪種>
刪：/D。被 /E 涵蓋：<一句>
沒人用：/D2（手打 0／自叫 0；沒被涵蓋，不判刪）
改：/F:<行> → <改法>。依據：<跟誰打架／接不上>
衝突：<A:行 ↔ B:行>：<一句>（<哪一邊該改／→ /cc-trim／→ /cc-root>）
缺口：<懸空／單向／漏接>：<一句>
description 共通問題：<一句>（<N>/<總> 支）→ 逐支跑 /cc-skillqa
不動：/G、/H（查過：…）
值得單審 → /cc-skillqa：<最多 3 支，各一句理由>
```

參數是一個 skill 名稱時，在「不動」前加一段〈單支用量對照〉三句。
每類沒有就寫「無」；超過 10 條只列最嚴重的 10 條，再寫「另 N 條」。

## 邊界

- 唯讀：只回報，不改檔、不 commit、不寫暫存檔。`python3` 只准跑上面那段腳本。要改由使用者說一聲。
- 不派子 agent：整批派子 agent 用量會翻好幾倍；一批幾十支直接掃就回得完。
- 單支 skill 寫得好不好（描述、步驟、例子、個資、結構）走 `/cc-skillqa`；檔內哪幾段、哪幾行可以整條拿掉走 `/cc-trim`；
  規則檔或計畫本身要重寫走 `/cc-root`；正確性問題與驗收走 `/cc-gate`。
- 「裝了這支，結果有沒有變好」（裝與不裝各跑一次比較）不在這裡做；要做就另外開對照實驗 eval。

## 防什麼

每支 skill 單看都及格，放在一起卻搶同一句話、轉介接不上、一件事沒人接；
規則檔、hook、權限各自合理，合起來卻互相擋——只看一個檔看不到。
也防：skill 越長越多，沒人回頭判哪幾支該併、該拆、該刪，常駐說明一直變長。
