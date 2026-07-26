; demos/vinotes/util.l -- tiny shared helpers (namespaced vn-*), used by every
; other vinotes module and by the headless tests.

; 0-based element access / functional set on a proper list.
(de vn-nth (lst n) (if (= n 0) (car lst) (vn-nth (cdr lst) (1- n))))
(de vn-set (lst n v)
  (if (= n 0) (cons v (cdr lst)) (cons (car lst) (vn-set (cdr lst) (1- n) v))))

; a fresh list of n copies of v
(de vn-make (n v) (if (<= n 0) NIL (cons v (vn-make (1- n) v))))

; clamp x into [lo, hi]
(de vn-clamp (x lo hi) (cond ((< x lo) lo) ((> x hi) hi) (T x)))

; find the (tag ...) sub-list inside a form, like vidraw's `tagged`
(de vn-tagged (lst tag)
  (cond ((null lst) NIL)
        ((and (pair (car lst)) (eq (car (car lst)) tag)) (car lst))
        (T (vn-tagged (cdr lst) tag))))

; parse a base-10 integer from a string ("16" -> 16)
(de vn-int (s) (read-from-string s))

; does a string end in ".wav" (case-insensitive)?
(de ends-with-wav (s)
  (let ((n (string-length s)))
    (and (>= n 4) (equal (downcase (sub s (- n 4) 4)) ".wav"))))

; first ".wav" argument in a list of strings, or NIL
(de find-wav-arg (lst)
  (cond ((null lst) NIL)
        ((ends-with-wav (car lst)) (car lst))
        (T (find-wav-arg (cdr lst)))))
