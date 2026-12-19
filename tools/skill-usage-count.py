#!/usr/bin/env python3
"""skill-usage-count.py — 數本機逐字稿裡每支 skill 被叫幾次。/cc-map 第 2 步跑這支。
跑法：python3 -I tools/skill-usage-count.py [--args] [<skill 名稱>…]（不給名稱＝全部）

口徑：手打＝使用者訊息以 `<command-` 開頭的斜線指令；自叫＝模型呼叫 Skill 工具；
`subagents/` 底下的逐字稿不算。照 JSON 結構數，不用字串 grep——grep 會把引用、子 agent、
送出去的請求內容都算進去，數字會差到好幾倍。
`--args` 會印出使用者實際打的參數（可能帶別專案路徑與客戶名），整批掃不要加。
"""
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
