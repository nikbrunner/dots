import { resolve } from "node:path";
import { run } from "../../.agents/hooks/lib/cli.ts";
import { documentReason } from "../../.agents/hooks/lib/voice.ts";
import { checks } from "../../.agents/hooks/voice.ts";

// Keep contiguous added lines together so multi-line prose can be checked in the file on disk.
export function patchEdits(patch: string): { path: string; fragments: string[] }[] {
  const edits: { path: string; fragments: string[] }[] = [];
  let edit: (typeof edits)[number] | undefined;
  let adding = false;
  for (const line of patch.split(/\r?\n/)) {
    const header = /^\*\*\* (?:Add|Update) File: (.+)$/.exec(line);
    if (header) {
      edit = { path: header[1], fragments: [] };
      edits.push(edit);
    } else if (line.startsWith("*** Move to: ") && edit) {
      edit.path = line.slice("*** Move to: ".length);
    } else if (line.startsWith("*** ")) {
      edit = undefined;
    } else if (edit && line.startsWith("+")) {
      if (adding) edit.fragments[edit.fragments.length - 1] += "\n" + line.slice(1);
      else edit.fragments.push(line.slice(1));
      adding = true;
      continue;
    }
    adding = false;
  }
  return edits;
}

if (import.meta.main) {
  run(async (_, input) => {
    const payload = JSON.parse(input());
    const findings = await Promise.all(
      patchEdits(payload.tool_input.command).map(async ({ path, fragments }) => {
        const finding = await documentReason(resolve(payload.cwd, path), fragments, checks);
        return finding && path.includes("/") ? `${path}: ${finding}` : finding;
      }),
    );
    const additionalContext = findings.filter(Boolean).join("\n");
    if (additionalContext) {
      console.log(
        JSON.stringify({ hookSpecificOutput: { hookEventName: "PostToolUse", additionalContext } }),
      );
    }
    return 0;
  });
}
