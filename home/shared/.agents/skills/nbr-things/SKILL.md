---
name: nbr-things
description:
  Use when the user asks to create, find, schedule, update, complete, delete, or review Things 3
  tasks, projects, areas, tags, checklists, or recurring items on macOS.
compatibility: Requires Things 3.26+ on macOS and the Things MCP server.
---

# Things

Use the `things` MCP server for everything in Things 3. Use Apple Reminders only when the user
explicitly asks for Reminders.

Use the MCP server only. Never use the `things` CLI, another unofficial tool, or the Things database
directly: Things' own instructions say they can corrupt the database, and the MCP server is the
supported path.

## Capture conventions

- Turn a vague request into a concrete next-action title. Preserve the user's wording when they
  clearly want a verbatim capture.
- Split unrelated actions into separate todos.
- Use Inbox or Anytime by default. Schedule Today only when the user says or clearly implies it.
- Run `date` for calendar arithmetic. Do not guess dates such as "next Tuesday".

## Safe operating workflow

### Existing items

For an update, completion, move, or delete whose target is not already a trusted ID:

1. **Read** with `FindItems`, `GetListContents`, or `GetWindowContents`. `FindItems` with no filters
   returns the open to-dos and projects, plus all areas, tags, and headings.
2. **Identify** the intended item and capture its ID. If multiple items match, show the candidates
   and ask the user; never guess by title or recency.
3. **Preview** the exact write with `dryRun` in `CreateOrUpdateItems`. For `DeleteItems`, preview
   with `dryRun` when the item or its project, area, or tag has side effects.
4. **Write** with the ID.
5. **Verify** by reading the item back.
6. **Report** what was requested, what was verified, and any remaining uncertainty.

### New items

Create the requested to-do or project with `CreateOrUpdateItems`, then read it back. If more than
one candidate matches, ask the user to identify it.

Reads do not authorize writes. Prefer IDs even when a filter accepts a title.

## Tool notes

- `CreateOrUpdateItems` applies a call atomically, or not at all. `effects` lists other items the
  call changed (such as a project reopened with its to-do) and `moreEffects` counts the rest it
  leaves out. Tell the user about changes they didn't ask for.
- Updates only change the attributes given. `tags` and `checklist-items` replace the existing ones;
  `add-tags` and the prepend/append attributes add to them.
- Deleting a project, area, or tag can also delete or untag many other items. Call `DeleteItems`
  with `dryRun`, tell the user what `effects` shows and how many `moreEffects` counts, and delete
  only after they confirm.
- Existing items can't start or stop repeating. To make one repeat, create a new item with `repeat`
  and delete the old one. To stop one, create its next copy with `CreateNextCopiesOfRepeatingItems`,
  then delete the repeating item.
- Changing the `when`, `deadline`, or `repeat` of a repeating item changes its future copies. Use
  `CreateNextCopiesOfRepeatingItems` to adjust only the next copy.
- Use `GetSettings` and `SetSettings` for Things settings, and `GetThingsCloudStatus` for sync
  state. Window tools (`ShowList`, `RevealItems`, `OpenWindow`, `SetWindowFrame`, and others) open
  and arrange Things on screen.
