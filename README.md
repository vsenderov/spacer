# Spacer

A tiny macOS app that opens an empty, semi-transparent window.
Use it as a placeholder tile in a tiling window manager, or as a scratch pad for quick sketches.

Spacer is one Swift file with no dependencies, no settings window and no network access, and it starts instantly.
The only thing it remembers is your pen color.
It works on its own, on any Mac.
I mostly use it with [AeroSpace](https://github.com/nikitabobko/AeroSpace), where a spacer holds or pads a spot in the layout without opening a real app.

## Use

- **Open a spacer:** launch Spacer, for example with Spotlight (Cmd+Space, then "spac").
  Every launch opens another window, including launching it again while it is already running.
  Cmd+N does the same.
- **Draw:** drag with the mouse or a pen.
  Drawings live only in memory and disappear when the window closes.
- **Pick the pen color:** the Pen menu offers Orange (the default), Red, Blue, Green, Purple, Black and White, with Cmd+1 to Cmd+7 as shortcuts.
  A checkmark shows the current color.
  The color applies to new strokes only, so what you have already drawn keeps its color.
  Spacer remembers the pick for all windows, even after a restart.
- **Copy the drawing:** Cmd+C puts the strokes on the clipboard as a PNG, each in its own color, cropped to the drawing, with a transparent background and at Retina resolution.
  Paste it into a notes app or a chat.
- **Erase strokes:** Pen > Eraser (Cmd+8) turns the cursor into a small ring, and dragging removes every whole stroke it touches.
  Picking a color switches back to drawing.
  Eraser mode is not remembered, so Spacer always starts with your last pen color.
- **Clear the drawing:** Cmd+K.
- **Undo or redo:** Cmd+Z undoes the last stroke, erase drag or clear, and Shift+Cmd+Z redoes it.
  An erase drag or a clear comes back as one step, with every stroke in its old place.
  A new stroke, erase or clear empties the redo history.
- **Move the window:** hold Option and drag.
- **Close:** Cmd+W closes one spacer.
  Spacer quits when the last window closes.
  Cmd+Q closes them all.

Spacer windows are normal titled windows, so tiling window managers tile them instead of letting them float.

## Install

You need macOS 12 or newer and the Xcode command line tools (`xcode-select --install`).

```sh
git clone https://github.com/vsenderov/spacer.git
cd spacer
./build.sh
```

The script compiles `main.swift` with `swiftc -O`, wraps it in `Spacer.app` (bundle id `com.vsenderov.spacer`), signs it with a free ad-hoc signature and installs it to `~/Applications/Spacer.app`.
The app is not notarized, so the first launch may need a right-click and **Open**.

## Use with AeroSpace

Launching Spacer again opens another window, so a keyboard shortcut that runs `open -a Spacer` adds one more spacer to the current workspace.
In `~/.config/aerospace/aerospace.toml`, an example binding (not tested on my setup) looks like this:

```toml
[mode.main.binding]
    ctrl-shift-space = 'exec-and-forget open -a Spacer'
```

Pick any key that is free in your configuration.
Move and resize the spacers with the usual AeroSpace commands.
My own AeroSpace setup, including the Workspaces panel, is in [vsenderov/workspaces](https://github.com/vsenderov/workspaces).

## Tweak

The opacity and tint of the window are on the `backgroundColor` line in `main.swift`.
The pen colors are the `pens` list near the top of `main.swift`.

## Scope

Spacer stays minimal on purpose.
Features that add startup cost, settings, persistence or dependencies are out of scope.

## License

MIT, see [LICENSE](LICENSE).
