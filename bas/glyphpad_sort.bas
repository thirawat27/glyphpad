'===============================================================================
' glyphpad_sort ('$IMPORT:'glyphpad_sort')
'===============================================================================
' Sorts the rows of a table. glyphpad_data and glyphpad_files bring it with them:
'
'   '$IMPORT:'glyphpad_sort'
'   PadSort cells$(), count, 2
'
' The order of Thai words comes from siamtext.
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'
'$IMPORT:'siamtext_kit'

' Sorts the first count rows of cells$(row, column), from 1, by a column: as numbers
' when all its texts are numbers, else as text, small and capital letters alike and
' Thai as in a dictionary. Rows that are the same keep their order.
SUB PadSort (cells() AS STRING, count AS LONG, column AS LONG, OPTIONAL downwards AS LONG = 0)
    IF count < 2 OR count > UBOUND(cells, 1) OR column < LBOUND(cells, 2) OR column > UBOUND(cells, 2) THEN EXIT SUB
    DIM i AS LONG
    REDIM order(1 TO count) AS LONG, texts(1 TO count) AS STRING
    FOR i = 1 TO count: texts(i) = cells(i, column): NEXT
    gpOrder texts(), count, downwards, order()
    gpMoveRows cells(), count, order()
END SUB

' The order of texts$(1 TO count): order(1) is the number of the one that comes first.
SUB gpOrder (texts() AS STRING, count AS LONG, downwards AS LONG, order() AS LONG)
    DIM i AS LONG, j AS LONG, k AS LONG, size AS LONG, a AS LONG, aEnd AS LONG, b AS LONG, bEnd AS LONG, numbers AS LONG, t AS STRING, second AS LONG
    REDIM keyText(1 TO count) AS STRING, number(1 TO count) AS DOUBLE, other(1 TO count) AS LONG
    numbers = -1
    FOR i = 1 TO count
        order(i) = i
        t = gpNoCommas$(_TRIM$(texts(i)))
        IF t = "" THEN
            number(i) = -1.7D+308
        ELSEIF gpIsNumber(t) THEN
            number(i) = VAL(t)
        ELSE
            numbers = 0: EXIT FOR
        END IF
    NEXT
    IF numbers = 0 THEN
        FOR i = 1 TO count: order(i) = i: keyText(i) = gpSortKey$(texts(i)): NEXT
    END IF
    ' merge sort: rows that are the same keep their order
    size = 1
    DO WHILE size < count
        FOR i = 1 TO count STEP size * 2
            a = i: aEnd = i + size - 1: IF aEnd > count THEN aEnd = count
            b = aEnd + 1: bEnd = aEnd + size: IF bEnd > count THEN bEnd = count
            FOR k = i TO bEnd
                IF b > bEnd THEN
                    second = 0
                ELSEIF a > aEnd THEN
                    second = -1
                ELSEIF numbers THEN
                    IF downwards THEN second = (number(order(b)) > number(order(a))) ELSE second = (number(order(b)) < number(order(a)))
                ELSE
                    IF downwards THEN second = (keyText(order(b)) > keyText(order(a))) ELSE second = (keyText(order(b)) < keyText(order(a)))
                END IF
                IF second THEN other(k) = order(b): b = b + 1 ELSE other(k) = order(a): a = a + 1
            NEXT
        NEXT
        FOR j = 1 TO count: order(j) = other(j): NEXT
        size = size * 2
    LOOP
END SUB

SUB gpMoveRows (cells() AS STRING, count AS LONG, order() AS LONG)
    DIM i AS LONG, j AS LONG
    REDIM old(1 TO count) AS STRING
    FOR j = LBOUND(cells, 2) TO UBOUND(cells, 2)
        FOR i = 1 TO count: old(i) = cells(i, j): NEXT
        FOR i = 1 TO count: cells(i, j) = old(order(i)): NEXT
    NEXT
END SUB

FUNCTION gpNoCommas$ (text AS STRING)
    DIM t AS STRING, p AS LONG
    t = text: p = INSTR(t, ",")
    DO WHILE p
        t = LEFT$(t, p - 1) + MID$(t, p + 1): p = INSTR(t, ",")
    LOOP
    gpNoCommas$ = t
END FUNCTION

' A text whose bytes sort as a dictionary does: small and capital letters are the same,
' a Thai vowel that is written before its consonant comes after it, and tone marks only
' count when all the rest is the same.
FUNCTION gpSortKey$ (text AS STRING)
    IF gpHasHigh(text) = 0 THEN
        gpSortKey$ = LCASE$(text)
    ELSEIF gpIsUtf8(text) THEN
        gpSortKey$ = stSortKey$(LCASE$(text))
    ELSE
        gpSortKey$ = stSortKey$(LCASE$(gpUtf8$(text)))
    END IF
END FUNCTION
