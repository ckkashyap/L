; demos/vidraw/model.l -- pure node/edge data + geometry.
; Side-effect free, so the connection geometry is unit-testable on its own.
;   node = (node id x y w h text)   x,y = top-left in WORLD coords
;   edge = (edge id from-id to-id)  endpoints are DERIVED, never stored

; ---- nodes ----
(de node-make (id x y w h text) (list 'node id x y w h text))
(de node-id   (n) (car (nth 1 n)))
(de node-x    (n) (car (nth 2 n)))
(de node-y    (n) (car (nth 3 n)))
(de node-w    (n) (car (nth 4 n)))
(de node-h    (n) (car (nth 5 n)))
(de node-text (n) (car (nth 6 n)))
(de node-cx (n) (+ (node-x n) (/ (node-w n) 2)))
(de node-cy (n) (+ (node-y n) (/ (node-h n) 2)))
(de node-with-pos  (n x y)  (node-make (node-id n) x y (node-w n) (node-h n) (node-text n)))
(de node-with-text (n txt)  (node-make (node-id n) (node-x n) (node-y n) (node-w n) (node-h n) txt))

; ---- edges ----
(de edge-make (id from to) (list 'edge id from to))
(de edge-id   (e) (car (nth 1 e)))
(de edge-from (e) (car (nth 2 e)))
(de edge-to   (e) (car (nth 3 e)))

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
; Returns (ax ay side); side in N E S W. World coords.
(de node-anchor (n tx ty)
  (let* ((cx (node-cx n)) (cy (node-cy n))
         (hw (/ (node-w n) 2)) (hh (/ (node-h n) 2))
         (dx (- tx cx)) (dy (- ty cy)))
    (cond
      ((and (= dx 0) (= dy 0)) (list cx (- cy hh) 'N))
      ((= dx 0) (if (> dy 0) (list cx (+ cy hh) 'S) (list cx (- cy hh) 'N)))
      ((= dy 0) (if (> dx 0) (list (+ cx hw) cy 'E) (list (- cx hw) cy 'W)))
      (T
        (if (<= (* hw (abs dy)) (* hh (abs dx)))
          (let ((ay (+ cy (/ (* dy hw) (abs dx)))))         ; crosses E/W face
            (if (> dx 0) (list (+ cx hw) ay 'E) (list (- cx hw) ay 'W)))
          (let ((ax (+ cx (/ (* dx hh) (abs dy)))))         ; crosses N/S face
            (if (> dy 0) (list ax (+ cy hh) 'S) (list ax (- cy hh) 'N))))))))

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
