// Medidor halftone: n puntos; los llenos en tinta, el siguiente a medias y el resto apagados.
import QtQuick

Row {
    id: root
    property real valor: 0          // 0..1
    property int n: 10
    property int d: 6
    property color color: Theme.tinta
    spacing: 4
    height: d
    Repeater {
        model: root.n
        Punto {
            required property int index
            readonly property real lleno: root.valor * root.n - index
            d: root.d
            color: root.color
            nivel: lleno >= 0.66 ? 2 : lleno > 0.2 ? 1 : 0
        }
    }
}
