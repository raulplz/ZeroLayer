//@ pragma UseQApplication
// ZerØ shell · escritorio halftone / TTY de ZerØLayer para Hyprland.
// Barra, widgets de escritorio, notificaciones y OSD. Sigue el tema de ~/.config/zerolayer/theme.json.
//   zerolayer shell prueba [s]     probarlo unos segundos junto al shell actual
//   zerolayer shell on|off|status  dejarlo como escritorio (sustituye a Serpantinum) o volver
// Arráncalo siempre con modules/shell/run.sh: fija QT_SCALE_FACTOR para que 1 unidad = 1 px físico.
import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        delegate: Component {
            Scope {
                id: pantalla
                required property var modelData
                Bar { modelData: pantalla.modelData }
                Desktop { modelData: pantalla.modelData }
            }
        }
    }
    // En prueba (junto a otro shell) no se registra como servidor de notificaciones.
    LazyLoader { active: Config.notificaciones && !Theme.prueba; Notifs {} }
    LazyLoader { active: Config.osd; Osd {} }
    // En prueba no salta solo (el otro shell tiene su salvapantallas); por IPC sí.
    Salvapantallas {}
}
