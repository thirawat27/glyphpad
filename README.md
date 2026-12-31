# glyphpad

Text-mode programs for [QBNex](https://github.com/thirawat27/QBNex), as plain BASIC
statements: menus, buttons, fields, a text editor, lists, trees, tables, calendars, charts, dialogs
and a status bar, with the keyboard and the mouse. 80 x 25 characters in the colours of QBasic.
Written entirely in QBNex BASIC, with no native library of its own. Thai months and days, Buddhist
years and the order of Thai words come from [siamtext](https://github.com/thirawat27/siamtext),
which qbit installs with it. What a small
program does not need is in [modules of its own](#modules).

[ภาษาไทย](README.th.md)

```basic
'$IMPORT:'glyphpad'

Pad "Hello"
DO WHILE PadOpen
    who$ = PadInput("Name", who$, 24)
    IF PadButton("Greet") THEN PadMessage "Hello", "Hello, " + who$ + "!"
    IF PadKey("Esc") THEN PadClose
LOOP
SYSTEM
```

That is a whole program. The loop runs once for every frame and says what is on the screen;
a widget gives back its value, changed or not. There are no events, no handles and nothing to
set up.

```text
                                     Contacts
  File  View  Help
 +- People ---------------+ +- Details --------------------------------------+
 |  Ann Lee               | | Name: [Ann Lee                       ]         |
 |  Bo Chan               | | Phone: [081-234-5678                  ]        |
 |  Chai Dee              | |                                                |
 |                        | +------------------------------------------------+
 |                        | +- All ------------------------------------------+
 |                        | |  Name                          Phone           |
 |                        | |  Ann Lee                       081-234-5678    |
 |                        | |  Bo Chan                       02-123-4567     |
```

([examples/contacts.bas](examples/contacts.bas), with the lines drawn here in ASCII: on the screen
they are the box lines of code page 437.)

## Install

```sh
qbit install glyphpad          # from the registry
qbit install ./glyphpad        # or from a copy of this repository
```

## Showcase

<table align="center">
  <tr>
    <td width="50%" align="center"><a href="docs/images/contacts.png"><img src="docs/images/contacts.png" width="100%" alt="The contact book"></a><br><b><a href="examples/contacts.bas">contacts</a></b><br>A menu bar, a list, text boxes and a table</td>
    <td width="50%" align="center"><a href="docs/images/ask.png"><img src="docs/images/ask.png" width="100%" alt="A question before a contact is deleted"></a><br><b><a href="examples/contacts.bas">contacts: a question</a></b><br>Asked before a contact is deleted</td>
  </tr>
  <tr>
    <td width="50%" align="center"><a href="docs/images/setup.png"><img src="docs/images/setup.png" width="100%" alt="Choices of the setup program"></a><br><b><a href="examples/setup.bas">setup</a></b><br>Choices, ticks and a text box</td>
    <td width="50%" align="center"><a href="docs/images/install.png"><img src="docs/images/install.png" width="100%" alt="Progress bars"></a><br><b><a href="examples/setup.bas">setup: progress</a></b><br>One bar that fills and one that is busy</td>
  </tr>
</table>

## Examples

| | |
|---|---|
| [hello](examples/hello.bas) | a text box, buttons, a message and the status bar |
| [contacts](examples/contacts.bas) | a menu bar, a list, text boxes, a table, a question and themes; the contacts are kept with [tuplewood](https://github.com/thirawat27/tuplewood) in `contacts.db` |
| [setup](examples/setup.bas) | choices, ticks and progress bars, one that fills and one that is busy |
| [budget](examples/budget.bas) | a household budget: a table, a dialog that is checked, a limit with a progress bar and a chart by kind |
| [gallery](examples/gallery.bas) | every other widget on four pages: a form that is checked, lists, charts and a text editor |

```sh
qb run examples/gallery.bas
qbit install tuplewood         # contacts needs it
qb run examples/contacts.bas
```

## Modules

`'$IMPORT:'glyphpad'` is enough for the first programs. The others are for the parts that a small
program does not need, so that it still compiles fast; each brings glyphpad with it.

| | |
|---|---|
| `glyphpad_inputs` | `PadNumber`, `PadSlider`, `PadDate`, `PadCombo`, `PadSelect`, `PadSwitch`, `PadTabs`, `PadSection`, `PadContext` |
| `glyphpad_edit` | `PadEdit` |
| `glyphpad_layout` | `PadColumns`, `PadColumn`, `PadArea`, `PadSplit` |
| `glyphpad_data` | `PadTree`, `PadChecklist`, `PadGrid`, `PadLog`, `PadGauge`, `PadSpark`, `PadBars`, `PadBig` |
| `glyphpad_sort` | `PadSort` alone; glyphpad_data brings it too |
| `glyphpad_forms` | `PadDialog`, `PadAskText`, `PadNeed`, `PadValid`, `PadShowErrors`, `PadSteps`, `PadWizard`, `PadPalette`, `PadKeyHelp` |
| `glyphpad_files` | `PadAskFile`, `PadAskFolder` |
| `glyphpad_thai` | `PadThai`, which lets long Thai text break between its words |

## Widgets

| | |
|---|---|
| `IF PadButton("Save") THEN` | `< Save >`: -1 when it is clicked, or Enter or Space is pressed on it |
| `ok = PadCheck("Agree", ok)` | `[X] Agree`: -1 or 0 |
| `size = PadRadio("Large", size, 2)` | `( ) Large`: one choice of several, each with its own number |
| `s$ = PadInput("Name", s$, [width])` | a line of text: characters, Backspace, Del, Left, Right, Home, End |
| `i = PadList(items$(), count, i, [height], [width])` | the index of the chosen item, or -1 |
| `row = PadTable("Name\|Price:8>", cells$(), count, row, [height], [width])` | `:8` is a width, `>` lines up on the right |
| `PadProgress fraction, [width]` | a bar from 0 to 1; below 0 it is busy |
| `pick$ = PadMenu("File:New,Open,-,Quit\|Help:About")` | gives `"File:Open"` when that line is chosen |
| `PadPassword`, `PadSpinner`, `PadParagraph`, `PadRule` | a secret, a sign that turns, long text cut into lines, a line across |
| `PadLabel`, `PadHeading`, `PadText row, col, text$, [fg], [bg]` | text |
| `PadStatus "F1 Help\|Esc Quit"` | a line along the foot |
| `PadNumber`, `PadSlider`, `PadDate`, `PadCombo`, `PadSelect` | a number, a value on a line, a calendar, text with choices, a list that drops down |
| `memo$ = PadEdit("Memo", memo$, 8)` | text of many lines, with marking, the clipboard and undo |
| `PadSwitch`, `PadTabs`, `PadSection` | on or off, pages, a part that opens and closes |
| `PadTree`, `PadChecklist`, `PadGrid`, `PadLog` | a tree, a list with ticks, a table that sorts and marks rows, a log that follows its end |
| `PadGauge`, `PadSpark`, `PadBars`, `PadBig` | charts in characters, big letters |

About the widget just drawn: `PadChanged`, `PadEntered` (Enter, or a list row pressed twice),
`PadFocused`, and `PadFocus` to give it the keyboard.

Tab and Shift+Tab move between the widgets, and so do Up and Down where a list does not use
them. Space and Enter press. F10 or Alt opens the menu. The mouse clicks, and its wheel scrolls
lists and tables.

## Dialogs

```basic
PadMessage "Done", "The file is saved."
IF PadAsk("Delete", "Delete this file?", "Delete|Cancel") = 1 THEN KILL f$
```

`PadAsk` gives the number of the button (from 1), or 0 for Esc. Left, Right and Tab move between
the buttons, and the first letter of a button chooses it at once, or moves between those that
start with it. Both wait for an answer and then show the screen as it was.

```basic
'$IMPORT:'glyphpad_files'                        ' brings glyphpad_forms with it
f$ = PadAskFile("Open", "", "*.txt;*.md")       ' a file, chosen in its folders
who$ = PadAskText("Rename", "The new name:", who$)
PadToast "Saved", 3, "good"                      ' in the corner, the program goes on
PadDialog "Settings", 50, 12                     ' a box with widgets of your own
DO WHILE PadDialogOpen
    IF PadButton("Close") THEN PadDialogClose
LOOP
```

## Where things go

Widgets go down the screen one below the other, from row 3 (rows 1 and 2 are the title and the
menu bar).

```basic
PadSameLine                         ' the next one beside the last one
PadAt 5, 40                         ' the next one at row 5, column 40
PadSkip                             ' an empty line
PadBox "Details", 3, 30, 48, 10     ' a frame; the widgets after it go inside, until PadBoxEnd

'$IMPORT:'glyphpad_layout'
PadColumns "30%|*"                  ' columns, with PadColumn between and PadColumnsEnd after
PadArea "list", 10                  ' ten rows that scroll, until PadAreaEnd
```

## Forms and commands

```basic
'$IMPORT:'glyphpad_forms'
mail$ = PadInput("Mail", mail$): PadNeed INSTR(mail$, "@") > 0, "This is no address"
IF PadButton("Send") THEN IF PadValid THEN PadClose ELSE PadShowErrors
IF PadShortcut("Ctrl+S", "Save") THEN PadToast "Saved"
IF PadShortcut("Ctrl+P", "Commands") THEN c$ = PadPalette
PadHelpLine                         ' the foot of the screen shows the keys
```

## Keys and colours

```basic
IF PadKey("F1") THEN ...            ' also Esc, Enter, Del, PgUp, Up, a character, Ctrl+S ...
PadTheme "dark"                     ' blue (the default), dark, light, green, mono, amber ...
PadStyle "text:yellow,back:red"      ' the widgets after it, until PadStyle ""
PadLanguage "th"                    ' OK, Cancel and the months in Thai
PadColor "accent", 12               ' one colour of the theme
Pad "Wide", 80, 50                  ' 80 x 25 (the default), 80 x 43, 80 x 50 or 40 x 25
```

`PadKey` is -1 only when no widget used the key in that frame.

## Why a text-mode window

glyphpad draws on QBNex's `SCREEN 0`, the 80 x 25 text screen of QBasic, in a window of its
own. It is the same on Windows, Linux and macOS, it has the 16 colours, the box lines of code
page 437 and the mouse, and it can run without a window: the tests in `tests/cases` run headless
with scripted keys and clicks, and read the screen back with `PadScreenText`. A terminal would
differ from one system and one terminal program to the next.

Text is UTF-8, so Thai and other scripts can be shown and typed. Letters outside code page 437
are drawn in a font of the system, one character of the screen each and two for wide ones, and
Thai marks stand over and under their letter. Linux needs a font that has them, such as
`fonts-thai-tlwg`. Text that is not valid UTF-8 is code page 437, as in older programs.

## Limits

- The screen is 80 or 40 characters wide and 25, 43 or 50 rows high. One program has one.
- A caption belongs to one text box, list or table of a frame; two with the same caption need
  `PadId`. The caret and the scroll of the last 200 widgets are remembered.
- `PadList` and `PadTable` choose among the first 32,767 rows; more can be shown.
- `PadEdit` takes back 100 steps, fewer when the text is long. It has no line wrap.
- Letters outside code page 437 load a font, about 50 MB of memory.
- A frame that looks like the one before it is not sent to the window again, so a program that
  waits for a key uses little of the processor.

## Tests

`tests/cases` holds programs driven by input scripts (`.input`) and the output they must print
(`.out`). CI runs them with the QBNex conformance runner on Windows, Linux and macOS:

```sh
cargo run --release -p qbnex-conformance -- --qb ./qb --cases ../glyphpad/tests/cases
```

`PadScreenText(row, -1)` gives the text of a row with the box lines as ASCII, for tests of your
own programs.

[docs/reference.md](docs/reference.md) has every statement and function.

## License

MIT
