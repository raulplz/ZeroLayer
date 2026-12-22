// ZerØ shell · capa de escritorio. Los widgets solo aparecen en un escritorio vacío,
// en dos columnas a los lados del Ø del fondo, y el espectro abajo.
// Medidas en píxeles físicos y múltiplos de un carácter (Theme.ch × Theme.linea).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

PanelWindow {
    id: desk
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    // Normal: respeta la zona de la barra, así nada queda debajo de ella.
    // En vitrina tapa la pantalla entera (encima del otro shell) y dibuja el fondo.
    exclusionMode: Theme.vitrina ? ExclusionMode.Ignore : ExclusionMode.Normal
    WlrLayershell.layer: Theme.vitrina ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.namespace: "zerolayer-desktop"
    color: Theme.vitrina ? Theme.fondo : "transparent"

    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property bool vacio: {
        if (Theme.vitrina) return true;
        const w = monitor ? monitor.activeWorkspace : null;
        return !w || w.toplevels.values.length === 0;
    }
    readonly property int ancho: 30 * Theme.ch + 2 * Theme.ch + 2
    readonly property int margen: 3 * Theme.ch
    readonly property int arriba: Theme.vitrina ? Theme.g(Theme.barra) : 0

    // Las zonas sin widget no capturan el ratón.
    mask: Region { item: Theme.vitrina ? null : contenido }

    Image {
        visible: Theme.vitrina && Theme.fondoPantalla !== ""
        anchors.fill: parent
        source: Theme.fondoPantalla ? "file://" + Theme.fondoPantalla : ""
        fillMode: Image.PreserveAspectCrop
        smooth: false
        sourceSize: Qt.size(desk.width, desk.height)
    }

    Item {
        id: contenido
        anchors.fill: parent
        opacity: desk.vacio ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Column {
            x: desk.margen; y: desk.arriba + desk.margen
            width: desk.ancho
            spacing: Theme.linea
            Repeater { model: Config.izquierda; delegate: Loader { required property string modelData; width: desk.ancho; sourceComponent: desk.widget(modelData) } }
        }
        Column {
            x: desk.width - desk.margen - desk.ancho; y: desk.arriba + desk.margen
            width: desk.ancho
            spacing: Theme.linea
            Repeater { model: Config.derecha; delegate: Loader { required property string modelData; width: desk.ancho; sourceComponent: desk.widget(modelData) } }
        }
        Loader {
            id: espectro
            active: Config.espectro
            // Par: cava en estéreo no acepta un número impar de barras.
            readonly property int columnas: 2 * Math.max(0, Math.floor((desk.width - 2 * desk.ancho - 4 * desk.margen) / Theme.ch / 2))
            x: Math.floor((desk.width - columnas * Theme.ch) / 2)
            y: desk.height - desk.margen - 8 * Theme.ch
            sourceComponent: Espectro { columnas: espectro.columnas; activo: desk.vacio }
        }
    }

    function widget(nombre) {
        return ({ reloj: cReloj, sistema: cSistema, github: cGithub, notas: cNotas, chats: cChats, zerostudy: cStudy })[nombre] || null
    }

    // Botón TTY: marco de 1 px con aire arriba y abajo (un cuarto de línea) y el texto
    // centrado en píxeles enteros. El «fuerte» va relleno de superficie; al pasar el ratón
    // se invierte. Se le puede dar otro ancho (p. ej. media caja).
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property bool fuerte: false
        signal pulsado()
        readonly property int aire: Math.max(3, Math.round(Theme.linea / 4))
        width: (texto.length + 6) * Theme.ch
        height: Theme.linea + 2 * aire
        color: zb.containsMouse ? Theme.tinta : b.fuerte ? Theme.superficie : "transparent"
        border.width: 1
        border.color: zb.containsMouse ? Theme.tinta : b.fuerte ? Theme.texto : Theme.borde
        antialiasing: false
        T {
            x: Math.floor((b.width - implicitWidth) / 2)
            y: b.aire
            text: b.texto
            color: zb.containsMouse ? Theme.fondo : b.fuerte ? Theme.tinta : Theme.texto
        }
        MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }

    // ── reloj ──
    Component {
        id: cReloj
        Column {
            id: rc
            property var ahora: new Date()
            Timer { interval: 1000; running: desk.vacio; repeat: true; triggeredOnStart: true; onTriggered: rc.ahora = new Date() }
            T { text: Qt.formatDateTime(rc.ahora, "HH:mm"); font.pixelSize: Theme.pxEnorme; color: Theme.tinta }
            T { text: Theme.fecha(rc.ahora, "dddd d 'de' MMMM"); color: Theme.texto }
            T { text: "up " + Sys.uptime + " // " + Theme.nombre.toLowerCase(); color: Theme.tenue }
        }
    }

    // ── sistema ──
    Component {
        id: cSistema
        Caja {
            titulo: "sys"
            extra: (Math.round(Sys.ramGb * 10) / 10).toFixed(1) + "G"
            Column {
                width: parent.width
                Repeater {
                    model: ["cpu", "ram", "tmp", "dsk"]
                    Item {
                        id: fila
                        required property string modelData
                        readonly property real v: modelData === "cpu" ? Sys.cpu : modelData === "ram" ? Sys.ram : modelData === "tmp" ? Math.min(1, Sys.temp / 100) : Sys.disco
                        readonly property bool alarma: modelData === "tmp" ? Sys.temp > 85 : v > 0.9
                        width: parent.width; height: Theme.linea
                        T { text: fila.modelData; color: Theme.tenue }
                        Puntos {
                            x: 4 * Theme.ch; y: 12
                            n: 20; valor: fila.v
                            color: fila.alarma ? Theme.peligro : Theme.tinta
                        }
                        T {
                            x: fila.width - implicitWidth
                            text: fila.modelData === "tmp" ? Math.round(Sys.temp) + "°" : Math.round(fila.v * 100) + "%"
                            color: fila.alarma ? Theme.peligro : Theme.texto
                        }
                    }
                }
            }
        }
    }

    // ── GitHub: las últimas 30 semanas de contribuciones, un punto por día ──
    // El punto crece con la actividad del día (los cinco niveles de GitHub). Los datos los
    // pide github.sh con la sesión de gh, como mucho cada 30 minutos y solo con el escritorio a la vista.
    Component {
        id: cGithub
        Caja {
            id: gh
            titulo: "github"
            extra: Config.github ? Config.github.toLowerCase() : ""
            property var d: null
            property var foco: null          // el día bajo el ratón: [fecha, contribuciones, nivel]
            readonly property bool ok: d !== null && d.usuario === Config.github && Array.isArray(d.semanas)
            readonly property var semanas: ok ? d.semanas.slice(-30) : []
            readonly property var dias: semanas.reduce((a, s) => a.concat(Array.isArray(s) ? s : []), [])
            // Racha: días seguidos con contribuciones, sin contar hoy si aún no hay ninguna.
            readonly property int racha: {
                let n = 0, i = dias.length - 1;
                if (i >= 0 && !(dias[i][1] > 0)) i--;
                for (; i >= 0 && dias[i][1] > 0; i--) n++;
                return n;
            }
            readonly property int celda: Theme.ch
            readonly property int lado: Math.max(4, celda - 2)

            FileView {
                path: (Quickshell.env("XDG_CACHE_HOME") || Theme.home + "/.cache") + "/zerolayer/github.json"
                watchChanges: true
                printErrors: false
                onFileChanged: reload()
                onLoadFailed: gh.d = null
                onLoaded: { try { gh.d = JSON.parse(text()) } catch (e) { gh.d = null } }
            }
            Process { id: pedirGh; command: [Quickshell.shellDir + "/github.sh", Config.github, "30"] }
            Timer {
                interval: 10 * 60 * 1000
                running: desk.vacio && Config.github !== ""
                repeat: true; triggeredOnStart: true
                onTriggered: if (!pedirGh.running) pedirGh.running = true
            }

            Column {
                width: parent.width
                T {
                    visible: Config.github === ""
                    width: parent.width; wrapMode: Text.Wrap
                    text: '· pon tu usuario en shell.json: "github": "tu-usuario"'
                    color: Theme.tenue
                }
                T {
                    visible: Config.github !== "" && !gh.ok
                    width: parent.width; wrapMode: Text.Wrap
                    text: !gh.d || gh.d.usuario !== Config.github ? "· pidiendo a github…"
                        : gh.d.error === "sin-gh" ? "· hace falta gh con sesión (gh auth login)"
                        : "· sin conexión con github"
                    color: Theme.tenue
                }
                Item {
                    visible: gh.ok
                    width: parent.width
                    height: 7 * gh.celda
                    Repeater {
                        model: gh.semanas.length
                        Item {
                            id: semana
                            required property int index
                            readonly property var dias: gh.semanas[index]
                            x: parent.width - (gh.semanas.length - index) * gh.celda
                            width: gh.celda; height: parent.height
                            Repeater {
                                model: semana.dias.length
                                Item {
                                    id: dia
                                    required property int index
                                    readonly property var v: semana.dias[index]
                                    readonly property int nivel: Math.max(0, Math.min(4, Number(v[2]) || 0))
                                    // Tamaño por nivel: apagado 2 px; luego 2/5, 3/5, 4/5 y lleno.
                                    readonly property int s: nivel === 0 ? 2 : Math.max(2, Math.round(gh.lado * (nivel + 1) / 5))
                                    readonly property int c: s >= 8 ? 2 : s >= 5 ? 1 : 0
                                    readonly property bool enFoco: gh.foco === v
                                    readonly property color tono: enFoco ? Theme.tinta : nivel === 0 ? Theme.borde : Theme.tinta
                                    y: index * gh.celda
                                    width: gh.celda; height: gh.celda
                                    Item {
                                        x: Math.floor((gh.celda - dia.s) / 2); y: x
                                        width: dia.s; height: dia.s
                                        Rectangle { y: dia.c; width: dia.s; height: dia.s - 2 * dia.c; color: dia.tono; antialiasing: false }
                                        Rectangle { x: dia.c; width: dia.s - 2 * dia.c; height: dia.s; color: dia.tono; antialiasing: false }
                                    }
                                    Rectangle {
                                        visible: dia.enFoco
                                        anchors.fill: parent
                                        color: "transparent"; border.width: 1; border.color: Theme.tinta; antialiasing: false
                                    }
                                    MouseArea {
                                        anchors.fill: parent; hoverEnabled: true
                                        onEntered: gh.foco = dia.v
                                        onExited: if (gh.foco === dia.v) gh.foco = null
                                    }
                                }
                            }
                        }
                    }
                }
                Item { visible: gh.ok; width: 1; height: Theme.linea / 2 }
                Item {
                    visible: gh.ok
                    width: parent.width; height: Theme.linea
                    T {
                        text: gh.foco ? Theme.fecha(new Date(gh.foco[0] + "T12:00:00"), "ddd d MMM").toLowerCase()
                                      : (gh.ok ? gh.d.total : 0) + " este año"
                        color: Theme.texto
                    }
                    T {
                        x: parent.width - implicitWidth
                        text: gh.foco ? gh.foco[1] + (gh.foco[1] === 1 ? " contribución" : " contribuciones")
                                      : "racha " + gh.racha + "d"
                        color: gh.foco ? Theme.tinta : Theme.tenue
                    }
                }
                Item { width: 1; height: Theme.linea / 2 }
                Boton {
                    visible: Config.github !== ""
                    texto: "perfil"
                    onPulsado: Sys.app(["xdg-open", "https://github.com/" + Config.github])
                }
            }
        }
    }

    // ── notas ──
    Component {
        id: cNotas
        Caja {
            id: cajaNotas
            titulo: "notas"
            property var lista: []
            extra: "[" + lista.length + "]"
            Process {
                id: ls
                command: ["sh", "-c", 'cd "$1" 2>/dev/null && ls -t -- *.md *.txt 2>/dev/null | head -n 6', "_", Config.notesDir]
                stdout: StdioCollector { onStreamFinished: cajaNotas.lista = this.text.split("\n").filter(x => x).map(x => x.slice(0, 80)) }
            }
            Timer { interval: 15000; running: desk.vacio; repeat: true; triggeredOnStart: true; onTriggered: ls.running = true }
            Column {
                width: parent.width
                T { visible: cajaNotas.lista.length === 0; text: "· sin notas en " + Config.notesDir.replace(Theme.home, "~"); color: Theme.tenue; width: parent.width }
                Repeater {
                    model: cajaNotas.lista
                    Item {
                        id: nota
                        required property string modelData
                        // «2026-01-05_0930_lista-compra.md» → «lista compra» y «05/01».
                        readonly property var m: modelData.match(/^(\d{4})-(\d\d)-(\d\d)(?:_\d{4})?_?(.*?)\.(md|txt)$/)
                        readonly property string titulo: (m ? (m[4] || "nota") : modelData.replace(/\.(md|txt)$/, "")).replace(/[-_]+/g, " ")
                        readonly property string dia: m ? m[3] + "/" + m[2] : ""
                        width: parent.width; height: Theme.linea
                        T {
                            width: parent.width - fd.implicitWidth - Theme.ch
                            text: (zona.containsMouse ? "> " : "· ") + nota.titulo
                            color: zona.containsMouse ? Theme.tinta : Theme.texto
                        }
                        T { id: fd; x: parent.width - implicitWidth; text: nota.dia; color: Theme.tenue }
                        MouseArea {
                            id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Sys.sh('f="$1/$2"; command -v omarchy-launch-editor >/dev/null && exec omarchy-launch-editor "$f"; exec xdg-open "$f"', [Config.notesDir, nota.modelData])
                        }
                    }
                }
                Item { width: 1; height: Theme.linea / 2 }
                Boton {
                    texto: "+ nueva"
                    onPulsado: Sys.sh('mkdir -p "$1"; f="$1/nota-$(date +%Y%m%d-%H%M).md"; [ -e "$f" ] || printf "# Nota\\n\\n" >"$f"; command -v omarchy-launch-editor >/dev/null && exec omarchy-launch-editor "$f"; exec xdg-open "$f"', [Config.notesDir])
                }
            }
        }
    }

    // ── chats de IA destacados ──
    Component {
        id: cChats
        Caja {
            titulo: "ia // chats"
            visible: Config.chats.length > 0
            extra: "[" + Config.chats.length + "]"
            Column {
                width: parent.width
                Repeater {
                    model: Config.chats
                    Item {
                        id: chat
                        required property var modelData
                        required property int index
                        // Los destacados antiguos de Claude abren un Codex nuevo en su carpeta.
                        readonly property bool antiguo: modelData.agent === "claude"
                        readonly property string agente: antiguo ? "codex" : modelData.agent
                        width: parent.width; height: Theme.linea
                        Rectangle { anchors.fill: parent; color: zc.containsMouse ? Theme.superficie : "transparent" }
                        T {
                            width: parent.width - ag.implicitWidth - Theme.ch
                            text: "[" + String(chat.index + 1).padStart(2, "0") + "] " + chat.modelData.label.toLowerCase()
                            color: zc.containsMouse ? Theme.tinta : Theme.texto
                        }
                        T { id: ag; x: parent.width - implicitWidth; text: chat.agente; color: Theme.tenue }
                        MouseArea {
                            id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const c = chat.modelData;
                                const guion = chat.antiguo ? 'cd "$2" 2>/dev/null && exec codex'
                                    : c.command !== "" ? 'cd "$2" 2>/dev/null; ' + c.command
                                    : c.agent === "codex" ? 'cd "$2" 2>/dev/null && exec codex resume "$1"' : "";
                                if (guion) Sys.app(["xdg-terminal-exec", "--title=" + chat.agente.toUpperCase() + " · " + c.label, "bash", "-lc", guion, "_", c.id, c.cwd]);
                            }
                        }
                    }
                }
            }
        }
    }

    // ── ZeroStudy ──
    Component {
        id: cStudy
        Caja {
            id: cs
            titulo: "study // zerø"
            property var d: null
            visible: d !== null
            readonly property var p: d && d.proximo_plazo ? d.proximo_plazo : null
            extra: p ? (p.dias === 0 ? "hoy" : p.dias + "d") : ""
            FileView {
                path: (Quickshell.env("XDG_DATA_HOME") || Theme.home + "/.local/share") + "/zerostudy/widget.json"
                watchChanges: true
                onFileChanged: reload()
                onLoadFailed: cs.d = null
                onLoaded: { try { cs.d = JSON.parse(text()) } catch (e) { cs.d = null } }
            }
            Column {
                width: parent.width
                Row {
                    spacing: 3 * Theme.ch
                    Column {
                        T { text: cs.d ? String(cs.d.pendientes_hoy ?? "--") : "--"; font.pixelSize: Theme.pxGrande; color: Theme.tinta }
                        T { text: "pendientes"; color: Theme.tenue }
                    }
                    Column {
                        T { text: cs.d ? String(cs.d.racha ?? 0) : "0"; font.pixelSize: Theme.pxGrande; color: Theme.texto }
                        T { text: "racha"; color: Theme.tenue }
                    }
                }
                Item { width: 1; height: Theme.linea / 2 }
                Item {
                    width: parent.width; height: Theme.linea
                    readonly property real dom: cs.d ? Math.max(0, Math.min(1, Number(cs.d.dominio) || 0)) : 0
                    T { text: "dom"; color: Theme.tenue }
                    Puntos { x: 4 * Theme.ch; y: 12; n: 20; valor: parent.dom }
                    T { x: parent.width - implicitWidth; text: Math.round(parent.dom * 100) + "%"; color: Theme.texto }
                }
                T {
                    width: parent.width
                    visible: cs.p !== null
                    text: cs.p ? "plazo " + String(cs.p.titulo || "") : ""
                    color: cs.p && cs.p.dias <= 7 ? Theme.peligro : cs.p && cs.p.dias <= 21 ? Theme.aviso : Theme.texto
                }
                Item { width: 1; height: Theme.linea / 2 }
                Item { width: 1; height: Theme.linea / 2 }
                Row {
                    spacing: Theme.ch
                    readonly property int mitad: Math.floor((parent.width - Theme.ch) / 2)
                    Boton {
                        width: parent.mitad; fuerte: true
                        texto: cs.d && cs.d.pendientes_hoy > 0 ? "repasar · " + cs.d.pendientes_hoy : "repasar"
                        onPulsado: Sys.app(["zerostudy", "--repaso"])
                    }
                    Boton { width: parent.mitad; texto: "abrir"; onPulsado: Sys.app(["zerostudy"]) }
                }
            }
        }
    }
}
