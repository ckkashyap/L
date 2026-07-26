; tests/test_vidraw_seq.l -- headless assertions for the sequence-diagram layer.
; Pure model/geometry + the sequence key ops; no window required.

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

(setq *win-w* 1000) (setq *win-h* 680) (setq *zoom* 100) (reset-view)
(setq *search-buf* "") (setq *search-from* 'normal)

; chain User->Server->DB->User so deleting a middle participant leaves one message.
(de seed-seq ()
  (setq *participants*
    (list (actor-make 1 0 "User"   'object)
          (actor-make 2 1 "Server" 'object)
          (actor-make 3 2 "DB"     'object)))
  (setq *messages*
    (list (msg-make 1 0 1 2 "req"  'sync)
          (msg-make 2 1 2 3 "q"    'sync)
          (msg-make 3 2 3 1 "done" 'reply)))
  (setq *next-aid* 4) (setq *next-mid* 4)
  (setq *sel-kind* 'actor) (setq *sel* 1)
  (setq *mode* 'normal) (setq *doc* 'sequence)
  (setq *msg-from* NIL) (setq *msg-to* NIL)
  (setq *edit-id* NIL) (setq *edit-kind* 'node) (setq *draft* "") (setq *dirty* NIL))

(seed-seq)

; ---- geometry (derived columns + rows) ----
(check "life-x-0"   (= (life-x 0) *seq-x0*))
(check "life-x-2"   (= (life-x 2) (+ *seq-x0* (* 2 *seq-colgap*))))
(check "msg-y-0"    (= (msg-y 0) (+ *seq-top* *seq-headh* *seq-gap*)))
(check "msg-y-1"    (= (msg-y 1) (+ (+ *seq-top* *seq-headh* *seq-gap*) *seq-rowgap*)))
(check "life-bottom" (= (seq-life-bottom) (+ (msg-y 2) *seq-tail*)))

; ---- accessors ----
(check "actor-order"   (= (actor-order (find-actor *participants* 2)) 1))
(check "actor-label"   (equal (actor-label (find-actor *participants* 1)) "User"))
(check "actor-kind-def" (eq (actor-kind (actor-make 9 0 "x" NIL)) 'object))
(check "msg-from"      (= (msg-from (find-msg *messages* 1)) 1))
(check "msg-to"        (= (msg-to (find-msg *messages* 1)) 2))
(check "msg-seq"       (= (msg-seq (find-msg *messages* 2)) 1))
(check "msg-text"      (equal (msg-text (find-msg *messages* 1)) "req"))
(check "msg-kind"      (eq (msg-kind (find-msg *messages* 1)) 'sync))
(check "msg-kind-def"  (eq (msg-kind (msg-make 9 0 1 2 "t" NIL)) 'sync))
(check "msg-self-yes"  (msg-self? (msg-make 9 0 2 2 "x" 'sync)))
(check "msg-self-no"   (not (msg-self? (find-msg *messages* 1))))

; ---- lookups + extents ----
(check "by-order"  (= (actor-id (find-actor-by-order 1)) 2))
(check "by-seq"    (= (msg-id (find-msg-by-seq 2)) 3))
(check "max-order" (= (max-order) 2))
(check "max-seq"   (= (max-seq) 2))

; ---- endpoints derived from columns/time ----
(let ((ep (msg-endpoints (find-msg *messages* 1))))
  (check "ep-fx" (= (car ep)   (life-x 0)))
  (check "ep-tx" (= (cadr ep)  (life-x 1)))
  (check "ep-y"  (= (caddr ep) (msg-y 0))))
(let ((ep (msg-endpoints (msg-make 9 0 2 2 "x" 'sync))))
  (check "self-ep-eq" (= (car ep) (cadr ep))))

; ---- participant selection + reorder ----
(seed-seq)
(seq-sel-actor 1) (check "sel-actor-r" (= *sel* 2))
(seq-sel-actor 1) (check "sel-actor-r2" (= *sel* 3))
(seq-sel-actor 1) (check "sel-actor-clamp" (= *sel* 3))
(seq-sel-actor -1) (check "sel-actor-l" (= *sel* 2))
(seq-sel-msg 1) (check "sel-msg-first" (and (eq *sel-kind* 'message) (= *sel* 1)))
(seq-sel-msg 1) (check "sel-msg-next"  (= *sel* 2))

(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 2)
(move-actor 1)
(check "move-actor-a" (= (actor-order (find-actor *participants* 2)) 2))
(check "move-actor-b" (= (actor-order (find-actor *participants* 3)) 1))

; ---- message flow: m -> pick target -> place -> label ----
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 1)
(msg-start)
(check "mstart-mode" (eq *mode* 'mtarget))
(check "mstart-from" (= *msg-from* 1))
(check "mstart-to"   (= *msg-to* 2))
(mtarget-nav 1)
(check "mtarget-nav" (= *msg-to* 3))
(msg-commit)
(check "mcommit-added"  (= (length *messages*) 4))
(check "mcommit-seq"    (= (msg-seq (find-msg *messages* 4)) 3))
(check "mcommit-fromto" (and (= (msg-from (find-msg *messages* 4)) 1) (= (msg-to (find-msg *messages* 4)) 3)))
(check "mcommit-box"    (and (eq *mode* 'box) (eq *edit-kind* 'message) (= *edit-id* 4)))
(key-box "h") (key-box "i")
(check "mlabel-live" (equal (msg-text (find-msg *messages* 4)) "hi"))
(commit-label)
(check "mlabel-set"  (equal (msg-text (find-msg *messages* 4)) "hi"))
(check "mlabel-done" (and (eq *mode* 'normal) (eq *edit-kind* 'node)))

; ---- self-message via m (from == to) ----
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 2)
(msg-start) (setq *msg-to* *msg-from*) (msg-commit)
(check "self-made" (msg-self? (find-msg *messages* 4)))

; ---- kind cycle ----
(seed-seq)
(setq *sel-kind* 'message) (setq *sel* 1)
(msg-cycle) (check "kind-async" (eq (msg-kind (find-msg *messages* 1)) 'async))
(msg-cycle) (check "kind-reply" (eq (msg-kind (find-msg *messages* 1)) 'reply))
(msg-cycle) (check "kind-wrap"  (eq (msg-kind (find-msg *messages* 1)) 'sync))

; ---- reorder messages in time ----
(seed-seq)
(setq *sel-kind* 'message) (setq *sel* 1)
(move-msg 1)
(check "move-msg-a" (= (msg-seq (find-msg *messages* 1)) 1))
(check "move-msg-b" (= (msg-seq (find-msg *messages* 2)) 0))

; ---- delete message renumbers the timeline ----
(seed-seq)
(setq *sel-kind* 'message) (setq *sel* 2)
(delete-seq-sel)
(check "del-msg-len"   (= (length *messages*) 2))
(check "del-msg-renum" (= (msg-seq (find-msg *messages* 3)) 1))

; ---- delete participant drops its messages + renumbers columns ----
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 2)
(delete-seq-sel)
(check "del-actor-plen"  (= (length *participants*) 2))
(check "del-actor-order" (= (actor-order (find-actor *participants* 3)) 1))
(check "del-actor-mlen"  (= (length *messages*) 1))
(check "del-actor-mseq"  (= (msg-seq (find-msg *messages* 3)) 0))

; ---- '/' search: jump to message # (normal) / retarget participant (mtarget) ----
(seed-seq)
(enter-search 'normal)
(setq *search-buf* "2") (search-commit)
(check "search-msg-kind" (eq *sel-kind* 'message))
(check "search-msg-sel"  (= *sel* 2))
(check "search-msg-mode" (eq *mode* 'normal))

(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 1)
(msg-start)
(enter-search 'mtarget)
(setq *search-buf* "3") (search-commit)
(seq-search-parse "p2")   ; keep loader honest; result checked below
(check "search-mtgt-to"   (= *msg-to* 3))
(check "search-mtgt-mode" (eq *mode* 'mtarget))

; ---- origin selection: seq-origin-id + msg-start honour the selection ----
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 2)
(check "origin-sel-actor" (= (seq-origin-id) 2))
(msg-start)
(check "origin-start-from" (= *msg-from* 2))
(check "origin-start-to"   (= *msg-to* 3))
(seed-seq)
(setq *sel-kind* 'message) (setq *sel* 3)    ; msg 3 is from DB(3)
(check "origin-from-msg" (= (seq-origin-id) 3))
(seed-seq)
(setq *sel-kind* NIL) (setq *sel* NIL)
(check "origin-default" (= (seq-origin-id) 1))

; ---- H/L move the message ORIGIN inside mtarget mode ----
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 1)
(msg-start)                                  ; from=1 (order0), to=2 (order1)
(mtarget-nav-from 1)
(check "origin-nav-right" (= *msg-from* 2))
(mtarget-nav-from -1)
(check "origin-nav-left"  (= *msg-from* 1))
(mtarget-nav-from -1)                         ; clamp at order 0
(check "origin-nav-clamp" (= *msg-from* 1))

; ---- search prefix parsing ----
(check "parse-part" (eq (car (seq-search-parse "p2")) 'actor))
(check "parse-part-n" (equal (cdr (seq-search-parse "p2")) "2"))
(check "parse-msg"  (eq (car (seq-search-parse "m3")) 'message))
(check "parse-def"  (eq (car (seq-search-parse "2")) 'default))

; ---- '/p#' selects a participant; '/m#' selects a message ----
(seed-seq)
(enter-search 'normal)
(setq *search-buf* "p2") (search-commit)
(check "search-part-kind" (eq *sel-kind* 'actor))
(check "search-part-sel"  (= *sel* 2))
(seed-seq)
(enter-search 'normal)
(setq *search-buf* "m3") (search-commit)
(check "search-mprefix-kind" (eq *sel-kind* 'message))
(check "search-mprefix-sel"  (= *sel* 3))
(seed-seq)
(setq *sel-kind* 'actor) (setq *sel* 1)
(msg-start) (enter-search 'mtarget)
(setq *search-buf* "p3") (search-commit)      ; prefix works in mtarget too
(check "search-mtgt-prefix" (= *msg-to* 3))

; ---- key-search accepts a leading p/m only in a sequence doc ----
(seed-seq)
(enter-search 'normal) (setq *search-buf* "")
(key-search "p")
(check "keysearch-prefix-seq" (equal *search-buf* "p"))
(setq *doc* 'free) (setq *search-buf* "")
(key-search "p")
(check "keysearch-prefix-free" (equal *search-buf* ""))
(setq *doc* 'sequence)

; ---- persistence round-trip (doc kind + participants + messages) ----
(seed-seq)
(setq *cam-x* -20) (setq *cam-y* 10) (setq *zoom* 120)
(setq PP "build/_vidraw_seq.l")
(check "seq-save" (save-model PP))
(setq *participants* NIL) (setq *messages* NIL) (setq *doc* 'free)
(load-form (read-model PP))
(check "seq-doc"    (eq *doc* 'sequence))
(check "seq-plen"   (= (length *participants*) 3))
(check "seq-mlen"   (= (length *messages*) 3))
(check "seq-label"  (equal (actor-label (find-actor *participants* 2)) "Server"))
(check "seq-mtext"  (equal (msg-text (find-msg *messages* 1)) "req"))
(check "seq-nextaid" (= *next-aid* 4))
(check "seq-nextmid" (= *next-mid* 4))

(if (= *fail* 0)
  (println "ALL TESTS PASSED")
  (prog (println (pack (list "FAILED " (str *fail*) " of " (str (+ *pass* *fail*))))) (quit 1)))
