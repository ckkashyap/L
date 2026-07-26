; ============================================================
; test_vinotes_notes.l -- pitch <-> name <-> frequency + keymap
;   Run:  L tests/test_vinotes_notes.l
; ============================================================
(load "lib/string.l")
(load "demos/vinotes/util.l")
(load "demos/vinotes/notes.l")

(setq *fails* 0)
(de chk (name got want)
  (if (equal got want)
    (prin ".")
    (prog (setq *fails* (1+ *fails*))
          (println (list "FAIL" name "got" got "want" want)))))

; --- frequency (integer, 12-TET) ---
(chk "A4" (note-freq 69) 440)
(chk "A3" (note-freq 57) 220)
(chk "A5" (note-freq 81) 880)
(chk "C4" (note-freq 60) 261)
(chk "C5" (note-freq 72) 523)
(chk "E4" (note-freq 64) 329)

; --- note names ---
(chk "name-C4"  (note-name 60) "C4")
(chk "name-Cs4" (note-name 61) "C#4")
(chk "name-A4"  (note-name 69) "A4")
(chk "name-C5"  (note-name 72) "C5")
(chk "name-B3"  (note-name 59) "B3")

; --- keyboard -> MIDI at octave 4 (base C4 = 60) ---
(setq *octave* 4)
(chk "key-z" (key->midi "z") 60)
(chk "key-m" (key->midi "m") 71)
(chk "key-comma" (key->midi ",") 72)
(chk "key-q" (key->midi "q") 72)
(chk "key-i" (key->midi "i") 84)
(chk "key-none" (key->midi "p") NIL)

; --- octave shift ---
(setq *octave* 5)
(chk "key-z-o5" (key->midi "z") 72)
(setq *octave* 3)
(chk "key-z-o3" (key->midi "z") 48)

(println "")
(if (= *fails* 0)
  (println "test_vinotes_notes.l: ALL TESTS PASSED")
  (println (list "test_vinotes_notes.l:" *fails* "TESTS FAILED")))
