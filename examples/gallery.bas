' Every kind of widget on four pages: fields that are checked, lists, charts and text.
' Ctrl+P finds a command, F1 shows the keys, the right button opens a menu.
'   qb run examples/gallery.bas
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_edit'
'$IMPORT:'glyphpad_layout'
'$IMPORT:'glyphpad_data'
'$IMPORT:'glyphpad_forms'
'$IMPORT:'glyphpad_files'
DIM tree(1 TO 9) AS STRING, tasks(1 TO 5) AS STRING, done(1 TO 5) AS LONG
DIM cells(1 TO 6, 1 TO 3) AS STRING, marks(1 TO 6) AS LONG, lines(1 TO 500) AS STRING, load(1 TO 40) AS DOUBLE
FOR i = 1 TO 9: READ tree(i): NEXT
DATA Drinks,"  Coffee","    Latte","    Iced latte","  Tea",Food,"  Rice","  Noodles",Sweets
FOR i = 1 TO 5: READ tasks(i): NEXT
DATA Buy milk,Water the plants,Call mum,Read a book,Sleep
FOR i = 1 TO 6: FOR j = 1 TO 3: READ cells(i, j): NEXT: NEXT
DATA Mango,45,Thailand,Apple,30,Japan,Orange,25,Thailand,Grape,120,Chile,Banana,9.5,Thailand,Kiwi,80,New Zealand

Pad "Gallery"
page = 1: themeNow = 1: guests# = 2: volume# = 40: split = 40: notes = -1
memo$ = "Write here." + CHR$(10) + "Select with Shift and the arrows." + CHR$(10) + "Ctrl+Z takes back."
DO WHILE PadOpen
    page = PadTabs("Fields|Lists|Charts|Text", page)
    SELECT CASE page
        CASE 1
            PadColumns "*|34"
            who$ = PadInput("Name  ", who$, 20): PadNeed LEN(who$) > 0, "Who?"
            PadHint "The name that is on the door"
            secret$ = PadPassword("Secret", secret$, 20): PadNeed LEN(secret$) >= 4, "4 letters"
            city$ = PadCombo("City  ", city$, "Bangkok|Chiang Mai|Khon Kaen|Phuket|Songkhla", 18)
            size = PadSelect("Room  ", "Small|Medium|Large", size)
            day$ = PadDate("Day   ", day$)
            guests# = PadNumber("Guests", guests#, 1, 12)
            volume# = PadSlider("Volume", volume#, 0, 100, 5)
            late = PadSwitch("Late breakfast", late)
            PadSkip
            IF PadButton("Book") THEN
                IF PadValid THEN PadToast "Booked for " + who$, 4, "good" ELSE PadShowErrors
            END IF
            PadColumn
            themeNow = PadSelect("Theme", PadThemes$, themeNow)
            IF PadChanged THEN PadTheme Part$(PadThemes$, themeNow)
            notes = PadSection("Notes", notes)
            IF notes THEN
                PadParagraph "What is not filled in is said when the field is left, or when Book is pressed."
                PadStyle "text:yellow,back:red": PadLabel " In a colour of its own ": PadStyle ""
                PadEnable 0: IF PadButton("Not today") THEN BEEP
                PadEnable -1
            END IF
            PadColumnsEnd
        CASE 2
            split = PadSplit(split, 20, 60, 5, 19)
            PadAt 5, 3, split - 5
            PadHeading "Menu"
            node = PadTree(tree(), 9, node, 8)
            PadHeading "Tasks"
            task = PadChecklist(tasks(), done(), 5, task, 5)
            PadAt 5, split + 3, 76 - split
            PadHeading "Fruit"
            row = PadGrid("Name|Price:7>|From", cells(), marks(), 6, row, 7)
            SELECT CASE PadContext("Dearer|Cheaper|-|About")
                CASE "Dearer": IF row THEN cells(row, 2) = LTRIM$(STR$(VAL(cells(row, 2)) + 1))
                CASE "Cheaper": IF row THEN cells(row, 2) = LTRIM$(STR$(VAL(cells(row, 2)) - 1))
                CASE "About": PadMessage "Fruit", "S sorts by a column, Space marks a row."
            END SELECT
        CASE 3
            IF PadFrame MOD 6 = 0 THEN
                FOR i = 1 TO 39: load(i) = load(i + 1): NEXT
                load(40) = 50 + 40 * SIN(PadFrame / 40) + RND * 10
                IF n < 500 THEN n = n + 1: lines(n) = TIME$ + "  load" + STR$(INT(load(40)))
            END IF
            PadColumns "42|*"
            PadHeading "Load"
            PadSpark load(), 40, 40, 5
            PadGauge "Now", load(40), 0, 100, 24, 85
            PadSkip
            PadHeading "Sold"
            DIM sold(1 TO 4) AS DOUBLE
            sold(1) = 12: sold(2) = 30: sold(3) = 21.5: sold(4) = 7
            PadBars "Mon|Tue|Wed|Thu", sold(), 4
            PadColumn
            PadHeading "Log"
            PadLog lines(), n, 14
            PadSpinner "measuring"
            PadColumnsEnd
        CASE 4
            PadBig "glyphpad"
            memo$ = PadEdit("Memo", memo$, 8)
            PadArea "help", 6
            PadParagraph "This part scrolls by itself, with the wheel or with the keys once Tab has come to it."
            PadParagraph "A text that is longer than a line is cut between its words, and it is cut again when the window gets another width."
            FOR i = 1 TO 9: PadLabel "Line" + STR$(i): NEXT
            PadAreaEnd
    END SELECT
    IF PadShortcut("Ctrl+O", "Open") THEN
        file$ = PadAskFile("Open", "", "*.txt;*.bas;*.md")
        IF file$ <> "" THEN PadToast file$
    END IF
    IF PadShortcut("Ctrl+R", "Rename") THEN who$ = PadAskText("Rename", "The new name:", who$)
    IF PadShortcut("", "Dark colours") THEN PadTheme "dark"
    IF PadShortcut("", "Blue colours") THEN PadTheme "blue"
    IF PadShortcut("F1", "Keys") THEN PadKeyHelp
    IF PadShortcut("Ctrl+P", "Commands") THEN x$ = PadPalette
    IF PadShortcut("Esc", "Quit") THEN PadClose
    PadHelpLine
LOOP
SYSTEM

' Part n of a text whose parts have | between them.
FUNCTION Part$ (text AS STRING, n AS LONG)
    DIM i AS LONG, p AS LONG
    p = 1
    FOR i = 2 TO n: p = INSTR(p, text, "|") + 1: NEXT
    Part$ = MID$(text, p, INSTR(p, text + "|", "|") - p)
END FUNCTION
