#!/usr/bin/env python3
"""Os sons da fauna do alagado (relatório §310), feitos por código com as ferramentas da `sons_etapa4.py`:

- `fauna_patinador_agua`: o susto do bando; dois pios de vidro e as batidas na água da fuga, cada vez mais juntas
  (a pedra que quica no lago);
- `fauna_lesma_bolha`: o susto; os três assobios das bolsas murchando e o lodo que as engole;
- `fauna_lesma_bolha_esporos`: o pof das bolsas e o chuvisco fino dos esporos;
- `fauna_sapo_sino`: o susto; o canto cortado no meio, o plop do mergulho e as bolhas;
- `fauna_sapo_sino_canto`: o canto grave, de sino rouco, que incha devagar com a garganta;
- `fauna_tartaruga_ilha_ronco`: o ronco fundo de quando ela acorda e ergue a cabeça;
- `fauna_tartaruga_ilha_vapor`: o jato de vapor pelas narinas.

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


def fauna_patinador_agua():
    rnd = random.Random(3091)
    s = vazio(1.25)
    # os dois pios de vidro do alarme
    somar(s, _varre(3300.0, 2500.0, 0.07), 0, 0.5)
    somar(s, _varre(3900.0, 2700.0, 0.09), int(0.1 * TAXA), 0.5)
    # as batidas dos discos na água, cada vez mais juntas e mais fracas
    t = 0.2
    passo = 0.16
    while t < 1.1:
        f = rnd.uniform(520.0, 760.0)
        somar(s, _varre(f * 1.7, f, 0.05, decai=0.014), int(t * TAXA), 0.9 * (1.25 - t))
        somar(s, _sopro(0.07, rnd, 1500.0, 6000.0, 0.02, 0.9), int(t * TAXA), 0.45 * (1.25 - t))
        t += passo
        passo = max(0.05, passo * 0.82)
    return s


def fauna_lesma_bolha():
    rnd = random.Random(3092)
    s = vazio(1.5)
    # as três bolsas murchando: um assobio que desce, cada um mais grave
    for k in range(3):
        f = 1700.0 - 280.0 * k
        somar(s, _varre(f, f * 0.38, 0.16, curva=0.6), int((0.0 + 0.13 * k) * TAXA), 0.5)
        somar(s, _sopro(0.18, rnd, 900.0, 5000.0, 0.05, 0.8), int((0.0 + 0.13 * k) * TAXA), 0.25)
    # o lodo que engole: um ruído grosso e molhado, com as bolhas
    n = int(0.8 * TAXA)
    lodo = [a * math.sin(math.pi * i / n) ** 1.5 * (0.6 + 0.4 * math.sin(TAU * 9.0 * i / TAXA)) for i, a in enumerate(ruido(n, rnd))]
    somar(s, ressoa(passa_baixa(lodo, 700.0), 260.0, 1.5), int(0.45 * TAXA), 2.2)
    _bolhas(s, rnd, 0.6, 1.4, f=(160.0, 340.0), ganho=0.45)
    return passa_baixa(s, 5200.0)


def fauna_lesma_bolha_esporos():
    rnd = random.Random(3093)
    s = vazio(1.6)
    # o pof: três sopros curtos, um por bolsa
    for k in range(3):
        somar(s, passa_baixa(_sopro(0.16, rnd, 150.0, 1400.0, 0.04, 0.9), 1100.0), int(0.07 * k * TAXA), 0.9)
        somar(s, _varre(420.0 + 60.0 * k, 240.0, 0.09, decai=0.03), int(0.07 * k * TAXA), 0.35)
    # o chuvisco dos esporos: pingos de vidro finos, que rareiam
    t = 0.18
    while t < 1.5:
        f = rnd.uniform(3200.0, 6400.0)
        n = int(0.12 * TAXA)
        somar(s, [math.sin(TAU * f * i / TAXA) * math.exp(-i / (0.025 * TAXA)) for i in range(n)], int(t * TAXA),
              rnd.uniform(0.05, 0.16) * (1.6 - t))
        t += rnd.uniform(0.02, 0.08) * (1.0 + 2.0 * t)
    somar(s, _sopro(1.2, rnd, 2500.0, 9000.0, 0.05, 0.95), int(0.15 * TAXA), 0.07)
    return s


def _sino(f, dur, rnd, rouco=24.0, incha=0.45, sobe=1.08):
    """O canto do sapo-sino: os parciais de um sino sobre o grave, picotados pelo rouco da garganta."""
    n = int(dur * TAXA)
    parciais = ((1.0, 1.0), (2.0, 0.9), (2.76, 0.7), (4.07, 0.32), (5.4, 0.2))
    fases = [0.0] * len(parciais)
    out = []
    for i in range(n):
        t = i / n
        fq = f * (1.0 + (sobe - 1.0) * min(1.0, t / 0.6))
        a = 0.0
        for k, (m, g) in enumerate(parciais):
            fases[k] += TAU * fq * m / TAXA
            a += g * math.sin(fases[k]) * math.exp(-t * 1.2 * (m - 1.0))
        pulso = 0.55 + 0.45 * math.sin(TAU * rouco * (1.0 + 0.25 * t) * i / TAXA) ** 2
        env = min(1.0, t / incha) ** 1.5 * min(1.0, (1.0 - t) / 0.4) ** 1.3
        out.append(a * pulso * env)
    return out


def fauna_sapo_sino_canto():
    rnd = random.Random(3094)
    s = vazio(2.2)
    somar(s, _sino(92.0, 2.1, rnd), 0, 1.0)
    # o ar na garganta
    somar(s, passa_baixa(_sopro(1.9, rnd, 80.0, 500.0, 0.5, 0.4), 420.0), int(0.05 * TAXA), 0.25)
    return passa_baixa(saturar(s, 1.4), 2600.0)


def fauna_sapo_sino():
    rnd = random.Random(3095)
    s = vazio(1.4)
    # o canto cortado: dois toques curtos de sino
    for k, f in enumerate((150.0, 118.0)):
        somar(s, _sino(f, 0.16, rnd, rouco=38.0, incha=0.08, sobe=0.9), int(0.13 * k * TAXA), 0.8)
    # o plop e as bolhas
    somar(s, _varre(210.0, 560.0, 0.11, decai=0.04), int(0.34 * TAXA), 1.1)
    somar(s, _sopro(0.25, rnd, 600.0, 4500.0, 0.03, 0.9), int(0.34 * TAXA), 0.35)
    _bolhas(s, rnd, 0.46, 1.3)
    return passa_baixa(s, 3600.0)


def fauna_tartaruga_ilha_ronco():
    rnd = random.Random(3096)
    dur = 3.0
    n = int(dur * TAXA)
    out = []
    fase = 0.0
    for i in range(n):
        t = i / n
        f = 44.0 + 20.0 * math.sin(math.pi * min(1.0, t / 0.8)) ** 2 - 6.0 * t + 1.5 * math.sin(TAU * 5.0 * i / TAXA)
        fase += TAU * f / TAXA
        a = sum(math.sin(fase * k) / k ** 1.15 for k in range(1, 9))
        tremor = 0.7 + 0.3 * math.sin(TAU * 13.0 * i / TAXA) ** 2
        env = min(1.0, t / 0.25) ** 1.4 * min(1.0, (1.0 - t) / 0.5) ** 1.5
        out.append(a * tremor * env)
    # a garganta: dois formantes, e a água que escorre do casco
    s = [0.5 * a + 1.6 * b + 1.4 * c for a, b, c in zip(out, ressoa(out, 190.0, 2.5), ressoa(out, 340.0, 3.0))]
    somar(s, passa_baixa(_sopro(2.4, rnd, 300.0, 2500.0, 0.3, 0.7), 1800.0), int(0.4 * TAXA), 0.12)
    return passa_baixa(saturar(s, 0.9), 2200.0)


def fauna_tartaruga_ilha_vapor():
    rnd = random.Random(3097)
    dur = 2.8
    n = int(dur * TAXA)
    base = ruido(n, rnd)
    chiado = ressoa(passa_alta(base, 900.0), 2600.0, 0.8)
    apito = ressoa(base, 1900.0, 9.0)
    grave = passa_baixa(base, 380.0)
    s = []
    for i in range(n):
        t = i / TAXA
        env = min(1.0, t / 0.06) * (1.0 if t < 1.3 else math.exp(-(t - 1.3) / 0.38))
        falha = 0.85 + 0.15 * math.sin(TAU * 17.0 * t) * math.sin(TAU * 2.3 * t)
        s.append((chiado[i] * 1.0 + apito[i] * 0.22 * min(1.0, t / 0.2) + grave[i] * 0.9 * math.exp(-t / 0.5)) * env * falha)
    # os respingos do começo
    for _ in range(7):
        somar(s, _varre(rnd.uniform(500.0, 900.0), rnd.uniform(900.0, 1500.0), 0.04), int(rnd.uniform(0.0, 0.5) * TAXA), 0.12)
    return s


SONS = [fauna_patinador_agua, fauna_lesma_bolha, fauna_lesma_bolha_esporos, fauna_sapo_sino, fauna_sapo_sino_canto,
        fauna_tartaruga_ilha_ronco, fauna_tartaruga_ilha_vapor]


def main():
    quais = sys.argv[1:]
    for f in SONS:
        if not quais or f.__name__ in quais:
            gravar(f.__name__, f())


if __name__ == "__main__":
    main()
