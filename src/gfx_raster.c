/* gfx_raster.c -- pure, platform-neutral antialiased software rasterizer.
 * See gfx_raster.h. No interpreter or OS headers: standalone & testable. */

#include "gfx_raster.h"
#include <math.h>
#include <stdlib.h>

/* ------------------------------------------------------------------ utils */

static inline double rb_clampd(double v, double lo, double hi) {
    return v < lo ? lo : (v > hi ? hi : v);
}
static inline int rb_clampi(int v, int lo, int hi) {
    return v < lo ? lo : (v > hi ? hi : v);
}

/* Coverage from a signed distance (negative = inside). A 1px-wide linear ramp
 * centred on the edge gives clean antialiasing without supersampling. */
static inline double rb_cov(double sdist) {
    return rb_clampd(0.5 - sdist, 0.0, 1.0);
}

void rb_blend_px(const RbSurface *s, int x, int y, int r, int g, int b, double cov) {
    if (!s || !s->px) return;
    if (x < 0 || y < 0 || x >= s->w || y >= s->h) return;
    if (cov <= 0.0) return;
    if (cov > 1.0) cov = 1.0;
    uint32_t *dst = &s->px[(size_t)y * (size_t)s->stride + (size_t)x];
    uint32_t d = *dst;
    int dr = (int)((d >> 16) & 0xFF);
    int dg = (int)((d >> 8) & 0xFF);
    int db = (int)(d & 0xFF);
    int nr = (int)(dr + (r - dr) * cov + 0.5);
    int ng = (int)(dg + (g - dg) * cov + 0.5);
    int nb = (int)(db + (b - db) * cov + 0.5);
    nr = rb_clampi(nr, 0, 255);
    ng = rb_clampi(ng, 0, 255);
    nb = rb_clampi(nb, 0, 255);
    *dst = ((uint32_t)nr << 16) | ((uint32_t)ng << 8) | (uint32_t)nb;
}

/* ------------------------------------------------------------- opaque fills */

void rb_clear(const RbSurface *s, int r, int g, int b) {
    if (!s || !s->px) return;
    uint32_t c = ((uint32_t)(r & 0xFF) << 16) | ((uint32_t)(g & 0xFF) << 8) | (uint32_t)(b & 0xFF);
    for (int y = 0; y < s->h; y++) {
        uint32_t *row = &s->px[(size_t)y * (size_t)s->stride];
        for (int x = 0; x < s->w; x++) row[x] = c;
    }
}

void rb_fill_rect(const RbSurface *s, int x, int y, int w, int h, int r, int g, int b) {
    if (!s || !s->px) return;
    uint32_t c = ((uint32_t)(r & 0xFF) << 16) | ((uint32_t)(g & 0xFF) << 8) | (uint32_t)(b & 0xFF);
    int x0 = rb_clampi(x, 0, s->w), x1 = rb_clampi(x + w, 0, s->w);
    int y0 = rb_clampi(y, 0, s->h), y1 = rb_clampi(y + h, 0, s->h);
    for (int yy = y0; yy < y1; yy++) {
        uint32_t *row = &s->px[(size_t)yy * (size_t)s->stride];
        for (int xx = x0; xx < x1; xx++) row[xx] = c;
    }
}

/* ------------------------------------------------------------------ SDFs */

/* Distance from point (px,py) to segment (ax,ay)-(bx,by). */
static double rb_seg_dist(double px, double py, double ax, double ay,
                          double bx, double by) {
    double vx = bx - ax, vy = by - ay;
    double wx = px - ax, wy = py - ay;
    double len2 = vx * vx + vy * vy;
    double t = (len2 > 1e-12) ? (wx * vx + wy * vy) / len2 : 0.0;
    t = rb_clampd(t, 0.0, 1.0);
    double dx = wx - t * vx, dy = wy - t * vy;
    return sqrt(dx * dx + dy * dy);
}

/* Signed distance to an axis-aligned rounded box centred at (cx,cy) with
 * half-extents (hx,hy) and corner radius rad. (Inigo Quilez sdRoundBox.) */
static double rb_sd_rrect(double px, double py, double cx, double cy,
                          double hx, double hy, double rad) {
    double qx = fabs(px - cx) - hx + rad;
    double qy = fabs(py - cy) - hy + rad;
    double ax = qx > 0.0 ? qx : 0.0;
    double ay = qy > 0.0 ? qy : 0.0;
    double outside = sqrt(ax * ax + ay * ay);
    double inside = (qx > qy ? qx : qy);
    if (inside > 0.0) inside = 0.0;
    return outside + inside - rad;
}

/* Iterate the pixels of an integer bbox clipped to the surface, evaluating a
 * signed-distance callback. Implemented inline per-primitive for speed. */

/* ------------------------------------------------------------- primitives */

void rb_aa_line(const RbSurface *s, double x0, double y0, double x1, double y1,
                double width, int r, int g, int b) {
    if (!s || !s->px) return;
    double hw = width * 0.5;
    if (hw < 0.4) hw = 0.4;            /* keep hairlines visible */
    double pad = hw + 1.0;
    int minx = (int)floor(((x0 < x1 ? x0 : x1)) - pad);
    int maxx = (int)ceil(((x0 > x1 ? x0 : x1)) + pad);
    int miny = (int)floor(((y0 < y1 ? y0 : y1)) - pad);
    int maxy = (int)ceil(((y0 > y1 ? y0 : y1)) + pad);
    minx = rb_clampi(minx, 0, s->w - 1); maxx = rb_clampi(maxx, 0, s->w - 1);
    miny = rb_clampi(miny, 0, s->h - 1); maxy = rb_clampi(maxy, 0, s->h - 1);
    for (int y = miny; y <= maxy; y++) {
        for (int x = minx; x <= maxx; x++) {
            double d = rb_seg_dist(x + 0.5, y + 0.5, x0, y0, x1, y1) - hw;
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, x, y, r, g, b, cov);
        }
    }
}

void rb_aa_rrect_fill(const RbSurface *s, double x, double y, double w, double h,
                      double radius, int r, int g, int b) {
    if (!s || !s->px) return;
    double hx = w * 0.5, hy = h * 0.5;
    double cx = x + hx, cy = y + hy;
    double rad = radius;
    double maxr = (hx < hy ? hx : hy);
    if (rad > maxr) rad = maxr;
    if (rad < 0.0) rad = 0.0;
    int minx = rb_clampi((int)floor(x - 1), 0, s->w - 1);
    int maxx = rb_clampi((int)ceil(x + w + 1), 0, s->w - 1);
    int miny = rb_clampi((int)floor(y - 1), 0, s->h - 1);
    int maxy = rb_clampi((int)ceil(y + h + 1), 0, s->h - 1);
    for (int yy = miny; yy <= maxy; yy++) {
        for (int xx = minx; xx <= maxx; xx++) {
            double d = rb_sd_rrect(xx + 0.5, yy + 0.5, cx, cy, hx, hy, rad);
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, xx, yy, r, g, b, cov);
        }
    }
}

void rb_aa_rrect_stroke(const RbSurface *s, double x, double y, double w, double h,
                        double radius, double stroke_w, int r, int g, int b) {
    if (!s || !s->px) return;
    double hx = w * 0.5, hy = h * 0.5;
    double cx = x + hx, cy = y + hy;
    double rad = radius;
    double maxr = (hx < hy ? hx : hy);
    if (rad > maxr) rad = maxr;
    if (rad < 0.0) rad = 0.0;
    double hsw = stroke_w * 0.5;
    if (hsw < 0.4) hsw = 0.4;
    double pad = hsw + 1.0;
    int minx = rb_clampi((int)floor(x - pad), 0, s->w - 1);
    int maxx = rb_clampi((int)ceil(x + w + pad), 0, s->w - 1);
    int miny = rb_clampi((int)floor(y - pad), 0, s->h - 1);
    int maxy = rb_clampi((int)ceil(y + h + pad), 0, s->h - 1);
    for (int yy = miny; yy <= maxy; yy++) {
        for (int xx = minx; xx <= maxx; xx++) {
            double d = fabs(rb_sd_rrect(xx + 0.5, yy + 0.5, cx, cy, hx, hy, rad)) - hsw;
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, xx, yy, r, g, b, cov);
        }
    }
}

void rb_aa_disc(const RbSurface *s, double cx, double cy, double radius,
                int r, int g, int b) {
    if (!s || !s->px) return;
    double pad = radius + 1.0;
    int minx = rb_clampi((int)floor(cx - pad), 0, s->w - 1);
    int maxx = rb_clampi((int)ceil(cx + pad), 0, s->w - 1);
    int miny = rb_clampi((int)floor(cy - pad), 0, s->h - 1);
    int maxy = rb_clampi((int)ceil(cy + pad), 0, s->h - 1);
    for (int yy = miny; yy <= maxy; yy++) {
        for (int xx = minx; xx <= maxx; xx++) {
            double dx = xx + 0.5 - cx, dy = yy + 0.5 - cy;
            double d = sqrt(dx * dx + dy * dy) - radius;
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, xx, yy, r, g, b, cov);
        }
    }
}

void rb_aa_ring(const RbSurface *s, double cx, double cy, double radius,
                double stroke_w, int r, int g, int b) {
    if (!s || !s->px) return;
    double hsw = stroke_w * 0.5;
    if (hsw < 0.4) hsw = 0.4;
    double pad = radius + hsw + 1.0;
    int minx = rb_clampi((int)floor(cx - pad), 0, s->w - 1);
    int maxx = rb_clampi((int)ceil(cx + pad), 0, s->w - 1);
    int miny = rb_clampi((int)floor(cy - pad), 0, s->h - 1);
    int maxy = rb_clampi((int)ceil(cy + pad), 0, s->h - 1);
    for (int yy = miny; yy <= maxy; yy++) {
        for (int xx = minx; xx <= maxx; xx++) {
            double dx = xx + 0.5 - cx, dy = yy + 0.5 - cy;
            double d = fabs(sqrt(dx * dx + dy * dy) - radius) - hsw;
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, xx, yy, r, g, b, cov);
        }
    }
}

void rb_aa_polyline(const RbSurface *s, const double *pts, int n,
                    double width, int closed, int r, int g, int b) {
    if (!s || !pts || n < 2) return;
    for (int i = 0; i + 1 < n; i++)
        rb_aa_line(s, pts[2 * i], pts[2 * i + 1],
                   pts[2 * i + 2], pts[2 * i + 3], width, r, g, b);
    if (closed)
        rb_aa_line(s, pts[2 * (n - 1)], pts[2 * (n - 1) + 1],
                   pts[0], pts[1], width, r, g, b);
}

/* Filled convex polygon, antialiased. Coverage uses the convex SDF = max over
 * edges of the signed distance to each edge's outward-facing supporting line.
 * This is exact along the edges and only sub-pixel soft at the corners, which is
 * exactly what an antialiased fill wants. Edge normals are oriented outward via
 * the centroid, so the caller's winding direction does not matter.
 *
 * Each edge's outward UNIT normal is computed ONCE (the only sqrt cost); the
 * inner pixel loop is then pure multiply-add, with an early-out as soon as a
 * pixel is proven outside -- so large zoomed-in shapes stay fast. */
void rb_aa_convex_fill(const RbSurface *s, const double *pts, int n,
                       int r, int g, int b) {
    if (!s || !s->px || !pts || n < 3) return;
    if (n > 512) n = 512;                       /* matches the L binding's cap */
    double cxx = 0.0, cyy = 0.0;
    for (int i = 0; i < n; i++) { cxx += pts[2 * i]; cyy += pts[2 * i + 1]; }
    cxx /= n; cyy /= n;
    double enx[512], eny[512], eax[512], eay[512];   /* outward unit normal + base */
    int m = 0;
    double minxf = pts[0], maxxf = pts[0], minyf = pts[1], maxyf = pts[1];
    for (int i = 0; i < n; i++) {
        int j = (i + 1) % n;
        double ax = pts[2 * i], ay = pts[2 * i + 1];
        double bx = pts[2 * j], by = pts[2 * j + 1];
        if (ax < minxf) minxf = ax;
        if (ax > maxxf) maxxf = ax;
        if (ay < minyf) minyf = ay;
        if (ay > maxyf) maxyf = ay;
        double nx = -(by - ay), ny = (bx - ax);
        double len = sqrt(nx * nx + ny * ny);
        if (len < 1e-9) continue;               /* skip degenerate edge */
        nx /= len; ny /= len;
        double mx = (ax + bx) * 0.5, my = (ay + by) * 0.5;
        if (nx * (mx - cxx) + ny * (my - cyy) < 0.0) { nx = -nx; ny = -ny; }
        enx[m] = nx; eny[m] = ny; eax[m] = ax; eay[m] = ay; m++;
    }
    if (m < 3) return;
    int minx = rb_clampi((int)floor(minxf - 1), 0, s->w - 1);
    int maxx = rb_clampi((int)ceil(maxxf + 1), 0, s->w - 1);
    int miny = rb_clampi((int)floor(minyf - 1), 0, s->h - 1);
    int maxy = rb_clampi((int)ceil(maxyf + 1), 0, s->h - 1);
    for (int yy = miny; yy <= maxy; yy++) {
        for (int xx = minx; xx <= maxx; xx++) {
            double px = xx + 0.5, py = yy + 0.5;
            double d = -1e30;
            for (int k = 0; k < m; k++) {
                double sd = enx[k] * (px - eax[k]) + eny[k] * (py - eay[k]);
                if (sd > d) {
                    d = sd;
                    if (d >= 0.5) break;        /* outside: coverage already 0 */
                }
            }
            double cov = rb_cov(d);
            if (cov > 0.0) rb_blend_px(s, xx, yy, r, g, b, cov);
        }
    }
}

void rb_aa_quad_bezier(const RbSurface *s, double x0, double y0, double cx, double cy,
                       double x1, double y1, double width, int r, int g, int b) {
    if (!s || !s->px) return;
    /* Segment count from a cheap arc-length estimate; clamp to a sane range. */
    double approx = sqrt((cx - x0) * (cx - x0) + (cy - y0) * (cy - y0)) +
                    sqrt((x1 - cx) * (x1 - cx) + (y1 - cy) * (y1 - cy));
    int segs = (int)(approx / 4.0);
    if (segs < 8) segs = 8;
    if (segs > 96) segs = 96;
    double px = x0, py = y0;
    for (int i = 1; i <= segs; i++) {
        double t = (double)i / (double)segs;
        double mt = 1.0 - t;
        double nx = mt * mt * x0 + 2.0 * mt * t * cx + t * t * x1;
        double ny = mt * mt * y0 + 2.0 * mt * t * cy + t * t * y1;
        rb_aa_line(s, px, py, nx, ny, width, r, g, b);
        px = nx; py = ny;
    }
}
