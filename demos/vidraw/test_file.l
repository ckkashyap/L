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

(setq *win-w* 1000) (setq *win-h* 680) (setq *mode* 'normal)
(setq *grid-on* T) (setq *snap-on* T) (setq *msg* "") (setq *filename* NIL)
(setq *running* T) (setq *dirty* T)
(setq *cam-x* -37) (setq *cam-y* 88) (setq *zoom* 150)
(setq *nodes* (list (node-make 1 -120 -40 130 50 "read")
                    (node-make 2 150 -130 130 50 "eval")
                    (node-make 3 170 70 130 50 "print")
                    (node-make 4 -110 160 130 50 "loop")))
(setq *edges* (list (edge-make-text 1 1 2 "step") (edge-make 2 2 3) (edge-make 3 3 4) (edge-make 4 4 1)))
(setq *next-id* 5) (setq *next-eid* 5) (setq *sel* 1)

(setq P "_vidraw_roundtrip.l")
(check "save-ok" (save-model P))
(check "file-exists" (file-exists? P))

; clobber state, then load back
(setq *nodes* NIL) (setq *edges* NIL) (setq *zoom* 100) (setq *cam-x* 0) (setq *cam-y* 0)
(load-form (read-model P))
(check "nodes-restored" (= (length *nodes*) 4))
(check "edges-restored" (= (length *edges*) 4))
(check "zoom-restored"  (= *zoom* 150))
(check "camx-restored"  (= *cam-x* -37))
(check "camy-restored"  (= *cam-y* 88))
(check "text-roundtrip" (equal (node-text (find-node *nodes* 2)) "eval"))
(check "edge-label-roundtrip" (equal (edge-text (find-edge *edges* 1)) "step"))
(check "edge-empty-roundtrip" (equal (edge-text (find-edge *edges* 2)) ""))
(check "nextid-recomputed"  (= *next-id* 5))
(check "nexteid-recomputed" (= *next-eid* 5))

; via the command line
(setq *dirty* T)
(cmd-exec "w _vidraw_cmd.l")
(check "cmd-w-file"  (file-exists? "_vidraw_cmd.l"))
(check "cmd-w-clean" (null *dirty*))
(check "cmd-w-name"  (equal *filename* "_vidraw_cmd.l"))

(setq g0 *grid-on*) (cmd-exec "grid") (check "cmd-grid-toggle" (not (eq g0 *grid-on*)))
(cmd-exec "bogus") (check "cmd-unknown-msg" (contains? *msg* "not a command"))

(setq *nodes* NIL) (cmd-exec "e _vidraw_cmd.l") (check "cmd-e-reload" (= (length *nodes*) 4))

(setq *dirty* NIL) (cmd-exec "q") (check "cmd-q-quits" (null *running*))

(println (pack (list "PASS=" (str *pass*) " FAIL=" (str *fail*))))
