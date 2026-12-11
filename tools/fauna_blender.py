#!/usr/bin/env python3
"""A fauna do caminho B (relatório §273–§274): os quatro bichos dos bandos que avisam, um por bioma, pelo kit
orgânico (tools/kit_organico.py, PADRAO-MODELOS §6): a cor nos vértices no material `pecas`, as luzes de sempre em
`luz_<cor>` e as que acendem de noite em `noite_<cor do dia>`.

- o aro (deserto, 1,1 m): o anel de pé com os espinhos em volta, a membrana no meio e três olhos; rola para fugir e,
  parado, deita no chão. Um nó só (`Corpo`), com o pivô no meio do anel (o eixo de rolar é o X).
- a lente (gelo, 1,4 m): o corpo achatado de barriga no gelo, as placas de cristal nas costas e quatro patas-remo
  (`Pata_FE`, `Pata_FD`, `Pata_TE`, `Pata_TD`, o pivô no quadril).
- o novelo (floresta, 0,9 m): a bola de fios que bóia baixo, com o miolo aceso (`Fios`, `Miolo`) e o caroço duro em
  que se fecha para cair (`Caroco`, que o jogo mostra ao fechar). O pivô de todos é o meio.
- a boia (alagado, 1 m): o disco que bóia, a franja embaixo d'água e três olhos de talo (`Corpo`, `Olho_1` a
  `Olho_3`, o pivô no pé do talo).

Coordenadas do Godot (Y para cima, -Z a frente). A folha é a §273 (`tools/rascunhos_fauna.py`).

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/fauna_blender.py \\
      [-- aro lente novelo boia]
Saída: assets/fauna/<bicho>.glb
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402

V = Vector
TAU = math.tau
SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fauna")
PECAS = O.material("pecas")


def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def noite(cor_dia, cor_noite):
    return O.material("noite_" + cor_dia.lstrip("#"), noite=cor_noite)


def liso(cor, aspero=0.6):
    def fn(co, nrm):
        return (*O.rgb(cor), aspero)
    return fn


def circulo(c, r, eixo_a, eixo_b, n, fase=0.0):
    return [V(c) + V(eixo_a) * (r * math.cos(fase + k * TAU / n)) + V(eixo_b) * (r * math.sin(fase + k * TAU / n))
            for k in range(n + 1)]


# ================================================================ o aro (deserto)

def aro():
    c = V((0.0, 0.0, 0.0))  # o pivô: o meio do anel (o jogo o põe a 0,56 m do chão)
    corpo = O.no("Corpo", c)
    pele = O.cor_fn("#d4bd8f", aspero=0.75, gasto="#a68b5e", gasto_escala=3.0, sem=1)
    # o anel: um tubo pela volta (no plano YZ: rola para a frente, -Z), achatado no eixo X
    volta = circulo(c, 0.47, (0, 1, 0), (0, 0, 1), 40)
    O.tubo(corpo, volta, [0.085] * len(volta), PECAS, pele, lados=10, secao=(1.0, 0.75), cima=(1, 0, 0),
           tampa0=False)
    # os espinhos em volta, em dois comprimentos
    esp = O.cor_fn("#efe3c4", aspero=0.6, gasto="#cdb88f", gasto_escala=4.0, sem=2)
    for k in range(16):
        a = k * TAU / 16 + 0.1
        d = V((0.0, math.cos(a), math.sin(a)))
        comp = 0.2 if k % 2 == 0 else 0.13
        p0 = c + d * 0.53
        O.tubo(corpo, [p0, p0 + d * comp * 0.5 + V((0.012 * (k % 3 - 1), 0, 0)), p0 + d * comp],
               [0.035, 0.02, 0.0], PECAS, esp, lados=5, ponta=True, sem=k)
    # a membrana no meio (acende de noite), o cubo e os olhos dos dois lados
    O.bolha(corpo, c, (0.025, 0.4, 0.4), noite("#7fb1c6", "#ff8c40"), liso("#7fb1c6", 0.3), sub=3, ruido=0.0)
    O.bolha(corpo, c, (0.07, 0.11, 0.11), PECAS, liso("#8c7450", 0.7), sub=2, ruido=0.05)
    for lado in (1.0, -1.0):
        for a in (1.2, 1.57, 1.94):
            p = c + V((0.03 * lado, 0.25 * math.sin(a), 0.25 * math.cos(a) * -1.0))
            O.bolha(corpo, p, (0.02, 0.035, 0.035), luz("#ff8c40"), liso("#ffb070", 0.3), sub=1, ruido=0.0)
    O.sombrear([corpo], raios=16, dist=0.6, forca=0.5, chao_y=-0.56)
    return [corpo]


# ================================================================ a lente (gelo)

PATAS_LENTE = {"FE": (-0.46, -0.22), "FD": (0.46, -0.22), "TE": (-0.46, 0.24), "TD": (0.46, 0.24)}


def lente():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    pele = O.cor_fn("#e3ebf3", aspero=0.45, gasto="#c3d0dc", gasto_escala=3.0, terra="#8a9bad", terra_alto=0.22,
                    sem=3)
    O.bolha(corpo, (0.0, 0.27, 0.0), (0.55, 0.23, 0.78), PECAS, pele, sub=3, ruido=0.04, achata_base=-0.18)
    # a crista: as placas de cristal nas costas, inclinadas para trás (acendem lilás de noite)
    cristal = noite("#bfe3ff", "#cc80ff")
    for k, (z, h) in enumerate(((-0.42, 0.26), (-0.15, 0.36), (0.12, 0.4), (0.38, 0.3))):
        y0 = 0.45 - 0.12 * abs(z)
        O.lamina(corpo, (0.0, y0 - 0.05, z), (0.0, y0 + h, z + 0.14), 0.13, 0.05, cristal, liso("#bfe3ff", 0.15),
                 lados=5, sem=k, torto=0.15)
    # os sensores da frente (lilás, sempre acesos) e a barriga que acende no gelo
    for k in range(4):
        x = (k - 1.5) * 0.09
        O.bolha(corpo, (x, 0.3 - 0.02 * abs(k - 1.5), -0.76), (0.025, 0.025, 0.02), luz("#cc80ff"),
                liso("#e0c0ff", 0.3), sub=1, ruido=0.0)
    O.bolha(corpo, (0.0, 0.07, 0.0), (0.3, 0.02, 0.5), noite("#9fb2c4", "#73d9ff"), liso("#9fb2c4", 0.4), sub=2,
            ruido=0.0)
    nos = [corpo]
    pata = O.cor_fn("#5b6876", aspero=0.5, gasto="#7d8b99", gasto_escala=5.0, sem=4)
    for nome, (x, z) in PATAS_LENTE.items():
        # o remo: um braço curto e baixo, rente ao gelo, com a pá chata na ponta (nada de joelho alto: de pernas
        # altas, a lente parecia uma aranha)
        lado = 1.0 if x > 0 else -1.0
        h = V((x, 0.17, z))
        p = O.no("Pata_" + nome, h, corpo)
        meio = h + V((lado * 0.22, -0.02, 0.05))
        pe = h + V((lado * 0.4, -0.12, 0.2))
        O.tubo(p, O.catmull([h, meio, pe], 7), lambda u: 0.045 - 0.02 * u, PECAS, pata, lados=6)
        O.bolha(p, pe + V((lado * 0.03, 0.0, 0.08)), (0.08, 0.018, 0.17), PECAS, pata, sub=2, ruido=0.0)
        nos.append(p)
    O.sombrear(nos, raios=16, dist=0.6, forca=0.5)
    return nos


# ================================================================ o novelo (floresta)

def novelo():
    fios = O.no("Fios", (0.0, 0.0, 0.0))
    rnd = random.Random(7)
    fio = noite("#9fdccf", "#f259e6")
    for k in range(13):
        ry = 0.12 + 0.3 * (k % 4) / 3.0
        rot = Matrix.Rotation(k * TAU / 13 + rnd.uniform(-0.15, 0.15), 3, "Y") @ \
            Matrix.Rotation(rnd.uniform(-0.5, 0.5), 3, "X")
        pts = [rot @ V((0.43 * math.cos(a), ry * math.sin(a), 0.0)) for a in (i * TAU / 28 for i in range(29))]
        O.tubo(fios, pts, [0.011] * len(pts), fio, liso("#9fdccf", 0.4), lados=4, tampa0=False)
    for _ in range(10):
        d = V((rnd.uniform(-1, 1), rnd.uniform(-0.7, 0.7), rnd.uniform(-1, 1))).normalized()
        O.bolha(fios, d * rnd.uniform(0.22, 0.4), (0.022, 0.022, 0.022), luz("#ff99d9"), liso("#ffc0e6", 0.3),
                sub=1, ruido=0.0)
    miolo = O.no("Miolo", (0.0, 0.0, 0.0))
    O.bolha(miolo, (0.0, 0.0, 0.0), (0.13, 0.13, 0.13), PECAS, O.cor_fn("#3a5a52", 0.6, gasto="#2b453f", sem=5),
            sub=2, ruido=0.08)
    O.bolha(miolo, (0.0, 0.0, -0.1), (0.05, 0.05, 0.04), luz("#f259e6"), liso("#ff9ff0", 0.3), sub=1, ruido=0.0)
    caroco = O.no("Caroco", (0.0, 0.0, 0.0))
    casca = O.cor_fn("#31403a", aspero=0.8, gasto="#46594f", gasto_escala=6.0, sem=6)
    O.bolha(caroco, (0.0, 0.0, 0.0), (0.17, 0.14, 0.17), PECAS, casca, sub=2, ruido=0.1)
    for k in range(6):
        a = k * TAU / 6
        pts = [V((0.175 * math.cos(a) * math.cos(b), 0.15 * math.sin(b), 0.175 * math.sin(a) * math.cos(b)))
               for b in (i * math.pi / 8 - math.pi / 2 for i in range(9))]
        O.tubo(caroco, pts, [0.014] * len(pts), PECAS, O.cor_fn("#6f9a83", 0.6), lados=4)
    return [fios, miolo, caroco]


# ================================================================ a boia (alagado)

OLHOS_BOIA = [((-0.18, 0.06, -0.12), (-0.32, 0.55, -0.16)), ((0.05, 0.07, -0.2), (0.08, 0.63, -0.28)),
              ((0.2, 0.06, -0.05), (0.36, 0.5, -0.02))]


def boia():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    pele = O.cor_fn("#9a8a4c", aspero=0.55, gasto="#7d7040", gasto_escala=4.0, sem=8)
    O.bolha(corpo, (0.0, 0.02, 0.0), (0.5, 0.085, 0.5), PECAS, pele, sub=3, ruido=0.05)
    rnd = random.Random(9)
    for _ in range(9):
        a, r = rnd.uniform(0, TAU), rnd.uniform(0.1, 0.4)
        O.bolha(corpo, (r * math.cos(a), 0.08, r * math.sin(a)), (0.05, 0.012, 0.03), PECAS, liso("#5d5330", 0.6),
                sub=1, ruido=0.0)
    # a franja embaixo d'água
    franja = O.cor_fn("#c9b878", aspero=0.5, sem=10)
    for k in range(18):
        a = k * TAU / 18
        p0 = V((0.38 * math.cos(a), -0.02, 0.38 * math.sin(a)))
        pts = O.catmull([p0, p0 + V((0.06 * math.cos(a), -0.22, 0.04)), p0 + V((0.02, -0.45 - 0.05 * (k % 3), 0.0))],
                        6)
        O.tubo(corpo, pts, lambda u: 0.018 * (1.0 - 0.7 * u), PECAS, franja, lados=4, ponta=True)
    nos = [corpo]
    talo = O.cor_fn("#7d7040", aspero=0.55, gasto="#9a8a4c", gasto_escala=5.0, sem=11)
    for i, (pe, topo) in enumerate(OLHOS_BOIA):
        o = O.no("Olho_%d" % (i + 1), pe, corpo)
        pe, topo = V(pe), V(topo)
        meio = pe.lerp(topo, 0.5) + V((-0.06, 0.0, 0.0))
        O.tubo(o, O.catmull([pe - V((0, 0.04, 0)), meio, topo], 8), lambda u: 0.03 - 0.012 * u, PECAS, talo, lados=6)
        O.bolha(o, topo + V((0, 0.04, 0)), (0.06, 0.06, 0.06), PECAS, liso("#e9f9f3", 0.25), sub=2, ruido=0.0)
        O.bolha(o, topo + V((0, 0.05, -0.045)), (0.03, 0.03, 0.02), luz("#4dffd9"), liso("#9fffe9", 0.3), sub=1,
                ruido=0.0)
        nos.append(o)
    return nos


BICHOS = {"aro": aro, "lente": lente, "novelo": novelo, "boia": boia}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
