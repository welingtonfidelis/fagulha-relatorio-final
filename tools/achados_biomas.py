#!/usr/bin/env python3
"""Os lugares próprios do gelo, da floresta e do alagado em alta (relatório §241), pelo kit dos marcos em alta
(tools/kit_alta.py), cada um num caminho só (ele deixou a escolha comigo, 2026-12-10). As ideias são as da folha dos
biomas (docs/VISUAL-LUGARES.md §9, tools/rascunhos_biomas.py), e o chão do lugar antigo (os lagos, as poças, a lama)
continua embaixo.

O gelo:
- a energia: a boca de basalto com o magma, no meio do gelo derretido, e as placas quebradas em roda;
- a água: o lago congelado com o buraco no meio, as placas levantadas em volta e a crista de pressão;
- a ossada: o bicho de presas, o crânio pesado na frente e o peito preso num bloco de gelo de ver através;
- o bicho preso: o inseto grande dentro do bloco de gelo, as lascas e a neve em volta;
- a cascata: o paredão com a água parada em colunas de gelo, os pingentes e o monte congelado no pé.

A floresta:
- o perigo: o toco gigante, as raízes em arco por cima do ninho, os ovos vivos e os bulbos acesos;
- a água: a nascente entre as raízes da árvore, o fio d'água descendo para as poças;
- a ossada: o bicho de galhos, o crânio com os chifres galhados, as costelas com musgo e a árvore nova dentro;
- a resina: a árvore ferida que sangra resina, a poça com os insetos presos;
- a flor: a flor-armadilha, as pétalas grudentas com os insetos e as pontas que acendem de noite.

O alagado:
- o solo: a ilha de rocha firme, a árvore morta e os juncos na beira;
- a água: a fonte limpa no meio da água parada, a borda de pedra e as pedras de passar;
- a ossada: o nadador, as costas em arcos saindo da água, as nadadeiras de ossos e o crânio chato na lama;
- o âmbar: a árvore de raízes altas pingando âmbar na poça, com os insetos presos;
- o ovo: o ovo gigante boiando, as veias que acendem de noite e os ovos menores em volta.

O tools/achados_alta.py chama `modelo(tipo, bioma)`.
"""
import math
import random

import bmesh
from mathutils import Matrix, Vector, noise

import achados_alta as AA
import achados_comuns as C
import kit_alta as KA
import kit_organico as O
import marcos_alta as MA

V = Vector
R = math.radians
gira = KA.gira
NADA = MA.KA_NADA

GELO = O.material("alto_gelo")
ROCHA_G = O.material("alto_rocha_gelo")
NEVE = O.material("alto_neve")
OSSO = O.material("alto_osso")
QUITINA = O.material("alto_quitina")
BASALTO = C.BASALTO
TRONCO_F = O.material("alto_tronco_floresta")
COPA_F = O.material("alto_copa")
ROCHA_F = O.material("alto_rocha_floresta")
OSSO_M = O.material("alto_osso_musgo")
PETALA = O.material("alto_petala")
NINHO = C.NINHO
TRONCO_A = O.material("alto_tronco_alagado")
COPA_A = O.material("alto_copa_alagado")
ROCHA_A = O.material("alto_rocha_alagado")
OSSO_L = O.material("alto_osso_limo")
OVO = O.material("alto_ovo")

GELO_T = O.material("transl_b9def5", 0.42)  # (o gelo de ver através)
GELO_T_FN = O.cor_fn("#b9def5", 0.1)


def noite(dia, brilho, aspero=0.4):
    return O.material("noite_" + dia.lstrip("#"), brilho), O.cor_fn(dia, aspero)


AGUA_G = noite("#2d4a6b", "#3aa9cc", 0.1)
AGUA_F = noite("#2f8088", "#55e8f4", 0.1)
AGUA_A = noite("#48c8d2", "#6ff2ff", 0.1)
ONDA_A = noite("#a9e6ea", "#b8fbff", 0.1)
AMBAR = noite("#d98b25", "#ffae42", 0.2)
AMBAR2 = noite("#b06812", "#e8901f", 0.2)
BULBO = noite("#45b8a3", "#7dffe6", 0.4)
BULBO2 = noite("#b74fb0", "#ff7af0", 0.4)
PONTA = noite("#d0749e", "#ff8fc8", 0.5)
VISGO = noite("#e0cd6a", "#fff07a", 0.2)
VEIA = noite("#6c4b7c", "#c47aff", 0.5)
JUNCO = O.cor_fn("#7f8c52", 0.85, gasto="#6a7444", gasto_escala=2.0)
PENDAO = O.cor_fn("#5a3a24", 0.9)


# ================================================================ as máscaras


def masc_neve(co, nr):
    n = noise.fractal(co * 0.2 + V((2.0, 5.0, 1.0)), 0.6, 2.0, 3)
    return (O.suave(-0.2, 0.3, n), 0.35 * O.suave(0.1, 0.5, noise.noise(co * 0.5)), 1.0 - O.suave(-0.3, 0.3, co.y))


def masc_tronco(co, nr):
    """R os veios da casca (compridos pela altura); G o musgo no pé, nas faces de cima e em manchas; A o pé."""
    r = O.suave(-0.15, 0.3, noise.noise(V((co.x * 1.4, co.y * 0.12, co.z * 1.4)) + V((3.0, 0.0, 1.0))))
    musgo = 0.85 * O.suave(2.2, 0.2, co.y) * O.suave(-0.25, 0.15, noise.fractal(co * 0.7, 0.6, 2.0, 2) + 0.1)
    musgo = max(musgo, 0.8 * O.suave(0.5, 0.85, nr.y) * O.suave(-0.2, 0.2, noise.noise(co * 0.9) + 0.1))
    pe = 1.0 - O.suave(-0.3, 0.3, co.y)
    return (r, min(1.0, musgo), pe)


def masc_copa(co, nr):
    n = noise.fractal(co * 0.35 + V((1.0, 1.0, 6.0)), 0.6, 2.0, 3)
    return (O.suave(-0.2, 0.3, n), 0.5 * O.suave(0.25, 0.5, noise.noise(co * 0.25)), 0.0)


def masc_osso_musgo(co, nr):
    r, _, pe = AA._masc_osso(co, nr)
    musgo = 0.9 * O.suave(0.4, 0.85, nr.y) * O.suave(-0.25, 0.2, noise.fractal(co * 0.6, 0.6, 2.0, 2) + 0.1)
    musgo = max(musgo, 0.8 * O.suave(1.2, 0.0, co.y) * O.suave(-0.2, 0.2, noise.noise(co * 0.9)))
    return (r, min(1.0, musgo), pe)


def masc_petala(co, nr):
    r = O.suave(-0.15, 0.35, noise.fractal(co * 0.6 + V((4.0, 2.0, 0.0)), 0.6, 2.0, 3))
    visgo = 0.9 * O.suave(1.9, 0.8, co.y) * O.suave(-0.1, 0.25, noise.noise(co * 1.5) + 0.15)
    pe = 1.0 - O.suave(-0.2, 0.3, co.y)
    return (r, visgo, pe)


def masc_ovo(co, nr):
    r = O.suave(-0.2, 0.3, noise.fractal(co * 0.4 + V((2.0, 7.0, 3.0)), 0.6, 2.0, 3))
    v = 1.0 - abs(noise.noise(co * 0.7 + V((9.0, 1.0, 4.0))))
    veia = O.suave(0.9, 0.97, v)
    pe = 1.0 - O.suave(-0.6, 0.15, co.y)
    return (r, veia, pe)


MASCARAS = {GELO: MA._masc_gelo, ROCHA_G: C.masc_rocha, NEVE: masc_neve, OSSO: AA._masc_osso, QUITINA: MA._masc_quitina,
            BASALTO: C.masc_basalto, TRONCO_F: masc_tronco, COPA_F: masc_copa, ROCHA_F: C.masc_rocha,
            OSSO_M: masc_osso_musgo, PETALA: masc_petala, NINHO: C.masc_ninho, TRONCO_A: masc_tronco,
            COPA_A: masc_copa, ROCHA_A: C.masc_rocha, OSSO_L: masc_osso_musgo, OVO: masc_ovo}


def novo(*peles):
    m = KA.Marco()
    for p in peles:
        m.mascara[p] = MASCARAS[p]
    return m


# ================================================================ as peças


def trocar_pele(no, de, para):
    i, j = O.K.M_IDX[de], O.K.M_IDX[para]
    for f in no.bm.faces:
        if f.material_index == i:
            f.material_index = j


def inseto(no, c, escala, rumo, sem, abre=0.0, pele=QUITINA, rx=0.0, rz=0.0):
    """O bicho inteiro (a carapaça do deserto, na quitina escura), de `escala` (1 = 11 m da ponta das presas ao fim)."""
    o = O.no("_i")
    AA.casco(o, abre, sem, patas=True, olhos=False)
    trocar_pele(o, AA.PELE_K, pele)
    O.juntar(no, o, Matrix.Translation(V(c)) @ gira(ry=rumo) @ gira(rx=rx, rz=rz) @ Matrix.Scale(escala, 4))


def bloco_gelo(no, c, raios, sem, n=26, mat=GELO_T, fn=GELO_T_FN):
    """O bloco de gelo lascado: o casco convexo de pontos sorteados no elipsoide, em faces chapadas."""
    rng = random.Random(sem)
    t = bmesh.new()
    for _ in range(n):
        d = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        f = rng.uniform(0.82, 1.0)
        t.verts.new(V(c) + V((d.x * raios[0] * f, max(d.y * raios[1] * f, -raios[1] * 0.75), d.z * raios[2] * f)))
    bmesh.ops.convex_hull(t, input=t.verts)
    bmesh.ops.delete(t, geom=[v for v in t.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth=False)


def arvore(tr, cp, c, h, r, sem, pele_t, pele_c, raizes=7, galhos=5, copa=True, torto=0.06, raiz_alta=0.0,
           raiz_longe=1.0, quebrada=False):
    """A árvore: o tronco torto, as raízes que saem do pé (de `raiz_alta` m, as raízes de escora do alagado), os
    galhos de cima e a copa em tufos na ponta de cada galho. Devolve a curva do tronco."""
    rng = random.Random(sem)
    c = V(c)
    pts = [c - V((0, 0.6, 0))]
    for f in (0.2, 0.45, 0.7, 1.0):
        pts.append(c + V((rng.uniform(-1, 1) * torto * h * f, h * f, rng.uniform(-1, 1) * torto * h * f)))
    curva = O.catmull(pts, 28)
    O.tubo(tr, curva, lambda u: r * (1.0 - 0.62 * u) * (1.0 + 0.55 * math.exp(-((u - 0.02) / 0.06) ** 2)), pele_t,
           NADA, lados=18, ruido=r * 0.12, ruido_escala=1.3 / r, sem=sem, ponta=quebrada)
    for k in range(raizes):
        a = k * math.tau / raizes + rng.uniform(-0.25, 0.25)
        ab = V((math.cos(a), 0.0, math.sin(a)))
        y0 = rng.uniform(0.2, 0.7) * r + raiz_alta * rng.uniform(0.75, 1.0)
        b = c + ab * r * 0.55 + V((0, y0, 0))
        d = (rng.uniform(2.2, 3.4) * r + raiz_alta * 0.9) * raiz_longe
        e = c + ab * d - V((0, 0.35, 0))
        meio = b.lerp(e, 0.4) + V((0, y0 * 0.3 + raiz_alta * 0.35 + 0.2 * r, 0))
        rr = r * (0.42 if raiz_alta == 0.0 else 0.34)
        O.tubo(tr, O.catmull([b - ab * r * 0.3 + V((0, 0.2, 0)), b, meio, e], 16),
               lambda u: rr * (1.0 - 0.7 * u) + 0.05, pele_t, NADA, lados=10, ruido=rr * 0.2, ruido_escala=2.0 / r,
               sem=sem + 10 + k)
    pontas = [curva[-1]]
    for k in range(galhos):
        f = rng.uniform(0.55, 0.9)
        p = curva[int(f * (len(curva) - 1))]
        a = k * math.tau / galhos + rng.uniform(-0.4, 0.4)
        comp = h * rng.uniform(0.22, 0.36)
        q = p + V((math.cos(a) * comp, comp * rng.uniform(0.35, 0.75), math.sin(a) * comp))
        O.tubo(tr, O.catmull([p, p.lerp(q, 0.5) + V((0, comp * 0.12, 0)), q], 10),
               lambda u: r * 0.34 * (1.0 - 0.75 * u) + 0.04, pele_t, NADA, lados=9, ponta=quebrada, sem=sem + 40 + k)
        pontas.append(q)
    if copa:
        for k, q in enumerate(pontas):
            for j in range(3):
                s = h * rng.uniform(0.1, 0.15)
                o = V((rng.uniform(-1, 1), rng.uniform(-0.3, 0.6), rng.uniform(-1, 1))) * s * 0.8
                O.bolha(cp, q + o, (s, s * 0.7, s), pele_c, NADA, sub=2, ruido=0.35, ruido_escala=1.2,
                        sem=sem + 60 + k * 3 + j)
    return curva


def fita_agua(no, pts, larg, mat_fn, sem, y=0.04):
    """O fio d'água (o rego): a fita torta pela curva, no material da água do bioma."""
    mat, fn = mat_fn
    curva = O.catmull([V(p) for p in pts], 36)
    t = bmesh.new()
    lados = []
    for i, p in enumerate(curva):
        a = curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]
        nr = V((-a.z, 0.0, a.x)).normalized()
        w = larg * (0.7 + 0.3 * noise.noise(V((i * 0.3, sem, 0.0))))
        q = V((p.x, y, p.z))
        lados.append((t.verts.new(q + nr * w), t.verts.new(q - nr * w)))
    for i in range(len(lados) - 1):
        t.faces.new((lados[i][0], lados[i + 1][0], lados[i + 1][1], lados[i][1]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth=True)


def bulbos(no, c, n, raio, sem, cores=(BULBO, BULBO2), tam=(0.12, 0.3)):
    """Os bulbos de luz da floresta (os cogumelos que acendem de noite), em tufos no chão ou nas raízes."""
    rng = random.Random(sem)
    for k in range(n):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.0, raio)
        s = rng.uniform(*tam)
        mat, fn = cores[k % len(cores)]
        p = V(c) + V((math.cos(a) * d, 0.0, math.sin(a) * d))
        O.tubo(no, [p - V((0, 0.1, 0)), p + V((0, s * 1.4, 0))], [s * 0.25, s * 0.2], mat, fn, lados=6, sem=sem + k)
        O.bolha(no, p + V((0, s * 1.6, 0)), (s, s * 0.8, s), mat, fn, sub=1, ruido=0.1, sem=sem + k)


def juncos(no, c, n, raio, h, sem, pendao=True):
    """O tufo de juncos (as lâminas finas e, em umas, o pendão marrom em cima)."""
    rng = random.Random(sem)
    for k in range(n):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.0, raio)
        p = V(c) + V((math.cos(a) * d, -0.1, math.sin(a) * d))
        hh = h * rng.uniform(0.6, 1.1)
        topo = p + V((rng.uniform(-0.25, 0.25) * hh, hh, rng.uniform(-0.25, 0.25) * hh))
        O.lamina(no, p, topo, 0.09, 0.04, "pecas", JUNCO, lados=4, sem=sem + k, torto=0.1)
        if pendao and k % 4 == 0:
            q = p.lerp(topo, 0.78)
            O.tubo(no, [q, p.lerp(topo, 0.92)], [0.07, 0.06], "pecas", PENDAO, lados=6, sem=sem + 50 + k)


def pinga(no, de, para, grossa, mat_fn, sem):
    """O pingo de resina (ou âmbar) escorrendo: o fio que engrossa na gota de baixo."""
    mat, fn = mat_fn
    de, para = V(de), V(para)
    meio = de.lerp(para, 0.5) + V((0.05, 0.0, 0.05))
    O.tubo(no, O.catmull([de, meio, para], 8), lambda u: grossa * (0.6 + 0.4 * u), mat, fn, lados=6, sem=sem)
    O.bolha(no, para, (grossa * 1.6, grossa * 2.0, grossa * 1.6), mat, fn, sub=1, ruido=0.05, sem=sem)


def no_tronco(curva, f, r, a):
    """Um ponto na casca do tronco (a fração `f` da curva, o ângulo `a`, o raio `r` do tronco ali)."""
    i = int(f * (len(curva) - 1))
    p = curva[i]
    return p + V((math.cos(a) * r, 0.0, math.sin(a) * r)), V((math.cos(a), 0.0, math.sin(a)))


def ossos_de(no_alvo, pele, fn):
    """Monta os ossos (das funções da ossada do deserto, que usam o osso seco) e troca para a `pele`."""
    o = O.no("_o")
    fn(o)
    trocar_pele(o, AA.PELE_O, pele)
    O.juntar(no_alvo, o)


# ================================================================ o gelo


def g_energia():
    """A fissura quente: a boca de basalto com o magma no meio do chão molhado (o gelo derreteu em roda), as placas
    de gelo quebradas e levantadas pela borda, as lajes de basalto pela fissura e os montes de neve de fora."""
    m = novo(BASALTO, GELO, NEVE, ROCHA_G)
    r = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    g = m.parte("Gelo", subdiv=1, ruido=0.02, desbaste=0.45)
    luz = m.parte("Magma", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    perfil = [(3.2, -0.4), (2.7, 0.4), (2.2, 1.2), (1.6, 2.0), (1.25, 2.4), (1.0, 2.36), (0.85, 2.1), (0.75, 1.8)]
    AA.torno(r, (0.0, 0.0, 0.0), perfil, BASALTO, 2001, lados=48, camadas=AA.estratos(2002, 0.3, 0.12), forma=0.22)
    C.disco(luz, (0.0, 1.82, 0.0), 0.78, C.MAGMA, C.MAGMA_FN, y=0.0, sem=2)
    C.disco(luz, (0.0, 1.86, 0.0), 0.4, C.MAGMA2, C.MAGMA2_FN, y=0.0, sem=3)
    rng = random.Random(2003)
    for k in range(4):  # as rachas acesas descendo a boca
        a = k * math.tau / 4 + rng.uniform(-0.4, 0.4)
        pts = []
        for j in range(7):
            y = 2.25 - j * 0.36
            rr = C.raio_em(perfil, max(-0.4, y)) * 1.04
            aa = a + 0.12 * math.sin(j * 1.7 + k)
            pts.append(V((math.cos(aa) * rr, y, math.sin(aa) * rr)))
        O.tubo(luz, pts, lambda u: 0.07 * (1.0 - 0.5 * u), C.MAGMA, C.MAGMA_FN, lados=5, sem=2010 + k)
    fis = [(-8.5, 0, -3.6), (-4.0, 0, -1.5), (0.0, 0, 0.0), (4.5, 0, 2.0), (8.5, 0, 2.8)]
    for i in range(len(fis) - 1):
        a, b = V(fis[i]), V(fis[i + 1])
        d = b - a
        nrm = V((-d.z, 0.0, d.x)).normalized()
        rumo = math.degrees(math.atan2(d.x, d.z))
        for t in (0.3, 0.75):
            p = a.lerp(b, t)
            if p.length < 3.4:
                continue
            for s in (-1, 1):
                w = rng.uniform(0.8, 1.3)
                O.laje(r, p + nrm * s * rng.uniform(1.0, 1.5) + V((0, w * 0.35, 0)), w, 0.4, BASALTO, NADA, lados=7,
                       rot=gira(ry=-rumo + rng.uniform(-20, 20)) @ gira(rz=s * rng.uniform(25, 45)),
                       sem=2020 + i * 5 + s + int(t * 10))
    for k in range(18):  # a borda do gelo: as placas quebradas em roda, a beira de dentro levantada
        a = k * math.tau / 18 + rng.uniform(-0.08, 0.08)
        dd = rng.uniform(8.8, 10.0)
        w = rng.uniform(1.4, 2.0)
        O.laje(g, (math.cos(a) * dd, rng.uniform(0.25, 0.5), math.sin(a) * dd), w, rng.uniform(0.5, 0.8), GELO, NADA,
               lados=7, rot=gira(ry=90.0 - math.degrees(a)) @ gira(rx=rng.uniform(14, 32)), sem=2050 + k, torto=0.3)
    for k in range(7):  # as lascas de gelo de pé, empurradas
        a = rng.uniform(0, math.tau)
        dd = rng.uniform(7.2, 8.4)
        b = V((math.cos(a) * dd, -0.2, math.sin(a) * dd))
        O.lamina(g, b, b + V((-math.cos(a) * 0.5, rng.uniform(1.0, 1.8), -math.sin(a) * 0.5)), rng.uniform(0.5, 0.8),
                 0.3, GELO, NADA, lados=5, sem=2080 + k)
    for k in range(6):
        a = k * math.tau / 6 + rng.uniform(-0.3, 0.3)
        O.monte(g, (math.cos(a) * 13.0, 0.0, math.sin(a) * 13.0), rng.uniform(2.2, 3.4), rng.uniform(1.6, 2.4),
                rng.uniform(0.7, 1.2), NEVE, NADA, rumo=math.degrees(a), sem=2090 + k)
    m.leitura = V((0.0, 0.0, 3.6))
    m.sonda = (V((3.5, 0.0, 8.0)), 205.0)
    m.tam, m.alto, m.ra = 11.0, 2.4, 14.0
    m.manter = ["noite", "nuvem"]
    return m


def g_agua():
    """O lago congelado: o buraco no meio com a água escura (acesa de noite), a beira de gelo levantada, as placas
    quebradas em volta, a crista de pressão atravessando o lago e os montes de neve e as pedras da margem."""
    m = novo(GELO, NEVE, ROCHA_G)
    g = m.parte("Gelo", subdiv=1, ruido=0.02, desbaste=0.45)
    r = m.parte("Margem", subdiv=1, ruido=0.04, desbaste=0.45)
    agua = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    AA.torno(g, (0.0, 0.0, 0.0), [(2.9, -0.15), (2.35, 0.16), (1.95, 0.24), (1.78, 0.1), (1.72, -0.25)], GELO, 2101,
             lados=40, forma=0.18, tampa=False)
    C.disco(agua, (0.0, 0.0, 0.0), 1.8, AGUA_G[0], AGUA_G[1], y=0.04, sem=1)
    rng = random.Random(2102)
    for k in range(10):  # as placas quebradas da beira do buraco, levantadas para fora
        a = k * math.tau / 10 + rng.uniform(-0.2, 0.2)
        dd = rng.uniform(2.6, 3.6)
        O.laje(g, (math.cos(a) * dd, 0.18, math.sin(a) * dd), rng.uniform(0.6, 1.0), 0.3, GELO, NADA, lados=6,
               rot=gira(ry=90.0 - math.degrees(a)) @ gira(rx=rng.uniform(-35, -10)), sem=2110 + k, torto=0.3)
    # a crista de pressão: as placas empurradas umas contra as outras, numa linha torta que passa longe do buraco
    linha = O.catmull([V((-10.0, 0, -5.5)), V((-6.0, 0, -4.8)), V((-3.0, 0, -5.6)), V((1.0, 0, -6.4)),
                       V((5.0, 0, -5.0)), V((9.5, 0, -2.5))], 30)
    for i in range(0, len(linha) - 1):
        p = linha[i]
        d = linha[i + 1] - p
        rumo = math.degrees(math.atan2(d.x, d.z))
        for s in (-1, 1):
            w = rng.uniform(0.5, 0.9)
            O.laje(g, p + V((0, w * 0.45, 0)) + V((-d.z, 0, d.x)).normalized() * s * 0.32, w, 0.22, GELO, NADA, lados=5,
                   rot=gira(ry=-rumo + rng.uniform(-15, 15)) @ gira(rz=s * rng.uniform(40, 65)), sem=2130 + i * 2 + s)
    for k in range(12):
        a = k * math.tau / 12 + rng.uniform(-0.1, 0.1)
        O.monte(r, (math.cos(a) * 12.2, 0.0, math.sin(a) * 12.2), rng.uniform(2.0, 3.0), rng.uniform(1.4, 2.0),
                rng.uniform(0.6, 1.1), NEVE, NADA, rumo=math.degrees(a), sem=2200 + k)
    for k in range(4):
        a = rng.uniform(0, math.tau)
        s = rng.uniform(1.0, 1.7)
        O.bolha(r, (math.cos(a) * 13.6, 0.0, math.sin(a) * 13.6), (s * 1.3, s, s * 1.1), ROCHA_G, NADA, sub=3,
                ruido=0.28, sem=2220 + k, achata_base=-s * 0.3)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((3.0, 0.0, 6.5)), 205.0)
    m.tam, m.alto, m.ra = 9.0, 1.2, 13.0
    m.manter = []
    return m


def cranio_presas(no, matriz, sem):
    """O crânio do bicho de presas: a caixa larga e pesada, o focinho, a queixada, as órbitas fundas e as duas presas
    curvas para a frente e para cima."""
    o = O.no("_cr")
    O.bolha(o, (0.0, 1.75, -0.5), (1.6, 1.25, 1.8), OSSO, NADA, sub=4, ruido=0.12, sem=sem)
    O.bolha(o, (0.0, 1.3, 1.2), (1.2, 0.85, 1.3), OSSO, NADA, sub=3, ruido=0.12, sem=sem + 1)
    O.bolha(o, (0.0, 0.55, 0.5), (1.05, 0.32, 1.6), OSSO, NADA, sub=3, ruido=0.1, sem=sem + 2)
    O.lamina(o, V((0.0, 2.6, -1.2)), V((0.0, 3.4, -2.4)), 1.4, 0.35, OSSO, NADA, lados=6, sem=sem + 3)
    for s in (-1, 1):
        MA.buraco(o, (s * 2.6, 2.2, 0.5), (s * 0.3, 1.9, 0.3), 0.6, 0.48, 0.45, OSSO, "#2a1a12", "#2a1a12", sem + 4 + s,
                  beira=0.7)
        pts = O.bezier(V((s * 0.85, 0.95, 1.6)), V((s * 1.3, 0.15, 3.6)), V((s * 2.3, 0.5, 5.4)),
                       V((s * 2.7, 2.7, 5.2)), 18)
        O.tubo(o, pts, lambda u: 0.38 * (1.0 - 0.78 * u) + 0.04, OSSO, NADA, lados=12, ponta=True, ruido=0.03,
               sem=sem + 7 + s)
    MA.buraco(o, (0.0, 1.35, 3.4), (0.0, 1.25, 1.2), 0.8, 0.45, 0.4, OSSO, "#2a1a12", "#2a1a12", sem + 10, beira=0.6)
    O.juntar(no, o, matriz)


def g_ossada():
    """O bicho de presas: o crânio na frente, a espinha descendo para trás, as costelas e o peito ainda preso num
    bloco de gelo de ver através; a neve juntou nas costelas."""
    m = novo(OSSO, GELO, NEVE)
    o = m.parte("Ossos", subdiv=1, ruido=0.02, desbaste=0.45)
    bl = m.parte("Bloco", subdiv=0, ruido=0.0, desbaste=1.0)
    nv = m.parte("Neve", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    cranio_presas(o, Matrix.Translation(V((2.2, 0.0, 3.0))) @ gira(ry=35.0) @ gira(rx=-6.0), 2301)
    esp = [(0.9, 2.5, 0.4), (-1.0, 2.8, -1.4), (-3.0, 2.7, -3.4), (-5.0, 2.3, -5.4), (-7.0, 1.6, -7.4),
           (-8.8, 0.9, -9.2), (-10.4, 0.2, -10.8), (-11.8, -0.4, -12.0)]
    AA.espinha(o, esp, 0.32, 2310, corte=-0.3)
    curva = O.catmull([V(p) for p in esp], 40)
    for k, f in enumerate((0.16, 0.24, 0.32, 0.4, 0.48, 0.56, 0.64)):
        i = int(f * (len(curva) - 1))
        p = curva[i]
        e = curva[i + 1] - curva[i - 1]
        raio = 1.9 + 0.5 * math.sin(math.pi * (f - 0.1) / 0.6)
        AA.anel_costela(o, p - V((0, raio * 0.95, 0)) * 0.0 + V((0, -0.2, 0)), e, raio, 0.17, 2320 + k, de=-125.0,
                        ate=125.0, corte=-0.4, quebra=(30.0, 60.0) if k == 5 else None)
    bloco_gelo(bl, (-5.6, 1.5, -5.8), (3.6, 2.2, 3.4), 2340, n=30)
    rng = random.Random(2350)
    for k in range(5):  # as lascas do bloco caídas
        a = rng.uniform(0, math.tau)
        c = V((-5.6 + math.cos(a) * 4.6, 0.3, -5.8 + math.sin(a) * 4.6))
        bloco_gelo(bl, c, (rng.uniform(0.5, 0.9), rng.uniform(0.3, 0.6), rng.uniform(0.5, 0.9)), 2360 + k, n=12,
                   mat=GELO, fn=NADA)
    for k, (x, z, rx, rz, h, rumo) in enumerate(((0.5, 5.5, 2.6, 1.6, 0.7, 40.0), (-2.4, -0.8, 2.4, 1.8, 0.9, -30.0),
                                                 (-9.0, -9.6, 3.0, 2.0, 1.0, 50.0), (4.5, -1.5, 2.2, 1.4, 0.6, 10.0))):
        O.monte(nv, (x, 0.0, z), rx, rz, h, NEVE, NADA, rumo=rumo, sem=2380 + k)
    m.leitura = V((1.2, 0.0, 6.6))
    m.sonda = (V((4.6, 0.0, 9.6)), 210.0)
    m.fora = (0.5, 1.0)
    m.tam, m.alto, m.ra = 11.0, 4.0, 14.0
    m.manter = []
    return m


def g_preso():
    """O bicho preso: o inseto grande (3 m) dentro do bloco de gelo lascado, de ver através, assentado no monte de neve;
    as lascas espetadas em volta e as placas caídas."""
    m = novo(QUITINA, GELO, NEVE)
    bicho = m.parte("Bicho", subdiv=1, ruido=0.0, desbaste=0.45, solido=False)
    bl = m.parte("Bloco", subdiv=0, ruido=0.0, desbaste=1.0)
    g = m.parte("Gelo", subdiv=1, ruido=0.02, desbaste=0.45)
    inseto(bicho, (0.0, 1.05, 0.0), 0.3, 30.0, 2401, rx=-8.0, rz=6.0)
    bloco_gelo(bl, (0.0, 1.9, 0.0), (3.3, 2.4, 3.1), 2402, n=34)
    O.monte(g, (0.0, 0.0, 0.0), 4.4, 4.0, 0.75, NEVE, NADA, rumo=20.0, sem=2403)
    rng = random.Random(2404)
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.3, 0.3)
        dd = rng.uniform(4.0, 6.5)
        b = V((math.cos(a) * dd, -0.3, math.sin(a) * dd))
        O.lamina(g, b, b + V((math.cos(a) * rng.uniform(0.3, 1.0), rng.uniform(1.0, 2.6), math.sin(a) * 0.6)),
                 rng.uniform(0.45, 0.8), 0.35, GELO, NADA, lados=5, sem=2410 + k)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        dd = rng.uniform(5.0, 9.0)
        O.laje(g, (math.cos(a) * dd, 0.15, math.sin(a) * dd), rng.uniform(0.6, 1.2), 0.3, GELO, NADA, lados=6,
               rot=gira(ry=rng.uniform(0, 360), rx=rng.uniform(-20, 20)), sem=2430 + k)
    for k in range(4):
        a = k * math.tau / 4 + 0.6
        O.monte(g, (math.cos(a) * 9.5, 0.0, math.sin(a) * 9.5), 2.6, 1.8, 0.8, NEVE, NADA, rumo=math.degrees(a),
                sem=2440 + k)
    m.leitura = V((0.0, 0.0, 4.6))
    m.sonda = (V((3.2, 0.0, 8.0)), 205.0)
    m.tam, m.alto, m.ra = 8.0, 4.3, 11.0
    m.manter = []
    return m


def g_cascata():
    """A cascata congelada: o paredão de rocha com a neve em cima, a água parada em colunas de gelo descendo do lábio,
    o monte congelado no pé (a poça é o chão) e os pingentes nas beiradas das pedras do lado."""
    m = novo(ROCHA_G, GELO, NEVE)
    r = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    g = m.parte("Gelo", subdiv=1, ruido=0.02, desbaste=0.45)
    for k, (x, z, rr, h, rz_) in enumerate(((-6.5, -7.0, 4.6, 8.0, 3.8), (0.0, -8.0, 5.0, 10.0, 3.8),
                                            (6.5, -7.0, 4.2, 8.5, 3.6), (-12.0, -5.0, 3.6, 5.5, 3.0),
                                            (12.0, -5.0, 3.2, 5.0, 2.8))):
        C.penedo(r, (x, 0.0, z), rr, rz_, h, 2501 + k, ROCHA_G, rumo=k * 17.0, topo=0.8, inclina=0.05)
    rng = random.Random(2510)
    for k in range(18):  # a cortina: as colunas de gelo do lábio ao pé, mais grossas em cima e embaixo
        x = -3.3 + k * 0.39 + rng.uniform(-0.12, 0.12)
        topo = V((x, rng.uniform(9.2, 9.9), -4.6 + rng.uniform(-0.2, 0.2)))
        pe = V((x + rng.uniform(-0.3, 0.3), rng.uniform(0.0, 1.8), -1.7 + rng.uniform(-0.3, 0.5)))
        meio = topo.lerp(pe, 0.5) + V((0, 0, 0.5 + rng.uniform(0, 0.4)))
        r0 = rng.uniform(0.32, 0.6)
        O.tubo(g, O.catmull([topo + V((0, 0.4, -0.4)), topo, meio, pe], 20),
               lambda u, r0=r0: r0 * (1.0 - 0.45 * math.sin(math.pi * u) + 0.25 * math.sin(u * 19.0) ** 2), GELO, NADA,
               lados=10, ruido=0.08, ruido_escala=1.2, sem=2520 + k)
    O.monte(g, (0.0, 0.0, -1.2), 3.8, 2.6, 1.5, GELO, NADA, rumo=0.0, sem=2560, crista=0.2)
    for k, (x, y, z) in enumerate(((-4.6, 6.9, -3.4), (-4.0, 6.7, -3.0), (-3.4, 7.1, -3.2), (4.0, 7.3, -3.4),
                                   (4.6, 7.0, -3.2), (5.2, 7.1, -3.6), (-9.6, 4.9, -3.2), (9.8, 4.4, -3.0))):
        for j in range(3):
            b = V((x + rng.uniform(-0.5, 0.5), y + rng.uniform(-0.3, 0.2), z + rng.uniform(-0.2, 0.3)))
            O.lamina(g, b, b - V((0, rng.uniform(1.0, 2.4), 0)), rng.uniform(0.18, 0.3), 0.16, GELO, NADA, lados=5,
                     sem=2570 + k * 3 + j)
    for k in range(5):
        a = rng.uniform(0.3, math.pi - 0.3)
        O.monte(g, (math.cos(a) * 9.0, 0.0, math.sin(a) * 6.0 + 2.0), 2.4, 1.6, 0.7, NEVE, NADA,
                rumo=math.degrees(a), sem=2600 + k)
    m.leitura = V((0.0, 0.0, 2.8))
    m.sonda = (V((3.4, 0.0, 8.5)), 205.0)
    m.fora = (0.2, 1.0)
    m.tam, m.alto, m.ra = 12.0, 8.0, 14.0
    m.manter = []
    return m


# ================================================================ a floresta


def f_perigo():
    """O ninho sob o toco gigante: o toco oco de casca rachada, as lascas da quebra em cima, as raízes grossas em arco
    por cima da toca (o escuro do chão), os ovos vivos lá embaixo e os bulbos acesos."""
    m = novo(TRONCO_F, NINHO, ROCHA_F)
    tr = m.parte("Toco", subdiv=1, ruido=0.04, desbaste=0.45)
    mole = m.parte("Ninho", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    luz = m.parte("Luz", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    c = V((0.0, 0.0, -3.5))
    perfil = [(4.4, -0.5), (3.6, 0.6), (3.2, 1.8), (3.05, 3.4), (3.0, 5.0), (2.95, 5.8), (2.6, 6.0), (2.3, 5.2),
              (2.2, 3.0)]
    AA.torno(tr, c, perfil, TRONCO_F, 3001, lados=56, forma=0.12)
    rng = random.Random(3002)
    for k in range(11):  # as lascas da quebra, em pé na borda
        a = k * math.tau / 11 + rng.uniform(-0.15, 0.15)
        b = c + V((math.cos(a) * 2.75, 5.4, math.sin(a) * 2.75))
        O.lamina(tr, b, b + V((math.cos(a) * 0.3, rng.uniform(0.6, 2.6), math.sin(a) * 0.3)), rng.uniform(0.6, 1.0),
                 0.3, TRONCO_F, NADA, lados=5, sem=3010 + k)
    for k in range(9):  # as raízes: as da frente em arco alto, por cima da toca
        a = k * math.tau / 9 + 0.35 + rng.uniform(-0.15, 0.15)
        ab = V((math.cos(a), 0.0, math.sin(a)))
        frente = max(0.0, ab.z)
        b = c + ab * 2.9 + V((0, 1.8 + frente * 0.8, 0))
        e = c + ab * (7.0 + frente * 4.0) - V((0, 0.4, 0))
        meio = b.lerp(e, 0.45) + V((0, 1.2 + frente * 1.6, 0))
        O.tubo(tr, O.catmull([b - ab * 0.8 + V((0, 0.4, 0)), b, meio, e], 18),
               lambda u: 0.75 * (1.0 - 0.65 * u) + 0.08, TRONCO_F, NADA, lados=12, ruido=0.12, ruido_escala=1.5,
               sem=3030 + k)
    # o ninho: o beiço de barro em volta da toca, os ovos vivos dentro, as tocas menores
    AA.torno(mole, (0.0, 0.0, 2.0), [(3.6, -0.2), (3.1, 0.35), (2.7, 0.4), (2.4, 0.1), (2.2, -0.5)], NINHO, 3050,
             lados=36, forma=0.25, tampa=False)
    for k in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.3, 2.0)
        s = rng.uniform(0.28, 0.4)
        O.bolha(luz, (math.cos(a) * d, s * 0.5 - 0.2, 2.0 + math.sin(a) * d), (s, s * 1.25, s), C.OVO_VIVO,
                O.cor_fn("#d0382c", 0.3), sub=2, ruido=0.08, sem=3060 + k)
    bulbos(luz, c + V((0, 0, 3.4)), 6, 1.6, 3080)
    bulbos(luz, (-5.5, 0.0, 1.0), 7, 1.4, 3090)
    bulbos(luz, (5.0, 0.0, -1.0), 6, 1.2, 3100)
    for k in range(5):  # os cogumelos de prateleira no toco, acesos de noite
        a = rng.uniform(-0.5, math.pi + 0.5)
        y = rng.uniform(1.5, 4.5)
        p = c + V((math.cos(a) * 3.05, y, math.sin(a) * 3.05))
        O.bolha(luz, p, (0.6, 0.12, 0.6), BULBO[0], BULBO[1], sub=2, ruido=0.1, sem=3110 + k, rot=gira(ry=-math.degrees(a)))
    AA.pedras(tr, (0.0, 0.0, -1.0), 6.0, 12.0, 10, 0.6, 3120, pele=ROCHA_F)
    m.leitura = V((0.0, 0.0, 6.0))
    m.sonda = (V((3.5, 0.0, 10.0)), 205.0)
    m.tam, m.alto, m.ra = 11.0, 6.5, 14.0
    m.manter = []
    return m


def f_agua():
    """A nascente: a árvore grande e, entre duas raízes dela, a poça onde a água brota (acesa de noite), o fio d'água
    descendo para as poças do chão, as pedras com musgo e os bulbos."""
    m = novo(TRONCO_F, COPA_F, ROCHA_F)
    tr = m.parte("Arvore", subdiv=1, ruido=0.03, desbaste=0.45)
    cp = m.parte("Copa", subdiv=1, ruido=0.0, desbaste=0.4, solido=False)
    r = m.parte("Pedras", subdiv=1, ruido=0.04, desbaste=0.45)
    luz = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    arvore(tr, cp, (0.0, 0.0, -3.0), 10.5, 1.25, 3201, TRONCO_F, COPA_F, raizes=8, galhos=6)
    C.disco(luz, (0.8, 0.0, 0.9), 1.6, AGUA_F[0], AGUA_F[1], y=0.06, sem=1)
    fita_agua(luz, [(1.4, 0, 1.8), (2.2, 0, 3.4), (3.4, 0, 5.2), (5.0, 0, 6.8), (7.0, 0, 7.6), (9.0, 0, 8.0)], 0.4,
              AGUA_F, 3202)
    rng = random.Random(3203)
    for k in range(7):  # as pedras com musgo em volta da poça
        a = k * math.tau / 7 + rng.uniform(-0.3, 0.3)
        if 0.6 < a < 1.6:
            continue  # (a saída do fio d'água)
        s = rng.uniform(0.45, 0.8)
        O.bolha(r, (0.8 + math.cos(a) * 2.0, 0.0, 0.9 + math.sin(a) * 2.0), (s * 1.3, s * 0.7, s), ROCHA_F, NADA,
                sub=3, ruido=0.25, sem=3210 + k, achata_base=-s * 0.3)
    AA.pedras(r, (2.0, 0.0, 2.0), 4.0, 10.0, 10, 0.6, 3230, pele=ROCHA_F)
    bulbos(luz, (-2.6, 0.0, 0.2), 8, 1.2, 3240)
    bulbos(luz, (3.0, 0.0, -1.5), 6, 1.0, 3250)
    bulbos(luz, (-1.0, 0.0, 4.2), 5, 0.9, 3260)
    m.leitura = V((1.6, 0.0, 3.4))
    m.sonda = (V((4.0, 0.0, 8.0)), 210.0)
    m.tam, m.alto, m.ra = 10.0, 6.0, 12.0
    m.manter = []
    return m


def galhada(no, base, dirc, comp, grossa, nivel, rng, sem):
    """O chifre em galhos: o galho que se abre em dois ou três, `nivel` vezes."""
    base, dirc = V(base), V(dirc).normalized()
    ponta = base + dirc * comp + V((0, comp * 0.25, 0))
    meio = base.lerp(ponta, 0.5) + V((rng.uniform(-0.2, 0.2), comp * 0.08, rng.uniform(-0.2, 0.2)))
    O.tubo(no, O.catmull([base, meio, ponta], 10), lambda u: grossa * (1.0 - 0.45 * u), OSSO_M, NADA, lados=9,
           ponta=nivel == 0, ruido=grossa * 0.15, sem=sem)
    if nivel <= 0:
        return
    for j in range(rng.choice((2, 2, 3))):
        lado = dirc.cross(V((0, 1, 0)))
        if lado.length < 1e-3:
            lado = V((1, 0, 0))
        lado.normalize()
        d2 = (dirc + lado * rng.uniform(-0.9, 0.9) + V((0, rng.uniform(0.2, 0.8), 0))).normalized()
        galhada(no, ponta, d2, comp * rng.uniform(0.55, 0.75), grossa * 0.6, nivel - 1, rng, sem + 7 + j * 31)


def f_ossada():
    """O bicho de galhos: o crânio comprido tombado, os chifres em galhos (o musgo neles), a espinha e as costelas
    em arco, e a árvore nova crescendo por dentro do peito."""
    m = novo(OSSO_M, TRONCO_F, COPA_F)
    o = m.parte("Ossos", subdiv=1, ruido=0.02, desbaste=0.45)
    tr = m.parte("Arvore", subdiv=1, ruido=0.02, desbaste=0.45)
    cp = m.parte("Copa", subdiv=1, ruido=0.0, desbaste=0.4, solido=False)
    luz = m.parte("Bulbos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    cab = O.no("_c")
    O.bolha(cab, (0.0, 0.9, 0.0), (1.0, 0.85, 1.3), OSSO_M, NADA, sub=4, ruido=0.1, sem=3301)
    O.tubo(cab, O.catmull([V((0, 0.9, 0.6)), V((0, 0.75, 1.8)), V((0, 0.55, 2.9))], 12),
           lambda u: 0.75 * (1.0 - 0.45 * u), OSSO_M, NADA, lados=14, secao=(1.0, 0.75), ruido=0.05, sem=3302)
    for s in (-1, 1):
        MA.buraco(cab, (s * 1.8, 1.25, 0.9), (s * 0.2, 1.0, 0.6), 0.5, 0.4, 0.35, OSSO_M, "#2a1a12", "#2a1a12",
                  3303 + s, beira=0.6)
    rng = random.Random(3310)
    for s in (-1, 1):
        galhada(cab, (s * 0.6, 1.5, -0.3), (s * 0.7, 0.9, -0.3), 1.8, 0.22, 3, rng, 3311 + s * 50)
    O.juntar(o, cab, Matrix.Translation(V((3.0, 0.0, 2.2))) @ gira(ry=-55.0) @ gira(rz=22.0))
    esp = [(2.0, 1.3, 0.9), (0.2, 1.9, -0.4), (-1.8, 2.1, -1.7), (-3.8, 1.8, -3.0), (-5.6, 1.1, -4.2), (-7.2, 0.3, -5.2),
           (-8.4, -0.4, -6.0)]
    o2 = O.no("_e")
    AA.espinha(o2, esp, 0.24, 3320, corte=-0.3)
    curva = O.catmull([V(p) for p in esp], 36)
    for k, f in enumerate((0.18, 0.28, 0.38, 0.48, 0.58, 0.68)):
        i = int(f * (len(curva) - 1))
        AA.anel_costela(o2, curva[i] + V((0, -0.3, 0)), curva[i + 1] - curva[i - 1], 1.55 + 0.3 * math.sin(f * 4.0),
                        0.14, 3330 + k, de=-120.0, ate=120.0, corte=-0.35, quebra=(20.0, 70.0) if k == 4 else None)
    trocar_pele(o2, AA.PELE_O, OSSO_M)
    O.juntar(o, o2)
    arvore(tr, cp, (-2.0, 0.0, -1.8), 6.0, 0.3, 3340, TRONCO_F, COPA_F, raizes=4, galhos=4, torto=0.08)
    bulbos(luz, (-3.0, 0.0, 1.2), 7, 1.3, 3350)
    bulbos(luz, (1.0, 0.0, -2.4), 5, 1.0, 3360)
    bulbos(luz, (5.0, 0.0, 0.4), 5, 1.0, 3370)
    m.leitura = V((0.5, 0.0, 4.8))
    m.sonda = (V((4.0, 0.0, 8.5)), 210.0)
    m.tam, m.alto, m.ra = 10.0, 5.0, 13.0
    m.manter = []
    return m


def f_resina():
    """A árvore que sangra resina: o tronco ferido em três rachas, a resina escorrendo em fios e gotas (acesa de
    noite), a poça grossa no pé com os insetos presos e uma árvore menor atrás."""
    m = novo(TRONCO_F, COPA_F, QUITINA, ROCHA_F)
    tr = m.parte("Arvore", subdiv=1, ruido=0.03, desbaste=0.45)
    cp = m.parte("Copa", subdiv=1, ruido=0.0, desbaste=0.4, solido=False)
    bichos = m.parte("Presos", subdiv=0, ruido=0.0, desbaste=0.5, solido=False)
    res = m.parte("Resina", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    curva = arvore(tr, cp, (0.0, 0.0, -1.5), 10.0, 1.15, 3401, TRONCO_F, COPA_F, raizes=7, galhos=5)
    arvore(tr, cp, (-8.0, 0.0, -6.5), 7.0, 0.6, 3402, TRONCO_F, COPA_F, raizes=5, galhos=4)
    rng = random.Random(3403)
    for k, (f, a) in enumerate(((0.32, 1.3), (0.45, 2.0), (0.25, 0.7))):  # as rachas e a resina que escorre
        rr = 1.15 * (1.0 - 0.62 * f) * 1.02
        p, nr = no_tronco(curva, f, rr, a)
        O.bolha(res, p, (0.35, 0.7, 0.35), AMBAR[0], AMBAR[1], sub=2, ruido=0.2, sem=3410 + k,
                rot=gira(ry=-math.degrees(a)))
        for j in range(4):
            aa = a + rng.uniform(-0.35, 0.35)
            q, _ = no_tronco(curva, f, rr, aa)
            fim_f = max(0.02, f - rng.uniform(0.08, 0.22))
            q2, _ = no_tronco(curva, fim_f, 1.15 * (1.0 - 0.62 * fim_f) * 1.04, aa)
            pinga(res, q, q2, rng.uniform(0.06, 0.1), AMBAR, 3420 + k * 4 + j)
    C.disco(res, (0.4, 0.0, 1.4), 2.7, AMBAR2[0], AMBAR2[1], y=0.06, sem=4, torto=0.22)
    C.disco(res, (0.3, 0.0, 1.2), 1.8, AMBAR[0], AMBAR[1], y=0.08, sem=5, torto=0.25)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.6, 2.2)
        inseto(bichos, (0.4 + math.cos(a) * d, 0.0, 1.4 + math.sin(a) * d), rng.uniform(0.07, 0.11),
               rng.uniform(0, 360), 3440 + k, rx=rng.uniform(-15, 15), rz=rng.uniform(-30, 30))
    AA.pedras(tr, (0.0, 0.0, 0.0), 5.0, 12.0, 10, 0.6, 3460, pele=ROCHA_F)
    bulbos(res, (-3.4, 0.0, 2.0), 6, 1.0, 3470)
    m.leitura = V((0.0, 0.0, 4.8))
    m.sonda = (V((3.8, 0.0, 9.0)), 205.0)
    m.tam, m.alto, m.ra = 10.0, 8.0, 16.0
    m.manter = []
    return m


def flor(no, pontas, visgo, c, escala, sem, petalas=7, insetos=0, bichos=None):
    """A flor-armadilha: o bulbo do pé, as pétalas carnudas abertas e curvadas para dentro na ponta (as pontas acendem
    de noite), o miolo com o visgo aceso e os insetos grudados."""
    rng = random.Random(sem)
    c = V(c)
    s = escala
    O.bolha(no, c + V((0, 0.55 * s, 0)), (1.25 * s, 0.85 * s, 1.25 * s), PETALA, NADA, sub=3, ruido=0.12,
            sem=sem, achata_base=-0.45 * s)
    for k in range(petalas):
        a = k * math.tau / petalas + rng.uniform(-0.12, 0.12)
        d = V((math.cos(a), 0.0, math.sin(a)))
        b = c + d * 0.7 * s + V((0, 1.0 * s, 0))
        p1 = c + d * 2.0 * s + V((0, 1.7 * s, 0))
        p2 = c + d * 3.1 * s + V((0, 2.3 * s, 0))
        p3 = c + d * 3.5 * s + V((0, 1.9 * s, 0))
        cima = V((0, 1, 0)).cross(d).cross(d) * -1.0
        curva = O.catmull([b, p1, p2, p3], 18)
        O.tubo(no, curva[:15], lambda u: s * (0.45 + 0.75 * math.sin(math.pi * (0.1 + 0.8 * u))), PETALA, NADA,
               lados=12, secao=(0.24, 1.0), cima=cima, ruido=0.04 * s, sem=sem + 10 + k)
        O.tubo(pontas, curva[13:], lambda u: s * 0.6 * (1.0 - 0.85 * u) + 0.02, PONTA[0], PONTA[1], lados=10,
               secao=(0.24, 1.0), cima=cima, ponta=True, sem=sem + 30 + k)
        for j in range(3):  # os espinhos da beira (os dentes da armadilha)
            q = curva[6 + j * 3]
            O.lamina(no, q, q + V((0, 0.5 * s, 0)) + d * 0.2 * s, 0.08 * s, 0.05 * s, PETALA, NADA, lados=4,
                     sem=sem + 60 + k * 3 + j)
    # o miolo: a coluna com a cabeça de visgo
    O.tubo(no, [c + V((0, 0.9 * s, 0)), c + V((0, 1.7 * s, 0))], [0.35 * s, 0.25 * s], PETALA, NADA, lados=10,
           sem=sem + 90)
    for j in range(6):
        a = j * math.tau / 6
        O.bolha(visgo, c + V((math.cos(a) * 0.3 * s, 1.85 * s, math.sin(a) * 0.3 * s)), (0.18 * s,) * 3, VISGO[0],
                VISGO[1], sub=1, ruido=0.1, sem=sem + 91 + j)
    if bichos is not None:
        for j in range(insetos):
            a = rng.uniform(0, math.tau)
            q = c + V((math.cos(a) * 2.2 * s, 1.95 * s, math.sin(a) * 2.2 * s))
            inseto(bichos, q, 0.09 * s, math.degrees(-a) + 90.0, sem + 100 + j, rx=-25.0, rz=rng.uniform(-20, 20))


def f_flor():
    """A flor-armadilha: a grande no meio com os insetos grudados, as quatro menores em volta, as folhas no chão."""
    m = novo(PETALA, QUITINA, TRONCO_F)
    fl = m.parte("Flores", subdiv=1, ruido=0.0, desbaste=0.45)
    pontas = m.parte("Pontas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    visgo = m.parte("Visgo", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    bichos = m.parte("Presos", subdiv=0, ruido=0.0, desbaste=0.5, solido=False)
    flor(fl, pontas, visgo, (0.0, 0.0, 0.0), 1.25, 3501, petalas=8, insetos=3, bichos=bichos)
    for k, (x, z, s) in enumerate(((5.0, -3.0, 0.6), (-4.6, -2.6, 0.5), (3.0, 5.0, 0.42), (-6.0, 4.0, 0.38))):
        flor(fl, pontas, visgo, (x, 0.0, z), s, 3520 + k * 7, petalas=6)
    rng = random.Random(3560)
    for k in range(10):  # as folhas largas no chão, saindo do pé
        a = k * math.tau / 10 + rng.uniform(-0.2, 0.2)
        d = V((math.cos(a), 0.0, math.sin(a)))
        pts = O.catmull([d * 1.2 + V((0, 0.2, 0)), d * 3.0 + V((0, 0.35, 0)), d * 5.0 + V((0, 0.1, 0))], 12)
        O.tubo(fl, pts, lambda u: 0.7 * math.sin(math.pi * (0.1 + 0.85 * u)) + 0.05, TRONCO_F, NADA, lados=8,
               secao=(0.12, 1.0), cima=V((0, 1, 0)), sem=3570 + k)
    m.leitura = V((0.0, 0.0, 5.0))
    m.sonda = (V((3.6, 0.0, 8.6)), 205.0)
    m.tam, m.alto, m.ra = 8.0, 3.6, 11.0
    m.manter = []
    return m


# ================================================================ o alagado


def a_solo():
    """A ilha de rocha firme: a laje baixa em camadas no meio da lama, os blocos soltos em cima, a árvore morta e os
    juncos na beira."""
    m = novo(ROCHA_A, TRONCO_A)
    r = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    tr = m.parte("Arvore", subdiv=1, ruido=0.03, desbaste=0.45)
    jc = m.parte("Juncos", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    C.penedo(r, (0.0, 0.0, 0.0), 7.2, 6.0, 1.5, 4001, ROCHA_A, rumo=15.0, topo=0.5, inclina=0.12)
    C.penedo(r, (-3.0, 1.2, -2.4), 2.6, 2.0, 1.4, 4002, ROCHA_A, rumo=-20.0, topo=0.4)
    rng = random.Random(4003)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(2.0, 5.0)
        s = rng.uniform(0.5, 0.9)
        O.bolha(r, (math.cos(a) * d, 1.5, math.sin(a) * d), (s * 1.3, s * 0.7, s), ROCHA_A, NADA, sub=3, ruido=0.25,
                sem=4010 + k, achata_base=-s * 0.3)
    arvore(tr, tr, (-2.6, 1.3, -2.0), 6.0, 0.45, 4020, TRONCO_A, TRONCO_A, raizes=5, galhos=4, copa=False, torto=0.1,
           quebrada=True)
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.25, 0.25)
        d = rng.uniform(7.2, 8.6)
        juncos(jc, (math.cos(a) * d, 0.0, math.sin(a) * d), 14, 1.2, 1.6, 4030 + k * 20)
    AA.pedras(r, (0.0, 0.0, 0.0), 8.0, 13.0, 12, 0.7, 4200, pele=ROCHA_A)
    m.leitura = V((0.0, 1.5, 0.0))
    m.sonda = (V((3.0, 0.0, 10.0)), 205.0)
    m.tam, m.alto, m.ra = 10.0, 2.0, 16.0
    m.manter = []
    return m


def a_agua():
    """A fonte limpa: a borda de pedra em roda, a água clara brotando no meio (o borbulhão acende de noite), as
    pedras de passar até ela, os juncos e as pedras da água parada."""
    m = novo(ROCHA_A)
    r = m.parte("Pedra", subdiv=1, ruido=0.05, desbaste=0.45)
    luz = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    jc = m.parte("Juncos", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    AA.torno(r, (0.0, 0.0, 0.0), [(3.6, -0.4), (3.1, 0.2), (2.8, 0.36), (2.55, 0.25), (2.45, -0.2)], ROCHA_A, 4101,
             lados=48, forma=0.2, camadas=AA.estratos(4102, 0.12, 0.06), tampa=False)
    C.disco(luz, (0.0, 0.0, 0.0), 2.55, AGUA_A[0], AGUA_A[1], y=0.1, sem=1, torto=0.08)
    O.bolha(luz, (0.0, 0.1, 0.0), (0.9, 0.32, 0.9), ONDA_A[0], ONDA_A[1], sub=2, ruido=0.15, sem=4103,
            achata_base=0.0)
    for k, rr in enumerate((1.4, 2.0)):  # as marolas da água que brota
        pts = [V((math.cos(j * math.tau / 32) * rr, 0.13, math.sin(j * math.tau / 32) * rr)) for j in range(33)]
        O.tubo(luz, pts, [0.04] * 33, ONDA_A[0], ONDA_A[1], lados=4, sem=4104 + k)
    rng = random.Random(4110)
    for k in range(5):  # as pedras de passar
        q = V((0.3 * math.sin(k * 1.3), 0.0, 4.4 + k * 1.9))
        s = rng.uniform(0.75, 0.95)
        O.bolha(r, q, (s, 0.4, s * 0.85), ROCHA_A, NADA, sub=3, ruido=0.2, sem=4111 + k, achata_base=-0.2,
                rot=gira(ry=rng.uniform(0, 360)))
    for k in range(8):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5.5, 11.0)
        s = rng.uniform(0.6, 1.4)
        O.bolha(r, (math.cos(a) * d, 0.0, math.sin(a) * d), (s * 1.3, s * 0.6, s), ROCHA_A, NADA, sub=3, ruido=0.25,
                sem=4120 + k, achata_base=-s * 0.3)
    for k in range(7):
        a = k * math.tau / 7 + 0.4
        d = rng.uniform(4.5, 7.0)
        juncos(jc, (math.cos(a) * d, 0.0, math.sin(a) * d), 12, 1.0, 1.5, 4140 + k * 20)
    m.leitura = V((0.0, 0.0, 3.8))
    m.sonda = (V((2.6, 0.0, 9.0)), 200.0)
    m.tam, m.alto, m.ra = 9.0, 1.0, 13.0
    m.manter = []
    return m


def a_ossada():
    """O nadador: o crânio chato e largo na lama, a fileira de dentes, a espinha em curva pela água com os arcos das
    costas saindo dela, e as nadadeiras de ossos abertas dos dois lados."""
    m = novo(OSSO_L)
    o = m.parte("Ossos", subdiv=1, ruido=0.02, desbaste=0.45)
    cab = O.no("_c")
    O.bolha(cab, (0.0, 0.35, 0.0), (2.2, 0.6, 2.8), OSSO_L, NADA, sub=4, ruido=0.1, sem=4201, achata_base=-0.2)
    O.bolha(cab, (0.0, 0.2, 2.2), (1.8, 0.35, 1.4), OSSO_L, NADA, sub=3, ruido=0.1, sem=4202, achata_base=-0.15)
    for s in (-1, 1):
        MA.buraco(cab, (s * 1.3, 2.0, 0.2), (s * 1.0, 0.3, 0.2), 0.7, 0.55, 0.35, OSSO_L, "#2a1a12", "#2a1a12",
                  4203 + s, beira=0.5)
    for j in range(13):  # os dentes da beira da boca
        a = R(-70.0 + j * 140.0 / 12)
        b = V((math.sin(a) * 1.7, 0.25, 2.4 + math.cos(a) * 1.2))
        O.lamina(cab, b, b + V((math.sin(a) * 0.3, -0.25, math.cos(a) * 0.5)), 0.16, 0.1, OSSO_L, NADA, lados=4,
                 sem=4210 + j)
    O.juntar(o, cab, Matrix.Translation(V((7.5, 0.0, -2.6))) @ gira(ry=119.0 + 180.0) @ gira(rz=6.0))
    pts = [V((6.0, 0.2, -1.6)), V((3.5, 0.3, 0.2)), V((0.0, 0.2, 1.4)), V((-3.6, 0.1, 1.0)), V((-7.0, 0.0, -1.0)),
           V((-10.0, -0.1, -4.0)), V((-12.4, -0.2, -7.6))]
    curva = O.catmull(pts, 60)
    o2 = O.no("_e")
    AA.espinha(o2, [(p.x, p.y + 0.4 * math.sin(i * 0.9), p.z) for i, p in enumerate(pts)], 0.26, 4220, corte=-0.05)
    for k in range(14):  # os arcos das costas saindo da água
        i = 4 + k * 4
        if i >= len(curva) - 1:
            break
        e = curva[i + 1] - curva[i - 1]
        AA.anel_costela(o2, curva[i] + V((0, -0.45, 0)), e, 1.25 + 0.35 * math.sin(k * 0.45), 0.13, 4230 + k,
                        de=-95.0, ate=95.0, corte=-0.05)
    trocar_pele(o2, AA.PELE_O, OSSO_L)
    O.juntar(o, o2)
    for s in (-1, 1):  # as nadadeiras: os raios de osso em leque, deitados na água
        b = curva[10]
        e = (curva[11] - curva[9]).normalized()
        lado = e.cross(V((0, 1, 0))).normalized() * s
        for j in range(6):
            ang = -0.6 + j * 0.24
            d = (lado * math.cos(ang) - e * math.sin(ang)).normalized()
            q = b + d * (2.6 + 0.4 * math.sin(j)) + V((0, 0.05, 0))
            O.tubo(o, O.catmull([b + lado * 0.5 + V((0, 0.15, 0)), b.lerp(q, 0.5) + V((0, 0.25, 0)), q], 10),
                   lambda u: 0.11 * (1.0 - 0.7 * u) + 0.02, OSSO_L, NADA, lados=7, ponta=True, sem=4260 + j + s * 10)
    m.leitura = V((-1.0, 0.0, 4.2))
    m.sonda = (V((2.0, 0.0, 8.6)), 205.0)
    m.fora = (0.2, 1.0)
    m.tam, m.alto, m.ra = 12.0, 2.2, 14.0
    m.manter = []
    return m


def a_ambar():
    """A árvore de raízes altas (as escoras saindo do tronco a 3 m e arqueando até a lama), o âmbar pingando dela na
    poça grossa embaixo, os insetos presos e as gotas nas raízes."""
    m = novo(TRONCO_A, COPA_A, QUITINA)
    tr = m.parte("Arvore", subdiv=1, ruido=0.03, desbaste=0.45)
    cp = m.parte("Copa", subdiv=1, ruido=0.0, desbaste=0.4, solido=False)
    bichos = m.parte("Presos", subdiv=0, ruido=0.0, desbaste=0.5, solido=False)
    amb = m.parte("Ambar", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    curva = arvore(tr, cp, (0.0, 0.0, -0.6), 9.0, 0.75, 4301, TRONCO_A, COPA_A, raizes=10, galhos=5, raiz_alta=2.8,
                   raiz_longe=1.15)
    rng = random.Random(4302)
    for k, (f, a) in enumerate(((0.4, 1.6), (0.52, 0.4), (0.46, 3.2))):
        rr = 0.75 * (1.0 - 0.62 * f) * 1.03
        p, _ = no_tronco(curva, f, rr, a)
        O.bolha(amb, p, (0.25, 0.5, 0.25), AMBAR[0], AMBAR[1], sub=2, ruido=0.2, sem=4310 + k,
                rot=gira(ry=-math.degrees(a)))
        for j in range(3):
            aa = a + rng.uniform(-0.3, 0.3)
            q, _ = no_tronco(curva, f, rr, aa)
            ff = max(0.05, f - rng.uniform(0.1, 0.25))
            q2, _ = no_tronco(curva, ff, 0.75 * (1.0 - 0.62 * ff) * 1.05, aa)
            pinga(amb, q, q2, rng.uniform(0.05, 0.08), AMBAR, 4320 + k * 3 + j)
        # o fio que cai do galho na poça
        pinga(amb, p + V((0, -0.2, 0)) + V((math.cos(a), 0, math.sin(a))) * 0.3,
              V((p.x + math.cos(a) * 0.4, 0.3, p.z + math.sin(a) * 0.4)), 0.035, AMBAR, 4340 + k)
    C.disco(amb, (0.0, 0.0, 0.4), 4.3, AMBAR2[0], AMBAR2[1], y=0.05, sem=6, torto=0.18)
    C.disco(amb, (0.2, 0.0, 0.6), 2.9, AMBAR[0], AMBAR[1], y=0.07, sem=7, torto=0.22)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(1.2, 3.6)
        inseto(bichos, (math.cos(a) * d, -0.05, 0.4 + math.sin(a) * d), rng.uniform(0.08, 0.13), rng.uniform(0, 360),
               4350 + k, rx=rng.uniform(-20, 20), rz=rng.uniform(-35, 35))
    m.leitura = V((0.0, 0.0, 5.6))
    m.sonda = (V((3.4, 0.0, 9.4)), 205.0)
    m.tam, m.alto, m.ra = 9.0, 7.0, 12.0
    m.manter = []
    return m


def veias(no, c, raios, rot, n, sem):
    """As veias do ovo: os fios que descem da ponta pela casca, tortos, com os ramos."""
    rng = random.Random(sem)
    for k in range(n):
        fi = k * math.tau / n + rng.uniform(-0.3, 0.3)
        pts = []
        for j in range(16):
            th = 0.18 + j * 0.05 * math.pi
            if th > 0.82 * math.pi:
                break
            f2 = fi + 0.35 * noise.noise(V((k * 1.3, j * 0.25, sem * 0.1)))
            d = V((math.sin(th) * math.cos(f2) * raios[0], math.cos(th) * raios[1], math.sin(th) * math.sin(f2) *
                   raios[2])) * 1.015
            pts.append(V(c) + rot @ d)
        O.tubo(no, O.catmull(pts, 30), lambda u: 0.11 * (1.0 - 0.5 * u), VEIA[0], VEIA[1], lados=6, sem=sem + k)


def a_ovo():
    """O ovo gigante boiando meio torto, as veias que acendem de noite, os ovos menores em volta e o limo."""
    m = novo(OVO, ROCHA_A)
    ov = m.parte("Ovos", subdiv=1, ruido=0.01, desbaste=0.45)
    luz = m.parte("Veias", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    jc = m.parte("Juncos", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    rot = Matrix.Rotation(R(16.0), 3, "X") @ Matrix.Rotation(R(-10.0), 3, "Z")
    c = V((0.0, 1.5, 0.0))
    O.bolha(ov, c, (2.3, 3.1, 2.3), OVO, NADA, sub=5, ruido=0.03, sem=4401, rot=rot.to_4x4())
    veias(luz, c, (2.3, 3.1, 2.3), rot, 7, 4402)
    rng = random.Random(4403)
    for k in range(7):
        a = k * math.tau / 7 + rng.uniform(-0.3, 0.3)
        d = rng.uniform(4.2, 7.0)
        s = rng.uniform(0.5, 0.95)
        q = V((math.cos(a) * d, s * 0.35, math.sin(a) * d))
        rr = Matrix.Rotation(R(rng.uniform(-40, 40)), 3, "X") @ Matrix.Rotation(R(rng.uniform(-40, 40)), 3, "Z")
        O.bolha(ov, q, (s, s * 1.35, s), OVO, NADA, sub=3, ruido=0.03, sem=4410 + k, rot=rr.to_4x4())
        if k % 2 == 0:
            veias(luz, q, (s, s * 1.35, s), rr, 3, 4420 + k * 5)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(8.0, 11.0)
        juncos(jc, (math.cos(a) * d, 0.0, math.sin(a) * d), 12, 1.0, 1.4, 4440 + k * 20)
    m.leitura = V((0.0, 0.0, 4.6))
    m.sonda = (V((3.2, 0.0, 8.6)), 205.0)
    m.tam, m.alto, m.ra = 8.0, 4.6, 12.0
    m.manter = []
    return m


TIPOS = {
    "gelo": {"energia": g_energia, "agua": g_agua, "ossada": g_ossada, "preso": g_preso, "cascata": g_cascata},
    "floresta": {"perigo": f_perigo, "agua": f_agua, "ossada": f_ossada, "resina": f_resina, "flor": f_flor},
    "alagado": {"solo": a_solo, "agua": a_agua, "ossada": a_ossada, "ambar": a_ambar, "ovo": a_ovo},
}


def modelo(tipo, bioma):
    return TIPOS[bioma][tipo]()
