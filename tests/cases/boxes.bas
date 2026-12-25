' Dialogs of the program and of the module: one over another, inside a frame that goes
' on after them, text, files, folders, commands; shortcuts; the frame that is behind.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_forms'
$CONSOLE
Pad "boxes"
' a question in the middle of a frame
Press 15104: Press 15104: Press 27
DO WHILE PadOpen
    PadLabel "first"
    IF PadFrame = 2 THEN _ECHO "answer" + STR$(PadAsk("Q", "Sure?", "Yes|No"))
    PadLabel "last"
    IF PadFrame = 3 THEN PadClose
LOOP

Pad "boxes"
' the box: a name, a list, a question over it, Esc closes the box
Press 13: Keys "Ann": Press 9: Press 32: Press 20480: Press 13: Press 9: Press 13: Press 121: Press 13: Press 110: Press 27
' the second widget still has the keyboard, the value is there
Press 32
DO WHILE PadOpen
    PadAt 3, 3
    IF PadButton("Edit") THEN
        PadSameLine: PadLabel "beside"
        PadDialog "Edit", 40, 9
        DO WHILE PadDialogOpen
            nm$ = PadInput("Name", nm$, 12)
            size = PadSelect("Size", "S|M|L", size)
            IF PadButton("Drop") THEN _ECHO "drop" + STR$(PadAsk("Drop", "Really?", "Yes|No"))
            IF gpgQN = 6 THEN Screens 1, 20
        LOOP
        _ECHO "edited " + nm$ + " cancelled" + STR$(PadCancelled) + " focused" + STR$(PadFocused)
        times = times + 1
    END IF
    PadLabel "goes on": _ECHO "row" + STR$(gpgRow) + STR$(gpgLastEnd)
    IF times THEN PadClose
LOOP
' four over each other, and a fifth that does not open; left without closing them
Pad "deep"
DO WHILE PadOpen
    IF PadFrame = 1 THEN
        FOR i = 1 TO 5
            PadDialog "Box" + STR$(i), 60 - i * 6, 20 - i * 2: o = PadDialogOpen: s$ = s$ + STR$(o)
        NEXT
        _ECHO "open" + s$
    END IF
    IF PadFrame = 2 THEN _ECHO "deep" + STR$(gpgDeep): PadClose
LOOP

' texts
Pad "ask"
Press 15104: Keys "ab": Press 13: Keys "x": Press 27: Keys "pw": Press 9: Press 13: Press 9: Press 9: Press 13
x = PadOpen
_ECHO "text [" + PadAskText$("Name", "What is it?") + "]" + STR$(PadCancelled)
_ECHO "text [" + PadAskText$("Name", "What is it?", "old") + "]" + STR$(PadCancelled)
_ECHO "text [" + PadAskText$("Secret", "Say it", "", -1) + "]" + STR$(PadCancelled)
_ECHO "text [" + PadAskText$("Name", "", "kept") + "]" + STR$(PadCancelled)

' commands: typed, chosen with the arrows; none; the shortcuts
Keys "le f": Press 13: Press 20480: Press 13: Press 27: Keys "zzz": Press 13: Press 27
_ECHO "[" + PadPalette$("Open file|Close file|Delete file") + "] [" + PadPalette$("Open|Close|Print", "Do") + "] [" + PadPalette$("Open") + "] [" + PadPalette$("Open") + "]"
Pad "keys"
Held 115, 0, -1: Held 83, -1, -1: Press 15104: Keys "pri": Press 13: Press 1: Press 1: Press 1: Held 15104, -1, 0: Press 13
DO WHILE PadOpen
    IF PadShortcut("Ctrl+Shift+S", "Save all") THEN _ECHO "save all"
    IF PadShortcut("Ctrl+S", "Save") THEN _ECHO "save"
    IF PadShortcut("", "Print") THEN _ECHO "print"
    IF PadShortcut("Shift+F1", "Keys") THEN PadKeyHelp
    IF PadShortcut("F1", "Commands") THEN _ECHO "chosen " + PadPalette$
    PadHelpLine
    b$ = PadInput("Hinted", b$, 10): IF PadFrame = 3 THEN PadHint "A hint"
    IF PadFrame = 4 THEN Screens 25, 25
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 2 THEN PadClose
LOOP
Screens 25, 25
SYSTEM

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
' The last whole frame, with what is open over the widgets.
SUB Screens (first AS LONG, last AS LONG)
    DIM r AS LONG
    PCOPY 0, 50: PCOPY 101, 0
    FOR r = first TO last
        IF PadScreenText(r, -1) <> "" THEN _ECHO LTRIM$(STR$(r)) + ": " + PadScreenText(r, -1)
    NEXT
    PCOPY 50, 0
END SUB
