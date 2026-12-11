#!/usr/bin/env python3
"""A flora dos quatro biomas em alta (relatório §244): as plantas e as pedras que o `Flora` espalha pelo mapa,
refeitas pelo kit dos marcos em alta (tools/kit_alta.py), com as peles de foto dos lugares de estudo do mesmo bioma.
As formas e os tamanhos são os de antes (scripts/mundo/flora.gd): o jogo espalha nos mesmos pontos, e a colisão de
cada uma sai da caixa do desenho novo. Ele deixou a escolha comigo (2026-12-10).

O deserto: as agulhas de arenito em camadas (três alturas), o arco, as costelas do bicho gigante, as pedras, os
bulbos de ponta acesa, os seixos e os afloramentos.
A floresta: as árvores-tubo com a boca acesa (três alturas), os fungos gigantes de lamelas acesas, os tufos de
bulbos (os dois de luz), as folhas, a pedra com musgo e as raízes baixas.
O alagado: a árvore de raízes em arco com as gotas acesas, os juncos, os lírios com a flor acesa, a pedra molhada e
as folhas.
O gelo: os cristais com o miolo aceso (três), a agulha de gelo, as pedras com neve e os seixos de gelo.

Cada modelo é uma malha só (as peles e as luzes viram as superfícies dela), sem corpo sólido: o `Flora` põe as
colunas de colisão. Os miúdos (seixos, folhas, juncos, lírios, bulbos, raízes) ficam leves, que vão às dezenas de
milhares pelo mapa.

Uso (Blender em segundo plano, `--python tools/flora_alta.py --`):
  jogo [bioma[/tipo] ...]  → assets/flora/<bioma>/<tipo>.glb
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

import achados_alta as AA  # noqa: E402
import achados_biomas as AB  # noqa: E402
import achados_comuns as C  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402

RAIZ = KA.RAIZ
V = Vector
NADA = MA.KA_NADA
TAU = math.tau
R = math.radians
gira = KA.gira

ARENITO = AA.PELE_A
OSSO = AA.PELE_O
ROCHA_F = AB.ROCHA_F
ROCHA_A = AB.ROCHA_A
ROCHA_G = AB.ROCHA_G
GELO = AB.GELO
TRONCO_F = AB.TRONCO_F
TRONCO_A = AB.TRONCO_A
COPA_F = AB.COPA_F
COPA_A = AB.COPA_A
CRISTAL = O.material("alto_cristal")
CHAPEU = C.CHAPEU
PE_FUNGO = C.PE_FUNGO

MASCARAS = {ARENITO: AA._masc_arenito, OSSO: AA._masc_osso, ROCHA_F: C.masc_rocha, ROCHA_A: C.masc_rocha,
            ROCHA_G: C.masc_rocha, GELO: MA._masc_gelo, CRISTAL: MA._masc_gelo, TRONCO_F: AB.masc_tronco, TRONCO_A: AB.masc_tronco,
            COPA_F: AB.masc_copa, COPA_A: AB.masc_copa, CHAPEU: C.masc_chapeu, PE_FUNGO: C.masc_pe_fungo}

# as luzes (sempre acesas, como as de antes): a ponta dos bulbos do deserto, as duas da floresta, as gotas do
# alagado, a flor do lírio e o miolo dos cristais
LUZ_LARANJA = O.material("luz_ff8c40")
LUZ_CIANO = O.material("luz_4dffd9")
LUZ_ROSA = O.material("luz_f259e6")
LUZ_GOTA = O.material("luz_99f2ff")
LUZ_FLOR = O.material("luz_ff99d9")
LUZ_GELO = O.material("luz_73d9ff")
LUZ_LILAS = O.material("luz_cc80ff")
PECAS = O.material("pecas")


def luz_fn(cor):
    return O.cor_fn(cor, 0.4)


def novo(alvo, *peles):
    m = KA.Marco()
    for p in peles:
        m.mascara[p] = MASCARAS[p]
    m.alvo = alvo
    m.col_alvo = 4
    return m


def gradiente(c0, c1, de, ate, aspero=0.75, eixo="raio"):
    """A pintura que vai de `c0` a `c1` (pela distância ao meio no chão ou pela altura)."""
    a, b = O.rgb(c0), O.rgb(c1)

    def fn(co, nr):
        d = math.hypot(co.x, co.z) if eixo == "raio" else co.y
        return (*O.mistura(a, b, O.suave(de, ate, d)), aspero)
    return fn


# ================================================================ peças


def espigao(no, h, r0, sem, pele, perfil, lean=0.12, lados=36, passo=0.16, forca=0.18, forma=0.12):
    """A torre de rocha em camadas: o `perfil(t)` (o raio de 0 a 1 da altura, vezes `r0`), torta para um lado, as
    camadas duras saindo e as moles entrando, e o alto fechado em anéis."""
    off = AA.estratos(sem, 0.5, forca)
    rng = random.Random(sem)
    a0 = rng.uniform(0, TAU)
    d = V((math.cos(a0), 0.0, math.sin(a0)))
    sv = V((sem * 1.3, sem * 2.1, sem * 0.7))
    achata = rng.uniform(0.62, 0.8)  # (a planta é elíptica, e gira devagar com a altura)
    giro = rng.uniform(0, TAU)
    rings = []
    n = max(6, int((h + 0.8) / passo))
    for j in range(n + 1):
        y = -0.8 + (h + 0.8) * j / n
        t = max(0.0, y / h)
        c = d * (lean * h * t * t)
        anel = []
        g = giro + 0.9 * t
        for k in range(lados):
            a = k * TAU / lados
            nn = noise.fractal(V((math.cos(a) * 1.1, math.sin(a) * 1.1, y * 0.07)) + sv, 0.6, 2.0, 4)
            el = AA._elipse(a - g, 1.0, achata)
            r = max(0.12, r0 * el * perfil(t) * (1.0 + forma * nn) + off(y) * min(1.0, perfil(t) * 2.0))
            anel.append(V((c.x + math.cos(a) * r, y, c.z + math.sin(a) * r)))
        rings.append(anel)
    O.aneis(no, rings, pele, NADA, tampa0=False, tampa1=True)


def pedregulho(no, c, raio, achata, sem, pele, sub=4, ruido=0.32):
    O.bolha(no, c, (raio, raio * achata, raio * 0.92), pele, NADA, sub=sub, ruido=ruido, ruido_escala=0.9, sem=sem,
            achata_base=-raio * achata * 0.45, rot=gira(ry=sem * 37.0 % 360.0))


def folha_curva(no, base, rumo, comp, larg, fn, sem, segs=6, sobe=0.4, cai=0.25):
    """A folha comprida: a fita dobrada na nervura, que sobe do chão e arqueia para fora, com as duas faces (o verso
    é a mesma fita um pouco abaixo, virada)."""
    rng = random.Random(sem)
    d = V((math.cos(rumo), 0.0, math.sin(rumo)))
    lado = V((-d.z, 0.0, d.x))
    pts = O.bezier(base, base + d * comp * 0.15 + V((0, comp * sobe, 0)), base + d * comp * 0.75 + V((0, comp * sobe * 0.9, 0)),
                   base + d * comp + V((0, comp * (sobe - cai) * rng.uniform(0.6, 1.0), 0)), segs + 1)
    t = bmesh.new()
    cima, baixo = [], []
    for i, p in enumerate(pts):
        u = i / segs
        w = larg * math.sin(math.pi * min(0.98, 0.08 + u * 0.92)) ** 0.8
        tw = 0.25 * math.sin(u * 3.0 + sem)
        lw = lado * math.cos(tw) + V((0, math.sin(tw), 0))
        dobra = V((0, w * 0.35, 0))
        fila = [p + lw * w, p + dobra, p - lw * w]
        cima.append([t.verts.new(q) for q in fila])
        baixo.append([t.verts.new(q - V((0, 0.012, 0))) for q in fila])
    for i in range(segs):
        for k in range(2):
            t.faces.new((cima[i][k], cima[i + 1][k], cima[i + 1][k + 1], cima[i][k + 1]))
            t.faces.new((baixo[i][k + 1], baixo[i + 1][k + 1], baixo[i + 1][k], baixo[i][k]))
    t.normal_update()
    # a de cima com a face para o céu
    if sum(f.normal.y for f in t.faces[: segs * 2]) < 0:
        bmesh.ops.reverse_faces(t, faces=list(t.faces))
    O.anexar(no, t, PECAS, fn, smooth=True)


def talo_com_bulbo(no, base, alto, rumo, r_bulbo, luz, talo_fn, sem, espinhos=False, cor="#ffffff"):
    a = rumo
    fora = V((math.cos(a), 0.0, math.sin(a)))
    topo = base + fora * 0.2 + V((0, alto, 0))
    meio = base.lerp(topo, 0.5) + fora * 0.1
    O.tubo(no, O.catmull([base - V((0, 0.08, 0)), meio, topo], 5), lambda u: 0.05 - 0.02 * u, PECAS, talo_fn,
           lados=4, sem=sem)
    O.bolha(no, topo + V((0, r_bulbo * 0.7, 0)), (r_bulbo, r_bulbo * 1.25, r_bulbo), luz, luz_fn(cor), sub=1,
            ruido=0.12, sem=sem)
    if espinhos:
        for k in range(3):
            b = k * TAU / 3 + sem
            p = topo + V((0, r_bulbo * 0.2, 0))
            O.tubo(no, [p, p + V((math.cos(b) * r_bulbo * 1.5, r_bulbo * 0.5, math.sin(b) * r_bulbo * 1.5))],
                   [r_bulbo * 0.18, 0.0], PECAS, talo_fn, lados=3, ponta=True, sem=sem + k)


# ================================================================ o deserto


def d_agulha(k):
    h = (9.6, 13.6, 17.6)[k]

    def perfil(t):
        # o pé largo, o pescoço, a capa dura um pouco mais larga e o bico gasto
        r = 1.0 - 0.5 * O.suave(0.0, 0.62, t)
        r -= 0.08 * math.exp(-((t - 0.76) / 0.08) ** 2)
        r += 0.06 * math.exp(-((t - 0.87) / 0.05) ** 2)
        return r * (1.0 - 0.75 * O.suave(0.88, 1.0, t)) + 0.04
    m = novo(4200, ARENITO)
    no = m.parte("agulha", subdiv=0, ruido=0.04, desbaste=0.5, solido=False)
    espigao(no, h, 2.0 + 0.15 * k, 30 + k, ARENITO, perfil, lean=0.1 + 0.04 * k, forca=0.12, forma=0.24)
    pe = m.parte("pe", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    pedregulho(pe, (0.9, 0.0, 0.4), 1.5, 0.75, 40 + k, ARENITO)
    AA.pedras(pe, (0.0, 0.0, 0.0), 2.0, 3.0, 5, 0.38, 50 + k, alto=0.6)
    return m


def d_arco():
    m = novo(8000, ARENITO)
    no = m.parte("arco", subdiv=0, ruido=0.05, desbaste=0.5, solido=False)
    pts = []
    for i in range(90):
        a = math.pi * i / 89
        pts.append(V((math.cos(a) * 7.0, math.sin(a) * 9.0 - 1.4, 0.4 * math.sin(a * 3.0))))
    O.tubo(no, pts, lambda u: 1.85 + 0.75 * abs(math.cos(math.pi * u)) + 0.3 * math.sin(u * 22.0), ARENITO, NADA,
           lados=30, secao=(1.0, 1.3), cima=(0.0, 0.0, 1.0), ruido=0.4, ruido_escala=0.45, sem=61)
    pe = m.parte("pe", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    for lado in (-1.0, 1.0):
        AA.pedras(pe, (lado * 7.2, 0.0, 0.0), 2.4, 3.6, 4, 0.55, 62 + int(lado), alto=0.6)
    return m


def d_costelas():
    m = novo(5200, OSSO)
    no = m.parte("costelas", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    rng = random.Random(70)
    for i in range(5):
        z = (i - 2.0) * 1.85
        raio = 2.7 + 0.9 * math.sin(math.pi * (i + 0.5) / 5.0)
        for lado in (-1.0, 1.0):
            if rng.random() < 0.12:
                continue  # (uma ou outra caiu)
            ponta = rng.uniform(10.0, 28.0)
            pts = []
            for j in range(16):
                u = j / 15
                a = R(lado * (112.0 - (112.0 - ponta) * u))
                pts.append(V((math.sin(a) * raio, -raio * 0.22 + math.cos(a) * raio, z + 0.5 * u * u)))
            O.tubo(no, pts, lambda u: 0.26 * (1.0 - 0.55 * u) + 0.04, OSSO, NADA, lados=8, secao=(1.0, 0.7),
                   cima=(0.0, 0.0, 1.0), ponta=True, ruido=0.04, ruido_escala=1.6, sem=70 + i * 2 + int(lado > 0))
    AA.espinha(no, [(0.0, 0.25, -5.4), (0.1, 0.4, -2.0), (-0.1, 0.35, 1.5), (0.0, 0.15, 5.0)], 0.32, 77,
               corte=-0.3)
    return m


def d_pedra(k):
    m = novo(800, ARENITO)
    no = m.parte("pedra", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    if k == 1:
        AA.rochedo(no, (0.0, 0.0, 0.0), 1.0, 0.85, 1.25, 81, passo=0.28, forca=0.1, topo=0.3, lados=36, y0=-0.4,
                   sulcos=0.12, forma=0.12, passo_anel=0.1)
    else:
        pedregulho(no, (0.0, 0.0, 0.0), 1.0, (0.62, 0.0, 0.85)[k], 80 + k, ARENITO)
        if k == 2:
            pedregulho(no, (0.75, 0.0, 0.5), 0.5, 0.7, 83, ARENITO, sub=3)
    return m


def d_bulbos():
    m = novo(600)
    no = m.parte("bulbos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(90)
    talo = O.cor_fn("#7f8a66", 0.8, gasto="#5c6650", gasto_escala=3.0)
    for k in range(5):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.1, 0.45)
        talo_com_bulbo(no, V((math.cos(a) * d, 0.0, math.sin(a) * d)), rng.uniform(0.45, 1.2), a, rng.uniform(0.08, 0.14),
                       LUZ_LARANJA, talo, 91 + k, espinhos=True, cor="#ff8c40")
    return m


def seixos(pele, sem, n=4, tam=(0.1, 0.22), espalha=1.1, gelo=False):
    m = novo(400, pele)
    no = m.parte("seixos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(sem)
    for k in range(n):
        p = V((rng.uniform(-espalha, espalha), 0.0, rng.uniform(-espalha, espalha)))
        s = rng.uniform(*tam)
        if gelo:
            topo = p + V((rng.uniform(-0.12, 0.12), rng.uniform(0.22, 0.45), rng.uniform(-0.12, 0.12)))
            O.lamina(no, p - V((0, 0.05, 0)), topo, s * 0.6, s * 0.4, pele, NADA, lados=4, sem=sem + k, torto=0.2)
        else:
            O.bolha(no, p, (s, s * rng.uniform(0.45, 0.7), s * rng.uniform(0.7, 1.0)), pele, NADA, sub=2, ruido=0.25,
                    sem=sem + k, achata_base=-s * 0.2)
    return m


def d_afloramento(k):
    m = novo(6000, ARENITO)
    no = m.parte("rochas", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    rng = random.Random(100 + k)
    n = 5 + 2 * k
    for i in range(n):
        a = TAU * i / n + rng.uniform(-0.4, 0.4)
        d = 0.0 if i == 0 else rng.uniform(1.6, 3.2)
        r = rng.uniform(1.2, 2.2) * (1.35 if i == 0 else 1.0)
        h = r * rng.uniform(1.3, 2.4) * (1.3 if i == 0 else 1.0)
        AA.rochedo(no, (math.cos(a) * d, 0.0, math.sin(a) * d), r, r * rng.uniform(0.7, 1.0), min(h, 4.8),
                   110 + k * 10 + i, passo=0.45, forca=0.16, topo=0.4, lados=40, y0=-0.6, sulcos=0.2, forma=0.1,
                   passo_anel=0.18, rumo=rng.uniform(0, 180), inclina=rng.uniform(0.0, 0.08))
    AA.pedras(no, (0.0, 0.0, 0.0), 3.2, 4.4, 6, 0.4, 130 + k, alto=0.6)
    return m


# ================================================================ a floresta


def f_arvore(k, luz=None, cor_luz=None):
    h = (11.6, 15.6, 19.6)[k]
    luz = luz or (LUZ_ROSA if k == 1 else LUZ_CIANO)
    cor_luz = cor_luz or ("#f259e6" if k == 1 else "#4dffd9")
    m = novo(3600, TRONCO_F)
    tr = m.parte("tronco", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    rng = random.Random(140 + k)
    lean = V((rng.uniform(-1.5, 1.5), 0.0, rng.uniform(-1.5, 1.5)))
    pts = [V((0, -0.5, 0)), V((0, h * 0.3, 0)) + lean * 0.3, V((0, h * 0.65, 0)) + lean * 0.75, V((0, h, 0)) + lean]
    curva = O.catmull(pts, 40)
    O.tubo(tr, curva, lambda u: (1.05 - 0.6 * u) * (1.0 + 0.09 * math.sin(u * h * 2.4)) *
           (1.0 + 0.5 * math.exp(-((u - 0.02) / 0.07) ** 2)), TRONCO_F, NADA, lados=14, ruido=0.08,
           ruido_escala=1.1, sem=141 + k)
    for r in range(5):
        a = TAU * r / 5 + rng.uniform(0, 0.4)
        fora = V((math.cos(a), 0.0, math.sin(a)))
        O.tubo(tr, O.catmull([V((0, 1.5, 0)) + fora * 0.45, V((0, 1.1, 0)) + fora * 1.3, fora * 2.5 - V((0, 0.35, 0))], 10),
               lambda u: 0.42 * (1.0 - 0.8 * u) + 0.05, TRONCO_F, NADA, lados=8, ruido=0.05, sem=150 + r)
    # a boca no alto: o funil de casca por fora e aceso por dentro, com os fios que pendem
    topo = curva[-1]
    boca = m.parte("boca", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    fora_p = [(0.5, -0.3), (0.85, 0.45), (1.6, 1.15), (1.95, 1.38)]
    dentro_p = [(1.78, 1.32), (1.45, 1.12), (0.72, 0.5), (0.35, 0.05)]
    rings = [[topo + V((math.cos(a) * r, y, math.sin(a) * r)) for a in (i * TAU / 18 for i in range(18))]
             for r, y in fora_p + dentro_p]
    t = bmesh.new()
    vs = [[t.verts.new(p) for p in anel] for anel in rings]
    for i in range(len(vs) - 1):
        mat_i = K.M_IDX[TRONCO_F] if i < len(fora_p) else K.M_IDX[luz]
        for j in range(18):
            f = t.faces.new((vs[i][j], vs[i][(j + 1) % 18], vs[i + 1][(j + 1) % 18], vs[i + 1][j]))
            f.material_index = mat_i
    t.normal_update()
    # (a de fora com a face para fora)
    f0 = [f for f in t.faces if f.material_index == K.M_IDX[TRONCO_F]][0]
    if f0.normal.dot(f0.calc_center_median() - topo) < 0:
        bmesh.ops.reverse_faces(t, faces=list(t.faces))
    lay = t.verts.layers.float_color.get(O.COL) or t.verts.layers.float_color.new(O.COL)
    c_l = O.rgb(cor_luz)
    for v in t.verts:
        v[lay] = (*c_l, 0.4)
    for f in t.faces:
        f.smooth = True
    boca.anexar(t)
    for f in range(6):
        a = TAU * f / 6
        p0 = topo + V((math.cos(a) * 1.75, 1.25, math.sin(a) * 1.75))
        O.tubo(boca, [p0, p0 + V((math.cos(a) * 0.3, -1.2, math.sin(a) * 0.3)),
                      p0 + V((math.cos(a) * 0.5, -rng.uniform(2.2, 3.8), math.sin(a) * 0.5))], [0.05, 0.04, 0.02],
               luz, luz_fn(cor_luz), lados=3, sem=160 + f)
    return m


def f_fungo(k):
    m = novo(2200, CHAPEU if k == 0 else COPA_F, PE_FUNGO)
    cap = m.parte("chapeu", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    lam = m.parte("lamelas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    pe = m.parte("pe", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    luz = LUZ_ROSA if k == 0 else LUZ_CIANO
    h, rc = ((4.3, 2.05), (3.1, 2.35))[k]
    C.cogumelo(cap, lam, pe, (0.0, 0.0, 0.0), h, rc, 7.0, 30.0 + 90 * k, 170 + k, CHAPEU if k == 0 else COPA_F, luz,
               lados=22)
    # as manchas acesas no chapéu
    rng = random.Random(175 + k)
    for i in range(6):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.25, 0.75) * rc
        O.bolha(lam, (math.cos(a) * d, h + rc * 0.62 * (1.0 - (d / rc) ** 2) + 0.05, math.sin(a) * d),
                (0.1, 0.06, 0.1), luz, luz_fn("#ffffff"), sub=1, ruido=0.1, sem=176 + i)
    return m


def f_bulbos(luz, cor, sem, n, raio, tam):
    m = novo(500)
    no = m.parte("bulbos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(sem)
    talo = O.cor_fn("#40334d", 0.8, gasto="#2e2638", gasto_escala=3.0)
    for k in range(n):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.05, raio)
        talo_com_bulbo(no, V((math.cos(a) * d, 0.0, math.sin(a) * d)), rng.uniform(*tam), a, rng.uniform(0.1, 0.18),
                       luz, talo, sem + k, cor=cor)
    return m


def folhas(c0, c1, sem, n=(5, 8)):
    m = novo(320)
    no = m.parte("folhas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(sem)
    fn = gradiente(c0, c1, 0.1, 1.1, 0.7)
    for k in range(rng.randint(*n)):
        a = rng.uniform(0, TAU)
        comp = rng.uniform(0.7, 1.3)
        folha_curva(no, V((math.cos(a) * 0.05, -0.03, math.sin(a) * 0.05)), a, comp, comp * 0.11, fn, sem + k,
                    segs=5, sobe=rng.uniform(0.35, 0.6), cai=rng.uniform(0.15, 0.4))
    return m


def pedra_bioma(pele, sem, achata=0.7):
    m = novo(800, pele)
    no = m.parte("pedra", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    pedregulho(no, (0.0, 0.0, 0.0), 1.0, achata, sem, pele)
    return m


def f_raizes(k):
    m = novo(420, TRONCO_F)
    no = m.parte("raizes", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    rng = random.Random(190 + k)
    n = 4 + k
    for i in range(n):
        a = TAU * i / n + rng.uniform(-0.5, 0.5)
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        comp = rng.uniform(2.2, 3.6)
        pts = [d * comp * t + lado * math.sin(t * 5.0 + i) * 0.25 + V((0, math.sin(t * math.pi) * 0.32 - 0.06, 0))
               for t in (j / 6 for j in range(7))]
        O.tubo(no, O.catmull(pts, 9), lambda u: 0.2 * (1.0 - 0.8 * u) + 0.03, TRONCO_F, NADA, lados=5, ponta=True,
               sem=195 + i)
    O.bolha(no, (0.0, 0.0, 0.0), (0.35, 0.22, 0.35), TRONCO_F, NADA, sub=1, ruido=0.2, sem=199)
    return m


# ================================================================ o alagado


def a_arvore():
    m = novo(5200, TRONCO_A, COPA_A)
    tr = m.parte("tronco", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    cp = m.parte("copa", subdiv=0, ruido=0.03, desbaste=0.5, solido=False)
    curva = AB.arvore(tr, cp, (0.0, 0.0, 0.0), 7.4, 0.5, 210, TRONCO_A, COPA_A, raizes=6, galhos=4, copa=True,
                      torto=0.05, raiz_alta=2.0, raiz_longe=0.85)
    gotas = m.parte("gotas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(215)
    topo = curva[-1]
    fio = O.cor_fn("#3a4a30", 0.8)
    for i in range(9):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.8, 2.2)
        q = topo + V((math.cos(a) * d, rng.uniform(-1.6, -0.6), math.sin(a) * d))
        fim = q - V((0, rng.uniform(1.4, 2.8), 0))
        O.tubo(gotas, [q, q.lerp(fim, 0.5) + V((0.05, 0, 0.05)), fim], [0.025, 0.02, 0.015], PECAS, fio, lados=3,
               sem=216 + i)
        O.bolha(gotas, fim, (0.08, 0.11, 0.08), LUZ_GOTA, luz_fn("#99f2ff"), sub=1, ruido=0.05, sem=230 + i)
    return m


def a_juncos():
    m = novo(320)
    no = m.parte("juncos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(240)
    junco = O.cor_fn("#5c6e3a", 0.75, gasto="#8a7a48", gasto_escala=1.6)
    pendao = O.cor_fn("#4a3020", 0.9)
    for k in range(11):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0.0, 0.32)
        p = V((math.cos(a) * d, -0.08, math.sin(a) * d))
        hh = rng.uniform(1.0, 2.2)
        topo = p + V((rng.uniform(-0.25, 0.25) * hh, hh, rng.uniform(-0.25, 0.25) * hh))
        O.lamina(no, p, topo, 0.07, 0.03, PECAS, junco, lados=4, sem=241 + k, torto=0.12)
        if k % 4 == 0:
            q = p.lerp(topo, 0.74)
            O.tubo(no, [q, p.lerp(topo, 0.9)], [0.045, 0.04], PECAS, pendao, lados=5, sem=260 + k)
    return m


def a_lirio():
    m = novo(320)
    no = m.parte("lirio", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(270)
    for k in range(3):
        c = V((rng.uniform(-0.8, 0.8), 0.0, rng.uniform(-0.8, 0.8)))
        r = rng.uniform(0.38, 0.68)
        corte = rng.uniform(0, TAU)
        t = bmesh.new()
        lados = 14
        meio = t.verts.new(c + V((0, 0.035, 0)))
        borda = []
        for i in range(lados + 1):
            a = corte + 0.35 + (TAU - 0.7) * i / lados  # (o corte em V da folha)
            ondula = 0.012 * math.sin(a * 5.0 + k)
            borda.append(t.verts.new(c + V((math.cos(a) * r, 0.02 + ondula, math.sin(a) * r))))
        for i in range(lados):
            t.faces.new((meio, borda[i + 1], borda[i]))
        t.faces.new((meio, borda[0], borda[-1]))
        t.normal_update()
        if sum(f.normal.y for f in t.faces) < 0:
            bmesh.ops.reverse_faces(t, faces=list(t.faces))
        O.anexar(no, t, PECAS, gradiente("#24452c", "#4f7a3c", r * 0.3, r, 0.45), smooth=True)
        if k == 0:
            # a flor: as pétalas de luz em volta do miolo
            for p in range(6):
                b = p * TAU / 6
                base = c + V((0, 0.04, 0))
                O.lamina(no, base, base + V((math.cos(b) * 0.14, 0.2, math.sin(b) * 0.14)), 0.06, 0.02, LUZ_FLOR,
                         luz_fn("#ff99d9"), lados=4, sem=280 + p, torto=0.1)
            O.bolha(no, c + V((0, 0.09, 0)), (0.05, 0.05, 0.05), LUZ_LARANJA, luz_fn("#ffd060"), sub=1, ruido=0.0,
                    sem=289)
    return m


# ================================================================ o gelo


def g_cristal(k):
    m = novo(1600, CRISTAL)
    no = m.parte("cristais", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    luz = LUZ_LILAS if k == 2 else LUZ_GELO
    fnl = luz_fn("#cc80ff" if k == 2 else "#73d9ff")
    rng = random.Random(300 + k)
    escala = (1.0, 1.55, 1.5)[k]
    for c in range(rng.randint(5, 7)):
        if c == 0:
            dirc = V((0.0, 1.0, 0.0))
        else:
            dirc = V((rng.uniform(-0.65, 0.65), 1.0, rng.uniform(-0.65, 0.65))).normalized()
        alto = rng.uniform(1.6, 3.6) * (1.65 if c == 0 else 1.0) * escala
        r = alto * 0.13
        p0 = V((rng.uniform(-0.45, 0.45), -0.35, rng.uniform(-0.45, 0.45)))
        C.prisma(no, p0, p0 + dirc * alto, r, CRISTAL, NADA, lados=6, ponta=0.3, sem=310 + k * 10 + c)
        # o miolo aceso, que aparece pela ponta e pelas quinas
        C.prisma(no, p0 + dirc * 0.2, p0 + dirc * alto * 1.02, r * 0.62, luz, fnl, lados=6, ponta=0.35,
                 sem=330 + k * 10 + c)
    for c in range(4):
        a = rng.uniform(0, TAU)
        p = V((math.cos(a) * 1.0, -0.1, math.sin(a) * 1.0))
        C.prisma(no, p, p + V((math.cos(a) * 0.3, rng.uniform(0.4, 0.8), math.sin(a) * 0.3)), 0.12, CRISTAL, NADA,
                 lados=5, ponta=0.4, sem=350 + c)
    return m


def g_pedra(k):
    """A pedra do gelo: o bloco de quinas (as faces de lado na rocha, o alto na neve), não a bolha redonda."""
    m = novo(800, ROCHA_G)
    no = m.parte("pedra", subdiv=0, ruido=0.02, desbaste=0.5, solido=False)
    rx, rz, h = ((1.05, 0.9, 0.95), (0.95, 0.8, 1.5))[k]
    AA.rochedo(no, (0.0, 0.0, 0.0), rx, rz, h, 371 + k, pele=ROCHA_G, passo=0.3, forca=0.12, topo=0.25, lados=36, y0=-1.0,
               sulcos=0.15, forma=0.14, passo_anel=0.1, inclina=0.06 * k)
    return m


def g_agulha():
    m = novo(1300, GELO)
    no = m.parte("agulha", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(360)
    topo = V((rng.uniform(-0.8, 0.8), 9.2, rng.uniform(-0.8, 0.8)))
    O.lamina(no, V((0.0, -0.4, 0.0)), topo, 1.05, 0.9, GELO, NADA, lados=7, sem=361, torto=0.15)
    for k in range(4):
        a = k * TAU / 4 + rng.uniform(-0.3, 0.3)
        p0 = V((math.cos(a) * 0.75, -0.2, math.sin(a) * 0.75))
        O.lamina(no, p0, p0 + V((math.cos(a) * 0.9, rng.uniform(2.4, 4.0), math.sin(a) * 0.9)), 0.42, 0.35, GELO,
                 NADA, lados=6, sem=365 + k, torto=0.2)
    return m


# ================================================================ a lista e a exportação


MODELOS = {
    "deserto": {
        "agulha0": lambda: d_agulha(0), "agulha1": lambda: d_agulha(1), "agulha2": lambda: d_agulha(2),
        "arco": d_arco, "costelas": d_costelas,
        "pedra0": lambda: d_pedra(0), "pedra1": lambda: d_pedra(1), "pedra2": lambda: d_pedra(2),
        "bulbos": d_bulbos, "seixos": lambda: seixos(ARENITO, 95),
        "afloramento0": lambda: d_afloramento(0), "afloramento1": lambda: d_afloramento(1),
    },
    "floresta": {
        "arvore0": lambda: f_arvore(0), "arvore1": lambda: f_arvore(1), "arvore2": lambda: f_arvore(2),
        "fungo0": lambda: f_fungo(0), "fungo1": lambda: f_fungo(1),
        "bulbos_a": lambda: f_bulbos(LUZ_CIANO, "#4dffd9", 180, 5, 0.5, (0.45, 1.2)),
        "bulbos_b": lambda: f_bulbos(LUZ_ROSA, "#f259e6", 185, 4, 0.6, (0.5, 1.35)),
        "folhas": lambda: folhas("#2c4f4c", "#6a3f78", 200),
        "pedra": lambda: pedra_bioma(ROCHA_F, 205, 0.68),
        "raizes0": lambda: f_raizes(0), "raizes1": lambda: f_raizes(1),
    },
    "alagado": {
        "arvore": a_arvore, "juncos": a_juncos, "lirio": a_lirio,
        "pedra": lambda: pedra_bioma(ROCHA_A, 290, 0.64),
        "folhas": lambda: folhas("#2e4428", "#59603a", 295),
    },
    "gelo": {
        "cristal0": lambda: g_cristal(0), "cristal1": lambda: g_cristal(1), "cristal2": lambda: g_cristal(2),
        "agulha": g_agulha,
        "pedra0": lambda: g_pedra(0), "pedra1": lambda: g_pedra(1),
        "seixos": lambda: seixos(GELO, 380, n=5, tam=(0.08, 0.14), espalha=0.8, gelo=True),
    },
}


def exportar(m, caminho):
    """O modelo numa malha só (`Flora`), uma superfície por pele ou luz, sem o corpo sólido."""
    K.limpar_cena()
    densas, col = KA.preparar(m, True)
    if col is not None:
        col.free()
    junto = bmesh.new()
    for _, t in densas:
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        me = bpy.data.meshes.new("_j")
        t.to_mesh(me)
        t.free()
        junto.from_mesh(me)
        bpy.data.meshes.remove(me)
    mats = []
    for nome in K.MATS:
        mt = bpy.data.materials.new(nome)
        if nome in K.EMISSAO:
            mt.use_nodes = True
            p = mt.node_tree.nodes["Principled BSDF"]
            p.inputs["Emission Color"].default_value = (*K.EMISSAO[nome], 1.0)
            p.inputs["Emission Strength"].default_value = 1.0
        mats.append(mt)
    me = bpy.data.meshes.new("Flora")
    junto.to_mesh(me)
    tri = sum(len(p.vertices) - 2 for p in me.polygons)
    junto.free()
    for mt in mats:
        me.materials.append(mt)
    ob = bpy.data.objects.new("Flora", me)
    bpy.context.scene.collection.objects.link(ob)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=False,
                              export_yup=True, export_image_format="NONE", export_vertex_color="NAME",
                              export_vertex_color_name="Col")
    print("FLORA %s: %d triângulos, %.0f KB" % (os.path.relpath(caminho, RAIZ), tri, os.path.getsize(caminho) / 1024.0))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args or args[0] != "jogo":
        print(__doc__)
        return
    pedidos = args[1:]
    peles = set()
    for bioma, ms in MODELOS.items():
        for tipo, fn in ms.items():
            if pedidos and bioma not in pedidos and "%s/%s" % (bioma, tipo) not in pedidos:
                continue
            m = fn()
            peles |= set(m.mascara)
            exportar(m, os.path.join(RAIZ, "assets", "flora", bioma, tipo + ".glb"))
    KA.gravar_peles()
    KA.copiar_texturas(sorted(peles))
    print("FLORA OK")


main()
