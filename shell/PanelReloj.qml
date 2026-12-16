// ZerØ shell · panel del reloj: el tiempo en tu ciudad (ahora, hoy y las próximas horas) y el
// calendario del mes. Rueda o ←/→ cambian de mes; Inicio o clic en el mes vuelven a hoy.
import QtQuick

Panel {
    id: p
    columnas: 40
    titulo: Config.ubicacion && Config.ubicacion.ciudad ? Config.ubicacion.ciudad.toLowerCase() : "tiempo"
    extra: Theme.fecha(ahora, "dddd d")

    property var ahora: new Date()
    property int mes: ahora.getMonth()
    property int anio: ahora.getFullYear()
    onVisibleChanged: if (visible) { ahora = new Date(); hoy(); if (!Tiempo.listo || Date.now() - Tiempo.actualizado > 10 * 60 * 1000) Tiempo.pedir() }

    function hoy() { mes = ahora.getMonth(); anio = ahora.getFullYear() }
    function mover(n) { const d = new Date(anio, mes + n, 1); mes = d.getMonth(); anio = d.getFullYear() }
    onTeclas: ev => {
        if (ev.key === Qt.Key_Left || ev.key === Qt.Key_PageUp) mover(-1);
        else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_PageDown) mover(1);
        else if (ev.key === Qt.Key_Home) hoy();
    }

    Column {
        width: parent.width
        spacing: 0
        WheelHandler { onWheel: ev => p.mover(ev.angleDelta.y > 0 ? -1 : 1) }

        // ── ahora ──
        Item { width: 1; height: Theme.linea / 2 }
        Item {
            width: parent.width
            height: 2 * Theme.linea
            visible: Tiempo.listo
            T {
                id: icono
                font.pixelSize: Theme.pxGrande
                text: Tiempo.ahora ? Iconos.tiempo(Tiempo.ahora.codigo, Tiempo.ahora.dia) : ""
                color: Theme.tinta
            }
            T {
                id: grados
                x: icono.width + Theme.ch
                font.pixelSize: Theme.pxGrande
                text: Tiempo.ahora ? Tiempo.ahora.temp + "°" : ""
                color: Theme.tinta
            }
            Column {
                x: grados.x + grados.width + 2 * Theme.ch
                width: parent.width - x
                T { width: parent.width; text: Tiempo.ahora ? Tiempo.descripcion(Tiempo.ahora.codigo) : "" }
                T {
                    width: parent.width; color: Theme.tenue
                    text: Tiempo.ahora && Tiempo.hoy ? "sensación " + Tiempo.ahora.sensacion + "° · " + Tiempo.hoy.max + "°/" + Tiempo.hoy.min + "°" : ""
                }
            }
        }
        T {
            visible: !Tiempo.listo
            width: parent.width
            height: 2 * Theme.linea
            color: Theme.tenue
            text: Tiempo.error || "pidiendo el tiempo…"
        }
        Row {
            visible: Tiempo.listo
            spacing: 2 * Theme.ch
            Row { spacing: Theme.ch / 2; T { text: Iconos.gota; color: Theme.tenue } T { text: (Tiempo.hoy ? Tiempo.hoy.lluvia : 0) + "%" } }
            Row { spacing: Theme.ch / 2; T { text: Iconos.viento; color: Theme.tenue } T { text: (Tiempo.ahora ? Tiempo.ahora.viento : 0) + " km/h" } }
            Row { spacing: Theme.ch / 2; T { text: Iconos.amanecer; color: Theme.tenue } T { text: Tiempo.hoy ? Tiempo.hoy.amanecer : "" } }
            Row { spacing: Theme.ch / 2; T { text: Iconos.ocaso; color: Theme.tenue } T { text: Tiempo.hoy ? Tiempo.hoy.ocaso : "" } }
        }

        // ── próximas horas, de dos en dos ──
        Item { width: 1; height: Theme.linea / 2 }
        Row {
            visible: Tiempo.listo
            Repeater {
                model: Tiempo.horas.filter((h, i) => i % 2 === 0).slice(0, 6)
                delegate: Column {
                    required property var modelData
                    width: 40 / 6 * Theme.ch | 0
                    T { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.tenue; text: parent.modelData.hora + "h" }
                    T { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Iconos.tiempo(parent.modelData.codigo, parent.modelData.dia) }
                    T { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: Theme.tinta; text: parent.modelData.temp + "°" }
                    T {
                        width: parent.width; horizontalAlignment: Text.AlignHCenter
                        color: parent.modelData.lluvia >= 50 ? Theme.texto : Theme.tenue
                        text: parent.modelData.lluvia >= 10 ? parent.modelData.lluvia + "%" : "·"
                    }
                }
            }
        }

        // ── calendario ──
        Item { width: 1; height: Theme.linea / 2 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }
        Item {
            width: parent.width
            height: Theme.linea
            T {
                x: Theme.ch; text: Iconos.izquierda; color: zi.containsMouse ? Theme.tinta : Theme.tenue
                MouseArea { id: zi; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.mover(-1) }
            }
            T {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Theme.fecha(new Date(p.anio, p.mes, 1), "MMMM yyyy")
                color: p.mes === p.ahora.getMonth() && p.anio === p.ahora.getFullYear() ? Theme.tinta : Theme.texto
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: p.hoy() }
            }
            T {
                x: parent.width - width - Theme.ch; text: Iconos.derecha; color: zd.containsMouse ? Theme.tinta : Theme.tenue
                MouseArea { id: zd; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.mover(1) }
            }
        }
        Grid {
            id: rejilla
            columns: 7
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int celda: 4 * Theme.ch
            // Lunes primero: hueco de los días del mes anterior y 6 semanas fijas (no salta la altura).
            readonly property int hueco: (new Date(p.anio, p.mes, 1).getDay() + 6) % 7
            readonly property int dias: new Date(p.anio, p.mes + 1, 0).getDate()
            Repeater {
                model: ["lu", "ma", "mi", "ju", "vi", "sá", "do"]
                delegate: T { required property string modelData; width: rejilla.celda; horizontalAlignment: Text.AlignHCenter; color: Theme.tenue; text: modelData }
            }
            Repeater {
                model: 42
                delegate: Item {
                    required property int index
                    readonly property date dia: new Date(p.anio, p.mes, index - rejilla.hueco + 1)
                    readonly property bool delMes: dia.getMonth() === p.mes
                    readonly property bool esHoy: dia.toDateString() === p.ahora.toDateString()
                    width: rejilla.celda
                    height: Theme.linea
                    Rectangle {
                        visible: parent.esHoy
                        x: Theme.ch / 2; width: parent.width - Theme.ch; height: parent.height
                        color: Theme.tinta
                    }
                    T {
                        width: parent.width; horizontalAlignment: Text.AlignHCenter
                        text: parent.dia.getDate()
                        color: parent.esHoy ? Theme.fondo : !parent.delMes ? Theme.borde : parent.index % 7 >= 5 ? Theme.acento2 : Theme.texto
                    }
                }
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
    }

}
