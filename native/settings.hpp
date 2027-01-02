#pragma once
#include <string>
#include <string_view>
// Standalone development builds use the historical feature set.
// Managed builds supply a header generated from the validated selection.
#ifndef DESK_TABS
#define DESK_TABS true
#define DESK_STACK true
#define DESK_CHAT true
#define DESK_BAMBU true
#define DESK_BAMBU_DRAG true
#define DESK_STEAM false
#define DESK_STEAM_DRAG false
#define DESK_STEAM_SCALE 1
#define DESK_DRAG true
#define DESK_EDGE 12
#define DESK_CORNER 48
#define DESK_QUARTERS true
#define DESK_TOP true
#define DESK_DETACH true
#define DESK_REORDER true
inline std::string deskLaunch(std::string_view) { return {}; }
#endif
