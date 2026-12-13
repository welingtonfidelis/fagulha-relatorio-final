#!/usr/bin/env python3
"""A fauna do alagado (relatório §310, a lista dele): três bichos comuns e um gigante raro, pelo kit orgânico
(tools/kit_organico.py, PADRAO-MODELOS §6). Formas blocadas, placas de quitina simples (facetadas, sem alisar), poucos
membros e detalhes que brilham: a cor nos vértices no material `pecas`, as luzes de sempre em `luz_<cor>`, as que
acendem de noite em `noite_<cor do dia>` e as bolsas de ver através em `transl_<cor>`.

- o patinador-água (`patinador_agua`, 2,6 m de ponta a ponta das pernas): o núcleo em gota com três placas, quatro
  pernas muito longas e abertas, cada uma com o disco flutuador na ponta. Nós: `Corpo` e `Perna_FE`, `Perna_FD`,
  `Perna_TE`, `Perna_TD` (o pivô no quadril; a perna gira em volta de Y e o disco não sai da água). O pivô do modelo
  fica NA LINHA D'ÁGUA, embaixo do meio do corpo.
- a lesma-bolha (`lesma_bolha`, 2 m): o corpo comprido de seis faixas de quitina, sem pernas, e três bolsas nas
  costas. Nós: `Corpo`, `Cabeca` (o pivô no pescoço), `Bolsa_1` a `Bolsa_3` (o pivô no pé da bolsa: a escala a infla) e,
  dentro de cada uma, `Miolo_1` a `Miolo_3` (a luz). O pivô do modelo fica no CHÃO.
- o sapo-sino (`sapo_sino`, 1,3 m de corpo; 2,1 m com a bolsa cheia): o corpo em cunha (largo na boca reta, fino
  atrás), os olhos no alto e a bolsa da garganta. Nós: `Corpo` e `Saco` (o pivô na garganta: a escala o infla; o jogo
  troca a cor dele, e por isso ela vai cinza no arquivo). O pivô do modelo fica NA LINHA D'ÁGUA (o sapo fica com a
  boca rente à água).
- a tartaruga-ilha (`tartaruga_ilha`, 13 m): a carapaça baixa de placas, com cristais, fungos e moitas nas costas,
  quatro nadadeiras em remo e a cabeça pesada. Nós: `Corpo`, `Cabeca` (o pivô no pé do pescoço; girar em X a ergue),
  `Narina` (vazio, na ponta do focinho: de onde sai o vapor) e `Nadadeira_FE`, `Nadadeira_FD`, `Nadadeira_TE`,
  `Nadadeira_TD` (o pivô no ombro). O pivô do modelo fica NA LINHA D'ÁGUA de quando ela cochila: o alto do casco a
  1,6 m dela (os cristais a 3,5 m), a beira do casco e todo o resto embaixo (a barriga a 1,9 m).

Coordenadas do Godot (Y para cima, -Z a frente), metros de verdade.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_alagado.py \\
      [-- patinador_agua lesma_bolha sapo_sino tartaruga_ilha]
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
    """A cor de `cima` e a de `baixo` (a barriga) pela altura, entre `y0` e `y1`, com as manchas de `gasto` em cima."""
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

def telha(no_, secs, fn, n=5, esp=0.03, arco=200.0, mat=PECAS):
    """A placa de quitina curva, por cima do corpo: `secs` são as seções ao longo de Z, [(centro, rx, ry)]; cada uma é
    um arco de `arco` graus em volta do alto, com a espessura `esp`."""
    rings = []
    for c, rx, ry in secs:
        c = V(c)
        fora, dentro = [], []
        for k in range(n + 1):
            a = R(-arco / 2.0 + arco * k / n)
            fora.append(c + V((math.sin(a) * rx, math.cos(a) * ry, 0.0)))
            dentro.append(c + V((math.sin(a) * (rx - esp), math.cos(a) * (ry - esp), 0.0)))
        rings.append(fora + dentro[::-1])
    O.aneis(no_, rings, mat, fn, smooth=False)


def escudo(no_, c, nrm, r, esp, fn, lados=6, sem=0, torto=0.15, giro=0.0, alonga=1.0, mat=PECAS):
    """A placa chata (a escama, o escudo): o polígono de `lados` pontas com a beira chanfrada, deitado na normal."""
    rnd = random.Random(sem)
    q = V(nrm).normalized().to_track_quat("Y", "Z").to_matrix()
    base, meio, topo = [], [], []
    for k in range(lados):
        a = giro + k * TAU / lados + rnd.uniform(-0.5, 0.5) * torto
        rr = r * (1.0 - torto * rnd.random())
        x, z = math.cos(a) * rr, math.sin(a) * rr * alonga
        base.append(V(c) + q @ V((x * 0.95, -esp * 0.7, z * 0.95)))
        meio.append(V(c) + q @ V((x, esp * 0.3, z)))
        topo.append(V(c) + q @ V((x * 0.66, esp, z * 0.66)))
    O.aneis(no_, [base, meio, topo], mat, fn, smooth=False)


def domo(no_, c, rx, ry, rz, fn, lados=8, aneis_n=3, jit=0.0, sem=0, mat=PECAS, smooth=False, exp=1.0):
    """O meio ovo facetado: a base em `c`, o alto em +Y."""
    rnd = random.Random(sem)
    t = bmesh.new()
    rings = []
    for i in range(aneis_n):
        phi = (math.pi / 2.0) * i / aneis_n
        f, h = math.cos(phi) ** exp, math.sin(phi)
        ring = []
        for k in range(lados):
            a = (k + 0.5 * (i % 2)) * TAU / lados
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


def caixa(no_, c, s, fn, mat=PECAS, afina=1.0):
    """A caixa de centro `c` e tamanho `s` (x, y, z); `afina`: o lado de +Z encolhe."""
    c = V(c)
    hx, hy, hz = s[0] * 0.5, s[1] * 0.5, s[2] * 0.5
    r0 = [c + V((-hx, -hy, -hz)), c + V((hx, -hy, -hz)), c + V((hx, hy, -hz)), c + V((-hx, hy, -hz))]
    r1 = [c + V((-hx * afina, -hy * afina, hz)), c + V((hx * afina, -hy * afina, hz)),
          c + V((hx * afina, hy * afina, hz)), c + V((-hx * afina, hy * afina, hz))]
    O.aneis(no_, [r0, r1], mat, fn, smooth=False)


def oito(z, w, yt, yb, y0=0.0):
    """A seção de oito pontas de um corpo blocado, em Z: a meia largura `w`, o alto `yt` e o fundo `yb` (de `y0`)."""
    ym = yb + 0.58 * (yt - yb)
    yo = ym + 0.62 * (yt - ym)
    return [V((-w, y0 + ym, z)), V((-w * 0.82, y0 + yo, z)), V((-w * 0.4, y0 + yt, z)), V((w * 0.4, y0 + yt, z)),
            V((w * 0.82, y0 + yo, z)), V((w, y0 + ym, z)), V((w * 0.62, y0 + yb, z)), V((-w * 0.62, y0 + yb, z))]


def interp(xs, ys, x):
    if x <= xs[0]:
        return ys[0]
    for i in range(len(xs) - 1):
        if x <= xs[i + 1]:
            t = (x - xs[i]) / (xs[i + 1] - xs[i])
            return ys[i] + (ys[i + 1] - ys[i]) * t
    return ys[-1]


def circulo(c, r, n, y=0.0):
    return [V((c[0] + r * math.cos(k * TAU / n), c[1] + y, c[2] + r * math.sin(k * TAU / n))) for k in range(n + 1)]


# ================================================================ o patinador-água

def patinador_agua():
    y0 = 0.36  # o meio do corpo acima da água
    corpo = O.no("Corpo", (0.0, y0, 0.0))
    zs = [-0.42, -0.35, -0.22, -0.05, 0.12, 0.27, 0.4, 0.52, 0.62]
    rs = [0.07, 0.15, 0.205, 0.22, 0.185, 0.13, 0.085, 0.055, 0.035]
    ys = [0.0, 0.0, 0.0, 0.0, 0.01, 0.03, 0.06, 0.1, 0.15]
    barriga = pele("#7fb4ae", "#e4efd8", y0 - 0.13, y0 - 0.02, 0.3, gasto="#5f9a98", escala=6.0, sem=1)
    # a gota: gorda na frente, o rabo fino e erguido atrás
    O.tubo(corpo, [V((0.0, y0 + y, z)) for y, z in zip(ys, zs)], rs, PECAS, barriga, lados=8, secao=(0.8, 1.0),
           cima=(0, 1, 0), ponta=True, smooth=False)
    # as três placas, a de trás por baixo da da frente, com a beira de trás erguida
    placa = O.cor_fn("#2f6f78", aspero=0.25, gasto="#4a949a", gasto_escala=5.0, sem=2)
    fresta = noite("#4f9c98", "#3dffe0")
    for z0, z1 in ((0.1, 0.4), (-0.15, 0.16), (-0.4, -0.1)):
        secs = []
        for u in (0.0, 0.5, 1.0):
            z = z0 + (z1 - z0) * u
            r = interp(zs, rs, z)
            sobe = 0.022 + 0.04 * u
            secs.append(((0.0, y0 + interp(zs, ys, z), z), r + sobe, r * 0.8 + sobe))
        telha(corpo, secs, placa, n=4, esp=0.035, arco=165.0)
    for z in (-0.13, 0.13):  # as frestas entre as placas acendem de noite
        r = interp(zs, rs, z) + 0.012
        telha(corpo, [((0.0, y0 + interp(zs, ys, z), z - 0.035), r, r * 0.8), ((0.0, y0 + interp(zs, ys, z), z + 0.05), r, r * 0.8)],
              liso("#4f9c98", 0.3), n=4, esp=0.02, arco=150.0, mat=fresta)
    # os dois olhos e a lanterna do rabo
    for sx in (-1.0, 1.0):
        O.bolha(corpo, (sx * 0.1, y0 + 0.035, -0.37), (0.05, 0.05, 0.05), luz("#7dfff0"), liso("#c8fff8", 0.25), sub=2,
                ruido=0.0)
    O.bolha(corpo, (0.0, y0 + 0.175, 0.66), (0.045, 0.045, 0.045), luz("#7dfff0"), liso("#c8fff8", 0.25), sub=2, ruido=0.0)
    nos = [corpo]
    perna = O.cor_fn("#8fb8b4", aspero=0.3, gasto="#6a9a9a", gasto_escala=6.0, sem=3)
    boia = pele("#d7e6cf", "#8fb0a0", -0.03, 0.04, 0.35, gasto="#b9d2bc", escala=9.0, sem=4)
    aro = noite("#8fd6cc", "#3dffe0")
    for nome, sx, sz in (("FE", -1.0, -1.0), ("FD", 1.0, -1.0), ("TE", -1.0, 1.0), ("TD", 1.0, 1.0)):
        quadril = V((sx * 0.15, y0 + 0.02, sz * 0.12 - 0.02))
        ang = R(38.0) if sz < 0 else R(42.0)
        fora = V((sx * math.cos(ang), 0.0, sz * math.sin(ang)))
        comp = 1.2 if sz < 0 else 1.3
        joelho = quadril + fora * comp * 0.4 + V((0.0, 0.38, 0.0))
        pe = V((quadril.x + fora.x * comp, 0.0, quadril.z + fora.z * comp))
        p = O.no("Perna_" + nome, quadril)
        O.tubo(p, [quadril, joelho], [0.068, 0.05], PECAS, perna, lados=5, smooth=False)
        O.tubo(p, [joelho, pe + V((0.0, 0.05, 0.0))], [0.05, 0.03], PECAS, perna, lados=5, smooth=False)
        domo(p, joelho - V((0.0, 0.035, 0.0)), 0.085, 0.11, 0.085, placa, lados=5, aneis_n=2)
        # o disco flutuador, com o aro que acende de noite
        rings = []
        for f, y in ((0.7, -0.035), (1.0, 0.0), (0.92, 0.045), (0.4, 0.06)):
            rings.append([pe + V((math.cos(k * TAU / 10) * 0.18 * f, y, math.sin(k * TAU / 10) * 0.18 * f)) for k in range(10)])
        O.aneis(p, rings, PECAS, boia, smooth=False)
        O.tubo(p, circulo(pe, 0.125, 10, 0.055), [0.014] * 11, aro, liso("#8fd6cc", 0.3), lados=4, tampa0=False)
        nos.append(p)
    O.sombrear(nos, raios=14, dist=0.5, forca=0.55, chao_y=-50.0)
    return nos


# ================================================================ a lesma-bolha

def lesma_bolha():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    zs = [-0.62, -0.5, -0.3, -0.05, 0.2, 0.45, 0.65, 0.8, 0.92]
    rs = [0.17, 0.23, 0.27, 0.28, 0.27, 0.235, 0.175, 0.105, 0.05]
    alt = 0.68  # o corpo é mais baixo do que largo

    def cy(z):
        return interp(zs, rs, z) * alt * 0.9

    mole = O.cor_fn("#a69a58", aspero=0.35, gasto="#807a3e", gasto_escala=5.0, terra="#4a4130", terra_alto=0.08, sem=5)
    O.tubo(corpo, [V((0.0, cy(z), z)) for z in zs], rs, PECAS, mole, lados=10, secao=(alt, 1.0), cima=(0, 1, 0),
           ponta=True)
    # a saia do pé, rente ao lodo
    saia = O.cor_fn("#cdbf8c", aspero=0.4, terra="#5a4e38", terra_alto=0.05, sem=6)
    O.tubo(corpo, [V((0.0, 0.035, z * 1.03)) for z in zs], [r * 1.16 for r in rs], PECAS, saia, lados=10,
           secao=(0.16, 1.0), cima=(0, 1, 0), ponta=True)
    # as seis faixas de quitina, cada uma com a beira de trás erguida
    faixa = O.cor_fn("#3d3a22", aspero=0.3, gasto="#625a30", gasto_escala=5.0, sem=7)
    for k in range(6):
        z0 = -0.5 + k * 0.205
        secs = []
        for u in (0.0, 0.5, 1.0):
            z = z0 + 0.25 * u
            r = interp(zs, rs, z)
            sobe = 0.03 + 0.035 * u
            secs.append(((0.0, cy(z), z), r + sobe, r * alt + sobe))
        telha(corpo, secs, faixa, n=5, esp=0.04, arco=172.0)
    # as pintas dos lados acendem de noite
    pinta = noite("#c8c487", "#4dffc0")
    for sx in (-1.0, 1.0):
        for z in (-0.36, -0.06, 0.24, 0.54):
            O.bolha(corpo, (sx * interp(zs, rs, z) * 1.0, 0.1, z), (0.03, 0.03, 0.03), pinta, liso("#c8c487", 0.3),
                    sub=1, ruido=0.0)
    nos = [corpo]
    # a cabeça: a cunha mole, a placa da testa e os dois talos de olho
    pesc = V((0.0, 0.12, -0.56))
    cabeca = O.no("Cabeca", pesc, corpo)
    O.aneis(cabeca, [oito(-0.5, 0.2, 0.31, 0.0), oito(-0.7, 0.225, 0.29, 0.0), oito(-0.88, 0.16, 0.19, 0.01),
                     oito(-0.98, 0.07, 0.1, 0.03)], PECAS, mole, smooth=False)
    telha(cabeca, [((0.0, 0.14, -0.62), 0.2, 0.2), ((0.0, 0.13, -0.76), 0.19, 0.185), ((0.0, 0.09, -0.9), 0.13, 0.13)],
          faixa, n=4, esp=0.035, arco=150.0)
    for sx in (-1.0, 1.0):
        pe = V((sx * 0.1, 0.27, -0.78))
        topo = V((sx * 0.21, 0.56, -0.9))
        O.tubo(cabeca, [pe, pe.lerp(topo, 0.55) + V((sx * 0.02, 0.0, -0.02)), topo], [0.034, 0.026, 0.022], PECAS, mole,
               lados=5, smooth=False)
        O.bolha(cabeca, topo + V((0.0, 0.03, 0.0)), (0.05, 0.05, 0.05), luz("#7dffb8"), liso("#c8ffe0", 0.25), sub=1,
                ruido=0.0)
    nos.append(cabeca)
    # as três bolsas das costas: a pele de ver através e o miolo aceso
    membrana = transl("#58e8c0", 0.5)
    for i, (z, r) in enumerate(((-0.3, 0.19), (0.06, 0.225), (0.42, 0.2))):
        pe_y = cy(z) + interp(zs, rs, z) * alt + 0.035
        b = O.no("Bolsa_%d" % (i + 1), (0.0, pe_y, z), corpo)
        O.bolha(b, (0.0, pe_y + r * 0.78, z), (r, r, r), membrana, liso("#58e8c0", 0.15), sub=3, ruido=0.0)
        O.tubo(b, circulo((0.0, pe_y, z), r * 0.62, 8, 0.02), [0.028] * 9, PECAS, faixa, lados=3, tampa0=False,
               smooth=False)
        m = O.no("Miolo_%d" % (i + 1), (0.0, pe_y + r * 0.7, z), b)
        O.bolha(m, (0.0, pe_y + r * 0.7, z), (r * 0.42, r * 0.42, r * 0.42), luz("#58ffb0"), liso("#b8ffd8", 0.3),
                sub=2, ruido=0.12, sem=i)
        nos += [b, m]
    O.sombrear([corpo, cabeca], raios=14, dist=0.5, forca=0.55)
    acertar_transl()
    return nos


# ================================================================ o sapo-sino

SAPO = 1.25  # a escala do sapo


def sapo_sino():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    # a cunha: a boca larga e reta na frente, o alto nos olhos, a ponta atrás
    secs = [(-0.5, 0.44, 0.25, -0.2), (-0.4, 0.53, 0.37, -0.3), (-0.12, 0.47, 0.44, -0.34), (0.18, 0.33, 0.36, -0.3),
            (0.42, 0.17, 0.22, -0.2), (0.56, 0.05, 0.1, -0.1)]
    couro = pele("#3f6b36", "#d2cd9a", -0.2, 0.08, 0.3, gasto="#7d8c3a", escala=5.0, sem=8)
    O.aneis(corpo, [oito(*s) for s in secs], PECAS, couro, smooth=False)
    zs = [s[0] for s in secs]
    # a boca: o risco escuro de lado a lado, com o beiço claro em cima
    caixa(corpo, (0.0, 0.065, -0.505), (0.84, 0.04, 0.03), liso("#0e150e", 0.6))
    caixa(corpo, (0.0, 0.11, -0.51), (0.9, 0.05, 0.045), liso("#b4bc68", 0.3))
    for sx in (-1.0, 1.0):
        caixa(corpo, (sx * 0.485, 0.09, -0.42), (0.03, 0.04, 0.17), liso("#0e150e", 0.6))
    # os olhos no alto, com a conta acesa
    palpebra = O.cor_fn("#7d8f42", aspero=0.3, gasto="#557538", gasto_escala=8.0, sem=9)
    for sx in (-1.0, 1.0):
        domo(corpo, (sx * 0.3, 0.33, -0.28), 0.135, 0.19, 0.14, palpebra, lados=6, aneis_n=2)
        O.bolha(corpo, (sx * 0.335, 0.44, -0.375), (0.055, 0.06, 0.055), luz("#ffd866"), liso("#fff0b0", 0.25), sub=2,
                ruido=0.0)
    # as placas: a da testa, as do lombo e as dos ombros
    placa = O.cor_fn("#27482f", aspero=0.25, gasto="#4c7044", gasto_escala=6.0, sem=10)
    escudo(corpo, (0.0, 0.405, -0.3), (0.0, 1.0, -0.25), 0.15, 0.05, placa, lados=5, sem=1, giro=R(90.0))
    for k, (z, r) in enumerate(((-0.08, 0.17), (0.14, 0.145), (0.32, 0.115), (0.46, 0.08))):
        y = interp(zs, [s[2] for s in secs], z)
        escudo(corpo, (0.0, y + 0.01, z), (0.0, 1.0, 0.28), r, 0.055, placa, lados=6, sem=2 + k, alonga=1.15)
    for sx in (-1.0, 1.0):
        escudo(corpo, (sx * 0.31, 0.33, -0.02), (sx * 0.7, 0.75, 0.1), 0.14, 0.045, placa, lados=5, sem=7)
        escudo(corpo, (sx * 0.24, 0.28, 0.24), (sx * 0.7, 0.75, 0.2), 0.105, 0.04, placa, lados=5, sem=8)
    # as pintas dos lados acendem de noite (o dourado do sino)
    pinta = noite("#93a85a", "#ffd24a")
    for sx in (-1.0, 1.0):
        for z in (-0.28, -0.06, 0.16, 0.34):
            w = interp(zs, [s[1] for s in secs], z)
            O.bolha(corpo, (sx * w * 0.97, 0.13, z), (0.035, 0.04, 0.04), pinta, liso("#93a85a", 0.3), sub=1, ruido=0.0)
    # as quatro patas curtas, debaixo d'água
    pata = pele("#3a5530", "#a7a77a", -0.4, -0.15, 0.35, sem=11)
    for sx in (-1.0, 1.0):
        O.tubo(corpo, [V((sx * 0.36, -0.12, -0.3)), V((sx * 0.5, -0.28, -0.38)), V((sx * 0.5, -0.36, -0.5))],
               [0.085, 0.07, 0.05], PECAS, pata, lados=5, smooth=False)
        escudo(corpo, (sx * 0.5, -0.38, -0.57), (0.0, 1.0, 0.0), 0.12, 0.03, pata, lados=5, sem=3, torto=0.05)
        O.tubo(corpo, [V((sx * 0.3, -0.12, 0.12)), V((sx * 0.52, -0.2, 0.34)), V((sx * 0.46, -0.32, 0.06))],
               [0.12, 0.1, 0.07], PECAS, pata, lados=5, smooth=False)
        escudo(corpo, (sx * 0.5, -0.38, -0.02), (0.0, 1.0, 0.0), 0.15, 0.03, pata, lados=5, sem=4, torto=0.05, alonga=1.3)
    # a bolsa da garganta (o jogo a infla pela escala e troca a cor)
    garganta = V((0.0, -0.06, -0.44))
    saco = O.no("Saco", garganta, corpo)
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=3, radius=1.0)
    for v in t.verts:
        d = v.co.normalized()
        gomo = 1.0 + 0.035 * math.cos(8.0 * math.atan2(d.x, d.y))  # os gomos, em volta do eixo de Z
        v.co = V((d.x * 0.37 * gomo, d.y * 0.36 * gomo, d.z * 0.36)) + V((0.0, -0.02, -0.76))
    O.anexar(saco, t, PECAS, liso("#d8d8d8", 0.3))
    O.sombrear([corpo], raios=14, dist=0.5, forca=0.55, chao_y=-50.0)
    for n in (corpo, saco):  # (feito em 1 m; fica em 1,25 m para se ler de longe)
        bmesh.ops.scale(n.bm, vec=(SAPO, SAPO, SAPO), verts=n.bm.verts)
        n.pivo = n.pivo * SAPO
    return [corpo, saco]


# ================================================================ a tartaruga-ilha

CA, CB, CH = 4.0, 4.8, 2.15  # a carapaça: a meia largura, o meio comprimento e a altura da beira ao alto
CY = -0.55  # a beira do casco, embaixo da linha d'água


def casco_p(th, phi):
    """O ponto do casco: `th` em volta (0 em +X, 90° em +Z), `phi` da beira (0) ao alto (90°)."""
    f = math.cos(phi) ** 0.72
    return V((math.cos(th) * CA * f, CY + CH * math.sin(phi) ** 0.92, math.sin(th) * CB * f))


def casco_n(th, phi):
    e = 0.02
    phi = min(max(phi, 0.03), math.pi / 2.0 - 0.06)
    n = (casco_p(th + e, phi) - casco_p(th - e, phi)).cross(casco_p(th, phi + e) - casco_p(th, phi - e)).normalized()
    return n if n.y > 0.0 else -n


def casco_em(x, z):
    """(th, phi) do ponto do casco em cima de (x, z)."""
    th = math.atan2(z / CB, x / CA)
    f = min(1.0, math.hypot(x / CA, z / CB))
    return th, math.acos(f ** (1.0 / 0.72))


def tartaruga_ilha():
    rnd = random.Random(31)
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    # a barriga, debaixo d'água
    lados = 18
    O.aneis(corpo, [[V((math.cos(k * TAU / lados) * CA * f, y, math.sin(k * TAU / lados) * CB * f)) for k in range(lados)]
                    for f, y in ((0.45, CY - 1.35), (0.8, CY - 0.95), (0.97, CY - 0.4), (1.0, CY + 0.02))], PECAS,
            pele("#20281f", "#6f6b4c", CY - 1.2, CY - 0.5, 0.45, sem=12), smooth=False)
    # o casco de baixo das placas: o domo facetado; as frestas entre as placas acendem de leve de noite
    fresta = noite("#20281f", "#04130f")
    t = bmesh.new()
    rings = []
    for i, g in enumerate((0.0, 15.0, 32.0, 50.0, 68.0)):
        rings.append([t.verts.new(casco_p((k + 0.5 * (i % 2)) * TAU / lados, R(g)) * (1.0 + 0.02 * rnd.uniform(-1, 1)))
                      for k in range(lados)])
    alto = t.verts.new(V((0.0, CY + CH * 0.985, 0.0)))
    for i in range(len(rings) - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    for k in range(lados):
        t.faces.new((rings[-1][k], rings[-1][(k + 1) % lados], alto))
    t.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(corpo, t, fresta, liso("#20281f", 0.45), smooth=False)

    # as placas: cinco no lombo, quatro de cada lado e as da beira; musgo em cima, lodo na linha d'água
    placa = O.cor_fn("#4a523a", aspero=0.4, gasto="#6d7252", gasto_escala=0.9, terra="#232b24", terra_alto=0.3,
                     poeira="#5a7d38", poeira_forca=0.6, sem=13)
    k = 0
    for z, r in ((-3.35, 0.98), (-1.75, 1.12), (0.0, 1.2), (1.75, 1.12), (3.35, 0.98)):
        th, phi = casco_em(0.0, z)
        escudo(corpo, casco_p(th, phi) + V((0.0, 0.05, 0.0)), casco_n(th, phi), r, 0.26, placa, lados=6, sem=20 + k,
               giro=R(30.0), alonga=0.9)
        k += 1
    for sx in (-1.0, 1.0):
        for z, r in ((-3.05, 1.0), (-1.05, 1.18), (1.05, 1.18), (3.05, 1.0)):
            x = sx * (2.25 if abs(z) < 2.0 else 1.85)
            th, phi = casco_em(x, z)
            escudo(corpo, casco_p(th, phi), casco_n(th, phi), r, 0.24, placa, lados=6, sem=20 + k, alonga=1.05)
            k += 1
    for i in range(20):
        th = (i + 0.5) * TAU / 20
        escudo(corpo, casco_p(th, R(9.0)), casco_n(th, R(9.0)) + V((0.0, 0.25, 0.0)), 0.74, 0.2, placa, lados=5,
               sem=20 + k, giro=th)
        k += 1

    # os cristais: os grandes acendem de noite, os pequenos brilham sempre
    cristal_n = noite("#9fe6e0", "#40ffe8")
    cristal_l = luz("#58ffe0")
    for cx, cz, quantos, alto_max in ((-1.2, -1.0, 6, 2.0), (1.5, 1.4, 5, 1.5), (0.6, -2.9, 4, 1.1), (-1.9, 2.4, 4, 1.2),
                                      (2.3, -1.3, 3, 0.9)):
        for q in range(quantos):
            a = rnd.uniform(0.0, TAU)
            d = rnd.uniform(0.0, 0.55) * (0.4 + 0.25 * quantos)
            x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
            th, phi = casco_em(x, z)
            pe = casco_p(th, phi) + V((0.0, 0.05, 0.0))
            h = alto_max * (1.0 - 0.75 * d / (0.55 * (0.4 + 0.25 * quantos))) * rnd.uniform(0.75, 1.0)
            tomba = V((math.cos(a), 0.0, math.sin(a))) * (0.12 + 0.5 * d / 2.0)
            topo = pe + (V((0.0, 1.0, 0.0)) + tomba).normalized() * h
            pequeno = h < 0.75
            O.lamina(corpo, pe - V((0.0, 0.2, 0.0)), topo, 0.1 + 0.11 * h, 0.08 + 0.09 * h,
                     cristal_l if pequeno else cristal_n, liso("#c4f4ee" if pequeno else "#9fe6e0", 0.15), lados=5,
                     sem=rnd.randrange(999), torto=0.2)

    # os fungos: o talo e o chapéu, com as lamelas que acendem de noite
    chapeu = O.cor_fn("#c4a57a", aspero=0.5, gasto="#9a7556", gasto_escala=2.5, sem=14)
    talo = O.cor_fn("#d8cfb0", aspero=0.5, gasto="#b3a27c", gasto_escala=3.0, sem=15)
    lamela = noite("#d8c9a0", "#7dff9a")
    for cx, cz, quantos in ((1.9, -2.4, 4), (-2.3, -0.2, 4), (0.2, 2.5, 4), (2.6, 0.5, 3), (-0.9, 3.6, 3)):
        for q in range(quantos):
            a = rnd.uniform(0.0, TAU)
            d = rnd.uniform(0.15, 0.95)
            x, z = cx + math.cos(a) * d, cz + math.sin(a) * d
            th, phi = casco_em(x, z)
            pe = casco_p(th, phi)
            h = rnd.uniform(0.35, 1.05) * (1.15 - 0.4 * d)
            rc = h * rnd.uniform(0.55, 0.8)
            topo = pe + V((math.cos(a) * 0.1, h, math.sin(a) * 0.1))
            O.tubo(corpo, [pe - V((0.0, 0.15, 0.0)), pe.lerp(topo, 0.5) + V((0.03, 0.0, 0.02)), topo],
                   [0.1 * h + 0.03, 0.075 * h + 0.025, 0.07 * h + 0.02], PECAS, talo, lados=5, smooth=False)
            domo(corpo, topo - V((0.0, 0.02, 0.0)), rc, rc * 0.5, rc, chapeu, lados=7, aneis_n=2, jit=0.06,
                 sem=rnd.randrange(999), exp=0.7)
            O.aneis(corpo, [[topo + V((math.cos(j * TAU / 7) * rc * f, y, math.sin(j * TAU / 7) * rc * f)) for j in range(7)]
                            for f, y in ((0.2, -0.1), (0.93, -0.035))], lamela, liso("#d8c9a0", 0.5), smooth=False)

    # as moitas de junco e os montes de musgo: de longe, uma ilha
    junco = O.cor_fn("#5d7a38", aspero=0.6, gasto="#7d8a45", gasto_escala=2.0, sem=16)
    for cx, cz in ((-0.4, 1.0), (1.2, -0.6), (-2.6, -1.9), (0.9, 3.5), (-1.5, -3.2)):
        for q in range(6):
            a = rnd.uniform(0.0, TAU)
            d = rnd.uniform(0.0, 0.4)
            th, phi = casco_em(cx + math.cos(a) * d, cz + math.sin(a) * d)
            pe = casco_p(th, phi)
            h = rnd.uniform(0.7, 1.5)
            O.lamina(corpo, pe - V((0.0, 0.15, 0.0)), pe + V((math.cos(a) * 0.35 * h * d * 2.0, h, math.sin(a) * 0.35 * h * d * 2.0)),
                     0.06, 0.035, PECAS, junco, lados=3, sem=rnd.randrange(999), torto=0.1)
    musgo = O.cor_fn("#46682f", aspero=0.8, gasto="#5f7a35", gasto_escala=1.5, sem=17)
    for i in range(9):
        a = rnd.uniform(0.0, TAU)
        d = rnd.uniform(0.2, 0.8)
        th, phi = casco_em(math.cos(a) * d * CA * 0.9, math.sin(a) * d * CB * 0.9)
        r = rnd.uniform(0.35, 0.75)
        domo(corpo, casco_p(th, phi) + V((0.0, 0.08, 0.0)), r, r * 0.4, r * 1.2, musgo, lados=6, aneis_n=2, jit=0.12,
             sem=i)

    # o rabo curto
    couro = pele("#5f6a50", "#a3a37a", CY - 1.0, CY - 0.2, 0.4, gasto="#454e3c", escala=1.2, sem=18)
    O.tubo(corpo, [V((0.0, -0.95, 4.2)), V((0.0, -0.95, 5.0)), V((0.0, -1.0, 5.6))], [0.6, 0.42, 0.16], PECAS, couro,
           lados=6, secao=(0.7, 1.0), cima=(0, 1, 0), ponta=True, smooth=False)
    nos = [corpo]

    # a cabeça pesada: o pescoço grosso, o crânio em cunha com o bico e as placas da testa
    pesc = V((0.0, -0.8, -4.1))
    cabeca = O.no("Cabeca", pesc, corpo)
    hy = -0.78
    O.tubo(cabeca, [pesc, V((0.0, hy, -4.8)), V((0.0, hy, -5.5))], [0.74, 0.7, 0.64], PECAS, couro, lados=8,
           secao=(0.82, 1.0), cima=(0, 1, 0), smooth=False)
    cara = pele("#5c6849", "#b6b384", hy - 0.3, hy - 0.02, 0.4, gasto="#434c38", escala=1.5, sem=19)
    cranio = [(-5.25, 0.68, 0.5, -0.5), (-5.8, 0.88, 0.68, -0.58), (-6.5, 0.82, 0.62, -0.55), (-7.0, 0.6, 0.42, -0.5),
              (-7.35, 0.4, 0.22, -0.44), (-7.52, 0.22, 0.02, -0.42)]
    O.aneis(cabeca, [oito(z, w, yt, yb, hy) for z, w, yt, yb in cranio], PECAS, cara, smooth=False)
    for sx in (-1.0, 1.0):  # o risco da boca, dos lados até o bico
        boca = [V((sx * w * 0.84, hy + yb + 0.3 * (yt - yb), z)) for z, w, yt, yb in cranio[1:]]
        O.tubo(cabeca, boca, [0.05, 0.05, 0.045, 0.04, 0.03], PECAS, liso("#141a12", 0.6), lados=4, smooth=False)
    testa = O.cor_fn("#333b2b", aspero=0.35, gasto="#565c42", gasto_escala=1.6, poeira="#4d6b33", poeira_forca=0.35,
                     sem=20)
    escudo(cabeca, (0.0, hy + 0.7, -5.95), (0.0, 1.0, -0.05), 0.66, 0.16, testa, lados=6, sem=51, alonga=1.2)
    escudo(cabeca, (0.0, hy + 0.5, -6.85), (0.0, 1.0, -0.35), 0.45, 0.13, testa, lados=5, sem=52, giro=R(90.0))
    for sx in (-1.0, 1.0):
        escudo(cabeca, (sx * 0.68, hy + 0.5, -6.1), (sx * 0.75, 0.7, -0.1), 0.42, 0.14, testa, lados=5, sem=53)
        O.bolha(cabeca, (sx * 0.84, hy + 0.2, -6.5), (0.09, 0.13, 0.16), luz("#ffd866"), liso("#fff0b0", 0.25), sub=2,
                ruido=0.0)
        caixa(cabeca, (sx * 0.14, hy + 0.235, -7.3), (0.09, 0.05, 0.14), liso("#10140f", 0.7))
    K_narina = K.NoBuilder("Narina", (0.0, hy + 0.3, -7.3), cabeca, vazio=True)
    nos += [cabeca, K_narina]

    # as quatro nadadeiras em remo: finas no ombro, largas perto da ponta, com três placas em cima
    for nome, raiz, rumo, comp, larg in (("FE", (-3.1, -0.9, -2.9), (-0.86, 0.0, -0.5), 3.9, 1.9),
                                         ("FD", (3.1, -0.9, -2.9), (0.86, 0.0, -0.5), 3.9, 1.9),
                                         ("TE", (-2.8, -0.9, 3.1), (-0.74, 0.0, 0.67), 3.0, 1.6),
                                         ("TD", (2.8, -0.9, 3.1), (0.74, 0.0, 0.67), 3.0, 1.6)):
        raiz = V(raiz)
        d = V(rumo).normalized()
        n = O.no("Nadadeira_" + nome, raiz, corpo)
        us = [0.0, 0.18, 0.42, 0.68, 0.88, 1.0]
        ls = [0.5, 0.55, 0.8, 1.0, 0.85, 0.42]
        pts = [raiz + d * comp * u for u in us]
        O.tubo(n, pts, [w * larg * 0.5 for w in ls], PECAS, couro, lados=8, secao=(0.34, 1.0), cima=(0, 1, 0),
               smooth=False)
        for u, f in ((0.36, 0.3), (0.62, 0.36), (0.84, 0.3)):
            escudo(n, raiz + d * comp * u + V((0.0, interp(us, ls, u) * larg * 0.5 * 0.34, 0.0)), (0.0, 1.0, 0.0),
                   larg * f, 0.1, testa, lados=5, sem=60 + int(u * 10), giro=math.atan2(d.z, d.x))
        nos.append(n)
    O.sombrear([x for x in nos if not x.vazio], raios=12, dist=2.5, forca=0.6, chao_y=-50.0)
    return nos


BICHOS = {"patinador_agua": patinador_agua, "lesma_bolha": lesma_bolha, "sapo_sino": sapo_sino,
          "tartaruga_ilha": tartaruga_ilha}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
