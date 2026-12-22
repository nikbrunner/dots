# UI checks: does it look and move right?

The project's design guide and tokens decide what is right. Without one, the app's own most common
value decides, and a one-off is the finding.

**Measure** needs a number. **Judge** needs a reason that names the cost for the user.

## Quick

- [ ] **Stability** (measure). Record the boxes of the main regions (header, sidebar, stage,
      toolbar, footer) before, during and after every action in scope. Include hover, focus, modes,
      hints that appear, and save states. Movement of 1 px or more that the action didn't ask for is
      a finding. Scrolling is not movement. Compare the boxes yourself: the browser's layout shift
      score (CLS) ignores shifts under 3 px, and those within 500 ms of a click or key press.
- [ ] **Motion** (measure, then judge). Log every frame of each transition in scope. Look for a
      value that jumps back, an element that vanishes for a few frames, content that swaps where it
      should move, and parts left behind.
- [ ] **Interrupted motion** (measure). Press the next key in the middle, hold the key. It ends in
      the right state.
- [ ] **Duration** (measure). Most transitions take 100 to 400 ms. From 500 ms on, they feel like
      waiting.
- [ ] **Clipping and overlap** (measure). List the elements whose scroll size is larger than their
      client size while the overflow is hidden, and sibling boxes that intersect. Skip visually
      hidden elements, such as text for screen readers. Look at each hit before you report it. A
      shortened text is fine when the full text is one step away.
- [ ] **Contrast** (measure). Text 4.5:1, placeholders included. Text from 24 px, or bold from 18.5
      px, 3:1. Icons, focus rings, and borders that are the only sign of a control, 3:1. Disabled
      controls and logos are exempt.
- [ ] **Leftovers** (judge). Zoom into screenshots from the middle and the end of a transition. Look
      for stray lines, seams and parts of the last screen.

## Thorough

Layout:

- [ ] **Alignment** (measure). Edges in a group line up, gaps between siblings are equal, spacing
      and radii come from the scale.
- [ ] **Window sizes** (measure). Each breakpoint, just below and just above it, 320 px, and a very
      wide window. Short windows. Resizing in both directions, and by script in the middle of a
      transition. Browser zoom at 200%, emulated as half the width and half the height.
- [ ] **Sideways scrolling** (measure). The page has none at 320 px, except for content that needs
      two dimensions.
- [ ] **Amount of content** (measure). The layout holds with no content, one item, very many items,
      and short and very long titles.
- [ ] **Grouping** (measure). The gaps inside a group are smaller than the gaps between groups.
      Things that belong together look alike or share an area.
- [ ] **Order of attention** (judge). Name what the eye meets first, second and third. It matches
      what matters most on this screen.

States:

- [ ] **Every state** (judge, with a screenshot of each). Default, hover, focus, pressed, selected,
      disabled, loading, empty, error. Selected and focused look different from each other.
- [ ] **Loading signs** (measure). They come after 150 ms at the earliest and 1 s at the latest, and
      stay at least 300 ms, so they never flash. Placeholders match the size of what replaces them.

Colour and type, in every colour scheme:

- [ ] **Contrast everywhere** (measure). The limits above hold for every state in every scheme.
- [ ] **Schemes** (judge). Nothing from the other scheme stays behind, including scrollbars and
      native controls.
- [ ] **Meaning** (judge). Colour never carries meaning alone.
- [ ] **Type** (measure). Sizes come from the scale. Numbers that change keep their width.

Keyboard and access:

- [ ] **Keyboard.** Every function works by keyboard, without a trap. The order follows the reading
      order.
- [ ] **Focus.** It is always visible, and never hidden behind a bar.
- [ ] **Click targets** (measure). They are 24 by 24 px, or so far apart that a 24 px circle on each
      touches no other target or circle. Links in a sentence, unstyled browser controls and visually
      hidden elements are exempt. The clickable area matches the visible one.
- [ ] **Single-letter shortcuts.** They stay quiet in text fields, and can be turned off, changed,
      or work only where the focus is.
- [ ] **Hover content.** It closes with Esc, and stays while the pointer is on it.
- [ ] **Reduced motion.** It is respected. Nothing flashes more than three times a second.
- [ ] **Names.** Controls have names, and status messages reach a screen reader. An automated audit
      finds only part of this, so look at the accessibility tree too.
