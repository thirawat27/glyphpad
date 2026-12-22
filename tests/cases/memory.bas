' What is kept from frame to frame: the focus when widgets come and go, the caret of
' many fields, the row a program chose, and variables that stay as they were.
'$IMPORT:'glyphpad'
$CONSOLE
DIM items(1 TO 40000) AS STRING, cells(1 TO 60, 1 TO 1) AS STRING, chosen AS LONG
FOR i = 1 TO 40000: items(i) = "item" + STR$(i): NEXT
FOR i = 1 TO 60: cells(i, 1) = "row" + STR$(i): NEXT
Pad "memory"

' a button above the field comes when there is text, one below counts its presses
DO WHILE PadOpen
    IF LEN(t$) > 0 THEN IF PadButton("Clear") THEN t$ = "": _ECHO "cleared"
    t$ = PadInput("Name", t$, 10)
    IF PadChanged THEN _ECHO "name [" + t$ + "]"
    IF PadButton("Pressed" + STR$(n)) THEN n = n + 1: _ECHO "presses" + STR$(n)
    IF n < 3 THEN IF PadButton("Same") THEN _ECHO "first same"
    IF PadButton("Same") THEN _ECHO "second same": PadClose
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_memory.1" FOR OUTPUT AS #1: CLOSE #1
LOOP

' more fields than are remembered, one after the other: the last ones still are
Pad "memory"
t$ = "abc"
DO WHILE PadOpen
    record = record + 1: IF record > 210 THEN record = 210
    PadId "field" + STR$(record): t$ = PadInput("Field", t$, 10)
    IF PadChanged THEN _ECHO "field" + STR$(record) + " [" + t$ + "]"
    IF PadEntered THEN PadClose
    ready = ready + 1
    IF ready = 215 THEN PadFocus: OPEN "glyphpad_memory.2" FOR OUTPUT AS #1: CLOSE #1
LOOP

' a row the program chooses is shown; the wheel may still scroll away from it
Pad "memory"
chosen = 30: r = 50: far& = 32760
DO WHILE PadOpen
    PadAt 3, 3: chosen = PadList(items(), 50, chosen, 5, 20)
    PadAt 3, 30: r = PadTable("Name", cells(), 60, r, 5, 20)
    PadAt 12, 3: far& = PadList(items(), 40000, far&, 5, 20)
    IF PadChanged THEN _ECHO "far" + STR$(far&) + STR$(gpgsScroll(gpSlot("list" + CHR$(0) + "2")))
    turn = turn + 1
    SELECT CASE turn
        CASE 1: _ECHO "first frame " + Tops$
        CASE 2: chosen = 2: r = 0
        CASE 3: _ECHO "then " + Tops$: gpPush 3, 1, 5, 5
        CASE 5: _ECHO "scrolled " + Tops$
        CASE 6: PadFocus: OPEN "glyphpad_memory.3" FOR OUTPUT AS #1: CLOSE #1
    END SELECT
    IF PadKey("Esc") THEN PadClose
LOOP

part! = 3: ink& = -1: paper& = -1
Pad "memory"
x = PadOpen
PadProgress part!, 10: PadText 10, 3, "x", ink&, paper&
_ECHO "unchanged" + STR$(part!) + STR$(ink&) + STR$(paper&)
FOR i = 1 TO 3: KILL "glyphpad_memory." + _TOSTR$(i): NEXT
SYSTEM

FUNCTION Tops$
    Tops$ = "[" + _TRIM$(LEFT$(PadScreenText(3, -1), 20)) + "] [" + _TRIM$(MID$(PadScreenText(4, -1), 30, 15)) + "]"
END FUNCTION
