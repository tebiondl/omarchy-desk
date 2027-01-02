#pragma once
#include <algorithm>
#include <cairo.h>
#include <numbers>

namespace desk::caption {
enum class Button { none, minimize, maximize, close, drag };
constexpr int width = 96, height = 36;

constexpr Button hit(double x, double y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return Button::none;
    return x < 32 ? Button::minimize : x < 64 ? Button::maximize : Button::close;
}

// Steam draws three 32px cells in CSS coordinates. The desktop UI zoom
// and the XWayland surface scale are independent, including on HiDPI.
constexpr Button steamHit(double x, double y, double windowWidth, double surfaceScale, double uiScale) {
    if (surfaceScale <= 0 || uiScale <= 0 || x < 0 || x >= windowWidth) return Button::none;
    const double factor = surfaceScale / uiScale;
    const double right = (windowWidth - x) * factor;
    if (y * factor < 0 || y * factor >= 32) return Button::none;
    if (right <= 96) return hit(96 - right, y * factor);
    // Reserve the menus on the left and the account, notifications, Big
    // Picture and navigation controls on the right and below.
    if (x * factor >= 280 && right >= 400 && y * factor >= 3) return Button::drag;
    return Button::none;
}

// Bambu Studio's GTK header uses three 30-unit cells inset two units
// from the right. XWayland reports the GTK minimum size in device pixels.
constexpr Button bambuHit(double x, double y, double windowWidth, double surfaceScale,
                          double minWidth, double minHeight) {
    if (surfaceScale <= 0 || minWidth < 999 || minHeight < 599) return Button::none;
    const int gtkScale = minWidth >= 1999 && minHeight >= 1199 ? 2 : 1;
    const double factor = surfaceScale / gtkScale;
    const double right = (windowWidth - x) * factor;
    // Leave the left toolbar (File, Save, Undo, Redo) and the edge grips alone.
    if (y * factor < 1 || y * factor >= 28 || x * factor < 270 || right < 2) return Button::none;
    if (right < 32) return Button::close;
    if (right < 62) return Button::maximize;
    if (right < 92) return Button::minimize;
    return Button::drag;
}

inline void paintHover(cairo_t* c, Button hot, double right, double cellWidth, double h) {
    if (hot == Button::none || hot == Button::drag || cellWidth <= 0) return;
    if (hot == Button::close) cairo_set_source_rgb(c, .78, .12, .17);
    else cairo_set_source_rgb(c, .23, .23, .23);
    const int column = hot == Button::close ? 1 : hot == Button::maximize ? 2 : 3;
    cairo_rectangle(c, right - column * cellWidth, 0, cellWidth, h);
    cairo_fill(c);
}

inline void paint(cairo_t* c, Button hot, bool maximized, double radius) {
    // Match the 32x36 logical button cells of the Linux desktop app.
    constexpr double pi = std::numbers::pi;
    radius = std::clamp(radius, 0., 16.);
    cairo_move_to(c, 0, 0);
    cairo_line_to(c, width-radius, 0);
    if (radius) cairo_arc(c, width-radius, radius, radius, -pi/2, 0);
    cairo_line_to(c, width, height);
    cairo_line_to(c, 0, height);
    cairo_close_path(c);
    cairo_clip(c);
    cairo_set_source_rgb(c, .09, .09, .09);
    cairo_paint(c);
    paintHover(c, hot, width, width/3, height);
    cairo_set_source_rgb(c, .95, .95, .96);
    cairo_set_line_width(c, 1.25);
    cairo_move_to(c, 11, 22); cairo_line_to(c, 21, 22);
    if (maximized) {
        cairo_rectangle(c, 46, 14, 6, 6);
        cairo_move_to(c, 44, 16); cairo_line_to(c, 44, 22); cairo_line_to(c, 50, 22);
    } else cairo_rectangle(c, 44, 14, 8, 8);
    cairo_move_to(c, 76, 14); cairo_line_to(c, 84, 22);
    cairo_move_to(c, 84, 14); cairo_line_to(c, 76, 22);
    cairo_stroke(c);
}
}
