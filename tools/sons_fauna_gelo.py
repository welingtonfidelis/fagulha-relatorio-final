#!/usr/bin/env python3
"""Os sons da fauna do gelo (relatório §310), feitos por código com as ferramentas da `sons_etapa4.py`. O susto de
cada bando comum começa com o alarme do bicho (dois trinados de FM, que não são de bicho da Terra) e segue com o
barulho do jeito de fugir; o gigante tem o chamado, o laço do sulco e o gelo quebrando.

- `fauna_pulga_gelo`: o alarme fino e a rajada de estouros do bando saindo da neve como pipoca;
- `fauna_pulga_gelo_pulo`: um estouro só (cada pulga ao sair da neve);
- `fauna_caranguejo_cristal`: o alarme de vidro, os cristais tinindo e as pontas das patas correndo no gelo;
- `fauna_caranguejo_cristal_senta`: o casco batendo na neve e um cristal tinindo (quando ele se abaixa de novo);
- `fauna_mariposa_geada`: o bater das asas que acelera e o tinir fino da geada caindo;
- `fauna_leviata_geleira`: o chamado grave do gigante (um gemido de geleira, com eco);
- `fauna_leviata_geleira_rastro`: o laço da neve sendo aberta e pisada (3 s, sem emenda);
- `fauna_leviata_geleira_gelo`: um bloco de gelo quebrando (o estalo, o baque e os cacos).

Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_fauna_gelo.py [nome...]
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, eco, emendar, gravar, passa_alta, passa_baixa, ping, ressoa, ruido, saturar, \
    somar, vazio


def _trinado(f0, f1, dur, mod, prof, ganho=1.0):
    """Um trinado de FM: o tom vai de f0 a f1, tremendo `mod` vezes por segundo."""
    n = int(dur * TAXA)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        fase += TAU * (f + prof * f * math.sin(TAU * mod * i / TAXA)) / TAXA
        out.append(ganho * math.sin(math.pi * t) ** 0.6 * math.sin(fase))
    return out


def _alarme(s, f, ganho=0.55):
    """Os dois trinados do alarme, o segundo mais agudo."""
    somar(s, _trinado(f, f * 0.7, 0.09, 38.0, 0.12), 0, ganho)
    somar(s, _trinado(f * 1.25, f * 0.8, 0.11, 44.0, 0.14), int(0.12 * TAXA), ganho * 0.9)


def _estouro(rnd, f=480.0, sobe=2.6):
    """O estouro de pipoca: um tom curto que sobe depressa, com o estalo no começo e o sopro da neve depois."""
    n = int(0.2 * TAXA)
    s = [0.0] * n
    k = int(0.035 * TAXA)
    fase = 0.0
    for i in range(k):
        fase += TAU * f * (1.0 + sobe * i / k) / TAXA
        s[i] += math.sin(fase) * math.exp(-i / (0.4 * k))
    clique = [a * math.exp(-i / (0.0008 * TAXA)) for i, a in enumerate(ruido(int(0.004 * TAXA), rnd))]
    somar(s, passa_alta(clique, 1500.0), 0, 0.7)
    m = int(0.16 * TAXA)
    sopro = [a * math.sin(math.pi * i / m) ** 0.5 * (1.0 - i / m) ** 2 for i, a in enumerate(ruido(m, rnd))]
    somar(s, passa_alta(passa_baixa(sopro, 5000.0), 1800.0), int(0.012 * TAXA), 0.35)
    return s


def fauna_pulga_gelo():
    rnd = random.Random(3091)
    s = vazio(1.1)
    _alarme(s, 3300.0, 0.5)
    t = 0.2
    while t < 0.85:  # a rajada: os estouros vão rareando
        somar(s, _estouro(rnd, rnd.uniform(380.0, 620.0), rnd.uniform(2.0, 3.2)), int(t * TAXA),
              rnd.uniform(0.35, 0.7) * (1.15 - t))
        t += rnd.uniform(0.035, 0.11) * (1.0 + 1.2 * t)
    return s[:int(1.08 * TAXA)]


def fauna_pulga_gelo_pulo():
    rnd = random.Random(3092)
    return _estouro(rnd, 520.0, 2.8)


def _tinir(s, rnd, t0, t1, quantos, f0, f1, ganho, decai=0.06):
    for _ in range(quantos):
        f = rnd.uniform(f0, f1)
        somar(s, ping(f, 0.3, decai * rnd.uniform(0.6, 1.4)), int(rnd.uniform(t0, t1) * TAXA),
              ganho * rnd.uniform(0.5, 1.0))


def fauna_caranguejo_cristal():
    rnd = random.Random(3093)
    s = vazio(1.7)
    _alarme(s, 2300.0, 0.5)
    _tinir(s, rnd, 0.16, 0.5, 6, 2600.0, 4600.0, 0.22)
    # as pontas das patas no gelo: tiques secos, uns 24 por segundo, de três em três
    t = 0.24
    while t < 1.25:
        k = int(0.012 * TAXA)
        tique = [a * math.exp(-i / (0.0016 * TAXA)) for i, a in enumerate(ruido(k, rnd))]
        somar(s, ressoa(passa_alta(tique, 1200.0), rnd.uniform(2600.0, 3600.0), 4.0), int(t * TAXA),
              rnd.uniform(0.5, 0.9) * min(1.0, (1.4 - t) * 1.6))
        t += rnd.uniform(0.03, 0.05)
    return s[:int(1.5 * TAXA)]


def fauna_caranguejo_cristal_senta():
    rnd = random.Random(3094)
    s = vazio(0.75)
    k = int(0.16 * TAXA)
    baque = [math.sin(TAU * (150.0 - 60.0 * i / k) * i / TAXA) * math.exp(-i / (0.035 * TAXA)) for i in range(k)]
    somar(s, baque, 0, 0.8)
    somar(s, passa_baixa([a * math.exp(-i / (0.012 * TAXA)) for i, a in enumerate(ruido(k, rnd))], 900.0), 0, 0.6)
    _tinir(s, rnd, 0.03, 0.12, 3, 3000.0, 5200.0, 0.3, 0.09)
    return s[:int(0.6 * TAXA)]


def fauna_mariposa_geada():
    rnd = random.Random(3095)
    s = vazio(1.9)
    _alarme(s, 2800.0, 0.3)
    # as asas: sopros surdos que aceleram (de 14 para 26 por segundo) e vão embora
    n = int(1.45 * TAXA)
    sopro = passa_baixa(passa_alta(ruido(n, rnd), 180.0), 950.0)
    fase = 0.0
    asas = []
    for i, a in enumerate(sopro):
        t = i / n
        fase += TAU * (14.0 + 12.0 * t) / TAXA
        bate = max(0.0, math.sin(fase)) ** 2.5
        asas.append(a * bate * min(1.0, t * 12.0) * (1.0 - t) ** 1.3)
    somar(s, asas, int(0.1 * TAXA), 1.6)
    # a geada: pontinhos finos de vidro, subindo
    for k in range(16):
        t = 0.18 + 0.075 * k + rnd.uniform(-0.02, 0.02)
        somar(s, ping(4200.0 + 190.0 * k + rnd.uniform(-200.0, 200.0), 0.22, 0.045), int(t * TAXA),
              rnd.uniform(0.07, 0.15) * (1.0 - k / 22.0))
    return s[:int(1.7 * TAXA)]


def fauna_leviata_geleira():
    rnd = random.Random(3096)
    dur = 3.4
    n = int(dur * TAXA)
    s = [0.0] * n
    # o gemido: um tom grave que sobe e desce, com os harmônicos de um casco oco e um tremor lento
    fase = 0.0
    for i in range(n):
        t = i / n
        f = 52.0 + 34.0 * math.sin(math.pi * t) ** 2 - 10.0 * t
        f *= 1.0 + 0.018 * math.sin(TAU * 5.3 * i / TAXA)
        fase += TAU * f / TAXA
        env = min(1.0, t * 7.0) * (1.0 - t) ** 0.8
        s[i] = env * (math.sin(fase) + 0.5 * math.sin(2.0 * fase + 0.4) + 0.33 * math.sin(3.0 * fase)
                      + 0.2 * math.sin(5.02 * fase))
    s = saturar(s, 1.4)
    # o gelo rangendo por cima: ruído apertado numa faixa que escorrega
    rang = ruido(n, rnd)
    a = ressoa(rang, 420.0, 9.0)
    b = ressoa(rang, 780.0, 12.0)
    for i in range(n):
        t = i / n
        tremor = 0.5 + 0.5 * math.sin(TAU * (7.0 + 9.0 * t) * i / TAXA)
        s[i] += (a[i] * (1.0 - t) + b[i] * t) * 0.9 * tremor * math.sin(math.pi * t) ** 1.5
    s = passa_baixa(s, 2400.0)
    return eco(s, 0.31, 0.32, 3)


def fauna_leviata_geleira_rastro():
    rnd = random.Random(3097)
    dur = 3.0
    extra = 0.5
    n = int((dur + extra) * TAXA)
    # o ronco do corpo arrastando: ruído grave que respira
    grave = passa_baixa(passa_baixa(ruido(n, rnd), 170.0), 260.0)
    s = [g * 5.0 * (0.75 + 0.25 * math.sin(TAU * 2.0 * i / (dur * TAXA))) for i, g in enumerate(grave)]
    # a neve rachando e sendo esmagada: grãos de ruído numa faixa média, muitos e curtos
    t = 0.0
    while t < dur + extra - 0.12:
        k = int(rnd.uniform(0.02, 0.09) * TAXA)
        grao = [a * math.sin(math.pi * i / k) ** 0.7 for i, a in enumerate(ruido(k, rnd))]
        grao = ressoa(grao, rnd.uniform(700.0, 2600.0), 1.6)
        i0 = int(t * TAXA)
        g = rnd.uniform(0.15, 0.55)
        for i, a in enumerate(grao):
            s[i0 + i] += a * g
        t += rnd.uniform(0.012, 0.06)
    chiado = passa_alta(passa_baixa(ruido(n, rnd), 5200.0), 1400.0)
    s = [x + c * 0.1 for x, c in zip(s, chiado)]
    return emendar(s, int(dur * TAXA))


def fauna_leviata_geleira_gelo():
    rnd = random.Random(3098)
    s = vazio(1.9)
    # o estalo seco, o baque grave do bloco e o ruído do gelo abrindo
    k = int(0.02 * TAXA)
    somar(s, passa_alta([a * math.exp(-i / (0.003 * TAXA)) for i, a in enumerate(ruido(k, rnd))], 900.0), 0, 1.0)
    m = int(0.4 * TAXA)
    baque = [math.sin(TAU * (95.0 - 45.0 * i / m) * i / TAXA) * math.exp(-i / (0.09 * TAXA)) for i in range(m)]
    somar(s, baque, int(0.004 * TAXA), 1.0)
    r = int(0.5 * TAXA)
    racha = [a * math.exp(-i / (0.11 * TAXA)) for i, a in enumerate(ruido(r, rnd))]
    somar(s, ressoa(racha, 1700.0, 0.9), int(0.006 * TAXA), 0.9)
    # os cacos: muitos tinidos de vidro grosso, espalhando e rareando, e os que caem na neve depois
    for _ in range(34):
        t = 0.02 + rnd.random() ** 1.8 * 0.75
        somar(s, ping(rnd.uniform(1500.0, 6500.0), 0.25, rnd.uniform(0.015, 0.06)), int(t * TAXA),
              rnd.uniform(0.12, 0.34) * (1.1 - t))
    for _ in range(6):
        t = rnd.uniform(0.75, 1.35)
        j = int(0.07 * TAXA)
        puf = [a * math.sin(math.pi * i / j) for i, a in enumerate(ruido(j, rnd))]
        somar(s, passa_baixa(puf, 700.0), int(t * TAXA), rnd.uniform(0.15, 0.3))
    return s[:int(1.6 * TAXA)]


SONS = [fauna_pulga_gelo, fauna_pulga_gelo_pulo, fauna_caranguejo_cristal, fauna_caranguejo_cristal_senta,
        fauna_mariposa_geada, fauna_leviata_geleira, fauna_leviata_geleira_rastro, fauna_leviata_geleira_gelo]


def main():
    quais = sys.argv[1:]
    for f in SONS:
        if not quais or f.__name__ in quais:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
