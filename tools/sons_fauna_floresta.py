#!/usr/bin/env python3
"""Os sons da fauna da floresta (relatório §318, a lista nova dele), sintetizados com as ferramentas da
`sons_etapa4.py`. O susto de cada criatura comum (`fauna_<id>`, que a `Fauna` toca no meio do bando) e os sons do
comportamento:

- `fauna_cupula_faro`: as esferas piscando juntas (quatro tinidos de vidro, no compasso das piscadas do jogo) e a
  geleia escorregando depressa na casca;
- `fauna_haste_bifurcada`: o rangido de pedra da casca fóssil que endurece e dois estalos secos;
- `fauna_haste_bifurcada_giro`: as três pontas batendo no chão, uma atrás da outra, quando ela sai girando (o que se
  ouve atrás da câmera);
- `fauna_disco_esporo`: o alarme de ar, três apitos de sopro que descem, e a baforada dos três bocais;
- `fauna_disco_esporo_sopro`: a baforada dos bocais quando ele se solta da boca da árvore;
- `fauna_torre_pendulo`: o canto do gigante, um sopro grave de tubo (a boca do topo), com o tique-taque lento do
  prumo;
- `fauna_torre_pendulo_recolhe`: a perna de telescópio encolhendo: o chiado de ar e os canos correndo um no outro;
- `fauna_torre_pendulo_passo`: a estaca cravando no chão: o baque grave, o engate dos canos e os cacos caindo.

Grava em assets/sons/ (WAV mono, 44,1 kHz, 16 bits).

    python3 tools/sons_fauna_floresta.py [parte do nome]
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ping, ressoa, ruido, saturar, somar, vazio

PISCA = 4.0  # piscadas por segundo (`cupula_faro.gd`)


def _varre(f0, f1, dur, treme=0.0, prof=0.0, forma=0.6, harm=()):
    """Um tom que vai de f0 a f1, tremendo `treme` vezes por segundo, com os harmônicos `harm` ((múltiplo, ganho))."""
    n = int(dur * TAXA)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / n
        f = f0 * (f1 / f0) ** t
        fase += TAU * f * (1.0 + prof * math.sin(TAU * treme * i / TAXA)) / TAXA
        a = math.sin(fase) + sum(g * math.sin(fase * m) for m, g in harm)
        out.append(a * math.sin(math.pi * t) ** forma)
    return out


def _estalo(rnd, dur=0.012, corte=1800.0, decai=0.0016):
    k = int(dur * TAXA)
    return passa_alta([a * math.exp(-i / (decai * TAXA)) for i, a in enumerate(ruido(k, rnd))], corte)


def _sopro(rnd, dur, freq, q, forma=1.0):
    n = int(dur * TAXA)
    return ressoa([a * math.sin(math.pi * i / n) ** forma for i, a in enumerate(ruido(n, rnd))], freq, q)


def fauna_cupula_faro():
    rnd = random.Random(4091)
    s = vazio(1.45)
    # os tinidos de vidro, um por piscada: dois tons que batem um no outro, e o grave que acende junto
    for k in range(4):
        t0 = int(k / PISCA * TAXA)
        f = 2350.0 * (1.0 + 0.045 * (k % 2))
        somar(s, ping(f, 0.2, 0.05), t0, 0.5)
        somar(s, ping(f * 1.498, 0.16, 0.03), t0, 0.3)
        somar(s, ping(f * 2.76, 0.08, 0.012), t0, 0.14)
        somar(s, _varre(f * 0.25, f * 0.27, 0.11, harm=((2.0, 0.4),)), t0, 0.26)
    # a geleia escorregando na casca: um chiado molhado que cresce depois das piscadas
    n = int(0.75 * TAXA)
    molhado = [a * (i / n) ** 0.7 * (1.0 - i / n) ** 0.8 * (0.6 + 0.4 * math.sin(TAU * 13.0 * i / TAXA))
               for i, a in enumerate(ruido(n, rnd))]
    somar(s, passa_baixa(ressoa(molhado, 780.0, 1.2), 2100.0), int(0.62 * TAXA), 1.5)
    return s


def fauna_haste_bifurcada():
    rnd = random.Random(4092)
    s = vazio(1.0)
    # o rangido de pedra: um tom áspero e grave que escorrega, em soluços
    n = int(0.5 * TAXA)
    fase = 0.0
    rang = []
    for i in range(n):
        t = i / n
        f = 96.0 - 30.0 * t + 14.0 * math.sin(TAU * 6.0 * t)
        fase += TAU * f / TAXA
        dente = 2.0 * ((fase / TAU) % 1.0) - 1.0
        solu = 0.5 + 0.5 * math.sin(TAU * 23.0 * t + 2.0 * math.sin(TAU * 4.0 * t))
        rang.append(dente * solu * math.sin(math.pi * t) ** 0.5)
    somar(s, ressoa(rang, 420.0, 2.4), 0, 1.4)
    somar(s, ressoa(rang, 1150.0, 3.2), 0, 0.6)
    # os dois estalos secos, de pedra
    for t0, g in ((0.46, 1.0), (0.66, 0.7)):
        somar(s, _estalo(rnd, 0.016, 1500.0, 0.0022), int(t0 * TAXA), 0.9 * g)
        somar(s, ping(1320.0, 0.07, 0.014), int(t0 * TAXA), 0.5 * g)
        somar(s, ping(3410.0, 0.03, 0.006), int(t0 * TAXA), 0.3 * g)
        somar(s, ping(170.0, 0.08, 0.02), int(t0 * TAXA), 0.35 * g)
    return s


def fauna_haste_bifurcada_giro():
    rnd = random.Random(4093)
    s = vazio(0.8)
    # as três pontas, uma atrás da outra, três voltas cada vez mais depressa
    t = 0.0
    passo = 0.085
    k = 0
    while t < 0.7:
        f = (980.0, 1240.0, 830.0)[k % 3] * rnd.uniform(0.96, 1.04)
        g = rnd.uniform(0.6, 1.0) * (1.0 - 0.5 * t)
        somar(s, ping(f, 0.05, 0.01), int(t * TAXA), 0.7 * g)
        somar(s, ping(f * 2.71, 0.025, 0.005), int(t * TAXA), 0.3 * g)
        somar(s, _estalo(rnd, 0.007, 1700.0, 0.001), int(t * TAXA), 0.45 * g)
        t += passo * rnd.uniform(0.85, 1.15)
        passo = max(0.045, passo * 0.9)
        k += 1
    # o corpo cortando o ar no giro
    somar(s, passa_baixa(_sopro(rnd, 0.7, 520.0, 1.0, 0.6), 1500.0), 0, 0.5)
    return s


def fauna_disco_esporo():
    rnd = random.Random(4094)
    s = vazio(1.0)
    # o alarme: três apitos de sopro (o ar pelos bocais), cada um mais grave
    for k, (f, g) in enumerate(((2100.0, 1.0), (1750.0, 0.9), (1380.0, 0.8))):
        n = int(0.11 * TAXA)
        ar = [a * math.sin(math.pi * i / n) ** 0.6 for i, a in enumerate(ruido(n, rnd))]
        somar(s, ressoa(ar, f, 9.0), int(k * 0.13 * TAXA), 1.2 * g)
        somar(s, _varre(f, f * 0.9, 0.11, treme=40.0, prof=0.03), int(k * 0.13 * TAXA), 0.16 * g)
    # a baforada dos três bocais
    n = int(0.55 * TAXA)
    ar = [a * (i / n) ** 0.3 * (1.0 - i / n) ** 1.8 for i, a in enumerate(ruido(n, rnd))]
    somar(s, ressoa(ar, 900.0, 0.8), int(0.42 * TAXA), 1.5)
    somar(s, passa_baixa(ar, 420.0), int(0.42 * TAXA), 0.9)
    return s


def fauna_disco_esporo_sopro():
    rnd = random.Random(4095)
    s = vazio(0.7)
    # três baforadas quase juntas (um bocal de cada vez) e o ar que fica soprando
    for k in range(3):
        n = int(0.22 * TAXA)
        ar = [a * (i / n) ** 0.25 * (1.0 - i / n) ** 2.2 for i, a in enumerate(ruido(n, rnd))]
        somar(s, ressoa(ar, 1050.0 + 170.0 * k, 0.9), int(k * 0.045 * TAXA), 1.2)
    n = int(0.6 * TAXA)
    resto = [a * (i / n) ** 0.5 * (1.0 - i / n) ** 1.4 for i, a in enumerate(ruido(n, rnd))]
    somar(s, passa_baixa(ressoa(resto, 620.0, 0.7), 1800.0), int(0.05 * TAXA), 0.9)
    somar(s, _varre(1500.0, 980.0, 0.32, treme=24.0, prof=0.02), int(0.06 * TAXA), 0.08)
    return s


def fauna_torre_pendulo():
    rnd = random.Random(4096)
    dur = 3.8
    s = vazio(dur)
    n = int(dur * TAXA)
    # o tubo: o tom grave que sobe e cai, com os harmônicos ímpares (um tubo fechado) e o tremor lento
    fase = 0.0
    tubo = []
    for i in range(n):
        t = i / n
        f = 55.0 * (1.0 + 0.22 * math.sin(math.pi * t) ** 2 - 0.12 * t) * (1.0 + 0.01 * math.sin(TAU * 3.1 * i / TAXA))
        fase += TAU * f / TAXA
        a = math.sin(fase) + 0.5 * math.sin(3.0 * fase) + 0.26 * math.sin(5.0 * fase + 1.0) + 0.1 * math.sin(7.0 * fase)
        tubo.append(a * math.sin(math.pi * t) ** 0.7 * (0.8 + 0.2 * math.sin(TAU * 1.3 * t)))
    somar(s, passa_baixa(tubo, 800.0), 0, 0.8)
    somar(s, _sopro(rnd, dur, 280.0, 1.6, 0.8), 0, 2.0)
    somar(s, _sopro(rnd, dur, 690.0, 2.4, 1.4), 0, 0.7)
    # o tique-taque do prumo: quatro batidas ocas, uma aguda e uma grave
    for k in range(4):
        t0 = int((0.35 + 0.85 * k) * TAXA)
        f = 310.0 if k % 2 == 0 else 245.0
        somar(s, ping(f, 0.3, 0.07), t0, 0.5)
        somar(s, ping(f * 2.42, 0.12, 0.025), t0, 0.22)
        somar(s, _estalo(rnd, 0.01, 900.0, 0.002), t0, 0.25)
    return saturar(s, 1.2)


def fauna_torre_pendulo_recolhe():
    rnd = random.Random(4097)
    dur = 1.5
    s = vazio(dur)
    # o ar saindo: o chiado que sobe
    n = int(1.3 * TAXA)
    ar = [a * (i / n) ** 0.4 * (1.0 - i / n) ** 0.9 for i, a in enumerate(ruido(n, rnd))]
    k = n // 6
    for j in range(6):  # (a ressonância sobe em degraus, com o cano entrando)
        somar(s, ressoa(ar[j * k:(j + 1) * k], 600.0 + 190.0 * j, 3.0), j * k, 1.0)
    somar(s, passa_alta(ar, 3000.0), 0, 0.25)
    # os canos correndo um no outro: o tom áspero que sobe e os engates
    somar(s, ressoa(_varre(70.0, 150.0, 1.2, treme=31.0, prof=0.25, harm=((2.0, 0.6), (3.0, 0.5))), 520.0, 2.2),
          int(0.05 * TAXA), 0.45)
    for t0 in (0.18, 0.62, 1.05):
        somar(s, ping(440.0, 0.1, 0.02), int(t0 * TAXA), 0.3)
        somar(s, _estalo(rnd, 0.012, 1100.0, 0.002), int(t0 * TAXA), 0.3)
    return saturar(s, 1.2)


def fauna_torre_pendulo_passo():
    rnd = random.Random(4098)
    s = vazio(1.6)
    # o baque: o grave que cai e o chão cedendo
    k = int(0.75 * TAXA)
    fase = 0.0
    baque = []
    for i in range(k):
        fase += TAU * (72.0 * math.exp(-i / (0.09 * TAXA)) + 31.0) / TAXA
        baque.append(math.sin(fase) * math.exp(-i / (0.17 * TAXA)))
    somar(s, baque, 0, 1.3)
    terra = [a * math.exp(-i / (0.07 * TAXA)) for i, a in enumerate(ruido(int(0.5 * TAXA), rnd))]
    somar(s, passa_baixa(terra, 300.0), 0, 2.4)
    # o engate dos canos com o peso: duas batidas de cano oco
    for t0, f, g in ((0.07, 190.0, 0.6), (0.2, 142.0, 0.45)):
        somar(s, ping(f, 0.35, 0.08), int(t0 * TAXA), g)
        somar(s, ping(f * 2.76, 0.15, 0.03), int(t0 * TAXA), g * 0.4)
        somar(s, _estalo(rnd, 0.014, 800.0, 0.003), int(t0 * TAXA), g * 0.6)
    # os cacos e as folhas caindo
    t = 0.25
    while t < 1.5:
        somar(s, _estalo(rnd, 0.01, 1400.0, 0.002), int(t * TAXA), rnd.uniform(0.05, 0.16) * (1.6 - t))
        t += rnd.uniform(0.03, 0.12)
    return saturar(s, 1.3)


SONS = [fauna_cupula_faro, fauna_haste_bifurcada, fauna_haste_bifurcada_giro, fauna_disco_esporo,
        fauna_disco_esporo_sopro, fauna_torre_pendulo, fauna_torre_pendulo_recolhe, fauna_torre_pendulo_passo]


def main():
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for f in SONS:
        if filtro in f.__name__:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
