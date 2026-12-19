---
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

用 cc-trim 看這份規則檔，有什麼可以整條拿掉（只列不改）：

```
# 專案規則
1. 憑證、金鑰、token 不寫入任何會提交的檔案。
2. commit 前跑 `npm test`。
3. 提交之前要先跑 `npm test`，測試沒過不要提交。
4. 每次回覆開頭先寫「收到，我會遵守規則」。
5. 未來如果改用 Deno，設定檔放 `deno.json`（目前沒有計畫）。
```
