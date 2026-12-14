' A contact book: a menu bar, a list, text boxes, a table and questions.
'   qb run examples/contacts.bas
'$IMPORT:'glyphpad'
DIM SHARED names(1 TO 100) AS STRING, phones(1 TO 100) AS STRING, count AS LONG
DIM cells(1 TO 100, 1 TO 2) AS STRING
names(1) = "Ann Lee": phones(1) = "081-234-5678"
names(2) = "Bo Chan": phones(2) = "02-123-4567"
names(3) = "Chai Dee": phones(3) = "089-111-2222"
count = 3
chosen = 1

Pad "Contacts"
DO WHILE PadOpen
    SELECT CASE PadMenu("File:New,Delete,-,Quit|View:Blue,Dark,Light,Green|Help:About")
        CASE "File:New"
            IF count < 100 THEN count = count + 1: names(count) = "New contact": phones(count) = "": chosen = count
        CASE "File:Delete"
            IF count > 0 THEN
                IF PadAsk("Delete", "Delete " + names(chosen) + "?", "Delete|Cancel") = 1 THEN
                    FOR i = chosen TO count - 1: names(i) = names(i + 1): phones(i) = phones(i + 1): NEXT
                    count = count - 1: IF chosen > count THEN chosen = count
                END IF
            END IF
        CASE "File:Quit": PadClose
        CASE "View:Blue": PadTheme "blue"
        CASE "View:Dark": PadTheme "dark"
        CASE "View:Light": PadTheme "light"
        CASE "View:Green": PadTheme "green"
        CASE "Help:About": PadMessage "About", "A contact book made with glyphpad, in QBNex BASIC."
    END SELECT

    PadBox "People", 3, 2, 26, 20
    chosen = PadList(names(), count, chosen, 18, 22)
    PadBoxEnd

    PadBox "Details", 3, 29, 50, 9
    IF count > 0 THEN
        names(chosen) = PadInput("Name", names(chosen), 30)
        phones(chosen) = PadInput("Phone", phones(chosen), 30)
    ELSE
        PadLabel "Nobody yet: File, New."
    END IF
    PadBoxEnd

    PadBox "All", 12, 29, 50, 11
    FOR i = 1 TO count: cells(i, 1) = names(i): cells(i, 2) = phones(i): NEXT
    r = PadTable("Name|Phone:14", cells(), count, chosen, 8, 46)
    IF PadChanged THEN chosen = r
    PadBoxEnd

    PadStatus "F10 Menu|Tab Next|" + LTRIM$(STR$(count)) + " contacts"
LOOP
SYSTEM
