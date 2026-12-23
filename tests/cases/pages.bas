' The keyboard stays where it is when widgets come and go, captions change, or a page
' without a menu follows one with the menu open; Ctrl and a letter with the Thai keyboard.
'$IMPORT:'glyphpad'
$CONSOLE
DIM items(1 TO 40) AS STRING
FOR i = 1 TO 40: items(i) = "item" + STR$(i): NEXT
Pad "pages"
DO WHILE PadOpen
    IF page = 0 THEN
        ' a box comes above the one that is typed in, with its first letter
        IF second$ <> "" THEN new$ = PadInput("New", new$, 20)
        first$ = PadInput("First", first$, 20)
        second$ = PadInput("Second", second$, 20)
        IF second$ = "abcd" THEN Say "new [" + new$ + "] first [" + first$ + "] second [" + second$ + "]": page = 1
    ELSEIF page = 1 THEN
        ' a caption that counts, then one that is another in every frame
        IF PadButton("Pressed" + STR$(times)) THEN times = times + 1: Say "pressed" + STR$(times)
        IF times = 2 THEN page = 2
    ELSEIF page = 2 THEN
        IF PadButton("Frame" + STR$(PadFrame)) THEN Say "frame button": page = 3
    ELSEIF page = 3 THEN
        ' the wheel is not for a list under an open menu; the program leaves the page
        pick$ = PadMenu("File:New,Quit")
        PadAt 4, 3
        chosen = PadList(items(), 40, chosen, 5, 20)
        IF gpgMenuOpen <> 0 AND opened = 0 THEN opened = -1: Say "menu open"
        IF PadKey("F2") THEN Say "never"
        IF opened THEN waited = waited + 1
        IF waited = 60 THEN Say PadScreenText(8, -1): page = 4
    ELSEIF page = 4 THEN
        text$ = PadInput("Text", text$, 20)
        IF text$ = "abc" THEN
            Say "typed " + text$
            page = 5: opened = 0
        END IF
    ELSEIF page = 5 THEN
        pick$ = PadMenu("File:New,Quit")
        IF gpgMenuOpen <> 0 THEN Say "menu open": page = 6: Pad "again"
    ELSE
        IF PadKey("Ctrl+S") THEN Say "ctrl s"
        IF PadKey("é") THEN Say "e acute"
        text$ = PadInput("Text", text$, 20)
        IF PadChanged THEN Say "typed " + text$
    END IF
    IF PadFrame = 3 AND said = 0 THEN Say "ready"
LOOP
FOR i = 1 TO said: KILL "glyphpad_pages_" + _TOSTR$(i): NEXT
SYSTEM

' The script waits for the file of every line that is printed.
SUB Say (s AS STRING)
    SHARED said
    _ECHO s
    said = said + 1
    OPEN "glyphpad_pages_" + _TOSTR$(said) FOR OUTPUT AS #1: CLOSE #1
END SUB
