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

inline bool eligible(const PHLWINDOW& w) {
    if (!w || !w->mapped() || !w->isFloating() || w->isHidden() || w->onSpecialWorkspace() ||
        !w->m_ruleApplicator || (!(DESK_CHAT && w->metadata().appID() == "chatgpt") && !((DESK_BAMBU || DESK_BAMBU_DRAG) && bambu(w)))) return false;
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    const auto traits = w->backend().traits();
    return tags.isTagged("desk-hide-titlebar") && tags.isTagged("omarchy-floating-workspace") &&
        !tags.isTagged("pip") && !traits.modal && !traits.transient && !traits.overrideRedirect &&
        Fullscreen::controller()->getFullscreenModes(w).internal != Fullscreen::FSMODE_FULLSCREEN;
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
    if (!eligible(w) || bambu(w)) return; // Bambu paints its own icons and hover states.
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

inline void start() {
    auto& events = Event::bus()->m_events;
    render = events.render.stage.listen(draw);
    motion = events.input.mouse.move.listen([](Vector2D p, Event::SCallbackInfo& info) {
        // Consume the GTK press and start a compositor drag like the tab strip.
        // Leave the release to Hyprland once it owns the move.
        if (pressed.button == Button::drag && (p-down).size() > 4) {
            const auto w = pressed.window.lock();
            pressed = {};
            lastClick.reset();
            if (!info.cancelled && !g_pSessionLockManager->isSessionLocked() && eligible(w) &&
                bambu(w) && Desktop::focusState()->window() == w && !w->backend().traits().hasModalChild &&
                !g_layoutManager->dragController()->target() && w->layoutTarget() && w->layoutTarget()->space())
                g_layoutManager->dragController()->dragBegin(w->layoutTarget(), MBIND_MOVE);
            return;
        }
        auto next = info.cancelled ? Selection{} : at(p);
        if (const auto w = next.window.lock(); w && bambu(w)) next = {};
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
