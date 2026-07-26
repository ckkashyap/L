; ============================================================
; test_vinotes_grid.l -- step-grid model: put/rest/cursor/resize/wrap
;   Run:  L tests/test_vinotes_grid.l
; ============================================================
(load "lib/string.l")
(load "demos/vinotes/util.l")
(load "demos/vinotes/grid.l")

(setq *fails* 0)
(setq *octave* 4)
(de chk (name got want)
  (if (equal got want)
    (prin ".")
    (prog (setq *fails* (1+ *fails*))
          (println (list "FAIL" name "got" got "want" want)))))

(grid-init 8)
(chk "init-steps"  *steps* 8)
(chk "init-cursor" *cursor* 0)
(chk "init-notes"  *notes* (list NIL NIL NIL NIL NIL NIL NIL NIL))

(grid-put 60)
(grid-put 62)
(chk "put0"    (vn-nth *notes* 0) 60)
(chk "put1"    (vn-nth *notes* 1) 62)
(chk "cursor2" *cursor* 2)

(grid-rest)
(chk "rest2"   (vn-nth *notes* 2) NIL)
(chk "cursor3" *cursor* 3)

(grid-backspace)
(chk "bs-cursor" *cursor* 2)

(setq *cursor* 0) (cursor-move -1)
(chk "cursor-clamp-lo" *cursor* 0)
(setq *cursor* 7) (cursor-move 5)
(chk "cursor-clamp-hi" *cursor* 7)

; resize preserves the overlapping prefix
(setq *cursor* 0)
(grid-resize 4)
(chk "grow-steps" *steps* 12)
(chk "grow-keep0" (vn-nth *notes* 0) 60)
(chk "grow-keep1" (vn-nth *notes* 1) 62)
(chk "grow-tail"  (vn-nth *notes* 11) NIL)
(grid-resize -8)
(chk "shrink-steps" *steps* 4)
(chk "shrink-keep0" (vn-nth *notes* 0) 60)

; resize clamps to [2,64]
(grid-init 3) (grid-resize -10)
(chk "resize-clamp-lo" *steps* 2)

; grid-set-steps ignores <2
(grid-init 8) (grid-set-steps 16)
(chk "set-steps" *steps* 16)
(grid-set-steps 1)
(chk "set-steps-ignore" *steps* 16)

; octave clamp
(setq *octave* 0) (octave-shift -1)
(chk "oct-clamp-lo" *octave* 0)
(setq *octave* 8) (octave-shift 1)
(chk "oct-clamp-hi" *octave* 8)

; absolute-step wrap
(grid-init 4) (grid-put 60)
(chk "wrap" (grid-note-at 4) 60)

(println "")
(if (= *fails* 0)
  (println "test_vinotes_grid.l: ALL TESTS PASSED")
  (println (list "test_vinotes_grid.l:" *fails* "TESTS FAILED")))
