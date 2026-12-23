# Goal / Now

Shows the session name, the session's goal (`Focus:`) and its current state (`Now:`) in a
non-capturing top-center bar above the chat. The bar hides when the terminal is narrower than
`topbarMinWidth` columns (100 by default).

## Configuration

Edit `config.json`:

- `topbarMinWidth` hides the bar on narrower terminals.
- `summary.enabled` turns the generated `Now` line on or off.
- `summary.model` selects a Pi model using `provider/model` syntax.
- `summary.minIntervalMs` throttles summary calls after settled turns. User prompts always trigger
  an immediate update.
- `summary.maxTokens` limits the summary response.

The `Focus` wording is written once per prompt from the latest request and recent conversation. The
`Now` wording refreshes after turns and settles. Both ask for a few words; longer values wrap onto a
second row indented under the value column.
