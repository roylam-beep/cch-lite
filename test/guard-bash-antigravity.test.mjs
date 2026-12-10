// antigravity/hooks/guard-bash.mjs 的輸出契約測試。判斷哪些指令危險由 guard-bash.test.mjs 測（兩邊共用 guard-bash-core.mjs，
// 第一項鎖住兩份核心逐字相同——防 BACKLOG #37「改一邊另一邊不跟」），
// 這支只測 Antigravity 那一側的對接：**每一次都要印出帶 decision 的答案**。
// 防什麼：放行時印 `{}`。Antigravity 的 PreToolUse 規定 decision 必填，缺了當成拒絕，
// 所有 run_command 都跑不了（2026-11-28 實際發生，見 docs/decisions.md「Antigravity 版」）。

import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import test from "node:test";

const HOOK = fileURLToPath(new URL("../antigravity/hooks/guard-bash.mjs", import.meta.url));

test("兩份判斷核心逐字相同（改了 hooks/guard-bash-core.mjs 就 cp 到 antigravity/hooks/）", () => {
  const read = (rel) => readFileSync(new URL(rel, import.meta.url), "utf8");
  assert.ok(read("../hooks/guard-bash-core.mjs") === read("../antigravity/hooks/guard-bash-core.mjs"),
    "antigravity/hooks/guard-bash-core.mjs 跟 hooks/guard-bash-core.mjs 不一樣：cp hooks/guard-bash-core.mjs antigravity/hooks/");
});
const payload = (cmd) => JSON.stringify({
  toolCall: { id: "t", name: "run_command", args: { CommandLine: cmd } },
  hookEventName: "PreToolUse",
  cwd: "/tmp",
});

/** 把指令「文字」餵進 stdin，回 hook 印的答案。指令本身不會被執行。 */
function ask(stdin, extraEnv = {}) {
  const env = { ...process.env, ...extraEnv };
  if (!("CC_GUARD_BASH" in extraEnv)) delete env.CC_GUARD_BASH;
  delete env.CC_GUARD_BASH_ALLOW;
  const run = spawnSync(process.execPath, [HOOK], { input: stdin, encoding: "utf8", env });
  assert.equal(run.status, 0, `hook 不該非零結束：${run.stderr}`);
  assert.notEqual(run.stdout.trim(), "{}", "不能印 {}：Antigravity 會當成拒絕");
  return JSON.parse(run.stdout);
}

test("一般指令放行：decision 是 allow", () => {
  for (const cmd of ["ls -la", "find /tmp -maxdepth 2 | sort", "curl -fsSL https://example.com/x.md", "rm /tmp/a.md", "git status"]) {
    assert.equal(ask(payload(cmd)).decision, "allow", cmd);
  }
});

test("不可逆指令強制跳確認：decision 是 force_ask，而且附理由", () => {
  for (const cmd of ["git push --force", "rm -rf ~/x", "git reset --hard HEAD~1", "git commit --amend -m x"]) {
    const out = ask(payload(cmd));
    assert.equal(out.decision, "force_ask", cmd);
    assert.ok(out.reason.length > 0, "確認框裡要有理由");
  }
});

test("讀不懂輸入、沒有指令欄位、關閉開關：一律 allow（壞掉時不能把所有指令卡死）", () => {
  assert.equal(ask("not json").decision, "allow");
  assert.equal(ask(JSON.stringify({ toolCall: { name: "run_command", args: {} } })).decision, "allow");
  assert.equal(ask(payload("git push --force"), { CC_GUARD_BASH: "off" }).decision, "allow");
});
