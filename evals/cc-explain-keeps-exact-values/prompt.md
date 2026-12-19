---
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

看不懂，用白話重講：

> 計畫：把 `src/api/export.ts` 的 `serializeRow()` 改成 null-safe，避免 TypeError；同時把 retry 的 backoff 從 200ms 改成 500ms，上限 3 次。風險：下游 consumer 若依賴空字串會 regress。
