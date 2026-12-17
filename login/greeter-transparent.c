/*
 * Lumen greeter pre-paint backdrop shim.
 *
 * lightdm-webkit2-greeter sets its WebKitWebView background color to opaque
 * black before the theme HTML has painted, which causes a ~0.5s black window
 * while WebKit starts up.  We only need the greeter's GTK window background
 * (set to the Lumen boot frame via ~/.config/gtk-3.0/gtk.css) to remain
 * visible until the Lumen theme paints.  Making the WebKit view's initial
 * background transparent achieves that without touching any greeter theme
 * file.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stddef.h>

typedef struct {
    double red;
    double green;
    double blue;
    double alpha;
} GdkRGBA;

typedef void (*set_background_color_fn)(void *web_view, const GdkRGBA *color);

void
webkit_web_view_set_background_color(void *web_view, const GdkRGBA *color)
{
    static set_background_color_fn real_fn;
    GdkRGBA transparent = { 0.0, 0.0, 0.0, 0.0 };

    if (real_fn == NULL)
        real_fn = (set_background_color_fn)
            dlsym(RTLD_NEXT, "webkit_web_view_set_background_color");

    (void) color;
    if (real_fn != NULL)
        real_fn(web_view, &transparent);
}
