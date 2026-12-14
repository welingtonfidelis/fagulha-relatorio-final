#!/usr/bin/env python3
"""Os sons da fauna do alagado (relatório §318, a lista nova dele), feitos por código com as ferramentas da
`sons_etapa4.py`:

- `fauna_boia_triangular`: o susto do bando; três toques de vidro (um por anel) e as batidas na água da fuga, cada
  vez mais juntas (a pedra que quica no lago);
- `fauna_cacho_ciano`: o susto; os quatro assobios das esferas murchando e o lodo que as engole;
- `fauna_cacho_ciano_esporos`: o pof das quatro esferas e o chuvisco fino dos esporos;
- `fauna_sino_flutuante`: o susto; o toque cortado no meio, o ar da bexiga saindo, o plop do mergulho e as bolhas;
- `fauna_sino_flutuante_toque`: o som grave do sino, que incha devagar com a bexiga e bate em ondas;
- `fauna_atol_vivo_ronco`: o ronco fundo, de pedra, antes dos jatos;
- `fauna_atol_vivo_vapor`: o jato de vapor de uma chaminé.

Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_fauna_alagado.py [nomes...]
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ressoa, ruido, saturar, somar, vazio


def _varre(f0, f1, dur, decai=None, curva=1.0):
    """Uma senoide que vai de f0 a f1; `decai`: o tempo de morrer (s), ou um arco de seno."""
    n = int(dur * TAXA)
    fase = 0.0
    out = []
    for i in range(n):
        t = i / n
        fase += TAU * (f0 + (f1 - f0) * t ** curva) / TAXA
        env = math.exp(-(i / TAXA) / decai) if decai else math.sin(math.pi * t)
        out.append(math.sin(fase) * env)
    return out


def _sopro(dur, rnd, corte_baixo, corte_alto, ataque=0.05, solta=0.5):
    """Um sopro de ruído entre dois cortes, com o ataque e a solta (em fração da duração)."""
    n = int(dur * TAXA)
    s = passa_alta(passa_baixa(ruido(n, rnd), corte_alto), corte_baixo)
    out = []
    for i, a in enumerate(s):
        t = i / n
        env = min(1.0, t / ataque) * min(1.0, (1.0 - t) / solta)
        out.append(a * env)
    return out


def _bolhas(s, rnd, t0, t1, f=(300.0, 650.0), ganho=0.5):
    t = t0
    while t < t1:
        somar(s, _varre(rnd.uniform(*f), rnd.uniform(*f) * 2.2, rnd.uniform(0.03, 0.06)), int(t * TAXA),
              rnd.uniform(0.4, 1.0) * ganho * (1.0 - 0.7 * (t - t0) / (t1 - t0)))
        t += rnd.uniform(0.04, 0.13)


def _vidro(f, dur, decai):
    """Um toque de vidro: a nota e dois parciais que não são do acorde, morrendo depressa."""
    n = int(dur * TAXA)
    return [(math.sin(TAU * f * i / TAXA) + 0.45 * math.sin(TAU * f * 2.76 * i / TAXA) * math.exp(-i / (0.4 * decai * TAXA))
             + 0.2 * math.sin(TAU * f * 5.4 * i / TAXA) * math.exp(-i / (0.2 * decai * TAXA))) * math.exp(-i / (decai * TAXA))
            for i in range(n)]


def fauna_boia_triangular():
    rnd = random.Random(3191)
    s = vazio(1.3)
    # os três toques de vidro do alarme, um por anel
    for k, f in enumerate((2350.0, 2960.0, 3520.0)):
        somar(s, _vidro(f, 0.22, 0.05), int(0.065 * k * TAXA), 0.45)
    # as batidas dos anéis na água, cada vez mais juntas e mais fracas
    t = 0.24
    passo = 0.17
    while t < 1.15:
        f = rnd.uniform(430.0, 640.0)
        somar(s, _varre(f * 1.7, f, 0.05, decai=0.014), int(t * TAXA), 0.9 * (1.3 - t))
        somar(s, _sopro(0.07, rnd, 1500.0, 6000.0, 0.02, 0.9), int(t * TAXA), 0.45 * (1.3 - t))
        t += passo
        passo = max(0.05, passo * 0.82)
    return s


def fauna_cacho_ciano():
    rnd = random.Random(3192)
    s = vazio(1.6)
    # as quatro esferas murchando: um assobio que desce, cada um mais grave
    for k in range(4):
        f = 1800.0 - 260.0 * k
        somar(s, _varre(f, f * 0.36, 0.16, curva=0.6), int(0.11 * k * TAXA), 0.5)
        somar(s, _sopro(0.18, rnd, 900.0, 5000.0, 0.05, 0.8), int(0.11 * k * TAXA), 0.25)
    # o lodo que engole: um ruído grosso e molhado, com as bolhas
    n = int(0.8 * TAXA)
    lodo = [a * math.sin(math.pi * i / n) ** 1.5 * (0.6 + 0.4 * math.sin(TAU * 9.0 * i / TAXA)) for i, a in enumerate(ruido(n, rnd))]
    somar(s, ressoa(passa_baixa(lodo, 700.0), 260.0, 1.5), int(0.52 * TAXA), 2.2)
    _bolhas(s, rnd, 0.68, 1.5, f=(160.0, 340.0), ganho=0.45)
    return passa_baixa(s, 5200.0)


def fauna_cacho_ciano_esporos():
    rnd = random.Random(3193)
    s = vazio(1.7)
    # o pof: quatro sopros curtos, um por esfera
    for k in range(4):
        somar(s, passa_baixa(_sopro(0.16, rnd, 150.0, 1400.0, 0.04, 0.9), 1100.0), int(0.065 * k * TAXA), 0.9)
        somar(s, _varre(400.0 + 55.0 * k, 240.0, 0.09, decai=0.03), int(0.065 * k * TAXA), 0.35)
    # o chuvisco dos esporos: pingos de vidro finos, que rareiam
    t = 0.24
    while t < 1.6:
        f = rnd.uniform(3200.0, 6400.0)
        n = int(0.12 * TAXA)
        somar(s, [math.sin(TAU * f * i / TAXA) * math.exp(-i / (0.025 * TAXA)) for i in range(n)], int(t * TAXA),
              rnd.uniform(0.05, 0.16) * (1.7 - t))
        t += rnd.uniform(0.02, 0.08) * (1.0 + 2.0 * t)
    somar(s, _sopro(1.25, rnd, 2500.0, 9000.0, 0.05, 0.95), int(0.2 * TAXA), 0.07)
    return s


def _sino(f, dur, incha=0.45, sobe=1.0, bate=2.6, solta=0.4):
    """O som do sino-flutuante: os parciais de um sino sobre o grave, batendo em ondas lentas (dois tons quase
    iguais)."""
    n = int(dur * TAXA)
    parciais = ((1.0, 1.0), (2.0, 0.75), (2.76, 0.55), (4.07, 0.22), (5.4, 0.12))
    fases = [0.0] * (2 * len(parciais))
    out = []
    for i in range(n):
        t = i / n
        fq = f * (1.0 + (sobe - 1.0) * min(1.0, t / 0.6))
        a = 0.0
        for k, (m, g) in enumerate(parciais):
            fases[2 * k] += TAU * fq * m / TAXA
            fases[2 * k + 1] += TAU * (fq * m + bate * (0.6 + 0.4 * m)) / TAXA
            a += g * (math.sin(fases[2 * k]) + 0.8 * math.sin(fases[2 * k + 1])) * math.exp(-t * 1.1 * (m - 1.0))
        env = min(1.0, t / incha) ** 1.5 * min(1.0, (1.0 - t) / solta) ** 1.3
        out.append(a * env)
    return out


def fauna_sino_flutuante_toque():
    rnd = random.Random(3194)
    s = vazio(3.0)
    somar(s, _sino(73.0, 2.9, incha=0.5, bate=2.3, solta=0.45), 0, 1.0)
    # o ar enchendo a bexiga, por baixo
    somar(s, passa_baixa(_sopro(2.2, rnd, 60.0, 380.0, 0.55, 0.35), 320.0), int(0.05 * TAXA), 0.22)
    return passa_baixa(saturar(s, 1.2), 2400.0)


def fauna_sino_flutuante():
    rnd = random.Random(3195)
    s = vazio(1.5)
    # o toque cortado: duas batidas curtas de sino
    for k, f in enumerate((146.0, 110.0)):
        somar(s, _sino(f, 0.17, incha=0.06, bate=9.0, solta=0.7), int(0.13 * k * TAXA), 0.8)
    # o ar da bexiga saindo, o plop e as bolhas
    somar(s, _sopro(0.3, rnd, 500.0, 3200.0, 0.1, 0.8), int(0.2 * TAXA), 0.3)
    somar(s, _varre(210.0, 560.0, 0.11, decai=0.04), int(0.42 * TAXA), 1.1)
    somar(s, _sopro(0.25, rnd, 600.0, 4500.0, 0.03, 0.9), int(0.42 * TAXA), 0.35)
    _bolhas(s, rnd, 0.54, 1.4)
    return passa_baixa(s, 3600.0)


def fauna_atol_vivo_ronco():
    rnd = random.Random(3196)
    dur = 3.2
    n = int(dur * TAXA)
    out = []
    fase = 0.0
    for i in range(n):
        t = i / n
        f = 38.0 + 9.0 * math.sin(math.pi * min(1.0, t / 0.7)) ** 2 - 4.0 * t + 0.8 * math.sin(TAU * 3.0 * i / TAXA)
        fase += TAU * f / TAXA
        a = sum(math.sin(fase * k) / k ** 1.3 for k in range(1, 8))
        tremor = 0.65 + 0.35 * math.sin(TAU * 7.5 * i / TAXA) ** 2
        env = min(1.0, t / 0.3) ** 1.4 * min(1.0, (1.0 - t) / 0.5) ** 1.5
        out.append(a * tremor * env)
    # as placas roçando: pedra em pedra, por cima do grave
    raspa = ressoa(passa_baixa(ruido(n, rnd), 900.0), 150.0, 1.2)
    s = []
    for i in range(n):
        t = i / n
        grao = 0.5 + 0.5 * math.sin(TAU * 11.0 * i / TAXA + 3.0 * math.sin(TAU * 1.7 * i / TAXA)) ** 4
        s.append(0.8 * out[i] + 2.4 * raspa[i] * grao * math.sin(math.pi * t) ** 1.2)
    # a água escorrendo das costas
    somar(s, passa_baixa(_sopro(2.4, rnd, 300.0, 2500.0, 0.3, 0.7), 1800.0), int(0.5 * TAXA), 0.1)
    return passa_baixa(saturar(s, 0.9), 1800.0)


def fauna_atol_vivo_vapor():
    rnd = random.Random(3197)
    dur = 2.4
    n = int(dur * TAXA)
    base = ruido(n, rnd)
    chiado = ressoa(passa_alta(base, 900.0), 2400.0, 0.8)
    apito = ressoa(base, 1500.0, 10.0)
    grave = passa_baixa(base, 320.0)
    s = []
    for i in range(n):
        t = i / TAXA
        env = min(1.0, t / 0.04) * (1.0 if t < 0.9 else math.exp(-(t - 0.9) / 0.4))
        falha = 0.85 + 0.15 * math.sin(TAU * 17.0 * t) * math.sin(TAU * 2.3 * t)
        s.append((chiado[i] * 1.0 + apito[i] * 0.2 * min(1.0, t / 0.2) + grave[i] * 1.1 * math.exp(-t / 0.35)) * env * falha)
    # o estampido da boca da chaminé
    somar(s, _varre(150.0, 60.0, 0.16, decai=0.05), 0, 0.5)
    return s


SONS = [fauna_boia_triangular, fauna_cacho_ciano, fauna_cacho_ciano_esporos, fauna_sino_flutuante,
        fauna_sino_flutuante_toque, fauna_atol_vivo_ronco, fauna_atol_vivo_vapor]


def main():
    quais = sys.argv[1:]
    for f in SONS:
        if not quais or f.__name__ in quais:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
