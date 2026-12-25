'===============================================================================
' glyphpad_layout ('$IMPORT:'glyphpad_layout')
'===============================================================================
' More places for widgets, beside PadAt, PadSameLine and PadBox: columns, a part of the
' screen that scrolls, and a line between two parts that the mouse drags:
'
'   '$IMPORT:'glyphpad_layout'
'   PadColumns "30%|*"
'   PadLabel "left": PadColumn: PadLabel "right"
'   PadColumnsEnd
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'

' columns, one set in another: the first row, the lowest row, the widths and
' places, which one it is
DIM SHARED gpgcTop(1 TO 8) AS LONG, gpgcLow(1 TO 8) AS LONG, gpgcAt(1 TO 8) AS LONG, gpgcCount(1 TO 8) AS LONG
DIM SHARED gpgcLeft(1 TO 8) AS LONG, gpgcWidth(1 TO 8) AS LONG, gpgcEdge(1 TO 8) AS LONG
DIM SHARED gpgcX(1 TO 8, 1 TO 16) AS LONG, gpgcW(1 TO 8, 1 TO 16) AS LONG

' scroll areas, one in another
DIM SHARED gpgaSlot(1 TO 8) AS LONG, gpgaRow(1 TO 8) AS LONG, gpgaCol(1 TO 8) AS LONG, gpgaW(1 TO 8) AS LONG, gpgaH(1 TO 8) AS LONG
DIM SHARED gpgaNext(1 TO 8) AS LONG, gpgaLeft(1 TO 8) AS LONG, gpgaWidth(1 TO 8) AS LONG, gpgaEdge(1 TO 8) AS LONG, gpgaN(1 TO 8) AS LONG, gpgaKey(1 TO 8) AS STRING
DIM SHARED gpgaTop(1 TO 8) AS LONG, gpgaBottom(1 TO 8) AS LONG, gpgaFrom(1 TO 8) AS LONG, gpgaTo(1 TO 8) AS LONG

' Puts the widgets after it into columns beside each other: widths$ is one width for
' each column, as characters, per cent, or * for a share of the rest: "20|*",
' "30%|*|*". PadColumn goes to the next column, and after the last one to the first
' column of a new row, so a grid is made the same way. gap characters are between
' two columns.
SUB PadColumns (widths AS STRING, OPTIONAL gap AS LONG = 2)
    DIM n AS LONG, i AS LONG, k AS LONG, x AS LONG, w AS LONG, room AS LONG, rest AS LONG, shares AS LONG, part AS STRING, given AS LONG
    IF gpgColN = 8 THEN EXIT SUB
    k = gpgColN + 1: gpgColN = k
    gpgcLeft(k) = gpgLeft: gpgcWidth(k) = gpgWidth: gpgcEdge(k) = gpgEdge
    n = gpMenuCount(widths): IF n > 16 THEN n = 16
    room = gpgWidth - gap * (n - 1): rest = room
    FOR i = 1 TO n
        part = _TRIM$(gpMenuPart$(widths, i))
        IF part = "*" OR part = "" THEN
            shares = shares + 1: gpgcW(k, i) = 0
        ELSE
            w = VAL(part): IF RIGHT$(part, 1) = "%" THEN w = INT(room * VAL(part) / 100)
            IF w < 1 THEN w = 1
            gpgcW(k, i) = w: rest = rest - w
        END IF
    NEXT
    x = gpgLeft
    FOR i = 1 TO n
        IF gpgcW(k, i) = 0 THEN
            given = given + 1
            w = rest \ shares: IF given <= rest MOD shares THEN w = w + 1
            IF w < 1 THEN w = 1
            gpgcW(k, i) = w
        END IF
        gpgcX(k, i) = x: x = x + gpgcW(k, i) + gap
    NEXT
    gpgcTop(k) = gpgRow: gpgcLow(k) = gpgRow: gpgcCount(k) = n
    gpColumnAt 1
END SUB

' The next column of the last PadColumns.
SUB PadColumn
    DIM k AS LONG
    k = gpgColN: IF k = 0 THEN EXIT SUB
    IF gpgRow > gpgcLow(k) THEN gpgcLow(k) = gpgRow
    IF gpgcAt(k) = gpgcCount(k) THEN
        gpgcTop(k) = gpgcLow(k)
        gpColumnAt 1
    ELSE
        gpColumnAt gpgcAt(k) + 1
    END IF
END SUB

' Ends the last PadColumns: the next widget goes below the longest column.
SUB PadColumnsEnd
    DIM k AS LONG
    k = gpgColN: IF k = 0 THEN EXIT SUB
    IF gpgcLow(k) > gpgRow THEN gpgRow = gpgcLow(k)
    gpgLeft = gpgcLeft(k): gpgCol = gpgLeft: gpgWidth = gpgcWidth(k): gpgEdge = gpgcEdge(k): gpgSame = 0
    gpgColN = k - 1
END SUB

SUB gpColumnAt (i AS LONG)
    DIM k AS LONG
    k = gpgColN: gpgcAt(k) = i
    gpgRow = gpgcTop(k): gpgLeft = gpgcX(k, i): gpgCol = gpgLeft: gpgWidth = gpgcW(k, i): gpgSame = 0
    gpgEdge = gpgLeft + gpgWidth - 1
    IF gpgEdge > gpgcEdge(k) THEN gpgEdge = gpgcEdge(k)
END SUB

' A part of the screen, height rows high, that scrolls: the widgets after it go
' inside, as many as there are, until PadAreaEnd. The widget with the keyboard is
' always scrolled to; the wheel, PgUp and PgDn scroll too. id$ is its name.
SUB PadArea (id AS STRING, height AS LONG, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, w AS LONG, k AS LONG, slot AS LONG
    IF gpgAreaN = 8 THEN EXIT SUB
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 4 THEN w = 4
    gpPlace w, height, r, c
    k = gpgAreaN + 1
    gpgaKey(k) = gpKey$("area", id)
    slot = gpSlot(gpgaKey(k))
    gpgaSlot(k) = slot: gpgaRow(k) = r: gpgaCol(k) = c: gpgaW(k) = w: gpgaH(k) = height
    gpgaNext(k) = gpgRow: gpgaLeft(k) = gpgLeft: gpgaWidth(k) = gpgWidth: gpgaEdge(k) = gpgEdge: gpgaN(k) = gpgN: gpgaHas(k) = 0
    gpgaTop(k) = gpgClipTop: gpgaBottom(k) = gpgClipBottom: gpgaFrom(k) = gpgClipLeft: gpgaTo(k) = gpgClipRight
    gpgAreaN = k
    IF r > gpgClipTop THEN gpgClipTop = r
    IF r + height - 1 < gpgClipBottom THEN gpgClipBottom = r + height - 1
    IF c > gpgClipLeft THEN gpgClipLeft = c
    IF c + w - 3 < gpgClipRight THEN gpgClipRight = c + w - 3
    gpgRow = r - gpgsScroll(slot): gpgLeft = c: gpgCol = c: gpgWidth = w - 2: gpgEdge = c + w - 3: gpgSame = 0
END SUB

' Ends the last PadArea: the next widget goes below it.
SUB PadAreaEnd
    DIM k AS LONG, r AS LONG, c AS LONG, w AS LONG, h AS LONG, slot AS LONG, sc AS LONG, rows AS LONG, f AS LONG, seen AS STRING, at AS LONG
    k = gpgAreaN: IF k = 0 THEN EXIT SUB
    gpgAreaN = k - 1
    slot = gpgaSlot(k): r = gpgaRow(k): c = gpgaCol(k): w = gpgaW(k): h = gpgaH(k): sc = gpgsScroll(slot)
    rows = gpgRow - r + sc
    gpgRow = gpgaNext(k): gpgLeft = gpgaLeft(k): gpgCol = gpgLeft: gpgWidth = gpgaWidth(k): gpgEdge = gpgaEdge(k): gpgSame = 0
    gpgClipTop = gpgaTop(k): gpgClipBottom = gpgaBottom(k): gpgClipLeft = gpgaFrom(k): gpgClipRight = gpgaTo(k)
    gpgLastRow = r: gpgLastCol = c: gpgLastEnd = c + w: gpgLastW = w: gpgLastH = h
    IF gpgaHas(k) THEN
        ' another widget has the keyboard than in the last frame: it is shown
        seen = gpgFocusKey + STR$(gpgFocusNth)
        IF gpgsText(slot) <> seen THEN
            gpgsText(slot) = seen
            at = gpgaSeeRow(k) - r + sc ' its first row in the area, from 0
            IF at + gpgaSeeH(k) > sc + h THEN sc = at + gpgaSeeH(k) - h
            IF at < sc THEN sc = at
        END IF
        IF gpTake(18688) THEN sc = sc - (h - 1)
        IF gpTake(20736) THEN sc = sc + (h - 1)
    ELSE
        gpgsText(slot) = ""
        IF rows > h AND gpgN = gpgaN(k) THEN
            ' nothing in it takes the keyboard, so it does
            f = gpFocusable(gpgaKey(k), r, c, w, h)
            IF f THEN gpScrollKeys sc, rows, h
        END IF
    END IF
    IF gpgWheel <> 0 AND gpInside(r, c, w, h) THEN sc = sc + gpgWheel * 3: gpgWheel = 0
    IF rows > h THEN gpDragBar gpgaKey(k), r, c + w - 1, h, sc, rows
    IF sc > rows - h THEN sc = rows - h
    IF sc < 0 THEN sc = 0
    gpgsScroll(slot) = sc
    IF rows > h THEN
        gpScrollBar r, c + w - 1, h, sc, rows
        IF f THEN gpPut r + INT((h - 1) * sc / (rows - h) + 0.5), c + w - 1, CHR$(219), gpgAccent, gpgFieldBg
    END IF
END SUB

' A line down the screen that the mouse drags, or Left and Right while it has the
' keyboard: gives back the column it is in, from lowest to highest. The program puts
' its boxes to the left and right of it.
FUNCTION PadSplit% (col AS LONG, lowest AS LONG, highest AS LONG, row AS LONG, OPTIONAL height AS LONG = 0)
    DIM v AS LONG, h AS LONG, i AS LONG, f AS LONG, id AS STRING
    h = height: IF h <= 0 THEN h = gpgRows - row
    v = col
    id = gpKey$("split", "")
    f = gpFocusable(id, row, v, 1, h)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(19200) THEN v = v - 1
        IF gpTake(19712) THEN v = v + 1
    END IF
    IF gpDragged(id, row, col, 1, h) THEN v = gpgMx
    IF v > highest THEN v = highest
    IF v < lowest THEN v = lowest
    IF v <> col THEN gpgChanged = -1
    FOR i = 0 TO h - 1
        IF f THEN gpPut row + i, v, CHR$(186), gpgFocusFg, gpgFocusBg ELSE gpPut row + i, v, CHR$(179), gpgLine, gpgBg
    NEXT
    PadSplit% = v
END FUNCTION
