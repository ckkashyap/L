; demos/vidraw/theme.l -- colors and visual constants.
; Colors are (r g b); `setcol` applies one to the draw state.

(de setcol (c) (sdl-color (car c) (cadr c) (caddr c)))

(setq *c-bg*          (list 247 248 250))   ; canvas background
(setq *c-grid*        (list 213 217 224))   ; minor grid dots
(setq *c-grid-major*  (list 184 190 200))   ; major grid dots
(setq *c-node-fill*   (list 255 255 255))   ; box fill
(setq *c-node-border* (list  68  74  86))   ; box border
(setq *c-node-sel*    (list  54 123 245))   ; selection accent (blue)
(setq *c-node-text*   (list  28  32  40))   ; label text
(setq *c-edge*        (list  96 104 118))   ; connector stroke
(setq *c-edge-text*   (list  60  66  78))   ; connector label text
(setq *c-accent*      (list  54 123 245))   ; previews / carets
(setq *c-status-bg*   (list  27  31  39))   ; status bar background
(setq *c-status-fg*   (list 223 227 233))   ; status bar text
(setq *c-badge-bg*    (list  68  74  86))   ; node-number chip background
(setq *c-badge-fg*    (list 255 255 255))   ; node-number chip text
(setq *c-life*        (list 176 183 194))   ; sequence lifeline (dashed)
(setq *c-actor-fill*  (list 244 246 250))   ; participant head fill

(setq *grid-base*  25)    ; base spacing of the dot grid (world units)
(setq *node-rad*   10)    ; corner radius (world units)
(setq *nudge-step* 25)    ; HJKL move step
(setq *node-gap*   40)    ; gap between a node and a directionally-created neighbour
(setq *resize-step* 20)   ; SIZE-mode width/height step (world units)
(setq *min-w*      40)    ; smallest node width  (world units)
(setq *min-h*      30)    ; smallest node height (world units)

; ---- sequence-diagram layout (world units) ----
(setq *seq-x0*     90)    ; x of the first lifeline
(setq *seq-colgap* 180)   ; distance between adjacent lifelines
(setq *seq-top*     0)    ; y of the participant heads' top edge
(setq *seq-headw* 132)    ; participant head width
(setq *seq-headh*  46)    ; participant head height
(setq *seq-gap*    36)    ; gap from head bottom to the first message
(setq *seq-rowgap* 52)    ; vertical distance between messages
(setq *seq-tail*   40)    ; lifeline length past the last message
(setq *seq-selfw*  50)    ; self-message loop width
(setq *seq-selfh*  24)    ; self-message loop height

; message kinds: 't' cycles the selected message through these
(setq *msg-kinds* (list 'sync 'async 'reply))
(de msg-kind-name (k)
  (cond ((eq k 'sync) "sync") ((eq k 'async) "async") ((eq k 'reply) "reply") (T "sync")))

; shape palette: number keys 1..5 in NORMAL mode pick one for the selection
(setq *shapes* (list 'rect 'diamond 'ellipse 'parallelogram 'cylinder))
(de shape-name (sh)
  (cond ((eq sh 'rect) "rect") ((eq sh 'diamond) "diamond")
        ((eq sh 'ellipse) "ellipse") ((eq sh 'parallelogram) "parallelogram")
        ((eq sh 'cylinder) "cylinder") (T "rect")))
