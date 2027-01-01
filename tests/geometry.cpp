#include "../native/geometry.hpp"
#include <cassert>
using namespace desk;

int main() {
    // A 28px strip on a secondary display. Both margins include their boundary.
    constexpr auto detach = [](double x, double y) {
        return tabs::outsideStrip(-800, 10, 800, 28, x, y);
    };
    static_assert(!detach(-400, 24));
    static_assert(!detach(-400, -10) && detach(-400, -10.5));
    static_assert(!detach(-400, 58) && detach(-400, 58.5));
    static_assert(!detach(-820, 24) && detach(-821, 24));
    static_assert(!detach(20, 24) && detach(21, 24));
    constexpr Rect screen{-1920, -100, 1920, 1080};
    static_assert(hit(screen, -1921, -60) == Zone::none);
    static_assert(hit(screen, -1920, 500) == Zone::left);
    static_assert(hit(screen, -1, 200) == Zone::right);
    static_assert(hit(screen, -1000, -99) == Zone::maximize);
    static_assert(hit(screen, -1919, -99) == Zone::nw);
    static_assert(hit(screen, -45, -100) == Zone::ne);
    static_assert(hit(screen, -1900, 979) == Zone::sw);
    static_assert(hit(screen, -6, 953) == Zone::se);
    static_assert(hit(screen, -1000, 979) == Zone::none);
    static_assert(hit(screen, -1908, 201) == Zone::none);
    static_assert(fit({500, 300, 2400, 600}, screen) == Rect{-1920, 300, 1920, 600});
    static_assert(!allowed({0, 0, 400, 100}, 600, 0, 0, 0));
    static_assert(!allowed({0, 0, 700, 500}, 100, 100, 650, 550));
    static_assert(allowed({0, 0, 700, 500}, 700, 500, 0, 0));
    for (int w = 701; w < 2050; ++w) {
        const Rect area{-w, 42, w, w - 42};
        const auto l = zoneRect(area, Zone::left), r = zoneRect(area, Zone::right);
        assert(l.x + l.w == r.x && r.x + r.w == 0 && l.h == area.h && r.h == area.h);
        const auto nw = zoneRect(area, Zone::nw), sw = zoneRect(area, Zone::sw);
        const auto ne = zoneRect(area, Zone::ne), se = zoneRect(area, Zone::se);
        assert(nw.y + nw.h == sw.y && sw.y + sw.h == w);
        assert(nw.x + nw.w == ne.x && sw.x + sw.w == se.x);
        assert(ne.y + ne.h == se.y && se.y + se.h == w && se.x + se.w == 0);
    }
}
