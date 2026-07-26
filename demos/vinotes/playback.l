; demos/vinotes/playback.l -- L-driven synced looping. The WAV section and the
; note grid share one clock (audio-time). Each frame we stay ahead by scheduling
; the sliced section via audio-at, and fire step tones monotonically. Muting a
; layer only skips its sound -- the clock keeps running, so timing stays locked.

(setq *lead-ms* 140)
(setq *note-amp* 62)
(setq *wave* 3)                 ; audio-tone waveform: 3 = triangle (mellow)

(de sec-ms  () (max 1 (- *sel-e* *sel-s*)))
(de step-ms () (max 1 (/ (sec-ms) *steps*)))

(de play-note (m)
  (audio-tone *wave* (note-freq m) (max 90 (min 480 (step-ms))) *note-amp*))

(de pb-start ()
  (audio-stop-all)
  (audio-clear)
  (sample-slice *wav-name* 'sec *sel-s* *sel-e*)
  (audio-tone *wave* 440 1 0)                ; kick the mixer clock (silent)
  (setq *loop-t0* (+ (audio-time) *lead-ms*))
  (setq *next-iter* 0)
  (setq *last-step* -1)
  (setq *play-phase* 0)
  (setq *playing* T))

(de pb-stop ()
  (audio-stop-all)
  (setq *playing* NIL))

(de toggle-play () (if *playing* (pb-stop) (pb-start)))

(de pb-resync () (when *playing* (pb-start)))

(de playback-tick ()
  (when *playing*
    (let* ((now (audio-time))
           (Ls (sec-ms))
           (sm (step-ms)))
      ; schedule section iterations up to now + lead
      (while (< (+ *loop-t0* (* *next-iter* Ls)) (+ now *lead-ms*))
        (let ((at (+ *loop-t0* (* *next-iter* Ls))))
          (when (and (not *mute-wav*) (>= at now)) (audio-at at 'sec))
          (setq *next-iter* (1+ *next-iter*))))
      ; fire notes monotonically as the clock passes each step
      (when (> now *loop-t0*)
        (let ((cur (/ (- now *loop-t0*) sm)))
          (while (< *last-step* cur)
            (setq *last-step* (1+ *last-step*))
            (let ((n (grid-note-at *last-step*)))
              (when (and n (not *mute-notes*)) (play-note n))))))
      ; playhead position within the section
      (setq *play-phase* (if (> now *loop-t0*) (mod (- now *loop-t0*) Ls) 0)))))

; grid column currently sounding (for the playhead highlight), or -1
(de cur-step ()
  (if (and *playing* (>= *last-step* 0)) (mod *last-step* *steps*) -1))
