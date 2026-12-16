#!/usr/bin/env python3
"""ZerØ shell · ecualizador de 10 bandas sobre EasyEffects.

  eq.py estado                 imprime el estado (JSON) y la lista de presets
  eq.py ganancias g1 … g10     preset propio «ZeroLayer» con esas ganancias (dB, -12…12)
  eq.py preset NOMBRE          un preset propio (cine, voz, rock…) o uno de EasyEffects (aproxima sus bandas)
  eq.py on | off               activa o salta todos los efectos (bypass global)

El estado vive en ~/.local/state/zerolayer/eq.json; el panel de música lo vigila.
Si EasyEffects no está abierto, lo arranca en modo servicio, fuera del cgroup del shell.
"""
import json
import math
import os
import shutil
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
PRESETS = os.path.join(os.environ.get("XDG_DATA_HOME", HOME + "/.local/share"), "easyeffects", "output")
ESTADO = os.path.join(os.environ.get("XDG_STATE_HOME", HOME + "/.local/state"), "zerolayer", "eq.json")
PROPIO = "ZeroLayer"
FRECS = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
# Presets propios (dB en 31 62 125 250 500 1k 2k 4k 8k 16k Hz). Suaves a propósito: ±6 dB como
# mucho, y la ganancia de salida baja lo que suba la banda más alta para que no sature.
INTEGRADOS = {
    "plano":       [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    "cine":        [4, 3, 1, 0, -1, 1, 2, 2, 1, 0],      # graves de efectos y diálogo por delante
    "voz":         [-4, -3, -1, 0, 1, 3, 4, 3, 1, 0],    # YouTube, podcasts, directos: se entiende todo
    "pop":         [-1, 1, 2, 3, 2, 0, -1, -1, 1, 2],
    "rock":        [4, 3, 2, 0, -1, -1, 1, 3, 4, 4],
    "electrónica": [5, 4, 2, 0, -1, 0, 1, 2, 4, 4],
    "hip hop":     [6, 5, 3, 1, -1, -1, 1, 1, 2, 2],
    "acústica":    [2, 2, 1, 1, 0, 1, 2, 2, 2, 1],
    "clásica":     [3, 2, 1, 0, 0, 0, -1, 1, 2, 3],
    "jazz":        [3, 2, 1, 2, -1, -1, 0, 1, 2, 3],
    "graves":      [6, 5, 3, 1, 0, 0, 0, 0, 0, 0],
    "noche":       [-2, -1, 0, 0, 1, 2, 2, 1, -1, -2],   # volumen bajo: menos retumbe y menos agudos que cansan
}
LANZAR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "lanzar.sh")


def leer_estado():
    try:
        with open(ESTADO) as f:
            e = json.load(f)
        g = [max(-12.0, min(12.0, float(x))) for x in e.get("ganancias", [])][:10]
        return {"activo": bool(e.get("activo", True)), "preset": str(e.get("preset", "plano")),
                "ganancias": g + [0.0] * (10 - len(g))}
    except (OSError, ValueError, TypeError):
        return {"activo": True, "preset": "plano", "ganancias": [0.0] * 10}


def guardar_estado(e):
    os.makedirs(os.path.dirname(ESTADO), exist_ok=True)
    tmp = ESTADO + ".tmp"
    with open(tmp, "w") as f:
        json.dump(e, f)
    os.replace(tmp, ESTADO)


def presets():
    try:
        return sorted(n[:-5] for n in os.listdir(PRESETS) if n.endswith(".json") and n[:-5] != PROPIO)
    except OSError:
        return []


def ee(*args):
    """Habla con el EasyEffects abierto; si no lo está, lo arranca antes."""
    if not shutil.which("easyeffects"):
        sys.exit("falta easyeffects")
    if subprocess.run(["pgrep", "-x", "easyeffects"], capture_output=True).returncode != 0:
        subprocess.Popen([LANZAR, "easyeffects", "--service-mode"],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        for _ in range(30):
            time.sleep(0.2)
            if subprocess.run(["pgrep", "-x", "easyeffects"], capture_output=True).returncode == 0:
                break
        time.sleep(1.0)
    subprocess.run(["easyeffects", *args], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=10)


def escribir_propio(g):
    bandas = {f"band{i}": {"type": "Bell", "mode": "RLC (BT)", "slope": "x1", "solo": False, "mute": False,
                           "gain": round(v, 1), "frequency": FRECS[i], "q": 1.41, "width": 4}
              for i, v in enumerate(g)}
    preset = {"output": {"blocklist": [], "plugins_order": ["equalizer#0"], "equalizer#0": {
        "bypass": False, "input-gain": 0.0, "output-gain": -round(max(0.0, max(g)), 1), "mode": "IIR",
        "decramp": "Off", "split-channels": False, "balance": 0.0, "pitch-left": 0.0, "pitch-right": 0.0,
        "num-bands": 10, "left": bandas, "right": json.loads(json.dumps(bandas))}}}
    os.makedirs(PRESETS, exist_ok=True)
    tmp = os.path.join(PRESETS, f".{PROPIO}.tmp")
    with open(tmp, "w") as f:
        json.dump(preset, f, indent=2)
    os.replace(tmp, os.path.join(PRESETS, PROPIO + ".json"))


def aproximar(nombre):
    """Ganancia de cada una de nuestras 10 bandas: la de la banda del preset más cercana (en octavas)."""
    try:
        with open(os.path.join(PRESETS, nombre + ".json")) as f:
            out = json.load(f)["output"]
    except (OSError, ValueError, KeyError):
        return [0.0] * 10
    eqs = [v for k, v in out.items() if k.startswith("equalizer") and isinstance(v, dict)]
    if not eqs or eqs[0].get("bypass"):
        return [0.0] * 10
    bandas = [b for b in eqs[0].get("left", {}).values() if isinstance(b, dict) and not b.get("mute")]
    res = []
    for fr in FRECS:
        cerca = [b for b in bandas if abs(math.log2(fr / max(1, b["frequency"]))) <= 1.0]
        b = min(cerca, key=lambda b: abs(math.log2(fr / max(1, b["frequency"]))), default=None)
        res.append(max(-12.0, min(12.0, float(b["gain"]))) if b else 0.0)
    return res


def main(a):
    e = leer_estado()
    if not a or a[0] == "estado":
        print(json.dumps({**e, "integrados": list(INTEGRADOS), "presets": presets()}))
        return
    if a[0] == "ganancias" and len(a) == 11:
        g = [max(-12.0, min(12.0, float(x))) for x in a[1:]]
        escribir_propio(g)
        e.update(preset=PROPIO, ganancias=g, activo=True)
        guardar_estado(e)
        ee("-l", PROPIO)
        ee("-b", "2")
    elif a[0] == "preset" and len(a) == 2:
        nombre = a[1]
        if nombre in INTEGRADOS:
            g = [float(x) for x in INTEGRADOS[nombre]]
            escribir_propio(g)
            ee("-l", PROPIO)
        elif nombre in presets():
            g = aproximar(nombre)
            ee("-l", nombre)
        else:
            sys.exit("preset desconocido")
        e.update(preset=nombre, ganancias=g, activo=True)
        guardar_estado(e)
        ee("-b", "2")
    elif a[0] in ("on", "off"):
        e["activo"] = a[0] == "on"
        guardar_estado(e)
        ee("-b", "2" if e["activo"] else "1")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
