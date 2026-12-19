---
name: cc-setup
description: 鋪設或體檢當前 repo 的 harness 標準件（留空＝建缺件並自檢；doctor＝唯讀體檢，不寫任何檔）。EN: install or doctor the harness in this repo
---

模式由使用者參數決定：留空 → 第一、二段都跑，第二段 1–3 項發現問題**當場修**；
含 `doctor` → 只跑第二段，**唯讀**，發現問題只回報不修。

## 🔒 寫入邊界（最高優先，覆蓋本檔其餘任何敘述）

**所有寫入必須落在當前 repo 根目錄底下。** repo 外唯一允許的存取，是讀
`~/.gemini/config/plugins/cch-lite/`（樣板與 `tools/`）好把骨架複製進來。

**帳號層（`~/.gemini/config/`、`~/.claude/`）一律不碰——不寫也不讀、不比對、不回報缺件。**
帳號層規則、已裝插件清單在不在場不是本 skill 的事，歪了靠帳號層自己的閘抓。

同樣禁止寫入 `~/.codex/`、`~/.gemini/config/plugins/cch-lite/`，以及任何解析後落在當前 repo
之外的路徑——**即使偵測到它缺少或內容不符**。

**每次呼叫 `write_file`／`edit_file`／含 `>`、`>>`、`rm`、`mv`、`ln` 的 `run_command` 之前先看目標路徑**：
落在 repo 內＝允許；落在 repo 外＝停手，在收尾回報寫明「拒絕寫入 X（越界）」。
repo 外沒有機器守，要自己看。

**禁止指向 repo 外的 symlink**，一律複製成 repo 自有檔（理由見 `templates/README.md`）。

## 第一段：鋪標準件（只加不改；同名檔一律保留）

**照 `~/.gemini/config/plugins/cch-lite/templates/README.md` 那張對照表複製**，缺什麼補什麼，
已存在的一律不動。本檔不重述那張表：改樣板不該回頭改本檔。

```bash
sh ~/.gemini/config/plugins/cch-lite/tools/install-hooks.sh        # git hook（非 git repo 略過）
[ -e scripts/check_docs.py ] || { mkdir -p scripts && cp ~/.gemini/config/plugins/cch-lite/tools/check_docs.py scripts/check_docs.py; }  # 沒有 scripts/check_docs.py 才複製
```

複製之後以下各項**不准靜默**（收尾第 2 項逐條明列）：

- **W4.1**：`AGENTS.md` 是剛建的空殼（`使命` 節底下沒有非樣板文字）→ 寫進 `BACKLOG.md` 一行「填寫 AGENTS.md 使命／硬性規則（來源：/cc-setup 安裝）」。
- **W4.2**：`scripts/check_docs.py` 沒裝成 → 判定＝紅，不是 warning。
- **W4.3**：`.agents/rules/implementation.md` 的 frontmatter `globs` 看**被追蹤的檔實際在哪**，不看語言：
  扣掉 harness 自己的與產物目錄，頂層目錄依檔數由多到少取到涵蓋八成，印出來就是 Antigravity 格式的 `globs`（`**/<dir>/**` 逗號分隔）：

  ```bash
  git ls-files | grep -vE '^(\.agents|\.claude|\.github|handovers|docs/archive|node_modules|vendor|dist|build)/|^scripts/check_docs\.py$' \
    | grep / | cut -d/ -f1 | sort | uniq -c | sort -rn \
    | awk '{n[NR]=$1; d[NR]=$2; t+=$1} END {for(i=1;i<=NR;i++){s+=n[i]; printf "**/%s/**%s", d[i], (s*10>=t*8?"\n":", "); if(s*10>=t*8) exit}}'
  ```

  有輸出 → 填進 `globs:`、刪掉 `TODO(globs)` 那段，收尾明列「globs＝依檔數推測：X」。沒輸出（空 repo、檔全在根目錄）
  → 留 `TODO(globs)` 不動，列給使用者一個決定。照抄不存在的路徑＝規則永不載入。
- **W4.5**：快閘的保證點是 CI＋ruleset，不是 `.git/hooks`（它不隨 clone 走，`gh pr merge` 等都繞得過）。`.github/workflows/harness.yml` 照表複製；它要**已在 remote 預設分支上**
  （`gh api repos/{owner}/{repo}/contents/.github/workflows/harness.yml` 有回應）才進下一步，
  否則收尾明列「workflow 合進預設分支後重跑 /cc-setup 建 ruleset」。已在 → 查
  `gh api repos/{owner}/{repo}/rules/branches/<預設分支> --jq '[.[] | select(.type=="required_status_checks") | .parameters.required_status_checks[].context]'`
  （這支 API 只回套用在該分支上的規則），清單裡沒有 `harness-gate` → **問使用者一次**（長期改 GitHub 設定、每個 repo 各問）。
  只看有沒有 `required_status_checks` 不夠：別的 ruleset 可能只要求 lint／build，`harness-gate` 照樣沒人擋。同意才建：

  ```bash
  gh api -X POST repos/{owner}/{repo}/rulesets --input - <<'JSON'
  {"name":"harness-gate","target":"branch","enforcement":"active",
   "conditions":{"ref_name":{"include":["~DEFAULT_BRANCH"],"exclude":[]}},
   "rules":[{"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":false,
     "required_status_checks":[{"context":"harness-gate"}]}}],"bypass_actors":[]}
  JSON
  ```

  不同意、建失敗（private repo 在 Free 方案不能設）或沒有 `gh` → 寫進 `BACKLOG.md` 一行
  「main 沒有 harness-gate required check，快閘擋不住進 main（來源：/cc-setup 安裝）」。
  建了之後直推 main 會被拒，一律走 PR。

- **W4.7**：標準件要進版控，但目標 repo 的 `.gitignore` 可能排除了
  `.agents/` 或其中某檔，複製後 `git status` 看不到。複製完逐一跑 `git check-ignore -v <路徑>`；
  被 ignore 的就在 `.gitignore` 末尾補 `!` 例外，**不准用 `git add -f` 頂過去**（下次別人 clone 後改這些檔又看不到）。
  gitignore 規則：父目錄被排除時，檔案的 `!` 無效，要先 `!<目錄>/`，再用 `<目錄>/*` 把不要的子路徑排回去。
  下面這段照此寫，會印出新增的每一行；仍被 ignore 的（例如子目錄另有 `.gitignore`）列出來並以 exit 1 結束：

  ```bash
  # W4.7 標準件不准被 .gitignore 排除
  if git rev-parse --git-dir >/dev/null 2>&1; then
    add() { for l in "$@"; do printf '%s\n' "$l" >> .gitignore; echo "+ .gitignore: $l"; done; }
    FILES="AGENTS.md BACKLOG.md handovers/README.md docs/archive/rounds.md .agents/rules/implementation.md scripts/check_docs.py .github/workflows/harness.yml"
    for p in $FILES; do
      [ -e "$p" ] && git check-ignore -q "$p" || continue
      git check-ignore -v "$p"
      [ -z "$(tail -c1 .gitignore 2>/dev/null)" ] || echo >> .gitignore
      rest=$p acc=
      while :; do
        case $rest in
          */*) acc="$acc${rest%%/*}/"; rest=${rest#*/}
               if git check-ignore -q "${acc%/}"; then add "!/$acc" "/$acc*"; fi ;;
          *) break ;;
        esac
      done
      add "!/$p"
    done
    bad=0
    for p in $FILES; do
      [ -e "$p" ] && git check-ignore -q "$p" && { echo "仍被 ignore: $p"; git check-ignore -v "$p"; bad=1; }
    done
    [ "$bad" = 0 ]
  fi
  ```

  收尾回報明列「.gitignore 新增：X」（沒改就寫「.gitignore 未動」）；exit 1 的檔列給使用者一個決定。

`GEMINI.md` 或 `CLAUDE.md` 若已存在且內容是規則本文而非指標時，不自己改；若需整併再列差異給使用者決定。

## 第二段：自檢

1. 標準件齊全（`AGENTS.md`／`handovers/`／`BACKLOG.md`／
   `docs/archive/rounds.md`／`.agents/rules/`〔若為舊制混用 repo 也檢查 `.claude/rules/`〕／`scripts/`）？
   `AGENTS.md` **要嘛自己寫了收輪／queue／hook／決策四節，要嘛有指到它們本文的路標**——
   **兩者皆可，缺的是「找不到」不是「沒寫在 AGENTS.md 裡」**。
   `handovers/` 裡每份交接單首行都有基準行？
2. `.agents/rules/`（及若存在的 `.claude/rules/`）底下每個檔都是**真實檔案**而非 symlink（`test -L` 為真＝舊版外連）？
3. `python3 scripts/check_docs.py "$(pwd)"` 綠？缺檔判定見 W4.2。
   判定類別以 `~/.gemini/config/plugins/cch-lite/tools/check_docs.py` 檔頭為準，複製進來的那支缺哪一類就列出來——
   缺的那類等於那道防線在本 repo 不存在。
   W4.5 那兩條 `gh api`：workflow 在預設分支上、預設分支的必要檢查清單裡有 `harness-gate`？
   缺＝紅，但只回報，**第二段不建 ruleset**（建要走 W4.5 的同意）；沒有 `gh`＝「無法驗」，不當綠。
4. 歪的是規則本身（不是檔案漂移）→ 明說「這要改設計」，不硬修。
5. 標準件沒被 `.gitignore` 排除（W4.7 那串 `git check-ignore -q`）？命中＝紅；`doctor` 只回報，不補 `!`。

## 收尾回報

1. 一句：「建立 X／補 Y／略過 Z（原因）」
2. 一行自檢結果，W4.1／W4.2／W4.3／W4.5／W4.7 五項一律明列，不得吞掉。
3. **寫入清單**：逐一列出本次寫入的路徑，末尾聲明「repo 外 0 個檔被寫入」，建了 ruleset 就另列一行。
   有一筆落在 repo 外＝bug，必須明講而不是隱藏。
4. **生效到哪**分三格，沒驗的那格寫「沒驗」：檔案已寫入／這個 session 有沒有讀到新內容／別台機器等別的環境（commit 並 push 過才看得到）。
5. 一句下一步。

不重貼檔案內容。

## 防什麼

每個 repo 的標準件長得不一樣，缺件或漂移沒人發現。也防：把「檔案寫好了」報成「已經生效」。
