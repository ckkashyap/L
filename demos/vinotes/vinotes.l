; demos/vinotes/vinotes.l -- entry point: load modules, open the window, and run
; the real-time, keyboard-first loop. The frame is composed in the shared CPU
; framebuffer (pure-C antialiasing); audio looping is driven from L.

(load "lib/string.l")
(load "demos/vinotes/util.l")
(load "demos/vinotes/theme.l")
(load "demos/vinotes/notes.l")
(load "demos/vinotes/grid.l")
(load "demos/vinotes/audiofile.l")
(load "demos/vinotes/playback.l")
(load "demos/vinotes/draw.l")
(load "demos/vinotes/file.l")
(load "demos/vinotes/cmd.l")
(load "demos/vinotes/keys.l")

; ---- window + fonts ----
(sdl-window "vinotes" *win-w* *win-h*)
(sdl-font-load "deps/fonts/JetBrainsMono-Regular.ttf" 18)
(setq *small-font* (sdl-font-load "deps/fonts/JetBrainsMono-Regular.ttf" 12))
(sdl-canvas-mode T)                 ; compose the whole frame in pure C, blit once
(setq *audio-ok* (if (audio-init) T NIL))   ; open the output device (required for sound)

; ---- state ----
(setq *wav-name* 'song)
(setq *mode* 'timeline)
(setq *cmd-ret* 'timeline)
(setq *cmd-buf* "")
(setq *tr-path* NIL)
(setq *pending-wav* NIL)
(setq *msg* (if *audio-ok* "select a section, then Tab to transcribe"
                "audio unavailable (no output device) -- visuals only"))
(setq *mute-wav* NIL)
(setq *mute-notes* NIL)
(setq *playing* NIL)
(setq *play-phase* 0)
(setq *loop-t0* 0)
(setq *next-iter* 0)
(setq *last-step* -1)
(setq *octave* 4)
(setq *running* T)

; ---- load a WAV (CLI arg or the bundled demo) and init the grid ----
(setq *wav-path*
  (let ((p (find-wav-arg (if (bound? '*args*) *args* NIL))))
    (if p p "demos/vinotes/demo.wav")))
(load-wav *wav-path*)
(grid-init 16)

; ---- drain every event queued this frame ----
(de poll-all ()
  (let ((ev (sdl-poll)))
    (when ev
      (let ((tp (cdr (assoc "type" ev))))
        (cond
          ((equal tp "quit") (setq *running* NIL))
          ((equal tp "keydown")
           (handle-key (cdr (assoc "key" ev)) (cdr (assoc "mod" ev))))))
      (poll-all))))

; ---- main real-time loop ----
(render)
(while *running*
  (poll-all)
  (playback-tick)
  (render)
  (sdl-delay 16)
  (gc))
(sdl-quit)
(audio-quit)
