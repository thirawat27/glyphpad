' A setup program: choices, ticks and a progress bar that fills by itself.
'   qb run examples/setup.bas
'$IMPORT:'glyphpad'

Pad "Setup"
kind = 1: docs = -1
DO WHILE PadOpen
    SELECT CASE stage
        CASE 0
            PadHeading "What to install"
            kind = PadRadio("Everything", kind, 1)
            kind = PadRadio("Only the program", kind, 2)
            PadSkip
            docs = PadCheck("The manual", docs)
            icon = PadCheck("An icon on the desktop", icon)
            PadSkip
            folder$ = PadInput("Folder", folder$, 30)
            IF folder$ = "" AND NOT PadFocused THEN folder$ = "C:\Programs\Demo"
            PadSkip
            IF PadButton("Install") THEN stage = 1: started# = TIMER
            PadSameLine
            IF PadButton("Cancel") THEN PadClose
        CASE 1
            PadHeading "Installing"
            done! = (TIMER - started#) / 3
            PadLabel "Copying files to " + folder$
            PadProgress done!, 40
            PadSkip
            PadLabel "Please wait"
            PadProgress -1, 40
            IF done! >= 1 THEN stage = 2
        CASE 2
            PadMessage "Setup", "Everything is installed."
            PadClose
    END SELECT
    PadStatus "Esc quits"
    IF PadKey("Esc") THEN PadClose
LOOP
SYSTEM
