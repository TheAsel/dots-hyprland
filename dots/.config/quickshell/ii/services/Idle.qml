pragma Singleton
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

/**
 * A nice wrapper for date and time strings.
 */
Singleton {
    id: root

    property alias inhibit: idleInhibitor.enabled
    inhibit: true

    Connections {
        target: Persistent
        function onReadyChanged() {
            if (!Persistent.isNewHyprlandInstance) {
                root.inhibit = Persistent.states.idle.inhibit;
            } else {
                Persistent.states.idle.inhibit = root.inhibit;
            }
        }
    }

    function toggleInhibit(active = null) {
        if (active !== null) {
            root.inhibit = active;
        } else {
            root.inhibit = !root.inhibit;
        }
        Persistent.states.idle.inhibit = root.inhibit;
    }

    IdleInhibitor {
        id: idleInhibitor
        window: PanelWindow {
            // Inhibitor requires a "visible" surface
            // Actually not lol
            implicitWidth: 0
            implicitHeight: 0
            color: "transparent"
            // Just in case...
            anchors {
                right: true
                bottom: true
            }
            // Make it not interactable
            mask: Region {
                item: null
            }
        }
    }

    // The zwp inhibitor above is attached to a 0x0 layer surface, which Hyprland
    // may never register, so hypridle can still fire its listeners even while
    // the toggle shows "on". As a reliable fallback, hold a systemd idle
    // inhibitor lock instead: hypridle tracks logind's BlockInhibited property
    // and skips idle listener commands while `:idle:` is blocked.
    Process {
        id: systemdIdleInhibitor
        command: ["systemd-inhibit", "--what=idle", "--who=quickshell-keep-awake", "--why=Keep system awake (dots-hyprland)", "--mode=block", "sleep", "infinity"]
        running: false
    }

    onInhibitChanged: systemdIdleInhibitor.running = root.inhibit
    Component.onCompleted: systemdIdleInhibitor.running = root.inhibit
    Component.onDestruction: systemdIdleInhibitor.running = false
}
