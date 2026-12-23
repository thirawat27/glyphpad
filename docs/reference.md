# Reference

Every statement and function of glyphpad. `[...]` may be left out. Lists in a string are
separated by `|`. Text is UTF-8, or code page 437 when it is not valid UTF-8. Names that start
with `gp` are the module's own and may change.

## The screen

| | |
|---|---|
| `Pad title$, [cols], [rows]` | opens the text screen: 80 x 25 (the default), 80 x 43, 80 x 50 or 40 x 25. The title is on row 1 |
| `DO WHILE PadOpen` ... `LOOP` | one turn for every frame (at most 60 a second), until `PadClose` or the window is closed |
| `PadClose` | ends the loop after this frame |
| `PadFrame` | the number of the frame, from 1 |
| `PadCols`, `PadRows` | the size of the screen |
| `PadTheme name$` | `blue` (the default), `dark`, `light`, `green`, `mono` |
| `PadColor what$, colour` | one colour of the theme: `text`, `back`, `title`, `titleback`, `focus`, `focusback`, `field`, `fieldback`, `accent`, `frame`. Colours are 0 to 15; backs 0 to 7 |
| `PadKey(name$)` | -1 when the key was pressed in this frame and no widget used it. `F1` to `F12`, `Esc`, `Enter`, `Tab`, `Space`, `Backspace`, `Del`, `Ins`, `Home`, `End`, `PgUp`, `PgDn`, `Up`, `Down`, `Left`, `Right`, a character, or `Ctrl+` a letter: with the Thai keyboard the Latin letter on the same key. When `PadKey("Tab")` is -1, this Tab does not move the keyboard |
| `PadScreenText(row, [plain])` | the text of a row as it is now, without spaces at the end. With `plain` -1 the box lines and blocks become `+ - \| # . *` and other letters `?`. A letter outside code page 437 is `CHR$(0)` |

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
