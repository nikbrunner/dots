---
name: open-in-gui
description: Open the project or dev server you're working on in Gui, the desktop app for building web apps with agents. Use when the user says "open it in Gui", "open this in gui for me", "show me in Gui", "pull it up in Gui", or asks to see the app/project/worktree/URL you just worked on in Gui.
metadata:
  gui-skill: "4"
---
<!-- Installed by Gui. Remove it with "gui skill remove" or Gui > Remove Agent Skill. -->

Gui shows web apps in a live preview with Design mode, screenshots, and inspection tools. How you open an app depends on whether it lives on Gui's machine or on another machine:

## Local project folder (same machine as Gui)

Gui opens a folder as a project, starts its dev server itself, and shows the preview. Its `gui` command does the opening.

1. **Pick the folder.** Use the project or worktree you've been working in, not a guess:
   - Use the repo root of your current checkout (`git rev-parse --show-toplevel`). If you're in a worktree, use the worktree's own folder, not the main checkout. Gui opens worktrees as their own project.
   - Use a monorepo's repo root too; Gui picks the app inside it.
   - If you built something in a different folder this session (a new app, a scratch project), use that folder.
   - If it's still unclear which folder they mean, ask.
2. **Open it:**
   ```sh
   gui "/absolute/path/to/folder"
   ```
   If `gui` isn't on PATH, fall back to the copy Gui installs. On macOS:
   ```sh
   open -b dev.gui.app "/absolute/path/to/folder"
   ```
   On Linux:
   ```sh
   ~/.local/bin/gui "/absolute/path/to/folder"
   ```
   If that fails too, Gui isn't installed. Tell the user, and stop.
3. **Don't start the dev server yourself.** Gui starts it. If you already have one running for this folder, tell the user: Gui will start its own, and a server pinned to one port may say the port is in use. Offer to stop yours.
4. **Report back in one line:** which folder you opened and which branch it's on (`git branch --show-current`). If the folder is already open in Gui, its tab is brought forward. The command returns right away and can't confirm the app finished loading, so don't claim it did.

## Remote dev server or URL (another machine, e.g. over Tailscale)

Do **not** copy the repo to Gui's machine or edit `start-commands.json` to point at another host. Use Gui's MCP server instead:

1. Call `gui_open_url` with your dev server's Tailscale URL (e.g. `http://my-laptop:4000` or `http://100.x.x.x:4000`, plus optional `feedbackUrl` to receive Design-mode picks via HTTP POST).
2. If Gui's MCP tools aren't loaded in your session yet, run `gui mcp` on Gui's machine to print its MCP endpoint and `claude mcp add` command (enable **Settings → Agents → Let other agents use Gui** and **Allow over Tailscale** in Gui if off).
3. Use `preview_screenshot` to confirm what the user sees, `gui_selection` / `gui_wait_for_feedback` to read Design-mode picks, `gui_resolve_picks` once addressed, and `gui_close_tab` when done.

## Notes

- The `gui` CLI opens local folders only (not single files). For URLs or remote dev servers, use Gui's MCP server (`gui mcp` → `gui_open_url`).
