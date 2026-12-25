# mSOUND: user guide

Version 1.4.3. mSOUND converts audio files from the Finder and edits them in a waveform editor. You need macOS 14 or later on an Apple Silicon Mac. The interface comes in French, English, Spanish and Italian.

## Getting started

1. Put mSOUND in your applications folder and open it.
2. Enable the extension in System Settings › Extensions › Finder.
3. In the home window, drop a file, open one or start a recording. The last three files you opened are listed there.

![Home](img/home-en.png)

## Convert from the Finder

Right-click one or more audio files (WAV, AIFF, FLAC, MP3, M4A, AAC, CAF). The menu offers, with no submenu, conversion to MP3, M4A (AAC), FLAC, WAV, AIFF or ALAC, and "Edit with mSOUND".

- The new file is written next to the original. Nothing is overwritten: if the name is taken, a number is added.
- For one file, a gauge shows on its icon. The window only appears if something fails.
- For several files, a small window at the top right follows the batch without taking focus. You can cancel or show the results in the Finder.
- A file already in the requested format is left alone (M4A and ALAC are re-encoded).
- Tags and cover art are not copied. Keep the original.

![Batch conversion](img/progress-en.png)

## The editor

![Editor](img/editor-en.png)

The original file is never modified. Drag across the waveform to select (⇧ click to extend, double-click for everything), then cut, copy, paste, delete or keep the selection. ⌘Z undoes any of it.

- Several files opened together become tabs, and the clipboard works across them.
- ⌘I imports samples at the playhead if you have placed it, otherwise at the end.
- M adds a marker. The inspector lists them and can add one at the end of each silence of 0.5 s or more below −50 dB. Right-click a marker to delete it.
- "Export selection" or "Export file" creates a new file next to the original. Export re-encodes the audio: with MP3 or M4A, a little quality is lost each time.

| Action | Shortcut |
| --- | --- |
| Play / pause | Space or ⌘P |
| Open, import, export | ⌘O, ⌘I, ⌘E |
| Cut, copy, paste | ⌘X, ⌘C, ⌘V |
| Delete, keep | ⌫, ⌘K |
| Undo, redo | ⌘Z, ⇧⌘Z |
| Normalize | ⇧⌘N |
| Record / stop | ⌘R |
| Zoom, show all | ⌘+, ⌘−, ⌘0, pinch or ⌘ + scroll |
| Playhead | ← → (⇧ faster, ⌥ finer) |
| Level ±1 dB (⇧: 3 dB) | ↑ ↓ |
| Drag the waveform | hold the wheel button |

## Effects

The Effects button works on the selection, or on the whole file. With several tabs, you pick this timeline or all of them.

![Recipes](img/recipes-en.png)

The recipes (Pro voice, Noisy interview, Warm narration, Instrument / sample) chain several processes and set the loudness.

![Filters](img/filters-en.png)

Filters: isolate the voice, reduce noise, clean up (rumble and mains hum), voice EQ, compress, set loudness (−23, −16 or −14 LUFS). Levels: normalize (peak at −1 dBFS), fades, ±3 dB gain.

Voice isolation runs on your Mac and asks for confirmation before it starts. Apple's engine is used by default; a high-quality engine (420 MB) can be downloaded from the panel, or is reused if it is already on your Mac.

The toolbar holds three effect shortcuts, chosen in Settings. Hold ⌥ to apply them to all timelines.

## Record from the microphone

⌘R or the red button. "Stop and keep" opens the take in a new timeline, "Discard" deletes it. WAV files go to `~/Music/mSOUND` or the folder you choose. macOS asks for microphone access the first time.

## Settings

![Settings](img/settings-en.png)

Right-click formats, theme (automatic, dark, sand), MP3 and AAC bitrate (128 to 320 kb/s), effect shortcuts, recording and model folders, updates.

mSOUND checks GitHub for an update once a day, verifies its signature and waits until no conversion or editor window is open before installing it.

## Troubleshooting

| Problem | What to do |
| --- | --- |
| No right-click entry | Check the extension; only audio files must be selected |
| Format missing from the menu | Tick it in Settings › Finder menu |
| Microphone denied | System Settings › Privacy & Security › Microphone |
| No signal | Pick the input in System Settings › Sound |

## License

MIT, no warranty. Code: https://github.com/starbudweiser/mSOUND. Optional support: https://github.com/sponsors/starbudweiser. mSOUND is inspired by Fission and Sound Studio and is not affiliated with Rogue Amoeba or Felt Tip.
