' The menu bar: F10, the arrows, Enter, Esc and the mouse.
'$IMPORT:'glyphpad'
$CONSOLE
Pad "menus"
DO WHILE PadOpen
    pick$ = PadMenu("File:New,Open,-,Quit|Edit:Copy,Paste|Help:About")
    IF pick$ <> "" THEN _ECHO "pick " + pick$
    IF snap = 0 AND SCREEN(4, 2) <> 32 THEN ' the first time a menu is open
        snap = -1
        FOR row = 1 TO 8
            IF PadScreenText(row, -1) <> "" THEN _ECHO LTRIM$(STR$(row)) + ": " + PadScreenText(row, -1)
        NEXT
    END IF
    IF pick$ = "File:Quit" THEN PadClose
    IF PadButton("Under the menu") THEN _ECHO "button"
    IF PadKey("Esc") THEN _ECHO "esc reached the program"
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_menus.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
KILL "glyphpad_menus.ready"
SYSTEM
