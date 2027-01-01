function fromDevices(devices, preferredKeyboard) {
    const keyboards = devices.keyboards || [];
    const keyboard =
        keyboards.find((item) => item.name === preferredKeyboard) ||
        keyboards.find((item) => item.main) ||
        keyboards[0];
    if (!keyboard) return { available: false, label: "--", name: "", nextIndex: 0 };

    const layouts = String(keyboard.layout || "").split(",");
    const index = Number(keyboard.active_layout_index || 0);
    return {
        available: layouts.length > 1,
        label: String(layouts[index] || "--").toUpperCase(),
        name: String(keyboard.active_keymap || ""),
        nextIndex: (index + 1) % layouts.length,
    };
}
