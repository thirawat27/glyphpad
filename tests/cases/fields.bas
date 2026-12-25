' Fields: a password, a number, a slider, a switch, a list that drops down, choices to
' type, tabs, a section, and widgets that are off. The keys are put in the queue of
' the module, one for each frame.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
$CONSOLE
Pad "fields"
pass$ = "กข": n# = 5: v# = 2.5: pick = 0: tabNow = 1: more = 0: city$ = "": seen = -1
Keys "a": Keys CHR$(8) + CHR$(8)
Tab: Press 18432: Press 18432: Press 20480: Press 8: Keys "42": Press 13: Keys "9": Press 8: Press 8: Press 8: Keys "x-7": Tab
Press 19712: Press 19712: Press 19200: Press 20224: Press 19712: Press 18176: Tab
Press 32: Press 13: Press 32: Tab
Press 19712: Press 32: Press 20480: Press 20480: Press 13: Press 13: Press 103: Press 27: Press 13: Keys "s": Press 13: Tab
Keys "an": Press 20480: Press 20480: Press 13: Press 20480: Press 27: Press 8: Tab
Press 19712: Press 19712: Press 19712: Press 19200: Tab
Press 13: Tab
Keys "z"
DO WHILE PadOpen
    pass$ = PadPassword("Pass", pass$, 8): IF PadChanged THEN _ECHO "pass " + pass$ + STR$(gpIsUtf8(pass$))
    n# = PadNumber("Age", n#, 0, 120): IF PadChanged THEN _ECHO "age" + STR$(n#)
    v# = PadSlider("Size", v#, 0, 4, .5, 9): IF PadChanged THEN _ECHO "size" + STR$(v#)
    on1 = PadSwitch("Sound", on1): IF PadChanged THEN _ECHO "sound" + STR$(on1)
    pick = PadSelect("Fruit", "Apple|Grape|Kiwi|Strawberry", pick): IF PadChanged THEN _ECHO "fruit" + STR$(pick)
    city$ = PadCombo("City", city$, "Bangkok|Chiang Mai|Lampang|Nan|Yala", 12): IF PadChanged THEN _ECHO "city [" + city$ + "]"
    tabNow = PadTabs("One|Two|สาม", tabNow): IF PadChanged THEN _ECHO "tab" + STR$(tabNow)
    more = PadSection("More", more): IF PadChanged THEN _ECHO "more" + STR$(more)
    IF more THEN
        PadEnable 0
        x$ = PadInput("Off", "cannot", 10): IF PadButton("Never") THEN _ECHO "never"
        PadEnable -1
        y$ = PadInput("On", y$, 10): IF PadChanged THEN _ECHO "on " + y$
    END IF
    IF gpgPopKey <> "" AND gpgPopSel = 3 AND shown = 0 THEN shown = -1: at = PadFrame + 1
    IF PadFrame = at AND at > 0 THEN Screens
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 3 THEN PadClose
LOOP
Screens
SYSTEM

SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
SUB Keys (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s): gpPush 1, ASC(s, i), 0, 0: NEXT
END SUB
SUB Tab
    Press 9
END SUB
SUB Screens
    DIM r AS LONG
    FOR r = 3 TO PadRows
        IF PadScreenText(r, -1) <> "" THEN _ECHO LTRIM$(STR$(r)) + ": " + PadScreenText(r, -1)
    NEXT
END SUB
