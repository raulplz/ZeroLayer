// ZerØ shell · servidor de notificaciones con avisos en cajas TTY (arriba a la derecha).
// Clic: acción por defecto (o cerrar). Las críticas se quedan hasta que las cierres.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Notifications

Scope {
    id: root
    property var vivas: []

    NotificationServer {
        id: server
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: false
        onNotification: n => {
            n.tracked = true;
            root.vivas = [n].concat(root.vivas).slice(0, 5);
            n.closed.connect(() => root.vivas = root.vivas.filter(x => x !== n));
        }
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) || Quickshell.screens[0]
        visible: root.vivas.length > 0
        anchors { top: true; right: true }
        margins { top: Theme.g(Theme.ch); right: Theme.g(Theme.ch) }
        exclusionMode: ExclusionMode.Normal   // debajo de la barra, no encima
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "zerolayer-notifications"
        implicitWidth: Theme.g(32 * Theme.ch + 2)
        implicitHeight: Theme.g(pila.implicitHeight)
        color: "transparent"

        Column {
            id: pila
            width: parent.width
            spacing: Theme.ch
            Repeater {
                model: root.vivas
                Caja {
                    opacidad: 1
                    id: caja
                    required property var modelData
                    width: pila.width
                    readonly property bool critica: modelData.urgency === NotificationUrgency.Critical
                    titulo: String(modelData.appName || "aviso").toLowerCase().slice(0, 24)
                    extra: "[x]"
                    color: critica ? Theme.peligro : Theme.texto
                    colorTitulo: critica ? Theme.peligro : Theme.tinta
                    Timer {
                        running: !caja.critica && !zona.containsMouse
                        interval: caja.modelData.expireTimeout > 0 ? Math.min(caja.modelData.expireTimeout, 15000) : 6000
                        onTriggered: caja.modelData.expire()
                    }
                    Column {
                        width: parent.width
                        T { width: parent.width; text: String(caja.modelData.summary || ""); color: Theme.tinta; wrapMode: Text.Wrap; maximumLineCount: 2 }
                        T { width: parent.width; visible: text !== ""; text: String(caja.modelData.body || "").replace(/<[^>]*>/g, ""); color: Theme.texto; wrapMode: Text.Wrap; maximumLineCount: 4 }
                        Row {
                            spacing: Theme.ch
                            visible: caja.modelData.actions.length > 0
                            Repeater {
                                model: caja.modelData.actions
                                T {
                                    required property var modelData
                                    text: "[ " + String(modelData.text).toLowerCase().slice(0, 20) + " ]"
                                    color: za.containsMouse ? Theme.tinta : Theme.tenue
                                    MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.modelData.invoke() }
                                }
                            }
                        }
                    }
                    MouseArea {
                        id: zona
                        anchors.fill: parent
                        hoverEnabled: true
                        z: -1
                        onClicked: {
                            const def = caja.modelData.actions.find(a => a.identifier === "default");
                            if (def) def.invoke(); else caja.modelData.dismiss();
                        }
                    }
                }
            }
        }
    }
}
