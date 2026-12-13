#!/usr/bin/env python3
"""A fauna da floresta (relatório §310, a lista dele): três bichos comuns e um gigante raro, pelo kit orgânico
(tools/kit_organico.py, PADRAO-MODELOS §6). Formas blocadas, placas de quitina de face reta, poucos membros e os
detalhes de luz: a cor nos vértices no material `pecas`, as luzes de sempre em `luz_<cor>`, as que acendem de noite
em `noite_<cor do dia>` e o bulbo de ver através em `transl_<cor>`.

- o besouro-lanterna (`besouro_lanterna`, 0,5 m): o corpo ovalado escuro de três placas (a cabeça, o escudo e os
  élitros), o bulbo traseiro de ver através com o miolo aceso (`Brilho_verde` e `Brilho_ambar`: o jogo fica com um
  dos dois por bando e o encolhe para piscar) e seis pernas simples em dois trios (`Pernas_A`, `Pernas_B`: o passo
  de tripé). O pivô é a barriga no meio do corpo: no tronco, é o ponto da casca em que ele pisa.
- o louva-galho (`louva_galho`, 2,1 m de pé): a vara de cilindros chanfrados com nós de madeira (`Corpo`, o pivô no
  quadril), a cabeça de triângulo com dois olhos acesos (`Cabeca`), as duas garras dobradas (`Garra_E`, `Garra_D`, o
  pivô no ombro) e quatro pernas finas (`Perna_FE`, `Perna_FD`, `Perna_TE`, `Perna_TD`, o pivô no quadril). O pivô
  do modelo é o chão embaixo do quadril.
- o planador-folha (`planador_folha`, 1 m): o lagarto chato (`Corpo`), as duas abas duras de folha (`Aba_E`,
  `Aba_D`, o pivô na raiz delas: giram em volta do eixo do corpo) e a cauda reta com o leme (`Cauda`, o pivô na
  base). O pivô do modelo é a barriga no meio do corpo (no tronco, a casca).
- o andarilho-copa (`andarilho_copa`, 36 m de alto): o domo de placas de casca e musgo com a barriga acesa (`Corpo`,
  o pivô no meio da barriga, a 30 m do chão), quatro pernas de tronco em dois pedaços (`Coxa_<FE|FD|TE|TD>`, o pivô
  no quadril, e `Canela_<..>`, filha da coxa, o pivô no joelho: as duas correm por -Y, e o joelho dobra em volta do X
  da coxa), o pé de raízes (`Pe_<..>`, filho da canela, o pivô no tornozelo) e os oito bichinhos que voam em volta
  (`Voador_1` a `Voador_8`, o pivô no meio de cada um). O pivô do modelo é o chão embaixo do meio do corpo.

Coordenadas do Godot (Y para cima, -Z a frente), em metros.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_floresta.py \\
      [-- besouro_lanterna louva_galho planador_folha andarilho_copa] [previa=<pasta>]
Saída: assets/fauna/floresta/<id>.glb (com `previa=<pasta>`, também as fotos de prévia do Blender nessa pasta).
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402

V = Vector
TAU = math.tau
R = math.radians
SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fauna", "floresta")
PECAS = O.material("pecas")
CIANO = "#4dffd9"  # as luzes da floresta (flora_alta: a boca das árvores-tubo)
ROSA = "#f259e6"


def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def noite(cor_dia, cor_noite):
    return O.material("noite_" + cor_dia.lstrip("#"), noite=cor_noite)


def transl(cor, alfa):
    return O.material("transl_" + cor.lstrip("#"), noite=alfa)


def liso(cor, aspero=0.6):
    c = O.rgb(cor)

    def fn(co, nrm):
        return (*c, aspero)
    return fn


def quitina(cor, claro, aspero=0.38, escala=7.0, sem=0, cima=None, cima_forca=0.5):
    """A placa de quitina: a cor com o gasto pelo ruído e, nas faces de cima, a cor `cima` (o musgo, o pó)."""
    return O.cor_fn(cor, aspero=aspero, gasto=claro, gasto_escala=escala, poeira=cima, poeira_forca=cima_forca, sem=sem)


# ---------------------------------------------------------------- as formas blocadas


def secao(z, larg, cima, baixo, n=8, y0=0.0, x0=0.0):
    """O anel de `n` pontos no plano XY em `z`: meia elipse para cima (`cima`) e meia para baixo (`baixo`)."""
    pts = []
    for k in range(n):
        a = TAU * k / n
        c, s = math.cos(a), math.sin(a)
        pts.append(V((x0 + larg * c, y0 + (cima if s >= 0.0 else baixo) * s, z)))
    return pts


def casco(no, rings, mat, fn, smooth=False, tampa0=True, tampa1=True):
    """O loft de face reta entre os anéis (a placa de quitina)."""
    O.aneis(no, rings, mat, fn, tampa0=tampa0, tampa1=tampa1, smooth=smooth)


def gema(no, c, raios, mat, fn, sub=1, rot=None, smooth=False):
    """A pedra lapidada: a esfera de poucas faces, com os raios (x, y, z)."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1.0)
    for v in t.verts:
        v.co = V((v.co.x * raios[0], v.co.y * raios[1], v.co.z * raios[2]))
    if rot is not None:
        bmesh.ops.transform(t, matrix=rot, verts=t.verts)
    bmesh.ops.translate(t, vec=V(c), verts=t.verts)
    O.anexar(no, t, mat, fn, smooth)


def placa(no, contorno, esp, mat, fn, encolhe=0.9, smooth=False):
    """A placa: o polígono `contorno` (a face de fora) com a espessura `esp` (o vetor até a face de dentro, que é
    `encolhe` vezes menor)."""
    t = bmesh.new()
    pts = [V(p) for p in contorno]
    cen = sum(pts, V()) / len(pts)
    fora = [t.verts.new(p) for p in pts]
    dentro = [t.verts.new(cen + (p - cen) * encolhe + V(esp)) for p in pts]
    t.faces.new(fora)
    t.faces.new(list(reversed(dentro)))
    n = len(pts)
    for k in range(n):
        k2 = (k + 1) % n
        t.faces.new((fora[k], dentro[k], dentro[k2], fora[k2]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth)


def chanfrado(no, a, b, r0, r1, mat, fn, lados=6, ch=0.22, cima=None, secao_=(1.0, 1.0), no0=0.0, no1=0.0,
              torcao=0.0):
    """O cilindro chanfrado de `a` a `b` (o gomo de madeira): as duas pontas mais finas (`ch`) e, com `no0`/`no1`,
    o nó mais grosso antes de cada ponta."""
    a, b = V(a), V(b)
    d = b - a
    comp = d.length
    u = d / comp
    c = min(0.3 * comp, max(r0, r1) * 0.7)
    pts, rs = [a, a + u * c], [r0 * (1.0 - ch), r0 * (1.0 + no0)]
    if no0 > 0.0:
        pts.append(a + u * c * 2.0)
        rs.append(r0)
    if no1 > 0.0:
        pts.append(b - u * c * 2.0)
        rs.append(r1)
    pts += [b - u * c, b]
    rs += [r1 * (1.0 + no1), r1 * (1.0 - ch)]
    O.tubo(no, pts, rs, mat, fn, lados=lados, cima=cima, secao=secao_, smooth=False, torcao=torcao)


def vara(no, pts, raios, mat, fn, lados=4, ponta=True, cima=None):
    """O tubo fino de face reta (a perna simples, a antena, o fio)."""
    O.tubo(no, pts, raios, mat, fn, lados=lados, ponta=ponta, cima=cima, smooth=False)


def folha(no, raiz, eixo, perp, corda, n, mat, fn, esp=0.008, quilha=0.012, queda=0.0, serra=0.0):
    """A aba de folha, dura: a tira de `n` gomos de `raiz` ao longo de `eixo` (até a ponta), com a meia largura
    `corda(u)` para os dois lados de `perp`, a nervura do meio mais alta (`quilha`), a ponta caindo `queda` e a beira
    de serra (`serra`). Duas faces (a de cima e a de baixo), de face reta."""
    raiz, eixo, perp = V(raiz), V(eixo), V(perp).normalized()
    alto = eixo.cross(perp).normalized()
    if alto.y < 0.0:
        alto = -alto
    t = bmesh.new()
    linhas = []
    for i in range(n + 1):
        u = i / n
        c = raiz + eixo * u - alto * queda * u * u
        w = corda(u)
        dente = serra * (1.0 if i % 2 else -0.4) if 0 < i < n else 0.0
        linha = []
        for lado, alt in ((-1.0, 0.0), (0.0, quilha * (1.0 - 0.7 * u)), (1.0, 0.0)):
            p = c + perp * lado * (w + (dente if lado != 0.0 else 0.0)) + alto * alt
            linha.append((t.verts.new(p), t.verts.new(p - alto * (esp if lado == 0.0 else esp * 0.35))))
        linhas.append(linha)
    for i in range(n):
        for k in range(2):
            a, b, c, d = linhas[i][k], linhas[i][k + 1], linhas[i + 1][k + 1], linhas[i + 1][k]
            t.faces.new((a[0], b[0], c[0], d[0]))
            t.faces.new((d[1], c[1], b[1], a[1]))
        for k in (0, 2):  # as beiras
            a, d = linhas[i][k], linhas[i + 1][k]
            t.faces.new((a[0], d[0], d[1], a[1]))
    for linha in (linhas[0], linhas[-1]):
        for k in range(2):
            a, b = linha[k], linha[k + 1]
            t.faces.new((a[0], b[0], b[1], a[1]))
    bmesh.ops.remove_doubles(t, verts=t.verts, dist=1e-5)
    bmesh.ops.dissolve_degenerate(t, edges=t.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth=False)


def escalar(nos, f):
    """Passa o modelo inteiro para `f` vezes o tamanho (as malhas e os pivôs)."""
    for n in nos:
        n.pivo = n.pivo * f
        if n.bm is not None:
            bmesh.ops.scale(n.bm, vec=(f, f, f), verts=n.bm.verts)


def vidro(nome):
    """Dá o alfa do kit ao material de ver através (o `K.material` não o põe): o jogo lê o alfa da cor importada."""
    m = K.material(nome)
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Alpha"].default_value = O.ALFA.get(nome, 0.45)
    if hasattr(m, "blend_method"):
        m.blend_method = "BLEND"
    return m


# ================================================================ o besouro-lanterna

VERDE_LIMAO = "#b4ff3c"
AMBAR = "#ffa726"


def besouro_lanterna():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    casca = quitina("#1b2233", "#33405c", aspero=0.3, escala=9.0, sem=1)
    borda = quitina("#3d4a66", "#56658a", aspero=0.3, escala=9.0, sem=2)
    baixo = liso("#141822", 0.6)
    y0 = 0.088
    # os élitros: duas placas com a costura no meio (a quilha) e três degraus
    el = [(-0.075, 0.118, 0.07), (-0.03, 0.15, 0.1), (0.045, 0.156, 0.105), (0.11, 0.132, 0.085), (0.15, 0.085, 0.05)]
    casco(corpo, [secao(z, w, c, 0.05, 8, y0) for z, w, c in el], PECAS, casca)
    # a costura dos élitros e as duas frisas de lado: acendem de noite
    frisa = noite("#56658a", "#e6e04a")
    costura = [V((0.0, y0 + c + 0.004, z)) for z, w, c in el]
    vara(corpo, costura, [0.006] * len(costura), frisa, liso("#56658a", 0.3), lados=3, ponta=False)
    for lado in (-1.0, 1.0):
        pts = [V((lado * w * 0.72, y0 + c * 0.7 + 0.006, z)) for z, w, c in el[:-1]]
        vara(corpo, pts, [0.004] * len(pts), frisa, liso("#56658a", 0.3), lados=3, ponta=False)
    # o escudo (o pronoto): a placa mais larga que a base dos élitros, com a beira clara
    casco(corpo, [secao(-0.165, 0.085, 0.045, 0.04, 8, y0 - 0.01), secao(-0.12, 0.128, 0.078, 0.048, 8, y0),
                  secao(-0.065, 0.142, 0.092, 0.05, 8, y0)], PECAS, borda)
    # a cabeça: a cunha com as duas mandíbulas e as antenas
    casco(corpo, [secao(-0.225, 0.035, 0.018, 0.016, 6, y0 - 0.035), secao(-0.19, 0.06, 0.036, 0.028, 6, y0 - 0.025),
                  secao(-0.16, 0.07, 0.04, 0.034, 6, y0 - 0.015)], PECAS, casca)
    for lado in (-1.0, 1.0):
        vara(corpo, [V((lado * 0.02, y0 - 0.045, -0.215)), V((lado * 0.034, y0 - 0.05, -0.245)),
                     V((lado * 0.012, y0 - 0.052, -0.262))], [0.009, 0.007, 0.002], PECAS, liso("#56658a", 0.3))
        vara(corpo, [V((lado * 0.035, y0 - 0.0, -0.2)), V((lado * 0.075, y0 + 0.04, -0.25)),
                     V((lado * 0.12, y0 + 0.03, -0.3))], [0.006, 0.005, 0.003], PECAS, liso("#33405c", 0.4), lados=3)
        gema(corpo, (lado * 0.05, y0 - 0.008, -0.192), (0.014, 0.014, 0.014), PECAS, liso("#0c0e14", 0.15), sub=1)
    # a barriga chata
    casco(corpo, [secao(-0.15, 0.06, 0.02, 0.018, 6, 0.046), secao(0.0, 0.1, 0.02, 0.024, 6, 0.046),
                  secao(0.13, 0.07, 0.02, 0.018, 6, 0.05)], PECAS, baixo)
    # o bulbo traseiro: a casca de ver através (o jogo lê o alfa) e, dentro, o miolo aceso (um nó por cor)
    cb = V((0.0, 0.106, 0.195))
    bulbo = O.no("Bulbo", cb, corpo)
    gema(bulbo, cb, (0.098, 0.085, 0.118), transl("#e9ffb0", 0.42), liso("#e9ffb0", 0.1), sub=1)
    # o colar de quitina onde o bulbo encaixa
    casco(corpo, [secao(0.1, 0.1, 0.075, 0.055, 8, 0.102), secao(0.135, 0.09, 0.07, 0.055, 8, 0.104)], PECAS, borda)
    nos = [corpo, bulbo]
    for nome, cor, clara in (("verde", VERDE_LIMAO, "#e2ff9a"), ("ambar", AMBAR, "#ffd58a")):
        b = O.no("Brilho_" + nome, cb, corpo)
        gema(b, cb, (0.066, 0.056, 0.084), luz(cor), liso(clara, 0.3), sub=1)
        nos.append(b)
    # as seis pernas simples, em dois trios (o passo de tripé): [o lado, o z do quadril, o z do joelho, o z do pé]
    perna = quitina("#232b40", "#3d4a66", aspero=0.35, escala=12.0, sem=3)
    trios = {"A": [(-1.0, -0.1, -0.15, -0.2), (1.0, -0.01, 0.0, 0.01), (-1.0, 0.08, 0.13, 0.2)],
             "B": [(1.0, -0.1, -0.15, -0.2), (-1.0, -0.01, 0.0, 0.01), (1.0, 0.08, 0.13, 0.2)]}
    for nome, pernas in trios.items():
        p = O.no("Pernas_" + nome, (0.0, 0.06, 0.0), corpo)
        for lado, zq, zj, zp in pernas:
            quadril = V((lado * 0.085, 0.056, zq))
            joelho = V((lado * 0.178, 0.1, zj))
            pe = V((lado * 0.225, 0.0, zp))
            vara(p, [quadril, joelho], [0.016, 0.012], PECAS, perna, ponta=False)
            vara(p, [joelho, joelho.lerp(pe, 0.85), pe], [0.011, 0.007, 0.004], PECAS, perna)
        nos.append(p)
    O.sombrear([corpo], raios=16, dist=0.3, forca=0.55)
    return nos


def _besouro():
    nos = besouro_lanterna()
    vidro("transl_e9ffb0")
    return nos


# ================================================================ o louva-galho

MADEIRA = "#5e4654"
MADEIRA_CLARA = "#8d6f6c"
MADEIRA_ESCURA = "#33252f"
MUSGO = "#3f7a62"
OLHO = "#ffb347"


def louva_galho():
    quadril = V((0.0, 0.84, 0.16))
    eixo = V((0.0, 0.945, -0.326)).normalized()  # a vara, 19 graus deitada para a frente
    lado_x = V((1.0, 0.0, 0.0))
    frente = eixo.cross(lado_x).normalized()  # (perpendicular à vara, para a frente e para baixo)
    if frente.z > 0.0:
        frente = -frente
    corpo = O.no("Corpo", quadril)
    rnd = random.Random(31)
    mad = quitina(MADEIRA, MADEIRA_CLARA, aspero=0.8, escala=5.0, sem=4, cima=MUSGO, cima_forca=0.35)
    no_cor = quitina(MADEIRA_ESCURA, MADEIRA, aspero=0.85, escala=8.0, sem=5)

    def ao_longo(s, dx=0.0, df=0.0):
        return quadril + eixo * s + lado_x * dx + frente * df

    # a vara: o abdômen (do quadril para o chão) e o tórax comprido (do quadril para cima), em gomos com nós
    gomos = [(-0.74, -0.52, 0.03, 0.042), (-0.52, -0.28, 0.042, 0.052), (-0.28, -0.06, 0.052, 0.066),
             (-0.06, 0.2, 0.082, 0.078), (0.2, 0.52, 0.056, 0.05), (0.52, 0.86, 0.05, 0.046), (0.86, 1.2, 0.046, 0.05)]
    torto = [(rnd.uniform(-0.012, 0.012), rnd.uniform(-0.012, 0.012)) for _ in range(len(gomos) + 1)]
    for i, (s0, s1, r0, r1) in enumerate(gomos):
        a = ao_longo(s0, *torto[i])
        b = ao_longo(s1, *torto[i + 1])
        chanfrado(corpo, a, b, r0, r1, PECAS, mad, lados=6, no1=0.22 if i != 3 else 0.0, no0=0.12 if i == 3 else 0.0,
                  cima=(1, 0, 0), torcao=rnd.uniform(-0.4, 0.4))
    # a placa do tórax (o escudo de casca onde as pernas prendem) e os tocos de galho
    placa(corpo, [ao_longo(-0.08, -0.075, -0.08), ao_longo(-0.08, 0.075, -0.08), ao_longo(0.1, 0.1, -0.095),
                  ao_longo(0.24, 0.06, -0.075), ao_longo(0.24, -0.06, -0.075), ao_longo(0.1, -0.1, -0.095)],
          frente * 0.03, PECAS, no_cor, encolhe=0.8)
    for s, ang, comp in ((0.52, 2.2, 0.16), (0.86, -1.9, 0.12), (-0.28, 2.9, 0.1), (-0.52, -0.6, 0.08)):
        d = (lado_x * math.cos(ang) + frente * -math.sin(ang) + eixo * 0.9).normalized()
        p0 = ao_longo(s)
        vara(corpo, [p0, p0 + d * comp * 0.6, p0 + d * comp + lado_x * 0.02], [0.022, 0.016, 0.007], PECAS, no_cor,
             lados=5)
    # o líquen: os pontos que acendem de noite, pelos nós
    liquen = noite("#7fae9a", CIANO)
    for s, ang in ((0.2, 0.6), (0.52, -1.0), (0.52, 2.6), (0.86, 1.4), (-0.28, -0.5), (-0.52, 1.9), (1.2, 2.5),
                   (1.2, -0.3)):
        d = lado_x * math.cos(ang) + frente * math.sin(ang)
        gema(corpo, ao_longo(s) + d * 0.06, (0.02, 0.02, 0.02), liquen, liso("#7fae9a", 0.5), sub=1)
    # duas folhas falsas num toco (o disfarce)
    verde = quitina("#2f6b5a", "#3f8a70", aspero=0.6, escala=6.0, sem=6)
    for k, (s, dx) in enumerate(((0.55, 0.13), (0.9, -0.1))):
        r0 = ao_longo(s, dx * 0.6) + eixo * 0.08
        folha(corpo, r0, (lado_x * (1.0 if dx > 0 else -1.0) * 0.14 + eixo * 0.1), eixo, lambda u: 0.035 *
              math.sin(math.pi * (0.15 + 0.85 * u)) ** 0.8 * (1.0 - u * u), 4, PECAS, verde, esp=0.004, quilha=0.008)
    # a cabeça: o triângulo de ponta para baixo, os olhos acesos nos cantos e as antenas de graveto
    topo = ao_longo(1.2)
    cab = O.no("Cabeca", topo, corpo)
    cf = (frente * 0.9 + eixo * 0.3).normalized()  # a cara olha para a frente
    cu = cf.cross(lado_x).normalized()
    if cu.y < 0.0:
        cu = -cu
    cc = topo + eixo * 0.07

    def cara(x, y, z=0.0):
        return cc + lado_x * x + cu * y + cf * z

    placa(cab, [cara(-0.125, 0.085), cara(-0.07, 0.115), cara(0.07, 0.115), cara(0.125, 0.085), cara(0.03, -0.1),
                cara(-0.03, -0.1)], cf * 0.085, PECAS, quitina(MADEIRA_CLARA, MADEIRA, aspero=0.6, sem=7), encolhe=0.72)
    for lado in (-1.0, 1.0):
        gema(cab, cara(lado * 0.105, 0.078, 0.045), (0.034, 0.038, 0.034), luz(OLHO), liso("#ffd9a0", 0.2), sub=1)
        vara(cab, [cara(lado * 0.04, 0.1, 0.02), cara(lado * 0.07, 0.24, -0.04), cara(lado * 0.13, 0.36, -0.1)],
             [0.011, 0.008, 0.004], PECAS, no_cor, lados=4)
        vara(cab, [cara(lado * 0.018, -0.09, 0.07), cara(lado * 0.03, -0.14, 0.09), cara(lado * 0.006, -0.17, 0.085)],
             [0.011, 0.008, 0.003], PECAS, no_cor, lados=4)
    nos = [corpo, cab]
    # as garras dobradas: a coxa desce para a frente, o fêmur grosso sobe com a serra e a tíbia dobra por cima dele
    garra = quitina(MADEIRA, MADEIRA_CLARA, aspero=0.7, escala=6.0, sem=8)
    serra = quitina("#c9b59a", "#e3d3b8", aspero=0.5, sem=9)
    for nome, lado in (("E", -1.0), ("D", 1.0)):
        ombro = ao_longo(1.02, lado * 0.065, 0.045)
        g = O.no("Garra_" + nome, ombro, corpo)
        cot = ombro + frente * 0.2 - eixo * 0.24 + lado_x * lado * 0.03
        pulso = cot + frente * 0.13 + eixo * 0.43 + lado_x * lado * 0.015
        ponta = pulso + frente * 0.075 - eixo * 0.36
        chanfrado(g, ombro, cot, 0.03, 0.026, PECAS, garra, lados=5)
        chanfrado(g, cot, pulso, 0.038, 0.03, PECAS, garra, lados=5, no0=0.3, secao_=(1.0, 0.7))
        chanfrado(g, pulso, ponta, 0.022, 0.014, PECAS, garra, lados=4)
        vara(g, [ponta, ponta + frente * 0.01 - eixo * 0.07 - lado_x * lado * 0.02], [0.012, 0.004], PECAS, serra)
        for k in range(5):  # a serra do fêmur
            p0 = cot.lerp(pulso, 0.2 + 0.16 * k) + frente * 0.03
            vara(g, [p0, p0 + frente * 0.05 - eixo * 0.015], [0.011, 0.003], PECAS, serra, lados=3)
        nos.append(g)
    # as quatro pernas finas: o fêmur sobe até o joelho, a tíbia desce até o chão
    perna = quitina(MADEIRA_ESCURA, MADEIRA, aspero=0.8, escala=8.0, sem=10)
    for nome, lado, dz_q, joelho, pe in (("FE", -1.0, -0.06, (-0.36, 1.0, -0.2), (-0.5, 0.0, -0.42)),
                                         ("FD", 1.0, -0.06, (0.36, 1.0, -0.2), (0.5, 0.0, -0.42)),
                                         ("TE", -1.0, 0.04, (-0.4, 0.98, 0.42), (-0.56, 0.0, 0.66)),
                                         ("TD", 1.0, 0.04, (0.4, 0.98, 0.42), (0.56, 0.0, 0.66))):
        q = quadril + V((lado * 0.055, 0.0, dz_q))
        p = O.no("Perna_" + nome, q)
        j, pe = V(joelho), V(pe)
        chanfrado(p, q, j, 0.026, 0.02, PECAS, perna, lados=5, no1=0.45)
        vara(p, [j, j.lerp(pe, 0.5) + V((lado * 0.02, 0.0, 0.0)), pe + V((0.0, 0.03, 0.0)),
                 pe + V((lado * 0.03, 0.0, -0.05))], [0.018, 0.014, 0.011, 0.005], PECAS, perna, lados=5)
        nos.append(p)
    O.sombrear([corpo, cab], raios=16, dist=0.5, forca=0.5)
    return nos


# ================================================================ o planador-folha

FOLHA = "#2c7262"
FOLHA_CLARA = "#4c9a7c"
FOLHA_PONTA = "#7a4a8c"
BARRIGA = "#d9cfa0"


def planador_folha():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    c_folha, c_clara, c_ponta, c_barriga = O.rgb(FOLHA), O.rgb(FOLHA_CLARA), O.rgb(FOLHA_PONTA), O.rgb(BARRIGA)

    def pele(co, nrm):
        """As costas de folha, a barriga clara."""
        n = noise.fractal(co * 9.0, 0.8, 2.0, 3)
        c = O.mistura(c_folha, c_clara, O.suave(-0.1, 0.4, n))
        if nrm.y < -0.15:
            c = O.mistura(c, c_barriga, O.suave(-0.15, -0.6, nrm.y))
        return (*c, 0.5)

    y0 = 0.062
    # o corpo chato: a cabeça de cunha, o pescoço, os ombros, o quadril
    ss = [(-0.5, 0.022, 0.012, 0.012), (-0.44, 0.058, 0.03, 0.022), (-0.36, 0.082, 0.046, 0.03),
          (-0.28, 0.06, 0.04, 0.03), (-0.16, 0.1, 0.055, 0.036), (0.06, 0.105, 0.06, 0.038), (0.24, 0.078, 0.05, 0.034),
          (0.34, 0.045, 0.036, 0.028)]
    casco(corpo, [secao(z, w, c, b, 8, y0) for z, w, c, b in ss], PECAS, pele)
    # as placas das costas (a quitina em degraus) e a crista do meio
    placas = quitina("#1f5548", FOLHA, aspero=0.4, escala=10.0, sem=11)
    for z0, z1, w0, w1 in ((-0.2, -0.06, 0.07, 0.085), (-0.04, 0.1, 0.088, 0.086), (0.12, 0.26, 0.082, 0.058)):
        placa(corpo, [(-w0, y0 + 0.044, z0), (w0, y0 + 0.044, z0), (w1, y0 + 0.05, z1), (-w1, y0 + 0.05, z1)],
              (0.0, -0.02, 0.0), PECAS, placas, encolhe=1.0)
        placa(corpo, [(-0.012, y0 + 0.07, z0 + 0.01), (0.012, y0 + 0.07, z0 + 0.01), (0.012, y0 + 0.085, z1 - 0.01),
                      (-0.012, y0 + 0.085, z1 - 0.01)], (0.0, -0.035, 0.0), PECAS, placas, encolhe=1.6)
    # os olhos (duas pedras escuras de lado) e as narinas acesas
    for lado in (-1.0, 1.0):
        gema(corpo, (lado * 0.07, y0 + 0.03, -0.37), (0.022, 0.022, 0.03), PECAS, liso("#0d1512", 0.12), sub=1)
        gema(corpo, (lado * 0.022, y0 + 0.022, -0.47), (0.008, 0.008, 0.01), luz(ROSA), liso("#ffc0f0", 0.3), sub=1)
    # as quatro patas curtas, abertas de lado (agarram a casca)
    pata = quitina("#1f5548", FOLHA, aspero=0.5, escala=10.0, sem=12)
    for lado in (-1.0, 1.0):
        for zq, zp in ((-0.17, -0.27), (0.22, 0.31)):
            q = V((lado * 0.08, y0 - 0.01, zq))
            j = V((lado * 0.17, y0 + 0.02, (zq + zp) * 0.5))
            pe = V((lado * 0.23, 0.0, zp))
            vara(corpo, [q, j], [0.02, 0.016], PECAS, pata, ponta=False)
            vara(corpo, [j, pe], [0.015, 0.011], PECAS, pata, ponta=False)
            for k in (-1.0, 0.0, 1.0):  # três dedos
                vara(corpo, [pe + V((0.0, 0.008, 0.0)), pe + V((lado * 0.045, 0.0, -0.03 + 0.035 * k))],
                     [0.008, 0.003], PECAS, liso("#c9b59a", 0.5), lados=3)
    nos = [corpo]
    # as duas abas de folha: duras, com a nervura do meio, as veias que acendem de noite e a ponta acesa
    veia = noite("#6fc0a0", CIANO)

    def cor_aba(co, nrm):
        fora = O.suave(0.3, 0.62, abs(co.x))
        n = noise.fractal(co * 7.0, 0.8, 2.0, 3)
        c = O.mistura(O.mistura(c_folha, c_clara, O.suave(-0.2, 0.5, n)), c_ponta, fora * 0.85)
        if nrm.y < 0.0:
            c = O.mistura(c_barriga, c_ponta, fora * 0.5)
        return (*c, 0.55)

    for nome, lado in (("E", -1.0), ("D", 1.0)):
        raiz = V((lado * 0.085, y0 + 0.02, 0.03))
        aba = O.no("Aba_" + nome, raiz, corpo)
        eixo = V((lado * 0.56, 0.0, 0.17))
        perp = V((-eixo.z, 0.0, eixo.x)).normalized() * lado  # (para trás)
        folha(aba, raiz, eixo, perp, lambda u: 0.235 * (0.72 + 0.28 * math.sin(math.pi * min(1.0, u * 1.6))) *
              (1.0 - u ** 2.2) + 0.004, 7, PECAS, cor_aba, esp=0.012, quilha=0.022, queda=0.03, serra=0.016)
        # a nervura e as veias
        e1 = eixo.normalized()
        for u in (0.18, 0.42, 0.66):
            p0 = raiz + eixo * u + V((0.0, 0.02 * (1.0 - 0.7 * u), 0.0))
            w = 0.2 * (1.0 - u ** 2.2)
            for sent in (-1.0, 1.0):
                vara(aba, [p0, p0 + perp * sent * w * 0.8 + e1 * 0.07 - V((0.0, 0.016 + 0.03 * u * u, 0.0))],
                     [0.006, 0.003], veia, liso("#6fc0a0", 0.4), lados=3, ponta=False)
        vara(aba, [raiz + V((0.0, 0.024, 0.0)), raiz + eixo * 0.5 + V((0.0, 0.006, 0.0)),
                   raiz + eixo * 0.97 - V((0.0, 0.03, 0.0))], [0.009, 0.007, 0.004], veia, liso("#6fc0a0", 0.4),
             lados=3, ponta=False)
        gema(aba, raiz + eixo * 1.0 - V((0.0, 0.028, 0.0)), (0.022, 0.014, 0.022), luz(ROSA), liso("#ffc0f0", 0.3),
             sub=1)
        nos.append(aba)
    # a cauda reta com o leme em pé na ponta
    base = V((0.0, y0 + 0.004, 0.33))
    cauda = O.no("Cauda", base, corpo)
    chanfrado(cauda, base, base + V((0.0, 0.0, 0.3)), 0.036, 0.024, PECAS, pele, lados=6, ch=0.1)
    chanfrado(cauda, base + V((0.0, 0.0, 0.3)), base + V((0.0, 0.0, 0.62)), 0.024, 0.012, PECAS, pele, lados=6, ch=0.1)

    def cor_leme(co, nrm):
        return (*O.mistura(c_folha, c_ponta, O.suave(0.08, 0.2, co.y)), 0.5)

    zb = base.z
    placa(cauda, [(0.006, y0 - 0.03, zb + 0.34), (0.006, y0 + 0.07, zb + 0.4), (0.006, y0 + 0.18, zb + 0.56),
                  (0.006, y0 + 0.13, zb + 0.72), (0.006, y0 + 0.0, zb + 0.66), (0.006, y0 - 0.045, zb + 0.5)],
          (-0.012, 0.0, 0.0), PECAS, cor_leme, encolhe=1.0)
    gema(cauda, (0.0, y0 + 0.185, zb + 0.565), (0.014, 0.02, 0.02), luz(ROSA), liso("#ffc0f0", 0.3), sub=1)
    nos.append(cauda)
    O.sombrear([corpo], raios=16, dist=0.3, forca=0.5)
    escalar(nos, 0.82)
    return nos


# ================================================================ o andarilho-copa

ALTO = 30.0  # m: a barriga do domo acima do chão
COXA = 15.0
CANELA = 18.0
QUADRIL_R = 2.7
QUADRIL_Y = 0.3
PE_R = 9.5
CASCA = "#4a3344"
CASCA_CLARA = "#6e5560"
CASCA_ESCURA = "#2a1d28"
PERNAS = {"FE": -135.0, "FD": -45.0, "TE": 135.0, "TD": 45.0}  # graus em volta de Y (o x = cos, o z = sin)


def _base_perna(h, f, pole):
    """A base (as colunas X, Y, Z) e o joelho de uma perna do quadril `h` ao pé `f`: o -Y da coxa aponta para o
    joelho, que dobra para o lado de `pole`, em volta do X."""
    d = f - h
    dist = min(d.length, COXA + CANELA - 0.01)
    n = d.normalized()
    a = math.acos(max(-1.0, min(1.0, (COXA * COXA + dist * dist - CANELA * CANELA) / (2.0 * COXA * dist))))
    x = n.cross(pole).normalized()
    m = x.cross(n).normalized()
    t = n * math.cos(a) + m * math.sin(a)
    joelho = h + t * COXA
    s = (f - joelho).normalized()

    def base(y_neg):
        y = -y_neg
        z = x.cross(y).normalized()
        return Matrix((x, y, z)).transposed()
    return base(t), base(s), joelho


def _casca_fn(sem, musgo=0.3):
    return quitina(CASCA, CASCA_CLARA, aspero=0.85, escala=0.5, sem=sem, cima=MUSGO, cima_forca=musgo)


def _tronco(no, comp, r0, r1, r_meio, fn, lados=8, aneis_n=11, sem=0, joelho=0.0):
    """Um pedaço de perna no espaço do nó: o tronco de gomos de 0 a -`comp` em Y."""
    pts, rs = [], []
    for i in range(aneis_n + 1):
        u = i / aneis_n
        pts.append(V((0.12 * math.sin(u * 5.0 + sem), -comp * u, 0.12 * math.cos(u * 4.0 + sem * 2.0)) if 0 < i < aneis_n
                     else (0.0, -comp * u, 0.0)))
        r = (r0 * (1 - u) + r1 * u) * (1.0 - 0.42 * math.sin(math.pi * u) * (1.0 - r_meio))
        rs.append(r * (1.0 + (0.1 if i % 2 else 0.0)))
    O.tubo(no, pts, rs, PECAS, fn, lados=lados, cima=(1, 0, 0), smooth=False, torcao=0.6)


def andarilho_copa():
    rnd = random.Random(77)
    centro = V((0.0, ALTO, 0.0))
    corpo = O.no("Corpo", centro)
    rb, hd = 4.5, 3.5

    def domo(th, fi, fora=0.0):
        """O ponto do domo: `th` em volta de Y, `fi` do rim (0) ao topo (pi/2); abaixo do rim, a saia desce reta."""
        if fi >= 0.0:
            r, y = rb * math.cos(fi), hd * math.sin(fi)
            nrm = V((math.cos(th) * math.cos(fi) / rb, math.sin(fi) / hd, math.sin(th) * math.cos(fi) / rb)).normalized()
        else:
            r, y = rb * (1.0 + 0.25 * fi), rb * fi * 0.9
            nrm = V((math.cos(th), -0.2, math.sin(th))).normalized()
        return centro + V((math.cos(th) * r, y, math.sin(th) * r)) + nrm * fora

    # o domo de baixo das placas: escuro (o fundo das frestas), com o musgo em cima
    fundo = O.cor_fn(CASCA_ESCURA, aspero=0.9, gasto="#3a2a3a", gasto_escala=0.6, poeira=MUSGO, poeira_forca=0.75, sem=20)
    rings = []
    for j in range(6):
        fi = R(-4.0 + 86.0 * j / 5.0)
        rings.append([domo(TAU * k / 14 + 0.1 * j, fi, -0.12 + 0.1 * rnd.random()) for k in range(14)])
    casco(corpo, rings, PECAS, fundo, tampa0=False)
    # as placas de casca, em três fiadas de telha: a saia que passa do rim, a do meio e a de cima
    casca = _casca_fn(21, 0.45)
    fiadas = [(11, R(-17.0), R(24.0), 0.34), (9, R(19.0), R(50.0), 0.3), (6, R(45.0), R(71.0), 0.26)]
    for linha, (n, f0, f1, fora) in enumerate(fiadas):
        for k in range(n):
            t0 = TAU * (k + 0.5 * linha) / n + rnd.uniform(-0.05, 0.05)
            dt = TAU / n * rnd.uniform(0.5, 0.6)
            fa, fb = f0 + rnd.uniform(-0.04, 0.04), f1 + rnd.uniform(-0.05, 0.05)
            fm = (fa + fb) * 0.5
            fo = fora + rnd.uniform(-0.06, 0.08)
            cont = [domo(t0 - dt * 0.8, fa, fo * 0.6), domo(t0 + dt * 0.75, fa + 0.03, fo * 0.6),
                    domo(t0 + dt * 1.08, fm, fo), domo(t0 + dt * 0.7, fb, fo * 0.55), domo(t0 - dt * 0.65, fb - 0.03, fo * 0.55),
                    domo(t0 - dt * 1.1, fm + 0.04, fo)]
            cen = sum(cont, V()) / 6.0
            dentro = (centro + V((0.0, 0.6, 0.0)) - cen).normalized()
            placa(corpo, cont, dentro * 0.42, PECAS, casca, encolhe=0.86)
    # o tufo de musgo do topo e os montes pelas costas
    musgo = O.cor_fn("#3f7a62", aspero=0.9, gasto="#5a9a6a", gasto_escala=0.9, sem=22)
    gema(corpo, domo(0.0, R(90.0), -0.25), (2.3, 0.75, 2.3), PECAS, musgo, sub=2)
    for _ in range(7):
        th, fi = rnd.uniform(0, TAU), R(rnd.uniform(38.0, 74.0))
        r = rnd.uniform(0.5, 0.95)
        gema(corpo, domo(th, fi, 0.25), (r, r * 0.5, r), PECAS, musgo, sub=1,
             rot=Matrix.Rotation(rnd.uniform(0, TAU), 4, "Y"))
    # as três chaminés: as bocas de árvore-tubo nas costas, acesas por dentro
    for th, fi, alt, r in ((R(200.0), R(62.0), 2.3, 0.5), (R(330.0), R(56.0), 1.7, 0.42), (R(95.0), R(66.0), 1.3, 0.36)):
        p0 = domo(th, fi, -0.2)
        topo = p0 + V((0.25 * math.cos(th), alt, 0.25 * math.sin(th)))
        O.tubo(corpo, [p0, p0.lerp(topo, 0.5) + V((0.08, 0.0, 0.05)), topo], [r * 1.25, r, r * 0.9], PECAS,
               _casca_fn(23, 0.2), lados=7, smooth=False)
        perfil = [(r * 0.9, 0.0), (r * 1.25, 0.3), (r * 1.9, 0.62), (r * 1.7, 0.6), (r * 1.0, 0.25), (r * 0.5, -0.1)]
        t = bmesh.new()
        vs = [[t.verts.new(topo + V((math.cos(a) * pr, py, math.sin(a) * pr))) for a in (i * TAU / 8 for i in range(8))]
              for pr, py in perfil]
        for i in range(len(vs) - 1):
            for k in range(8):
                f = t.faces.new((vs[i][k], vs[i][(k + 1) % 8], vs[i + 1][(k + 1) % 8], vs[i + 1][k]))
                f.material_index = K.M_IDX[PECAS] if i < 2 else K.M_IDX[luz(CIANO)]
        t.faces.new(list(reversed(vs[-1]))).material_index = K.M_IDX[luz(CIANO)]
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        lay = t.verts.layers.float_color.new(O.COL)
        for v in t.verts:
            v[lay] = (*O.rgb(CASCA_CLARA), 0.7)
        corpo.anexar(t)
    # as prateleiras de fungo no flanco, com as lamelas rosa por baixo
    fungo = O.cor_fn("#8a5a96", aspero=0.7, gasto="#b07ab8", gasto_escala=1.2, sem=24)
    for th, fi, r in ((R(20.0), R(8.0), 1.0), (R(58.0), R(18.0), 0.7), (R(160.0), R(12.0), 0.9), (R(255.0), R(6.0), 1.1),
                      (R(290.0), R(20.0), 0.65)):
        p = domo(th, fi, 0.5)
        fora = V((math.cos(th), 0.0, math.sin(th)))
        lado = V((-fora.z, 0.0, fora.x))
        cont = [p - lado * r - fora * 0.5, p - lado * r * 0.7 + fora * r * 0.6, p + fora * r, p + lado * r * 0.7 + fora * r * 0.6,
                p + lado * r - fora * 0.5]
        placa(corpo, [q + V((0.0, 0.16, 0.0)) for q in cont], (0.0, -0.2, 0.0), PECAS, fungo, encolhe=0.92)
        placa(corpo, [q + V((0.0, -0.05, 0.0)) for q in cont], (0.0, -0.08, 0.0), luz(ROSA), liso("#ffc0f0", 0.4),
              encolhe=0.8)
    # a barriga: o teto fundo, as lamelas acesas em roda, o bico do meio e os fios que pendem do rim
    teto = [[centro + V((math.cos(TAU * k / 14) * r, y, math.sin(TAU * k / 14) * r)) for k in range(14)]
            for r, y in ((rb * 0.97, -0.25), (rb * 0.7, 0.35), (rb * 0.3, 0.75), (0.5, 0.55))]
    casco(corpo, teto, PECAS, liso("#1c1420", 0.9), tampa0=False)
    for k in range(14):
        a = TAU * (k + 0.5) / 14
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        cont = [centro + d * 1.25 + V((0, 0.6, 0)), centro + d * 3.9 + V((0, 0.02, 0)), centro + d * 4.0 + V((0, -0.5, 0)),
                centro + d * 2.6 + V((0, -0.42, 0)), centro + d * 1.3 + V((0, -0.05, 0))]
        placa(corpo, [q + lado * 0.07 for q in cont], lado * -0.14, luz(CIANO), liso("#b9fff0", 0.4), encolhe=1.0)
    O.tubo(corpo, [centro + V((0, 0.5, 0)), centro + V((0, -0.6, 0)), centro + V((0, -1.7, 0))], [1.15, 0.8, 0.32],
           PECAS, _casca_fn(25, 0.0), lados=8, smooth=False)
    gema(corpo, centro + V((0, -1.85, 0)), (0.45, 0.55, 0.45), luz(CIANO), liso("#b9fff0", 0.3), sub=1)
    for k in range(11):
        a = TAU * k / 11 + rnd.uniform(-0.15, 0.15)
        p0 = domo(a, R(-12.0), 0.1)
        comp = rnd.uniform(2.2, 5.5)
        vara(corpo, [p0, p0 + V((0.1, -comp * 0.5, 0.05)), p0 + V((-0.05, -comp, 0.1))], [0.06, 0.045, 0.02], luz(CIANO),
             liso("#b9fff0", 0.4), lados=3)
    # a cara, na frente (-Z): a placa da testa, quatro olhos claros debaixo dela e os dois palpos
    tf = R(-90.0)
    testa = [domo(tf - 0.42, R(-8.0), 0.75), domo(tf + 0.42, R(-8.0), 0.75), domo(tf + 0.34, R(22.0), 0.7),
             domo(tf, R(30.0), 0.8), domo(tf - 0.34, R(22.0), 0.7)]
    placa(corpo, testa, V((0, -0.1, 0.5)), PECAS, quitina(CASCA_CLARA, "#8d6f7c", aspero=0.6, escala=0.8, sem=26),
          encolhe=0.85)
    for x in (-1.05, -0.38, 0.38, 1.05):
        gema(corpo, centro + V((x, -0.62 + 0.12 * abs(x), -(rb * 0.99) + 0.16 * abs(x))), (0.2, 0.17, 0.14),
             luz("#d8fff4"), liso("#f0fffa", 0.2), sub=1)
    for lado in (-1.0, 1.0):
        O.tubo(corpo, [centro + V((lado * 0.6, -0.4, -rb * 0.9)), centro + V((lado * 0.75, -1.4, -rb * 0.98)),
                       centro + V((lado * 0.5, -2.3, -rb * 0.84))], [0.22, 0.16, 0.06], PECAS, _casca_fn(27, 0.0),
               lados=5, ponta=True, smooth=False)
    nos = [corpo]
    # as quatro pernas: o colar no corpo, a coxa, o joelho de nó, a canela e o pé de raízes
    pinta = noite("#6e5560", CIANO)
    for nome, graus in PERNAS.items():
        d = V((math.cos(R(graus)), 0.0, math.sin(R(graus))))
        h = centro + d * QUADRIL_R + V((0.0, QUADRIL_Y, 0.0))
        f = d * PE_R
        b_coxa, b_canela, joelho = _base_perna(h, f, (d + V((0.0, 0.35, 0.0))).normalized())
        # o colar do quadril (no corpo)
        gema(corpo, h + V((0.0, 0.15, 0.0)), (1.25, 0.85, 1.25), PECAS, _casca_fn(28, 0.0), sub=1)
        coxa = O.no("Coxa_" + nome, h, None)
        coxa.rot_godot = b_coxa
        sem = 30 + len(nos)
        _tronco(coxa, COXA, 0.7, 0.52, 0.55, _casca_fn(sem), sem=sem)
        # as placas da coxa, perto do quadril, e as pintas de luz
        for k in range(3):
            a = TAU * k / 3 + 0.4
            dd = V((math.cos(a), 0.0, math.sin(a)))
            ll = V((-dd.z, 0.0, dd.x))
            y = -1.2 - 1.3 * k
            placa(coxa, [dd * 0.82 + ll * 0.55 + V((0, y, 0)), dd * 0.82 - ll * 0.55 + V((0, y, 0)),
                         dd * 0.74 - ll * 0.4 + V((0, y - 2.2, 0)), dd * 0.74 + ll * 0.4 + V((0, y - 2.2, 0))], dd * -0.3,
                  PECAS, quitina(CASCA_CLARA, "#8d6f7c", aspero=0.7, escala=0.8, sem=sem + 1), encolhe=0.85)
        for k in range(5):
            a = k * 2.4 + sem
            y = -3.0 - 2.5 * k
            gema(coxa, V((math.cos(a) * 0.6, y, math.sin(a) * 0.6)), (0.14, 0.2, 0.14), pinta, liso("#6e5560", 0.5), sub=1)
        canela = O.no("Canela_" + nome, joelho, coxa)
        canela.rot_godot = b_canela
        # o joelho: o nó facetado com a tampa de casca
        gema(canela, (0.0, 0.0, 0.0), (0.98, 0.9, 0.98), PECAS, quitina(CASCA_ESCURA, CASCA, aspero=0.85, escala=0.9,
                                                                       sem=sem + 2, cima=MUSGO, cima_forca=0.5), sub=1)
        placa(canela, [(-0.75, 0.25, 0.85), (0.75, 0.25, 0.85), (0.6, -1.3, 0.95), (-0.6, -1.3, 0.95)], (0.0, 0.0, -0.3),
              PECAS, quitina(CASCA_CLARA, "#8d6f7c", aspero=0.7, escala=0.8, sem=sem + 3), encolhe=0.85)
        _tronco(canela, CANELA - 0.5, 0.56, 0.5, 0.6, _casca_fn(sem + 4), sem=sem + 4)
        for k in range(6):
            a = k * 2.4 + sem * 2.0
            y = -2.5 - 2.6 * k
            gema(canela, V((math.cos(a) * 0.5, y, math.sin(a) * 0.5)), (0.13, 0.19, 0.13), pinta, liso("#6e5560", 0.5),
                 sub=1)
        # o pé: o tornozelo e as cinco raízes em leque (em pé no chão: o jogo o mantém reto)
        pe = O.no("Pe_" + nome, f, canela)
        pe.rot_godot = Matrix.Identity(3)
        raiz = _casca_fn(sem + 5, 0.15)
        O.tubo(pe, [V((0, 1.5, 0)), V((0, 0.7, 0)), V((0, -0.4, 0))], [0.55, 0.75, 0.95], PECAS, raiz, lados=8,
               smooth=False)
        for k in range(5):
            a = TAU * k / 5 + 0.3
            dd = V((math.cos(a), 0.0, math.sin(a)))
            O.tubo(pe, O.catmull([V((0, 1.0, 0)) + dd * 0.45, V((0, 0.75, 0)) + dd * 1.25, dd * 2.3 - V((0, 0.5, 0))], 6),
                   lambda u: 0.36 * (1.0 - 0.8 * u) + 0.05, PECAS, raiz, lados=6, smooth=False)
        nos += [coxa, canela, pe]
    # os bichinhos que voam em volta: duas asas de folha, o corpo e a luz
    for i in range(8):
        c = centro + V((7.0 * math.cos(i * 0.8), 2.0 + 0.4 * i, 7.0 * math.sin(i * 0.8)))
        v = O.no("Voador_%d" % (i + 1), c, None)
        asa = liso("#4c9a7c" if i % 2 else "#7a4a8c", 0.5)
        for lado in (-1.0, 1.0):
            placa(v, [c + V((0.0, 0.0, -0.22)), c + V((lado * 0.6, 0.14, -0.05)), c + V((lado * 0.48, 0.1, 0.3)),
                      c + V((0.0, 0.0, 0.2))], (0.0, -0.03, 0.0), PECAS, asa, encolhe=0.9)
        gema(v, c, (0.08, 0.07, 0.3), PECAS, liso("#1f5548", 0.5), sub=1)
        gema(v, c + V((0.0, -0.04, 0.2)), (0.07, 0.06, 0.09), luz(VERDE_LIMAO if i % 2 else AMBAR), liso("#ffffff", 0.3),
             sub=1)
        nos.append(v)
    O.sombrear([corpo], raios=12, dist=3.0, forca=0.6, chao_y=-100.0)
    return nos


# ================================================================ a prévia no Blender

def previa(nome, pasta):
    """Duas fotos do modelo que ficou na cena (a exportação o deixa lá): de três quartos e de trás e de baixo."""
    for m in bpy.data.materials:
        p = m.node_tree.nodes.get("Principled BSDF")
        if m.name == "pecas":
            at = m.node_tree.nodes.new("ShaderNodeAttribute")
            at.attribute_name = O.COL
            g = m.node_tree.nodes.new("ShaderNodeGamma")
            g.inputs["Gamma"].default_value = 2.2
            m.node_tree.links.new(at.outputs["Color"], g.inputs["Color"])
            m.node_tree.links.new(g.outputs["Color"], p.inputs["Base Color"])
            p.inputs["Roughness"].default_value = 0.6
        elif m.name.startswith("luz_"):
            p.inputs["Emission Strength"].default_value = 3.0
        elif m.name.startswith("noite_"):
            p.inputs["Emission Strength"].default_value = 0.6
    sc = bpy.context.scene
    obs = [o for o in sc.objects if o.type == "MESH"]
    lo, hi = V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))
    for o in obs:
        for c in o.bound_box:
            w = o.matrix_world @ V(c)
            lo = V((min(lo.x, w.x), min(lo.y, w.y), min(lo.z, w.z)))
            hi = V((max(hi.x, w.x), max(hi.y, w.y), max(hi.z, w.z)))
    meio, tam = (lo + hi) * 0.5, max((hi - lo).x, (hi - lo).y, (hi - lo).z)
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    sc.render.resolution_x, sc.render.resolution_y = 1100, 800
    sc.view_settings.view_transform = "Standard"
    mundo = bpy.data.worlds.new("previa")
    mundo.use_nodes = True
    mundo.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.5, 0.55, 1.0)
    mundo.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = mundo
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sol.data.energy = 3.5
    sol.rotation_euler = (R(50.0), R(10.0), R(35.0))
    sc.collection.objects.link(sol)
    chao = bpy.data.meshes.new("chao")
    t = bmesh.new()
    bmesh.ops.create_grid(t, x_segments=1, y_segments=1, size=tam * 6.0)
    t.to_mesh(chao)
    t.free()
    ob_chao = bpy.data.objects.new("chao", chao)
    mc = bpy.data.materials.new("chao")
    mc.use_nodes = True
    mc.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.1, 0.13, 0.12, 1.0)
    chao.materials.append(mc)
    sc.collection.objects.link(ob_chao)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50.0
    cam.data.clip_end = 2000.0
    sc.collection.objects.link(cam)
    sc.camera = cam
    # (Blender: Z para cima; a frente do bicho, -Z do Godot, é +Y aqui)
    for sufixo, d in (("a", V((0.75, 0.9, 0.42))), ("b", V((-0.85, -0.6, 0.12))), ("c", V((0.25, 0.5, -0.5))),
                      ("d", V((1.0, 0.0, 0.06)))):
        if sufixo == "c" and nome != "andarilho_copa":
            continue
        ob_chao.hide_render = sufixo == "c"
        cam.location = meio + d.normalized() * tam * 2.1
        cam.rotation_euler = (meio - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(pasta, "%s_%s.png" % (nome, sufixo))
        bpy.ops.render.render(write_still=True)
        print("PREVIA", sc.render.filepath)


BICHOS = {"besouro_lanterna": _besouro, "louva_galho": louva_galho, "planador_folha": planador_folha,
          "andarilho_copa": andarilho_copa}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    pasta = next((a.split("=", 1)[1] for a in args if a.startswith("previa=")), "")
    nomes = [a for a in args if "=" not in a]
    for nome in (nomes or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)
        if pasta:
            previa(nome, pasta)


main()
