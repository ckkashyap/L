; demos/vinotes/audiofile.l -- load a WAV, cache its waveform peaks, and manage
; the looping section selection. All section times are in milliseconds.

(setq *sr* 44100)
(setq *wave-buckets* 236)

(de load-wav (path)
  (sample-load *wav-name* path)
  (setq *wav-path* path)
  (setq *frames* (sample-frames *wav-name*))
  (setq *dur-ms* (if (> *frames* 0) (/ (* *frames* 1000) *sr*) 0))
  (setq *peaks* (if (> *frames* 0) (sample-peaks *wav-name* *wave-buckets*) NIL))
  (setq *sel-s* 0)
  (setq *sel-e* *dur-ms*)
  (setq *sel-step* (max 20 (/ (max 1 *dur-ms*) 80)))
  (clamp-sel))

(de clamp-sel ()
  (when (> *dur-ms* *min-sel*)
    (setq *sel-s* (vn-clamp *sel-s* 0 (- *dur-ms* *min-sel*)))
    (setq *sel-e* (vn-clamp *sel-e* (+ *sel-s* *min-sel*) *dur-ms*))))

(de sel-move-start (d)
  (setq *sel-s* (vn-clamp (+ *sel-s* d) 0 (- *sel-e* *min-sel*)))
  (pb-resync))

(de sel-move-end (d)
  (setq *sel-e* (vn-clamp (+ *sel-e* d) (+ *sel-s* *min-sel*) *dur-ms*))
  (pb-resync))

; milliseconds -> a short "s.d" label, e.g. 1234 -> "1.2s"
(de ms->tm (ms)
  (pack (list (str (/ ms 1000)) "." (str (mod (/ ms 100) 10)) "s")))
