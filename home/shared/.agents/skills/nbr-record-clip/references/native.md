# Native lane

`ffmpeg` captures the screen through AVFoundation at 60 fps and crops it to the app window. The
capture runs in real time, so a busy machine can stutter it: close heavy apps first. The terminal
running the agent needs the Screen Recording permission in System Settings.

## Find the screen and the window

```sh
ffmpeg -hide_banner -f avfoundation -list_devices true -i "" 2>&1 | grep "Capture screen"
osascript -e 'tell application "System Events" to get {position, size} of front window of process "<App>"'
```

The window position and size come back in points; the capture is in pixels. On a Retina screen,
double all four values for the crop and keep `scale=iw/2:-1` below to bring the clip back to point
size. On a non-Retina screen, use the values as they are and drop the scale.

## Capture

Put the window in its start state. Start the capture in the background from a fresh scratchpad
directory, then ask the person to drive the app, or drive it with a script. It stops after `-t`
seconds:

```sh
cd <scratchpad-dir>
mkdir frames
ffmpeg -loglevel error -f avfoundation -framerate 60 -pixel_format bgr0 -capture_cursor 1 -i "<screen>:none" -t <seconds> \
  -vf "crop=<w>:<h>:<x>:<y>,scale=iw/2:-1" frames/f%05d.png
```

Delete lead-in frames from `frames/`, then encode as in [`SKILL.md`](../SKILL.md#encode) with
`<fps>` 60. Check frames through each transition. A stuttered capture jumps between neighbouring
frames; record it again.

## Capture with Cap

`cap` takes a window's ID and needs no crop or Retina math. It films the screen area of that window,
so whatever covers the window lands in the clip, the person's other work included. Keep the window
in front for the whole capture, and look at the frames before anything else happens to them. Delete
a recording that caught another window. `cap doctor` confirms the permission.

```sh
cd <scratchpad-dir>
cap record windows                       # id, owner, and bounds per window
cap record start --window <id> --fps 60 --duration <seconds> --path clip.cap
cap export clip.cap clip.mp4 --fps 60
mkdir frames && ffmpeg -loglevel error -i clip.mp4 frames/f%05d.png
```

Encode the frames as above. The export is already lossy, so the WebP encode may as well be too
(quality `80`).

## Capture states as stills

When each step is a keypress with no motion in between, take one still per state. `screencapture -l`
reads a single window and nothing around or above it, so this is the safest capture:

```sh
screencapture -x -o -l <window-id> frames/f00001.png
sips --matchTo '/System/Library/ColorSync/Profiles/sRGB Profile.icc' frames/f00001.png
```

`sips` converts from the display's color profile, which the WebP encode drops. Give each still its
own duration with `img2webp -loop 0 -d <ms> -lossless <still> ... -o <out>.webp`.

A terminal app that draws pixels through the Kitty graphics protocol needs this lane, since VHS
shows none. Run it in a kitty panel, which stays on top and leaves the keyboard focus where it is:

```sh
kitten panel --edge=none --layer=overlay --focus-policy=not-allowed --columns=1300px --lines=725px \
  --config NONE --listen-on unix:/tmp/<name>.sock -o allow_remote_control=yes <command> &
kitty @ --to unix:/tmp/<name>.sock ls          # platform_window_id is the window ID
kitty @ --to unix:/tmp/<name>.sock send-text '<keys>'
```

kitty draws only while its window is visible. Two identical stills in a row mean it was covered, so
record again.

## Switch the scheme

An app that follows the system appearance switches with it. Note the current setting, set the scheme
for each recording, and set the noted value back at the end:

```sh
osascript -e 'tell application "System Events" to tell appearance preferences to get dark mode'
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true'
```

An app with its own theme setting switches there.
