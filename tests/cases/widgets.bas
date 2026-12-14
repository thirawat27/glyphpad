' Buttons, ticks, choices and a text box with the keyboard and the mouse.
'$IMPORT:'glyphpad'
$CONSOLE
Pad "widgets"
size = 1
DO WHILE PadOpen
    PadLabel "A label"
    IF PadButton("Save") THEN _ECHO "save"
    PadSameLine
    IF PadButton("Quit") THEN _ECHO "quit": PadClose
    agree = PadCheck("Agree", agree)
    IF PadChanged THEN _ECHO "agree" + STR$(agree)
    size = PadRadio("Small", size, 1)
    size = PadRadio("Large", size, 2)
    IF PadChanged THEN _ECHO "size" + STR$(size)
    who$ = PadInput("Name", who$, 10)
    IF PadChanged THEN _ECHO "name [" + who$ + "]"
    IF PadEntered THEN _ECHO "entered [" + who$ + "]"
    PadProgress .5, 10
    PadStatus "F1 Help|Esc Quit"
    IF PadKey("F1") THEN _ECHO "help"
    IF PadKey("Ctrl+S") THEN _ECHO "ctrl s"
    IF PadKey("q") THEN _ECHO "q key"
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_widgets.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
FOR r = 1 TO 25
    IF PadScreenText(r) <> "" THEN _ECHO LTRIM$(STR$(r)) + ": " + PadScreenText(r, -1)
NEXT
KILL "glyphpad_widgets.ready"
SYSTEM
