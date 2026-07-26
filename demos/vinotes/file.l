; demos/vinotes/file.l -- persist the transcription as a plain S-expression.
; Format:
;   (vinotes (wav "path") (sel S E) (steps N) (octave O) (notes n0 n1 ...))
; Rests are stored as 0 (MIDI 0 is never used as a real note), so the list
; round-trips through the built-in reader/printer without any NIL ambiguity.

(de vn-notes->ser (lst)
  (if (null lst) NIL (cons (or (car lst) 0) (vn-notes->ser (cdr lst)))))
(de vn-ser->notes (lst)
  (if (null lst) NIL
    (cons (let ((v (car lst))) (if (= v 0) NIL v)) (vn-ser->notes (cdr lst)))))

(de vinotes->form ()
  (list 'vinotes
        (list 'wav *wav-path*)
        (list 'sel *sel-s* *sel-e*)
        (list 'steps *steps*)
        (list 'octave *octave*)
        (cons 'notes (vn-notes->ser *notes*))))

(de save-transcription (path)
  (let ((ok NIL))
    (file-write path (str (vinotes->form)) (lambda (err) (setq ok (null err))))
    (if ok (setq *msg* (pack (list "wrote " path)))
           (setq *msg* (pack (list "e: cannot write " path))))
    ok))

; apply a parsed (vinotes ...) form to the globals; returns the stored wav path
(de apply-form (f)
  (let ((wf (vn-tagged f 'wav)) (sf (vn-tagged f 'sel))
        (tf (vn-tagged f 'steps)) (of (vn-tagged f 'octave))
        (nf (vn-tagged f 'notes)))
    (when tf (setq *steps* (car (nth 1 tf))))
    (when of (setq *octave* (car (nth 1 of))))
    (when sf (setq *sel-s* (car (nth 1 sf))) (setq *sel-e* (car (nth 2 sf))))
    (when nf (setq *notes* (vn-ser->notes (cdr nf))))
    (setq *cursor* (vn-clamp *cursor* 0 (1- *steps*)))
    (setq *pending-wav* (car (if wf (nth 1 wf) NIL)))))

(de load-transcription (path)
  (let ((form NIL) (ok NIL))
    (file-read path (lambda (err data)
      (when (and (null err) data (> (string-length data) 0))
        (setq ok T) (setq form (read-from-string data)))))
    (if ok
      (prog (apply-form form) (setq *msg* (pack (list "loaded " path))) T)
      (prog (setq *msg* (pack (list "e: cannot open " path))) NIL))))
