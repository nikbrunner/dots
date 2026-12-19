# Goal / Now

Publishes the session's goal and current state as a sidebar panel in Pi Atelier, through the
`pi-atelier:sidebar-panels` event channel. The panel title is the session name, with two unlabelled
rows below it: the goal in accent and the current state in green. Long values wrap onto a second
line. Enable it under **Settings → Sidebar** in Atelier (`goal:now`).

Without Atelier the panel is not shown; nothing else is replaced.

## Configuration

Edit `config.json`:

- `summary.enabled` turns the generated `Now` line on or off.
- `summary.model` selects a Pi model using `provider/model` syntax.
- `summary.minIntervalMs` throttles summary calls after settled turns. User prompts always trigger
  an immediate update.
- `summary.maxTokens` limits the summary response.

The `Goal` wording is written once per prompt from the latest request and recent conversation. The
`Now` wording refreshes after turns and settles. Both ask for a few words; longer values wrap onto a
second row.
