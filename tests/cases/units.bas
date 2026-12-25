' The parts under the widgets, checked with qbtest, in a program that uses glyphpad,
' siamtext and qbtest together.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_data'
'$IMPORT:'siamtext'
'$IMPORT:'qbtest'
$CONSOLE
DIM cells(1 TO 4, 1 TO 1) AS STRING, words(1 TO 4) AS STRING, lines(1 TO 3) AS STRING, n AS LONG
Pad "units"
_DEST _CONSOLE ' qbtest prints with PRINT
TestTiming 0

Test "dates in Thai are those of siamtext"
PadLanguage "th"
FOR m = 1 TO 12
    d$ = "2026-" + RIGHT$("0" + LTRIM$(STR$(m)), 2) + "-05"
    ExpectText gpMonth$(m), ThaiMonthName$(m)
    ExpectText gpMonth$(m) + " " + gpYear$(2026), MID$(ThaiDate$(d$), 3)
NEXT
PadLanguage "en"
ExpectText gpDayName$(gpDayOf("2026-01-05")), "5 Jan 2026"

Test "the weeks agree with siamtext"
FOR k& = gpDayOf("2000-02-25") TO gpDayOf("2000-03-05")
    ExpectEqual k& MOD 7, WeekdayOf(gpDayText$(k&)), gpDayText$(k&)
NEXT

Test "a column sorts as ThaiSort does"
words(1) = "ไข่": words(2) = "กล้วย": words(3) = "เกลือ": words(4) = "ข้าว"
FOR i = 1 TO 4: cells(i, 1) = words(i): NEXT
PadSort cells(), 4, 1: ThaiSort words()
FOR i = 1 TO 4: ExpectText cells(i, 1), words(i): NEXT

Test "widths are those of siamtext"
ExpectEqual gpCells("ที่นี่ กำลังดี"), ThaiWidth("ที่นี่ กำลังดี")

Test "text for other packages is UTF-8"
ExpectText PadUtf8("caf" + CHR$(130)), "café"
ExpectText PadUtf8("กา"), "กา"
ExpectText PadUtf8(""), ""

Test "long text in lines"
gpWrap "one two three", 7, lines(), n: ExpectEqual n, 2: ExpectText lines(1), "one two": ExpectText lines(2), "three"
gpWrap "ที่นี่นี่", 2, lines(), n: ExpectEqual n, 2: ExpectText lines(1), "ที่นี่"
gpWrap "a" + CHR$(13) + CHR$(10) + CHR$(10) + "b", 5, lines(), n: ExpectEqual n, 3: ExpectText lines(2), ""
gpWrap "a b c d", 1, lines(), n: ExpectEqual n, 3: ExpectText lines(3), "..."
gpWrap "", 5, lines(), n: ExpectEqual n, 1
TestDone
