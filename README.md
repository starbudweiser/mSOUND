# mSOUND

## About

mSOUND is a macOS audio tool that merges the fast lossless cut/convert workflow of Fission with the waveform editing of Sound Studio. Right-click any audio file in the Finder to convert it (level-1 menu, no submenu), or open it in a clean waveform editor: cut, copy, paste, markers, normalize, fades, gain, and export. Part of the **DESKTOP MAC TOOLKIT**.

- Convert between MP3, AAC (M4A), FLAC, WAV, AIFF and ALAC; multi-selection of mixed formats to one target format; progress gauge right on the file icon in the Finder.
- Non-destructive editor with unlimited undo, bar-style waveform, overview strip, silence detection.
- Automatic updates from GitHub releases (signature checked). Interface in English, Simplified Chinese, Traditional Chinese, French, Spanish, Japanese and Italian. The Language menu can follow macOS or switch the interface immediately.
- Requires macOS 14 or later, Apple Silicon. Enable the Finder extension in System Settings › Extensions › Finder.

Inspired by Fission and Sound Studio; not affiliated with Rogue Amoeba or Felt Tip.

## Editor export

Use **Export…** in the upper-right corner of the editor or press **⌘E**. The export sheet contains the format, range, filename, and output folder. MP3 and M4A (AAC) offer bitrate options. FLAC, WAV, AIFF and ALAC use the engine’s lossless settings. ALAC is stored in an `.m4a` container. An existing selection is the default export range. The sheet follows the app’s language. The optional macOS folder chooser uses the system language.

Settings includes the macOS Native Light theme alongside Automatic, Dark and Sand.

## Editor tools

The editor toolbar shows names beneath the icons. Normalize, voice isolation and compression show the affected range before applying changes. Long operations show progress and can be cancelled while the edit is being prepared.

## Build

The build needs the Homebrew `lame` and `mpg123` static libraries. Run `LOCAL_PREVIEW=1 ./build_app.sh` to create an ad-hoc signed `build/mSOUND Preview.app` with isolated preferences. The preview keeps automatic updates off. The maintainer’s standard `./build_app.sh` uses the project’s external signing helper. `./release.sh` signs, notarizes and publishes a release.

The export icon is `file-export` from [Tabler Icons Outline v3.58.0](https://github.com/tabler/tabler-icons/releases/tag/v3.58.0). Its SVG and MIT license are in `assets/tabler/`.

The preview DMG uses the artwork and Finder layout in `assets/installer/`. Generate the background with `swift assets/installer/background.swift build/installer.png`, repeat with `build/installer@2x.png 2` as the target and scale for Retina displays, then build it with `dmgbuild -s assets/installer/layout.py -D "app=$PWD/build/mSOUND Preview.app" -D "background=$PWD/build/installer.png" "mSOUND Preview" build/preview.dmg`. The layout was verified with dmgbuild 1.6.5.

## Support

If mSOUND is useful to you: https://github.com/sponsors/starbudweiser — optional, nothing is locked.

## License

MIT © 2026 Starbudweiser
