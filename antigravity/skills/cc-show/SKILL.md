---
name: cc-show
description: 把當前主題畫成對話內的互動圖（generative_ui inline widget：SVG／HTML／Mermaid）取代散文；`tree` ＝改給文字樹，`artifact` ＝要保存或分享的版本。使用者說「畫出來」「圖解」時用；回覆要講流程有分支、三個以上東西互相連、改前改後對照、時間順序交錯時，也主動用這支，不必等使用者開口。EN: draw it, diagram, visualize instead of prose; use proactively for branching flows, 3+ connected things, before/after, interleaved timelines
---

把使用者指定的主題畫出來（有給 `tree`＝文字樹；有給 `artifact`＝要保存或分享的 Artifact 版本）。**視覺是取代散文，不是額外附加**——畫了圖就把那段文字刪掉。

## 選媒介：三行，照字面判，不自己省

- **預設＝互動圖表／inline widget**（使用 Antigravity 內建 `generative_ui` skill，或 Markdown Mermaid 圖）。叫了這支就是要圖，不准用一句話或一棵樹交差。
- 指定 `tree` 開頭＝**文字圖**：file tree（誰負責什麼）／call tree（執行順序）／`git diff --stat`／一張小表。
- 指定 `artifact`，或使用者說要保存／分享＝**Artifact**。

**inline widget**——使用 `generative_ui` skill 的規範產出（必要時先讀取 `~/.gemini/antigravity/builtin/skills/generative_ui/SKILL.md`），不要跟使用者報告你讀了它。
若當前環境不支援互動 widget，退回 Markdown Mermaid 圖或文字圖，回覆註明「已降級」。

**Artifact**——使用 `write_file` 寫入 `<Artifact Directory Path>` 並附 `ArtifactMetadata`（見 `<artifacts>` 規則，支援 ```mermaid 圍欄或依 `generative_ui` 寫獨立 HTML）。

## 畫什麼

**每次回覆最多 2 個視覺。只留回答當前問題所需的節點**——把整棵樹倒出來等於沒畫。

widget 或 Artifact 的圖：節點 ≤9、箭頭 ≤12、強調色 ≤2 個，超過就拆成總覽＋細節兩張。
畫完試著刪：能刪掉一個節點、合併總是一起出現的兩個、或刪一條排版就看得出的線，就刪。

節點與邊要對得上真實的 `檔案:行號`；**沒查證的關係用虛線並標 `[推測]`**。
圖不能造假結構——看起來完整比看起來殘缺危險得多。

## 規矩

- **唯讀。** 不改被畫的東西、不 commit。文字圖不落檔；只有 Artifact 會產檔。
- 畫完一句話收尾：**這張圖要你看出的那件事**。看不出來就是畫錯了，重畫。

## 防什麼

用長篇散文描述結構，讀的人看不出誰連到誰；以及手動叫了這支，卻只拿到一句話或一棵樹。
