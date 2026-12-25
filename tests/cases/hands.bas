' The new widgets with the keyboard and the mouse of the window, from hands.input.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_edit'
$CONSOLE
Pad "hands"
gpgOwnClip = -1 ' the clipboard of the test itself
v# = 5: text$ = "one two": size = 1
DO WHILE PadOpen
    ' slider: columns 9 to 19 of row 3
    v# = PadSlider("Size", v#, 0, 10, 1, 11): IF PadChanged AND v# <> last# THEN last# = v#: IF v# = 10 OR v# = 0 THEN _ECHO "size" + STR$(v#)
    size = PadSelect("Cup", "Small|Large|Huge", size): IF PadChanged THEN _ECHO "cup" + STR$(size)
    text$ = PadEdit("Text", text$, 3, 20): IF PadChanged THEN edited$ = text$
    IF PadShortcut("Ctrl+S", "Save") THEN _ECHO "saved [" + edited$ + "] [" + gpgClipText + "]"
    pick$ = PadContext("Copy|Delete"): IF pick$ <> "" THEN _ECHO "pick " + pick$
    IF PadShortcut("Ctrl+Q", "Quit") THEN PadClose
    PadHelpLine
    IF PadFrame = 3 THEN OPEN "glyphpad_hands.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
SYSTEM
