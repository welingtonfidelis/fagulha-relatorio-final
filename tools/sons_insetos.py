#!/usr/bin/env python3
"""As vozes dos insetos (relatório §337), sintetizadas como as da etapa 4 (só a biblioteca padrão do Python):

- `inseto_chamado_1` a `_3`: o grito de longe, de quem vem correndo. Uma garganta que sobe e cai, rachada em duas
  notas que não combinam, passando por duas bocas que abrem e fecham (o "aaa-uu"), o chocalho das placas, um ronco
  grave por baixo e um guincho em cima; com eco, para soar de longe;
- `inseto_ameaca_1` a `_4`: de perto, para assustar (o bote de mentira e a partida para a mordida). As mandíbulas
  batendo cada vez mais depressa, um chiado que incha e treme, o ronco rachado e um guincho curto que sobe no fim;
- `inseto_dor_1` a `_4`: a bala que dói sem matar. Um ganido curto que cai, picado, com o tique da casca no começo.

O jogo muda o tom pela espécie (o couraçado e a matriz mais graves, o rastejador mais agudo): `SonsJogo.TOM`.

Grava em assets/sons/ (WAV mono, 16 bits, 44,1 kHz).

    python3 tools/sons_insetos.py            # todos
    python3 tools/sons_insetos.py dor        # só os que têm "dor" no nome
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sons_etapa4 import (TAU, TAXA, eco, estridular, gravar, passa_alta, passa_baixa, ressoa, ruido, saturar,  # noqa: E402
                         somar, triturar, vazio)


def curva(pontos):
    """Uma função do tempo pelos pontos (t, valor), em linha reta entre eles."""
    def f(t):
        if t <= pontos[0][0]:
            return pontos[0][1]
        for (t0, v0), (t1, v1) in zip(pontos, pontos[1:]):
            if t <= t1:
                return v0 + (v1 - v0) * (t - t0) / (t1 - t0)
        return pontos[-1][1]
    return f


def formante(s, freq_de, q, passo=32):
    """Um passa-banda que anda (a boca abrindo e fechando): `freq_de(t)` dá a frequência a cada instante."""
    out = []
    x1 = x2 = y1 = y2 = 0.0
    b0 = b2 = a1 = a2 = 0.0
    for i, x in enumerate(s):
        if i % passo == 0:
            w0 = TAU * freq_de(i / TAXA) / TAXA
            alfa = math.sin(w0) / (2.0 * q)
            a0 = 1.0 + alfa
            b0, b2, a1, a2 = alfa / a0, -alfa / a0, -2.0 * math.cos(w0) / a0, (1.0 - alfa) / a0
        y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return out


def serra(fase):
    return (fase / TAU) % 1.0 * 2.0 - 1.0


def ronco(n, f_de, rnd, corte=380.0):
    """O ronco rachado por baixo: uma serra grave com a aspereza sorteada a cada pedacinho."""
    fase = 0.0
    aspero = 1.0
    s = []
    for i in range(n):
        fase += TAU * f_de(i / TAXA) / TAXA
        if i % 60 == 0:
            aspero = rnd.uniform(0.3, 1.0)
        s.append(serra(fase) * aspero)
    return passa_baixa(s, corte)


def inseto_chamado(semente):
    rnd = random.Random(semente)
    dur = rnd.uniform(1.4, 1.7)
    n = int(dur * TAXA)
    pico = rnd.uniform(380.0, 470.0)
    f0 = curva([(0.0, pico * 0.45), (0.22, pico), (0.55 * dur, pico * 0.93), (dur, pico * 0.55)])
    vib = rnd.uniform(6.0, 8.5)
    choc = rnd.uniform(26.0, 38.0)
    razao = rnd.uniform(1.43, 1.52)  # a segunda voz, fora do acorde
    fa = fb = 0.0
    voz = []
    for i in range(n):
        t = i / TAXA
        f = f0(t) * (1.0 + 0.035 * math.sin(TAU * vib * t))
        fa += TAU * f / TAXA
        fb += TAU * f * razao / TAXA
        voz.append((serra(fa) + 0.6 * serra(fb)) * (0.55 + 0.45 * math.sin(TAU * choc * t)))
    sopro = passa_alta(ruido(n, rnd), 1200.0)
    voz = [v + 0.15 * r for v, r in zip(voz, sopro)]
    f1 = curva([(0.0, 650.0), (0.25, 1150.0), (dur * 0.6, 1000.0), (dur, 600.0)])
    f2 = curva([(0.0, 1900.0), (0.25, 2700.0), (dur * 0.6, 2400.0), (dur, 1700.0)])
    s = [a + 0.7 * b for a, b in zip(formante(voz, f1, 4.0), formante(voz, f2, 6.0))]
    somar(s, ronco(n, lambda t: f0(t) * 0.25, rnd), 0, 1.3)
    gu = estridular(dur * 0.7, rnd.uniform(2600.0, 3000.0), rnd.uniform(1800.0, 2100.0), rnd.uniform(40.0, 55.0), rnd, 0.3)
    gu = [a * math.sin(math.pi * i / len(gu)) for i, a in enumerate(gu)]
    somar(s, gu, int(0.12 * TAXA), 0.3)
    solta = dur - 0.45
    env = [min(1.0, (i / TAXA) / 0.06) * (1.0 if i / TAXA < solta else math.exp(-(i / TAXA - solta) / 0.18)) for i in range(n)]
    return eco(saturar([a * e for a, e in zip(s, env)], 1.4), 0.14, 0.28, 3)


def inseto_ameaca(semente):
    rnd = random.Random(semente)
    dur = rnd.uniform(0.85, 1.05)
    n = int(dur * TAXA)
    s = vazio(dur + 0.1)
    # as mandíbulas: de 10 a 45 batidas por segundo
    t = 0.0
    while t < dur * 0.75:
        k = t / (dur * 0.75)
        clique = ressoa(ruido(int(0.006 * TAXA), rnd), rnd.uniform(1800.0, 3600.0), 7.0)
        clique = [a * math.exp(-i / (0.0016 * TAXA)) for i, a in enumerate(clique)]
        somar(s, clique, int(t * TAXA), 1.6 * (0.5 + 0.5 * k))
        t += 1.0 / (10.0 + 35.0 * k * k) * rnd.uniform(0.85, 1.15)

    def inchar(t):
        return min(1.0, t / (0.55 * dur)) ** 1.5 * (1.0 if t < 0.8 * dur else math.exp(-(t - 0.8 * dur) / 0.05))

    # o chiado que incha e treme
    trem = rnd.uniform(14.0, 22.0)
    sib = ressoa(passa_alta(ruido(n, rnd), 2800.0), rnd.uniform(4200.0, 5200.0), 1.2)
    somar(s, [a * inchar(i / TAXA) * (0.6 + 0.4 * math.sin(TAU * trem * i / TAXA)) for i, a in enumerate(sib)], 0, 1.6)
    # o ronco
    g0 = rnd.uniform(50.0, 65.0)
    gr = ronco(n, lambda t: g0 * (1.0 + 0.3 * t / dur), rnd, 420.0)
    somar(s, [a * inchar(i / TAXA) for i, a in enumerate(gr)], 0, 1.5)
    # o guincho do fim, subindo
    gu = estridular(0.22, rnd.uniform(1300.0, 1600.0), rnd.uniform(2300.0, 2700.0), rnd.uniform(45.0, 60.0), rnd, 0.3)
    gu = [a * math.sin(math.pi * i / len(gu)) for i, a in enumerate(gu)]
    somar(s, gu, int(dur * 0.62 * TAXA), 0.45)
    return saturar(s, 1.6)


def inseto_dor(semente):
    rnd = random.Random(semente)
    dur = rnd.uniform(0.22, 0.3)
    n = int(dur * TAXA)
    alto = rnd.uniform(1050.0, 1350.0)
    baixo = alto * rnd.uniform(0.42, 0.5)
    trem = rnd.uniform(40.0, 55.0)
    fase = 0.0
    v = []
    for i in range(n):
        t = i / TAXA
        fase += TAU * (baixo + (alto - baixo) * math.exp(-t / 0.07)) / TAXA
        v.append(serra(fase) * (0.6 + 0.4 * math.sin(TAU * trem * t)))
    v = formante(v, lambda t: 1700.0 - 600.0 * t / dur, 3.0)
    s = [a * min(1.0, (i / TAXA) / 0.006) * math.exp(-(i / TAXA) / 0.09) for i, a in enumerate(v)]
    somar(s, triturar(0.03, 300, rnd), 0, 0.5)
    return saturar(s, 1.8)


SONS = {}
for k in range(3):
    SONS["inseto_chamado_%d" % (k + 1)] = (lambda k=k: inseto_chamado(371 + k))
for k in range(4):
    SONS["inseto_ameaca_%d" % (k + 1)] = (lambda k=k: inseto_ameaca(381 + k))
    SONS["inseto_dor_%d" % (k + 1)] = (lambda k=k: inseto_dor(391 + k))

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f())
