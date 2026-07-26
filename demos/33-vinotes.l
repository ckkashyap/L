# ============================================================
# 33-vinotes.l -- vinotes: figure out the notes of music, by ear.
#
#   L demos/33-vinotes.l                 # open the bundled demo melody
#   L demos/33-vinotes.l song.wav        # open your own WAV
#
# Load a WAV, see its waveform timeline, select a section that loops,
# and transcribe the melody BY EAR onto a step grid (piano-roll) whose
# loop is synced to the section. Play built-in synth-piano tones to match,
# edit any step, mute either layer to compare, and save/load the result.
#
# The waveform, selection, playhead and note grid are drawn with the same
# pure-C antialiased rasterizer shared by the Win32 and X11 backends, so
# output is pixel-identical everywhere and needs no external library --
# L's "portable C, zero deps" philosophy. Looping is driven from L: each
# period the sliced section is scheduled (audio-at) and the grid's step
# tones (audio-tone) fire on the same mixer clock (audio-time), so audio
# and notes stay locked together.
#
# TIMELINE (pick the section):
#   h / l  or  <- / ->     move the section start
#   H / L  or  shift+<-/-> move the section end
#   Space  audition (loop)     Tab / Enter  go to the grid
#
# GRID (transcribe):
#   z s x d c v g b h n j m ,   lower-octave piano keys (C C# D ... C)
#   q 2 w 3 e r 5 t 6 y 7 u i   one octave up
#   . rest      <- / -> move cursor      Backspace clear+back
#   [ / ] octave down/up        - / = fewer/more steps      0 to step 1
#
# GLOBAL:
#   Space play/pause    Tab switch panes    \ mute wav    ' mute notes
#   : command    Esc quit
#
# COMMANDS:
#   :w [file]   save transcription     :e file   load transcription
#   :open f.wav open a different WAV    :steps N  set the number of steps
#   :q  :q!  :wq
# ============================================================
(load "demos/vinotes/vinotes.l")
