import QtQuick

// ZerØLayer · el logo del splash de Omarchy (arranque y contraseña del disco) cambiado
// por el Ø en puntos de la pantalla de bloqueo (modules/theme/zero-dots.json).
// Lo mete en el initramfs el hook zerolayer-splash, después del de omarchy-splash.
// Splash.qml le da 810×190 y pone la contraseña 40 px por debajo: el Ø comparte la
// base con esa caja, crece hacia arriba y se centra en horizontal.
// Solo QtQuick (es lo que lleva el initramfs) y sin fuentes.
Item {
  id: logo

  property color color

  width: 810
  height: 190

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
  readonly property int cols: 25
  // Paso de 14 px como el bloqueo; menos si la pantalla no tiene sitio por arriba.
  readonly property int paso: Math.max(6, Math.min(14, Math.floor((y + height - 24) / rejilla.length)))
  readonly property int grande: Math.round(paso * 8 / 14)
  readonly property int pequeno: Math.max(2, Math.round(paso * 4 / 14))

  Item {
    width: logo.cols * logo.paso
    height: logo.rejilla.length * logo.paso
    x: Math.round((logo.width - width) / 2)
    y: logo.height - height

    Repeater {
      model: logo.rejilla.length * logo.cols

      Item {
        required property int index
        readonly property string c: logo.rejilla[Math.floor(index / logo.cols)].charAt(index % logo.cols)
        readonly property int s: c === "O" ? logo.grande : logo.pequeno
        readonly property int o: Math.floor((logo.paso - s) / 2)
        // Esquinas recortadas: puntos octogonales, igual que en el bloqueo.
        readonly property int k: c === "O" ? Math.max(1, Math.round(s / 4)) : (s > 3 ? 1 : 0)

        visible: c === "O" || c === "o"
        x: (index % logo.cols) * logo.paso
        y: Math.floor(index / logo.cols) * logo.paso
        width: logo.paso
        height: logo.paso

        Rectangle { x: parent.o; y: parent.o + parent.k; width: parent.s; height: parent.s - 2 * parent.k; color: logo.color; antialiasing: false }
        Rectangle { x: parent.o + parent.k; y: parent.o; width: parent.s - 2 * parent.k; height: parent.s; color: logo.color; antialiasing: false }
      }
    }
  }
}
