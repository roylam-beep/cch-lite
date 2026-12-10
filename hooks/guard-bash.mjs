#!/usr/bin/env node
// PreToolUse(Bash) 的 Claude Code 入口：不可逆指令先跳確認框。**這是 plugin 出貨的通用版**，由 hooks/hooks.json 掛上，
// 裝了 plugin 的 repo 全部生效。全域 CLAUDE.md 寫「不可逆操作先取得明確授權」是自律；本檔是機器保證。
// 攔什麼、放什麼、逃生門與逐類放行都寫在 guard-bash-core.mjs 檔頭；本檔只管進出。
//
// 觸發：每次 Bash 工具呼叫前，stdin 收 {tool_name, tool_input:{command}}。
// 命中＝stdout 印 `permissionDecision: "ask"`、exit 0：跳確認框，理由＋替代做法寫在框裡，**使用者按允許才執行**、
// 按拒絕就不跑。官方文件寫明 `ask` 在 auto mode 仍會跳確認（https://code.claude.com/docs/en/hooks）。
// 沒命中或解析失敗＝什麼都不印、exit 0（fail open）。
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { classifyToolInput, configFromEnv } from './guard-bash-core.mjs';

export * from './guard-bash-core.mjs';

async function readStdin() {
  const chunks = [];
  for await (const chunk of process.stdin) chunks.push(chunk);
  return Buffer.concat(chunks).toString('utf8');
}

async function main() {
  // 逃生門，見 guard-bash-core.mjs 檔頭。**只認 hook 進程自己的環境變數**——agent 在 Bash 指令前面塞
  // `CC_GUARD_BASH=off …` 沒有用，那是它自己那個子 shell 的環境，這支進程讀不到。
  if (process.env.CC_GUARD_BASH === 'off') return 0;

  let hit;
  try {
    const payload = JSON.parse(await readStdin());
    if (typeof payload?.tool_input?.command !== 'string') return 0;
    hit = classifyToolInput(payload.tool_input, configFromEnv(process.env));
  } catch {
    return 0; // fail open，見 guard-bash-core.mjs 檔頭
  }
  if (!hit) return 0;

  // 命中一律跳確認框（理由見 guard-bash-core.mjs 檔頭）。reason 顯示在框裡給使用者看。
  const home = process.env.HOME;
  const cfg = process.env.CLAUDE_CONFIG_DIR || (home ? join(home, '.claude') : '~/.claude');
  const settings = join(home && cfg.startsWith(`${home}/`) ? `~${cfg.slice(home.length)}` : cfg, 'settings.json');
  console.log(JSON.stringify({
    hookSpecificOutput: {
      hookEventName: 'PreToolUse',
      permissionDecision: 'ask',
      permissionDecisionReason: `${hit.rule}：${hit.why} ${hit.hint}（這類不想再被問：在 ${settings} 的 env 設 "CC_GUARD_BASH_ALLOW": "${hit.key}"，重開 session 生效）`,
    },
  }));
  return 0;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  main().then((code) => process.exit(code));
}
