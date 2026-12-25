' What a widget must have, the steps of a task, the first widget of a page, pasting into
' a field, and numbers with digits after the point.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_inputs'
'$IMPORT:'glyphpad_data'
'$IMPORT:'glyphpad_forms'
$CONSOLE
Pad "forms"
stepNow = 1
gpgOwnClip = -1: gpgClipText = "a@b" + CHR$(9) + CHR$(1) + CHR$(10) + "second"
' the message comes when the field is left; Next stays; it is put right by pasting
Press 9: Press 15104: Press 9: Press 13: Press 15104: Held 118, 0, -1: Press 15104: Press 9: Press 9: Press 13
' the second page: the first widget has the keyboard; 2.5 pasted; Back; Next twice; end
Press 8: Press 8: Press 8: Press 8: Keys "12.345": Press 18432: Press 9: Press 13: Press 9: Press 9: Press 13: Press 9: Press 9: Press 13
DO WHILE PadOpen
    was = stepNow
    PadSteps "Mail|Amount", stepNow
    IF stepNow = 1 THEN
        mail$ = PadInput("Mail", mail$, 10): PadNeed INSTR(mail$, "@") > 0, "No address"
        IF PadChanged THEN _ECHO "mail [" + mail$ + "]"
        note$ = PadInput("Note", note$, 60): PadNeed LEN(note$) = 0, "never seen"
    ELSE
        sum# = PadNumber("Sum", sum#, -5, 99.5, .25, 8, 2): IF PadChanged THEN _ECHO "sum" + STR$(sum#)
    END IF
    stepNow = PadWizard("Mail|Amount", stepNow)
    IF PadChanged THEN _ECHO "step" + STR$(stepNow)
    IF PadKey("F1") THEN _ECHO "frame" + STR$(PadFrame) + " valid" + STR$(PadValid): Screens 3, 7
    IF stepNow = 3 OR gpgQN = 0 THEN PadClose
LOOP
_ECHO "numbers " + gpNumber$(1.005, 2) + " " + gpNumber$(-.004, 2) + " " + gpNumber$(-.5, 0) + " " + gpNumber$(1D+300, 0) + " " + gpNumber$(.999, 2) + " " + gpShort$(-3) + " " + gpShort$(.1 + .2) + " " + gpShort$(1D+20)
_ECHO "is number" + STR$(gpIsNumber("-1.5")) + STR$(gpIsNumber("1.")) + STR$(gpIsNumber("1-")) + STR$(gpIsNumber("1.2.3")) + STR$(gpIsNumber("")) + STR$(gpIsNumber("1e5"))
SYSTEM

' Puts keys and clicks in the queue of the module: it hands out one for each frame.
SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
SUB Keys (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s): gpPush 1, ASC(s, i), 0, 0: NEXT
END SUB
SUB Held (k AS LONG, shift AS LONG, ctrl AS LONG)
    gpgShiftNow = shift: gpgCtrlNow = ctrl
    gpPush 1, k, 0, 0
    gpgShiftNow = 0: gpgCtrlNow = 0
END SUB
' The last whole frame, with what is open over the widgets.
SUB Screens (first AS LONG, last AS LONG)
    DIM r AS LONG
    PCOPY 0, 50: PCOPY 101, 0
    FOR r = first TO last
        IF PadScreenText(r, -1) <> "" THEN _ECHO LTRIM$(STR$(r)) + ": " + PadScreenText(r, -1)
    NEXT
    PCOPY 50, 0
END SUB
