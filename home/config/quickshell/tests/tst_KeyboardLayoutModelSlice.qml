import "../system/adapters/hyprland/keyboard-layout-model.js" as KeyboardLayoutModel
import QtQuick
import QtTest

TestCase {
    name: "KeyboardLayoutModelSlice"

    function test_prefers_main_keyboard_over_virtual_devices() {
        const state = KeyboardLayoutModel.fromDevices({
            keyboards: [
                {
                    name: "power",
                    layout: "us",
                    active_layout_index: 0
                },
                {
                    name: "redox",
                    main: true,
                    layout: "us,pl",
                    active_layout_index: 1,
                    active_keymap: "Polish"
                }
            ]
        }, "");
        compare(state.label, "PL");
        compare(state.name, "Polish");
        compare(state.nextIndex, 0);
        verify(state.available);
    }

    function test_tracks_keyboard_that_changed_layout() {
        const state = KeyboardLayoutModel.fromDevices({
            keyboards: [
                {
                    name: "redox",
                    main: true,
                    layout: "us,pl",
                    active_layout_index: 0
                },
                {
                    name: "keychron",
                    layout: "us,pl",
                    active_layout_index: 1
                }
            ]
        }, "keychron");
        compare(state.label, "PL");
        compare(state.nextIndex, 0);
    }

    function test_disconnected_keyboard_falls_back_to_main() {
        const state = KeyboardLayoutModel.fromDevices({
            keyboards: [
                {
                    name: "redox",
                    main: true,
                    layout: "us,pl",
                    active_layout_index: 0
                }
            ]
        }, "disconnected");
        compare(state.label, "US");
        compare(state.nextIndex, 1);
    }

    function test_empty_devices_are_unavailable() {
        const state = KeyboardLayoutModel.fromDevices({}, "");
        compare(state.label, "--");
        verify(!state.available);
    }
}
