# Staged clip

A staged clip is stop-motion. The real program runs on demo data, a script captures its screen after
every step, and a web page draws the scene around those captures: a window, neighbouring panes, key
caps with a label. Headless Chrome photographs one still per state, and the stills become the clip.

It suits a program whose screen shows private data, a clip that must name the keys being pressed, or
a scene that is hard to film cleanly. Motion between states (scrolling, easing) needs one of the
three lanes.

## Real and drawn

The subject of the clip is always a real capture. Only the scenery around it is drawn.

- A behavior shown in the scenery, such as what a shortcut does in the pane next door, is a claim.
  Try it in the real app first, with real key presses. When only the person can press them, ask, and
  draw it after they confirm.
- Hand the clip over with a list of what is real and what is drawn, before it is published anywhere.

## Capture the states

1. Give the program demo data: a demo project, or a fake of the service it talks to, put in at the
   one module that reaches the service. Prove that the fake is loaded before the first capture.
2. Run it in an isolated instance, apart from the person's own session, at the size it has in the
   scene.
3. Send one key, wait for the screen to settle, capture, repeat. Typing gets one capture per letter.
   In Rex, `rex block capture -b <block> --format=html` prints the screen as HTML.

Rex's HTML names the theme colors as `var(--vt-palette-0)` to `var(--vt-palette-15)`. One set of
captures therefore gives both schemes, with the Black Atom Default colors from
[`themes/`](../themes/) set on `:root`. A program that picks other colors per scheme is captured
once per scheme.

## Draw the scene

One function takes a state (which capture, which pane has the focus, which keys, the label) and
returns the whole page. A timeline lists the states with their duration:

- A key press shows its key caps about 160 ms before the program answers. The answer then holds
  about a second, and a typed letter 80 ms.
- The label says who gets the key and what it does: "Things new to-do".
- Nerd Font icons need an `@font-face` on an installed Nerd Font, limited by `unicode-range`. Wrap
  each icon in an inline block `1ch` wide, so the columns stay aligned.

Photograph every distinct state once. Each Chrome gets its own profile directory, so several can run
at the same time:

```sh
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new \
  --allow-file-access-from-files --virtual-time-budget=1500 --hide-scrollbars \
  --force-device-scale-factor=2 --user-data-dir=<scratch>/chrome-<n> --window-size=<w>,<h> \
  --screenshot=<scratch>/<state>.png file://<scratch>/<state>.html
```

Check that every state has its PNG before encoding, since a Chrome can end without writing one.

## Encode

Each still carries its own duration, repeated states included:

```sh
img2webp -loop 0 -lossless -d <ms> <still>.png -d <ms> <still>.png ... -o <out>.webp
```

For an mp4, list the same stills for ffmpeg. The last still stands twice, since ffmpeg ignores the
duration of the final entry:

```sh
printf "file '%s'\nduration %s\n" <still>.png <seconds> ... > list.txt
printf "file '%s'\n" <last-still>.png >> list.txt
ffmpeg -loglevel error -f concat -safe 0 -i list.txt -vf "fps=25,format=yuv420p" \
  -c:v libx264 -crf 16 -tune animation -movflags +faststart <out>.mp4
```
