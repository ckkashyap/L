# ============================================================
# 32-vidraw.l -- vidraw launcher: "Figma meets vi"
#
#   L demos/32-vidraw.l            # open the infinite canvas
#
# A keyboard-first, modal diagramming tool. Boxes and connectors are
# drawn with a pure-C antialiased rasterizer (shared by the Win32 and
# X11 backends), so output is pixel-identical on every platform and
# needs no external graphics library -- L's "portable C, zero deps"
# philosophy. Connectors derive their endpoints from the nodes they
# join, so they stay glued when nodes move.
#
# Free canvas (default):
#   hjkl  move selection      aAoO  add node left/right/below/above
#   1-5   node shape          s     resize mode      c  connect
#   e     edit label          /     jump to node #   :seq  sequence mode
#   pan (hjkl) happens in escape mode when nothing is selected
#
# Sequence mode (:seq):
#   p  add participant   m  new message   t  cycle arrow type
#   i  label             HJKL reorder     d  delete
#   /  find (#=message, p#=participant)   :free  back to canvas
#   in MESSAGE mode: h/l target  H/L origin  Enter place+label
#
# Persistence:  :w file   :e file    Quit: :q
# ============================================================
(load "demos/vidraw/vidraw.l")
