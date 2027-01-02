#pragma once
#include "caption.hpp"
#include <hyprland/src/config/shared/actions/ConfigActions.hpp>
#include <hyprland/src/config/supplementary/executor/Executor.hpp>
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/pass/TexPassElement.hpp>
#include <linux/input-event-codes.h>

namespace desk::caption {
inline CHyprSignalListener render, button, motion;
struct Selection {
    PHLWINDOWREF window;
    Button button = Button::none;
};
inline Selection pressed, hovered;
inline Vector2D down;
inline PHLWINDOWREF lastClick;
inline uint32_t lastTime = 0;

inline bool bambu(const PHLWINDOW& w) {
    return w->backend().isX11() && w->metadata().appID() == "BambuStudio";
}

inline bool steam(const PHLWINDOW& w) {
    return (DESK_STEAM || DESK_STEAM_DRAG) && w->backend().isX11() && w->metadata().appID() == "steam" &&
        w->m_ruleApplicator->m_tagKeeper.isTagged("omarchy-mode-opened") &&
        !(w->m_state & Desktop::View::WINDOW_STATE_PINNED) && !w->backend().parent();
}

inline bool eligible(const PHLWINDOW& w) {
    if (!w || !w->mapped() || !w->isFloating() || w->isHidden() || w->onSpecialWorkspace() ||
        !w->m_ruleApplicator) return false;
    if (!(DESK_CHAT && w->metadata().appID() == "chatgpt") &&
        !((DESK_BAMBU || DESK_BAMBU_DRAG) && bambu(w)) && !steam(w)) return false;
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    const auto traits = w->backend().traits();
    return tags.isTagged("desk-hide-titlebar") && tags.isTagged("omarchy-floating-workspace") &&
        !tags.isTagged("pip") && !traits.modal && !traits.transient && !traits.overrideRedirect &&
        Fullscreen::controller()->getFullscreenModes(w).internal != Fullscreen::FSMODE_FULLSCREEN;
}

// The workspace's opening size can be smaller than Steam's minimum. The
// client then clips the right edge of its header. Leave later resizes alone.
inline void fitSteam(PHLWINDOW w) {
    if (!eligible(w) || !steam(w) || Fullscreen::controller()->isFullscreen(w)) return;
    const auto target = w->layoutTarget();
    if (!target || !target->space()) return;
    const auto hints = w->backend().geometryHints(Desktop::View::eBackendState::BACKEND_STATE_CURRENT);
    if (!hints.minSize) return;
    const auto area = target->space()->workArea(true);
    const auto box = target->position();
    if (area.empty() || box.empty()) return;
    const Vector2D size{std::min(area.w, std::max(box.w, hints.minSize->x)),
                        std::min(area.h, std::max(box.h, hints.minSize->y))};
    if (size == box.size()) return;
    const auto origin = box.middle() - size / 2;
    const Vector2D pos{std::clamp(origin.x, area.x, area.x + (area.w - size.x)),
                       std::clamp(origin.y, area.y, area.y + (area.h - size.y))};
    g_layoutManager->setTargetGeom(CBox{pos.round(), size}, target);
}

inline CBox bounds(const PHLWINDOW& w) {
    const auto box = w->getWindowMainSurfaceBox();
    if (box.w < 360 || box.h < 180) return {};
    return {box.x + box.w - width, box.y, width, height};
}

inline Selection at(Vector2D p) {
    if (g_pSessionLockManager->isSessionLocked() || g_pInputManager->m_lastFocusOnLS ||
        g_layoutManager->dragController()->target()) return {};
    const auto w = Desktop::viewState()->hitTest().windowAt(p, Desktop::View::ALLOW_FLOATING |
        Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS);
    if (!eligible(w) || w->backend().traits().hasModalChild || w->hasPopupAt(p)) return {};
    if (steam(w)) {
        const auto box = w->getWindowMainSurfaceBox();
        if (!box.containsPoint(p)) return {};
        const auto action = steamHit(p.x-box.x, p.y-box.y, box.w, w->backend().surfaceScale(), DESK_STEAM_SCALE);
        if (action == Button::drag ? !DESK_STEAM_DRAG : !DESK_STEAM) return {};
        return action == Button::none ? Selection{} : Selection{w,action};
    }
    if (bambu(w)) {
        const auto box = w->getWindowMainSurfaceBox();
        const double scale = w->backend().surfaceScale();
        const auto hints = w->backend().geometryHints(Desktop::View::eBackendState::BACKEND_STATE_CURRENT);
        if (!hints.minSize || !box.containsPoint(p) || w->backend().parent()) return {};
        const auto minimum = *hints.minSize * scale;
        const auto action = bambuHit(p.x-box.x, p.y-box.y, box.w, scale, minimum.x, minimum.y);
        if (action == Button::drag ? !DESK_BAMBU_DRAG : !DESK_BAMBU) return {};
        return action == Button::none ? Selection{} : Selection{w,action};
    }
    const auto box = bounds(w);
    if (box.empty()) return {};
    const auto action = hit(p.x-box.x, p.y-box.y);
    return action == Button::none ? Selection{} : Selection{w, action};
}

struct Artwork {
    SP<Render::ITexture> texture;
    int w = 0, h = 0;
    Button hot = Button::none;
    bool maximized = false;
    double radius = 0;
};
inline Artwork saved;

inline void draw(Event::SRenderStageEvent e) {
    if (e.stage != RENDER_POST_WINDOW || !e.context || !e.monitor) return;
    auto& ctx = e.context->get();
    const auto w = ctx.m_data.currentWindow.lock();
    if (!eligible(w) || bambu(w) || steam(w)) return; // Only ChatGPT needs replacement artwork.
    auto box = bounds(w);
    if (box.empty()) return;
    const auto presentation = w->presentation().renderPresentation();
    box.translate(presentation.workspaceOffset + presentation.floatingOffset - e.monitor->m_position);
    box.scale(e.monitor->m_scale).round();
    if (box.empty()) return;
    const auto hot = hovered.window.lock() == w ? hovered.button : Button::none;
    const bool maximized = Fullscreen::controller()->isFullscreen(w);
    const double radius = w->presentation().rounding();
    if (!saved.texture || saved.w != box.w || saved.h != box.h || saved.hot != hot ||
        saved.maximized != maximized || saved.radius != radius) {
        auto surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, box.w, box.h);
        auto c = cairo_create(surface);
        cairo_scale(c, box.w/width, box.h/height);
        paint(c, hot, maximized, radius);
        cairo_destroy(c);
        cairo_surface_flush(surface);
        saved = {g_pHyprRenderer->createTexture(surface), int(box.w), int(box.h), hot, maximized, radius};
        cairo_surface_destroy(surface);
    }
    if (!saved.texture || !saved.texture->ok()) return;
    CTexPassElement::SRenderData data;
    data.tex = saved.texture;
    data.box = box;
    data.a = presentation.alpha * presentation.fadeAlpha;
    data.workspacePresentation = presentation;
    g_pHyprRenderer->addPassElement(ctx, makeUnique<CTexPassElement>(data));
}

inline int fitSteamWindow(lua_State* L) {
    const auto w = static_cast<PHLWINDOWREF*>(luaL_checkudata(L, 1, "HL.Window"))->lock();
    fitSteam(w);
    return 0;
}

inline void beginMove(const PHLWINDOW& w, Vector2D pointer) {
    // Starting a move while maximized places the restored window's centre
    // at the cursor. Keep the grabbed part of Steam's header under it.
    if (steam(w) && Fullscreen::controller()->isFullscreen(w, Fullscreen::FSMODE_MAXIMIZED)) {
        const auto full = w->getWindowMainSurfaceBox();
        if (full.empty()) return;
        (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, w);
        if (!eligible(w) || Fullscreen::controller()->isFullscreen(w) || !w->layoutTarget() ||
            !w->layoutTarget()->space()) return;
        const auto target = w->layoutTarget();
        const auto size = target->position().size();
        const Vector2D grab{(down.x - full.x) * size.x / full.w, down.y - full.y};
        target->setPositionGlobal(CBox{(pointer - grab).round(), size});
        target->warpPositionSize();
    }
    g_layoutManager->dragController()->dragBegin(w->layoutTarget(), MBIND_MOVE);
}

inline void start(HANDLE handle) {
    if ((DESK_STEAM || DESK_STEAM_DRAG) &&
        !HyprlandAPI::addLuaFunction(handle, "desk", "fitSteam", fitSteamWindow))
        throw std::runtime_error("Failed to register hl.plugin.desk.fitSteam");
    auto& events = Event::bus()->m_events;
    if (DESK_CHAT) render = events.render.stage.listen(draw);
    motion = events.input.mouse.move.listen([](Vector2D p, Event::SCallbackInfo& info) {
        // Consume the client press and start a compositor drag like the tab strip.
        // Leave the release to Hyprland once it owns the move.
        if (pressed.button == Button::drag && (p-down).size() > 4) {
            const auto w = pressed.window.lock();
            pressed = {};
            lastClick.reset();
            if (!info.cancelled && !g_pSessionLockManager->isSessionLocked() && eligible(w) &&
                (bambu(w) || steam(w)) && Desktop::focusState()->window() == w && !w->backend().traits().hasModalChild &&
                !g_layoutManager->dragController()->target() && w->layoutTarget() && w->layoutTarget()->space())
                beginMove(w, p);
            return;
        }
        auto next = info.cancelled ? Selection{} : at(p);
        if (const auto w = next.window.lock(); w && (bambu(w) || steam(w))) next = {};
        const auto old = hovered.window.lock(), w = next.window.lock();
        if (w == old && hovered.button == next.button) return;
        hovered = next;
        if (old && old->mapped()) g_pHyprRenderer->damageWindow(old);
        if (w && w != old) g_pHyprRenderer->damageWindow(w);
    });
    button = events.input.mouse.button.listen([](IPointer::SButtonEvent e, Event::SCallbackInfo& info) {
        if (e.button != BTN_LEFT) return;
        const auto previous = pressed;
        pressed = {};
        if (info.cancelled) return;
        const auto next = at(g_pInputManager->getMouseCoordsInternal());
        const auto w = next.window.lock();
        if (e.state == WL_POINTER_BUTTON_STATE_PRESSED) {
            constexpr auto modifiers = Input::HL_MODIFIER_SHIFT | Input::HL_MODIFIER_META |
                                       Input::HL_MODIFIER_CTRL | Input::HL_MODIFIER_ALT;
            if (next.button != Button::drag) lastClick.reset();
            if (!w || (g_pInputManager->getModsFromAllKBs() & modifiers)) return;
            pressed = next;
            if (next.button == Button::drag) {
                const auto p = g_pInputManager->getMouseCoordsInternal();
                if (lastClick.lock() == w && e.timeMs-lastTime < 350 && (p-down).size() < 5) {
                    lastClick.reset();
                    pressed = {};
                    info.cancelled = true;
                    (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, w);
                    return;
                }
                down = p;
                lastTime = e.timeMs;
                lastClick = w;
            }
            info.cancelled = true;
            Desktop::windowState()->raise(w);
            Desktop::focusState()->fullWindowFocus(w, Desktop::FOCUS_REASON_CLICK);
            return;
        }
        // Never fire when the press began elsewhere or release crosses a boundary.
        if (previous.button == Button::none) return;
        info.cancelled = true;
        if (!w || previous.window.lock() != w || previous.button != next.button) return;
        if (next.button == Button::close) w->sendClose();
        else if (next.button == Button::maximize)
            (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, w);
        else if (next.button == Button::minimize)
            Config::Supplementary::executor()->spawn(std::format("omarchy-hyprland-window-minimize 0x{:x}", reinterpret_cast<uintptr_t>(w.get())));
    });
}

inline void stop() {
    render.reset();
    button.reset();
    motion.reset();
    lastClick.reset();
    saved = {};
    hovered = pressed = {};
}
}
