'===============================================================================
' glyphpad_files ('$IMPORT:'glyphpad_files')
'===============================================================================
' Asks for a file or a folder, chosen in the folders of the computer:
'
'   '$IMPORT:'glyphpad_files'
'   file$ = PadAskFile("Open", "", "*.txt;*.md")
'
' Names that start with gp are the module's own and may change.
'===============================================================================

'$IMPORT:'glyphpad_forms'
'$IMPORT:'glyphpad_sort'

' folders are read with functions of the system: Windows, or Linux and macOS
DECLARE LIBRARY
    FUNCTION gpFindFirst%& ALIAS FindFirstFileW (BYVAL spec AS _OFFSET, BYVAL found AS _OFFSET)
    FUNCTION gpFindNext& ALIAS FindNextFileW (BYVAL handle AS _OFFSET, BYVAL found AS _OFFSET)
    FUNCTION gpFindClose& ALIAS FindClose (BYVAL handle AS _OFFSET)
    FUNCTION gpDrives& ALIAS GetLogicalDrives
    FUNCTION gpOpenDir%& ALIAS opendir (BYVAL folder AS _OFFSET)
    FUNCTION gpReadDir%& ALIAS readdir (BYVAL handle AS _OFFSET)
    FUNCTION gpCloseDir& ALIAS closedir (BYVAL handle AS _OFFSET)
END DECLARE

' Asks for a file: gives its whole path, or "" for Esc or Cancel. start$ is the folder
' to begin in ("" the current one), or a path whose last part is the name that is there
' already. patterns$ says which files are shown: "*.txt;*.md". With saving -1 the file
' need not be there, and one that is there is only taken after a question.
FUNCTION PadAskFile$ (title AS STRING, OPTIONAL start AS STRING = "", OPTIONAL patterns AS STRING = "*", OPTIONAL saving AS LONG = 0)
    IF saving THEN PadAskFile$ = gpAskPath$(title, start, patterns, 2) ELSE PadAskFile$ = gpAskPath$(title, start, patterns, 1)
END FUNCTION

' Asks for a folder: gives its path, or "" for Esc or Cancel.
FUNCTION PadAskFolder$ (title AS STRING, OPTIONAL start AS STRING = "")
    PadAskFolder$ = gpAskPath$(title, start, "", 3)
END FUNCTION

' The dialog of PadAskFile and PadAskFolder: kind 1 opens a file, 2 saves one, 3 is for a
' folder.
FUNCTION gpAskPath$ (title AS STRING, start AS STRING, patterns AS STRING, kind AS LONG)
    DIM sep AS STRING, folder AS STRING, nm AS STRING, wanted AS STRING, w AS LONG, h AS LONG, n AS LONG, i AS LONG, k AS LONG, fresh AS LONG, wrong AS STRING, picked AS STRING, t AS STRING, go AS LONG, from AS STRING, rows AS LONG
    sep = gpSep$
    ' where it begins
    folder = start
    IF folder <> "" THEN
        IF _DIREXISTS(folder) = 0 THEN
            k = gpLastSep(folder)
            nm = MID$(folder, k + 1): folder = LEFT$(folder, k)
            IF folder <> "" THEN IF _DIREXISTS(folder) = 0 THEN folder = ""
        END IF
    END IF
    IF kind = 3 THEN nm = ""
    folder = gpWhole$(folder)
    wanted = patterns: IF wanted = "" THEN wanted = "*"
    w = 64: IF w > gpgCols - 4 THEN w = gpgCols - 4
    h = 20: IF h > gpgRows - 3 THEN h = gpgRows - 3
    REDIM items(1 TO 1) AS STRING
    fresh = -1
    PadDialog title, w, h
    DO WHILE PadDialogOpen
        IF fresh THEN
            fresh = 0: i = 1
            gpFolder folder, wanted, kind, items(), n, k
            IF k = 0 THEN wrong = gpWord$("This folder cannot be read")
            FOR k = 1 TO n
                IF from <> "" AND items(k) = from THEN i = k ' the folder it came from
            NEXT
            from = ""
        END IF
        t = folder
        DO WHILE gpCells(t) > w - 4 ' the end of a long path is what tells
            t = MID$(t, gpNext(t, 1, gpIsUtf8(t)))
        LOOP
        PadLabel t
        rows = h - 7: IF rows < 3 THEN rows = 3
        i = PadList(items(), n, i, rows, w - 4)
        IF PadEntered THEN
            IF i >= 1 AND i <= n THEN
                IF gpLastSep(items(i)) = LEN(items(i)) THEN go = 1 ELSE nm = items(i): go = 2: gpgCaretEnd = -1
            END IF
        ELSEIF PadChanged THEN
            IF i >= 1 AND i <= n THEN IF gpLastSep(items(i)) <> LEN(items(i)) THEN nm = items(i): wrong = "": gpgCaretEnd = -1
        END IF
        IF PadFocused THEN IF PadKey("Backspace") THEN i = 1: IF n > 0 THEN IF items(1) = ".." + sep THEN go = 1
        IF kind <> 3 THEN
            nm = PadInput(gpWord$("Name"), nm, w - 8 - gpCells(gpWord$("Name")))
            IF PadChanged THEN wrong = ""
            IF PadEntered THEN go = 2
        END IF
        PadStyle "text:" + LTRIM$(STR$(gpAlarm(gpgBg)))
        PadLabel gpLeft$(wrong, w - 4)
        PadStyle ""
        IF kind = 1 THEN t = "Open" ELSE IF kind = 2 THEN t = "Save" ELSE t = "Choose"
        IF PadButton(gpWord$(t)) THEN IF kind = 3 THEN picked = folder ELSE go = 2
        PadSameLine
        IF PadButton(gpWord$("Cancel")) THEN PadDialogClose: gpgCancelled = -1
        IF go = 1 THEN
            ' into the folder of the list, or out of this one
            wrong = "": fresh = -1
            IF items(i) = ".." + sep THEN
                t = LEFT$(folder, LEN(folder) - 1)
                k = gpLastSep(t)
                from = MID$(t, k + 1) + sep
                folder = LEFT$(t, k) ' "" is above the drives of Windows
            ELSE
                folder = folder + items(i)
            END IF
        ELSEIF go = 2 THEN
            wrong = ""
            IF _TRIM$(nm) = "" THEN
                wrong = gpWord$("Type or choose a name")
            ELSEIF INSTR(nm, "*") > 0 OR INSTR(nm, "?") > 0 THEN
                wanted = nm: fresh = -1
            ELSE
                IF gpIsWhole(nm) THEN t = nm ELSE t = folder + nm
                IF _DIREXISTS(t) THEN
                    folder = gpWhole$(t): nm = "": fresh = -1
                ELSEIF _DIREXISTS(LEFT$(t, gpLastSep(t))) = 0 THEN
                    wrong = gpWord$("There is no such folder")
                ELSEIF _FILEEXISTS(t) THEN
                    picked = t
                    IF kind = 2 THEN IF PadAsk(title, gpWord$("The file is there already. Replace it?"), gpWord$("Yes") + "|" + gpWord$("No")) <> 1 THEN picked = ""
                ELSEIF kind = 2 THEN
                    picked = t
                ELSE
                    wrong = gpWord$("There is no such file")
                END IF
            END IF
        END IF
        go = 0
        IF picked <> "" THEN PadDialogClose
    LOOP
    IF gpgCancelled = 0 THEN gpAskPath$ = picked
END FUNCTION

FUNCTION gpSep$
    IF INSTR(_OS$, "WINDOWS") THEN gpSep$ = "\" ELSE gpSep$ = "/"
END FUNCTION

' Where the last / or \ of a path is, or 0.
FUNCTION gpLastSep& (path AS STRING)
    DIM i AS LONG
    FOR i = LEN(path) TO 1 STEP -1
        IF ASC(path, i) = 47 OR (ASC(path, i) = 92 AND gpSep$ = "\") THEN gpLastSep& = i: EXIT FUNCTION
    NEXT
END FUNCTION

' Whether a path starts at the root of a disk.
FUNCTION gpIsWhole% (path AS STRING)
    IF gpSep$ = "/" THEN
        gpIsWhole% = (LEFT$(path, 1) = "/")
    ELSE
        gpIsWhole% = (MID$(path, 2, 1) = ":" OR LEFT$(path, 1) = "\" OR LEFT$(path, 1) = "/")
    END IF
END FUNCTION

' A folder from the root on, with a \ or / at its end.
FUNCTION gpWhole$ (path AS STRING)
    DIM t AS STRING, i AS LONG
    t = path
    IF t = "" THEN t = _CWD$
    IF gpIsWhole(t) = 0 THEN
        i = gpLastSep(_CWD$)
        IF i = LEN(_CWD$) THEN t = _CWD$ + t ELSE t = _CWD$ + gpSep$ + t
    END IF
    IF gpSep$ = "\" THEN
        FOR i = 1 TO LEN(t)
            IF ASC(t, i) = 47 THEN ASC(t, i) = 92
        NEXT
    END IF
    IF gpLastSep(t) <> LEN(t) THEN t = t + gpSep$
    gpWhole$ = t
END FUNCTION

' What is in a folder: "..", the folders with \ or / at their end, and (but for kind 3)
' the files that one of the patterns fits, each in order. Hidden ones are left out, and
' what is over 10000. folder "" are the drives of Windows. ok is 0 when it cannot be read.
SUB gpFolder (folder AS STRING, patterns AS STRING, kind AS LONG, items() AS STRING, n AS LONG, ok AS LONG)
    DIM sep AS STRING, i AS LONG, k AS LONG, handle AS _OFFSET, found AS STRING, spec AS STRING, nm AS STRING, isFolder AS LONG, entry AS _OFFSET, m AS _MEM, dn AS LONG, fn AS LONG, a AS LONG, at AS LONG, kindAt AS LONG, mac AS LONG
    REDIM names(1 TO 64) AS STRING, folders(1 TO 64) AS STRING
    sep = gpSep$: ok = 0: n = 0
    TRY
        IF folder = "" THEN
            k = gpDrives
            FOR i = 0 TO 25
                IF k AND 2 ^ i THEN dn = dn + 1: folders(dn) = CHR$(65 + i) + ":\"
            NEXT
            ok = -1
        ELSEIF sep = "\" THEN
            ' WIN32_FIND_DATAW: attributes in the first 4 bytes, the name from byte 44 on
            spec = gpToWide$(folder + "*") + CHR$(0) + CHR$(0)
            found = STRING$(640, 0)
            handle = gpFindFirst(_OFFSET(spec), _OFFSET(found))
            IF handle <> -1 THEN
                ok = -1
                DO
                    a = ASC(found, 1)
                    nm = gpFromWide$(MID$(found, 45, 520))
                    IF (a AND 6) = 0 AND nm <> "." AND nm <> ".." THEN gpAddName nm, (a AND 16) <> 0, patterns, kind, folders(), dn, names(), fn
                LOOP WHILE gpFindNext(handle, _OFFSET(found)) <> 0 AND dn + fn < 10000
                i = gpFindClose(handle)
            END IF
        ELSE
            ' struct dirent: on Linux the kind is byte 18 and the name starts at 19; on macOS
            ' at 20 and 21 after the length in 18, or the old one at 6 and 8
            mac = INSTR(_OS$, "MACOSX")
            spec = folder + CHR$(0)
            handle = gpOpenDir(_OFFSET(spec))
            IF handle <> 0 THEN
                ok = -1
                DO
                    entry = gpReadDir(handle)
                    IF entry = 0 THEN EXIT DO
                    m = _MEM(entry, 1048)
                    kindAt = 18: at = 19
                    IF mac THEN
                        kindAt = 20: at = 21
                        nm = gpNameAt$(m, 21)
                        IF LEN(nm) = 0 OR LEN(nm) <> _MEMGET(m, m.OFFSET + 18, _UNSIGNED INTEGER) THEN kindAt = 6: at = 8
                    END IF
                    nm = gpNameAt$(m, at)
                    a = _MEMGET(m, m.OFFSET + kindAt, _UNSIGNED _BYTE)
                    isFolder = (a = 4)
                    IF a <> 4 AND a <> 8 THEN isFolder = _DIREXISTS(folder + nm) ' a link, or not known
                    IF LEFT$(nm, 1) <> "." THEN gpAddName nm, isFolder, patterns, kind, folders(), dn, names(), fn
                LOOP WHILE dn + fn < 10000
                i = gpCloseDir(handle)
            END IF
        END IF
    CATCH e
        ok = 0 ' this system has no such functions
    END TRY
    IF folder <> "" THEN gpInOrder folders(), dn
    gpInOrder names(), fn
    REDIM items(1 TO dn + fn + 1) AS STRING
    IF folder <> "" AND folder <> "/" AND LEFT$(folder, 2) <> "\\" THEN n = 1: items(1) = ".." + sep
    FOR i = 1 TO dn: n = n + 1: items(n) = folders(i): IF folder <> "" THEN items(n) = items(n) + sep
    NEXT
    FOR i = 1 TO fn: n = n + 1: items(n) = names(i): NEXT
END SUB

SUB gpAddName (nm AS STRING, isFolder AS LONG, patterns AS STRING, kind AS LONG, folders() AS STRING, dn AS LONG, names() AS STRING, fn AS LONG)
    IF isFolder THEN
        dn = dn + 1: IF dn > UBOUND(folders) THEN gpMoreNames folders()
        folders(dn) = nm
    ELSEIF kind <> 3 THEN
        IF gpFits(nm, patterns) = 0 THEN EXIT SUB
        fn = fn + 1: IF fn > UBOUND(names) THEN gpMoreNames names()
        names(fn) = nm
    END IF
END SUB

SUB gpMoreNames (names() AS STRING)
    REDIM _PRESERVE names(1 TO UBOUND(names) * 2) AS STRING
END SUB

SUB gpInOrder (names() AS STRING, n AS LONG)
    DIM i AS LONG
    IF n < 2 THEN EXIT SUB
    REDIM order(1 TO n) AS LONG, old(1 TO n) AS STRING
    gpOrder names(), n, 0, order()
    FOR i = 1 TO n: old(i) = names(i): NEXT
    FOR i = 1 TO n: names(i) = old(order(i)): NEXT
END SUB

FUNCTION gpNameAt$ (m AS _MEM, at AS LONG)
    DIM i AS LONG, a AS LONG, t AS STRING
    FOR i = at TO 1047
        a = _MEMGET(m, m.OFFSET + i, _UNSIGNED _BYTE)
        IF a = 0 THEN EXIT FOR
        t = t + CHR$(a)
    NEXT
    gpNameAt$ = t
END FUNCTION

' A text in UTF-16, as Windows wants names, and back.
FUNCTION gpToWide$ (text AS STRING)
    DIM s AS STRING, t AS STRING, p AS LONG, a AS LONG
    s = text: IF gpHasHigh(s) THEN IF gpIsUtf8(s) = 0 THEN s = gpUtf8$(s)
    p = 1
    DO WHILE p <= LEN(s)
        p = gpCodeAt(s, p): a = gpgCode
        IF a >= &H10000 THEN
            a = a - &H10000
            t = t + gpTwo$(&HD800& + a \ 1024) + gpTwo$(&HDC00& + (a AND 1023))
        ELSE
            t = t + gpTwo$(a)
        END IF
    LOOP
    gpToWide$ = t
END FUNCTION

FUNCTION gpTwo$ (a AS LONG)
    gpTwo$ = CHR$(a AND 255) + CHR$(a \ 256)
END FUNCTION

FUNCTION gpFromWide$ (text AS STRING)
    DIM i AS LONG, a AS LONG, b AS LONG, t AS STRING
    i = 1
    DO WHILE i < LEN(text)
        a = ASC(text, i) + ASC(text, i + 1) * 256: i = i + 2
        IF a = 0 THEN EXIT DO
        IF a >= &HD800& AND a < &HDC00& AND i < LEN(text) THEN
            b = ASC(text, i) + ASC(text, i + 1) * 256
            IF b >= &HDC00& AND b < &HE000& THEN a = &H10000 + (a - &HD800&) * 1024 + b - &HDC00&: i = i + 2
        END IF
        t = t + gpEncode$(a)
    LOOP
    gpFromWide$ = t
END FUNCTION

' Whether one of the patterns, "*.txt;*.md", fits a name: * is any letters, ? one, and
' small and capital letters are the same.
FUNCTION gpFits% (nm AS STRING, patterns AS STRING)
    DIM p AS LONG, q AS LONG, part AS STRING
    p = 1
    DO WHILE p <= LEN(patterns)
        q = INSTR(p, patterns, ";"): IF q = 0 THEN q = LEN(patterns) + 1
        part = _TRIM$(MID$(patterns, p, q - p))
        IF part = "*.*" THEN part = "*"
        IF part <> "" THEN IF gpLike(LCASE$(nm), LCASE$(part)) THEN gpFits% = -1: EXIT FUNCTION
        p = q + 1
    LOOP
END FUNCTION

FUNCTION gpLike% (nm AS STRING, pattern AS STRING)
    DIM i AS LONG, k AS LONG, star AS LONG, from AS LONG, u AS LONG, a AS LONG
    i = 1: k = 1: u = gpIsUtf8(nm)
    DO WHILE i <= LEN(nm)
        a = 0: IF k <= LEN(pattern) THEN a = ASC(pattern, k)
        IF a = 42 THEN
            star = k: from = i: k = k + 1
        ELSEIF a = 63 THEN
            IF u THEN i = gpCodeAt(nm, i) ELSE i = i + 1
            k = k + 1
        ELSEIF a = ASC(nm, i) THEN
            i = i + 1: k = k + 1
        ELSEIF star > 0 THEN
            from = from + 1: i = from: k = star + 1 ' the last * takes one more
        ELSE
            EXIT FUNCTION
        END IF
    LOOP
    DO WHILE k <= LEN(pattern)
        IF ASC(pattern, k) <> 42 THEN EXIT FUNCTION
        k = k + 1
    LOOP
    gpLike% = -1
END FUNCTION
