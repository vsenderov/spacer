# Spacer

A tiny macOS app that opens an empty, semi-transparent window. It's meant for tiling window managers such as [AeroSpace](https://github.com/nikitabobko/AeroSpace): drop a Spacer into the layout to pad or hold a spot without opening a real app. You can also scribble on it with a mouse or pen.

It's one Swift file with no dependencies, no settings, no saved state and no network access, and it starts instantly.

## Use

- **Open a spacer:** launch Spacer (for example ⌘Space, "spac"). Every launch opens another window, including launching it again while it's already running. ⌘N does the same.
- **Draw:** drag with the mouse or a pen. Drawings live only in memory and disappear when the window closes.
- **Copy the drawing:** ⌘C puts the strokes on the clipboard as a PNG, cropped to the drawing with a transparent background, ready to paste into a notes app.
- **Clear the drawing:** ⌘K.
- **Undo / redo a stroke:** ⌘Z removes the last stroke, ⇧⌘Z puts it back.
- **Move the window:** hold ⌥ (Option) and drag. In a tiling manager you'll usually move it with the manager's own keys anyway.
- **Close:** ⌘W closes one spacer, and Spacer quits when the last one closes. ⌘Q closes them all.

Spacer windows are normal titled windows, so tiling managers tile them instead of floating them.

## Build

You need the Xcode command line tools (`xcode-select --install`).

```sh
./build.sh
```

This compiles `main.swift` with `swiftc -O`, wraps it in `Spacer.app`, gives it a free ad-hoc signature and copies it to `~/Applications`. Because it isn't notarized, the first launch needs a right-click and **Open**.

## Tweak

Opacity and tint are on the `backgroundColor` line in `main.swift`, and the ink colour is `ink` in `DrawView`.

## Scope

Spacer stays minimal on purpose. Features that add startup cost, settings, persistence or dependencies are out of scope.
