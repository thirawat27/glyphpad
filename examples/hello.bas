' The smallest glyphpad program: a text box, a button and a message.
'   qb run examples/hello.bas
'$IMPORT:'glyphpad'

Pad "Hello"
DO WHILE PadOpen
    PadLabel "Who are you?"
    who$ = PadInput("Name", who$, 24)
    entered = PadEntered ' Enter in the box greets too
    IF PadButton("Greet") OR entered THEN PadMessage "Hello", "Hello, " + who$ + "!"
    PadSameLine
    IF PadButton("Quit") THEN PadClose
    PadStatus "Tab moves|Enter presses|Esc quits"
    IF PadKey("Esc") THEN PadClose
LOOP
SYSTEM
