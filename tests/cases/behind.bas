' What is behind a question is the whole screen, also the widgets that come after the
' one that asks. The pictures are in behind.fb.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_forms'
$CONSOLE
Pad "behind"
gpPush 1, 15104, 0, 0: gpPush 1, 15104, 0, 0: gpPush 1, 15104, 0, 0: gpPush 1, 13, 0, 0: gpPush 1, 15104, 0, 0: gpPush 1, 15104, 0, 0: gpPush 1, 13, 0, 0
DO WHILE PadOpen
    PadLabel "first"
    IF PadFrame = 2 THEN _ECHO "answer" + STR$(PadAsk("Q", "Sure?", "Yes|No"))
    IF PadFrame = 3 THEN
        ' a question after a box of the program: the box is not behind it
        PadDialog "Box", 30, 5
        DO WHILE PadDialogOpen: PadLabel "inside": PadDialogClose: LOOP
        PadMessage "M", "Sure!"
    END IF
    PadLabel "last"
    IF PadFrame = 4 THEN PadClose
LOOP
SYSTEM
