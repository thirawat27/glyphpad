' Messages and questions: keys, first letters and the mouse.
'$IMPORT:'glyphpad'
$CONSOLE
Pad "dialogs"
DO WHILE PadOpen
    PadLabel "behind the dialog"
    IF PadButton("Ask") THEN
        a = PadAsk("Save", "Save the changes to the file before closing?", "Yes|No|Cancel")
        _ECHO "ask" + STR$(a)
        n = n + 1
        IF n = 4 THEN
            OPEN "glyphpad_dialogs.ask" FOR OUTPUT AS #1: CLOSE #1
            a = PadAsk("Long", "A long text that goes on and on so that it must be cut into lines that fit the box." + CHR$(10) + "A new line.", "OK")
            _ECHO "long" + STR$(a)
        END IF
    END IF
    IF PadButton("Message") THEN
        PadMessage "Done", "The file is saved."
        _ECHO "message closed"
        FOR row = 1 TO 25
            IF PadScreenText(row, -1) <> "" THEN _ECHO LTRIM$(STR$(row)) + ": " + PadScreenText(row, -1)
        NEXT
        PadClose
    END IF
    frames = frames + 1
    IF frames = 3 THEN OPEN "glyphpad_dialogs.ready" FOR OUTPUT AS #1: CLOSE #1
LOOP
KILL "glyphpad_dialogs.ready": KILL "glyphpad_dialogs.ask"
SYSTEM
