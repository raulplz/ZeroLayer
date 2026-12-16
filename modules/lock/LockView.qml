import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io

// ZerØLayer · pantalla de bloqueo ZERØ Dot (halftone / TTY).
// El Ø en puntos (la rejilla exacta del logo, modules/theme/zero-dots.json), la hora en
// Departure Mono a 88 px, «dispositivo / distro» y una caja de contraseña de 1 px.
// Todo se dibuja dentro de «fisico», escalado a 1/dpr: ahí 1 unidad = 1 píxel físico,
// así que puntos, bordes y letras caen en la rejilla y no se emborronan.
// La autenticación (PAM y huella) es la de Service.qml, derivado de omarchy.lock (MIT):
// esta vista conserva sus propiedades, señales y funciones.
Item {
  id: root

  // Etiqueta bajo la hora: «dispositivo / distro» (DMI y os-release).
  property string deviceName: "PC"
  property string distroName: "LINUX"
  FileView {
    path: "/sys/class/dmi/id/product_name"
    onLoaded: { let t = String(typeof text === "function" ? text() : text).trim(); if (t) root.deviceName = t.toLowerCase(); }
  }
  FileView {
    path: "/etc/os-release"
    onLoaded: {
      let m = String(typeof text === "function" ? text() : text).match(/^NAME="?([^"\n]+)"?/m);
      if (m) root.distroName = m[1].toLowerCase();
    }
  }

  // Paleta del tema ZerØLayer activo (~/.config/zerolayer/theme.json); si no hay, ZERØ Dot.
  property color fondo: "#000000"
  property color texto: "#cfcfcf"
  property color tenue: "#6e6e6e"
  property color tinta: "#f2f2f2"
  property color borde: "#292929"
  property color peligro: "#e0707a"
  property color labelColor: "#9d9d9d"
  property string mono: "DepartureMono Nerd Font"
  FileView {
    path: Quickshell.env("HOME") + "/.config/zerolayer/theme.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try {
        let j = JSON.parse(String(typeof text === "function" ? text() : text));
        let c = j.colores || {};
        let ok = v => typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v);
        if (ok(c.fondo)) root.fondo = c.fondo;
        if (ok(c.texto)) root.texto = c.texto;
        if (ok(c.tenue)) root.tenue = c.tenue;
        if (ok(c.acento)) root.tinta = c.acento;
        if (ok(c.borde)) root.borde = c.borde;
        if (ok(c.peligro)) root.peligro = c.peligro;
        if (ok(c.acento2)) root.labelColor = c.acento2;
        if (j.fuentes && typeof j.fuentes.mono === "string" && j.fuentes.mono.length < 80) root.mono = j.fuentes.mono;
      } catch (e) {}
    }
  }

  property string backgroundPath: ""
  property int backgroundVersion: 0
  property bool fingerprintConfigured: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  property bool syncingPasswordText: false

  readonly property string placeholderText: "contraseña"
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  // Service.qml escribe «Authentication failed (n)»: se muestra en castellano.
  readonly property string failureText: /^Authentication failed/.test(failureMessage)
    ? "contraseña incorrecta (" + failedAttempts + ")" : failureMessage.toLowerCase()

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  // Se conserva por compatibilidad con Service.qml (el fondo ya no es una imagen).
  function fileUrl(path) {
    if (!path) return ""
    var encoded = String(path).split("/").map(encodeURIComponent).join("/")
    return "file://" + encoded + "?v=" + backgroundVersion
  }

  function forcePasswordFocus() {
    passwordInput.forceActiveFocus()
  }

  function clearPassword() {
    passwordTextEdited("")
  }

  function syncPasswordText() {
    if (passwordInput.text === passwordText) return
    syncingPasswordText = true
    passwordInput.text = passwordText
    syncingPasswordText = false
  }

  onPasswordTextChanged: syncPasswordText()
  onInputEnabledChanged: {
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }
  Component.onCompleted: {
    syncPasswordText()
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }

  // ── medidas en píxeles físicos ──
  // Escala real de la ventana (1,25…). Screen.devicePixelRatio no sirve: con escala
  // fraccionaria devuelve el entero redondeado hacia arriba (2).
  readonly property real dpr: {
    const w = root.QsWindow.window || root.Window.window;
    const d = w ? Number(w.devicePixelRatio) : 0;
    return d > 0 ? d : 1;
  }
  readonly property int ch: 14        // carácter de Departure Mono a 22 px
  readonly property int linea: 28
  readonly property int paso: 14      // rejilla del Ø: un carácter
  readonly property var rejilla: [
    ".....................OOOo",
    "....................OOOO.",
    "...................oOOO..",
    "..........oOOOOOO..OOOo..",
    ".........OOOOOOOO.OOOO...",
    ".......oOOOOOOOO.oOOO.Oo.",
    "......oOOOOOOOOo.OOOooOo.",
    ".....oOOOOo.....OOOO.OO..",
    "....oOOOOo.....oOOO.OOO..",
    "...oOOOO.......OOOooOOO..",
    "...oOOO.......OOOO.OOOO..",
    "...OOOO......oOOO..OOOO..",
    "...OOOO......OOO...OOOo..",
    "...OOOo.....OOOo...OOOo..",
    "...OOOo....oOOO....OOOo..",
    "...OOO.....OOO.....OOO...",
    "..oOOO....OOOo....oOOO...",
    "..oOOO...oOOO.....oOOO...",
    "..oOOO...OOO......oOOO...",
    "..OOOO..OOOo......OOOO...",
    "..OOOO.oOOO.......OOOO...",
    "..OOOooOOO.......OOOOo...",
    "..OOO.OOOo.....oOOOOO....",
    "..OO.OOOO.....oOOOOo.....",
    "..OooOOO.oOOOOOOOOo......",
    ".oO.OOOo.OOOOOOOOo.......",
    "...OOOO.OOOOOOOO.........",
    "..oOOO..OOOOOOo..........",
    "..OOOo...................",
    ".OOOO....................",
    "oOOO....................."
  ]

  Rectangle {
    anchors.fill: parent
    color: root.fondo
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
    onPositionChanged: root.wakeRequested()
  }

  Item {
    id: fisico
    width: Math.round(root.width * root.dpr)
    height: Math.round(root.height * root.dpr)
    scale: 1 / root.dpr
    transformOrigin: Item.TopLeft

    readonly property int alto: logo.height + 3 * root.linea + reloj.height + root.linea + 2 * root.linea + campo.height + root.linea + root.linea
    readonly property int arriba: Math.max(root.linea, Math.floor((height - alto) / 2))
    readonly property int centro: Math.floor(width / 2)

    // Ø en puntos: «O» punto grande, «o» punto pequeño, dibujados como píxeles.
    Item {
      id: logo
      width: 25 * root.paso
      height: root.rejilla.length * root.paso
      x: fisico.centro - Math.floor(width / 2)
      y: fisico.arriba
      Repeater {
        model: root.rejilla.length * 25
        Item {
          required property int index
          readonly property string c: root.rejilla[Math.floor(index / 25)].charAt(index % 25)
          visible: c === "O" || c === "o"
          x: (index % 25) * root.paso
          y: Math.floor(index / 25) * root.paso
          width: root.paso; height: root.paso
          readonly property int s: c === "O" ? 8 : 4
          readonly property int o: (root.paso - s) / 2
          readonly property int k: c === "O" ? 2 : 1
          readonly property color tono: root.errorState ? root.peligro : root.tinta
          Rectangle { x: parent.o; y: parent.o + parent.k; width: parent.s; height: parent.s - 2 * parent.k; color: parent.tono; antialiasing: false }
          Rectangle { x: parent.o + parent.k; y: parent.o; width: parent.s - 2 * parent.k; height: parent.s; color: parent.tono; antialiasing: false }
        }
      }
    }

    component Txt: Text {
      textFormat: Text.PlainText
      font.family: root.mono
      font.pixelSize: 22
      font.kerning: false
      font.hintingPreference: Font.PreferFullHinting
      antialiasing: false
      renderType: Text.NativeRendering
      color: root.texto
      elide: Text.ElideRight
    }

    Txt {
      id: reloj
      property date now: new Date()
      Timer { interval: 1000; running: true; repeat: true; onTriggered: reloj.now = new Date() }
      text: Qt.formatDateTime(now, "HH:mm")
      font.pixelSize: 88
      color: root.tinta
      x: fisico.centro - Math.floor(implicitWidth / 2 / root.ch) * root.ch
      y: logo.y + logo.height + 3 * root.linea
    }

    Txt {
      id: fecha
      text: new Date(reloj.now).toLocaleString(Qt.locale("es_ES"), "dddd d 'de' MMMM").replace(/\./g, "").toLowerCase()
      color: root.texto
      x: fisico.centro - Math.floor(implicitWidth / 2 / root.ch) * root.ch
      y: reloj.y + reloj.height
    }

    // Caja de contraseña: «> ■■■■■■▌» con marco de 1 px.
    Rectangle {
      id: campo
      width: 32 * root.ch + 2
      height: 2 * root.linea + 2
      x: fisico.centro - Math.floor(width / 2)
      y: fecha.y + fecha.height + 2 * root.linea
      color: root.fondo
      border.width: 1
      border.color: root.errorState ? root.peligro : passwordInput.activeFocus ? root.tinta : root.borde
      antialiasing: false

      Txt {
        x: 1 + root.ch; y: 1 + root.linea / 2
        text: ">"
        color: root.errorState ? root.peligro : root.tenue
      }

      TextInput {
        id: passwordInput
        x: 1 + 3 * root.ch
        y: 1 + root.linea / 2
        width: campo.width - 2 - x - (root.fingerprintConfigured ? 3 * root.ch : root.ch)
        height: root.linea
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: "▪"
        passwordMaskDelay: 0
        color: root.tinta
        selectionColor: root.borde
        selectedTextColor: root.tinta
        font.family: root.mono
        font.pixelSize: 22
        font.kerning: false
        font.hintingPreference: Font.PreferFullHinting
        antialiasing: false
        renderType: Text.NativeRendering
        cursorVisible: activeFocus && root.showPasswordCursor
        // Cursor de bloque, como en una TTY.
        cursorDelegate: Rectangle {
          width: root.ch
          height: root.linea
          color: root.tinta
          visible: passwordInput.cursorVisible
          antialiasing: false
        }

        onTextChanged: {
          if (!root.syncingPasswordText) root.passwordTextEdited(text)
          if (text.length > 0) {
            root.wakeRequested()
          }
          if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
        }

        onAccepted: {
          var submitted = root.passwordText
          root.passwordTextEdited("")
          if (submitted.length > 0) root.submitPassword(submitted)
        }

        Keys.onPressed: function(event) {
          root.wakeRequested()
          if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
            root.passwordTextEdited("")
            event.accepted = true
          }
        }
      }

      Txt {
        x: passwordInput.x + (passwordInput.cursorVisible ? 2 * root.ch : 0)
        y: passwordInput.y
        width: passwordInput.width - (passwordInput.cursorVisible ? 2 * root.ch : 0)
        visible: passwordInput.text.length === 0
        text: root.authenticatingPassword ? "comprobando…" : (root.errorState ? root.failureText : root.placeholderText)
        color: root.authenticatingPassword ? root.texto : (root.errorState ? root.peligro : root.tenue)
      }

      // Huella: si hay un lector configurado, también se desbloquea tocándolo.
      Txt {
        id: fingerprintIcon
        objectName: "fingerprintIndicator"
        x: campo.width - 1 - 2 * root.ch
        y: passwordInput.y
        visible: root.fingerprintConfigured
        text: "󰈷"
        color: root.tenue
      }
    }

    Txt {
      text: root.deviceName + " // " + root.distroName
      color: root.labelColor
      x: fisico.centro - Math.floor(implicitWidth / 2 / root.ch) * root.ch
      y: campo.y + campo.height + root.linea
    }
  }
}
