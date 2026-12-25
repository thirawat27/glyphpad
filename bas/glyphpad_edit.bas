'===============================================================================
' glyphpad_edit ('$IMPORT:'glyphpad_edit')
'===============================================================================
' A text editor of many lines, with marking, the clipboard and undo:
'
'   '$IMPORT:'glyphpad_edit'
'   memo$ = PadEdit("Memo", memo$, 8)
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'

' what the text editor can take back: the texts before and after, and whose they are
DIM SHARED gpgUndoKey AS STRING, gpgUndoLast AS STRING, gpgUndoKind AS LONG
DIM SHARED gpgUndoN AS LONG, gpguText(1 TO 100) AS STRING, gpguCaret(1 TO 100) AS LONG
DIM SHARED gpgRedoN AS LONG, gpgrText(1 TO 100) AS STRING, gpgrCaret(1 TO 100) AS LONG

' the last text whose lines were counted: how many it has, and one that is known, the line
' gpgeRow (from 0) starts after byte gpgeAt
DIM SHARED gpgeText AS STRING, gpgeRows AS LONG, gpgeRow AS LONG, gpgeAt AS LONG

' A text of many lines to change, height rows high, under its caption (none when it is
' ""). Gives back the text, its lines apart by CHR$(10). Enter starts a line; the
' arrows, Home, End, PgUp and PgDn move, with Ctrl by words and to the ends of the text,
' and with Shift they mark, as the mouse does. Ctrl+A marks all, Ctrl+C, Ctrl+X and
' Ctrl+V copy, cut and paste, Ctrl+Z takes back and Ctrl+Y does it again. Tab leaves it.
FUNCTION PadEdit$ (caption AS STRING, text AS STRING, OPTIONAL height AS LONG = 6, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, w AS LONG, h AS LONG, id AS STRING, slot AS LONG, s AS STRING, ln AS STRING, t AS STRING
    DIM cr AS LONG, mark AS LONG, was AS LONG, ls AS LONG, le AS LONG, k AS LONG, i AS LONG, p AS LONG, a AS LONG, b AS LONG, u AS LONG
    DIM moved AS LONG, kind AS LONG, goal AS LONG, rows AS LONG, at AS LONG, sc AS LONG, hs AS LONG, x AS LONG, move AS LONG
    DIM top AS LONG, bottom AS LONG, from AS LONG, upTo AS LONG, m1 AS LONG, m2 AS LONG
    h = height: IF h < 1 THEN h = 1
    w = wide: IF w <= 0 THEN w = gpRoom
    IF w < 6 THEN w = 6
    IF caption <> "" THEN
        gpPlace w, h + 1, r, c
        gpPut r, c, caption + ":", gpgFg, gpgBg
        r = r + 1
    ELSE
        gpPlace w, h, r, c
    END IF
    id = gpKey$("edit", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c, w, h)
    gpgChanged = 0: gpgEntered = 0
    s = text
    ' lines from Windows end in CHR$(13) + CHR$(10)
    IF INSTR(s, CHR$(13)) THEN s = gpNoReturns$(s)
    cr = gpgsCaret(slot)
    IF cr < 0 THEN cr = 0: gpgsB(slot) = -1: gpgsC(slot) = -1
    mark = gpgsB(slot): goal = gpgsC(slot): sc = gpgsScroll(slot): hs = gpgsA(slot)
    IF cr > LEN(s) THEN cr = LEN(s)
    IF mark > LEN(s) THEN mark = -1
    gpLineAt s, cr, ls, le
    cr = ls + gpLetterAt(MID$(s, ls + 1, le - ls), cr - ls)
    was = cr

    ' the mouse: a press puts the caret, and what is dragged over is marked
    i = gpClicked(r, c, w - 1, h)
    IF i OR (gpgDrag = id AND gpgDown <> 0) THEN
        gpGoRow s, sc + gpgMy - r, ls, le
        cr = ls + LEN(gpLeft$(MID$(s, ls + 1, le - ls), hs + gpgMx - c))
        IF i THEN mark = cr: gpgDrag = id
        goal = -1
    END IF

    IF f THEN
        IF gpgUndoKey <> id OR gpgUndoLast <> s THEN gpgUndoKey = id: gpgUndoLast = s: gpgUndoN = 0: gpgRedoN = 0: gpgUndoKind = 0
        m1 = cr: m2 = cr
        IF mark >= 0 THEN
            IF mark < cr THEN m1 = mark ELSE m2 = mark
        END IF
        IF gpgCtrl THEN
            IF PadKey("Ctrl+A") THEN mark = 0: cr = LEN(s): was = cr
            IF PadKey("Ctrl+C") THEN IF m2 > m1 THEN gpSetClip MID$(s, m1 + 1, m2 - m1)
            IF PadKey("Ctrl+X") THEN
                IF m2 > m1 THEN gpSetClip MID$(s, m1 + 1, m2 - m1): gpKeepUndo s, cr, 0: s = LEFT$(s, m1) + MID$(s, m2 + 1): cr = m1: mark = -1: gpgChanged = -1
            END IF
            IF PadKey("Ctrl+V") THEN
                t = gpNoControls$(gpNoReturns$(gpClip$))
                IF t <> "" THEN
                    gpKeepUndo s, cr, 0
                    s = LEFT$(s, m1) + MID$(s, m2 + 1): cr = m1: mark = -1
                    gpInsert s, cr, t: gpgChanged = -1
                END IF
            END IF
            IF PadKey("Ctrl+Z") THEN
                IF gpgUndoN > 0 THEN
                    gpgRedoN = gpgRedoN + 1: gpgrText(gpgRedoN) = s: gpgrCaret(gpgRedoN) = cr
                    s = gpguText(gpgUndoN): cr = gpguCaret(gpgUndoN): gpguText(gpgUndoN) = "": gpgUndoN = gpgUndoN - 1
                    mark = -1: gpgUndoKind = 0: gpgChanged = -1
                END IF
            END IF
            IF PadKey("Ctrl+Y") THEN
                IF gpgRedoN > 0 THEN
                    gpgUndoN = gpgUndoN + 1: gpguText(gpgUndoN) = s: gpguCaret(gpgUndoN) = cr
                    s = gpgrText(gpgRedoN): cr = gpgrCaret(gpgRedoN): gpgrText(gpgRedoN) = "": gpgRedoN = gpgRedoN - 1
                    mark = -1: gpgUndoKind = 0: gpgChanged = -1
                END IF
            END IF
        END IF
        gpLineAt s, cr, ls, le
        FOR i = 1 TO gpgKeyN
            k = gpgKey(i): moved = -1
            SELECT CASE k
                CASE 19200 ' Left
                    IF gpgCtrl THEN
                        cr = gpWordAt(s, cr, -1)
                    ELSEIF m2 > m1 AND gpgShift = 0 THEN
                        cr = m1
                    ELSEIF cr > ls THEN
                        cr = ls + gpLetterAt(MID$(s, ls + 1, le - ls), cr - ls - 1)
                    ELSEIF cr > 0 THEN
                        cr = cr - 1
                    END IF
                CASE 19712 ' Right
                    IF gpgCtrl THEN
                        cr = gpWordAt(s, cr, 1)
                    ELSEIF m2 > m1 AND gpgShift = 0 THEN
                        cr = m2
                    ELSEIF cr < le THEN
                        ln = MID$(s, ls + 1, le - ls)
                        cr = ls + gpNext(ln, cr - ls + 1, gpIsUtf8(ln)) - 1
                    ELSEIF cr < LEN(s) THEN
                        cr = cr + 1
                    END IF
                CASE 18432, 20480, 18688, 20736 ' Up, Down, PgUp, PgDn
                    move = -1: IF k = 20480 THEN move = 1
                    IF k = 18688 THEN move = 1 - h: IF h = 1 THEN move = -1
                    IF k = 20736 THEN move = h - 1: IF h = 1 THEN move = 1
                    IF goal < 0 THEN goal = gpCells(MID$(s, ls + 1, cr - ls))
                    gpGoRow s, gpRowOf(s, cr) + move, ls, le
                    cr = ls + LEN(gpLeft$(MID$(s, ls + 1, le - ls), goal))
                CASE 18176: IF gpgCtrl THEN cr = 0 ELSE cr = ls
                CASE 20224: IF gpgCtrl THEN cr = LEN(s) ELSE cr = le
                CASE ELSE: moved = 0
            END SELECT
            IF moved THEN
                gpgKey(i) = 0: gpgUndoKind = 0
                IF k <> 18432 AND k <> 20480 AND k <> 18688 AND k <> 20736 THEN goal = -1
                IF gpgShift = 0 THEN mark = -1 ELSE IF mark < 0 THEN mark = was
            ELSE
                ' what is marked is taken out by whatever is typed
                t = "": kind = 0
                SELECT CASE k
                    CASE 32 TO 126, 128 TO 255, IS > gpgUnicode
                        IF gpgCtrl = 0 THEN t = gpTyped$(k): kind = 1: IF k = 32 THEN kind = 2
                    CASE 13: t = CHR$(10): kind = 3
                    CASE 8, 21248: kind = 4: IF k = 8 THEN kind = 5
                END SELECT
                IF kind THEN
                    gpgKey(i) = 0: goal = -1
                    IF m2 > m1 THEN
                        gpKeepUndo s, cr, 0
                        s = LEFT$(s, m1) + MID$(s, m2 + 1): cr = m1: gpgChanged = -1
                        IF kind < 4 THEN gpInsert s, cr, t
                    ELSEIF kind < 4 THEN
                        gpKeepUndo s, cr, kind
                        gpInsert s, cr, t: gpgChanged = -1
                    ELSEIF kind = 5 AND cr > 0 THEN
                        ' the last mark of a Thai letter goes before the letter
                        gpKeepUndo s, cr, kind
                        k = 1: u = gpIsUtf8(MID$(s, ls + 1, le - ls))
                        IF cr > ls THEN
                            DO WHILE u <> 0 AND cr - k > ls AND (ASC(s, cr - k + 1) AND &HC0) = &H80: k = k + 1: LOOP
                        END IF
                        s = LEFT$(s, cr - k) + MID$(s, cr + 1): cr = cr - k: gpgChanged = -1
                    ELSEIF kind = 4 AND cr < LEN(s) THEN
                        gpKeepUndo s, cr, kind
                        ln = MID$(s, ls + 1, le - ls)
                        IF cr = le THEN p = cr + 2 ELSE p = ls + gpNext(ln, cr - ls + 1, gpIsUtf8(ln))
                        s = LEFT$(s, cr) + MID$(s, p): gpgChanged = -1
                    END IF
                    mark = -1
                END IF
            END IF
        NEXT
        IF gpgChanged THEN gpgUndoLast = s
    END IF

    ' where the caret is, and what is shown
    at = gpRowOf(s, cr): rows = gpgeRows
    gpLineAt s, cr, ls, le
    x = gpCells(MID$(s, ls + 1, cr - ls))
    IF cr <> was OR gpgChanged <> 0 OR gpgsRow(slot) = 0 THEN
        gpShowRow sc, at + 1, h
        IF x < hs THEN hs = x - w \ 2: IF hs < 0 THEN hs = 0
        IF x > hs + w - 3 THEN hs = x - (w - 3)
    END IF
    gpgsRow(slot) = 1
    IF gpgWheel <> 0 AND gpInside(r, c, w, h) THEN sc = sc + gpgWheel * 3: gpgWheel = 0
    IF rows > h THEN gpDragBar id + "|", r, c + w - 1, h, sc, rows
    IF sc > rows - h THEN sc = rows - h
    IF sc < 0 THEN sc = 0
    m1 = cr: m2 = cr
    IF mark >= 0 THEN
        IF mark < cr THEN m1 = mark ELSE m2 = mark
    END IF
    top = gpgClipTop: bottom = gpgClipBottom: from = gpgClipLeft: upTo = gpgClipRight
    FOR i = 0 TO h - 1: gpPut r + i, c, SPACE$(w), gpgFieldFg, gpgFieldBg: NEXT
    IF c > gpgClipLeft THEN gpgClipLeft = c
    IF c + w - 2 < gpgClipRight THEN gpgClipRight = c + w - 2
    gpGoRow s, sc, ls, le
    FOR i = 0 TO h - 1
        IF sc + i >= rows THEN EXIT FOR
        ln = gpNoTabs$(MID$(s, ls + 1, le - ls))
        gpPut r + i, c - hs, ln, gpgFieldFg, gpgFieldBg
        a = m1: IF a < ls THEN a = ls
        b = m2: IF b > le THEN b = le
        IF b > a THEN gpPut r + i, c - hs + gpCells(LEFT$(ln, a - ls)), MID$(ln, a - ls + 1, b - a), gpgFieldBg, gpgFieldFg
        IF m1 <= le AND m2 > le THEN gpPut r + i, c - hs + gpCells(ln), " ", gpgFieldBg, gpgFieldFg ' the end of a marked line
        IF f <> 0 AND cr >= ls AND cr <= le THEN
            t = " ": IF cr < le THEN t = MID$(ln, cr - ls + 1, gpNext(ln, cr - ls + 1, gpIsUtf8(ln)) - (cr - ls + 1))
            gpPut r + i, c - hs + gpCells(LEFT$(ln, cr - ls)), t, gpgFocusFg, gpgFocusBg
        END IF
        ls = le + 1: le = INSTR(ls + 1, s, CHR$(10)) - 1: IF le < 0 THEN le = LEN(s)
    NEXT
    gpgClipTop = top: gpgClipBottom = bottom: gpgClipLeft = from: gpgClipRight = upTo
    IF rows > h THEN gpScrollBar r, c + w - 1, h, sc, rows
    gpgsCaret(slot) = cr: gpgsB(slot) = mark: gpgsC(slot) = goal: gpgsScroll(slot) = sc: gpgsA(slot) = hs
    PadEdit$ = s
END FUNCTION

' The line of s that byte cr is in: it goes from after byte ls to byte le.
SUB gpLineAt (s AS STRING, cr AS LONG, ls AS LONG, le AS LONG)
    ls = 0: IF cr > 0 THEN ls = _INSTRREV(cr, s, CHR$(10))
    le = INSTR(cr + 1, s, CHR$(10)) - 1: IF le < 0 THEN le = LEN(s)
END SUB

' Counts the lines of s, when it is not the text from before.
SUB gpCountRows (s AS STRING)
    DIM p AS LONG, n AS LONG
    IF gpgeRows > 0 AND s = gpgeText THEN EXIT SUB
    gpgeText = s: gpgeRow = 0: gpgeAt = 0
    DO
        n = n + 1: p = INSTR(p + 1, s, CHR$(10))
    LOOP WHILE p
    gpgeRows = n
END SUB

' Goes to the line before the known one.
SUB gpRowBack (s AS STRING)
    gpgeRow = gpgeRow - 1
    IF gpgeAt > 1 THEN gpgeAt = _INSTRREV(gpgeAt - 1, s, CHR$(10)) ELSE gpgeAt = 0
END SUB

' How many lines are before the one that byte cr is in.
FUNCTION gpRowOf& (s AS STRING, cr AS LONG)
    DIM p AS LONG
    gpCountRows s
    DO WHILE gpgeAt > cr: gpRowBack s: LOOP
    DO
        p = INSTR(gpgeAt + 1, s, CHR$(10))
        IF p = 0 OR p > cr THEN EXIT DO
        gpgeAt = p: gpgeRow = gpgeRow + 1
    LOOP
    gpRowOf& = gpgeRow
END FUNCTION

' Line row of s, from 0, or the first or last one: from after byte ls to byte le.
SUB gpGoRow (s AS STRING, row AS LONG, ls AS LONG, le AS LONG)
    DIM p AS LONG
    gpCountRows s
    DO WHILE gpgeRow > row AND gpgeRow > 0: gpRowBack s: LOOP
    DO WHILE gpgeRow < row
        p = INSTR(gpgeAt + 1, s, CHR$(10)): IF p = 0 THEN EXIT DO
        gpgeAt = p: gpgeRow = gpgeRow + 1
    LOOP
    ls = gpgeAt
    le = INSTR(ls + 1, s, CHR$(10)) - 1: IF le < 0 THEN le = LEN(s)
END SUB

' Where the next word (way 1) or this one (way -1) starts.
FUNCTION gpWordAt& (s AS STRING, cr AS LONG, way AS LONG)
    DIM p AS LONG, inWord AS LONG
    p = cr
    IF way > 0 THEN
        DO WHILE p < LEN(s)
            IF ASC(s, p + 1) > 32 THEN
                IF inWord THEN EXIT DO
            ELSE
                inWord = -1
            END IF
            p = p + 1
        LOOP
    ELSE
        DO WHILE p > 0
            IF ASC(s, p) > 32 THEN
                inWord = -1
            ELSE
                IF inWord THEN EXIT DO
            END IF
            p = p - 1
        LOOP
    END IF
    gpWordAt& = p
END FUNCTION

' Keeps the text for Ctrl+Z before it changes. Letters typed one after the other are
' taken back together, up to a space.
SUB gpKeepUndo (s AS STRING, cr AS LONG, kind AS LONG)
    DIM i AS LONG, most AS LONG
    gpgRedoN = 0
    IF kind <> 0 AND kind = gpgUndoKind THEN EXIT SUB
    gpgUndoKind = kind
    ' 100 texts, fewer when they are long
    most = 20000000 \ (LEN(s) + 1): IF most > 100 THEN most = 100
    IF most < 1 THEN most = 1
    DO WHILE gpgUndoN >= most
        FOR i = 1 TO gpgUndoN - 1
            SWAP gpguText(i), gpguText(i + 1): gpguCaret(i) = gpguCaret(i + 1)
        NEXT
        gpguText(gpgUndoN) = "": gpgUndoN = gpgUndoN - 1
    LOOP
    gpgUndoN = gpgUndoN + 1: gpguText(gpgUndoN) = s: gpguCaret(gpgUndoN) = cr
END SUB

SUB gpSetClip (text AS STRING)
    IF gpgOwnClip THEN gpgClipText = text ELSE _CLIPBOARD$ = text
END SUB
