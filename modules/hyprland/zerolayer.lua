-- ZerØLayer · Hyprland, estilo Dot (halftone / TTY)
-- Ventanas como celdas de terminal: esquinas rectas, borde de 1 px en la tinta del tema,
-- sin cristal ni sombra, y transiciones cortas.
-- Lo carga hypr/hyprland.lua. Para quitarlo: zerolayer uninstall hyprland

hl.config({
  general = { gaps_in = 4, gaps_out = 8, border_size = 1 },
  decoration = {
    rounding = 0,
    active_opacity = 1.0,
    inactive_opacity = 1.0,
    dim_inactive = true,
    dim_strength = 0.12,
    blur = { enabled = false },
    shadow = { enabled = false },
  },
})

-- Cambio de escritorio corto y deslizante; ventanas que aparecen sin rebote.
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "easeOutQuint", style = "slide" })
hl.animation({ leaf = "windows", enabled = true, speed = 2, bezier = "easeOutQuint", style = "popin 96%" })

-- Sin barras de título: Omarchy pone una (−, □, ◫, ×) a cada ventana flotante con su
-- complemento hyprbars. Aquí las ventanas se mueven, cierran y redimensionan con el teclado
-- (Super + W, Super + T, Super + arrastrar). Este archivo carga después del de Omarchy.
if hl.plugin and hl.plugin.hyprbars then
  hl.config({ plugin = { hyprbars = { enabled = false } } })
end
