import { check as bulkStage } from "../../.agents/hooks/bulk-stage.ts";
import { check as forcePush } from "../../.agents/hooks/force-push.ts";
import { check as inPlaceEdit } from "../../.agents/hooks/in-place-edit.ts";
import { block, run } from "../../.agents/hooks/lib/cli.ts";
import { check as noVerify } from "../../.agents/hooks/no-verify.ts";
import { check as secretWrapper, loadGuards } from "../../.agents/hooks/secret-wrapper.ts";
import { check as worktreeAdd } from "../../.agents/hooks/worktree-add.ts";

export function guardReason(command: string, guards = loadGuards()): string | null {
  const deny =
    inPlaceEdit(command) ??
    bulkStage(command) ??
    worktreeAdd(command) ??
    secretWrapper(command, guards);
  if (deny) return deny.reason;
  const ask = forcePush(command) ?? noVerify(command);
  if (!ask) return null;
  const reason = ask.reason.replace(/ Confirm\?$/, "");
  return `${reason} Codex blocks this command. Nik can run it in his terminal.`;
}

if (import.meta.main) {
  run((_, input) => {
    const reason = guardReason(input());
    return reason ? block(reason) : 0;
  });
}
