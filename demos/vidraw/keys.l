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

; nearest node toward (axis,dir) from node ref-id; skips ref-id and skip-id.
; axis = 'x or 'y ; dir = +1 (right/down) or -1 (left/up). Perpendicular offset
; is penalised 3x so the most-aligned nearest node wins. Returns an id or NIL.
(de dir-pick (ref-id skip-id axis dir)
  (let ((ref (find-node *nodes* ref-id)) (result NIL))
    (when ref
      (let ((rx (node-cx ref)) (ry (node-cy ref)) (best NIL) (bestcost 0))
        (mapc (lambda (n)
          (let ((nid (node-id n)))
            (when (and (not (= nid ref-id)) (not (and skip-id (= nid skip-id))))
              (let* ((dx (- (node-cx n) rx)) (dy (- (node-cy n) ry))
                     (prim (if (eq axis 'x) dx dy))
                     (perp (if (eq axis 'x) dy dx)))
                (when (if (> dir 0) (> prim 0) (< prim 0))
                  (let ((cost (+ (abs prim) (* 3 (abs perp)))))
                    (when (or (null best) (< cost bestcost))
                      (setq best nid) (setq bestcost cost))))))))
          *nodes*)
        (setq result best)))
    result))
; hjkl selection navigation: move *sel* to the next node in a direction.
(de sel-nav (axis dir)
  (when *sel* (let ((s (dir-pick *sel* NIL axis dir))) (when s (setq *sel* s)))))

; ---- node ops ----
(de add-node-at (cx cy w h shape)
  (let ((id *next-id*))
    (setq *next-id* (+ *next-id* 1))
    (setq *nodes* (append *nodes* (list (node-make-shape id (- cx (/ w 2)) (- cy (/ h 2)) w h "" shape))))
    (setq *sel* id) (setq *edit-id* id) (setq *edit-kind* 'node) (setq *draft* "")
    (setq *mode* 'box) (setq *dirty* T)))
(de new-node ()
  (add-node-at (snap-val (s->wx (/ *win-w* 2)) *grid-base*)
               (snap-val (s->wy (/ *win-h* 2)) *grid-base*) 90 46 'rect))
; create a sibling adjacent to the selection (or a centred node if nothing is
; selected): a=left  A=right  o=below  O=above. The new node inherits the source
; size AND shape, and aligns on the perpendicular axis, *node-gap* between borders.
(de new-node-dir (dir)
  (let ((s (and *sel* (find-node *nodes* *sel*))))
    (if (null s)
      (new-node)
      (let ((w (node-w s)) (h (node-h s)) (cx (node-cx s)) (cy (node-cy s)) (sh (node-shape s)))
        (cond
          ((eq dir 'left)  (add-node-at (- cx (+ w *node-gap*)) cy w h sh))
          ((eq dir 'right) (add-node-at (+ cx (+ w *node-gap*)) cy w h sh))
          ((eq dir 'up)    (add-node-at cx (- cy (+ h *node-gap*)) w h sh))
          ((eq dir 'down)  (add-node-at cx (+ cy (+ h *node-gap*)) w h sh)))))))

(de edit-sel ()
  (when *sel*
    (let ((n (find-node *nodes* *sel*)))
      (when n
        (setq *edit-kind* 'node) (setq *edit-id* *sel*) (setq *draft* (node-text n)) (setq *mode* 'box)))))

; ---- label editing: works on a node (resizes to fit) or an edge (free text) ----
(de node-label-apply ()
  (let ((n (find-node *nodes* *edit-id*)))
    (when n
      (let* ((shown (if (> (string-length *draft*) 0) *draft* "M"))
             (tw (car (sdl-text-size shown)))
             (w  (max 90 (+ tw 34))))
        (setq *nodes* (replace-node *nodes*
          (node-make-shape *edit-id* (node-x n) (node-y n) w (node-h n) *draft* (node-shape n))))))))
(de edge-label-apply ()
  (let ((e (find-edge *edges* *edit-id*)))
    (when e (setq *edges* (replace-edge *edges* (edge-with-text e *draft*))))))
(de actor-label-apply ()
  (let ((a (find-actor *participants* *edit-id*)))
    (when a (setq *participants* (replace-actor *participants* (actor-with-label a *draft*))))))
(de message-label-apply ()
  (let ((m (find-msg *messages* *edit-id*)))
    (when m (setq *messages* (replace-msg *messages* (msg-with-text m *draft*))))))
(de label-apply ()
  (cond ((eq *edit-kind* 'edge)    (edge-label-apply))
        ((eq *edit-kind* 'actor)   (actor-label-apply))
        ((eq *edit-kind* 'message) (message-label-apply))
        (T                         (node-label-apply))))

(de label-append (s) (setq *draft* (pack (list *draft* s))) (label-apply) (setq *dirty* T))
(de label-backspace ()
  (when (> (string-length *draft*) 0)
    (setq *draft* (sub *draft* 0 (- (string-length *draft*) 1)))
    (label-apply) (setq *dirty* T)))
(de commit-label ()
  (label-apply) (setq *mode* 'normal) (setq *edit-id* NIL) (setq *edit-kind* 'node) (setq *dirty* T))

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

; ---- shape + size ----
(de set-shape (sh)
  (when *sel*
    (let ((n (find-node *nodes* *sel*)))
      (when n
        (setq *nodes* (replace-node *nodes* (node-with-shape n sh)))
        (setq *dirty* T)))))
(de enter-size () (when *sel* (setq *mode* 'size)))
; resize the selection keeping its centre fixed; clamp to minimums, keep shape.
(de resize-sel (dw dh)
  (when *sel*
    (let ((n (find-node *nodes* *sel*)))
      (when n
        (let* ((cx (node-cx n)) (cy (node-cy n))
               (w (max *min-w* (+ (node-w n) dw)))
               (h (max *min-h* (+ (node-h n) dh)))
               (nx (- cx (/ w 2))) (ny (- cy (/ h 2))))
          (setq *nodes* (replace-node *nodes*
            (node-make-shape (node-id n) nx ny w h (node-text n) (node-shape n))))
          (setq *dirty* T))))))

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
; Step the connect target to the next node toward (axis,dir) from the current
; target, so repeated presses keep advancing (h h h walks leftward, etc.).
; The source node is skipped; no-op at the edge. Tab still cycles through all.
(de connect-nav (axis dir)
  (let ((to (dir-pick *connect-to* *connect-from* axis dir)))
    (when to (setq *connect-to* to))))
(de connect-cancel () (setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL))
; enter box mode to type an edge's label (reached right after linking).
(de begin-edit-edge (eid)
  (setq *connect-from* NIL) (setq *connect-to* NIL)
  (setq *edit-kind* 'edge) (setq *edit-id* eid)
  (setq *draft* (edge-text (find-edge *edges* eid)))
  (setq *mode* 'box))
; Link from->to, then immediately edit the connector's label. Re-linking an
; existing from->to pair just re-opens its label (no duplicate edge).
(de connect-commit ()
  (if (and *connect-from* *connect-to* (not (= *connect-from* *connect-to*)))
    (let ((existing (find-edge-between *edges* *connect-from* *connect-to*)))
      (if existing
        (begin-edit-edge (edge-id existing))
        (let ((eid *next-eid*))
          (setq *edges* (append *edges* (list (edge-make eid *connect-from* *connect-to*))))
          (setq *next-eid* (+ *next-eid* 1)) (setq *dirty* T)
          (begin-edit-edge eid))))
    (connect-cancel)))

; ---- fit-all ----
; frame a world-space bounding box (minx,miny)-(maxx,maxy) in the viewport.
(de fit-bounds (minx miny maxx maxy)
  (let* ((bw (max 1 (- maxx minx))) (bh (max 1 (- maxy miny)))
         (zx (/ (* (- *win-w* 80) 100) bw))
         (zy (/ (* (- *win-h* 80) 100) bh))
         (z  (max 25 (min 200 (min zx zy)))))
    (setq *zoom* z)
    (setq *cam-x* (- (+ minx (/ bw 2)) (/ (* *win-w* 50) z)))
    (setq *cam-y* (- (+ miny (/ bh 2)) (/ (* *win-h* 50) z)))))

(de fit-all ()
  (if (null *nodes*) (reset-view)
    (let ((minx 1000000) (miny 1000000) (maxx -1000000) (maxy -1000000))
      (mapc (lambda (n)
        (setq minx (min minx (node-x n))) (setq miny (min miny (node-y n)))
        (setq maxx (max maxx (+ (node-x n) (node-w n))))
        (setq maxy (max maxy (+ (node-y n) (node-h n))))) *nodes*)
      (fit-bounds minx miny maxx maxy))))

; =====================================================================
; SEQUENCE DIAGRAMS -- participants (columns) + time-ordered messages.
; All pure state edits (no sdl-*), so headless-testable like the free ops.
; =====================================================================
(de seq-fit ()
  (if (null *participants*) (reset-view)
    (let ((maxo (max-order)))
      (fit-bounds (- (life-x 0) (/ *seq-headw* 2)) *seq-top*
                  (+ (life-x maxo) (/ *seq-headw* 2)) (seq-life-bottom)))))
(de seq-enter ()
  (setq *doc* 'sequence) (setq *mode* 'normal)
  (setq *sel-kind* 'actor)
  (setq *sel* (if *participants* (actor-id (car *participants*)) NIL))
  (seq-fit) (setq *msg* "sequence -- p add  m message  t type  HJKL reorder  / find"))
(de free-enter ()
  (setq *doc* 'free) (setq *mode* 'normal)
  (setq *sel* (if *nodes* (node-id (car *nodes*)) NIL))
  (setq *msg* "free canvas"))

; ---- sequence selection: h/l walk participant columns, j/k walk messages ----
(de actor-cur-order ()
  (let ((a (and (eq *sel-kind* 'actor) *sel* (find-actor *participants* *sel*))))
    (if a (actor-order a) 0)))
(de msg-cur-seq ()
  (let ((m (and (eq *sel-kind* 'message) *sel* (find-msg *messages* *sel*))))
    (if m (msg-seq m) -1)))
(de seq-sel-actor (dir)
  (when *participants*
    (let ((a (find-actor-by-order (clampi (+ (actor-cur-order) dir) 0 (max-order)))))
      (when a (setq *sel-kind* 'actor) (setq *sel* (actor-id a))))))
(de seq-sel-msg (dir)
  (when *messages*
    (let ((m (find-msg-by-seq (clampi (+ (msg-cur-seq) dir) 0 (max-seq)))))
      (when m (setq *sel-kind* 'message) (setq *sel* (msg-id m))))))
(de seq-nav (axis dir) (if (eq axis 'x) (seq-sel-actor dir) (seq-sel-msg dir)))

; ---- participant ops ----
(de add-actor ()
  (let ((id *next-aid*))
    (setq *next-aid* (+ *next-aid* 1))
    (setq *participants* (append *participants* (list (actor-make id (+ 1 (max-order)) "" 'object))))
    (setq *sel-kind* 'actor) (setq *sel* id)
    (setq *edit-kind* 'actor) (setq *edit-id* id) (setq *draft* "")
    (setq *mode* 'box) (setq *dirty* T)))
; swap the selected participant's column with a neighbour (H=left, L=right).
(de move-actor (dir)
  (when (and *sel* (eq *sel-kind* 'actor))
    (let* ((a (find-actor *participants* *sel*)) (o (actor-order a)) (no (+ o dir)))
      (when (and (>= no 0) (<= no (max-order)))
        (let ((b (find-actor-by-order no)))
          (setq *participants* (replace-actor *participants* (actor-with-order a no)))
          (setq *participants* (replace-actor *participants* (actor-with-order b o)))
          (setq *dirty* T))))))

; ---- message target picking (mtarget mode), mirrors connect ----
; origin of a new message = the selected participant, or (if a message is
; selected) that message's sender, else the first participant.
(de seq-origin-id ()
  (cond ((and (eq *sel-kind* 'actor) *sel*) *sel*)
        ((and (eq *sel-kind* 'message) *sel* (find-msg *messages* *sel*))
           (msg-from (find-msg *messages* *sel*)))
        (T (actor-id (car *participants*)))))
(de msg-start ()
  (when *participants*
    (let* ((from (seq-origin-id))
           (fo (actor-order (find-actor *participants* from)))
           (ta (find-actor-by-order (if (< fo (max-order)) (+ fo 1) fo))))
      (setq *msg-from* from) (setq *msg-to* (actor-id ta)) (setq *mode* 'mtarget))))
(de mtarget-nav (dir)                     ; move the TARGET (to) endpoint
  (let* ((o (actor-order (find-actor *participants* *msg-to*)))
         (nt (find-actor-by-order (clampi (+ o dir) 0 (max-order)))))
    (when nt (setq *msg-to* (actor-id nt)))))
(de mtarget-nav-from (dir)                ; move the ORIGIN (from) endpoint
  (let* ((o (actor-order (find-actor *participants* *msg-from*)))
         (nt (find-actor-by-order (clampi (+ o dir) 0 (max-order)))))
    (when nt (setq *msg-from* (actor-id nt)))))
(de msg-cancel () (setq *mode* 'normal) (setq *msg-from* NIL) (setq *msg-to* NIL))
; commit the pending message at the bottom of the timeline, then edit its label.
; from == to is allowed -> a self-message.
(de msg-commit ()
  (if (and *msg-from* *msg-to*)
    (let ((id *next-mid*) (s (+ 1 (max-seq))))
      (setq *messages* (append *messages* (list (msg-make id s *msg-from* *msg-to* "" 'sync))))
      (setq *next-mid* (+ *next-mid* 1)) (setq *dirty* T)
      (setq *msg-from* NIL) (setq *msg-to* NIL)
      (setq *sel-kind* 'message) (setq *sel* id)
      (setq *edit-kind* 'message) (setq *edit-id* id) (setq *draft* "")
      (setq *mode* 'box))
    (msg-cancel)))

; ---- message ops ----
(de msg-cycle ()
  (when (and *sel* (eq *sel-kind* 'message))
    (let ((m (find-msg *messages* *sel*)))
      (when m
        (setq *messages* (replace-msg *messages* (msg-with-kind m (next-in *msg-kinds* (msg-kind m)))))
        (setq *dirty* T)))))
; move the selected message earlier/later in time (swap seq with its neighbour).
(de move-msg (dir)
  (when (and *sel* (eq *sel-kind* 'message))
    (let* ((m (find-msg *messages* *sel*)) (s (msg-seq m)) (ns (+ s dir)))
      (when (and (>= ns 0) (<= ns (max-seq)))
        (let ((b (find-msg-by-seq ns)))
          (setq *messages* (replace-msg *messages* (msg-with-seq m ns)))
          (setq *messages* (replace-msg *messages* (msg-with-seq b s)))
          (setq *dirty* T))))))

; ---- relabel / delete the sequence selection ----
(de edit-seq-sel ()
  (when *sel*
    (if (eq *sel-kind* 'actor)
      (let ((a (find-actor *participants* *sel*)))
        (when a (setq *edit-kind* 'actor) (setq *edit-id* *sel*)
                (setq *draft* (actor-label a)) (setq *mode* 'box)))
      (let ((m (find-msg *messages* *sel*)))
        (when m (setq *edit-kind* 'message) (setq *edit-id* *sel*)
                (setq *draft* (msg-text m)) (setq *mode* 'box))))))
(de delete-seq-sel ()
  (when *sel*
    (if (eq *sel-kind* 'actor)
      (prog
        (setq *messages* (msgs-without-actor *messages* *sel*))
        (setq *participants* (remove-actor-by-id *participants* *sel*))
        (renumber-actors) (renumber-msgs)
        (setq *sel* (if *participants* (actor-id (car *participants*)) NIL)))
      (prog
        (setq *messages* (remove-msg-by-id *messages* *sel*))
        (renumber-msgs)
        (setq *sel-kind* (if *messages* 'message 'actor))
        (setq *sel* (if *messages* (msg-id (find-msg-by-seq 0))
                      (if *participants* (actor-id (car *participants*)) NIL)))))
    (setq *dirty* T)))


; ---- per-mode dispatch ----
(de key-normal (k)
  (cond
    ((or (equal k "l") (equal k "Right")) (if *sel* (sel-nav 'x 1)  (pan-screen 60 0)))
    ((or (equal k "h") (equal k "Left"))  (if *sel* (sel-nav 'x -1) (pan-screen -60 0)))
    ((or (equal k "j") (equal k "Down"))  (if *sel* (sel-nav 'y 1)  (pan-screen 0 60)))
    ((or (equal k "k") (equal k "Up"))    (if *sel* (sel-nav 'y -1) (pan-screen 0 -60)))
    ((or (equal k "=") (equal k "+"))     (zoom-in))
    ((or (equal k "-") (equal k "_"))     (zoom-out))
    ((equal k "0") (reset-view))
    ((equal k "f") (fit-all))
    ((or (equal k "Tab") (equal k "n")) (cycle-sel 1))
    ((equal k "N") (cycle-sel -1))
    ((equal k "a") (new-node-dir 'left))
    ((equal k "A") (new-node-dir 'right))
    ((equal k "o") (new-node-dir 'down))
    ((equal k "O") (new-node-dir 'up))
    ((or (equal k "i") (equal k "Return")) (edit-sel))
    ((or (equal k "d") (equal k "x")) (delete-sel))
    ((equal k "L") (nudge-sel *nudge-step* 0))
    ((equal k "H") (nudge-sel (- 0 *nudge-step*) 0))
    ((equal k "J") (nudge-sel 0 *nudge-step*))
    ((equal k "K") (nudge-sel 0 (- 0 *nudge-step*)))
    ((equal k "c") (connect-start))
    ((equal k "s") (enter-size))
    ((equal k "1") (set-shape 'rect))
    ((equal k "2") (set-shape 'diamond))
    ((equal k "3") (set-shape 'ellipse))
    ((equal k "4") (set-shape 'parallelogram))
    ((equal k "5") (set-shape 'cylinder))
    ((equal k ":") (setq *mode* 'command) (setq *cmd-buf* ""))
    ((equal k "/") (enter-search 'normal))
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
    ((equal k "/") (enter-search 'connect))
    ((or (equal k "l") (equal k "Right")) (connect-nav 'x 1))
    ((or (equal k "h") (equal k "Left"))  (connect-nav 'x -1))
    ((or (equal k "j") (equal k "Down"))  (connect-nav 'y 1))
    ((or (equal k "k") (equal k "Up"))    (connect-nav 'y -1))
    ((or (equal k "Tab") (equal k "n")) (connect-cycle 1))
    ((equal k "N") (connect-cycle -1))
    ((equal k "Escape") (connect-cancel))
    ((equal k "q") (connect-cancel))
    (T NIL)))

(de key-seq (k)
  (cond
    ((or (equal k "l") (equal k "Right")) (if *sel* (seq-nav 'x 1)  (pan-screen 60 0)))
    ((or (equal k "h") (equal k "Left"))  (if *sel* (seq-nav 'x -1) (pan-screen -60 0)))
    ((or (equal k "j") (equal k "Down"))  (if *sel* (seq-nav 'y 1)  (pan-screen 0 60)))
    ((or (equal k "k") (equal k "Up"))    (if *sel* (seq-nav 'y -1) (pan-screen 0 -60)))
    ((or (equal k "=") (equal k "+")) (zoom-in))
    ((or (equal k "-") (equal k "_")) (zoom-out))
    ((equal k "0") (reset-view))
    ((equal k "f") (seq-fit))
    ((equal k "p") (add-actor))
    ((equal k "m") (msg-start))
    ((equal k "t") (msg-cycle))
    ((or (equal k "i") (equal k "Return")) (edit-seq-sel))
    ((or (equal k "d") (equal k "x")) (delete-seq-sel))
    ((equal k "H") (move-actor -1))
    ((equal k "L") (move-actor 1))
    ((equal k "J") (move-msg 1))
    ((equal k "K") (move-msg -1))
    ((or (equal k "Tab") (equal k "n")) (seq-sel-msg 1))
    ((equal k "N") (seq-sel-msg -1))
    ((equal k ":") (setq *mode* 'command) (setq *cmd-buf* ""))
    ((equal k "/") (enter-search 'normal))
    ((equal k "g") (setq *grid-on* (not *grid-on*)))
    ((equal k "q") (setq *running* NIL))
    ((equal k "Escape") (setq *sel* NIL))
    (T NIL)))

(de key-mtarget (k)
  (cond
    ((equal k "Return") (msg-commit))
    ((equal k "/") (enter-search 'mtarget))
    ((or (equal k "l") (equal k "Right")) (mtarget-nav 1))
    ((or (equal k "h") (equal k "Left"))  (mtarget-nav -1))
    ((equal k "L") (mtarget-nav-from 1))
    ((equal k "H") (mtarget-nav-from -1))
    ((or (equal k "Tab") (equal k "n")) (mtarget-nav 1))
    ((equal k "N") (mtarget-nav -1))
    ((equal k "Escape") (msg-cancel))
    ((equal k "q") (msg-cancel))
    (T NIL)))

(de key-size (k)
  (cond
    ((or (equal k "l") (equal k "Right")) (resize-sel *resize-step* 0))
    ((or (equal k "h") (equal k "Left"))  (resize-sel (- 0 *resize-step*) 0))
    ((or (equal k "j") (equal k "Down"))  (resize-sel 0 *resize-step*))
    ((or (equal k "k") (equal k "Up"))    (resize-sel 0 (- 0 *resize-step*)))
    ((or (equal k "Return") (equal k "Escape") (equal k "s") (equal k "q"))
       (setq *mode* 'normal))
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

; ---- search mode: type a number to jump / retarget. In a sequence doc a
; leading 'p' selects a participant and 'm' a message ('#' alone = message). ----
(de enter-search (from)
  (setq *search-from* from) (setq *search-buf* "") (setq *mode* 'search))

(de search-connect (num)
  (cond
    ((and (find-node *nodes* num) (not (= num *connect-from*)))
       (setq *connect-to* num) (setq *msg* (pack (list "target #" num))))
    (T (setq *msg* (pack (list "no target #" num))))))
(de search-free (num)
  (cond
    ((find-node *nodes* num)
       (setq *sel* num) (center-on-node num) (setq *msg* (pack (list "jumped to #" num))))
    (T (setq *msg* (pack (list "no node #" num))))))
(de search-mtarget (buf)                       ; retarget the pending message's TO
  (let ((nstr (cdr (seq-search-parse buf))))
    (if (= (string-length nstr) 0) (setq *msg* "type a number")
      (let ((a (find-actor-by-order (- (read-from-string nstr) 1))))
        (if a (prog (setq *msg-to* (actor-id a)) (setq *msg* (pack (list "-> " (actor-label a)))))
          (setq *msg* (pack (list "no participant " nstr))))))))
(de search-seq-actor (nstr)
  (let ((a (find-actor-by-order (- (read-from-string nstr) 1))))
    (if a (prog (setq *sel-kind* 'actor) (setq *sel* (actor-id a)) (center-on-actor a)
                (setq *msg* (pack (list "participant " nstr))))
      (setq *msg* (pack (list "no participant " nstr))))))
(de search-seq-msg (nstr)
  (let ((m (find-msg-by-seq (- (read-from-string nstr) 1))))
    (if m (prog (setq *sel-kind* 'message) (setq *sel* (msg-id m)) (center-on-msg m)
                (setq *msg* (pack (list "message " nstr))))
      (setq *msg* (pack (list "no message " nstr))))))
(de search-seq (buf)                           ; sequence normal: participant or message
  (let* ((pr (seq-search-parse buf)) (kind (car pr)) (nstr (cdr pr)))
    (if (= (string-length nstr) 0) (setq *msg* "type a number")
      (if (eq kind 'actor) (search-seq-actor nstr) (search-seq-msg nstr)))))

(de search-commit ()
  (let ((buf *search-buf*) (from *search-from*))
    (setq *search-buf* "") (setq *mode* from)
    (when (> (string-length buf) 0)
      (cond
        ((eq from 'connect)   (search-connect (read-from-string buf)))
        ((eq from 'mtarget)   (search-mtarget buf))
        ((eq *doc* 'sequence) (search-seq buf))
        (T                    (search-free (read-from-string buf)))))))

(de key-search (k)
  (cond
    ((equal k "Return") (search-commit))
    ((equal k "Escape") (setq *search-buf* "") (setq *mode* *search-from*))
    ((equal k "Backspace")
       (if (> (string-length *search-buf*) 0)
         (setq *search-buf* (sub *search-buf* 0 (- (string-length *search-buf*) 1)))
         (setq *mode* *search-from*)))
    ((member k (list "0" "1" "2" "3" "4" "5" "6" "7" "8" "9"))
       (setq *search-buf* (pack (list *search-buf* k))))
    ((and (eq *doc* 'sequence) (= (string-length *search-buf*) 0) (or (equal k "p") (equal k "m")))
       (setq *search-buf* (pack (list *search-buf* k))))     ; leading kind prefix
    (T NIL)))

(de handle-key (keyname mod)
  (let ((tok (tok-of keyname mod)))
    (setq *msg* "")
    (cond
      ((eq *mode* 'box)     (key-box tok))
      ((eq *mode* 'connect) (key-connect tok))
      ((eq *mode* 'mtarget) (key-mtarget tok))
      ((eq *mode* 'size)    (key-size tok))
      ((eq *mode* 'search)  (key-search tok))
      ((eq *mode* 'command) (key-command tok))
      ((eq *doc* 'sequence) (key-seq tok))
      (T                    (key-normal tok)))))
