; demos/vinotes/notes.l -- MIDI pitch <-> name <-> frequency + keyboard mapping.
; L's `/` is integer division, so all pitch math is fixed-point: equal-tempered
; semitone ratios are stored x1000 and octaves are handled by powers of two.

(setq *ratio-milli*
  (list 1000 1059 1122 1189 1259 1335 1414 1498 1587 1682 1782 1888))
(setq *note-letters*
  (list "C" "C#" "D" "D#" "E" "F" "F#" "G" "G#" "A" "A#" "B"))

(de vn-pow2 (n) (let ((r 1)) (while (> n 0) (setq r (* r 2)) (setq n (1- n))) r))

; floor(a/12) even for negative a (L's `/` truncates toward zero)
(de vn-floor12 (a)
  (let ((q (/ a 12)))
    (if (and (< a 0) (not (= (* q 12) a))) (1- q) q)))

; MIDI note -> frequency in Hz (integer). A4(69)=440, C4(60)=261, C5(72)=523.
(de note-freq (m)
  (let* ((semis (- m 69))
         (oct (vn-floor12 semis))
         (rem (- semis (* 12 oct)))
         (num (* 440 (vn-nth *ratio-milli* rem))))
    (if (>= oct 0)
      (/ (* num (vn-pow2 oct)) 1000)
      (/ num (* 1000 (vn-pow2 (- 0 oct)))))))

; MIDI note -> name, e.g. 60 -> "C4", 61 -> "C#4", 69 -> "A4".
(de note-name (m)
  (pack (list (vn-nth *note-letters* (mod m 12)) (str (- (/ m 12) 1)))))

; tracker keyboard layout -> semitone offset above the base C (12*(*octave*+1)).
; lower row = the base octave, upper row = one octave up.
(setq *key-offsets*
  (list (cons "z" 0)  (cons "s" 1)  (cons "x" 2)  (cons "d" 3)  (cons "c" 4)
        (cons "v" 5)  (cons "g" 6)  (cons "b" 7)  (cons "h" 8)  (cons "n" 9)
        (cons "j" 10) (cons "m" 11) (cons "," 12)
        (cons "q" 12) (cons "2" 13) (cons "w" 14) (cons "3" 15) (cons "e" 16)
        (cons "r" 17) (cons "5" 18) (cons "t" 19) (cons "6" 20) (cons "y" 21)
        (cons "7" 22) (cons "u" 23) (cons "i" 24)))

; a 1-char token -> MIDI note using the current *octave*, or NIL if not a key.
(de key->midi (ch)
  (let ((p (assoc ch *key-offsets*)))
    (if p (+ (* 12 (+ *octave* 1)) (cdr p)) NIL)))
