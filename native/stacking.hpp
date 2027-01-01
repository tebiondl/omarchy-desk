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

inline void bringForward(const PHLWINDOW& front) {
    if (!ordinary(front) || Desktop::focusState()->window() != front ||
        g_pSessionLockManager->isSessionLocked() || g_layoutManager->dragController()->target()) return;
    auto& fs = Fullscreen::controller();
    const auto mode = fs->getFullscreenModes(front).internal;
    if (mode == Fullscreen::FSMODE_FULLSCREEN || front->backend().traits().hasModalChild) return;
    const auto covering = fs->getFullscreenWindow(front->m_workspace);
    if (covering && fs->isFullscreen(covering, Fullscreen::FSMODE_FULLSCREEN)) return;
    Desktop::windowState()->raise(front);
    if (covering != front || mode != Fullscreen::FSMODE_MAXIMIZED) return;

    // A maximized client has its own layer. Raising it does not revoke the
    // permission other floaters received when they were last focused.
    // Keep their relative order and normal geometry for the next restore.
    for (const auto& other : Desktop::windowState()->windows()) {
        if (!other || other == front || other->m_workspace != front->m_workspace || !ordinary(other) ||
            !other->fullscreenPolicy().allowedOverFullscreen() ||
            (front->grouping().group() && other->grouping().group() == front->grouping().group())) continue;
        other->fullscreenPolicy().setAllowedOverFullscreen(false);
        other->updateFullscreenInputState();
        if (other->isBlockedByFullscreen()) {
            other->presentation().alpha(Desktop::View::WINDOW_ALPHA_FULLSCREEN)->setValueAndWarp(0.F);
            g_pHyprRenderer->damageWindow(other);
        }
    }
}

inline void start() {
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
