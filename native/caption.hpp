#pragma once
#include <algorithm>
#include <cairo.h>
#include <numbers>

namespace desk::caption {
enum class Button { none, minimize, maximize, close };
constexpr int width = 96, height = 36;

constexpr Button hit(double x, double y) {
    if (x < 0 || y < 0 || x >= width || y >= height) return Button::none;
    return x < 32 ? Button::minimize : x < 64 ? Button::maximize : Button::close;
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
    if (hot != Button::none) {
        if (hot == Button::close) cairo_set_source_rgb(c, .78, .12, .17);
        else cairo_set_source_rgb(c, .23, .23, .23);
        cairo_rectangle(c, 32*(static_cast<int>(hot)-1), 0, 32, height);
        cairo_fill(c);
    }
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
