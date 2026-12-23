'===============================================================================
' glyphpad ('$IMPORT:'glyphpad')
'===============================================================================
' Text-mode programs (80 x 25 characters, like QBasic) with menus, buttons,
' text boxes, lists, tables, progress bars and dialogs, as plain statements and
' functions:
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
' Names that start with gp are the module's own and may change.
'===============================================================================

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

' widgets remembered between frames: key, caret, scroll, the row chosen, the last
' frame they were drawn in
DIM SHARED gpgSlotN AS LONG, gpgsKey(1 TO 200) AS STRING, gpgsCaret(1 TO 200) AS LONG, gpgsScroll(1 TO 200) AS LONG
DIM SHARED gpgsTime(1 TO 200) AS DOUBLE, gpgsRow(1 TO 200) AS LONG, gpgsUsed(1 TO 200) AS LONG

' how many characters of the screen the letter found by gpNext takes, and its code
DIM SHARED gpgCells AS LONG, gpgCode AS LONG

' the menu bar: its text, the open menu (0 none), the chosen line, what was picked
DIM SHARED gpgMenuSpec AS STRING, gpgMenuOpen AS LONG, gpgMenuLine AS LONG, gpgMenuSeen AS LONG

gpgCols = 80: gpgRows = 25
PadTheme "blue"

'-------------------------------------------------------------------------------
' The screen
'-------------------------------------------------------------------------------

' Opens the text screen with title on its top line. cols x rows: 80 x 25
' (the default), 80 x 43, 80 x 50, 40 x 25.
SUB Pad (title AS STRING, OPTIONAL cols AS LONG = 80, OPTIONAL rows AS LONG = 25)
    DIM i AS LONG
    gpgTitle = title: gpgCols = cols: gpgRows = rows
    SCREEN 0
    WIDTH cols, rows
    _BLINK OFF
    _TITLE title
    _CONTROLCHR OFF
    gpgOpen = -1: gpgStarted = 0: gpgQuit = 0: gpgFrame = 0
    gpgFocus = 0: gpgFocusWas = 1: gpgFocusKey = "": gpgFocusGone = 0: gpgMenuOpen = 0
    DO WHILE _MOUSEINPUT: LOOP
    gpgDown = 0: gpgQN = 0: gpgShiftNow = 0: gpgCtrlNow = 0
    ' the frames count from 1 again
    FOR i = 1 TO gpgSlotN: gpgsUsed(i) = 0: NEXT
END SUB

' One turn for every frame, until PadClose or the window is closed:
'   DO WHILE PadOpen ... LOOP
FUNCTION PadOpen%
    IF gpgStarted THEN gpFinish
    PadOpen% = 0
    IF NOT gpgOpen THEN EXIT FUNCTION
    IF _EXIT THEN gpgQuit = -1
    IF gpgQuit THEN gpgOpen = 0: EXIT FUNCTION
    IF gpgStarted THEN _LIMIT 60
    gpgStarted = -1
    gpgFrame = gpgFrame + 1
    gpRead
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
' (a green screen) or "mono".
SUB PadTheme (theme AS STRING)
    SELECT CASE LCASE$(theme)
        CASE "dark"
            gpSetTheme 7, 0, 0, 7, 15, 4, 15, 0, 11, 8, 7
        CASE "light"
            gpSetTheme 0, 7, 15, 1, 15, 1, 0, 3, 4, 8, 0
        CASE "green"
            gpSetTheme 10, 0, 0, 2, 0, 10, 10, 0, 15, 2, 2
        CASE "mono"
            gpSetTheme 7, 0, 0, 7, 0, 7, 15, 0, 15, 8, 7
        CASE ELSE
            gpSetTheme 15, 1, 0, 7, 15, 3, 0, 7, 14, 7, 7
    END SELECT
END SUB

' One colour of the theme, 0 to 15 (backs 0 to 7): what$ is "text", "back",
' "title", "titleback", "focus", "focusback", "field", "fieldback", "accent"
' or "frame".
SUB PadColor (what AS STRING, colour AS LONG)
    SELECT CASE LCASE$(what)
        CASE "text": gpgFg = colour
        CASE "back": gpgBg = colour AND 7
        CASE "title": gpgTitleFg = colour
        CASE "titleback": gpgTitleBg = colour AND 7
        CASE "focus": gpgFocusFg = colour
        CASE "focusback": gpgFocusBg = colour AND 7
        CASE "field": gpgFieldFg = colour
        CASE "fieldback": gpgFieldBg = colour AND 7
        CASE "accent": gpgAccent = colour
        CASE "dim": gpgDim = colour ' nothing is drawn in it
        CASE "frame": gpgLine = colour
    END SELECT
END SUB

' -1 when the key was pressed in this frame and no widget used it. Names:
' F1 to F12, Esc, Enter, Tab, Space, Backspace, Del, Ins, Home, End, PgUp, PgDn,
' Up, Down, Left, Right, a character, or Ctrl+ a letter: PadKey("Ctrl+S").
FUNCTION PadKey% (keyName AS STRING)
    DIM code AS LONG, i AS LONG, n AS STRING, ctl AS LONG
    PadKey% = 0
    n = UCASE$(keyName)
    IF LEFT$(n, 5) = "CTRL+" THEN ctl = -1: n = MID$(n, 6)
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

' The text on row of the screen now, as it was drawn, without the spaces at
' its end: for tests. With plain -1 the lines and blocks of code page 437
' become ASCII (+ - | # . *) and other letters ?, so the text can be printed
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
    DIM h AS LONG
    h = height: IF h <= 0 THEN h = gpgRows - row
    gpFrame row, col, wide, h, title, gpgLine, gpgBg
    IF gpgBoxN < 8 THEN
        gpgBoxN = gpgBoxN + 1
        gpgBoxLeft(gpgBoxN) = gpgLeft: gpgBoxWidth(gpgBoxN) = gpgWidth
        gpgBoxBottom(gpgBoxN) = row + h: gpgBoxEdge(gpgBoxN) = gpgEdge
    END IF
    gpgRow = row + 1: gpgLeft = col + 2: gpgCol = gpgLeft: gpgWidth = wide - 4: gpgSame = 0
    gpgEdge = col + wide - 3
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
' Del, Left, Right, Home, End; Enter makes PadEntered -1.
FUNCTION PadInput$ (caption AS STRING, text AS STRING, OPTIONAL wide AS LONG = 20)
    DIM r AS LONG, c AS LONG, f AS LONG, s AS STRING, slot AS LONG, cr AS LONG, id AS STRING, u AS LONG
    DIM i AS LONG, k AS LONG, lw AS LONG, sc AS LONG, t AS STRING
    s = text
    IF caption <> "" THEN lw = gpCells(caption) + 2
    gpPlace lw + wide + 2, 1, r, c
    id = gpKey$("input", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c + lw, wide + 2, 1)
    gpgChanged = 0: gpgEntered = 0
    ' caret and scroll count bytes, and are never inside a letter
    cr = gpgsCaret(slot)
    IF cr < 0 OR cr > LEN(s) THEN cr = LEN(s)
    cr = gpLetterAt(s, cr)
    sc = gpLetterAt(s, gpgsScroll(slot))
    IF gpClicked(r, c + lw + 1, wide, 1) THEN cr = sc + LEN(gpLeft$(MID$(s, sc + 1), gpgMx - (c + lw + 1)))
    IF f THEN
        FOR i = 1 TO gpgKeyN
            k = gpgKey(i)
            SELECT CASE k
                CASE 32 TO 126, 128 TO 255, IS > gpgUnicode
                    IF NOT gpgCtrl THEN
                        t = gpTyped$(k)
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
    DO WHILE sc < cr AND gpCells(MID$(s, sc + 1, cr - sc)) + gpCells(t) > wide
        sc = gpNext(s, sc + 1, u) - 1
    LOOP
    gpgsScroll(slot) = sc
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw, "[", gpgLine, gpgBg
    gpPut r, c + lw + 1, gpFit$(MID$(s, sc + 1), wide, 0), gpgFieldFg, gpgFieldBg
    gpPut r, c + lw + wide + 1, "]", gpgLine, gpgBg
    IF f THEN gpPut r, c + lw + 1 + gpCells(MID$(s, sc + 1, cr - sc)), t, gpgFocusFg, gpgFocusBg
    PadInput$ = s
END FUNCTION

' A bar that fills as fraction goes from 0 to 1, with the per cent after it.
' A fraction below 0 shows a moving block: busy, nobody knows how long.
SUB PadProgress (fraction AS SINGLE, OPTIONAL wide AS LONG = 30)
    DIM r AS LONG, c AS LONG, n AS LONG, p AS LONG, t AS STRING, part AS SINGLE
    gpPlace wide + 7, 1, r, c
    IF fraction < 0 THEN
        p = gpgFrame MOD (wide + 4) - 2
        t = SPACE$(wide)
        FOR n = p TO p + 3
            IF n >= 1 AND n <= wide THEN MID$(t, n, 1) = CHR$(219)
        NEXT
        gpPut r, c, t, gpgAccent, gpgFieldBg
        EXIT SUB
    END IF
    part = fraction: IF part > 1 THEN part = 1
    n = INT(part * wide + 0.5)
    ' one after the other: 219 and 176 together are a letter in UTF-8
    gpPut r, c, STRING$(n, 219), gpgAccent, gpgBg
    gpPut r, c + n, STRING$(wide - n, 176), gpgAccent, gpgBg
    gpPut r, c + wide + 1, RIGHT$("   " + LTRIM$(STR$(INT(part * 100 + 0.5))), 3) + "%", gpgFg, gpgBg
END SUB

'-------------------------------------------------------------------------------
' Lists and tables
'-------------------------------------------------------------------------------

' A list of count items (from items$(0) or items$(1), whichever lbound the
' array has), height lines high: gives back the index of the chosen one, or
' -1 when none is; it is 32767 at most. Up, Down, PgUp, PgDn, Home, End, the
' wheel and the mouse choose; Enter or a double press makes PadEntered -1.
FUNCTION PadList% (items() AS STRING, count AS LONG, index AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, w AS LONG, lb AS LONG, slot AS LONG, i AS LONG
    DIM cur AS LONG, sc AS LONG, t AS STRING, fg AS LONG, bg AS LONG, was AS LONG, last AS LONG, id AS STRING
    lb = LBOUND(items)
    ' what an INTEGER cannot give back cannot be chosen
    last = count: IF lb + last - 1 > 32767 THEN last = 32768 - lb
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 6 THEN w = 6
    gpPlace w, height, r, c
    gpgLists = gpgLists + 1
    IF gpgNextId = "" THEN id = LTRIM$(STR$(gpgLists))
    id = gpKey$("list", id)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height)
    gpgChanged = 0: gpgEntered = 0
    cur = index - lb + 1 ' 1-based, 0 none
    IF cur < 0 OR cur > last THEN cur = 0
    was = cur
    IF f AND count > 0 THEN
        IF gpTake(18432) THEN cur = cur - 1: IF cur < 1 THEN cur = 1
        IF gpTake(20480) THEN cur = cur + 1: IF cur > last THEN cur = last
        IF gpTake(18688) THEN cur = cur - (height - 1): IF cur < 1 THEN cur = 1
        IF gpTake(20736) THEN cur = cur + (height - 1): IF cur > last THEN cur = last
        IF gpTake(18176) THEN cur = 1
        IF gpTake(20224) THEN cur = last
        IF gpTake(13) THEN gpgEntered = (cur > 0)
    END IF
    sc = gpgsScroll(slot)
    ' a row that the program chose is shown, also in the first frame
    IF was <> gpgsRow(slot) THEN gpShowRow sc, was, height
    IF gpgWheel <> 0 AND gpInside(r, c, w, height) THEN sc = sc + gpgWheel * 3
    IF gpClicked(r, c, w, height) THEN
        i = sc + gpgMy - r + 1
        IF i >= 1 AND i <= last THEN
            IF i = cur AND gpAgo#(gpgsTime(slot)) < 0.5 THEN gpgEntered = -1
            cur = i: gpgsTime(slot) = gpgEvTime
        END IF
    END IF
    IF cur <> was THEN
        gpgChanged = -1
        gpShowRow sc, cur, height
    END IF
    gpgsRow(slot) = cur
    IF sc > count - height THEN sc = count - height
    IF sc < 0 THEN sc = 0
    gpgsScroll(slot) = sc
    FOR i = 1 TO height
        t = ""
        IF sc + i <= count THEN t = " " + items(lb + sc + i - 1)
        fg = gpgFieldFg: bg = gpgFieldBg
        IF sc + i = cur THEN
            IF f THEN fg = gpgFocusFg: bg = gpgFocusBg ELSE fg = gpgFieldBg: bg = gpgFieldFg AND 7
        END IF
        gpPut r + i - 1, c, gpFit$(t, w, 0), fg, bg
    NEXT
    IF count > height THEN gpScrollBar r, c + w - 1, height, sc, count
    IF cur = 0 THEN PadList% = -1 ELSE PadList% = lb + cur - 1
END FUNCTION

' A table of count rows: columns$ names the columns, "Name|Price:8>|Qty:5>"
' (:8 a width, > lined up on the right). cells$(row, column) from 1 holds the
' text. Gives back the chosen row (1 to count, 32767 at most), or 0; keys as
' PadList.
FUNCTION PadTable% (columns AS STRING, cells() AS STRING, count AS LONG, row AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, w AS LONG, slot AS LONG, i AS LONG, j AS LONG, x AS LONG, last AS LONG, id AS STRING
    DIM cur AS LONG, sc AS LONG, fg AS LONG, bg AS LONG, was AS LONG
    DIM nc AS LONG, cw(1 TO 16) AS LONG, ca(1 TO 16) AS LONG, ch(1 TO 16) AS STRING
    DIM spec AS STRING, p AS LONG, q AS LONG, part AS STRING, k AS LONG, rest AS LONG, free AS LONG, cell AS STRING
    w = wide: IF w <= 0 THEN w = gpRoom
    ' the columns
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
    gpPlace w, height + 1, r, c
    id = gpKey$("table", columns)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height + 1)
    gpgChanged = 0: gpgEntered = 0
    last = count: IF last > 32767 THEN last = 32767
    cur = row: IF cur < 0 OR cur > last THEN cur = 0
    was = cur
    IF f AND count > 0 THEN
        IF gpTake(18432) THEN cur = cur - 1: IF cur < 1 THEN cur = 1
        IF gpTake(20480) THEN cur = cur + 1: IF cur > last THEN cur = last
        IF gpTake(18688) THEN cur = cur - (height - 1): IF cur < 1 THEN cur = 1
        IF gpTake(20736) THEN cur = cur + (height - 1): IF cur > last THEN cur = last
        IF gpTake(18176) THEN cur = 1
        IF gpTake(20224) THEN cur = last
        IF gpTake(13) THEN gpgEntered = (cur > 0)
    END IF
    sc = gpgsScroll(slot)
    ' a row that the program chose is shown, also in the first frame
    IF was <> gpgsRow(slot) THEN gpShowRow sc, was, height
    IF gpgWheel <> 0 AND gpInside(r + 1, c, w, height) THEN sc = sc + gpgWheel * 3
    IF gpClicked(r + 1, c, w, height) THEN
        i = sc + gpgMy - r
        IF i >= 1 AND i <= last THEN
            IF i = cur AND gpAgo#(gpgsTime(slot)) < 0.5 THEN gpgEntered = -1
            cur = i: gpgsTime(slot) = gpgEvTime
        END IF
    END IF
    IF cur <> was THEN
        gpgChanged = -1
        gpShowRow sc, cur, height
    END IF
    gpgsRow(slot) = cur
    IF sc > count - height THEN sc = count - height
    IF sc < 0 THEN sc = 0
    gpgsScroll(slot) = sc
    ' the header is row 0. Each cell is drawn alone: one may be code page 437 and
    ' the one beside it UTF-8
    FOR i = 0 TO height
        fg = gpgFieldFg: bg = gpgFieldBg
        IF sc + i = cur THEN
            IF f THEN fg = gpgFocusFg: bg = gpgFocusBg ELSE fg = gpgFieldBg: bg = gpgFieldFg AND 7
        END IF
        IF i = 0 THEN fg = gpgTitleFg: bg = gpgTitleBg
        gpPut r + i, c, SPACE$(w), fg, bg
        x = 1
        FOR j = 1 TO nc
            cell = ""
            IF i = 0 THEN
                cell = ch(j)
            ELSEIF sc + i <= count AND j <= UBOUND(cells, 2) THEN
                cell = cells(sc + i, j)
            END IF
            IF x < w THEN gpPut r + i, c + x, gpLeft$(gpFit$(cell, cw(j), ca(j)), w - x), fg, bg
            x = x + cw(j) + 1
        NEXT
    NEXT
    IF count > height THEN gpScrollBar r + 1, c + w - 1, height, sc, count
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
    DIM i AS LONG, n AS LONG, x AS LONG, title AS STRING, pick AS STRING
    DIM lines AS LONG, ln AS STRING, w AS LONG, top AS LONG, hit AS LONG
    PadMenu$ = ""
    gpgMenuSpec = spec: gpgMenuSeen = -1
    n = gpMenuCount(spec)
    IF gpgRow < 3 THEN gpgRow = 3
    ' open and close it
    IF gpTake(17408) OR gpTake(100308) THEN
        IF gpgMenuOpen THEN gpgMenuOpen = 0 ELSE gpgMenuOpen = 1: gpgMenuLine = gpMenuStep(spec, 1, 0, 1)
    END IF
    IF gpgClick AND gpgMy = 2 THEN
        hit = gpMenuAt(spec, gpgMx)
        IF hit THEN
            IF gpgMenuOpen = hit THEN gpgMenuOpen = 0 ELSE gpgMenuOpen = hit: gpgMenuLine = gpMenuStep(spec, hit, 0, 1)
            gpgClick = 0
        END IF
    END IF
    IF gpgMenuOpen THEN
        lines = gpMenuLines(spec, gpgMenuOpen)
        IF gpTake(27) THEN gpgMenuOpen = 0
    END IF
    IF gpgMenuOpen THEN
        IF gpTake(19200) THEN gpgMenuOpen = gpgMenuOpen - 1: IF gpgMenuOpen < 1 THEN gpgMenuOpen = n
        IF gpTake(19712) THEN gpgMenuOpen = gpgMenuOpen + 1: IF gpgMenuOpen > n THEN gpgMenuOpen = 1
        lines = gpMenuLines(spec, gpgMenuOpen)
        ' of another menu the same line, or the next one that can be chosen
        IF gpgMenuLine > lines THEN gpgMenuLine = 0
        IF gpgMenuLine = 0 OR gpMenuLine$(spec, gpgMenuOpen, gpgMenuLine) = "-" THEN gpgMenuLine = gpMenuStep(spec, gpgMenuOpen, gpgMenuLine, 1)
        IF gpTake(18432) THEN gpgMenuLine = gpMenuStep(spec, gpgMenuOpen, gpgMenuLine, -1)
        IF gpTake(20480) THEN gpgMenuLine = gpMenuStep(spec, gpgMenuOpen, gpgMenuLine, 1)
        IF gpTake(13) AND gpgMenuLine > 0 THEN pick = gpMenuTitle$(spec, gpgMenuOpen) + ":" + gpMenuLine$(spec, gpgMenuOpen, gpgMenuLine)
        ' the mouse on the open menu
        IF gpgClick THEN
            x = gpMenuLeft(spec, gpgMenuOpen): w = gpMenuWidth(spec, gpgMenuOpen)
            top = 3
            IF gpgMx >= x AND gpgMx < x + w + 2 AND gpgMy > top AND gpgMy <= top + lines THEN
                ln = gpMenuLine$(spec, gpgMenuOpen, gpgMy - top)
                IF ln <> "-" THEN pick = gpMenuTitle$(spec, gpgMenuOpen) + ":" + ln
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
        title = gpMenuTitle$(spec, i)
        x = gpMenuX(spec, i)
        IF gpgMenuOpen = i THEN
            gpPut 2, x, " " + title + " ", gpgFocusFg, gpgFocusBg
        ELSE
            gpPut 2, x, " " + title + " ", gpgTitleFg, gpgTitleBg
        END IF
    NEXT
    IF gpgMenuOpen THEN gpDrawMenu
END FUNCTION

'-------------------------------------------------------------------------------
' Dialogs
'-------------------------------------------------------------------------------

' A message in a box in the middle of the screen, until Enter, Esc, Space
' or a click on its button.
SUB PadMessage (title AS STRING, text AS STRING)
    DIM b AS LONG
    b = PadAsk(title, text, "OK")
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
    PCOPY 0, 1
    DO
        PCOPY 1, 0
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
        _DISPLAY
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
    gpgKeyN = 0: gpgClick = 0: gpgTabMove = 0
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
    gpgKeyN = 0: gpgClick = 0: gpgWheel = 0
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
    LOOP
    gpgMx = _MOUSEX: gpgMy = _MOUSEY
    ' this frame's event
    gpgShift = gpgShiftNow: gpgCtrl = gpgCtrlNow: gpgEvTime = TIMER(.001)
    IF gpgQN > 0 THEN
        kind = gpgQKind(1)
        gpgShift = gpgQShift(1): gpgCtrl = gpgQCtrl(1): gpgEvTime = gpgQTime(1)
        SELECT CASE kind
            CASE 1: gpgKeyN = 1: gpgKey(1) = gpgQCode(1)
            CASE 2: gpgClick = -1: gpgMx = gpgQX(1): gpgMy = gpgQY(1)
            CASE 3: gpgWheel = gpgQCode(1): gpgMx = gpgQX(1): gpgMy = gpgQY(1)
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
' the mouse at x, y, 3 the wheel (code is how far). A full queue drops it.
SUB gpPush (kind AS LONG, code AS LONG, x AS LONG, y AS LONG)
    IF gpgQN >= gpgMaxQueue THEN EXIT SUB
    gpgQN = gpgQN + 1
    gpgQKind(gpgQN) = kind: gpgQCode(gpgQN) = code: gpgQX(gpgQN) = x: gpgQY(gpgQN) = y
    gpgQShift(gpgQN) = gpgShiftNow: gpgQCtrl(gpgQN) = gpgCtrlNow: gpgQTime(gpgQN) = TIMER(.001)
END SUB

' The start of a frame: the screen, the title, where widgets go.
SUB gpBegin
    COLOR gpgFg, gpgBg
    CLS
    gpPut 1, 1, SPACE$(gpgCols), gpgTitleFg, gpgTitleBg
    gpPut 1, (gpgCols - gpCells(gpgTitle)) \ 2 + 1, gpgTitle, gpgTitleFg, gpgTitleBg
    gpgRow = 3: gpgLeft = 3: gpgCol = 3: gpgWidth = gpgCols - 4: gpgSame = 0: gpgEdge = gpgCols - 2
    gpgLastRow = 3: gpgLastEnd = 3: gpgBoxN = 0
    gpgN = 0: gpgLastN = 0: gpgStatus = "": gpgLists = 0: gpgMenuSeen = 0
    gpgFocus = 0: gpgFocusSeen = 0
END SUB

' The end of a frame: focus moves, the menu that is open, the status line,
' and the frame is shown.
SUB gpFinish
    DIM i AS LONG, k AS LONG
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
    IF gpgMenuSeen = 0 THEN gpgMenuOpen = 0 ' this page has no menu
    IF gpgMenuOpen THEN gpDrawMenu
    IF gpgStatus <> "" THEN gpDrawStatus
    _DISPLAY
END SUB

' Where the next widget goes, w x h: row and col back; the flow goes on below.
SUB gpPlace (w AS LONG, h AS LONG, r AS LONG, c AS LONG)
    IF gpgSame THEN
        r = gpgAtRow: c = gpgAtCol: gpgSame = 0
    ELSE
        r = gpgRow: c = gpgCol
    END IF
    gpgLastRow = r: gpgLastEnd = c + w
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
    gpgN = gpgN + 1: gpgLastN = gpgN
    IF gpgN > UBOUND(gpgnKey) THEN REDIM _PRESERVE gpgnKey(1 TO gpgN * 2) AS STRING
    gpgnKey(gpgN) = id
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
    IF gpClicked(r, c, w, h) THEN gpSetFocus gpgN
    gpFocusable% = (gpgFocus = gpgN AND gpgMenuOpen = 0)
END FUNCTION

' Gives the focus to widget n of this frame.
SUB gpSetFocus (n AS LONG)
    DIM i AS LONG
    gpgFocus = n: gpgFocusKey = gpgnKey(n): gpgFocusNth = 0: gpgFocusSeen = 0
    FOR i = 1 TO gpgN
        IF gpgnKey(i) = gpgFocusKey THEN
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
    gpInside% = (gpgMx >= c AND gpgMx < c + w AND gpgMy >= r AND gpgMy < r + h)
END FUNCTION

FUNCTION gpClicked% (r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    gpClicked% = 0
    IF gpgClick AND gpgMenuOpen = 0 THEN gpClicked% = gpInside(r, c, w, h)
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
    gpSlot% = best
END FUNCTION

' text at r, c in fg on bg, cut at the edge of the screen.
SUB gpPut (r AS LONG, c AS LONG, text AS STRING, fg AS LONG, bg AS LONG)
    DIM t AS STRING, cc AS LONG, p AS LONG, u AS LONG
    IF r < 1 OR r > gpgRows OR text = "" THEN EXIT SUB
    t = text: cc = c
    IF cc < 1 THEN
        p = 1: u = gpIsUtf8(t)
        DO WHILE cc < 1 AND p <= LEN(t)
            p = gpNext(t, p, u): cc = cc + gpgCells
        LOOP
        t = MID$(t, p)
    END IF
    IF cc > gpgCols THEN EXIT SUB
    t = gpLeft$(t, gpgCols - cc + 1)
    IF t = "" THEN EXIT SUB
    COLOR fg, bg AND 7
    _PRINTSTRING (cc, r), t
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

' text in w characters, on the left or (align 1) the right.
FUNCTION gpFit$ (text AS STRING, w AS LONG, align AS LONG)
    DIM t AS STRING, n AS LONG
    t = gpLeft$(text, w): n = gpCells(t)
    IF align <> 0 AND LEN(t) = LEN(text) THEN gpFit$ = SPACE$(w - n) + t ELSE gpFit$ = t + SPACE$(w - n)
END FUNCTION

' text in lines no longer than w, at spaces and at CHR$(10), with or without the
' CHR$(13) of Windows. When there are more than lines() holds, the last is "...".
SUB gpWrap (text AS STRING, w AS LONG, lines() AS STRING, n AS LONG)
    DIM p AS LONG, q AS LONG, para AS STRING, cut AS LONG
    n = 0: p = 1
    DO WHILE p <= LEN(text) + 1
        q = INSTR(p, text, CHR$(10)): IF q = 0 THEN q = LEN(text) + 1
        para = MID$(text, p, q - p)
        IF RIGHT$(para, 1) = CHR$(13) THEN para = LEFT$(para, LEN(para) - 1)
        DO
            IF n = UBOUND(lines) THEN
                IF LTRIM$(para) <> "" OR q <= LEN(text) THEN lines(n) = "..."
                EXIT SUB
            END IF
            n = n + 1
            cut = LEN(gpLeft$(para, w)) + 1
            IF cut > LEN(para) THEN lines(n) = para: EXIT DO
            IF _INSTRREV(LEFT$(para, cut), " ") > 1 THEN cut = _INSTRREV(LEFT$(para, cut), " ")
            lines(n) = RTRIM$(LEFT$(para, cut - 1))
            para = LTRIM$(MID$(para, cut))
        LOOP
        p = q + 1
    LOOP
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

'--- letters ---

' Whether text is drawn as UTF-8: the text screen does so when all of it is valid
' UTF-8, and takes any other as code page 437, a byte for a character.
FUNCTION gpIsUtf8% (text AS STRING)
    DIM i AS LONG, k AS LONG, a AS LONG, b AS LONG, n AS LONG, high AS LONG, boxes AS LONG
    boxes = -1: i = 1
    DO WHILE i <= LEN(text)
        a = ASC(text, i)
        IF a > 127 THEN
            high = -1
            SELECT CASE a
                CASE &HC2 TO &HDF: n = 1
                CASE &HE0 TO &HEF: n = 2
                CASE &HF0 TO &HF4: n = 3
                CASE ELSE: EXIT FUNCTION
            END SELECT
            IF i + n > LEN(text) THEN EXIT FUNCTION
            FOR k = 1 TO n
                IF (ASC(text, i + k) AND &HC0) <> &H80 THEN EXIT FUNCTION
            NEXT
            b = ASC(text, i + 1)
            IF (a = &HE0 AND b < &HA0) OR (a = &HED AND b > &H9F) OR (a = &HF0 AND b < &H90) OR (a = &HF4 AND b > &H8F) THEN EXIT FUNCTION
            IF boxes THEN boxes = gpIsBoxPair(text, i)
            i = i + n
        END IF
        i = i + 1
    LOOP
    ' lines and corners of code page 437 that happen to be valid stay what they are
    gpIsUtf8% = (high <> 0 AND boxes = 0)
END FUNCTION

' Whether the two bytes at p are box lines for the text screen: a corner or a double
' line before what follows it in a box, and no letter beside them.
FUNCTION gpIsBoxPair% (text AS STRING, p AS LONG)
    DIM a AS LONG, b AS LONG
    a = ASC(text, p): b = ASC(text, p + 1)
    IF b < &HB0 THEN EXIT FUNCTION
    SELECT CASE a
        CASE &HC8, &HC9, &HCB, &HCC, &HCD
        CASE &HC4: IF b <> &HB4 AND b <> &HB8 AND b <> &HBF THEN EXIT FUNCTION
        CASE ELSE: EXIT FUNCTION
    END SELECT
    IF p > 1 THEN IF gpIsWord(ASC(text, p - 1)) THEN EXIT FUNCTION
    IF p + 2 <= LEN(text) THEN IF gpIsWord(ASC(text, p + 2)) THEN EXIT FUNCTION
    gpIsBoxPair% = -1
END FUNCTION

FUNCTION gpIsWord% (a AS LONG)
    gpIsWord% = ((a >= 48 AND a <= 57) OR (a >= 65 AND a <= 90) OR (a >= 97 AND a <= 122))
END FUNCTION

' Where the letter after the one at byte p of text starts. The marks over and under a
' letter belong to it. u says whether text is UTF-8 (gpIsUtf8). gpgCells is how many
' characters of the screen it takes: none for a mark alone, 2 for a wide letter.
FUNCTION gpNext& (text AS STRING, p AS LONG, u AS LONG)
    DIM at AS LONG, after AS LONG
    gpgCells = 1
    IF u = 0 THEN gpNext& = p + 1: EXIT FUNCTION
    at = gpCodeAt(text, p)
    IF gpIsMark(gpgCode) THEN gpgCells = 0 ELSE IF gpIsWide(gpgCode) THEN gpgCells = 2
    DO WHILE at <= LEN(text)
        IF ASC(text, at) < 128 THEN EXIT DO
        after = gpCodeAt(text, at)
        IF gpIsMark(gpgCode) = 0 THEN EXIT DO
        at = after
    LOOP
    gpNext& = at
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

' Marks that the text screen puts on the character before them.
FUNCTION gpIsMark% (c AS LONG)
    SELECT CASE c
        CASE IS < 768
        CASE &HE31, &HE34 TO &HE3A, &HE47 TO &HE4E, &H300 TO &H36F, &H1AB0& TO &H1AFF&, &H1DC0& TO &H1DFF&: gpIsMark% = -1
        CASE &H200C&, &H200D&, &H20D0& TO &H20FF&, &HFE00& TO &HFE0F&, &HFE20& TO &HFE2F&, &HFEFF&, &HE0100& TO &HE01EF&: gpIsMark% = -1
    END SELECT
END FUNCTION

' Letters that take two characters of the text screen.
FUNCTION gpIsWide% (c AS LONG)
    SELECT CASE c
        CASE IS < &H1100&
        CASE &H303F&
        CASE &H1100& TO &H115F&, &H2300& TO &H23FF&, &H2600& TO &H27BF&, &H2E80& TO &HA4CF&, &HAC00& TO &HD7A3&: gpIsWide% = -1
        CASE &HF900& TO &HFAFF&, &HFE10& TO &HFE19&, &HFE30& TO &HFE6F&, &HFF01& TO &HFF60&, &HFFE0& TO &HFFE6&: gpIsWide% = -1
        CASE &H1F1E6& TO &H1F1FF&, &H1F300& TO &H1FAFF&: gpIsWide% = -1
    END SELECT
END FUNCTION

' How many characters of the screen a text takes.
FUNCTION gpCells& (text AS STRING)
    DIM p AS LONG, n AS LONG
    IF gpIsUtf8(text) = 0 THEN gpCells& = LEN(text): EXIT FUNCTION
    p = 1
    DO WHILE p <= LEN(text)
        p = gpNext(text, p, -1): n = n + gpgCells
    LOOP
    gpCells& = n
END FUNCTION

' The beginning of a text that takes at most w characters of the screen.
FUNCTION gpLeft$ (text AS STRING, w AS LONG)
    DIM p AS LONG, q AS LONG, n AS LONG
    IF gpIsUtf8(text) = 0 THEN
        IF w > 0 THEN gpLeft$ = LEFT$(text, w)
        EXIT FUNCTION
    END IF
    p = 1
    DO WHILE p <= LEN(text)
        q = gpNext(text, p, -1): n = n + gpgCells
        IF n > w THEN EXIT DO
        p = q
    LOOP
    gpLeft$ = LEFT$(text, p - 1)
END FUNCTION

' The last place, at most at bytes from the start, that is between two letters.
FUNCTION gpLetterAt& (text AS STRING, at AS LONG)
    DIM p AS LONG, q AS LONG
    IF at >= LEN(text) THEN gpLetterAt& = LEN(text): EXIT FUNCTION
    IF gpIsUtf8(text) = 0 THEN gpLetterAt& = at: EXIT FUNCTION
    p = 1
    DO
        q = gpNext(text, p, -1)
        IF q - 1 > at THEN EXIT DO
        p = q
    LOOP
    gpLetterAt& = p - 1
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
    x = gpMenuLeft(gpgMenuSpec, gpgMenuOpen): w = gpMenuWidth(gpgMenuSpec, gpgMenuOpen)
    n = gpMenuLines(gpgMenuSpec, gpgMenuOpen)
    gpFrame 3, x, w + 2, n + 2, "", gpgTitleFg, gpgTitleBg
    FOR i = 1 TO n
        ln = gpMenuLine$(gpgMenuSpec, gpgMenuOpen, i)
        IF ln = "-" THEN
            gpPut 3 + i, x, CHR$(195) + STRING$(w, 196) + CHR$(180), gpgTitleFg, gpgTitleBg
        ELSEIF i = gpgMenuLine THEN
            gpPut 3 + i, x + 1, gpFit$(" " + ln, w, 0), gpgFocusFg, gpgFocusBg
        ELSE
            gpPut 3 + i, x + 1, gpFit$(" " + ln, w, 0), gpgTitleFg, gpgTitleBg
        END IF
    NEXT
END SUB

FUNCTION gpMenuCount% (spec AS STRING)
    DIM n AS LONG, p AS LONG
    n = 1: p = 0
    DO
        p = INSTR(p + 1, spec, "|")
        IF p = 0 THEN EXIT DO
        n = n + 1
    LOOP
    gpMenuCount% = n
END FUNCTION

' Menu m of spec: "Title:Line,Line".
FUNCTION gpMenuPart$ (spec AS STRING, m AS LONG)
    DIM p AS LONG, q AS LONG, i AS LONG
    p = 1
    FOR i = 1 TO m - 1
        p = INSTR(p, spec, "|") + 1
        IF p = 1 THEN EXIT FUNCTION
    NEXT
    q = INSTR(p, spec, "|"): IF q = 0 THEN q = LEN(spec) + 1
    gpMenuPart$ = MID$(spec, p, q - p)
END FUNCTION

FUNCTION gpMenuTitle$ (spec AS STRING, m AS LONG)
    DIM s AS STRING, p AS LONG
    s = gpMenuPart$(spec, m): p = INSTR(s, ":")
    IF p THEN gpMenuTitle$ = LEFT$(s, p - 1) ELSE gpMenuTitle$ = s
END FUNCTION

FUNCTION gpMenuLines% (spec AS STRING, m AS LONG)
    DIM s AS STRING, p AS LONG, n AS LONG
    s = gpMenuPart$(spec, m): p = INSTR(s, ":")
    IF p = 0 THEN EXIT FUNCTION
    n = 1
    DO
        p = INSTR(p + 1, s, ",")
        IF p = 0 THEN EXIT DO
        n = n + 1
    LOOP
    gpMenuLines% = n
END FUNCTION

FUNCTION gpMenuLine$ (spec AS STRING, m AS LONG, i AS LONG)
    DIM s AS STRING, p AS LONG, q AS LONG, k AS LONG
    s = gpMenuPart$(spec, m): p = INSTR(s, ":")
    IF p = 0 THEN EXIT FUNCTION
    s = MID$(s, p + 1): p = 1
    FOR k = 1 TO i - 1
        p = INSTR(p, s, ",") + 1
        IF p = 1 THEN EXIT FUNCTION
    NEXT
    q = INSTR(p, s, ","): IF q = 0 THEN q = LEN(s) + 1
    gpMenuLine$ = MID$(s, p, q - p)
END FUNCTION

FUNCTION gpMenuX% (spec AS STRING, m AS LONG)
    DIM x AS LONG, i AS LONG
    x = 2
    FOR i = 1 TO m - 1
        x = x + gpCells(gpMenuTitle$(spec, i)) + 2
    NEXT
    gpMenuX% = x
END FUNCTION

' Where the open menu m starts: under its title, or as far to the right as the
' screen has room for it.
FUNCTION gpMenuLeft% (spec AS STRING, m AS LONG)
    DIM x AS LONG
    x = gpMenuX(spec, m)
    IF x > gpgCols - gpMenuWidth(spec, m) - 1 THEN x = gpgCols - gpMenuWidth(spec, m) - 1
    IF x < 1 THEN x = 1
    gpMenuLeft% = x
END FUNCTION

' The line of menu m that is chosen one step (1 or -1) from ln on, past the lines
' between, and around at the ends; 0 when there is none to choose. A menu without
' lines has one, its title.
FUNCTION gpMenuStep% (spec AS STRING, m AS LONG, ln AS LONG, way AS LONG)
    DIM i AS LONG, n AS LONG, at AS LONG
    n = gpMenuLines(spec, m)
    IF n = 0 THEN gpMenuStep% = 1: EXIT FUNCTION
    at = ln
    FOR i = 1 TO n
        at = at + way
        IF at < 1 THEN at = n
        IF at > n THEN at = 1
        IF gpMenuLine$(spec, m, at) <> "-" THEN gpMenuStep% = at: EXIT FUNCTION
    NEXT
END FUNCTION

FUNCTION gpMenuWidth% (spec AS STRING, m AS LONG)
    DIM w AS LONG, i AS LONG, n AS LONG
    n = gpMenuLines(spec, m)
    w = 8
    FOR i = 1 TO n
        IF gpCells(gpMenuLine$(spec, m, i)) + 2 > w THEN w = gpCells(gpMenuLine$(spec, m, i)) + 2
    NEXT
    gpMenuWidth% = w
END FUNCTION

' The menu under column x of the bar, or 0.
FUNCTION gpMenuAt% (spec AS STRING, x AS LONG)
    DIM i AS LONG, n AS LONG, mx AS LONG
    n = gpMenuCount(spec)
    FOR i = 1 TO n
        mx = gpMenuX(spec, i)
        IF x >= mx AND x < mx + gpCells(gpMenuTitle$(spec, i)) + 2 THEN gpMenuAt% = i: EXIT FUNCTION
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
