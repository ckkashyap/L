; demos/vidraw/seq.l -- sequence-diagram model + derived geometry.
; Side-effect free (no sdl-*), so the layout is unit-testable headless, exactly
; like model.l. The whole point: a participant's screen column and a message's
; screen row are DERIVED from (order, seq) every frame -- so a message can never
; drift off its lifeline. That is the free-canvas "endpoints stay glued"
; guarantee, rotated onto the time axis.
;
;   participant = (actor id order label kind)   kind: object | actor
;   message     = (msg id seq from to text kind)  kind: sync | async | reply
;                 a self-message is simply from == to.
; orders (0..n-1) and seqs (0..m-1) are kept CONTIGUOUS, so navigation is
; order+/-1 and time reorders are neighbour swaps.

(de clampi (v lo hi) (max lo (min hi v)))

; ---- participants ----
(de actor-make (id order label kind) (list 'actor id order label kind))
(de actor-id    (a) (car (nth 1 a)))
(de actor-order (a) (car (nth 2 a)))
(de actor-label (a) (car (nth 3 a)))
(de actor-kind  (a) (let ((k (car (nth 4 a)))) (if k k 'object)))
(de actor-with-order (a o)  (actor-make (actor-id a) o (actor-label a) (actor-kind a)))
(de actor-with-label (a l)  (actor-make (actor-id a) (actor-order a) l (actor-kind a)))
(de actor-with-kind  (a k)  (actor-make (actor-id a) (actor-order a) (actor-label a) k))

; ---- messages ----
(de msg-make (id seq from to text kind) (list 'msg id seq from to text kind))
(de msg-id   (m) (car (nth 1 m)))
(de msg-seq  (m) (car (nth 2 m)))
(de msg-from (m) (car (nth 3 m)))
(de msg-to   (m) (car (nth 4 m)))
(de msg-text (m) (let ((x (nth 5 m))) (if x (car x) "")))
(de msg-kind (m) (let ((x (nth 6 m))) (if (and x (car x)) (car x) 'sync)))
(de msg-self? (m) (= (msg-from m) (msg-to m)))
(de msg-with-seq  (m s) (msg-make (msg-id m) s (msg-from m) (msg-to m) (msg-text m) (msg-kind m)))
(de msg-with-text (m t) (msg-make (msg-id m) (msg-seq m) (msg-from m) (msg-to m) t (msg-kind m)))
(de msg-with-kind (m k) (msg-make (msg-id m) (msg-seq m) (msg-from m) (msg-to m) (msg-text m) k))

; ---- lookups ----
(de find-actor (lst id)
  (cond ((null lst) NIL)
        ((= (actor-id (car lst)) id) (car lst))
        (T (find-actor (cdr lst) id))))
(de find-actor-by-order (o)
  (let ((r NIL) (l *participants*))
    (while l (when (= (actor-order (car l)) o) (setq r (car l))) (setq l (cdr l))) r))
(de replace-actor (lst a)
  (mapcar (lambda (x) (if (= (actor-id x) (actor-id a)) a x)) lst))
(de remove-actor-by-id (lst id)
  (filter (lambda (x) (not (= (actor-id x) id))) lst))

(de find-msg (lst id)
  (cond ((null lst) NIL)
        ((= (msg-id (car lst)) id) (car lst))
        (T (find-msg (cdr lst) id))))
(de find-msg-by-seq (s)
  (let ((r NIL) (l *messages*))
    (while l (when (= (msg-seq (car l)) s) (setq r (car l))) (setq l (cdr l))) r))
(de replace-msg (lst m)
  (mapcar (lambda (x) (if (= (msg-id x) (msg-id m)) m x)) lst))
(de remove-msg-by-id (lst id)
  (filter (lambda (x) (not (= (msg-id x) id))) lst))
(de msgs-without-actor (lst id)
  (filter (lambda (m) (and (not (= (msg-from m) id)) (not (= (msg-to m) id)))) lst))

; ---- extents (return -1 when empty so the first insert lands at 0) ----
(de max-order () (let ((m -1)) (mapc (lambda (a) (setq m (max m (actor-order a)))) *participants*) m))
(de max-seq   () (let ((m -1)) (mapc (lambda (x) (setq m (max m (msg-seq x)))) *messages*) m))
(de max-actor-id (lst) (let ((m 0)) (mapc (lambda (x) (setq m (max m (actor-id x)))) lst) m))
(de max-msg-id   (lst) (let ((m 0)) (mapc (lambda (x) (setq m (max m (msg-id x)))) lst) m))

; ---- keep orders/seqs contiguous after deletes ----
(de actor-rank (a lst) (let ((r 0)) (mapc (lambda (b) (when (< (actor-order b) (actor-order a)) (setq r (+ r 1)))) lst) r))
(de renumber-actors ()
  (let ((cur *participants*))
    (setq *participants* (mapcar (lambda (a) (actor-with-order a (actor-rank a cur))) cur))))
(de msg-rank (m lst) (let ((r 0)) (mapc (lambda (b) (when (< (msg-seq b) (msg-seq m)) (setq r (+ r 1)))) lst) r))
(de renumber-msgs ()
  (let ((cur *messages*))
    (setq *messages* (mapcar (lambda (m) (msg-with-seq m (msg-rank m cur))) cur))))

; ---- derived geometry (world coords) ----
; A lifeline's x is fixed by its column order; a message's y is fixed by its
; time index. Both are pure functions of the model -> always aligned.
(de life-x (order) (+ *seq-x0* (* order *seq-colgap*)))
(de msg-y  (seq)   (+ *seq-top* *seq-headh* *seq-gap* (* seq *seq-rowgap*)))
(de actor-head-x (a) (- (life-x (actor-order a)) (/ *seq-headw* 2)))
(de actor-head-y (a) *seq-top*)
(de seq-life-bottom ()
  (if *messages* (+ (msg-y (max-seq)) *seq-tail*)
    (+ *seq-top* *seq-headh* *seq-gap* *seq-tail*)))

; message endpoints -> (from-x to-x y) in world coords, derived fresh from the
; participants' current columns. Returns NIL if either endpoint is missing.
(de msg-endpoints (m)
  (let ((fa (find-actor *participants* (msg-from m)))
        (ta (find-actor *participants* (msg-to m))))
    (if (and fa ta)
      (list (life-x (actor-order fa)) (life-x (actor-order ta)) (msg-y (msg-seq m)))
      NIL)))

; centre the viewport on a message (used by '/' jump).
(de center-on-msg (m)
  (let ((ep (msg-endpoints m)))
    (when ep
      (setq *cam-x* (- (/ (+ (car ep) (cadr ep)) 2) (/ (* *win-w* 50) *zoom*)))
      (setq *cam-y* (- (caddr ep) (/ (* *win-h* 50) *zoom*))))))

; centre the viewport on a participant column.
(de center-on-actor (a)
  (setq *cam-x* (- (life-x (actor-order a)) (/ (* *win-w* 50) *zoom*)))
  (setq *cam-y* (- (+ *seq-top* (/ *seq-headh* 2)) (/ (* *win-h* 50) *zoom*))))

; parse a sequence search buffer into (kind . number-string). A leading 'p'
; forces participant, 'm' forces message; otherwise kind is 'default.
(de seq-search-parse (buf)
  (let ((c (if (> (string-length buf) 0) (sub buf 0 1) "")))
    (cond ((equal c "p") (cons 'actor   (sub buf 1 (string-length buf))))
          ((equal c "m") (cons 'message (sub buf 1 (string-length buf))))
          (T             (cons 'default buf)))))

; next element after x in a ring (wraps); used to cycle message kinds.
(de next-in (lst x) (next-in2 lst lst x))
(de next-in2 (head lst x)
  (cond ((null lst) (car head))
        ((and (eq (car lst) x) (cdr lst)) (car (cdr lst)))
        ((eq (car lst) x) (car head))
        (T (next-in2 head (cdr lst) x))))
