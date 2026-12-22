' Text in UTF-8: letters outside code page 437 in every widget, how wide they are, and
' text of code page 437 beside them.
'$IMPORT:'glyphpad'
$CONSOLE
DIM items(1 TO 3) AS STRING, cells(1 TO 2, 1 TO 2) AS STRING
items(1) = "กาแฟเย็น": items(2) = "caf" + CHR$(130): items(3) = "日本"
cells(1, 1) = "น้ำส้ม": cells(1, 2) = "45": cells(2, 1) = "caf" + CHR$(130): cells(2, 2) = "ฟรี"

Wide "": Wide "abc": Wide "กาแฟเย็น": Wide "ที่นี่": Wide "น้ำ": Wide "日本": Wide "é": Wide "e" + CHR$(204) + CHR$(129)
Wide "caf" + CHR$(130): Wide CHR$(218) + STRING$(5, 196) + CHR$(191): Wide CHR$(196) + CHR$(191): Wide CHR$(205) + CHR$(187) + " x"
Wide CHR$(224) + CHR$(184): Wide CHR$(237) + CHR$(160) + CHR$(128): Wide "๛" + CHR$(200)
_ECHO "cut [" + gpLeft$("ที่นี่", 1) + "] [" + gpLeft$("日本", 3) + "] [" + gpFit$("ที่", 3, 1) + "] [" + gpFit$("ที่นี่นั่น", 2, 1) + "]"
DIM lines(1 TO 4) AS STRING, n AS LONG
gpWrap "สวัสดี ชาวโลกทุกคน", 6, lines(), n
_ECHO "lines" + STR$(n) + " [" + lines(1) + "] [" + lines(2) + "] [" + lines(3) + "]"

Pad "ร้านกาแฟ"
name$ = "มานี"
DO WHILE PadOpen
    pick$ = PadMenu("แฟ้ม:เปิด,ออก|ดู:ทั้งหมด")
    IF pick$ <> "" THEN _ECHO "pick " + pick$
    name$ = PadInput("ชื่อ", name$, 6)
    IF PadChanged THEN _ECHO "name [" + name$ + "]"
    PadSameLine
    IF PadButton("ตกลง") THEN _ECHO "ok" + STR$(PadAsk("ลบ", "ลบไหม", "ลบ|ไม่ลบ"))
    latin$ = PadInput("Latin", latin$, 8)
    IF PadChanged THEN _ECHO "latin" + STR$(LEN(latin$)) + STR$(gpIsUtf8(latin$))
    PadSameLine: ok = PadCheck("ยอมรับ", ok)
    x = PadList(items(), 3, 2, 3, 12)
    x = PadTable("ชื่อ:8|Price:6>", cells(), 2, 1, 2, 18)
    PadHeading "หัวข้อ"
    PadLabel "ท้าย": PadSameLine: PadLabel "end"
    PadStatus "F1 ช่วย|" + CHR$(130) + "|Esc"
    IF PadKey("ฟ") THEN _ECHO "key"
    IF PadKey("Esc") THEN PadClose
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_thai.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
' (? is a letter outside code page 437, and a letter that is no line of a box)
FOR row = 1 TO 25
    IF PadScreenText(row, -1) <> "" THEN _ECHO LTRIM$(STR$(row)) + ": " + PadScreenText(row, -1)
NEXT
KILL "glyphpad_thai.ready"
SYSTEM

' The width that glyphpad counts, and where the text screen is after the text.
SUB Wide (s$)
    LOCATE 1, 1: PRINT s$;
    _ECHO "wide" + STR$(gpCells(s$)) + STR$(POS(0) - 1)
END SUB
