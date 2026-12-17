pragma Singleton
// ZerØ shell · abrir los paneles de la barra desde fuera (atajos de teclado):
//   qs -p …/shell.qml ipc call zerolayer reloj | musica | red | bluetooth | cerrar | radio | salvapantallas
// Se abren en la barra del monitor con el foco.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    signal pedir(string cual)
    signal salvapantallas()
    IpcHandler {
        target: "zerolayer"
        function reloj(): void { root.pedir("reloj") }
        function musica(): void { root.pedir("musica") }
        function red(): void { root.pedir("red") }
        function bluetooth(): void { root.pedir("bluetooth") }
        function cerrar(): void { root.pedir("") }
        function radio(): void { Musica.radio() }
        function salvapantallas(): void { root.salvapantallas() }
    }
}
