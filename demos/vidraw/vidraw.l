; demos/vidraw/vidraw.l -- "Figma meets vi": modal infinite-canvas diagramming.
; Entry point: load modules, open the window, compose every frame in the shared
; CPU framebuffer (pure-C antialiasing), and run a keyboard-first event loop.

(load "lib/string.l")
(load "demos/vidraw/theme.l")
(load "demos/vidraw/camera.l")
(load "demos/vidraw/model.l")
(load "demos/vidraw/grid.l")
(load "demos/vidraw/draw.l")
(load "demos/vidraw/file.l")
(load "demos/vidraw/cmd.l")
(load "demos/vidraw/keys.l")

; ---- window + font ----
(setq *win-w* 1000)
(setq *win-h* 680)
(sdl-window "vidraw" *win-w* *win-h*)
(sdl-font-load "deps/fonts/JetBrainsMono-Regular.ttf" 20)
(setq *badge-font* (sdl-font-load "deps/fonts/JetBrainsMono-Regular.ttf" 11))  ; small node-number chips
(sdl-canvas-mode T)            ; compose the whole frame in pure C, blit once

; ---- state ----
(setq *mode* 'normal)
(setq *zoom* 100)
(reset-view)
(setq *grid-on* T)
(setq *snap-on* T)
(setq *sel* NIL)
(setq *edit-id* NIL)
(setq *edit-kind* 'node)
(setq *draft* "")
(setq *connect-from* NIL)
(setq *connect-to* NIL)
(setq *cmd-buf* "")
(setq *search-buf* "")
(setq *search-from* 'normal)
(setq *msg* "")
(setq *filename* NIL)
(setq *dirty* NIL)
(setq *running* T)

; ---- seed diagram (demonstrates AA boxes + glued connectors) ----
(setq *nodes*
  (list (node-make 1 -120 -40  130 50 "read")
        (node-make 2  150 -130 130 50 "eval")
        (node-make 3  170  70  130 50 "print")
        (node-make 4 -110  160 130 50 "loop")))
(setq *edges*
  (list (edge-make 1 1 2)
        (edge-make 2 2 3)
        (edge-make 3 3 4)
        (edge-make 4 4 1)))
(setq *next-id* 5)
(setq *next-eid* 5)
(setq *sel* 1)

; ---- main loop (blocks on events; redraw after each) ----
(render)
(while *running*
  (let* ((ev (sdl-wait-event))
         (tp (cdr (assoc "type" ev))))
    (cond
      ((equal tp "quit") (setq *running* NIL))
      ((equal tp "keydown")
       (handle-key (cdr (assoc "key" ev)) (cdr (assoc "mod" ev)))))
    (render)
    (gc)))                       ; reclaim this frame's garbage; keep RSS bounded
(sdl-quit)
