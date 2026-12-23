' Lists and tables without a width stay inside their box and the screen, and a bar of
' two characters.
'$IMPORT:'glyphpad'
$CONSOLE
DIM items(1 TO 9) AS STRING, cells(1 TO 9, 1 TO 2) AS STRING
FOR i = 1 TO 9: items(i) = "item" + STR$(i): cells(i, 1) = "row" + STR$(i): cells(i, 2) = "x": NEXT
Pad "widths"
DO WHILE PadOpen
    ' beside a label and at a place in a box, then after the box
    PadBox "box", 2, 3, 40, 11
    PadLabel "Choose:"
    PadSameLine
    a = PadList(items(), 9, a, 3)
    PadAt 7, 20
    b = PadTable("Name|Tag:4", cells(), 9, b, 2)
    PadAt 11, 5
    PadLabel "still inside"
    PadBoxEnd
    c = PadList(items(), 9, c, 2)
    ' at a place on the screen, with and without a width, and at the left again
    PadAt 16, 50
    d = PadList(items(), 9, d, 2)
    PadAt 16, 3, 20
    PadLabel "At:"
    PadSameLine
    e = PadList(items(), 9, e, 2)
    PadAt 19, 1, 80
    f = PadList(items(), 9, f, 2)
    PadAt 22, 3
    PadProgress .5, 2
    frames = frames + 1
    IF frames = 3 THEN
        FOR r = 1 TO 25
            IF PadScreenText(r) <> "" THEN _ECHO RIGHT$(" " + LTRIM$(STR$(r)), 2) + ": " + PadScreenText(r, -1)
        NEXT
        EXIT DO
    END IF
LOOP
SYSTEM
