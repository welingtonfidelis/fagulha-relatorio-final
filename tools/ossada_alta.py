#!/usr/bin/env python3
"""A ossada colossal do deserto em alta (relatório §237): o piloto da qualidade dos marcos.

Ele pediu (2026-12-10) um piloto só na ossada, livre da folha antiga e das regras técnicas, com texturas grátis de
licença livre. Este gerador monta a ossada em três caminhos de composição, cada um com as peças em alta (os tubos
com mais lados, a subdivisão e o relevo do ruído) e o material com as texturas CC0 do Poly Haven
(tools/texturas/, só para o Blender), e tira as fotos da folha pelo Cycles:

- A. O arco: deitado de bruços, a coluna em arco alto sobre as costelas, as patas da frente esticadas na areia e o
  crânio apoiado entre elas, a cauda sumindo na duna;
- B. Tombado de lado: a coluna em S no chão, as costelas de cima subindo como dedos curvos, uma pata no ar e o crânio
  de lado com a boca aberta e um chifre quebrado;
- C. O crânio: só o crânio enorme meio enterrado, a boca aberta como a entrada de uma caverna (o ponto de leitura),
  e o resto do bicho saindo da areia atrás, em pedaços.

Rodar: /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/ossada_alta.py
       [-- A B C]   →  tools/capturas/ossada_folha/<caminho>_<vista>.png
       -- jogo      →  assets/lugares/deserto/marco.glb, o caminho escolhido (A, o arco) para o jogo (relatório §238)
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(RAIZ, "tools", "texturas")
SAIDA = os.path.join(RAIZ, "tools", "capturas", "ossada_folha")
V = Vector
R = math.radians
NADA = O.cor_fn("#ffffff")
# as cores do deserto do jogo (rascunhos_biomas.D): a areia, a duna; o osso velho e o encardido
AREIA, AREIA2 = "#a5653f", "#b37148"
OSSO, OSSO2, ENCARDIDO = "#d9cbb0", "#c9b796", "#a68a66"  # (a cor dos vértices não vale aqui: o material é o das texturas)


def _gira(rx=0.0, ry=0.0, rz=0.0):
    return Matrix.Rotation(R(ry), 4, "Y") @ Matrix.Rotation(R(rx), 4, "X") @ Matrix.Rotation(R(rz), 4, "Z")


# ================================================================ as peças do esqueleto (coordenadas da folha: +z frente)


class Ossada:
    """Os nós de uma composição: o osso, o escuro de dentro e a areia."""

    def __init__(self):
        self.osso = O.no("Osso")
        self.areia = O.no("Areia")
        self.escuro = O.no("Escuro")
        self.leitura = V((0.0, 0.0, 0.0))
        self.sonda = (V((0.0, 0.0, 0.0)), 0.0)


def vertebra(no, c, tg, s, alta=2.2, sem=0, lados=12):
    """A vértebra: o corpo cinturado com as bordas largas, o arco e o espinho alto deitado para a cauda (achatado de
    lado, grosso no pé), as asas e as duas juntas de cima."""
    tg = V(tg).normalized()
    up = (V((0, 1, 0)) - tg * tg.y).normalized()
    lado = tg.cross(up).normalized()
    pts = [c + tg * (u - 0.5) * 1.2 * s for u in (0.0, 0.08, 0.3, 0.5, 0.7, 0.92, 1.0)]
    O.tubo(no, pts, [r * s for r in (0.62, 0.8, 0.66, 0.58, 0.66, 0.8, 0.62)], "pecas", NADA, lados=lados,
           ruido=0.04 * s, sem=sem)
    # o arco sobre o canal
    arco = [c + up * 0.55 * s + lado * sd * 0.42 * s for sd in (-1, 1)]
    O.tubo(no, O.catmull([arco[0], c + up * 1.0 * s, arco[1]], 7), [0.22 * s] * 7, "pecas", NADA, lados=8, sem=sem)
    topo = c + up * alta * s + tg * 0.9 * s
    O.tubo(no, O.catmull([c + up * 0.8 * s, c + up * alta * 0.6 * s + tg * 0.25 * s, topo], 10),
           lambda u: (0.42 - 0.3 * u) * s, "pecas", NADA, lados=10, secao=(1.0, 0.3), cima=tg, ponta=True, sem=sem + 1,
           ruido=0.03 * s)
    for sd in (-1, 1):
        ponta = c + lado * sd * 1.7 * s + up * 0.15 * s - tg * 0.1 * s
        O.tubo(no, O.catmull([c + lado * sd * 0.4 * s + up * 0.4 * s, c + lado * sd * 1.05 * s + up * 0.35 * s, ponta],
                             8), lambda u: (0.26 - 0.12 * u) * s, "pecas", NADA, lados=8, secao=(1.0, 0.42), cima=tg,
               sem=sem + 2)
        O.bolha(no, c + lado * sd * 1.7 * s + up * 0.15 * s, (0.16 * s,) * 3, "pecas", NADA, sub=2, ruido=0.15, sem=sem)
        O.bolha(no, c + lado * sd * 0.3 * s + up * 1.05 * s + tg * 0.45 * s, (0.17 * s, 0.14 * s, 0.22 * s), "pecas",
                NADA, sub=2, ruido=0.1, sem=sem + 3)


def coluna(no, pontos, s0, s1, alta0, alta1, passo=1.55, enterra=0.3, sem=0):
    """As vértebras pela curva que passa por `pontos`, de `s0` a `s1` de tamanho; as que ficam abaixo de `enterra`
    ficam de fora (na areia)."""
    curva = O.catmull(pontos, 500)
    comp = [0.0]
    for a, b in zip(curva, curva[1:]):
        comp.append(comp[-1] + (b - a).length)
    total = comp[-1]
    d, i, k = 0.3, 0, 0
    while d < total - 0.3:
        while comp[i + 1] < d:
            i += 1
        c = curva[i]
        tg = (curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]).normalized()
        f = d / total
        s = s0 + (s1 - s0) * f
        if c.y > enterra:
            vertebra(no, c, tg, s, alta=alta0 + (alta1 - alta0) * f + 0.3 * math.sin(k * 1.9), sem=sem + k * 5)
        d += passo * s + 0.28
        k += 1
    return curva


def costela(no, pts, larg, sem=0, quebrada=False, lados=12):
    """A costela pela curva `pts`: achatada (larga na direção do corpo), afinando para a ponta, com a cabeça e o
    tubérculo no alto; a quebrada termina rachada."""
    curva = O.catmull(pts, 26)
    n = len(curva)
    O.tubo(no, curva, lambda u: larg * (1.0 - 0.5 * u) * (1.0 + 0.12 * math.exp(-((u - 0.12) / 0.08) ** 2)), "pecas",
           NADA, lados=lados, secao=(1.0, 0.48), cima=(0, 0, 1), ponta=quebrada, ruido=0.05, ruido_escala=0.8, sem=sem)
    t0 = (curva[1] - curva[0]).normalized()
    O.bolha(no, curva[0] - t0 * larg * 0.3, (larg * 0.75, larg * 0.7, larg * 0.75), "pecas", NADA, sub=3, ruido=0.15,
            sem=sem)
    O.bolha(no, curva[2] + V((0, larg * 0.5, 0)), (larg * 0.45,) * 3, "pecas", NADA, sub=2, ruido=0.2, sem=sem + 1)
    if quebrada:
        rng = random.Random(sem)
        p, t = curva[-1], (curva[-1] - curva[-2]).normalized()
        for j in range(3):
            q = p + V((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * larg * 0.35
            O.tubo(no, [q - t * 0.1, q + t * larg * rng.uniform(0.5, 1.0)], [larg * 0.18, 0.01], "pecas", NADA,
                   lados=5, ponta=True, sem=sem + 5 + j)


def arco_costela(topo, lado, alto, largo, z, q=1.0, abre=0.12, cai=0.0):
    """Os pontos de uma costela em arco do alto (`topo`, na coluna) até a areia, para o `lado` (±1)."""
    out = []
    for i in range(10):
        th = i / 9 * math.pi / 2 * (q if q < 1.0 else 1.1)
        x = topo[0] + lado * (0.7 + (largo - 0.7) * math.sin(th)) * (1.0 + abre * math.sin(2 * th))
        y = (alto - 0.5) * math.cos(th) + cai * math.sin(th)
        if y < -1.0:
            break
        out.append(V((x, y, z - 2.4 * math.sin(th) ** 1.5)))  # (as costelas deitam para trás, para a cauda)
    return out


def cranio(o, matriz, boca=14.0, chifre_quebrado=False, escala=1.0, sem=0):
    """O crânio (12 m na escala 1): longo, com a crista, as órbitas grandes, a janela de trás das órbitas e as narinas
    furadas de verdade; os dentes de cima, as presas, os chifres que varrem para trás com os anéis e o queixo com os
    dentes de baixo, aberto `boca` graus. No próprio eixo (o focinho em +z); `matriz` põe no lugar."""
    t = O.no("_cranio")
    aneis = []
    perfil = ((-6.2, 1.0, 1.0, 4.0), (-5.6, 2.6, 2.4, 4.1), (-4.2, 3.7, 3.4, 4.3), (-2.4, 4.0, 3.6, 4.3),
              (-0.6, 3.7, 3.2, 4.0), (1.0, 3.1, 2.6, 3.5), (2.4, 2.5, 2.0, 3.0), (3.8, 2.0, 1.5, 2.6),
              (5.2, 1.6, 1.15, 2.25), (6.4, 1.25, 0.85, 2.0), (7.4, 0.9, 0.6, 1.85), (8.0, 0.45, 0.35, 1.75))
    for z, hw, hh, yc in perfil:
        anel = []
        for k in range(36):
            a = k * math.tau / 36
            ca, sa = math.cos(a), math.sin(a)
            x = hw * math.copysign(abs(ca) ** 0.75, ca)
            y = yc + hh * math.copysign(abs(sa) ** 0.8, sa) * (0.7 if sa < 0 else 1.0)
            p = V((x, y, z))
            p.y += 0.5 * math.exp(-(x / 0.45) ** 2) * (1.0 if sa > 0 else 0.0) * O.suave(2.5, -5.0, z)
            for sx in (-1, 1):
                for cc, rr, f in (((sx * 2.3, 6.0, 1.6), 1.3, 0.8), ((sx * 3.4, 3.0, 0.2), 1.1, 0.5),
                                  ((sx * 3.3, 3.8, -2.6), 1.5, 0.4)):
                    d = (p - V(cc)).length
                    p += V((sx * 0.4, 0.6, 0.1)).normalized() * f * math.exp(-(d / rr) ** 2)
            anel.append(p)
        aneis.append(anel)
    O.aneis(t, aneis, "pecas", NADA)
    # os furos: as órbitas, a janela de trás delas e as narinas
    furos = []
    for sx in (-1, 1):
        for alvo, rx, ry, rz in (((sx * 2.1, 5.0, 1.6), 1.25, 1.05, 1.1), ((sx * 3.2, 4.6, -1.6), 0.9, 1.3, 1.0),
                                 ((sx * 0.5, 2.9, 6.6), 0.35, 0.28, 0.5)):
            furos.append((V(alvo), V((rx, ry, rz))))
    t.bm.faces.ensure_lookup_table()
    fora = []
    for f in t.bm.faces:
        c = f.calc_center_median()
        for alvo, r in furos:
            d = c - alvo
            dd = V((d.x * (1 if abs(c.x) > 0.6 else 0.6), d.y, d.z))
            if (dd.x / r.x) ** 2 + (dd.y / r.y) ** 2 + (dd.z / r.z) ** 2 < 1.0:
                fora.append(f)
                break
    bmesh.ops.delete(t.bm, geom=fora, context="FACES")
    # os dentes de cima e as presas
    for sx in (-1, 1):
        for i in range(9):
            z = 1.2 + i * 0.78
            hw = 3.0 - i * 0.24
            b = V((sx * hw * 0.8, 1.75 - i * 0.02, z))
            O.tubo(t, [b + V((0, 0.4, 0)), b, b + V((0, -0.6 - 0.15 * (i % 2), 0.1))], [0.22, 0.2, 0.06], "pecas",
                   NADA, lados=7, ponta=True, sem=sem + i)
        O.tubo(t, O.bezier((sx * 1.25, 1.9, 5.0), (sx * 1.6, 0.3, 5.8), (sx * 1.9, -0.7, 7.2), (sx * 2.4, -0.5, 8.6),
                           12), lambda u: 0.65 - 0.55 * u, "pecas", NADA, lados=10, ponta=True, sem=sem + 11)
        # os chifres
        chifre = O.bezier((sx * 2.2, 6.6, -2.6), (sx * 6.5, 9.6, -3.6), (sx * 10.5, 9.4, -6.8), (sx * 12.0, 6.4, -9.8),
                          28)
        if chifre_quebrado and sx > 0:
            O.tubo(t, chifre[:11], lambda u: (1.3 - 0.45 * u) * (1.0 + 0.06 * math.sin(u * 30.0)), "pecas", NADA,
                   lados=16, ponta=True, sem=sem + 12)
        else:
            O.tubo(t, chifre, lambda u: (1.3 - 1.2 * u) * (1.0 + 0.06 * math.sin(u * 70.0)), "pecas", NADA, lados=16,
                   ponta=True, sem=sem + 12)
    # o queixo
    q = O.no("_queixo")
    for sx in (-1, 1):
        O.tubo(q, O.catmull([(sx * 3.1, 2.4, -3.0), (sx * 3.2, 1.2, 0.0), (sx * 2.6, 0.8, 3.4), (sx * 1.2, 0.7, 6.2),
                             (sx * 0.15, 0.75, 7.0)], 18), lambda u: 0.72 - 0.25 * u, "pecas", NADA, lados=12,
               secao=(1.0, 0.42), cima=(sx, 0, 0), sem=sem + 20 + sx)
        for i in range(7):
            b = V((sx * (2.7 - i * 0.3), 1.25, 1.6 + i * 0.8))
            O.tubo(q, [b, b + V((0, 0.55, 0.06))], [0.18, 0.04], "pecas", NADA, lados=6, ponta=True, sem=sem + 30 + i)
    O.juntar(t, q, Matrix.Translation((0, 2.4, -3.0)) @ Matrix.Rotation(R(boca), 4, "X") @
             Matrix.Translation((0, -2.4, 3.0)))
    O.juntar(o.osso, t, matriz @ Matrix.Scale(escala, 4))
    # o escuro de dentro (o fundo das órbitas e da boca): uma bolha que não deixa ver o céu pelos furos
    e = O.no("_escuro")
    O.bolha(e, (0.0, 3.7, -1.5), (3.0, 2.6, 4.2), "pecas", NADA, sub=3, ruido=0.05, sem=sem)
    O.juntar(o.escuro, e, matriz @ Matrix.Scale(escala, 4))


def escapula(no, c, rumo, alto, sem=0):
    """A omoplata: a placa curva em leque, mais grossa na borda de cima."""
    t = O.no("_esc")
    rings = []
    for j in range(8):
        f = j / 7
        w = 0.6 + 2.2 * f
        anel = []
        for k in range(14):
            a = k * math.tau / 14
            anel.append(V((math.cos(a) * w, -f * alto, math.sin(a) * (0.18 + 0.08 * f) + 0.6 * (math.cos(a) * w) ** 2
                           / 6.0)))
        rings.append(anel)
    O.aneis(t, rings, "pecas", NADA)
    O.juntar(no, t, Matrix.Translation(c) @ _gira(ry=rumo) @ _gira(rz=0.0))


def pata(no, ombro, cotovelo, pulso, dedos, s=1.0, sem=0):
    """A pata da frente: o úmero e o antebraço com as juntas grossas, e os dedos com as garras afundando na areia."""
    for a, b, r in ((ombro, cotovelo, 0.75 * s), (cotovelo, pulso, 0.55 * s)):
        a, b = V(a), V(b)
        meio = (a + b) * 0.5
        O.tubo(no, [a, a + (b - a) * 0.15, meio, b - (b - a) * 0.15, b], [r * 1.35, r, r * 0.8, r, r * 1.3], "pecas",
               NADA, lados=14, ruido=0.05, sem=sem)
        O.bolha(no, a, (r * 1.45,) * 3, "pecas", NADA, sub=3, ruido=0.12, sem=sem + 1)
        O.bolha(no, b, (r * 1.35,) * 3, "pecas", NADA, sub=3, ruido=0.12, sem=sem + 2)
    for k, ponta in enumerate(dedos):
        p0 = V(pulso)
        ponta = V(ponta)
        meio = p0 + (ponta - p0) * 0.55 + V((0, 0.9 * s, 0))
        O.tubo(no, O.catmull([p0, meio, ponta], 14), lambda u: (0.32 - 0.26 * u) * s, "pecas", NADA, lados=10,
               ponta=True, sem=sem + 10 + k)


def duna(o, c, rx, rz, h, rumo, sem):
    O.monte(o.areia, c, rx, rz, h, "pecas", NADA, rumo=rumo, crista=0.3, aneis_n=14, lados=40, ruido=0.05, sem=sem,
            saia=0.4)


# ================================================================ os três caminhos


def caminho_a():
    """O arco: de bruços, a coluna em arco alto, as patas da frente esticadas e o crânio apoiado entre elas."""
    o = Ossada()
    esp = [(0.0, 13.0, 4.0), (-0.3, 15.2, 0.0), (-1.0, 14.6, -4.5), (-2.2, 12.4, -9.0), (-3.6, 9.2, -13.5),
           (-5.2, 5.8, -18.0), (-7.0, 2.6, -22.5), (-9.0, 0.2, -27.0)]
    coluna(o.osso, esp, 1.15, 0.5, 3.0, 1.2, sem=10)
    # o pescoço descendo até o crânio
    coluna(o.osso, [(0.0, 13.0, 4.0), (-0.3, 10.5, 5.4), (-0.6, 7.0, 6.3), (-0.8, 4.4, 6.8)], 1.35, 1.2, 1.1, 0.9,
           passo=1.25, enterra=1.2, sem=40)
    rng = random.Random(3)
    for i, zc in enumerate((1.5, -1.5, -4.5, -7.5, -10.5, -13.5, -16.0)):
        p = O.catmull(esp, 200)
        topo = min(p, key=lambda q: abs(q.z - zc))
        H = topo.y
        largo = H * 0.55 + 3.2
        for sd in (-1, 1):
            q = 0.6 if (i * 2 + sd) % 5 == 0 else 1.0
            costela(o.osso, arco_costela(topo, sd, H, largo, topo.z, q=q), 0.62 - 0.04 * i, sem=100 + i * 7 + sd,
                    quebrada=q < 1.0)
    for sd in (-1, 1):
        escapula(o.osso, V((sd * 2.6, 13.0, 2.6)), sd * 20.0, 5.5, sem=60 + sd)
        pata(o.osso, (sd * 3.2, 10.5, 3.0), (sd * 8.2, 2.0, 6.5), (sd * 7.2, 0.7, 12.5),
             [(sd * 5.6, -0.4, 15.8), (sd * 7.4, -0.4, 16.5), (sd * 9.2, -0.4, 15.4)], s=1.0, sem=70 + sd)
    cranio(o, Matrix.Translation((1.2, -0.4, 12.6)) @ _gira(rx=8.0, ry=22.0), boca=10.0, sem=300)
    o.leitura = V((6.0, 0.0, 23.0))
    o.sonda = (V((7.0, 0.0, 25.0)), 205.0)
    for k, (x, z, rx, rz, h) in enumerate(((-9.0, -26.0, 10.0, 7.0, 3.4), (-4.0, -16.0, 6.0, 4.5, 1.6),
                                           (7.0, -6.0, 6.0, 4.0, 1.3), (-9.5, -3.0, 6.0, 4.5, 1.6),
                                           (0.0, 19.0, 6.0, 4.0, 1.1))):
        duna(o, (x, 0.0, z), rx, rz, h, 205.0 + rng.uniform(-15, 15), 370 + k)
    return o


def caminho_b():
    """Tombado de lado: a coluna em S no chão, as costelas de cima subindo como dedos, uma pata no ar."""
    o = Ossada()
    esp = [(1.0, 2.6, 6.0), (2.5, 2.4, 1.0), (2.0, 2.2, -4.0), (-0.5, 1.8, -9.0), (-3.0, 1.2, -14.0),
           (-2.0, 0.6, -19.0), (1.5, -0.2, -24.0)]
    curva = coluna(o.osso, esp, 1.2, 0.55, 2.8, 1.0, enterra=0.0, sem=10)
    # as costelas de cima: saem da coluna para o lado e sobem curvando de volta, como dedos
    for i, zc in enumerate((3.5, 0.5, -2.5, -5.5, -8.5, -11.5)):
        topo = min(curva, key=lambda q: abs(q.z - zc))
        alto = 13.0 - i * 1.1
        pts = [topo + V((-0.8, 0.6, 0.0)), topo + V((-3.4, alto * 0.35, -1.0)), topo + V((-4.6, alto * 0.7, -2.4)),
               topo + V((-3.6, alto, -3.8)), topo + V((-1.6, alto * 1.12, -4.6))]
        quebra = i in (2, 5)
        costela(o.osso, pts[:4] if quebra else pts, 0.66 - 0.04 * i, sem=100 + i, quebrada=quebra)
        # as de baixo: só a curva saindo da areia do outro lado
        pts2 = [topo + V((0.9, 0.2, 0.0)), topo + V((3.6, 0.6, -0.4)), topo + V((5.8, -0.6, -0.8))]
        costela(o.osso, pts2, 0.55 - 0.03 * i, sem=150 + i)
    # a pata no ar: o ombro na coluna, o cotovelo alto e a mão pendurada
    pata(o.osso, (0.5, 3.2, 4.5), (-4.0, 9.5, 8.0), (-6.5, 5.5, 11.0),
         [(-7.8, 2.4, 11.5), (-6.4, 2.2, 12.6), (-5.2, 2.8, 12.0)], s=1.0, sem=70)
    pata(o.osso, (3.0, 2.0, 4.0), (7.0, 0.6, 6.5), (7.5, 0.3, 11.0),
         [(6.5, -0.4, 13.5), (8.0, -0.4, 13.8), (9.3, -0.4, 12.6)], s=0.95, sem=80)
    cranio(o, Matrix.Translation((1.5, 1.6, 12.5)) @ _gira(ry=15.0, rz=-68.0), boca=28.0, chifre_quebrado=True,
           sem=300)
    # o chifre quebrado, caído
    O.tubo(o.osso, O.bezier((-6.0, 0.4, 20.0), (-7.2, 0.9, 21.5), (-8.4, 0.8, 23.2), (-9.8, 0.2, 24.0), 14),
           lambda u: 0.75 - 0.68 * u, "pecas", NADA, lados=12, ponta=True, sem=99)
    o.leitura = V((-2.5, 0.0, 21.0))
    o.sonda = (V((-2.5, 0.0, 25.0)), 180.0)
    rng = random.Random(5)
    for k, (x, z, rx, rz, h) in enumerate(((3.0, -26.0, 9.0, 6.5, 3.0), (6.0, -14.0, 7.0, 4.0, 1.8),
                                           (6.5, -2.0, 5.0, 3.5, 1.4), (-7.0, -18.0, 5.0, 4.0, 1.2),
                                           (8.0, 16.0, 5.0, 3.5, 1.0))):
        duna(o, (x, 0.0, z), rx, rz, h, 205.0 + rng.uniform(-15, 15), 470 + k)
    return o


def caminho_c():
    """O crânio: o crânio enorme meio enterrado, a boca aberta como a entrada de uma caverna; o resto do bicho sai da
    areia atrás, em pedaços."""
    o = Ossada()
    cranio(o, Matrix.Translation((0.0, -2.6, 4.0)) @ _gira(rx=-4.0, ry=12.0), boca=32.0, escala=1.7, sem=300)
    # o pescoço e as costas saindo da areia em arcos, a caminho da cauda
    coluna(o.osso, [(-1.0, -1.5, -8.0), (-2.0, 3.5, -12.0), (-3.0, 4.2, -16.0), (-4.0, 0.5, -20.0)], 1.0, 0.9, 2.4, 2.0,
           enterra=0.2, sem=10)
    coluna(o.osso, [(-4.5, -1.0, -21.5), (-6.0, 2.6, -25.0), (-8.0, 2.8, -28.5), (-10.0, -0.8, -31.0)], 0.85, 0.6, 2.0,
           1.4, enterra=0.2, sem=30)
    # as pontas das costelas furando a areia
    rng = random.Random(7)
    for k in range(7):
        sd = -1 if k % 2 else 1
        z = -11.0 - k * 2.2
        base = V((-2.5 + sd * rng.uniform(3.5, 5.5), -0.8, z))
        pts = [base, base + V((sd * 1.0, 3.0 + rng.uniform(0, 2.5), -0.3)), base + V((sd * 0.2, 5.5 + rng.uniform(0, 3),
                                                                                       -0.6))]
        costela(o.osso, pts, 0.55, sem=100 + k, quebrada=k % 3 == 1)
    # uma pata saindo da areia na frente, com as garras
    pata(o.osso, (9.0, -1.0, 9.0), (11.0, 2.4, 12.0), (12.0, 0.6, 15.5),
         [(11.0, -0.4, 18.0), (12.6, -0.4, 18.4), (14.0, -0.4, 17.2)], s=0.9, sem=70)
    o.leitura = V((1.2, 0.0, 17.5))
    o.sonda = (V((2.0, 0.0, 22.0)), 185.0)
    for k, (x, z, rx, rz, h) in enumerate(((0.0, -4.0, 13.0, 9.0, 4.2), (-6.0, -18.0, 9.0, 6.0, 2.4),
                                           (-12.0, -30.0, 8.0, 6.0, 2.2), (8.0, -12.0, 6.0, 4.0, 1.4),
                                           (-10.0, 6.0, 6.0, 4.5, 1.6))):
        duna(o, (x, 0.0, z), rx, rz, h, 205.0 + rng.uniform(-15, 15), 570 + k)
    return o


CAMINHOS = {"A": ("O arco", caminho_a), "B": ("Tombado de lado", caminho_b), "C": ("O crânio", caminho_c)}


# ================================================================ a cena do Cycles


def _img(caminho, cor=True):
    im = bpy.data.images.load(caminho, check_existing=True)
    if not cor:
        im.colorspace_settings.name = "Non-Color"
    return im


def _media(im):
    """A luminância média da imagem (para tingir a textura pela cor do jogo sem mudar o brilho)."""
    import numpy as np
    px = np.empty(len(im.pixels), dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(-1, 4)
    return float((px[:, 0] * 0.2126 + px[:, 1] * 0.7152 + px[:, 2] * 0.0722).mean())


def _tingida(nt, tex, cor_hex, contraste=1.0):
    """A textura de cor `tex` dividida pela média (o desenho dela, em torno de 1) e vezes a cor do jogo (linear)."""
    bw = nt.nodes.new("ShaderNodeRGBToBW")
    nt.links.new(tex.outputs["Color"], bw.inputs["Color"])
    div = nt.nodes.new("ShaderNodeMath")
    div.operation = "MULTIPLY"
    div.inputs[1].default_value = 1.0 / max(0.02, _media(tex.image))
    nt.links.new(bw.outputs["Val"], div.inputs[0])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = contraste
    nt.links.new(div.outputs["Value"], pw.inputs[0])
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    mul.inputs[6].default_value = (*O.linear(O.rgb(cor_hex)), 1.0)
    nt.links.new(pw.outputs["Value"], mul.inputs[7])
    return mul.outputs[2]


def _textura(nt, coord, nome, mapa, escala, cor=True):
    m = nt.nodes.new("ShaderNodeMapping")
    m.inputs["Scale"].default_value = (escala, escala, escala)
    nt.links.new(coord, m.inputs["Vector"])
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = _img(os.path.join(TEX, nome, "%s_%s_1k.jpg" % (nome, mapa)), cor)
    t.projection = "BOX"
    t.projection_blend = 0.35
    nt.links.new(m.outputs["Vector"], t.inputs["Vector"])
    return t


def material_osso():
    m = bpy.data.materials.new("osso")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    coord = tc.outputs["Object"]
    cor = _textura(nt, coord, "rock_boulder_dry", "diff", 0.22)
    cor2 = _textura(nt, coord, "rock_boulder_cracked", "diff", 0.3)
    alt = _textura(nt, coord, "rock_boulder_dry", "disp", 0.22, False)
    alt2 = _textura(nt, coord, "rock_boulder_cracked", "disp", 0.3, False)
    rug = _textura(nt, coord, "rock_boulder_dry", "rough", 0.22, False)
    # a máscara das rachaduras (o ruído grande)
    ru = nt.nodes.new("ShaderNodeTexNoise")
    ru.inputs["Scale"].default_value = 0.08
    nt.links.new(tc.outputs["Object"], ru.inputs["Vector"])
    rampa = nt.nodes.new("ShaderNodeValToRGB")
    rampa.color_ramp.elements[0].position = 0.5
    rampa.color_ramp.elements[1].position = 0.62
    nt.links.new(ru.outputs["Fac"], rampa.inputs["Fac"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(rampa.outputs["Color"], mix.inputs["Factor"])
    nt.links.new(_tingida(nt, cor, OSSO, 1.3), mix.inputs[6])
    nt.links.new(_tingida(nt, cor2, OSSO2, 1.5), mix.inputs[7])
    # as manchas grandes do osso velho (o sol queima umas partes, a areia encarde outras)
    ru2 = nt.nodes.new("ShaderNodeTexNoise")
    ru2.inputs["Scale"].default_value = 0.25
    ru2.inputs["Detail"].default_value = 4.0
    nt.links.new(tc.outputs["Object"], ru2.inputs["Vector"])
    r2 = nt.nodes.new("ShaderNodeMapRange")
    r2.inputs["From Min"].default_value = 0.45
    r2.inputs["From Max"].default_value = 0.7
    r2.inputs["To Max"].default_value = 0.7
    nt.links.new(ru2.outputs["Fac"], r2.inputs["Value"])
    tinta = nt.nodes.new("ShaderNodeMix")
    tinta.data_type = "RGBA"
    nt.links.new(r2.outputs["Result"], tinta.inputs["Factor"])
    nt.links.new(mix.outputs[2], tinta.inputs[6])
    nt.links.new(_tingida(nt, cor, ENCARDIDO, 1.2), tinta.inputs[7])
    # a areia que sobe do chão e assenta em cima
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    nt.links.new(geo.outputs["Position"], sep.inputs["Vector"])
    chao = nt.nodes.new("ShaderNodeMapRange")
    chao.inputs["From Min"].default_value = 1.4
    chao.inputs["From Max"].default_value = -0.2
    nt.links.new(sep.outputs["Z"], chao.inputs["Value"])
    sepn = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Normal"], sepn.inputs["Vector"])
    cima = nt.nodes.new("ShaderNodeMapRange")
    cima.inputs["From Min"].default_value = 0.65
    cima.inputs["From Max"].default_value = 0.95
    cima.inputs["To Max"].default_value = 0.55
    nt.links.new(sepn.outputs["Z"], cima.inputs["Value"])
    soma = nt.nodes.new("ShaderNodeMath")
    soma.operation = "MAXIMUM"
    nt.links.new(chao.outputs["Result"], soma.inputs[0])
    nt.links.new(cima.outputs["Result"], soma.inputs[1])
    areia = _textura(nt, coord, "gravelly_sand", "diff", 0.5)
    mix2 = nt.nodes.new("ShaderNodeMix")
    mix2.data_type = "RGBA"
    nt.links.new(soma.outputs["Value"], mix2.inputs["Factor"])
    nt.links.new(tinta.outputs[2], mix2.inputs[6])
    nt.links.new(_tingida(nt, areia, AREIA), mix2.inputs[7])
    # o escuro das juntas (a oclusão do Cycles)
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 1.5
    nt.links.new(mix2.outputs[2], ao.inputs["Color"])
    escur = nt.nodes.new("ShaderNodeMix")
    escur.data_type = "RGBA"
    escur.blend_type = "MULTIPLY"
    rao = nt.nodes.new("ShaderNodeMapRange")
    rao.inputs["To Min"].default_value = 0.35
    nt.links.new(ao.outputs["AO"], rao.inputs["Value"])
    escur.inputs["Factor"].default_value = 1.0
    nt.links.new(mix2.outputs[2], escur.inputs[6])
    nt.links.new(rao.outputs["Result"], escur.inputs[7])
    nt.links.new(escur.outputs[2], p.inputs["Base Color"])
    nt.links.new(rug.outputs["Color"], p.inputs["Roughness"])
    # o relevo: as duas alturas somadas pelo Bump
    soma_alt = nt.nodes.new("ShaderNodeMix")
    soma_alt.data_type = "FLOAT"
    nt.links.new(rampa.outputs["Color"], soma_alt.inputs["Factor"])
    nt.links.new(alt.outputs["Color"], soma_alt.inputs[2])
    nt.links.new(alt2.outputs["Color"], soma_alt.inputs[3])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.8
    bump.inputs["Distance"].default_value = 0.06
    nt.links.new(soma_alt.outputs[0], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def material_areia():
    m = bpy.data.materials.new("areia")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    cor = _textura(nt, tc.outputs["Object"], "gravelly_sand", "diff", 0.35)
    cor2 = _textura(nt, tc.outputs["Object"], "aerial_sand", "diff", 0.04)
    ru = nt.nodes.new("ShaderNodeTexNoise")
    ru.inputs["Scale"].default_value = 0.03
    nt.links.new(tc.outputs["Object"], ru.inputs["Vector"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(ru.outputs["Fac"], mix.inputs["Factor"])
    nt.links.new(_tingida(nt, cor, AREIA, 1.2), mix.inputs[6])
    nt.links.new(_tingida(nt, cor2, AREIA2, 1.0), mix.inputs[7])
    nt.links.new(mix.outputs[2], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.95
    ondas = _textura(nt, tc.outputs["Object"], "aerial_sand", "disp", 0.06, False)
    grao = _textura(nt, tc.outputs["Object"], "gravelly_sand", "disp", 0.35, False)
    soma = nt.nodes.new("ShaderNodeMath")
    soma.operation = "ADD"
    nt.links.new(ondas.outputs["Color"], soma.inputs[0])
    nt.links.new(grao.outputs["Color"], soma.inputs[1])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.6
    bump.inputs["Distance"].default_value = 0.08
    nt.links.new(soma.outputs["Value"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def material_escuro():
    m = bpy.data.materials.new("escuro")
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (0.02, 0.012, 0.008, 1.0)
    p.inputs["Roughness"].default_value = 1.0
    return m


def objeto(no, mat, subdiv=1, ruido=0.0):
    """O nó (nas coordenadas do jogo) como objeto do Blender, com a subdivisão e o relevo grande do ruído."""
    me = bpy.data.meshes.new(no.nome)
    bm = no.bm
    bmesh.ops.transform(bm, matrix=K.G2B.to_4x4(), verts=bm.verts)
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()
    no.bm = None
    for p in me.polygons:
        p.use_smooth = True
    me.materials.append(mat)
    ob = bpy.data.objects.new(no.nome, me)
    bpy.context.scene.collection.objects.link(ob)
    if subdiv:
        s = ob.modifiers.new("sub", "SUBSURF")
        s.levels = subdiv
        s.render_levels = subdiv
    if ruido > 0.0:
        tx = bpy.data.textures.new(no.nome + "_ruido", "CLOUDS")
        tx.noise_scale = 0.9
        tx.noise_depth = 3
        d = ob.modifiers.new("relevo", "DISPLACE")
        d.texture = tx
        d.texture_coords = "GLOBAL"
        d.strength = ruido
    return ob


def cena(o, chave):
    K.limpar_cena()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    try:
        pref = bpy.context.preferences.addons["cycles"].preferences
        pref.compute_device_type = "METAL"
        pref.get_devices()
        for d in pref.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception as e:  # (sem GPU, vai no processador)
        print("sem GPU:", e)
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Punchy"
    sc.view_settings.exposure = -0.6
    # o céu e o sol do deserto
    w = bpy.data.worlds.new("ceu")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    ceu = w.node_tree.nodes.new("ShaderNodeTexSky")
    for tipo in ("NISHITA", "MULTIPLE_SCATTERING", "SINGLE_SCATTERING", "PREETHAM"):
        try:
            ceu.sky_type = tipo
            break
        except Exception:
            continue
    try:
        ceu.sun_elevation = R(32.0)
        ceu.sun_rotation = R(210.0)
        ceu.air_density = 2.5
        ceu.dust_density = 4.0
    except Exception:
        pass
    w.node_tree.links.new(ceu.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = 0.35
    sol = bpy.data.lights.new("sol", "SUN")
    sol.energy = 4.5
    sol.color = (1.0, 0.88, 0.72)
    sol.angle = R(1.5)
    ob = bpy.data.objects.new("sol", sol)
    sc.collection.objects.link(ob)
    ob.rotation_euler = (R(58.0), 0.0, R(210.0))
    # o chão: o plano grande com a ondulação, na areia
    chao = O.no("Chao")
    t = bmesh.new()
    bmesh.ops.create_grid(t, x_segments=220, y_segments=220, size=600.0)
    for v in t.verts:
        x, z = v.co.x, v.co.y
        d = math.hypot(x, z)
        y = 0.25 * math.sin(x * 0.11) * math.cos(z * 0.09) - 0.05
        # as dunas grandes do horizonte, longe da ossada
        y += O.suave(60.0, 160.0, d) * (6.0 + 5.0 * math.sin(x * 0.021 + 1.3) * math.cos(z * 0.017) +
                                        3.0 * math.sin((x + z) * 0.05))
        v.co = V((x, y, z))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    chao.anexar(t)
    m_areia, m_osso, m_escuro = material_areia(), material_osso(), material_escuro()
    for no in (o.osso, o.areia, o.escuro):
        O.da_folha(no)
    objeto(chao, m_areia, subdiv=0)
    objeto(o.areia, m_areia, subdiv=1, ruido=0.12)
    objeto(o.osso, m_osso, subdiv=1, ruido=0.07)
    objeto(o.escuro, m_escuro, subdiv=0)
    # a sonda para a escala: a RECON-02 do jogo, no ponto de leitura
    try:
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "armaduras", "recon02.glb"))
        novos = [x for x in bpy.data.objects if x not in antes]
        raiz = [x for x in novos if x.parent is None]
        sp, rumo = o.sonda
        for r in raiz:
            r.location = K.G2B @ V((sp.x, sp.y, -sp.z))
            r.rotation_mode = "XYZ"
            r.rotation_euler = (0.0, 0.0, R(rumo))
    except Exception as e:
        print("sem sonda:", e)
    return sc


def camera(sc, de, para, lente=28.0):
    cam = bpy.data.cameras.new("cam")
    cam.lens = lente
    cam.clip_end = 1000.0
    ob = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(ob)
    de_b, para_b = K.G2B @ V(de), K.G2B @ V(para)
    ob.location = de_b
    ob.rotation_euler = (para_b - de_b).to_track_quat("-Z", "Y").to_euler()
    sc.camera = ob
    return ob


def fotografar(chave):
    nome, fn = CAMINHOS[chave]
    o = fn()
    leitura = V((o.leitura.x, 0.0, -o.leitura.z))  # (no jogo: a frente em -Z)
    sc = cena(o, chave)
    os.makedirs(SAIDA, exist_ok=True)
    vistas = {
        "geral": (V((34.0, 30.0, -44.0)), V((0.0, 4.0, 0.0)), 24.0),
        "lado": (V((-46.0, 12.0, 6.0)), V((0.0, 5.0, -2.0)), 26.0),
        "perto": (leitura + V((9.0, 3.2, -11.0)), leitura + V((-3.0, 3.2, 6.0)), 24.0),
    }
    for vista, (de, para, lente) in vistas.items():
        camera(sc, de, para, lente)
        sc.render.filepath = os.path.join(SAIDA, "%s_%s.png" % (chave, vista))
        bpy.ops.render.render(write_still=True)
        print("FOTO", sc.render.filepath)


# ================================================================ para o jogo (relatório §238)

PASTA_JOGO = os.path.join(RAIZ, "assets", "lugares", "deserto")
ESCOLHIDO = "A"  # (ele escolheu o arco, 2026-12-10)
ESCURO = "#0d0907"
OSSO_RAZAO = 0.4  # o desbaste do osso subdividido (280 mil → uns 110 mil triângulos)


def _denso(no, subdiv, ruido):
    """O nó (já nas coordenadas do jogo) com a subdivisão e o relevo do ruído aplicados, como na foto: um bmesh de
    triângulos, nas coordenadas do jogo."""
    me = bpy.data.meshes.new(no.nome)
    bmesh.ops.transform(no.bm, matrix=K.G2B.to_4x4(), verts=no.bm.verts)
    no.bm.to_mesh(me)
    no.bm.free()
    no.bm = None
    ob = bpy.data.objects.new(no.nome, me)
    bpy.context.scene.collection.objects.link(ob)
    if subdiv:
        m = ob.modifiers.new("sub", "SUBSURF")
        m.levels = subdiv
    if ruido > 0.0:
        tx = bpy.data.textures.new(no.nome + "_ruido", "CLOUDS")
        tx.noise_scale = 0.9
        tx.noise_depth = 3
        d = ob.modifiers.new("relevo", "DISPLACE")
        d.texture = tx
        d.texture_coords = "GLOBAL"
        d.strength = ruido
    dg = bpy.context.evaluated_depsgraph_get()
    t = bmesh.new()
    t.from_object(ob, dg)
    bmesh.ops.transform(t, matrix=K.G2B.inverted().to_4x4(), verts=t.verts)
    bmesh.ops.triangulate(t, faces=t.faces)
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    return t


def _leve(t, razao):
    """Uma cópia do bmesh `t` com `razao` dos triângulos (o corpo sólido, o desbaste do denso)."""
    me = bpy.data.meshes.new("_leve")
    t.to_mesh(me)
    ob = bpy.data.objects.new("_leve", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("dec", "DECIMATE")
    m.ratio = razao
    dg = bpy.context.evaluated_depsgraph_get()
    out = bmesh.new()
    out.from_object(ob, dg)
    bmesh.ops.triangulate(out, faces=out.faces)
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    return out


def _mascaras(partes, chao_y=0.0, raios=16, dist=3.0, forca=0.85):
    """A cor dos vértices que o shader do jogo lê (`marco_alto.gdshader`): R, a mistura das duas pedras (a rachada
    onde o ruído grande sobe); G, as manchas do osso encardido; B, a oclusão (a sombra de contato, pelos raios contra
    tudo e o chão); A, a areia (no pé, até 1,4 m, e assentada no que olha para cima). Nos montes, A = 1.
    `partes`: [(bmesh, é_monte)]."""
    from mathutils import noise
    from mathutils.bvhtree import BVHTree
    vs, ps = [], []
    for t, _ in partes:
        off = len(vs)
        t.verts.index_update()
        vs += [v.co.copy() for v in t.verts]
        ps += [[off + v.index for v in f.verts] for f in t.faces]
    arvore = BVHTree.FromPolygons(vs, ps, epsilon=0.0)
    dirs = O._hemisferio(raios)
    for t, monte in partes:
        lay = t.verts.layers.float_color.get(O.COL) or t.verts.layers.float_color.new(O.COL)
        t.normal_update()
        for v in t.verts:
            co, nr = v.co, v.normal
            tapa = 0.0
            if nr.length > 1e-6:
                base = nr.to_track_quat("Z", "Y").to_matrix()
                o = co + nr * 0.04
                for d in dirs:
                    w = base @ d
                    hit = arvore.ray_cast(o, w, dist)
                    if hit[0] is not None:
                        tapa += 1.0 - 0.6 * hit[3] / dist
                    elif w.y < -1e-4:
                        s_ = (o.y - chao_y) / -w.y
                        if 0.0 <= s_ < dist:
                            tapa += 1.0 - 0.6 * s_ / dist
            ao = 1.0 - forca * tapa / len(dirs)
            if monte:  # (a areia escurece pouco: senão os montes viram manchas escuras no chão claro)
                v[lay] = (0.0, 0.0, 1.0 - 0.45 * (1.0 - ao), 1.0)
                continue
            r = O.suave(-0.05, 0.25, noise.fractal(co * 0.09 + V((3.1, 7.7, 1.3)), 0.6, 2.0, 3))
            g = 0.75 * O.suave(-0.05, 0.4, noise.fractal(co * 0.28 + V((11.0, 2.0, 5.0)), 0.6, 2.0, 3))
            a = max(1.0 - O.suave(-0.2, 1.4, co.y), 0.55 * O.suave(0.65, 0.95, nr.y))
            v[lay] = (r, g, ao, a)


def _pintar_liso(t, cor, aspero):
    lay = t.verts.layers.float_color.get(O.COL) or t.verts.layers.float_color.new(O.COL)
    c = O.rgb(cor)
    for v in t.verts:
        v[lay] = (*c, aspero)


def exportar_jogo():
    """A ossada escolhida no jogo: `assets/lugares/deserto/marco.glb` com três nós:
    - `Osso_alto`: o osso com a subdivisão e o relevo, no material `alto_osso` (o shader das texturas,
      `marco_alto.gdshader`), com as máscaras nos vértices (`_mascaras`); os montes de areia ficam só na folha;
    - `Escuro`: o fundo das órbitas e da boca, na cor dos vértices (`pecas`);
    - `Colisao`: o osso sem a subdivisão e com 1/4 dos triângulos, para o corpo sólido (não aparece)."""
    K.limpar_cena()
    o = CAMINHOS[ESCOLHIDO][1]()
    for no in (o.osso, o.areia, o.escuro):
        O.da_folha(no)
    # (os montes de areia ficam só na folha: no jogo a cor deles nunca bate com a do chão do planeta, e a borda
    # de cada um aparecia como uma mancha; o pé do osso já vai coberto de areia pela máscara A)
    col = O.no("Colisao")
    col.anexar(o.osso.bm.copy())
    leve = _leve(col.bm, 0.25)
    col.bm.free()
    # (a subdivisão quadruplica: o desbaste de depois tira o que é plano e deixa a forma e o relevo; o detalhe fino
    # vem das texturas)
    osso = _denso(o.osso, 1, 0.07)
    print("  denso: osso %d triângulos" % len(osso.faces))
    osso = _leve(osso, OSSO_RAZAO)
    escuro = _denso(o.escuro, 0, 0.0)
    _mascaras([(osso, False)])
    _pintar_liso(escuro, ESCURO, 1.0)
    obs = []
    for nome, t, mat in (("Osso_alto", osso, "alto_osso"), ("Escuro", escuro, "pecas"), ("Colisao", leve, "pecas")):
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        for f in t.faces:
            f.material_index = 0
            f.smooth = True
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)
        t.free()
        m = bpy.data.materials.get(mat) or bpy.data.materials.new(mat)
        me.materials.append(m)
        ob = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(ob)
        obs.append(ob)
    os.makedirs(PASTA_JOGO, exist_ok=True)
    caminho = os.path.join(PASTA_JOGO, "marco.glb")
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=False,
                              export_yup=True, export_image_format="NONE", export_vertex_color="NAME",
                              export_vertex_color_name="Col")
    for ob in obs:
        print("  %s: %d triângulos" % (ob.name, len(ob.data.polygons)))
    print("OK marco.glb: %.0f KB, leitura %s" % (os.path.getsize(caminho) / 1024.0, tuple(o.leitura)))


def main():
    so = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if "jogo" in so:
        exportar_jogo()
        return
    for chave in CAMINHOS:
        if so and chave not in so:
            continue
        fotografar(chave)


if __name__ == "__main__":
    main()
