' Files and folders to choose, in a folder that the test makes: patterns, Thai names,
' into a folder and out again, a name that is not there, a file that is there already.
'$IMPORT:'glyphpad'
'$IMPORT:'glyphpad_forms'
'$IMPORT:'glyphpad_files'
$CONSOLE
DIM names(1 TO 1) AS STRING, n AS LONG, ok AS LONG
root$ = "glyphpad_files"
MKDIR root$: MKDIR root$ + "/sub": MKDIR root$ + "/โฟลเดอร์"
Make "b.txt": Make "A.TXT": Make "notes.md": Make "กาแฟ.txt": Make "sub/deep.txt"
gpFolder gpWhole$(root$), "*.txt;n*.md", 1, names(), n, ok: Listed
gpFolder gpWhole$(root$), "?.*", 1, names(), n, ok: Listed
gpFolder gpWhole$(root$), "*", 3, names(), n, ok: Listed
gpFolder gpWhole$(root$ + "/nothing"), "*", 1, names(), n, ok: Listed
_ECHO "fits" + STR$(gpFits("ab.tar.gz", "*.gz")) + STR$(gpFits("กา.x", "??.x")) + STR$(gpFits("aaab", "*a*b")) + STR$(gpFits("abc", "ab")) + STR$(gpFits("abc", "")) + STR$(gpFits("X.TXT", "*.txt")) + STR$(gpFits("noext", "*.*"))
Pad "folders"
' PgUp goes to the first, End to the last file, Enter takes it
Press 15104: Press 20224: Press 13
x = PadOpen: Shown PadAskFile$("Open", root$, "*.txt")
' into sub (Down twice: "..", "sub"), its file; a name that is not there first
Press 20480: Press 13: Press 20480: Press 9: Keys "none": Press 13
Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Press 8: Keys "deep.txt": Press 13
Shown PadAskFile$("Open", root$)
' into sub and back with Backspace: sub is still the chosen one; Esc
Press 20480: Press 13: Press 8: Press 27
Shown PadAskFile$("Open", root$)
' saving: the name that is given, one that is there (No, then Yes)
Press 9: Press 13: Shown PadAskFile$("Save", root$ + "/new.txt", "*.txt", -1)
Press 9: Press 13: Press 110: Press 13: Press 121: Shown PadAskFile$("Save", root$ + "/b.txt", "*.txt", -1)
' a pattern typed as the name, a folder that is not there, no name; Cancel
Press 9: Keys "*.md": Press 13: Press 8: Press 8: Press 8: Press 8: Keys "no/x": Press 13: Press 9: Press 9: Press 13
Shown PadAskFile$("Open", root$)
' a folder: into sub, then the button
Press 20480: Press 13: Press 9: Press 13: Shown PadAskFolder$("Folder", root$)
KILL root$ + "/sub/deep.txt": KILL root$ + "/b.txt": KILL root$ + "/A.TXT": KILL root$ + "/notes.md": KILL root$ + "/กาแฟ.txt"
RMDIR root$ + "/sub": RMDIR root$ + "/โฟลเดอร์": RMDIR root$
SYSTEM

SUB Make (nm AS STRING)
    OPEN "glyphpad_files/" + nm FOR OUTPUT AS #1: PRINT #1, "x": CLOSE #1
END SUB
' The path from the folder of the test on, with / between its parts.
SUB Shown (path AS STRING)
    DIM t AS STRING, i AS LONG
    t = path
    FOR i = 1 TO LEN(t)
        IF MID$(t, i, 1) = "\" THEN MID$(t, i, 1) = "/"
    NEXT
    i = INSTR(t, "glyphpad_files"): IF i > 2 THEN t = "..." + MID$(t, i)
    _ECHO "[" + t + "] cancelled" + STR$(PadCancelled)
END SUB
SUB Listed
    SHARED names() AS STRING, n AS LONG, ok AS LONG
    DIM i AS LONG, t AS STRING
    t = "ok" + STR$(ok)
    FOR i = 1 TO n
        IF RIGHT$(names(i), 1) = "\" THEN t = t + " " + LEFT$(names(i), LEN(names(i)) - 1) + "/" ELSE t = t + " " + names(i)
    NEXT
    _ECHO t
END SUB

' Puts keys and clicks in the queue of the module: it hands out one for each frame.
SUB Press (k AS LONG)
    gpPush 1, k, 0, 0
END SUB
SUB Keys (s AS STRING)
    DIM i AS LONG
    FOR i = 1 TO LEN(s): gpPush 1, ASC(s, i), 0, 0: NEXT
END SUB
