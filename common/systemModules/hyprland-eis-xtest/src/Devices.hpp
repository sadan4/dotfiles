#pragma once

#include <src/devices/IPointer.hpp>
#include <src/devices/IKeyboard.hpp>
#include <src/helpers/memory/Memory.hpp>

class CEisPointer : public IPointer {
  public:
    static SP<CEisPointer> create(const std::string& name) {
        auto p          = SP<CEisPointer>(new CEisPointer());
        p->m_self       = p;
        p->m_deviceName = name;
        return p;
    }

    bool isVirtual() const override {
        return true;
    }

    SP<Aquamarine::IPointer> aq() override {
        return nullptr;
    }

    void destroy() {
        m_events.destroy.emit();
    }
};

class CEisKeyboard : public IKeyboard {
  public:
    static SP<CEisKeyboard> create(const std::string& name) {
        auto k          = SP<CEisKeyboard>(new CEisKeyboard());
        k->m_self       = k;
        k->m_deviceName = name;
        k->m_shareStates     = true;
        k->m_shareStatesAuto = true;
        return k;
    }

    bool isVirtual() const override {
        return true;
    }

    SP<Aquamarine::IKeyboard> aq() override {
        return nullptr;
    }

    void sendKey(uint32_t keycode, bool pressed, uint32_t timeMs) {
        const bool CHANGED = updatePressed(keycode, pressed);
        if (!CHANGED)
            return;

        m_keyboardEvents.key.emit(SKeyEvent{
            .timeMs  = timeMs,
            .keycode = keycode,
            .state   = pressed ? WL_KEYBOARD_KEY_STATE_PRESSED : WL_KEYBOARD_KEY_STATE_RELEASED,
        });

        if (m_xkbState)
            updateXkbStateWithKey(keycode + 8, pressed);
    }

    void destroy() {
        m_events.destroy.emit();
    }
};
