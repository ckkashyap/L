/* gfx_raster.h -- pure, platform-neutral software rasterizer.
 *
 * Antialiased 2D primitives that composite directly into a 32-bit XRGB8888
 * pixel buffer (0x00RRGGBB), row-major. This is shared verbatim by the Win32
 * and X11 backends so the output is pixel-identical on every platform, in
 * keeping with L's "portable C, zero external deps" philosophy.
 *
 * Antialiasing is analytic: each primitive has a signed-distance field (SDF);
 * pixel coverage = clamp(0.5 - dist, 0, 1) evaluated at the pixel centre, then
 * src-over blended (opaque source, coverage as alpha) -- the same compositing
 * model L's TTF glyph blitter already uses.
 *
 * This header intentionally pulls in NOTHING but <stdint.h>: the module has no
 * dependency on the interpreter or any OS, so it can be unit-tested headless.
 */
#ifndef GFX_RASTER_H
#define GFX_RASTER_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* A drawable surface. `stride` is the row stride in PIXELS (not bytes). */
typedef struct {
    uint32_t *px;
    int       w;
    int       h;
    int       stride;
} RbSurface;

/* Blend a single coverage-weighted pixel (cov in [0,1]). Clipped to surface. */
void rb_blend_px(const RbSurface *s, int x, int y, int r, int g, int b, double cov);

/* Opaque (aliased) helpers -- for backgrounds, grid dots, status bars. */
void rb_clear(const RbSurface *s, int r, int g, int b);
void rb_fill_rect(const RbSurface *s, int x, int y, int w, int h, int r, int g, int b);

/* Antialiased primitives. Coordinates are in pixels; sub-pixel positions are
 * honoured. Colour components are 0..255. */
void rb_aa_line(const RbSurface *s, double x0, double y0, double x1, double y1,
                double width, int r, int g, int b);
void rb_aa_rrect_fill(const RbSurface *s, double x, double y, double w, double h,
                      double radius, int r, int g, int b);
void rb_aa_rrect_stroke(const RbSurface *s, double x, double y, double w, double h,
                        double radius, double stroke_w, int r, int g, int b);
void rb_aa_disc(const RbSurface *s, double cx, double cy, double radius,
                int r, int g, int b);
void rb_aa_ring(const RbSurface *s, double cx, double cy, double radius,
                double stroke_w, int r, int g, int b);
/* `pts` is a flat array [x0,y0, x1,y1, ...] of `n` points. */
void rb_aa_polyline(const RbSurface *s, const double *pts, int n,
                    double width, int closed, int r, int g, int b);
/* Antialiased filled CONVEX polygon. `pts` is a flat array [x0,y0, ...] of `n`
 * points; winding may be either direction. */
void rb_aa_convex_fill(const RbSurface *s, const double *pts, int n,
                       int r, int g, int b);
void rb_aa_quad_bezier(const RbSurface *s, double x0, double y0, double cx, double cy,
                       double x1, double y1, double width, int r, int g, int b);

#ifdef __cplusplus
}
#endif

#endif /* GFX_RASTER_H */
