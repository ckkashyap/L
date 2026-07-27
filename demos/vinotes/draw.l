; demos/vinotes/draw.l -- compose one frame: waveform timeline (with selection
; and playhead), the piano-roll step grid (with note names), and the status bar.

(de tl-x (ms) (+ *tl-x* (/ (* (- ms *view-s*) *tl-w*) (max 1 (- *view-e* *view-s*)))))
(de tl-clampx (x) (vn-clamp x *tl-x* (+ *tl-x* *tl-w*)))
(de in-view (ms) (and (>= ms *view-s*) (<= ms *view-e*)))

; ---- waveform timeline ----
(de draw-wave ()
  (let ((i 0) (lst *peaks*)
        (colw (max 1 (/ *tl-w* *wave-buckets*)))
        (half (/ *tl-h* 2)))
    (while lst
      (let* ((p (car lst))
             (bh (/ (* p half) 1000))
             (x (+ *tl-x* (* i colw)))
             (bt (+ *view-s* (/ (* i (- *view-e* *view-s*)) *wave-buckets*)))
             (insel (and (>= bt *sel-s*) (< bt *sel-e*))))
        (when (> bh 0)
          (setcol (if insel *c-wave-sel* *c-wave*))
          (sdl-aa-fill-rect x (- *tl-yc* bh) (max 1 (- colw 1)) (* 2 bh) 1)))
      (setq i (1+ i))
      (setq lst (cdr lst)))))

(de draw-timeline ()
  (setcol *c-panel*) (sdl-fill *tl-x* *tl-y* *tl-w* *tl-h*)
  (let ((xs (tl-clampx (tl-x *sel-s*))) (xe (tl-clampx (tl-x *sel-e*))))
    (when (> xe xs)
      (setcol *c-sel-bg*) (sdl-fill xs *tl-y* (- xe xs) *tl-h*))
    (setcol *c-line*) (sdl-fill *tl-x* *tl-yc* *tl-w* 1)
    (draw-wave)
    (setcol *c-accent*)
    (when (in-view *sel-s*) (sdl-aa-fill-rect (- (tl-x *sel-s*) 1) *tl-y* 2 *tl-h* 0))
    (when (in-view *sel-e*) (sdl-aa-fill-rect (- (tl-x *sel-e*) 1) *tl-y* 2 *tl-h* 0))
    (when *playing*
      (let ((phms (+ *sel-s* *play-phase*)))
        (when (in-view phms)
          (setcol *c-playhead*) (sdl-aa-fill-rect (- (tl-x phms) 1) *tl-y* 2 *tl-h* 0)))))
  (setcol *c-dim*)
  (sdl-text *tl-x* 32
    (pack (list "waveform   loop " (ms->tm *sel-s*) " - " (ms->tm *sel-e*)
                " (" (str (- *sel-e* *sel-s*)) " ms)"
                (if (< (view-span) *dur-ms*)
                  (pack (list "    " (zoom-msg)))
                  "")))
    *small-font*))

; ---- piano-roll grid ----
(de pr-range ()
  (let ((base (* 12 (+ *octave* 1))) (lst *notes*))
    (setq *pr-lo* (- base 2))
    (setq *pr-hi* (+ base 26))
    (while lst
      (let ((n (car lst)))
        (when n
          (when (< n (+ *pr-lo* 1)) (setq *pr-lo* (- n 1)))
          (when (> n (- *pr-hi* 1)) (setq *pr-hi* (+ n 1)))))
      (setq lst (cdr lst)))))

(de pitch-y (m)
  (- *gr-y1* (/ (* (- m *pr-lo*) *gr-h*) (max 1 (- *pr-hi* *pr-lo*)))))

(de draw-grid ()
  (setcol *c-panel*) (sdl-fill *gr-x* *gr-y0* *gr-w* *gr-h*)
  (pr-range)
  ; horizontal guide line + name at every C
  (let ((m *pr-lo*))
    (while (<= m *pr-hi*)
      (when (= (mod m 12) 0)
        (let ((y (pitch-y m)))
          (setcol *c-line*) (sdl-fill *gr-x* y *gr-w* 1)
          (setcol *c-dim*)  (sdl-text (+ *gr-x* 3) (- y 15) (note-name m) *small-font*)))
      (setq m (1+ m))))
  ; step columns
  (let ((i 0) (colw (/ *gr-w* *steps*)) (ps (cur-step)))
    (while (< i *steps*)
      (let ((x (+ *gr-x* (* i colw))))
        (when (= i *cursor*)
          (setcol *c-cursor-bg*) (sdl-fill x *gr-y0* colw *gr-h*))
        (when (= i ps)
          (setcol *c-play-bg*) (sdl-fill x *gr-y0* colw *gr-h*))
        (setcol (if (= (mod i 4) 0) *c-beat* *c-line*))
        (sdl-fill x *gr-y0* 1 *gr-h*)
        (let ((n (vn-nth *notes* i)))
          (when n
            (let ((y (pitch-y n)))
              (setcol *c-note*)
              (sdl-aa-fill-rect (+ x 2) (- y 8) (max 3 (- colw 4)) 16 4)
              (setcol *c-note-text*)
              (sdl-text (+ x 5) (- y 8) (note-name n) *small-font*)))))
      (setq i (1+ i))))
  (setcol *c-dim*)
  (sdl-text *gr-x* 212
    (pack (list "grid   " (str *steps*) " steps    octave " (str *octave*)
                "    step " (str (1+ *cursor*)) "/" (str *steps*)))
    *small-font*))

; ---- status bar ----
(de mode-name ()
  (cond ((eq *mode* 'timeline) "TIMELINE") ((eq *mode* 'grid) "GRID") (T "COMMAND")))

(de status-line ()
  (pack (list "[" (mode-name) "]   " (if *playing* "> PLAY" "= STOP")
              "    wav:" (if *mute-wav* "muted" "on")
              "   notes:" (if *mute-notes* "muted" "on")
              "    " *msg*)))

(de help-line ()
  (cond
    ((eq *mode* 'timeline)
     "h/l loop start   H/L loop end   +/- zoom   z frame-loop   0 full   Space play   Tab->grid   :w save")
    ((eq *mode* 'grid)
     "z s x d c v g b h n j m , notes   . rest   <-/-> cursor   [ ] octave   - = steps   Space play   Tab->timeline")
    (T "commands:  :w [f]  :e f  :open f.wav  :steps N  :q")))

(de draw-status ()
  (setcol *c-status-bg*) (sdl-fill 0 *st-y* *win-w* *st-h*)
  (setcol *c-status-fg*)
  (if (eq *mode* 'command)
    (sdl-text 12 (+ *st-y* 8) (pack (list ":" *cmd-buf* "_")))
    (sdl-text 12 (+ *st-y* 8) (status-line)))
  (setcol *c-dim*)
  (sdl-text 12 (+ *st-y* 27) (help-line) *small-font*))

; ---- whole frame ----
(de render ()
  (setcol *c-bg*) (sdl-clear)
  (setcol *c-text*)
  (sdl-text *tl-x* 12 "vinotes -- figure the melody by ear")
  (draw-timeline)
  (draw-grid)
  (draw-status)
  (sdl-present))
