; demos/vinotes/theme.l -- colors, window + layout constants.
; Colors are (r g b); `setcol` applies one to the draw state (studio-dark theme).

(de setcol (c) (sdl-color (car c) (cadr c) (caddr c)))

; ---- window ----
(setq *win-w* 1000)
(setq *win-h* 640)

; ---- waveform timeline ----
(setq *tl-x* 28)
(setq *tl-y* 52)
(setq *tl-w* 944)
(setq *tl-h* 132)
(setq *tl-yc* (+ *tl-y* (/ *tl-h* 2)))   ; center line

; ---- piano-roll grid ----
(setq *gr-x* 28)
(setq *gr-y0* 232)
(setq *gr-w* 944)
(setq *gr-h* 336)
(setq *gr-y1* (+ *gr-y0* *gr-h*))

; ---- status bar ----
(setq *st-y* 592)
(setq *st-h* 48)

; ---- selection behaviour ----
(setq *min-sel* 120)    ; smallest section length in ms

; ---- colors ----
(setq *c-bg*         (list  18  20  28))
(setq *c-panel*      (list  26  29  40))
(setq *c-line*       (list  44  49  64))
(setq *c-beat*       (list  74  82 104))
(setq *c-wave*       (list  70  96 140))   ; waveform outside the selection
(setq *c-wave-sel*   (list  92 172 255))   ; waveform inside the selection
(setq *c-sel-bg*     (list  30  44  74))   ; selection shade
(setq *c-playhead*   (list 255 208  92))
(setq *c-accent*     (list  54 123 245))
(setq *c-note*       (list  92 200 140))   ; grid note marker
(setq *c-note-text*  (list  16  22  20))   ; text on the note marker
(setq *c-cursor-bg*  (list  44  52  72))   ; cursor column
(setq *c-play-bg*    (list  54  46  78))   ; sounding column
(setq *c-text*       (list 223 227 233))
(setq *c-dim*        (list 138 146 162))
(setq *c-status-bg*  (list  12  14  20))
(setq *c-status-fg*  (list 210 216 226))
