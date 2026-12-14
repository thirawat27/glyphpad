' A list and a table: keys, the wheel, the mouse, scrolling and Enter.
'$IMPORT:'glyphpad'
$CONSOLE
DIM items(0 TO 29) AS STRING, cells(1 TO 20, 1 TO 3) AS STRING
FOR i = 0 TO 29: items(i) = "item" + STR$(i): NEXT
FOR i = 1 TO 20: cells(i, 1) = "row" + STR$(i): cells(i, 2) = LTRIM$(STR$(i * i)): cells(i, 3) = "x": NEXT
Pad "lists"
chosen = -1
DO WHILE PadOpen
    PadAt 3, 3
    chosen = PadList(items(), 30, chosen, 6, 20)
    IF PadChanged THEN _ECHO "list" + STR$(chosen)
    IF PadEntered THEN _ECHO "list entered" + STR$(chosen)
    PadAt 3, 30
    r = PadTable("Name|Square:8>|Tag:4", cells(), 20, r, 5, 30)
    IF PadChanged THEN _ECHO "table" + STR$(r)
    IF PadEntered THEN _ECHO "table entered" + STR$(r)
    PadAt 12, 3
    none = PadList(items(), 0, none, 3, 20)
    IF PadKey("Esc") THEN PadClose
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_lists.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
FOR row = 1 TO 25
    IF PadScreenText(row) <> "" THEN _ECHO LTRIM$(STR$(row)) + ": " + PadScreenText(row, -1)
NEXT
KILL "glyphpad_lists.ready"
SYSTEM
