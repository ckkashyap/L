(load "lib/string.l")
(load "demos/vidraw/theme.l")
(load "demos/vidraw/camera.l")
(load "demos/vidraw/model.l")
(load "demos/vidraw/seq.l")
(load "demos/vidraw/file.l")
(load "demos/vidraw/cmd.l")
(load "demos/vidraw/keys.l")

(setq *pass* 0) (setq *fail* 0)
(de check (name ok)
  (if ok (setq *pass* (+ *pass* 1))
    (prog (setq *fail* (+ *fail* 1)) (println (pack (list "FAIL: " name))))))

; minimal world
(setq *win-w* 1000) (setq *win-h* 680) (setq *mode* 'normal) (setq *zoom* 100)
(reset-view) (setq *grid-on* T) (setq *snap-on* T)
(setq *edit-id* NIL) (setq *draft* "") (setq *msg* "")
(setq *connect-from* NIL) (setq *connect-to* NIL) (setq *dirty* NIL)
(setq *doc* 'free) (setq *sel-kind* 'actor) (setq *edit-kind* 'node)
(setq *participants* NIL) (setq *messages* NIL)
(setq *msg-from* NIL) (setq *msg-to* NIL) (setq *next-aid* 1) (setq *next-mid* 1)
(setq *nodes* (list (node-make 1 -120 -40 130 50 "read")
                    (node-make 2 150 -130 130 50 "eval")))
(setq *edges* (list (edge-make 1 1 2)))
(setq *next-id* 3) (setq *next-eid* 2) (setq *sel* 1)

; zoom
(handle-key "=" 0) (check "zoom-in" (= *zoom* 125))
(handle-key "0" 0) (check "zoom-reset" (= *zoom* 100))

; hjkl navigates the selection when a node is selected (sel = 1 = read)
(handle-key "L" 0) (check "sel-nav-right" (= *sel* 2))   ; 'l' -> node to the right (eval)
(handle-key "H" 0) (check "sel-nav-left"  (= *sel* 1))   ; 'h' -> back to read
; with nothing selected, hjkl pans instead
(setq *sel* NIL) (setq cx0 *cam-x*) (handle-key "L" 0)
(check "pan-when-no-sel" (> *cam-x* cx0)) (check "pan-keeps-no-sel" (null *sel*))
(setq *sel* 1)                                           ; reselect for the create flow below

; create a node below the selection (o) -> box mode
(handle-key "O" 0)                       ; 'o' (mod 0) -> downcase -> "o" -> add below
(check "create-count" (= (length *nodes*) 3))
(check "box-mode" (eq *mode* 'box))
(check "edit-set" (= *edit-id* 3))

; type label "Hi"
(handle-key "H" 1)                       ; shift+h -> "H"
(handle-key "I" 0)                        ; 'i' lower -> "i"
(check "draft" (equal *draft* "Hi"))
(handle-key "Return" 0)
(check "commit-mode" (eq *mode* 'normal))
(check "label-text" (equal (node-text (find-node *nodes* 3)) "Hi"))

; nudge selected (id 3) right by step (shift+L)
(setq nx0 (node-x (find-node *nodes* 3)))
(handle-key "L" 1)
(check "nudge-right" (= (node-x (find-node *nodes* 3)) (+ nx0 *nudge-step*)))

; connect mode: from sel(3) to another, link -> then type the connector label
(handle-key "C" 0)                        ; 'c'
(check "connect-mode" (eq *mode* 'connect))
(check "connect-from" (= *connect-from* 3))
(check "connect-to-set" (not (null *connect-to*)))
(setq ne0 (length *edges*))
(handle-key "Return" 0)                   ; link, then drop into the edge's label
(check "edge-added" (= (length *edges*) (+ ne0 1)))
(check "edge-label-mode" (eq *mode* 'box))
(setq leid *edit-id*)
(handle-key "Y" 0) (handle-key "1" 0)     ; type "y1"
(check "edge-label-draft" (equal (edge-text (find-edge *edges* leid)) "y1"))
(handle-key "Return" 0)
(check "edge-label-set" (equal (edge-text (find-edge *edges* leid)) "y1"))
(check "back-normal" (eq *mode* 'normal))

; delete selected (3) removes node + its new edge
(setq nn0 (length *nodes*))
(handle-key "X" 0)                        ; 'x'
(check "node-deleted" (= (length *nodes*) (- nn0 1)))
(check "sel-gone" (null (find-node *nodes* 3)))

; command mode: ":" enters, type "grid", Enter executes (toggles grid)
(setq *running* T) (setq *grid-on* T)
(handle-key ";" 1)                        ; shift+; -> ":"
(check "cmd-mode-enter" (eq *mode* 'command))
(handle-key "G" 0) (handle-key "R" 0) (handle-key "I" 0) (handle-key "D" 0)
(check "cmd-buf-typed" (equal *cmd-buf* "grid"))
(handle-key "Return" 0)
(check "cmd-grid-ran" (null *grid-on*))
(check "cmd-back-normal" (eq *mode* 'normal))
; ":" then Escape cancels
(handle-key ";" 1) (handle-key "Escape" 0)
(check "cmd-escape" (eq *mode* 'normal))

; connect-mode directional stepping: each press advances to the NEXT node that way
(setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL)
; source S far left; a rightward row B C D for stepping; E sits below C
(setq *nodes* (list (node-make 20 -400 -20 40 40 "S")
                    (node-make 21    0 -20 40 40 "B")
                    (node-make 22  120 -20 40 40 "C")
                    (node-make 23  240 -20 40 40 "D")
                    (node-make 24   60 160 40 40 "E")))
(setq *edges* NIL) (setq *sel* 20) (setq *next-id* 25) (setq *next-eid* 1)
(handle-key "C" 0)
(check "cn-dir-mode" (eq *mode* 'connect))
(check "cn-dir-from" (= *connect-from* 20))
(setq *connect-to* 21)                                        ; start on B
(handle-key "l" 0) (check "cn-step-1"    (= *connect-to* 22)) ; B -> C
(handle-key "l" 0) (check "cn-step-2"    (= *connect-to* 23)) ; C -> D
(handle-key "l" 0) (check "cn-step-end"  (= *connect-to* 23)) ; D -> edge, stays
(handle-key "h" 0) (check "cn-step-back" (= *connect-to* 22)) ; D -> C
(setq *connect-to* 22)
(handle-key "j" 0) (check "cn-step-down" (= *connect-to* 24)) ; C -> E
(handle-key "k" 0) (check "cn-step-up"   (not (= *connect-to* 24))) ; E -> above
(setq *connect-to* 21) (handle-key "Tab" 0) (check "cn-tab-cycle" (= *connect-to* 22))
(handle-key "Escape" 0) (check "cn-dir-esc" (eq *mode* 'normal))

; ---- directional node creation (a left, A right, o below, O above) ----
(setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL)
(setq *nodes* (list (node-make 30 0 0 100 60 "P")))      ; P center (50,30)
(setq *edges* NIL) (setq *next-id* 31) (setq *sel* 30) (setq *dirty* NIL)
(setq pcx (node-cx (find-node *nodes* 30))) (setq pcy (node-cy (find-node *nodes* 30)))
(handle-key "A" 1)                                        ; shift+a -> "A" -> right
(check "mk-right-box" (eq *mode* 'box))
(check "mk-right-x"   (> (node-cx (find-node *nodes* *edit-id*)) pcx))
(check "mk-right-y"   (= (node-cy (find-node *nodes* *edit-id*)) pcy))
(handle-key "Escape" 0)
(setq *sel* 30) (handle-key "A" 0)                        ; 'a' -> left
(check "mk-left-x"    (< (node-cx (find-node *nodes* *edit-id*)) pcx))
(check "mk-left-y"    (= (node-cy (find-node *nodes* *edit-id*)) pcy))
(handle-key "Escape" 0)
(setq *sel* 30) (handle-key "O" 0)                        ; 'o' -> below
(check "mk-down-y"    (> (node-cy (find-node *nodes* *edit-id*)) pcy))
(check "mk-down-x"    (= (node-cx (find-node *nodes* *edit-id*)) pcx))
(handle-key "Escape" 0)
(setq *sel* 30) (handle-key "O" 1)                        ; shift+o -> "O" -> above
(check "mk-up-y"      (< (node-cy (find-node *nodes* *edit-id*)) pcy))
(check "mk-up-x"      (= (node-cx (find-node *nodes* *edit-id*)) pcx))
(handle-key "Escape" 0)

; ---- hjkl selection navigation in all four directions; pan only when none ----
(setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL)
(setq *nodes* (list (node-make 40 -20 -20 40 40 "C")
                    (node-make 41 180 -20 40 40 "R")
                    (node-make 42 -220 -20 40 40 "L")
                    (node-make 43 -20 -220 40 40 "U")
                    (node-make 44 -20 180 40 40 "D")))
(setq *edges* NIL) (setq *next-id* 45)
(setq *sel* 40) (handle-key "L" 0) (check "snav-right" (= *sel* 41))
(setq *sel* 40) (handle-key "H" 0) (check "snav-left"  (= *sel* 42))
(setq *sel* 40) (handle-key "K" 0) (check "snav-up"    (= *sel* 43))
(setq *sel* 40) (handle-key "J" 0) (check "snav-down"  (= *sel* 44))
(setq *sel* 40) (handle-key "Right" 0) (check "snav-arrow" (= *sel* 41))
(setq *sel* NIL) (setq cx1 *cam-x*) (handle-key "L" 0)
(check "snav-pan-nosel" (> *cam-x* cx1))

; ---- shape selection (1-5), shape persistence, and SIZE mode ----
(setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL)
(setq *nodes* (list (node-make 50 0 0 100 60 "N1") (node-make 51 240 0 100 60 "N2")))
(setq *edges* NIL) (setq *next-id* 52) (setq *sel* 50) (setq *dirty* NIL) (setq *edit-id* NIL)
(handle-key "2" 0) (check "shape-diamond" (eq (node-shape (find-node *nodes* 50)) 'diamond))
(check "shape-dirty" *dirty*)
(handle-key "5" 0) (check "shape-cylinder" (eq (node-shape (find-node *nodes* 50)) 'cylinder))
(handle-key "1" 0) (check "shape-rect"     (eq (node-shape (find-node *nodes* 50)) 'rect))
; shape survives a label edit and a move
(handle-key "3" 0)                                            ; ellipse
(setq *edit-id* 50) (setq *draft* "hello") (label-apply)
(check "shape-after-label" (eq (node-shape (find-node *nodes* 50)) 'ellipse))
(setq *edit-id* NIL) (handle-key "L" 1)                       ; nudge right
(check "shape-after-nudge" (eq (node-shape (find-node *nodes* 50)) 'ellipse))
; a directional sibling inherits the shape
(setq *sel* 50) (handle-key "A" 1)                            ; new node to the right
(check "create-inherits-shape" (eq (node-shape (find-node *nodes* *edit-id*)) 'ellipse))
(handle-key "Escape" 0)
; SIZE mode: 's' enters (needs a selection); hjkl resize about the centre
(setq *sel* 50)
(setq w0 (node-w (find-node *nodes* 50))) (setq h0 (node-h (find-node *nodes* 50)))
(setq scx (node-cx (find-node *nodes* 50))) (setq scy (node-cy (find-node *nodes* 50)))
(handle-key "s" 0) (check "size-mode-enter" (eq *mode* 'size))
(handle-key "l" 0)
(check "size-wider"    (= (node-w  (find-node *nodes* 50)) (+ w0 *resize-step*)))
(check "size-center-x" (= (node-cx (find-node *nodes* 50)) scx))
(handle-key "j" 0)
(check "size-taller"   (= (node-h  (find-node *nodes* 50)) (+ h0 *resize-step*)))
(check "size-center-y" (= (node-cy (find-node *nodes* 50)) scy))
(handle-key "k" 0)
(check "size-shorter"  (= (node-h  (find-node *nodes* 50)) h0))
(handle-key "Return" 0) (check "size-mode-exit" (eq *mode* 'normal))
; minimum clamp: hammer 'h' (narrower) past the floor -> stops at *min-w*
(setq *sel* 50) (handle-key "s" 0)
(handle-key "h" 0) (handle-key "h" 0) (handle-key "h" 0) (handle-key "h" 0)
(handle-key "h" 0) (handle-key "h" 0) (handle-key "h" 0) (handle-key "h" 0)
(check "size-min-w" (= (node-w (find-node *nodes* 50)) *min-w*))
(handle-key "Escape" 0)
; 's' with nothing selected stays in NORMAL
(setq *sel* NIL) (handle-key "s" 0) (check "size-needs-sel" (eq *mode* 'normal))

; ---- search mode: '/' enters, digits build the buffer, Enter jumps by node id ----
(setq *mode* 'normal) (setq *search-buf* "") (setq *msg* "") (setq *zoom* 100)
(setq *nodes* (list (node-make 7 -300 -300 80 50 "seven")
                    (node-make 12 400 300 80 50 "twelve")))
(setq *edges* NIL) (setq *sel* 7)
(handle-key "/" 0) (check "search-mode-enter" (eq *mode* 'search))
(handle-key "1" 0) (handle-key "2" 0) (check "search-buf" (equal *search-buf* "12"))
(handle-key "Return" 0)
(check "search-jump-sel"    (= *sel* 12))
(check "search-back-normal" (eq *mode* 'normal))
; the viewport recenters on the target (id 12 centre = world (440,325))
(check "search-centered-x" (= (w->sx (node-cx (find-node *nodes* 12))) (/ *win-w* 2)))
(check "search-centered-y" (= (w->sy (node-cy (find-node *nodes* 12))) (/ *win-h* 2)))
; Backspace edits the buffer; on empty buffer it exits to NORMAL
(handle-key "/" 0) (handle-key "3" 0) (handle-key "1" 0) (handle-key "Backspace" 0)
(check "search-backspace-edit" (equal *search-buf* "3"))
(handle-key "Backspace" 0) (handle-key "Backspace" 0)
(check "search-backspace-exit" (eq *mode* 'normal))
; Escape cancels and clears the buffer
(handle-key "/" 0) (handle-key "9" 0) (handle-key "Escape" 0)
(check "search-escape" (eq *mode* 'normal)) (check "search-escape-clear" (equal *search-buf* ""))
; an unknown id keeps the current selection and returns to NORMAL
(setq *sel* 7) (handle-key "/" 0) (handle-key "9" 0) (handle-key "9" 0) (handle-key "Return" 0)
(check "search-miss-keeps-sel" (= *sel* 7)) (check "search-miss-normal" (eq *mode* 'normal))

; ---- '/' inside connect mode retargets the connection by node number ----
(setq *mode* 'normal) (setq *connect-from* NIL) (setq *connect-to* NIL) (setq *msg* "")
(setq *nodes* (list (node-make 60 -200 0 60 40 "A")
                    (node-make 61    0 0 60 40 "B")
                    (node-make 62  200 0 60 40 "C")))
(setq *edges* NIL) (setq *sel* 60) (setq *next-id* 63) (setq *next-eid* 1) (setq *dirty* NIL)
(handle-key "C" 0) (check "cs-connect" (eq *mode* 'connect))
(handle-key "/" 0) (check "cs-search-mode" (eq *mode* 'search))
(handle-key "6" 0) (handle-key "2" 0) (check "cs-buf" (equal *search-buf* "62"))
(handle-key "Return" 0)
(check "cs-retarget"     (= *connect-to* 62))
(check "cs-back-connect" (eq *mode* 'connect))
; an unknown id keeps the current target and stays in connect
(handle-key "/" 0) (handle-key "9" 0) (handle-key "Return" 0)
(check "cs-invalid-keeps"   (= *connect-to* 62))
(check "cs-invalid-connect" (eq *mode* 'connect))
; the connect-from id cannot be its own target
(handle-key "/" 0) (handle-key "6" 0) (handle-key "0" 0) (handle-key "Return" 0)
(check "cs-self-rejected" (= *connect-to* 62))
; Escape out of search returns to connect (not normal)
(handle-key "/" 0) (handle-key "Escape" 0) (check "cs-esc-connect" (eq *mode* 'connect))
; commit -> links 60->62 and opens its label
(handle-key "Return" 0)
(check "cs-edge-made"       (= (length *edges*) 1))
(check "cs-edge-label-mode" (eq *mode* 'box))
(setq ceid *edit-id*)
(handle-key "o" 0) (handle-key "k" 0)       ; "ok"
(handle-key "Return" 0)
(check "cs-edge-label"   (equal (edge-text (find-edge *edges* ceid)) "ok"))
(check "cs-final-normal" (eq *mode* 'normal))
; re-linking the same pair reopens the label instead of duplicating the edge
(setq *sel* 60) (handle-key "C" 0) (setq *connect-to* 62) (handle-key "Return" 0)
(check "cs-no-dup"          (= (length *edges*) 1))
(check "cs-relabel-mode"    (eq *mode* 'box))
(check "cs-relabel-same"    (= *edit-id* ceid))
(handle-key "Escape" 0)                     ; Esc commits, keeping the current text
(check "cs-relabel-kept"   (equal (edge-text (find-edge *edges* ceid)) "ok"))
(check "cs-relabel-normal" (eq *mode* 'normal))

(if (= *fail* 0)
  (println "ALL TESTS PASSED")
  (prog (println (pack (list "FAILED " (str *fail*) " of " (str (+ *pass* *fail*))))) (quit 1)))
