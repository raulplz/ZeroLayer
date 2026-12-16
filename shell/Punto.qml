// Punto de trama dibujado en píxeles: un octógono hecho con dos rectángulos (sin
// suavizado), para que no se emborrone. nivel 0: apagado (2 px), 1: medio, 2: lleno.
import QtQuick

Item {
    id: root
    property int d: 6
    property int nivel: 0
    property color color: Theme.tinta
    property color apagado: Theme.borde
    width: d
    height: d

    readonly property int s: nivel >= 2 ? d : nivel === 1 ? Math.max(2, d - 2 * Math.max(1, Math.floor(d / 4))) : 2
    readonly property int o: Math.floor((d - s) / 2)
    readonly property int c: s >= 8 ? 2 : s >= 5 ? 1 : 0
    readonly property color tono: nivel > 0 ? color : apagado

    Rectangle { x: root.o; y: root.o + root.c; width: root.s; height: root.s - 2 * root.c; color: root.tono; antialiasing: false }
    Rectangle { x: root.o + root.c; y: root.o; width: root.s - 2 * root.c; height: root.s; color: root.tono; antialiasing: false }
}
