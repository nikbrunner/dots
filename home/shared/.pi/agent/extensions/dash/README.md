# dash

The input bar from my pi setup, shared as an example of an extension built on neo-pi. It is not a
package: copy what you want from it.

Two rows above the prompt show the session details. The editor hides pi's footer and working
indicator to avoid showing the same information twice.

| Where          | Shows                                                                                        |
| -------------- | -------------------------------------------------------------------------------------------- |
| while pi works | an animated bar, the current activity (`running read`) and elapsed time                      |
| `model`, left  | model, thinking level, provider, account and token prices                                    |
| `model`, right | folder, git branch and change counts                                                         |
| `usage`, left  | `CTX` context use, subscription limits and the last turn's cost, `OUT`, `HIT` and time       |
| `usage`, right | extension statuses such as MCP and LSP                                                       |
| bottom border  | neo-pi's mode (`INSERT · INPUT`) on the left and the draft estimate (`~15 TOK`) on the right |

`OUT` counts output tokens. `HIT` shows the share of prompt tokens that came from the cache. On
narrow terminals, the editor gives the model and context figures priority over extra details. For
long drafts, `↑` and `↓` count the rows above and below the visible text.

`ACC` shows the name `pi-accounts` reports for the provider. `ACC Default` means the session uses
Pi's built-in login. The editor reads both through `../lib/statusline-accounts.ts`.

The `usage` row shows the status from `@narumitw/pi-usage` next to `CTX`, for example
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
| `border.ts`                 | fitting segments into the status rows and borders                      |
| `git.ts`                    | the branch's change counts                                             |
| `api.ts`                    | the segment registry                                                   |
| `mode.ts`, `early-mount.ts` | the neo-pi parts above                                                 |

The colors come from pi's active theme.
