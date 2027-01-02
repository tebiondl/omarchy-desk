#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/layout/LayoutManager.hpp>
#include <hyprland/src/layout/space/Space.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/desktop/state/FocusState.hpp>
#include <hyprland/src/desktop/view/window/WindowBackend.hpp>
#include <hyprland/src/output/Monitor.hpp>
#include <hyprland/src/managers/eventLoop/EventLoopManager.hpp>
#include <hyprland/src/managers/fullscreen/FullscreenController.hpp>
#include <hyprland/src/ipc/s2/S2.hpp>
#include <lua.hpp>
#include <format>
#include "settings.hpp"
#include "geometry.hpp"
#include "terminal_tabs.hpp"
#include "stacking.hpp"
#include "chat_controls.hpp"

namespace {
using namespace desk;
using Target = SP<Layout::ITarget>;
using Weak = WP<Layout::ITarget>;
struct Placement { Weak target; Rect original, snapped; Zone zone; };
std::vector<Placement> placements;
CHyprSignalListener motion, ended;
UP<SEventLoopDoLaterLock> pending;
Weak moving;
std::string preview;

int px(double n) { return static_cast<int>(std::lround(n)); }
Rect rect(CBox b) { return {px(b.x), px(b.y), px(b.w), px(b.h)}; }
Rect content(Target t, Rect r) {
    const auto e = t->window()->getFullWindowReservedArea();
    return {r.x + px(e.topLeft.x), r.y + px(e.topLeft.y),
            r.w - px(e.topLeft.x + e.bottomRight.x), r.h - px(e.topLeft.y + e.bottomRight.y)};
}
bool fits(Target t, Rect r) {
    const auto lo = t->minSize().value_or(Vector2D{}), hi = t->maxSize().value_or(Vector2D{});
    return allowed(r, px(lo.x), px(lo.y), px(hi.x), px(hi.y));
}
bool eligible(Target t) {
    if (!t || !t->space() || !t->floating()) return false;
    auto w = t->window();
    if (!w || !w->mapped() || w->isHidden() || !w->m_monitor.lock() || !w->m_ruleApplicator) return false;
    const auto traits = w->backend().traits();
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    return !traits.modal && !traits.transient && !traits.overrideRedirect && !tags.isTagged("pip") &&
           tags.isTagged("omarchy-floating-workspace") && !w->onSpecialWorkspace() &&
           Fullscreen::controller()->getFullscreenModes(w).internal == Fullscreen::FSMODE_NONE;
}
void announce(std::string value = {}) {
    if (preview == value) return;
    preview = value;
    if (IPC::Socket2::sock()) IPC::Socket2::sock()->postEvent({"deskpreview", value.empty() ? "off" : value});
}
Zone locate(Target t, Vector2D p, bool draw) {
    auto mon = t->window()->m_monitor.lock();
    const Rect screen = rect(mon->logicalBox());
    Zone z = hit(screen, std::floor(p.x), std::floor(p.y), DESK_EDGE, DESK_QUARTERS ? DESK_CORNER : 0);
    if (!DESK_TOP && z == Zone::maximize) z = Zone::none;
    const Rect r = zoneRect(rect(mon->logicalBoxMinusReserved()), z);
    if (z == Zone::none || !fits(t, content(t, r))) {
        if (draw) announce();
        return Zone::none;
    }
    if (draw) announce(std::format("{},{},{},{},{}", mon->m_name, r.x - screen.x, r.y - screen.y, r.w, r.h));
    return z;
}
auto findPlacement(Target t) {
    const Rect now = rect(t->position());
    std::erase_if(placements, [&](auto& p) {
        auto other = p.target.lock();
        return !other || (other == t && (std::abs(p.snapped.w - now.w) > 1 || std::abs(p.snapped.h - now.h) > 1));
    });
    return std::ranges::find_if(placements, [&](auto& p) { return p.target.lock() == t; });
}

bool place(Target t, Zone z, std::optional<Vector2D> release = {}) {
    if (!eligible(t)) return false;
    auto w = t->window();
    auto mon = w->m_monitor.lock();
    const Rect work = rect(mon->logicalBoxMinusReserved());
    const Rect now = rect(t->position());
    auto it = findPlacement(t);
    const Rect original = it == placements.end() ? now : it->original;
    if (z == Zone::maximize) {
        if (!fits(t, content(t, work))) return false;
        Fullscreen::controller()->setFullscreenMode(w, Fullscreen::FSMODE_MAXIMIZED, Fullscreen::FSMODE_MAXIMIZED);
        return true;
    }
    Rect dest = content(t, zoneRect(work, z));
    if (z == Zone::none) {
        if (it == placements.end() || now.w <= 0) return false;
        dest = original;
        if (release) {
            dest.x = px(release->x - (release->x - now.x) * original.w / now.w);
            dest.y = now.y;
        }
        dest = fit(dest, content(t, work));
    }
    if (!fits(t, dest)) return false;
    if (it != placements.end()) placements.erase(it);
    if (z != Zone::none) placements.push_back({t, original, dest, z});
    g_layoutManager->setTargetGeom(CBox{double(dest.x), double(dest.y), double(dest.w), double(dest.h)}, t);
    return true;
}

// The Lua layer owns standard maximize/minimize. Handle only snap geometry here.
int keyboard(lua_State* L) {
    const std::string_view key = luaL_checkstring(L, 1);
    auto w = Desktop::focusState()->window();
    Target t = w ? w->layoutTarget() : nullptr;
    bool done = false;
    if (eligible(t)) {
        const auto prev = findPlacement(t);
        const auto z = prev == placements.end() ? Zone::none : prev->zone;
        if (key == "left" || key == "right") done = place(t, key == "left" ? Zone::left : Zone::right);
        else if (key == "up" || key == "down") {
            // Consume a rejected quarter snap too. Never reinterpret it as minimize.
            if (z != Zone::none) {
                done = true;
                if (!DESK_QUARTERS) place(t, Zone::none);
                else if (z == Zone::left) place(t, key == "up" ? Zone::nw : Zone::sw);
                else if (z == Zone::right) place(t, key == "up" ? Zone::ne : Zone::se);
                else place(t, Zone::none);
            }
        }
    }
    lua_pushboolean(L, done);
    return 1;
}
}

APICALL EXPORT std::string PLUGIN_API_VERSION() { return HYPRLAND_API_VERSION; }
APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    if (std::string(__hyprland_api_get_hash()) != __hyprland_api_get_client_hash())
        throw std::runtime_error("Omarchy Desk needs a rebuild for this Hyprland ABI");
    if (!HyprlandAPI::addLuaFunction(handle, "desk", "snap", keyboard))
        throw std::runtime_error("Failed to register hl.plugin.desk.snap");
    if (DESK_TABS) desk::tabs::start(handle);
    if (DESK_STACK) desk::stacking::start(handle);
    if (DESK_CHAT || DESK_BAMBU || DESK_BAMBU_DRAG || DESK_STEAM || DESK_STEAM_DRAG) desk::caption::start(handle);
    if (DESK_DRAG) {
        auto& events = g_layoutManager->dragController()->m_events;
        motion = events.motion.listen([] {
            const auto& d = g_layoutManager->dragController();
            auto t = d->target();
            if (d->mode() != MBIND_MOVE || d->draggingTiled() || !eligible(t)) {
                moving.reset();
                announce();
                return;
            }
            moving = t;
            locate(t, g_pInputManager->getMouseCoordsInternal(), true);
        });
        ended = events.ended.listen([] {
            announce();
            auto target = moving;
            moving.reset();
            if (!target.lock()) return;
            auto p = g_pInputManager->getMouseCoordsInternal();
            pending = g_pEventLoopManager->doLaterLock([target,p] {
                auto t = target.lock();
                if (eligible(t)) place(t, locate(t, p, false), p);
            });
        });
    }
    return {"omarchy-desk", "Omarchy Desk window controls", "Omarchy Desk contributors", "0.2.0-beta.1"};
}
APICALL EXPORT void PLUGIN_EXIT() {
    desk::caption::stop();
    desk::stacking::stop();
    desk::tabs::stop();
    motion.reset();
    ended.reset();
    pending.reset();
    moving.reset();
    placements.clear();
    announce();
}
