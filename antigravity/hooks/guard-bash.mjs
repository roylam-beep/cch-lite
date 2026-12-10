#!/usr/bin/env node
// PreToolUse(run_command) 不可逆指令先跳確認框。**Antigravity 專用版**，由 plugin 根目錄 hooks.json 掛上。
// 全域規範寫「不可逆操作先取得明確授權」是自律；本檔是機器保證。
// 攔什麼、放什麼寫在 guard-bash-core.mjs 檔頭（cch-lite hooks/guard-bash-core.mjs 的逐字複本）；本檔只管進出。
//
// 觸發：每次 run_command 呼叫前，stdin 收 {toolCall:{name, args:{CommandLine}}, artifactDirectoryPath, cwd}，
// 命中回 {"decision":"force_ask","reason":"..."}（忽略 Always Allow 快取，強制跳確認）；放行回 {"decision":"allow"}。
// 命中＝stdout 印 `{"decision":"force_ask","reason":"..."}`、exit 0：強制跳確認框（忽略快取允許），理由＋替代做法寫在框裡，**使用者按允許才執行**、
// 按拒絕就不跑；放行印 `{"decision":"allow"}`——**不能印 `{}`**：`decision` 是必填，缺了 Antigravity 當成拒絕。
// `allow`＝放行，並交回下一個 hook 與 Antigravity 預設權限規則，不會蓋過使用者設的規則
// （官方 https://antigravity.google/docs/hooks.md ："delegating to the next hook or default policy"）。
// 要跳過 Antigravity 自己的詢問是另一個值 `auto_approve`，本檔不用。
import { realpathSync } from 'node:fs';
import { join, posix } from 'node:path';
import { fileURLToPath } from 'node:url';
import { classifyToolInput, configFromEnv } from './guard-bash-core.mjs';

export * from './guard-bash-core.mjs';

/**
 * 放行時印的答案。Antigravity 的 PreToolUse 規定 `decision` 必填，印 `{}` 會被當成拒絕
 * （錯誤訊息 `tool call denied by pre-tool hook: `，理由是空的），所有 run_command 都跑不了。
 */
const PASS = JSON.stringify({ decision: 'allow' });

async function readStdin() {
  const chunks = [];
  for await (const chunk of process.stdin) chunks.push(chunk);
  return Buffer.concat(chunks).toString('utf8');
}

async function main() {
  // 逃生門，見 guard-bash-core.mjs 檔頭。**只認 hook 進程自己的環境變數**——agent 在指令前面塞
  // `CC_GUARD_BASH=off …` 沒有用，那是它自己那個子 shell 的環境，這支進程讀不到。
  if (process.env.CC_GUARD_BASH === 'off') {
    console.log(PASS);
    return 0;
  }

  let hit;
  try {
    const payload = JSON.parse(await readStdin());
    const toolInput = payload?.toolCall?.args ?? payload?.tool_input;
    const command = toolInput?.CommandLine ?? toolInput?.commandLine ?? toolInput?.command;
    if (typeof command !== 'string') {
      console.log(PASS);
      return 0;
    }
    const opts = configFromEnv(process.env);
    if (typeof payload?.artifactDirectoryPath === 'string' && payload.artifactDirectoryPath) {
      const scratchRoot = posix.normalize(join(payload.artifactDirectoryPath, 'scratch'));
      opts.scratchPrefixes = [scratchRoot.endsWith('/') ? scratchRoot : `${scratchRoot}/`];
    }
    hit = classifyToolInput(toolInput, opts);
  } catch {
    console.log(PASS);
    return 0; // fail open，見 guard-bash-core.mjs 檔頭
  }
  if (!hit) {
    console.log(PASS);
    return 0;
  }

  // 命中一律強制跳確認框（force_ask 忽略 Always Allow 快取）。
  console.log(JSON.stringify({
    decision: 'force_ask',
    reason: `${hit.rule}：${hit.why} ${hit.hint}（這類不想再被問：在啟動 Antigravity 的環境設 CC_GUARD_BASH_ALLOW="${hit.key}"，或在 cch-lite 外掛頁暫時停用）`,
  }));
  return 0;
}

if (process.argv[1] && realpathSync(fileURLToPath(import.meta.url)) === realpathSync(process.argv[1])) {
  main().then((code) => process.exit(code));
}
