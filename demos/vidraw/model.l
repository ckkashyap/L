; demos/vidraw/model.l -- pure node/edge data + geometry.
; Side-effect free, so the connection geometry is unit-testable on its own.
;   node = (node id x y w h text shape)   x,y = top-left in WORLD coords
;   shape in: rect diamond ellipse parallelogram cylinder  (defaults rect)
;   edge = (edge id from-id to-id)  endpoints are DERIVED, never stored

; ---- nodes ----
(de node-make (id x y w h text) (list 'node id x y w h text 'rect))
(de node-make-shape (id x y w h text shape) (list 'node id x y w h text shape))
(de node-id   (n) (car (nth 1 n)))
(de node-x    (n) (car (nth 2 n)))
(de node-y    (n) (car (nth 3 n)))
(de node-w    (n) (car (nth 4 n)))
(de node-h    (n) (car (nth 5 n)))
(de node-text (n) (car (nth 6 n)))
(de node-shape (n) (let ((s (car (nth 7 n)))) (if s s 'rect)))  ; old 6-field nodes -> rect
(de node-cx (n) (+ (node-x n) (/ (node-w n) 2)))
(de node-cy (n) (+ (node-y n) (/ (node-h n) 2)))
(de node-with-pos  (n x y)  (node-make-shape (node-id n) x y (node-w n) (node-h n) (node-text n) (node-shape n)))
(de node-with-text (n txt)  (node-make-shape (node-id n) (node-x n) (node-y n) (node-w n) (node-h n) txt (node-shape n)))
(de node-with-shape (n sh)  (node-make-shape (node-id n) (node-x n) (node-y n) (node-w n) (node-h n) (node-text n) sh))
(de node-with-size (n w h)  (node-make-shape (node-id n) (node-x n) (node-y n) w h (node-text n) (node-shape n)))

; ---- edges ----
; edge = (edge id from to text)   text is optional; old 4-field edges -> "".
(de edge-make (id from to) (list 'edge id from to ""))
(de edge-make-text (id from to text) (list 'edge id from to text))
(de edge-id   (e) (car (nth 1 e)))
(de edge-from (e) (car (nth 2 e)))
(de edge-to   (e) (car (nth 3 e)))
(de edge-text (e) (let ((x (nth 4 e))) (if x (car x) "")))
(de edge-with-text (e txt) (list 'edge (edge-id e) (edge-from e) (edge-to e) txt))
(de find-edge (edges id)
  (cond ((null edges) NIL)
        ((= (edge-id (car edges)) id) (car edges))
        (T (find-edge (cdr edges) id))))
(de replace-edge (edges e)
  (mapcar (lambda (x) (if (= (edge-id x) (edge-id e)) e x)) edges))
(de find-edge-between (edges from to)   ; first edge from->to (exact direction)
  (cond ((null edges) NIL)
        ((and (= (edge-from (car edges)) from) (= (edge-to (car edges)) to)) (car edges))
        (T (find-edge-between (cdr edges) from to))))

; ---- list helpers ----
(de find-node (nodes id)
  (cond ((null nodes) NIL)
        ((= (node-id (car nodes)) id) (car nodes))
        (T (find-node (cdr nodes) id))))
(de replace-node (nodes n)
  (mapcar (lambda (x) (if (= (node-id x) (node-id n)) n x)) nodes))
(de remove-node-by-id (nodes id)
  (filter (lambda (x) (not (= (node-id x) id))) nodes))
(de edges-without-node (edges id)
  (filter (lambda (e) (and (not (= (edge-from e) id)) (not (= (edge-to e) id)))) edges))

; ---- a point is (x y side) ----
(de pt-x (p) (car p))
(de pt-y (p) (cadr p))
(de pt-side (p) (caddr p))

; ---- anchor: where a connector heading to (tx,ty) touches node n's border ----
; Returns (ax ay side); side in N E S W. World coords. Dispatches on the node's
; shape so connectors land on the actual silhouette (not just the bounding box).
(de anchor-side (hw hh dx dy)            ; dominant face for arrowhead orientation
  (if (<= (* hw (abs dy)) (* hh (abs dx)))
    (if (> dx 0) 'E 'W)
    (if (> dy 0) 'S 'N)))

(de anchor-rect (cx cy hw hh dx dy)      ; ray exits an axis-aligned box
  (cond
    ((= dx 0) (if (> dy 0) (list cx (+ cy hh) 'S) (list cx (- cy hh) 'N)))
    ((= dy 0) (if (> dx 0) (list (+ cx hw) cy 'E) (list (- cx hw) cy 'W)))
    (T
      (if (<= (* hw (abs dy)) (* hh (abs dx)))
        (let ((ay (+ cy (/ (* dy hw) (abs dx)))))         ; crosses E/W face
          (if (> dx 0) (list (+ cx hw) ay 'E) (list (- cx hw) ay 'W)))
        (let ((ax (+ cx (/ (* dx hh) (abs dy)))))         ; crosses N/S face
          (if (> dy 0) (list ax (+ cy hh) 'S) (list ax (- cy hh) 'N)))))))

(de anchor-diamond (cx cy hw hh dx dy)   ; ray exits |x|/hw + |y|/hh = 1
  (let ((denom (+ (* hh (abs dx)) (* hw (abs dy)))) (k (* hw hh)))
    (if (= denom 0) (list cx (- cy hh) 'N)
      (list (+ cx (/ (* dx k) denom)) (+ cy (/ (* dy k) denom))
            (anchor-side hw hh dx dy)))))

(de anchor-ellipse (cx cy hw hh dx dy)   ; ray exits (x/hw)^2 + (y/hh)^2 = 1
  (let ((denom (isqrt (+ (* (* dx dx) (* hh hh)) (* (* dy dy) (* hw hw))))) (k (* hw hh)))
    (if (= denom 0) (list cx (- cy hh) 'N)
      (list (+ cx (/ (* dx k) denom)) (+ cy (/ (* dy k) denom))
            (anchor-side hw hh dx dy)))))

(de node-anchor (n tx ty)
  (let* ((cx (node-cx n)) (cy (node-cy n))
         (hw (/ (node-w n) 2)) (hh (/ (node-h n) 2))
         (dx (- tx cx)) (dy (- ty cy)) (shape (node-shape n)))
    (cond
      ((and (= dx 0) (= dy 0)) (list cx (- cy hh) 'N))
      ((eq shape 'diamond) (anchor-diamond cx cy hw hh dx dy))
      ((eq shape 'ellipse) (anchor-ellipse cx cy hw hh dx dy))
      (T (anchor-rect cx cy hw hh dx dy)))))

; Endpoints derived fresh from current node geometry => always attached.
; Returns (pa pb) or NIL.
(de edge-endpoints (nodes e)
  (let ((a (find-node nodes (edge-from e)))
        (b (find-node nodes (edge-to e))))
    (if (and a b)
      (list (node-anchor a (node-cx b) (node-cy b))
            (node-anchor b (node-cx a) (node-cy a)))
      NIL)))

(de tagged (lst tag)
  (cond ((null lst) NIL)
        ((and (pair (car lst)) (eq (car (car lst)) tag)) (car lst))
        (T (tagged (cdr lst) tag))))
