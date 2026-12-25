' A tree, a list with ticks, a table that sorts and marks, a log, and PadSort.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_data'
$CONSOLE
DIM tree(0 TO 7) AS STRING, items(1 TO 5) AS STRING, marks(1 TO 5) AS LONG, cells(1 TO 5, 1 TO 3) AS STRING, rowMarks(1 TO 5) AS LONG, lines(1 TO 40) AS STRING
FOR i = 0 TO 7: READ tree(i): NEXT
DATA Fruit,"  Apple","  Pear","    Green pear","    Red pear",Tea,"  ชาเย็น",Water
FOR i = 1 TO 5: READ items(i): NEXT
DATA one,two,three,สี่,five
FOR i = 1 TO 5: FOR j = 1 TO 3: READ cells(i, j): NEXT: NEXT
DATA pear,"1,200",A,Apple,30,B,fig,4,C,เกลือ,4,D,กา,-2,E
Pad "rows"
t = -1
' the tree: Down, Down, Left goes up, Left closes, Down goes to the next, Right opens,
' Right goes in; a click on an arrow; Enter
Press 20480: Press 20480: Press 19200: Press 19200: Press 20480: Press 32: Press 19712: Press 19712: Press 18176: Press 19712: ClickAt 5, 6: Press 13: Press 9
' ticks: Down, Space, Space on the fourth, all, none, a click on a box
Press 20480: Press 32: Press 20224: Press 18432: Press 32: Held 97, 0, -1: Held 97, 0, -1: ClickAt 13, 4: Press 9
' the table: mark a row, sort by its first column, then the second, twice, by a click
Press 20480: Press 32: Press 115: Press 19712: Press 115: ClickAt 3, 55: ClickAt 3, 45: Press 9
Press 18688
DO WHILE PadOpen
    PadAt 3, 3: t = PadTree(tree(), 8, t, 6, 20)
    IF PadChanged THEN _ECHO "tree" + STR$(t)
    IF PadEntered THEN _ECHO "tree entered" + STR$(t)
    PadAt 12, 3: k = PadChecklist(items(), marks(), 5, k, 4, 20)
    IF PadChanged THEN
        s$ = "ticks" + STR$(k) + " :": FOR i = 1 TO 5: s$ = s$ + STR$(marks(i)): NEXT: _ECHO s$
    END IF
    PadAt 3, 40: r = PadGrid("Name:8|Number:7>", cells(), rowMarks(), 5, r, 5, 22)
    IF PadChanged THEN
        s$ = "grid" + STR$(r) + " :": FOR i = 1 TO 5: s$ = s$ + " " + cells(i, 3): IF rowMarks(i) THEN s$ = s$ + "*"
        NEXT: _ECHO s$
    END IF
    IF n < 40 THEN n = n + 1: lines(n) = "log" + STR$(n)
    PadAt 12, 40: PadLog lines(), n, 4, 20
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 5 THEN PadClose
LOOP
Screens 1, 25
' what the program chooses is seen, also inside a closed part
Pad "chosen"
Press 19200: Press 19200
DO WHILE PadOpen
    IF PadFrame = 4 THEN t = 4
    IF PadFrame < 4 THEN t = 0
    t = PadTree(tree(), 8, t, 8, 20, 0)
    IF PadFrame = 6 THEN PadClose
LOOP
_ECHO "chosen" + STR$(t): Screens 3, 10
' nothing in them
Pad "none"
Press 20480: Press 13: Press 32: Press 9: Press 20480: Press 32: Press 9: Press 20480: Press 115: Press 32: Press 9: Press 18432
DO WHILE PadOpen
    a = PadTree(tree(), 0, a, 2, 20): b = PadChecklist(items(), marks(), 0, b, 2, 20)
    c = PadGrid("Name", cells(), rowMarks(), 0, c, 2, 20): PadLog lines(), 0, 2, 20
    IF gpgQN = 0 THEN PadClose
LOOP
_ECHO "none" + STR$(a) + STR$(b) + STR$(c)
DIM th(1 TO 9, 1 TO 1) AS STRING
FOR i = 1 TO 9: READ th(i, 1): NEXT
DATA ไก่,ข้าว,กา,เก,ขาว,แก,กก,b,A
PadSort th(), 9, 1: s$ = "": FOR i = 1 TO 9: s$ = s$ + " " + th(i, 1): NEXT: _ECHO "sorted" + s$
PadSort th(), 9, 1, -1: s$ = "": FOR i = 1 TO 9: s$ = s$ + " " + th(i, 1): NEXT: _ECHO "down" + s$
PadSort th(), 9, 5: PadSort th(), 99, 1: PadSort th(), 0, 1
SYSTEM

' Puts keys and clicks in the queue of the module: it hands out one for each frame.
SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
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
