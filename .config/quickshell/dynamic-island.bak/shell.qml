import QtQuick
import Quickshell

// Entry point for: qs -c dynamic-island
// This is ONLY the Dynamic Island overlay; waybar stays in charge of the bar.
ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: IslandWindow {}
    }
}
