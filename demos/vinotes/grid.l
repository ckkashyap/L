; demos/vinotes/grid.l -- the pure step-grid (piano-roll) model.
; *notes* is a list of length *steps*; each entry is a MIDI note or NIL (rest).
; A cursor marks the step that the next keypress edits.

(de grid-init (n)
  (setq *steps* n)
  (setq *notes* (vn-make n NIL))
  (setq *cursor* 0))

(de cursor-move (d)
  (setq *cursor* (vn-clamp (+ *cursor* d) 0 (1- *steps*))))

; set the note at the cursor and advance one step
(de grid-put (m)
  (setq *notes* (vn-set *notes* *cursor* m))
  (cursor-move 1))

; rest at the cursor and advance
(de grid-rest ()
  (setq *notes* (vn-set *notes* *cursor* NIL))
  (cursor-move 1))

; step back and clear that step
(de grid-backspace ()
  (cursor-move -1)
  (setq *notes* (vn-set *notes* *cursor* NIL)))

(de octave-shift (d)
  (setq *octave* (vn-clamp (+ *octave* d) 0 8)))

; grow / shrink the grid, preserving the overlapping prefix of notes
(de grid-resize (d)
  (let* ((ns (vn-clamp (+ *steps* d) 2 64))
         (new (vn-make ns NIL))
         (lim (min ns *steps*))
         (i 0))
    (while (< i lim)
      (setq new (vn-set new i (vn-nth *notes* i)))
      (setq i (1+ i)))
    (setq *notes* new)
    (setq *steps* ns)
    (setq *cursor* (vn-clamp *cursor* 0 (1- ns)))))

(de grid-set-steps (n)
  (when (and n (> n 1)) (grid-resize (- n *steps*))))

; note at an absolute (possibly >= *steps*) step index, wrapping by *steps*
(de grid-note-at (i) (vn-nth *notes* (mod i *steps*)))
