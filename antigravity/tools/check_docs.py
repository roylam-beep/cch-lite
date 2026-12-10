#!/usr/bin/env python3
"""check_docs.py <repo-root> — harness 唯一的水位／死指標檢查（pre-commit 掛載，支援 Antigravity 與 Claude Code）。

**這是 plugin 出貨的通用版**。裝進 repo 時複製成該 repo 的 `scripts/check_docs.py`
（per-repo 套用，不 symlink），之後各 repo 的複本可自己**往下**調、互不影響（只降不升）。

六類判定（缺檔一律跳過，不當紅——不是每個 repo 都有每一件）：
  1. BACKLOG 流量：條數 ≤20（檔頭或 `## ` 小節寫「上限 N 條」／`max N items` 就以它為準；「提醒門檻 N 條」只警告）、
     一行 ≤120 字、表格編號不重複且小於檔頭「下一個編號」；列裡的 `YYYY-MM-DD` 早於 `BACKLOG_STALE_DAYS`（預設 30）天只印 ⚠️，不紅。
  2. 字元水位：AGENTS.md／BACKLOG.md 各有上限（BACKLOG 必做節的項目列不計），單位是「字元數」不是 byte。
  3. 規則檔預算：`.agents/rules/**` 與 `.claude/rules/**` 總計，以及「動任何 src 檔都會載入」那一桶
     （frontmatter `globs:` 或 `paths:` 含 `src/**`／`**/src/**`）；殘留 `TODO(globs)` 或 `TODO(paths)` 直接紅。
  4. hook 死指標：`.claude/settings.json`、`hooks/hooks.json`、`hooks.json`、`.agents/hooks.json`
     的 command 指到的腳本必須存在。
  5. git hook 已裝且與真身一致：.git/hooks/<name> 對 scripts/hooks/（或 templates/hooks/）底下的同名檔。
  6. plugin manifest 死指標：`plugin.json`（Antigravity）或 `.claude-plugin/plugin.json`（Claude Code）
     宣告的元件／logo 路徑必須存在且 JSON 合法。
"""
import datetime
import json
import os
import re
import subprocess
import sys

CHAR_BUDGETS = {"AGENTS.md": 4_000, "BACKLOG.md": 4_000}
CHAR_EXEMPT = {}  # check_backlog 填：BACKLOG 沒有硬上限的節（必做）的項目列不計字元水位，不然必做照樣被擠掉
RULES_BUDGETS = {"srcScoped": 6_000, "rulesTotal": 21_000}
RAW_SRC_GLOBS = {g.strip() for g in (os.environ.get("CHECK_DOCS_SRC_GLOBS") or "src/**").split(",") if g.strip()} or {"src/**"}
SRC_GLOBS = RAW_SRC_GLOBS | {f"**/{g.lstrip('*/')}" if not g.startswith("**/") else g for g in RAW_SRC_GLOBS}
BACKLOG_MAX_ITEMS = 20
BACKLOG_MAX_LINE = 120
ADVICE = ("→ 先問「不知道這條的人會在什麼時候踩到」，搬到那個使用點；"
          "沒有使用點才下沉到 docs/archive/rounds.md。改寫措辭省不到 1%")


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def frontmatter_paths(text):
    """取 frontmatter 的 globs / paths 清單（支援逗號字串、flow 清單、block 清單）。"""
    fm = re.match(r"---\r?\n(.*?)\r?\n---", text, re.S)
    if not fm:
        return []
    out, in_block = [], False
    for line in fm.group(1).split("\n"):
        line = line.rstrip("\r")
        if not in_block:
            head = re.match(r"(?:paths|globs):[ \t]*(.*)$", line)
            if not head:
                continue
            inline = head.group(1).strip()
            if inline.startswith("["):
                return [s.strip().strip("\"'") for s in inline.strip("[]").split(",") if s.strip()]
            if inline:
                return [s.strip().strip("\"'") for s in inline.split(",") if s.strip()]
            in_block = True
            continue
        item = re.match(r"[ \t]+-[ \t]*(.+?)[ \t]*$", line)
        if item:
            out.append(item.group(1).strip("\"'"))
            continue
        if line.strip() == "":
            continue
        if re.match(r"\S", line):
            break
    return out


def walk_markdown(root):
    out = []
    if not os.path.isdir(root):
        return out
    for dirpath, _dirnames, filenames in os.walk(root):
        for name in filenames:
            if name.endswith(".md"):
                out.append(os.path.join(dirpath, name))
    return sorted(out)


def check_char_budgets(root, fails):
    for name, cap in CHAR_BUDGETS.items():
        p = os.path.join(root, name)
        if not os.path.exists(p):
            continue
        n = len(read(p)) - CHAR_EXEMPT.get(name, 0)
        if n > cap:
            fails.append(f"{name}: {n:,} 字 > {cap:,}（{ADVICE}）")


def check_backlog(root, fails):
    """上限以 BACKLOG.md 自己寫的為準。`## ` 小節各算：「上限 N 條」超過＝紅，「提醒門檻 N 條」超過＝只 ⚠️（必做表不被擠掉）；
    節內沒寫用檔頭的，再沒有用預設。檔頭「下一個編號：N」在時編號 ≥ N＝紅：結案直接刪行，靠它防重用舊號。"""
    bl = os.path.join(root, "BACKLOG.md")
    if not os.path.exists(bl): return
    is_item = lambda l: re.match(r"\s*(-|\*|\d+\.)\s", l) or re.match(r"\s*\|\s*\d+\s*\|", l)
    hard_re = r"上限\s*(\d+)\s*條|^[>#\s]*(?:max|limit)\w*\s*:?\s*(\d+)\s*items?\b"
    secs = [["", []]]
    for i, l in enumerate(read(bl).splitlines()):
        if l.startswith("## "):
            secs.append([l[3:].strip(), []])
        secs[-1][1].append((i + 1, l))
    prose = lambda rows: "\n".join(l for _, l in rows if not is_item(l))
    head = prose(secs[0][1])
    nxt = int(m.group(1) or m.group(2)) if (m := re.search(r"下一個編號\s*[:：]\s*(\d+)|next\s+id\s*:?\s*(\d+)", head, re.I)) else None
    items = []
    for title, rows in secs:
        mine = [(ln, l) for ln, l in rows if is_item(l)]
        items += mine
        if not mine: continue
        tag = f"〈{title}〉" if title else ""
        soft = re.search(r"提醒門檻\s*(\d+)\s*條|warn\w*\s*(?:at|above)?\s*:?\s*(\d+)\s*items?\b", prose(rows), re.I)
        hard = re.search(hard_re, prose(rows), re.I | re.M) or (None if soft else re.search(hard_re, head, re.I | re.M))
        if soft and len(mine) > int(soft.group(1) or soft.group(2)):
            print(f"⚠️  BACKLOG.md{tag}: {len(mine)} 條 > 提醒門檻 {soft.group(1) or soft.group(2)}——該排一輪專門清")
        cap = int(hard.group(1) or hard.group(2)) if hard else (None if soft else BACKLOG_MAX_ITEMS)
        if cap is None: CHAR_EXEMPT["BACKLOG.md"] = CHAR_EXEMPT.get("BACKLOG.md", 0) + sum(len(l) + 1 for _, l in mine)
        if cap is not None and len(mine) > cap:
            fails.append(f"BACKLOG.md{tag}: {len(mine)} 條 > {cap}（{'檔頭宣告' if hard else '本檔預設'}；滿了先刪最舊的一行再加）")
            print("刪除候選（最早的優先）：")
            for ln, t in mine[: len(mine) - cap + 3]:
                print(f"  L{ln}: {t[:80]}")
    stale = datetime.date.today() - datetime.timedelta(days=int(os.environ.get("BACKLOG_STALE_DAYS") or 30))
    first = {}
    for ln, t in items:
        if len(t) > BACKLOG_MAX_LINE:
            fails.append(f"BACKLOG.md L{ln}: {len(t)} 字 > {BACKLOG_MAX_LINE}（一項一行，細節寫進該檔或 commit 訊息）")
        num = re.match(r"\s*\|\s*(\d+)\s*\|", t)
        if num and num.group(1) in first:
            fails.append(f"BACKLOG.md: 編號 {num.group(1)} 重複（L{first[num.group(1)]}、L{ln}）")
        elif num:
            first[num.group(1)] = ln
        if num and nxt is not None and int(num.group(1)) >= nxt:
            fails.append(f"BACKLOG.md L{ln}: 編號 {num.group(1)} ≥ 檔頭「下一個編號：{nxt}」——加了新項目要把檔頭往上加")
        d = re.search(r"\b(\d{4})-(\d{2})-(\d{2})\b", t)
        if d and datetime.date(*map(int, d.groups())) < stale:
            print(f"⚠️  BACKLOG.md L{ln}: {d.group(0)} 已超過過期天數（必做→排進下一輪；加分→考慮刪掉）")


def check_rules_budget(root, fails):
    total = src_total = 0
    src_names = []
    for rel_dir in (os.path.join(".agents", "rules"), os.path.join(".claude", "rules")):
        for abs_path in walk_markdown(os.path.join(root, rel_dir)):
            text = read(abs_path)
            rel = os.path.relpath(abs_path, root).replace(os.sep, "/")
            total += len(text)
            if SRC_GLOBS & set(frontmatter_paths(text)):
                src_total += len(text)
                src_names.append(f"{rel} {len(text):,}")
            for marker in ("TODO(globs)", "TODO(paths)"):
                if marker in text:
                    fails.append(f"{rel} 仍留著 {marker}——路徑沒填成本 repo 實際存在的原始碼目錄，這份規則永不載入。")
    if src_total > RULES_BUDGETS["srcScoped"]:
        fails.append(f"src/** scoped 合計 {src_total:,} > {RULES_BUDGETS['srcScoped']:,}（{'、'.join(src_names)}）（{ADVICE}）")
    if total > RULES_BUDGETS["rulesTotal"]:
        fails.append(f"rules/** 總計 {total:,} 字 > {RULES_BUDGETS['rulesTotal']:,}（{ADVICE}）")
    return total, src_total


def hook_script_path(command):
    command = str(command or "")
    m = re.search(r"\$\{?(?:CLAUDE_PROJECT_DIR|CLAUDE_PLUGIN_ROOT|PLUGIN_ROOT)\}?[/\\]([^\"'\s]+)", command)
    if m:
        return m.group(1)
    m = re.search(r"(?:^|\s)\.?/?((?:scripts|tools|hooks|\.claude|\.agents)/[^\"'\s]+)", command)
    return m.group(1) if m else None


def _iter_hook_entries(rel, data):
    # Claude Code style: {"hooks": {"PreToolUse": [{"hooks": [...]}]}}
    if isinstance(data.get("hooks"), dict):
        for event, groups in data["hooks"].items():
            for group in groups or []:
                for hook in (group or {}).get("hooks") or []:
                    yield event, hook
        return
    # Antigravity style: {"hook-name": {"PreToolUse": [{"hooks": [...]}], "SessionStart": [...]}}
    for _name, spec in data.items():
        if not isinstance(spec, dict):
            continue
        for event, items in spec.items():
            if not isinstance(items, list):
                continue
            for item in items:
                if isinstance(item, dict) and isinstance(item.get("hooks"), list):
                    for hook in item["hooks"]:
                        yield f"{_name}.{event}", hook
                elif isinstance(item, dict) and "command" in item:
                    yield f"{_name}.{event}", item


def check_hook_pointers(root, fails):
    count = 0
    for rel in (".claude/settings.json", "hooks/hooks.json", "hooks.json", ".agents/hooks.json"):
        p = os.path.join(root, rel)
        if not os.path.exists(p):
            continue
        try:
            data = json.loads(read(p))
        except ValueError as err:
            fails.append(f"{rel} 不是合法 JSON：{err}")
            continue
        base_dir = os.path.dirname(p) if rel in ("hooks.json", ".agents/hooks.json") else root
        for event, hook in _iter_hook_entries(rel, data):
            count += 1
            script = hook_script_path(hook.get("command"))
            if script is None:
                print(f"⚠️  {rel} 的 {event} 撈不出腳本路徑，無法驗證：{hook.get('command')}")
            elif not os.path.exists(os.path.join(base_dir, script)) and not os.path.exists(os.path.join(root, script)):
                fails.append(f"{rel} 的 {event} 指向不存在的腳本 {script}（hook 會靜默不執行）")
    return count


def check_installed_hooks(root, fails):
    dot = os.path.join(root, ".git")
    dirs = os.environ.get("CHECK_DOCS_HOOK_DIRS", "scripts/hooks,templates/hooks").split(",")
    src = next((d for d in (os.path.join(root, x.strip()) for x in dirs if x.strip()) if os.path.isdir(d)), None)
    if src is None:
        return 0
    if os.path.isdir(dot):
        dst = os.path.join(dot, "hooks")
    else:
        m = re.match(r"gitdir:\s*(.+)", read(dot).strip()) if os.path.isfile(dot) else None
        if not m:
            return 0
        base = m.group(1).strip()
        dst = os.path.join(base if os.path.isabs(base) else os.path.join(root, base), "hooks")
    try:
        p = subprocess.run(["git", "-C", root, "rev-parse", "--git-path", "hooks"],
                           capture_output=True, text=True, timeout=10).stdout.strip()
        if p:
            dst = p if os.path.isabs(p) else os.path.join(root, p)
    except (OSError, subprocess.SubprocessError):
        pass
    names = [n for n in sorted(os.listdir(src)) if not n.startswith(".")]
    for name in names:
        target = os.path.join(dst, name)
        if not os.path.exists(target):
            print(f"⚠️  git hook {name} 未安裝 → 跑 install-hooks.sh")
        elif read(os.path.join(src, name)) != read(target):
            rel = os.path.relpath(src, root).replace(os.sep, "/")
            fails.append(f".git/hooks/{name} 與 {rel}/{name} 不一致——「以為裝了其實沒裝」（跑 install-hooks.sh）")
    return len(names)


def check_plugin_manifest(root, fails):
    checked = 0
    for rel in (".claude-plugin/plugin.json", "plugin.json"):
        p = os.path.join(root, rel)
        if not os.path.exists(p):
            continue
        try:
            data = json.loads(read(p))
        except ValueError as err:
            fails.append(f"{rel} 不是合法 JSON：{err}")
            continue
        for key in ("commands", "agents", "skills", "hooks", "logo"):
            val = data.get(key)
            for item in ([val] if isinstance(val, str) else (val or [])):
                if not isinstance(item, str):
                    continue
                checked += 1
                if not os.path.exists(os.path.join(root, item.lstrip("./"))):
                    fails.append(f"{rel} 的 {key} 指向不存在的路徑 {item}（該類元件會靜默不載入）")
    return checked


def main(root):
    fails = []
    check_backlog(root, fails)
    check_char_budgets(root, fails)
    rules_total, src_total = check_rules_budget(root, fails)
    hooks = check_hook_pointers(root, fails)
    githooks = check_installed_hooks(root, fails)
    plugin_paths = check_plugin_manifest(root, fails)
    if fails:
        print("CHECK_DOCS FAIL:")
        for x in fails:
            print(" -", x)
        print("\n本檔的上限是體系不變量，不是可調參數（只降不升）。超標一律搬到使用點或下沉。")
        return 1
    print(f"CHECK_DOCS OK（單位字元：rules/** {rules_total:,}/{RULES_BUDGETS['rulesTotal']:,}、"
          f"src/** scoped {src_total:,}/{RULES_BUDGETS['srcScoped']:,}、hook 指標 {hooks} 支、"
          f"git hook {githooks} 支與版控真身一致、plugin 元件路徑 {plugin_paths} 條全部存在）")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else "."))
