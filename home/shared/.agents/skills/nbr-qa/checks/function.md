# Function checks: does it hold up?

First draw the state map: the states of the app or feature, and the actions that lead from one to
the next. The map is what you cover.

## Quick

- [ ] **Every control and key** in scope does what it says, in every state where it is offered. None
      is dead.
- [ ] **The main task to its very end**, until the app says that it is done. Play it by keyboard
      alone where the app offers keys, otherwise by mouse. Playing it only halfway misses the bugs
      at the end. Where the app keeps data, the result is still there after a reload.
- [ ] **Refusals speak.** An offered action that isn't possible right now says why. Looking disabled
      is enough only where the reason is plain on the same screen. Press it in each state where it
      can't work.
- [ ] **Repetition.** Double-click every action that creates, sends or deletes: it happens once.
      Press a movement key five times fast: it moves five steps. Hold a key, and press one during a
      save: the app ends in the right state. Do the main action five times at a calm pace: each one
      shows its feedback.
- [ ] **Modifiers.** Press Cmd or Ctrl with the letter of each single-key shortcut, Cmd+C first. The
      shortcut doesn't run.
- [ ] **The selection stays in sight.** Move by key through a list longer than the window. Close a
      dialog, delete an item: focus goes to the opener or the next item, never to the page body.
- [ ] **Amounts.** None, one, many.
- [ ] **Console and network.** New errors, failed requests and warnings.

## Thorough

- [ ] **The main task again**, by mouse, and with a filter on.
- [ ] **Transitions.** Every allowed way through the state map. Then the forbidden ones, which are
      refused cleanly.
- [ ] **Position.** The first, a middle and the last item, for moving, editing, approving and
      deleting. Deleting the last one left.
- [ ] **Undo and redo.** After a reload, from another screen, with a field open elsewhere, and after
      a newer action of your own, such as delete, approve, undo.
- [ ] **Press timing.** Vary the gap between two presses over the whole length of a transition. Some
      bugs show only when the second press falls at its very end. Once a bug like this is reproduced
      and its cause is found, write it down and move on.
- [ ] **Interruption.** At every step that saves: reload, go back and forward, close and reopen, let
      the request fail, go offline, let it take ten seconds. Move on before the save has answered,
      and look at what the answer does to the next screen.
- [ ] **Late answers.** Change the search or the selection before its answer arrives, and delay the
      older answer by script. The screen shows the newer one.
- [ ] **Half-done work.** With text half typed, a panel open or a draft hidden: resize across each
      breakpoint, switch the mode, leave and return.
- [ ] **Every way in.** Open the same panel by click, by key and by link. The same keys work
      afterwards.
- [ ] **Two tabs** in the same browser context. Change the same thing in both. End the work in one
      while the other holds typed text. Neither loses work without saying so.
- [ ] **Old data.** Use the version from before the change, then open the new one on the same data.
      It starts, and nothing is missing.
- [ ] **Keys in the wrong place.** Shortcuts while typing, in a dialog, in another region, with a
      menu open. Shortcuts on `/` or `?` also work on keyboards where the key needs Shift: read the
      key handler, or mark it as not tested.
- [ ] **Input.** Empty, only spaces, spaces around it, very long, umlauts, emoji, right-to-left
      text, HTML, pasted text with line breaks. Values just below, on and above each limit.
- [ ] **Links.** Open a deep link directly, change it by hand, open one to something deleted.
- [ ] **Combinations.** Filter, sort, search and select together. Then change the data underneath.
- [ ] **Long use.** The main action fifty times. It doesn't get slower, and nothing piles up.
- [ ] **Other engines.** When several browsers were chosen, repeat the main task and the transitions
      in each.
