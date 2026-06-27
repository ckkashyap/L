(load "lib/string.l")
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

(println (pack (list "PASS=" (str *pass*) " FAIL=" (str *fail*))))
