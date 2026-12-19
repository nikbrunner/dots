# Skills panel

Shows the skills used in the current Pi session as an Atelier sidebar panel, in call order. Enable
it under **Settings → Sidebar** in Atelier (`skills:called`).

A skill counts as used when one of these happens:

- the model reads its `SKILL.md`, shown by the skill's directory name;
- a user prompt carries an expanded `<skill name="…">` block, for example from `/skill:name`;
- the exact body of a known skill's `SKILL.md` appears in the request's system prompt, which catches
  extensions that inject a skill at session start or on each prompt. Each skill counts once here per
  session.

The body match needs the full skill body in the prompt, so an extension that injects a rewritten or
partial summary does not show up through that path.

The panel title carries the total count. The list shows the latest 24 calls, numbered in session
order, with the newest row accented. The order survives resume because it is rebuilt from the
session branch on start.
