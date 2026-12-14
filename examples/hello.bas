' The smallest glyphpad program: a text box, a button and a message.
'   qb run examples/hello.bas
'$IMPORT:'glyphpad'

Pad "Hello"
DO WHILE PadOpen
    PadLabel "Who are you?"
    who$ = PadInput("Name", who$, 24)
    IF PadButton("Greet") OR PadEntered THEN PadMessage "Hello", "Hello, " + who$ + "!"
    PadSameLine
    IF PadButton("Quit") THEN PadClose
    PadStatus "Tab moves|Enter presses|Esc quits"
    IF PadKey("Esc") THEN PadClose
LOOP
SYSTEM
