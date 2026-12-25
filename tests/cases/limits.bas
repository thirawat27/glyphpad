' What no program should do and some will: sizes of 0 and below, texts with nothing in
' them, very long ones, a menu that shrinks while it is open, columns that never end.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_edit'
'$IMPORT:'glyphpad_layout'
'$IMPORT:'glyphpad_data'
'$IMPORT:'glyphpad_forms'
$CONSOLE
DIM items(1 TO 3) AS STRING, cells(1 TO 3, 1 TO 2) AS STRING, marks(1 TO 3) AS LONG, values(1 TO 3) AS DOUBLE
FOR i = 1 TO 3: items(i) = "item" + STR$(i): cells(i, 1) = items(i): values(i) = i: NEXT
' the caret of an editor with nothing in it
Pad "empty"
DO WHILE PadOpen
    x$ = PadEdit("", "", 3, 10)
    IF PadFrame = 2 THEN _ECHO "caret" + STR$(SCREEN(3, 3, 1) <> SCREEN(3, 4, 1)): PadClose
LOOP

Pad "limits"
FOR size = -3 TO 1
    ' every kind of widget with such a height and width
    FOR kind = 1 TO 31
        what$ = "": n = 0
        TRY
            Press 9: Press 20480: Press 20736: Press 13: Press 97: gpPush 2, 1, 4, 4
            DO WHILE PadOpen
                n = n + 1
                SELECT CASE kind
                    CASE 1: x = PadList(items(), 3, 1, size, size)
                    CASE 2: x = PadTable("A|B:3>", cells(), 3, 1, size, size)
                    CASE 3: x$ = PadInput("Name", "text", size)
                    CASE 4: x$ = PadPassword("Name", "text", size)
                    CASE 5: PadProgress .5, size: PadProgress -1, size
                    CASE 6: PadParagraph "some words", size
                    CASE 7: PadBox "Box", 4, 4, size, size: PadLabel "in": PadBoxEnd
                    CASE 8: PadArea "a", size, size: PadLabel "in": x = PadButton("B"): PadAreaEnd
                    CASE 9: PadColumns STR$(size) + "|*|" + STR$(size) + "%", size: PadLabel "a": PadColumn: PadLabel "b": PadColumnsEnd
                    CASE 10: x = PadSplit(size, size, size, size, size)
                    CASE 11: x$ = PadEdit("E", "one" + CHR$(10) + "two", size, size)
                    CASE 12: x = PadTree(items(), 3, 1, size, size)
                    CASE 13: x = PadChecklist(items(), marks(), 3, 1, size, size)
                    CASE 14: x = PadGrid("A|B:3>", cells(), marks(), 3, 1, size, size)
                    CASE 15: PadLog items(), 3, size, size
                    CASE 16: PadGauge "G", 5, 0, 10, size
                    CASE 17: PadSpark values(), 3, size, size
                    CASE 18: PadBars "a|b", values(), 3, size
                    CASE 19: x = PadSelect("S", "a|b", 1, size)
                    CASE 20: x$ = PadCombo("C", "", "a|b", size)
                    CASE 21: x# = PadNumber("N", 5, 9, 1, size, size, size)
                    CASE 22: x# = PadSlider("L", 5, size, size, size, size)
                    CASE 23: PadAt size, size: PadLabel "at": PadHeading "": PadRule: PadSkip size
                    CASE 24: PadText size, size, "text", 99, 99: PadColor "text", 40 + size: PadTheme "blue"
                    CASE 25: x$ = PadMenu(""): x = PadTabs("", size): x = PadSelect("", "", size): PadBig ""
                    CASE 26: x = PadList(items(), size, size, 3): x = PadTree(items(), size, size, 3): PadLog items(), size, 3
                    CASE 27: x = PadTable("", cells(), size, size, 3): x = PadGrid("", cells(), marks(), size, size, 3): PadSpark values(), size: PadBars "", values(), size
                    CASE 28: PadDialog "", size, size: DO WHILE PadDialogOpen: PadLabel "in": PadDialogClose: LOOP
                    CASE 29: PadSteps "", size: x = PadWizard("", size)
                    CASE 30: x$ = PadDate("", STRING$(10, "-")): PadStyle "a:b,:,text:" + STR$(size): PadLabel "x": x = PadKey(""): x = PadKey("Ctrl+")
                    CASE 31: PadToast "", size: PadStatus "||": x$ = PadContext("|")
                END SELECT
                IF n = 8 THEN PadClose
            LOOP
        CATCH e
            what$ = " error" + STR$(e)
        END TRY
        IF what$ <> "" THEN _ECHO "kind" + STR$(kind) + " size" + STR$(size) + what$
        gpgQN = 0: Pad "limits"
    NEXT
NEXT
_ECHO "sizes"

' long texts: the caret at the end of a line of 200,000 letters, English and Thai
FOR kind = 1 TO 2
    IF kind = 1 THEN long$ = STRING$(200000, "a") + "end" ELSE long$ = "": FOR i = 1 TO 2000: long$ = long$ + "ที่นี่": NEXT
    was = LEN(long$): Pad "long"
    DO WHILE PadOpen
        long$ = PadInput("Long", long$, 10)
        edited$ = PadEdit("Edit", long$, 2, 12)
        IF PadFrame = 2 THEN Press 97
        IF PadFrame = 5 THEN PadClose
    LOOP
    _ECHO "long" + STR$(LEN(long$) - was) + " " + PadScreenText(3, -1)
NEXT

' a menu with fewer names than the one that is open
Pad "menu": Press 17408: Press 19712: Press 19712
DO WHILE PadOpen
    IF PadFrame < 4 THEN x$ = PadMenu("A:1|B:2|C:3") ELSE x$ = PadMenu("A:1")
    IF PadFrame = 6 THEN PadClose
LOOP
' columns and areas without an end
Pad "open"
DO WHILE PadOpen
    PadColumns "10|10": PadColumn: PadArea "a" + LTRIM$(STR$(PadFrame)), 3
    IF PadFrame = 20 THEN PadLabel "still": where = gpgCol: _ECHO "columns" + STR$(gpgLeft): PadClose
LOOP
' Thai in big letters: the first column is not empty, and a long text is cut at 40 letters
Pad "big"
DO WHILE PadOpen
    PadAt 3, 2: PadBig "ก": PadAt 12, 2: PadBig STRING$(3, "x") + long$
    n = 0: FOR row = 3 TO 10: IF LEN(PadScreenText(row, -1)) > n THEN n = LEN(PadScreenText(row, -1))
    NEXT
    IF PadFrame = 1 THEN _ECHO "big letter" + STR$(n > 1 AND n < 10)
    IF PadFrame = 2 THEN PadClose
LOOP

' a paragraph of 300 lines
long$ = "": FOR i = 1 TO 300: long$ = long$ + "line" + STR$(i) + CHR$(10): NEXT
Pad "paragraph"
DO WHILE PadOpen
    PadAt -280, 1: PadParagraph long$, 20
    IF PadFrame = 2 THEN _ECHO "paragraph " + PadScreenText(15, -1): PadClose
LOOP
_ECHO "done"
SYSTEM

SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
