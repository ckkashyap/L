; demos/vinotes/cmd.l -- the ':' command line (vi-style).
;   :w [file]   :e file   :open file.wav   :steps N   :q  :q!  :wq

(de maybe-reload-wav ()
  (when *pending-wav*
    (when (and (> (string-length *pending-wav*) 0)
               (not (equal *pending-wav* *wav-path*)))
      (load-wav *pending-wav*))))

(de do-save (arg)
  (let ((path (or arg *tr-path* "notes.vn")))
    (setq *tr-path* path)
    (save-transcription path)))

(de do-load (arg)
  (let ((path (or arg *tr-path*)))
    (cond
      ((null path) (setq *msg* "e: no file name"))
      (T (when (load-transcription path)
           (setq *tr-path* path)
           (maybe-reload-wav))))))

(de do-open (arg)
  (cond
    ((null arg) (setq *msg* "e: no wav file"))
    (T (load-wav arg) (pb-resync) (setq *msg* (pack (list "opened " arg))))))

(de cmd-run (buf)
  (let* ((parts (filter (lambda (s) (> (string-length s) 0)) (split buf " ")))
         (c (if parts (car parts) ""))
         (arg (if (cdr parts) (car (cdr parts)) NIL)))
    (cond
      ((equal c "")     NIL)
      ((equal c "w")    (do-save arg))
      ((equal c "wq")   (do-save arg) (setq *running* NIL))
      ((equal c "x")    (do-save arg) (setq *running* NIL))
      ((equal c "e")    (do-load arg))
      ((equal c "open") (do-open arg))
      ((equal c "steps")
       (when arg (grid-set-steps (vn-int arg))
                 (setq *msg* (pack (list "steps " (str *steps*))))))
      ((equal c "q")    (setq *running* NIL))
      ((equal c "q!")   (setq *running* NIL))
      (T (setq *msg* (pack (list "not a command: " c)))))))
