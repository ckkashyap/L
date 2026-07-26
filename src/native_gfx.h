#pragma once
#include <stdint.h>
void      gfx_prims_register(void);
/* Used by tinygl_bridge.c to write its pixel buffer into the offscreen surface.
 * Returns pointer to XRGB8888 row-major pixel data. stride_bytes is row stride. */
uint32_t *gfx_get_offscreen_pixels(int *w, int *h, int *stride_bytes);
void      gfx_mark_pixels_dirty(void);

/* --- Shared antialiased rasterizer bindings (src/gfx_raster_prims.c) -------
 * Registered from each backend's gfx_prims_register(). The glue is platform
 * neutral; these two hooks are the only per-backend pieces it needs. */
void      gfx_raster_register(void);            /* registers sdl-aa-* prims   */
void      gfx_current_rgb(int *r, int *g, int *b); /* current draw colour     */
void      gfx_flush_native(void);               /* flush pending native draws */
