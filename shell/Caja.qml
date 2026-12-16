// Caja TTY: marco de 1 px con el título incrustado en el borde superior, como «┌─ sys ──┐».
// Todo en píxeles enteros: la línea del título mide Theme.linea y el borde la cruza por la mitad.
import QtQuick

Item {
    id: root
    property string titulo: ""
    property string extra: ""
    property color color: Theme.borde
    property color colorTitulo: Theme.tinta
    property int relleno: Theme.ch
    // Opacidad del fondo: los widgets dejan ver un poco el escritorio; lo que flota sobre
    // ventanas (notificaciones, OSD) va opaco para que se lea.
    property real opacidad: 0.88
    default property alias contenido: interior.data
    implicitWidth: 30 * Theme.ch + 2 * relleno + 2
    implicitHeight: Theme.linea + interior.childrenRect.height + relleno

    readonly property int mitad: Theme.linea / 2

    Rectangle {
        x: 0; y: root.mitad
        width: root.width; height: root.height - root.mitad
        color: Theme.plano(Theme.fondo, root.opacidad)
        border.width: 1
        border.color: root.color
        antialiasing: false
    }
    Rectangle {
        visible: root.titulo !== ""
        x: Theme.ch
        width: tit.implicitWidth + Theme.ch
        height: Theme.linea
        color: Theme.fondo
        T { id: tit; x: Theme.ch / 2; text: root.titulo; color: root.colorTitulo }
    }
    Rectangle {
        visible: root.extra !== ""
        x: root.width - width - Theme.ch
        width: ext.implicitWidth + Theme.ch
        height: Theme.linea
        color: Theme.fondo
        T { id: ext; x: Theme.ch / 2; text: root.extra; color: Theme.tenue }
    }
    Item {
        id: interior
        x: root.relleno + 1
        y: Theme.linea
        width: root.width - 2 * root.relleno - 2
    }
}
