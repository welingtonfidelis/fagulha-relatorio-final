#!/usr/bin/env python3
"""Os sons do bloco E do plano (doc §95, a E1), sintetizados como os da `sons_etapa4.py` (que dá as ferramentas):

- a metralhadora das máquinas em fogo contínuo, em três partes (o pedido da §53.4: "uma arma desse tipo com tiro
  continuo deveria fazer som continuo tambem"):
  - o começo, os canos pegando velocidade (`metralha_gira`, 0,35 s, o `Num.ANDADOR_GIRA`);
  - o miolo em laço de 1 s, com os tiros na cadência de cada máquina: o andador com 14 por segundo
    (`metralha_loop`), o cerco com 7, mais grave (`metralha_cerco_loop`), e o leve com 9, mais seco
    (`metralha_leve_loop`);
  - a cauda ao soltar, os canos parando e o eco (`metralha_cauda`);
- e a metralhadora fervendo: o chiado, o estalo do metal e o trinco da trava (`metralha_ferve`).

Grava em assets/sons/ (WAV mono, 16 bits). Os laços fecham sem emenda: o que passa do fim volta somado no começo.

    python3 tools/sons_bloco_e.py            # todos
    python3 tools/sons_bloco_e.py metralha   # só os que têm "metralha" no nome
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ressoa, ruido, saturar, somar, vazio


def tiro_curto(rnd, peso=1.0, brilho=1.0):
    """Um tiro no meio da rajada: o estalo, o sopro e o baque no peito, com o rabo curto (o próximo vem logo)."""
    dur = 0.24
    n = int(dur * TAXA)
    r = ruido(n, rnd)
    estalo = passa_alta(r, 1800.0 * brilho)
    sopro = passa_baixa(r, 900.0 * brilho * rnd.uniform(0.85, 1.15))
    rabo = passa_baixa(ruido(n, rnd), 380.0)
    f0 = rnd.uniform(48.0, 60.0) / peso ** 0.3
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        fase += TAU * (f0 + 90.0 * math.exp(-t / 0.016)) / TAXA
        v = estalo[i] * math.exp(-t / 0.004) * 1.2
        v += sopro[i] * math.exp(-t / 0.03) * 2.4
        v += math.sin(fase) * math.exp(-t / 0.05) * peso * min(1.0, t / 0.0015)
        if t > 0.006:
            v += rabo[i] * math.exp(-(t - 0.006) / 0.08) * 1.2
        s.append(v)
    return s


def giro(dest, inicio, dur, f_de, f_ate, ganho, rnd, cliques_de, cliques_ate, laco=False):
    """Os canos girando: o assobio do motor (de `f_de` a `f_ate` Hz) e o matraquear do tambor, que acompanha."""
    n = int(dur * TAXA)
    fase = 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        fase += TAU * (f_de + (f_ate - f_de) * u) / TAXA
        v = math.sin(fase) * 0.5 + math.sin(2.0 * fase) * 0.18 + math.sin(3.0 * fase) * 0.08
        k = inicio + i
        if laco:
            dest[k % len(dest)] += v * ganho
        elif k < len(dest):
            dest[k] += v * ganho * ((0.3 + 0.7 * u) if f_ate >= f_de else (1.0 - u) ** 1.5)
    t = 0.0
    while t < dur:
        u = t / dur
        cad = cliques_de + (cliques_ate - cliques_de) * u
        clique = ressoa(ruido(int(0.003 * TAXA), rnd), rnd.uniform(2600.0, 3200.0), 5.0)
        forca = ganho * 2.2 * (1.0 if cliques_ate >= cliques_de else (1.0 - u))
        k = inicio + int(t * TAXA)
        if laco:
            somar(dest, clique, k % len(dest), forca)
        else:
            for j, a in enumerate(clique):
                if k + j < len(dest):
                    dest[k + j] += a * forca
        t += 1.0 / max(1.0, cad)


def metralha_laco(cadencia, peso, brilho, f_giro, semente):
    """1 s de fogo contínuo com `cadencia` tiros (inteiro: o laço fecha certo), o giro dos canos e o eco curto lá
    fora, que dá a volta no laço."""
    rnd = random.Random(semente)
    laco = TAXA
    s = [0.0] * laco
    for k in range(cadencia):
        t0 = k / cadencia + rnd.uniform(-0.002, 0.002)
        tiro = tiro_curto(rnd, peso, brilho)
        g = rnd.uniform(0.85, 1.0)
        somar(s, tiro, int(t0 * TAXA) % laco, g)
        somar(s, passa_baixa(tiro, 700.0), (int(t0 * TAXA) + int(0.11 * TAXA)) % laco, 0.22 * g)  # o eco
    giro(s, 0, 1.0, f_giro, f_giro, 0.05, rnd, cadencia * 2.0, cadencia * 2.0, laco=True)
    return saturar(s, 1.5)


def metralha_gira():
    """O começo: os canos pegando velocidade antes da primeira bala, o assobio subindo e o tambor acelerando."""
    rnd = random.Random(951)
    s = vazio(0.42)
    giro(s, 0, 0.36, 140.0, 620.0, 0.4, rnd, 8.0, 28.0)
    trinco = ressoa(ruido(int(0.01 * TAXA), rnd), 1900.0, 6.0)  # o trinco do gatilho
    somar(s, trinco, 0, 0.9)
    return s


def metralha_cauda():
    """A cauda ao soltar: o último eco grave lá fora e os canos parando, o assobio descendo e o tambor
    desacelerando."""
    rnd = random.Random(952)
    s = vazio(1.1)
    eco = passa_baixa(ruido(int(0.7 * TAXA), rnd), 260.0)
    for i in range(len(eco)):
        s[i] += eco[i] * 1.6 * math.exp(-i / TAXA / 0.18)
    giro(s, 0, 1.0, 620.0, 70.0, 0.4, rnd, 28.0, 3.0)
    return saturar(s, 1.3)


def metralha_ferve():
    """A metralhadora fervendo: o trinco da trava, o metal estalando ao dilatar e o chiado do calor saindo."""
    rnd = random.Random(953)
    s = vazio(1.3)
    trinco = ressoa(ruido(int(0.012 * TAXA), rnd), 1500.0, 7.0)
    somar(s, trinco, 0, 1.4)
    somar(s, ressoa(ruido(int(0.012 * TAXA), rnd), 2300.0, 7.0), int(0.05 * TAXA), 1.0)
    chiado = passa_alta(ruido(int(1.2 * TAXA), rnd), 3000.0)
    for i in range(len(chiado)):
        t = i / TAXA
        s[int(0.04 * TAXA) + i] += chiado[i] * 0.55 * min(1.0, t / 0.08) * math.exp(-t / 0.45)
    for t0 in (0.18, 0.37, 0.61, 0.9):  # o metal estalando
        tink = ressoa(ruido(int(0.006 * TAXA), rnd), rnd.uniform(3800.0, 5200.0), 14.0)
        somar(s, tink, int(t0 * TAXA), rnd.uniform(0.5, 0.9))
    return s


SONS = {
    "metralha_loop": lambda: metralha_laco(14, 1.0, 1.0, 620.0, 961),
    "metralha_cerco_loop": lambda: metralha_laco(7, 1.35, 0.8, 470.0, 962),
    "metralha_leve_loop": lambda: metralha_laco(9, 0.7, 1.25, 780.0, 963),
    "metralha_gira": metralha_gira,
    "metralha_cauda": metralha_cauda,
    "metralha_ferve": metralha_ferve,
}

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f())
