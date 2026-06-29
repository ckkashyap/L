; demos/vidraw/camera.l -- world<->screen transform, pan, zoom, snap.
; *cam-x*/*cam-y* = world coordinate shown at screen (0,0).
; *zoom* = integer percent (100 = 1:1).

(de floordiv (a b)                       ; floor division (b > 0)
  (let* ((q (/ a b)) (r (- a (* q b))))
    (if (and (not (= r 0)) (< a 0)) (- q 1) q)))

(de snap-val (v base) (* base (floordiv (+ v (/ base 2)) base)))

(de w->sx (wx) (/ (* (- wx *cam-x*) *zoom*) 100))
(de w->sy (wy) (/ (* (- wy *cam-y*) *zoom*) 100))
(de s->wx (sx) (+ *cam-x* (/ (* sx 100) *zoom*)))
(de s->wy (sy) (+ *cam-y* (/ (* sy 100) *zoom*)))
(de wlen->s (l) (/ (* l *zoom*) 100))
(de slen->w (l) (/ (* l 100) *zoom*))

(de pan-screen (sdx sdy)
  (setq *cam-x* (+ *cam-x* (slen->w sdx)))
  (setq *cam-y* (+ *cam-y* (slen->w sdy))))

; Zoom to an absolute percent, keeping the world point under the screen centre fixed.
(de zoom-to (nz)
  (let ((nz (max 25 (min 400 nz)))
        (hw (/ *win-w* 2)) (hh (/ *win-h* 2)))
    (setq *cam-x* (- (+ *cam-x* (/ (* hw 100) *zoom*)) (/ (* hw 100) nz)))
    (setq *cam-y* (- (+ *cam-y* (/ (* hh 100) *zoom*)) (/ (* hh 100) nz)))
    (setq *zoom* nz)))

(de zoom-in  () (zoom-to (/ (* *zoom* 5) 4)))
(de zoom-out () (zoom-to (/ (* *zoom* 4) 5)))
(de reset-view () (setq *zoom* 100) (setq *cam-x* -200) (setq *cam-y* -150))

; centre the viewport on node `id`, keeping the current zoom.
(de center-on-node (id)
  (let ((n (find-node *nodes* id)))
    (when n
      (setq *cam-x* (- (node-cx n) (/ (* *win-w* 50) *zoom*)))
      (setq *cam-y* (- (node-cy n) (/ (* *win-h* 50) *zoom*))))))

; integer square root (Newton) -- keeps arrowhead/normalisation math integer-only.
(de isqrt (n)
  (if (<= n 0) 0
    (let ((x n) (y (/ (+ n 1) 2)))
      (while (< y x) (setq x y) (setq y (/ (+ x (/ n x)) 2)))
      x)))
