' The text editor: typing, lines, marks, the clipboard (one of the test itself), undo,
' words, long lines, Thai and code page 437.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_edit'
$CONSOLE
Pad "editor"
gpgOwnClip = -1
text$ = "one two" + CHR$(13) + CHR$(10) + "three" + CHR$(13) + CHR$(10) + "four"
' typed at the start, a new line, and backspace over it
Keys "ab": Press 13: Press 8: Press 21248: Say
' Ctrl+Z takes back the key Del, the line, its typing; Ctrl+Y does it again
Held 122, 0, -1: Held 122, 0, -1: Held 122, 0, -1: Held 122, 0, -1: Held 121, 0, -1: Say
' Down with a goal column, End, words
Press 20224: Press 20480: Press 20480: Keys "!": Held 19200, 0, -1: Keys "X": Held 18176, 0, -1: Held 19712, 0, -1: Keys "Y": Say
' marks: Shift+End, cut, paste twice at the end of the text
Held 20224, -1, 0: Held 120, 0, -1: Held 20224, 0, -1: Held 118, 0, -1: Held 118, 0, -1: Say
' all marked, copied, typed over, undone
Held 97, 0, -1: Held 99, 0, -1: Keys "Z": Say: Held 122, 0, -1: Say
DO WHILE PadOpen
    text$ = PadEdit("Text", text$, 4, 14)
    IF PadChanged THEN last$ = text$
    IF PadKey("F1") THEN said = said + 1: _ECHO "said" + STR$(said) + " [" + Shown$(text$) + "] caret" + STR$(gpgsCaret(gpSlot("edit" + CHR$(0) + "Text")))
    IF gpgQN = 0 THEN PadClose
LOOP
_ECHO "clip [" + Shown$(gpgClipText) + "]"
Screens 3, 8

' Thai: marks go before their letter, Left steps over a whole letter; a letter of code
' page 437 in a text of it, then Thai
Pad "thai"
t$ = "ที่นี่": u$ = "caf" + CHR$(130)
Press 20224: Press 8: Press 8: Press 19200: Press gpgUnicode + &HE01: Press 9
Press 20224: Press gpgUnicode + &HE02: Keys CHR$(130)
DO WHILE PadOpen
    t$ = PadEdit("A", t$, 2, 20): IF PadChanged THEN _ECHO "a [" + t$ + "]"
    u$ = PadEdit("B", u$, 2, 20): IF PadChanged THEN _ECHO "b [" + u$ + "]"
    IF gpgQN = 0 THEN PadClose
LOOP

' a long line scrolls sideways, many lines scroll; a click, the wheel, PgDn
Pad "long"
l$ = "0123456789abcdefghijklmnop"
FOR i = 1 TO 30: l$ = l$ + CHR$(10) + "line" + STR$(i): NEXT
Press 20224: Held 20224, 0, -1: Press 18688: ClickAt 4, 5: Keys "#": gpPush 3, 2, 5, 5
DO WHILE PadOpen
    l$ = PadEdit("", l$, 4, 12)
    IF gpgQN < 5 THEN _ECHO "": Screens 3, 6
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 2 THEN PadClose
LOOP
' an empty text, and a caret after the end of one that the program made shorter
Pad "empty"
e$ = "abc": Press 20224: Press 8: Press 21248: Press 18432: Press 20480: Press 19200
DO WHILE PadOpen
    e$ = PadEdit("E", e$, 2, 12)
    IF PadFrame = 2 THEN e$ = ""
    IF gpgQN = 0 THEN PadClose
LOOP
_ECHO "empty [" + e$ + "]"
SYSTEM

SUB Say
    Press 15104 ' F1
END SUB
FUNCTION Shown$ (s AS STRING)
    DIM i AS LONG, t AS STRING
    FOR i = 1 TO LEN(s)
        IF ASC(s, i) = 10 THEN t = t + "/" ELSE t = t + MID$(s, i, 1)
    NEXT
    Shown$ = t
END FUNCTION

' Puts keys and clicks in the queue of the module: it hands out one for each frame.
SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
SUB Keys (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s): gpPush 1, ASC(s, i), 0, 0: NEXT
END SUB
SUB Held (k AS LONG, shift AS LONG, ctrl AS LONG)
    gpgShiftNow = shift: gpgCtrlNow = ctrl
    gpPush 1, k, 0, 0
    gpgShiftNow = 0: gpgCtrlNow = 0
END SUB
SUB ClickAt (row AS LONG, col AS LONG)
    gpPush 2, 1, col, row
END SUB
' The last whole frame, with what is open over the widgets.
SUB Screens (first AS LONG, last AS LONG)
    DIM r AS LONG
    PCOPY 0, 50: PCOPY 101, 0
    FOR r = first TO last
        IF PadScreenText(r, -1) <> "" THEN _ECHO LTRIM$(STR$(r)) + ": " + PadScreenText(r, -1)
    NEXT
    PCOPY 50, 0
END SUB
