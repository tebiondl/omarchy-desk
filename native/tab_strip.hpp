#pragma once
#include <algorithm>
#include <cmath>
#include <numbers>
#include <string>
#include <vector>
#include <pango/pangocairo.h>
#include "caption.hpp"

namespace desk::tabs {
enum class Action { none, select, close, add, minimize, maximize, closeActive };
struct Hit {
    Action action = Action::none;
    int index = -1;

    caption::Button captionButton() const {
        switch (action) {
            case Action::minimize: return caption::Button::minimize;
            case Action::maximize: return caption::Button::maximize;
            case Action::closeActive: return caption::Button::close;
            default: return caption::Button::none;
        }
    }
};

// One set of logical coordinates for both the pointer and the scaled texture.
struct StripLayout {
    double height, width, plus, right, button;
    int first, count;
    StripLayout(double w, double h, int n, int active) : height(h) {
        right = w;
        button = w >= 320 ? 42 : w >= 208 ? 28 : 0;
        w -= button * 3 + (w >= 320 ? 42 : 0);
        count = std::min(n, std::max(1, int((w - 44) / 86)));
        first = std::clamp(active - count / 2, 0, n - count);
        width = std::min(212., (w - 44) / count);
        plus = 6 + width * count + 18;
    }
    double left(int index) const { return 6 + (index-first)*width; }
    double slide(double pointer, double grab) const {
        return std::clamp(pointer-grab, 6., left(first+count-1));
    }
    int destination(double pointer, double grab, int size) const {
        // Swap only when the dragged tab's center passes the next boundary.
        const int steps = int(std::floor((pointer-grab-6)/width + .5));
        return std::clamp(first + steps, 0, size-1);
    }
    double detachedX(double pointer, double grab) const {
        return pointer - 6 - std::clamp(grab, 0., width-1);
    }
    Hit hit(double x, double y) const {
        if (y < 0 || y >= height) return {};
        if (x >= right || x < 0) return {};
        if (x >= right-button) return {Action::closeActive};
        if (x >= right-2*button) return {Action::maximize};
        if (x >= right-3*button) return {Action::minimize};
        if (std::abs(x - plus) < 15) return {Action::add};
        if (x < 6 || x >= 6 + width * count) return {};
        const int i = int((x - 6) / width);
        const double dx = 6 + width * (i + 1) - x;
        const bool close = width >= 70 && dx >= 5 && dx <= 25 && std::abs(y - height/2 - 1) <= 10;
        return {close ? Action::close : Action::select, first + i};
    }
};

inline void paintStrip(cairo_t* c, const StripLayout& l, const std::vector<std::string>& labels, int active,
                       bool maximized = false, double radius = 8, double slide = -1, bool folders = false,
                       caption::Button hot = caption::Button::none, bool add = true, bool generic = false) {
    auto color = [&](int rgb) {
        cairo_set_source_rgb(c, (rgb >> 16) / 255., ((rgb >> 8) & 255) / 255., (rgb & 255) / 255.);
    };
    auto line = [&](double x, double y, double u, double v) {
        cairo_move_to(c,x,y);
        cairo_line_to(c,u,v);
        cairo_stroke(c);
    };
    const double h = l.height, cy = h/2 + 1;
    const double r = std::clamp(radius, 0., std::min(h/2, l.right/2));
    cairo_save(c);
    // Only the two outside corners are rounded. The bottom meets the client.
    if (r > 0) {
        constexpr double pi = std::numbers::pi;
        cairo_move_to(c, 0, h);
        cairo_arc(c, r, r, r, pi, 1.5*pi);
        cairo_arc(c, l.right-r, r, r, 1.5*pi, 2*pi);
        cairo_line_to(c, l.right, h);
        cairo_close_path(c);
        cairo_clip(c);
    }
    color(0x12141d);
    cairo_paint(c);
    caption::paintHover(c, hot, l.right, l.button, h);
    auto text = pango_cairo_create_layout(c);
    auto font = pango_font_description_from_string("Segoe UI, Noto Sans, sans-serif");
    pango_font_description_set_absolute_size(font, 12 * PANGO_SCALE);
    pango_layout_set_font_description(text, font);
    pango_layout_set_ellipsize(text, PANGO_ELLIPSIZE_END);
    pango_layout_set_single_paragraph_mode(text, true);
    // Paint the tab held by the pointer last, over its neighbours.
    for (int pass = 0; pass <= l.count; ++pass) {
        const bool current = pass == l.count;
        const int i = current ? active-l.first : pass;
        if (i < 0 || i >= l.count || (!current && i+l.first == active)) continue;
        const double x = current && slide >= 0 ? slide : l.left(i+l.first);
        const double end = x + l.width;
        if (current) {
            color(0x292e42);
            cairo_move_to(c, x-5, h);
            cairo_curve_to(c,x,h,x,h-3,x,h-6);
            cairo_line_to(c,x,10);
            cairo_curve_to(c,x,5,x+2,3,x+7,3);
            cairo_line_to(c,end-7,3);
            cairo_curve_to(c,end-2,3,end,5,end,10);
            cairo_line_to(c,end,h-6);
            cairo_curve_to(c,end,h-3,end,h,end+5,h);
            cairo_fill(c);
        } else if (i && i + l.first - 1 != active) {
            color(0x3c4152);
            cairo_set_line_width(c,1);
            line(x,cy-7,x,cy+7);
        }
        cairo_set_line_cap(c,CAIRO_LINE_CAP_ROUND);
        cairo_set_line_width(c,1.5);
        if (generic) {
            color(current ? 0x92b9ff : 0x8e9abb);
            cairo_rectangle(c,x+11,cy-5,13,10);
            cairo_stroke(c);
        } else if (folders) {
            color(current ? 0xffcf79 : 0xbea373);
            cairo_move_to(c,x+11,cy-5);
            cairo_line_to(c,x+16,cy-5);
            cairo_line_to(c,x+18,cy-3);
            cairo_line_to(c,x+24,cy-3);
            cairo_line_to(c,x+24,cy+5);
            cairo_line_to(c,x+11,cy+5);
            cairo_close_path(c);
            cairo_fill(c);
            color(current ? 0xbc8740 : 0x8c7553);
            line(x+12,cy-1,x+23,cy-1);
        } else {
            color(current ? 0x92b9ff : 0x8e9abb);
            line(x+12,cy-4,x+16,cy);
            line(x+16,cy,x+12,cy+4);
            line(x+18,cy+4,x+23,cy+4);
        }
        if (l.width < 70) continue;
        color(current ? 0xf3f5ff : 0xb5bdd6);
        pango_layout_set_width(text, int((l.width-59) * PANGO_SCALE));
        pango_layout_set_text(text,labels[i].c_str(),-1);
        int th;
        pango_layout_get_pixel_size(text,nullptr,&th);
        cairo_move_to(c,x+31,cy-th/2.);
        pango_cairo_show_layout(c,text);
        cairo_set_line_width(c,1.15);
        line(end-18.5,cy-3.5,end-11.5,cy+3.5);
        line(end-18.5,cy+3.5,end-11.5,cy-3.5);
    }
    color(0xd4daf0);
    cairo_set_line_width(c,1.4);
    if (add) {
        line(l.plus-5,cy,l.plus+5,cy);
        line(l.plus,cy-5,l.plus,cy+5);
    }
    if (l.button > 0) {
        const double x = l.right - l.button/2, y = h/2;
        cairo_set_line_width(c,1.1);
        line(x-4.5,y-4.5,x+4.5,y+4.5);
        line(x-4.5,y+4.5,x+4.5,y-4.5);
        line(x-2*l.button-5,y,x-2*l.button+5,y);
        const double m = x-l.button;
        if (maximized) {
            line(m-2,y-5,m+5,y-5);
            line(m+5,y-5,m+5,y+2);
            cairo_rectangle(c,m-5,y-2,7,7);
        } else cairo_rectangle(c,m-4.5,y-4.5,9,9);
        cairo_stroke(c);
    }
    cairo_restore(c);
    g_object_unref(text);
    pango_font_description_free(font);
}
}
