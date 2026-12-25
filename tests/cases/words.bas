' Long Thai text is cut between its words with PadThai of glyphpad_thai, and between
' letters without it. The words are those of siamtext_words.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_thai'
'$IMPORT:'siamtext_words'
'$IMPORT:'qbtest'
$CONSOLE
DIM lines(1 TO 20) AS STRING, n AS LONG
Pad "words"
_DEST _CONSOLE ' qbtest prints with PRINT
TestTiming 0
t$ = "ฉันรักภาษาไทยและภาษาอังกฤษ"

Test "lines end where words end"
gpWrap PadThai(t$), 12, lines(), n
all$ = "": FOR i = 1 TO n
    all$ = all$ + lines(i): PRINT "        [" + lines(i) + "]"
    ExpectBetween gpCells(lines(i)), 1, 12
NEXT
ExpectText all$, t$, "nothing is lost, and the marks are gone"

Test "the lines are those of ThaiWrap"
w$ = "": FOR i = 1 TO n: w$ = w$ + lines(i): IF i < n THEN w$ = w$ + CHR$(10)
NEXT
ExpectText w$, ThaiWrap$(t$, 12)

Test "without it a line is full"
gpWrap t$, 12, lines(), n: ExpectEqual gpCells(lines(1)), 12

Test "spaces, line ends and other text stay"
ExpectText PadThai("plain text"), "plain text"
ExpectText PadThai(""), ""
gpWrap PadThai("กา one" + CHR$(10) + "กา"), 40, lines(), n
ExpectEqual n, 2: ExpectText lines(1), "กา one": ExpectText lines(2), "กา"
gpWrap PadThai(t$), 1, lines(), n: ExpectText lines(1), "ฉั"

Test "in a widget"
_DEST 0: x = PadOpen: PadParagraph PadThai(t$), 12: PadLabel "below"
shown$ = PadScreenText(3, -1): _DEST _CONSOLE
ExpectText shown$, "  " + STRING$(gpCells(LEFT$(ThaiWrap$(t$, 12), INSTR(ThaiWrap$(t$, 12), CHR$(10)) - 1)), "?")
TestDone
