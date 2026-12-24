#!/usr/bin/env python3
"""Los sonidos de Siege: toques cortos de instrumentos reales (marimba, vibráfono, celesta, arpa y bloque de madera).

Escribe cada sonido como un MIDI a mano, lo toca con FluidSynth y el banco MuseScore_General, y lo deja en
Recursos/Sonidos como .wav de 16 bits, recortado, con el final fundido y nivelado: los de cada jugada suenan
más bajo que los del final. Nunca osciladores: todo sale de muestras grabadas.

Uso: herramientas/sonidos/generar.sh
"""
import array, os, struct, subprocess, sys, tempfile, wave

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SALIDA = os.path.join(RAIZ, "Recursos", "Sonidos")
BANCO = os.environ.get("SIEGE_BANCO", os.path.expanduser("~/Desktop/ClaudeOS/videos/tritono/sonido/MuseScore_General.sf2"))
FRECUENCIA = 44100

# Instrumentos del banco (General MIDI, contando desde cero).
CELESTA, VIBRAFONO, MARIMBA, ARPA, MADERA = 8, 11, 12, 46, 115

# Notas: do central = 60.
DO4, RE4, MI4, FA4, SOL4, LA4, SI4 = 60, 62, 64, 65, 67, 69, 71
DO5, RE5, MI5, SOL5, LA5, DO6, MI6, SOL6 = 72, 74, 76, 79, 81, 84, 88, 91

# Cada sonido: el pico al que se nivela (en dB bajo el máximo), cuánto dura como mucho y sus notas.
# Una nota: (instrumento, cuándo empieza en segundos, cuánto se sostiene, nota, fuerza de 1 a 127).
SONIDOS = {
    # Una pieza que se apoya en la madera.
    "mover": (-13, 0.30, [(MADERA, 0.00, 0.10, 62, 78)]),
    # La del rival, un poco más grave y más baja.
    "mover-rival": (-15, 0.30, [(MADERA, 0.00, 0.10, 57, 70)]),
    # Capturar: la madera y dos notas de marimba que bajan.
    "captura": (-10, 0.60, [(MADERA, 0.00, 0.10, 62, 86), (MARIMBA, 0.00, 0.20, SOL4, 92), (MARIMBA, 0.09, 0.30, DO4, 86)]),
    # Jaque: dos notas de vibráfono que suben, como una pregunta.
    "jaque": (-10, 0.90, [(MADERA, 0.00, 0.10, 62, 74), (VIBRAFONO, 0.02, 0.30, RE5, 84), (VIBRAFONO, 0.14, 0.50, SOL5, 90)]),
    # Una estrella: celesta que sube en un acorde y queda brillando.
    "estrella": (-8, 1.30, [(CELESTA, 0.00, 0.25, DO5, 82), (CELESTA, 0.08, 0.25, MI5, 86), (CELESTA, 0.16, 0.25, SOL5, 90),
                            (CELESTA, 0.25, 0.80, DO6, 96), (VIBRAFONO, 0.25, 0.80, DO5, 60)]),
    # Ganar: una subida de marimba con el arpa, y el acorde arriba.
    "victoria": (-6, 2.40, [(MARIMBA, 0.00, 0.20, DO4, 92), (MARIMBA, 0.13, 0.20, MI4, 94), (MARIMBA, 0.26, 0.20, SOL4, 96),
                            (MARIMBA, 0.39, 0.30, DO5, 100), (ARPA, 0.00, 0.60, DO4, 70), (ARPA, 0.39, 1.40, DO5, 78),
                            (MARIMBA, 0.62, 0.90, MI5, 100), (MARIMBA, 0.62, 0.90, SOL5, 96), (VIBRAFONO, 0.62, 1.50, DO5, 80),
                            (VIBRAFONO, 0.62, 1.50, MI5, 76), (CELESTA, 0.74, 1.20, DO6, 84), (CELESTA, 0.86, 1.10, SOL6, 78)]),
    # Perder: tres notas de vibráfono que bajan despacio. Tierno, no triste.
    "derrota": (-10, 2.00, [(VIBRAFONO, 0.00, 0.60, MI5, 70), (VIBRAFONO, 0.30, 0.60, DO5, 66), (VIBRAFONO, 0.62, 1.20, LA4, 64),
                            (ARPA, 0.62, 1.20, LA4 - 12, 54)]),
    # Tablas: la misma nota dos veces, y queda en el aire.
    "tablas": (-10, 1.70, [(VIBRAFONO, 0.00, 0.50, SOL4, 72), (MARIMBA, 0.00, 0.30, SOL4, 70), (VIBRAFONO, 0.30, 1.10, SOL4, 66),
                           (VIBRAFONO, 0.30, 1.10, RE5, 62)]),
    # Un premio: el arpa sube de corrido y la celesta la corona.
    "premio": (-8, 1.80, [(ARPA, i * 0.055, 0.9, n, 70 + i * 3) for i, n in enumerate([DO4, MI4, SOL4, DO5, MI5, SOL5, DO6])]
                         + [(CELESTA, 0.42, 1.10, MI6, 88), (CELESTA, 0.42, 1.10, DO6, 80)]),
}


def largo_variable(n):
    """Un número en el formato de largo variable de MIDI."""
    trozos = [n & 0x7F]
    n >>= 7
    while n:
        trozos.append((n & 0x7F) | 0x80)
        n >>= 7
    return bytes(reversed(trozos))


def midi(notas, cola):
    """El archivo MIDI de un sonido: un canal por instrumento, 960 pasos por segundo."""
    pasos = lambda t: int(round(t * 960))
    instrumentos = sorted({n[0] for n in notas})
    canal = {inst: i for i, inst in enumerate(instrumentos)}
    eventos = [(0, 0, bytes([0xC0 | canal[i], i])) for i in instrumentos]
    fin = 0.0
    for inst, cuando, dura, nota, fuerza in notas:
        eventos.append((pasos(cuando), 2, bytes([0x90 | canal[inst], nota, fuerza])))
        eventos.append((pasos(cuando + dura), 1, bytes([0x80 | canal[inst], nota, 0])))
        fin = max(fin, cuando + dura)
    eventos.sort(key=lambda e: (e[0], e[1]))
    pista = b"\x00\xff\x51\x03\x07\xa1\x20"  # 120 pulsos por minuto: con 480 pasos por pulso, 960 por segundo.
    antes = 0
    for cuando, _, datos in eventos:
        pista += largo_variable(cuando - antes) + datos
        antes = cuando
    pista += largo_variable(pasos(fin + cola) - antes) + b"\xff\x2f\x00"
    return b"MThd" + struct.pack(">IHHH", 6, 0, 1, 480) + b"MTrk" + struct.pack(">I", len(pista)) + pista


def tocar(datos, destino):
    """Toca un MIDI con FluidSynth: sala chica, sin coro."""
    with tempfile.NamedTemporaryFile(suffix=".mid", delete=False) as f:
        f.write(datos)
    try:
        subprocess.run(["fluidsynth", "-ni", "-q", "-F", destino, "-r", str(FRECUENCIA), "-g", "0.6",
                        "-o", "synth.chorus.active=0", "-o", "synth.reverb.room-size=0.35", "-o", "synth.reverb.level=0.22",
                        "-o", "synth.reverb.damp=0.5", BANCO, f.name], check=True, stdout=subprocess.DEVNULL)
    finally:
        os.unlink(f.name)


def terminar(crudo, destino, pico_db, maximo):
    """Recorta el silencio del comienzo, corta al largo máximo, funde el final y nivela."""
    with wave.open(crudo, "rb") as w:
        canales, ancho, frecuencia = w.getnchannels(), w.getsampwidth(), w.getframerate()
        assert ancho == 2 and frecuencia == FRECUENCIA, "FluidSynth cambió el formato"
        muestras = array.array("h", w.readframes(w.getnframes()))
    cuadros = len(muestras) // canales
    nivel = lambda i: max(abs(muestras[i * canales + c]) for c in range(canales))
    # El comienzo: dos milisegundos antes de que suene algo.
    inicio = next((i for i in range(cuadros) if nivel(i) > 40), 0)
    inicio = max(0, inicio - FRECUENCIA // 500)
    fin = min(cuadros, inicio + int(maximo * FRECUENCIA))
    trozo = muestras[inicio * canales:fin * canales]
    cuadros = len(trozo) // canales
    pico = max(1, max(abs(m) for m in trozo))
    ganancia = (10 ** (pico_db / 20)) * 32767 / pico
    funde = min(cuadros, int(0.12 * FRECUENCIA))
    for i in range(cuadros):
        g = ganancia
        if i >= cuadros - funde:
            g *= (cuadros - 1 - i) / funde
        for c in range(canales):
            trozo[i * canales + c] = max(-32767, min(32767, int(round(trozo[i * canales + c] * g))))
    with wave.open(destino, "wb") as w:
        w.setnchannels(canales)
        w.setsampwidth(2)
        w.setframerate(FRECUENCIA)
        w.writeframes(trozo.tobytes())
    return cuadros / FRECUENCIA


def main():
    if not os.path.exists(BANCO):
        sys.exit(f"No encuentro el banco de instrumentos: {BANCO}\nSe puede indicar otro con SIEGE_BANCO.")
    os.makedirs(SALIDA, exist_ok=True)
    with tempfile.TemporaryDirectory() as carpeta:
        for nombre, (pico, maximo, notas) in SONIDOS.items():
            crudo = os.path.join(carpeta, nombre + ".wav")
            tocar(midi(notas, cola=maximo + 0.5), crudo)
            dura = terminar(crudo, os.path.join(SALIDA, nombre + ".wav"), pico, maximo)
            print(f"  {nombre}.wav  {dura:.2f} s  pico {pico} dB")


if __name__ == "__main__":
    main()
