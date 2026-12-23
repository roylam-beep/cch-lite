# decisions — 已拍板的事，一條一行，不敘述過程

只記「現在是什麼」與「什麼情況會翻案」。過程與理由留在對應的 commit 訊息與 `docs/plans/`。

## 拆出 cch-lite（2026-10-29）

- **2026-10-29**｜**`roylam-beep/cc-harness` 凍結在 0.5.2；輕量版另開 `roylam-beep/cch-lite`（repo 與 plugin 同名，0.6.0 起，乾淨歷史）**，使用者經 `/cc-grill` 定案。
  定位：輕量、多用途（開發／SEO／行銷），流程要快，多留空間給模型發揮。舊 repo 的歷史、review、計畫、交接單都留在舊 repo。
  - **不帶規格總表與工單層**：`SPEC.md`、`spec_merge.py`、`docs/changes/`、`--apply` 全部不進本 repo。
    根因（`/cc-root`）：情境不綁測試、合併只驗格式，`SPEC.md` 會說謊且沒人發現（舊 repo 12 個情境 0 個被測試引用）。
    工單格式跟著派工搬去獨立的 `roylam-beep/rr-dispatcher`，兩個 plugin 互不相關、不互相引用。
  - **規劃用 Claude Code 內建 plan mode 的計畫檔**，不另訂格式、不強制「做完的樣子」節。
  - **驗收（`/cc-gate`）照計畫檔驗**：驗收員自己從計畫抽 3–7 條完成條件再逐條實跑；預設背景子 agent、`sonnet`、不擋使用者，只回報不改檔。〔2026-11-28 起預設改 `opus`，見〈子 agent〉。〕
    〔2026-11-06 起：核准提醒 hook 已拆，見下一節〕計畫核准時由 PostToolUse `ExitPlanMode` 提醒派驗收——只是提醒，模型仍可能忘。
  - 安裝 skill 改名 `cc-harness` → `cc-setup`（避免 `/cch-lite:cc-harness` 這種混名）。
  - 帳號層改裝 cch-lite；已裝舊 cc-harness 的 repo 不動，兩套並存由使用者逐個換。
  **翻案條件**：背景驗收連續 5 次沒被派（計畫核准後無驗收結果）→ 提醒無效，重議觸發方式；或 3 次以上「計畫寫得太散，驗收員抽不出條件」→ 重議強制完成條件節。

## hook 全拆（2026-12-22）

- **2026-12-22**｜**`guard-bash` 整支拆掉，cch-lite 不再帶任何 Claude Code／Antigravity hook**，使用者定案（「這 cch 不要有什麼白痴的 hook」）。0.8.0／0.8.0-agy.1。
  根因：命中就回 `ask`，自動模式照樣停下來等人按，沒人在場整趟就失敗；逐條放寬（09-17 起多次、12-20 暫存區）治不了，只要還有一類會問就會再卡一次。
  作廢本檔所有「guard-bash 攔／放什麼」的條目（含下一節 11-06、12-20 兩條）；`CC_GUARD_BASH`、`CC_GUARD_BASH_ALLOW`、`CC_GUARD_BASH_DISPOSABLE` 不再有作用。
  **留著**：`templates/hooks/pre-commit`（git 自己的 commit 前文件檢查，不跳確認框、不攔 Claude 的指令）。
  **代價**：force push、`reset --hard`、`rm -rf`、遠端寫入從此沒有本外掛的機器把關，只剩 `~/.claude/CLAUDE.md` 的安全紅線與 Claude Code 自己的權限檢查。

## hook 精簡（2026-11-06）

- **2026-12-20**｜**guard-bash 的遞迴刪除：相對路徑先接上「所在資料夾」再認暫存區**，使用者指派（「你自己的臨時資料就不要擋」）。0.7.37／0.7.37-agy.1。
  起因：`/private/tmp/claude-501/…/scratchpad/dofo-render/sheets` 用 `rm -rf sheets` 刪，hook 只看到 `sheets` 就問。
  所在資料夾＝payload 的 `cwd`，同一條指令裡的 `cd 寫死路徑` 跟著換；cd 目標現在不存在、帶變數、`cd -`／`cd ~`／`popd`、子 shell 裡的 cd ＝不知道，照問。
  只拿來認暫存區，不放寬可重生目錄名單；ssh 那頭不吃。
  覆核後補：同一條指令前面 `mkdir` 過的資料夾算存在；`env -C`／`sudo -D`／`--chdir`／`GIT_DIR=` 換過資料夾的指令，所在資料夾不算數。
  使用者追加「暫存檔的改動 or move 不要擋，只擋正式內容」：repo 整個在暫存區、`.git` 是資料夾時，只動本機的 git 類別
  （reset／丟改動／clean／刪 stash／rebase／amend／`branch -D`）放行；force push、`--no-verify` 照問；暫存區裡的 worktree／submodule 不算（分支與 stash 共用正式 repo）。
  `mv` 本來就不擋；Claude artifact 走 artifact 工具、不經 Bash，這支 hook 管不到。
  第二輪覆核後補：暫存區看「實際位置」（解開 symlink；rm 目標最後一層不解），暫存區裡指向正式 repo 的 symlink 不算暫存區。
  **已知沒收**：`rm -rf /private/tmp/claude-501`（整個暫存根目錄，含別的 session）比對前綴會放行，這次之前絕對路徑就是如此；
  這次起所在資料夾在暫存區時，相對路徑 `rm -rf ../../..` 也走得到這裡。同一條指令裡先 `git clone` 再 reset 仍會問（repo 當下還不存在）。
  **刻意不收**：`if …; then cd <暫存區>; fi; rm -rf x`、`cd <暫存區> | …` 這類「cd 不一定生效」的寫法會被當成已 cd（解析器沒帶條件與管線）。
  **翻案條件**：上述寫法造成一次誤刪 → 改成只認 `&&` 串起來的 cd。
- **2026-12-19**｜**外部審查（astro）6 條修補：stash 放行收窄、載入檢查改讀 JSON、hook 安裝只寫 repo 內、ruleset 要查到 `harness-gate`、README 不抄 Antigravity 版號、安裝檢查移出 `run-all.sh`**，使用者指派。0.7.35／0.7.35-agy.1。
  - stash：一次 `apply` 只抵一次 `drop`，`pop` 不抵（`pop && drop`、`apply && drop && drop` 原本放行）。
    **刻意不收**：`apply stash@{1} && drop stash@{0}`（ref 不同）與 `apply ; drop`（不看前一步成敗）——真實指令有
    `apply $SHA && drop stash@{0}`，比對 ref 會誤擋；解析器也沒帶分隔符號。審查建議「整條例外拿掉」不採：11-25 那次
    例外就是為了 `apply … && drop` 的誤擋而加。驗證：本機逐字稿 194 條含 stash 的真實指令，新舊兩版要問的都是同 3 條，多問 0。
  - `check-plugin-loads.sh`：停用會印 OK、`claude` 執行失敗被當成沒裝，兩種都退 0（審查實測）。改讀 `claude plugin list --json`
    的 `enabled`／`errors`；`@synced` 那筆被蓋掉的複本不算。
  - `install-hooks.sh`：`core.hooksPath` 指到 repo 外時只回報、退 0，不寫（不擋 `/cc-setup` 其餘步驟；真正的保證點是 CI＋ruleset，見 W4.5）；
    內容相同但不可執行的補權限。
  - `run-all.sh` 不再實際比對本機安裝：兩層都從 GitHub 裝之後，改了 `hooks/` 還沒 push 時必紅，把後面測試整包卡掉。
    改由 `test/check-installed.sh` 發布後跑；`run-all.sh` 留兩支工具的測試。
  - 審查另提的「精簡 9 支 description」「cc-skillqa 不接 cc-map」「cc-show／cc-explain 移出核心」不採：分別違反 12-10、12-14、
    09-04／11-11 定案，各條翻案條件都還沒成立。
  **翻案條件**：stash 收窄後一個 session 裡誤擋 3 次以上 → 恢復 `pop` 抵 `drop`；`check-installed.sh` 30 天內發布後都沒人跑
  （逐字稿可查）→ 放回 `run-all.sh` 但改成只印警告不擋。

- **2026-11-06**｜**拆掉開場字數 hook 與計畫核准提醒 hook；`guard-bash.mjs` 命中一律跳確認框，不再硬擋**，使用者定案。0.7.0。
  - 開場那行常駐字元數不再印，6,500 上限從此**沒有機器守**（下面 10-29、09-04 兩條的守位落空，數字仍是目標值）。
  - `/cc-gate` 改靠 skill 本文「計畫做完就派」自律，沒有 hook 提醒。
  - guard-bash：原本 exit 2 擋下、要使用者自己下指令；改成 stdout 印 `permissionDecision: "ask"`、exit 0，使用者在確認框按允許＝當輪授權。
    理由：擋下後使用者得自己複製指令去跑，確認框一按就好，授權仍在使用者手上。`CC_GUARD_BASH_ALLOW` 的鍵改成「這類不跳確認框」。
  **翻案條件**：使用者在確認框誤按允許造成無法還原的損失一次 → 重議 `force-push` 這類改回硬擋。
- **2026-11-11**｜**`guard-bash.mjs` 改成照 shell 的讀法拆指令再判，不再用空白切字**，使用者指派（2026-11-10 檢查查到的漏攔與誤攔）。0.7.7。
  - 判的是**排在指令位置的字**：引號裡是資料；`FOO=1`／`sudo -u`／`env`／`xargs -n`／`nice -n`／`timeout` 先剝掉；`/bin/rm` 只看檔名；
    `( )`、`{ }`、`&`、`$(…)`、反引號各自成段；`bash -c`／`eval`／`bash <<EOF` 的內文再拆一層；反斜線換行接成同一行；
    `<<<` 與算式裡的 `<<` 不當 heredoc（舊版會把後面幾行當內文吃掉）。
  - force push 多認 refspec 前面的 `+`（`+main`）與 `--mirror`；commit 的 `-n` 併寫（`-nm`）也算；會擋的長旗標連 git 接受的唯一縮寫一起認。
  - 暫存區改比「解掉 `..` 之後的開頭」或「有一層**剛好**叫 `scratchpad`」，不比子字串。
    export `SCRATCHPAD_HINTS` 換成 `SCRATCHPAD_PREFIXES`＋`SCRATCHPAD_DIRNAME`。
  - `rm` 路徑裡的變數：**只代同一條指令裡寫死的**，不讀環境變數（hook 進程的環境不等於指令跑的時候的環境）。
    同名設過好幾次就每個值都要過關；被 `for`／`read`／`unset`／`source`／`eval` 動過、子 shell 裡設的、`$HOME`、`~`、`$(…)`、空字串一律問。
    〔0.7.9 收緊：0.7.7 會讀環境變數、只記最後一次設值，`S=<暫存區>; for S in /別處; do rm -rf "$S"` 會被放行〕
  - 驗證（0.7.10 重跑）：本機 transcript 裡 76,125 條真實 Bash 指令新舊兩版比對——75,917 條判定不變。
    少問 201 條：`rm` 196 條用程式逐條核對代入後的路徑（187 條全在暫存區，即 ICEBERG #8；3 條是相對路徑的可重生目錄；
    6 條的 `rm -rf` 是 grep 樣式或測試字串），其餘 5 條是引號裡的字。多問 7 條：2 條是迴圈裡組出來的路徑，5 條是 `ssh` 那頭的 `rm -rf`。
  - `ssh 主機 '…'` 的內文照同一套規則再判一次（0.7.9）：舊版因切字碰巧會問遠端的 `rm -rf`（比對裡 8 條），0.7.7 變成不問，
    0.7.9 補回並補齊（單獨一句 `ssh h 'rm -rf x'` 舊版漏掉）。`rm -f` 照 2026-10-26 的收窄放行。要不要放寬見 BACKLOG #23。
  - 指令本身放在變數裡（`SSH="ssh -o X"; $SSH host '…'`）：攤開來判（0.7.9）；那個變數有好幾個可能的值就每個都判（0.7.10）。
  - 變數的值帶空白就不當成一個路徑放行（0.7.10）：`S="<暫存區>/a /Users/me"; rm -rf $S` 沒加引號時 shell 會切成兩個路徑。
  - 仍拆不到：script 檔內容、別名與函式、`echo … | sh`、`find -exec`／`-delete`、`python -c`（檔頭有列）。
  - 當天派 `/cc-gate` 驗收兩輪（對 0.7.8、0.7.9）：指定範圍內都無缺陷。0.7.9 那幾條是第一輪之外自己再試出來的；
    0.7.10 那兩條是第二輪在清單外抓到的。第二輪另列的幾種仍然放行的寫法記 BACKLOG #30。
  **翻案條件**：拆指令那段再被抓到 3 處以上「該攔沒攔」→ 改用現成的 shell parser 套件，不再自己維護。
- **2026-11-21**｜**guard-bash 補兩個洞＋放寬遠端 `rm -rf`，不換 shell parser**，使用者定案（BACKLOG #23、#30）。0.7.16。
  - 先派子 agent 比過現成套件：只有 `unbash`（ISC、零依賴、壓縮約 100 KB）合格；但兩個洞都在拆完之後的判斷，不在拆指令，換了也不會自己補好。
    #30 剩下的兩種（`{a,/x}`、沒設值的 `$SSH`）實測已會問，所以「再被抓到 3 處」的條件沒成立，上一條翻案條件照舊。
  - 補洞：`rm` 的旗標放在變數裡（`F=-rf; rm $F /x`）照代入判；`ssh h <<EOF` 的內文照那頭的指令判（引號不影響，那頭照跑）。
  - 放寬（`remoteDisposablePath`）：ssh 那頭的 `rm -rf` 只放快取／暫存目錄**底下**的東西；名單是 DISPOSABLE_NAMES 拿掉 build／dist／out／target／venv／coverage
    （伺服器上常是上線目錄）；絕對路徑與 `~/` 開頭的，命中那層底下要再有東西；帶 `$`（那頭環境的）或 `..` 照問。
  **翻案條件**：放寬後遠端被刪掉不該刪的東西一次 → 收回放寬；這段判斷再被抓到 3 處以上漏攔 → 照上一條換 `unbash`。
- **2026-11-25**｜**guard-bash 補 5 個「救不回」的洞：本機 `rm -r`（沒帶 f）、`find -delete`／`-exec rm`、整包丟工作區
  （`git restore .`／`git checkout -- .`／`-f`，鍵 `discard`）、`git stash drop`／`clear`（鍵 `stash-drop`）、shell 從標準輸入讀程式
  （`curl … | sh`，鍵 `pipe-shell`）**，使用者指派（Kilo 設定稽核時實測漏攔）。
  - **刻意不加**：`git push`、`npm publish`、部署、`gh pr merge` 這類對外動作——10-20 拿掉 push gate 的理由照舊；
    這類放在各工具自己的權限設定（Kilo 已在 `~/.config/kilo/kilo.jsonc` 設 ask），不進這支共用 guard。`python -c` 照舊不判。
  - ssh 那頭照舊：`rm` 仍要 r＋f，`pipe-shell` 不判（`ssh h bash -s` 檔頭列為不涵蓋）。
  - 驗證：本機 Claude Code＋Cursor transcript 抽出 99,202 條不重複的真實指令，新舊兩版比對：少問 0 條；初版多問 62 條，
    其中 39 條是誤擋（`command -v dash` 被當成執行 dash、`find -name .DS_Store -delete`、`-empty -delete`、`git stash apply … && drop`），
    已修並補測試；修完多問 23 條，逐類看過都是本來就該問的（13 條 `rm -r` 刪真實資料夾、4 條 `curl … | bash`、3 條整包丟工作區、3 條 stash）。
  **翻案條件**：新類別在一個 session 裡誤擋 3 次以上 → 那一類放寬或拿掉。
- **2026-11-11**｜**`tools/check-plugin-sync.sh` 改成安裝紀錄裡每一筆都比**（原本只比第一筆＝帳號層），BACKLOG #17。0.7.8。
  同一個 plugin 可同時裝在帳號層與多個專案層，專案層那份會蓋過帳號層；只比帳號層時，專案還跑舊版也印 OK。
  任一筆與 repo 不一致就紅，印出哪一層、哪個專案路徑與該跑的那一行（專案層要在該專案目錄裡帶 `--scope project`，2026-11-11 實跑確認）；
  專案資料夾已不存在的那筆只提示、不紅。測試 `test/plugin-sync.test.sh` 用假的 `HOME` 造安裝紀錄。
  代價：每次 bump 之後有幾層安裝就要更新幾次，少一層 `sh test/run-all.sh` 就紅。
  **翻案條件**：專案層安裝超過 6 個、每次 bump 逐個更新變成負擔 → 改成專案層不一致只警告，或提供一支一次更新全部的腳本。


- **2026-09-24**｜**拆掉 skill 使用量層**，使用者定案。拆：`tools/skill-usage.py`、`hooks/log-harness-event.mjs`
  與它掛的三個 hook（UserPromptExpansion／InstructionsLoaded／PreToolUse(Skill)）、SessionStart 第 1 行、
  `harness.log` 的 append、各 command 的使用次數型死法、README 規矩 3（`ALIASES` 改名接回）。
  理由：①只量「有沒有被叫」，不量「有沒有用」；②實績上沒有一條日期型死法真的觸發過退役，P3 A/B 未判即作廢；
  ③cloud 為主力後 container 用完回收，逐字稿跟著消失，要量還得多一套 commit 流程。
  **留下**兩個量品質／信任的數字：常駐字元預算（`check_docs.py` 第 7 類＋SessionStart 那行）、
  `cc-close` 的 `PR 合併 a／退回 b｜gate 缺陷 c`。
  **取代**：每支 command 寫 `## 防什麼`（`test/test_skills.py` 守）；去留見下一條。
- **2026-10-04**｜**拆掉「退役訊號」**，使用者定案：`commands/cc-*.md`、`tools/`、`test/test_skills.py`、`templates/README.md` 檔頭的退役訊號一律刪，
  README 規矩 2 只留 `## 防什麼`。
  理由：首次照字面判就誤觸——`/cc-dispatch` 與驗收的訊號數本 repo 沒用派工器的 change，唯一真派的另一個 repo 兩樣都有。
  去留改由 `/cc-audit` 審肥肉，不再預寫觸發條件；2026-10-16 起由 `/cc-close` 每輪派（見〈skill 家族成員〉）。
- **2026-09-03**｜`~/.claude/settings.json` **不每輪重插** `UserPromptSubmit` echo（官方指引：每輪重插是舊模型的 retention crutch）。
  原訂 09-10 的 A/B 判定沒做，至今沒加回。**翻案條件**：冰山憲法遵守度明顯變差。
- **2026-09-24**｜`hooks/session-start.sh` 的 `wc -m` 改成先挑實測可用的 UTF-8 locale。
  原本寫死 `LC_ALL=en_US.UTF-8`，cloud container 沒有這個 locale，`wc -m` 靜默退回位元組，
  印出的常駐字元虛報三倍（7,962 對 `check_docs.py` 的 2,654）；`test/check-docs-resident.test.sh` 第 4 項抓到。
  一個可用 locale 都沒有時印「讀不到」，不印錯的數字。

- **2026-09-22**｜〔2026-10-29 起不適用本 repo：spec 層整層移出，見〈拆出 cch-lite〉〕**spec 層**採 OpenSpec 格式子集（`## ADDED／MODIFIED／REMOVED Requirements`、
  `#### Scenario:` ＋ WHEN／THEN、`## 不做`），**不裝其 CLI**、不做 stores、不做 RENAMED、不做 proposal／design。
  主 spec ＝ repo 根單檔 `SPEC.md`（`check_docs.py` 既有的 20,000 字預算），滿了再拆 `docs/specs/`。
  合併由 `tools/spec_merge.py` 做（REMOVED→MODIFIED→ADDED，MODIFIED 縮水即紅）；change 資料夾由 `cc-close` ③ 建，不加新 skill。
  **一條 task ＝ 一個 PR ＝ 最小可獨立變綠的變更**，執行 agent 不改 `tasks.md`，勾依 merged PR 補。
  **新判定不再進 `check_docs.py`**（284/285 行）：各自單檔、pre-commit 迴圈逐支跑。
  Loop engine（派工器、PR 合併／退回計數、`## 學到的` 撈回）**整包下一輪**，等第一個 change 不靠 loop engine、由 LLM 逐步跑通再蓋。
  **死法**：連續 6 輪 `rounds.md` 的「changes 歸檔 N」不變 → 刪 `spec_merge.py` 與 `docs/changes/`；
  第二條死法（歸檔 ≥3 且 SPEC.md 從沒刪過 Requirement）**2026-10-16 成立並執行**：本 repo 的 skill 行為 Requirement 全數拿掉，
  `SPEC.md` 只記工具行為，改 `commands/*.md` 不開 change；`spec_merge.py` 與 `docs/changes/` 留著，被安裝的 repo 照用。
- **2026-09-17**｜`guard-bash.mjs` 有**總開關** `CC_GUARD_BASH=off`（設在
  `~/.claude/settings.json` 的 `env`，重開 session 生效）｜使用者決定：這支已因誤擋被放寬三次，
  逐條追趕追不完，而誤擋現場沒有出口時，agent 會改用 python 寫檔之類的手段**完全繞過守衛**
  （BACKLOG 9 就是這個現象），那比一個明確、可稽核的開關更糟。
  **只有使用者按得動**：讀 hook 進程自己的 `process.env`，agent 在 Bash 指令前面塞
  `CC_GUARD_BASH=off <指令>` 是設在它的子 shell，本進程讀不到。
  同日一併放寬三條誤擋：`git push --delete`（刪遠端分支，跟 force push 是兩件事）、
  `git branch -d`（git 自己就會拒絕未合併的，`-D` 照擋）、`git clean -fdX`（只刪被
  `.gitignore` 忽略的檔，`-x` 照擋）。`git reset --hard` **不放寬**——沒有可靠的判斷依據
  （clean tree 也擋不住 `--hard HEAD~3` 丟 commit），交給總開關。
  **死法**：開關被設成 `off` 常駐超過 30 天＝這支 hook 沒人要，整支拆掉；
  或任一次因為開關開著而真的丟了資料，改成單次授權制（一次放行一條指令）。
- **2026-09-16**｜四支寫入型 skill（`cc-close`／`cc-gate`／`cc-handover`／`cc-harness`）**解除
  `disable-model-invocation: true`**｜使用者決定：硬擋連「使用者在對話裡說收輪」都擋，agent 只能
  請使用者改打 `/cc-harness:cc-close` 全名，太卡。自派的防線改由被安裝 repo 的 `AGENTS.md`
  「`/cc-close`／`/cc-gate`／`/cc-handover` 使用者叫才跑」承擔；`test_skills.py` 的
  `check_side_effect_grade` 對寫入型不再斷言該欄位（斷言註解保留，可一鍵恢復）。
  **死法**：任一寫入型 skill 再出現「使用者沒叫、agent 自派」產出孤兒檔 ≥2 次，把欄位與斷言加回。
  **2026-10-16 例外**：`/cc-gate` 改成 agent 該自派（見〈skill 家族成員〉同日條）；自派模式不寫檔，不會產孤兒檔。
- **2026-09-03**｜`UserPromptExpansion` hook 事件**存在且 payload 帶 skill 名**。
  實測自 Claude Code 2.1.259 的 `HOOK_EVENT_REGISTRY`（`strings` 抽二進位檔）：
  summary 是「When a user-typed slash command expands into a prompt」，欄位
  `expansion_type`／`command_name`／`command_args`／`command_source`／`prompt`，
  matcher 比對 `command_name`。**所以不必退回只用 `PreToolUse` 記。**
  計畫 P1 那條 `[需確認]` 由此結案。
- **2026-09-03**｜`InstructionsLoaded` 事件存在，欄位 `file_path`／
  `memory_type`(User\|Project\|Local\|Managed)／`load_reason`(session_start\|
  nested_traversal\|path_glob_match\|include\|compact)／`globs?`／`trigger_file_path?`／
  `parent_file_path?`，每載入一個指令檔觸發一次。P6 的常駐總量分子直接從它取，
  不必自己加字元。
- **2026-10-29**｜**歷史文件清理**（工單 harness-slim-split 2.3）：刪 10 份交接單（8 份已 closed／done／superseded；
  `r5-p6` 的 gate 積壓與 P3 A/B 已被 10-16～10-20 的 gate 改制與 A/B 作廢取代；`cloud-env-effort` 的 `/cc-cloud-env` 10-18 已刪、主線在 BACKLOG #15）。
  留 6 份仍有未驗項的 open 交接單。已完成的計畫 `harness-optimize`、`loop-engine` 與目標已移除的 `cursor-guard-userlevel-kickoff`
  搬 `docs/archive/plans/`；`cloud-orchestrator`（R3–R4 未開始）留在 `docs/plans/`。`docs/ab/` 刪。
- **2026-10-29**｜**`hooks/guard-bash.mjs` 檔頭拿掉歷史**（工單 harness-slim-split 2.1）：只留現在擋什麼、放什麼；負向驗證清單刪（與測試重複）。
  搬出來的由來：前景 `wait-for-run.js` 那類 2026-09-23 加（近 30 天 4 次「Command timed out after 10m」全是它）；
  push gate 那類 2026-10-20 移除（`git show 4f5bacd`）；遠端寫入 2026-10-26 加，同日收窄拿掉 `scp`、`rm -r/-f`、`mysql … <`、`wp db query`
  （日常上傳圖片每張跳兩次確認，使用者因此把整支 guard 關掉），出處 `docs/reviews/2026-10-21-blog-audit-session-postmortem.md`；
  `CC_GUARD_BASH=off` 逃生門的理由：這支已因誤擋放寬三次，與其逼出「改用 python 寫檔」繞過，不如給可稽核的總開關。
- **2026-10-29**｜**常駐載入只算一次：`check_docs.py` 第 7 類移除，上限 6,500 與 ⚠️ 搬進 `hooks/session-start.sh`**（`/cc-audit`，工單 harness-slim-split 2.2）。
  理由：兩邊同一份公式、第 7 類只警告不紅，開場那行每個 session 都看得到；拿掉後 `check_docs.py` 從 283 降到 249 行，BACKLOG 新檢查才放得下。
  測試改成 `test/session-start.test.sh`。下面 10-18、09-04 兩條講第 7 類的，上限數字與推導仍有效，守的位置改成 session-start。
- **2026-10-18**｜**常駐載入預算（`check_docs.py` 第 7 類）改成只警告不紅**，使用者定案（寫死值掃描 §1c）。
  理由：它複製進下游 pre-commit 後讀的是**提交者本人**的帳號 CLAUDE.md＋MEMORY.md，個人檔一大就在每個裝了 harness 的 repo 都 commit 不了；
  repo 自己的那份已由第 1 類 `AGENTS.md` 4,000 上限擋。上限數字、公式、SessionStart 那行不變。同批：pre-commit 找不到 `python3` 改放行（CI 仍跑）。
  **翻案條件**：常駐總量連續 3 輪收輪都超 6,500 且沒人處理 → 改回本 repo 限定的紅燈。
- **2026-09-04（P6）**｜**常駐載入上限＝6,500 字元**，由 `tools/check_docs.py` 第 7 類守。
  範圍：帳號 `~/.claude/CLAUDE.md` ＋ repo `AGENTS.md`（沒有才看 `CLAUDE.md`）
  ＋ `~/.claude/projects/<dir>/memory/MEMORY.md`。
  **不用中位數，用目標形態構造**：帳號 `CLAUDE.md` 1,500 ＋ `AGENTS.md` 4,000
  （＝`CHAR_BUDGETS` 既有那條）＋ `MEMORY.md` 1,000 ＝ 6,500。三個數字自此互相自洽，
  改任一個要同時檢查另外兩個。
  **為什麼放棄計畫寫的「中位數 ×1.1」**：實測樣本（`harness.log` 去重後最近 5 個 session，
  N ＝ 16,698／4,436／3,585／4,436／4,436）裡有 4 個來自**沒有 `AGENTS.md`** 的 repo，
  中位數 4,436 × 1.1 ＝ 4,879 因此涵蓋不了 `AGENTS.md`：`templates/AGENTS.md` 骨架 460 字
  就吃掉一半餘裕，`MEMORY.md` 長到 835 字即破——新裝 plugin 的 repo 幾個 session 內必紅。
  分母取錯不是把上限調高的理由，是重訂分母。
  **4,879 → 6,500 是取樣修正，不是放寬，不構成調高上限的先例。之後仍然只降不升。**
  **相依**：帳號 `CLAUDE.md` 現況 3,585，比這個分配裡的 1,500 多 2,085。
  在它降下來之前，6,500 的餘裕是被借走的（見 `BACKLOG.md`）。
  公式與 `hooks/session-start.sh` 是同一份，`test/check-docs-resident.test.sh`
  第 4 項比對兩邊的 N，分岔就紅。
  帳號 `CLAUDE.md` 不存在（CI、新 clone）＝整類跳過，不當紅。
  死法：連續 6 輪沒紅，且改任何一個常駐檔都要先算它 → 改成只印不擋。
- **2026-09-04（P6）**｜`check_docs.py` 單檔行數上限 **250 → 285**（現況 282）。
  理由：安裝是 `cp tools/check_docs.py scripts/` 單檔複製，`commands/cc-harness.md`
  與 `templates/hooks/pre-commit` 兩處都寫死單檔，拆檔要同時改那兩處＝比第 7 類本身還大。
  翻案條件：下次再需要加判定時，先拆檔再加，不再調高這個數字。

- **2026-09-03**｜`commands/*.md` **吃** frontmatter 的 `allowed-tools`／`argument-hint`／
  `disable-model-invocation`（計畫 P3 那條 `[需確認]` 由此結案）。兩種證據：
  （a）二進位檔 2.1.259 的 `TXo()` 載入 `~/.claude/commands` 與 `<repo>/.claude/commands`，
  對每個 `.md` 呼叫 **`FWe(frontmatter, content, name, "Custom command")`**——與 `SKILL.md`
  同一支解析器，欄位表含 `name`／`description`／`model`／`allowed-tools`／`disallowed-tools`／
  `argument-hint`／`arguments`／`disable-model-invocation`／`user-invocable`／`effort`／`shell`；
  （b）headless 實測（臨時檔已刪）。
  **但三個欄位的實際語意不同，白名單要挑對欄位**：
  - `disable-model-invocation: true` **有效且是硬擋**。實測錯誤原文：
    `Skill <name> cannot be used with Skill tool due to disable-model-invocation.`
    使用者自己打 `/<name>` 不受影響。
  - `disallowed-tools: Bash` **有效**，工具被移除，實測回 `Permission to use Bash has been denied.`
  - `allowed-tools: Read` **不收斂工具**——實測該指令內 Bash 照跑。它是「預先放行」不是白名單。
    **所以 P3「allowed-tools 收成逐條」要改用 `disallowed-tools`**，或接受 allowed-tools 只是文件用途。
  - `argument-hint` 只是 UI placeholder（解析路徑已確認，無執行期行為可黑箱測）。
  順帶實測：`~/.claude/commands/` 與 `.claude/commands/` 在 2.1.259 內部標記
  `loadedFrom: "commands_DEPRECATED"`——官方在推 `skills/`，強化 P5 搬 plugin 的方向。

## 帳號層規則

- **2026-10-18**｜**帳號 `~/.claude/CLAUDE.md` 只寫平台設定管不到的**，使用者定案（`/cc-root` 推薦的 L3）。
  刪：仲裁序、語言節（留「只管對話回覆」一句）、冰山第 5、6 條、〈問題就只是問題〉（併入第 4 條）、
  〈帳號層寫入邊界〉（權威改為 `hooks/guard-userlevel.mjs` 檔頭）、Direct Mode 的「跑 gate」、commit 節的 lint 句；
  `eli5.md` 刪語言段與「3 行摘要」段。4,012 → 2,842 字。
  理由：同一偏好有 3–4 份（組織指令、`settings.language`、本檔、`eli5.md`），衝突靠仲裁序在讀取時解，C1／C5／C10 掛著沒人修。
  前提實測：desktop 開的 `claude -p` 子程序看得到組織指令與 `# Language` 區塊；**純終端機與 cloud 沒驗**。
  **翻案條件**：任一入口實測缺組織指令或 `# Language`，把對應的那段加回帳號 `CLAUDE.md`。
- **2026-10-20**｜**`eli5.md` 的「精簡＋長內容寫檔、回覆給路徑＋3 行摘要」段加回**（部分翻案上一條）。
  理由：組織指令只寫「依複雜度調整長度」，不等於精簡上限；刪掉後回覆變長，使用者回報「動不動就一頁」。
  實測：session「GTM MCP 伺服器整合評估」問一句「能不能合進來」回 956 字／20 行，下一題回 1,826 字／30 行。
- **2026-10-20**｜**帳號 `CLAUDE.md` 的 10-18 瘦身回溯**（翻案 2026-10-18 那條的刪除部分），使用者定案。
  補回：仲裁序、冰山第 1 條「預設精簡」、第 5 條「明說完整／詳細才全文」、第 6 條「結尾不接反問或新提案」、
  〈帳號層寫入邊界〉（原替代品 `guard-userlevel` 已刪）。10-18 之後的新條文保留（wrap_up 規則改為第 7 條）。
  理由：使用者回報 10-18 後 agent 發散、好奇亂做、動不動輸出兩頁。觸發的不是 10-18 寫的語言翻案條件。
  帳號層設定 repo commit `7ae3d83`。行為差異要新 session 才看得到，未實測。
- **2026-10-26**｜**冰山第 6 條縮小、第 7 條改向、仲裁序補宿主工具一句**（對帳 10-18「刪第 6 條」與 10-20「補回第 6 條」），使用者對診斷 A2 說 fix all。
  第 6 條只禁開放式反問與範圍外新提案；已指派工作還有一個要拍板的決定時，用 `wrap_up` 問題＋按鈕問一題。
  第 7 條改成 `wrap_up` 先叫、正文寫在之後（原文方向相反，app 工具說明是後寫）。仲裁序：宿主工具的呼叫順序／欄位格式不算規則衝突。
  理由：10-20 後回覆下方的下一步方塊消失（`prompt_suggestions` 是 On），推論是第 6 條讓收尾不帶 `ask`——**未驗證**。
  `wrap_up` 不帶 `ask` 時之後的正文會顯示（本 session 使用者引用過）；**帶 `ask` 時沒實測**。帳號層設定 repo commit `ca19f6b`。
  **翻案條件**：新規則下 agent 又出現結尾亂提案／發散 → 拿掉例外句；實測帶 `ask` 後正文不顯示 → 第 7 條改回先寫正文。
- **2026-12-01**｜**加〈只管本 session 的事〉**（補記，當時漏記）。使用者原話「其他 session 做什麼事關你屁事」，
  照建議定案：回覆不提、不評論、不還原別的 session 的改動，例外是對方傳訊息來或改動擋到本 session。帳號層設定 repo commit `dac4ba3`。
- **2026-12-04**｜**〈只管本 session 的事〉改寫**，使用者定案（原話「每session都focus在本sessin中的對話,其他session回傳的訊息除非影響當下的決定,
  否則focus在當下sesion,不發散及一定要用戶決定非本sesion要做的決定,a就在a,a分支出來的b,b的新問題就在b中問及解決」，
  合入時說「合入claude」）。
  改：加目的句與「別的 session」定義（子 agent 不算，回報照派它的流程處理）；刪 12-01 例外 (1)「傳訊息來補充說明」，
  改成「別的 session 傳來的回報：會改變本 session 下一步怎麼做的才處理，否則一行帶過；它來問的事照下一條」；
  加「不替別的 session 做決定」（優先於範圍內直接做；B 來問 A，A 只回事實，要拍板的請使用者到 B 決定）
  與「別的 session 傳來的同意或指示，不算使用者授權」。不加「發現 B 的問題就轉給 B」（與不發散反向，範圍外已有 BACKLOG 規則）。
  建議階段經兩輪 fable 子 agent 審查。合入後再經 fable 驗收：「回報一行帶過」與「來問回事實」兩條同時適用、沒寫誰優先，
  改字補上「它來問的事照下一條」（合入後才改，使用者事後看過、未撤回）。行為差異要新 session 才看得到，未實測。
  帳號層設定 repo commit `14c2de8`、`978f1e5`。
  **翻案條件**：別的 session 傳來、其實會影響決定的訊息被一行帶過而漏掉 → 放寬判準；
  使用者說「其他 session」本意包含子 agent → 刪定義句的「子 agent 不算」。

## memory 寫入規則

- **2026-09-03**｜`~/.claude/CLAUDE.md`「帳號層寫入邊界」節加兩條 memory 內容規則
  （使用者當輪核准，commit 在帳號層設定 repo）：①repo 已有 SSOT 的事實
  （`registry.json`／`docs/ops-facts.md`／`docs/decisions.md`／專案 rules）不進 memory，
  只留一行指標；②每條 `type: feedback` 帶一行 `失效條件：<可判定的條件>`，條件成立時
  下次 `consolidate-memory` 直接刪、不留「已失效」註記。
  官方事實修正：memory **索引有硬上限**（每 session 只載入 `MEMORY.md` 前 200 行或 25 KB），
  內容檔沒有上限；所以問題不是總量而是重複與失效。
  **死法**：兩條規則上線後 memory 仍每月新增 >5 條重複 → 規則無效，改用 hook 擋寫入路徑。
- **2026-09-03**｜另一個專案 repo 的 memory 照這兩條整理過一次：
  **20 條 → 7 條**，`MEMORY.md` 3,930 → 2,030 字元。動作四類：3 條同主題紀律合併成一條；
  1 條部署事實搬進該 repo 的 `docs/ops-facts.md`；1 條已被該 repo 文件涵蓋故刪；
  1 條已失效（2026-08-31 進入直接做模式）故刪。
  另有 **7 條 harness 治理類搬到本 repo 的 memory**（原本躺在那邊只因當時 harness 工作在那做）。
  實例佐證規則①：原 `account-layer-write-permission-split` 抄了一份路徑清單，且已與
  CLAUDE.md 走針（它寫 `commands/`／`output-styles/` 可寫，CLAUDE.md 寫的是未經核准不得改）。

- **2026-09-03**｜**內建 `/goal` 不取代帳號層「做完才叫做完」那段**（P1→P3→P4 順延三次，本輪定案）。
  實測（2.1.259 `strings`）：`/goal` 存在，機制是「使用者設一個完成條件 → 每輪後由另一個
  evaluator 判定是否達成 → 沒達成就繼續做」（原文：`Approving sets this as the session goal,
  like running /goal: after each turn a separate check decides whether the condition is met,
  and Claude keeps working until it is.`），另有 `Goal achieved`／`Goal could not be achieved`、
  `restoreGoalFromTranscript`／`tengu_goal_restored_on_resume`（resume 會還原）、
  `CLAUDE_CODE_GOAL_CHECKIN_MINUTES`（閒置時注入 check-in）、`modelProposedGoals` 設定。
  **不能取代的理由**：`/goal` 是 **session 級、要人當場設**的一次性條件，`claude --goal` 實測
  **不存在**（`error: unknown option '--goal'`），所以 harness 無法讓它自動常駐；
  而「做完才叫做完」要在**每個 session、沒人設條件時**就生效。兩者是不同層：
  規則是預設值，`/goal` 是單輪加碼。
  **翻案條件**：出現可在設定檔或 CLI 常駐指定 goal 的官方介面（`--goal` 或 settings 鍵可用）
  → 那段散文改成「開輪時設 `/goal`」＋保留一句底線。

## plugin 化（P5）

- **2026-10-17**｜**新增 mod `hooks/cc-watch.tsx`（plugin 第一個 hooks module，與 settings hooks 同在 `hooks/hooks.json`）**：
  回合結束時，若改了程式檔（`.md`／`.txt`、暫存、memory 不算）之後沒有測試／lint／build、子 agent、gate skill 或瀏覽器呼叫，
  就提醒（對話插一行系統訊息＋toast＋狀態列 ⚠；`turn.complete` 回傳 text 在 Desktop 不顯示，實測過；
  不論回合怎麼結束都檢查，另掛 `classic.Stop` 備援，一回合只報一次）；
  只標示不擋，子 agent 的回報不動。輸入框上方常駐一行狀態：
  本 session 改過未 commit 的檔數、領先／落後、BACKLOG 條數，領先 >0 且有 upstream 時顯示 Push 鍵、未 commit >0 時顯示 Commit 鍵（外框）；
  兩鍵都只把字填進輸入框、使用者按 Enter 才送（`prompt.submit` 排隊約 5 秒，比手打慢，實測後改）；
  「詳細」鍵或 `/cc-watch` 才開面板（Desktop 把面板塞在右側欄、位置不能指定，所以不自動開）。
  2026-10-18 擴充（使用者定案）：狀態列加目前分支 PR 與檢查結果（`gh`，60 秒；gh 不能用就不顯示）；顏色只用黑白灰＋紅（紅＝要處理：未 commit、落後、檢查失敗、⚠；反白＝執行中；使用者否決多色）；面板補 context％、花費、我開著的 PR。
  **不做**：金鑰遮罩、危險指令確認、回合進度（秒數與內建的重複且有延遲，實測後拿掉）——使用者否決。
  依據 `docs/reviews/2026-10-17-mods-hooks.md` §5 的 A、B。設計 skill 提醒（同報告 A 列）延後。
  **翻案條件**：一週內使用者說提醒是誤報 ≥3 次 → 收窄「改程式」或放寬「驗證」的判斷；面板沒人看 → 拿掉面板，只留提醒。
  **2026-10-20 停用**（使用者定案，0.4.53）：`hooks.json` 拿掉 `modules`。
  理由：回合結束塞進對話的「⚠ 沒跑測試」系統訊息，疑似讓下一輪 agent 自己跑去驗證、多做事（10 個 session 出現過）；與帳號 `CLAUDE.md` 瘦身回溯同一批。
  **2026-10-29 移除原始碼**（`/cc-audit`，工單 harness-slim-split 1.1）：`cc-watch.tsx`、`cc-watch-logic.ts`、`code-path.mjs`、`types/`、測試一起刪。
  要恢復從 git 撈 `ab701cc` 之前的版本，再把 `"modules": ["./cc-watch.tsx"]` 加回 `hooks/hooks.json`。

- **2026-10-17**｜**新增 `hooks/guard-userlevel.mjs`：寫入帳號層（`~/.claude/**`、`~/.claude.json`、`~/.agents/**`）前回 `ask`**，
  使用者定案。放行 `~/.claude/projects/*/memory/**`、`~/.claude/plans/**`；讀一律放行。是 ask 不是 block（多點一下，不是不准）。
  Bash 判斷照字面路徑，heredoc 內文不剝（直譯器內文要「整個字串字面值就是帳號層路徑」＋寫入跡象才算）。
  回放近 30 天 42,249 次工具呼叫：會問 448 次（1.06%），抽查近乎全為真的寫帳號層（邊角：python 改 repo 檔、內文含 `'~/.claude.json'` 字面值），專案內一般 coding 不問。
  總開關 `CC_GUARD_USERLEVEL=off`。**翻案條件**：一週內使用者因誤問按「允許」≥5 次 → 收窄判斷；
  發現漏網的帳號層寫入 → 補規則並加進 `test/guard-userlevel.test.mjs`。

- **2026-09-04**｜**沒有 `$ARGUMENTS` 的 command，使用者打的參數會被整段丟掉**，不是接在後面。
  實測（2.1.259，headless，臨時 command 已刪）：同一支 command 本文要求回報「這段之後看到什麼」，
  `argument-hint` 有、`$ARGUMENTS` 無 → 回 `SAW:NONE`；把本文改成 `SAW:$ARGUMENTS` 後
  打同一句 → 回 `SAW:BANANA777`。
  `test/test_skills.py` 的 `check_argument_contract` 守兩邊對得上。

- **2026-09-04**｜`claude plugin validate <path> --strict` 是 P5 的驗收指令，**存在且會擋**。
  實測：`commands`／`hooks` 指到不存在的路徑時 exit 1 並指名；補上後 `✔ Validation passed`。
  `claude plugin details <name>` 需要先安裝（沒有 `--plugin-dir`），所以 token 成本投影
  要等實裝那步才有。

- **2026-09-04（輪 2，兩次修正後的定稿）**｜**command 走原始 repo，hook 走安裝快取——
  同一個 plugin 兩種行為。** 輪 1 記成「全部走快取，不 bump 等於沒改」是錯的；
  輪 2 第一次更正記成「全部走原始目錄」也是錯的。實測三次才收斂：
  - **command 走 repo**：改一支 plugin command 的本文、不 bump、直接 headless 呼叫
    → 新本文生效；同一支印出 `CLAUDE_PLUGIN_ROOT=~/Documents/3.AGENT/cc-harness`。
  - **hook 走快取**：PreToolUse 的錯誤訊息印出
    `…/plugins/cache/cc-harness/cc-harness/0.1.3/hooks/guard-bash.mjs`，當時 repo 已是 0.1.4；
    再在 `hooks/session-start.sh` 插一行標記、不 bump、開新 session → 標記**沒有**出現。
    版本在 **session 開始時釘住**，所以 update 完還要重開 session。
  - `installed_plugins.json` 的 `installPath` 指快取，`known_marketplaces.json` 的
    `installLocation` 指 repo——兩個路徑同時存在，這就是兩種行為的來源。
  **後果**：改 `hooks/`／`tools/` 要 bump＋`claude plugin update`＋重開 session；
  改 `commands/`／`templates/` 不用。`tools/check-plugin-sync.sh` 因此只比前兩個目錄。
  **教訓**：輪 1 只看到「快取沒變」就推論「快取是載入來源」，輪 2 只看到「command 是活的」
  就推論「全部都是活的」。兩次都是拿一個元件的觀察去蓋全部。

- **2026-09-04**｜**`plugin.json` 不要宣告 `hooks`——`hooks/hooks.json` 是標準路徑，會自動載入。**
  兩邊都有 → `Duplicate hooks file detected` → **整個 plugin `failed to load`**，
  四個 hook 全部沒跑。`claude plugin validate --strict` **驗不出來**（加回去重測，仍回
  `✔ Validation passed`），唯一看得見的地方是 `claude plugin list` 的 Status。
  這個 bug 從輪 1 實裝起活了一整輪，被第二個 repo 的 `/cc-harness doctor` 抓到。
  對策：`tools/check-plugin-loads.sh` 進 `test/run-all.sh`，讀 `plugin list` 的 Status。
  **死法**：官方哪天讓 `validate` 自己驗載入期錯誤，這支就多餘，拆掉。

- **2026-09-04**｜**`plugin.json` 不吃 `env`**，所以計畫 P5 那條「plugin settings 帶
  `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`／`CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`」
  **做不到**。實測：加上去 `--strict` 回 `Unknown field 'env'. Claude Code ignores it at load time.`
  唯一落點是 `~/.claude/settings.json` 的 `env` 區塊——但那是**全帳號行為改動**，
  與「不做跨專案共用產物：定義可全帳號，行為只作用當前 repo」相衝，所以**不做**，
  留 BACKLOG 一行等使用者拍板；拍板後由 LLM 改 `~/.claude/settings.json` 並在 `~/.claude` commit（帳號 `CLAUDE.md` 寫入邊界的但書）。

- **2026-09-04**｜`CLAUDE_PLUGIN_ROOT` 在 command 本文的 Bash 區塊會展開，
  且 `directory` source 時等於**原始 repo 路徑**。所以 `cc-harness.md` 直接寫
  `${CLAUDE_PLUGIN_ROOT}/templates/`、`${CLAUDE_PLUGIN_ROOT}/tools/check_docs.py`，
  不再需要 `~/claude-harness/` 那條死路徑。

- **2026-09-04**｜實裝時**必須同時移除 `~/.claude/settings.json` 的四個 harness hook**。
  它們與 plugin 的 `hooks.json` 指到同兩支腳本，兩邊都在＝每個事件跑兩次，
  `harness.log` 雙倍計數、開場那兩行印兩遍。已移除（`hooks` 鍵整個沒了），
  guard-bash 這第五個 hook 只由 plugin 提供。

- **2026-09-04**｜`claude plugin validate .` 在 `plugin.json` 與 `marketplace.json` 都存在時
  **只驗 marketplace，plugin.json 被跳過**。所以 `test/run-all.sh` 改成逐檔驗兩份。

- **2026-09-04**｜兩處落點偏離計畫的目標形態，**刻意**：
  `check_docs.py` 放 `tools/` 不放 `scripts/`（plugin 出貨的都在 `tools/`；per-repo 複本
  才叫 `scripts/check_docs.py`，`templates/hooks/pre-commit` 兩個路徑都找）；
  測試放既有的 `test/` 不新開 `tests/`（一個目錄勝過兩個）。
  **死法**：下一輪若有人找不到這兩支而重建一份，就是落點選錯，改回計畫寫的路徑。

- **2026-09-04**｜`tools/check_docs.py` 的 BACKLOG 條數上限**以 `BACKLOG.md` 檔頭自己寫的
  「上限 N 條」為準**，檔頭沒寫才用預設 20。理由：本 repo 檔頭寫 12、腳本預設 20，
  兩份事實且使用者只會讀到檔頭那份。

- **2026-09-04**｜`check_docs.py` 的 BACKLOG 判定原本**對表格式 BACKLOG 完全失效**：
  項目 regex 只認 `- x`／`1. x`，本 repo 的 BACKLOG 是 markdown 表格，所以條數與行長兩項
  都在報綠卻什麼都沒驗。補上「第一格是純數字的表格列」後立刻抓到 5 條超長（含 R2／R3 就寫進去的）。
  教訓：閘寫完要餵一份**確定該紅**的輸入，綠燈本身不是證據。

- **2026-09-06**｜`/cc-harness` 的作用範圍**收斂到當前 repo**：拿掉第二段第 4 項
  「唯讀比對全域層」（帳號 `CLAUDE.md`／`output-styles/eli5.md`／`claude plugin list` 在場與否）。
  理由：本 skill 是 repo 骨架的閘，帳號層歪掉要靠帳號層自己的閘抓，一支 skill 同時管兩層
  等於在 repo 的體檢報告裡混進使用者當下不能處理的東西。唯一保留的跨層讀取是
  `check_docs.py` 第 7 類（常駐載入預算），它需要帳號 `CLAUDE.md` 與 `MEMORY.md` 當分子。
  **翻案條件**：出現「帳號層缺件導致 repo 端 harness 靜默失效」的實例，且沒有其他閘會抓到。

- **2026-09-13**｜新增 `templates/.claude/settings.json`：只宣告 `extraKnownMarketplaces`
  （`source: github`／`roylam-beep/cc-harness`）＋ `enabledPlugins`，**不放 hook**。
  理由：cloud session 是另一台機器，只讀 repo 內 commit 過的檔，`~/.claude/` 拿不到；
  沒有這張紙條，cc-* 在 cloud 不存在。來源不可寫本機那份的 `directory`＋絕對路徑。
  既有 `.claude/settings.json` 依表不動、不合併 JSON，缺宣告改由 **W4.4** 報。
  ~~**[需確認]**：private marketplace 能不能裝~~ → 2026-10-03 實測結案，見本節末條。
- **2026-09-28**｜本機 project scope 卡舊版的修法是**逐 repo 跑 `claude plugin update cc-harness --scope project`**，
  不是 `uninstall --scope project`。實測四個 repo（0.2.9／0.3.4 → 0.4.4）版控檔零變動。
  `uninstall` 預期會一起拿掉 repo 版控裡 `.claude/settings.json` 的 `enabledPlugins`（未實測），等於拆掉上一條的 cloud 紙條。
  `claude plugin update` 不帶 `--scope` 只更新 user scope。
- **2026-10-03**｜**cloud 全新 repo 取得 cc-* 的路：repo 改 public＋cloud 環境 Setup script 安裝**，不靠各 repo 自己宣告。
  Setup script（環境 `ccharness`）：`claude plugin marketplace add roylam-beep/cc-harness`、`claude plugin install cc-harness@cc-harness`，
  各加 `|| true`、外包 `command -v claude`、結尾 `exit 0`；Network 要放行 `github.com`。三條實測：
  ①全新測試 repo（無任何 cc-harness 內容）開場即有 `cc-harness:*`，`/cc-harness:cc-harness` 跑完開了第一個 issue；
  ②session **中途** `claude plugin install` 回成功，但 Skill 呼叫得 `Unknown skill`——清單開場固定，只能在開場前裝；
  ③沒掛進該 session 的 private repo，git 讀不到（`could not read Username`）——所以 private 時全新 repo 拿不到 plugin，2026-09-27 改 public。
  公開前掃全歷史 53 commit：憑證／帳號 ID／客戶名 0；現行檔本機路徑已清，歷史不改寫。BACKLOG 11 結案。
  連帶：「setup script 只能存在環境設定」與本實測一致；「cloud 不裝 `enabledPlugins`」本輪未驗。
  **翻案條件**：Setup script 安裝在 session 開頭報錯，或 claude.ai 代管 marketplace（`claude plugin marketplace add --claudeai`）能裝 private。

## skill 家族成員

- **2026-12-23**｜**`/cc-root` 不寫死派幾個子 agent：追根、提案、紅隊派幾個由主 agent 照題目大小決定，小到不值得派就不派並標「未派」**，使用者定案（「不寫死多少子agent」）。
  依據：以 Opus 5.6 為標準跑官方稽核流程（`claude-api` skill 的 `prompt-audit`）；官方遷移指南寫 Opus 5 這一系比舊模型愛派子 agent，每個都要重讀一遍背景。
  同批：`/cc-show` 拿掉指到 `artifact-design`／`artifact-diagramming` 的那句（本機找不到這兩支）；`/cc-explain`、`/cc-next` 的行數與句數上限改成講讀者要什麼；`/cc-close` 拿掉「安靜做完」（0.8.3）；
  `/cc-map`、`/cc-trim` 拿掉「不寫暫存檔／不建任何檔」，報告放哪照使用者的輸出樣式（使用者定案：兩邊打架時輸出樣式算數）。
  **未驗**：改後沒實跑 `/cc-root`；獨立追根被跳過的頻率、根因品質有沒有掉都沒量。**翻案條件**：未定。
- **2026-12-23**｜**`/cc-grill` 只問使用者才知道的事（目標、界線、預算、取捨），做法由模型查證後決定；`/cc-close` 回報改白話、使用者習慣類教訓改建議加進帳號 `CLAUDE.md`**，使用者定案（「照定案版改」，經 Fable 兩輪審查）。0.8.2／0.8.2-agy.1。
  依據（12-22 的 Opus 5.6 對話）：grill 4 題有 3 題在問做法，使用者 2 題回「你來告訴我做法」；cc-close 把「教訓升格：A 5／B 0／C 3」原樣印給使用者；「說寄就現在寄」只寫進單一客戶資料夾，別的專案讀不到。
  同批改帳號 `CLAUDE.md`：安全紅線升到仲裁序第 4；寫真實帳戶前對象與內容都要使用者認過，缺一樣問一句就停——這是 11-29「不零散問、直接進訪談」的例外；下令就現在做；查得到的自己查；硬規則不放 memory。gads-skills 的 `gads-live-ops` 也改了一條。
  不做：`cc-setup` 客戶資料夾模式、commit 前檢查改預設不裝、範本拿掉「hook 清單」節（當天沒有出事的紀錄）。
  **未驗**：新文字只用當天的指令紙上推演，沒開新對話實測；弄錯「要做哪件事」這種錯擋不住。
  **翻案條件**：兩週內使用者嫌「問太多」或「又搶做」合計 3 次 → 重議帳號 `CLAUDE.md` 那兩條；grill 自己決定的做法被使用者推翻達 3 次 → 改回做法也問。

- **2026-12-20**｜**`/cc-setup` 設回 `disable-model-invocation: true`（只有使用者打斜線指令才跑）；`cc-batch`、`cc-close`、`cc-handover` 不鎖**，使用者指派（先問四支都鎖的建議，看完代價後說「那只鎖setup」）。隨 0.7.39 出，沒另外升版。
  - 只對 `cc-setup` 推翻 09-16「四支寫入型解除硬擋」；另外三支照舊靠「使用者開口才跑」。
  - 依據（掃本機 1,313 份逐字稿，看模型叫 skill 時使用者前一句有沒有相關字眼；關鍵字比對，抓得粗，續接的 session 會重複計）：
    `cc-setup` 模型叫 3 次，只有 1 次使用者有開口，另 2 次是同一則無關訊息（重複計，實際 1 件）；`cc-close` 42 次有 40 次開口（另 2 次是對話摘要後接續）、`cc-batch` 16／16、`cc-handover` 14 次有 13 次。
    四支都鎖的話，使用者用講的叫起來的 70 次（40＋16＋13＋1）都得改打斜線指令——09-16 解除的原因就是這個。
  - `test/test_skills.py` 那三行註解掉的檢查沒放回：它會要求每支會寫檔的 skill 都上鎖，跟「只鎖一支」不合。
  **已驗**（裝上 0.7.39 後同一個 session 用 Skill 工具試叫 `cch-lite:cc-setup doctor`）：外掛裡的 command 一樣會擋。錯誤原文：`Skill cch-lite:cc-setup cannot be used with Skill tool due to disable-model-invocation. Ask the user to run /cch-lite:cc-setup themselves — it cannot be invoked via the Skill tool. Do not replicate this skill's workflow by other means — it is reserved for explicit user invocation.`
  錯誤本身就叫模型請使用者自己打、不要用別的方法照做，所以不必另外在規則檔補這句。
  **未驗**：Antigravity 版沒鎖（那邊有沒有對應欄位沒查）；使用者自己打 `/cch-lite:cc-setup` 跑不跑得起來（09-03 實測帳號層的可以，外掛的沒試）；鎖了之後 description 還佔不佔每個對話的用量；被誤叫那次有沒有真的寫出檔。
  **翻案條件**：30 天內使用者用講的要鋪設或體檢、被請去打斜線指令達 3 次 → 解鎖，改成 description 寫明「開口才跑」；`cc-close`／`cc-batch`／`cc-handover` 任一支出現使用者沒開口卻被叫、產出沒人認領的檔達 2 次（09-16 原條件）→ 該支也鎖。

- **2026-12-20**｜**`/cc-skillqa` 改名 `/cc-skill-audit`，以 Codex 版 `gpt-skill-audit` 為基礎改寫：預設精簡回報、`--score` 才給九項評分、`--deep` 才給量測與正反例推演、問題分四級、不再自動接 `/cc-map`**，使用者指派（貼上 `gpt-skill-audit` 全文說「以…為基礎那去改」「也改名,與codex的同名」；其餘三點訪談定案）。0.7.39／0.7.39-agy.1。
  - 推翻：12-14「固定九項評分＋結尾巢狀叫 `/cc-map`」，以及先前兩次否決：12-19 外部審查提的「cc-skillqa 不接 cc-map」、同日對照 Codex 版那輪提的「評分改成要求才給且不接 `/cc-map`」。**依據是使用者直接指示，不是翻案條件成立**：當時量到 `cc-skillqa` 在本機 1,310 份逐字稿手打 0、自叫 0（同一支腳本量 `cc-root` 是 13／42），沒有實跑資料支持哪一邊。
  - 照舊（使用者選）：模型可以自己叫、description 留觸發句；一批轉 `/cc-map`。新名用 `cc-` 前綴（使用者選，不用 `gpt-skill-audit`）。
  - 通過條件只留「每項 ≥7」（舊的「60 分以上」在每項 ≥7 時必然成立，沒有作用）。
  - 不搬：Codex 版〈格式驗證〉那步。實測官方 `skill-creator` 的 `scripts/quick_validate.py`：允許的欄位只有 6 個（不含 `argument-hint`、`disable-model-invocation`）；只收含 `SKILL.md` 的資料夾（給 `commands/` 回 `SKILL.md not found`）；對本 repo 自己的 `antigravity/skills/cc-skill-audit` 報 `Invalid YAML`（description 裡沒加引號的 `EN: `）。PATH 上第一個 `python3` 沒有 PyYAML，`/usr/bin/python3` 才有。
    `claude plugin validate --strict` 對未知欄位、`name` 跟資料夾名不符都沒報（我測的資料夾沒有外掛設定檔；`/cc-gate` 審查員另測帶 `plugin.json` 的最小外掛，回報同樣沒報）。多支一起審也不搬。評分表留在本文，沒拆 `references/`（`commands/` 是單檔）。
  **未驗**：整支沒實跑過——改完沒叫過，評測也沒重跑（要花用量）；`--score`、`--deep` 兩種深度沒有題目；新名跟既有的 `skill-auditor:skill-auditor` 相近，會不會搶觸發沒查；Antigravity 版只改文字。
  **翻案條件**：30 天內跑 3 次，有 2 次使用者接著要分數或要量測 → 預設改回帶分數；改名後使用者仍打 `/cc-skillqa` 達 3 次 → 補一支轉介；12-14 條「30 天內 3 次新建 skill 後模型沒叫」照舊，對象換成新名。

- **2026-12-20**｜**`/cc-root` 點名 skill 時看有沒有根源訊號：有（字面「根源／根因／追根／root／為什麼一直」，或給了症狀）就追根；沒給症狀先〈0. 撈症狀〉**，使用者定案（「我想用root的角度去優化,不斷拒絕」；兩個跑法選「先撈症狀再追根」）。0.7.38／0.7.38-agy.1。
  依據：同一段對話兩次被轉走——「我想用根源出手去優化這套skill」「我用這skill ,來根源出手去優化全套ads skill的水平」；連 cc-root 自己建議的改寫句「gads skill 一輪要 10 分鐘…」照舊字面也會被擋。「用這 skill」指的是 cc-root 本身，也被當成點名。
  - 推翻：11-11「點名 skill＝回一句就停」中「帶根源訊號也轉走」那半。沒有根源訊號的「審這支 skill／review 全 repo 的 skill」照舊轉 `/cc-skillqa`／`/cc-map`（11-11 怕的 44 萬 tokens 那種情況）。
  - 〈0. 撈症狀〉：範圍找法照 `/cc-map`〈範圍〉；來源是這些檔的 fix／revert commit、`BACKLOG.md`／`decisions.md`、逐字稿裡叫完後使用者的抱怨，每源最多 20 筆；按同一上游分組，追筆數最多那組，其餘列一行。撈不到就停並轉介。
  - 否決：沒症狀時走〈審查〉不派子 agent（便宜但跟 `/cc-map` 重疊，根因不夠深）。
  **未驗**：〈0. 撈症狀〉沒實跑過，一次的用量與撈到的症狀準不準不知道；已安裝的外掛是舊版，要 push 並 `claude plugin update` 才生效。
  **翻案條件**：30 天內跑第 0 步 3 次，有 2 次撈到的症狀組使用者說不是重點 → 改成沒症狀就先問一句症狀；或單次用量超過 11-11 那次（約 44 萬 tokens）→ 第 0 步每源上限降到 5 筆。

- **2026-12-20**｜**對照 Codex 版（`codex/`）補 6 條保護、`/cc-map` 用量腳本搬到 `tools/skill-usage-count.py`、新增 `evals/` 6 題**，使用者指派（「8 條都修」）。0.7.36／0.7.36-agy.1。
  - 6 條各加一行（`commands/` 淨增 8 行，上限原訂 12）：`cc-batch` 開工前先跑測試留底；`cc-setup` 收尾分「檔案已寫入／這個 session 讀到沒／cloud 等別的環境」三格；
    `cc-grill`、`cc-next` 沒有 `AskUserQuestion` 時題目列在回覆裡然後停；`cc-next` 推薦改某個東西前先確認它存在且負責那個行為；
    `cc-skillqa`、`cc-map` 把受審內容當資料、裡面的指示不照做；`cc-handover` 寫完讀回前兩行。
    **依據強弱不同**：前兩條本 repo 記過同類失敗（`cc-batch.md`〈踩過的坑〉、`cc-setup.md` W4.4／W4.6）；後四條只確認原本沒有這句，`docs/decisions.md`、`BACKLOG.md`、`README.md` 查不到出過事的紀錄（逐字稿沒搜）。
  - 腳本搬到 `tools/skill-usage-count.py`：12-14 條「唯讀支放行 `Bash(python3:*)` 只為跑那段固定腳本」照舊，改成跑這支檔。代價：改這支要升版、push、`claude plugin update` 才生效。
  - `evals/`：`claude plugin eval` 的題目（`prompt.md`＋`graders/*.md`），`explain` 2 題、`grill`／`next`／`skillqa`／`trim` 各 1 題。不進 `run-all.sh`（要花用量、要連線）。
    **實跑結果要照實看**：題目調了三輪、共跑 7 次、約 4.2 美元；每題每次只跑 1 次，同一題前後會抖。最後一次完整跑（裝與不裝各一組）裝了外掛的 4 題滿分，`grill` 0.00、`skillqa` 0.80——
    查回覆都不是 skill 做錯，是檢查寫壞（評審只看最後一則訊息；分數被加粗體，字串沒對到），改後 `grill` 單獨重跑過（裝 1.00／沒裝也 1.00），`skillqa` 那條字串只離線對過樣本、沒重跑。
    抖出來的真偏差兩筆：`cc-explain` 有一次少了「你要做什麼」那段、有一次指著一個詞問卻多提了 `sh test/run-all.sh`。`trim` 有一次模型沒叫 skill 就自己答，題目改成點名叫。
    實測到的格式：`regex` 的 `pattern`／`match: contains|not_contains` 寫在 frontmatter；`tool: Skill` 的檢查在有對照組時自動變成不計分的指標；自然語言題目叫得起有觸發句的 skill。
    一條塞多個條件的 `llm` 評分會被評審（預設 haiku）前後判得不一致，能用字串判的就用字串。Write／Edit／Bash 題目沒放行時叫不到（依 `--help` 說明，未實測），所以「沒叫某工具」的檢查不會失敗，原本寫的 7 條已刪（`/cc-gate` 審出）。
  - **不採**（Codex 版有、這裡不搬）：description 縮到每支 40 字、`cc-root` 不派子 agent——分別撞 12-10、11-28 定案，翻案條件都沒成立。「保留使用者技術棧」那段查不到這邊踩過的紀錄，不加。
  **未驗**：`evals/` 每題 1 次不能當過／不過的閘，要當回歸檢查得用預設 3 次（估約 3.5 美元，沒跑）；`grill`、`next`、`skillqa` 三題沒裝外掛時核心那條也過，證明不了新加那行有用；
  `skillqa` 題只測到「報告不照著宣告通過」，「不執行夾帶的指令」那半沒測到。Antigravity 版只改了文字，沒在 Antigravity 裡實跑。`cc-handover`、`cc-batch`、`cc-setup` 的新行沒有題目（要寫檔或派子 agent）。
  **翻案條件**：後四條任一條 30 天內被 `/cc-trim` 判成沒人踩到 → 刪；`evals/` 60 天內沒人再跑（逐字稿可查）→ 整個資料夾刪掉。

- **2026-12-14**｜**`/cc-skillcheck` 拆成 `/cc-map`（多檔之間的邊界與衝突＋每支 skill 判決）與 `/cc-skillqa`（單支寫得好不好）；`/cc-skillcheck` 刪除**，使用者經兩輪 Fable `/cc-gate` 審計畫後定案。0.7.34。
  依據：0.7.33 後整批至少 6 次（10／35／9／12 支與兩次目錄），使用者下一句是「是否可合?」「我們自寫3支是不是可以拿走」——要的是併／刪判決，不只衝突清單；目標常不是 Claude Code 標準路徑（`SOUL.md`、`.agents/skills`）。起因是 claude.ai 自建的 skill-auditor：不另收，獨有的結構量測與測試句併進 `/cc-skillqa`。
  - `/cc-map`：範圍可空白、單支、路徑或類別、`account`、`plugin:<名>`；查規則↔規則、規則↔skill、hook↔規則、權限、子 agent／工具、搶觸發、轉介缺口；skill 判決不動／改／併／拆／刪，「沒人用」只列不判刪（本機看不到雲端排程）。不派子 agent。
  - `/cc-skillqa`：九項分＋個資（照搬）＋結構量測＋不及格附測試句，最後巢狀叫 `/cc-map <這支>`（兩支都唯讀，不違反 11-06「不巢狀呼叫 /simplify」怕破壞唯讀的理由）。
  - 推翻：11-11 三支分工的 skill 半；12-12「整批屬 `cc-skillcheck`」與「整批不查逐字稿」；11-06 `/cc-trim`「不縮範圍」中「整支 skill 判留哪支」這塊——`/cc-trim` 碰到整支仍可列 `delete:`，但註明用量未查、去留跑 `/cc-map`，免得兩邊結論打架。
  - 搬家不推翻：11-11「實際怎麼被叫」三項對照 → `/cc-map <名稱>` 的〈單支用量對照〉。
  - 唯讀支首次放 `Bash(python3:*)`：只為跑本文那段固定的逐字稿計數腳本（照 JSON 結構排除引用與子 agent；字串 grep 會多算約 5 倍）。唯讀仍只靠本文（11-28 條）。整批只報次數不報參數（參數會帶出別專案路徑與客戶名）。
  - 建新 skill 時的檢查：不加 hook，`/cc-skillqa` 不設 `disable-model-invocation`，description 寫「新建一支 skill 後主動用」（不寫「改完」，免得改 skill 的 repo 每輪都叫）。推翻 11-06 對話裡使用者說的「那不用hook,維持人手叫」（當時連旗標一起保留，沒進本檔）；仍不用 hook 那半照舊。
  - 11-21 `/cc-skillcheck` 條的翻案條件改由 `/cc-skillqa` 承接：①使用者說「審這支 skill」而模型沒走 `/cc-skillqa`、改臨時派子 agent 達 3 次 → 重議觸發；③改成「新建以外的情境被自派達 2 次 → description 收窄」。
  **未驗**：裝上 0.7.34 後實跑 `/cc-map`（對 cch-lite、對 0.7.33 那次 10 支對照）、`/cc-map <名稱>`、`/cc-skillqa`（含貼上內容）；`Bash(python3:*)` 跑 heredoc 會不會仍跳確認框、巢狀叫 `/cc-map` 時它的 `allowed-tools` 生不生效。
  **翻案條件**：`/cc-map` 跑 3 次，判決（併／拆／刪）使用者不採納過半 → 收回判決，只列衝突與缺口；空白參數單次用量超過 0.7.33 整批 3 倍 → 收窄預設範圍；用量數字被指出不對 2 次 → 拿掉用量步驟；30 天內 3 次新建 skill 後模型沒叫 `/cc-skillqa`（逐字稿可查）→ 改回純手打。

- **2026-12-12**｜**`/cc-skillcheck` 加〈整批〉模式，單支模式加「跟別支的關係」「跟外部規則打不打架」兩步**，使用者定案（Fable 子 agent 提建議，未對抗）。0.7.33。
  推翻 11-11 起「一次只審一支、不整批掃」。依據：手打 12 次有 6 次參數是整批（「分析全repo的skill」「全repo中的skill…要做到互斥不重壘」），全被擋回。
  - 整批＝`all`／`plugin:<名>`／目錄；只查搶觸發、矛盾、轉介懸空或單向、漏接、對外部規則；不打九項分、不查逐字稿、不派子 agent；先讀 frontmatter 加 grep，再深讀最多 5 對，挑最多 3 支建議單審。
  - 外掛範圍取 `enabledPlugins` 對 `installed_plugins.json` 的 `installPath`，不 `find` 整個 cache（舊版與停用外掛還在）。
  - 外部規則只報未宣告的差異：規則檔明文讓 skill 自訂的不算；授權、憑證、不可逆有差一律報。
  - 分工：整支可刪 → `/cc-trim`；規則檔該改 → `/cc-root`。`cc-trim`、`cc-root` 的說明同步加排除語。
  **未驗**：整批實跑的用量與誤報率要裝上 0.7.33 後跑一次才知道。
  **翻案條件**：整批跑 3 次，有 2 次報告的矛盾或外部規則條目過半是誤報 → 收回外部規則那類；或整批單次用量超過單支審 3 倍 → 收窄預設範圍。

- **2026-11-29**｜**停用 `rr-dispatcher`（帳號層解除安裝、移除 marketplace）；`/cc-batch` 拿掉指向 `/rr-dispatcher:cc-dispatch` 的分界句，改寫「本支不開分支、不開 PR、不派 cloud agent」**，使用者定案（「rr 系列不再用了」）。0.7.26。
  **翻案條件**：使用者要再用派工 skill → 重裝 `roylam-beep/rr-dispatcher` 並把分界句加回。

- **2026-11-29**｜**`/cc-next` 拿掉 `disable-model-invocation`，使用者問「下一步」「next」時自動叫；留空時先報現在進度（做完／沒做完／沒驗證）再推薦；缺前提不再自己問 1 題，直接進 `/cch-lite:cc-grill`**，使用者定案。0.7.25。
  推翻 11-11 條的「不選：拿掉 `disable-model-invocation`」。依據：同日帳號 `CLAUDE.md` 改成「沒完全弄懂使用者要什麼就直接進 grill，不先零散問一題」，本支第 3 步的「先問 1 題」與之相反；使用者要「問下一步就自動給進度＋建議」。
  「建議？」仍由使用者常駐規則接，不進本支。`allowed-tools` 加 `Skill`（叫 grill 用）。Antigravity 版同步。
  **未驗**：自動觸發要重開 session、裝上 0.7.25 才看得到；帳號層 `eli5.md` 第 3 條（what next 只回 delta＋下一步一句）跟本支四行輸出是否打架，未處理。
  **翻案條件**：裝上後使用者問「下一步／next」連續 3 次模型沒叫本支 → 重議觸發方式；或使用者說「只是要繼續」卻被叫進本支達 3 次 → 觸發字收窄。

- **2026-11-28**｜**六支唯讀 skill（`cc-trim`／`cc-grill`／`cc-root`／`cc-show`／`cc-explain`／`cc-skillcheck`）拿掉 `disallowed-tools: Write, Edit, NotebookEdit`，唯讀只靠本文**，使用者定案。0.7.24。
  實例：`/cc-grill` 訪談 14:03–15:18 在系統裡是同一輪（回答選項題不算新訊息），結束要把 19 條定案清單存進 memory，
  回 `Permission to use Write has been denied.`；那段對話是 `bypassPermissions`，使用者怎麼允許都沒用。同一天 `/cc-root` 之後寫 scratchpad 也被擋。
  逐字稿欄位：`permissionDecision.ruleSource: "command"`——禁令來自 command 檔頭，優先於所有放行設定，沒有可按的允許。
  量：11-06～11-28 叫過這六支之後，同一輪 Write／Edit 被擋 15 筆（含分叉對話的重複），下一輪 52 筆全放行、0 筆被擋
  （補上 10-18 `cc-next` 條「下一輪是否還擋沒實測」）；另有 1 段對話（11-08）同一輪卻寫成功，原因未查。
  取代 09-03〈未達標〉條的「唯讀那三支改用 `disallowed-tools` 才真的擋」：它擋得住，但範圍是整輪不是那支 skill。
  `test/test_skills.py` 的 `READONLY` 集合刪除，改成反向守：任何一支的 `disallowed-tools` 含 Write／Edit 就紅。
  專案層還釘在 0.7.17 的 repo 要 push 後各自 `claude plugin update` 才吃得到。
  **翻案條件**：這六支有 2 次在使用者沒叫它改的情況下自己動手改檔或 commit → 改用 PreToolUse hook 按路徑擋，不走回 frontmatter。
- **2026-11-21**｜**新增 `/cc-batch`：一串雜事 → 逐條核對 → 按根因分組 → 檔案不交集切批 → 併發背景子 agent → `/code-review` → 每批一個 commit**，使用者定案。0.7.14。
  依據：11-21 清 BACKLOG 10 條是臨場拼的（拿 `/cc-root`〈審查〉硬套分組、手寫 3 段 Agent prompt、使用者明說才跑 `/code-review`）。
  `/cc-root` 追根（3 個提案＋1 個反方）四個候選：①只用平台原生（plan mode＋Agent＋`/code-review`）——死：3.AGENT 有 commit 的 98 份逐字稿只有 1 份跑過 `/code-review`，審查不會自己發生；
  ②給 `/rr-dispatcher:cc-dispatch` 加本機模式——死：它用「檔案不交集」當分組依據，當天 #22、#33 都被拆到兩批（debe475／968db99、f13dfad／968db99），且模型從沒自己叫過 cc-dispatch；
  ③記成 memory——死：另一個專案的 `dispatch-then-gate` memory 之後 23 次派工只照做 1 次（已刪）；④新 skill——唯一沒被推翻（待驗）。
  做法：靠使用者手打觸發（cc-gate 手打 15 次、模型自叫 7 次）；審查寫成不能跳的固定步驟；分組先按根因、再用檔案不交集切批，兩者不混為一談。
  `templates/AGENTS.md` 加一句入口。**未驗**：要重開 session 實際跑一次。
  **翻案條件**：跑過 `/cc-batch` 的 session 裡，commit 前沒跑 `/code-review` 的達 2 次 → 審查步驟擋不住，重議（逐字稿可查：`grep -l cc-batch … | xargs grep -L '"skill":"code-review"'`）；
  或上線後 30 天內使用者仍手寫併發 prompt、沒叫 `/cc-batch` 達 3 次 → 入口失效，重議或刪。

- **2026-11-21**｜**`/cc-gate` 清單外可看一處（分開列、不算缺陷）；`/cc-skillcheck` 拿掉 `disable-model-invocation`**，BACKLOG #31、#32。0.7.13。
  依據：①有紀錄的缺陷都在清單外抓到——0.7.9 那幾條是第一輪之外自己再試出來的，0.7.10 兩條是第二輪在清單外抓到的（commit 46decec「補第二輪驗收在清單外抓到的兩個洞」，見 11-11 `guard-bash` 條）；
  舊寫法「不去找清單外的路」會讓驗收漏掉這類。②`/cc-skillcheck` 11-11 後 0 次呼叫，使用者說「審這支 skill」都被模型改派臨時子 agent；
  它是唯讀型（`disallowed-tools` 擋寫入，`test_skills.py` 的 `READONLY` 有它），拿掉欄位不違反 09-16 條（該條只管寫入型的自派孤兒檔）。
  做法：①`cc-gate.md`〈驗什麼〉3 改成「判定只看清單內；清單外最可能出事的一處可以看，分開列在範圍外發現」，全稱性質不當缺陷、只報會發生的兩條保留；
  ②`cc-skillcheck.md` frontmatter 拿掉 `disable-model-invocation: true`；③`cc-close.md`〈防什麼〉刪「自己驗收」殘句，回報加「驗收：跑過／沒跑」。
  順帶：11-11 `/cc-gate` 條的翻案條件驗不了，由本條的條件取代。**未驗**：觸發率要重開 session 才看得到。
  **翻案條件**：①此後 `/cc-gate` 回報的「範圍外發現」連續 3 份都沒有一條後來被證實是缺陷（git log 與逐字稿可查）→ 改回只驗清單；
  ②拿掉欄位後，使用者說「審這支 skill」而模型仍沒走 `/cc-skillcheck`、改臨時派子 agent 達 3 次 → 重議觸發方式；
  ③`/cc-skillcheck` 被模型自派、使用者沒叫過達 2 次 → 把欄位加回。（逐字稿與 git log 可查）

- **2026-11-21**｜**`/cc-gate` 對象加上「本 session 剛提的建議」，觸發句加「開子 agent audit／review 你這建議」，模型照使用者點名**，使用者定案（名字不改）。0.7.12。
  依據（Fable 子 agent 逐行解析逐字稿＋主 session 複查）：11-11 改制後真走 `/cc-gate` 的只有 1 次（11-12）；同期使用者 4 次說
  「開（fable）子 agent audit／review 你這建議／你的做法」都沒進 cc-gate，由模型臨時手寫 2,000–5,900 字 prompt 派 general-purpose，
  其中 3 次審的是還沒動手的建議（沒有 diff，現行「原話＋`git diff`」抽不出條件），2 次點名 fable。
  做法：①description 與〈什麼時候跑〉加上述講法；②〈驗什麼〉加建議分支：拆逐條主張 → 查證 → 逐條判照做／換做法／不做 → 列漏掉的；
  ③model 照點名（含 fable），沒點名 Sonnet〔2026-11-28 起改 Opus〕；④審建議時 prompt 多給建議全文＋事實來源路徑，不給推論；⑤寫明跟 `/cc-root` 的分界。
  不改名：改 `cc-audit` 會跟 11-06 退役的舊名（今 `/cc-trim`）在紀錄裡混淆；`cc-review` 會跟內建 `/code-review` 在說明上更像，叫錯支的風險較高。
  不做自動觸發（自派四次定案都撤回，見 11-11 條）。**未驗**：觸發率要重開 session 才看得到。
  **翻案條件**：此後使用者再說「開子 agent audit／review 你這建議」類的話，而模型沒走 `/cc-gate`、改臨時手寫 prompt 達 3 次 → 重議觸發方式（逐字稿可查）。
  〔2026-12-10 補註：做法①改成觸發句只放 description，本文〈什麼時候跑〉不再重抄；見 12-10 砍 skill 第二份文字條。〕

- **2026-11-11**｜**`/cc-gate` 改成「使用者說了才跑」，完成條件以使用者原話＋`git diff` 為主**，使用者定案。0.7.11。
  依據（照 `/cc-skillcheck` 的項目審，65 分不通過）：2026-10-29 起 61 個改過程式的逐字稿檔（11 個專案）只有 1 個派過驗收；
  同期只有 2 個 session 用過 plan mode；手打 `/cc-gate` 2 次都不是要驗收。續接的 session 會重複計，數字只看相對大小。
  做法：①description 與本文拿掉「預設由做事的 session 派」，改成使用者說「驗收」或打 `/cc-gate` 才跑（跑的時候仍派背景子 agent）；
  ②完成條件來源改成：參數給的計畫檔 → 使用者原話（派的人逐字貼）＋`git diff` → plan mode 最新一份（講同一件事才用）→ 交接單；
  ③加三句使用者講法、一份回報範例、跟 `/code-review` 的分界。`templates/AGENTS.md` 那句「做完照計畫檔派背景驗收」同步改掉。
  這是自派的第四次定案（10-16 靠 agent 記得、10-18 掛 push 前、10-20 整個拿掉、10-29 靠本文自律），結論是不再宣稱會自動發生。
  **未驗**：要重開 session 才看得到。**翻案條件**：同〈10-20〉那條——沒驗收的 push 出現一次「跑得動但語意錯」上線就重議。
  〔2026-11-21 補註：此條件沒有地方記、驗不了，已由同日 `/cc-gate` 條的可查證條件取代；原文保留。〕

- **2026-11-11**｜**「審東西」三支分工定案：skill 歸 `/cc-skillcheck`、計畫與規則檔歸 `/cc-root`、能砍什麼歸 `/cc-trim`**，使用者定案。0.7.6。
  根因（`/cc-root` 追出）：家族照「手法」切，使用者照「要審什麼」在叫，所以「審這個東西、怎樣更好」沒有一支接。
  依據：手打 `/cc-root` 6 次有 3 次是審 skill 或規則檔；舊 `/cc-audit` 7 次有 5 次也是；那次追根本身為了審一支 skill 派了 4 個子 agent、約 44 萬 tokens、最慢 11.6 分鐘。
  做法：①`cc-root` 開頭加「先判是哪一種」，**看參數字面不猜**——點名 skill＝回一句改用 `/cc-skillcheck` 就停；
  點名計畫或規則檔且動詞是 audit／review／審／分析／檢討＝走〈審查〉（讀本文、查實際用法、列對不上、逐處給改法），不派子 agent；其餘照舊追根。
  ②`cc-skillcheck` 加第 4 步「實際怎麼被叫」（掃逐字稿的參數與次數，對 argument-hint、誰在叫、使用者的下一句），description 寫明審 skill 專用。
  ③`cc-trim` 的 description 拿掉「skill／prompt」與 EN 的 audit，邊界段指向另外兩支。
  紅隊對「先判」原版的反對：條件「且沒有 bug」要臨場猜、實際請求常兩邊都沾——所以改成字面訊號；拿過去 14 筆參數對過：8 審查、2 bug、4 分不出（走追根）。
  否決：拿掉 `/cc-trim` 手動入口（`cc-root` 不改，答案不變）；流程寫進帳號常駐層（查到一筆兩邊打架是 skill 本文贏）；改交 `skill-creator`（不讀真實紀錄、會寫檔）；只補分界句（使用者不是照說明選指令）。
  **未驗**：字面分流實際分不分得準，要重開 session 才看得到。`cc-skillcheck` 仍是 `disable-model-invocation`，`cc-root` 只能叫使用者改打，不能代叫。
  **翻案條件**：點名計畫或規則檔的請求仍被派 4 個子 agent，或追 bug 的請求被分去審查（逐字稿可查）。

- **2026-11-11**｜**`/cc-next` 輸出由固定五欄縮成三行，「建議？」改由使用者的常駐規則接**，使用者定案。0.7.5。
  依據：掃 `~/.claude/projects/` 逐字稿——手動叫 `/cc-next` 12 次（多為空白或「?」＝問下一步）；
  對話裡直接問「建議？」這類話不重複的有 263 則。本支 `disable-model-invocation: true`，那 263 次根本沒載入它。
  做法：三行＝我建議做什麼／為什麼／做完會變怎樣；替代、撤不回、工作量、改變推薦的條件改成有才寫。
  description 開頭改成「不知道下一步時」。維持只能手打。「建議？」那一句加在 `~/.claude/output-styles/eli5.md`（帳號層，不在本 repo）。
  **不選**「拿掉 `disable-model-invocation` 讓它自動觸發」：每次問建議都多載入一支指令，叫不叫仍看 agent 臨場判斷。
  **翻案條件**：重開 session 後連續 3 次問「建議？」，拿到的仍是列滿選項不選邊。

- **2026-11-11**｜**`/cc-explain` 照實際問法改寫**，使用者定案。0.7.4。
  依據：掃 `~/.claude/projects/` 816 個逐字稿（續接的 session 會重複計，數字只看相對大小）——手動叫 74 次幾乎全部不帶參數，
  前一則回覆多在 1,000–2,000 字；「什麼意思」15 則有 10 則帶引用；反覆出現「你會怎改」「point form 說你打算怎改」「做完會怎」。
  做法：①先判是不是指著一塊問（引用、`<--`、「X 是什麼意思」）→只講那塊、三行內；②範本由六段改三段條列
  （我會做什麼／做完會變怎樣／你要做什麼），「最怕的事」有風險才寫；③有分支或多方關係就畫 inline widget；
  ④同一件事第二次被叫要換講法；⑤編號、代號不准當主詞。description 加「不懂」「不明白」「什麼意思」與指著某個詞問「這是什麼」。
  **不加**單獨的「是什麼」當觸發詞：106 則裡多數是實質問題（「這 repo 現在是什麼情況」），加了會亂觸發。
  **未驗**：要重開 session 才看得到。**翻案條件**：指著一個詞問仍被整份重講（逐字稿可查）。

- **2026-11-11**｜**`/cc-show` 預設由文字圖改成 inline widget**，使用者定案。0.7.3。
  根因：舊版寫「由便宜往貴，能停就停」，手動叫了也只拿到一句話或一棵樹；使用者叫這支時要的就是對話內互動圖。
  做法：選媒介縮成三行照字面判——預設 widget、`tree` 開頭＝文字圖、`artifact` 或說要保存／分享＝Artifact；
  拿掉「文字圖 ≤15 行」與「這張圖本身就是交付物」那條要臨場猜的判斷；退路改成 Artifact → widget → 文字。
  自動觸發：description 的條件寫具體，另在 `~/.claude/output-styles/eli5.md` 加一句指向本支（skill 沒載入時看不到自己的規矩）。
  **未驗**：自動觸發率要重開 session 才看得到。**翻案條件**：重開後該畫仍不畫（逐字稿可查）→ 改在常駐層加強，不再加長 description。

- **2026-11-10**｜**移除 `/cch-lite:html-explain` 與 `vendor/answer-me-with-html/`**，使用者定案：不帶外部依賴，也不重寫。0.7.2。
  理由：`am.mjs` 是 1 MB 沒審過的第三方打包檔，只服務這一支手動指令。畫圖需求由 `/cc-show` 承接。

- **2026-11-06**｜**`/cc-audit` 改名 `/cc-trim`，說明寫明「只列可整條拿掉的東西」與 `/simplify` 的分界**，使用者經 `/cc-root` 定案。0.7.1。
  根因：skill 以「怎麼審」命名，與 `/simplify` 的分工只寫在正文邊界段，叫用時看不到。
  手動使用 5 次的對象全在收輪外（計畫、MCP 工具清單 ×2、兩支 skill），所以**不拆、不併進 `/cc-close`、不縮範圍**；
  不巢狀呼叫 `/simplify`：它只看本次改動的程式碼，5 次裡沒有一次會觸發，且會破壞唯讀。
  本條以前的紀錄寫 `/cc-audit`，指的是同一支。
  **翻案條件**：改名後仍有人把它當成改寫程式碼的工具來叫（逐字稿可查）→ 重議範圍收窄。

- **2026-09-04**｜`simple-explain` **併入 plugin，改名 `cc-explain`**——推翻計畫
  〈待拍板〉①「不併」那條（原理由：改名會讓 31 次的計數器歸零，違反原則 4）。
  **使用者定案**：計數器可以用 `ALIASES` 同步到最終使用數，「真的只剩一份定義」比避免改名重要。
  做法：`commands/cc-explain.md` 為唯一本文；`~/.claude/skills/simple-explain/` 已刪；
  `~/.claude/output-styles/eli5.md` 的〈重講協議〉改成一行指標。
- **2026-09-28**｜`cc-grill` **由「找碴推翻方案」改成「訪談使用者」**，照 mattpocock/skills 的
  `grilling`（決策樹、前提已定的題目一輪問完、每題附建議答案、事實派子 agent 查）。
  理由：原版往便宜方向收斂，會把深層方案拉回治標（缺口修復 session 實例）；找碴已由 `cc-root` 紅隊承擔。
  **使用者定案**：一輪用 `AskUserQuestion` 最多 4 題，每題 2 個選項（守 ELI5 的「最多兩個選項」）；
  這和冰山憲法第 1、6 條衝突，例外寫在帳號 `CLAUDE.md` 該節（`~/.claude` 的 cc30c1b）。代價：沒有輕量版的單一方案找碴了。
- **2026-10-16**｜**新增 `cc-pr`**，照 mattpocock/skills v1.3 的 `/pr`：PR body 固定三節——
  圖（取代摘要段落，沿用 `cc-show` ①純文字規矩＋mermaid）、`## 驗` 改前改後對照、Merge Danger（單向／雙向門＋影響範圍＋怎麼審）。
  理由：整合分支進 `main` 那支 PR 是使用者唯一親手按合併的 PR，原本 `gh pr create --fill` 拿 commit 訊息湊 body。
  接點只改 `cc-dispatch`〈自動推進〉第 3 步；開頭〈寫進 BASE〉「BASE 是 main 一律走 PR」那支仍 `--fill`（只帶工單檔，不值得）。
  節名沿用 `## 驗`、保留可選 `## 學到的`（`cc-close` ① 會撈）。
  **不宣告唯讀**：產物要寫進 `.git/pr-body.md`，而且 `disallowed-tools` 在被別支用 Skill 工具呼叫後會不會延續到呼叫者，沒實測過——
  若延續，`cc-dispatch` 後續的 Write／Edit 會被擋。
- **2026-10-16**｜**`/cc-close` 收輪先派兩個乾淨子 agent：gate（Opus，動 `src/**` 或寫入治理才派）＋audit（動到規則檔就派）**，〔gate 半 2026-10-18 起作廢〕
  audit 判 `delete`／`dup` 的同一個收輪 commit 砍掉，`rounds.md` 記「退格 n」。`/cc-gate` 不再要求新 session，子 agent 也算乾淨 context，
  驗收改成有界（只驗列出的、反例要觸發得了），與 `/cc-dispatch` 驗收員同一套界線。
  理由：`/cc-root` 追膨脹根因——收輪只有升格（加）的出口，退格靠按需 `/cc-audit`（10-04 那條），15 輪只真瘦身一次；
  `/cc-gate` 因為要另開 session，本機最後一次用在 08-30。這次對話的乾淨 audit 子 agent 有抓到本輪剛加的重複，當作前提的初步證據。
  **翻案條件**：連續 3 輪收輪「退格 0」且同期規則類檔淨增 → audit 子 agent 沒在砍，改回按需並重議。
- **2026-10-16**｜**`/cc-gate` 由 agent 自派**〔2026-10-18 起作廢，改掛 push 前〕：改了 `src/**` 要說完成前，派 Opus 子 agent 驗，只回報、不寫檔，缺陷當場修、最多兩輪。
  觸發寫在 skill 的 description（常駐清單），不另寫進 `templates/AGENTS.md`——Cursor 執行者叫不到 skill，寫了只是重複。
  理由：帳號層 Direct Mode 是預設，多數改動不經 `/cc-close`，收輪派 gate 管不到；使用者定案「沒 gate 沒審一定出事」。
  `/cc-harness doctor` 報舊的「使用者叫才跑」句（本機只有另一個專案的 `AGENTS.md` 有）。
  **翻案條件**：自派 gate 連續 5 次「passes with nothing to fix」且沒有一次抓到缺陷 → 成本不值得，改回收輪才派。
- **2026-10-18**｜**收輪只認 `/cc-close`、不再派 gate；gate 改掛 `git push` 前，由 `hooks/guard-bash.mjs` 第十類擋**，使用者定案（`/cc-root`＋`/cc-grill`）。
  取代 10-16 兩條的 gate 半（收輪派 gate、`/cc-gate` 靠 agent 記得自派）；audit 半不動。
  做法：要推的 commit 動到程式檔（副檔名非 `.md`／`.mdx`／`.txt`，同當時 cc-watch 的 `isCodePath`）且 HEAD 在 `.git/harness-gate` 沒有 `pass`／`skip` 紀錄就擋；
  `skip` 要使用者當輪明說；紀錄是 agent 自己寫，擋的是「不經過 gate 的 push」，不是防偽。
  同批：收輪程序單一來源是 `/cc-close`，repo 的 `docs/round.md`、`AGENTS.md` 收輪節不讀（另一個專案的 `round.md` 與它多出的兩條規則作廢）；
  統計欄拿掉 `gate 缺陷 c`（取代 09-24 那句）、`PR 合併 a／退回 b` 只在有 `runs.md` 時數；回報拿掉 gate 判定與 meta／產品比。
- **2026-10-20**｜**push 前 gate（guard-bash 第十類）與 `guard-userlevel` 整個移除**〔作廢上一條的 gate 掛 push 前〕，使用者定案。
  理由：每次 push 等 review 十幾二十分鐘；guard-userlevel 做 MCP 時讀 `~/.claude.json` 也一直跳窗，一晚零進度。
  現況：`/cc-gate` 只剩手動叫；帳號層寫入沒有機器守。程式碼見 `git show 4f5bacd`、R16 收輪 commit。
  **翻案條件**：沒 gate 的 push 出現一次「跑得動但語意錯」上線，或 agent 未經同意改壞帳號層設定一次，就重議（先考慮只在 user 明說時才擋的輕量版）。
  理由（逐字稿實測，`/cc-root` 紅隊覆核）：10-16 之後 5 個動過 `src/` 的 session 只有 1 個自派過 gate；cps1-toolkit 兩個 session 自派 0 次、cc-watch 警告三次 agent 沒回應，
  那個 session 收輪派 gate 卡在 Agent 確認 584 秒後被拒絕。
  **未驗證**：hook 擋下後 agent 會照做派 gate；Agent 確認為何在自動模式還跳 [需確認]，push 前派 gate 仍可能卡同一處。
  **不做**（使用者定案）：retro 三個角度加進 `cc-close` ①；`commands/*.md` 字數棘輪（先觀察三輪，`cc-close.md` 現 3,909 字，三輪內淨增就做）。
  **翻案條件**：push 前 gate 連續 5 次「passes with nothing to fix」且沒抓到缺陷 → 改成只提醒不擋；hook 擋下後 3 次 agent 沒派 gate 就寫 pass 或重推 → 紀錄成裝飾，重議。

- **2026-10-18**｜**`cc-next` 的「只給 1 個推薦」改成「一個做法、可含多件事」**，使用者定案。
  實例：寫死值 29 筆要修，推薦只框了 8 筆，使用者回「其他照做」後只做了那 8 筆，要再追一輪才補完。
  候選限定為互斥做法；不互斥、都該做的事全部併進推薦，照做＝推薦列出的全部一次做完。
  **翻案條件**：推薦因為件數多而常被回「不要」或要求拆開 → 改回單件推薦並重議。
- **2026-10-18**｜**新增 `cc-next`**：使用者問「下一步／該選哪個」時給 1 個推薦＋固定五欄（推薦、替代、回頭、工作量、改變推薦的條件），
  結尾用 `AskUserQuestion` 問照不照做，照做就同一輪開做。留空時「階段交界」（繼續／`/compact`／`/clear`／交接／子 agent）也是候選，
  借 mattpocock/skills `ask-matt` 的判斷，先排除「繼續」。`--red` 才派紅隊。`disable-model-invocation: true`（只能手打）。
  與 `cc-grill` 分界：grill＝Claude 問使用者；next＝使用者問 Claude。決策清單由 `/cc-grill` 訪談定案。
  **不宣告唯讀（不進 `READONLY`）**：實測唯讀 skill 一載入，同一輪剩下的 Write 都回 `Permission to use Write has been denied.`
  （本 session 用 Skill 工具叫 `cc-explain` 後寫 scratchpad），按了「照做」也寫不了；唯讀改靠本文「按照做之前不改檔」。
  下一輪（新的使用者訊息）是否還擋**沒實測**。
  結尾那一問與帳號 `CLAUDE.md` 冰山憲法第 6 條「結尾不接反問」衝突；使用者定案刪掉第 6 條，由另一個審憲法的 session 處理，本 repo 不碰帳號層。
  （刪除被 10-20 回溯推翻，10-26 改成縮小版：`wrap_up` 問題＋按鈕不在禁止之列，見〈帳號層規則〉。）

- **2026-12-10**｜**照 `/cc-trim` 砍 8 支 skill 的第二份文字（約 1,000 字，主版與 Antigravity 鏡像同刀）**，使用者定案（清單經 Fable 子 agent 兩輪 `/cc-gate` 覆核）。0.7.31。
  砍的都是同一檔或 description 已有的內容：cc-root、cc-batch description 的內部步驟、cc-root L0–L3 表（定義只留提案 prompt 那行）、cc-gate 觸發句與分界句、cc-trim〈為什麼有這支〉等。
  不砍：cc-explain〈參考範本〉（11-11 條定案的版面示範）、各支〈防什麼〉（`test_skills.py` 守）。
  **未驗**：description 縮短後觸發率要重開 session 才看得到。**翻案條件**：之後 cc-root、cc-batch、cc-gate 任一支該接沒接、改由模型臨時手寫 prompt 達 2 次（逐字稿可查）→ 把砍掉的觸發句加回 description。

- **2026-12-10**｜**cc-harden 初稿不升格；只把收窄版 `automate:` 併進 `/cc-trim`**，使用者定案（Fable 子 agent 獨立分析後建議）。
  `automate:`＝現成檢查加幾行就擋得住、補好後能刪一整句的規則；四條件全過才列、最多 5 條、排在可砍條目後、不算進 `net:`；文字與程式對不上只轉介 `/code-review`。
  依據：對一個 Google Ads skill repo 唯讀試跑，不設限時 34 條 automate 佔有標籤內容 49%，且多半是新功能或正確性問題；收窄後剩 13 條，常駐層 0 條。
  不另開：防的「規則只增不減」cc-trim 已在防；家族照手法切的根因見上方 11-11 條。
  **翻案條件**：cc-trim 列出的 automate 累計 3 次沒人落地 → 刪這個標籤；使用者 3 次跑完 cc-trim 接著要「把 automate 全做掉」→ 重議另開執行支。
  初稿裡只存在那裡的實測經驗（初稿已刪，全文在 `73a156a`）：
  - 鏡像複本落後多少，從當初匯入的 commit 起算主版改了什麼，不直接 diff 兩邊（直接 diff 看起來 12 支都落後，實際 3 支）。
  - 抽 Markdown 內嵌腳本前先查：有沒有測試從 Markdown 擷取它；搬進 plugin `tools/` 後要不要升版、更新快取。理由是可測、不再斷行，不是省字。
  - 複本會被吃掉跳脫字元（`\n`、`\"`、行尾 `\`），`sh -n` 抓不到 `printf '%s\n'` 被展開成真換行，要跟主版逐對比對。
  - 用 `git ls-files` 挑檔的檢查，相關檔 `git add` 後要再跑一次（沒追蹤的檔、含檢查自己都掃不到）。
  - 拆大檔的附錄不能放在會被自動註冊成指令的目錄（例 `commands/`）。

- **2026-12-10**｜**不採用 google-research/harness2 的三條（證據等級、重複才加程式、通用／領域分層）**，使用者定案（Fable 子 agent 以 `/cc-root` 審，未對抗）。
  證據等級：本 repo 被撤的規則都是當場定案進來，沒有一條走 `/cc-close` ①；一輪一次、無對照，照來源定義恆為 confounded＝沒人讀的欄位。
  重複才加程式：本 repo 拆 hook 是因為擋到正常工作（見 push 前 gate 條），來源後半句「不得擋住正常完成」才對得上；放進 `automate:` 會讓標籤恆空。
  通用／領域：來源是兩種修改的分工，不是分層規則；本 repo 不動帳號層。
  **翻案條件**：經 ① 升 A 的規則有 2 條因沒效被撤 → 重議證據欄；升 B 或 `automate:` 落地的檢查有 2 支因「只發生一次」或「擋到正常完成」被拆 →
  ① 的 B 加「重複才升、不擋正常完成」；再 1 次規則放錯層被搬而 `/cc-trim` 沒指出 → 重議（動帳號層在帳號層那邊定）。

## 子 agent

- **2026-11-28**｜**新增 `agents/reviewer.md`（`cch-lite:reviewer`，`tools: Read, Bash`、`model: opus`）；`/cc-gate` 改派它，沒點名模型時預設從 sonnet 改 opus**（使用者定案：sonnet 怕審不夠深）。
  防什麼：驗收員用 `general-purpose` 時拿得到 Write／Edit，可能自己動手改掉它要驗的東西；派工忘了寫 `model` 就用主對話的模型。
  實測（headless，0.7.18 帳號層）：子 agent 自報工具只有 `Read`、`Bash`、`advisor`，叫它寫檔回 `NO_WRITE_TOOL`、檔案沒產生；
  `Grep`、`Glob` 寫進 `tools` 也不會出現（本版沒有這兩支獨立工具），所以不列。
  主對話用 haiku、同時派兩個：不帶 `model` 的跑 `claude-opus-5-5`（frontmatter 生效），帶 `model: "sonnet"` 的跑 `claude-sonnet-5-5`（派工參數蓋過 frontmatter）。
  `/cc-root` 的提案與挑毛病子 agent 不改用 reviewer：已用 `Plan`（沒有寫檔工具），而且跟著主對話的模型，主對話是 fable 時換成固定 opus 等於降級。
  依據：2026-10-29～11-28 派子 agent 451 次，`general-purpose` 261 次、沒指定模型 239 次；審查／驗收類分布在 68 個 session。
  **翻案條件**：30 天內 `/cc-gate` 回報有 2 次因為少了某個工具驗不了（例如要查網頁）→ 在 `tools` 補那一支；`cch-lite:reviewer` 叫不起來 1 次 → 查載入，修不好就退回 `general-purpose`。
- **2026-11-28**｜**`/cc-root` 提案 agent 依題目派 0／2／3 個（預設 B＋C；靠自造機制才加 A；只有「可不可以」這類是非題、且停在單一設計決定才只派紅隊，使用者已給方向照樣派）；子 agent（含紅隊）不拿使用者偏好、限制與現成修法，現成修法由主 agent 併進候選；中途不問使用者，目標不明改由帳號 `CLAUDE.md`「目標不明才問」在叫本支之前處理**（使用者定案）。
  同批：L0–L3 定義貼進提案 prompt；點名模型就帶 `model`；推薦版本不是紅隊驗過的原樣就補驗一次；輸出第一段寫「這次把目標理解成」、候選標「衝突：使用者講過的哪條條件」。
  依據：fable 子 agent 審 10-29～11-28 的 14 次追根——6 次鏡頭重複；A 獨有的提案被推薦 0 次、B 獨有的 3 次；4 次派完才發現目標設錯或使用者事後加條件；1 次子 agent 回「L0–L3 定義我沒讀到」。
  同日第二批（使用者定案）：第 3 步主 agent 自己追之前，先背景派 1 個沒看過對話的追根 agent，只給症狀、相關檔案與 git log；兩條對照不變量與停點，任一不同就算分歧。派提案之前先開 1 個紅隊驗因果鏈（最弱一環、另一個能同樣解釋的原因、一條分辨指令並實跑）：成立才往下；待驗照樣往下但標明；不成立兩邊都重追一次，第二次仍不成立輸出「根因未定」、不派提案。驗因果鏈放在提案之前，是為了重追時不會留下依舊鏈產出的候選。理由：根因原本只由看過整段對話的主 agent 追，提案 agent 拿到的是它的框。20f97328 候選全死的主因是不變量定太窄（主 agent 自述），所以對照也比不變量；那次反方其實推翻過一環因果鏈，不是「紅隊不審根因」的例子。
  同日第三批：驗收連三輪都在「成立／待驗／不成立／分歧／根因未定／Agent 叫不起來」各情況對輸出五段補洞，每補一處冒新斷點；改成通用規則——紅隊只判每條鏈「不成立／留著」，留著的＝在場的鏈（1 或 2 條），之後每步、每段輸出都對每條在場的鏈各寫一次；Agent 叫不起來時紅隊欄一律「未驗」。之後改用真實 bug 實跑驗收，不再只靠讀文件。
  否決：「派之前先鎖使用者已拍板、不可推翻的條件」——會擋掉 L3（改目標），追根就沒用了。沒做：審查建議的「點名 skill 被字面分流擋下」，那次是 `/cc-skillcheck` 還沒裝；現在同一個 plugin 內有它。
  **翻案條件**：30 天內有 2 次只派 B＋C、事後才發現平台現成機制能解 → A 改回預設；或 2 次因為子 agent 不知道使用者的限制，推薦了根本不能用的方案、整輪重跑 → 限制改成「已知條件，可推翻但要標明」給子 agent。

## P3 A/B 作廢

- **2026-09-23**｜P3 三支扛量 skill（cc-handover／cc-close／cc-gate）的 A/B 觀察期**作廢**，使用者決定。
  理由：原訂 2026-09-10 判定沒做；對照組在 `ac3f29d`、`470bab5` 已被改（接 spec 層），after 數字量不出 P3 的效果。
  四段改寫保留現狀，不 revert；基線 `docs/ab/2026-09-03-p3-baseline.md` 不再產 after 檔，2026-10-29 刪除（git 可撈）。

## 規則本文不敘述歷史

- **2026-09-03**｜skill 本文（`~/.claude/commands/cc-*.md`）只寫現行規則，
  不寫「X 已於 <日期> 退役／定案」。退役史的唯一落點是 `~/.claude` 的 git 歷史
  （`retired-commands/` 2026-10-17 已刪，兩張表在 commit `83b88fe` 之前的版本裡）。
  `test/test_skills.py` 守：command 本文一律不得有日期（2026-09-24 起，原本死法段的例外隨使用量死法一起拆掉）。

## Codex 版

- **2026-12-20**｜已註冊的本機市集與 `codex/preview/` 候選版分開。未獲安裝授權時只改候選外掛與候選全域約定。若市集改用固定版本、確認編輯不會更新全域，再檢討隔離方式。
- **2026-12-20**｜Codex 專用，不用 Hook 或自動串接。13 支都可手動，其中 6 支允許依意圖自動選用。整組與規則的相容性、技能間的分工及去留由 `gpt-map` 負責，逐支品質與安全由 `gpt-skill-audit` 負責。若實測再現誤觸，先核對實際載入的技能和規則，再調整分工。

## Antigravity 版

- **2026-11-28**｜Antigravity 版外掛整包收進 `antigravity/`（原樣匯入，不重構），repo 這份是真身，安裝處是複本。
  防什麼：它原本只在 `~/.gemini/config/plugins/cch-lite/`，沒有版控，重新產生就把修正蓋掉。
- **2026-11-28**｜Antigravity 的 PreToolUse hook **放行必須印 `{"decision":"allow"}`，不能印 `{}`、也不能不印**。
  實測：印 `{}` 時 8 次 `run_command` 全被擋（`ls`、`find`、`curl`、`rm` 單檔都算），錯誤是
  `tool call denied by pre-tool hook: `、理由空白；改印 `allow` 後新對話 3 次全部執行。
  這跟 Claude Code 相反——那邊 hook 不印東西＝沒意見、照平常權限走，所以同一支邏輯在 Claude Code 沒事。
  `allow` 不是「跳過 Antigravity 自己的詢問」：官方文件寫它交回下一個 hook 與預設權限規則
  （https://antigravity.google/docs/hooks.md ："delegating to the next hook or default policy"，2026-11-28 查），
  跳過詢問是另一個值 `auto_approve`（程式檔裡也有 `auto_approve`、`hook_auto_approve` 字樣）。
  app 內建的說明檔只列 allow／deny／ask／force_ask，沒寫這一點。這一條是照文件寫的，**行為未實測**。
- **2026-11-28**｜**未驗**：`{"decision":"force_ask"}` 在 Antigravity 裡是否真的跳確認框。安裝後出現過的指令全是該放行的，
  沒有一次走到這條路；`test/guard-bash-antigravity.test.mjs` 只證明 hook 印對了，不證明 Antigravity 照做。
- **2026-12-10**｜**guard-bash 判斷邏輯抽成 `hooks/guard-bash-core.mjs`，`antigravity/hooks/` 放逐字複本**，使用者經 `/cc-grill` 定案（BACKLOG #37）。
  兩個入口檔只管讀 stdin、印各平台答案。antigravity/ 會被 rsync 到別處單獨安裝，不能跨目錄 import，所以是複本不是引用；
  `test/guard-bash-antigravity.test.mjs` 第一項鎖兩份逐字相同。另一案「不併、共用測試」沒選：改判斷仍要改兩次。
- **2026-12-10**｜**Antigravity 版 skill 手動補到跟主版一致；之後主版改了只印警告、不擋 commit**，使用者經 `/cc-grill` 定案（BACKLOG #38）。
  `test/antigravity-sync.test.sh` 比對 `test/antigravity-synced.txt` 記的主版 cksum。另一案「寫腳本自動產生」沒選：cc-root／cc-setup 平台差異多，替換規則會比內容還複雜。
  Antigravity 版 cc-batch 指向 `/teamwork` 的兩處**保留**（使用者定；Antigravity 有沒有這個指令本 repo 沒查證）。
  **翻案條件**：警告累積到半數以上 skill 落後還沒人補 → 改成紅燈擋 commit。
- **2026-12-10**｜**加 `.github/workflows/test.yml`，每次推送在 Linux、UTF-8 語系下跑 `test/run-all.sh`**，使用者定案。沒有 claude 指令的項目印跳過。

## BACKLOG 格式

- **2026-12-10**｜**BACKLOG 分「必做」「加分」兩節；拿掉 `docs/archive/ICEBERG.md`，結案直接刪行**，使用者定案。0.7.30。
  判準：不做會有東西壞、不安全或文件誤導人＝必做，否則加分。必做不設上限（提醒門檻 8 條只警告），加分上限 10 條。
  理由：ICEBERG 同時收已結案（done／absorbed）與還想做（deferred），分不清哪份才算數；名字又跟回覆份量的「冰山」規則撞名。
  必做節的項目列不計 BACKLOG 4,000 字元水位（不然約 17 條就被字數擠掉，等於還是有上限）；檔頭與加分節照算。
  結案紀錄改靠 commit 訊息帶編號（`git log --grep '#N'`）；檔頭「下一個編號」防重用舊號（舊號只剩 git 歷史查得到）。
  已裝的 repo 不自動改：舊格式（沒分節）`check_docs.py` 照舊整份算，原有 `ICEBERG.md` 留著不動。
  **翻案條件**：常需要一次看「最近結案了哪些」而 `git log` 不夠用，再加回結案紀錄檔（只收已結束的）。

## 未達標，明列

- **2026-09-03**｜P3 計畫的「allowed-tools 收成逐條白名單」**改成只做半套**。
  理由：實測 allowed-tools 不收斂工具（見上）。唯讀那三支改用 `disallowed-tools` 才真的擋；
  cc-close／cc-gate／cc-handover 這種本來就要寫檔的，工具粒度的白名單給不出保護
  （擋不了「只准寫 docs/plans/**」這種路徑條件），allowed-tools 只留作預先放行減少提示。
  真要擋路徑，落點是 `hooks/guard-bash.mjs` 那類 PreToolUse hook，不是 frontmatter。
