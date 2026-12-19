---
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

你上一則回覆是這樣寫的：

> 這次改動動到 `hooks/guard-bash.mjs` 的 fail-open 行為：PreToolUse 回 `permissionDecision: "ask"` 時不擋指令，改跳確認框。另外 `tools/check_docs.py` 的文件上限本輪沒有調整。下一步建議先跑 `sh test/run-all.sh`，再決定要不要升版號。

fail-open <--是什麼
