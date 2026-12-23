# Ø ZerØLayer

**ZeroLayer** (ZerØLayer) es una capa de estética para [Omarchy](https://omarchy.org). Desde la 0.6 su familia es **ZERØ Dot**, en estilo halftone / TTY: negro puro, el Ø en trama de puntos, letra de píxel (Departure Mono), bordes de 1 px y nada de cristal. Trae también una pantalla de bloqueo y un arranque a juego, un shell de escritorio propio (experimental) y, si usas Serpantinum, widgets para su escritorio. No sustituye a Omarchy: se instala encima, por módulos, y se puede deshacer entera.

> Antes se llamaba **FrostLayer**. Si lo tenías instalado, el instalador de una línea lo migra solo (carpeta, estado y bloques marcados) y el comando `frostlayer` sigue funcionando como alias de `zerolayer`.

![ZERØ Dot](modules/theme/themes/zero-dot/preview.png)

## Instalar

En un Omarchy ya instalado:

```bash
curl -fsSL https://raw.githubusercontent.com/raulplz/ZeroLayer/main/install.sh | bash
```

Se abre un menú para elegir módulos (vienen marcados los de por defecto). Para instalar sin preguntas los módulos por defecto:

```bash
curl -fsSL https://raw.githubusercontent.com/raulplz/ZeroLayer/main/install.sh | bash -s -- --yes
```

El instalador clona el repositorio en `~/.local/share/zerolayer` y deja el comando `zerolayer` en `~/.local/bin`. No se ejecuta como root. Solo el módulo `boot` pide contraseña (una vez, para instalar su servicio), a través de la herramienta oficial de Omarchy.

¿Prefieres leer antes de ejecutar? Es buena idea:

```bash
git clone https://github.com/raulplz/ZeroLayer.git ~/.local/share/zerolayer
~/.local/share/zerolayer/bin/zerolayer install --dry-run
```

## Módulos

| Módulo | Por defecto | Qué hace |
|---|---|---|
| `theme` | sí | Seis temas ZERØ Dot para Omarchy (`zero-dot`, `zero-dot-green`, `zero-dot-amber`, `zero-dot-ice`, `zero-dot-red`, `zero-dot-paper`) con paleta, fondo a la resolución de tu monitor e iconos de carpeta propios. Escribe `~/.config/zerolayer/theme.json` al cambiar de tema (ver «Temas ZERØ Dot»). |
| `hyprland` | sí | Hyprland Dot: esquinas rectas, borde de 1 px en la tinta del tema, sin cristal y transiciones cortas. |
| `gtk` | sí | Colores del tema activo en aplicaciones GTK3/GTK4 (Nautilus, ajustes…). |
| `boot` | no | Arranque que sigue al tema activo: menú de Limine (colores, tu fondo de escritorio o el Ø de puntos, y datos del sistema). En Omarchy anterior a 4.6 también las pantallas de contraseña de disco (Plymouth) y de sesión (SDDM). Pide sudo una vez para instalar un servicio de systemd. |
| `brave` | no | Brave más limpio: pestañas verticales plegadas, nueva pestaña Frost con solo el reloj, sin botones de Leo/Wallet/Rewards/News y ahorro de memoria. Brave debe estar cerrado. |
| `lock` | no | Pantalla de bloqueo ZERØ Dot: plugin `zerolayer.lock` del shell de Omarchy (derivado de `omarchy.lock`, MIT) con el Ø de puntos, la hora en Departure Mono, «dispositivo // distro» y una caja de contraseña TTY de 1 px, a píxel exacto y con la paleta del tema. Desactiva `omarchy.lock` y otros bloqueos activos y los reactiva al desinstalar. |
| `wifi` | no | Wifi ZERØ Dot en la barra de Omarchy: plugin `zerolayer.wifi`, propio (MIT), con las redes y su señal en puntos, la clave en la misma fila, desconectar, olvidar y wifi on/off. Ocupa el sitio de `omarchy.network` en la barra y lo devuelve al desinstalar. Usa NetworkManager. |
| `music` | no | Música ZERØ Dot en la barra de Omarchy: plugin `zerolayer.music`, propio (MIT), con lo que suena (MPRIS), la portada pixelada, la letra sincronizada de LRCLIB y un ecualizador de 10 bandas en puntos sobre EasyEffects. |
| `clock` | no | Reloj ZERØ Dot en la barra de Omarchy: plugin `zerolayer.clock`, propio (MIT). Al pulsar la hora, el tiempo de Open-Meteo (ahora y las próximas horas) y el calendario del mes. Ocupa el sitio de `omarchy.clock` con su mismo formato y lo devuelve al desinstalar. |
| `serpantinum` | no | Escritorio para [Serpantinum](https://github.com/ilyamiro/serpantinum): notas `.md`, chats destacados de Codex, tu GitHub, espectro de audio «hacker» y widgets solo en escritorios vacíos. Requiere Serpantinum instalado. |
| `shell` | no | Shell ZerØ (experimental): barra, widgets de escritorio, notificaciones y OSD propios en Quickshell, a píxel exacto. Instalarlo no lo activa; se cambia con `zerolayer shell on` y se vuelve con `zerolayer shell off` (ver «Shell ZerØ»). |

## Temas ZERØ Dot

El módulo `theme` instala seis temas completos de Omarchy. Todos comparten el mismo emblema, el Ø en trama de puntos (`modules/theme/zero-dots.json`, una rejilla de 25 × 31 con dos tamaños de punto), y cambian solo la tinta. Cada uno trae su paleta, un fondo a la resolución de tu monitor (de 1920×1080 a 3840×2160, también ultrawide), sus iconos de carpeta y su vista previa, así que también aparecen en el menú nativo de temas de Omarchy (Super + Alt + Espacio → Estilo → Tema). La letra es Departure Mono Nerd Font.

| Tema | Nombre | Tinta | Idea |
|---|---|---|---|
| `zero-dot` | ZERØ Dot | `#f2f2f2` | Negro puro y puntos blancos: el Ø en trama, sin color. Es el predeterminado. |
| `zero-dot-green` | ZERØ Dot Green | `#8dffa8` | Halftone sobre negro con tinta de fósforo verde. |
| `zero-dot-amber` | ZERØ Dot Amber | `#ffb547` | Halftone sobre negro con tinta ámbar de monitor antiguo. |
| `zero-dot-ice` | ZERØ Dot Ice | `#9cc9ff` | Halftone sobre negro con tinta azul hielo: el Frost, en minimal. |
| `zero-dot-red` | ZERØ Dot Red | `#ff4a4a` | Halftone sobre negro con tinta rojo señal. |
| `zero-dot-paper` | ZERØ Dot Paper | `#141414` | Papel hueso y puntos de tinta negra (tema claro); el rojo, solo para errores. |

| | |
|---|---|
| ![ZERØ Dot Green](modules/theme/themes/zero-dot-green/preview.png) | ![ZERØ Dot Amber](modules/theme/themes/zero-dot-amber/preview.png) |
| ![ZERØ Dot Ice](modules/theme/themes/zero-dot-ice/preview.png) | ![ZERØ Dot Paper](modules/theme/themes/zero-dot-paper/preview.png) |

### Los temas de la 0.5 (archivo)

Los siete temas anteriores (Frost, Corp, Neon, Phosphor, Amber, Void y Mono) se retiraron en la 0.6. No se pierden: al actualizar, el módulo mueve los que tuvieras instalados a `~/Imágenes/ZeroLayer-archivo/temas-v0.5/` (o la carpeta de imágenes de tu idioma) en vez de borrarlos, y el repositorio los conserva con sus fondos, iconos y generador en [`archivo/v0.5-temas`](archivo/README.md), donde se explica cómo volver a instalar uno a mano.

### Cómo elegir

```bash
zerolayer theme               # menú: gum en la terminal, o el de imágenes de Omarchy sin terminal
zerolayer theme corp          # aplica uno por nombre (corp, zero-corp, neon…)
zerolayer theme list          # temas instalados; el activo lleva un punto
zerolayer theme status        # tema activo, si es ZERØ y la ruta y fecha de theme.json
zerolayer theme update        # regenera los temas instalados y reaplica el activo
zerolayer theme --menu        # fuerza el menú de imágenes (útil para un atajo de teclado)
```

Al instalar, si ya usas un tema ZERØ Dot se queda; si no, arranca con `zero-dot`. Para empezar con otro: `ZEROLAYER_THEME=zero-dot-green zerolayer install theme`.

### Qué hace el hook

El módulo instala el hook `~/.config/omarchy/hooks/theme-set.d/zerolayer-theme.hook`. Cada vez que cambia el tema de Omarchy, sea desde `zerolayer theme`, desde el menú nativo o con `omarchy-theme-set`, el hook escribe `~/.config/zerolayer/theme.json` con la paleta del tema activo, sea ZERØ o no. Si el módulo `gtk` está instalado, también recolorea GTK con esa paleta. Si tienes Serpantinum, el hook además escribe esa paleta en `theme.colors` de `~/.config/serpantinum/settings.json` (barra, paneles y notificaciones cambian en caliente; Serpantinum vigila ese archivo). La paleta que tenías se guarda antes del primer cambio y se devuelve al desinstalar. Para desactivarlo, añade `"themePalette": false` a `~/.config/zerolayer/serpantinum.json`.

Lo leen ZeroStudy, ZeroAgents y los widgets de Serpantinum, que cambian de color en caliente. El esquema y cómo leerlo desde otra app están en [docs/theme-json.md](docs/theme-json.md).

### Cómo deshacerlo

`zerolayer uninstall theme` quita el hook, los temas y los iconos ZERØ, devuelve la paleta original de Serpantinum y borra `theme.json`. Si sigues en un tema ZERØ, antes vuelve al tema y al fondo que tenías al instalar. Solo quita lo que lleva la marca `.zerolayer`; tus otros temas no se tocan. Si no había un tema anterior guardado (por ejemplo, instalaste estando ya en un tema ZERØ), elige otro en el menú de Omarchy.

Los fondos, las paletas, los iconos y los logos se generan con `modules/theme/halftone.py`. Para cambiar una paleta, edita `TEMAS` en ese archivo y regenera con `uv run --with pillow modules/theme/halftone.py [id] [--solo-datos]`; `--arranque` regenera solo el logo del arranque (`modules/boot/zero-logo.png`). Usar los temas no necesita nada de esto.

### Terminal nítida con Departure Mono

Departure Mono es una fuente de píxel dibujada en una rejilla de 11 px: solo se ve nítida cuando su tamaño en píxeles **físicos** es múltiplo de 11 (11, 22, 33…). A cualquier otro tamaño la terminal la reescala y los bordes de las letras se difuminan. En foot el tamaño va en puntos, así que se calcula así:

```
puntos = píxeles × 72 / 96 / escala
```

Con escala 1 (1920×1080 sin escalar): `size=8.25` da 11 px y `size=16.5` da 22 px. Con escala 1,25 (por ejemplo 1920×1200 a 1,25): `size=13.2` da 22 px. Con escala 2: `size=8.25` da 22 px. En `~/.config/foot/foot.ini`:

```ini
font=DepartureMono Nerd Font:size=13.2
font-italic=DepartureMono Nerd Font:size=13.2
font-bold-italic=DepartureMono Nerd Font:size=13.2:weight=bold
```

Las dos últimas líneas evitan la cursiva sintética, que se inclina fuera de la rejilla y se emborrona; la negrita sintética sí cae en la rejilla. Si cambias la escala del monitor, recalcula el tamaño. `omarchy-font-set` respeta el tamaño que hayas puesto.

## Escritorio Serpantinum

![Escritorio ZerØ](docs/escritorio.png)

El módulo `serpantinum` coloca una disposición Frost en el monitor activo, según el perfil que elijas, y añade widgets propios. Los widgets ZERØ leen la paleta de `theme.json`, así que siguen al tema activo sin reiniciar nada.

Los tres primeros son los de siempre:

- **Notas** (`NOTAS://LOCAL`): cada nota es un archivo `.md` suelto. «+» crea una, se escribe dentro del widget y se guarda sola; Esc vuelve a la lista; el lápiz la abre en tu editor de Omarchy; la papelera (dos clics) la mueve a `.papelera` en vez de borrarla. También lista `.txt`.
- **Chats IA** (`IA://CHATS`): hasta siete conversaciones destacadas de **Codex**. Un clic abre tu terminal en la carpeta de ese chat y lo reanuda (`codex resume <id>`).
- **Espectro hacker**: barras cuadradas en bloques LED que crecen desde una línea central.

Además hay siete widgets nuevos para estudio, programación y juegos. Son solo de lectura salvo que se diga lo contrario:

| Widget | Qué muestra |
|---|---|
| **ZeroStudy** | Pendientes del día, racha, anillo de dominio y próximo plazo (rojo a 7 días o menos, ámbar a 21 o menos). Botones Repasar y Abrir. Lee el archivo que escribe la app ZeroStudy. |
| **Agenda** | Calendario del mes y los plazos de una tabla `.md` (`agendaFile`). |
| **Pomodoro** | Bloques de foco y descanso, con aviso por `notify-send`. |
| **Repos git** | Repos con cambios o commits sin subir. Clic abre `lazygit`. |
| **Docker** | Contenedores (`docker ps -a`), solo lectura. Usa el contexto `dockerContext`. |
| **ZeroAgents** | Abre el monitor de agentes (`zeroagents-gui` o `zeroagents`) y muestra las sesiones recientes de Codex. |
| **Juegos** | Últimos juegos de Steam o Heroic, uso de GPU y batería del mando. |

Los widgets que ya había siguen igual: GitHub (compacto), Notas, Chats IA, Tiempo, Reloj, Música, Sistema (anillos de CPU, RAM, temperatura y disco) y Espectro.

### Perfiles

Un perfil es una disposición de widgets lista para usar. Elige el que más te sirva; después puedes quitar o añadir widgets a mano con el asistente.

| Perfil | Widgets | Para |
|---|---|---|
| `clasico` | GitHub, notas, tiempo, sistema, chats IA, espectro | El escritorio de la versión 0.2.0. Es el predeterminado. |
| `estudiante-dev` | El clásico más ZeroStudy | Estudiar y programar a la vez. |
| `estudiante` | ZeroStudy, agenda, pomodoro, notas, chats IA, espectro | Sesiones de estudio. |
| `dev` | GitHub, repos, Docker, sistema, ZeroAgents, chats IA, espectro | Trabajo con código y contenedores. |
| `gamer` | Reloj, juegos, música, sistema, tiempo, espectro | Juegos y música. |
| `basico` | Reloj, tiempo, agenda, música, notas, espectro | Lo justo. |

```bash
zerolayer configure widgets           # asistente (gum): perfil y ajuste widget a widget
zerolayer configure widgets dev       # aplica un perfil sin preguntas
```

El asistente pide, solo si faltan, los ajustes que necesitan algunos widgets: carpetas de repos (`reposDirs`), contexto de Docker (`dockerContext`) y el archivo de la agenda (`agendaFile`). Los tipos nuevos también aparecen en el editor gráfico de widgets de Serpantinum.

Todo queda en `~/.config/zerolayer/serpantinum.json`, junto a lo anterior. Sin el bloque `widgets`, se usa `clasico`:

```json
{
  "widgets": { "profile": "estudiante", "list": ["zerostudy", "agenda", "pomodoro", "notas", "chats", "espectro"] },
  "reposDirs": ["~/proyectos"],
  "dockerContext": "desktop-linux",
  "agendaFile": "~/Documentos/plazos.md",
  "pomodoro": { "focus": 25, "break": 5, "long": 15, "every": 4 }
}
```

Los tiempos de `pomodoro` van en minutos: `focus` es el bloque de foco, `break` el descanso corto, `long` el descanso largo y `every` cada cuántos bloques toca el largo.

Captura con el perfil `estudiante-dev` en ZERØ Frost (los datos de ejemplo son de demostración).

Además compacta el widget de **GitHub** para que quepa en 300 px y hace que los widgets solo se vean en un escritorio sin ventanas (Super + número de un escritorio vacío).

### Hazlo tuyo

Al instalar se abre un asistente; puedes repetirlo cuando quieras:

```bash
zerolayer configure serpantinum
```

Pregunta tu usuario de GitHub (propone el de `gh` si tienes sesión iniciada) y te enseña tus chats recientes de Codex para marcar los que quieres destacar. Solo lee metadatos de las sesiones (título, carpeta, fecha e id), nunca su contenido. Se muestran los hilos con nombre. Las selecciones antiguas de Claude abren Codex en la misma carpeta sin transferir conversaciones.

Todo queda en `~/.config/zerolayer/serpantinum.json`, que el escritorio relee en caliente. Puedes cambiar a mano el nombre (`label`) y el icono (`icon`, un glifo Nerd Font) de cada chat: si vuelves a pasar el asistente, los chats que sigan marcados conservan lo que hayas puesto.

```json
{
  "notesDir": "~/Notas",
  "githubUser": "tu-usuario",
  "chats": [
    { "agent": "codex", "id": "<id de sesión>", "label": "Mi proyecto", "cwd": "~/proyectos/web", "icon": "󰚩" },
    { "agent": "codex", "id": "<id de hilo>", "label": "Refactor", "cwd": "~/api" }
  ]
}
```

¿Otra IA? Añade un chat con `"command"`: se ejecuta con bash en `cwd` y recibe el id como `$1`, por ejemplo `{ "agent": "gemini", "id": "…", "label": "…", "command": "exec gemini --resume \"$1\"" }`.

Al actualizar Serpantinum se pierden los cambios en su código: vuelve a ejecutar `zerolayer install serpantinum`. Desinstalar devuelve el código de Serpantinum a su estado original y recupera tu disposición anterior; tus notas y la configuración se quedan.

## Shell ZerØ (experimental)

Un shell de escritorio propio en Quickshell (`shell/`), en el mismo estilo que los temas: barra mínima (escritorios en puntos, lo que suena, la hora, bandeja y red, volumen y batería con iconos Nerd Font que cambian con el nivel), panel de música con letra y ecualizador, panel de reloj con el tiempo y el calendario; widgets de escritorio (reloj grande, sistema con medidores de puntos, contribuciones de GitHub, notas, chats, ZeroStudy y espectro de audio en rejilla de puntos); notificaciones y OSD en cajas TTY de 1 px. Lee la paleta de `theme.json`, así que sigue al tema activo.

Está pensado como sustituto de Serpantinum, no para convivir con él: los dos quieren la barra y las notificaciones. Por eso instalarlo no cambia nada; el cambio es un comando y se deshace con otro:

```bash
zerolayer shell prueba [seg]    # lo lanza junto a lo que tengas, sin notificaciones, unos segundos
zerolayer shell vitrina [seg]   # igual, pero encima de todo y con el fondo: para verlo entero
zerolayer install shell         # instala la unidad de systemd (no la activa)
zerolayer shell on              # cambia: para Serpantinum y arranca el shell ZerØ
zerolayer shell off             # vuelve exactamente a lo que tenías antes del «on»
zerolayer shell status          # qué está activo y si el escalado es a píxel exacto
```

`on` guarda antes el estado (si Serpantinum estaba habilitado y en marcha, los plugins de notificaciones y OSD de Omarchy y si su barra estaba oculta) y `off` lo restaura. Si a los dos segundos el shell no está en marcha, `on` lo deshace solo.

**Aplicaciones abiertas desde Serpantinum.** Lo que se lanza desde un servicio de systemd hereda su cgroup, y parar el servicio mata también esas aplicaciones. Por eso `zerolayer shell on` comprueba antes si hay aplicaciones colgando de `serpantinum-personal.service` (o de la unidad propia, en `off`) y, si las hay, no cambia nada y te las enseña. Ciérralas, o usa `zerolayer shell on --rescatar`, que las mueve a un scope propio (`systemd-run --user --scope`) antes de parar el servicio. El shell ZerØ lanza todo así desde el principio (`shell/lanzar.sh`), de modo que con él el problema no se repite.

**Píxel exacto.** `modules/shell/run.sh` calcula la escala del monitor interno y arranca Quickshell con `QT_SCALE_FACTOR` = 1/escala, así que una unidad de QML es un píxel físico; textos, bordes y puntos caen en la rejilla. El texto usa el renderizado nativo con hinting completo y sin suavizado, que deja Departure Mono en dos colores. Limitación: `QT_SCALE_FACTOR` es global, de modo que un segundo monitor con otra escala no queda a píxel exacto.

### Barra y paneles

Todo se ajusta en `~/.config/zerolayer/shell.json` (opcional, se relee en caliente):

```json
{
  "barra": "minima",
  "fuente": "Monocraft",
  "ubicacion": { "ciudad": "Lisboa", "lat": 38.72, "lon": -9.14 }
}
```

- **`barra`**: `minima` (puntos de escritorio, la hora en el centro, red, volumen y batería), `numeros` (números, fecha y porcentajes), `izquierda` (la hora junto a los escritorios) o `ultra` (escritorios y hora; la batería solo si baja del 30 %). Ninguna lleva título de ventana ni botones: eso se hace con el teclado.
- **`bandeja`**: `false` oculta los iconos de la bandeja (Spotify, Steam, Discord…). Por defecto se ven.
- **`fuente`**: la del shell, si no quieres la del tema. Departure Mono (22 px) y Monocraft (18 px, líneas de 22) tienen sus medidas a píxel exacto.
- **Lo que suena** (cualquier reproductor MPRIS: Spotify, cliamp, mpv, el navegador). Clic abre el panel, clic derecho pausa y la rueda cambia de pista. El panel trae portada pixelada, controles, progreso (clic para saltar) y dos pestañas: **letra** sincronizada de [LRCLIB](https://lrclib.net) y **ecualizador** de 10 bandas sobre EasyEffects (`shell/eq.py`), con presets propios (cine, voz, pop, rock, electrónica, hip hop, acústica, clásica, jazz, graves, noche) y los que tengas en EasyEffects. Teclas: espacio, ←/→ ±5 s, N/P, L, E y Esc. El botón «radio C418» reproduce en cliamp, en aleatorio y sin fin, tu lista local `Minecraft (C418)`; ZerØLayer no trae ni descarga música.
- **Clic en la hora**: el tiempo de `ubicacion` ([Open-Meteo](https://open-meteo.com), sin cuenta), las próximas horas y el calendario del mes (rueda o ←/→ para cambiar de mes).
- **Clic en el Bluetooth**: tus dispositivos, primero los conectados, con la batería en cinco puntos si la dan; clic para conectar o desconectar, olvidar uno emparejado, buscar nuevos y emparejarlos, y encenderlo o apagarlo (`omarchy bluetooth power`, que lo recuerda al reiniciar). Usa BlueZ; «más ajustes» abre `bluetoothctl`. El icono sale en claro cuando hay algo conectado. Teclas: ↑/↓, Enter, B buscar, E encender o apagar.
- **Clic en la batería**: cuánto queda (o cuánto falta para llenarse), según UPower, y el modo del equipo en tres iconos: hoja (ahorro), balanza (normal) y cohete (rendimiento). El modo se cambia con `omarchy powerprofiles set`, que lo recuerda por separado con cargador y con batería. Teclas: ←/→.
- **Clic en el wifi**: redes cercanas con la señal en puntos, conectar (la clave se pide en el mismo panel), desconectar, olvidar una red guardada, apagar el wifi y buscar otra vez. Usa NetworkManager (`nmcli`); «más ajustes» abre `nmtui`. Teclas: ↑/↓, Enter, B buscar, D desconectar, W wifi on/off.
- **GitHub en el escritorio**: las últimas 30 semanas de contribuciones, un punto por día que crece con la actividad, el total del año y la racha; al pasar el ratón por un día dice la fecha y cuántas. Pon `"github": "tu-usuario"` en `shell.json` (si no, usa el `githubUser` de `serpantinum.json`). Los datos los pide `shell/github.sh` con tu sesión de `gh`, como mucho cada 30 minutos y solo con el escritorio a la vista, y se guardan en `~/.cache/zerolayer/github.json`.
- **Salvapantallas**: el Ø en puntos, animado. Se enciende siguiendo la barra del Ø, luego una banda de luz lo recorre en diagonal y alrededor parpadean puntos sueltos; el logo se desplaza despacio para no marcar la pantalla. Salta tras `"salvapantallas"` segundos sin actividad (600 por defecto; `0` lo apaga), respeta a las apps que inhiben la inactividad y se quita con cualquier tecla o el ratón. Sustituye al de Omarchy: `zerolayer shell on` lo apaga con su interruptor (`omarchy toggle screensaver-off`) y `off` lo deja como estaba. No pongas `idle.screensaver` a `0` para eso: Omarchy lo lanzaría nada más iniciar sesión. El bloqueo de `idle.lock` sigue igual.
- **Desde un atajo**: `qs -p ~/.local/share/zerolayer/shell/shell.qml ipc call zerolayer reloj|musica|red|bluetooth|bateria|cerrar|radio|salvapantallas`. Abierto así, Wayland no le deja capturar el puntero: se cierra con Esc.

Privacidad: el título y el artista de lo que suena van a lrclib.net para buscar la letra, las coordenadas de `ubicacion` a api.open-meteo.com y, con el widget de GitHub, tu usuario a api.github.com. Nada más sale del equipo.

## Pantalla de bloqueo (módulo `lock`)

![Pantalla de bloqueo ZERØ Dot](docs/img/bloqueo-dot.png)

`zerolayer install lock` instala el plugin `zerolayer.lock` en el shell de Omarchy y desactiva el bloqueo que tuvieras (se reactiva al desinstalar). Se dibuja a píxel exacto con la escala real de la pantalla: el Ø con los mismos puntos que el logo, la hora en Departure Mono a 88 px, la fecha, una caja de contraseña `>` con cursor de bloque y, debajo, «dispositivo // distro». Los errores ponen el Ø y la caja en el color de peligro del tema. Si hay un lector de huellas configurado aparece su icono y también se desbloquea tocándolo. Esc o Ctrl+U vacían la contraseña. Para verla sin bloquear: `omarchy-shell lock preview` (un clic la cierra).

## Wifi (módulo `wifi`)

Un panel de wifi para la barra del shell de Omarchy, en el mismo estilo que el resto: las redes cercanas de más a menos señal, con la señal en cuatro puntos, la conectada arriba y un candado en las que piden clave. Al elegir una red con clave, el campo aparece en la misma fila; las guardadas y las abiertas se conectan directamente. Abajo: desconectar, olvidar la red elegida y «more settings» (`nmtui`). Sigue el tema y el idioma de Omarchy (trae inglés y español).

```bash
zerolayer install wifi            # lo instala, lo activa y lo pone en el sitio de omarchy.network
omarchy-shell zerolayer.wifi toggle   # para un atajo de teclado
zerolayer uninstall wifi          # devuelve omarchy.network a su sitio
```

Teclas: ↑/↓ (o j/k) elegir, Enter conectar, `b` buscar, `d` desconectar, `x` olvidar, `w` encender o apagar el wifi, Esc cerrar.

**Solo el wifi, sin ZerØLayer.** El plugin no depende del resto: copia `modules/wifi/` (sin `module.sh`) a `~/.config/omarchy/plugins/zerolayer.wifi/`, actívalo con `omarchy plugin enable zerolayer.wifi` y ponlo en la barra con `omarchy bar put zerolayer.wifi`.

La clave de una red nueva llega a `nmcli` como argumento mientras se conecta, como con `nmcli dev wifi connect … password …`. Si la conexión falla, el perfil que se acababa de crear se borra para que no quede uno roto.

## Música (módulo `music`)

Lo que suena en cualquier reproductor con MPRIS (Spotify, cliamp, mpv, el navegador…), en la barra del shell de Omarchy: el icono y el título, y al pulsar un panel con la portada pixelada en color, los controles, el progreso (se puede pinchar para saltar), la letra y un ecualizador de 10 bandas en puntos. El botón central de la barra pausa sin abrir el panel.

```bash
zerolayer install music                                    # lo instala, lo activa y lo pone a la derecha
omarchy-shell zerolayer.music toggle                       # para un atajo de teclado
omarchy bar set zerolayer.music lyrics false --json        # sin letras: no se conecta a nada
omarchy bar set zerolayer.music radio "Mi lista"           # botón de radio: esa lista de cliamp, aleatoria
zerolayer uninstall music
```

- **Letra:** viene de [LRCLIB](https://lrclib.net) (abierta y sin cuenta). Se pide solo con el panel abierto, una vez por canción, y se guarda mientras dura la sesión. Los artistas de `instrumentalArtists` (por defecto C418) no se consultan.
- **Ecualizador:** usa `shell/eq.py` sobre EasyEffects, el mismo que el shell ZerØ, y comparte su estado (`~/.local/state/zerolayer/eq.json`). Sin EasyEffects, la pestaña no aparece.
- **Portada:** la del reproductor; si no hay (archivos locales en cliamp), el `cover.png` de la carpeta de la canción.
- **Teclas:** espacio pausa, ←/→ cinco segundos, `n`/`p` siguiente y anterior, `t` letra, `e` ecualizador, Esc cerrar.
- **Ajustes:** `title false` deja solo el icono en la barra y `maxChars` limita el título (28 por defecto).

**Solo la música, sin ZerØLayer.** Copia `modules/music/` (sin `module.sh`) a `~/.config/omarchy/plugins/zerolayer.music/`, y también `shell/eq.py` y `shell/lanzar.sh` si quieres el ecualizador. Después `omarchy plugin enable zerolayer.music` y `omarchy bar put zerolayer.music`.

## Reloj (módulo `clock`)

La hora en la barra del shell de Omarchy y, al pulsarla, un panel con el tiempo de [Open-Meteo](https://open-meteo.com) (sin cuenta ni clave) y el calendario del mes. Del tiempo enseña el de ahora, la sensación térmica, la máxima y la mínima, la humedad, el viento, el amanecer y el ocaso, y las próximas doce horas de dos en dos. En el calendario, hoy va relleno. Sigue el tema y el idioma de Omarchy (trae inglés y español).

```bash
zerolayer install clock                                 # lo pone en el sitio de omarchy.clock, con su formato
omarchy-shell zerolayer.clock toggle                    # para un atajo de teclado
omarchy bar set zerolayer.clock lat 38.72 --json        # la ubicación del tiempo (y lon, y city para el título)
omarchy bar set zerolayer.clock weekStartDay monday     # primer día de la semana
zerolayer uninstall clock                               # devuelve omarchy.clock tal como estaba
```

- **Ubicación:** al instalarlo se usa la de `~/.config/zerolayer/shell.json` (`ubicacion`), si la hay. Sin ubicación, el panel enseña solo el calendario y cómo ponerla.
- **Red:** el tiempo se pide al abrir el panel, como mucho una vez cada diez minutos; no hay sondeo de fondo. `weather false` lo apaga del todo.
- **Teclas:** ←/→ y ↑/↓ cambian de mes (también la rueda), Enter vuelve a hoy, `r` recarga el tiempo, Esc cierra.
- **Ajustes:** `format` (el de la barra, por defecto `HH:mm`; con segundos se actualiza cada segundo) y `weekStartDay` (`monday`, `sunday`… o el del idioma si no se pone).

**Solo el reloj, sin ZerØLayer.** Copia `modules/clock/` (sin `module.sh`) a `~/.config/omarchy/plugins/zerolayer.clock/`, actívalo con `omarchy plugin enable zerolayer.clock`, ponlo en la barra con `omarchy bar put zerolayer.clock --section center` y dale la ubicación con `omarchy bar set`.

## Arranque con tema (módulo `boot`)

`zerolayer install boot` instala el servicio `zerolayer-boot` (systemd, como root). Vigila `~/.config/zerolayer/theme.json` y, al cambiar de tema, reescribe la cabecera de `/boot/limine.conf` (paleta, marca y fondo: tu fondo de escritorio o, si el tema no tiene, una rejilla con el Ø de puntos ampliado a escala entera).

En Omarchy anterior a 4.6 también tematiza la pantalla de contraseña de disco (Plymouth) y la de sesión (SDDM) con el logo del Ø; regenerar la imagen de arranque tarda ~1 min (si cambias de tema mientras tanto, al terminar vuelve a aplicar el último) y, si `omarchy update` restaura la pantalla de Omarchy, se vuelve a aplicar sola. Omarchy 4.6 sustituye Plymouth por su propio splash (`omarchy-splash`, en el initramfs) y SDDM por greetd. Los dos toman ya los colores del tema por su cuenta, pero su logotipo de Omarchy va fijo en el código, así que el servicio detecta el cambio (con la misma regla que `/etc/mkinitcpio.conf.d/00-omarchy-hooks.conf`) y solo toca Limine. Tras actualizar a Omarchy 4.6, reinstala el módulo (`zerolayer install boot`) para tener esta versión del servicio.

![Logo de arranque](docs/img/logo-dot.png)

Resolución: el fondo del menú se genera al tamaño exacto de tu pantalla (la interna, o el primer monitor conectado), con el fondo recortado para cubrirla y los adornos escalados, así que sirve en 1080p, 4K, ultrawide 21:9 o 32:9. Para fijarla a mano, añade `RES=3440x1440` a `/etc/zerolayer/boot.conf` y ejecuta `sudo systemctl start zerolayer-boot`. Si cambias de monitor, se recalcula en el siguiente cambio de tema o con ese mismo comando.

Seguridad: del `theme.json` solo se aceptan colores `#RRGGBB`, un id `[a-z0-9-]` y un nombre saneado; tu fondo se lee con tus permisos y solo si es un PNG o JPEG. Las entradas de arranque no se tocan y la `limine.conf` original queda en `/var/lib/zerolayer-boot/`. Estado: `journalctl -u zerolayer-boot`; deshacer: `zerolayer uninstall boot`.

## Uso

```bash
zerolayer install [módulo…]     # sin nombres: menú
zerolayer uninstall [módulo…]   # sin nombres: todo lo instalado
zerolayer status                # qué está aplicado
zerolayer list                  # módulos disponibles
zerolayer configure serpantinum # tu GitHub y tus chats de IA destacados
zerolayer configure widgets [perfil] # perfil de widgets del escritorio (asistente si no das perfil)
zerolayer theme [id|list|status|update|--menu]  # temas ZERØ: menú, aplicar, listar, estado o regenerar
zerolayer shell [on|off|status|prueba|vitrina]   # shell ZerØ (ver «Shell ZerØ»)
zerolayer update                # baja la última versión y reaplica lo instalado
```

Opciones: `--yes` (sin preguntas) y `--dry-run` (muestra lo que haría sin tocar nada).

Ejemplos: `zerolayer install boot`, `ZEROLAYER_LOGO=~/mi-logo.png zerolayer install boot`.

## Cómo cuida tu sistema

- **Copias antes de tocar.** Cada archivo modificado se guarda en `~/.local/state/zerolayer/backups/`.
- **Bloques marcados.** En `hyprland.lua` y `gtk.css` solo añade un bloque entre `>>> ZeroLayer` y `<<< ZeroLayer`. En Serpantinum, cada línea cambiada lleva la marca `ZeroLayer` y se deshace una a una. Tu configuración no se reescribe y reinstalar no duplica nada.
- **Deshacer de verdad.** `zerolayer uninstall` devuelve los archivos a su estado anterior, vuelve a tu tema previo de Omarchy y quita solo lo que ZerØLayer creó.
- **Hyprland con red.** Si la configuración de ZerØLayer diera error al recargar, se retira sola.
- Tras un `omarchy update`, Omarchy puede restaurar su pantalla de arranque. Basta con `zerolayer install boot`.
- **Bloqueo seguro.** La pantalla de bloqueo solo cambia la parte visual: la autenticación (PAM y huella) es la del plugin original de Omarchy.

## Qué no incluye (todavía)

- **Serpantinum en sí.** El módulo `serpantinum` solo añade widgets y ajustes encima; Serpantinum se instala desde su proyecto.
- **Configuración personal**: monitores, paquetes, atajos propios o datos de navegador. ZerØLayer es solo estética y no copia nada de nadie.
- **Tema de color de Brave.** Brave lo protege y lo restaura al arrancar. Se elige a mano en *Ajustes → Apariencia → Personalizar* con `#4DA3FF`.

## Requisitos

Omarchy reciente (configuración de Hyprland en Lua), `git` y `gum` (ya vienen con Omarchy). `python3` para los módulos `brave`, `serpantinum` y `shell`. La fuente Departure Mono Nerd Font para que los temas Dot se vean como en las capturas. Probado en Omarchy 4.6.1 y Serpantinum 2.3.0.

Para probarlo fuera de Omarchy, bajo tu responsabilidad: `ZEROLAYER_FORCE=1`.

## Estructura

```
install.sh            instalador de una línea
bin/zerolayer         CLI
lib/common.sh         copias, bloques marcados, estado, --dry-run
lib/plugin.sh         plugins de la barra de Omarchy: instalar, activar, ocupar el sitio de uno de serie
modules/<nombre>/     module.sh (check · apply · revert) y sus archivos
```

Añadir un módulo es crear `modules/<nombre>/module.sh` con `MODULE_DESC`, `MODULE_DEFAULT` y las funciones `module_check`, `module_apply` y `module_revert`.

---

## English

**ZeroLayer** (ZerØLayer, formerly FrostLayer) is a modular look for [Omarchy](https://omarchy.org). Version 0.6.0 ships the ZERØ Dot family: six halftone / TTY themes (Dot, Green, Amber, Ice, Red and the light Paper) built around a dotted Ø, Departure Mono and 1 px borders, with wallpapers sized to your monitor and folder icons. A hook keeps `~/.config/zerolayer/theme.json`, GTK and the Serpantinum palette in sync with whichever Omarchy theme is active (`zerolayer theme`). It also adds a flat Hyprland look, a pixel-exact lock screen, a themed Limine boot menu, an optional cleaner Brave, an optional Serpantinum desktop and an experimental Quickshell desktop shell you can switch to and back with one command (`zerolayer shell on|off|status`). The 0.5 themes live on in `archivo/`. Every change is backed up, wrapped in marked blocks and fully reversible.

```bash
curl -fsSL https://raw.githubusercontent.com/raulplz/ZeroLayer/main/install.sh | bash
zerolayer status
zerolayer uninstall
```

Use `--dry-run` to preview and `--yes` for non-interactive installs. The UI is in Spanish.

## Licencia

[MIT](LICENSE). Fondo, iconos de carpeta y logo ZERØ son originales de este proyecto y se distribuyen con la misma licencia. Los iconos base vienen de Yaru y Breeze, que se instalan como paquetes de tu distribución.

Excepción: `modules/serpantinum/` modifica y amplía [Serpantinum](https://github.com/ilyamiro/serpantinum), que es AGPL-3.0, así que esa carpeta se distribuye bajo **AGPL-3.0** ([texto](modules/serpantinum/LICENSE.md)).
