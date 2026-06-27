; demos/vidraw/keys.l -- modal key dispatch (normal / box / connect).
; A single normalised token drives every branch: single-character keys become
; the actual character (honouring Shift), named keys keep their name (Tab,
; Return, Escape, Backspace, Space, arrows).

(de vd-shift-char (k)
  (cond
    ((equal k ";") ":")  ((equal k "-") "_")  ((equal k "=") "+")
    ((equal k "[") "{")  ((equal k "]") "}")  ((equal k ",") "<")
    ((equal k ".") ">")  ((equal k "/") "?")  ((equal k "`") "~")
    ((equal k "1") "!")  ((equal k "2") "@")  ((equal k "3") "#")
    ((equal k "4") "$")  ((equal k "5") "%")
    ((equal k "6") (pack (list (char 94))))
    ((equal k "7") "&")  ((equal k "8") "*")
    ((equal k "9") "(")  ((equal k "0") ")")
    ((equal k "'") (pack (list (char 34))))
    (T (upcase k))))

(de tok-of (keyname mod)
  (let ((shift (and mod (not (= (bitand mod 3) 0)))))
    (if (= (string-length keyname) 1)
      (if shift (vd-shift-char keyname) (downcase keyname))
      keyname)))

; ---- selection helpers ----
(de node-ids () (mapcar (lambda (n) (node-id n)) *nodes*))
(de id-index (ids id)
  (let ((i 0) (r 0) (l ids))
    (while l (when (= (car l) id) (setq r i)) (setq i (+ i 1)) (setq l (cdr l)))
    r))
(de cycle-sel (dir)
  (let ((ids (node-ids)))
    (when ids
      (if (null *sel*)
        (setq *sel* (car ids))
        (let ((pos (id-index ids *sel*)))
          (setq *sel* (car (nth (mod (+ pos dir) (length ids)) ids))))))))

; ---- node ops ----
(de new-node ()
  (let* ((wx (snap-val (s->wx (/ *win-w* 2)) *grid-base*))
         (wy (snap-val (s->wy (/ *win-h* 2)) *grid-base*))
         (id *next-id*))
    (setq *next-id* (+ *next-id* 1))
    (setq *nodes* (append *nodes* (list (node-make id (- wx 45) (- wy 23) 90 46 ""))))
    (setq *sel* id) (setq *edit-id* id) (setq *draft* "")
    (setq *mode* 'box) (setq *dirty* T)))

(de edit-sel ()
  (when *sel*
    (let ((n (find-node *nodes* *sel*)))
      (when n
        (setq *edit-id* *sel*) (setq *draft* (node-text n)) (setq *mode* 'box)))))

(de label-apply ()
  (let ((n (find-node *nodes* *edit-id*)))
    (when n
      (let* ((shown (if (> (string-length *draft*) 0) *draft* "M"))
             (tw (car (sdl-text-size shown)))
             (w  (max 90 (+ tw 34))))
        (setq *nodes* (replace-node *nodes*
          (node-make *edit-id* (node-x n) (node-y n) w (node-h n) *draft*)))))))

(de label-append (s) (setq *draft* (pack (list *draft* s))) (label-apply) (setq *dirty* T))
(de label-backspace ()
  (when (> (string-length *draft*) 0)
    (setq *draft* (sub *draft* 0 (- (string-length *draft*) 1)))
    (label-apply) (setq *dirty* T)))
(de commit-label ()
  (label-apply) (setq *mode* 'normal) (setq *edit-id* NIL) (setq *dirty* T))

(de delete-sel ()
  (when *sel*
    (setq *edges* (edges-without-node *edges* *sel*))
    (setq *nodes* (remove-node-by-id *nodes* *sel*))
    (setq *sel* (let ((ids (node-ids))) (if ids (car ids) NIL)))
    (setq *dirty* T)))

(de nudge-sel (dx dy)
  (when *sel*
    (let ((n (find-node *nodes* *sel*)))
      (when n
        (setq *nodes* (replace-node *nodes* (node-with-pos n (+ (node-x n) dx) (+ (node-y n) dy))))
        (setq *dirty* T)))))

; ---- connect mode ----
(de other-ids (from) (filter (lambda (i) (not (= i from))) (node-ids)))
(de connect-start ()
  (when (and *sel* (> (length *nodes*) 1))
    (let ((others (other-ids *sel*)))
      (when others
        (setq *connect-from* *sel*) (setq *connect-to* (car others)) (setq *mode* 'connect)))))
(de connect-cycle (dir)
  (let ((ids (other-ids *connect-from*)))
    (when ids
      (let ((pos (id-index ids *connect-to*)))
        (setq *connect-to* (car (nth (mod (+ pos dir) (length ids)) ids)))))))
(de connect-cancel () (setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL))
(de connect-commit ()
  (when (and *connect-from* *connect-to* (not (= *connect-from* *connect-to*)))
    (setq *edges* (append *edges* (list (edge-make *next-eid* *connect-from* *connect-to*))))
    (setq *next-eid* (+ *next-eid* 1)) (setq *dirty* T))
  (connect-cancel))

; ---- fit-all ----
(de fit-all ()
  (if (null *nodes*) (reset-view)
    (let ((minx 1000000) (miny 1000000) (maxx -1000000) (maxy -1000000))
      (mapc (lambda (n)
        (setq minx (min minx (node-x n))) (setq miny (min miny (node-y n)))
        (setq maxx (max maxx (+ (node-x n) (node-w n))))
        (setq maxy (max maxy (+ (node-y n) (node-h n))))) *nodes*)
      (let* ((bw (max 1 (- maxx minx))) (bh (max 1 (- maxy miny)))
             (zx (/ (* (- *win-w* 80) 100) bw))
             (zy (/ (* (- *win-h* 80) 100) bh))
             (z  (max 25 (min 200 (min zx zy)))))
        (setq *zoom* z)
        (setq *cam-x* (- (+ minx (/ bw 2)) (/ (* *win-w* 50) z)))
        (setq *cam-y* (- (+ miny (/ bh 2)) (/ (* *win-h* 50) z)))))))

; ---- per-mode dispatch ----
(de key-normal (k)
  (cond
    ((or (equal k "l") (equal k "Right")) (pan-screen 60 0))
    ((or (equal k "h") (equal k "Left"))  (pan-screen -60 0))
    ((or (equal k "j") (equal k "Down"))  (pan-screen 0 60))
    ((or (equal k "k") (equal k "Up"))    (pan-screen 0 -60))
    ((or (equal k "=") (equal k "+"))     (zoom-in))
    ((or (equal k "-") (equal k "_"))     (zoom-out))
    ((equal k "0") (reset-view))
    ((equal k "f") (fit-all))
    ((or (equal k "Tab") (equal k "n")) (cycle-sel 1))
    ((equal k "N") (cycle-sel -1))
    ((equal k "o") (new-node))
    ((or (equal k "i") (equal k "Return")) (edit-sel))
    ((or (equal k "d") (equal k "x")) (delete-sel))
    ((equal k "L") (nudge-sel *nudge-step* 0))
    ((equal k "H") (nudge-sel (- 0 *nudge-step*) 0))
    ((equal k "J") (nudge-sel 0 *nudge-step*))
    ((equal k "K") (nudge-sel 0 (- 0 *nudge-step*)))
    ((equal k "c") (connect-start))
    ((equal k ":") (setq *mode* 'command) (setq *cmd-buf* ""))
    ((equal k "g") (setq *grid-on* (not *grid-on*)))
    ((equal k "q") (setq *running* NIL))
    ((equal k "Escape") (setq *sel* NIL))
    (T NIL)))

(de key-box (k)
  (cond
    ((equal k "Return")    (commit-label))
    ((equal k "Escape")    (commit-label))
    ((equal k "Backspace") (label-backspace))
    ((equal k "Space")     (label-append " "))
    ((= (string-length k) 1) (label-append k))
    (T NIL)))

(de key-connect (k)
  (cond
    ((equal k "Return") (connect-commit))
    ((or (equal k "Tab") (equal k "n")) (connect-cycle 1))
    ((equal k "N") (connect-cycle -1))
    ((equal k "Escape") (connect-cancel))
    ((equal k "q") (connect-cancel))
    (T NIL)))

(de key-command (k)
  (cond
    ((equal k "Return")
       (let ((buf *cmd-buf*)) (setq *cmd-buf* "") (setq *mode* 'normal) (cmd-exec buf)))
    ((equal k "Escape")    (setq *cmd-buf* "") (setq *mode* 'normal))
    ((equal k "Backspace")
       (if (> (string-length *cmd-buf*) 0)
         (setq *cmd-buf* (sub *cmd-buf* 0 (- (string-length *cmd-buf*) 1)))
         (setq *mode* 'normal)))
    ((equal k "Space")     (setq *cmd-buf* (pack (list *cmd-buf* " "))))
    ((= (string-length k) 1) (setq *cmd-buf* (pack (list *cmd-buf* k))))
    (T NIL)))

(de handle-key (keyname mod)
  (let ((tok (tok-of keyname mod)))
    (setq *msg* "")
    (cond
      ((eq *mode* 'box)     (key-box tok))
      ((eq *mode* 'connect) (key-connect tok))
      ((eq *mode* 'command) (key-command tok))
      (T                    (key-normal tok)))))
