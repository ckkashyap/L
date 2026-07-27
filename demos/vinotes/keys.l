; demos/vinotes/keys.l -- modal key dispatch (TIMELINE / GRID / COMMAND).
; A single normalised token drives most branches; named keys (arrows, Space,
; Tab, Return, Backspace, Escape) keep their name, and Shift is read from `mod`.

(de vn-shift-char (k)
  (cond
    ((equal k ";") ":")  ((equal k "-") "_")  ((equal k "=") "+")
    ((equal k "[") "{")  ((equal k "]") "}")  ((equal k ",") "<")
    ((equal k ".") ">")  ((equal k "/") "?")  ((equal k "`") "~")
    ((equal k "1") "!")  ((equal k "2") "@")  ((equal k "3") "#")
    ((equal k "4") "$")  ((equal k "5") "%")
    ((equal k "6") (pack (list (char 94))))
    ((equal k "7") "&")  ((equal k "8") "*")
    ((equal k "9") "(")  ((equal k "0") ")")
    ((equal k "'") (pack (list (char 34))))
    (T (upcase k))))

(de tok-of (keyname mod)
  (let ((shift (and mod (not (= (bitand mod 3) 0)))))
    (if (= (string-length keyname) 1)
      (if shift (vn-shift-char keyname) (downcase keyname))
      keyname)))

; ---- TIMELINE: pick the looping section ----
(de keys-timeline (key tok shift)
  (cond
    ((equal tok "h") (sel-move-start (- 0 *sel-step*)))
    ((equal tok "l") (sel-move-start *sel-step*))
    ((equal tok "H") (sel-move-end (- 0 *sel-step*)))
    ((equal tok "L") (sel-move-end *sel-step*))
    ((equal key "Left")  (if shift (sel-move-end (- 0 *sel-step*)) (sel-move-start (- 0 *sel-step*))))
    ((equal key "Right") (if shift (sel-move-end *sel-step*) (sel-move-start *sel-step*)))
    ((or (equal tok "+") (equal tok "=")) (zoom-in)  (setq *msg* (zoom-msg)))
    ((or (equal tok "-") (equal tok "_")) (zoom-out) (setq *msg* (zoom-msg)))
    ((equal tok "z") (zoom-sel) (setq *msg* (zoom-msg)))
    ((equal tok "0") (zoom-fit) (setq *msg* "zoom: full file"))
    ((equal key "Return") (setq *mode* 'grid) (setq *msg* "grid mode"))
    (T NIL)))

; ---- GRID: transcribe onto the step grid ----
(de keys-grid (key tok shift)
  (cond
    ((assoc tok *key-offsets*)
     (let ((m (key->midi tok)))
       (grid-put m)
       (when (not *mute-notes*) (play-note m))))
    ((equal key "Left")      (cursor-move -1))
    ((equal key "Right")     (cursor-move 1))
    ((equal key "Backspace") (grid-backspace))
    ((equal tok ".")         (grid-rest))
    ((equal tok "[")         (octave-shift -1) (setq *msg* (pack (list "octave " (str *octave*)))))
    ((equal tok "]")         (octave-shift 1)  (setq *msg* (pack (list "octave " (str *octave*)))))
    ((equal tok "-")         (grid-resize -1)  (setq *msg* (pack (list "steps " (str *steps*)))))
    ((equal tok "=")         (grid-resize 1)   (setq *msg* (pack (list "steps " (str *steps*)))))
    ((equal tok "0")         (setq *cursor* 0))
    (T NIL)))

; ---- COMMAND: text entry for the ':' line ----
(de keys-command (key tok)
  (cond
    ((equal key "Return")
     (let ((b *cmd-buf*)) (setq *mode* *cmd-ret*) (setq *cmd-buf* "") (cmd-run b)))
    ((equal key "Escape")
     (setq *mode* *cmd-ret*) (setq *cmd-buf* "") (setq *msg* ""))
    ((equal key "Backspace")
     (let ((n (string-length *cmd-buf*)))
       (when (> n 0) (setq *cmd-buf* (sub *cmd-buf* 0 (1- n))))))
    ((equal key "Space") (setq *cmd-buf* (pack (list *cmd-buf* " "))))
    ((and (= (string-length tok) 1) (not (equal tok " ")))
     (setq *cmd-buf* (pack (list *cmd-buf* tok))))
    (T NIL)))

; ---- global + mode routing ----
(de keys-global (key tok shift)
  (cond
    ((equal key "Escape") (setq *running* NIL))
    ((equal tok ":") (setq *cmd-ret* *mode*) (setq *mode* 'command) (setq *cmd-buf* "") (setq *msg* ""))
    ((equal key "Space") (toggle-play))
    ((equal key "Tab") (setq *mode* (if (eq *mode* 'grid) 'timeline 'grid)))
    ((equal tok "\\") (setq *mute-wav* (not *mute-wav*))
                      (setq *msg* (if *mute-wav* "wav muted" "wav on")))
    ((equal tok "'") (setq *mute-notes* (not *mute-notes*))
                     (setq *msg* (if *mute-notes* "notes muted" "notes on")))
    ((eq *mode* 'timeline) (keys-timeline key tok shift))
    ((eq *mode* 'grid) (keys-grid key tok shift))
    (T NIL)))

(de handle-key (key mod)
  (let* ((shift (and mod (not (= (bitand mod 3) 0))))
         (tok (tok-of key mod)))
    (if (eq *mode* 'command)
      (keys-command key tok)
      (keys-global key tok shift))))
