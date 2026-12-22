' Tab in questions and for PadKey, first letters, long messages, menus of lines that
' cannot be chosen and a menu at the edge of the screen.
'$IMPORT:'glyphpad'
$CONSOLE
DIM lines(1 TO 5) AS STRING, n AS LONG
Pad "answers", 40, 25
menu$ = "File:Open,-|Tools:-|Edit:-,Copy|View:All|Help:Contents and index,About"
DO WHILE PadOpen
    pick$ = PadMenu(menu$)
    IF pick$ <> "" THEN _ECHO "pick " + pick$
    IF gpgMenuOpen <> was THEN
        was = gpgMenuOpen: _ECHO "menu" + STR$(was) + " line" + STR$(gpgMenuLine)
        IF was = 5 THEN gpDrawMenu: FOR r = 3 TO 6: _ECHO PadScreenText(r, -1) + "|": NEXT
    END IF
    IF PadButton("One") THEN _ECHO "one"
    IF PadButton("Two") THEN _ECHO "two"
    IF taken THEN IF PadKey("Tab") THEN _ECHO "tab for the program": taken = 0
    frames = frames + 1
    IF frames = 3 THEN
        Ready
        _ECHO "tab" + STR$(PadAsk("Q", "text", "Yes|No|Cancel"))
        _ECHO "shift tab" + STR$(PadAsk("Q", "text", "Yes|No|Cancel"))
        _ECHO "one with s" + STR$(PadAsk("Q", "text", "Yes|Save|No"))
        _ECHO "next with s" + STR$(PadAsk("Q", "text", "Save|Skip|No"))
        _ECHO "around" + STR$(PadAsk("Q", "text", "Save|Skip|No"))
        _ECHO "no such letter" + STR$(PadAsk("Q", "text", "Save|Skip|No"))
        taken = -1
    END IF
    IF PadKey("Esc") THEN PadClose
LOOP
KILL "glyphpad_answers.ready"

' lines of a message: Windows line ends, words that are too long, and too many lines
gpWrap "one" + CHR$(13) + CHR$(10) + "two words here" + CHR$(13) + CHR$(10) + "abcdefghijklmnop", 10, lines(), n: Show
gpWrap "1" + CHR$(10) + "2" + CHR$(10) + "3" + CHR$(10) + "4" + CHR$(10) + "5" + CHR$(10), 10, lines(), n: Show
gpWrap "1" + CHR$(10) + "2" + CHR$(10) + "3" + CHR$(10) + "4" + CHR$(10) + "5" + CHR$(10) + "6", 10, lines(), n: Show
SYSTEM

SUB Ready
    OPEN "glyphpad_answers.ready" FOR OUTPUT AS #1: CLOSE #1
END SUB

SUB Show
    SHARED lines() AS STRING, n AS LONG
    DIM i AS LONG, s AS STRING
    FOR i = 1 TO n: s = s + " [" + lines(i) + "]": NEXT
    _ECHO "lines" + STR$(n) + s
END SUB
