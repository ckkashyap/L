; ============================================================
; test_vinotes_file.l -- save / load transcription round-trip
;   Run:  L tests/test_vinotes_file.l
; ============================================================
(load "lib/string.l")
(load "demos/vinotes/util.l")
(load "demos/vinotes/grid.l")
(load "demos/vinotes/file.l")

(setq *fails* 0)
(de chk (name got want)
  (if (equal got want)
    (prin ".")
    (prog (setq *fails* (1+ *fails*))
          (println (list "FAIL" name "got" got "want" want)))))

; build a transcription in the globals
(setq *wav-path* "demo.wav")
(setq *sel-s* 500) (setq *sel-e* 2500)
(setq *steps* 6) (setq *octave* 4) (setq *cursor* 0)
(setq *msg* "") (setq *pending-wav* NIL)
(setq *notes* (list 60 NIL 64 67 NIL 72))

(setq *tmp* "build/vinotes_roundtrip.l")
(chk "save-ok" (save-transcription *tmp*) T)

; clobber every field, then reload
(setq *wav-path* "") (setq *sel-s* 0) (setq *sel-e* 0)
(setq *steps* 1) (setq *octave* 0) (setq *notes* NIL) (setq *cursor* 0)
(setq *pending-wav* NIL)

(chk "load-ok" (load-transcription *tmp*) T)
(chk "wav"    *pending-wav* "demo.wav")
(chk "sel-s"  *sel-s* 500)
(chk "sel-e"  *sel-e* 2500)
(chk "steps"  *steps* 6)
(chk "octave" *octave* 4)
(chk "notes"  *notes* (list 60 NIL 64 67 NIL 72))

; missing file fails cleanly
(chk "load-missing" (load-transcription "build/vinotes_does_not_exist.l") NIL)

(println "")
(if (= *fails* 0)
  (println "test_vinotes_file.l: ALL TESTS PASSED")
  (println (list "test_vinotes_file.l:" *fails* "TESTS FAILED")))
