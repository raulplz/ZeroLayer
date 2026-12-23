// ZerØ shell · panel de la batería: cuánto queda (o cuánto falta para llenarse), según
// UPower, y el modo del equipo en tres iconos: hoja (ahorro), balanza (normal) y cohete
// (rendimiento). El modo se cambia con `omarchy powerprofiles set`, que lo recuerda por
// separado con cargador y con batería.
//   ←/→ cambiar de modo · Esc cierra
import QtQuick
import Quickshell.Services.UPower

Panel {
    id: p
    columnas: 24
    titulo: "batería"
    readonly property var bat: UPower.displayDevice
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool llena: !!bat && bat.state === UPowerDeviceState.FullyCharged
    readonly property bool cargando: !!bat && bat.state === UPowerDeviceState.Charging
    readonly property real segundos: !bat ? 0 : cargando ? bat.timeToFull : bat.timeToEmpty
    extra: pct + "%"

    // UPower da 0 mientras aún no tiene medida (justo al enchufar o desenchufar).
    function duracion(s) {
        const min = Math.round(s / 60);
        const h = Math.floor(min / 60), m = min % 60;
        return h ? h + " h " + String(m).padStart(2, "0") + " min" : m + " min";
    }

    readonly property var modos: {
        const m = [{ id: "power-saver", valor: PowerProfile.PowerSaver, icono: Iconos.ahorro },
                   { id: "balanced", valor: PowerProfile.Balanced, icono: Iconos.equilibrado }];
        if (PowerProfiles.hasPerformanceProfile) m.push({ id: "performance", valor: PowerProfile.Performance, icono: Iconos.rendimiento });
        return m;
    }
    // El cambio va directo por D-Bus, así que se ve al instante. Que Omarchy lo recuerde tarda
    // más y se hace después, una sola vez, con la última elección.
    property string porRecordar: ""
    function poner(m) {
        PowerProfiles.profile = m.valor;
        porRecordar = m.id;
        recordar.restart();
    }
    Timer {
        id: recordar
        interval: 600
        onTriggered: Sys.sh('omarchy powerprofiles set autodetect "$1" >/dev/null 2>&1', [p.porRecordar])
    }
    onTeclas: ev => {
        const paso = ev.key === Qt.Key_Right ? 1 : ev.key === Qt.Key_Left ? -1 : 0;
        if (!paso) return;
        const i = modos.findIndex(m => m.valor === PowerProfiles.profile);
        poner(modos[Math.max(0, Math.min(modos.length - 1, i + paso))]);
        ev.accepted = true;
    }

    Column {
        width: parent.width
        Item { width: 1; height: Theme.linea / 2 }

        // ── tiempo ──
        T {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 2 * Theme.px
            color: Theme.tinta
            text: p.llena ? "llena" : p.segundos > 0 ? "≈ " + p.duracion(p.segundos) : "…"
        }
        T {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.tenue
            text: p.llena ? "enchufado" : p.segundos <= 0 ? "calculando" : p.cargando ? "para llenarse" : "de batería"
        }
        Item { width: 1; height: Theme.linea / 2 }
        Rectangle { width: parent.width; height: 1; color: Theme.borde }
        Item { width: 1; height: Theme.linea / 2 }

        // ── modos ──
        Row {
            id: fila
            width: parent.width
            spacing: Theme.ch
            Repeater {
                model: p.modos
                delegate: Rectangle {
                    id: modo
                    required property var modelData
                    readonly property bool puesto: PowerProfiles.profile === modelData.valor
                    width: Math.floor((fila.width - (p.modos.length - 1) * fila.spacing) / p.modos.length)
                    height: 2 * Theme.linea + 8
                    color: puesto ? Theme.tinta : zm.containsMouse ? Theme.superficie : "transparent"
                    border.width: 1
                    border.color: puesto || zm.containsMouse ? Theme.tinta : Theme.borde
                    antialiasing: false
                    T {
                        anchors.centerIn: parent
                        font.pixelSize: 2 * Theme.px
                        text: modo.modelData.icono
                        color: modo.puesto ? Theme.fondo : Theme.texto
                    }
                    MouseArea {
                        id: zm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: p.poner(modo.modelData)
                    }
                }
            }
        }
        Item { width: 1; height: Theme.linea / 2 }
    }
}
