(load "lib/string.l")
(load "demos/vidraw/theme.l")
(load "demos/vidraw/camera.l")
(load "demos/vidraw/model.l")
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
(setq *nodes* (list (node-make 1 -120 -40 130 50 "read")
                    (node-make 2 150 -130 130 50 "eval")))
(setq *edges* (list (edge-make 1 1 2)))
(setq *next-id* 3) (setq *next-eid* 2) (setq *sel* 1)

; zoom
(handle-key "=" 0) (check "zoom-in" (= *zoom* 125))
(handle-key "0" 0) (check "zoom-reset" (= *zoom* 100))

; pan (lowercase l => mod 0)
(setq cx0 *cam-x*) (handle-key "L" 0) (check "pan-right" (> *cam-x* cx0))

; create a node -> box mode
(handle-key "O" 0)                       ; 'o' lower (mod 0) -> downcase -> "o"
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

; connect mode: from sel(3) to another, link
(handle-key "C" 0)                        ; 'c'
(check "connect-mode" (eq *mode* 'connect))
(check "connect-from" (= *connect-from* 3))
(check "connect-to-set" (not (null *connect-to*)))
(setq ne0 (length *edges*))
(handle-key "Return" 0)
(check "edge-added" (= (length *edges*) (+ ne0 1)))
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

(println (pack (list "PASS=" (str *pass*) " FAIL=" (str *fail*))))
