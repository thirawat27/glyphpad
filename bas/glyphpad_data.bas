'===============================================================================
' glyphpad_data ('$IMPORT:'glyphpad_data')
'===============================================================================
' Trees, lists with ticks, tables that sort, logs, charts and big letters:
'
'   '$IMPORT:'glyphpad_data'
'   row = PadGrid("Name|Age:6>", cells$(), marks&(), count, row, 10)
'   PadBars "Mon|Tue|Wed", sales#(), 3
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_sort'

' A heading in big letters, 4 rows high (8 when it has letters outside code page
' 437, such as Thai). About 10 letters fit across 80 characters.
SUB PadBig (text AS STRING, OPTIONAL colour AS LONG = -1)
    DIM slot AS LONG, r AS LONG, c AS LONG, i AS LONG, n AS LONG, fg AS LONG, w AS LONG, keep AS STRING
    keep = gpgNextId: gpgNextId = ""
    slot = gpSlot(gpKey$("big", text))
    gpgNextId = keep
    IF gpgsText(slot) = "" THEN gpgsText(slot) = gpBigText$(text)
    fg = colour: IF fg < 0 THEN fg = gpgAccent
    n = gpMenuCount(gpgsText(slot))
    w = LEN(gpMenuPart$(gpgsText(slot), 1))
    gpPlace w, n, r, c
    FOR i = 1 TO n
        gpPut r + i - 1, c, gpMenuPart$(gpgsText(slot), i), fg, gpgBg
    NEXT
END SUB

' A value between lowest and highest as a bar with the number after it. From alarm on
' it is red.
SUB PadGauge (caption AS STRING, value AS DOUBLE, lowest AS DOUBLE, highest AS DOUBLE, OPTIONAL wide AS LONG = 20, OPTIONAL alarm AS DOUBLE = 1D+300)
    DIM r AS LONG, c AS LONG, lw AS LONG, n AS LONG, t AS STRING, hue AS LONG, w AS LONG
    w = wide: IF w < 1 THEN w = 1
    IF caption <> "" THEN lw = gpCells(caption) + 2
    t = gpShort$(value)
    gpPlace lw + w + 1 + LEN(t), 1, r, c
    n = gpPart(value, lowest, highest, w)
    hue = gpgAccent: IF value >= alarm THEN hue = gpAlarm(gpgBg)
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw, STRING$(n, 219), hue, gpgBg
    gpPut r, c + lw + n, STRING$(w - n, 176), hue, gpgBg
    gpPut r, c + lw + w + 1, t, gpgFg, gpgBg
END SUB

' The last values of values(1 TO count) as columns beside each other, between the
' lowest and the highest of them: a line that shows how something went. height rows
' give twice as many steps.
SUB PadSpark (values() AS DOUBLE, count AS LONG, OPTIONAL wide AS LONG = 0, OPTIONAL height AS LONG = 1)
    DIM w AS LONG, h AS LONG, first AS LONG, i AS LONG, k AS LONG, lo AS DOUBLE, hi AS DOUBLE, r AS LONG, c AS LONG, n AS LONG, t AS STRING, seen AS LONG
    w = wide: IF w <= 0 THEN w = count
    IF w > gpRoom THEN w = gpRoom
    IF w < 1 THEN w = 1
    h = height: IF h < 1 THEN h = 1
    gpPlace w, h, r, c
    first = count - w + 1: IF first < 1 THEN first = 1
    FOR i = first TO count
        IF gpIsFinite(values(i)) THEN
            IF seen = 0 OR values(i) < lo THEN lo = values(i)
            IF seen = 0 OR values(i) > hi THEN hi = values(i)
            seen = -1
        END IF
    NEXT
    IF count < 1 THEN EXIT SUB
    REDIM steps(first TO count) AS LONG
    FOR i = first TO count
        ' half rows; values that are all the same are in the middle
        steps(i) = -1
        IF gpIsFinite(values(i)) THEN IF hi > lo THEN steps(i) = gpPart(values(i), lo, hi, h * 2) ELSE steps(i) = h
    NEXT
    FOR k = 0 TO h - 1
        t = SPACE$(count - first + 1)
        FOR i = first TO count
            n = steps(i)
            IF n >= k * 2 + 2 THEN
                MID$(t, i - first + 1, 1) = CHR$(219)
            ELSEIF n = k * 2 + 1 THEN
                MID$(t, i - first + 1, 1) = CHR$(220)
            ELSEIF n = 0 AND k = 0 THEN
                MID$(t, i - first + 1, 1) = "_"
            END IF
        NEXT
        gpPut r + h - 1 - k, c, t, gpgAccent, gpgBg
    NEXT
END SUB

' A bar for each of values(1 TO count), with its name from names$, "Mon|Tue|Wed", and
' its number. The longest bar is the highest value; one below 0 has none.
SUB PadBars (names AS STRING, values() AS DOUBLE, count AS LONG, OPTIONAL wide AS LONG = 0)
    DIM w AS LONG, i AS LONG, r AS LONG, c AS LONG, lw AS LONG, nw AS LONG, most AS DOUBLE, n AS LONG, room AS LONG, parts AS LONG
    IF count < 1 THEN EXIT SUB
    w = wide: IF w <= 0 THEN w = gpRoom
    gpPlace w, count, r, c
    gpSplit names, parts
    FOR i = 1 TO count
        IF i <= parts THEN IF gpCells(gpgPart(i)) > lw THEN lw = gpCells(gpgPart(i))
        IF LEN(gpShort$(values(i))) > nw THEN nw = LEN(gpShort$(values(i)))
        IF gpIsFinite(values(i)) THEN IF values(i) > most THEN most = values(i)
    NEXT
    room = w - lw - nw - 2: IF room < 1 THEN room = 1
    FOR i = 1 TO count
        IF i <= parts THEN gpPut r + i - 1, c, gpgPart(i), gpgFg, gpgBg
        n = 0: IF most > 0 AND gpIsFinite(values(i)) THEN n = gpPart(values(i), 0, most, room * 2)
        gpPut r + i - 1, c + lw + 1, STRING$(n \ 2, 219), gpgAccent, gpgBg
        IF n MOD 2 THEN gpPut r + i - 1, c + lw + 1 + n \ 2, CHR$(221), gpgAccent, gpgBg
        gpPut r + i - 1, c + lw + 2 + (n + 1) \ 2, gpShort$(values(i)), gpgFg, gpgBg
    NEXT
END SUB

' A tree of count items: two spaces before a text for each step that it is inside the
' one above, "Fruit", "  Apple", "  Pear", "    Green pear". Gives back the index of
' the chosen item as PadList does, or -1. Right opens an item and Left closes it, or
' they go to the first one in it and to the one it is in; Space and a click on its
' arrow do both. Enter or a double press makes PadEntered -1. opened 0 starts with all
' of them closed. PadId gives a tree its own memory of what is open.
FUNCTION PadTree& (items() AS STRING, all AS LONG, index AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0, OPTIONAL opened AS LONG = -1)
    DIM r AS LONG, c AS LONG, w AS LONG, f AS LONG, lb AS LONG, slot AS LONG, id AS STRING, i AS LONG, n AS LONG, cur AS LONG, row AS LONG, was AS LONG
    DIM shut AS STRING, k AS LONG, hide AS LONG, path AS STRING, fg AS LONG, bg AS LONG, t AS STRING, flip AS LONG, hit AS LONG, count AS LONG
    lb = LBOUND(items)
    count = all: IF count < 0 THEN count = 0
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 6 THEN w = 6
    gpPlace w, height, r, c
    id = gpListKey$("tree")
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height)
    cur = index - lb + 1: IF cur < 0 OR cur > count THEN cur = 0
    was = cur
    ' how many steps each item is inside, and the one that it is in: up
    REDIM lv(0 TO count + 1) AS LONG, up(0 TO count) AS LONG, seen(0 TO count) AS LONG, shutNow(0 TO count) AS LONG
    FOR i = 1 TO count
        lv(i) = gpLevel(items(lb + i - 1)): k = i - 1
        DO WHILE k > 0
            IF lv(k) < lv(i) THEN EXIT DO
            k = up(k)
        LOOP
        up(i) = k
    NEXT
    ' what is not as it was at the start: the paths of the items, each in CHR$(1)
    shut = gpgsText(slot)
    IF cur > 0 AND cur <> gpgsB(slot) THEN
        ' the program chose it: what it is in opens
        i = up(cur)
        DO WHILE i > 0
            path = gpTreePath$(items(), lb, up(), i)
            IF (INSTR(shut, path) > 0) = (opened <> 0) THEN gpFlip shut, path
            i = up(i)
        LOOP
    END IF
    hide = -1
    FOR i = 1 TO count
        IF hide >= 0 AND lv(i) <= hide THEN hide = -1
        IF hide < 0 THEN
            n = n + 1: seen(n) = i
            IF lv(i + 1) > lv(i) THEN ' it has others in it
                shutNow(i) = (opened = 0)
                IF shut <> "" THEN shutNow(i) = ((INSTR(shut, gpTreePath$(items(), lb, up(), i)) > 0) = (opened <> 0))
                IF shutNow(i) THEN hide = lv(i)
            END IF
        END IF
        IF i = cur THEN row = n
    NEXT
    row = gpPickRow(slot, f, r, c, w, height, n, n, row, hit)
    IF row > 0 THEN cur = seen(row) ELSE cur = 0
    IF f AND cur > 0 THEN
        IF gpTake(19712) THEN ' Right
            IF lv(cur + 1) > lv(cur) THEN IF shutNow(cur) THEN flip = cur ELSE cur = cur + 1
        END IF
        IF gpTake(19200) THEN ' Left
            IF lv(cur + 1) > lv(cur) AND shutNow(cur) = 0 THEN
                flip = cur
            ELSEIF up(cur) > 0 THEN
                cur = up(cur)
            END IF
        END IF
        IF gpTake(32) THEN IF lv(cur + 1) > lv(cur) THEN flip = cur
    END IF
    IF hit THEN
        i = seen(hit)
        IF lv(i + 1) > lv(i) AND gpgMx = c + 1 + lv(i) * 2 THEN flip = i: gpgEntered = 0
    END IF
    IF flip THEN gpFlip shut, gpTreePath$(items(), lb, up(), flip)
    gpgsText(slot) = shut
    gpgsB(slot) = cur
    gpgChanged = (cur <> was)
    FOR i = 1 TO height
        n = 0: IF gpgsScroll(slot) + i <= UBOUND(seen) THEN n = seen(gpgsScroll(slot) + i)
        gpRowColours (n > 0 AND n = cur), f, fg, bg
        gpPut r + i - 1, c, SPACE$(w), fg, bg
        IF n > 0 THEN
            t = "  ": IF lv(n + 1) > lv(n) THEN IF shutNow(n) THEN t = CHR$(16) + " " ELSE t = CHR$(31) + " "
            gpPut r + i - 1, c + 1 + lv(n) * 2, gpLeft$(t, w - 2 - lv(n) * 2), fg, bg
            gpPut r + i - 1, c + 3 + lv(n) * 2, gpLeft$(LTRIM$(items(lb + n - 1)), w - 4 - lv(n) * 2), fg, bg
        END IF
    NEXT
    gpListBar slot, r, c + w - 1, height
    IF cur = 0 THEN PadTree& = -1 ELSE PadTree& = lb + cur - 1
END FUNCTION

' A list whose items can be ticked: marks(i), an array AS LONG with the numbers of
' items$(), is -1 when item i is ticked. Gives back the chosen index as PadList does.
' Space or a click on the box ticks, Ctrl+A ticks all or none; PadChanged tells of both.
FUNCTION PadChecklist& (items() AS STRING, marks() AS LONG, count AS LONG, index AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, w AS LONG, f AS LONG, lb AS LONG, slot AS LONG, id AS STRING, i AS LONG, k AS LONG, cur AS LONG, was AS LONG
    DIM fg AS LONG, bg AS LONG, t AS STRING, hit AS LONG, ticked AS LONG, all AS LONG
    lb = LBOUND(items)
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 8 THEN w = 8
    gpPlace w, height, r, c
    id = gpListKey$("checklist")
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height)
    cur = index - lb + 1: IF cur < 0 OR cur > count THEN cur = 0
    was = cur
    cur = gpPickRow(slot, f, r, c, w, height, count, count, cur, hit)
    IF f AND cur > 0 THEN IF gpTake(32) THEN marks(lb + cur - 1) = NOT (marks(lb + cur - 1) <> 0): ticked = -1
    IF hit THEN
        IF gpgMx < c + 5 AND gpgClick <> 0 THEN marks(lb + hit - 1) = NOT (marks(lb + hit - 1) <> 0): ticked = -1: gpgEntered = 0
    END IF
    IF f AND count > 0 THEN
        IF PadKey("Ctrl+A") THEN
            all = -1
            FOR i = lb TO lb + count - 1: IF marks(i) = 0 THEN all = 0
            NEXT
            FOR i = lb TO lb + count - 1: marks(i) = NOT all: NEXT
            ticked = -1
        END IF
    END IF
    gpgChanged = (cur <> was OR ticked <> 0)
    FOR i = 1 TO height
        k = gpgsScroll(slot) + i
        t = ""
        IF k <= count THEN IF marks(lb + k - 1) THEN t = " [X] " ELSE t = " [ ] "
        gpRowColours (k = cur), f, fg, bg
        gpPut r + i - 1, c, SPACE$(w), fg, bg
        gpPut r + i - 1, c, t, fg, bg
        IF k <= count THEN gpPut r + i - 1, c + 5, gpLeft$(items(lb + k - 1), w - 6), fg, bg
    NEXT
    gpListBar slot, r, c + w - 1, height
    IF cur = 0 THEN PadChecklist& = -1 ELSE PadChecklist& = lb + cur - 1
END FUNCTION

' A table as PadTable whose rows can be marked and sorted. marks(row), an array AS LONG
' from 1, is -1 for a marked row: Space marks, Ctrl+A marks all or none. A click on the
' name of a column sorts by it, and again the other way round; so do Left or Right and S.
' Sorting moves the rows of cells$() and marks(), all columns of the array with them, also
' those that columns$ does not name: a number of your own there tells the rows apart.
' Gives back the chosen row, from 1, or 0.
FUNCTION PadGrid& (columns AS STRING, cells() AS STRING, marks() AS LONG, count AS LONG, row AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, w AS LONG, f AS LONG, slot AS LONG, id AS STRING, i AS LONG, j AS LONG, k AS LONG, x AS LONG, cur AS LONG, was AS LONG
    DIM nc AS LONG, cw(1 TO 16) AS LONG, ca(1 TO 16) AS LONG, ch(1 TO 16) AS STRING, cell AS STRING
    DIM fg AS LONG, bg AS LONG, hit AS LONG, did AS LONG, all AS LONG, sortBy AS LONG
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 8 THEN w = 8
    gpColumns columns, w - 2, nc, cw(), ca(), ch()
    gpPlace w, height + 1, r, c
    id = gpKey$("grid", columns)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height + 1)
    cur = row: IF cur < 0 OR cur > count THEN cur = 0
    was = cur
    ' gpgsA is the column of the keyboard, gpgsB the one sorted by, below 0 downwards
    IF gpgsA(slot) = 0 THEN gpgsA(slot) = 1
    cur = gpPickRow(slot, f, r + 1, c, w, height, count, count, cur, hit)
    IF f AND count > 0 THEN
        IF gpTake(19200) THEN gpgsA(slot) = gpgsA(slot) - 1: IF gpgsA(slot) < 1 THEN gpgsA(slot) = 1
        IF gpTake(19712) THEN gpgsA(slot) = gpgsA(slot) + 1: IF gpgsA(slot) > nc THEN gpgsA(slot) = nc
        IF PadKey("Ctrl+A") THEN
            all = -1
            FOR i = 1 TO count: IF marks(i) = 0 THEN all = 0
            NEXT
            FOR i = 1 TO count: marks(i) = NOT all: NEXT
            did = -1
        END IF
        FOR i = 1 TO gpgKeyN
            k = gpLatinKey(gpgKey(i))
            IF gpgCtrl = 0 AND (k = 83 OR k = 115) THEN sortBy = gpgsA(slot): gpgKey(i) = 0
        NEXT
        IF cur > 0 THEN IF gpTake(32) THEN marks(cur) = NOT (marks(cur) <> 0): did = -1
    END IF
    IF hit THEN IF gpgMx < c + 2 AND gpgClick <> 0 THEN marks(hit) = NOT (marks(hit) <> 0): did = -1: gpgEntered = 0
    IF gpClicked(r, c, w, 1) THEN
        x = c + 3
        FOR j = 1 TO nc
            IF gpgMx >= x AND gpgMx < x + cw(j) THEN sortBy = j: gpgsA(slot) = j
            x = x + cw(j) + 1
        NEXT
    END IF
    IF sortBy > UBOUND(cells, 2) THEN sortBy = 0
    IF sortBy > 0 AND count > 0 THEN
        IF gpgsB(slot) = sortBy THEN gpgsB(slot) = -sortBy ELSE gpgsB(slot) = sortBy
        REDIM order(1 TO count) AS LONG, old(1 TO count) AS LONG, texts(1 TO count) AS STRING
        FOR i = 1 TO count: texts(i) = cells(i, sortBy): NEXT
        gpOrder texts(), count, (gpgsB(slot) < 0), order()
        gpMoveRows cells(), count, order()
        FOR i = 1 TO count: old(i) = marks(i): NEXT
        FOR i = 1 TO count
            marks(i) = old(order(i))
            IF order(i) = cur THEN k = i
        NEXT
        IF cur > 0 THEN cur = k: gpShowRow gpgsScroll(slot), cur, height: gpgsRow(slot) = cur
        did = -1
    END IF
    gpgChanged = (cur <> was OR did <> 0)
    FOR i = 0 TO height
        k = gpgsScroll(slot) + i
        gpRowColours (i > 0 AND k = cur AND k <= count), f, fg, bg
        IF i = 0 THEN fg = gpgTitleFg: bg = gpgTitleBg
        gpPut r + i, c, SPACE$(w), fg, bg
        IF i > 0 AND k <= count THEN IF marks(k) THEN gpPut r + i, c + 1, CHR$(254), fg, bg
        x = 3
        FOR j = 1 TO nc
            cell = ""
            IF i = 0 THEN
                cell = ch(j)
            ELSEIF k <= count AND j <= UBOUND(cells, 2) THEN
                cell = cells(k, j)
            END IF
            IF x < w THEN
                IF i > 0 THEN
                    gpPut r + i, c + x, gpLeft$(gpFit$(cell, cw(j), ca(j)), w - x), fg, bg
                ELSE
                    ' the arrow of the sorted column stands before or after its name
                    IF f <> 0 AND j = gpgsA(slot) THEN fg = gpgFocusFg: bg = gpgFocusBg ELSE fg = gpgTitleFg: bg = gpgTitleBg
                    IF ABS(gpgsB(slot)) = j THEN
                        cell = gpLeft$(cell, cw(j) - 1)
                        IF gpgsB(slot) > 0 THEN k = 30 ELSE k = 31
                        gpPut r, c + x, gpLeft$(gpFit$(cell, cw(j), ca(j)), w - x), fg, bg
                        IF ca(j) THEN
                            all = cw(j) - gpCells(cell) - 1
                        ELSE
                            all = gpCells(cell)
                        END IF
                        IF x + all < w THEN gpPut r, c + x + all, CHR$(k), fg, bg
                    ELSE
                        gpPut r, c + x, gpLeft$(gpFit$(cell, cw(j), ca(j)), w - x), fg, bg
                    END IF
                END IF
            END IF
            x = x + cw(j) + 1
        NEXT
    NEXT
    gpListBar slot, r + 1, c + w - 1, height
    PadGrid& = cur
END FUNCTION

' The last lines of a text that grows, lines$(1 TO count): it follows its end, until it
' is scrolled up with the wheel, the arrows, PgUp or Home; End or scrolling down to the
' last line follows again.
SUB PadLog (lines() AS STRING, count AS LONG, OPTIONAL height AS LONG = 8, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, w AS LONG, f AS LONG, slot AS LONG, id AS STRING, sc AS LONG, was AS LONG, i AS LONG, t AS STRING, last AS LONG
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 6 THEN w = 6
    gpPlace w, height, r, c
    id = gpListKey$("log")
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, height)
    gpgChanged = 0: gpgEntered = 0
    last = count - height: IF last < 0 THEN last = 0
    sc = gpgsScroll(slot)
    IF gpgsA(slot) = 0 THEN sc = last ' it follows
    was = sc
    IF f THEN gpScrollKeys sc, count, height
    IF gpgWheel <> 0 AND gpInside(r, c, w, height) THEN sc = sc + gpgWheel * 3: gpgWheel = 0
    IF count > height THEN gpDragBar id, r, c + w - 1, height, sc, count
    IF sc > last THEN sc = last
    IF sc < 0 THEN sc = 0
    IF sc <> was THEN gpgsA(slot) = (sc < last)
    gpgsScroll(slot) = sc
    FOR i = 1 TO height
        t = "": IF sc + i <= count THEN t = lines(sc + i)
        gpPut r + i - 1, c, SPACE$(w), gpgFieldFg, gpgFieldBg
        gpPut r + i - 1, c + 1, gpLeft$(gpNoTabs$(t), w - 3), gpgFieldFg, gpgFieldBg
    NEXT
    IF count > height THEN
        gpScrollBar r, c + w - 1, height, sc, count
        IF f THEN gpPut r + INT((height - 1) * sc / (count - height) + 0.5), c + w - 1, CHR$(219), gpgFocusBg, gpgFieldBg
    END IF
END SUB

' text in big letters: rows apart by "|", made of the whole and half blocks of code page
' 437 from the letters of the font.
FUNCTION gpBigText$ (text AS STRING)
    DIM t AS STRING, im AS LONG, wasDest AS LONG, wasSource AS LONG, w AS LONG, h AS LONG, x AS LONG, y AS LONG, first AS LONG, last AS LONG, top AS LONG, bottom AS LONG
    DIM b AS STRING, rowText AS STRING, k AS LONG, gap AS LONG, empty AS LONG, i AS LONG, tall AS LONG
    t = gpLeft$(text, 40): w = gpCells(t) * 8
    IF w = 0 THEN gpBigText$ = " ": EXIT FUNCTION
    ' marks of Thai letters stand above the row of the text
    tall = 0
    IF gpIsUtf8(t) THEN
        k = 1
        DO WHILE k <= LEN(t): k = gpCodeAt(t, k): IF gpgCode > 255 THEN tall = -1
        LOOP
        k = 0
    END IF
    IF tall THEN h = 32 ELSE h = 8
    wasDest = _DEST: wasSource = _SOURCE
    im = _NEWIMAGE(w, h, 256)
    IF im >= -1 THEN gpBigText$ = text: EXIT FUNCTION
    _DEST im: _SOURCE im
    IF tall THEN _FONT 16 ELSE _FONT 8
    COLOR 15, 0
    IF tall THEN _PRINTSTRING (0, 8), t ELSE _PRINTSTRING (0, 0), t
    ' the columns that have something, with one empty column between letters
    REDIM keepX(0 TO w) AS LONG
    top = h: bottom = -1
    FOR x = 0 TO w - 1
        empty = -1
        FOR y = 0 TO h - 1
            IF POINT(x, y) THEN
                empty = 0
                IF y < top THEN top = y
                IF y > bottom THEN bottom = y
            END IF
        NEXT
        IF empty THEN gap = gap + 1 ELSE gap = 0
        ' a space between words is 4 columns wide at most
        IF empty = 0 OR gap = 1 OR (gap > 4 AND gap < 8) THEN keepX(k) = x: k = k + 1
    NEXT
    IF tall = 0 THEN top = 0: bottom = 7
    IF bottom < 0 THEN top = 0: bottom = 7
    top = top - top MOD 2
    FOR y = top TO bottom STEP 2
        rowText = ""
        FOR i = 0 TO k - 1
            first = POINT(keepX(i), y): last = 0: IF y + 1 < h THEN last = POINT(keepX(i), y + 1)
            IF first <> 0 AND last <> 0 THEN
                rowText = rowText + CHR$(219)
            ELSEIF first THEN
                rowText = rowText + CHR$(223)
            ELSEIF last THEN
                rowText = rowText + CHR$(220)
            ELSE
                rowText = rowText + " "
            END IF
        NEXT
        IF b <> "" THEN b = b + "|"
        b = b + rowText
    NEXT
    _DEST wasDest: _SOURCE wasSource
    _FREEIMAGE im
    gpBigText$ = b
END FUNCTION

' v with two digits after the point at most.
FUNCTION gpShort$ (v AS DOUBLE)
    DIM t AS STRING
    IF ABS(v) >= 1D+15 THEN gpShort$ = LTRIM$(STR$(v)): EXIT FUNCTION
    t = gpNumber$(v, 2)
    DO WHILE RIGHT$(t, 1) = "0": t = LEFT$(t, LEN(t) - 1): LOOP
    IF RIGHT$(t, 1) = "." THEN t = LEFT$(t, LEN(t) - 1)
    IF t = "" OR t = "-" THEN t = "0"
    gpShort$ = t
END FUNCTION

' Which of n parts v is at between lo and hi, 0 to n.
FUNCTION gpPart& (v AS DOUBLE, lo AS DOUBLE, hi AS DOUBLE, n AS LONG)
    DIM p AS DOUBLE
    IF hi <= lo OR gpIsFinite(v) = 0 OR n < 1 THEN EXIT FUNCTION
    p = (v / 2 - lo / 2) / (hi / 2 - lo / 2) ' halves: the difference of two big numbers fits
    IF p < 0 THEN p = 0
    IF p > 1 THEN p = 1
    gpPart& = INT(p * n + .5)
END FUNCTION

' How many steps an item of a tree is inside, two spaces for each.
FUNCTION gpLevel& (text AS STRING)
    DIM n AS LONG
    DO WHILE n < LEN(text)
        IF ASC(text, n + 1) <> 32 THEN EXIT DO
        n = n + 1
    LOOP
    gpLevel& = n \ 2
END FUNCTION

' Item i of a tree with those it is in, from it outwards, between two CHR$(1).
FUNCTION gpTreePath$ (items() AS STRING, lb AS LONG, up() AS LONG, i AS LONG)
    DIM t AS STRING, k AS LONG
    t = CHR$(1) + LTRIM$(items(lb + i - 1)): k = up(i)
    DO WHILE k > 0
        t = t + CHR$(2) + LTRIM$(items(lb + k - 1)): k = up(k)
    LOOP
    gpTreePath$ = t + CHR$(1)
END FUNCTION

' Takes part out of text, or adds it when it is not there.
SUB gpFlip (text AS STRING, part AS STRING)
    DIM p AS LONG
    p = INSTR(text, part)
    IF p THEN text = LEFT$(text, p - 1) + MID$(text, p + LEN(part)) ELSE text = text + part
END SUB
