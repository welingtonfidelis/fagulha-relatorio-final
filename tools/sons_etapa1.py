#!/usr/bin/env python3
"""Os sons novos da Etapa 1, sintetizados (só a biblioteca padrão do Python): a sirene do aviso, o tiro da
torre, o fim de uma obra e o sinal perdido da derrota. Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_etapa1.py
"""
import math
import os
import random
import struct
import wave

TAXA = 44100
PASTA = os.path.join(os.path.dirname(__file__), "..", "assets", "sons")
random.seed(17)


def gravar(nome, amostras):
    pico = max(1e-6, max(abs(a) for a in amostras))
    escala = 0.89 / pico
    caminho = os.path.join(PASTA, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, a * escala)) * 32767)) for a in amostras))
    print("%s: %.2f s" % (caminho, len(amostras) / TAXA))


def eco(amostras, atraso, ganho, vezes):
    saida = list(amostras) + [0.0] * int(atraso * TAXA * vezes)
    d = int(atraso * TAXA)
    for k in range(1, vezes + 1):
        g = ganho ** k
        for i, a in enumerate(amostras):
            saida[i + d * k] += a * g
    return saida


def sirene():
    """Duas subidas e descidas, de 420 a 880 Hz, com timbre de corneta (harmônicos ímpares) e um eco largo."""
    dur = 4.6
    n = int(dur * TAXA)
    fase = 0.0
    s = []
    for i in range(n):
        t = i / TAXA
        ciclo = (t / (dur / 2.0)) % 1.0
        f = 420.0 + 460.0 * math.sin(math.pi * ciclo) ** 1.4
        fase += 2.0 * math.pi * f / TAXA
        v = math.sin(fase) + 0.45 * math.sin(3 * fase) + 0.22 * math.sin(5 * fase) + 0.1 * math.sin(7 * fase)
        env = min(1.0, t / 0.25) * min(1.0, (dur - t) / 0.5)
        tremor = 1.0 + 0.08 * math.sin(2.0 * math.pi * 6.0 * t)
        s.append(v * env * tremor)
    return eco(s, 0.23, 0.32, 3)


def torre_tiro():
    """Um zap curto: 2,2 kHz caindo para 500 Hz em 0,14 s, com um estalo de ruído no começo."""
    dur = 0.16
    n = int(dur * TAXA)
    fase = 0.0
    s = []
    for i in range(n):
        t = i / TAXA
        f = 500.0 + 1700.0 * math.exp(-t * 28.0)
        fase += 2.0 * math.pi * f / TAXA
        v = math.sin(fase) + 0.3 * math.sin(2 * fase)
        v += random.uniform(-1, 1) * math.exp(-t * 120.0) * 0.8
        env = math.exp(-t * 22.0) * min(1.0, t / 0.002)
        s.append(v * env)
    return s


def obra_pronta():
    """Dois toques de sino, 660 e 990 Hz: uma obra acabou."""
    dur = 0.9
    n = int(dur * TAXA)
    s = [0.0] * n
    for inicio, f in ((0.0, 660.0), (0.14, 990.0)):
        for i in range(int(inicio * TAXA), n):
            t = i / TAXA - inicio
            env = math.exp(-t * 6.0) * min(1.0, t / 0.004)
            s[i] += env * (math.sin(2 * math.pi * f * t) + 0.35 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t * 8.0))
    return s


def sinal_perdido():
    """Um tom que cai de 440 para 90 Hz com estática por cima, e corta: o rádio da base apagou."""
    dur = 1.8
    n = int(dur * TAXA)
    fase = 0.0
    s = []
    ruido = 0.0
    for i in range(n):
        t = i / TAXA
        f = 90.0 + 350.0 * (1.0 - t / dur) ** 2
        fase += 2.0 * math.pi * f / TAXA
        v = 0.7 * math.sin(fase) + 0.3 * (1.0 if math.sin(fase) > 0 else -1.0)
        ruido = ruido * 0.6 + random.uniform(-1, 1) * 0.4
        estalo = 1.0 if random.random() < 0.002 else 0.0
        v = v * (1.0 - 0.4 * t / dur) + ruido * (0.25 + 0.5 * t / dur) + estalo * random.uniform(-1, 1)
        env = min(1.0, t / 0.02) * (1.0 if t < dur - 0.06 else (dur - t) / 0.06)
        s.append(v * env)
    return s


if __name__ == "__main__":
    os.makedirs(PASTA, exist_ok=True)
    gravar("sirene", sirene())
    gravar("torre_tiro", torre_tiro())
    gravar("obra_pronta", obra_pronta())
    gravar("sinal_perdido", sinal_perdido())
