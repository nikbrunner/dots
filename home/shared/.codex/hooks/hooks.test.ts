import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { test } from "vite-plus/test";
import { guardReason } from "./bash-guards.ts";

type Group = { matcher?: string; hooks: { command: string }[] };
const { hooks }: { hooks: Record<string, Group[]> } = JSON.parse(
  readFileSync(new URL("./hooks.json", import.meta.url), "utf8"),
);
const home = fileURLToPath(new URL("../../", import.meta.url));

function invoke(event: string, payload: { tool_name?: string } & Record<string, unknown> = {}) {
  return hooks[event]
    .filter(({ matcher }) => !matcher || new RegExp(matcher).test(payload.tool_name ?? ""))
    .flatMap((group) => group.hooks)
    .map(({ command }) =>
      spawnSync("/bin/sh", ["-c", command], {
        encoding: "utf8",
        env: { ...process.env, HOME: home },
        input: JSON.stringify({ hook_event_name: event, ...payload }),
      }),
    );
}

test("startup and prompt hooks supply the shared instructions", () => {
  assert.match(invoke("SessionStart")[0].stdout, /Clear and warm/);
  const prompt = invoke("UserPromptSubmit")
    .map((result) => result.stdout)
    .join("\n");
  assert.match(prompt, /Current date\/time:/);
  assert.match(prompt, /available skills/);
  assert.match(prompt, /nbr-voice, before you send:/);
});

test("shell denials and manual confirmations share the Git and secret rules", () => {
  for (const command of ["sed -i s/a/b/ app.ts", "git add -A", "git worktree add ../copy"]) {
    assert.ok(guardReason(command, []), command);
  }
  const guards = [{ secret: "EXAMPLE_KEY", wrapper: "wrapped-tool" }];
  assert.match(guardReason("echo EXAMPLE_KEY", guards) ?? "", /Run wrapped-tool/);
  assert.equal(guardReason("wrapped-tool EXAMPLE_KEY", guards), null);
  for (const command of ["git push --force-with-lease", "git commit -n"]) {
    const [result] = invoke("PreToolUse", { tool_name: "Bash", tool_input: { command } });
    assert.equal(result.status, 2);
    assert.match(result.stderr, /Nik can run it in his terminal/);
    assert.doesNotMatch(result.stderr, /Confirm\?/);
  }
  assert.equal(guardReason("git status", guards), null);
});

test("question tools block a second question", () => {
  for (const tool_name of [
    "request_user_input",
    "message_user__request_user_input",
    "request_user_input_async",
  ]) {
    for (const count of [1, 2]) {
      const [result] = invoke("PreToolUse", {
        tool_name,
        tool_input: { questions: Array(count).fill({}) },
      });
      assert.equal(result.status, count > 1 ? 2 : 0);
    }
  }
});

test("both stop checks can continue a reply only once", () => {
  const payload = { last_assistant_message: "We utilize #52." };
  assert.deepEqual(
    invoke("Stop", payload).map((r) => r.status),
    [2, 2],
  );
  assert.deepEqual(
    invoke("Stop", { ...payload, stop_hook_active: true }).map((r) => r.status),
    [0, 0],
  );
});

test("Markdown findings distinguish files with the same name", () => {
  const cwd = mkdtempSync(join(tmpdir(), "codex-voice-"));
  try {
    const patch = ["*** Begin Patch"];
    for (const dir of ["a", "b"]) {
      mkdirSync(join(cwd, dir));
      writeFileSync(join(cwd, dir, "README.md"), "We utilize it.\n");
      patch.push(`*** Add File: ${dir}/README.md`, "+We utilize it.");
    }
    patch.push("*** End Patch");
    const [result] = invoke("PostToolUse", {
      tool_name: "apply_patch",
      cwd,
      tool_input: { command: patch.join("\n") },
    });
    assert.equal(result.status, 0, result.stderr);
    const { additionalContext } = JSON.parse(result.stdout).hookSpecificOutput;
    assert.match(additionalContext, /a\/README\.md/);
    assert.match(additionalContext, /b\/README\.md/);
  } finally {
    rmSync(cwd, { force: true, recursive: true });
  }
});

test("a multi-file patch checks added prose at the destination and leaves code and context alone", () => {
  const cwd = mkdtempSync(join(tmpdir(), "codex-voice-"));
  try {
    writeFileSync(join(cwd, "after.md"), "We leverage it.\n\nWe utilize it.\n");
    writeFileSync(join(cwd, "code.md"), "```sh\nWe utilize it.\n```\n");
    const command = [
      "*** Begin Patch",
      "*** Update File: before.md",
      "*** Move to: after.md",
      "@@",
      " We leverage it.",
      " ",
      "-Old.",
      "+We utilize it.",
      "*** Add File: code.md",
      "+```sh",
      "+We utilize it.",
      "+```",
      "*** Delete File: gone.md",
      "*** End Patch",
    ].join("\n");
    const [result] = invoke("PostToolUse", {
      tool_name: "apply_patch",
      cwd,
      tool_input: { command },
    });
    assert.equal(result.status, 0, result.stderr);
    const { additionalContext } = JSON.parse(result.stdout).hookSpecificOutput;
    assert.match(additionalContext, /after\.md line 3: "utilize"/);
    assert.doesNotMatch(additionalContext, /leverage|code\.md|gone\.md/);
  } finally {
    rmSync(cwd, { force: true, recursive: true });
  }
});
