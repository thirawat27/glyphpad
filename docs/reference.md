# Reference

Every statement and function of glyphpad. `[...]` may be left out. Lists in a string are
separated by `|`. Text is UTF-8, or code page 437 when it is not valid UTF-8. Names that start
with `gp` are the module's own and may change.

A small program needs `'$IMPORT:'glyphpad'` only. The rest is in modules of its own, so that a
program is compiled with what it uses; each of them brings glyphpad with it:

| | |
|---|---|
| `'$IMPORT:'glyphpad_inputs'` | [numbers, dates, choices, switches, tabs](#glyphpad_inputs) |
| `'$IMPORT:'glyphpad_edit'` | [the text editor](#glyphpad_edit) |
| `'$IMPORT:'glyphpad_layout'` | [columns, areas that scroll, a line to drag](#glyphpad_layout) |
| `'$IMPORT:'glyphpad_data'` | [trees, tables that sort, logs, charts, big letters](#glyphpad_data), with glyphpad_sort |
| `'$IMPORT:'glyphpad_sort'` | [the sorting of a table](#glyphpad_sort) alone |
| `'$IMPORT:'glyphpad_forms'` | [dialogs of your own, fields that are checked, steps, the list of commands](#glyphpad_forms) |
| `'$IMPORT:'glyphpad_files'` | [files and folders](#glyphpad_files), with glyphpad_forms and glyphpad_sort |
| `'$IMPORT:'glyphpad_thai'` | [Thai text cut between words](#glyphpad_thai) |

## The screen

| | |
|---|---|
| `Pad title$, [cols], [rows]` | opens the text screen: 80 x 25 (the default), 80 x 43, 80 x 50 or 40 x 25. The title is on row 1 |
| `DO WHILE PadOpen` ... `LOOP` | one turn for every frame (at most 60 a second), until `PadClose` or the window is closed |
| `PadClose` | ends the loop after this frame |
| `PadFrame` | the number of the frame, from 1 |
| `PadCols`, `PadRows` | the size of the screen |
| `PadTheme name$` | `blue` (the default), `dark`, `light`, `green`, `mono`, `amber`, `ocean`, `purple`, `gray`, `contrast` |
| `PadThemes$` | these names with `\|` between them, for a `PadSelect` |
| `PadColor what$, colour` | one colour of the theme: `text`, `back`, `title`, `titleback`, `focus`, `focusback`, `field`, `fieldback`, `accent`, `dim` (what cannot be used), `frame`. Colours are 0 to 15; backs 0 to 7 |
| `PadColorOf(name$)` | the number of a colour: a name of the theme (`accent`), a colour (`red`, `light blue`, `yellow`) or digits; -1 when there is none |
| `PadStyle style$` | colours for the widgets after it, `"text:yellow,back:red"`, until `PadStyle ""` or the end of the frame |
| `PadEnable enabled` | with 0 the widgets after it are dim and cannot be used, until the next `PadEnable` or the end of the frame |
| `PadLanguage language$` | the words that glyphpad says itself (OK, Cancel, Next, months): `en` (the default) or `th`, which also gives Buddhist years |
| `PadKey(name$)` | -1 when the key was pressed in this frame and no widget used it. `F1` to `F12`, `Esc`, `Enter`, `Tab`, `Space`, `Backspace`, `Del`, `Ins`, `Home`, `End`, `PgUp`, `PgDn`, `Up`, `Down`, `Left`, `Right`, a character, or `Ctrl+` a letter: with the Thai keyboard the Latin letter on the same key. When `PadKey("Tab")` is -1, this Tab does not move the keyboard. `Shift+` may stand before a name, `Shift+F1`, `Ctrl+Shift+S` |
| `PadUtf8$(text$)` | the text in UTF-8, also when it is in code page 437 as `é` typed after English letters is: for files, databases and other packages |
| `PadScreenText(row, [plain])` | the text of a row as it is now, without spaces at the end. With `plain` -1 the box lines, blocks and arrows become `+ - \| # . * > < ^ v` and other letters `?`. A letter outside code page 437 is `CHR$(0)` |

## Where things go

| | |
|---|---|
| `PadAt row, col, [width]` | the next widget there; the ones after it go down from there |
| `PadSameLine [gap]` | the next widget beside the last one, `gap` (2) characters after it |
| `PadSkip [lines]` | empty lines |
| `PadBox title$, row, col, width, [height]` | a frame; the widgets after it go inside. `height` 0 reaches the foot |
| `PadBoxEnd` | the next widget goes below the frame |
| `PadId id$` | a name of its own for the next text box, list or table, which remember their caret and scroll by caption (lists by their place among the lists of the frame). The last 200 are remembered |

## Text

| | |
|---|---|
| `PadLabel text$` | a line |
| `PadHeading text$` | a line in the accent colour with a line under it |
| `PadText row, col, text$, [fg], [bg]` | text anywhere; -1 keeps the colour of the theme |
| `PadStatus text$` | the foot of the screen; `\|` separates its parts |
| `PadParagraph text$, [width]` | text of any length, cut at spaces into lines |
| `PadRule [text$]` | a line across, with a text in it or none |
| `PadSpinner text$` | a sign that turns, and a text |
| `PadHint text$` | shown at the foot while the widget just drawn has the keyboard |
| `PadToast text$, [seconds], [kind$]` | a message in the corner for 3 seconds while the program goes on; `info`, `good`, `warn` or `error` |

## Widgets

| | gives | keys |
|---|---|---|
| `PadButton(caption$)` | -1 when pressed | Enter, Space, a click |
| `PadCheck(caption$, value)` | the value, -1 or 0 | Space, Enter, a click |
| `PadRadio(caption$, value, mine)` | `mine` (32767 at most) when this one is chosen, else `value` | Space, Enter, a click |
| `PadInput(caption$, text$, [width])` | the text | characters, Backspace, Del, Left, Right, Home, End; Enter makes `PadEntered` -1; a click puts the caret. Text with letters of code page 437 becomes UTF-8 when a letter outside it is typed |
| `PadList(items$(), count, index, [height], [width])` | the index of the chosen item (the array's own numbers, 32767 at most), or -1 | Up, Down, PgUp, PgDn, Home, End, the wheel, a click; Enter or a second click within half a second makes `PadEntered` -1. An item that the program chooses is scrolled to. Without a width it goes to the edge of its box or the screen |
| `PadTable(columns$, cells$(), count, row, [height], [width])` | the chosen row from 1 (32767 at most), or 0 | as `PadList`. `columns$` is `"Name\|Price:8>"`: `:8` a width, `>` on the right; columns without a width share the rest. `cells$(row, column)` from 1 |
| `PadProgress fraction, [width]` | | 0 to 1, with the per cent; below 0 a block that moves |
| `PadMenu(spec$)` | `"Title:Line"` in the frame in which a line is chosen, else `""` | F10 or Alt opens it; Left, Right, Up, Down, Enter, Esc; a click. `spec$` is `"File:New,Open,-,Quit\|Help:About"`, `-` a line between. Call it first in the loop: while it is open it takes the keys |
| `PadPassword(caption$, text$, [width])` | the text | as `PadInput`, with a star for every letter |

While a list, a calendar or a menu is open over the widgets, it takes the keys and the mouse.
Ctrl+V pastes into every field, unless the program uses that key itself.

About the widget just drawn:

| | |
|---|---|
| `PadChanged` | -1 when its value changed in this frame |
| `PadEntered` | -1 when Enter was pressed on it (a button: when it was pressed) |
| `PadFocused` | -1 when it has the keyboard |
| `PadFocus` | gives it the keyboard |

Tab and Shift+Tab move the keyboard to the next and the previous widget; Up and Down do too
where the widget does not use them. A click on a widget gives it the keyboard. A widget keeps it
when others come or go before it: it is known by its caption, or by `PadId`.

## Dialogs

| | |
|---|---|
| `PadMessage title$, text$` | a box with OK, until Enter, Space, Esc or a click on OK |
| `PadAsk(title$, text$, buttons$)` | the number of the chosen button from 1, or 0 for Esc. Left, Right, Tab and Shift+Tab move; Enter, Space or a click chooses, and so does the first letter of a button. When several start with it, it moves to the next of them |

The text is cut into lines at spaces, and at `CHR$(10)`; what is longer than the screen ends in
`...`. Both wait for the answer, and then show the screen as it was.

## Commands and keys

| | |
|---|---|
| `PadShortcut(key$, text$)` | as `PadKey`, with what the key does. `key$` `""` is a command without a key |
| `PadHelpLine` | the foot of the screen shows the keys of every `PadShortcut`, as many as fit |

## glyphpad_inputs

| | gives | keys |
|---|---|---|
| `PadSwitch(caption$, value)` | the value, -1 or 0 | as `PadCheck` |
| `PadTabs(names$, value)` | the number of the open tab, from 1 | Left, Right, a click. `names$` is `"General\|Colours"` |
| `PadSection(caption$, opened)` | -1 or 0: whether the part below it is open | Space, Enter, a click |
| `PadSelect(caption$, choices$, value, [width])` | the number of the chosen one from 1, or 0 | Enter, Space or a click opens the list; arrows, a first letter, Enter, Esc, the mouse. Left and Right while it is closed |
| `PadCombo(caption$, text$, choices$, [width])` | the text | as `PadInput`; the choices that have the typed text in them drop down, all with Down or a click on the arrow |
| `PadNumber(caption$, value, lowest, highest, [step], [width], [decimals])` | the number | digits; Up, Down, the wheel, `-` and `+` change it by `step` (1). `decimals` 0 to 9. What is no number or out of range is red and gives the number from before |
| `PadSlider(caption$, value, lowest, highest, [step], [width])` | the number | Left, Right, PgUp and PgDn (ten steps), Home, End, the mouse |
| `PadDate(caption$, date$)` | `"2026-12-31"`, or `""` for none | Enter, Space or a click opens a calendar: arrows, PgUp and PgDn (months), Home (today), Enter, Esc, the mouse; Del empties it. The week starts on Monday |

| | |
|---|---|
| `PadContext(choices$)` | a menu for the widget just drawn, `"Copy\|-\|Delete"`: the right button or Shift+F10 opens it. Gives the chosen line, else `""`. Before the first widget it is for the whole screen |

## glyphpad_edit

| | gives | keys |
|---|---|---|
| `PadEdit(caption$, text$, [height], [width])` | the text, lines apart by `CHR$(10)` | arrows, Home, End, PgUp, PgDn, with Ctrl by words and to the ends, with Shift marking, as the mouse does; Ctrl+A, C, X, V; Ctrl+Z takes back, Ctrl+Y does it again |

## glyphpad_layout

| | |
|---|---|
| `PadColumns widths$, [gap]` | the widgets after it go into columns: `"20\|*"`, `"30%\|*\|*"` are characters, per cent and shares of the rest, `gap` (2) characters apart |
| `PadColumn` | the next column; after the last one the first column of a new row, which makes a grid |
| `PadColumnsEnd` | the next widget goes below the longest column |
| `PadArea id$, height, [width]` | a part of the screen that scrolls: any number of widgets go inside. The one with the keyboard is scrolled to; the wheel, PgUp and PgDn scroll too |
| `PadAreaEnd` | the next widget goes below the area |
| `col = PadSplit(col, lowest, highest, row, [height])` | a line down the screen that the mouse drags, or Left and Right: gives its column |

Up to 8 `PadColumns` and 8 `PadArea` may be in each other, with 16 columns each.

## glyphpad_data

| | gives | keys |
|---|---|---|
| `PadTree(items$(), count, index, [height], [width], [opened])` | the index of the chosen item, or -1 | two spaces before a text for each step inside. Right opens or goes in, Left closes or goes out, Space, a click on the arrow. `opened` 0 starts closed |
| `PadChecklist(items$(), marks&(), count, index, [height], [width])` | the chosen index, or -1; `marks&(i)` is -1 for a ticked item | as `PadList`; Space or a click on the box ticks, Ctrl+A all or none |
| `PadGrid(columns$, cells$(), marks&(), count, row, [height], [width])` | the chosen row, or 0; `marks&(row)` is -1 for a marked one | as `PadTable`; Space marks, Ctrl+A all or none; a click on the name of a column sorts, and so do Left, Right and S. The rows of both arrays are moved, with columns that `columns$` does not name: keep a number of your own there |
| `PadLog lines$(), count, [height], [width]` | | the last lines of a text that grows; it follows the end until it is scrolled up |
| `PadGauge caption$, value, lowest, highest, [width], [alarm]` | | a bar with its number, red from `alarm` on |
| `PadSpark values#(), count, [width], [height]` | | the last values as columns |
| `PadBars names$, values#(), count, [width]` | | a bar for each value |

| | |
|---|---|
| `PadBig text$, [colour]` | big letters, 4 rows high; 8 rows with letters outside code page 437, such as Thai |

## glyphpad_sort

`PadSort cells$(), count, column, [downwards]` sorts the rows of a table: as numbers when all
texts are numbers, else as text, Thai as in a dictionary.

## glyphpad_forms

| | |
|---|---|
| `PadDialog title$, width, height` | a box of your own, with any widgets: `DO WHILE PadDialogOpen` ... `LOOP` until `PadDialogClose`, Esc or the end of the program. Up to 4 over each other |
| `PadCancelled` | -1 when the last dialog was left with Esc, Cancel or the window |
| `PadAskText(title$, text$, [value$], [secret])` | a line of text; `value$` when it is cancelled. `secret` -1 shows stars |
| `PadKeyHelp` | a box with all of them |
| `PadPalette([commands$], [title$])` | a box that finds a command by a part of it, and gives it. Without `commands$` it has those of every `PadShortcut`, and the chosen one is -1 in the next frame |
| `PadNeed ok, message$` | what the widget just drawn must have: when `ok` is 0 the message is beside it, once the user has left it |
| `PadValid` | -1 when every `PadNeed` of this frame so far was ok |
| `PadShowErrors` | shows all messages and gives the keyboard to the first widget that is wrong |
| `PadFocusFirst` | the first widget of the next frame gets the keyboard |
| `PadSteps names$, step` | `1 Folder -> 2 Options -> 3 Ready`, with the step it is at |
| `PadWizard(names$, step)` | the buttons Back, Next and Cancel; gives the step to show, one more than there are when it is finished, 0 when it is cancelled. Next needs `PadValid` |

```basic
PadDialog "New contact", 40, 8
DO WHILE PadDialogOpen
    who$ = PadInput("Name", who$, 20)
    IF PadButton("Add") THEN PadDialogClose
LOOP
IF PadCancelled = 0 THEN PadToast who$ + " is added", 3, "good"
```

## glyphpad_files

| | |
|---|---|
| `PadAskFile(title$, [start$], [patterns$], [saving])` | the whole path of a file, or `""`. `start$` is a folder or a path, `patterns$` `"*.txt;*.md"`. With `saving` -1 the file may be new, and one that is there is taken after a question |
| `PadAskFolder(title$, [start$])` | the path of a folder, or `""` |

## glyphpad_thai

| | |
|---|---|
| `PadThai$(text$)` | the text with marks that are not shown where a Thai word ends, so that `PadParagraph`, `PadMessage` and `PadAsk` cut between words: `PadParagraph PadThai(text$)`. Its list of Thai words adds to the program; `ThaiAddWord` of siamtext_words teaches it a name |
