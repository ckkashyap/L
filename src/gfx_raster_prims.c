/* gfx_raster_prims.c -- L bindings for the pure gfx_raster module.
 *
 * This is the only part of the antialiased-graphics feature that touches the
 * interpreter. It is platform-neutral: it obtains the offscreen XRGB8888 buffer
 * via gfx_get_offscreen_pixels() and the current draw colour via
 * gfx_current_rgb() -- both implemented by whichever backend (Win32 / X11) is
 * compiled in. gfx_raster_register() is called from each backend's
 * gfx_prims_register().
 *
 * All primitives take integer arguments (matching the existing sdl-* set); the
 * antialiasing precision comes from the rasterizer's internal double math, not
 * from float inputs.
 */
#include "picolisp.h"
#include "native_gfx.h"
#include "gfx_raster.h"

/* Build an RbSurface over the live offscreen buffer. Returns 0 if unavailable. */
static int rb_current_surface(RbSurface *s) {
    int w = 0, h = 0, stride_bytes = 0;
    uint32_t *px = gfx_get_offscreen_pixels(&w, &h, &stride_bytes);
    if (!px || w <= 0 || h <= 0) return 0;
    gfx_flush_native();            /* flush any pending native (GDI/Xlib) draws */
    s->px = px;
    s->w = w;
    s->h = h;
    s->stride = stride_bytes / 4;
    return 1;
}

static int rb_arg_int(Val v) {
    if (IS_INT(v)) return INT_VAL(v);
    return 0;
}

/* (sdl-aa-line x1 y1 x2 y2 width) */
static Val prim_aa_line(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    int x1 = rb_arg_int(CAR(args));
    int y1 = rb_arg_int(CADR(args));
    int x2 = rb_arg_int(CADDR(args));
    int y2 = rb_arg_int(CAR(CDDDR(args)));
    int wd = rb_arg_int(CADR(CDDDR(args)));
    rb_aa_line(&s, x1, y1, x2, y2, wd <= 0 ? 1 : wd, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-rect x y w h radius stroke) -- rounded outline */
static Val prim_aa_rect(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    int x  = rb_arg_int(CAR(args));
    int y  = rb_arg_int(CADR(args));
    int w  = rb_arg_int(CADDR(args));
    int h  = rb_arg_int(CAR(CDDDR(args)));
    int rad = rb_arg_int(CADR(CDDDR(args)));
    int sw  = rb_arg_int(CADDR(CDDDR(args)));
    rb_aa_rrect_stroke(&s, x, y, w, h, rad, sw <= 0 ? 1 : sw, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-fill-rect x y w h radius) -- rounded fill */
static Val prim_aa_fill_rect(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    int x  = rb_arg_int(CAR(args));
    int y  = rb_arg_int(CADR(args));
    int w  = rb_arg_int(CADDR(args));
    int h  = rb_arg_int(CAR(CDDDR(args)));
    int rad = rb_arg_int(CADR(CDDDR(args)));
    rb_aa_rrect_fill(&s, x, y, w, h, rad, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-disc cx cy radius) */
static Val prim_aa_disc(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    rb_aa_disc(&s, rb_arg_int(CAR(args)), rb_arg_int(CADR(args)),
               rb_arg_int(CADDR(args)), r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-ring cx cy radius stroke) */
static Val prim_aa_ring(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    int sw = rb_arg_int(CAR(CDDDR(args)));
    rb_aa_ring(&s, rb_arg_int(CAR(args)), rb_arg_int(CADR(args)),
               rb_arg_int(CADDR(args)), sw <= 0 ? 1 : sw, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-poly (x0 y0 x1 y1 ...) width closed) */
#define RB_MAX_POLY 512
static Val prim_aa_poly(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    static double buf[RB_MAX_POLY * 2];
    int n = 0;
    Val lst = CAR(args);
    while (IS_PAIR(lst) && n < RB_MAX_POLY * 2) {
        buf[n++] = (double)rb_arg_int(CAR(lst));
        lst = CDR(lst);
    }
    int width  = rb_arg_int(CADR(args));
    int closed = !IS_NIL(CADDR(args));
    rb_aa_polyline(&s, buf, n / 2, width <= 0 ? 1 : width, closed, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-fill-poly (x0 y0 x1 y1 ...)) -- filled convex polygon */
static Val prim_aa_fill_poly(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    static double buf[RB_MAX_POLY * 2];
    int n = 0;
    Val lst = CAR(args);
    while (IS_PAIR(lst) && n < RB_MAX_POLY * 2) {
        buf[n++] = (double)rb_arg_int(CAR(lst));
        lst = CDR(lst);
    }
    rb_aa_convex_fill(&s, buf, n / 2, r, g, b);
    return NIL_VAL;
}

/* (sdl-aa-bezier x0 y0 cx cy x1 y1 width) -- quadratic */
static Val prim_aa_bezier(Val args, Val env) {
    (void)env;
    RbSurface s;
    if (!rb_current_surface(&s)) return NIL_VAL;
    int r, g, b; gfx_current_rgb(&r, &g, &b);
    int x0 = rb_arg_int(CAR(args));
    int y0 = rb_arg_int(CADR(args));
    int cx = rb_arg_int(CADDR(args));
    int cy = rb_arg_int(CAR(CDDDR(args)));
    int x1 = rb_arg_int(CADR(CDDDR(args)));
    int y1 = rb_arg_int(CADDR(CDDDR(args)));
    int wd = rb_arg_int(CAR(CDDDR(CDDDR(args))));
    rb_aa_quad_bezier(&s, x0, y0, cx, cy, x1, y1, wd <= 0 ? 1 : wd, r, g, b);
    return NIL_VAL;
}

void gfx_raster_register(void) {
    prim_register("sdl-aa-line",      prim_aa_line,      5, 5);
    prim_register("sdl-aa-rect",      prim_aa_rect,      6, 6);
    prim_register("sdl-aa-fill-rect", prim_aa_fill_rect, 5, 5);
    prim_register("sdl-aa-disc",      prim_aa_disc,      3, 3);
    prim_register("sdl-aa-ring",      prim_aa_ring,      4, 4);
    prim_register("sdl-aa-poly",      prim_aa_poly,      3, 3);
    prim_register("sdl-aa-fill-poly", prim_aa_fill_poly, 1, 1);
    prim_register("sdl-aa-bezier",    prim_aa_bezier,    7, 7);
}
