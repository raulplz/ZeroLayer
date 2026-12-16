// ZerØ shell · panel que cuelga de la barra (reloj, música): una Caja opaca en una ventana
// emergente con captura, así que se cierra con Esc o al hacer clic fuera.
//   Panel { barra: bar; centro: x en la barra; columnas: ancho en caracteres; titulo: "…" }
import QtQuick
import Quickshell

PopupWindow {
    id: panel
    required property var barra
    property int centro: 0            // x del centro del panel, en coordenadas de la barra
    property int columnas: 40         // ancho del contenido, en caracteres
    property alias titulo: caja.titulo
    property alias extra: caja.extra
    default property alias contenido: caja.contenido
    signal teclas(var ev)

    readonly property int ancho: Theme.g(columnas * Theme.ch + 2 * caja.relleno + 2)
    readonly property int margen: Theme.g(Theme.ch)

    anchor.window: barra
    anchor.rect.x: Theme.g(Math.max(margen, Math.min(barra.width - ancho - margen, centro - ancho / 2)))
    anchor.rect.y: barra.height + Theme.g(4)
    implicitWidth: ancho
    implicitHeight: Theme.g(caja.implicitHeight)
    color: "transparent"
    grabFocus: true
    visible: false

    function alternar() { visible = !visible }
    // Devuelve el teclado al panel (tras escribir en un campo que se cierra).
    function enfocar() { caja.forceActiveFocus() }

    Caja {
        id: caja
        width: panel.ancho
        height: panel.implicitHeight
        opacidad: 1
        color: Theme.acento2
        focus: true
        Keys.onPressed: ev => {
            if (ev.key === Qt.Key_Escape) { panel.visible = false; ev.accepted = true }
            else panel.teclas(ev)
        }
    }
}
