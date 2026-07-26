; demos/vidraw/grid.l -- Figma-style dotted grid for the current viewport.
; The base spacing is doubled until its on-screen step is >= ~22px, so the
; dot density stays readable (and bounded) at any zoom. Dots are tiny squares
; drawn with the fast opaque fill -- no AA needed at 2-3px.

(de grid-spacing ()
  (let ((sp *grid-base*))
    (while (< (wlen->s sp) 22) (setq sp (* sp 2)))
    sp))

(de draw-grid ()
  (when *grid-on*
    (let* ((sp (grid-spacing))
           (step (wlen->s sp))
           (ix0 (floordiv *cam-x* sp))
           (iy0 (floordiv *cam-y* sp))
           (wx0 (* ix0 sp))
           (wy0 (* iy0 sp))
           (sx0 (w->sx wx0))
           (sy0 (w->sy wy0)))
      (let ((sy sy0) (iy iy0))
        (while (< sy (+ *win-h* step))
          (when (and (>= sy -2) (< sy *win-h*))
            (let ((sx sx0) (ix ix0))
              (while (< sx (+ *win-w* step))
                (when (and (>= sx -2) (< sx *win-w*))
                  (let ((major (and (= (mod ix 5) 0) (= (mod iy 5) 0))))
                    (if major
                      (prog (setcol *c-grid-major*) (sdl-fill (- sx 1) (- sy 1) 3 3))
                      (prog (setcol *c-grid*)       (sdl-fill sx sy 2 2)))))
                (setq sx (+ sx step)) (setq ix (+ ix 1)))))
          (setq sy (+ sy step)) (setq iy (+ iy 1)))))))
