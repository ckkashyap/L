; demos/vidraw/cmd.l -- the ':' command line (vi-style).
;   :w [file]  :e [file]  :q  :q!  :wq  :grid  :snap  :fit

(de do-save (arg)
  (let ((path (or arg *filename* "diagram.l")))
    (setq *filename* path)
    (save-model path)
    (setq *dirty* NIL)
    (setq *msg* (pack (list "wrote " path)))))

(de do-load (arg)
  (let ((path (or arg *filename*)))
    (cond
      ((null path) (setq *msg* "e: no file name"))
      ((not (file-exists? path)) (setq *msg* (pack (list "e: cannot open " path))))
      (T (load-form (read-model path))
         (setq *filename* path) (setq *dirty* NIL)
         (setq *msg* (pack (list "loaded " path)))))))

(de cmd-exec (buf)
  (let* ((parts (filter (lambda (s) (> (string-length s) 0)) (split buf " ")))
         (c (if parts (car parts) ""))
         (arg (if (cdr parts) (car (cdr parts)) NIL)))
    (cond
      ((equal c "")     NIL)
      ((equal c "w")    (do-save arg))
      ((equal c "wq")   (do-save arg) (setq *running* NIL))
      ((equal c "x")    (do-save arg) (setq *running* NIL))
      ((equal c "e")    (do-load arg))
      ((equal c "q")    (if *dirty* (setq *msg* "unsaved changes (use :q!)") (setq *running* NIL)))
      ((equal c "q!")   (setq *running* NIL))
      ((equal c "grid") (setq *grid-on* (not *grid-on*)) (setq *msg* "toggled grid"))
      ((equal c "snap") (setq *snap-on* (not *snap-on*)) (setq *msg* "toggled snap"))
      ((equal c "fit")  (if (eq *doc* 'sequence) (seq-fit) (fit-all)) (setq *msg* "fit all"))
      ((equal c "seq")  (seq-enter))
      ((equal c "free") (free-enter))
      (T (setq *msg* (pack (list "not a command: " c)))))))
