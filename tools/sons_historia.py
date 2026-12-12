#!/usr/bin/env python3
"""Os sons da história (relatório §279), sintetizados como os da `sons_etapa4.py`:

- `historia_radio`: a mensagem que chega da Arca (a vigia, a Arca, a sonda): um chiado curto de rádio que abre, dois
  bipes baixos e o chiado fechando. Toca a cada fala no aviso em cima à esquerda; fica baixo, para não assustar.

Grava em assets/sons/ (WAV mono, 16 bits).

    python3 tools/sons_historia.py
"""
import math
import random

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ressoa, ruido, somar, vazio


def _bipe(freq, dur):
    n = int(dur * TAXA)
    out = []
    for i in range(n):
        t = i / n
        env = min(1.0, t * 12.0) * min(1.0, (1.0 - t) * 8.0)
        out.append(env * (math.sin(TAU * freq * i / TAXA) + 0.25 * math.sin(TAU * freq * 2.0 * i / TAXA)))
    return out


def radio():
    rnd = random.Random(279)
    s = vazio(0.95)
    # o chiado: ruído passado por uma banda de rádio, abrindo e fechando
    ch = passa_baixa(passa_alta(ruido(int(0.95 * TAXA), rnd), 900.0), 3200.0)
    n = len(ch)
    for i in range(n):
        t = i / n
        env = 0.0
        if t < 0.18:
            env = t / 0.18
        elif t < 0.3:
            env = 1.0 - (t - 0.18) / 0.12 * 0.85
        elif t > 0.82:
            env = (t - 0.82) / 0.18 * 0.6 * (1.0 - (t - 0.82) / 0.18)
        else:
            env = 0.15
        ch[i] *= env * (0.75 + 0.25 * math.sin(TAU * 31.0 * i / TAXA))
    somar(s, ch, 0, 0.5)
    # os dois bipes, o segundo mais grave
    somar(s, ressoa(_bipe(880.0, 0.09), 880.0, 6.0), int(0.32 * TAXA), 0.42)
    somar(s, ressoa(_bipe(660.0, 0.12), 660.0, 6.0), int(0.47 * TAXA), 0.38)
    return s


if __name__ == "__main__":
    gravar("historia_radio", radio())
