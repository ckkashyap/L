; demos/vinotes/audiofile.l -- load a WAV, cache its waveform peaks, and manage
; the looping section selection. All section times are in milliseconds.

(setq *sr* 44100)
(setq *wave-buckets* 236)
(setq *min-view* 200)       ; smallest visible timeline window (ms) when zoomed in
(setq *def-sel* 4000)       ; default looping section length at load (ms)

; a millisecond position as a frame index
(de ms->frame (ms) (/ (* ms *sr*) 1000))

; The visible timeline window spans [*view-s*, *view-e*] ms (zoom/scroll). The
; cached waveform peaks are always computed for exactly that window, so zooming
; in reveals real detail instead of a stretched whole-file overview.
(de refresh-peaks ()
  (setq *peaks*
    (if (> *frames* 0)
      (sample-peaks *wav-name* *wave-buckets* (ms->frame *view-s*) (ms->frame *view-e*))
      NIL)))

(de load-wav (path)
  (sample-load *wav-name* path)
  (setq *wav-path* path)
  (setq *frames* (sample-frames *wav-name*))
  (setq *dur-ms* (if (> *frames* 0) (/ (* *frames* 1000) *sr*) 0))
  (setq *sel-s* 0)
  (setq *sel-e* (min *dur-ms* *def-sel*))               ; a short loop, not the whole song
  (setq *view-s* 0)
  (setq *view-e* (min *dur-ms* (max 20000 (* (- *sel-e* *sel-s*) 5))))
  (setq *sel-step* (max 1 (/ (view-span) 120)))
  (clamp-sel)
  (refresh-peaks))

(de clamp-sel ()
  (when (> *dur-ms* *min-sel*)
    (setq *sel-s* (vn-clamp *sel-s* 0 (- *dur-ms* *min-sel*)))
    (setq *sel-e* (vn-clamp *sel-e* (+ *sel-s* *min-sel*) *dur-ms*))))

(de sel-move-start (d)
  (setq *sel-s* (vn-clamp (+ *sel-s* d) 0 (- *sel-e* *min-sel*)))
  (view-follow *sel-s*)
  (pb-resync))

(de sel-move-end (d)
  (setq *sel-e* (vn-clamp (+ *sel-e* d) (+ *sel-s* *min-sel*) *dur-ms*))
  (view-follow *sel-e*)
  (pb-resync))

; milliseconds -> a short "s.d" label, e.g. 1234 -> "1.2s"
(de ms->tm (ms)
  (pack (list (str (/ ms 1000)) "." (str (mod (/ ms 100) 10)) "s")))

; ---- timeline zoom + scroll --------------------------------------------------
; These only move the *visible window*; the looping section (*sel-s*/*sel-e*) and
; therefore the grid loop are never changed by zooming.
(de view-span ()   (max 1 (- *view-e* *view-s*)))
(de view-center () (/ (+ *view-s* *view-e*) 2))
(de sel-center ()  (/ (+ *sel-s* *sel-e*) 2))

; keep the window a sane size and fully inside [0,dur], preserving its span
(de view-fix ()
  (let ((sp (- *view-e* *view-s*)))
    (when (> sp *dur-ms*)   (setq sp *dur-ms*))
    (when (< sp *min-view*) (setq sp *min-view*))
    (when (< *view-s* 0) (setq *view-s* 0))
    (setq *view-e* (+ *view-s* sp))
    (when (> *view-e* *dur-ms*)
      (setq *view-e* *dur-ms*)
      (setq *view-s* (max 0 (- *dur-ms* sp))))))

; re-clamp the window, rescale the selection step to the zoom, recompute peaks
(de after-view ()
  (view-fix)
  (setq *sel-step* (max 1 (/ (view-span) 120)))
  (refresh-peaks))

; center a window of `sp` ms on the ms position `c`
(de view-set (c sp)
  (let ((s (vn-clamp sp *min-view* (max *min-view* *dur-ms*))))
    (setq *view-s* (- c (/ s 2)))
    (setq *view-e* (+ *view-s* s))
    (after-view)))

; zoom around the playhead while playing, else around the selection
(de zoom-focus () (if *playing* (+ *sel-s* *play-phase*) (sel-center)))
(de zoom-in ()  (view-set (zoom-focus) (/ (view-span) 2)))
(de zoom-out () (view-set (view-center) (* (view-span) 2)))
(de zoom-fit () (setq *view-s* 0) (setq *view-e* *dur-ms*) (after-view))

; frame the current selection (with a little padding around it)
(de zoom-sel ()
  (let ((pad (max 100 (/ (max *min-view* (- *sel-e* *sel-s*)) 4))))
    (setq *view-s* (max 0 (- *sel-s* pad)))
    (setq *view-e* (min *dur-ms* (+ *sel-e* pad)))
    (after-view)))

; scroll the window so `ms` stays on screen (used when a selection edge is dragged out)
(de view-follow (ms)
  (let ((sp (view-span)))
    (cond
      ((< ms *view-s*)
       (setq *view-s* (max 0 (- ms (/ sp 8)))) (setq *view-e* (+ *view-s* sp)) (after-view))
      ((> ms *view-e*)
       (setq *view-e* (min *dur-ms* (+ ms (/ sp 8)))) (setq *view-s* (- *view-e* sp)) (after-view)))))

; short "view a - b" label for the status area
(de zoom-msg () (pack (list "zoom " (ms->tm *view-s*) " - " (ms->tm *view-e*))))
