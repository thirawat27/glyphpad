' Columns, a grid, a scroll area, a split, styles and colours by name, big letters,
' charts and the other things that only show.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_layout'
'$IMPORT:'glyphpad_data'
'$IMPORT:'glyphpad_forms'
$CONSOLE
DIM v(1 TO 12) AS DOUBLE
FOR i = 1 TO 12: READ v(i): NEXT
DATA 1,2,3,4,5,6,7,8,4,0,-2,8
Pad "places"
DO WHILE PadOpen
    PadColumns "10|*|25%", 1
    PadLabel "a1": PadLabel "a2": PadColumn: PadRule "Mid": PadColumn: PadRule
    PadColumn: PadLabel "b1": PadColumn: PadColumns "*|*", 0: PadRule: PadColumn: PadLabel "in2": PadColumnsEnd: PadLabel "below"
    PadColumnsEnd
    PadLabel "under"
    PadParagraph "A text that is cut at its spaces into lines.", 20
    PadBig "Hi!"
    PadSpark v(), 12, 8, 2: PadSameLine: PadSpark v(), 12
    PadBars "one|สอง|three", v(), 3, 30
    PadGauge "CPU", 75, 0, 100, 8, 70: _ECHO "alarm" + STR$(SCREEN(gpgLastRow, 8, 1)): PadGauge "", 1.255, 0, 0, 4
    PadSteps "Start|Options|Ready", 2
    PadSpinner "busy"
    PadClose
LOOP
Screens 3, 25
_ECHO "colours" + STR$(PadColorOf("Light Blue")) + STR$(PadColorOf("accent")) + STR$(PadColorOf("7")) + STR$(PadColorOf("16")) + STR$(PadColorOf("mauve")) + STR$(PadColorOf(""))
n = 0: FOR i = 1 TO 10: PadTheme gpMenuPart$(PadThemes$, i): n = n * 2 + gpgBg: NEXT: _ECHO "themes" + STR$(n)
PadTheme "blue"

' a style is for the widgets after it, also when the theme changes meanwhile
Pad "styles"
DO WHILE PadOpen
    PadStyle "text: yellow,back:red,none:1,accent:nothing": PadLabel "styled"
    PadColor "text", 11: PadLabel "still": PadStyle "": PadLabel "plain"
    PadEnable 0: PadLabel "off": PadEnable -1: PadLabel "on": PadEnable 0
    IF PadFrame = 2 THEN
        FOR i = 3 TO 7: _ECHO PadScreenText(i) + STR$(SCREEN(i, 3, 1)): NEXT
        PadClose
    END IF
LOOP
PadTheme "blue"

' ten fields in an area of three rows: Tab goes to those outside, and it scrolls; the
' wheel; a click on a row that is outside does nothing; a long text takes the keys itself
Pad "area"
FOR i = 1 TO 5: Press 9: NEXT
Keys "x": gpPush 3, -1, 5, 4: ClickAt 6, 10: Press 9: Press 20736
FOR i = 1 TO 8: Press 9: NEXT
Press 20480: Press 20224: Press 18432
DO WHILE PadOpen
    PadLabel "above"
    PadArea "fields", 3, 30
    FOR i = 1 TO 10
        IF i = 6 THEN f$ = PadInput("Field 6", f$, 8) ELSE IF PadButton("Button" + STR$(i)) THEN _ECHO "button" + STR$(i)
    NEXT
    PadAreaEnd
    IF PadButton("Below") THEN _ECHO "below"
    PadArea "text", 2, 30
    FOR i = 1 TO 6: PadLabel "line" + STR$(i): NEXT
    PadAreaEnd
    IF PadFrame = 8 OR PadFrame = 11 THEN _ECHO "frame" + STR$(PadFrame): Screens 3, 10
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 2 THEN PadClose
LOOP
_ECHO "end [" + f$ + "]": Screens 3, 10

' a split that is moved with the keys, to its ends
Pad "split"
c = 20
Press 19200: Press 19712: Press 19712: Press 19712: Press 19712
DO WHILE PadOpen
    c = PadSplit(c, 10, 22, 3, 2): IF PadChanged THEN _ECHO "split" + STR$(c)
    IF gpgQN = 0 THEN PadClose
LOOP
Screens 3, 5
SYSTEM

' Puts keys and clicks in the queue of the module: it hands out one for each frame.
SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
SUB Keys (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s): gpPush 1, ASC(s, i), 0, 0: NEXT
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
