'===============================================================================
' glyphpad ('$IMPORT:'glyphpad')
'===============================================================================
' Text-mode programs (80 x 25 characters, like QBasic) with menus, buttons,
' fields, lists, tables and dialogs, as plain statements and functions:
'
'   '$IMPORT:'glyphpad'
'   Pad "Hello"
'   DO WHILE PadOpen
'       who$ = PadInput("Name", who$, 20)
'       IF PadButton("Greet") THEN PadMessage "Hello", "Hello, " + who$ + "!"
'   LOOP
'   SYSTEM
'
' The loop runs once for every frame: it says what is on the screen, and a
' widget gives back its value, changed or not. There is nothing to set up, no
' events and no handles.
'
' Widgets go down the screen one below the other, beside each other with
' PadSameLine, or where PadAt puts them. Tab, Shift+Tab, the arrows, Space and
' Enter work everywhere; so does the mouse. Text is UTF-8, or code page 437 when
' it is not valid UTF-8.
'
' More is in modules of its own, so that a small program compiles fast:
'   glyphpad_inputs   numbers, sliders, dates, choices, switches, tabs
'   glyphpad_edit     a text editor
'   glyphpad_layout   columns, parts that scroll, a line to drag
'   glyphpad_data     trees, tables that sort, logs, charts, big letters
'   glyphpad_forms    dialogs of your own, checks, steps, the list of commands
'   glyphpad_files    asks for a file or a folder
'   glyphpad_thai     long Thai text cut between its words
'
' Names that start with gp are the module's own and may change.
'===============================================================================

CONST gpgAll = 2147483647 ' no limit
CONST gpgMaxSlots = 200 ' widgets remembered between frames
CONST gpgMaxQueue = 256 ' keys and presses waiting for their frame
CONST gpgUnicode = &H40000000 ' _KEYHIT gives a letter that is not in code page 437 as this and its code

' the screen
DIM SHARED gpgOpen AS LONG, gpgStarted AS LONG, gpgQuit AS LONG, gpgFrame AS LONG
DIM SHARED gpgCols AS LONG, gpgRows AS LONG, gpgTitle AS STRING, gpgStatus AS STRING

' colours: text, back, title, title back, focus, focus back, field, field back,
' accent, dim, frame
DIM SHARED gpgFg AS LONG, gpgBg AS LONG, gpgTitleFg AS LONG, gpgTitleBg AS LONG
DIM SHARED gpgFocusFg AS LONG, gpgFocusBg AS LONG, gpgFieldFg AS LONG, gpgFieldBg AS LONG
DIM SHARED gpgAccent AS LONG, gpgDim AS LONG, gpgLine AS LONG

' where the next widget goes
DIM SHARED gpgRow AS LONG, gpgCol AS LONG, gpgLeft AS LONG, gpgWidth AS LONG
DIM SHARED gpgLastRow AS LONG, gpgLastEnd AS LONG, gpgSame AS LONG, gpgAtRow AS LONG, gpgAtCol AS LONG
DIM SHARED gpgBoxN AS LONG, gpgBoxLeft(1 TO 8) AS LONG, gpgBoxWidth(1 TO 8) AS LONG
DIM SHARED gpgBoxBottom(1 TO 8) AS LONG, gpgBoxEdge(1 TO 8) AS LONG
' the last column for a list without a width
DIM SHARED gpgEdge AS LONG

' input of this frame
DIM SHARED gpgKeyN AS LONG, gpgKey(1 TO 32) AS LONG, gpgShift AS LONG, gpgCtrl AS LONG
DIM SHARED gpgMx AS LONG, gpgMy AS LONG, gpgClick AS LONG, gpgWheel AS LONG, gpgDown AS LONG
DIM SHARED gpgTabMove AS LONG, gpgShiftNow AS LONG, gpgCtrlNow AS LONG

' the events that wait for a frame, one is handed out per frame: kind, code,
' where, and the Shift and Ctrl keys at that moment
DIM SHARED gpgQN AS LONG, gpgQKind(1 TO 256) AS LONG, gpgQCode(1 TO 256) AS LONG
DIM SHARED gpgQX(1 TO 256) AS LONG, gpgQY(1 TO 256) AS LONG, gpgQShift(1 TO 256) AS LONG, gpgQCtrl(1 TO 256) AS LONG
DIM SHARED gpgQTime(1 TO 256) AS DOUBLE, gpgEvTime AS DOUBLE

' focus: the focused widget of this frame (0 before it was drawn) and of the last
' one, the widgets that took focus this frame. The widget is known again by its
' key, and by which one it is of those with the same key
DIM SHARED gpgFocus AS LONG, gpgFocusWas AS LONG, gpgN AS LONG, gpgLastN AS LONG
DIM SHARED gpgFocusKey AS STRING, gpgFocusNth AS LONG, gpgFocusSeen AS LONG, gpgFocusGone AS LONG
REDIM SHARED gpgnKey(1 TO 32) AS STRING

' the widget just drawn
DIM SHARED gpgChanged AS LONG, gpgEntered AS LONG, gpgNextId AS STRING, gpgLists AS LONG

DIM SHARED gpgCaretEnd AS LONG ' the next field puts its caret at the end
' widgets remembered between frames: key, caret, scroll, the row chosen, the last
' frame they were drawn in
DIM SHARED gpgSlotN AS LONG, gpgsKey(1 TO 200) AS STRING, gpgsCaret(1 TO 200) AS LONG, gpgsScroll(1 TO 200) AS LONG
DIM SHARED gpgsTime(1 TO 200) AS DOUBLE, gpgsRow(1 TO 200) AS LONG, gpgsUsed(1 TO 200) AS LONG

' what gpWalk went over: characters of the screen, the start of the last letter; the code
' of a character
DIM SHARED gpgCells AS LONG, gpgLetter AS LONG, gpgCode AS LONG

' the menu bar: its text, the open menu (0 none), the chosen line, what was picked
DIM SHARED gpgMenuSpec AS STRING, gpgMenuOpen AS LONG, gpgMenuLine AS LONG, gpgMenuSeen AS LONG
' its menus: how many, their titles and lines, where they start and how wide they are
DIM SHARED gpgMenuN AS LONG
REDIM SHARED gpgmTitle(1 TO 1) AS STRING, gpgmLines(1 TO 1) AS STRING, gpgmCount(1 TO 1) AS LONG, gpgmX(1 TO 1) AS LONG, gpgmWidth(1 TO 1) AS LONG

' the right button, the widget that the mouse drags, frames of dialogs too, and
' the place of the last widget
DIM SHARED gpgRight AS LONG, gpgRightDown AS LONG, gpgDrag AS STRING, gpgTick AS LONG
DIM SHARED gpgLastCol AS LONG, gpgLastW AS LONG, gpgLastH AS LONG

' the part of the screen that is drawn in
DIM SHARED gpgClipTop AS LONG, gpgClipBottom AS LONG, gpgClipLeft AS LONG, gpgClipRight AS LONG

' more that a slot remembers: a text and numbers that each kind of widget uses in
' its own way
DIM SHARED gpgsText(1 TO 200) AS STRING, gpgsA(1 TO 200) AS LONG, gpgsB(1 TO 200) AS LONG, gpgsC(1 TO 200) AS LONG

' the list or calendar that is open over the widgets: whose it is (its key, ""
' none), and whether it was drawn in this frame
DIM SHARED gpgPopKey AS STRING, gpgPopSeen AS LONG
' its input, which the widgets under it do not see
DIM SHARED gpgPopKeyN AS LONG, gpgPopCode AS LONG, gpgPopTab AS LONG, gpgPopClick AS LONG, gpgPopWheel AS LONG, gpgPopRight AS LONG
' what it draws is kept, and drawn at the end of the frame
DIM SHARED gpgLayer AS LONG, gpgLayN AS LONG
REDIM SHARED gpglRow(1 TO 64) AS LONG, gpglCol(1 TO 64) AS LONG, gpglText(1 TO 64) AS STRING, gpglFg(1 TO 64) AS LONG, gpglBg(1 TO 64) AS LONG
REDIM SHARED gpgPart(1 TO 32) AS STRING

' colours for some widgets only (PadStyle), widgets that are off (PadEnable), and
' the colours of the theme meanwhile
DIM SHARED gpgStyle AS STRING, gpgOff AS LONG, gpgStyled AS LONG, gpgPlain(1 TO 11) AS LONG

' how many PadColumns and PadArea are open (glyphpad_layout), and where the widget with the
' keyboard is in each area
DIM SHARED gpgColN AS LONG, gpgAreaN AS LONG, gpgaHas(1 TO 8) AS LONG, gpgaSeeRow(1 TO 8) AS LONG, gpgaSeeH(1 TO 8) AS LONG

' dialogs, one over another, and what is put back when they end
TYPE gpTurn
    row AS LONG
    col AS LONG
    leftCol AS LONG
    wide AS LONG
    edge AS LONG
    lastRow AS LONG
    lastEnd AS LONG
    lastCol AS LONG
    lastW AS LONG
    lastH AS LONG
    same AS LONG
    atRow AS LONG
    atCol AS LONG
    boxN AS LONG
    colN AS LONG
    areaN AS LONG
    clipTop AS LONG
    clipBottom AS LONG
    clipLeft AS LONG
    clipRight AS LONG
    focus AS LONG
    focusWas AS LONG
    n AS LONG
    lastN AS LONG
    focusKey AS STRING
    focusNth AS LONG
    focusSeen AS LONG
    focusGone AS LONG
    lists AS LONG
    menuOpen AS LONG
    menuLine AS LONG
    menuSeen AS LONG
    style AS STRING
    isOff AS LONG
    bad AS LONG
    status AS STRING
    hint AS STRING
    title AS STRING
    w AS LONG
    h AS LONG
    turn AS LONG
    done AS LONG
END TYPE
DIM SHARED gpgDeep AS LONG, gpgDeepLost AS LONG, gpgTurn(1 TO 4) AS gpTurn, gpgKeyBase AS LONG
' whether page 101 holds the last frame that was shown
DIM SHARED gpgShown AS LONG
' what gpShow compares: the page and all texts that were drawn, now and in the last frame;
' whether there was input, and how many frames were not shown
DIM SHARED gpgPage AS STRING, gpgPageWas AS STRING, gpgDrawn AS STRING, gpgDrawnWas AS STRING, gpgDrawnN AS LONG, gpgDrawnWasN AS LONG
DIM SHARED gpgAwake AS LONG, gpgSameN AS LONG

' messages in the corner: text, colours, when they came, how long they stay
DIM SHARED gpgToastN AS LONG, gpgtText(1 TO 5) AS STRING, gpgtKind(1 TO 5) AS STRING, gpgtFrom(1 TO 5) AS DOUBLE, gpgtLong(1 TO 5) AS DOUBLE

' shortcuts of this frame and of the last one, and the one that the palette pressed
DIM SHARED gpgShortN AS LONG, gpghKey(1 TO 60) AS STRING, gpghText(1 TO 60) AS STRING
DIM SHARED gpgWasShortN AS LONG, gpgwKey(1 TO 60) AS STRING, gpgwText(1 TO 60) AS STRING, gpgFire AS STRING, gpgFireAge AS LONG
DIM SHARED gpgHelpLine AS LONG, gpgHint AS STRING, gpgContext AS LONG, gpgContextWas AS LONG

' what PadNeed found, words in Thai, a text to paste, a new page
DIM SHARED gpgBad AS LONG, gpgErrAsk AS LONG, gpgErrNow AS LONG, gpgThai AS LONG
DIM SHARED gpgPaste AS STRING, gpgFirst AS LONG
' the clipboard, or a text of the program instead (for tests)
DIM SHARED gpgOwnClip AS LONG, gpgClipText AS STRING

gpgCols = 80: gpgRows = 25
gpClipAll
PadTheme "blue"

'-------------------------------------------------------------------------------
' The screen
'-------------------------------------------------------------------------------

' Opens the text screen with title on its top line. cols x rows: 80 x 25
' (the default), 80 x 43, 80 x 50, 40 x 25.
SUB Pad (title AS STRING, OPTIONAL cols AS LONG = 80, OPTIONAL rows AS LONG = 25)
    DIM i AS LONG
    gpgTitle = title: gpgCols = cols: gpgRows = rows
    DO WHILE gpgDeep > 0: gpDialogEnd: LOOP
    gpClipAll
    gpgShown = 0: gpgPopKey = "": gpgToastN = 0: gpgDrag = "": gpgRightDown = 0: gpgFirst = 0: gpgFire = ""
    gpgShortN = 0: gpgWasShortN = 0: gpgErrAsk = 0: gpgPaste = "": gpgContext = 0
    SCREEN 0
    WIDTH cols, rows
    _BLINK OFF
    _TITLE title
    _CONTROLCHR OFF
    gpgAwake = -1: gpgOpen = -1: gpgStarted = 0: gpgQuit = 0: gpgFrame = 0
    gpgFocus = 0: gpgFocusWas = 1: gpgFocusKey = "": gpgFocusGone = 0: gpgMenuOpen = 0
    DO WHILE _MOUSEINPUT: LOOP
    gpgDown = 0: gpgQN = 0: gpgShiftNow = 0: gpgCtrlNow = 0
    ' the frames count from 1 again
    FOR i = 1 TO gpgSlotN: gpgsUsed(i) = 0: NEXT
END SUB

' One turn for every frame, until PadClose or the window is closed:
'   DO WHILE PadOpen ... LOOP
FUNCTION PadOpen%
    DO WHILE gpgDeep > 0: gpDialogEnd: LOOP ' its loop was left without PadDialogClose
    gpgDeepLost = 0
    IF gpgStarted THEN gpFinish
    PadOpen% = 0
    IF NOT gpgOpen THEN EXIT FUNCTION
    IF _EXIT THEN gpgQuit = -1
    IF gpgQuit THEN gpgOpen = 0: gpgShown = 0: EXIT FUNCTION
    IF gpgStarted THEN _LIMIT 60
    gpgStarted = -1
    gpgFrame = gpgFrame + 1
    gpRead
    gpStash
    gpBegin
    PadOpen% = -1
END FUNCTION

' Ends the loop after this frame.
SUB PadClose
    gpgQuit = -1
END SUB

' The number of the frame, from 1.
FUNCTION PadFrame&
    PadFrame& = gpgFrame
END FUNCTION

' The size of the screen in characters.
FUNCTION PadCols&
    PadCols& = gpgCols
END FUNCTION

FUNCTION PadRows&
    PadRows& = gpgRows
END FUNCTION

' The colours: "blue" (the default, like QBasic), "dark", "light", "green"
' (a green screen), "mono", "amber", "ocean", "purple", "gray" or "contrast".
SUB PadTheme (theme AS STRING)
    gpUnstyle
    SELECT CASE LCASE$(theme)
        CASE "dark"
            gpSetTheme 7, 0, 0, 7, 15, 4, 15, 0, 11, 8, 7
        CASE "light"
            gpSetTheme 0, 7, 15, 1, 15, 1, 0, 3, 4, 8, 0
        CASE "green"
            gpSetTheme 10, 0, 0, 2, 0, 10, 10, 0, 15, 2, 2
        CASE "mono"
            gpSetTheme 7, 0, 0, 7, 0, 7, 15, 0, 15, 8, 7
        CASE "amber"
            gpSetTheme 14, 0, 0, 6, 15, 6, 14, 0, 15, 6, 6
        CASE "ocean"
            gpSetTheme 15, 3, 15, 1, 15, 4, 15, 1, 14, 7, 15
        CASE "purple"
            gpSetTheme 15, 5, 0, 7, 15, 1, 0, 7, 14, 7, 7
        CASE "gray"
            gpSetTheme 0, 7, 15, 0, 15, 1, 0, 3, 4, 8, 8
        CASE "contrast"
            gpSetTheme 15, 0, 15, 1, 0, 7, 14, 0, 14, 7, 15
        CASE ELSE
            gpSetTheme 15, 1, 0, 7, 15, 3, 0, 7, 14, 7, 7
    END SELECT
    gpRestyle
END SUB

' One colour of the theme, 0 to 15 (backs 0 to 7): what$ is "text", "back",
' "title", "titleback", "focus", "focusback", "field", "fieldback", "accent"
' "dim" (widgets that are off) or "frame".
SUB PadColor (what AS STRING, colour AS LONG)
    gpUnstyle
    gpSetColour what, colour
    gpRestyle
END SUB

SUB gpSetColour (what AS STRING, colour AS LONG)
    SELECT CASE LCASE$(what)
        CASE "text": gpgFg = colour AND 31
        CASE "back": gpgBg = colour AND 7
        CASE "title": gpgTitleFg = colour AND 31
        CASE "titleback": gpgTitleBg = colour AND 7
        CASE "focus": gpgFocusFg = colour AND 31
        CASE "focusback": gpgFocusBg = colour AND 7
        CASE "field": gpgFieldFg = colour AND 31
        CASE "fieldback": gpgFieldBg = colour AND 7
        CASE "accent": gpgAccent = colour AND 31
        CASE "dim": gpgDim = colour AND 31 ' what is off, and what is said in passing
        CASE "frame": gpgLine = colour AND 31
    END SELECT
END SUB

' -1 when the key was pressed in this frame and no widget used it. Names:
' F1 to F12, Esc, Enter, Tab, Space, Backspace, Del, Ins, Home, End, PgUp, PgDn,
' Up, Down, Left, Right, a character, or Ctrl+ a letter: PadKey("Ctrl+S"). Shift+
' may stand before a name: PadKey("Shift+F1"), PadKey("Ctrl+Shift+S").
FUNCTION PadKey% (keyName AS STRING)
    DIM code AS LONG, i AS LONG, n AS STRING, ctl AS LONG
    PadKey% = 0
    n = UCASE$(keyName)
    IF LEFT$(n, 5) = "CTRL+" THEN ctl = -1: n = MID$(n, 6)
    IF LEFT$(n, 6) = "SHIFT+" AND LEN(n) > 6 THEN
        IF gpgShift = 0 THEN EXIT FUNCTION
        n = MID$(n, 7)
    END IF
    code = gpKeyCode(n)
    IF code = 0 THEN EXIT FUNCTION
    ' Tab is taken out of the keys to move the focus: the program has it instead
    IF code = 9 AND ctl = 0 AND gpgTabMove <> 0 THEN gpgTabMove = 0: PadKey% = -1: EXIT FUNCTION
    IF ctl THEN
        IF NOT gpgCtrl THEN EXIT FUNCTION
        IF LEN(n) = 1 THEN
            FOR i = 1 TO gpgKeyN
                IF gpgKey(i) = ASC(n) - 64 OR gpgKey(i) = ASC(n) OR gpLatinKey(gpgKey(i)) = ASC(LCASE$(n)) THEN gpgKey(i) = 0: PadKey% = -1: EXIT FUNCTION
            NEXT
            EXIT FUNCTION
        END IF
    ELSEIF gpgCtrl AND LEN(n) = 1 THEN
        EXIT FUNCTION
    END IF
    FOR i = 1 TO gpgKeyN
        IF gpgKey(i) = code OR (LEN(n) = 1 AND gpgKey(i) = ASC(LCASE$(n))) OR gpIsTyped(gpgKey(i), keyName) THEN
            gpgKey(i) = 0: PadKey% = -1: EXIT FUNCTION
        END IF
    NEXT
END FUNCTION

' text in UTF-8, also when it is in code page 437: a letter such as é that is typed into
' a field with only English letters gives code page 437. For files, databases and other
' packages, which want UTF-8.
FUNCTION PadUtf8$ (text AS STRING)
    IF gpIsUtf8(text) THEN PadUtf8$ = text ELSE PadUtf8$ = gpUtf8$(text)
END FUNCTION

' The text on row of the screen now, as it was drawn, without the spaces at
' its end: for tests. With plain -1 the lines, blocks and arrows of code page 437
' become ASCII (+ - | # . * > < ^ v) and other letters ?, so the text can be printed
' anywhere. A letter that is not in code page 437 is CHR$(0).
FUNCTION PadScreenText$ (row AS LONG, OPTIONAL plain AS LONG = 0)
    DIM s AS STRING, c AS LONG, a AS LONG
    FOR c = 1 TO gpgCols
        a = SCREEN(row, c)
        IF plain <> 0 AND (a > 126 OR a = 0) THEN
            SELECT CASE a
                CASE 179, 186: a = 124
                CASE 196, 205: a = 45
                CASE 191, 192, 217, 218, 180, 195, 193, 194, 197: a = 43
                CASE 219: a = 35
                CASE 176, 177, 178: a = 46
                CASE 254: a = 42
                CASE ELSE: a = 63
            END SELECT
        ELSEIF plain <> 0 THEN
            ' the arrows of lists, trees and tables
            SELECT CASE a
                CASE 16: a = 62
                CASE 17: a = 60
                CASE 30: a = 94
                CASE 31: a = 118
            END SELECT
        END IF
        s = s + CHR$(a)
    NEXT
    PadScreenText$ = RTRIM$(s)
END FUNCTION

'-------------------------------------------------------------------------------
' Where things go
'-------------------------------------------------------------------------------

' The next widget at row, col; the ones after it go down from there.
SUB PadAt (row AS LONG, col AS LONG, OPTIONAL wide AS LONG = 0)
    gpgRow = row: gpgCol = col: gpgLeft = col: gpgSame = 0
    IF wide > 0 THEN gpgWidth = wide: gpgEdge = gpgCols
END SUB

' The next widget beside the last one, gap characters after it.
SUB PadSameLine (OPTIONAL gap AS LONG = 2)
    gpgSame = -1: gpgAtRow = gpgLastRow: gpgAtCol = gpgLastEnd + gap
END SUB

' Leaves lines empty lines.
SUB PadSkip (OPTIONAL lines AS LONG = 1)
    gpgRow = gpgRow + lines
END SUB

' A frame with title; the widgets after it go inside, until PadBoxEnd.
' height 0 makes it reach the foot of the screen.
SUB PadBox (title AS STRING, row AS LONG, col AS LONG, wide AS LONG, OPTIONAL height AS LONG = 0)
    DIM h AS LONG, w AS LONG
    h = height: IF h <= 0 THEN h = gpgRows - row
    w = wide: IF w < 2 THEN w = 2
    gpFrame row, col, w, h, title, gpgLine, gpgBg
    IF gpgBoxN < 8 THEN
        gpgBoxN = gpgBoxN + 1
        gpgBoxLeft(gpgBoxN) = gpgLeft: gpgBoxWidth(gpgBoxN) = gpgWidth
        gpgBoxBottom(gpgBoxN) = row + h: gpgBoxEdge(gpgBoxN) = gpgEdge
    END IF
    gpgRow = row + 1: gpgLeft = col + 2: gpgCol = gpgLeft: gpgWidth = w - 4: gpgSame = 0
    gpgEdge = col + w - 3
END SUB

' Ends the last PadBox: the next widget goes below it.
SUB PadBoxEnd
    IF gpgBoxN = 0 THEN EXIT SUB
    gpgRow = gpgBoxBottom(gpgBoxN): gpgLeft = gpgBoxLeft(gpgBoxN): gpgCol = gpgLeft: gpgWidth = gpgBoxWidth(gpgBoxN)
    gpgEdge = gpgBoxEdge(gpgBoxN)
    gpgBoxN = gpgBoxN - 1
END SUB

' Gives the next text box, list or table its own name, so that it remembers
' its caret and scroll apart from another one with the same caption.
SUB PadId (id AS STRING)
    gpgNextId = id
END SUB

' Colours for the widgets after it, until PadStyle "": "text:yellow,back:red" with the
' names of PadColor, and colours as PadColorOf knows them.
SUB PadStyle (style AS STRING)
    gpUnstyle
    gpgStyle = style
    gpRestyle
END SUB

' Whether the widgets after it can be used, until the next PadEnable or the end of the
' frame: with 0 they are shown dim, and neither the keyboard nor the mouse reaches
' them.
SUB PadEnable (enabled AS LONG)
    gpUnstyle
    gpgOff = (enabled = 0)
    gpRestyle
END SUB

' The number of a colour: of the theme ("text", "accent" and the other names of
' PadColor), by its name ("red", "light blue", "yellow") or in digits; -1 when there
' is none of that name.
FUNCTION PadColorOf% (colourName AS STRING)
    DIM n AS STRING, i AS LONG
    n = LCASE$(colourName)
    i = 1
    DO WHILE i <= LEN(n) ' "Light Blue" is "lightblue"
        IF MID$(n, i, 1) = " " THEN n = LEFT$(n, i - 1) + MID$(n, i + 1) ELSE i = i + 1
    LOOP
    SELECT CASE n
        CASE "text": PadColorOf% = gpgFg
        CASE "back": PadColorOf% = gpgBg
        CASE "title": PadColorOf% = gpgTitleFg
        CASE "titleback": PadColorOf% = gpgTitleBg
        CASE "focus": PadColorOf% = gpgFocusFg
        CASE "focusback": PadColorOf% = gpgFocusBg
        CASE "field": PadColorOf% = gpgFieldFg
        CASE "fieldback": PadColorOf% = gpgFieldBg
        CASE "accent": PadColorOf% = gpgAccent
        CASE "dim": PadColorOf% = gpgDim
        CASE "frame": PadColorOf% = gpgLine
        CASE "black": PadColorOf% = 0
        CASE "blue": PadColorOf% = 1
        CASE "green": PadColorOf% = 2
        CASE "cyan": PadColorOf% = 3
        CASE "red": PadColorOf% = 4
        CASE "magenta", "purple": PadColorOf% = 5
        CASE "brown": PadColorOf% = 6
        CASE "lightgray", "lightgrey": PadColorOf% = 7
        CASE "gray", "grey": PadColorOf% = 8
        CASE "lightblue": PadColorOf% = 9
        CASE "lightgreen": PadColorOf% = 10
        CASE "lightcyan": PadColorOf% = 11
        CASE "lightred": PadColorOf% = 12
        CASE "lightmagenta", "pink": PadColorOf% = 13
        CASE "yellow": PadColorOf% = 14
        CASE "white": PadColorOf% = 15
        CASE ELSE
            PadColorOf% = -1
            IF LEN(n) > 0 AND LEN(n) < 3 THEN IF n = LTRIM$(STR$(VAL(n))) AND VAL(n) < 16 THEN PadColorOf% = VAL(n)
    END SELECT
END FUNCTION

' The names of the themes, for a PadSelect: "blue|dark|light|...".
FUNCTION PadThemes$
    PadThemes$ = "blue|dark|light|green|mono|amber|ocean|purple|gray|contrast"
END FUNCTION

' The words that glyphpad itself says (OK, Cancel, Next, the months): "en", the
' default, or "th". With "th" dates have the Buddhist year.
SUB PadLanguage (language AS STRING)
    gpgThai = (LCASE$(LEFT$(language, 2)) = "th")
END SUB

'-------------------------------------------------------------------------------
' Text
'-------------------------------------------------------------------------------

' A line of text.
SUB PadLabel (text AS STRING)
    DIM r AS LONG, c AS LONG
    gpPlace gpCells(text), 1, r, c
    gpPut r, c, text, gpgFg, gpgBg
END SUB

' A heading in the accent colour, with a line under it.
SUB PadHeading (text AS STRING)
    DIM r AS LONG, c AS LONG
    gpPlace gpgWidth, 2, r, c
    gpPut r, c, text, gpgAccent, gpgBg
    gpPut r + 1, c, STRING$(gpCells(text), 196), gpgLine, gpgBg
END SUB

' text at row, col, in colours of your own (-1 keeps the theme's).
SUB PadText (row AS LONG, col AS LONG, text AS STRING, OPTIONAL fg AS LONG = -1, OPTIONAL bg AS LONG = -1)
    DIM f AS LONG, b AS LONG
    f = fg: IF f < 0 THEN f = gpgFg
    b = bg: IF b < 0 THEN b = gpgBg
    gpPut row, col, text, f, b
END SUB

' A line on the foot of the screen: "F1 Help|F10 Menu|Esc Quit" puts the parts
' apart.
SUB PadStatus (text AS STRING)
    gpgStatus = text
END SUB

' Text of any length, cut at spaces into lines that fit.
SUB PadParagraph (text AS STRING, OPTIONAL wide AS LONG = 0)
    DIM w AS LONG, n AS LONG, i AS LONG, r AS LONG, c AS LONG
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 1 THEN w = 1
    REDIM lines(1 TO 50) AS STRING
    gpWrap text, w, lines(), n
    DO WHILE n = UBOUND(lines) ' there may be more
        REDIM lines(1 TO n * 4) AS STRING
        gpWrap text, w, lines(), n
    LOOP
    gpPlace w, n, r, c
    FOR i = 1 TO n
        gpPut r + i - 1, c, lines(i), gpgFg, gpgBg
    NEXT
END SUB

' A line across, with a text in it or none.
SUB PadRule (OPTIONAL text AS STRING = "")
    DIM w AS LONG, r AS LONG, c AS LONG
    w = gpRoom: IF w < 1 THEN EXIT SUB
    gpPlace w, 1, r, c
    gpPut r, c, STRING$(w, 196), gpgLine, gpgBg
    IF text <> "" THEN gpPut r, c + 2, " " + gpLeft$(text, w - 6) + " ", gpgAccent, gpgBg
END SUB

' A sign that turns, and a text: something is going on.
SUB PadSpinner (text AS STRING)
    DIM r AS LONG, c AS LONG
    gpPlace gpCells(text) + 2, 1, r, c
    gpPut r, c, MID$("|/-\", (gpgTick \ 6) MOD 4 + 1, 1), gpgAccent, gpgBg
    gpPut r, c + 2, text, gpgFg, gpgBg
END SUB

' Shows text on the status line while the widget just drawn has the keyboard.
SUB PadHint (text AS STRING)
    IF PadFocused THEN gpgHint = text
END SUB

' A line across the foot of the screen with the keys of every PadShortcut, made by
' glyphpad. A PadStatus of the program comes before it.
SUB PadHelpLine
    gpgHelpLine = -1
END SUB

' A message in the corner for some seconds, while the program goes on: kind$ is
' "info", "good", "warn" or "error". The last five are shown.
SUB PadToast (text AS STRING, OPTIONAL seconds AS DOUBLE = 3, OPTIONAL kind AS STRING = "info")
    DIM i AS LONG
    IF gpgToastN = 5 THEN
        FOR i = 1 TO 4: gpMoveToast i + 1, i: NEXT
        gpgToastN = 4
    END IF
    gpgToastN = gpgToastN + 1
    gpgtText(gpgToastN) = text: gpgtKind(gpgToastN) = LCASE$(kind)
    gpgtFrom(gpgToastN) = TIMER(.001): gpgtLong(gpgToastN) = seconds
END SUB

'-------------------------------------------------------------------------------
' Buttons and choices
'-------------------------------------------------------------------------------

' A button: -1 when it is clicked, or Enter or Space is pressed on it.
FUNCTION PadButton% (caption AS STRING)
    DIM r AS LONG, c AS LONG, f AS LONG, t AS STRING, w AS LONG
    t = "< " + caption + " >": w = gpCells(t)
    gpPlace w, 1, r, c
    f = gpFocusable(gpKey$("button", caption), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        gpPut r, c, t, gpgFocusFg, gpgFocusBg
        IF gpTake(13) OR gpTake(32) THEN gpgChanged = -1
    ELSE
        gpPut r, c, t, gpgFg, gpgBg
    END IF
    IF gpClicked(r, c, w, 1) THEN gpgChanged = -1
    gpgEntered = gpgChanged
    PadButton% = gpgChanged
END FUNCTION

' A box to tick: gives back value, changed when it is clicked or Space or
' Enter is pressed on it (-1 ticked, 0 not).
FUNCTION PadCheck% (caption AS STRING, value AS LONG)
    DIM r AS LONG, c AS LONG, f AS LONG, t AS STRING, v AS LONG, w AS LONG
    v = value: w = gpCells(caption) + 4
    gpPlace w, 1, r, c
    f = gpFocusable(gpKey$("check", caption), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(32) OR gpTake(13) THEN gpgChanged = -1
    END IF
    IF gpClicked(r, c, w, 1) THEN gpgChanged = -1
    IF gpgChanged THEN v = NOT (v <> 0)
    IF v THEN t = "[X] " ELSE t = "[ ] "
    gpDrawChoice r, c, t, caption, f
    PadCheck% = v
END FUNCTION

' One choice of several: value is the chosen one, mine the number of this
' one, 32767 at most. Gives back value, or mine when this one is chosen.
FUNCTION PadRadio% (caption AS STRING, value AS LONG, mine AS LONG)
    DIM r AS LONG, c AS LONG, f AS LONG, t AS STRING, v AS LONG, w AS LONG
    v = value: w = gpCells(caption) + 4
    gpPlace w, 1, r, c
    f = gpFocusable(gpKey$("radio", caption), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(32) OR gpTake(13) THEN
            IF v <> mine THEN gpgChanged = -1
            v = mine
        END IF
    END IF
    IF gpClicked(r, c, w, 1) THEN
        IF v <> mine THEN gpgChanged = -1
        v = mine
    END IF
    IF v = mine THEN t = "(" + CHR$(254) + ") " ELSE t = "( ) "
    gpDrawChoice r, c, t, caption, f
    PadRadio% = v
END FUNCTION

'-------------------------------------------------------------------------------
' Input
'-------------------------------------------------------------------------------

' A line of text to change, wide characters wide, after caption (none when
' caption is ""). Gives back the text. With the focus: characters, Backspace,
' Del, Left, Right, Home, End; Enter makes PadEntered -1. Ctrl+V pastes, when the
' program does not use that key itself.
FUNCTION PadInput$ (caption AS STRING, text AS STRING, OPTIONAL wide AS LONG = 20)
    DIM r AS LONG, c AS LONG, f AS LONG, slot AS LONG, id AS STRING, lw AS LONG
    IF caption <> "" THEN lw = gpCells(caption) + 2
    gpPlace lw + wide + 2, 1, r, c
    id = gpKey$("input", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c + lw, wide + 2, 1)
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    PadInput$ = gpField$(text, slot, r, c + lw, wide, f, 0, "")
END FUNCTION

' A bar that fills as fraction goes from 0 to 1, with the per cent after it.
' A fraction below 0 shows a moving block: busy, nobody knows how long.
SUB PadProgress (fraction AS SINGLE, OPTIONAL wide AS LONG = 30)
    DIM r AS LONG, c AS LONG, n AS LONG, p AS LONG, t AS STRING, part AS SINGLE, w AS LONG
    w = wide: IF w < 1 THEN w = 1
    gpPlace w + 7, 1, r, c
    IF fraction < 0 THEN
        p = gpgFrame MOD (w + 4) - 2
        t = SPACE$(w)
        FOR n = p TO p + 3
            IF n >= 1 AND n <= w THEN MID$(t, n, 1) = CHR$(219)
        NEXT
        gpPut r, c, t, gpgAccent, gpgFieldBg
        EXIT SUB
    END IF
    part = fraction: IF part > 1 THEN part = 1
    n = INT(part * w + 0.5)
    ' one after the other: 219 and 176 together are a letter in UTF-8
    gpPut r, c, STRING$(n, 219), gpgAccent, gpgBg
    gpPut r, c + n, STRING$(w - n, 176), gpgAccent, gpgBg
    gpPut r, c + w + 1, RIGHT$("   " + LTRIM$(STR$(INT(part * 100 + 0.5))), 3) + "%", gpgFg, gpgBg
END SUB

' As PadInput, with a star for every letter.
FUNCTION PadPassword$ (caption AS STRING, text AS STRING, OPTIONAL wide AS LONG = 20)
    DIM r AS LONG, c AS LONG, f AS LONG, slot AS LONG, id AS STRING, lw AS LONG
    IF caption <> "" THEN lw = gpCells(caption) + 2
    gpPlace lw + wide + 2, 1, r, c
    id = gpKey$("password", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c + lw, wide + 2, 1)
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    PadPassword$ = gpField$(text, slot, r, c + lw, wide, f, -1, "")
END FUNCTION

'-------------------------------------------------------------------------------
' Lists and tables
'-------------------------------------------------------------------------------

' A list of count items (from items$(0) or items$(1), whichever lbound the
' array has), height lines high: gives back the index of the chosen one, or
' -1 when none is; it is 32767 at most. Up, Down, PgUp, PgDn, Home, End, the
' wheel and the mouse choose; Enter or a double press makes PadEntered -1.
FUNCTION PadList% (items() AS STRING, count AS LONG, index AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, w AS LONG, lb AS LONG, slot AS LONG, i AS LONG, k AS LONG
    DIM cur AS LONG, t AS STRING, fg AS LONG, bg AS LONG, last AS LONG, id AS STRING
    lb = LBOUND(items)
    ' what an INTEGER cannot give back cannot be chosen
    last = count: IF lb + last - 1 > 32767 THEN last = 32768 - lb
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 6 THEN w = 6
    gpPlace w, height, r, c
    id = gpListKey$("list")
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height)
    cur = index - lb + 1 ' 1-based, 0 none
    IF cur < 0 OR cur > last THEN cur = 0
    cur = gpPickRow(slot, f, r, c, w, height, count, last, cur, k)
    FOR i = 1 TO height
        k = gpgsScroll(slot) + i
        t = "": IF k <= count THEN t = " " + items(lb + k - 1)
        gpRowColours (k = cur), f, fg, bg
        gpPut r + i - 1, c, gpFit$(t, w, 0), fg, bg
    NEXT
    gpListBar slot, r, c + w - 1, height
    IF cur = 0 THEN PadList% = -1 ELSE PadList% = lb + cur - 1
END FUNCTION

' A table of count rows: columns$ names the columns, "Name|Price:8>|Qty:5>"
' (:8 a width, > lined up on the right). cells$(row, column) from 1 holds the
' text. Gives back the chosen row (1 to count, 32767 at most), or 0; keys as
' PadList.
FUNCTION PadTable% (columns AS STRING, cells() AS STRING, count AS LONG, row AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, w AS LONG, slot AS LONG, i AS LONG, j AS LONG, k AS LONG, x AS LONG, last AS LONG, id AS STRING
    DIM cur AS LONG, fg AS LONG, bg AS LONG, cell AS STRING
    DIM nc AS LONG, cw(1 TO 16) AS LONG, ca(1 TO 16) AS LONG, ch(1 TO 16) AS STRING
    w = wide: IF w <= 0 THEN w = gpRoom
    gpColumns columns, w, nc, cw(), ca(), ch()
    gpPlace w, height + 1, r, c
    id = gpKey$("table", columns)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height + 1)
    last = count: IF last > 32767 THEN last = 32767
    cur = row: IF cur < 0 OR cur > last THEN cur = 0
    cur = gpPickRow(slot, f, r + 1, c, w, height, count, last, cur, k)
    ' the header is row 0. Each cell is drawn alone: one may be code page 437 and
    ' the one beside it UTF-8
    FOR i = 0 TO height
        k = gpgsScroll(slot) + i
        gpRowColours (k = cur), f, fg, bg
        IF i = 0 THEN fg = gpgTitleFg: bg = gpgTitleBg
        gpPut r + i, c, SPACE$(w), fg, bg
        x = 1
        FOR j = 1 TO nc
            cell = ""
            IF i = 0 THEN
                cell = ch(j)
            ELSEIF k <= count AND j <= UBOUND(cells, 2) THEN
                cell = cells(k, j)
            END IF
            IF x < w THEN gpPut r + i, c + x, gpLeft$(gpFit$(cell, cw(j), ca(j)), w - x), fg, bg
            x = x + cw(j) + 1
        NEXT
    NEXT
    gpListBar slot, r + 1, c + w - 1, height
    PadTable% = cur
END FUNCTION

'-------------------------------------------------------------------------------
' The menu bar
'-------------------------------------------------------------------------------

' A menu bar on the second line: "File:New,Open,-,Quit|Help:About" (- is a
' line between). Gives "File:Open" in the frame in which that line is chosen,
' else "". F10 or Alt opens it; the arrows, Enter and Esc work in it, and the
' mouse. Call it first in the loop, so that it takes the keys while it is open.
FUNCTION PadMenu$ (spec AS STRING)
    DIM i AS LONG, k AS LONG, n AS LONG, x AS LONG, pick AS STRING
    DIM lines AS LONG, ln AS STRING, w AS LONG, top AS LONG, hit AS LONG
    PadMenu$ = ""
    gpgMenuSeen = -1
    gpMenuTake spec
    n = gpgMenuN: IF gpgMenuOpen > n THEN gpgMenuOpen = 0
    IF gpgRow < 3 THEN gpgRow = 3
    ' open and close it
    IF gpgShift <> 0 AND gpgContextWas <> 0 THEN k = 0 ELSE k = gpTake(17408) ' Shift+F10 opens a PadContext
    IF k OR gpTake(100308) THEN
        IF gpgMenuOpen THEN gpgMenuOpen = 0 ELSE gpgMenuOpen = 1: gpgMenuLine = gpMenuStep(1, 0, 1)
    END IF
    IF gpgClick AND gpgMy = 2 THEN
        hit = gpMenuAt(gpgMx)
        IF hit THEN
            IF gpgMenuOpen = hit THEN gpgMenuOpen = 0 ELSE gpgMenuOpen = hit: gpgMenuLine = gpMenuStep(hit, 0, 1)
            gpgClick = 0
        END IF
    END IF
    IF gpgMenuOpen THEN IF gpTake(27) THEN gpgMenuOpen = 0
    IF gpgMenuOpen THEN
        IF gpTake(19200) THEN gpgMenuOpen = gpgMenuOpen - 1: IF gpgMenuOpen < 1 THEN gpgMenuOpen = n
        IF gpTake(19712) THEN gpgMenuOpen = gpgMenuOpen + 1: IF gpgMenuOpen > n THEN gpgMenuOpen = 1
        lines = gpgmCount(gpgMenuOpen)
        ' of another menu the same line, or the next one that can be chosen
        IF gpgMenuLine > lines THEN gpgMenuLine = 0
        IF gpgMenuLine = 0 OR gpMenuPart$(gpgmLines(gpgMenuOpen), gpgMenuLine, ",") = "-" THEN gpgMenuLine = gpMenuStep(gpgMenuOpen, gpgMenuLine, 1)
        IF gpTake(18432) THEN gpgMenuLine = gpMenuStep(gpgMenuOpen, gpgMenuLine, -1)
        IF gpTake(20480) THEN gpgMenuLine = gpMenuStep(gpgMenuOpen, gpgMenuLine, 1)
        IF gpTake(13) AND gpgMenuLine > 0 THEN pick = gpgmTitle(gpgMenuOpen) + ":" + gpMenuPart$(gpgmLines(gpgMenuOpen), gpgMenuLine, ",")
        ' the mouse on the open menu
        IF gpgClick THEN
            x = gpMenuLeft: w = gpgmWidth(gpgMenuOpen)
            top = 3
            IF gpgMx >= x AND gpgMx < x + w + 2 AND gpgMy > top AND gpgMy <= top + lines THEN
                ln = gpMenuPart$(gpgmLines(gpgMenuOpen), gpgMy - top, ",")
                IF ln <> "-" THEN pick = gpgmTitle(gpgMenuOpen) + ":" + ln
            END IF
            gpgClick = 0
            IF pick = "" THEN gpgMenuOpen = 0
        END IF
        ' keys and the wheel do not reach the widgets while the menu is open
        FOR i = 1 TO gpgKeyN
            IF gpgKey(i) <> 27 THEN gpgKey(i) = 0
        NEXT
        gpgTabMove = 0: gpgWheel = 0
    END IF
    IF pick <> "" THEN gpgMenuOpen = 0: PadMenu$ = pick
    ' the bar, and the open menu (drawn again over the widgets at the end of the frame)
    gpPut 2, 1, SPACE$(gpgCols), gpgTitleFg, gpgTitleBg
    FOR i = 1 TO n
        x = gpgmX(i)
        IF gpgMenuOpen = i THEN
            gpPut 2, x, " " + gpgmTitle(i) + " ", gpgFocusFg, gpgFocusBg
        ELSE
            gpPut 2, x, " " + gpgmTitle(i) + " ", gpgTitleFg, gpgTitleBg
        END IF
    NEXT
    IF gpgMenuOpen THEN gpDrawMenu
END FUNCTION

' As PadKey, with a text that says what the key does: PadHelpLine, PadKeyHelp and
' PadPalette show it. keyName "" is a command without a key, for the palette only.
'   IF PadShortcut("Ctrl+S", "Save") THEN ...
FUNCTION PadShortcut% (keyName AS STRING, text AS STRING)
    IF gpgDeep = 0 AND gpgShortN < 60 THEN
        gpgShortN = gpgShortN + 1
        gpghKey(gpgShortN) = keyName: gpghText(gpgShortN) = text
    END IF
    IF keyName <> "" THEN PadShortcut% = PadKey(keyName)
    IF gpgFire <> "" AND gpgFire = text THEN gpgFire = "": PadShortcut% = -1
END FUNCTION

'-------------------------------------------------------------------------------
' Dialogs
'-------------------------------------------------------------------------------

' A message in a box in the middle of the screen, until Enter, Esc, Space
' or a click on its button.
SUB PadMessage (title AS STRING, text AS STRING)
    DIM b AS LONG
    b = PadAsk(title, text, gpWord$("OK"))
END SUB

' A question with buttons, "Yes|No|Cancel": gives the number of the button
' chosen (from 1), or 0 for Esc. Left, Right, Tab and Shift+Tab move between them;
' Enter or Space chooses. The first letter of a button chooses it at once; when
' several start with it, it moves to the next of them. Text that is longer than the
' screen ends in "...".
FUNCTION PadAsk% (title AS STRING, text AS STRING, buttons AS STRING)
    DIM nb AS LONG, bt(1 TO 8) AS STRING, bx(1 TO 8) AS LONG, p AS LONG, q AS LONG
    DIM nl AS LONG, w AS LONG, h AS LONG, r AS LONG, c AS LONG
    DIM i AS LONG, k AS LONG, sel AS LONG, done AS LONG, bw AS LONG, x AS LONG, letter AS STRING
    DIM behind AS LONG, clip1 AS LONG, clip2 AS LONG, clip3 AS LONG, clip4 AS LONG, wasOff AS LONG
    ' the buttons and the lines of text
    p = 1
    DO WHILE p <= LEN(buttons) + 1 AND nb < 8
        q = INSTR(p, buttons, "|"): IF q = 0 THEN q = LEN(buttons) + 1
        nb = nb + 1: bt(nb) = MID$(buttons, p, q - p): bw = bw + gpCells(bt(nb)) + 6
        p = q + 1
    LOOP
    REDIM lines(1 TO gpgRows - 5) AS STRING
    gpWrap text, gpgCols - 12, lines(), nl
    w = gpCells(title) + 4: IF bw + 2 > w THEN w = bw + 2
    FOR i = 1 TO nl
        IF gpCells(lines(i)) + 4 > w THEN w = gpCells(lines(i)) + 4
    NEXT
    h = nl + 5
    r = (gpgRows - h) \ 2 + 1: c = (gpgCols - w) \ 2 + 1
    sel = 1
    ' page 1 is this frame so far, page 101 the last whole one: that is seen behind the box
    PCOPY 0, 1
    IF gpgShown THEN behind = 101 ELSE behind = 1
    clip1 = gpgClipTop: clip2 = gpgClipBottom: clip3 = gpgClipLeft: clip4 = gpgClipRight: gpClipAll
    wasOff = gpgOff: gpgOff = 0: gpgAwake = -1
    DO
        PCOPY behind, 0
        gpFrame r, c, w, h, title, gpgTitleFg, gpgTitleBg
        FOR i = 1 TO h - 2
            gpPut r + i, c + 1, SPACE$(w - 2), gpgTitleFg, gpgTitleBg
        NEXT
        FOR i = 1 TO nl
            gpPut r + 1 + i, c + 2, lines(i), gpgTitleFg, gpgTitleBg
        NEXT
        x = c + (w - bw) \ 2 + 1
        FOR i = 1 TO nb
            bx(i) = x
            IF i = sel THEN
                gpPut r + h - 2, x, "< " + bt(i) + " >", gpgFocusFg, gpgFocusBg
            ELSE
                gpPut r + h - 2, x, "< " + bt(i) + " >", gpgTitleFg, gpgTitleBg
            END IF
            x = x + gpCells(bt(i)) + 6
        NEXT
        gpShow
        _LIMIT 60
        IF _EXIT THEN gpgQuit = -1: sel = 0: EXIT DO
        gpRead
        sel = (sel - 1 + gpgTabMove + nb) MOD nb + 1
        FOR i = 1 TO gpgKeyN
            k = gpgKey(i)
            SELECT CASE k
                CASE 13, 32: done = -1
                CASE 27: sel = 0: done = -1
                CASE 19200: sel = sel - 1: IF sel < 1 THEN sel = nb
                CASE 19712: sel = sel + 1: IF sel > nb THEN sel = 1
                CASE 65 TO 90, 97 TO 122, IS > gpgUnicode
                    letter = UCASE$(gpTyped$(k))
                    p = sel: q = 0
                    DO ' the button after this one that starts with it, and how many do
                        p = p MOD nb + 1
                        IF UCASE$(LEFT$(bt(p), LEN(letter))) = letter THEN
                            q = q + 1
                            IF q = 1 THEN x = p
                        END IF
                    LOOP UNTIL p = sel
                    IF q > 0 THEN sel = x
                    IF q = 1 THEN done = -1
            END SELECT
            IF done THEN EXIT FOR
        NEXT
        IF gpgClick AND gpgMy = r + h - 2 THEN
            FOR i = 1 TO nb
                IF gpgMx >= bx(i) AND gpgMx < bx(i) + gpCells(bt(i)) + 4 THEN sel = i: done = -1
            NEXT
        END IF
    LOOP UNTIL done
    PCOPY 1, 0
    gpgClipTop = clip1: gpgClipBottom = clip2: gpgClipLeft = clip3: gpgClipRight = clip4: gpgOff = wasOff
    gpgKeyN = 0: gpgClick = 0: gpgTabMove = 0: gpgWheel = 0: gpgRight = 0
    PadAsk% = sel
END FUNCTION

'-------------------------------------------------------------------------------
' About the widget just drawn
'-------------------------------------------------------------------------------

' -1 when the widget just drawn changed its value in this frame.
FUNCTION PadChanged%
    PadChanged% = gpgChanged
END FUNCTION

' -1 when Enter was pressed on the widget just drawn (or a list row was
' pressed twice).
FUNCTION PadEntered%
    PadEntered% = gpgEntered
END FUNCTION

' -1 when the widget just drawn has the keyboard.
FUNCTION PadFocused%
    PadFocused% = (gpgLastN = gpgFocus AND gpgLastN > 0)
END FUNCTION

' Gives the keyboard to the widget just drawn.
SUB PadFocus
    IF gpgLastN > 0 THEN gpSetFocus gpgLastN
END SUB

'-------------------------------------------------------------------------------
' The module's own
'-------------------------------------------------------------------------------

SUB gpSetTheme (fg AS LONG, bg AS LONG, tfg AS LONG, tbg AS LONG, ffg AS LONG, fbg AS LONG, dfg AS LONG, dbg AS LONG, acc AS LONG, dm AS LONG, ln AS LONG)
    gpgFg = fg: gpgBg = bg: gpgTitleFg = tfg: gpgTitleBg = tbg
    gpgFocusFg = ffg: gpgFocusBg = fbg: gpgFieldFg = dfg: gpgFieldBg = dbg
    gpgAccent = acc: gpgDim = dm: gpgLine = ln
END SUB

' Takes the keys and the mouse presses that came since the last frame into
' the queue, and hands this frame ONE of them: a slow frame never mixes keys
' up, and the focus that Tab moves is in place before the next key. The mouse
' position and the button that is held are kept up to date every frame.
SUB gpRead
    DIM k AS LONG, wasDown AS LONG, kind AS LONG
    gpgKeyN = 0: gpgClick = 0: gpgWheel = 0: gpgRight = 0
    DO
        k = _KEYHIT
        SELECT CASE k
            CASE 0
            CASE 100304, 100303: gpgShiftNow = -1
            CASE -100304, -100303: gpgShiftNow = 0
            CASE 100306, 100305: gpgCtrlNow = -1
            CASE -100306, -100305: gpgCtrlNow = 0
            CASE IS > 0: gpPush 1, k, 0, 0
        END SELECT
    LOOP UNTIL k = 0
    DO WHILE _MOUSEINPUT
        IF _MOUSEWHEEL THEN gpPush 3, _MOUSEWHEEL, _MOUSEX, _MOUSEY
        wasDown = gpgDown
        gpgDown = _MOUSEBUTTON(1)
        IF gpgDown AND NOT wasDown THEN gpPush 2, 1, _MOUSEX, _MOUSEY
        wasDown = gpgRightDown
        gpgRightDown = _MOUSEBUTTON(2)
        IF gpgRightDown AND NOT wasDown THEN gpPush 4, 1, _MOUSEX, _MOUSEY
    LOOP
    IF gpgDown = 0 THEN gpgDrag = ""
    gpgMx = _MOUSEX: gpgMy = _MOUSEY
    ' this frame's event
    gpgShift = gpgShiftNow: gpgCtrl = gpgCtrlNow: gpgEvTime = TIMER(.001)
    IF gpgQN > 0 THEN
        gpgAwake = -1
        kind = gpgQKind(1)
        gpgShift = gpgQShift(1): gpgCtrl = gpgQCtrl(1): gpgEvTime = gpgQTime(1)
        SELECT CASE kind
            CASE 1: gpgKeyN = 1: gpgKey(1) = gpgQCode(1)
            CASE 2: gpgClick = -1: gpgMx = gpgQX(1): gpgMy = gpgQY(1)
            CASE 3: gpgWheel = gpgQCode(1): gpgMx = gpgQX(1): gpgMy = gpgQY(1)
            CASE 4: gpgRight = -1: gpgMx = gpgQX(1): gpgMy = gpgQY(1)
        END SELECT
        FOR k = 1 TO gpgQN - 1
            gpgQKind(k) = gpgQKind(k + 1): gpgQCode(k) = gpgQCode(k + 1)
            gpgQX(k) = gpgQX(k + 1): gpgQY(k) = gpgQY(k + 1)
            gpgQShift(k) = gpgQShift(k + 1): gpgQCtrl(k) = gpgQCtrl(k + 1): gpgQTime(k) = gpgQTime(k + 1)
        NEXT
        gpgQN = gpgQN - 1
    END IF
    ' Tab and Shift+Tab move the focus; widgets do not take them
    gpgTabMove = 0
    IF gpgKeyN = 1 AND gpgKey(1) = 9 THEN
        IF gpgShift THEN gpgTabMove = -1 ELSE gpgTabMove = 1
        gpgKey(1) = 0
    END IF
END SUB

' Puts an event at the end of the queue: kind 1 a key (code), 2 a press of
' the mouse at x, y, 3 the wheel (code is how far), 4 a press of the right button.
' A full queue drops it.
SUB gpPush (kind AS LONG, code AS LONG, x AS LONG, y AS LONG)
    IF gpgQN >= gpgMaxQueue THEN EXIT SUB
    gpgQN = gpgQN + 1
    gpgQKind(gpgQN) = kind: gpgQCode(gpgQN) = code: gpgQX(gpgQN) = x: gpgQY(gpgQN) = y
    gpgQShift(gpgQN) = gpgShiftNow: gpgQCtrl(gpgQN) = gpgCtrlNow: gpgQTime(gpgQN) = TIMER(.001)
END SUB

' The start of a frame: the screen, the title, where widgets go.
SUB gpBegin
    gpNoStyle
    gpClipAll
    COLOR gpgFg, gpgBg
    CLS
    gpPut 1, 1, SPACE$(gpgCols), gpgTitleFg, gpgTitleBg
    gpPut 1, (gpgCols - gpCells(gpgTitle)) \ 2 + 1, gpgTitle, gpgTitleFg, gpgTitleBg
    gpgRow = 3: gpgLeft = 3: gpgCol = 3: gpgWidth = gpgCols - 4: gpgSame = 0: gpgEdge = gpgCols - 2
    gpgLastRow = 3: gpgLastEnd = 3: gpgBoxN = 0: gpgColN = 0: gpgAreaN = 0
    gpgN = 0: gpgLastN = 0: gpgStatus = "": gpgLists = 0: gpgMenuSeen = 0
    gpFresh
    gpgContextWas = gpgContext: gpgContext = 0: gpgHelpLine = 0: gpgShortN = 0
END SUB

' The end of a frame: focus moves, the menu that is open, the status line,
' and the frame is shown.
SUB gpFinish
    DIM i AS LONG, k AS LONG
    gpNoStyle
    gpClipAll
    gpAskPaste
    gpgFocusGone = (gpgN > 0 AND gpgFocusSeen < gpgFocusNth)
    IF gpgFocus > 0 AND gpgFocusSeen < gpgFocusNth THEN gpSetFocus gpgFocus
    IF gpgN > 0 AND gpgFocus = 0 THEN
        ' the widget with the focus is gone: the one in its place has it, and gets the
        ' key of this frame
        IF gpgFocusWas < 1 OR gpgFocusWas > gpgN THEN gpgFocusWas = 1
        gpSetFocus gpgFocusWas
        IF gpgKeyN = 1 AND gpgTabMove = 0 THEN IF gpgKey(1) THEN gpAgain
    END IF
    ' arrows that no widget used move the focus
    FOR i = 1 TO gpgKeyN
        k = gpgKey(i)
        IF k = 20480 THEN gpgTabMove = gpgTabMove + 1
        IF k = 18432 THEN gpgTabMove = gpgTabMove - 1
    NEXT
    IF gpgN > 0 THEN
        IF gpgTabMove THEN gpSetFocus ((gpgFocus - 1 + gpgTabMove) MOD gpgN + gpgN) MOD gpgN + 1
        gpgFocusWas = gpgFocus
    END IF
    gpgTabMove = 0
    IF gpgMenuSeen = 0 OR gpgMenuOpen > gpgMenuN THEN gpgMenuOpen = 0 ' this page has no menu
    IF gpgMenuOpen THEN gpDrawMenu
    IF gpgPopSeen = 0 THEN gpgPopKey = "" ' whose list was open is not there any more
    IF gpgDeep = 0 THEN gpKeepShortcuts
    IF gpgHint <> "" THEN gpgStatus = gpgHint
    IF gpgStatus <> "" THEN gpDrawStatus
    gpDrawLayer
    IF gpgDeep = 0 THEN gpDrawToasts
    PCOPY 0, 101: gpgShown = -1 ' for the back of a dialog
    gpShow
END SUB

' Where the next widget goes, w x h: row and col back; the flow goes on below.
SUB gpPlace (w AS LONG, h AS LONG, r AS LONG, c AS LONG)
    IF gpgSame THEN
        r = gpgAtRow: c = gpgAtCol: gpgSame = 0
    ELSE
        r = gpgRow: c = gpgCol
    END IF
    gpgLastRow = r: gpgLastEnd = c + w: gpgLastCol = c: gpgLastW = w: gpgLastH = h
    IF r + h > gpgRow THEN gpgRow = r + h
    gpgCol = gpgLeft
END SUB

' How wide a list or table without a width is: down to the end of its column, and not
' over the edge of the box or the screen.
FUNCTION gpRoom&
    DIM c AS LONG, w AS LONG
    c = gpgCol
    IF gpgSame THEN c = gpgAtCol
    w = gpgWidth - (c - gpgLeft)
    IF c + w - 1 > gpgEdge THEN w = gpgEdge - c + 1
    gpRoom& = w
END FUNCTION

' A widget that takes the focus at r, c, w x h: -1 when it has it. A click on
' it gives it the focus.
FUNCTION gpFocusable% (id AS STRING, r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG
    IF gpgOff THEN gpgLastN = 0: EXIT FUNCTION
    gpgN = gpgN + 1: gpgLastN = gpgN
    IF gpgKeyBase + gpgN > UBOUND(gpgnKey) THEN REDIM _PRESERVE gpgnKey(1 TO (gpgKeyBase + gpgN) * 2) AS STRING
    gpgnKey(gpgKeyBase + gpgN) = id
    IF gpgFocusKey = "" THEN
        IF gpgN = gpgFocusWas THEN gpSetFocus gpgN ' the first frame
    ELSEIF id = gpgFocusKey THEN
        gpgFocusSeen = gpgFocusSeen + 1
        IF gpgFocusSeen = gpgFocusNth THEN gpgFocus = gpgN
    ELSEIF gpgFocusGone <> 0 AND gpgFocus = 0 AND gpgN = gpgFocusWas AND LEFT$(id, INSTR(id, CHR$(0))) = LEFT$(gpgFocusKey, INSTR(gpgFocusKey, CHR$(0))) THEN
        ' one of the same kind in its place, with a caption that is another one in every
        ' frame: a button that says the time. It has the focus unless the old one still
        ' comes. The first time only gpFinish knows that the old one is gone
        gpgFocus = gpgN
    END IF
    IF gpPointed(r, c, w, h) THEN gpSetFocus gpgN
    IF gpgFocus = gpgN THEN
        FOR i = 1 TO gpgAreaN ' the scroll areas show it
            gpgaHas(i) = -1: gpgaSeeRow(i) = r: gpgaSeeH(i) = h
        NEXT
    END IF
    gpFocusable% = (gpgFocus = gpgN AND gpgMenuOpen = 0)
END FUNCTION

' Gives the focus to widget n of this frame.
SUB gpSetFocus (n AS LONG)
    DIM i AS LONG
    gpgFocus = n: gpgFocusKey = gpgnKey(gpgKeyBase + n): gpgFocusNth = 0: gpgFocusSeen = 0
    FOR i = 1 TO gpgN
        IF gpgnKey(gpgKeyBase + i) = gpgFocusKey THEN
            gpgFocusSeen = gpgFocusSeen + 1
            IF i <= n THEN gpgFocusNth = gpgFocusNth + 1
        END IF
    NEXT
END SUB

' Puts the key of this frame before those that wait: the next frame has it again.
SUB gpAgain
    DIM k AS LONG
    IF gpgQN >= gpgMaxQueue THEN EXIT SUB
    FOR k = gpgQN TO 1 STEP -1
        gpgQKind(k + 1) = gpgQKind(k): gpgQCode(k + 1) = gpgQCode(k)
        gpgQX(k + 1) = gpgQX(k): gpgQY(k + 1) = gpgQY(k)
        gpgQShift(k + 1) = gpgQShift(k): gpgQCtrl(k + 1) = gpgQCtrl(k): gpgQTime(k + 1) = gpgQTime(k)
    NEXT
    gpgQN = gpgQN + 1
    gpgQKind(1) = 1: gpgQCode(1) = gpgKey(1): gpgQShift(1) = gpgShift: gpgQCtrl(1) = gpgCtrl: gpgQTime(1) = gpgEvTime
    gpgKeyN = 0
END SUB

' Scrolls a list of height rows as little as shows row cur.
SUB gpShowRow (sc AS LONG, cur AS LONG, height AS LONG)
    IF cur < 1 THEN EXIT SUB
    IF cur < sc + 1 THEN sc = cur - 1
    IF cur > sc + height THEN sc = cur - height
END SUB

' Seconds from t (a TIMER value) to the moment of this frame's event; TIMER
' goes back to 0 at midnight.
FUNCTION gpAgo# (t AS DOUBLE)
    DIM d AS DOUBLE
    d = gpgEvTime - t
    IF d < 0 THEN d = d + 86400
    gpAgo# = d
END FUNCTION

FUNCTION gpInside% (r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    IF gpgOff THEN EXIT FUNCTION
    IF gpgMx < gpgClipLeft OR gpgMx > gpgClipRight OR gpgMy < gpgClipTop OR gpgMy > gpgClipBottom THEN EXIT FUNCTION
    gpInside% = (gpgMx >= c AND gpgMx < c + w AND gpgMy >= r AND gpgMy < r + h)
END FUNCTION

FUNCTION gpClicked% (r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    gpClicked% = 0
    IF gpgClick AND gpgMenuOpen = 0 THEN gpClicked% = gpInside(r, c, w, h)
END FUNCTION

' As gpClicked, and with the right button too while the program has a PadContext: the
' menu is about the row under the mouse.
FUNCTION gpPointed% (r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    gpPointed% = gpClicked(r, c, w, h)
    IF gpgRight <> 0 AND gpgContextWas <> 0 AND gpgMenuOpen = 0 THEN gpPointed% = gpInside(r, c, w, h)
END FUNCTION

' Takes key code from this frame's keys: -1 when it was there.
FUNCTION gpTake% (code AS LONG)
    DIM i AS LONG
    gpTake% = 0
    FOR i = 1 TO gpgKeyN
        IF gpgKey(i) = code THEN gpgKey(i) = 0: gpTake% = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' What a widget is known by from frame to frame: its kind and caption, and PadId.
FUNCTION gpKey$ (kind AS STRING, caption AS STRING)
    DIM k AS STRING
    k = kind + CHR$(0) + caption
    IF gpgNextId <> "" THEN k = k + CHR$(1) + gpgNextId: gpgNextId = ""
    IF gpgDeep THEN k = k + CHR$(2) + CHR$(gpgDeep) ' a widget of a dialog
    gpKey$ = k
END FUNCTION

' The slot of a widget. When all are taken it gets the one that was not drawn for
' the longest time.
FUNCTION gpSlot% (id AS STRING)
    DIM i AS LONG, best AS LONG
    best = 1
    FOR i = 1 TO gpgSlotN
        IF gpgsKey(i) = id THEN gpgsUsed(i) = gpgFrame: gpSlot% = i: EXIT FUNCTION
        IF gpgsUsed(i) < gpgsUsed(best) THEN best = i
    NEXT
    IF gpgSlotN < gpgMaxSlots THEN gpgSlotN = gpgSlotN + 1: best = gpgSlotN
    gpgsKey(best) = id: gpgsCaret(best) = -1: gpgsScroll(best) = 0: gpgsTime(best) = -10
    gpgsRow(best) = 0: gpgsUsed(best) = gpgFrame
    gpgsText(best) = "": gpgsA(best) = 0: gpgsB(best) = 0: gpgsC(best) = 0
    gpSlot% = best
END FUNCTION

' text at r, c in fg on bg, cut at the edges of what is drawn in: the screen, or a
' scroll area.
SUB gpPut (r AS LONG, c AS LONG, text AS STRING, fg AS LONG, bg AS LONG)
    DIM t AS STRING, cc AS LONG, p AS LONG
    IF text = "" THEN EXIT SUB
    IF gpgLayer THEN gpKeepPut r, c, text, fg, bg: EXIT SUB
    IF r < gpgClipTop OR r > gpgClipBottom THEN EXIT SUB
    t = text: cc = c
    IF cc < gpgClipLeft THEN
        IF gpIsUtf8(t) THEN
            p = gpWalk(t, 1, gpgClipLeft - cc, gpgAll): cc = cc + gpgCells
            IF cc < gpgClipLeft AND p <= LEN(t) THEN p = gpNext(t, p, -1): cc = cc + gpgCells ' half of a wide letter
        ELSE
            p = gpgClipLeft - cc + 1: cc = gpgClipLeft
        END IF
        t = MID$(t, p)
    END IF
    IF cc > gpgClipRight THEN EXIT SUB
    IF LEN(t) > gpgClipRight - cc + 1 THEN t = gpLeft$(t, gpgClipRight - cc + 1)
    IF t = "" THEN EXIT SUB
    COLOR fg AND 31, bg AND 7
    _PRINTSTRING (cc, r), t
    ' for gpShow
    p = gpgDrawnN + LEN(t) + 2
    IF p > LEN(gpgDrawn) THEN gpgDrawn = gpgDrawn + SPACE$(p + 4000)
    MID$(gpgDrawn, gpgDrawnN + 1) = CHR$(r) + CHR$(cc) + t: gpgDrawnN = p
END SUB

' Shows the frame. To make a picture of it is most of the work of a frame, so one that is
' the same as the last is only shown when there was input, and 4 times a second.
SUB gpShow
    DIM m AS _MEM, same AS LONG
    m = _MEMIMAGE(0)
    IF LEN(gpgPage) <> m.SIZE THEN gpgPage = SPACE$(m.SIZE)
    _MEMGET m, m.OFFSET, gpgPage
    _MEMFREE m
    ' the page has 0 for a letter that is not in code page 437: what was drawn tells them
    IF gpgPage = gpgPageWas AND gpgDrawnN = gpgDrawnWasN THEN same = (LEFT$(gpgDrawn, gpgDrawnN) = LEFT$(gpgDrawnWas, gpgDrawnN))
    gpgSameN = gpgSameN + 1
    IF same = 0 OR gpgAwake <> 0 OR gpgSameN >= 15 THEN gpgSameN = 0: gpgAwake = 0: _DISPLAY
    SWAP gpgPage, gpgPageWas
    SWAP gpgDrawn, gpgDrawnWas: gpgDrawnWasN = gpgDrawnN: gpgDrawnN = 0
END SUB

' A box of lines, with title in its top line.
SUB gpFrame (r AS LONG, c AS LONG, w AS LONG, h AS LONG, title AS STRING, fg AS LONG, bg AS LONG)
    DIM i AS LONG
    gpPut r, c, CHR$(218) + STRING$(w - 2, 196) + CHR$(191), fg, bg
    FOR i = 1 TO h - 2
        gpPut r + i, c, CHR$(179), fg, bg
        gpPut r + i, c + w - 1, CHR$(179), fg, bg
    NEXT
    gpPut r + h - 1, c, CHR$(192) + STRING$(w - 2, 196) + CHR$(217), fg, bg
    IF title <> "" THEN gpPut r, c + 2, " " + title + " ", fg, bg
END SUB

SUB gpDrawChoice (r AS LONG, c AS LONG, mark AS STRING, caption AS STRING, f AS LONG)
    IF f THEN
        gpPut r, c, mark, gpgFocusFg, gpgFocusBg
        gpPut r, c + LEN(mark), caption, gpgFocusFg, gpgFocusBg
    ELSE
        gpPut r, c, mark, gpgAccent, gpgBg
        gpPut r, c + LEN(mark), caption, gpgFg, gpgBg
    END IF
END SUB

SUB gpScrollBar (r AS LONG, c AS LONG, h AS LONG, sc AS LONG, count AS LONG)
    DIM i AS LONG, thumb AS LONG
    thumb = r + INT((h - 1) * sc / (count - h) + 0.5)
    FOR i = 0 TO h - 1
        IF r + i = thumb THEN gpPut r + i, c, CHR$(219), gpgLine, gpgFieldBg ELSE gpPut r + i, c, CHR$(177), gpgLine, gpgFieldBg
    NEXT
END SUB

' The text of a field to change: [text] at r, c, wide characters wide, remembered in
' slot. secret shows stars; only holds the characters that may be typed ("" all).
FUNCTION gpField$ (text AS STRING, slot AS LONG, r AS LONG, c AS LONG, wide AS LONG, f AS LONG, secret AS LONG, only AS STRING)
    DIM s AS STRING, cr AS LONG, u AS LONG, i AS LONG, k AS LONG, sc AS LONG, t AS STRING, shown AS STRING
    s = text
    gpgChanged = 0: gpgEntered = 0
    ' caret and scroll count bytes, and are never inside a letter
    cr = gpgsCaret(slot)
    IF cr < 0 OR cr > LEN(s) OR gpgCaretEnd <> 0 THEN cr = LEN(s)
    gpgCaretEnd = 0
    cr = gpLetterAt(s, cr)
    sc = gpLetterAt(s, gpgsScroll(slot))
    IF gpClicked(r, c + 1, wide, 1) THEN
        IF secret THEN
            cr = sc
            FOR i = 1 TO gpgMx - (c + 1)
                IF cr < LEN(s) THEN cr = gpNext(s, cr + 1, gpIsUtf8(s)) - 1
            NEXT
        ELSE
            cr = sc + LEN(gpLeft$(MID$(s, sc + 1), gpgMx - (c + 1)))
        END IF
    END IF
    IF f THEN
        IF gpgPaste <> "" THEN
            t = gpOneLine$(gpgPaste, only): gpgPaste = ""
            IF t <> "" THEN gpInsert s, cr, t: gpgChanged = -1
        END IF
        FOR i = 1 TO gpgKeyN
            k = gpgKey(i)
            SELECT CASE k
                CASE 32 TO 126, 128 TO 255, IS > gpgUnicode
                    t = gpTyped$(k)
                    IF gpgCtrl = 0 AND (only = "" OR INSTR(only, t) > 0) THEN
                        IF gpIsUtf8(s) THEN
                            IF k < 256 THEN t = gpUtf8$(CHR$(k))
                        ELSEIF k > gpgUnicode THEN
                            ' one text is all UTF-8 or all code page 437
                            cr = LEN(gpUtf8$(LEFT$(s, cr))): s = gpUtf8$(s)
                        END IF
                        s = LEFT$(s, cr) + t + MID$(s, cr + 1): cr = cr + LEN(t): gpgChanged = -1: gpgKey(i) = 0
                    END IF
                CASE 8 ' the last mark of a Thai letter goes before the letter
                    IF cr > 0 THEN
                        k = 1: u = gpIsUtf8(s)
                        DO WHILE u <> 0 AND cr - k > 0 AND (ASC(s, cr - k + 1) AND &HC0) = &H80: k = k + 1: LOOP
                        s = LEFT$(s, cr - k) + MID$(s, cr + 1): cr = cr - k: gpgChanged = -1
                    END IF
                    gpgKey(i) = 0
                CASE 21248 ' Del
                    IF cr < LEN(s) THEN s = LEFT$(s, cr) + MID$(s, gpNext(s, cr + 1, gpIsUtf8(s))): gpgChanged = -1
                    gpgKey(i) = 0
                CASE 19200: IF cr > 0 THEN cr = gpLetterAt(s, cr - 1)
                    gpgKey(i) = 0
                CASE 19712: IF cr < LEN(s) THEN cr = gpNext(s, cr + 1, gpIsUtf8(s)) - 1
                    gpgKey(i) = 0
                CASE 18176: cr = 0: gpgKey(i) = 0
                CASE 20224: cr = LEN(s): gpgKey(i) = 0
                CASE 13: gpgEntered = -1: gpgKey(i) = 0
            END SELECT
        NEXT
    END IF
    gpgsCaret(slot) = cr
    t = " "
    u = gpIsUtf8(s)
    IF cr < LEN(s) THEN t = MID$(s, cr + 1, gpNext(s, cr + 1, u) - cr - 1)
    IF cr < sc THEN sc = cr
    ' it scrolls as little as shows the caret
    k = gpShown(MID$(s, sc + 1, cr - sc), secret) + gpShown(t, secret)
    DO WHILE sc < cr AND k > wide
        sc = gpNext(s, sc + 1, u) - 1
        IF secret THEN k = k - 1 ELSE k = k - gpgCells
    LOOP
    gpgsScroll(slot) = sc
    gpPut r, c, "[", gpgLine, gpgBg
    shown = MID$(s, sc + 1)
    IF secret THEN shown = STRING$(gpShown(shown, -1), "*"): IF cr < LEN(s) THEN t = "*"
    gpPut r, c + 1, gpFit$(shown, wide, 0), gpgFieldFg, gpgFieldBg
    gpPut r, c + wide + 1, "]", gpgLine, gpgBg
    IF f THEN gpPut r, c + 1 + gpShown(MID$(s, sc + 1, cr - sc), secret), t, gpgFocusFg, gpgFocusBg
    gpField$ = s
END FUNCTION

' The columns of a table w characters wide, from "Name|Price:8>": how many, their
' widths, whether they are lined up on the right, their names.
SUB gpColumns (columns AS STRING, w AS LONG, nc AS LONG, cw() AS LONG, ca() AS LONG, ch() AS STRING)
    DIM spec AS STRING, p AS LONG, q AS LONG, part AS STRING, j AS LONG, k AS LONG, rest AS LONG, free AS LONG
    nc = 0
    spec = columns: p = 1
    DO WHILE p <= LEN(spec) + 1 AND nc < 16
        q = INSTR(p, spec, "|"): IF q = 0 THEN q = LEN(spec) + 1
        part = MID$(spec, p, q - p)
        nc = nc + 1
        IF RIGHT$(part, 1) = ">" THEN ca(nc) = 1: part = LEFT$(part, LEN(part) - 1)
        k = INSTR(part, ":")
        IF k THEN cw(nc) = VAL(MID$(part, k + 1)): part = LEFT$(part, k - 1)
        ch(nc) = part
        p = q + 1
    LOOP
    rest = w - 1: free = 0
    FOR j = 1 TO nc
        IF cw(j) > 0 THEN rest = rest - cw(j) - 1 ELSE free = free + 1
    NEXT
    FOR j = 1 TO nc
        IF cw(j) = 0 THEN cw(j) = (rest - free) \ free: IF cw(j) < 3 THEN cw(j) = 3
    NEXT
END SUB

' text in w characters, on the left or (align 1) the right.
FUNCTION gpFit$ (text AS STRING, w AS LONG, align AS LONG)
    DIM p AS LONG
    IF w < 1 THEN EXIT FUNCTION
    IF gpIsUtf8(text) THEN
        p = gpWalk(text, 1, w, gpgAll) - 1
    ELSE
        p = LEN(text): IF p > w THEN p = w
        gpgCells = p
    END IF
    IF p < LEN(text) THEN
        gpFit$ = LEFT$(text, p) + SPACE$(w - gpgCells)
    ELSEIF align THEN
        gpFit$ = SPACE$(w - gpgCells) + text
    ELSE
        gpFit$ = text + SPACE$(w - gpgCells)
    END IF
END FUNCTION

' text in lines no longer than w, at spaces and at CHR$(10), with or without the
' CHR$(13) of Windows. A line may end at the character U+200B too, which is not shown:
' PadThai of glyphpad_thai puts it between Thai words. When there are more than lines()
' holds, the last is "...".
SUB gpWrap (text AS STRING, w AS LONG, lines() AS STRING, n AS LONG)
    DIM p AS LONG, q AS LONG, para AS STRING, may AS STRING, u AS LONG, at AS LONG, cut AS LONG, k AS LONG
    n = 0: p = 1
    DO WHILE p <= LEN(text) + 1
        q = INSTR(p, text, CHR$(10)): IF q = 0 THEN q = LEN(text) + 1
        para = MID$(text, p, q - p)
        IF RIGHT$(para, 1) = CHR$(13) THEN para = LEFT$(para, LEN(para) - 1)
        gpBreaks para, may
        u = gpIsUtf8(para): at = 1
        DO ' a line from byte at on
            IF n = UBOUND(lines) THEN
                IF LTRIM$(MID$(para, at)) <> "" OR q <= LEN(text) THEN lines(n) = "..."
                EXIT SUB
            END IF
            n = n + 1
            IF u THEN cut = gpWalk(para, at, w, gpgAll) ELSE cut = at + w
            IF cut > LEN(para) THEN lines(n) = MID$(para, at): EXIT DO
            k = _INSTRREV(cut, para, " ")
            IF may <> "" THEN IF _INSTRREV(cut, may, "|") > k THEN k = _INSTRREV(cut, may, "|")
            IF k > at THEN cut = k
            lines(n) = RTRIM$(MID$(para, at, cut - at))
            at = cut
            DO WHILE at <= LEN(para)
                IF ASC(para, at) <> 32 THEN EXIT DO
                at = at + 1
            LOOP
        LOOP
        p = q + 1
    LOOP
END SUB

' Takes the characters U+200B out of para. may has a | for every byte of it that a line may
' start with, or is "" when there were none.
SUB gpBreaks (para AS STRING, may AS STRING)
    DIM t AS STRING, mark AS STRING, p AS LONG, q AS LONG, n AS LONG
    mark = CHR$(226) + CHR$(128) + CHR$(139)
    may = "": q = INSTR(para, mark)
    IF q = 0 THEN EXIT SUB
    t = SPACE$(LEN(para)): may = t: p = 1
    DO WHILE q
        IF q > p THEN MID$(t, n + 1, q - p) = MID$(para, p, q - p): n = n + q - p
        MID$(may, n + 1, 1) = "|"
        p = q + 3: q = INSTR(p, para, mark)
    LOOP
    IF p <= LEN(para) THEN MID$(t, n + 1) = MID$(para, p): n = n + LEN(para) - p + 1
    para = LEFT$(t, n): may = LEFT$(may, n)
END SUB

SUB gpDrawStatus
    DIM p AS LONG, q AS LONG, c AS LONG, part AS STRING
    gpPut gpgRows, 1, SPACE$(gpgCols), gpgTitleFg, gpgTitleBg
    c = 2: p = 1
    DO
        q = INSTR(p, gpgStatus, "|"): IF q = 0 THEN q = LEN(gpgStatus) + 1
        part = MID$(gpgStatus, p, q - p)
        gpPut gpgRows, c, part, gpgTitleFg, gpgTitleBg
        c = c + gpCells(part)
        IF q > LEN(gpgStatus) THEN EXIT DO
        gpPut gpgRows, c + 2, CHR$(179), gpgTitleFg, gpgTitleBg
        c = c + 5: p = q + 1
    LOOP
END SUB

'--- drawing ---

SUB gpClipAll
    gpgClipTop = 1: gpgClipBottom = gpgRows: gpgClipLeft = 1: gpgClipRight = gpgCols
END SUB

' Puts the colours of the theme back after a PadStyle or PadEnable.
SUB gpUnstyle
    IF gpgStyled = 0 THEN EXIT SUB
    gpSetTheme gpgPlain(1), gpgPlain(2), gpgPlain(3), gpgPlain(4), gpgPlain(5), gpgPlain(6), gpgPlain(7), gpgPlain(8), gpgPlain(9), gpgPlain(10), gpgPlain(11)
    gpgStyled = 0
END SUB

SUB gpNoStyle
    gpUnstyle
    gpgStyle = "": gpgOff = 0
END SUB

' Keeps the colours of the theme, and sets those of PadStyle and PadEnable.
SUB gpRestyle
    DIM p AS LONG, q AS LONG, k AS LONG, part AS STRING, n AS LONG
    IF gpgStyle = "" AND gpgOff = 0 THEN EXIT SUB
    gpgPlain(1) = gpgFg: gpgPlain(2) = gpgBg: gpgPlain(3) = gpgTitleFg: gpgPlain(4) = gpgTitleBg
    gpgPlain(5) = gpgFocusFg: gpgPlain(6) = gpgFocusBg: gpgPlain(7) = gpgFieldFg: gpgPlain(8) = gpgFieldBg
    gpgPlain(9) = gpgAccent: gpgPlain(10) = gpgDim: gpgPlain(11) = gpgLine
    gpgStyled = -1
    p = 1
    DO WHILE p <= LEN(gpgStyle)
        q = INSTR(p, gpgStyle, ","): IF q = 0 THEN q = LEN(gpgStyle) + 1
        part = MID$(gpgStyle, p, q - p): k = INSTR(part, ":")
        IF k THEN
            n = PadColorOf(_TRIM$(MID$(part, k + 1)))
            IF n >= 0 THEN gpSetColour _TRIM$(LEFT$(part, k - 1)), n
        END IF
        p = q + 1
    LOOP
    IF gpgOff THEN
        gpgFg = gpgDim: gpgAccent = gpgDim
        gpgFieldFg = gpgDim: IF gpgFieldFg = gpgFieldBg THEN gpgFieldFg = 8
    END IF
END SUB

' A colour for what is wrong that can be read on back.
FUNCTION gpAlarm% (back AS LONG)
    SELECT CASE back
        CASE 0, 1: gpAlarm% = 12
        CASE 4, 5: gpAlarm% = 14
        CASE ELSE: gpAlarm% = 4
    END SELECT
END FUNCTION

'--- what is open over the widgets ---

SUB gpKeepPut (r AS LONG, c AS LONG, text AS STRING, fg AS LONG, bg AS LONG)
    DIM n AS LONG
    n = gpgLayN + 1
    IF n > UBOUND(gpglRow) THEN
        REDIM _PRESERVE gpglRow(1 TO n * 2) AS LONG, gpglCol(1 TO n * 2) AS LONG, gpglText(1 TO n * 2) AS STRING, gpglFg(1 TO n * 2) AS LONG, gpglBg(1 TO n * 2) AS LONG
    END IF
    gpgLayN = n
    gpglRow(n) = r: gpglCol(n) = c: gpglText(n) = text: gpglFg(n) = fg: gpglBg(n) = bg
END SUB

SUB gpDrawLayer
    DIM i AS LONG
    FOR i = 1 TO gpgLayN
        gpPut gpglRow(i), gpglCol(i), gpglText(i), gpglFg(i), gpglBg(i)
    NEXT
END SUB

' While something is open the input of the frame is for it: the widgets see none.
SUB gpStash
    gpgPopKeyN = 0: gpgPopTab = 0: gpgPopClick = 0: gpgPopWheel = 0: gpgPopRight = 0
    IF gpgPopKey = "" THEN EXIT SUB
    IF gpgKeyN = 1 THEN gpgPopKeyN = 1: gpgPopCode = gpgKey(1)
    gpgPopTab = gpgTabMove: gpgPopClick = gpgClick: gpgPopWheel = gpgWheel: gpgPopRight = gpgRight
    gpNoInput
END SUB

SUB gpNoInput
    gpgKeyN = 0: gpgTabMove = 0: gpgClick = 0: gpgWheel = 0: gpgRight = 0
END SUB

SUB gpMoveToast (from AS LONG, upTo AS LONG)
    gpgtText(upTo) = gpgtText(from): gpgtKind(upTo) = gpgtKind(from): gpgtFrom(upTo) = gpgtFrom(from): gpgtLong(upTo) = gpgtLong(from)
END SUB

' The messages in the corner; those whose time is over go.
SUB gpDrawToasts
    DIM i AS LONG, k AS LONG, fg AS LONG, bg AS LONG, t AS STRING, d AS DOUBLE
    i = 1
    DO WHILE i <= gpgToastN
        d = TIMER(.001) - gpgtFrom(i): IF d < 0 THEN d = d + 86400
        IF d >= gpgtLong(i) THEN
            FOR k = i TO gpgToastN - 1: gpMoveToast k + 1, k: NEXT
            gpgToastN = gpgToastN - 1
        ELSE
            SELECT CASE gpgtKind(i)
                CASE "good": fg = 15: bg = 2
                CASE "warn": fg = 0: bg = 6
                CASE "error": fg = 15: bg = 4
                CASE ELSE: fg = gpgTitleFg: bg = gpgTitleBg
            END SELECT
            t = " " + gpLeft$(gpgtText(i), gpgCols - 6) + " "
            gpPut i + 2, gpgCols - gpCells(t), t, fg, bg
            i = i + 1
        END IF
    LOOP
END SUB

'--- frames and dialogs ---

' What every frame starts with, also one of a dialog.
SUB gpFresh
    gpgTick = gpgTick + 1
    gpgFocus = 0: gpgFocusSeen = 0
    gpgLastCol = 1: gpgLastW = gpgCols: gpgLastH = gpgRows ' for a PadContext before any widget
    IF gpgDeep = 0 THEN gpgLastRow = 1
    gpgLayN = 0: gpgPopSeen = 0: gpgHint = "": gpgBad = 0
    gpgErrNow = gpgErrAsk: gpgErrAsk = 0
    IF gpgFirst THEN gpgFirst = 0: gpgFocusKey = "": gpgFocusWas = 1: gpgFocusGone = 0
END SUB

' Ends the last dialog: the screen and the frame are as they were.
SUB gpDialogEnd
    DIM k AS LONG
    k = gpgDeep
    PCOPY 100 + 2 * k, 0
    PCOPY 101 + 2 * k, 101 ' a box after this one does not show it behind
    gpNoStyle
    gpgDeep = k - 1
    gpgRow = gpgTurn(k).row: gpgCol = gpgTurn(k).col: gpgLeft = gpgTurn(k).leftCol: gpgWidth = gpgTurn(k).wide: gpgEdge = gpgTurn(k).edge
    gpgLastRow = gpgTurn(k).lastRow: gpgLastEnd = gpgTurn(k).lastEnd: gpgLastCol = gpgTurn(k).lastCol: gpgLastW = gpgTurn(k).lastW: gpgLastH = gpgTurn(k).lastH
    gpgSame = gpgTurn(k).same: gpgAtRow = gpgTurn(k).atRow: gpgAtCol = gpgTurn(k).atCol
    gpgBoxN = gpgTurn(k).boxN: gpgColN = gpgTurn(k).colN: gpgAreaN = gpgTurn(k).areaN
    gpgClipTop = gpgTurn(k).clipTop: gpgClipBottom = gpgTurn(k).clipBottom: gpgClipLeft = gpgTurn(k).clipLeft: gpgClipRight = gpgTurn(k).clipRight
    gpgFocus = gpgTurn(k).focus: gpgFocusWas = gpgTurn(k).focusWas: gpgN = gpgTurn(k).n: gpgLastN = gpgTurn(k).lastN
    gpgFocusKey = gpgTurn(k).focusKey: gpgFocusNth = gpgTurn(k).focusNth: gpgFocusSeen = gpgTurn(k).focusSeen: gpgFocusGone = gpgTurn(k).focusGone
    gpgLists = gpgTurn(k).lists: gpgMenuOpen = gpgTurn(k).menuOpen: gpgMenuLine = gpgTurn(k).menuLine: gpgMenuSeen = gpgTurn(k).menuSeen
    gpgBad = gpgTurn(k).bad: gpgStatus = gpgTurn(k).status: gpgHint = gpgTurn(k).hint
    gpgStyle = gpgTurn(k).style: gpgOff = gpgTurn(k).isOff: gpRestyle
    gpgKeyBase = gpgKeyBase - gpgN
    gpgPopKey = "": gpgLayN = 0: gpgDrag = "": gpgPaste = "": gpgErrAsk = 0: gpgFirst = 0
    gpNoInput: gpgAwake = -1
END SUB

' The shortcuts of this frame are those that the help and the palette show.
SUB gpKeepShortcuts
    DIM i AS LONG, n AS LONG, t AS STRING, part AS STRING
    FOR i = 1 TO gpgShortN
        gpgwKey(i) = gpghKey(i): gpgwText(i) = gpghText(i)
    NEXT
    gpgWasShortN = gpgShortN
    ' what the palette chose waits for one whole frame
    IF gpgFire <> "" THEN gpgFireAge = gpgFireAge + 1: IF gpgFireAge > 1 THEN gpgFire = ""
    IF gpgFire = "" THEN gpgFireAge = 0
    IF gpgHelpLine = 0 OR gpgStatus <> "" THEN EXIT SUB
    FOR i = 1 TO gpgShortN
        part = gpghKey(i) + " " + gpghText(i)
        IF gpghKey(i) <> "" AND gpCells(t) + gpCells(part) + 4 * n + 2 <= gpgCols THEN
            IF t <> "" THEN t = t + "|"
            t = t + part: n = n + 1
        END IF
    NEXT
    gpgStatus = t
END SUB

'--- text to change ---

' Ctrl+V that neither a widget nor the program used is for the field with the keyboard:
' it has the text in the next frame.
SUB gpAskPaste
    DIM k AS LONG
    gpgPaste = ""
    IF gpgCtrl = 0 OR gpgKeyN <> 1 OR gpgMenuOpen <> 0 THEN EXIT SUB
    k = gpLatinKey(gpgKey(1))
    IF k <> 22 AND k <> 86 AND k <> 118 THEN EXIT SUB
    SELECT CASE LEFT$(gpgFocusKey, INSTR(gpgFocusKey, CHR$(0)))
        CASE "input" + CHR$(0), "password" + CHR$(0), "number" + CHR$(0), "combo" + CHR$(0): gpgPaste = gpClip$: gpgKeyN = 0
    END SELECT
END SUB

FUNCTION gpClip$
    IF gpgOwnClip THEN gpClip$ = gpgClipText ELSE gpClip$ = _CLIPBOARD$
END FUNCTION

' How many characters of the screen a field shows for text: secret has a star for each
' letter.
FUNCTION gpShown& (text AS STRING, secret AS LONG)
    DIM p AS LONG, n AS LONG, u AS LONG
    IF secret = 0 THEN gpShown& = gpCells(text): EXIT FUNCTION
    p = 1: u = gpIsUtf8(text)
    DO WHILE p <= LEN(text)
        p = gpNext(text, p, u): n = n + 1
    LOOP
    gpShown& = n
END FUNCTION

' The first line of a text, with the characters of only ("" all).
FUNCTION gpOneLine$ (text AS STRING, only AS STRING)
    DIM t AS STRING, p AS LONG, i AS LONG, s AS STRING
    t = LEFT$(text, 65536)
    p = INSTR(t, CHR$(10)): IF p THEN t = LEFT$(t, p - 1)
    t = gpNoControls$(gpNoTabs$(gpNoReturns$(t)))
    IF only = "" THEN gpOneLine$ = t: EXIT FUNCTION
    FOR i = 1 TO LEN(t)
        IF INSTR(only, MID$(t, i, 1)) THEN s = s + MID$(t, i, 1)
    NEXT
    gpOneLine$ = s
END FUNCTION

' Puts t into s after byte cr, and cr after it. One text is all UTF-8 or all code page
' 437.
SUB gpInsert (s AS STRING, cr AS LONG, t AS STRING)
    DIM p AS STRING, u AS LONG
    p = t
    IF gpHasHigh(p) THEN
        u = gpIsUtf8(p)
        IF gpIsUtf8(s) THEN
            IF u = 0 THEN p = gpUtf8$(p)
        ELSEIF u <> 0 AND gpHasHigh(s) <> 0 THEN
            cr = LEN(gpUtf8$(LEFT$(s, cr))): s = gpUtf8$(s)
        END IF
    END IF
    s = LEFT$(s, cr) + p + MID$(s, cr + 1): cr = cr + LEN(p)
END SUB

FUNCTION gpHasHigh% (text AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(text)
        IF ASC(text, i) > 127 THEN gpHasHigh% = -1: EXIT FUNCTION
    NEXT
END FUNCTION

' text without every CHR$(13); one that ends a line alone becomes CHR$(10).
FUNCTION gpNoReturns$ (text AS STRING)
    DIM t AS STRING, p AS LONG, q AS LONG, n AS LONG
    q = INSTR(text, CHR$(13))
    IF q = 0 THEN gpNoReturns$ = text: EXIT FUNCTION
    t = text: p = 1
    DO WHILE q
        MID$(t, n + 1) = MID$(text, p, q - p) + CHR$(10): n = n + q - p + 1
        p = q + 1: IF p <= LEN(text) THEN IF ASC(text, p) = 10 THEN p = p + 1
        q = INSTR(p, text, CHR$(13))
    LOOP
    IF p <= LEN(text) THEN MID$(t, n + 1) = MID$(text, p): n = n + LEN(text) - p + 1
    gpNoReturns$ = LEFT$(t, n)
END FUNCTION

' text without control characters, but with its lines and tabs.
FUNCTION gpNoControls$ (text AS STRING)
    DIM i AS LONG, n AS LONG, t AS STRING, a AS LONG, p AS LONG
    t = text: p = 1
    FOR i = 1 TO LEN(text)
        a = ASC(text, i)
        IF a < 32 AND a <> 10 AND a <> 9 THEN
            IF i > p THEN MID$(t, n + 1) = MID$(text, p, i - p): n = n + i - p
            p = i + 1
        END IF
    NEXT
    IF p <= LEN(text) THEN MID$(t, n + 1) = MID$(text, p): n = n + LEN(text) - p + 1
    gpNoControls$ = LEFT$(t, n)
END FUNCTION

' text to draw: a tab is one space.
FUNCTION gpNoTabs$ (text AS STRING)
    DIM t AS STRING, p AS LONG
    t = text: p = INSTR(t, CHR$(9))
    DO WHILE p
        ASC(t, p) = 32: p = INSTR(p + 1, t, CHR$(9))
    LOOP
    gpNoTabs$ = t
END FUNCTION

'--- numbers ---

FUNCTION gpIsFinite% (v AS DOUBLE)
    gpIsFinite% = (v >= -1.7D+308 AND v <= 1.7D+308)
END FUNCTION

' v with so many digits after the point, never with an exponent.
FUNCTION gpNumber$ (v AS DOUBLE, decimals AS LONG)
    DIM a AS DOUBLE, whole AS _INTEGER64, part AS _INTEGER64, d AS LONG, t AS STRING
    d = decimals: IF d < 0 THEN d = 0
    IF d > 9 THEN d = 9
    a = ABS(v): IF gpIsFinite(v) = 0 THEN a = 0
    IF a > 1D+15 THEN a = 1D+15
    whole = INT(a): part = INT((a - whole) * 10 ^ d + .5)
    IF part >= 10 ^ d THEN whole = whole + 1: part = 0
    t = LTRIM$(STR$(whole))
    IF d > 0 THEN t = t + "." + RIGHT$(STRING$(d, "0") + LTRIM$(STR$(part)), d)
    IF v < 0 AND (whole > 0 OR part > 0) THEN t = "-" + t
    gpNumber$ = t
END FUNCTION

' Whether a text is a number: digits, a - before them and one point.
FUNCTION gpIsNumber% (text AS STRING)
    DIM i AS LONG, a AS LONG, digits AS LONG, points AS LONG
    FOR i = 1 TO LEN(text)
        a = ASC(text, i)
        IF a >= 48 AND a <= 57 THEN
            digits = digits + 1
        ELSEIF a = 46 THEN
            points = points + 1
        ELSEIF a <> 45 OR i > 1 THEN
            EXIT FUNCTION
        END IF
    NEXT
    gpIsNumber% = (digits > 0 AND points < 2)
END FUNCTION

'--- lists ---

' The keys, the wheel and the mouse on a list of count rows at r, c, of which the first last
' can be chosen: gives the chosen row, from 1, or 0; hit is the row that was clicked now,
' or 0. The scroll is in the slot.
FUNCTION gpPickRow& (slot AS LONG, f AS LONG, r AS LONG, c AS LONG, w AS LONG, height AS LONG, count AS LONG, last AS LONG, chosen AS LONG, hit AS LONG)
    DIM cur AS LONG, sc AS LONG, i AS LONG
    gpgChanged = 0: gpgEntered = 0: hit = 0
    cur = chosen: sc = gpgsScroll(slot)
    IF f AND last > 0 THEN
        IF gpTake(18432) THEN cur = cur - 1: IF cur < 1 THEN cur = 1
        IF gpTake(20480) THEN cur = cur + 1: IF cur > last THEN cur = last
        IF gpTake(18688) THEN cur = cur - (height - 1): IF cur < 1 THEN cur = 1
        IF gpTake(20736) THEN cur = cur + (height - 1): IF cur > last THEN cur = last
        IF gpTake(18176) THEN cur = 1
        IF gpTake(20224) THEN cur = last
        IF gpTake(13) THEN gpgEntered = (cur > 0)
    END IF
    ' a row that the program chose is shown, also in the first frame
    IF chosen <> gpgsRow(slot) THEN gpShowRow sc, chosen, height
    IF gpgWheel <> 0 AND gpInside(r, c, w, height) THEN sc = sc + gpgWheel * 3: gpgWheel = 0
    IF count > height THEN gpDragBar gpgsKey(slot), r, c + w - 1, height, sc, count
    IF gpPointed(r, c, w, height) AND (count <= height OR gpgMx < c + w - 1) THEN
        i = sc + gpgMy - r + 1
        IF i >= 1 AND i <= last THEN
            IF i = cur AND gpAgo#(gpgsTime(slot)) < 0.5 THEN gpgEntered = -1
            cur = i: hit = i: gpgsTime(slot) = gpgEvTime
        END IF
    END IF
    IF cur <> chosen THEN gpgChanged = -1: gpShowRow sc, cur, height
    IF sc > count - height THEN sc = count - height
    IF sc < 0 THEN sc = 0
    gpgsScroll(slot) = sc: gpgsRow(slot) = cur: gpgsC(slot) = count
    gpPickRow& = cur
END FUNCTION

SUB gpListBar (slot AS LONG, r AS LONG, c AS LONG, height AS LONG)
    IF gpgsC(slot) > height THEN gpScrollBar r, c, height, gpgsScroll(slot), gpgsC(slot)
END SUB

' The colours of a row of a list.
SUB gpRowColours (chosen AS LONG, f AS LONG, fg AS LONG, bg AS LONG)
    fg = gpgFieldFg: bg = gpgFieldBg
    IF chosen THEN
        IF f THEN fg = gpgFocusFg: bg = gpgFocusBg ELSE fg = gpgFieldBg: bg = gpgFieldFg AND 7
    END IF
END SUB

' The name of a list without a caption: PadId, or its place among the lists.
FUNCTION gpListKey$ (kind AS STRING)
    DIM id AS STRING
    gpgLists = gpgLists + 1
    IF gpgNextId = "" THEN id = LTRIM$(STR$(gpgLists))
    gpListKey$ = gpKey$(kind, id)
END FUNCTION

' Puts the parts of text, apart by "|", into gpgPart().
SUB gpSplit (text AS STRING, n AS LONG)
    DIM p AS LONG, q AS LONG
    n = 0: p = 1
    IF text = "" THEN EXIT SUB
    DO WHILE p <= LEN(text) + 1
        q = INSTR(p, text, "|"): IF q = 0 THEN q = LEN(text) + 1
        n = n + 1
        IF n > UBOUND(gpgPart) THEN REDIM _PRESERVE gpgPart(1 TO n * 2) AS STRING
        gpgPart(n) = MID$(text, p, q - p)
        p = q + 1
    LOOP
END SUB

' The choices that have every word of typed in them, small and capital letters alike.
FUNCTION gpFilter$ (choices AS STRING, typed AS STRING)
    DIM n AS LONG, i AS LONG, t AS STRING, p AS LONG, q AS LONG, ok AS LONG, all AS STRING, wanted AS STRING, size AS LONG
    wanted = LCASE$(typed) + " "
    gpSplit choices, n
    all = SPACE$(LEN(choices) + 1)
    FOR i = 1 TO n
        t = LCASE$(gpgPart(i)): ok = -1: p = 1
        DO WHILE p <= LEN(wanted)
            q = INSTR(p, wanted, " ")
            IF q > p THEN IF INSTR(t, MID$(wanted, p, q - p)) = 0 THEN ok = 0
            p = q + 1
        LOOP
        IF ok THEN MID$(all, size + 1) = gpgPart(i) + "|": size = size + LEN(gpgPart(i)) + 1
    NEXT
    IF size > 0 THEN gpFilter$ = LEFT$(all, size - 1)
END FUNCTION

' Whether the mouse has pressed on r, c, w x h and still holds the button.
FUNCTION gpDragged% (id AS STRING, r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    IF gpClicked(r, c, w, h) THEN gpgDrag = id: gpDragged% = -1: EXIT FUNCTION
    IF gpgOff = 0 AND gpgDrag = id AND gpgDown <> 0 THEN gpDragged% = -1
END FUNCTION

' The mouse on the scroll bar of rows lines in h rows.
SUB gpDragBar (id AS STRING, r AS LONG, c AS LONG, h AS LONG, sc AS LONG, rows AS LONG)
    DIM at AS LONG
    IF gpDragged(id + CHR$(0) + "bar", r, c, 1, h) = 0 THEN EXIT SUB
    at = gpgMy - r: IF at < 0 THEN at = 0
    IF at > h - 1 THEN at = h - 1
    IF h > 1 THEN sc = INT((rows - h) * at / (h - 1) + .5)
END SUB

SUB gpScrollKeys (sc AS LONG, rows AS LONG, h AS LONG)
    IF gpTake(18432) THEN sc = sc - 1
    IF gpTake(20480) THEN sc = sc + 1
    IF gpTake(18688) THEN sc = sc - (h - 1)
    IF gpTake(20736) THEN sc = sc + (h - 1)
    IF gpTake(18176) THEN sc = 0
    IF gpTake(20224) THEN sc = rows
END SUB

'--- words ---

' The words that glyphpad says itself, in the language of PadLanguage.
FUNCTION gpWord$ (text AS STRING)
    gpWord$ = text
    IF gpgThai = 0 THEN EXIT FUNCTION
    SELECT CASE text
        CASE "OK": gpWord$ = "ตกลง"
        CASE "Cancel": gpWord$ = "ยกเลิก"
        CASE "Yes": gpWord$ = "ใช่"
        CASE "No": gpWord$ = "ไม่ใช่"
        CASE "Open": gpWord$ = "เปิด"
        CASE "Save": gpWord$ = "บันทึก"
        CASE "Choose": gpWord$ = "เลือกโฟลเดอร์นี้"
        CASE "Name": gpWord$ = "ชื่อไฟล์"
        CASE "Back": gpWord$ = "ย้อนกลับ"
        CASE "Next": gpWord$ = "ถัดไป"
        CASE "Finish": gpWord$ = "เสร็จสิ้น"
        CASE "Keys": gpWord$ = "ปุ่มลัด"
        CASE "Commands": gpWord$ = "คำสั่ง"
        CASE "Type or choose a name": gpWord$ = "พิมพ์หรือเลือกชื่อไฟล์"
        CASE "There is no such file": gpWord$ = "ไม่พบไฟล์นี้"
        CASE "There is no such folder": gpWord$ = "ไม่พบโฟลเดอร์นี้"
        CASE "This folder cannot be read": gpWord$ = "อ่านโฟลเดอร์นี้ไม่ได้"
        CASE "The file is there already. Replace it?": gpWord$ = "มีไฟล์นี้อยู่แล้ว จะเขียนทับหรือไม่"
    END SELECT
END FUNCTION

'--- letters ---

' Whether text is drawn as UTF-8: the text screen does so when all of it is valid
' UTF-8, and takes any other as code page 437, a byte for a character.
FUNCTION gpIsUtf8% (text AS STRING)
    DIM i AS LONG, k AS LONG, a AS LONG, b AS LONG, n AS LONG, size AS LONG, letters AS LONG
    size = LEN(text)
    FOR i = 1 TO size
        IF ASC(text, i) > 127 THEN EXIT FOR
    NEXT
    IF i > size THEN EXIT FUNCTION
    DO WHILE i <= size
        a = ASC(text, i)
        IF a > 127 THEN
            SELECT CASE a
                CASE &HE0 TO &HEF: n = 2
                CASE &HC2 TO &HDF: n = 1
                CASE &HF0 TO &HF4: n = 3
                CASE ELSE: EXIT FUNCTION
            END SELECT
            IF i + n > size THEN EXIT FUNCTION
            b = ASC(text, i + 1)
            FOR k = 1 TO n
                IF (ASC(text, i + k) AND &HC0) <> &H80 THEN EXIT FUNCTION
            NEXT
            IF (a = &HE0 AND b < &HA0) OR (a = &HED AND b > &H9F) OR (a = &HF0 AND b < &H90) OR (a = &HF4 AND b > &H8F) THEN EXIT FUNCTION
            IF b < &HB0 OR a < &HC4 OR a > &HCD THEN letters = -1
            i = i + n
        END IF
        i = i + 1
    LOOP
    IF letters THEN gpIsUtf8% = -1 ELSE gpIsUtf8% = (gpIsBoxes(text) = 0)
END FUNCTION

' Whether the pairs of bytes in a text are lines and corners of code page 437 that happen
' to be valid UTF-8: a corner or a double line before what follows it in a box, and no
' letter beside them.
FUNCTION gpIsBoxes% (text AS STRING)
    DIM i AS LONG, k AS LONG, a AS LONG, b AS LONG
    i = 1
    DO WHILE i <= LEN(text)
        a = ASC(text, i)
        IF a > 127 THEN
            b = ASC(text, i + 1)
            SELECT CASE a
                CASE &HC8, &HC9, &HCB, &HCC, &HCD
                CASE &HC4: IF b <> &HB4 AND b <> &HB8 AND b <> &HBF THEN EXIT FUNCTION
                CASE ELSE: EXIT FUNCTION
            END SELECT
            FOR k = i - 1 TO i + 2 STEP 3
                IF k >= 1 AND k <= LEN(text) THEN
                    SELECT CASE ASC(text, k)
                        CASE 48 TO 57, 65 TO 90, 97 TO 122: EXIT FUNCTION
                    END SELECT
                END IF
            NEXT
            i = i + 1
        END IF
        i = i + 1
    LOOP
    gpIsBoxes% = -1
END FUNCTION

' Goes over the letters of a text in UTF-8 from byte p on, each with the marks over and
' under it, and gives where it stops: before the letter that has no place in room
' characters of the screen, or that starts after byte last. gpgCells is how many characters
' of the screen they take, none for a mark alone and 2 for a wide letter; gpgLetter is where
' the last of them starts.
FUNCTION gpWalk& (text AS STRING, p AS LONG, room AS LONG, last AS LONG)
    DIM i AS LONG, size AS LONG, a AS LONG, n AS LONG, w AS LONG, cells AS LONG, letter AS LONG
    i = p: size = LEN(text): letter = p
    DO WHILE i <= size
        a = ASC(text, i): n = 1: w = 1
        IF a = &HE0 THEN ' Thai is here
            n = 3
            a = (ASC(text, i + 1) AND 63) * 64 + (ASC(text, i + 2) AND 63)
            SELECT CASE a
                CASE &HE31, &HE34 TO &HE3A, &HE47 TO &HE4E: w = 0
            END SELECT
        ELSEIF a > 127 THEN
            IF a >= &HF0 THEN
                n = 4: gpgCode = ((a AND 7) * 64 + (ASC(text, i + 1) AND 63)) * 4096 + (ASC(text, i + 2) AND 63) * 64 + (ASC(text, i + 3) AND 63)
            ELSEIF a > &HE0 THEN
                n = 3: gpgCode = (a AND 15) * 4096 + (ASC(text, i + 1) AND 63) * 64 + (ASC(text, i + 2) AND 63)
            ELSE
                n = 2: gpgCode = (a AND 31) * 64 + (ASC(text, i + 1) AND 63)
            END IF
            w = gpCodeCells
        END IF
        IF w THEN
            IF cells + w > room OR i > last THEN EXIT DO
            cells = cells + w: letter = i
        END IF
        i = i + n
    LOOP
    gpgCells = cells: gpgLetter = letter
    gpWalk& = i
END FUNCTION

' How many characters of the screen the character gpgCode takes, but for Thai: 0 for marks,
' which the text screen puts on the character before them, 2 for wide letters.
FUNCTION gpCodeCells&
    gpCodeCells& = 1
    SELECT CASE gpgCode
        CASE IS < &H300
        CASE &H300 TO &H36F, &H1AB0& TO &H1AFF&, &H1DC0& TO &H1DFF&, &H200C&, &H200D&, &H20D0& TO &H20FF&, &HFE00& TO &HFE0F&, &HFE20& TO &HFE2F&, &HFEFF&, &HE0100& TO &HE01EF&: gpCodeCells& = 0
        CASE IS < &H1100&, &H303F&
        CASE &H1100& TO &H115F&, &H2300& TO &H23FF&, &H2600& TO &H27BF&, &H2E80& TO &HA4CF&, &HAC00& TO &HD7A3&: gpCodeCells& = 2
        CASE &HF900& TO &HFAFF&, &HFE10& TO &HFE19&, &HFE30& TO &HFE6F&, &HFF01& TO &HFF60&, &HFFE0& TO &HFFE6&: gpCodeCells& = 2
        CASE &H1F1E6& TO &H1F1FF&, &H1F300& TO &H1FAFF&: gpCodeCells& = 2
    END SELECT
END FUNCTION

' Where the letter after the one at byte p of text starts. The marks over and under a
' letter belong to it. u says whether text is UTF-8 (gpIsUtf8). gpgCells is how many
' characters of the screen it takes.
FUNCTION gpNext& (text AS STRING, p AS LONG, u AS LONG)
    IF u THEN gpNext& = gpWalk(text, p, gpgAll, p) ELSE gpgCells = 1: gpNext& = p + 1
END FUNCTION

' Reads the UTF-8 character at byte p into gpgCode, and gives where the next starts.
FUNCTION gpCodeAt& (text AS STRING, p AS LONG)
    DIM a AS LONG, n AS LONG, k AS LONG
    a = ASC(text, p)
    IF a >= &HF0 THEN
        n = 3: a = a AND 7
    ELSEIF a >= &HE0 THEN
        n = 2: a = a AND 15
    ELSEIF a >= &HC0 THEN
        n = 1: a = a AND 31
    END IF
    FOR k = 1 TO n
        a = a * 64 + (ASC(text, p + k) AND 63)
    NEXT
    gpgCode = a
    gpCodeAt& = p + n + 1
END FUNCTION

' How many characters of the screen a text takes.
FUNCTION gpCells& (text AS STRING)
    DIM p AS LONG
    IF gpIsUtf8(text) THEN p = gpWalk(text, 1, gpgAll, gpgAll): gpCells& = gpgCells ELSE gpCells& = LEN(text)
END FUNCTION

' The beginning of a text that takes at most w characters of the screen.
FUNCTION gpLeft$ (text AS STRING, w AS LONG)
    IF LEN(text) <= w THEN ' no letter takes more characters than it has bytes
        gpLeft$ = text
    ELSEIF w > 0 THEN
        IF gpIsUtf8(text) THEN gpLeft$ = LEFT$(text, gpWalk(text, 1, w, gpgAll) - 1) ELSE gpLeft$ = LEFT$(text, w)
    END IF
END FUNCTION

' The last place, at most at bytes from the start, that is between two letters.
FUNCTION gpLetterAt& (text AS STRING, at AS LONG)
    DIM p AS LONG
    gpLetterAt& = at
    IF at >= LEN(text) THEN
        gpLetterAt& = LEN(text)
    ELSEIF at > 0 THEN
        IF gpIsUtf8(text) THEN
            p = gpWalk(text, 1, gpgAll, at)
            IF p <> at + 1 THEN gpLetterAt& = gpgLetter - 1
        END IF
    END IF
END FUNCTION

' The text of a key: a byte of code page 437, or UTF-8.
FUNCTION gpTyped$ (k AS LONG)
    IF k > gpgUnicode THEN gpTyped$ = gpEncode$(k - gpgUnicode) ELSE gpTyped$ = CHR$(k)
END FUNCTION

FUNCTION gpEncode$ (c AS LONG)
    IF c < &H80 THEN
        gpEncode$ = CHR$(c)
    ELSEIF c < &H800 THEN
        gpEncode$ = CHR$(&HC0 OR c \ 64) + CHR$(&H80 OR (c AND 63))
    ELSEIF c < &H10000 THEN
        gpEncode$ = CHR$(&HE0 OR c \ 4096) + CHR$(&H80 OR ((c \ 64) AND 63)) + CHR$(&H80 OR (c AND 63))
    ELSE
        gpEncode$ = CHR$(&HF0 OR c \ 262144) + CHR$(&H80 OR ((c \ 4096) AND 63)) + CHR$(&H80 OR ((c \ 64) AND 63)) + CHR$(&H80 OR (c AND 63))
    END IF
END FUNCTION

' A text of code page 437 as UTF-8.
FUNCTION gpUtf8$ (text AS STRING)
    DIM i AS LONG, t AS STRING
    FOR i = 1 TO LEN(text)
        IF ASC(text, i) < 128 THEN t = t + MID$(text, i, 1) ELSE t = t + gpEncode$(_MAPUNICODE(ASC(text, i)))
    NEXT
    gpUtf8$ = t
END FUNCTION

' The Latin letter or sign on the key of a Thai one (the Kedmanee layout), or k itself.
FUNCTION gpLatinKey& (k AS LONG)
    DIM p AS LONG
    gpLatinKey& = k
    p = k - gpgUnicode - &HE00
    IF p < 1 OR p > 89 THEN EXIT FUNCTION
    ' the keys of U+0E01 to U+0E59; a space is a letter that has none
    p = ASC("d-\8\s'0c=;gped[r,if95mto[xz/ra4,pia]/;lkls.vvotykebu7n66b    7gcf.w1qhjhujny  q2345890-=", p)
    IF p <> 32 THEN gpLatinKey& = p
END FUNCTION

' Whether key k is a letter of code page 437 that keyName gives in UTF-8.
FUNCTION gpIsTyped% (k AS LONG, keyName AS STRING)
    IF k > 127 AND k < 256 THEN gpIsTyped% = (gpUtf8$(CHR$(k)) = keyName)
END FUNCTION

' The open menu, over the widgets.
SUB gpDrawMenu
    DIM x AS LONG, w AS LONG, n AS LONG, i AS LONG, ln AS STRING
    x = gpMenuLeft: w = gpgmWidth(gpgMenuOpen): n = gpgmCount(gpgMenuOpen)
    gpFrame 3, x, w + 2, n + 2, "", gpgTitleFg, gpgTitleBg
    FOR i = 1 TO n
        ln = gpMenuPart$(gpgmLines(gpgMenuOpen), i, ",")
        IF ln = "-" THEN
            gpPut 3 + i, x, CHR$(195) + STRING$(w, 196) + CHR$(180), gpgTitleFg, gpgTitleBg
        ELSEIF i = gpgMenuLine THEN
            gpPut 3 + i, x + 1, gpFit$(" " + ln, w, 0), gpgFocusFg, gpgFocusBg
        ELSE
            gpPut 3 + i, x + 1, gpFit$(" " + ln, w, 0), gpgTitleFg, gpgTitleBg
        END IF
    NEXT
END SUB

' Takes the text of a menu bar apart, "Title:Line,Line|...", when it is another one than in
' the last frame.
SUB gpMenuTake (spec AS STRING)
    DIM i AS LONG, k AS LONG, p AS LONG, x AS LONG, w AS LONG
    IF gpgMenuN > 0 AND spec = gpgMenuSpec THEN EXIT SUB
    gpgMenuSpec = spec: gpgMenuN = gpMenuCount(spec): x = 2
    REDIM gpgmTitle(1 TO gpgMenuN) AS STRING, gpgmLines(1 TO gpgMenuN) AS STRING, gpgmCount(1 TO gpgMenuN) AS LONG, gpgmX(1 TO gpgMenuN) AS LONG, gpgmWidth(1 TO gpgMenuN) AS LONG
    FOR i = 1 TO gpgMenuN
        gpgmTitle(i) = gpMenuPart$(spec, i): p = INSTR(gpgmTitle(i), ":")
        IF p THEN gpgmLines(i) = MID$(gpgmTitle(i), p + 1): gpgmTitle(i) = LEFT$(gpgmTitle(i), p - 1): gpgmCount(i) = gpMenuCount(gpgmLines(i), ",")
        gpgmX(i) = x: x = x + gpCells(gpgmTitle(i)) + 2
        w = 8
        FOR k = 1 TO gpgmCount(i)
            p = gpCells(gpMenuPart$(gpgmLines(i), k, ",")) + 2: IF p > w THEN w = p
        NEXT
        gpgmWidth(i) = w
    NEXT
END SUB

' How many parts a text has that are apart by a "|".
FUNCTION gpMenuCount% (spec AS STRING, OPTIONAL sep AS STRING = "|")
    DIM n AS LONG, p AS LONG
    n = 1: p = INSTR(spec, sep)
    DO WHILE p
        n = n + 1: p = INSTR(p + 1, spec, sep)
    LOOP
    gpMenuCount% = n
END FUNCTION

' Part m of such a text, from 1, or "".
FUNCTION gpMenuPart$ (spec AS STRING, m AS LONG, OPTIONAL sep AS STRING = "|")
    DIM p AS LONG, q AS LONG, i AS LONG
    p = 1
    FOR i = 1 TO m - 1
        p = INSTR(p, spec, sep) + 1
        IF p = 1 THEN EXIT FUNCTION
    NEXT
    q = INSTR(p, spec, sep): IF q = 0 THEN q = LEN(spec) + 1
    gpMenuPart$ = MID$(spec, p, q - p)
END FUNCTION

' Where the open menu starts: under its title, or as far to the right as the screen has
' room for it.
FUNCTION gpMenuLeft%
    DIM x AS LONG
    x = gpgmX(gpgMenuOpen)
    IF x > gpgCols - gpgmWidth(gpgMenuOpen) - 1 THEN x = gpgCols - gpgmWidth(gpgMenuOpen) - 1
    IF x < 1 THEN x = 1
    gpMenuLeft% = x
END FUNCTION

' The line of menu m that is chosen one step (1 or -1) from ln on, past the lines
' between, and around at the ends; 0 when there is none to choose. A menu without
' lines has one, its title.
FUNCTION gpMenuStep% (m AS LONG, ln AS LONG, way AS LONG)
    DIM i AS LONG, n AS LONG, at AS LONG
    n = gpgmCount(m)
    IF n = 0 THEN gpMenuStep% = 1: EXIT FUNCTION
    at = ln
    FOR i = 1 TO n
        at = at + way
        IF at < 1 THEN at = n
        IF at > n THEN at = 1
        IF gpMenuPart$(gpgmLines(m), at, ",") <> "-" THEN gpMenuStep% = at: EXIT FUNCTION
    NEXT
END FUNCTION

' The menu under column x of the bar, or 0.
FUNCTION gpMenuAt% (x AS LONG)
    DIM i AS LONG
    FOR i = 1 TO gpgMenuN
        IF x >= gpgmX(i) AND x < gpgmX(i) + gpCells(gpgmTitle(i)) + 2 THEN gpMenuAt% = i: EXIT FUNCTION
    NEXT
END FUNCTION

' The _KEYHIT code of a key name; 0 when unknown.
FUNCTION gpKeyCode& (n AS STRING)
    SELECT CASE n
        CASE "ESC": gpKeyCode& = 27
        CASE "ENTER": gpKeyCode& = 13
        CASE "TAB": gpKeyCode& = 9
        CASE "SPACE": gpKeyCode& = 32
        CASE "BACKSPACE": gpKeyCode& = 8
        CASE "DEL": gpKeyCode& = 21248
        CASE "INS": gpKeyCode& = 20992
        CASE "HOME": gpKeyCode& = 18176
        CASE "END": gpKeyCode& = 20224
        CASE "PGUP": gpKeyCode& = 18688
        CASE "PGDN": gpKeyCode& = 20736
        CASE "UP": gpKeyCode& = 18432
        CASE "DOWN": gpKeyCode& = 20480
        CASE "LEFT": gpKeyCode& = 19200
        CASE "RIGHT": gpKeyCode& = 19712
        CASE "F10": gpKeyCode& = 17408
        CASE "F11": gpKeyCode& = 34048
        CASE "F12": gpKeyCode& = 34304
        CASE "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9"
            gpKeyCode& = (58 + VAL(MID$(n, 2))) * 256
        CASE ELSE
            IF LEN(n) = 1 THEN gpKeyCode& = ASC(n)
            IF gpIsUtf8(n) THEN IF gpCodeAt(n, 1) > LEN(n) THEN gpKeyCode& = gpgUnicode + gpgCode
    END SELECT
END FUNCTION
