#pragma once
#include <hyprland/src/desktop/state/ViewState.hpp>
#include <hyprland/src/desktop/state/ViewHitTester.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/view/Group.hpp>
#include <hyprland/src/desktop/view/window/WindowGroupMembership.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/view/window/WindowFullscreenPolicy.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/render/decorations/DecorationPositioner.hpp>
#include <hyprland/src/config/shared/actions/ConfigActions.hpp>
#include <hyprland/src/config/supplementary/executor/Executor.hpp>
#include <hyprland/src/layout/target/WindowTarget.hpp>
#include <hyprland/src/protocols/core/Compositor.hpp>
#include <hyprland/src/render/Context.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/pass/TexPassElement.hpp>
#include <linux/input-event-codes.h>
#include "tab_strip.hpp"

namespace desk::tabs {
using Group = Desktop::View::CGroup;
inline CHyprSignalListener beforeMap, button, motion, render, key, dragEnded;
inline PHLWINDOWREF clicked, moving, lastClick, draggedTab;
inline Action pending = Action::none;
inline Vector2D down;
inline uint32_t lastTime = 0;
struct TabDrag {
    PHLWINDOWREF tab;
    WP<Group> group;
    Vector2D grab;
    double left = -1;
    int first = 0;
    bool swapping = false;
};
inline TabDrag drag;

inline void endSlide() {
    auto tab = drag.tab.lock();
    const bool sliding = drag.left >= 0;
    drag = {};
    if (sliding && tab && tab->mapped()) g_pHyprRenderer->damageWindow(tab);
}

inline bool tabWindow(const PHLWINDOW& w) {
    return w && w->mapped() && w->m_ruleApplicator &&
           (w->m_ruleApplicator->m_tagKeeper.isTagged("desk-terminal") ||
            w->m_ruleApplicator->m_tagKeeper.isTagged("desk-files") ||
            w->m_ruleApplicator->m_tagKeeper.isTagged("desk-app-tab"));
}

inline std::string launch(const PHLWINDOW& w) {
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    if (tags.isTagged("desk-files")) return "omarchy-launch-files";
    if (tags.isTagged("desk-terminal")) return "omarchy-launch-terminal";
    return deskLaunch(w->metadata().appID());
}

inline CBox barBox(const PHLWINDOW& w) {
    if (!tabWindow(w) || !w->isFloating() || w->onSpecialWorkspace() ||
        Fullscreen::controller()->getFullscreenModes(w).internal == Fullscreen::FSMODE_FULLSCREEN) return {};
    const auto group = w->grouping().group();
    if (!group || !group->size() || group->current() != w ||
        !std::ranges::all_of(group->windows(), [&](const auto& member) {
            const auto other = member.lock();
            return tabWindow(other) && other->metadata().appID() == w->metadata().appID();
        })) return {};
    auto bar = w->presentation().decoration(DECORATION_GROUPBAR);
    if (!bar) return {};
    auto box = g_pDecorationPositioner->getWindowDecorationBox(bar.get());
    return box.w >= 90 && box.h >= 18 && box.h <= 64 ? box : CBox{};
}

inline std::pair<PHLWINDOW, CBox> stripAt(Vector2D p) {
    if (g_pSessionLockManager->isSessionLocked() || g_pInputManager->m_lastFocusOnLS ||
        g_layoutManager->dragController()->target()) return {};
    const auto w = Desktop::viewState()->hitTest().windowAt(p, Desktop::View::ALLOW_FLOATING |
        Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS);
    const auto strip = barBox(w);
    if (strip.empty() || !strip.containsPoint(p) || w->hasPopupAt(p)) return {};
    return {w, strip};
}

inline PHLWINDOWREF hovered;
inline caption::Button hot = caption::Button::none;

inline void updateHover(Vector2D p, bool enabled) {
    PHLWINDOW next;
    auto control = caption::Button::none;
    if (enabled) {
        const auto [w, strip] = stripAt(p);
        if (w) {
            const auto group = w->grouping().group();
            const StripLayout layout(strip.w, strip.h, group->size(), group->getCurrentIdx());
            control = layout.hit(p.x - strip.x, p.y - strip.y).captionButton();
            if (control != caption::Button::none) next = w;
        }
    }
    const auto old = hovered.lock();
    if (old == next && hot == control) return;
    hovered = next;
    hot = control;
    if (old && old->mapped()) g_pHyprRenderer->damageWindow(old);
    if (next && next != old) g_pHyprRenderer->damageWindow(next);
}

// Hyprland handles a drop after input listeners run. Its native group bar
// otherwise accepts an entire window, including clients unrelated to Desk.
// Limit the lock to that one destination and that one input dispatch.
inline WP<Group> guardedGroup;
inline UP<SEventLoopDoLaterLock> unlockLater;

inline void releaseDropGuard() {
    if (auto group = guardedGroup.lock()) group->setLocked(false);
    guardedGroup.reset();
    unlockLater.reset();
}

inline void guardDrop() {
    const auto& controller = g_layoutManager->dragController();
    const auto target = controller->target();
    if (!target || controller->mode() != MBIND_MOVE) return;
    const auto source = target->window();
    if (!source || !source->mapped()) return;
    const auto p = g_pInputManager->getMouseCoordsInternal();
    const auto dest = Desktop::viewState()->hitTest().windowAt(p, Desktop::View::ALLOW_FLOATING |
        Desktop::View::RESERVED_EXTENTS | Desktop::View::INPUT_EXTENTS, source);
    if (!dest || (!tabWindow(source) && !tabWindow(dest))) return;
    const auto group = dest->grouping().group();
    if (!group || group->locked()) return;
    const auto from = source->grouping().group();
    // A detached tab and a lone tab both move as one-member groups.
    if (source == draggedTab.lock() && tabWindow(source) && from && from->size() == 1 &&
        source->metadata().appID() == dest->metadata().appID() && barBox(dest).containsPoint(p))
        return;

    releaseDropGuard();
    guardedGroup = group;
    group->setLocked(true);
    // Another listener may consume the input without ending the drag.
    unlockLater = g_pEventLoopManager->doLaterLock([] { releaseDropGuard(); });
}

struct CachedStrip {
    WP<Group> group;
    SP<Render::ITexture> texture;
    int width = 0, height = 0, active = -1, count = 0;
    double scale = 0, radius = 0, slide = -1;
    bool maximized = false;
    caption::Button hot = caption::Button::none;
    std::vector<std::string> labels;
};
inline std::vector<CachedStrip> cache;

// Keep Hyprland's normal bottom corners. Redraw only the two small client
// corners directly below the strip using the client's own texture, so the
// join follows terminal theme changes without painting over the text area.
inline void squareJoin(Render::CRenderContext& ctx, const PHLWINDOW& w, const PHLMONITOR& monitor,
                       const Render::SWindowRenderPresentation& presentation, double radius) {
    if (radius <= 0 || !w->wlSurface()) return;
    const auto surface = w->wlSurface()->resource();
    if (!surface || !surface->m_current.texture) return;
    CTexPassElement::SRenderData data;
    data.box = w->getWindowMainSurfaceBox();
    data.box.translate(presentation.workspaceOffset + presentation.floatingOffset - monitor->m_position);
    data.box.scale(monitor->m_scale).round();
    const auto& b = data.box;
    const double side = std::ceil(radius * monitor->m_scale);
    if (side > b.h/2 || side > b.w/2) return;
    data.tex = surface->m_current.texture;
    data.surface = surface;
    data.a = presentation.alpha * presentation.fadeAlpha;
    data.workspacePresentation = presentation;
    data.clipRegion.add(b.x, b.y, side, side).add(b.x + b.w - side, b.y, side, side);
    g_pHyprRenderer->addPassElement(ctx, makeUnique<CTexPassElement>(data));
}

inline void drawStrip(Event::SRenderStageEvent e) {
    // Paint in this window's stacking order. The built-in group decoration
    // owns the reserved space, wheel scrolling and drag/drop destination.
    if (e.stage != RENDER_POST_WINDOW || !e.context || !e.monitor) return;
    auto& ctx = e.context->get();
    const auto w = ctx.m_data.currentWindow.lock();
    auto box = barBox(w);
    if (box.empty()) return;
    const auto group = w->grouping().group();
    const int active = group->getCurrentIdx();
    StripLayout layout(box.w, box.h, group->size(), active);
    const bool held = drag.tab.lock() == w && drag.group.lock() == group;
    if (held) layout.first = std::clamp(drag.first, std::max(0,active-layout.count+1),
                                        std::min(active,int(group->size())-layout.count));
    const double slide = held ? drag.left : -1;
    const auto presentation = w->presentation().renderPresentation();
    const double scale = e.monitor->m_scale;
    box.translate(presentation.workspaceOffset + presentation.floatingOffset - e.monitor->m_position);
    box.scale(scale).round();
    if (box.empty() || box.w > 16384 || box.h > 512) return;
    std::erase_if(cache, [](const auto& item) { return item.group.expired(); });
    auto it = std::ranges::find_if(cache, [&](const auto& item) { return item.group.lock() == group; });
    auto& saved = it == cache.end() ? cache.emplace_back() : *it;
    saved.group = group;
    const bool maximized = Fullscreen::controller()->isFullscreen(w);
    const double radius = w->presentation().rounding();
    const auto highlight = hovered.lock() == w ? hot : caption::Button::none;
    bool changed = highlight != saved.hot || slide != saved.slide || radius != saved.radius ||
        maximized != saved.maximized || !saved.texture || saved.width != box.w || saved.height != box.h ||
        saved.active != active || saved.count != int(group->size()) || saved.scale != scale;
    saved.labels.resize(layout.count);
    for (int i = 0; i < layout.count; ++i) {
        const auto member = group->fromIndex(layout.first + i);
        if (!member) return;
        const auto& title = member->metadata().title();
        if (saved.labels[i] != title) {
            saved.labels[i] = title;
            changed = true;
        }
    }
    if (changed) {
        auto surface = cairo_image_surface_create(CAIRO_FORMAT_ARGB32, box.w, box.h);
        auto c = cairo_create(surface);
        cairo_scale(c, box.w / layout.right, box.h / layout.height);
        paintStrip(c, layout, saved.labels, active, maximized, radius, slide,
                   w->m_ruleApplicator->m_tagKeeper.isTagged("desk-files"), highlight, !launch(w).empty(), w->m_ruleApplicator->m_tagKeeper.isTagged("desk-app-tab"));
        saved.hot = highlight;
        saved.slide = slide;
        saved.radius = radius;
        saved.maximized = maximized;
        cairo_surface_flush(surface);
        saved.texture = g_pHyprRenderer->createTexture(surface);
        cairo_destroy(c);
        cairo_surface_destroy(surface);
        saved.width = box.w;
        saved.height = box.h;
        saved.scale = scale;
        saved.count = group->size();
        saved.active = active;
    }
    if (!saved.texture || !saved.texture->ok()) return;
    squareJoin(ctx, w, e.monitor, presentation, radius);
    CTexPassElement::SRenderData data;
    data.tex = saved.texture;
    data.box = box;
    data.a = presentation.alpha * presentation.fadeAlpha;
    data.workspacePresentation = presentation;
    g_pHyprRenderer->addPassElement(ctx, makeUnique<CTexPassElement>(data));
}

inline bool canDetach(const PHLWINDOW& w) {
    return !barBox(w).empty() && !Desktop::windowState()->groupsLocked() &&
        !w->grouping().group()->locked() && w->grouping().group()->size() > 1 &&
        !g_pSessionLockManager->isSessionLocked() && !g_layoutManager->dragController()->target();
}

// Lua calls this synchronously after a successful add. Warp only the new
// client, never the existing group or any unrelated window animation.
inline int settle(lua_State* L) {
    const auto ref = static_cast<PHLWINDOWREF*>(luaL_checkudata(L, 1, "HL.Window"));
    const auto w = ref->lock();
    if (!tabWindow(w) || !w->isFloating()) return 0;
    const auto group = w->grouping().group();
    if (!group || group->size() < 2 || group->current() != w) return 0;
    w->windowTarget()->warpPositionSize();
    w->presentation().alpha(Desktop::View::WINDOW_ALPHA_FADE)->warp();
    // Refresh task buttons after the new member has reached its final box.
    using Geometry = Desktop::View::IGeometric;
    if (w->geometricBox(Geometry::GEOMETRIC_CURRENT) == w->geometricBox(Geometry::GEOMETRIC_GOAL) &&
        IPC::Socket2::sock())
        IPC::Socket2::sock()->postEvent({"desktabs", "join"});
    return 0;
}

inline void start(HANDLE handle) {
    if (!HyprlandAPI::addLuaFunction(handle, "desk_tabs", "settle", settle))
        throw std::runtime_error("Failed to register hl.plugin.desk_tabs.settle");
    auto& events = Event::bus()->m_events;
    // Block Hyprland's normal first-map insertion only for a focused Desk
    // group. Only the matching app can add a tab through the Lua open handler.
    beforeMap = events.window.openEarly.listen([](PHLWINDOW incoming) {
        const auto active = Desktop::focusState()->window();
        if (tabWindow(active) && active->isFloating() && active->grouping().group())
            incoming->grouping().applyRule("barred");
    });
    render = events.render.stage.listen(drawStrip);
    dragEnded = g_layoutManager->dragController()->m_events.ended.listen([] {
        releaseDropGuard();
        draggedTab.reset();
    });
    // Both buttons and keys (including releasing Super) can finish a move.
    key = events.input.keyboard.key.listen([](IKeyboard::SKeyEvent, Event::SCallbackInfo& info) {
        if (!info.cancelled) guardDrop();
    });
    button = events.input.mouse.button.listen([](IPointer::SButtonEvent e, Event::SCallbackInfo& info) {
        if (!info.cancelled) guardDrop();
        if (e.button != BTN_LEFT && e.button != BTN_MIDDLE) return;
        auto previous = clicked.lock();
        auto action = pending;
        clicked.reset();
        moving.reset();
        pending = Action::none;
        endSlide();
        if (info.cancelled) return;
        const auto p = g_pInputManager->getMouseCoordsInternal();
        const auto [w, strip] = stripAt(p);
        if (!w) return;
        const auto group = w->grouping().group();
        const StripLayout layout(strip.w, strip.h, group->size(), group->getCurrentIdx());
        const auto hit = layout.hit(p.x - strip.x, p.y - strip.y);
        const auto target = hit.index < 0 ? nullptr : group->fromIndex(hit.index);
        const auto control = e.button == BTN_MIDDLE ? Action::close : hit.action;
        const auto recipient = control == Action::close ? target : w;
        if (e.state == WL_POINTER_BUTTON_STATE_RELEASED) {
            if (!previous || previous != recipient || control != action) return;
            if (control == Action::close || control == Action::closeActive)
                previous->sendClose(); // never kill the rest of the group
            else if (control == Action::add && !launch(previous).empty())
                Config::Supplementary::executor()->spawn(
                    launch(previous));
            else if (control == Action::maximize)
                (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, w);
            else if (control == Action::minimize)
                Config::Supplementary::executor()->spawn(std::format("omarchy-hyprland-window-minimize 0x{:x}", reinterpret_cast<uintptr_t>(w.get())));
            return;
        }
        constexpr auto modifiers = Input::HL_MODIFIER_SHIFT | Input::HL_MODIFIER_META |
                                   Input::HL_MODIFIER_CTRL | Input::HL_MODIFIER_ALT;
        if (g_pInputManager->getModsFromAllKBs() & modifiers) {
            // Keep modified left clicks available to the compositor, but never
            // let a middle click close the stock bar's differently sized tab.
            if (e.button == BTN_MIDDLE) info.cancelled = true;
            return;
        }
        info.cancelled = true;
        if (control == Action::select && target) group->setCurrent(target);
        auto current = group->current();
        Desktop::windowState()->raise(current);
        Desktop::focusState()->fullWindowFocus(current, Desktop::FOCUS_REASON_CLICK);
        if (control == Action::select && canDetach(current)) {
            down = p;
            drag.tab = current;
            drag.group = group;
            drag.first = layout.first;
            drag.grab = {p.x - strip.x - layout.left(hit.index), p.y - strip.y};
        } else if (control == Action::none || control == Action::select) {
            if (lastClick.lock() == current && e.timeMs - lastTime < 350 && (down - p).size() < 5) {
                lastClick.reset();
                (void)Config::Actions::fullscreenWindow(Fullscreen::FSMODE_MAXIMIZED, false, current);
            } else {
                lastClick = moving = current;
                pending = control; // keep the press origin even if the pointer crosses a tab
                lastTime = e.timeMs;
                down = p;
            }
        } else {
            clicked = recipient;
            pending = control;
        }
    });
    motion = events.input.mouse.move.listen([](Vector2D p, Event::SCallbackInfo& info) {
        updateHover(p, !info.cancelled && moving.expired() && drag.tab.expired());
        if (auto w = moving.lock(); w && (down - p).size() > 5) {
            moving.reset();
            lastClick.reset();
            if (!info.cancelled && !g_pSessionLockManager->isSessionLocked() && !barBox(w).empty() &&
                !g_layoutManager->dragController()->target() && w->layoutTarget() && w->layoutTarget()->space()) {
                draggedTab.reset();
                if (pending == Action::select) draggedTab = w;
                g_layoutManager->dragController()->dragBegin(w->layoutTarget(), MBIND_MOVE);
            }
            return;
        }
        const auto group = drag.group.lock();
        if (!group || drag.swapping) return;
        auto w = drag.tab.lock();
        if (info.cancelled || !canDetach(w) || w->grouping().group() != group ||
            Desktop::focusState()->window() != w) {
            endSlide();
            return;
        }
        if (drag.left < 0 && (p-down).size() < 5) return;
        const auto strip = barBox(w);
        if (!DESK_DETACH || !outsideStrip(strip.x, strip.y, strip.w, strip.h, p.x, p.y)) {
            const int active = group->getCurrentIdx(), size = group->size();
            StripLayout layout(strip.w, strip.h, size, active);
            layout.first = std::clamp(drag.first, 0, size-layout.count);
            if (!DESK_REORDER) return;
            const int dest = layout.destination(p.x-strip.x, drag.grab.x, size);
            drag.first = layout.first = std::clamp(layout.first, std::max(0,dest-layout.count+1),
                                                   std::min(dest,size-layout.count));
            drag.left = std::round(layout.slide(p.x-strip.x, drag.grab.x));
            // Hyprland swaps adjacent members without unmapping either client.
            // Re-focusing during a swap can recursively emit mouse motion.
            drag.swapping = true;
            for (int i=active; i!=dest && group->current()==w; i += dest>active ? 1 : -1) {
                if (dest>active) group->swapWithNext();
                else group->swapWithLast();
            }
            drag.swapping = false;
            g_pHyprRenderer->damageWindow(w);
            info.cancelled = true;
            return;
        }
        const auto grab = drag.grab;
        endSlide();
        const auto index = group->getCurrentIdx();
        // Removing a member makes Hyprland ask the client for a fresh size.
        // Folio can request the whole monitor. Preserve the floating size.
        const bool maximized = Fullscreen::controller()->isFullscreen(w);
        const auto priorSize = maximized ? w->windowTarget()->lastFloatingSize() : w->layoutTarget()->position().size();
        if (maximized) group->setCurrent(index ? index - 1 : 1);
        if (priorSize.x >= 90 && priorSize.y > 0) w->windowTarget()->rememberFloatingSize(priorSize);
        group->remove(w);
        if (!w->mapped() || !w->layoutTarget() || !w->layoutTarget()->space()) return;
        // Keep the frame on the detached session, even when focus does not
        // change. The new group can still be merged by dropping on a strip.
        if (!w->grouping().group()) Group::create({w});
        w->fullscreenPolicy().setAllowedOverFullscreen(true);
        Desktop::windowState()->raise(w);
        Desktop::focusState()->fullWindowFocus(w, Desktop::FOCUS_REASON_CLICK);
        // Floating targets use client coordinates. Place the new first tab
        // under the original grab point before Hyprland records its hotspot.
        const auto target = w->layoutTarget();
        if (!target || !target->space() || !target->floating()) return;
        const auto size = target->position().size();
        if (size.x < 90 || size.y <= 0) return;
        const StripLayout single(size.x, strip.h, 1, 0);
        const auto pointer = g_pInputManager->getMouseCoordsInternal();
        const Vector2D origin{single.detachedX(pointer.x, grab.x), pointer.y + strip.h - grab.y};
        target->setPositionGlobal(CBox{origin.round(), size});
        target->warpPositionSize();
        draggedTab = w;
        g_layoutManager->dragController()->dragBegin(target, MBIND_MOVE);
        IPC::Socket2::sock()->postEvent({"desktabs", "detach"});
    });
}

inline void stop() {
    key.reset();
    dragEnded.reset();
    releaseDropGuard();
    draggedTab.reset();
    render.reset();
    cache.clear();
    hovered.reset();
    hot = caption::Button::none;
    clicked.reset();
    moving.reset();
    lastClick.reset();
    beforeMap.reset();
    button.reset();
    motion.reset();
    drag = {};
}
}
