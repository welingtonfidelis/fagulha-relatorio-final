#!/usr/bin/env python3
"""Os sons da fauna (relatório §274): o susto de cada bando, um por bicho, sintetizados como os da
`sons_etapa4.py` (que dá as ferramentas). Cada um começa com o grito de alarme do bicho (dois trinados de FM, que não
são de bicho da Terra) e segue com o barulho do jeito de fugir:

- `fauna_aro`: os espinhos chacoalhando, os estalos cada vez mais rápidos do anel que levanta e rola (deserto);
- `fauna_lente`: os cristais tinindo e o chiado da barriga deslizando no gelo;
- `fauna_novelo`: o fu dos fios fechando e o toque surdo do caroço no chão (floresta);
- `fauna_boia`: o plop de afundar e as bolhas subindo (alagado).

Grava em assets/sons/ (WAV mono, 16 bits).

    python3 tools/sons_fauna.py
"""
import math
import random

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ressoa, ruido, somar, vazio


def _trinado(f0, f1, dur, mod, prof, ganho=1.0):
    """Um trinado de FM: o tom vai de f0 a f1, tremendo `mod` vezes por segundo."""
    n = int(dur * TAXA)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        fase += TAU * (f + prof * f * math.sin(TAU * mod * i / TAXA)) / TAXA
        env = math.sin(math.pi * t) ** 0.6
        out.append(ganho * env * math.sin(fase))
    return out


def _alarme(s, f, rnd):
    """Os dois trinados do alarme, o segundo mais agudo."""
    somar(s, _trinado(f, f * 0.7, 0.09, 38.0, 0.12), 0, 0.55)
    somar(s, _trinado(f * 1.25, f * 0.8, 0.11, 44.0, 0.14), int(0.12 * TAXA), 0.5)


def fauna_aro():
    rnd = random.Random(2741)
    s = vazio(1.3)
    _alarme(s, 1900.0, rnd)
    # os estalos dos espinhos, cada vez mais rápidos, e o rolar grave por baixo
    t = 0.18
    passo = 0.07
    while t < 1.15:
        k = int(0.006 * TAXA)
        clique = [a * math.exp(-i / (0.0012 * TAXA)) for i, a in enumerate(ruido(k, rnd))]
        somar(s, passa_alta(clique, 1800.0), int(t * TAXA), rnd.uniform(0.35, 0.7) * (1.2 - 0.6 * (t - 0.18)))
        t += passo * rnd.uniform(0.7, 1.3)
        passo = max(0.022, passo * 0.93)
    n = int(1.0 * TAXA)
    rolar = [a * math.sin(math.pi * i / n) for i, a in enumerate(ruido(n, rnd))]
    somar(s, passa_baixa(rolar, 260.0), int(0.18 * TAXA), 0.9)
    return s


def fauna_lente():
    rnd = random.Random(2742)
    s = vazio(1.2)
    _alarme(s, 2600.0, rnd)
    for _ in range(9):
        f = rnd.uniform(2400.0, 4200.0)
        n = int(0.25 * TAXA)
        tim = [math.sin(TAU * f * i / TAXA) * math.exp(-i / (0.05 * TAXA)) for i in range(n)]
        somar(s, tim, int(rnd.uniform(0.2, 0.6) * TAXA), rnd.uniform(0.12, 0.25))
    n = int(0.85 * TAXA)
    chiado = [a * (1.0 - i / n) ** 1.5 for i, a in enumerate(ruido(n, rnd))]
    somar(s, ressoa(passa_alta(chiado, 2500.0), 5200.0, 2.0), int(0.22 * TAXA), 0.6)
    return s


def fauna_novelo():
    rnd = random.Random(2743)
    s = vazio(1.0)
    _alarme(s, 1500.0, rnd)
    n = int(0.3 * TAXA)
    fu = [a * math.sin(math.pi * i / n) ** 2 for i, a in enumerate(ruido(n, rnd))]
    somar(s, passa_baixa(fu, 900.0), int(0.2 * TAXA), 0.8)
    k = int(0.18 * TAXA)
    toque = [math.sin(TAU * (120.0 - 40.0 * i / k) * i / TAXA) * math.exp(-i / (0.03 * TAXA)) for i in range(k)]
    somar(s, toque, int(0.52 * TAXA), 0.9)
    somar(s, passa_baixa([a * math.exp(-i / (0.01 * TAXA)) for i, a in enumerate(ruido(k, rnd))], 700.0),
          int(0.52 * TAXA), 0.5)
    return s


def fauna_boia():
    rnd = random.Random(2744)
    s = vazio(1.4)
    _alarme(s, 1200.0, rnd)
    k = int(0.12 * TAXA)
    fase = 0.0
    plop = []
    for i in range(k):
        fase += TAU * 260.0 * (1.0 + 1.6 * i / k) / TAXA
        plop.append(math.sin(fase) * math.exp(-i / (0.35 * k)))
    somar(s, plop, int(0.22 * TAXA), 1.0)
    t = 0.32
    while t < 1.2:
        f = rnd.uniform(300.0, 650.0)
        k = int(rnd.uniform(0.03, 0.06) * TAXA)
        fase = 0.0
        b = []
        for i in range(k):
            fase += TAU * f * (1.0 + 1.3 * i / k) / TAXA
            b.append(math.sin(fase) * math.sin(math.pi * i / k))
        somar(s, b, int(t * TAXA), rnd.uniform(0.25, 0.6) * (1.3 - t))
        t += rnd.uniform(0.04, 0.14)
    return passa_baixa(s, 3000.0)


def main():
    for f in (fauna_aro, fauna_lente, fauna_novelo, fauna_boia):
        gravar(f.__name__, f())


if __name__ == "__main__":
    main()
