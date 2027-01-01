# input-enhanced

The input bar from my pi setup, shared as an example of an extension built on neo-pi. It is not a
package: copy what you want from it.

It replaces pi's input editor with a rounded frame that carries the session's state on its borders,
and hides pi's footer and working indicator, which would show the same things twice.

| Where                                  | Shows                                                                                   |
| -------------------------------------- | --------------------------------------------------------------------------------------- |
| above the frame, while the agent works | an animated bar, the current activity (`running read`), and the time                    |
| top border, left                       | `MDL` model, `PRV` provider, `ACC` account, `THK` thinking, `DIR` folder, `GIT` changes |
| top border, right                      | `CTX` context use, `pi-usage` quotas and a `DRFT` token estimate (`TOK`)                |
| bottom border, left                    | neo-pi's mode (`INSERT · INPUT`), then the remaining extension statuses                 |
| bottom border, right                   | the last turn: cost, `OUT` output tokens, `HIT` cache percentage and time               |

`PRV` shows the current model’s provider. `ACC` shows the name `pi-accounts` reports for it, and
`ACC Default` means the session uses Pi’s built-in login. The frame reads both through
`../lib/statusline-accounts.ts`.

The frame shows the `usage` status from `@narumitw/pi-usage` next to `CTX`, for example
`CODEX 5H 44% ↻ 2H30M · WK 19% ↻ 5D17H`. These settings in `~/.pi/agent/pi-usage.json` show the
percentage used and the time until each reset for Codex and Claude:

```json
{
  "codexStatusPercentage": "used",
  "claudeStatusPercentage": "used",
  "statuslineDisplay": { "countdown": "{window} {value} ↻ {reset}" }
}
```

Keep the file local. It can contain billing targets for individual accounts, and saving settings in
`/usage` replaces a symlink with a regular file.

## What it uses from neo-pi

- `mode.ts` draws neo-pi's mode labels on the bottom border in uppercase. It subscribes with
  `neo.keys.subscribe` and calls `neo.keys.claimIndicator` while the frame is mounted, so neo-pi
  does not also show the mode on its own line.
- `early-mount.ts` patches pi's `interactiveInit` through `neo.patch`, so pi's stock editor does not
  flash for a frame before the custom one mounts.
- `editor.ts` repaints through `neo.ui.requestRepaint`.

## Other extensions

`api.ts` lets other extensions add segments to the four corners of the frame with `registerSegment`.
The registry lives on `globalThis`, so the order in which pi loads the extensions does not matter.

## Files

| File                        | Holds                                                                  |
| --------------------------- | ---------------------------------------------------------------------- |
| `index.ts`                  | the entry: installs the editor and the empty footer on `session_start` |
| `editor.ts`                 | the frame and its segments                                             |
| `metrics.ts`                | context use and turn totals, read from the session's entries           |
| `animation.ts`, `colors.ts` | the activity bar, the pulses and the theme colors                      |
| `border.ts`                 | fitting segments into a border                                         |
| `git.ts`                    | the branch's change counts                                             |
| `api.ts`                    | the segment registry                                                   |
| `mode.ts`, `early-mount.ts` | the neo-pi parts above                                                 |

The colors come from pi's active theme.
