' Boxes, places, headings, text, themes, colours, a smaller screen and the
' busy bar.
'$IMPORT:'glyphpad'
$CONSOLE
Pad "layout", 40, 25
PadTheme "dark"
PadColor "accent", 12
DO WHILE PadOpen
    PadBox "Box", 3, 2, 20, 6
    PadHeading "Inside"
    PadLabel "a line"
    PadBoxEnd
    PadLabel "below the box"
    PadAt 3, 24
    PadLabel "at 3,24"
    PadText 12, 2, "text", 14, 4
    PadAt 14, 2
    PadProgress -1, 10
    PadProgress 0, 10
    PadProgress 1.5, 10
    PadStatus "one|two"
    frames = frames + 1
    IF frames = 2 THEN
        FOR row = 1 TO 25
            IF PadScreenText(row, -1) <> "" THEN _ECHO LTRIM$(STR$(row)) + ": " + PadScreenText(row, -1)
        NEXT
        _ECHO "colours: title" + STR$(SCREEN(1, 1, 1)) + " heading" + STR$(SCREEN(4, 4, 1)) + " text" + STR$(SCREEN(12, 2, 1))
        _ECHO "size" + STR$(PadCols) + STR$(PadRows) + " frame" + STR$(PadFrame)
    END IF
    IF frames = 3 THEN PadClose
LOOP
FOR i = 1 TO 5
    READ t$
    PadTheme t$
    _ECHO t$
NEXT
DATA blue,light,green,mono,unknown
SYSTEM
