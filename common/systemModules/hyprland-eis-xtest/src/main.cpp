#include <src/plugins/PluginAPI.hpp>
#include <src/Compositor.hpp>
#include <src/managers/input/InputManager.hpp>
#include <src/managers/XWaylandManager.hpp>
#include <src/pointer/PointerController.hpp>
#include <src/helpers/time/Time.hpp>
#include <src/debug/log/Logger.hpp>
#ifndef NO_XWAYLAND
#include <src/xwayland/XWayland.hpp>
#include <src/xwayland/Server.hpp>
#endif

#include "Devices.hpp"

#include <libeis.h>
#include <wayland-server-core.h>

#include <cstdlib>
#include <format>
#include <set>
#include <string>
#include <vector>
#include <stdexcept>
#include <cstring>

inline HANDLE PHANDLE = nullptr;

namespace {
    constexpr const char* PLUGIN_NAME = "eis-xtest";

    constexpr uint32_t REGION_SIZE = 1u << 16;

    constexpr double V120_TO_PX = 15.0 / 120.0;

    uint32_t         nowMs() {
        return static_cast<uint32_t>(Time::millis(Time::steadyNow()));
    }

    struct SEisClient {
        eis_client*        client = nullptr;
        eis_device*        rel    = nullptr; // pointer + button + scroll
        eis_device*        abs    = nullptr; // pointer_absolute + button + scroll
        eis_device*        kbd    = nullptr; // keyboard
        std::set<uint32_t> heldKeys;
        std::set<uint32_t> heldButtons;
    };

    struct {
        eis*             ctx    = nullptr;
        wl_event_source* source = nullptr;
        std::string      socketPath;

        SP<CEisPointer>  pointer;
        SP<CEisKeyboard> keyboard;
        bool             pointerFrameDirty = false;

        // buttons currently held on the shared pointer (keys are tracked by IKeyboard itself)
        std::set<uint32_t>       heldButtons;
        std::vector<SEisClient*> clients;
    } g_state;


    void eisLog(eis*, eis_log_priority prio, const char* msg, eis_log_context*) {
        switch (prio) {
            case EIS_LOG_PRIORITY_ERROR: LOG(Log::ERR, "[{}] libeis: {}", PLUGIN_NAME, msg); break;
            case EIS_LOG_PRIORITY_WARNING: LOG(Log::WARN, "[{}] libeis: {}", PLUGIN_NAME, msg); break;
            default: LOG(Log::DEBUG, "[{}] libeis: {}", PLUGIN_NAME, msg); break;
        }
    }

    void pressButton(SEisClient* c, uint32_t button, bool pressed) {
        if (pressed)
            c->heldButtons.insert(button);
        else
            c->heldButtons.erase(button);

        if (pressed == g_state.heldButtons.contains(button))
            return;
        if (pressed)
            g_state.heldButtons.insert(button);
        else
            g_state.heldButtons.erase(button);

        g_state.pointer->m_pointerEvents.button.emit(IPointer::SButtonEvent{
            .timeMs = nowMs(),
            .button = button,
            .state  = pressed ? WL_POINTER_BUTTON_STATE_PRESSED : WL_POINTER_BUTTON_STATE_RELEASED,
        });
        g_state.pointerFrameDirty = true;
    }

    void pressKey(SEisClient* c, uint32_t key, bool pressed) {
        if (pressed)
            c->heldKeys.insert(key);
        else
            c->heldKeys.erase(key);

        g_state.keyboard->sendKey(key, pressed, nowMs());
    }

    void releaseEverything(SEisClient* c) {
        for (auto b : std::set<uint32_t>{c->heldButtons})
            pressButton(c, b, false);
        for (auto k : std::set<uint32_t>{c->heldKeys})
            pressKey(c, k, false);

        if (g_state.pointerFrameDirty) {
            g_state.pointer->m_pointerEvents.frame.emit();
            g_state.pointerFrameDirty = false;
        }
    }

    void motionRelative(double dx, double dy) {
        g_state.pointer->m_pointerEvents.motion.emit(IPointer::SMotionEvent{
            .timeMs  = nowMs(),
            .delta   = {dx, dy},
            .unaccel = {dx, dy},
            .device  = g_state.pointer,
        });
        g_state.pointerFrameDirty = true;
    }

    void motionAbsolute(double x, double y) {
        Vector2D pos = {x, y};
#ifndef NO_XWAYLAND
        if (g_pXWaylandManager)
            pos = g_pXWaylandManager->xwaylandToWaylandCoords(pos);
#endif
        Pointer::pointerController()->warpTo(pos, true);
        g_pInputManager->simulateMouseMovement();
        g_state.pointerFrameDirty = true;
    }

    void scroll(double dx, double dy, int32_t v120x, int32_t v120y, bool discrete) {
        auto emitAxis = [&](wl_pointer_axis axis, double delta, int32_t v120) {
            if (delta == 0 && v120 == 0)
                return;
            g_state.pointer->m_pointerEvents.axis.emit(IPointer::SAxisEvent{
                .timeMs        = nowMs(),
                .source        = discrete ? WL_POINTER_AXIS_SOURCE_WHEEL : WL_POINTER_AXIS_SOURCE_CONTINUOUS,
                .axis          = axis,
                .delta         = delta,
                .deltaDiscrete = v120,
            });
            g_state.pointerFrameDirty = true;
        };

        emitAxis(WL_POINTER_AXIS_HORIZONTAL_SCROLL, dx, v120x);
        emitAxis(WL_POINTER_AXIS_VERTICAL_SCROLL, dy, v120y);
    }


    SEisClient* clientData(eis_client* client) {
        return static_cast<SEisClient*>(eis_client_get_user_data(client));
    }

    eis_device* addDevice(eis_seat* seat, const char* name, std::initializer_list<eis_device_capability> caps, bool withRegion) {
        eis_device* dev = eis_seat_new_device(seat);
        eis_device_configure_name(dev, name);
        eis_device_configure_type(dev, EIS_DEVICE_TYPE_VIRTUAL);
        for (auto cap : caps)
            eis_device_configure_capability(dev, cap);

        if (withRegion) {
            eis_region* region = eis_device_new_region(dev);
            eis_region_set_offset(region, 0, 0);
            eis_region_set_size(region, REGION_SIZE, REGION_SIZE);
            eis_region_add(region);
            eis_region_unref(region);
        }

        eis_device_add(dev);
        eis_device_resume(dev);
        return dev;
    }

    void dropDevice(eis_device*& dev) {
        if (!dev)
            return;
        eis_device_remove(dev);
        dev = eis_device_unref(dev);
    }

    void onSeatBind(eis_event* e) {
        auto* c = clientData(eis_event_get_client(e));
        if (!c)
            return;

        eis_seat*  seat    = eis_event_get_seat(e);
        const bool WANTREL = eis_event_seat_has_capability(e, EIS_DEVICE_CAP_POINTER);
        const bool WANTABS = eis_event_seat_has_capability(e, EIS_DEVICE_CAP_POINTER_ABSOLUTE);
        const bool WANTKBD = eis_event_seat_has_capability(e, EIS_DEVICE_CAP_KEYBOARD);

        if (WANTREL && !c->rel)
            c->rel = addDevice(seat, "eis-xtest relative pointer", {EIS_DEVICE_CAP_POINTER, EIS_DEVICE_CAP_BUTTON, EIS_DEVICE_CAP_SCROLL}, false);
        else if (!WANTREL)
            dropDevice(c->rel);

        if (WANTABS && !c->abs)
            c->abs = addDevice(seat, "eis-xtest absolute pointer", {EIS_DEVICE_CAP_POINTER_ABSOLUTE, EIS_DEVICE_CAP_BUTTON, EIS_DEVICE_CAP_SCROLL}, true);
        else if (!WANTABS)
            dropDevice(c->abs);

        if (WANTKBD && !c->kbd)
            c->kbd = addDevice(seat, "eis-xtest keyboard", {EIS_DEVICE_CAP_KEYBOARD}, false);
        else if (!WANTKBD)
            dropDevice(c->kbd);
    }

    void onClientConnect(eis_client* client) {
        const char* name = eis_client_get_name(client);

        if (!eis_client_is_sender(client)) {
            LOG(Log::DEBUG, "[{}] rejecting receiver client {}", PLUGIN_NAME, name ? name : "?");
            eis_client_disconnect(client);
            return;
        }

        LOG(Log::DEBUG, "[{}] accepting client {}", PLUGIN_NAME, name ? name : "?");

        auto* c   = new SEisClient();
        c->client = eis_client_ref(client);
        eis_client_set_user_data(client, c);
        g_state.clients.push_back(c);

        eis_client_connect(client);

        eis_seat* seat = eis_client_new_seat(client, "hyprland");
        eis_seat_configure_capability(seat, EIS_DEVICE_CAP_POINTER);
        eis_seat_configure_capability(seat, EIS_DEVICE_CAP_POINTER_ABSOLUTE);
        eis_seat_configure_capability(seat, EIS_DEVICE_CAP_BUTTON);
        eis_seat_configure_capability(seat, EIS_DEVICE_CAP_SCROLL);
        eis_seat_configure_capability(seat, EIS_DEVICE_CAP_KEYBOARD);
        eis_seat_add(seat);
        eis_seat_unref(seat);
    }

    void destroyClient(eis_client* client) {
        auto* c = clientData(client);
        if (!c)
            return;

        releaseEverything(c);
        dropDevice(c->rel);
        dropDevice(c->abs);
        dropDevice(c->kbd);

        eis_client_set_user_data(client, nullptr);
        eis_client_unref(c->client);
        std::erase(g_state.clients, c);
        delete c;
    }

    void handleEvent(eis_event* e) {
        eis_client* client = eis_event_get_client(e);
        SEisClient* c      = client ? clientData(client) : nullptr;

        switch (eis_event_get_type(e)) {
            case EIS_EVENT_CLIENT_CONNECT: onClientConnect(client); break;
            case EIS_EVENT_CLIENT_DISCONNECT:
                LOG(Log::DEBUG, "[{}] client {} disconnected", PLUGIN_NAME, eis_client_get_name(client) ? eis_client_get_name(client) : "?");
                destroyClient(client);
                eis_client_disconnect(client);
                break;
            case EIS_EVENT_SEAT_BIND: onSeatBind(e); break;
            case EIS_EVENT_DEVICE_CLOSED: {
                if (!c)
                    break;
                eis_device* dev = eis_event_get_device(e);
                if (dev == c->rel)
                    dropDevice(c->rel);
                else if (dev == c->abs)
                    dropDevice(c->abs);
                else if (dev == c->kbd)
                    dropDevice(c->kbd);
                else
                    eis_device_remove(dev);
                break;
            }
            case EIS_EVENT_POINTER_MOTION: motionRelative(eis_event_pointer_get_dx(e), eis_event_pointer_get_dy(e)); break;
            case EIS_EVENT_POINTER_MOTION_ABSOLUTE: motionAbsolute(eis_event_pointer_get_absolute_x(e), eis_event_pointer_get_absolute_y(e)); break;
            case EIS_EVENT_BUTTON_BUTTON:
                if (c)
                    pressButton(c, eis_event_button_get_button(e), eis_event_button_get_is_press(e));
                break;
            case EIS_EVENT_SCROLL_DISCRETE: {
                const int32_t X = eis_event_scroll_get_discrete_dx(e), Y = eis_event_scroll_get_discrete_dy(e);
                scroll(X * V120_TO_PX, Y * V120_TO_PX, X, Y, true);
                break;
            }
            case EIS_EVENT_SCROLL_DELTA: scroll(eis_event_scroll_get_dx(e), eis_event_scroll_get_dy(e), 0, 0, false); break;
            case EIS_EVENT_KEYBOARD_KEY:
                if (c)
                    pressKey(c, eis_event_keyboard_get_key(e), eis_event_keyboard_get_key_is_press(e));
                break;
            case EIS_EVENT_FRAME:
                if (g_state.pointerFrameDirty) {
                    g_state.pointer->m_pointerEvents.frame.emit();
                    g_state.pointerFrameDirty = false;
                }
                break;

            default: break;
        }
    }

    int onEisReadable(int, uint32_t mask, void*) {
        if (mask & (WL_EVENT_HANGUP | WL_EVENT_ERROR)) {
            LOG(Log::ERR, "[{}] EIS socket error, stopping", PLUGIN_NAME);
            return 0;
        }

        eis_dispatch(g_state.ctx);
        while (eis_event* e = eis_get_event(g_state.ctx)) {
            handleEvent(e);
            eis_event_unref(e);
        }
        return 0;
    }

    bool xwaylandAlreadyRunning() {
#ifndef NO_XWAYLAND
        return g_pXWayland && g_pXWayland->m_server && g_pXWayland->m_server->m_xwaylandClient;
#else
        return false;
#endif
    }

    void notify(const std::string& text, const CHyprColor& color, float ms = 8000) {
        HyprlandAPI::addNotification(PHANDLE, std::format("[{}] {}", PLUGIN_NAME, text), color, ms);
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();
    if (HASH != CLIENT_HASH) {
        notify("Mismatched headers! Rebuild the plugin against the running Hyprland.", CHyprColor{1.F, 0.2F, 0.2F, 1.F}, 10000);
        throw std::runtime_error(std::format("[{}] version mismatch", PLUGIN_NAME));
    }

    g_state.socketPath = g_pCompositor->m_instancePath + "/eis-xtest.sock";

    g_state.ctx = eis_new(nullptr);
    eis_log_set_handler(g_state.ctx, eisLog);
    eis_log_set_priority(g_state.ctx, EIS_LOG_PRIORITY_INFO);

    if (const int RC = eis_setup_backend_socket(g_state.ctx, g_state.socketPath.c_str()); RC != 0) {
        g_state.ctx = eis_unref(g_state.ctx);
        notify(std::format("failed to create EIS socket {}: {}", g_state.socketPath, strerror(-RC)), CHyprColor{1.F, 0.2F, 0.2F, 1.F});
        throw std::runtime_error("eis setup failed");
    }

    g_state.source = wl_event_loop_add_fd(g_pCompositor->m_wlEventLoop, eis_get_fd(g_state.ctx), WL_EVENT_READABLE, onEisReadable, nullptr);

    g_state.pointer  = CEisPointer::create("eis-xtest-pointer");
    g_state.keyboard = CEisKeyboard::create("eis-xtest-keyboard");
    g_pInputManager->newMouse(g_state.pointer);
    g_pInputManager->newKeyboard(g_state.keyboard);

    setenv("LIBEI_SOCKET", g_state.socketPath.c_str(), 1);

    if (xwaylandAlreadyRunning())
        notify("Xwayland was started before this plugin loaded and won't see it. Load the plugin from your config, or restart Xwayland (toggle xwayland:enabled).",
               CHyprColor{1.F, 0.8F, 0.2F, 1.F}, 12000);

    LOG(Log::DEBUG, "[{}] listening on {}", PLUGIN_NAME, g_state.socketPath);

    return {"eis-xtest", "Route Xwayland XTEST input (xdotool & co.) to Hyprland via libei", "", "0.1"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    unsetenv("LIBEI_SOCKET");

    if (g_state.source) {
        wl_event_source_remove(g_state.source);
        g_state.source = nullptr;
    }

    for (auto* c : std::vector<SEisClient*>{g_state.clients}) {
        eis_client* client = c->client;
        destroyClient(client);
        eis_client_disconnect(client);
    }

    if (g_state.ctx)
        g_state.ctx = eis_unref(g_state.ctx);

    if (g_state.pointer) {
        g_state.pointer->destroy();
        g_state.pointer.reset();
    }
    if (g_state.keyboard) {
        g_state.keyboard->destroy();
        g_state.keyboard.reset();
    }
}
