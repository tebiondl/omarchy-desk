#pragma once
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/view/window/WindowGroupMembership.hpp>
#include <hyprland/src/desktop/view/window/WindowPresentation.hpp>
#include <hyprland/src/desktop/view/window/WindowFullscreenPolicy.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/render/Renderer.hpp>

namespace desk::stacking {
inline CHyprSignalListener active;
inline UP<SEventLoopDoLaterLock> pending;

inline bool ordinary(const PHLWINDOW& w) {
    if (!w || !w->mapped() || !w->m_workspace || w->onSpecialWorkspace() ||
        !w->isFloating() || w->isHidden() || !w->m_ruleApplicator ||
        (w->m_state & Desktop::View::WINDOW_STATE_PINNED)) return false;
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    const auto traits = w->backend().traits();
    return tags.isTagged("omarchy-floating-workspace") && !tags.isTagged("pip") &&
           !traits.overrideRedirect && !traits.modal && !traits.transient;
}

// The floating layout has already recovered its own restore box. Keep
// the covered client's content at work-area size without writing that size
// back into the layout or the compositor's restore geometry.
inline void keepCoveredSize(const PHLWINDOW& w) {
    const auto& tags = w->m_ruleApplicator->m_tagKeeper;
    if (!tags.isTagged("desk-max-behind") && !tags.isTagged("local-max-behind")) return;
    if (!w->layoutTarget() || !w->layoutTarget()->space() || w->backend().traits().hasModalChild) return;
    auto area = w->layoutTarget()->space()->workArea(true);
    area.round();
    const auto reserved = w->getFullWindowReservedArea();
    const CBox box{area.pos() + reserved.topLeft, area.size() - reserved.topLeft - reserved.bottomRight};
    if (box.empty()) return;
    const auto keep = [&](const PHLWINDOW& member) {
        if (!member || !member->mapped() || member->m_workspace != w->m_workspace) return;
        if (member->geometricBox(Desktop::View::IGeometric::GEOMETRIC_GOAL) == box) return;
        member->setBox(box);
        member->finishAnimation();
        member->sendWindowSize();
    };
    if (const auto group = w->grouping().group()) {
        for (const auto& member : group->windows()) keep(member.lock());
    } else keep(w);
}

// Hyprland clears every floating window's input permission when a new
// maximized surface takes over. Rebuild it from the actual bottom-to-top
// window list. A background reveal may have several windows above it.
inline void syncLayers(const PHLWINDOW& cover) {
    if (!ordinary(cover) || !Fullscreen::controller()->isFullscreen(cover, Fullscreen::FSMODE_MAXIMIZED)) return;
    bool above = false;
    for (const auto& w : Desktop::windowState()->windows()) {
        if (w == cover) above = true;
        if (!w || w->m_workspace != cover->m_workspace || !ordinary(w)) continue;
        if (const auto group = w->grouping().group(); group && group->current() != w) continue;

        auto& policy = w->fullscreenPolicy();
        if (w != cover && policy.allowedOverFullscreen() != above) {
            policy.setAllowedOverFullscreen(above);
            w->updateFullscreenInputState();
            g_pHyprRenderer->damageWindow(w);
        }
        const auto& alpha = w->presentation().alpha(Desktop::View::WINDOW_ALPHA_FULLSCREEN);
        const bool blocked = w->isBlockedByFullscreen();
        if (blocked) keepCoveredSize(w);
        const float opacity = blocked ? 0.F : 1.F;
        if (alpha->value() != opacity || alpha->goal() != opacity) {
            alpha->setValueAndWarp(opacity);
            g_pHyprRenderer->damageWindow(w);
        }
    }
}

// Commit just the compositor's transfer of maximization. Manual resize,
// maximize, restore, snapping and true fullscreen keep their own animations.
inline int settle(lua_State* L) {
    const auto w = static_cast<PHLWINDOWREF*>(luaL_checkudata(L, 1, "HL.Window"))->lock();
    if (!ordinary(w) || g_pSessionLockManager->isSessionLocked() ||
        !Fullscreen::controller()->isFullscreen(w, Fullscreen::FSMODE_MAXIMIZED)) return 0;
    w->windowTarget()->warpPositionSize();
    if (lua_toboolean(L, 2)) w->presentation().alpha(Desktop::View::WINDOW_ALPHA_FADE)->warp();
    if (Desktop::focusState()->window() == w && !w->backend().traits().hasModalChild)
        Desktop::windowState()->raise(w);
    syncLayers(w);
    g_pHyprRenderer->damageWindow(w);
    return 0;
}

inline void bringForward(const PHLWINDOW& front) {
    if (!ordinary(front) || Desktop::focusState()->window() != front ||
        g_pSessionLockManager->isSessionLocked() || g_layoutManager->dragController()->target()) return;
    auto& fs = Fullscreen::controller();
    const auto cover = fs->getFullscreenWindow(front->m_workspace);
    if (front->backend().traits().hasModalChild || (cover && fs->isFullscreen(cover, Fullscreen::FSMODE_FULLSCREEN))) return;
    Desktop::windowState()->raise(front);
    if (cover) syncLayers(cover);
}

inline void start(HANDLE handle) {
    if (!HyprlandAPI::addLuaFunction(handle, "desk_stack", "settle", settle))
        throw std::runtime_error("Failed to register hl.plugin.desk_stack.settle");
    active = Event::bus()->m_events.window.active.listen([](PHLWINDOW w, Desktop::eFocusReason reason) {
        pending.reset();
        if (!w || reason == Desktop::FOCUS_REASON_FFM) return;
        // Let map, fullscreen transfers and click handlers finish before
        // changing the compositor's window list. Never focus a stale client.
        pending = g_pEventLoopManager->doLaterLock([weak = PHLWINDOWREF(w)] {
            bringForward(weak.lock());
        });
    });
}

inline void stop() {
    active.reset();
    pending.reset();
}
}
