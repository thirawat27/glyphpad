' A contact book: a menu bar, a list, text boxes, a table and questions. The contacts
' are kept with tuplewood in contacts.db, in the folder where the program is started.
'   qbit install glyphpad tuplewood
'   qb run examples/contacts.bas
'$IMPORT:'glyphpad'
'$IMPORT:'db'
DIM book AS Db, q AS DbQuery
DIM SHARED cells(1 TO 1, 1 TO 3) AS STRING, count AS LONG ' name, phone, number in the book

book.Open "contacts.db"
IF book.HasTable("contact") = 0 THEN
    book.Exec "CREATE TABLE contact (id INTEGER PRIMARY KEY, name TEXT, phone TEXT)"
    book.Exec "INSERT INTO contact (name, phone) VALUES ('Ann Lee', '081-234-5678'), ('Bo Chan', '02-123-4567'), ('Chai Dee', '089-111-2222')"
END IF
chosen = 1
fresh = -1

Pad "Contacts"
DO WHILE PadOpen
    SELECT CASE PadMenu("File:New,Delete,-,Quit|View:Blue,Dark,Light,Green|Help:About")
        CASE "File:New"
            book.Exec "INSERT INTO contact (name, phone) VALUES ('New contact', '')"
            chosen = count + 1: fresh = -1
        CASE "File:Delete"
            IF count > 0 THEN
                IF PadAsk("Delete", "Delete " + cells(chosen, 1) + "?", "Delete|Cancel") = 1 THEN
                    q.Prepare book, "DELETE FROM contact WHERE id = :id"
                    q.SetNum "id", VAL(cells(chosen, 3)): q.Exec
                    fresh = -1
                END IF
            END IF
        CASE "File:Quit": PadClose
        CASE "View:Blue": PadTheme "blue"
        CASE "View:Dark": PadTheme "dark"
        CASE "View:Light": PadTheme "light"
        CASE "View:Green": PadTheme "green"
        CASE "Help:About": PadMessage "About", "A contact book made with glyphpad and tuplewood, in QBNex BASIC."
    END SELECT

    IF fresh THEN
        ' the rows of the book, in the order they were made
        fresh = 0
        q.Prepare book, "SELECT name, phone, id FROM contact ORDER BY id"
        count = q.Cells(cells())
        REDIM names(1 TO count + 1) AS STRING
        FOR i = 1 TO count: names(i) = cells(i, 1): NEXT
        IF chosen > count THEN chosen = count
        IF chosen < 1 AND count > 0 THEN chosen = 1
    END IF

    PadBox "People", 3, 2, 26, 20
    chosen = PadList(names(), count, chosen, 18, 22)
    PadBoxEnd

    PadBox "Details", 3, 29, 50, 9
    IF count > 0 THEN
        cells(chosen, 1) = PadUtf8(PadInput("Name", cells(chosen, 1), 30)): edited = PadChanged
        cells(chosen, 2) = PadUtf8(PadInput("Phone", cells(chosen, 2), 30))
        IF edited OR PadChanged THEN
            names(chosen) = cells(chosen, 1)
            q.Prepare book, "UPDATE contact SET name = :name, phone = :phone WHERE id = :id"
            q.SetStr "name", cells(chosen, 1): q.SetStr "phone", cells(chosen, 2): q.SetNum "id", VAL(cells(chosen, 3))
            q.Exec
        END IF
    ELSE
        PadLabel "Nobody yet: File, New."
    END IF
    PadBoxEnd

    PadBox "All", 12, 29, 50, 11
    r = PadTable("Name|Phone:14", cells(), count, chosen, 8, 46)
    IF PadChanged THEN chosen = r
    PadBoxEnd

    PadStatus "F10 Menu|Tab Next|" + LTRIM$(STR$(count)) + " contacts"
LOOP
book.Close
SYSTEM
