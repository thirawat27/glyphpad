'===============================================================================
' glyphpad_forms ('$IMPORT:'glyphpad_forms')
'===============================================================================
' Dialogs with widgets of your own, forms that are checked, forms in steps, and the
' list of all commands:
'
'   '$IMPORT:'glyphpad_forms'
'   mail$ = PadInput("Mail", mail$): PadNeed INSTR(mail$, "@") > 0, "This is no address"
'   IF PadButton("Send") THEN IF PadValid THEN PadClose ELSE PadShowErrors
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad'

CONST gpgMaxDeep = 4 ' dialogs over each other
DIM SHARED gpgCancelled AS LONG ' the last one was left with Esc

' A box with the keys of every PadShortcut and what they do.
SUB PadKeyHelp
    DIM i AS LONG, t AS STRING, w AS LONG
    FOR i = 1 TO gpgWasShortN
        IF LEN(gpgwKey(i)) > w THEN w = LEN(gpgwKey(i))
    NEXT
    FOR i = 1 TO gpgWasShortN
        IF gpgwKey(i) <> "" THEN
            IF t <> "" THEN t = t + CHR$(10)
            t = t + gpFit$(gpgwKey(i), w, 0) + "  " + gpgwText(i)
        END IF
    NEXT
    PadMessage gpWord$("Keys"), t
END SUB

' A box to find a command in by typing a part of it: commands$ is "Open|Save|Print".
' Gives the chosen one, or "" for Esc. Without commands$ it has those of every
' PadShortcut, and the chosen one is pressed: its PadShortcut is -1 in the next frame.
FUNCTION PadPalette$ (OPTIONAL commands AS STRING = "", OPTIONAL title AS STRING = "")
    DIM n AS LONG, i AS LONG, all AS STRING, some AS STRING, typed AS STRING, index AS LONG, w AS LONG, h AS LONG, picked AS STRING, own AS LONG, t AS STRING, k AS LONG
    all = commands: own = (commands = "")
    IF own THEN
        FOR i = 1 TO gpgWasShortN
            IF i > 1 THEN all = all + "|"
            all = all + gpgwText(i)
        NEXT
    END IF
    IF all = "" THEN EXIT FUNCTION
    t = title: IF t = "" THEN t = gpWord$("Commands")
    w = 50: IF w > gpgCols - 4 THEN w = gpgCols - 4
    h = 16: IF h > gpgRows - 4 THEN h = gpgRows - 4
    REDIM found(1 TO 1) AS STRING
    index = 1
    PadDialog t, w, h
    DO WHILE PadDialogOpen
        ' the arrows choose in the list while the text is typed
        IF gpTake(18432) THEN index = index - 1
        IF gpTake(20480) THEN index = index + 1
        typed = PadInput("", typed, w - 6)
        IF PadChanged THEN index = 1
        IF PadEntered THEN k = -1
        some = gpFilter$(all, typed)
        n = 0: IF some <> "" THEN gpSplit some, n
        IF index > n THEN index = n
        IF index < 1 THEN index = 1
        REDIM found(1 TO n + 1) AS STRING
        FOR i = 1 TO n
            found(i) = gpgPart(i)
        NEXT
        picked = found(index)
        IF own THEN
            FOR i = 1 TO n: found(i) = found(i) + gpKeyOf$(found(i), w - 7): NEXT
        END IF
        i = PadList(found(), n, index, h - 4, w - 4)
        IF PadEntered THEN k = -1
        IF PadChanged THEN index = i: picked = gpMenuPart$(some, index)
        IF k THEN
            k = 0
            IF n > 0 THEN PadPalette$ = picked: PadDialogClose: IF own THEN gpgFire = picked
        END IF
    LOOP
END FUNCTION

' A box of your own, wide x height, over the screen until it is closed:
'   PadDialog "Name", 40, 9
'   DO WHILE PadDialogOpen
'       who$ = PadInput("Name", who$, 20)
'       IF PadButton("OK") THEN PadDialogClose
'   LOOP
' All widgets go in it. The program waits in this loop, and then goes on with the frame
' it was in. Up to 4 may be over each other.
SUB PadDialog (title AS STRING, wide AS LONG, height AS LONG)
    DIM k AS LONG, i AS LONG, page AS LONG
    IF gpgDeep = gpgMaxDeep THEN gpgDeepLost = gpgDeepLost + 1: EXIT SUB
    k = gpgDeep + 1
    gpKeepTurn k
    ' page 101 is the last whole frame, 100 + 2k this one so far, 101 + 2k the back
    page = 100 + 2 * k
    PCOPY 0, page
    IF gpgShown THEN PCOPY 101, page + 1 ELSE PCOPY 0, page + 1
    gpgKeyBase = gpgKeyBase + gpgN
    gpgDeep = k
    gpgTurn(k).title = title: gpgTurn(k).turn = 0: gpgTurn(k).done = 0
    gpgTurn(k).w = wide: IF wide > gpgCols THEN gpgTurn(k).w = gpgCols
    gpgTurn(k).h = height: IF height > gpgRows THEN gpgTurn(k).h = gpgRows
    IF gpgTurn(k).w < 6 THEN gpgTurn(k).w = 6
    IF gpgTurn(k).h < 3 THEN gpgTurn(k).h = 3
    gpgCancelled = 0: gpgFocusKey = "": gpgFocusWas = 1: gpgFocusGone = 0: gpgMenuOpen = 0: gpgN = 0: gpgLastN = 0
    gpgPopKey = "": gpgFirst = 0: gpgErrAsk = 0: gpgPaste = "": gpgDrag = "": gpgNextId = ""
    ' carets and scrolls of a dialog that was here before are forgotten
    FOR i = 1 TO gpgSlotN
        IF RIGHT$(gpgsKey(i), 2) = CHR$(2) + CHR$(k) THEN gpgsKey(i) = "": gpgsUsed(i) = 0
    NEXT
END SUB

' One turn for every frame of the last PadDialog, until PadDialogClose, Esc that no
' widget used, or the window is closed.
FUNCTION PadDialogOpen%
    DIM k AS LONG, r AS LONG, c AS LONG
    PadDialogOpen% = 0
    IF gpgDeepLost > 0 THEN gpgDeepLost = gpgDeepLost - 1: gpgCancelled = -1: EXIT FUNCTION
    k = gpgDeep: IF k = 0 THEN EXIT FUNCTION
    IF gpgTurn(k).turn > 0 AND gpgTurn(k).done = 0 THEN
        gpFinish
        IF gpTake(27) THEN gpgTurn(k).done = -1: gpgCancelled = -1
        _LIMIT 60
    END IF
    IF _EXIT THEN gpgQuit = -1
    IF gpgQuit THEN gpgCancelled = -1
    IF gpgQuit <> 0 OR gpgTurn(k).done <> 0 THEN gpDialogEnd: EXIT FUNCTION
    gpgTurn(k).turn = gpgTurn(k).turn + 1
    gpRead
    gpStash
    ' the start of its frame: the screen behind it, and where widgets go
    PCOPY 101 + 2 * k, 0
    gpNoStyle
    gpClipAll
    r = (gpgRows - gpgTurn(k).h) \ 2 + 1: c = (gpgCols - gpgTurn(k).w) \ 2 + 1
    gpFrame r, c, gpgTurn(k).w, gpgTurn(k).h, gpgTurn(k).title, gpgLine, gpgBg
    gpClearBox r + 1, c + 1, gpgTurn(k).w - 2, gpgTurn(k).h - 2
    gpgRow = r + 1: gpgLeft = c + 2: gpgCol = gpgLeft: gpgWidth = gpgTurn(k).w - 4: gpgSame = 0: gpgEdge = c + gpgTurn(k).w - 3
    gpgLastRow = gpgRow: gpgLastEnd = gpgLeft
    gpgBoxN = gpgTurn(k).boxN: gpgColN = gpgTurn(k).colN: gpgAreaN = gpgTurn(k).areaN
    gpgN = 0: gpgLastN = 0: gpgStatus = "": gpgLists = 0: gpgMenuSeen = 0
    gpFresh
    PadDialogOpen% = -1
END FUNCTION

' Ends the loop of the last PadDialog after this frame.
SUB PadDialogClose
    IF gpgDeep > 0 THEN gpgTurn(gpgDeep).done = -1
END SUB

' -1 when the last dialog was left with Esc, Cancel or the button of the window.
FUNCTION PadCancelled%
    PadCancelled% = gpgCancelled
END FUNCTION

' Asks for a line of text: gives it back, or value when it is left with Esc or Cancel
' (PadCancelled is -1 then). secret -1 shows stars.
FUNCTION PadAskText$ (title AS STRING, text AS STRING, OPTIONAL value AS STRING = "", OPTIONAL secret AS LONG = 0)
    DIM s AS STRING, w AS LONG, n AS LONG, ok AS LONG
    REDIM lines(1 TO gpgRows - 8) AS STRING
    w = 56: IF w > gpgCols - 4 THEN w = gpgCols - 4
    gpWrap text, w - 4, lines(), n
    s = value
    PadDialog title, w, n + 7
    DO WHILE PadDialogOpen
        PadParagraph text
        PadSkip
        IF secret THEN s = PadPassword("", s, w - 6) ELSE s = PadInput("", s, w - 6)
        IF PadEntered THEN ok = -1
        PadSkip
        IF PadButton(gpWord$("OK")) THEN ok = -1
        PadSameLine
        IF PadButton(gpWord$("Cancel")) THEN PadDialogClose: gpgCancelled = -1
        IF ok THEN PadDialogClose
    LOOP
    IF gpgCancelled THEN PadAskText$ = value ELSE PadAskText$ = s
END FUNCTION

' What the widget just drawn must have: when ok is 0, message is shown beside it (or
' below it, when there is no room) once the user has left it or after PadShowErrors,
' and PadValid is 0.
'   mail$ = PadInput("Mail", mail$): PadNeed INSTR(mail$, "@") > 0, "This is no address"
SUB PadNeed (ok AS LONG, message AS STRING)
    DIM slot AS LONG, r AS LONG, c AS LONG, w AS LONG, hue AS LONG
    IF gpgOff THEN EXIT SUB
    IF gpgLastN > 0 THEN
        slot = gpSlot("need" + CHR$(0) + gpgnKey(gpgKeyBase + gpgLastN))
        ' gpgsA: it is shown, gpgsB: it had the keyboard
        IF PadFocused THEN gpgsB(slot) = -1 ELSE IF gpgsB(slot) THEN gpgsA(slot) = -1
        IF gpgErrNow THEN gpgsA(slot) = -1
    END IF
    IF ok THEN EXIT SUB
    IF gpgBad = 0 AND gpgErrNow <> 0 THEN PadFocus ' the first one that is wrong
    gpgBad = -1
    IF slot > 0 THEN IF gpgsA(slot) = 0 THEN EXIT SUB
    hue = gpAlarm(gpgBg): w = gpCells(message)
    IF gpgLastEnd + w <= gpgEdge THEN
        gpPut gpgLastRow, gpgLastEnd + 1, message, hue, gpgBg
    ELSE
        c = gpgLastCol: r = gpgRow: gpgRow = gpgRow + 1
        gpPut r, c, gpLeft$(message, gpgEdge - c + 1), hue, gpgBg
    END IF
END SUB

' -1 when every PadNeed of this frame so far was ok: ask it after them.
FUNCTION PadValid%
    PadValid% = (gpgBad = 0)
END FUNCTION

' Shows the messages of all PadNeed that are not ok from the next frame on, and gives the
' keyboard to the first widget that is wrong: for a Save button.
SUB PadShowErrors
    gpgErrAsk = -1
END SUB

' Gives the keyboard to the first widget of the next frame: for a new page.
SUB PadFocusFirst
    gpgFirst = -1
END SUB

' The steps of a task in a line, "Folder|Options|Ready", with the one it is at.
SUB PadSteps (names AS STRING, stepNow AS LONG)
    DIM r AS LONG, c AS LONG, i AS LONG, n AS LONG, x AS LONG, t AS STRING, w AS LONG
    n = gpMenuCount(names)
    FOR i = 1 TO n: w = w + gpCells(gpMenuPart$(names, i)) + LEN(STR$(i)) + 4: NEXT
    gpPlace w - 3, 1, r, c
    x = c
    FOR i = 1 TO n
        t = LTRIM$(STR$(i)) + " " + gpMenuPart$(names, i)
        IF i = stepNow THEN
            gpPut r, x, t, gpgAccent, gpgBg
        ELSEIF i < stepNow THEN
            gpPut r, x, t, gpgFg, gpgBg
        ELSE
            gpPut r, x, t, gpgDim, gpgBg
        END IF
        x = x + gpCells(t)
        IF i < n THEN gpPut r, x + 1, CHR$(196) + CHR$(16), gpgLine, gpgBg
        x = x + 4
    NEXT
END SUB

' The buttons at the foot of a step: Back, Next (Finish on the last one) and Cancel.
' Gives back the step to show: from 1, one more than there are when it is finished, 0
' when it is cancelled. Next goes on only when every PadNeed above it is ok.
FUNCTION PadWizard% (names AS STRING, stepNow AS LONG)
    DIM n AS LONG, v AS LONG, t AS STRING, go AS LONG
    n = gpMenuCount(names): v = stepNow
    IF v > 1 THEN
        IF PadButton(gpWord$("Back")) THEN v = v - 1
        PadSameLine
    END IF
    IF stepNow < n THEN t = gpWord$("Next") ELSE t = gpWord$("Finish")
    go = PadButton(t)
    IF go THEN IF PadValid THEN v = stepNow + 1 ELSE PadShowErrors
    PadSameLine
    IF PadButton(gpWord$("Cancel")) THEN v = 0
    gpgChanged = (v <> stepNow)
    IF gpgChanged THEN PadFocusFirst
    PadWizard% = v
END FUNCTION

SUB gpClearBox (r AS LONG, c AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG
    FOR i = 0 TO h - 1: gpPut r + i, c, SPACE$(w), gpgFg, gpgBg: NEXT
END SUB

' Keeps where the frame is while dialog k is over it.
SUB gpKeepTurn (k AS LONG)
    gpgTurn(k).row = gpgRow: gpgTurn(k).col = gpgCol: gpgTurn(k).leftCol = gpgLeft: gpgTurn(k).wide = gpgWidth: gpgTurn(k).edge = gpgEdge
    gpgTurn(k).lastRow = gpgLastRow: gpgTurn(k).lastEnd = gpgLastEnd: gpgTurn(k).lastCol = gpgLastCol: gpgTurn(k).lastW = gpgLastW: gpgTurn(k).lastH = gpgLastH
    gpgTurn(k).same = gpgSame: gpgTurn(k).atRow = gpgAtRow: gpgTurn(k).atCol = gpgAtCol
    gpgTurn(k).boxN = gpgBoxN: gpgTurn(k).colN = gpgColN: gpgTurn(k).areaN = gpgAreaN
    gpgTurn(k).clipTop = gpgClipTop: gpgTurn(k).clipBottom = gpgClipBottom: gpgTurn(k).clipLeft = gpgClipLeft: gpgTurn(k).clipRight = gpgClipRight
    gpgTurn(k).focus = gpgFocus: gpgTurn(k).focusWas = gpgFocusWas: gpgTurn(k).n = gpgN: gpgTurn(k).lastN = gpgLastN
    gpgTurn(k).focusKey = gpgFocusKey: gpgTurn(k).focusNth = gpgFocusNth: gpgTurn(k).focusSeen = gpgFocusSeen: gpgTurn(k).focusGone = gpgFocusGone
    gpgTurn(k).lists = gpgLists: gpgTurn(k).menuOpen = gpgMenuOpen: gpgTurn(k).menuLine = gpgMenuLine: gpgTurn(k).menuSeen = gpgMenuSeen
    gpgTurn(k).style = gpgStyle: gpgTurn(k).isOff = gpgOff: gpgTurn(k).bad = gpgBad: gpgTurn(k).status = gpgStatus: gpgTurn(k).hint = gpgHint
END SUB

' The key of command text, for the right side of a line w characters wide.
FUNCTION gpKeyOf$ (text AS STRING, w AS LONG)
    DIM i AS LONG, room AS LONG
    FOR i = 1 TO gpgWasShortN
        IF gpgwText(i) = text AND gpgwKey(i) <> "" THEN
            room = w - gpCells(text) - gpCells(gpgwKey(i))
            IF room > 0 THEN gpKeyOf$ = SPACE$(room) + gpgwKey(i)
            EXIT FUNCTION
        END IF
    NEXT
END FUNCTION
