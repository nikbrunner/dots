# Running the advisor

`<run>` is a new folder in the scratchpad. It holds `brief.md`, `bundle.md`, the draft and the
answers.

## Build the bundle

Run this from the root of the repo, with relative paths:

```sh
(
  set -e
  cat <run>/brief.md
  for f in <files>; do
    [ "$(realpath "$f")" = "$(pwd -P)/$f" ] || { echo "a link or outside the repo: $f" >&2; exit 1; }
    printf '\n\n===== %s =====\n' "$f"
    cat "$f"
  done
) > <run>/bundle.md
```

It stops at a link, since a link can pull in a file from outside the repo, and at a file it cannot
read. Then drop that file and say so in the brief, or name the link's target instead.

## Estimate the price

Count four characters per token, plus 10,000 tokens for the answer. A second call sends the bundle,
the first answer and the draft, and gets another 10,000 tokens for its answer. OpenRouter lists the
price per token:

```sh
curl -s https://openrouter.ai/api/v1/models | jq '.data[] | select(.id == "<model>") | .pricing'
```

## Through Pi

Run it in `<run>`. Take the full model ID, since the list search is fuzzy, and no `:batch` variant.

```sh
pi -p --provider <provider> --model <model> --thinking high \
  --no-tools --no-extensions --no-mcp --no-skills --no-prompt-templates --no-context-files \
  --no-approve --session-dir ./session --session-id <id> \
  @bundle.md 'Follow the brief at the top of the file.' > answer-1.md
```

- Second call: the same command and ID with `@draft.md` and `> answer-2.md`.
- Named account, so every `account` other than `default`: add `PI_ACCOUNT=<name>` in front and
  `-e <path of pi-accounts from pi list>`. Without both, the run uses Pi's normal login.
- "This operation was aborted" usually means that the account name or its login is wrong. The
  session file shows whether any tokens were used.
- Start billed runs one after the other. OpenRouter refuses runs that together could exceed the
  credit.

The cost of all calls in the session, or `unknown` when one of them has none:

```sh
jq -s '[.[].message? | select(.role == "assistant") | .usage.cost.total]
  | if length == 0 or any(. == null) then "unknown" else add end' session/*.jsonl
```

## Through Claude Code

Set `CLAUDE_CONFIG_DIR` to the login's `config_dir`, and unset it for `~/.claude`.

```sh
claude -p --model <model> --effort high --safe-mode --tools "" \
  --session-id <uuid> --output-format json < bundle.md > answer-1.json
```

The answer is in `.result`, the cost in `.total_cost_usd`. After a second call it covers both calls.
On a subscription that cost is a list price, and nothing is billed. The second call takes
`--resume <uuid>` in place of `--session-id`, with `< draft.md > answer-2.json`.
