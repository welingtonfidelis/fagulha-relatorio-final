#!/usr/bin/env python3
"""Os lugares comuns em alta (relatório §241): as perguntas e os achados que todo planeta tem, refeitos pelo kit dos
marcos em alta (tools/kit_alta.py), com a rocha do bioma (a pele `ROCHA`). Ele deixou a escolha comigo (2026-12-10:
"pode decidir por si mesmo"), então cada lugar tem um caminho só:

- o ar: a chaminé de enxofre, de 8,5 m, com a crosta amarela na boca e as três bocas pequenas em volta;
- o solo: o tufo de fungos gigantes, com as lamelas que acendem de noite, e os miúdos em roda;
- a energia: as colunas de basalto em volta da boca de magma, as lajes levantadas pela fissura;
- o abrigo: a laje de pedra caída sobre dois rochedos, com o fundo fechado (no deserto o abrigo é o arco, dele);
- o perigo: o ninho de barro com as tocas que acendem vermelhas de noite, os espinhos e os ovos vivos no pé;
- o cristal: o rochedo rachado e o feixe de prismas roxos, e os cristais menores pelo veio;
- a pedra marcada: a lâmina com os sinais e o círculo de pedras menores, umas tombadas.

As posições do que fica do lugar antigo (as manchas do chão, o gás e a fumaça) são as mesmas da folha antiga
(tools/rascunhos_lugares.py), para casar.

O tools/achados_alta.py chama `modelo(tipo, bioma)`.
"""
import math
import random

import bmesh
from mathutils import Matrix, Vector, noise

import achados_alta as AA
import kit_alta as KA
import kit_organico as O
import marcos_alta as MA

V = Vector
R = math.radians
gira = KA.gira
NADA = MA.KA_NADA

ROCHA = {"deserto": "alto_arenito", "gelo": "alto_rocha_gelo", "floresta": "alto_rocha_floresta",
         "alagado": "alto_rocha_alagado"}
for _p in ROCHA.values():
    O.material(_p)
ENXOFRE = O.material("alto_enxofre")
BASALTO = O.material("alto_basalto")
NINHO = O.material("alto_ninho")
CHAPEU = O.material("alto_chapeu")
CHAPEU2 = O.material("alto_chapeu2")
PE_FUNGO = O.material("alto_pe_fungo")
OSSO = O.material("alto_osso")
PEDRA = O.material("alto_pedra")

BOCA = O.material("noite_5a2310", "#ff7a30")  # (a garganta das chaminés: escura de dia, brasa de noite)
BOCA_FN = O.cor_fn("#5a2310", 0.9)
MAGMA = O.material("luz_ff6a2a")
MAGMA_FN = O.cor_fn("#ff6a2a", 0.4)
MAGMA2 = O.material("luz_ffb347")
MAGMA2_FN = O.cor_fn("#ffb347", 0.4)
TOCA = O.material("noite_2c1712", "#d9563a")
TOCA_FN = O.cor_fn("#2c1712", 0.95)
OVO_VIVO = O.material("luz_d0382c")
LAMELA = O.material("noite_3d3040", "#d595ff")  # (as lamelas dos chapéus roxos; as dos verdes, a outra cor)
LAMELA2 = O.material("noite_3d3041", "#a9ff7c")
CRISTAL = O.material("noite_9c6ce8", "#b98cff")
CRISTAL2 = O.material("noite_7c52c9", "#a274f5")


# ================================================================ as máscaras


def masc_rocha(co, nr):
    """A rocha dos biomas: R a outra rocha em manchas; G a neve, o musgo ou o limo em cima e nas juntas; A o pé."""
    n = noise.fractal(co * 0.12 + V((3.0, 1.0, 7.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(-0.15, 0.35, n)))
    cima = 0.9 * O.suave(0.45, 0.85, nr.y) * O.suave(-0.25, 0.2, noise.fractal(co * 0.4, 0.6, 2.0, 2) + 0.1)
    escorre = 0.4 * O.suave(0.3, 0.65, noise.noise(V((co.x * 1.5, co.y * 0.15, co.z * 1.5))))
    pe = 1.0 - O.suave(-0.4, 0.45, co.y)
    return (r, min(1.0, max(cima, escorre * O.suave(4.0, 0.5, co.y))), pe)


BOCAS = []  # [(x, y, z, raio)]: onde o enxofre assenta (as bocas da chaminé do ar)


def masc_enxofre(co, nr):
    n = noise.fractal(co * 0.2 + V((1.0, 8.0, 3.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(-0.2, 0.3, n) + 0.3 * O.suave(0.5, 0.0, abs(math.sin(co.y * 2.2 + n)))))
    g = 0.0
    for x, y, z, rr in BOCAS:
        d = (co - V((x, y, z))).length
        g = max(g, O.suave(rr * 2.2, rr * 0.6, d))
    # o enxofre que escorre da boca em fios e assenta nos degraus
    fio = O.suave(0.2, 0.55, noise.noise(V((co.x * 2.4, co.y * 0.2, co.z * 2.4)) + V((4.0, 0, 0))))
    g = max(g, 0.8 * fio * O.suave(2.5, 7.0, co.y))
    g = max(g, 0.5 * O.suave(0.7, 0.95, nr.y) * O.suave(-0.1, 0.3, noise.noise(co * 0.7)))
    pe = 1.0 - O.suave(-0.4, 0.45, co.y)
    return (r, min(1.0, g * O.suave(-0.3, 0.25, n + 0.2)), pe)


def masc_basalto(co, nr):
    n = noise.fractal(co * 0.3 + V((5.0, 2.0, 2.0)), 0.6, 2.0, 3)
    r = O.suave(-0.2, 0.35, n)
    cinza = 0.85 * O.suave(0.6, 0.95, nr.y) * O.suave(-0.3, 0.2, noise.noise(co * 0.6) + 0.15)
    pe = 1.0 - O.suave(-0.3, 0.4, co.y)
    return (r, cinza, pe)


def masc_ninho(co, nr):
    n = noise.fractal(co * 0.25 + V((7.0, 3.0, 1.0)), 0.6, 2.0, 3)
    r = O.suave(-0.15, 0.35, n)
    camadas = O.suave(0.3, 0.7, abs(math.sin(co.y * 3.1 + n * 1.5)))
    pe = 1.0 - O.suave(-0.3, 0.6, co.y)
    return (max(r, 0.4 * camadas), 0.6 * O.suave(0.5, 0.9, nr.y), pe)


def masc_chapeu(co, nr):
    """R as pintas; G as lamelas (a face de baixo) e a borda; A nada (o chapéu não toca o chão)."""
    pinta = O.suave(0.25, 0.4, noise.noise(co * 1.6 + V((2.0, 0.0, 5.0))))
    baixo = O.suave(-0.1, -0.5, nr.y)
    return (pinta, baixo, 0.0)


def masc_pe_fungo(co, nr):
    r = O.suave(-0.1, 0.3, noise.noise(V((co.x * 3.0, co.y * 0.4, co.z * 3.0))))
    musgo = 0.8 * O.suave(1.0, 0.1, co.y) * O.suave(-0.2, 0.2, noise.noise(co * 1.2) + 0.1)
    pe = 1.0 - O.suave(-0.25, 0.25, co.y)
    return (r, musgo, pe)


def masc_pedra_seca(co, nr):
    """A pedra dos sinais sem o limo (o deserto, o gelo): a outra pedra em manchas e o pó por cima."""
    r, _, pe = MA._masc_pedra(co, nr)
    return (r, 0.0, pe)


MASCARAS = {ENXOFRE: masc_enxofre, BASALTO: masc_basalto, NINHO: masc_ninho, CHAPEU: masc_chapeu,
            CHAPEU2: masc_chapeu, PE_FUNGO: masc_pe_fungo, OSSO: AA._masc_osso, PEDRA: MA._masc_pedra}


def novo(bioma, *peles):
    m = KA.Marco()
    for p in peles:
        if p == AA.PELE_A:
            m.mascara[p] = AA._masc_arenito
        elif p in ROCHA.values():
            m.mascara[p] = masc_rocha
        else:
            m.mascara[p] = MASCARAS[p]
    return m


def rocha_de(bioma):
    return ROCHA[bioma]


def raio_em(perfil, y):
    """O raio do perfil [(raio, y)] na altura `y` (de baixo para cima até o topo)."""
    for (r0, y0), (r1, y1) in zip(perfil, perfil[1:]):
        if y0 <= y <= y1 and y1 > y0:
            return r0 + (r1 - r0) * (y - y0) / (y1 - y0)
    return perfil[-1][0]


def penedo(no, c, rx, rz, h, sem, pele, rumo=0.0, topo=0.6, inclina=0.08):
    """O rochedo do bioma: no deserto, a mesa de arenito em camadas; nos outros, a mesma forma, de camadas mais
    finas e quina mais gasta (a rocha dura escura)."""
    if pele == AA.PELE_A:
        AA.rochedo(no, c, rx, rz, h, sem, rumo=rumo, topo=topo, inclina=inclina)
    else:
        AA.rochedo(no, c, rx, rz, h, sem, pele=pele, passo=0.45, forca=0.16, rumo=rumo, topo=max(topo, 0.7),
                   inclina=inclina, sulcos=0.3, forma=0.12)


def disco(no, c, raio, mat, fn, y=0.03, lados=24, torto=0.15, sem=0):
    t = bmesh.new()
    vs = []
    for k in range(lados):
        a = k * math.tau / lados
        r = raio * (1.0 + torto * noise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, sem * 0.31))))
        vs.append(t.verts.new(V((c[0] + math.cos(a) * r, c[1] + y, c[2] + math.sin(a) * r))))
    meio = t.verts.new(V((c[0], c[1] + y, c[2])))
    for k in range(lados):
        t.faces.new((meio, vs[(k + 1) % lados], vs[k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth=True)


def prisma(no, base, topo, raio, mat, fn, lados=6, ponta=0.35, sem=0, corte=None):
    """O prisma de cristal (ou a coluna de basalto, com `ponta` 0 e o topo cortado torto por `corte`): a seção de
    `lados` lados um pouco irregular, chapada; o bico ocupa `ponta` do comprimento."""
    rng = random.Random(sem)
    base, topo = V(base), V(topo)
    eixo = (topo - base)
    comp = eixo.length
    eixo.normalize()
    lado = eixo.cross(V((0, 1, 0))) if abs(eixo.y) < 0.95 else eixo.cross(V((1, 0, 0)))
    lado.normalize()
    lado2 = eixo.cross(lado)
    rs = [raio * rng.uniform(0.85, 1.12) for _ in range(lados)]
    fase = rng.uniform(0, math.tau)
    t = bmesh.new()

    def anel(centro, f):
        return [t.verts.new(centro + (lado * math.cos(fase + k * math.tau / lados) +
                                      lado2 * math.sin(fase + k * math.tau / lados)) * rs[k] * f)
                for k in range(lados)]
    a0 = anel(base, 1.0)
    a1 = anel(base + eixo * comp * (1.0 - ponta), 0.94)
    if corte:  # (o topo quebrado torto da coluna: os vértices de cima sobem ou descem pelo plano)
        n = V(corte)
        for v in a1:
            d = v.co - (base + eixo * comp)
            v.co += eixo * (d.dot(n) * 0.35)
    for k in range(lados):
        k2 = (k + 1) % lados
        t.faces.new((a0[k], a0[k2], a1[k2], a1[k]))
    t.faces.new(list(reversed(a0)))
    if ponta > 0.0:
        bico = t.verts.new(topo + lado * rng.uniform(-0.1, 0.1) * raio)
        for k in range(lados):
            t.faces.new((a1[k], a1[(k + 1) % lados], bico))
    else:
        t.faces.new(a1)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth=False)


def degrade(c0, c1, y0, y1, aspero=0.3):
    """A cor do cristal: escura no pé, clara no bico."""
    a, b = O.rgb(c0), O.rgb(c1)

    def fn(co, nr):
        t = O.suave(y0, y1, co.y)
        return (*O.mistura(a, b, t), aspero)
    return fn


# ================================================================ o ar


def ar(bioma):
    """A chaminé de enxofre: 8,5 m de rocha empilhada pelo gás, que afina e abre de novo na boca, a crosta amarela
    em volta da boca e escorrendo pelos degraus; as três bocas pequenas onde o gás da folha antiga sai."""
    rocha = rocha_de(bioma)
    m = novo(bioma, ENXOFRE, rocha)
    ch = m.parte("Chamine", subdiv=1, ruido=0.05, desbaste=0.45)
    pedr = m.parte("Pedras", subdiv=1, ruido=0.05, desbaste=0.45)
    boca = m.parte("Boca", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    BOCAS.clear()
    perfil = [(4.4, -0.5), (3.7, 0.25), (3.2, 1.1), (2.8, 2.2), (2.45, 3.5), (2.1, 4.8), (1.8, 6.0), (1.6, 7.0),
              (1.62, 7.7), (1.85, 8.25), (1.72, 8.55), (1.3, 8.5), (1.05, 8.1), (0.95, 7.6)]
    AA.torno(ch, (0.0, 0.0, 0.0), perfil, ENXOFRE, 501, lados=64, camadas=AA.estratos(502, 0.42, 0.18), forma=0.24)
    disco(boca, (0.0, 7.62, 0.0), 1.05, BOCA, BOCA_FN, y=0.0, sem=1)
    BOCAS.append((0.0, 8.4, 0.0, 2.0))
    rng = random.Random(503)
    for k in range(9):  # as crostas: os caroços que o gás foi depositando pelos lados
        a = rng.uniform(0, math.tau)
        y = rng.uniform(1.0, 7.0)
        r = 3.6 - 0.3 * y
        s = rng.uniform(0.35, 0.75)
        O.bolha(ch, (math.cos(a) * r * 0.92, y, math.sin(a) * r * 0.92), (s * 1.4, s * 0.6, s), ENXOFRE, NADA, sub=2,
                ruido=0.3, sem=510 + k, rot=gira(ry=-math.degrees(a)))
    # uma boca do lado, no meio da chaminé (sai um pouco de gás por ela, a mancha amarela)
    for k, (a, y) in enumerate(((R(35.0), 4.2), (R(200.0), 2.6))):
        r = 3.6 - 0.3 * y
        c = V((math.cos(a) * r * 0.9, y, math.sin(a) * r * 0.9))
        o = O.no("_b")
        AA.torno(o, (0.0, 0.0, 0.0), [(0.75, -0.6), (0.62, 0.0), (0.5, 0.45), (0.38, 0.55), (0.28, 0.35)], ENXOFRE,
                 520 + k, lados=20, forma=0.2)
        O.juntar(ch, o, Matrix.Translation(c) @ gira(ry=-math.degrees(a) + 90.0) @ gira(rx=70.0))
        BOCAS.append((c.x, c.y, c.z, 0.7))
    # as três bocas pequenas da folha antiga (o gás delas fica no lugar)
    for k, (x, z) in enumerate(((-9.0, 4.0), (7.0, -9.0), (10.0, 6.0))):
        AA.torno(ch, (x, 0.0, z), [(1.5, -0.4), (1.15, 0.4), (0.85, 1.05), (0.7, 1.42), (0.45, 1.38), (0.35, 1.05)],
                 ENXOFRE, 530 + k, lados=28, forma=0.22)
        disco(boca, (x, 1.06, z), 0.36, BOCA, BOCA_FN, y=0.0, sem=k)
        BOCAS.append((x, 1.35, z, 0.9))
    for k in range(6):  # as pedras caídas do pé
        a = k * math.tau / 6 + rng.uniform(-0.3, 0.3)
        d = rng.uniform(4.2, 6.0)
        s = rng.uniform(0.6, 1.1)
        O.bolha(pedr, (math.cos(a) * d, 0.0, math.sin(a) * d), (s * 1.4, s * 0.55, s), ENXOFRE, NADA, sub=2, ruido=0.45,
                sem=540 + k, achata_base=-s * 0.2, rot=gira(ry=rng.uniform(0, 360), rz=rng.uniform(-15, 15)))
    AA.pedras(pedr, (0.0, 0.0, 0.0), 6.0, 12.0, 12, 0.5, 550, pele=ENXOFRE, alto=0.45)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((3.5, 0.0, 9.0)), 200.0)
    m.tam, m.alto, m.ra = 12.0, 8.6, 15.0
    m.manter = ["noite", "nuvem"]
    return m


# ================================================================ o solo


def cogumelo(cap, lam, pe, c, h, rc, inc, rumo, sem, pele_cap, lamela, lados=24):
    """Um fungo: o pé curvo e fibroso (mais grosso no pé, com o anel), o chapéu em domo com a aba e as lamelas por
    baixo (a face que acende de noite)."""
    rng = random.Random(sem)
    c = V(c)
    d = V((math.sin(R(rumo)), 0.0, math.cos(R(rumo))))
    topo = c + V((0.0, h, 0.0)) + d * math.sin(R(inc)) * h * 0.45
    meio = c + V((0.0, h * 0.5, 0.0)) + d * math.sin(R(inc)) * h * 0.08
    r0 = max(0.12, rc * 0.22)
    pts = O.catmull([c - V((0, 0.4, 0)), c + V((0, 0.2, 0)), meio, topo], 14)
    O.tubo(pe, pts, lambda u: r0 * (1.45 - 0.55 * u + 0.35 * math.exp(-((u - 0.05) / 0.1) ** 2)
                                    + 0.12 * math.exp(-((u - 0.82) / 0.04) ** 2)),
           PE_FUNGO, NADA, lados=max(8, lados // 2), ruido=r0 * 0.15, ruido_escala=2.5 / r0, sem=sem)
    # o chapéu, montado na origem e posto no topo inclinado
    o = O.no("_c")
    perfil = [(rc * 0.97, 0.02), (rc * 1.04, rc * 0.12), (rc * 1.0, rc * 0.24), (rc * 0.86, rc * 0.4),
              (rc * 0.62, rc * 0.53), (rc * 0.32, rc * 0.6), (rc * 0.03, rc * 0.62)]
    AA.torno(o, (0.0, 0.0, 0.0), perfil, pele_cap, sem + 1, lados=lados, forma=0.06)
    g = O.no("_l")
    t = bmesh.new()
    nl = lados * 2
    fora = [t.verts.new(V((math.cos(k * math.tau / nl) * rc * 0.97, 0.02 + (0.03 * rc if k % 2 else 0.0),
                           math.sin(k * math.tau / nl) * rc * 0.97))) for k in range(nl)]
    dentro = [t.verts.new(V((math.cos(k * math.tau / nl) * r0 * 1.1, -0.06 * rc,
                             math.sin(k * math.tau / nl) * r0 * 1.1))) for k in range(nl)]
    for k in range(nl):
        k2 = (k + 1) % nl
        t.faces.new((dentro[k], dentro[k2], fora[k2], fora[k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) > 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(g, t, lamela, O.cor_fn("#3d3040", 0.9), smooth=False)
    mat = Matrix.Translation(topo) @ gira(ry=rumo) @ gira(rx=inc * 0.7) @ gira(ry=rng.uniform(0, 360))
    O.juntar(cap, o, mat)
    O.juntar(lam, g, mat)


def solo(bioma):
    """O tufo de fungos gigantes no tapete (o tapete é o chão da folha antiga): seis grandes, os pés tortos para
    fora, e os miúdos em roda; de noite as lamelas acendem, roxas e verdes."""
    m = novo(bioma, CHAPEU, CHAPEU2, PE_FUNGO, rocha_de(bioma))
    cap = m.parte("Chapeus", subdiv=1, ruido=0.03, desbaste=0.45)
    pe = m.parte("Pes", subdiv=1, ruido=0.02, desbaste=0.45)
    lam = m.parte("Lamelas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    mi = m.parte("Miudos", subdiv=0, ruido=0.0, desbaste=0.6)
    grandes = (((0.0, 0, 0.0), 6.2, 2.7, 0, 0), ((2.6, 0, 1.4), 4.2, 1.8, -14, 60), ((-2.2, 0, 1.8), 3.4, 1.5, 16, -50),
               ((-1.0, 0, -2.6), 4.8, 2.0, 12, 200), ((2.0, 0, -2.2), 2.6, 1.1, -18, 140),
               ((3.8, 0, -0.4), 1.8, 0.8, 10, 100))
    for k, (c, h, rc, inc, rumo) in enumerate(grandes):
        roxo = k % 2 == 0
        cogumelo(cap, lam, pe, c, h, rc, inc, rumo, 600 + k * 3, CHAPEU if roxo else CHAPEU2,
                 LAMELA if roxo else LAMELA2)
    rng = random.Random(14)
    for k in range(18):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5.0, 13.0)
        h = rng.uniform(0.5, 1.4)
        roxo = rng.random() < 0.5
        cogumelo(mi, lam, mi, (math.cos(a) * d, 0.0, math.sin(a) * d), h, h * 0.45, rng.uniform(-15, 15),
                 rng.uniform(0, 360), 650 + k * 3, CHAPEU if roxo else CHAPEU2, LAMELA if roxo else LAMELA2, lados=12)
    AA.pedras(mi, (0.0, 0.0, 0.0), 4.0, 11.0, 8, 0.55, 700, pele=rocha_de(bioma))
    m.leitura = V((0.0, 0.0, 4.2))
    m.sonda = (V((3.0, 0.0, 9.0)), 200.0)
    m.tam, m.alto, m.ra = 10.0, 6.5, 15.0
    m.manter = []
    return m


# ================================================================ a energia


def coluna(no, c, h, r, sem, inclina=0.0, rumo=0.0):
    rng = random.Random(sem)
    a = R(rumo)
    topo = V(c) + V((math.cos(a) * inclina * h, h, math.sin(a) * inclina * h))
    corte = (rng.uniform(-1, 1), 0.0, rng.uniform(-1, 1))
    prisma(no, V(c) - V((0, 0.5, 0)), topo, r, BASALTO, NADA, ponta=0.0, sem=sem, corte=corte)


def energia(bioma):
    """A boca de magma no meio de um feixe de colunas de basalto (as mais altas em volta da boca, descendo para
    fora), as lajes levantadas dos dois lados da fissura e as bocas pequenas; o magma da fissura é o do chão."""
    m = novo(bioma, BASALTO, rocha_de(bioma))
    col = m.parte("Colunas", subdiv=0, ruido=0.0, desbaste=1.0)
    lajes = m.parte("Lajes", subdiv=1, ruido=0.05, desbaste=0.45)
    luz = m.parte("Magma", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(801)
    passo = 1.0
    for i in range(-4, 5):
        for j in range(-4, 5):
            x = (i + 0.5 * (j % 2)) * passo
            z = j * passo * 0.866
            d = math.hypot(x, z)
            if d < 0.75 or d > 3.4:
                continue
            h = 3.3 * (1.0 - O.suave(0.9, 3.6, d)) + 0.35 + rng.uniform(-0.5, 0.4)
            a = math.degrees(math.atan2(z, x))
            coluna(col, (x, 0.0, z), max(0.3, h), passo * 0.46, 810 + i * 17 + j, inclina=0.06 * d / 3.4, rumo=a)
    # o colar de dentro, quebrado, e o magma lá dentro
    disco(luz, (0.0, 2.2, 0.0), 0.9, MAGMA, MAGMA_FN, y=0.0, sem=2)
    disco(luz, (0.0, 2.25, 0.0), 0.45, MAGMA2, MAGMA2_FN, y=0.0, sem=3)
    for k in range(8):
        a = k * math.tau / 8 + rng.uniform(-0.2, 0.2)
        r = 0.55
        coluna(col, (math.cos(a) * r, 0.0, math.sin(a) * r), rng.uniform(1.6, 2.3), 0.28, 880 + k,
               inclina=0.08, rumo=math.degrees(a))
    # as lajes pela fissura (a mesma da folha antiga), levantadas e inclinadas para fora
    fis = [(-17.0, 0, -7.0), (-8.0, 0, -2.6), (0.0, 0, 0.0), (8.0, 0, 3.6), (16.0, 0, 5.2)]
    for i in range(len(fis) - 1):
        a, b = V(fis[i]), V(fis[i + 1])
        d = b - a
        nrm = V((-d.z, 0.0, d.x)).normalized()
        rumo = math.degrees(math.atan2(d.x, d.z))
        for t in (0.15, 0.4, 0.65, 0.9):
            p = a.lerp(b, t)
            dist = p.length
            if dist < 3.8:
                continue
            for s in (-1, 1):
                w = rng.uniform(1.2, 1.9) * (1.25 if dist < 8 else 1.0)
                c = p + nrm * s * rng.uniform(1.4, 2.1) + V((0, w * 0.26, 0))
                O.laje(lajes, c, w, 0.45, BASALTO, NADA, lados=5, sem=900 + i * 9 + int(t * 10) + s,
                       rot=gira(ry=-rumo + rng.uniform(-20, 20)) @ gira(rz=s * rng.uniform(18, 34)), torto=0.45)
    for k, (x, z) in enumerate(((-11.0, -4.5), (5.0, 2.0), (12.0, 4.6))):
        for j in range(5):
            a = j * math.tau / 5
            coluna(col, (x + math.cos(a) * 0.5, 0.0, z + math.sin(a) * 0.5), rng.uniform(0.4, 0.8), 0.3,
                   950 + k * 7 + j)
        disco(luz, (x, 0.42, z), 0.32, MAGMA, MAGMA_FN, y=0.0, sem=k)
    AA.pedras(lajes, (0.0, 0.0, 0.0), 4.0, 13.0, 16, 0.5, 990, pele=BASALTO)
    m.leitura = V((0.0, 0.0, 4.5))
    m.sonda = (V((4.0, 0.0, 9.0)), 205.0)
    m.tam, m.alto, m.ra = 12.0, 4.0, 16.0
    m.manter = ["noite", "nuvem"]
    return m


# ================================================================ o abrigo


def abrigo(bioma):
    """A laje do abrigo: dois rochedos e a laje grande caída em cima, com um terceiro rochedo fechando o fundo; o vão
    embaixo é a sombra, e o entulho em volta."""
    rocha = rocha_de(bioma)
    m = novo(bioma, rocha)
    r = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    penedo(r, (-4.2, 0.0, -0.6), 2.4, 2.9, 4.0, 1101, rocha, rumo=10.0, topo=0.3, inclina=0.02)
    penedo(r, (4.0, 0.0, -0.2), 2.2, 2.7, 3.6, 1102, rocha, rumo=-12.0, topo=0.3, inclina=0.02)
    penedo(r, (0.0, 0.0, -4.4), 4.6, 2.3, 4.4, 1103, rocha, rumo=4.0, topo=0.4, inclina=0.03)
    p = O.no("_t")
    MA.laje(p, 7.4, 1.1, 11.6, -5.8, 1104, perfil=((0.0, 1.0, 1.0, 0.0), (0.5, 0.95, 1.0, 0.0), (1.0, 0.8, 0.9, 0.04)),
            lasca=1.4, pele=rocha)
    O.juntar(r, p, Matrix.Translation(V((0.0, 4.25, -1.2))) @ gira(ry=6.0) @ gira(rz=90.0) @ gira(rx=8.0)
             @ gira(ry=90.0))
    # as lascas caídas da laje na frente, e o entulho
    rng = random.Random(1110)
    for k in range(4):
        x = rng.uniform(-5.0, 5.0)
        O.laje(r, (x, 0.25, rng.uniform(2.4, 4.5)), rng.uniform(0.8, 1.4), 0.4, rocha, NADA, lados=7,
               rot=gira(ry=rng.uniform(0, 360), rx=rng.uniform(-25, 25), rz=rng.uniform(-20, 20)), sem=1111 + k)
    AA.pedras(r, (0.0, 0.0, -0.5), 5.5, 12.0, 16, 0.8, 1120, pele=rocha)
    m.leitura = V((0.0, 0.0, 3.0))
    m.sonda = (V((3.6, 0.0, 8.5)), 205.0)
    m.tam, m.alto, m.ra = 10.0, 5.2, 16.0
    m.manter = []
    return m


# ================================================================ o perigo


def boca_toca(no, escuro, c, nr, w, sem):
    """A boca de uma toca no barro: o beiço grosso em volta e o fundo escuro (que acende vermelho de noite)."""
    o = O.no("_b")
    AA.torno(o, (0.0, 0.0, 0.0), [(w * 1.25, -0.25), (w * 1.05, 0.12), (w * 0.82, 0.18), (w * 0.62, 0.05),
                                   (w * 0.55, -0.35)], NINHO, sem, lados=20, forma=0.18, tampa=False)
    e = O.no("_e")
    disco(e, (0.0, 0.0, 0.0), w * 0.6, TOCA, TOCA_FN, y=-0.3, lados=16, sem=sem)
    mat = Matrix.Translation(V(c)) @ V((0.0, 1.0, 0.0)).rotation_difference(V(nr)).to_matrix().to_4x4()
    O.juntar(no, o, mat)
    O.juntar(escuro, e, mat)


def perigo(bioma):
    """O ninho: o monte de barro endurecido em camadas, com as tocas que acendem vermelhas de noite, os espinhos de
    quitina para fora, os ovos vivos no pé e os ossos dos bichos que chegaram perto."""
    m = novo(bioma, NINHO, OSSO, rocha_de(bioma))
    corpo = m.parte("Ninho", subdiv=1, ruido=0.08, desbaste=0.45)
    escuro = m.parte("Tocas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    ossos = m.parte("Ossos", subdiv=1, ruido=0.0, desbaste=0.5)
    perfil = [(5.2, -0.5), (4.6, 0.4), (4.2, 1.2), (3.7, 2.1), (3.0, 3.0), (2.2, 3.8), (1.3, 4.5), (0.5, 4.85),
              (0.05, 4.9)]
    AA.torno(corpo, (0.0, 0.0, 0.0), perfil, NINHO, 1201, lados=64, camadas=AA.estratos(1202, 0.35, 0.14), forma=0.18)
    rng = random.Random(1203)
    for k in range(12):  # os torrões grudados
        a = rng.uniform(0, math.tau)
        y = rng.uniform(0.3, 3.8)
        r = raio_em(perfil, y)
        s = rng.uniform(0.5, 1.0)
        O.bolha(corpo, (math.cos(a) * r, y, math.sin(a) * r), (s * 1.2, s * 0.7, s), NINHO, NADA, sub=2, ruido=0.3,
                sem=1210 + k)
    for k, (a, y, w) in enumerate(((1.25, 1.2, 0.8), (1.9, 2.4, 0.6), (0.6, 1.0, 0.85), (2.6, 1.9, 0.7),
                                   (4.0, 0.9, 0.75), (1.6, 3.6, 0.45), (5.3, 1.6, 0.65))):
        r = raio_em(perfil, y) + 0.15
        nr = V((math.cos(a), 0.6, math.sin(a))).normalized()
        boca_toca(corpo, escuro, (math.cos(a) * r, y, math.sin(a) * r), nr, w, 1230 + k)
    for k in range(10):  # os espinhos
        a = k * math.tau / 10 + rng.uniform(-0.2, 0.2)
        y = rng.uniform(1.0, 3.6)
        r = raio_em(perfil, y) - 0.2
        b = V((math.cos(a) * r, y, math.sin(a) * r))
        tp = b + V((math.cos(a) * 1.6, 1.2 + rng.uniform(0, 0.8), math.sin(a) * 1.6))
        O.lamina(corpo, b, tp, rng.uniform(0.35, 0.5), 0.3, NINHO, NADA, lados=6, sem=1250 + k)
    for k in range(5):  # os ovos vivos no pé, em cachos
        a = k * 1.25 + 0.3
        c = V((math.cos(a) * 4.9, 0.0, math.sin(a) * 4.9))
        for j in range(4):
            s = rng.uniform(0.3, 0.42)
            O.bolha(escuro, (c.x + rng.uniform(-0.6, 0.6), s * 0.8 + j * 0.12, c.z + rng.uniform(-0.6, 0.6)),
                    (s, s * 1.25, s), OVO_VIVO, O.cor_fn("#d0382c", 0.3), sub=2, ruido=0.08, sem=1270 + k * 4 + j)
    for k in range(9):  # os ossos
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6.5, 11.0)
        c = V((math.cos(a) * d, 0.12, math.sin(a) * d))
        b = rng.uniform(0, math.tau)
        e = c + V((math.cos(b) * 1.4, 0.05, math.sin(b) * 1.4))
        O.tubo(ossos, O.catmull([c, c.lerp(e, 0.5) + V((0, 0.12, 0)), e], 8),
               lambda u: 0.13 + 0.07 * math.exp(-(u / 0.15) ** 2) + 0.07 * math.exp(-((u - 1) / 0.15) ** 2), OSSO,
               NADA, lados=8, sem=1290 + k)
    m.leitura = V((0.0, 0.0, 6.2))
    m.sonda = (V((3.5, 0.0, 10.0)), 200.0)
    m.tam, m.alto, m.ra = 10.0, 5.0, 14.0
    m.manter = []
    return m


# ================================================================ o cristal


VEIO = None


def cristal(bioma):
    """O rochedo do bioma rachado pelo veio, e o feixe de prismas roxos saindo da racha (o maior com 7,6 m); os
    cristais menores pelo veio da folha antiga (o risco no chão), entre as lascas levantadas."""
    import rascunhos_lugares as rl
    rocha = rocha_de(bioma)
    m = novo(bioma, rocha)
    r = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    cr = m.parte("Cristais", subdiv=0, ruido=0.0, desbaste=1.0)
    for k, s in enumerate((-1, 1)):  # o rochedo partido em dois pelo veio
        AA._metade(r, (0.0, 0.0, 0.0), (3.8, 2.2, 3.2), s, 0.9, 1301 + k, pele=rocha, rumo=25.0)
    roxo = degrade("#3a2860", "#b48af0", 0.0, 7.0)
    roxo2 = degrade("#2c1e4a", "#9c6ce8", 0.0, 4.0)
    for k, (dx, dz, h, rr, tx, tz) in enumerate(((0.0, 0.0, 7.6, 0.95, 0.4, -0.2), (1.6, 0.8, 5.2, 0.7, 1.6, 0.6),
                                                 (-1.4, 1.0, 4.4, 0.62, -1.8, 1.0), (0.6, -1.5, 5.8, 0.7, 0.8, -1.8),
                                                 (-1.2, -1.0, 3.4, 0.5, -2.2, -1.4), (2.4, -0.6, 2.8, 0.45, 3.6, -1.0),
                                                 (-2.5, 0.0, 2.2, 0.4, -3.6, 0.2), (0.3, 2.1, 2.6, 0.45, 0.5, 3.4),
                                                 (0.9, 0.3, 3.6, 0.4, 2.4, 1.6), (-0.6, -0.4, 4.9, 0.55, -1.2, -0.9))):
        # (girados 25° como a racha do rochedo)
        q = V((dx, 0.0, dz))
        q = Matrix.Rotation(R(-25.0), 3, "Y") @ q
        t = Matrix.Rotation(R(-25.0), 3, "Y") @ V((dx + tx, 0.0, dz + tz))
        prisma(cr, (q.x * 0.5, 0.3, q.z * 0.5), (t.x * 0.75, h, t.z * 0.75), rr, CRISTAL if k % 3 else CRISTAL2,
               roxo if k % 3 else roxo2, lados=6, ponta=0.22, sem=1310 + k)
    rng = random.Random(2)
    pts = rl.VEIO
    for i in range(len(pts) - 1):
        a, b = V(pts[i]), V(pts[i + 1])
        n = int((b - a).length / 2.6)
        d = b - a
        nrm = V((-d.z, 0.0, d.x)).normalized()
        for j in range(n):
            p = a.lerp(b, (j + 0.5) / max(1, n))
            if p.length < 4.5:
                continue
            for s in (-1, 1):  # as lascas levantadas dos lados do veio
                if rng.random() < 0.6:
                    w = rng.uniform(0.7, 1.2)
                    O.laje(r, p + nrm * s * rng.uniform(0.9, 1.5) + V((0, w * 0.2, 0)), w, 0.3, rocha, NADA, lados=6,
                           rot=gira(ry=-math.degrees(math.atan2(d.x, d.z))) @ gira(rz=s * rng.uniform(15, 35)),
                           sem=1350 + i * 13 + j * 2 + s)
            for _ in range(rng.randint(1, 3)):
                h = rng.uniform(0.6, 2.2) * (1.0 - 0.4 * p.length / 20.0)
                q = p + V((rng.uniform(-0.5, 0.5), 0.0, rng.uniform(-0.5, 0.5)))
                prisma(cr, q - V((0, 0.2, 0)), q + V((rng.uniform(-0.5, 0.5), h, rng.uniform(-0.5, 0.5))),
                       0.16 + h * 0.08, CRISTAL2, degrade("#2c1e4a", "#9c6ce8", 0.0, h), lados=6, ponta=0.25,
                       sem=1400 + i * 31 + j * 3 + _)
    m.leitura = V((0.0, 0.0, 4.2))
    m.sonda = (V((3.2, 0.0, 9.0)), 200.0)
    m.tam, m.alto, m.ra = 10.0, 7.6, 20.0
    m.manter = []
    return m


# ================================================================ a pedra marcada


def pedra(bioma):
    """A lâmina dos sinais (7,8 m, os sinais acesos de noite) no meio, o círculo de nove pedras menores com os
    sinais delas, três tombadas, e o anel de tocos baixos (os dezoito marcos pequenos da folha antiga)."""
    m = KA.Marco()
    m.mascara[PEDRA] = MA._masc_pedra if bioma in ("floresta", "alagado") else masc_pedra_seca
    corpo = m.parte("Pedras", subdiv=1, ruido=0.05, desbaste=0.45)
    glifos = m.parte("Sinais", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    MA.pedra(m, corpo, glifos, 2.6, 1.3, 7.8 + 1.2, -1.2, 1501, Matrix.Translation(V((0.0, 0.0, 0.0))) @
             gira(ry=20.0) @ gira(rz=5.0), n_sinais=7, sinais_de=0.15, sinais_ate=0.8)
    rng = random.Random(8)
    for k in range(9):
        a = k * math.tau / 9 + 0.3
        c = V((math.cos(a) * 12.5, 0.0, math.sin(a) * 12.5))
        h = rng.uniform(2.6, 4.2)
        if k in (1, 4, 6):
            mat = Matrix.Translation(c + V((0, 0.45, 0))) @ gira(ry=-math.degrees(a) - 90.0) @ gira(rx=-84.0)
        else:
            mat = Matrix.Translation(c) @ gira(ry=-math.degrees(a) - 90.0) @ gira(rx=rng.uniform(-8, 8),
                                                                                   rz=rng.uniform(-6, 6))
        MA.pedra(m, corpo, glifos, 1.4, 0.8, h + 0.8, -0.8, 1510 + k, mat, n_sinais=3, sinais_de=0.3, sinais_ate=0.8,
                 face=-1.0)
    for k in range(18):
        a = k * math.tau / 18
        p = O.no("_t")
        MA.laje(p, 0.7, 0.55, 0.7, -0.4, 1530 + k, lados=12, cortes=8)
        O.juntar(corpo, p, Matrix.Translation(V((math.cos(a) * 8.0, 0.0, math.sin(a) * 8.0))) @
                 gira(ry=rng.uniform(0, 360)))
    m.leitura = V((0.0, 0.0, 3.2))
    m.sonda = (V((3.0, 0.0, 8.0)), 200.0)
    m.tam, m.alto, m.ra = 13.0, 7.8, 16.0
    m.manter = []
    return m


MODELOS = {"ar": ar, "solo": solo, "energia": energia, "abrigo": abrigo, "perigo": perigo, "cristal": cristal,
           "pedra": pedra}


def modelo(tipo, bioma):
    return MODELOS[tipo](bioma)
