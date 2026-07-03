; demos/vidraw/file.l -- persist the model as a plain S-expression.
; Format:  (vidraw (nodes <node>...) (edges <edge>...) (view cam-x cam-y zoom))
; Uses the built-in reader/printer, so it round-trips exactly and stays portable.

(de file-exists? (path)
  (let ((ok NIL))
    (file-read path (lambda (err data) (setq ok (null err))))
    ok))

(de model->form ()
  (list 'vidraw
        (list 'doc *doc*)
        (cons 'nodes *nodes*)
        (cons 'edges *edges*)
        (cons 'participants *participants*)
        (cons 'messages *messages*)
        (list 'view *cam-x* *cam-y* *zoom*)))

(de save-model (path)
  (let ((ok NIL))
    (file-write path (str (model->form)) (lambda (err) (setq ok (null err))))
    ok))

(de max-node-id (lst) (let ((m 0)) (mapc (lambda (x) (setq m (max m (node-id x)))) lst) m))
(de max-edge-id (lst) (let ((m 0)) (mapc (lambda (x) (setq m (max m (edge-id x)))) lst) m))

(de load-form (f)
  (let ((df (tagged f 'doc)) (nf (tagged f 'nodes)) (ef (tagged f 'edges))
        (pf (tagged f 'participants)) (mf (tagged f 'messages)) (vf (tagged f 'view)))
    (setq *doc* (if df (car (nth 1 df)) 'free))
    (setq *nodes* (if nf (cdr nf) NIL))
    (setq *edges* (if ef (cdr ef) NIL))
    (setq *participants* (if pf (cdr pf) NIL))
    (setq *messages* (if mf (cdr mf) NIL))
    (when vf
      (setq *cam-x* (car (nth 1 vf)))
      (setq *cam-y* (car (nth 2 vf)))
      (setq *zoom*  (car (nth 3 vf))))
    (setq *next-id*  (+ 1 (max-node-id *nodes*)))
    (setq *next-eid* (+ 1 (max-edge-id *edges*)))
    (setq *next-aid* (+ 1 (max-actor-id *participants*)))
    (setq *next-mid* (+ 1 (max-msg-id *messages*)))
    (if (eq *doc* 'sequence)
      (prog (setq *sel-kind* 'actor)
            (setq *sel* (if *participants* (actor-id (car *participants*)) NIL)))
      (setq *sel* (if *nodes* (node-id (car *nodes*)) NIL)))))

(de read-model (path)
  (let ((form NIL))
    (file-read path (lambda (err data)
                      (when (and (null err) data (> (string-length data) 0))
                        (setq form (read-from-string data)))))
    form))
