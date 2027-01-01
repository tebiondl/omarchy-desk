#pragma once
#ifndef DESK_DISTANCE
#define DESK_DISTANCE 20
#endif
#include <algorithm>
#include <cmath>

namespace desk {
namespace tabs {
constexpr bool outsideStrip(double x, double y, double w, double h, double px, double py) {
    // Allow drift on either side of the tab strip while reordering.
    constexpr int tolerance = DESK_DISTANCE; // logical pixels
    return px < x - tolerance || px > x + w + tolerance || py < y - tolerance || py > y + h + tolerance;
}
}
struct Rect {
    int x, y, w, h;
    bool operator==(const Rect&) const = default;
};
enum class Zone { none, left, right, nw, ne, sw, se, maximize };

// Input and output use logical coordinates, including negative monitor origins.
constexpr Zone hit(Rect screen, int x, int y, int edge = 12, int corner = 48) {
    const int dx = x - screen.x, dy = y - screen.y;
    if (dx < 0 || dy < 0 || dx >= screen.w || dy >= screen.h) return Zone::none;
    const int rx = screen.w - 1 - dx, by = screen.h - 1 - dy;
    const bool left = dx < edge, right = rx < edge;
    if (left || right || dy < edge || by < edge) {
        if (dy < corner && dx < corner) return Zone::nw;
        if (dy < corner && rx < corner) return Zone::ne;
        if (by < corner && dx < corner) return Zone::sw;
        if (by < corner && rx < corner) return Zone::se;
    }
    if (left) return Zone::left;
    if (right) return Zone::right;
    return dy < edge ? Zone::maximize : Zone::none;
}

constexpr Rect zoneRect(Rect area, Zone zone) {
    if (zone == Zone::maximize || zone == Zone::none) return area;
    const int half = area.w / 2, mid = area.h / 2;
    const bool right = zone == Zone::right || zone == Zone::ne || zone == Zone::se;
    if (right) area.x += half;
    area.w = right ? area.w - half : half;
    if (zone == Zone::sw || zone == Zone::se) {
        area.y += mid;
        area.h -= mid;
    } else if (zone == Zone::nw || zone == Zone::ne) area.h = mid;
    return area;
}

constexpr Rect fit(Rect r, Rect area) {
    r.w = std::min(r.w, area.w);
    r.h = std::min(r.h, area.h);
    r.x = std::clamp(r.x, area.x, area.x + area.w - r.w);
    r.y = std::clamp(r.y, area.y, area.y + area.h - r.h);
    return r;
}

constexpr bool allowed(Rect r, int minW, int minH, int maxW, int maxH) {
    return r.w > 0 && r.h > 0 && r.w >= minW && r.h >= minH &&
        (maxW <= 0 || r.w <= maxW) && (maxH <= 0 || r.h <= maxH);
}
}
