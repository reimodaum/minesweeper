# Minesweeper for macOS

Native macOS (AppKit, Swift 6) clone of classic Minesweeper.

## Requirements
- macOS 14+
- Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

## Build & run
```sh
make run     # generate project, build Release, launch app
make test    # run unit tests
```
Or `make project` and open `Minesweeper.xcodeproj` in Xcode.

## Controls
| Action | Mouse | Trackpad / keyboard alternative |
|---|---|---|
| Reveal square | Left-click | Click |
| Place / remove flag | Right-click | Two-finger click, ⌃-click |
| Chord (open neighbors of a satisfied number) | Middle-click, or left + right together | ⌥-click |
| New game | Click the smiley | F2 / ⌘N |
| Difficulty | — | ⌘1 Beginner, ⌘2 Intermediate, ⌘3 Expert, ⌘4 Custom |

The first click is always safe and opens an area. A click on an inactive window only activates it, so it cannot reveal a square by accident. Optional `?` marks can be enabled under **Game → Marks (?)**. Best times are stored per difficulty (**Game → Best Times…**).

## App icon
The icon is drawn in code. Regenerate the asset catalog images with:
```sh
swift scripts/generate-icon.swift
```
