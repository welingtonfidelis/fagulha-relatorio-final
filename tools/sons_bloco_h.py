#!/usr/bin/env python3
"""Os sons do bloco H do plano (o combate que se sente), sintetizados como os da `sons_etapa4.py` (que dá as
ferramentas):

- `ricochete_1` a `_3` (doc §110, a H2): a bala batendo na couraça do tanque de frente e saltando: o tique seco do
  metal, o tilintar de três parciais desafinados e o assobio curto descendo da bala que foi embora. Ensina, pelo
  ouvido, que de frente não entra.

Grava em assets/sons/ (WAV mono, 16 bits).

    python3 tools/sons_bloco_h.py             # todos
    python3 tools/sons_bloco_h.py ricochete   # só os que têm "ricochete" no nome
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, ping, ruido, saturar, somar, vazio


def ricochete(semente):
    rnd = random.Random(semente)
    s = vazio(0.42)
    # o tique: um estalo de ruído agudo, 3 ms
    tique = passa_alta(ruido(int(0.004 * TAXA), rnd), 2500.0)
    tique = [a * math.exp(-i / (0.0012 * TAXA)) for i, a in enumerate(tique)]
    somar(s, tique, 0, 2.2)
    # o tilintar: três parciais que não casam (metal, não sino), cada um morrendo no seu tempo
    base = rnd.uniform(2100.0, 2700.0)
    for k, (mult, decai, ganho) in enumerate(((1.0, 0.05, 0.9), (1.53, 0.035, 0.6), (2.29, 0.022, 0.45))):
        somar(s, ping(base * mult * rnd.uniform(0.98, 1.02), 0.25, decai, fase=rnd.uniform(0.0, TAU)), int(0.001 * TAXA), ganho)
    # o assobio: a bala indo embora, descendo de tom e sumindo
    ini = rnd.uniform(3400.0, 4200.0)
    fim = ini * rnd.uniform(0.45, 0.6)
    dur = rnd.uniform(0.2, 0.28)
    n = int(dur * TAXA)
    fase = 0.0
    assobio = []
    for i in range(n):
        t = i / TAXA
        f = ini + (fim - ini) * (t / dur) ** 0.7
        fase += TAU * f / TAXA
        env = min(1.0, t / 0.015) * (1.0 - t / dur) ** 1.6
        assobio.append(math.sin(fase) * env * 0.32)
    somar(s, assobio, int(rnd.uniform(0.01, 0.03) * TAXA))
    return saturar(s, 1.2)


SONS = {
    "ricochete_1": lambda: ricochete(1301),
    "ricochete_2": lambda: ricochete(1302),
    "ricochete_3": lambda: ricochete(1303),
}

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f())
