'===============================================================================
' glyphpad_thai ('$IMPORT:'glyphpad_thai')
'===============================================================================
' Thai is written without spaces between its words. PadParagraph, PadMessage and PadAsk
' break a long Thai text between any two letters; PadThai tells them where the words end:
'
'   '$IMPORT:'glyphpad'
'   '$IMPORT:'glyphpad_thai'
'   PadParagraph PadThai("ข้อความภาษาไทยที่ยาวกว่าหนึ่งบรรทัด"), 20
'
' The words are found by siamtext_words, and ThaiAddWord of it teaches a name. This is a
' module of its own because of the word list: only programs that use it carry it.
'===============================================================================

'$IMPORT:'siamtext_words'

' the last texts and what came out, so that a text is not looked at in every frame
DIM SHARED gptText(1 TO 16) AS STRING, gptMade(1 TO 16) AS STRING, gptNext AS LONG

' text with the character U+200B, which is not shown, at every place between Thai words
' where a line may end: for PadParagraph, PadMessage, PadAsk and PadAskText.
FUNCTION PadThai$ (text AS STRING)
    DIM i AS LONG, n AS LONG, p AS LONG, r AS STRING
    IF INSTR(text, CHR$(224)) = 0 THEN PadThai$ = text: EXIT FUNCTION
    FOR i = 1 TO 16
        IF gptText(i) = text THEN PadThai$ = gptMade(i): EXIT FUNCTION
    NEXT
    REDIM places(1 TO 1) AS LONG
    n = ThaiBreaks(text, places())
    FOR i = 1 TO n
        r = r + MID$(text, p + 1, places(i) - p): p = places(i)
        IF p < LEN(text) AND ASC(text, p) > 32 THEN r = r + CHR$(226) + CHR$(128) + CHR$(139)
    NEXT
    gptNext = gptNext MOD 16 + 1
    gptText(gptNext) = text: gptMade(gptNext) = r
    PadThai$ = r
END FUNCTION
