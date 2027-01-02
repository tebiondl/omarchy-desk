#include "../native/tab_strip.hpp"
#include "../native/caption.hpp"
#include <cassert>
#include <cstdint>

int main() {
    using namespace desk::tabs;
    using desk::caption::Button;
    using desk::caption::hit;
    static_assert(hit(16, 18) == Button::minimize && hit(31.99, 18) == Button::minimize);
    static_assert(hit(32, 18) == Button::maximize && hit(63.99, 18) == Button::maximize);
    static_assert(hit(64, 0) == Button::close && hit(95.99, 35.99) == Button::close);
    static_assert(hit(-1, 18) == Button::none && hit(96, 18) == Button::none);
    static_assert(hit(80, 36) == Button::none && hit(80, -1) == Button::none);
    using desk::caption::steamHit;
    // Steam's 2x desktop UI on a 150% output. Test both icons and the
    // adjacent menu, profile, Big Picture and navigation regions.
    static_assert(steamHit(1118,21,1140,1.5,2)==Button::close);
    static_assert(steamHit(1075,21,1140,1.5,2)==Button::maximize);
    static_assert(steamHit(1033,21,1140,1.5,2)==Button::minimize);
    static_assert(steamHit(430,21,1140,1.5,2)==Button::drag);
    static_assert(steamHit(310,21,1140,1.5,2)==Button::none);
    static_assert(steamHit(800,21,1140,1.5,2)==Button::none);
    static_assert(steamHit(980,21,1140,1.5,2)==Button::none);
    static_assert(steamHit(430,45,1140,1.5,2)==Button::none);
    static_assert(steamHit(820,16,820,1,1)==Button::none);
    static_assert(steamHit(804,16,820,1,1)==Button::close);
    static_assert(steamHit(772,16,820,1,1)==Button::maximize);
    static_assert(steamHit(740,16,820,1,1)==Button::minimize);
    static_assert(steamHit(740,32,820,1,1)==Button::none);
    using desk::caption::bambuHit;
    // 150% XWayland output with Bambu's single- and double-scale GTK layouts.
    static_assert(bambuHit(809,10,820,1.5,1064,686)==Button::close);
    static_assert(bambuHit(789,10,820,1.5,1064,686)==Button::maximize);
    static_assert(bambuHit(769,10,820,1.5,1064,686)==Button::minimize);
    static_assert(bambuHit(798,19,820,1.5,2000,1200)==Button::close);
    static_assert(bambuHit(758,19,820,1.5,2000,1200)==Button::maximize);
    static_assert(bambuHit(718,19,820,1.5,2000,1200)==Button::minimize);
    static_assert(bambuHit(400,10,820,1.5,1064,686)==Button::drag);
    static_assert(bambuHit(130,10,820,1.5,1064,686)==Button::none);
    static_assert(bambuHit(809,25,820,1.5,1064,686)==Button::none);
    static_assert(bambuHit(809,10,820,1.5,440,260)==Button::none);
    StripLayout l(820, 28, 3, 1);
    assert(l.hit(110,15).action == Action::select);
    assert(l.hit(6+l.width-15,15).action == Action::close);
    assert(l.hit(6+l.width-15,1).action == Action::select);
    assert(l.hit(240,15).index == 1);
    assert(l.hit(l.plus,15).action == Action::add);
    assert(l.hit(800,15).action == Action::closeActive);
    assert(l.hit(758,15).action == Action::maximize);
    assert(l.hit(714,15).action == Action::minimize);
    assert(l.hit(670,15).action == Action::none);
    assert(l.hit(6+l.width-15,15).captionButton() == Button::none);
    assert(l.hit(l.plus,15).captionButton() == Button::none);
    // A one-tab window has two distinct move handles. Only the tab can join.
    StripLayout single(650, 28, 1, 0);
    assert(single.hit(63, 14).action == Action::select);
    assert(single.hit(325, 14).action == Action::none);
    assert(single.hit(single.plus, 14).action == Action::add);
    const double grab = 37;
    assert(l.destination(l.left(1)+grab+.49*l.width,grab,3)==1);
    assert(l.destination(l.left(1)+grab+.51*l.width,grab,3)==2);
    assert(l.destination(l.left(1)+grab-.51*l.width,grab,3)==0);
    assert(l.slide(191,grab)==154);
    assert(l.slide(800,grab)==l.left(2));
    assert(l.detachedX(-200,grab)+6+grab==-200);
    for (int w : {90, 160, 320, 820, 1200}) {
        for (int n=1; n<=30; ++n) for (int i=0; i<n; ++i) {
            StripLayout a(w,28,n,i);
            assert(a.first<=i && i<a.first+a.count && a.first+a.count<=n);
            assert(a.plus+15<=w && a.hit(a.plus,14).action==Action::add);
            assert(a.hit(6+(i-a.first+.5)*a.width,14).index==i);
        }
    }
    auto surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1230,42);
    auto cr = cairo_create(surface);
    cairo_scale(cr,1.5,1.5);
    paintStrip(cr,l,{"Terminal", "bash  ~ / Coding", "Servidor de desarrollo local — proyecto"},1);
    cairo_surface_flush(surface);
    auto pixel = [&](int x, int y) {
        auto row = cairo_image_surface_get_data(surface) + y*cairo_image_surface_get_stride(surface);
        return reinterpret_cast<const uint32_t*>(row)[x];
    };
    auto alpha = [&](int x, int y) { return pixel(x,y) >> 24; };
    for (int x : {0, 1229}) {
        assert(alpha(x,0)==0);
        assert(alpha(x,15)==255 && alpha(x,41)==255);
    }
    assert(alpha(615,0)==255);
    assert(cairo_surface_write_to_png(surface,"build/tabs.png")==CAIRO_STATUS_SUCCESS);
    paintStrip(cr,l,{"Terminal", "Shell", "Servidor"},0,false,0);
    cairo_surface_flush(surface);
    assert(alpha(0,0)==255 && alpha(1229,0)==255);
    paintStrip(cr,l,{"Documents", "Projects", "Downloads"},0,false,8,-1,true);
    cairo_surface_flush(surface);
    auto row = cairo_image_surface_get_data(surface) + 25*cairo_image_surface_get_stride(surface);
    assert(reinterpret_cast<const uint32_t*>(row)[30] == 0xffffcf79);
    assert(cairo_surface_write_to_png(surface,"build/folders.png")==CAIRO_STATUS_SUCCESS);
    // At 150% scale, compare each cell with ChatGPT's background, away from the glyphs.
    for (int width : {260, 820}) {
        StripLayout bar(width, 28, 1, 0);
        for (bool folders : {false, true}) {
            for (int cell : {0, 1, 2, 3}) {
                const auto hot = bar.hit(width-(2.5-cell)*bar.button,14).captionButton();
                const auto expected = hit(cell*32+16,18);
                assert(hot == expected);
                cairo_save(cr);
                desk::caption::paint(cr, expected, false, 0);
                cairo_restore(cr);
                cairo_surface_flush(surface);
                const auto reference = pixel(cell*48+6, 6);
                paintStrip(cr,bar,{"Test"},0,true,8,-1,folders,hot);
                cairo_surface_flush(surface);
                for (int i=0; i<3; ++i) {
                    const int x = (width-(3-i)*bar.button+4)*1.5;
                    assert(pixel(x,6) == (i == cell ? reference : 0xff12141d));
                }
            }
        }
    }
    cairo_destroy(cr);
    cairo_surface_destroy(surface);
}
