# Changelog

All notable changes to glyphpad are listed here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-31

### Added

- Modules beside `glyphpad`, so that a program is compiled with what it uses only:
  - `glyphpad_inputs`: `PadSwitch`, `PadTabs`, `PadSection`, `PadSelect`, `PadCombo`, `PadNumber`, `PadSlider`, `PadDate`, `PadContext`.
  - `glyphpad_edit`: `PadEdit`, a text editor with marking, the clipboard and undo.
  - `glyphpad_layout`: `PadColumns`, `PadColumn`, `PadColumnsEnd`, `PadArea`, `PadAreaEnd`, `PadSplit`.
  - `glyphpad_data`: `PadTree`, `PadChecklist`, `PadGrid`, `PadLog`, `PadGauge`, `PadSpark`, `PadBars`, `PadBig`.
  - `glyphpad_sort`: `PadSort`, with Thai in the order of a dictionary.
  - `glyphpad_forms`: `PadDialog` for boxes of your own, `PadAskText`, `PadNeed` and `PadValid` for fields that are checked, `PadSteps`, `PadWizard`, `PadPalette`, `PadKeyHelp`.
  - `glyphpad_files`: `PadAskFile`, `PadAskFolder`.
  - `glyphpad_thai`: `PadThai`, which lets Thai text break between words.
- In `glyphpad` itself: `PadPassword`, `PadParagraph`, `PadRule`, `PadSpinner`, `PadToast`, `PadHint`, `PadShortcut`, `PadHelpLine`, `PadStyle`, `PadEnable`, `PadColorOf`, `PadThemes`, `PadLanguage` (English or Thai) and `PadUtf8`.
- The themes `amber`, `ocean`, `purple`, `gray` and `contrast`, and the colour `dim`.
- Ctrl+V pastes into text boxes, and `PadKey` knows `Shift+` before a name.
- The example `gallery`; `contacts` keeps its contacts in a file with tuplewood.

### Changed

- A frame that looks like the one before it is not sent to the window again, except after input and four times a second. A program that waits for a key uses less of the processor.
- Thai and other text outside code page 437 is measured, cut and drawn in one pass, and the menu bar is taken apart once instead of several times a frame.
- The scroll bar of `PadList` and `PadTable` can be dragged; a press on it no longer chooses the row beside it.
- `PadScreenText` with `plain` gives the arrows as `> < ^ v`.
- The package needs [siamtext](https://github.com/thirawat27/siamtext), which qbit installs with it.

### Fixed

- `PadInput` no longer stops the program for seconds or longer when a very long text has its caret at the end.
- `PadInput` and `PadProgress` with a width below 0, `PadBox` with one below 2 and `PadColor` with a number over 31 no longer raise error 5.

### Upgrading

Programs for 0.1 compile and run as they are. A program that prints on the screen itself, without
a widget, still sees it shown, at the latest a quarter of a second later when nothing else changes.
Tests that count the pictures of a window (`_DISPLAY`) get fewer of them.

## [0.1.2] - 2026-12-23

- Text is UTF-8, with Thai and other letters outside code page 437 drawn in a font of the system.
- `PadKey` finds a key with the Thai keyboard too.
- A widget keeps the keyboard when others come or go before it. Fixes to the widths of lists and to menus.
- In `PadAsk` a letter that several buttons share moves between them.

## [0.1.1] - 2026-12-14

- Each frame takes one event, so a slow frame no longer gives a key to the wrong widget.

## [0.1.0] - 2026-12-14

- First release: menus, buttons, ticks, text boxes, lists, tables, progress bars, dialogs and a status bar.
