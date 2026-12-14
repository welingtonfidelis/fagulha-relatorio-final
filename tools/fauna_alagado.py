#!/usr/bin/env python3
"""A fauna do alagado (relatório §318, a lista nova dele, no lugar da §310): três criaturas comuns e um gigante raro,
pelo kit orgânico (tools/kit_organico.py, PADRAO-MODELOS §6). Nada de bicho da Terra: simetria radial (3, 5 e 6
lados), sem cabeça, olhos, boca, cauda nem patas. Placas de quitina facetadas, poucas peças que mexem e o brilho por
dentro: a cor nos vértices no material `pecas`, as luzes de sempre em `luz_<cor>`, as que acendem de noite em
`noite_<cor do dia>` e as peles de ver através em `transl_<cor>`.

- a bóia-triangular (`boia_triangular`, 3,5 m de anel a anel, 1,2 m de altura): o núcleo em pirâmide de três lados
  de ponta para baixo, com o órgão aceso à mostra no alto, e três hastes curvas e rígidas, cada uma acabando num
  anel oco deitado na água. Nós: `Nucleo` (sobe e desce), `Haste_1` a `Haste_3` (o pivô no meio do anel, na água:
  girando em volta da tangente, a ponta de dentro acompanha o núcleo) e `Anel_1` a `Anel_3` (o pivô no meio do anel).
  O pivô do modelo fica NA LINHA D'ÁGUA, embaixo do meio do núcleo.
- o cacho-ciano (`cacho_ciano`, 2,35 m): quatro esferas de ver através numa fila deitada, ligadas por três anéis de
  quitina escura de oito lados; as duas pontas são iguais. Nós: `Esfera_1` a `Esfera_4` (o pivô no chão, embaixo de
  cada uma: a escala a infla), dentro de cada uma `Miolo_1` a `Miolo_4` (o órgão aceso; o pivô no meio da esfera) e
  `Anel_1` a `Anel_3` (o pivô no meio do anel). O pivô do modelo fica no CHÃO, embaixo do meio da fila (a fila em Z).
- o sino-flutuante (`sino_flutuante`, 1,8 m de beira a beira, 1,15 m acima da água): o sino blindado de cinco lados
  (a boca larga com o lábio, a cintura, o ombro), com a coroa por cima do órgão aceso; embaixo, dentro d'água, a
  bexiga de cinco
  gomos. Nós: `Corpo` (o sino), `Coroa` (a tampa de cima, que sobe e desce sobre o órgão) e `Bexiga` (o pivô no alto
  dela, embaixo do sino: a escala a infla; o jogo troca a cor, e por isso ela vai cinza no arquivo; o tamanho do
  arquivo é o dela cheia). O pivô do modelo fica NA LINHA D'ÁGUA.
- o atol-vivo (`atol_vivo`, 13,2 m de canto a canto; 15,3 m com os estabilizadores): a plataforma baixa de seis lados, coberta de placas de seis
  lados, cristais e fungos; três chaminés nas costas e quatro estabilizadores curtos dos lados. Nós: `Corpo`,
  `Placas_A`, `Placas_B` e `Placas_C` (os três grupos de placas, que respiram cada um no seu tempo), `Chamine_1` a
  `Chamine_3` (o pivô no pé), `Boca_1` a `Boca_3` (vazios, na boca de cada chaminé: de onde sai o vapor) e `Estab_1`
  a `Estab_4` (o pivô na raiz, no casco). O pivô do modelo fica NA LINHA D'ÁGUA de quando ele descansa: a beira a
  0,1 m dela, o meio das costas a 0,9 m, as chaminés até 4,1 m; o fundo do casco a 1,2 m para baixo.

Coordenadas do Godot (Y para cima, -Z a frente), metros de verdade.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_alagado.py \\
      [-- boia_triangular cacho_ciano sino_flutuante atol_vivo]
Saída: assets/fauna/alagado/<id>.glb
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402

V = Vector
TAU = math.tau
R = math.radians
SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fauna", "alagado")
PECAS = O.material("pecas")
CIMA = V((0.0, 1.0, 0.0))


# ================================================================ os materiais e as pinturas

def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def noite(cor_dia, cor_noite):
    return O.material("noite_" + cor_dia.lstrip("#"), noite=cor_noite)


def transl(cor, alfa):
    return O.material("transl_" + cor.lstrip("#"), alfa)


def acertar_transl():
    """O alfa dos `transl_*` no material do arquivo (o jogo o lê de lá). Chamada no fim do construtor: o
    `K.exportar_modelo` limpa os materiais antes de chamar o construtor e os reaproveita depois."""
    for nome, alfa in O.ALFA.items():
        m = K.material(nome)
        p = m.node_tree.nodes.get("Principled BSDF")
        p.inputs["Alpha"].default_value = alfa
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
        else:
            m.blend_method = "BLEND"


def liso(cor, aspero=0.5):
    c = O.rgb(cor)

    def fn(co, nrm):
        return (*c, aspero)
    return fn


def pele(cima, baixo, y0, y1, aspero=0.4, gasto=None, escala=3.0, sem=0):
    """A cor de `cima` e a de `baixo` pela altura, entre `y0` e `y1`, com as manchas de `gasto` em cima."""
    a, b = O.rgb(cima), O.rgb(baixo)
    g = O.rgb(gasto) if gasto else None
    off = V((sem * 13.1, sem * 7.3, sem * 3.7))

    def fn(co, nrm):
        c = a
        if g:
            c = O.mistura(c, g, O.suave(-0.1, 0.45, noise.fractal(co * escala + off, 0.8, 2.0, 3)))
        t = O.suave(y0, y1, co.y + 0.2 * (y1 - y0) * nrm.y)
        return (*O.mistura(b, c, t), aspero)
    return fn


# ================================================================ as formas

def poli(c, r, n, fase=0.0):
    """O polígono regular de `n` pontas deitado (em volta de Y), com a primeira ponta no ângulo `fase`."""
    c = V(c)
    return [c + V((math.cos(fase + k * TAU / n) * r, 0.0, math.sin(fase + k * TAU / n) * r)) for k in range(n)]


def quadro(eixo):
    """(eixo, ex, ez): a base em volta do `eixo`; com o eixo em +Y, ex = +X e ez = +Z (como o `poli`)."""
    e = V(eixo).normalized()
    ref = V((1.0, 0.0, 0.0)) if abs(e.x) < 0.9 else V((0.0, 0.0, 1.0))
    ex = (ref - e * ref.dot(e)).normalized()
    return e, ex, ex.cross(e).normalized()


def anel(c, eixo, r, n, fase=0.0):
    """O polígono regular de `n` pontas em volta do `eixo`."""
    _, ex, ez = quadro(eixo)
    return [V(c) + ex * (math.cos(fase + k * TAU / n) * r) + ez * (math.sin(fase + k * TAU / n) * r) for k in range(n)]


def loft(no_, rings, fn, mat=PECAS, smooth=False, tampa0=True, tampa1=True):
    O.aneis(no_, rings, mat, fn, tampa0=tampa0, tampa1=tampa1, smooth=smooth)


def funil(no_, rings, fn, mat):
    """O lado de dentro de um cano (a garganta): o loft entre os anéis, fechado no último, com as faces viradas para
    o eixo."""
    t = bmesh.new()
    vs = [[t.verts.new(V(p)) for p in r] for r in rings]
    m = len(vs[0])
    for i in range(len(vs) - 1):
        for k in range(m):
            k2 = (k + 1) % m
            t.faces.new((vs[i][k], vs[i][k2], vs[i + 1][k2], vs[i + 1][k]))
    t.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    meio = sum((V(p) for p in rings[0]), V()) / m
    f0 = t.faces[0]
    if f0.normal.dot(meio - f0.calc_center_median()) < 0.0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, False)


def esfera_z(no_, c, r, fn, mat, seg=18, aneis_n=9):
    """A esfera lisa com os polos no eixo de Z (escondidos nos anéis e nas pontas)."""
    t = bmesh.new()
    c = V(c)
    p0 = t.verts.new(c + V((0, 0, -r)))
    p1 = t.verts.new(c + V((0, 0, r)))
    rings = []
    for i in range(1, aneis_n):
        phi = math.pi * i / aneis_n
        rings.append([t.verts.new(c + V((math.cos(k * TAU / seg) * r * math.sin(phi), math.sin(k * TAU / seg) * r * math.sin(phi),
                                         -r * math.cos(phi)))) for k in range(seg)])
    for k in range(seg):
        k2 = (k + 1) % seg
        t.faces.new((p0, rings[0][k], rings[0][k2]))
        t.faces.new((rings[-1][k], p1, rings[-1][k2]))
        for i in range(len(rings) - 1):
            t.faces.new((rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k2]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, True)


def toro(no_, c, raio, grosso, fn, mat=PECAS, seg=14, lados=6, achata=1.0, eixo=CIMA, fase=0.0, smooth=False):
    """O anel oco em volta do `eixo`: o raio do meio do tubo e a grossura dele (`achata`: a altura do tubo)."""
    e, ex, ez = quadro(eixo)
    t = bmesh.new()
    rings = []
    for i in range(seg):
        a = i * TAU / seg
        d = ex * math.cos(a) + ez * math.sin(a)
        rings.append([t.verts.new(V(c) + d * (raio + math.cos(fase + k * TAU / lados) * grosso)
                                  + e * (math.sin(fase + k * TAU / lados) * grosso * achata)) for k in range(lados)])
    for i in range(seg):
        i2 = (i + 1) % seg
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((rings[i][k], rings[i][k2], rings[i2][k2], rings[i2][k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, smooth)


def colar(no_, c, eixo, perfil, n, fn, mat=PECAS, fase=0.0, smooth=False):
    """O colar de quitina em volta do `eixo`: o `perfil` fechado [(ao longo do eixo, raio)] girado em `n` lados."""
    e = V(eixo).normalized()
    t = bmesh.new()
    rings = [[t.verts.new(p) for p in anel(V(c) + e * d, e, r, n, fase)] for d, r in perfil]
    m = len(rings)
    for i in range(m):
        i2 = (i + 1) % m
        for k in range(n):
            k2 = (k + 1) % n
            t.faces.new((rings[i][k], rings[i][k2], rings[i2][k2], rings[i2][k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, smooth)


def painel(no_, cantos, centro, sobe, encolhe, fn, mat=PECAS, borda=0.94):
    """A placa em relevo sobre a face de `cantos` (em ordem): sobe `sobe` para fora (para longe do `centro`), com o
    alto encolhido."""
    cs = [V(p) for p in cantos]
    m = sum(cs, V()) / len(cs)
    nrm = (cs[1] - cs[0]).cross(cs[2] - cs[0]).normalized()
    if nrm.dot(m - V(centro)) < 0.0:
        nrm = -nrm
    base = [m + (p - m) * borda - nrm * 0.02 for p in cs]
    meio = [m + (p - m) * borda + nrm * sobe * 0.55 for p in cs]
    topo = [m + (p - m) * encolhe + nrm * sobe for p in cs]
    loft(no_, [base, meio, topo], fn, mat)


def placa(no_, c, nrm, r, esp, fn, n=6, fase=0.0, mat=PECAS, sem=0, torto=0.0, alto=0.7):
    """A placa de quitina de `n` lados deitada na normal `nrm`, com a beira chanfrada: a base enterrada, a beira e o
    alto menor (`alto`)."""
    rnd = random.Random(sem)
    e, ex, ez = quadro(nrm)
    base, meio, topo = [], [], []
    for k in range(n):
        a = fase + k * TAU / n
        rr = r * (1.0 - torto * rnd.random())
        d = ex * math.cos(a) + ez * math.sin(a)
        base.append(V(c) + d * rr * 0.96 - e * esp * 0.8)
        meio.append(V(c) + d * rr + e * esp * 0.35)
        topo.append(V(c) + d * rr * alto + e * esp)
    loft(no_, [base, meio, topo], fn, mat)


def bipiramide(no_, c, r, sobe, desce, n, fn, mat, fase=0.0, eixo=CIMA):
    """O cristal-órgão: o anel de `n` pontas com um bico para cada lado do `eixo`."""
    e = V(eixo).normalized()
    t = bmesh.new()
    ring = [t.verts.new(p) for p in anel(c, e, r, n, fase)]
    a = t.verts.new(V(c) + e * sobe)
    b = t.verts.new(V(c) - e * desce)
    for k in range(n):
        k2 = (k + 1) % n
        t.faces.new((ring[k], ring[k2], a))
        t.faces.new((ring[k2], ring[k], b))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, smooth=False)


def domo(no_, c, rx, ry, rz, fn, lados=8, aneis_n=3, jit=0.0, sem=0, mat=PECAS, smooth=False, exp=1.0, fase=0.0):
    """O meio ovo facetado: a base em `c`, o alto em +Y."""
    rnd = random.Random(sem)
    t = bmesh.new()
    rings = []
    for i in range(aneis_n):
        phi = (math.pi / 2.0) * i / aneis_n
        f, h = math.cos(phi) ** exp, math.sin(phi)
        ring = []
        for k in range(lados):
            a = fase + k * TAU / lados
            j = 1.0 + jit * rnd.uniform(-1.0, 1.0)
            ring.append(t.verts.new(V(c) + V((math.cos(a) * rx * f * j, ry * h, math.sin(a) * rz * f * j))))
        rings.append(ring)
    alto = t.verts.new(V(c) + V((0.0, ry, 0.0)))
    for i in range(aneis_n - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    for k in range(lados):
        t.faces.new((rings[-1][k], rings[-1][(k + 1) % lados], alto))
    t.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no_, t, mat, fn, smooth)


# ================================================================ a bóia-triangular

def boia_triangular():
    angs = [R(90.0 + 120.0 * k) for k in range(3)]
    yt, yb, rt = 0.86, 0.1, 0.54  # o alto e a ponta do núcleo, e o raio dos cantos de cima
    rc, ra = 1.5, 0.36  # onde fica o meio de cada anel, e o raio dele
    rosa_dia, rosa = "#c9a3c0", "#ff62cc"

    # o núcleo: a pirâmide de três lados de ponta para baixo, com a taça aberta em cima
    nucleo = O.no("Nucleo", (0.0, 0.5, 0.0))
    casco = pele("#2a4a60", "#a9c9c6", yb, 0.6, 0.3, gasto="#3f6f84", escala=5.0, sem=1)
    f0 = angs[0]
    loft(nucleo, [poli((0, yb, 0), 0.035, 3, f0), poli((0, yt, 0), rt, 3, f0), poli((0, yt + 0.06, 0), rt * 0.9, 3, f0),
                  poli((0, yt + 0.05, 0), rt * 0.66, 3, f0), poli((0, yt - 0.1, 0), rt * 0.5, 3, f0)], casco)
    cantos = poli((0, yt, 0), rt, 3, f0)
    ponta = V((0.0, yb, 0.0))
    escudo = O.cor_fn("#1c3346", aspero=0.22, gasto="#33586e", gasto_escala=6.0, sem=2)
    veio = noite(rosa_dia, rosa)
    for k in range(3):
        a, b = cantos[k], cantos[(k + 1) % 3]
        # a placa de cada face e, no meio dela, o triângulo que acende de noite
        painel(nucleo, [a, b, ponta], (0, 0.6, 0), 0.045, 0.6, escudo, borda=0.8)
        m = (a + b + ponta) / 3.0
        nrm = (b - a).cross(ponta - a).normalized()
        nrm = nrm if nrm.dot(m) > 0.0 else -nrm
        painel(nucleo, [m + (p - m) * 0.3 + nrm * 0.04 for p in (a, b, ponta)], (0, 0.6, 0), 0.03, 0.55,
               liso(rosa_dia, 0.3), mat=veio, borda=1.0)
    # a quilha: o bico claro que quase toca a água
    loft(nucleo, [poli((0, yb + 0.05, 0), 0.06, 3, f0 + R(60.0)), poli((0, yb - 0.02, 0), 0.045, 3, f0 + R(60.0)),
                  poli((0, -0.05, 0), 0.008, 3, f0 + R(60.0))], liso("#d5e4d6", 0.3))
    # o órgão à mostra na taça: o cristal de três lados, sempre aceso
    bipiramide(nucleo, (0, yt + 0.03, 0), 0.26, 0.3, 0.12, 3, liso("#ffd0ee", 0.2), luz("#ff7ad8"), fase=f0 + R(60.0))
    nos = [nucleo]

    haste_cor = pele("#a9c6be", "#dfeadb", 0.0, 0.5, 0.3, gasto="#7fa3a3", escala=6.0, sem=3)
    boia_cor = pele("#dbe8d2", "#86a79c", -0.05, 0.05, 0.35, gasto="#bcd3c2", escala=9.0, sem=4)
    for k, a in enumerate(angs):
        d = V((math.cos(a), 0.0, math.sin(a)))
        meio = d * rc
        # a haste: um arco só, rígido, em fita (larga de lado, fina de cima), do canto do núcleo até a beira de dentro
        # do anel; desce de viés, como o braço de um flutuador
        h = O.no("Haste_%d" % (k + 1), meio)
        perfil = [(rt * 0.9, yt + 0.0), (0.76, 0.84), (0.97, 0.66), (1.09, 0.36), (rc - ra + 0.01, 0.07)]
        pts = O.catmull([d * r + V((0.0, y, 0.0)) for r, y in perfil], 11)
        O.tubo(h, pts, lambda u: 0.12 - 0.05 * u, PECAS, haste_cor, lados=4, secao=(0.42, 1.0), cima=(0, 1, 0),
               torcao=0.0, smooth=False)
        # o nó onde ela sai do núcleo
        placa(h, d * (rt * 0.93) + V((0, yt + 0.03, 0)), d * 0.4 + CIMA, 0.14, 0.05, escudo, n=3, fase=a)
        # o anel oco, deitado na água, com o aro que acende de noite
        an = O.no("Anel_%d" % (k + 1), meio)
        toro(an, meio + V((0, 0.014, 0)), ra, 0.078, boia_cor, seg=14, lados=6, achata=0.66)
        toro(an, meio + V((0, 0.064, 0)), ra, 0.02, liso(rosa_dia, 0.3), mat=veio, seg=14, lados=3, fase=R(90.0))
        nos += [h, an]
    O.sombrear(nos, raios=14, dist=0.6, forca=0.55, chao_y=-50.0)
    return nos


# ================================================================ o cacho-ciano

CACHO_R, CACHO_PASSO = 0.33, 0.56


def cacho_ciano():
    cy = CACHO_R - 0.02
    membrana = transl("#58d8e8", 0.5)
    nos = []
    duros = []
    for i in range(4):
        z = (i - 1.5) * CACHO_PASSO
        e = O.no("Esfera_%d" % (i + 1), (0.0, 0.0, z))
        esfera_z(e, (0.0, cy, z), CACHO_R, liso("#58d8e8", 0.15), membrana)
        # o órgão aceso lá dentro: um caroço torto
        m = O.no("Miolo_%d" % (i + 1), (0.0, cy, z), e)
        O.bolha(m, (0.0, cy, z), (0.12, 0.12, 0.12), luz("#7df4ff"), liso("#d2fbff", 0.3), sub=1, ruido=0.3,
                ruido_escala=1.3, sem=i + 1)
        nos += [e, m]
    quitina = O.cor_fn("#17141f", aspero=0.25, gasto="#34304a", gasto_escala=7.0, sem=5)
    veio = noite("#3c8a96", "#3df0ff")
    for j in range(3):
        z = (j - 1.0) * CACHO_PASSO
        a = O.no("Anel_%d" % (j + 1), (0.0, cy, z))
        # o colar de oito lados entre duas esferas, com o veio que acende de noite no meio
        colar(a, (0.0, cy, z), (0, 0, 1), [(-0.09, 0.21), (-0.065, 0.285), (0.065, 0.285), (0.09, 0.21), (0.05, 0.15),
                                           (-0.05, 0.15)], 8, quitina, fase=R(22.5))
        colar(a, (0.0, cy, z), (0, 0, 1), [(-0.018, 0.282), (-0.013, 0.298), (0.013, 0.298), (0.018, 0.282)], 8,
              liso("#3c8a96", 0.3), mat=veio, fase=R(22.5))
        nos.append(a)
        duros.append(a)
    O.sombrear(duros, raios=12, dist=0.4, forca=0.5)
    acertar_transl()
    return nos


# ================================================================ o sino-flutuante

SINO = [(-0.27, 0.9), (-0.2, 0.86), (0.0, 0.66), (0.36, 0.53), (0.7, 0.43), (0.86, 0.22)]  # o perfil: (altura, raio)


def sino_flutuante():
    ouro_dia, ouro = "#a89a5a", "#ffc83a"
    casco = pele("#5a6846", "#2a3326", -0.3, 0.1, 0.35, gasto="#74824f", escala=4.0, sem=6)
    escudo = O.cor_fn("#3d4d2c", aspero=0.25, gasto="#66783f", gasto_escala=6.0, poeira="#8c9a58", poeira_forca=0.35,
                      sem=7)
    escuro = O.cor_fn("#171d16", aspero=0.3, gasto="#2e3826", gasto_escala=6.0, sem=8)
    veio = noite(ouro_dia, ouro)
    # o sino de cinco lados: a boca larga com o lábio, a cintura, o ombro e o alto cortado reto
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    rings = [poli((0, y, 0), r, 5) for y, r in SINO]
    loft(corpo, [poli((0, -0.24, 0), 0.5, 5)] + rings, casco)
    # o lábio grosso da boca e as placas em relevo de cada face, em duas fileiras
    colar(corpo, (0, -0.25, 0), CIMA, [(-0.05, 0.84), (-0.03, 0.95), (0.05, 0.93), (0.1, 0.84)], 5, escuro)
    for k in range(5):
        k2 = (k + 1) % 5
        for i in (2, 3):
            painel(corpo, [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], (0, 0.3, 0), 0.05, 0.7, escudo,
                   borda=0.88)
        painel(corpo, [rings[1][k], rings[1][k2], rings[2][k2], rings[2][k]], (0, -0.1, 0), 0.035, 0.8, escudo,
               borda=0.9)
        # o veio de cada quina acende de noite
        pts = [rings[i][k] + V((rings[i][k].x, 0.0, rings[i][k].z)).normalized() * 0.015 for i in (1, 2, 3, 4)]
        O.tubo(corpo, pts, [0.034, 0.03, 0.026, 0.02], veio, liso(ouro_dia, 0.3), lados=3, smooth=False)
    # o órgão do alto: a coluna acesa entre o sino e a coroa
    loft(corpo, [poli((0, 0.84, 0), 0.15, 5, R(36.0)), poli((0, 1.02, 0), 0.12, 5, R(36.0))], liso("#fff0b0", 0.2),
         mat=luz("#ffd866"))
    # a coroa: a tampa de cinco lados que sobe e desce em cima do órgão
    coroa = O.no("Coroa", (0.0, 0.94, 0.0), corpo)
    loft(coroa, [poli((0, 0.93, 0), 0.2, 5, R(36.0)), poli((0, 0.95, 0), 0.34, 5, R(36.0)),
                 poli((0, 1.0, 0), 0.33, 5, R(36.0)), poli((0, 1.14, 0), 0.1, 5, R(36.0))], escuro)
    topo = poli((0, 1.14, 0), 0.1, 5, R(36.0))
    beira = poli((0, 1.0, 0), 0.33, 5, R(36.0))
    for k in range(5):
        k2 = (k + 1) % 5
        painel(coroa, [topo[k], topo[k2], beira[k2], beira[k]], (0, 0.9, 0), 0.03, 0.7, escudo, borda=0.9)
    # a bexiga de cinco gomos, do tamanho de cheia: o jogo a encolhe e troca a cor (vai cinza no arquivo). Cheia, passa
    # da beira do sino para os lados, logo abaixo da linha d'água. É opaca: a água do jogo grava a profundidade, e
    # uma pele de ver através debaixo dela não se desenha; quem dá o ar de ver através é a água por cima.
    bexiga = O.no("Bexiga", (0.0, -0.2, 0.0), corpo)
    n = 20
    brings = []
    for j in range(8):
        phi = R(18.0 + 152.0 * j / 7.0)
        anel_j = []
        for k in range(n):
            a = k * TAU / n
            gomo = 1.0 + 0.07 * math.cos(5.0 * a + math.pi)
            anel_j.append(V((math.cos(a) * 1.15 * math.sin(phi) * gomo, -0.48 + 0.3 * math.cos(phi),
                             math.sin(a) * 1.15 * math.sin(phi) * gomo)))
        brings.append(anel_j)
    loft(bexiga, brings, liso("#d8d8d8", 0.2), smooth=True)
    O.sombrear([corpo, coroa], raios=14, dist=0.6, forca=0.55, chao_y=-50.0)
    return [corpo, coroa, bexiga]


# ================================================================ o atol-vivo

AR = 6.6  # o raio dos cantos da plataforma
AS = 1.45  # o raio de cada placa das costas
Y_BEIRA, Y_ALTO = 0.1, 0.9


def hexn(x, z):
    """0 no meio e 1 na beira da plataforma de seis lados (os cantos em 0°, 60°...)."""
    m = 0.0
    for a in (R(30.0), R(90.0), R(150.0)):
        m = max(m, abs(x * math.cos(a) + z * math.sin(a)))
    return m / (AR * math.cos(R(30.0)))


def costas(x, z):
    """A altura das costas em (x, z): quase chata no meio, caindo perto da beira."""
    return Y_BEIRA + (Y_ALTO - Y_BEIRA) * (1.0 - min(1.0, hexn(x, z)) ** 2.2)


def costas_p(x, z, sobe=0.0):
    return V((x, costas(x, z) + sobe, z))


def costas_n(x, z):
    e = 0.15
    n = V((costas(x - e, z) - costas(x + e, z), 2.0 * e, costas(x, z - e) - costas(x, z + e)))
    return n.normalized()


def atol_vivo():
    rnd = random.Random(47)
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))

    def anel_hex(f, y=None):
        """O anel de doze pontos (os cantos e os meios dos lados) a `f` do meio; `y`: a altura (ou a das costas)."""
        pts = []
        for k in range(12):
            a = k * TAU / 12
            r = AR * f * (1.0 if k % 2 == 0 else math.cos(R(30.0)))
            x, z = math.cos(a) * r, math.sin(a) * r
            pts.append(V((x, costas(x, z) if y is None else y, z)))
        return pts

    # o casco: o fundo, debaixo d'água, e as costas por baixo das placas (as frestas acendem de leve de noite)
    fresta = noite("#18211d", "#0b4a42")
    loft(corpo, [anel_hex(0.28, -1.2), anel_hex(0.62, -1.0), anel_hex(0.96, -0.5), anel_hex(1.0, Y_BEIRA - 0.05),
                 anel_hex(0.985), anel_hex(0.8), anel_hex(0.55), anel_hex(0.28), anel_hex(0.02)],
         pele("#18211d", "#4c5342", -1.15, -0.4, 0.5, sem=12), mat=fresta)

    # as placas de seis lados das costas, em colmeia: três grupos (as três cores da colmeia), que respiram cada um
    # no seu tempo; as três de onde saem as chaminés ficam no corpo
    pedra = O.cor_fn("#474f45", aspero=0.45, gasto="#6a705c", gasto_escala=0.9, terra="#1c2521", terra_alto=0.32,
                     poeira="#4f6b38", poeira_forca=0.55, sem=13)
    grupos = [O.no("Placas_%s" % g, (0.0, 0.0, 0.0), corpo) for g in "ABC"]
    chamines_em = []
    k = 0
    for q in range(-2, 3):
        for r in range(max(-2, -q - 2), min(2, -q + 2) + 1):
            x, z = AS * math.sqrt(3.0) * (q + r / 2.0), AS * 1.5 * r
            anel_k = max(abs(q), abs(r), abs(q + r))
            cor_k = (q - r) % 3
            dono = grupos[cor_k]
            if anel_k == 1 and cor_k == 1:
                chamines_em.append((x, z))
                dono = corpo
            esp = 0.3 if anel_k < 2 else 0.24
            placa(dono, costas_p(x, z, 0.03), costas_n(x, z), AS * 0.93, esp, pedra, n=6, fase=R(30.0), sem=40 + k,
                  torto=0.04, alto=0.74)
            # o umbigo de cada placa: um seis-lados menor, em relevo
            placa(dono, costas_p(x, z, 0.03) + costas_n(x, z) * esp, costas_n(x, z), AS * 0.36, 0.08, pedra, n=6,
                  fase=0.0, sem=80 + k, alto=0.6)
            k += 1

    # os seis cantos: os contrafortes de quitina, com o veio que acende de noite
    quitina = O.cor_fn("#262d2b", aspero=0.3, gasto="#444b40", gasto_escala=1.6, terra="#141b19", terra_alto=0.2,
                       poeira="#46602f", poeira_forca=0.4, sem=14)
    veio = noite("#6fa79c", "#40ffe0")
    for i in range(6):
        a = i * TAU / 6
        d = V((math.cos(a), 0.0, math.sin(a)))
        p = d * (AR * 0.93)
        loft(corpo, [anel(p + V((0, -0.5, 0)), CIMA, 0.95, 4, a), anel(p + V((0, 0.2, 0)), CIMA, 0.8, 4, a),
                     anel(p + d * 0.1 + V((0, 0.62, 0)), CIMA, 0.34, 4, a)], quitina)
        O.tubo(corpo, [p + d * 0.84 + V((0, 0.16, 0)), p + d * 0.47 + V((0, 0.62, 0))], [0.05, 0.035], veio,
               liso("#6fa79c", 0.3), lados=3, smooth=False)
    # a beira entre os cantos: as escamas da borda
    for i in range(6):
        a0, a1 = i * TAU / 6, (i + 1) * TAU / 6
        p0 = V((math.cos(a0), 0.0, math.sin(a0))) * AR
        p1 = V((math.cos(a1), 0.0, math.sin(a1))) * AR
        for u in (0.3, 0.5, 0.7):
            p = p0.lerp(p1, u) * 0.97
            fora = V((p.x, 0.0, p.z)).normalized()
            placa(corpo, V((p.x, Y_BEIRA + 0.02, p.z)), fora * 0.5 + CIMA, 0.72, 0.16, quitina, n=5,
                  fase=math.atan2(fora.z, fora.x), sem=120 + i * 3 + int(u * 10), torto=0.06)

    # as três chaminés: três anéis de quitina que afinam, a boca com o lábio e a garganta acesa
    brasa = luz("#ffb24a")
    nos_ch = []
    for i, ((x, z), alto) in enumerate(zip(chamines_em, (2.9, 2.3, 1.8))):
        pe = costas_p(x, z, 0.2)
        fora = V((x, 0.0, z)).normalized()
        eixo = (CIMA + fora * 0.1).normalized()
        ch = O.no("Chamine_%d" % (i + 1), pe, corpo)
        fase = math.atan2(z, x) + R(30.0)
        r0 = 1.02
        y = 0.0
        for s, (dh, ra_, rb) in enumerate(((0.36, 1.0, 0.8), (0.34, 0.76, 0.62), (0.3, 0.6, 0.5))):
            h = alto * dh
            a_ = pe + eixo * y
            b_ = pe + eixo * (y + h)
            loft(ch, [anel(a_ - eixo * 0.12, eixo, r0 * ra_ * 0.9, 6, fase), anel(a_, eixo, r0 * ra_ * 1.08, 6, fase),
                      anel(a_ + eixo * 0.1, eixo, r0 * ra_, 6, fase), anel(b_ + eixo * 0.06, eixo, r0 * rb, 6, fase)],
                 pedra if s == 0 else quitina)
            # as placas em relevo de cada lado do anel
            lo = anel(a_ + eixo * 0.14, eixo, r0 * ra_ * 0.99, 6, fase)
            hi = anel(b_, eixo, r0 * rb * 1.0, 6, fase)
            for j in range(6):
                j2 = (j + 1) % 6
                painel(ch, [lo[j], lo[j2], hi[j2], hi[j]], a_ + eixo * h * 0.5, 0.06, 0.66, quitina, borda=0.86)
            y += h
        topo = pe + eixo * y
        rt = r0 * 0.5
        # o lábio e a garganta
        colar(ch, topo, eixo, [(-0.05, rt * 1.0), (0.0, rt * 1.28), (0.14, rt * 1.22), (0.2, rt * 0.98), (0.1, rt * 0.8),
                               (-0.05, rt * 0.8)], 6, quitina, fase=fase)
        funil(ch, [anel(topo + eixo * 0.12, eixo, rt * 0.82, 6, fase), anel(topo - eixo * 0.25, eixo, rt * 0.7, 6, fase),
                   anel(topo - eixo * 0.55, eixo, rt * 0.3, 6, fase)], liso("#ffd9a0", 0.4), brasa)
        # os veios que acendem de noite, subindo pelas quinas
        for j in range(0, 6, 2):
            c0 = anel(pe + eixo * (alto * 0.36 + 0.12), eixo, r0 * 0.78, 6, fase)[j]
            c1 = anel(topo - eixo * 0.05, eixo, rt * 1.04, 6, fase)[j]
            O.tubo(ch, [c0, c1], [0.045, 0.03], veio, liso("#6fa79c", 0.3), lados=3, smooth=False)
        boca = K.NoBuilder("Boca_%d" % (i + 1), topo + eixo * 0.2, ch, vazio=True)
        nos_ch += [ch, boca]

    # os cristais nas frestas entre as placas: os grandes acendem de noite, os pequenos brilham sempre
    cristal_n = noite("#9fe6e0", "#40ffe8")
    cristal_l = luz("#58ffe0")
    juntas = []  # os cantos das placas (onde três se encontram)
    for q in range(-2, 3):
        for r in range(max(-2, -q - 2), min(2, -q + 2) + 1):
            x, z = AS * math.sqrt(3.0) * (q + r / 2.0), AS * 1.5 * r
            for kk in range(6):
                a = R(30.0) + kk * TAU / 6
                jx, jz = x + math.cos(a) * AS, z + math.sin(a) * AS
                if hexn(jx, jz) < 0.86 and all((jx - u) ** 2 + (jz - w) ** 2 > 0.1 for u, w in juntas):
                    juntas.append((jx, jz))
    juntas = [j for j in juntas if all((j[0] - cx) ** 2 + (j[1] - cz) ** 2 > 1.2 ** 2 for cx, cz in chamines_em)]
    rnd.shuffle(juntas)
    print("ATOL: %d juntas para os cristais e os fungos" % len(juntas))
    for (cx, cz), (quantos, alto_max) in zip(juntas[:9], ((7, 2.1), (6, 1.7), (5, 1.4), (5, 1.2), (4, 1.0), (4, 1.0),
                                                           (3, 0.8), (3, 0.8), (3, 0.7))):
        for q in range(quantos):
            a = rnd.uniform(0.0, TAU)
            d = rnd.uniform(0.0, 0.5) * (0.35 + 0.2 * quantos)
            x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
            pe = costas_p(x, z, 0.1)
            h = alto_max * (1.0 - 0.75 * d / (0.5 * (0.35 + 0.2 * quantos))) * rnd.uniform(0.75, 1.0)
            tomba = V((math.cos(a), 0.0, math.sin(a))) * (0.12 + 0.5 * d / 2.0)
            topo = pe + (CIMA + tomba).normalized() * h
            pequeno = h < 0.7
            O.lamina(corpo, pe - V((0.0, 0.25, 0.0)), topo, 0.1 + 0.11 * h, 0.08 + 0.09 * h,
                     cristal_l if pequeno else cristal_n, liso("#c4f4ee" if pequeno else "#9fe6e0", 0.15), lados=6,
                     sem=rnd.randrange(999), torto=0.2)

    # os fungos: prateleiras de seis lados empilhadas num talo, com a beira de baixo que acende de noite
    chapeu = O.cor_fn("#8c8760", aspero=0.5, gasto="#66694a", gasto_escala=2.5, poeira="#a39c70", poeira_forca=0.4,
                      sem=15)
    talo = O.cor_fn("#a7a184", aspero=0.5, gasto="#7f7c60", gasto_escala=3.0, sem=16)
    lamela = noite("#d8c9a0", "#7dff9a")
    for (cx, cz), quantos in zip(juntas[9:17], (3, 3, 3, 2, 2, 2, 2, 2)):
        for q in range(quantos):
            a = rnd.uniform(0.0, TAU)
            d = rnd.uniform(0.1, 0.85)
            x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
            pe = costas_p(x, z, 0.05)
            h = rnd.uniform(0.6, 1.35) * (1.15 - 0.4 * d)
            topo = pe + V((math.cos(a) * 0.08, h, math.sin(a) * 0.08))
            O.tubo(corpo, [pe - V((0.0, 0.2, 0.0)), topo], [0.09 * h + 0.04, 0.06 * h + 0.03], PECAS, talo, lados=6,
                   smooth=False)
            giro = rnd.uniform(0.0, 1.0)
            for andar, (fy, fr) in enumerate(((1.0, 0.4), (0.62, 0.52), (0.3, 0.36))[:2 if h < 0.7 else 3]):
                c = pe.lerp(topo, fy)
                rc_ = h * fr * rnd.uniform(0.85, 1.0)
                placa(corpo, c, CIMA, rc_, 0.07 + 0.03 * h, chapeu, n=6, fase=giro + andar * R(30.0), sem=q, alto=0.55)
                loft(corpo, [poli(c - V((0, 0.085 + 0.03 * h, 0)), rc_ * 0.3, 6, giro + andar * R(30.0)),
                             poli(c - V((0, 0.05 + 0.02 * h, 0)), rc_ * 0.93, 6, giro + andar * R(30.0))],
                     liso("#d8c9a0", 0.5), mat=lamela)

    # os tufos de musgo e as pedras soltas: de longe, uma formação de rocha
    musgo = O.cor_fn("#44632e", aspero=0.8, gasto="#5c7634", gasto_escala=1.5, sem=17)
    for i in range(10):
        a = rnd.uniform(0.0, TAU)
        d = rnd.uniform(0.25, 0.85)
        x, z = math.cos(a) * d * AR * 0.85, math.sin(a) * d * AR * 0.85
        if any((x - cx) ** 2 + (z - cz) ** 2 < 1.3 ** 2 for cx, cz in chamines_em):
            continue
        r = rnd.uniform(0.4, 0.8)
        domo(corpo, costas_p(x, z, 0.2), r, r * 0.4, r * 1.15, musgo, lados=6, aneis_n=2, jit=0.12, sem=i)
    rocha = O.cor_fn("#3a413c", aspero=0.6, gasto="#565c50", gasto_escala=1.2, poeira="#4f6b38", poeira_forca=0.5,
                     sem=18)
    for i in range(5):
        a = rnd.uniform(0.0, TAU)
        d = rnd.uniform(0.55, 0.85)
        x, z = math.cos(a) * d * AR * 0.85, math.sin(a) * d * AR * 0.85
        if any((x - cx) ** 2 + (z - cz) ** 2 < 1.5 ** 2 for cx, cz in chamines_em):
            continue
        r = rnd.uniform(0.45, 0.8)
        O.bolha(corpo, costas_p(x, z, 0.3 + r * 0.2), (r, r * 0.7, r * 0.9), PECAS, rocha, sub=1, ruido=0.3, sem=i)
    nos = [corpo] + grupos + nos_ch

    # os quatro estabilizadores: os flutuadores curtos de quina, cada um preso ao casco por dois braços (ficam nos
    # quatro lados de ±X; os dois lados de ±Z ficam livres)
    apo = AR * math.cos(R(30.0))
    flut = pele("#3b4640", "#1d2622", -0.55, -0.05, 0.4, gasto="#586150", escala=1.4, sem=19)
    for i, g in enumerate((30.0, 150.0, 210.0, 330.0)):
        a = R(g)
        d = V((math.cos(a), 0.0, math.sin(a)))
        t = V((-math.sin(a), 0.0, math.cos(a)))
        raiz = d * (apo - 0.25) + V((0.0, -0.05, 0.0))
        e = O.no("Estab_%d" % (i + 1), raiz, corpo)
        meio = d * (apo + 1.55) + V((0.0, -0.14, 0.0))
        # o flutuador: o prisma de seis lados deitado ao longo do lado do casco, de bico nas duas pontas
        secoes = [anel(meio + t * u, t, r, 6, R(30.0)) for u, r in ((-2.3, 0.08), (-1.75, 0.46), (-0.6, 0.56),
                                                                     (0.6, 0.56), (1.75, 0.46), (2.3, 0.08))]
        loft(e, secoes, flut)
        for u in (-1.2, 0.0, 1.2):
            placa(e, meio + t * u + V((0, 0.47, 0)), CIMA, 0.5, 0.1, quitina, n=6, fase=a, sem=150 + i)
        O.tubo(e, [meio + t * -1.9 + d * 0.42 + V((0, 0.26, 0)), meio + t * 1.9 + d * 0.42 + V((0, 0.26, 0))],
               [0.05, 0.05], veio, liso("#6fa79c", 0.3), lados=3, smooth=False)
        # os dois braços
        for u in (-1.1, 1.1):
            p0 = d * (apo - 0.5) + t * u + V((0, 0.06, 0))
            p1 = meio + t * u * 0.92 - d * 0.3 + V((0, 0.2, 0))
            O.tubo(e, [p0, p0.lerp(p1, 0.5) + V((0, 0.14, 0)), p1], [0.3, 0.24, 0.22], PECAS, quitina, lados=4,
                   secao=(0.55, 1.0), cima=(0, 1, 0), smooth=False)
        nos.append(e)
    O.sombrear([x for x in nos if not x.vazio], raios=12, dist=2.5, forca=0.6, chao_y=-50.0)
    return nos


BICHOS = {"boia_triangular": boia_triangular, "cacho_ciano": cacho_ciano, "sino_flutuante": sino_flutuante,
          "atol_vivo": atol_vivo}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
