// Texto monoespaciado en texto plano (nunca interpreta marcado de datos externos).
// Píxel exacto: con Departure Mono a 22/44/88 px, hinting completo (posiciones enteras,
// sin subpíxel) y sin suavizado, cada glifo cae en la rejilla y sale en dos colores.
// A Theme.px cada línea mide Theme.linea px: colócalo siempre en coordenadas enteras.
import QtQuick

Text {
    textFormat: Text.PlainText
    font.family: Theme.mono
    font.pixelSize: Theme.px
    font.kerning: false
    font.hintingPreference: Font.PreferFullHinting
    antialiasing: false
    color: Theme.texto
    elide: Text.ElideRight
    renderType: Text.NativeRendering
    // Línea de altura fija (la de Theme.linea, a escala del tamaño): Monocraft trae 27 px
    // de serie a 18 y así cabe en la misma rejilla que el resto.
    lineHeightMode: Text.FixedHeight
    lineHeight: Math.round(Theme.linea * font.pixelSize / Theme.px)
}
