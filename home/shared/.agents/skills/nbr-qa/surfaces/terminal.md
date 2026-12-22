# Testing in a terminal

Drive the app in a tmux server of your own, so nothing reaches the user's terminal:

```sh
qa() { tmux -L qa -f /dev/null "$@"; }
qa new-session -d -s app -x 120 -y 30 -c "<copy>" "zsh -f"
qa set -g window-size manual
qa set -g escape-time 0
qa send-keys -t app "<start command>" Enter
```

| To                        | Run                                                                                             |
| ------------------------- | ----------------------------------------------------------------------------------------------- |
| See the screen            | `qa capture-pane -p -t app`, with `-e` for colours                                              |
| Press a key, five times   | `qa send-keys -t app -N 5 j`                                                                    |
| Type text literally       | `qa send-keys -t app -l "text"`                                                                 |
| Resize                    | `qa resize-window -t app -x 60 -y 24`                                                           |
| Record what it draws      | `qa pipe-pane -O -t app "cat > <evidence>/app.raw"`                                             |
| Check what it left behind | `qa display -p -t app '#{alternate_on} #{cursor_flag} #{mouse_any_flag} #{keypad_cursor_flag}'` |
| End                       | `qa kill-server`                                                                                |

Start the app from a shell, as above, so you can see what it leaves behind after it quits. Capture
the screen after it has settled, and again in the middle of a redraw.

An app that shows images or needs a certain terminal can refuse to start in tmux. Report that as
"not tested" with its message, and ask for a pane in the user's terminal.

The UX and function checks apply as they are. From the UI checks, stability, motion, states and
colour apply, measured in rows and columns. These come on top.

## Quick

- [ ] **Size.** 80 by 24. Nothing overlaps, and the main view stays usable.
- [ ] **Leaving.** Note the four flags from the table before the start. After quitting they are the
      same, and the old screen is back. Then run `echo one; echo two`: you see what you type, and
      both words start at the left edge. Run `sleep 9` and press Ctrl+C: it stops. The flags alone
      miss a terminal left in raw mode.
- [ ] **Ctrl+C** quits or cancels. An app that uses it for something else says how to quit.
- [ ] **Esc** undoes one step: cancel, close, clear, go back. It never quits an app you stay in. A
      picker for a single choice may quit on it.
- [ ] **Letters in text fields** are letters, including `q`, `j` and `/`.
- [ ] **Keys shown.** The footer names the keys that work right now. `?` or a visible equivalent
      names all of them.

## Thorough

- [ ] **More sizes.** 120 by 30 and 60 columns.
- [ ] **Resizing** live in both directions, with a dialog open, and below the smallest size. There
      the app says what it needs and still quits.
- [ ] **Leaving the hard way** by a crash, by `kill` (not `kill -9`), and by Ctrl+Z with `fg`
      afterwards.
- [ ] **Stolen keys.** Read the key list, since tmux passes every key you send straight to the app.
      Every action has a way without Ctrl+B (tmux), Ctrl+A (screen), Ctrl+P (Zellij) and Alt. Tab
      and Ctrl+I, or Enter and Ctrl+M, are the same key to most terminals.
- [ ] **Colour.** A light theme (`qa set -g window-style 'bg=#ffffff,fg=#000000'` before the start)
      and a dark one, 16 colours (`env -u COLORTERM TERM=xterm-16color <command>`), and
      `NO_COLOR=1`. This tmux doesn't answer an app that asks for the background colour, so a theme
      that follows it is not tested. Focus and state stay visible without colour.
- [ ] **Width.** Emoji, umlauts and Chinese characters leave the columns aligned. Long paths keep
      the file name.
- [ ] **Live data.** The selection stays on its item when the list updates. A log stops following
      while the user reads.
- [ ] **Redraws.** One key press redraws what changed. Compare the bytes in the recording. A full
      clear on every key, outside a synchronized update (`ESC[?2026h`), is flicker.
- [ ] **No terminal.** With piped output, the app prints plain text or a clear error.
