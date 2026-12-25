' What opens over the widgets: a list that drops down, a calendar, a context menu,
' messages in the corner. The widgets under them do not see the keys and clicks.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
$CONSOLE
DIM items(1 TO 3) AS STRING
items(1) = "red": items(2) = "green": items(3) = "blue"
Pad "popups"
d$ = "2024-02-29": e$ = "2023-02-29"
' the date: a day on, a week on, a month back twice, Enter; opened again and Esc; Del
Press 13: Press 19712: Press 20480: Shot: Press 18688: Press 18688: Press 13: Press 32: Press 19200: Press 27: Press 21248
' no date: it begins today
Press 9: Press 9: Press 13: Press 13
' the list: opened with a click, one is clicked; opened, a click beside it closes it
' and does not reach the button there
ClickAt 5, 10: Shot: ClickAt 9, 10: ClickAt 5, 10: ClickAt 3, 40: ClickAt 3, 40
' the right button on the second row of the list, then Down, Down (past the line), Enter
gpPush 4, 1, 5, 13: Press 20480: Press 20480: Shot: Press 13
' Shift+F10 on it, Esc; nothing for the program
Held 17408, -1, 0: Press 27: Press 27
DO WHILE PadOpen
    d$ = PadDate("Day", d$): IF PadChanged THEN _ECHO "day [" + d$ + "]"
    PadSameLine 15: IF PadButton("Button") THEN _ECHO "button": PadToast "Saved", 60, "good": PadToast "ที่นี่", 60: PadToast "gone", 0
    e$ = PadDate("End", e$): IF PadChanged THEN _ECHO "end is today" + STR$(e$ = MID$(DATE$, 7) + "-" + LEFT$(DATE$, 5)): e$ = "2025-01-31"
    n = PadSelect("Size", "S|M|L|XL", n): IF PadChanged THEN _ECHO "size" + STR$(n)
    PadAt 12, 3
    i = PadList(items(), 3, i, 3, 20): IF PadChanged THEN _ECHO "row" + STR$(i)
    pick$ = PadContext("Copy|-|Delete"): IF pick$ <> "" THEN _ECHO "pick " + pick$ + STR$(i)
    IF PadKey("Esc") THEN _ECHO "esc for the program"
    IF PadKey("F1") THEN _ECHO "never"
    IF PadFrame = 5 OR PadFrame = 19 OR PadFrame = 26 THEN _ECHO "frame" + STR$(PadFrame): Screens 3, 18
    IF gpgQN = 0 THEN quiet = quiet + 1: IF quiet = 2 THEN PadClose
LOOP
_ECHO "end": Screens 1, 6
' in Thai, at the foot of a small screen: the calendar goes above its field
Pad "ไทย", 40, 25
PadLanguage "th"
d$ = "2026-12-31": Press 32
DO WHILE PadOpen
    PadAt 20, 28: d$ = PadDate("", d$)
    IF PadFrame = 4 THEN PadClose
LOOP
Screens 8, 25
_ECHO gpDayName$(gpDayOf("2026-12-31")) + " " + gpMonth$(2)
PadLanguage "en"
' all days from 1899 to 2101 there and back, and what is no date
FOR k& = gpDayNumber(1899, 1, 1) TO gpDayNumber(2101, 12, 31)
    IF gpDayOf(gpDayText$(k&)) <> k& THEN _ECHO "wrong day" + STR$(k&): EXIT FOR
NEXT
_ECHO gpDayText$(1) + " " + gpDayText$(3652059) + STR$((gpDayOf("2026-12-25") - 1) MOD 7) + STR$(gpDayOf("2026-13-01")) + STR$(gpDayOf("2026-1-1")) + STR$(gpDayOf("0000-01-01")) + STR$(gpDayOf("ab"))
SYSTEM

' A frame in which the screen is looked at: F1 does nothing in what is open.
SUB Shot
    Press 15104
END SUB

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
