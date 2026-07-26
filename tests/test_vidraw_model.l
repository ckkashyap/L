(load "lib/string.l")
(load "demos/vidraw/theme.l")
(load "demos/vidraw/camera.l")
(load "demos/vidraw/model.l")

(setq *pass* 0)
(setq *fail* 0)
(de check (name ok)
  (if ok (setq *pass* (+ *pass* 1))
    (prog (setq *fail* (+ *fail* 1)) (println (pack (list "FAIL: " name))))))

; point p lies on node n's border (inclusive box + on one of the 4 edges)
(de on-border? (n p)
  (let ((x (node-x n)) (y (node-y n)) (w (node-w n)) (h (node-h n))
        (px (pt-x p)) (py (pt-y p)))
    (and (>= px x) (<= px (+ x w)) (>= py y) (<= py (+ y h))
         (or (= px x) (= px (+ x w)) (= py y) (= py (+ y h))))))

(de check-edge (tag a b)
  (let* ((nodes (list a b))
         (e (edge-make 1 (node-id a) (node-id b)))
         (eps (edge-endpoints nodes e)))
    (check (pack (list tag " endpoints-exist")) (not (null eps)))
    (when eps
      (check (pack (list tag " A-on-border")) (on-border? a (car eps)))
      (check (pack (list tag " B-on-border")) (on-border? b (cadr eps))))))

; even dims so /2 is exact
(setq A (node-make 1 -120 -40 120 60 "A"))
(setq B (node-make 2 200 -40 120 60 "B"))     ; B to the east
(check-edge "east" A B)
(check "east side E" (eq (pt-side (node-anchor A (node-cx B) (node-cy B))) 'E))

(setq B (node-make 2 -120 200 120 60 "B"))     ; B to the south
(check-edge "south" A B)
(check "south side S" (eq (pt-side (node-anchor A (node-cx B) (node-cy B))) 'S))

(setq B (node-make 2 -400 -40 120 60 "B"))     ; B to the west
(check-edge "west" A B)
(check "west side W" (eq (pt-side (node-anchor A (node-cx B) (node-cy B))) 'W))

(setq B (node-make 2 -120 -300 120 60 "B"))    ; B to the north
(check-edge "north" A B)

; move B around; endpoints must remain glued after every move
(setq B (node-make 2 300 220 120 60 "B"))
(check-edge "moved-diag" A B)
(setq B (node-make 2 -500 -360 120 60 "B"))
(check-edge "moved-nw" A B)

; deleting a node removes its edges
(let* ((nodes (list A B))
       (edges (list (edge-make 1 1 2) (edge-make 2 2 1)))
       (e2 (edges-without-node edges 2)))
  (check "edges-removed" (= (length e2) 0)))

; replace-node keeps identity
(let* ((nodes (list A B))
       (A2 (node-with-pos A 5 7))
       (nodes2 (replace-node nodes A2)))
  (check "replace x" (= (node-x (find-node nodes2 1)) 5))
  (check "replace y" (= (node-y (find-node nodes2 1)) 7)))

; ---- shapes: default, setters preserve geometry, and shape-aware anchoring ----
(check "shape-default-rect" (eq (node-shape A) 'rect))
(setq D (node-with-shape A 'diamond))
(check "with-shape"           (eq (node-shape D) 'diamond))
(check "with-pos-keeps-shape" (eq (node-shape (node-with-pos D 5 7)) 'diamond))
(check "with-text-keeps-shape"(eq (node-shape (node-with-text D "z")) 'diamond))
(check "with-pos-x"           (= (node-x (node-with-pos D 5 7)) 5))
; diamond anchor lands on the rhombus border:  |dx|*hh + |dy|*hw ~ hw*hh
(let* ((p (node-anchor D 200 200))
       (adx (abs (- (pt-x p) (node-cx D)))) (ady (abs (- (pt-y p) (node-cy D))))
       (s (+ (* adx 30) (* ady 60))))
  (check "diamond-on-border" (and (>= s (- 1800 200)) (<= s (+ 1800 200)))))
; ellipse anchor lands on the ellipse:  adx^2*hh^2 + ady^2*hw^2 ~ hw^2*hh^2
(setq Ee (node-with-shape A 'ellipse))
(let* ((p (node-anchor Ee 200 200))
       (adx (abs (- (pt-x p) (node-cx Ee)))) (ady (abs (- (pt-y p) (node-cy Ee))))
       (s (+ (* (* adx adx) 900) (* (* ady ady) 3600))))
  (check "ellipse-on-border" (and (>= s (- 3240000 360000)) (<= s (+ 3240000 360000)))))

; ---- edges: labels are optional, round-trip through the accessors ----
(check "edge-default-empty" (equal (edge-text (edge-make 1 1 2)) ""))
(check "edge-make-text"     (equal (edge-text (edge-make-text 1 1 2 "yes")) "yes"))
(check "edge-with-text"     (equal (edge-text (edge-with-text (edge-make 5 1 2) "no")) "no"))
(check "edge-with-text-id"  (= (edge-id (edge-with-text (edge-make 5 1 2) "no")) 5))
(check "edge-legacy-empty"  (equal (edge-text (list 'edge 9 1 2)) ""))  ; old 4-field edge
(let ((es (list (edge-make 1 1 2) (edge-make 2 2 3))))
  (check "find-edge"         (= (edge-id (find-edge es 2)) 2))
  (check "find-edge-between" (= (edge-id (find-edge-between es 2 3)) 2))
  (check "find-edge-between-dir" (null (find-edge-between es 3 2)))    ; direction matters
  (let ((es2 (replace-edge es (edge-with-text (find-edge es 1) "hi"))))
    (check "replace-edge" (equal (edge-text (find-edge es2 1)) "hi"))))

(if (= *fail* 0)
  (println "ALL TESTS PASSED")
  (prog (println (pack (list "FAILED " (str *fail*) " of " (str (+ *pass* *fail*))))) (quit 1)))
