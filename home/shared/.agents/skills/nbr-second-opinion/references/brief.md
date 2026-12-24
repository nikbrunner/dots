# The brief

The brief opens the bundle. The advisor knows nothing beyond it, so it has to stand alone. Write it
in English, in plain words, and keep private details out.

## What every brief holds

1. **Role.** "You are an independent reviewer. Challenge this. Back every objection with evidence
   from the material, and offer a better way when you have one. Say plainly where it is right, and
   do not invent problems."
2. **The question**, in one sentence.
3. **What Nik asked for**, in his words, with private details left out.
4. **The program**: what it does, and which file holds what.
5. **Facts the code does not show**: how the runtime behaves, measurements, limits, who else writes
   the same data. Say which facts are measured and which are assumed.
6. **What was tried or ruled out**, and why.
7. **What you are unsure about.** Your own blind spots reach the advisor through the brief, and this
   part counters them.
8. **The answer you want**: its parts, a word limit, "name files and functions", and "mark what you
   verified in the material and what you assume". Ask for a strategy or findings, never a patch.

Leave out praise for your own idea and any hint at the answer you hope for.

## The three shapes

**A check** asks whether a conclusion, a diagnosis or a small choice holds. State it with its
evidence. Ask for the strongest case against it, what would prove it wrong, and a verdict. 300 words
are enough.

**A design decision** asks how to build something. With two calls, the first brief gives the problem
and asks for the advisor's own strategy, its reasons, the order of the work, the risks and what not
to do. It never mentions that a draft exists. For that, reword Nik's request and leave out anything
tried or ruled out that gives the draft away. The second call sends the draft with this task:

```markdown
Below is another strategy for the same problem. Attack it. Say where it is right, where it is wrong
and what it misses, with evidence. Then compare it with yours: which would you build now, and what
would you take from the other? Say so if it changed your mind.
```

With one call, the draft stands in the brief under its own heading. Ask where it is right, where it
is wrong, what it misses, and for a better way if there is one.

**A review** asks what is wrong with a change. Put the diff and the full changed files in the
bundle, and state what the change is meant to do. Ask for findings with file and line, the input or
state that triggers each one, and its severity. Hold back your own findings, so the advisor's are
independent.

## An example

The first brief for a design decision, with two calls:

```markdown
# Advice wanted: saving notes while offline

You are an independent reviewer. Read the material below, then give your own strategy. Challenge the
way the problem is framed, too. Back every claim with evidence from the material. Do not write a
patch.

## The question

How should the app save edits made without a connection, so that none is lost or overwritten?

## The request

"I edit on the train and the changes are gone when I'm back online."

## The program

A notes app in TypeScript. src/store.ts holds the notes, src/api.ts talks to the server, and
src/editor.tsx calls store.save on every pause in typing. Tests are in tests/store.test.ts.

## Facts the code does not show

- Measured: a save takes 180 ms online. Offline it fails after a timeout of 10 seconds.
- The same note is often open on a phone and a laptop.
- The server keeps a version number per note and rejects no write.
- Assumed: a note stays below 100 KB.

## Tried or ruled out

- Retrying the failed save three times. The edits were still lost when the app closed.

## Unsure

- Whether the server has to change, or whether the client can solve this alone.

## Your answer

Your strategy and its reasons, the order of the work, the risks, the tests that matter most, and
what not to do. Name files and functions. Mark what you verified in the material and what you
assume. At most 700 words.
```
