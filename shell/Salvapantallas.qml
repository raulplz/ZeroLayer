// ZerØ shell · salvapantallas: el Ø en puntos (la rejilla de modules/theme/zero-dots.json),
// animado en píxeles enteros para que no se emborrone.
//  - Encendido: los puntos se encienden siguiendo la barra del Ø, de abajo a la izquierda
//    hacia arriba a la derecha.
//  - Después, una banda de luz recorre el logo en esa diagonal: los puntos crecen a su paso
//    y vuelven a menguar. Alrededor parpadean unos puntos sueltos.
//  - El logo se desplaza despacio cada minuto y medio para no marcar la pantalla.
// Salta tras "salvapantallas" segundos sin actividad (shell.json; 0 lo apaga) y respeta a las
// apps que inhiben la inactividad (vídeo, llamadas). Se quita con cualquier tecla o el ratón.
//   qs -p …/shell.qml ipc call zerolayer salvapantallas   lo enseña ya
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root
    property bool forzado: false
    readonly property bool activo: forzado || idle.isIdle

    IdleMonitor {
        id: idle
        enabled: Config.salvapantallas > 0 && !Theme.prueba
        timeout: Math.max(30, Config.salvapantallas)
        respectInhibitors: true
    }
    Connections {
        target: Paneles
        function onSalvapantallas() { root.forzado = true }
    }

    Variants {
        model: root.activo ? Quickshell.screens : []
        delegate: PanelWindow {
            id: ventana
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "zerolayer-salvapantallas"
            // Lanzado a mano no hay inactividad que se acabe: hace falta el teclado para quitarlo.
            WlrLayershell.keyboardFocus: root.forzado ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            color: "transparent"

            property real t: 0            // segundos desde que salió
            Timer {
                interval: 40; running: true; repeat: true
                onTriggered: ventana.t += 0.04
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.fondo
                opacity: Math.min(1, ventana.t / 0.8)
            }

            // Puntos sueltos: cada uno con su sitio y su ritmo; cambian de sitio al apagarse.
            Repeater {
                model: 48
                Item {
                    id: chispa
                    required property int index
                    readonly property int paso: logo.paso
                    readonly property real periodo: 4 + (index * 7919 % 50) / 10
                    readonly property real fase: (ventana.t + index * 1.37) / periodo
                    readonly property int vuelta: Math.floor(fase)
                    readonly property real luz: Math.max(0, Math.sin((fase - vuelta) * Math.PI))
                    function azar(n) { const v = Math.sin((index + 1) * 12.9898 + vuelta * 78.233 + n) * 43758.5453; return v - Math.floor(v) }
                    readonly property int s: Math.max(2, Math.round(luz * paso * 0.28))
                    visible: ventana.t > 2 && luz > 0.08
                    x: Math.floor(azar(1) * (ventana.width / paso)) * paso + Math.floor((paso - s) / 2)
                    y: Math.floor(azar(2) * (ventana.height / paso)) * paso + Math.floor((paso - s) / 2)
                    width: s; height: s
                    Rectangle { anchors.fill: parent; color: Theme.borde; antialiasing: false }
                }
            }

            Item {
                id: logo
                readonly property var rejilla: [
                    ".....................OOOo", "....................OOOO.", "...................oOOO..",
                    "..........oOOOOOO..OOOo..", ".........OOOOOOOO.OOOO...", ".......oOOOOOOOO.oOOO.Oo.",
                    "......oOOOOOOOOo.OOOooOo.", ".....oOOOOo.....OOOO.OO..", "....oOOOOo.....oOOO.OOO..",
                    "...oOOOO.......OOOooOOO..", "...oOOO.......OOOO.OOOO..", "...OOOO......oOOO..OOOO..",
                    "...OOOO......OOO...OOOo..", "...OOOo.....OOOo...OOOo..", "...OOOo....oOOO....OOOo..",
                    "...OOO.....OOO.....OOO...", "..oOOO....OOOo....oOOO...", "..oOOO...oOOO.....oOOO...",
                    "..oOOO...OOO......oOOO...", "..OOOO..OOOo......OOOO...", "..OOOO.oOOO.......OOOO...",
                    "..OOOooOOO.......OOOOo...", "..OOO.OOOo.....oOOOOO....", "..OO.OOOO.....oOOOOo.....",
                    "..OooOOO.oOOOOOOOOo......", ".oO.OOOo.OOOOOOOOo.......", "...OOOO.OOOOOOOO.........",
                    "..oOOO..OOOOOOo..........", "..OOOo...................", ".OOOO....................",
                    "oOOO....................."
                ]
                readonly property int cols: 25
                readonly property int filas: rejilla.length
                // Paso par (los puntos se centran en píxeles enteros) y que el Ø ocupe ~55 % del alto.
                readonly property int paso: 2 * Math.max(3, Math.floor(Math.min(ventana.height * 0.55 / filas, ventana.width * 0.45 / cols) / 2))
                readonly property int grande: Math.round(paso * 0.62)
                readonly property int pequeno: Math.max(2, Math.round(paso * 0.32))

                // Deriva: cada 90 s otro sitio cerca del centro, en la rejilla del paso.
                property int dx: 0
                property int dy: 0
                Timer {
                    interval: 90000; running: true; repeat: true
                    onTriggered: {
                        logo.dx = Math.round((Math.random() * 2 - 1) * 4) * logo.paso
                        logo.dy = Math.round((Math.random() * 2 - 1) * 3) * logo.paso
                    }
                }
                property real ox: Math.floor((ventana.width - width) / 2 / paso) * paso + dx
                property real oy: Math.floor((ventana.height - height) / 2 / paso) * paso + dy
                // Solo la deriva se anima; la colocación inicial va directa.
                Behavior on ox { enabled: ventana.t > 2; NumberAnimation { duration: 6000; easing.type: Easing.InOutSine } }
                Behavior on oy { enabled: ventana.t > 2; NumberAnimation { duration: 6000; easing.type: Easing.InOutSine } }
                x: Math.round(ox)
                y: Math.round(oy)
                width: cols * paso
                height: filas * paso

                // Centro de la banda de luz (0 abajo a la izquierda, 1 arriba a la derecha); da una
                // vuelta cada 6 s con una pausa fuera del logo.
                readonly property real banda: ((ventana.t - 1.6) % 6) / 6 * 1.7 - 0.35

                Repeater {
                    model: logo.filas * logo.cols
                    Item {
                        id: punto
                        required property int index
                        readonly property int col: index % logo.cols
                        readonly property int fila: Math.floor(index / logo.cols)
                        readonly property string c: logo.rejilla[fila].charAt(col)
                        readonly property bool grandeP: c === "O"
                        readonly property real u: (col + (logo.filas - 1 - fila)) / (logo.cols + logo.filas - 2)
                        // Encendido: cada punto llega a su tamaño en 0,3 s, cuando le toca.
                        readonly property real e: Math.max(0, Math.min(1, (ventana.t * 0.9 - u) / 0.3))
                        readonly property real w: ventana.t < 1.6 ? 0 : Math.exp(-Math.pow((u - logo.banda) / 0.11, 2))
                        readonly property int base: grandeP ? logo.grande : logo.pequeno
                        readonly property int s: e <= 0 ? 0 : Math.max(2, Math.min(logo.paso - 2,
                            Math.round(base * e * (grandeP ? 0.72 + 0.4 * w : 0.85 + 0.9 * w))))
                        readonly property int k: s >= 14 ? 3 : s >= 9 ? 2 : s >= 5 ? 1 : 0   // octógono, no cruz
                        readonly property int o: Math.floor((logo.paso - s) / 2)
                        readonly property color tono: Qt.rgba(
                            Theme.texto.r + (Theme.tinta.r - Theme.texto.r) * w,
                            Theme.texto.g + (Theme.tinta.g - Theme.texto.g) * w,
                            Theme.texto.b + (Theme.tinta.b - Theme.texto.b) * w, 1)
                        visible: (c === "O" || c === "o") && s > 0
                        x: col * logo.paso
                        y: fila * logo.paso
                        width: logo.paso
                        height: logo.paso
                        Rectangle { x: punto.o; y: punto.o + punto.k; width: punto.s; height: punto.s - 2 * punto.k; color: punto.tono; antialiasing: false }
                        Rectangle { x: punto.o + punto.k; y: punto.o; width: punto.s - 2 * punto.k; height: punto.s; color: punto.tono; antialiasing: false }
                    }
                }
            }

            // Cualquier tecla, clic o movimiento lo quita (y oculta el cursor mientras tanto).
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.BlankCursor
                property point inicio: Qt.point(-1, -1)
                onPositionChanged: mouse => {
                    if (inicio.x < 0) { inicio = Qt.point(mouse.x, mouse.y); return }
                    if (ventana.t > 1 && Math.abs(mouse.x - inicio.x) + Math.abs(mouse.y - inicio.y) > 8) root.forzado = false
                }
                onPressed: root.forzado = false
                onWheel: root.forzado = false
            }
            Item {
                focus: true
                Keys.onPressed: event => { root.forzado = false; event.accepted = true }
            }
        }
    }
}
