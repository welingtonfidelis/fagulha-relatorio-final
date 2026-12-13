#!/usr/bin/env python3
"""Os sons da fauna da floresta (relatório §310), sintetizados com as ferramentas da `sons_etapa4.py`. O susto de
cada bicho comum (`fauna_<id>`, que a `Fauna` toca no meio do bando) e os sons do comportamento:

- `fauna_besouro_lanterna`: os bulbos piscando juntos (quatro tinidos de vidro, no compasso das piscadas do jogo) e
  as patinhas correndo na casca, cada vez mais depressa;
- `fauna_louva_galho`: o rangido de madeira da vara que endurece e dois estalos de graveto;
- `fauna_louva_galho_passo`: as batidas secas das pernas de pau quando ele sai correndo (o que se ouve atrás da
  câmera);
- `fauna_planador_folha`: o pio fino de alarme, que desce, e o estalo das abas abrindo;
- `fauna_planador_folha_salto`: o sopro das abas no salto, com um fio de assobio;
- `fauna_andarilho_copa`: o canto do gigante, um sopro grave de tubo (as chaminés das costas), que sobe e cai, com a
  madeira rangendo;
- `fauna_andarilho_copa_passo`: o pé batendo no chão: o baque grave, a madeira e os cacos caindo.

Grava em assets/sons/ (WAV mono, 44,1 kHz, 16 bits).

    python3 tools/sons_fauna_floresta.py [parte do nome]
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ping, ressoa, ruido, saturar, somar, vazio

PISCA = 3.4  # piscadas por segundo (`besouro_lanterna.gd`)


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


def fauna_besouro_lanterna():
    rnd = random.Random(3091)
    s = vazio(1.35)
    # os tinidos de vidro, um por piscada: dois tons que batem um no outro
    for k in range(4):
        t0 = int(k / PISCA * TAXA)
        f = 2850.0 * (1.0 + 0.06 * (k % 2))
        somar(s, ping(f, 0.16, 0.035), t0, 0.5)
        somar(s, ping(f * 1.507, 0.12, 0.022), t0, 0.32)
        somar(s, _varre(f * 0.5, f * 0.62, 0.05, harm=((2.0, 0.3),)), t0, 0.2)
    # as patinhas na casca: os estalos miúdos cada vez mais juntos
    t = 0.3
    passo = 0.055
    while t < 1.3:
        somar(s, _estalo(rnd, 0.006, 2600.0, 0.0009), int(t * TAXA), rnd.uniform(0.12, 0.3) * min(1.0, (1.35 - t) * 3.0))
        t += passo * rnd.uniform(0.6, 1.3)
        passo = max(0.016, passo * 0.94)
    return s


def fauna_louva_galho():
    rnd = random.Random(3092)
    s = vazio(1.0)
    # o rangido: um tom áspero e grave que escorrega, em soluços
    n = int(0.55 * TAXA)
    fase = 0.0
    rang = []
    for i in range(n):
        t = i / n
        f = 150.0 - 55.0 * t + 22.0 * math.sin(TAU * 7.0 * t)
        fase += TAU * f / TAXA
        dente = 2.0 * ((fase / TAU) % 1.0) - 1.0
        solu = 0.55 + 0.45 * math.sin(TAU * 31.0 * t + 2.0 * math.sin(TAU * 5.0 * t))
        rang.append(dente * solu * math.sin(math.pi * t) ** 0.5)
    somar(s, ressoa(rang, 620.0, 2.2), 0, 1.4)
    somar(s, ressoa(rang, 1450.0, 3.0), 0, 0.7)
    # os dois estalos de graveto
    for t0, g in ((0.5, 1.0), (0.68, 0.7)):
        somar(s, _estalo(rnd, 0.02, 1200.0, 0.003), int(t0 * TAXA), 0.9 * g)
        somar(s, ping(210.0, 0.09, 0.02), int(t0 * TAXA), 0.5 * g)
        somar(s, ping(1750.0, 0.04, 0.008), int(t0 * TAXA), 0.3 * g)
    return s


def fauna_louva_galho_passo():
    rnd = random.Random(3093)
    s = vazio(0.75)
    t = 0.0
    passo = 0.12
    while t < 0.68:
        f = rnd.uniform(520.0, 900.0)
        g = rnd.uniform(0.5, 1.0) * (1.0 - 0.6 * t)
        somar(s, ping(f, 0.06, 0.012), int(t * TAXA), 0.7 * g)
        somar(s, ping(f * 2.63, 0.03, 0.006), int(t * TAXA), 0.3 * g)
        somar(s, _estalo(rnd, 0.008, 1500.0, 0.0012), int(t * TAXA), 0.4 * g)
        t += passo * rnd.uniform(0.8, 1.2)
        passo = max(0.05, passo * 0.86)
    return s


def fauna_planador_folha():
    rnd = random.Random(3094)
    s = vazio(0.95)
    # o pio: três notas finas que descem, tremidas
    for k, (f, g) in enumerate(((3900.0, 0.5), (3300.0, 0.45), (2500.0, 0.4))):
        somar(s, _varre(f, f * 0.78, 0.085, treme=55.0, prof=0.05, harm=((2.0, 0.2),)), int(k * 0.1 * TAXA), g)
    # as abas abrindo: o estalo de folha dura e o sopro
    somar(s, _estalo(rnd, 0.03, 700.0, 0.005), int(0.36 * TAXA), 0.9)
    somar(s, passa_baixa(_sopro(rnd, 0.5, 900.0, 0.9, 0.5), 2400.0), int(0.36 * TAXA), 1.6)
    return s


def fauna_planador_folha_salto():
    rnd = random.Random(3095)
    s = vazio(0.6)
    n = int(0.55 * TAXA)
    ar = [a * (i / n) ** 0.4 * (1.0 - i / n) ** 1.6 for i, a in enumerate(ruido(n, rnd))]
    somar(s, ressoa(ar, 1300.0, 0.8), 0, 1.6)
    somar(s, _estalo(rnd, 0.02, 900.0, 0.004), int(0.02 * TAXA), 0.45)
    somar(s, _varre(2900.0, 1900.0, 0.3, treme=30.0, prof=0.02), int(0.08 * TAXA), 0.12)
    return s


def fauna_andarilho_copa():
    rnd = random.Random(3096)
    dur = 3.6
    s = vazio(dur)
    n = int(dur * TAXA)
    # o tubo: o tom grave que sobe e cai, com os harmônicos ímpares (um tubo fechado) e o tremor lento
    fase = 0.0
    tubo = []
    for i in range(n):
        t = i / n
        f = 62.0 * (1.0 + 0.32 * math.sin(math.pi * t) ** 2 - 0.2 * t) * (1.0 + 0.012 * math.sin(TAU * 4.3 * i / TAXA))
        fase += TAU * f / TAXA
        a = math.sin(fase) + 0.5 * math.sin(3.0 * fase) + 0.28 * math.sin(5.0 * fase + 1.0) + 0.12 * math.sin(7.0 * fase)
        tubo.append(a * math.sin(math.pi * t) ** 0.7 * (0.8 + 0.2 * math.sin(TAU * 1.7 * t)))
    somar(s, passa_baixa(tubo, 900.0), 0, 0.8)
    # o sopro pelas chaminés
    somar(s, _sopro(rnd, dur, 310.0, 1.6, 0.8), 0, 2.2)
    somar(s, _sopro(rnd, dur, 760.0, 2.4, 1.4), 0, 0.9)
    # a madeira rangendo
    for _ in range(7):
        t0 = rnd.uniform(0.3, dur - 0.5)
        f = rnd.uniform(90.0, 160.0)
        somar(s, ressoa(_varre(f, f * rnd.uniform(0.7, 1.2), 0.22, treme=27.0, prof=0.3, harm=((2.0, 0.6), (3.0, 0.5))),
                        rnd.uniform(500.0, 900.0), 2.5), int(t0 * TAXA), 0.22)
    return saturar(s, 1.2)


def fauna_andarilho_copa_passo():
    rnd = random.Random(3097)
    s = vazio(1.5)
    # o baque: o grave que cai e o chão cedendo
    k = int(0.7 * TAXA)
    fase = 0.0
    baque = []
    for i in range(k):
        fase += TAU * (78.0 * math.exp(-i / (0.09 * TAXA)) + 34.0) / TAXA
        baque.append(math.sin(fase) * math.exp(-i / (0.16 * TAXA)))
    somar(s, baque, 0, 1.3)
    terra = [a * math.exp(-i / (0.07 * TAXA)) for i, a in enumerate(ruido(int(0.5 * TAXA), rnd))]
    somar(s, passa_baixa(terra, 320.0), 0, 2.4)
    # a perna de tronco range com o peso
    somar(s, ressoa(_varre(120.0, 85.0, 0.4, treme=23.0, prof=0.35, harm=((2.0, 0.6), (3.0, 0.4))), 700.0, 2.0),
          int(0.08 * TAXA), 0.5)
    # os cacos e as folhas caindo
    t = 0.2
    while t < 1.4:
        somar(s, _estalo(rnd, 0.01, 1400.0, 0.002), int(t * TAXA), rnd.uniform(0.05, 0.16) * (1.5 - t))
        t += rnd.uniform(0.03, 0.12)
    return saturar(s, 1.3)


SONS = [fauna_besouro_lanterna, fauna_louva_galho, fauna_louva_galho_passo, fauna_planador_folha,
        fauna_planador_folha_salto, fauna_andarilho_copa, fauna_andarilho_copa_passo]


def main():
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for f in SONS:
        if filtro in f.__name__:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
