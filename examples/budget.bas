' A household budget: a table of what was spent, a dialog that adds to it, a limit for the
' month and a bar for each kind. Ctrl+N adds, Del removes the row, Ctrl+T changes the colours.
'   qb run examples/budget.bas
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_data'
'$IMPORT:'glyphpad_forms'
'$IMPORT:'glyphpad_layout'
CONST KINDS = "Food|Home|Travel|Fun"
DIM SHARED cells(1 TO 200, 1 TO 4) AS STRING, marks(1 TO 200) AS LONG, n AS LONG
DIM spent(1 TO 4) AS DOUBLE, total AS DOUBLE, limit AS DOUBLE, i AS LONG, k AS LONG, row AS LONG

FOR i = 1 TO 7
    n = i
    FOR k = 1 TO 4: READ cells(i, k): NEXT
NEXT
DATA 2026-12-01,Rent,Home,6500,2026-12-02,Market,Food,840,2026-12-04,Train ticket,Travel,320,2026-12-05,Cinema,Fun,260
DATA 2026-12-08,Market,Food,1125.50,2026-12-10,Light bulbs,Home,180,2026-12-12,Dinner with Ann,Food,690

Pad "Budget"
limit = 12000
DO WHILE PadOpen
    total = 0
    FOR k = 1 TO 4
        spent(k) = 0
        FOR i = 1 TO n
            IF cells(i, 3) = Part$(KINDS, k) THEN spent(k) = spent(k) + VAL(cells(i, 4))
        NEXT
        total = total + spent(k)
    NEXT

    PadColumns "*|28"
    PadHeading "Spent"
    row = PadGrid("Date:10|What|Kind:7|Amount:9>", cells(), marks(), n, row, 14)
    IF PadButton("Add") THEN AddRow
    PadSameLine
    PadEnable row > 0
    IF PadButton("Remove") THEN Remove row
    PadEnable -1
    PadColumn
    PadHeading "This month"
    limit = PadNumber("Limit", limit, 1000, 100000, 500, 10)
    PadLabel "Spent " + Money$(total)
    PadProgress total / limit, 24
    IF total > limit THEN PadStyle "text:light red": PadLabel "Over the limit!": PadStyle ""
    PadSkip
    PadHeading "By kind"
    PadBars KINDS, spent(), 4, 26
    PadColumnsEnd

    IF PadShortcut("Ctrl+N", "Add") THEN AddRow
    IF PadShortcut("Del", "Remove") AND row > 0 THEN Remove row
    IF PadShortcut("Ctrl+T", "Colours") THEN dark = NOT dark: IF dark THEN PadTheme "dark" ELSE PadTheme "blue"
    IF PadShortcut("Esc", "Quit") THEN PadClose
    PadHelpLine
LOOP
SYSTEM

' An amount with its two decimals.
FUNCTION Money$ (amount AS DOUBLE)
    DIM cents AS LONG
    cents = CLNG(amount * 100)
    Money$ = LTRIM$(STR$(cents \ 100)) + "." + RIGHT$("0" + LTRIM$(STR$(cents MOD 100)), 2)
END FUNCTION

' Asks for a new row in a dialog and checks it before it is added.
SUB AddRow
    DIM day AS STRING, what AS STRING, kind AS LONG, amount AS DOUBLE
    IF n = UBOUND(cells, 1) THEN PadMessage "Budget", "The table is full.": EXIT SUB
    day = "2026-12-15": kind = 1
    PadDialog "Add", 44, 12
    DO WHILE PadDialogOpen
        day = PadDate("Date  ", day): PadNeed day <> "", "When?"
        what = PadInput("What  ", what, 20): PadNeed LEN(what) > 0, "What?"
        kind = PadSelect("Kind  ", KINDS, kind)
        amount = PadNumber("Amount", amount, 0, 1000000, 10, 10, 2): PadNeed amount > 0, "How much?"
        PadSkip
        IF PadButton("Add") THEN
            IF PadValid THEN
                n = n + 1
                cells(n, 1) = day: cells(n, 2) = what: cells(n, 3) = Part$(KINDS, kind): cells(n, 4) = LTRIM$(STR$(amount))
                PadToast what + " added", 3, "good"
                PadDialogClose
            ELSE
                PadShowErrors
            END IF
        END IF
        PadSameLine
        IF PadButton("Cancel") THEN PadDialogClose
    LOOP
END SUB

SUB Remove (row AS LONG)
    DIM i AS LONG, k AS LONG
    IF PadAsk("Budget", "Remove " + cells(row, 2) + "?", "Remove|Keep") <> 1 THEN EXIT SUB
    FOR i = row TO n - 1
        FOR k = 1 TO 4: cells(i, k) = cells(i + 1, k): NEXT
        marks(i) = marks(i + 1)
    NEXT
    FOR k = 1 TO 4: cells(n, k) = "": NEXT
    marks(n) = 0: n = n - 1
    IF row > n THEN row = n
END SUB

' Part n of a text whose parts have | between them.
FUNCTION Part$ (text AS STRING, n AS LONG)
    DIM i AS LONG, p AS LONG
    p = 1
    FOR i = 2 TO n: p = INSTR(p, text, "|") + 1: NEXT
    Part$ = MID$(text, p, INSTR(p, text + "|", "|") - p)
END FUNCTION
