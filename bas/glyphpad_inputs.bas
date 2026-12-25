'===============================================================================
' glyphpad_inputs ('$IMPORT:'glyphpad_inputs')
'===============================================================================
' More ways to fill in and to choose, beside PadInput, PadCheck and PadRadio: numbers,
' sliders, calendars, lists that drop down, switches, tabs, parts that fold
' and menus of the right button:
'
'   '$IMPORT:'glyphpad_inputs'
'   guests# = PadNumber("Guests", guests#, 1, 12)
'   day$ = PadDate("Day", day$)
'   size = PadSelect("Size", "Small|Medium|Large", size)
'
' Thai names of months and days and Buddhist years come from siamtext.
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'
'$IMPORT:'siamtext_kit'

' the list or calendar that is open: the chosen line, the first line shown, a text of
' its own, its place
DIM SHARED gpgPopSel AS LONG, gpgPopTop AS LONG, gpgPopText AS STRING
DIM SHARED gpgPopRow AS LONG, gpgPopCol AS LONG
' where widgets are drawn, kept while the list is
DIM SHARED gpgLayTop AS LONG, gpgLayBottom AS LONG, gpgLayLeft AS LONG, gpgLayRight AS LONG, gpgLayOff AS LONG

' A switch, on or off: gives back value, changed when it is clicked or Space or Enter
' is pressed on it (-1 on, 0 off).
FUNCTION PadSwitch% (caption AS STRING, value AS LONG)
    DIM r AS LONG, c AS LONG, f AS LONG, v AS LONG, w AS LONG
    v = (value <> 0): w = gpCells(caption) + 6
    gpPlace w, 1, r, c
    f = gpFocusable(gpKey$("switch", caption), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(32) OR gpTake(13) THEN gpgChanged = -1
    END IF
    IF gpClicked(r, c, w, 1) THEN gpgChanged = -1
    IF gpgChanged THEN v = NOT v
    IF v THEN
        gpPut r, c, "[  " + CHR$(254) + "]", gpgAccent, gpgBg
    ELSE
        gpPut r, c, "[" + CHR$(254) + "  ]", gpgDim, gpgBg
    END IF
    IF f THEN gpPut r, c + 6, caption, gpgFocusFg, gpgFocusBg ELSE gpPut r, c + 6, caption, gpgFg, gpgBg
    PadSwitch% = v
END FUNCTION

' Tabs beside each other, "General|Colours|About": gives back the number of the open
' one, from 1. Left, Right and a click change it; the program shows what is on it.
FUNCTION PadTabs% (names AS STRING, value AS LONG)
    DIM r AS LONG, c AS LONG, w AS LONG, f AS LONG, v AS LONG, n AS LONG, i AS LONG, x AS LONG, from AS LONG, tw AS LONG
    n = gpMenuCount(names)
    v = value: IF v < 1 THEN v = 1
    IF v > n THEN v = n
    w = gpRoom: IF w < 8 THEN w = 8
    gpPlace w, 2, r, c
    f = gpFocusable(gpKey$("tabs", names), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(19200) THEN v = v - 1: IF v < 1 THEN v = n
        IF gpTake(19712) THEN v = v + 1: IF v > n THEN v = 1
    END IF
    ' the first one shown: so many are left out that the open one fits
    from = gpTabFrom(names, v, w)
    x = c
    FOR i = from TO n
        tw = gpCells(gpMenuPart$(names, i)) + 2
        IF x + tw > c + w THEN EXIT FOR
        IF gpClicked(r, x, tw, 1) THEN v = i
        x = x + tw + 1
    NEXT
    IF v <> value THEN gpgChanged = -1
    gpPut r + 1, c, STRING$(w, 196), gpgLine, gpgBg
    x = c
    FOR i = from TO n
        tw = gpCells(gpMenuPart$(names, i)) + 2
        IF i <> v AND x + tw > c + w THEN EXIT FOR
        IF i <> v THEN
            gpPut r, x, " " + gpMenuPart$(names, i) + " ", gpgFg, gpgBg
        ELSEIF f THEN
            gpPut r, x, " " + gpMenuPart$(names, i) + " ", gpgFocusFg, gpgFocusBg
        ELSE
            gpPut r, x, " " + gpMenuPart$(names, i) + " ", gpgTitleFg, gpgTitleBg
        END IF
        x = x + tw + 1
    NEXT
    PadTabs% = v
END FUNCTION

FUNCTION gpTabFrom& (names AS STRING, v AS LONG, w AS LONG)
    DIM from AS LONG, i AS LONG, all AS LONG
    FOR from = 1 TO v
        all = -1
        FOR i = from TO v: all = all + gpCells(gpMenuPart$(names, i)) + 3: NEXT
        IF all <= w THEN EXIT FOR
    NEXT
    IF from > v THEN from = v
    gpTabFrom& = from
END FUNCTION

' The line over a part of the page that can be closed: gives back opened, -1 or 0,
' changed when it is clicked or Space or Enter is pressed on it.
'   more = PadSection("More", more)
'   IF more THEN ...
FUNCTION PadSection% (caption AS STRING, opened AS LONG)
    DIM r AS LONG, c AS LONG, f AS LONG, v AS LONG, w AS LONG, t AS STRING
    v = (opened <> 0): w = gpRoom
    IF w < gpCells(caption) + 3 THEN w = gpCells(caption) + 3
    gpPlace w, 1, r, c
    f = gpFocusable(gpKey$("section", caption), r, c, w, 1)
    gpgChanged = 0: gpgEntered = 0
    IF f THEN
        IF gpTake(32) OR gpTake(13) THEN gpgChanged = -1
    END IF
    IF gpClicked(r, c, w, 1) THEN gpgChanged = -1
    IF gpgChanged THEN v = NOT v
    IF v THEN t = CHR$(31) ELSE t = CHR$(16)
    gpPut r, c, STRING$(w, 196), gpgLine, gpgBg
    IF f THEN
        gpPut r, c, t + " " + caption + " ", gpgFocusFg, gpgFocusBg
    ELSE
        gpPut r, c, t + " " + caption + " ", gpgAccent, gpgBg
    END IF
    PadSection% = v
END FUNCTION

' One of several in a list that drops down: choices$ is "Small|Medium|Large". Gives
' back the number of the chosen one from 1, or 0 when none is. Enter, Space or a click
' opens the list; the arrows, a first letter, Enter and the mouse choose in it, Esc
' closes it. Left and Right change it while it is closed.
FUNCTION PadSelect% (caption AS STRING, choices AS STRING, value AS LONG, OPTIONAL wide AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, v AS LONG, w AS LONG, lw AS LONG, n AS LONG, i AS LONG, id AS STRING, pick AS LONG, fg AS LONG, bg AS LONG
    IF choices <> "" THEN n = gpMenuCount(choices)
    IF n > 32767 THEN n = 32767
    v = value: IF v < 0 OR v > n THEN v = 0
    w = wide
    IF w <= 0 THEN
        gpSplit choices, n
        FOR i = 1 TO n
            IF gpCells(gpgPart(i)) + 2 > w THEN w = gpCells(gpgPart(i)) + 2
        NEXT
    END IF
    IF w < 4 THEN w = 4
    IF caption <> "" THEN lw = gpCells(caption) + 2
    gpPlace lw + w + 2, 1, r, c
    id = gpKey$("select", caption)
    f = gpFocusable(id, r, c + lw, w + 2, 1)
    gpgChanged = 0: gpgEntered = 0
    IF gpgPopKey = id THEN
        pick = gpPopList(choices, r, c + lw, w, -1, 0)
        IF pick > 0 THEN v = pick
    ELSE
        IF f THEN
            IF gpTake(19200) THEN v = v - 1: IF v < 1 THEN v = _IIF(n > 0, 1, 0)
            IF gpTake(19712) THEN v = v + 1: IF v > n THEN v = n
            IF gpTake(13) OR gpTake(32) THEN gpPopOpen id, v
        END IF
        IF gpClicked(r, c + lw, w + 2, 1) THEN gpgClick = 0: gpPopOpen id, v
        IF gpgPopKey = id THEN pick = gpPopList(choices, r, c + lw, w, -1, 0)
    END IF
    IF v <> value THEN gpgChanged = -1
    fg = gpgFieldFg: bg = gpgFieldBg
    IF f THEN fg = gpgFocusFg: bg = gpgFocusBg
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw, "[", gpgLine, gpgBg
    IF v > 0 THEN gpPut r, c + lw + 1, gpFit$(gpMenuPart$(choices, v), w - 1, 0), fg, bg ELSE gpPut r, c + lw + 1, SPACE$(w - 1), fg, bg
    gpPut r, c + lw + w, CHR$(31), fg, bg
    gpPut r, c + lw + w + 1, "]", gpgLine, gpgBg
    PadSelect% = v
END FUNCTION

' A number from lowest to highest: typed, or changed by stepBy with Up, Down, the
' wheel and a click on - or +. decimals is how many digits come after the point, 0 to
' 9. Gives back the number; a text that is no number, or one out of range, is red and
' gives the number from before.
FUNCTION PadNumber# (caption AS STRING, value AS DOUBLE, lowest AS DOUBLE, highest AS DOUBLE, OPTIONAL stepBy AS DOUBLE = 1, OPTIONAL wide AS LONG = 8, OPTIONAL decimals AS LONG = 0)
    DIM r AS LONG, c AS LONG, f AS LONG, slot AS LONG, id AS STRING, lw AS LONG, v AS DOUBLE, t AS STRING, s AS STRING, hue AS LONG, move AS LONG, w AS LONG, ok AS LONG, entered AS LONG
    IF caption <> "" THEN lw = gpCells(caption) + 2
    w = lw + wide + 6
    gpPlace w, 1, r, c
    id = gpKey$("number", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c + lw, w - lw, 1)
    v = gpWithin#(value, lowest, highest)
    IF f THEN
        IF gpTake(18432) THEN move = 1
        IF gpTake(20480) THEN move = -1
        IF gpgWheel <> 0 AND gpInside(r, c + lw, w - lw, 1) THEN move = -gpgWheel: gpgWheel = 0
    END IF
    IF gpClicked(r, c + w - 3, 1, 1) THEN move = -1
    IF gpClicked(r, c + w - 1, 1, 1) THEN move = 1
    IF move THEN v = gpWithin#(v + move * stepBy, lowest, highest): gpgsA(slot) = 0
    ' while it is typed in, its text is kept as it was typed
    IF f = 0 THEN gpgsA(slot) = 0
    t = gpNumber$(v, decimals)
    v = VAL(t)
    IF gpgsA(slot) THEN t = gpgsText(slot)
    hue = gpgFieldFg
    IF gpgsA(slot) THEN IF gpInRange(t, lowest, highest) = 0 THEN gpgFieldFg = gpAlarm(gpgFieldBg)
    s = gpField$(t, slot, r, c + lw, wide, f, 0, "0123456789.-")
    gpgFieldFg = hue
    entered = gpgEntered
    IF gpgChanged THEN
        gpgsA(slot) = -1: gpgsText(slot) = s
        ok = gpInRange(s, lowest, highest)
        IF ok THEN v = VAL(gpNumber$(VAL(s), decimals))
    END IF
    IF entered THEN gpgsA(slot) = 0
    gpgChanged = (v <> value)
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + w - 3, "-", gpgAccent, gpgBg
    gpPut r, c + w - 1, "+", gpgAccent, gpgBg
    PadNumber# = v
END FUNCTION

' A number from lowest to highest on a line: Left and Right change it by stepBy, PgUp
' and PgDn by ten times that, Home and End go to its ends, and the mouse drags it.
FUNCTION PadSlider# (caption AS STRING, value AS DOUBLE, lowest AS DOUBLE, highest AS DOUBLE, OPTIONAL stepBy AS DOUBLE = 1, OPTIONAL wide AS LONG = 20)
    DIM r AS LONG, c AS LONG, f AS LONG, lw AS LONG, v AS DOUBLE, by AS DOUBLE, w AS LONG, d AS LONG, knob AS LONG, id AS STRING, nw AS LONG
    IF caption <> "" THEN lw = gpCells(caption) + 2
    by = stepBy: IF by <= 0 THEN by = 1
    DO WHILE d < 6 AND ABS(by * 10 ^ d - _ROUND(by * 10 ^ d)) > .000001: d = d + 1: LOOP
    nw = LEN(gpNumber$(highest, d)): IF LEN(gpNumber$(lowest, d)) > nw THEN nw = LEN(gpNumber$(lowest, d))
    w = wide: IF w < 3 THEN w = 3
    gpPlace lw + w + 1 + nw, 1, r, c
    id = gpKey$("slider", caption)
    f = gpFocusable(id, r, c + lw, w, 1)
    gpgChanged = 0: gpgEntered = 0
    v = gpWithin#(value, lowest, highest)
    IF f THEN
        IF gpTake(19200) THEN v = v - by
        IF gpTake(19712) THEN v = v + by
        IF gpTake(18688) THEN v = v + by * 10
        IF gpTake(20736) THEN v = v - by * 10
        IF gpTake(18176) THEN v = lowest
        IF gpTake(20224) THEN v = highest
    END IF
    IF gpDragged(id, r, c + lw, w, 1) THEN
        v = lowest + _ROUND((gpgMx - c - lw) / (w - 1) * (highest - lowest) / by) * by
        IF gpgMx >= c + lw + w - 1 THEN v = highest ' it may be between two steps
    END IF
    v = VAL(gpNumber$(gpWithin#(v, lowest, highest), d))
    IF v <> value THEN gpgChanged = -1
    IF highest > lowest THEN knob = INT((v - lowest) / (highest - lowest) * (w - 1) + .5)
    IF knob < 0 THEN knob = 0
    IF knob > w - 1 THEN knob = w - 1
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw, STRING$(knob, 205), gpgAccent, gpgBg
    gpPut r, c + lw + knob, STRING$(w - knob, 196), gpgLine, gpgBg
    IF f THEN gpPut r, c + lw + knob, CHR$(219), gpgFocusBg, gpgBg ELSE gpPut r, c + lw + knob, CHR$(219), gpgAccent, gpgBg
    IF f THEN gpPut r, c + lw + w + 1, gpNumber$(v, d), gpgFocusFg, gpgFocusBg ELSE gpPut r, c + lw + w + 1, gpNumber$(v, d), gpgFg, gpgBg
    PadSlider# = v
END FUNCTION

' A line of text with choices to take, "Bangkok|Chiang Mai|...": those that have the
' typed text in them drop down, and so do all of them with Down or a click on the
' arrow. Any other text may be typed too. Gives back the text.
FUNCTION PadCombo$ (caption AS STRING, text AS STRING, choices AS STRING, OPTIONAL wide AS LONG = 20)
    DIM r AS LONG, c AS LONG, f AS LONG, slot AS LONG, id AS STRING, lw AS LONG, s AS STRING, some AS STRING, pick AS LONG, picked AS LONG, edited AS LONG
    IF caption <> "" THEN lw = gpCells(caption) + 2
    gpPlace lw + wide + 3, 1, r, c
    id = gpKey$("combo", caption)
    slot = gpSlot(id)
    f = gpFocusable(id, r, c + lw, wide + 3, 1)
    s = text
    IF gpgPopKey = id THEN
        some = choices: IF gpgPopText = "some" THEN some = gpFilter$(choices, s)
        IF some = "" THEN
            gpgPopKey = "": gpPopLive
        ELSE
            pick = gpPopList(some, r, c + lw, wide, 0, 0)
            IF pick > 0 THEN s = gpMenuPart$(some, pick): gpgsCaret(slot) = -1: picked = (s <> text)
        END IF
    ELSEIF f THEN
        IF gpTake(20480) THEN
            gpgPopText = "": IF choices <> "" THEN gpPopOpen id, 1
        END IF
    END IF
    IF gpClicked(r, c + lw + wide + 2, 1, 1) THEN
        gpgClick = 0: gpgPopText = ""
        IF choices <> "" THEN gpPopOpen id, 1
    END IF
    s = gpField$(s, slot, r, c + lw, wide, f, 0, "")
    edited = gpgChanged
    IF edited THEN
        some = gpFilter$(choices, s)
        gpgPopKey = "": gpgPopText = "some": gpgLayN = 0
        IF some <> "" AND s <> "" THEN gpPopOpen id, 0
    END IF
    IF gpgPopKey = id AND gpgPopSeen = 0 THEN
        ' opened in this frame: drawn at once, without a key
        IF gpgPopText = "some" THEN some = gpFilter$(choices, s) ELSE some = choices
        pick = gpPopList(some, r, c + lw, wide, 0, 0)
    END IF
    gpgChanged = (picked <> 0 OR edited <> 0)
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw + wide + 2, CHR$(31), gpgAccent, gpgBg
    PadCombo$ = s
END FUNCTION

' A date, as "2026-12-31" or "" for none. Enter, Space or a click opens a calendar:
' the arrows go by days and weeks, PgUp and PgDn by months, Home to today; Enter or a
' click takes the day, Esc closes it. Del empties the field. The week starts on
' Monday; PadLanguage "th" shows Thai names and the Buddhist year.
FUNCTION PadDate$ (caption AS STRING, dateText AS STRING)
    DIM r AS LONG, c AS LONG, f AS LONG, id AS STRING, lw AS LONG, w AS LONG, v AS STRING, day AS LONG, fg AS LONG, bg AS LONG, shown AS STRING
    IF caption <> "" THEN lw = gpCells(caption) + 2
    w = 13
    gpPlace lw + w + 2, 1, r, c
    id = gpKey$("date", caption)
    f = gpFocusable(id, r, c + lw, w + 2, 1)
    gpgChanged = 0: gpgEntered = 0
    v = dateText
    day = gpDayOf(v)
    IF gpgPopKey <> id THEN
        IF f THEN
            IF gpTake(13) OR gpTake(32) THEN gpPopOpen id, day
            IF gpTake(21248) OR gpTake(8) THEN v = ""
        END IF
        IF gpClicked(r, c + lw, w + 2, 1) THEN gpgClick = 0: gpPopOpen id, day
        IF gpgPopKey = id AND day = 0 THEN gpgPopSel = gpToday
    END IF
    IF gpgPopKey = id THEN
        day = gpCalendar(r, c + lw)
        IF day > 0 THEN v = gpDayText$(day)
    END IF
    IF v <> dateText THEN gpgChanged = -1
    day = gpDayOf(v)
    IF day > 0 THEN shown = gpDayName$(day)
    fg = gpgFieldFg: bg = gpgFieldBg
    IF f THEN fg = gpgFocusFg: bg = gpgFocusBg
    IF caption <> "" THEN gpPut r, c, caption + ":", gpgFg, gpgBg
    gpPut r, c + lw, "[", gpgLine, gpgBg
    gpPut r, c + lw + 1, gpFit$(shown, w - 1, 0), fg, bg
    gpPut r, c + lw + w, CHR$(31), fg, bg
    gpPut r, c + lw + w + 1, "]", gpgLine, gpgBg
    PadDate$ = v
END FUNCTION

' A menu for the widget just drawn, "Copy|Paste|-|Delete" (- is a line between): the
' right button on it opens the menu, and so does Shift+F10 while it has the keyboard.
' Gives the line in the frame in which it is chosen, else "". Before the first widget it
' is a menu for the whole screen. The right button also chooses the row of a list.
FUNCTION PadContext$ (choices AS STRING)
    DIM id AS STRING, pick AS LONG, n AS LONG, w AS LONG, i AS LONG, r AS LONG, c AS LONG, hit AS LONG
    gpgContext = -1
    IF gpgLastN > 0 THEN id = gpgnKey(gpgKeyBase + gpgLastN)
    id = "context" + CHR$(0) + id + CHR$(0) + choices
    IF gpgPopKey <> id THEN
        r = gpgLastRow: c = gpgLastCol
        IF gpgRight THEN hit = gpInside(r, c, gpgLastW, gpgLastH)
        IF hit THEN gpgRight = 0: gpPopOpen id, 0: gpgPopRow = gpgMy: gpgPopCol = gpgMx
        IF gpgShift <> 0 AND PadFocused <> 0 THEN
            IF gpTake(17408) THEN gpPopOpen id, 0: gpgPopRow = r: gpgPopCol = c + 2
        END IF
    END IF
    IF gpgPopKey = id THEN
        gpSplit choices, n
        FOR i = 1 TO n
            IF gpCells(gpgPart(i)) + 2 > w THEN w = gpCells(gpgPart(i)) + 2
        NEXT
        pick = gpPopList(choices, gpgPopRow, gpgPopCol, w, -1, -1)
        IF pick > 0 THEN PadContext$ = gpMenuPart$(choices, pick)
    END IF
END FUNCTION

' What is drawn between gpLayerOn and gpLayerOff is kept until the end of the frame.
SUB gpLayerOn
    gpgLayTop = gpgClipTop: gpgLayBottom = gpgClipBottom: gpgLayLeft = gpgClipLeft: gpgLayRight = gpgClipRight: gpgLayOff = gpgOff
    gpClipAll
    gpgOff = 0: gpgLayer = -1
END SUB

SUB gpLayerOff
    gpgClipTop = gpgLayTop: gpgClipBottom = gpgLayBottom: gpgClipLeft = gpgLayLeft: gpgClipRight = gpgLayRight: gpgOff = gpgLayOff
    gpgLayer = 0
END SUB

' Opens the list or calendar of widget id, with line sel chosen.
SUB gpPopOpen (id AS STRING, sel AS LONG)
    gpgPopKey = id: gpgPopSel = sel: gpgPopTop = 0: gpgPopSeen = 0: gpgLayN = 0
    gpgPopKeyN = 0: gpgPopTab = 0: gpgPopClick = 0: gpgPopWheel = 0: gpgPopRight = 0
END SUB

' Gives the kept input back.
SUB gpPopLive
    gpNoInput
    IF gpgPopKeyN THEN gpgKeyN = 1: gpgKey(1) = gpgPopCode
    gpgTabMove = gpgPopTab: gpgClick = gpgPopClick: gpgWheel = gpgPopWheel: gpgRight = gpgPopRight
    gpgPopKeyN = 0: gpgPopTab = 0: gpgPopClick = 0: gpgPopWheel = 0: gpgPopRight = 0
END SUB

' Where a box w x h goes that belongs to row r and column c: below it, or above it when
' there is no room.
SUB gpPopPlace (r AS LONG, c AS LONG, w AS LONG, h AS LONG, top AS LONG, x AS LONG)
    top = r + 1
    IF top + h - 1 > gpgRows THEN
        top = r - h
        IF top < 1 THEN top = gpgRows - h + 1
        IF top < 1 THEN top = 1
    END IF
    x = c: IF x + w - 1 > gpgCols THEN x = gpgCols - w + 1
    IF x < 1 THEN x = 1
END SUB

' The open list of choices$ under row r: gives the number of the one that is taken now,
' else 0. It closes itself. With jump a first letter goes to the next one that starts
' with it; without, the keys that the list does not use are left for the widget. With
' rules "-" is a line between.
FUNCTION gpPopList& (choices AS STRING, r AS LONG, c AS LONG, wide AS LONG, jump AS LONG, rules AS LONG)
    DIM n AS LONG, h AS LONG, w AS LONG, top AS LONG, x AS LONG, i AS LONG, k AS LONG, sel AS LONG, pick AS LONG, shut AS LONG, letter AS STRING, fg AS LONG, bg AS LONG, was AS LONG, tabbed AS LONG
    gpgPopSeen = -1
    IF choices <> "" THEN gpSplit choices, n
    h = n: IF h > 10 THEN h = 10
    IF h > gpgRows - 3 THEN h = gpgRows - 3
    w = wide: IF w > gpgCols - 2 THEN w = gpgCols - 2
    IF w < 1 THEN w = 1
    gpPopPlace r, c, w + 2, h + 2, top, x
    gpPopLive
    gpLayerOn
    sel = gpgPopSel: was = sel: IF sel > n THEN sel = n
    IF gpgPopTop = 0 AND sel > h THEN gpgPopTop = sel - h
    IF gpTake(18432) THEN sel = gpPopStep(sel, -1, n, rules)
    IF gpTake(20480) THEN sel = gpPopStep(sel, 1, n, rules)
    IF gpTake(18688) THEN sel = sel - (h - 1): IF sel < 1 THEN sel = gpPopStep(0, 1, n, rules)
    IF gpTake(20736) THEN sel = sel + (h - 1): IF sel > n THEN sel = n
    IF jump THEN
        IF gpTake(18176) THEN sel = gpPopStep(0, 1, n, rules)
        IF gpTake(20224) THEN sel = n
        IF sel > 0 THEN IF gpTake(32) THEN pick = sel
        FOR i = 1 TO gpgKeyN
            IF (gpgKey(i) > 32 AND gpgKey(i) < 256) OR gpgKey(i) > gpgUnicode THEN
                letter = UCASE$(gpTyped$(gpgKey(i)))
                FOR k = 1 TO n
                    IF UCASE$(LEFT$(gpgPart((sel + k - 1) MOD n + 1), LEN(letter))) = letter THEN sel = (sel + k - 1) MOD n + 1: EXIT FOR
                NEXT
            END IF
        NEXT
    END IF
    IF rules <> 0 AND sel > 0 THEN IF gpgPart(sel) = "-" THEN sel = gpPopStep(sel, 1, n, rules)
    IF sel > 0 THEN IF gpTake(13) THEN pick = sel
    IF gpTake(27) THEN shut = -1
    IF gpgTabMove THEN shut = -1: tabbed = gpgTabMove
    IF gpgWheel THEN gpgPopTop = gpgPopTop + gpgWheel * 3
    IF gpgClick THEN
        IF gpInside(top + 1, x, w + 1, h) THEN
            i = gpgPopTop + gpgMy - top
            pick = i: IF rules <> 0 THEN IF gpgPart(i) = "-" THEN pick = 0
        ELSEIF gpInside(top, x, w + 2, h + 2) = 0 THEN
            shut = -1
        END IF
    END IF
    IF gpgRight THEN shut = -1
    IF sel <> was THEN gpShowRow gpgPopTop, sel, h
    IF gpgPopTop > n - h THEN gpgPopTop = n - h
    IF gpgPopTop < 0 THEN gpgPopTop = 0
    gpgPopSel = sel
    IF pick <> 0 OR shut <> 0 THEN
        gpgPopKey = ""
    ELSE
        gpFrame top, x, w + 2, h + 2, "", gpgTitleFg, gpgTitleBg
        FOR i = 1 TO h
            fg = gpgTitleFg: bg = gpgTitleBg
            k = gpgPopTop + i
            IF k = sel THEN fg = gpgFocusFg: bg = gpgFocusBg
            IF rules <> 0 AND gpgPart(k) = "-" THEN
                gpPut top + i, x, CHR$(195) + STRING$(w, 196) + CHR$(180), fg, bg
            ELSE
                gpPut top + i, x + 1, gpFit$(" " + gpgPart(k), w, 0), fg, bg
            END IF
        NEXT
        IF n > h THEN
            IF gpgPopTop > 0 THEN gpPut top + 1, x + w + 1, CHR$(30), gpgTitleFg, gpgTitleBg
            IF gpgPopTop < n - h THEN gpPut top + h, x + w + 1, CHR$(31), gpgTitleFg, gpgTitleBg
        END IF
    END IF
    gpLayerOff
    IF jump THEN gpgKeyN = 0
    gpgClick = 0: gpgWheel = 0: gpgRight = 0: gpgTabMove = tabbed
    gpPopList& = pick
END FUNCTION

' The line one step from sel, past the lines between; it stops at the ends.
FUNCTION gpPopStep& (sel AS LONG, way AS LONG, n AS LONG, rules AS LONG)
    DIM k AS LONG
    gpPopStep& = sel
    k = sel + way
    DO WHILE k >= 1 AND k <= n
        IF rules = 0 THEN gpPopStep& = k: EXIT FUNCTION
        IF gpgPart(k) <> "-" THEN gpPopStep& = k: EXIT FUNCTION
        k = k + way
    LOOP
END FUNCTION

' The open calendar: gives the day (gpDayOf) that is taken now, else 0.
FUNCTION gpCalendar& (r AS LONG, c AS LONG)
    DIM top AS LONG, x AS LONG, y AS LONG, m AS LONG, d AS LONG, sel AS LONG, first AS LONG, i AS LONG, k AS LONG, pick AS LONG, shut AS LONG, tabbed AS LONG, move AS LONG
    DIM fg AS LONG, bg AS LONG, t AS STRING, days AS LONG
    gpgPopSeen = -1
    gpPopPlace r, c, 24, 10, top, x
    gpPopLive
    gpLayerOn
    sel = gpgPopSel
    IF gpTake(19200) THEN sel = sel - 1
    IF gpTake(19712) THEN sel = sel + 1
    IF gpTake(18432) THEN sel = sel - 7
    IF gpTake(20480) THEN sel = sel + 7
    IF gpTake(18688) THEN move = -1
    IF gpTake(20736) THEN move = 1
    IF gpTake(18176) THEN sel = gpToday
    IF gpgWheel THEN move = gpgWheel
    IF gpgClick <> 0 AND gpgMy = top + 1 THEN
        IF gpgMx = x + 2 THEN move = -1
        IF gpgMx = x + 21 THEN move = 1
    END IF
    IF sel < 1 THEN sel = 1
    IF sel > 3652059 THEN sel = 3652059 ' the end of the year 9999
    IF move THEN
        gpDayParts sel, y, m, d
        m = m + SGN(move)
        IF m < 1 THEN m = 12: y = y - 1
        IF m > 12 THEN m = 1: y = y + 1
        IF y >= 1 AND y <= 9999 THEN
            IF d > gpMonthDays(y, m) THEN d = gpMonthDays(y, m)
            sel = gpDayNumber(y, m, d)
        END IF
    END IF
    gpDayParts sel, y, m, d
    first = gpDayNumber(y, m, 1): days = gpMonthDays(y, m)
    IF gpTake(13) OR gpTake(32) THEN pick = sel
    IF gpTake(27) THEN shut = -1
    IF gpgTabMove THEN shut = -1: tabbed = gpgTabMove
    IF gpgClick THEN
        IF gpInside(top + 3, x + 1, 21, 6) THEN
            k = first - (first - 1) MOD 7 + (gpgMy - top - 3) * 7 + (gpgMx - x - 1) \ 3
            IF k >= first AND k < first + days THEN pick = k
        ELSEIF gpInside(top, x, 24, 10) = 0 THEN
            shut = -1
        END IF
    END IF
    IF gpgRight THEN shut = -1
    gpgPopSel = sel
    IF pick <> 0 OR shut <> 0 THEN
        gpgPopKey = ""
    ELSE
        gpFrame top, x, 24, 10, "", gpgTitleFg, gpgTitleBg
        FOR i = 1 TO 8: gpPut top + i, x + 1, SPACE$(22), gpgTitleFg, gpgTitleBg: NEXT
        t = gpMonth$(m) + " " + gpYear$(y)
        gpPut top + 1, x + 2, CHR$(17), gpgTitleFg, gpgTitleBg
        gpPut top + 1, x + 21, CHR$(16), gpgTitleFg, gpgTitleBg
        gpPut top + 1, x + 12 - gpCells(t) \ 2, t, gpgTitleFg, gpgTitleBg
        FOR i = 1 TO 7
            IF gpgThai THEN t = stWeekdayName$(i MOD 7, -1): t = LEFT$(t, LEN(t) - 1) ELSE t = gpMenuPart$("Mo|Tu|We|Th|Fr|Sa|Su", i)
            gpPut top + 2, x + i * 3 + 1 - gpCells(t), t, gpgTitleFg, gpgTitleBg
        NEXT
        FOR d = 1 TO days
            k = (first - 1) MOD 7 + d - 1 ' its place in the weeks, from 0
            fg = gpgTitleFg: bg = gpgTitleBg
            IF first + d - 1 = sel THEN fg = gpgFocusFg: bg = gpgFocusBg
            gpPut top + 3 + k \ 7, x + 2 + (k MOD 7) * 3, RIGHT$(" " + LTRIM$(STR$(d)), 2), fg, bg
        NEXT
    END IF
    gpLayerOff
    gpNoInput
    gpgTabMove = tabbed
    gpCalendar& = pick
END FUNCTION

FUNCTION gpWithin# (v AS DOUBLE, lowest AS DOUBLE, highest AS DOUBLE)
    DIM n AS DOUBLE
    n = v
    IF n > highest THEN n = highest
    IF n < lowest THEN n = lowest
    IF gpIsFinite(n) = 0 THEN n = lowest
    gpWithin# = n
END FUNCTION

FUNCTION gpInRange% (text AS STRING, lowest AS DOUBLE, highest AS DOUBLE)
    IF gpIsNumber(text) THEN gpInRange% = (VAL(text) >= lowest AND VAL(text) <= highest)
END FUNCTION

FUNCTION gpMonthDays& (y AS LONG, m AS LONG)
    SELECT CASE m
        CASE 4, 6, 9, 11: gpMonthDays& = 30
        CASE 2: IF (y MOD 4 = 0 AND y MOD 100 <> 0) OR y MOD 400 = 0 THEN gpMonthDays& = 29 ELSE gpMonthDays& = 28
        CASE ELSE: gpMonthDays& = 31
    END SELECT
END FUNCTION

' Days from the 1st of January of the year 1, which is day 1 and a Monday.
FUNCTION gpDayNumber& (y AS LONG, m AS LONG, d AS LONG)
    DIM n AS LONG, i AS LONG
    n = (y - 1) * 365 + (y - 1) \ 4 - (y - 1) \ 100 + (y - 1) \ 400 + d
    FOR i = 1 TO m - 1: n = n + gpMonthDays(y, i): NEXT
    gpDayNumber& = n
END FUNCTION

SUB gpDayParts (day AS LONG, y AS LONG, m AS LONG, d AS LONG)
    y = INT((day - 1) / 365.2425) + 1
    IF gpDayNumber(y, 1, 1) > day THEN y = y - 1
    IF gpDayNumber(y + 1, 1, 1) <= day THEN y = y + 1
    d = day - gpDayNumber(y, 1, 1) + 1: m = 1
    DO WHILE d > gpMonthDays(y, m)
        d = d - gpMonthDays(y, m): m = m + 1
    LOOP
END SUB

' The day of "2026-12-31", or 0 when that is no date.
FUNCTION gpDayOf& (text AS STRING)
    DIM i AS LONG, y AS LONG, m AS LONG, d AS LONG
    IF LEN(text) <> 10 THEN EXIT FUNCTION
    FOR i = 1 TO 10
        IF i = 5 OR i = 8 THEN
            IF MID$(text, i, 1) <> "-" THEN EXIT FUNCTION
        ELSEIF ASC(text, i) < 48 OR ASC(text, i) > 57 THEN
            EXIT FUNCTION
        END IF
    NEXT
    y = VAL(LEFT$(text, 4)): m = VAL(MID$(text, 6, 2)): d = VAL(MID$(text, 9, 2))
    IF y < 1 OR m < 1 OR m > 12 OR d < 1 THEN EXIT FUNCTION
    IF d <= gpMonthDays(y, m) THEN gpDayOf& = gpDayNumber(y, m, d)
END FUNCTION

FUNCTION gpDayText$ (day AS LONG)
    DIM y AS LONG, m AS LONG, d AS LONG
    gpDayParts day, y, m, d
    gpDayText$ = RIGHT$("000" + LTRIM$(STR$(y)), 4) + "-" + RIGHT$("0" + LTRIM$(STR$(m)), 2) + "-" + RIGHT$("0" + LTRIM$(STR$(d)), 2)
END FUNCTION

FUNCTION gpToday&
    gpToday& = gpDayNumber(VAL(RIGHT$(DATE$, 4)), VAL(LEFT$(DATE$, 2)), VAL(MID$(DATE$, 4, 2)))
END FUNCTION

' A day as a field shows it: "31 Dec 2026".
FUNCTION gpDayName$ (day AS LONG)
    DIM y AS LONG, m AS LONG, d AS LONG, t AS STRING
    gpDayParts day, y, m, d
    IF gpgThai THEN t = stMonthName$(m, -1) ELSE t = LEFT$(gpMonth$(m), 3)
    gpDayName$ = LTRIM$(STR$(d)) + " " + t + " " + gpYear$(y)
END FUNCTION

FUNCTION gpMonth$ (m AS LONG)
    IF gpgThai THEN
        gpMonth$ = stMonthName$(m)
    ELSE
        gpMonth$ = gpMenuPart$("January|February|March|April|May|June|July|August|September|October|November|December", m)
    END IF
END FUNCTION

FUNCTION gpYear$ (y AS LONG)
    IF gpgThai THEN gpYear$ = LTRIM$(STR$(stBuddhistYear(y))) ELSE gpYear$ = LTRIM$(STR$(y))
END FUNCTION
