#!/usr/bin/env python3
"""A fauna do deserto (relatório §310, a lista dele): três bichos comuns e um gigante raro, pelo kit orgânico
(tools/kit_organico.py, PADRAO-MODELOS §6). Formas blocadas, placas de quitina com a beira chanfrada, poucos membros
e detalhes acesos: a cor vai nos vértices (`pecas`), o que brilha sempre em `luz_<cor>` e o que só acende de noite em
`noite_<cor do dia>`. A família do deserto é areia, osso e ferrugem, com as luzes em âmbar e laranja.

- `tatu_pedra` (1,05 m): a carapaça de quatro gomos grossos, que são fatias de uma esfera em volta do eixo de lado
  (X). Aberto, os gomos ficam um por baixo do outro, como telhas; fechado, cada um gira até a volta inteira e a
  carapaça vira uma bola. Nós: `Casco` (o pivô no meio da esfera; os dois cubos de lado), `Gomo_1` a `Gomo_4` (o
  mesmo pivô; o jogo gira cada um em X), `Miolo` (a barriga), `Cabeca` (o cone sem olhos), `Pata_FE/FD/TE/TD` e
  `Sombra` (a bola simples que faz a sombra de todos).
- `escorpiao_vela` (0,7 m com a vela): o corpo chato de placas, quatro patas e duas pinças paradas (`Corpo`), a vela
  de cinco varetas com a membrana laranja que acende de noite (`Vela`, o pivô no pé dela) e a cauda curta com a ponta
  acesa (`Cauda`).
- `gafanhoto_mola` (0,85 m): o tórax comprido de seção triangular (`Corpo`), os dois élitros rígidos em telhado
  (`Elitro_E/D`, a dobradiça no ombro), as duas patas de trás em Z (`Coxa_E/D` com a `Canela_E/D` filha: a coxa sobe
  para trás, a canela desce para a frente e o pé volta para trás no chão). A faixa acesa das costas só aparece com
  os élitros abertos, no salto.
- `arraia_dunas` (o gigante, 14,4 m de envergadura): a pipa de pouquíssimos polígonos, em três tábuas de cada lado:
  `Corpo` (o casco do meio, com as placas das costas), `Asa_E/D` (a dobradiça no casco) e `Ponta_E/D` (filha da asa),
  mais as duas fitas da cauda em quatro gomos cada (`Fita_E1`…`Fita_E4`, `Fita_D1`…, um filho do outro). As fendas
  laranja ficam nas beiras da frente e de trás.

Coordenadas do Godot (Y para cima, -Z a frente, +X a direita: E é -X); o pivô no chão, embaixo do meio do corpo.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_deserto.py \\
      [-- tatu_pedra escorpiao_vela gafanhoto_mola arraia_dunas]
Saída: assets/fauna/deserto/<id>.glb
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402

V = Vector
R = math.radians
TAU = math.tau
SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fauna", "deserto")
PECAS = O.material("pecas")

# a paleta do deserto
AREIA = "#e2c89c"
OSSO = "#efe2c2"
FERRUGEM = "#a9552b"
FERRUGEM_ESC = "#74371f"
CARNE = "#2c1814"
AMBAR = "#ffa033"
LARANJA = "#ff7a1e"
VELA = "#f2892e"


def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def noite(cor_dia, cor_noite):
    return O.material("noite_" + cor_dia.lstrip("#"), noite=cor_noite)


def liso(cor, aspero=0.6):
    c = O.rgb(cor)

    def fn(co, nrm):
        return (*c, aspero)
    return fn


def cor(c, aspero=0.6, gasto=None, escala=5.0, sem=0):
    return O.cor_fn(c, aspero=aspero, gasto=gasto, gasto_escala=escala, sem=sem)


# ---------------------------------------------------------------- as formas

def _fechar(no_, t, mat, smooth, pintor):
    """Põe o material, pinta cada vértice com `pintor(v)` e junta o bmesh `t` no nó."""
    lay = t.verts.layers.float_color.get(O.COL) or t.verts.layers.float_color.new(O.COL)
    mi = K.M_IDX[O.material(mat)]
    for f in t.faces:
        f.material_index = mi
        f.smooth = smooth
    t.normal_update()
    for v in t.verts:
        v[lay] = pintor(v)
    no_.anexar(t)


def newell(pts):
    n = V((0.0, 0.0, 0.0))
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]
        n += V(((p.y - q.y) * (p.z + q.z), (p.z - q.z) * (p.x + q.x), (p.x - q.x) * (p.y + q.y)))
    return n.normalized()


def prisma(no_, pts, esp, mat, topo, borda=None, chanfro=0.015, n=None, smooth=False):
    """A placa de quitina: o contorno `pts` (a face de cima), a espessura `esp` para dentro e a beira chanfrada.
    `topo` e `borda` pintam a face de cima e a beira."""
    pts = [V(p) for p in pts]
    n = V(n).normalized() if n is not None else newell(pts)
    cen = sum(pts, V((0.0, 0.0, 0.0))) / len(pts)
    c = min(chanfro, esp * 0.45)

    def enc(p):
        d = cen - p
        return p + d.normalized() * min(c, d.length * 0.4)

    aneis = [[enc(p) - n * esp for p in pts], [p - n * (esp - c) for p in pts], [p - n * c for p in pts],
             [enc(p) for p in pts]]
    borda = borda or topo
    fns = [borda, borda, borda, topo]
    t = bmesh.new()
    t.verts.layers.float_color.new(O.COL)
    qual = t.verts.layers.int.new("qual")  # (o anel de cada vértice: quem o pinta)
    vs = []
    for k, anel in enumerate(aneis):
        linha = []
        for p in anel:
            v = t.verts.new(p)
            v[qual] = k
            linha.append(v)
        vs.append(linha)
    m = len(pts)
    for i in range(3):
        for k in range(m):
            k2 = (k + 1) % m
            t.faces.new((vs[i][k], vs[i][k2], vs[i + 1][k2], vs[i + 1][k]))
    t.faces.new(list(reversed(vs[0])))
    t.faces.new(vs[3])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _fechar(no_, t, mat, smooth, lambda v: fns[v[qual]](v.co, v.normal))


def viga(no_, pts, secs, mat, fn, cima=(0.0, 1.0, 0.0), smooth=False):
    """A perna, a vareta: a seção retangular (`secs`: (largura, altura) em cada ponto) pelos pontos `pts`."""
    pts = [V(p) for p in pts]
    qs = O._quadros(pts, cima)
    rings = []
    for p, (tg, nr, bn), (w, h) in zip(pts, qs, secs):
        rings.append([p + bn * (w * 0.5 * sx) + nr * (h * 0.5 * sy) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
    O.aneis(no_, rings, mat, fn, smooth=smooth)


def casca(no_, cima, baixo, mat, pintor, smooth=False):
    """A casca fechada entre duas grades de pontos do mesmo tamanho (`cima[i][j]`, `baixo[i][j]`).
    `pintor(i, j, em_cima, co, normal)` dá a cor de cada vértice."""
    t = bmesh.new()
    t.verts.layers.float_color.new(O.COL)
    qual = t.verts.layers.int.new("qual")  # (i, j e o lado de cada vértice: quem o pinta)
    ni, nj = len(cima), len(cima[0])

    def vert(p, i, j, em_cima):
        v = t.verts.new(V(p))
        v[qual] = (i * 1000 + j) * 2 + int(em_cima)
        return v

    a = [[vert(cima[i][j], i, j, True) for j in range(nj)] for i in range(ni)]
    b = [[vert(baixo[i][j], i, j, False) for j in range(nj)] for i in range(ni)]

    def face(vs):
        if len({tuple(round(c, 5) for c in v.co) for v in vs}) < 3:
            return
        try:
            t.faces.new(vs)
        except ValueError:
            pass

    for i in range(ni - 1):
        for j in range(nj - 1):
            face((a[i][j], a[i][j + 1], a[i + 1][j + 1], a[i + 1][j]))
            face((b[i][j], b[i + 1][j], b[i + 1][j + 1], b[i][j + 1]))
    for i in range(ni - 1):
        face((a[i][0], a[i + 1][0], b[i + 1][0], b[i][0]))
        face((a[i][nj - 1], b[i][nj - 1], b[i + 1][nj - 1], a[i + 1][nj - 1]))
    for j in range(nj - 1):
        face((a[0][j], b[0][j], b[0][j + 1], a[0][j + 1]))
        face((a[ni - 1][j], a[ni - 1][j + 1], b[ni - 1][j + 1], b[ni - 1][j]))
    bmesh.ops.remove_doubles(t, verts=t.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _fechar(no_, t, mat, smooth, lambda v: pintor(v[qual] // 2000, (v[qual] // 2) % 1000, v[qual] % 2 == 1, v.co,
                                                   v.normal))


def chapa(no_, pts, mat, fn, para):
    """Uma face solta (a fenda acesa, a marca): `pts` em volta, virada para `para`."""
    pts = [V(p) for p in pts]
    if newell(pts).dot(V(para)) < 0.0:
        pts.reverse()
    t = bmesh.new()
    t.faces.new([t.verts.new(p) for p in pts])
    _fechar(no_, t, mat, False, lambda v: fn(v.co, V(para)))


def cone(no_, a, b, r0, r1, mat, fn, lados=6, ponta=True, smooth=False, cima=(0.0, 1.0, 0.0)):
    O.tubo(no_, [V(a), V(b)], [r0, r1], mat, fn, lados=lados, ponta=ponta, smooth=smooth, cima=cima)


def rot_x(a):
    """A rotação de `a` radianos em volta de X, nas coordenadas do Godot (para o `rot_godot` do nó)."""
    return Matrix.Rotation(a, 4, "X")


# ================================================================ o tatu-pedra

TATU_R = [0.336, 0.324, 0.312, 0.300]  # o raio de cada gomo: um entra por baixo do outro
TATU_ABERTO = [-45.0, -6.7, 31.7, 70.0]  # graus em volta de X (negativo: para a frente), a pose de andar
TATU_C = (0.0, 0.17, 0.0)  # o meio da esfera na pose aberta
TATU_ESCALA = (1.0, 0.88, 1.28)  # a escala do `Casco` aberto (o jogo a põe; fechado é 1): o arquivo guarda a esfera


def _gomo(nome, k, pai):
    r = TATU_R[k]
    no_ = K.NoBuilder(nome, TATU_C, pai, rot_godot=rot_x(R(TATU_ABERTO[k])))
    no_.bm.verts.layers.float_color.new(O.COL)
    A, PH, esp = R(45.0), R(76.0), 0.06
    ths = [-A, -A + R(4.0), -A * 0.45, 0.0, A * 0.45, A - R(4.0), A]
    phs = [-PH, -PH + R(4.0), -PH * 0.6, -PH * 0.3, 0.0, PH * 0.3, PH * 0.6, PH - R(4.0), PH]

    def P(rr, th, ph):
        return V((rr * math.sin(ph), rr * math.cos(ph) * math.cos(th), rr * math.cos(ph) * math.sin(th)))

    ni, nj = len(ths), len(phs)
    cima = [[P(r - (0.022 if i in (0, ni - 1) or j in (0, nj - 1) else 0.0), ths[i], phs[j]) for j in range(nj)]
            for i in range(ni)]
    baixo = [[P(r - esp, ths[i], phs[j]) for j in range(nj)] for i in range(ni)]
    # os gomos alternam: areia, ferrugem, areia, ferrugem (de longe, lê-se a carapaça em faixas)
    claro = k % 2 == 0
    base = cor("#f3e6c4" if claro else "#b85c2c", 0.6, gasto="#dcc497" if claro else "#8e4423", escala=7.0, sem=11 + k)
    faixa = cor("#cfa873" if claro else "#6e3219", 0.6, sem=21 + k)
    osso = cor("#fbf1d6", 0.5, sem=31 + k)
    dentro = liso(CARNE, 0.8)

    def pintor(i, j, em_cima, co, nrm):
        if not em_cima:
            return dentro(co, nrm)
        if i in (0, ni - 1) or j in (0, nj - 1):
            return osso(co, nrm)  # a beira clara da placa
        # a faixa mais escura junto da beira de trás (a parte que fica sempre de fora)
        return faixa(co, nrm) if i == ni - 2 else base(co, nrm)

    casca(no_, cima, baixo, PECAS, pintor, smooth=True)
    # as três fendas acesas perto da beira de trás
    for ph in (-44.0, 0.0, 44.0):
        c_ = P(r + 0.004, R(31.0), R(ph))
        u = (P(r, R(31.0), R(ph + 1.0)) - P(r, R(31.0), R(ph - 1.0))).normalized()
        w = (P(r, R(32.0), R(ph)) - P(r, R(30.0), R(ph))).normalized()
        chapa(no_, [c_ - u * 0.06 - w * 0.009, c_ - u * 0.06 + w * 0.009, c_ + u * 0.06 + w * 0.009,
                    c_ + u * 0.06 - w * 0.009], luz(AMBAR), liso("#ffc070", 0.3), c_)
    return no_


def tatu_pedra():
    casco = O.no("Casco", TATU_C)
    # os cubos de lado, onde as pontas dos gomos se encontram: o disco de oito lados com o miolo aceso
    for lado in (1.0, -1.0):
        x0 = lado * 0.305
        pts = [V((x0 + lado * 0.035, TATU_C[1] + 0.105 * math.cos(a), 0.105 * math.sin(a)))
               for a in (k * TAU / 8 + TAU / 16 for k in range(8))]
        prisma(casco, pts, 0.05, PECAS, cor(FERRUGEM_ESC, 0.55, sem=3), cor(OSSO, 0.5, sem=4), chanfro=0.02,
               n=(lado, 0.0, 0.0))
        chapa(casco, [V((x0 + lado * 0.038, TATU_C[1] + 0.05 * math.cos(a), 0.05 * math.sin(a)))
                      for a in (k * TAU / 6 for k in range(6))], luz(AMBAR), liso("#ffc070", 0.3), (lado, 0.0, 0.0))
    # o forro escuro: a bola de dentro, que fecha as frestas entre os gomos
    O.bolha(casco, TATU_C, (0.235, 0.235, 0.235), PECAS, liso(CARNE, 0.85), sub=1, ruido=0.0)
    nos = [casco]
    for k in range(4):
        g = _gomo("Gomo_%d" % (k + 1), k, casco)
        O.sombrear([g], raios=12, dist=0.3, forca=0.35, chao_y=-5.0)
        nos.append(g)
    sombra = O.no("Sombra", TATU_C, casco)
    O.bolha(sombra, TATU_C, (0.33, 0.33, 0.33), PECAS, liso(CARNE), sub=1, ruido=0.0)
    nos.append(sombra)

    # a barriga, a cabeça e as patas (somem dentro da bola)
    miolo = O.no("Miolo", (0.0, 0.0, 0.0))
    O.bolha(miolo, (0.0, 0.17, 0.02), (0.2, 0.1, 0.34), PECAS, cor("#4a2a20", 0.75, gasto=CARNE, sem=5), sub=1,
            ruido=0.0)
    nos.append(miolo)
    cab = O.no("Cabeca", (0.0, 0.14, -0.3), miolo)
    eixo = V((0.0, -0.3, -1.0)).normalized()
    p0 = V((0.0, 0.14, -0.3))
    # três anéis de placa, um saindo de dentro do outro, até a ponta que fareja
    for i, (d0, d1, r0, r1, c_) in enumerate(((0.0, 0.14, 0.105, 0.09, AREIA), (0.11, 0.24, 0.08, 0.06, "#d2b283"),
                                              (0.21, 0.33, 0.052, 0.03, FERRUGEM))):
        O.tubo(cab, [p0 + eixo * d0, p0 + eixo * d1], [r0, r1], PECAS, cor(c_, 0.6, gasto=FERRUGEM_ESC if i == 2
               else "#c9a877", escala=9.0, sem=40 + i), lados=6, smooth=False)
    cone(cab, p0 + eixo * 0.325, p0 + eixo * 0.355, 0.026, 0.014, luz(AMBAR), liso("#ffc070", 0.3), lados=6,
         ponta=False)
    O.sombrear([cab], raios=10, dist=0.2, forca=0.3, chao_y=-5.0)
    nos.append(cab)
    perna = cor("#8a5a3a", 0.7, gasto="#5e3826", escala=9.0, sem=6)
    unha = cor(OSSO, 0.5, sem=7)
    for nome, sx, sz in (("FE", -1, -1), ("FD", 1, -1), ("TE", -1, 1), ("TD", 1, 1)):
        q = V((0.17 * sx, 0.15, 0.03 + 0.22 * sz))
        p = O.no("Pata_" + nome, q, miolo)
        pe = V((0.215 * sx, 0.0, 0.03 + 0.25 * sz))
        viga(p, [q, q.lerp(pe, 0.55) + V((0.02 * sx, 0.0, 0.0)), pe + V((0.0, 0.03, 0.0))],
             [(0.085, 0.085), (0.075, 0.075), (0.085, 0.09)], PECAS, perna, cima=(0.0, 0.0, -1.0))
        prisma(p, [pe + V((dx, 0.035, dz)) for dx, dz in ((-0.05, 0.04), (0.05, 0.04), (0.04, -0.075), (-0.04, -0.075))],
               0.035, PECAS, unha, chanfro=0.01, n=(0.0, 1.0, 0.0))
        nos.append(p)
    return nos


# ================================================================ o escorpião-vela

def escorpiao_vela():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    placa = cor("#d8c095", 0.55, gasto="#bfa070", escala=8.0, sem=1)
    beira = cor(FERRUGEM_ESC, 0.6, sem=2)
    # o corpo: duas placas chatas, a de trás por baixo da da frente
    tras = [(0.0, 0.3), (0.1, 0.24), (0.145, 0.08), (0.12, -0.06), (-0.12, -0.06), (-0.145, 0.08), (-0.1, 0.24)]
    prisma(corpo, [(x, 0.15, z) for x, z in tras], 0.07, PECAS, placa, beira, chanfro=0.02, n=(0, 1, 0))
    frente = [(0.0, -0.3), (0.11, -0.25), (0.175, -0.1), (0.15, 0.04), (0.0, 0.09), (-0.15, 0.04), (-0.175, -0.1),
              (-0.11, -0.25)]
    prisma(corpo, [(x, 0.175, z) for x, z in frente], 0.085, PECAS, cor(AREIA, 0.5, gasto="#cfae7c", escala=8.0,
           sem=3), beira, chanfro=0.022, n=(0, 1, 0))
    # os dois sensores acesos na beira da frente
    for sx in (-1.0, 1.0):
        chapa(corpo, [(sx * 0.035, 0.162, -0.283), (sx * 0.085, 0.162, -0.262), (sx * 0.085, 0.14, -0.264),
                      (sx * 0.035, 0.14, -0.285)], luz(AMBAR), liso("#ffc070", 0.3), (sx * 0.3, 0.2, -1.0))
    perna = cor("#7a4a30", 0.65, gasto="#55301f", escala=9.0, sem=4)
    for sx in (-1.0, 1.0):
        for z0, z1 in ((-0.12, -0.2), (0.12, 0.24)):
            viga(corpo, [(sx * 0.12, 0.12, z0), (sx * 0.27, 0.19, (z0 + z1) * 0.5), (sx * 0.35, 0.0, z1)],
                 [(0.045, 0.04), (0.04, 0.035), (0.022, 0.022)], PECAS, perna)
        # a pinça: o braço e a garra em cunha
        viga(corpo, [(sx * 0.11, 0.12, -0.22), (sx * 0.22, 0.1, -0.33)], [(0.05, 0.04), (0.045, 0.04)], PECAS, perna)
        prisma(corpo, [(sx * 0.17, 0.125, -0.3), (sx * 0.27, 0.125, -0.34), (sx * 0.24, 0.125, -0.47),
                       (sx * 0.13, 0.125, -0.5), (sx * 0.165, 0.125, -0.4)], 0.055, PECAS, placa, beira,
               chanfro=0.014, n=(0, 1, 0))
    O.sombrear([corpo], raios=12, dist=0.25, forca=0.45)

    # a vela: cinco varetas em leque e a membrana entre elas (de lado: o plano é o YZ)
    pe_y = 0.165
    vela = O.no("Vela", (0.0, pe_y, 0.02), corpo)
    bases = [-0.2, -0.1, 0.0, 0.1, 0.2]
    pontas = [(-0.24, 0.24), (-0.13, 0.44), (0.03, 0.545), (0.19, 0.46), (0.31, 0.27)]
    contorno = [V((0.0, pe_y - 0.01, bases[0] - 0.03))]
    for i, (z, y) in enumerate(pontas):
        contorno.append(V((0.0, pe_y + y, z)))
        if i < 4:
            z2, y2 = pontas[i + 1]
            meio = V((0.0, pe_y + (y + y2) * 0.5, (z + z2) * 0.5))
            pe = V((0.0, pe_y, (bases[i] + bases[i + 1]) * 0.5))
            contorno.append(meio + (pe - meio).normalized() * 0.045)  # a membrana afunda entre as varetas
    contorno.append(V((0.0, pe_y - 0.01, bases[4] + 0.03)))
    membrana = noite(VELA, "#c2500f")

    def pano(co, nrm):
        f = O.suave(0.0, 0.5, co.y - pe_y)
        return (*O.mistura(O.rgb("#c9541c"), O.rgb(VELA), f), 0.45)
    for sx in (-1.0, 1.0):
        chapa(vela, [p + V((sx * 0.006, 0.0, 0.0)) for p in contorno], membrana, pano, (sx, 0.0, 0.0))
    vareta = cor(OSSO, 0.45, gasto="#d9c398", escala=10.0, sem=5)
    for zb, (zt, yt) in zip(bases, pontas):
        a = V((0.0, pe_y - 0.02, zb))
        b = V((0.0, pe_y + yt, zt))
        b2 = b + (b - a).normalized() * 0.035  # o espinho passa da membrana
        viga(vela, [a, a.lerp(b, 0.6), b2], [(0.034, 0.03), (0.026, 0.022), (0.01, 0.01)], PECAS, vareta,
             cima=(1.0, 0.0, 0.0))
    O.sombrear([vela], raios=8, dist=0.15, forca=0.25, chao_y=-5.0)

    # a cauda curta: três blocos que sobem e a ponta acesa
    cauda = O.no("Cauda", (0.0, 0.12, 0.27), corpo)
    cs = [V((0.0, 0.12, 0.27)), V((0.0, 0.17, 0.41)), V((0.0, 0.29, 0.49)), V((0.0, 0.39, 0.44))]
    for i in range(3):
        viga(cauda, [cs[i], cs[i + 1]], [(0.07 - 0.012 * i, 0.06 - 0.01 * i)] * 2, PECAS,
             cor("#c9ac7c" if i % 2 == 0 else FERRUGEM, 0.55, sem=6 + i), cima=(0.0, 0.0, -1.0))
    cone(cauda, cs[3], cs[3] + V((0.0, 0.035, -0.09)), 0.03, 0.006, luz(AMBAR), liso("#ffc070", 0.3), lados=5)
    O.sombrear([cauda], raios=8, dist=0.15, forca=0.3, chao_y=-5.0)
    return [corpo, vela, cauda]


# ================================================================ o gafanhoto-mola

def _tri(z, meia, topo, fundo, canto=0.022):
    """A seção triangular do tórax em `z`: a quina de cima e as duas de baixo, cada uma cortada em duas."""
    return [V((-canto, topo, z)), V((canto, topo, z)), V((meia, fundo + canto * 1.6, z)), V((meia - canto, fundo, z)),
            V((-meia + canto, fundo, z)), V((-meia, fundo + canto * 1.6, z))]


def gafanhoto_mola():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    pele = cor("#e9dab4", 0.5, gasto="#cdb786", escala=8.0, sem=1)
    escuro = cor("#6a3a25", 0.6, gasto="#4a2618", escala=9.0, sem=2)

    def torax(co, nrm):
        # a barriga escura, as costas claras
        return O.mistura(escuro(co, nrm), pele(co, nrm), O.suave(0.22, 0.3, co.y))

    secoes = [(-0.36, 0.022, 0.3, 0.262, 0.008), (-0.22, 0.095, 0.37, 0.225, 0.02), (-0.02, 0.13, 0.41, 0.2, 0.024),
              (0.16, 0.108, 0.38, 0.195, 0.022), (0.32, 0.066, 0.325, 0.195, 0.016), (0.45, 0.02, 0.265, 0.215, 0.008)]
    O.aneis(corpo, [_tri(z, m, t, f, c) for z, m, t, f, c in secoes], PECAS, torax, smooth=False)
    # o escudo da cabeça: a placa em cunha sobre a ponta, com o V aceso
    prisma(corpo, [(0.0, 0.33, -0.43), (0.085, 0.375, -0.25), (0.06, 0.405, -0.13), (-0.06, 0.405, -0.13),
                   (-0.085, 0.375, -0.25)], 0.05, PECAS, cor(FERRUGEM, 0.5, gasto=FERRUGEM_ESC, escala=9.0, sem=3),
           cor(OSSO, 0.45, sem=4), chanfro=0.016)
    for sx in (-1.0, 1.0):
        chapa(corpo, [(sx * 0.012, 0.341, -0.405), (sx * 0.07, 0.371, -0.27), (sx * 0.052, 0.375, -0.255),
                      (sx * 0.012, 0.353, -0.365)], luz(AMBAR), liso("#ffc070", 0.3), (sx * 0.2, 1.0, -0.3))
    # a faixa acesa das costas, que os élitros cobrem em pouso
    for sx in (-1.0, 1.0):
        chapa(corpo, [(sx * 0.004, 0.403, 0.0), (sx * 0.05, 0.345, 0.02), (sx * 0.04, 0.3, 0.3),
                      (sx * 0.004, 0.33, 0.33)], luz("#ffd24a"), liso("#ffe28a", 0.3), (sx, 0.6, 0.0))
    # as duas patas da frente, finas
    for sx in (-1.0, 1.0):
        viga(corpo, [(sx * 0.07, 0.25, -0.2), (sx * 0.19, 0.2, -0.28), (sx * 0.2, 0.0, -0.33)],
             [(0.035, 0.035), (0.03, 0.03), (0.018, 0.018)], PECAS, escuro)
    O.sombrear([corpo], raios=12, dist=0.25, forca=0.4)
    nos = [corpo]

    # os élitros: as duas meias-cascas rígidas e arqueadas, em telhado sobre as costas
    us = [0.0, 0.06, 0.3, 0.55, 0.8, 0.94, 1.0]
    vs = [0.0, 0.12, 0.55, 0.9, 1.0]
    for nome, sx in (("E", -1.0), ("D", 1.0)):
        ombro = V((sx * 0.03, 0.4, -0.06))
        el = O.no("Elitro_" + nome, ombro, corpo)

        def ponto(u, v, fundo=0.0, sx=sx):
            # da quina das costas (v = 0) até a beira de fora (v = 1), do ombro (u = 0) à ponta de trás
            dentro = V((sx * 0.008, 0.425 - 0.125 * u, -0.1 + 0.58 * u))
            larg = 0.05 + 0.085 * math.sin(math.pi * min(1.0, u * 1.15) ** 0.75)
            cai = 0.035 + 0.085 * math.sin(math.pi * min(1.0, u * 1.1) ** 0.7)
            fora = dentro + V((sx * larg * (1.0 - 0.8 * u ** 3), -cai * (1.0 - 0.6 * u ** 3), 0.0))
            p = dentro.lerp(fora, v)
            arco = V((sx * 0.6, 0.8, 0.0)).normalized()
            return p + arco * (0.03 * math.sin(math.pi * v) * math.sin(math.pi * min(1.0, 0.15 + u)) - fundo)

        cima = [[ponto(u, v) for v in vs] for u in us]
        baixo = [[ponto(u, v, 0.022) for v in vs] for u in us]
        ferr = cor("#b04e22", 0.36, gasto=FERRUGEM_ESC, escala=10.0, sem=5)
        claro = cor("#f6e8c6", 0.4, sem=6)

        def tampa(i, j, em_cima, co, nrm, ferr=ferr, claro=claro):
            if not em_cima or i in (0, len(us) - 1) or j in (0, len(vs) - 1):
                return claro(co, nrm)
            # duas listras claras atravessadas
            f = max(O.suave(0.05, 0.0, abs(co.z - 0.1)), O.suave(0.045, 0.0, abs(co.z - 0.29)))
            return O.mistura(ferr(co, nrm), claro(co, nrm), f)
        casca(el, cima, baixo, PECAS, tampa, smooth=False)
        nos.append(el)

    # as patas de trás em Z: a coxa grossa sobe para trás, a canela desce para a frente, o pé volta para trás
    for nome, sx in (("E", -1.0), ("D", 1.0)):
        quadril = V((sx * 0.105, 0.26, 0.1))
        joelho = V((sx * 0.185, 0.52, 0.47))
        tornozelo = V((sx * 0.185, 0.035, 0.17))
        dedo = V((sx * 0.185, 0.02, 0.47))
        coxa = O.no("Coxa_" + nome, quadril, corpo)
        viga(coxa, [quadril, quadril.lerp(joelho, 0.35), joelho], [(0.06, 0.085), (0.07, 0.115), (0.042, 0.048)], PECAS,
             cor("#ead9b0", 0.5, gasto=FERRUGEM, escala=7.0, sem=7), cima=(0.0, 1.0, -0.6))
        # a placa de ferrugem do lado de fora da coxa
        a, b = quadril.lerp(joelho, 0.12), quadril.lerp(joelho, 0.7)
        up = V((0.0, 0.8, -0.6)).normalized()
        fora = V((sx * 0.038, 0.0, 0.0))
        prisma(coxa, [a + fora - up * 0.04, a + fora + up * 0.045, b + fora + up * 0.03, b + fora - up * 0.02], 0.02,
               PECAS, cor(FERRUGEM, 0.45, sem=8), cor(OSSO, 0.45, sem=9), chanfro=0.008, n=(sx, 0.0, 0.0))
        O.sombrear([coxa], raios=8, dist=0.15, forca=0.3, chao_y=-5.0)
        # a mola acesa: a fenda ao longo da placa e o losango do joelho (é o que se vê do bando de noite)
        a, b = quadril.lerp(joelho, 0.2), quadril.lerp(joelho, 0.62)
        fora = V((sx * 0.062, 0.0, 0.0))
        chapa(coxa, [a + fora - up * 0.012, a + fora + up * 0.014, b + fora + up * 0.01, b + fora - up * 0.008],
              luz(AMBAR), liso("#ffc070", 0.3), (sx, 0.0, 0.0))
        ao = V((0.0, -0.6, -0.8)).normalized()
        j = joelho.lerp(quadril, 0.06) + V((sx * 0.026, 0.0, 0.0))
        chapa(coxa, [j - up * 0.03, j + ao * 0.022, j + up * 0.03, j - ao * 0.022], luz(AMBAR), liso("#ffc070", 0.3),
              (sx, 0.0, 0.0))
        nos.append(coxa)
        canela = O.no("Canela_" + nome, joelho, coxa)
        viga(canela, [joelho, tornozelo], [(0.038, 0.044), (0.026, 0.03)], PECAS, escuro, cima=(0.0, 0.5, 1.0))
        viga(canela, [tornozelo + V((0.0, 0.0, -0.03)), dedo], [(0.04, 0.026), (0.028, 0.018)], PECAS,
             cor(OSSO, 0.5, sem=10))
        # os dentes de serra atrás da canela
        for f in (0.3, 0.55, 0.8):
            q = joelho.lerp(tornozelo, f)
            cone(canela, q + V((0.0, 0.0, 0.015)), q + V((0.0, 0.03, 0.075)), 0.016, 0.003, PECAS, cor(OSSO, 0.5),
                 lados=4)
        nos.append(canela)
    return nos


# ================================================================ a arraia-das-dunas

ENV = 7.2  # a meia envergadura
AR_Y = 0.54  # o plano do meio das asas acima do pivô (o fundo da barriga fica no chão)
AR_T = [(0.0, 1.35), (0.75, 1.12), (1.5, 0.66), (2.9, 0.46), (4.3, 0.32), (5.75, 0.2), (6.9, 0.1), (7.2, 0.07)]
AR_C = [0.0, 0.07, 0.2, 0.4, 0.6, 0.8, 0.93, 1.0]  # as estações da corda (0 a beira da frente, 1 a de trás)
AR_X1, AR_X2 = 1.5, 4.3  # as dobradiças


def ar_frente(x):
    return -5.2 + 5.6 * (abs(x) / ENV) ** 0.85


def ar_tras(x):
    return 4.6 - 4.2 * (abs(x) / ENV) ** 1.3


def ar_grosso(x):
    x = min(abs(x), ENV)
    for (x0, t0), (x1, t1) in zip(AR_T, AR_T[1:]):
        if x <= x1:
            return t0 + (t1 - t0) * (x - x0) / (x1 - x0)
    return AR_T[-1][1]


def ar_perfil(c):
    return max(0.1, math.sin(math.pi * max(0.0, min(1.0, c)) ** 0.75) ** 0.7)


def ar_p(x, c, alto=0.0, cima=True):
    """O ponto da pele da arraia em (x, corda c): em cima ou embaixo, mais `alto` para fora."""
    z = ar_frente(x) + (ar_tras(x) - ar_frente(x)) * c
    t = ar_grosso(x) * ar_perfil(c)
    return V((x, AR_Y + (0.6 * t + alto if cima else -0.4 * t - alto), z))


def ar_tabua(no_, xs, sem):
    """Uma tábua da pipa (o casco ou um pedaço de asa) entre as estações `xs`."""
    cima = [[ar_p(x, c) for c in AR_C] for x in xs]
    baixo = [[ar_p(x, c, cima=False) for c in AR_C] for x in xs]
    costas = cor("#6e3a22", 0.6, gasto="#55291a", escala=0.9, sem=sem)
    areia = cor("#a8703f", 0.66, gasto="#8a5630", escala=1.3, sem=sem + 1)
    barriga = cor("#e6d3a8", 0.6, gasto="#cdb586", escala=1.0, sem=sem + 2)
    nc = len(AR_C)

    def pintor(i, j, em_cima, co, nrm):
        if not em_cima:
            return barriga(co, nrm)
        if j in (0, nc - 1):
            return cor(OSSO, 0.5)(co, nrm)  # as beiras claras
        # as costas mais escuras no meio, areia para as pontas
        f = O.suave(1.0, 6.5, abs(co.x))
        return O.mistura(costas(co, nrm), areia(co, nrm), f)

    casca(no_, cima, baixo, PECAS, pintor, smooth=False)


def ar_placa(no_, x0, x1, c0, c1, alto, sem, nx=2, ncd=2, cunha=0.0):
    """A placa de quitina sobre a pele, entre (x0..x1) e as cordas (c0..c1), com a beira chanfrada. `cunha`: a
    beira de fora fica mais curta na corda (a placa afina para a ponta da asa)."""
    bx = (x1 - x0) * 0.08
    xs = [x0, x0 + bx] + [x0 + bx + (x1 - x0 - 2 * bx) * k / nx for k in range(1, nx)] + [x1 - bx, x1]
    ferr = cor("#44201a", 0.48, gasto="#5e2e20", escala=1.5, sem=sem)
    osso = cor("#f0deb2", 0.45, sem=sem + 1)
    cima, baixo = [], []
    for i, x in enumerate(xs):
        f = (x - x0) / (x1 - x0)
        ca, cb = c0 + cunha * f, c1 - cunha * f
        bc = (cb - ca) * 0.08
        cs = [ca, ca + bc] + [ca + bc + (cb - ca - 2 * bc) * k / ncd for k in range(1, ncd)] + [cb - bc, cb]
        lc, lb = [], []
        for j, c in enumerate(cs):
            beira = i in (0, len(xs) - 1) or j in (0, len(cs) - 1)
            lc.append(ar_p(x, c, alto * (0.2 if beira else 1.0)))
            lb.append(ar_p(x, c, -0.06))
        cima.append(lc)
        baixo.append(lb)
    ni, nj = len(cima), len(cima[0])

    def pintor(i, j, em_cima, co, nrm):
        if i in (0, ni - 1) or j in (0, nj - 1) or not em_cima:
            return osso(co, nrm)
        return ferr(co, nrm)

    casca(no_, cima, baixo, PECAS, pintor, smooth=False)


def ar_fenda(no_, x, c0, c1, meia=0.11):
    """Uma fenda laranja acesa na pele, ao comprido da corda."""
    pts = [ar_p(x - meia, c0, 0.035), ar_p(x + meia, c0, 0.035), ar_p(x + meia * 0.5, c1, 0.035),
           ar_p(x - meia * 0.5, c1, 0.035)]
    chapa(no_, pts, luz(LARANJA), liso("#ffa860", 0.3), (0.0, 1.0, 0.0))


def arraia_dunas():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    ar_tabua(corpo, [-1.5, -0.75, 0.0, 0.75, 1.5], 1)
    # as placas das costas: quatro telhas ao longo da espinha, a da frente por cima
    for k, (c0, c1, alto) in enumerate(((0.1, 0.34, 0.2), (0.3, 0.54, 0.16), (0.5, 0.72, 0.13), (0.68, 0.88, 0.1))):
        cima, baixo = [], []
        xs = [-1.2, -1.05, -0.75, 0.0, 0.75, 1.05, 1.2]
        for i, x in enumerate(xs):
            f = 1.0 - 0.35 * (abs(x) / 1.2) ** 2  # a telha em bico: mais comprida na espinha
            ca, cb = c0 + (c1 - c0) * 0.5 * (1.0 - f) * 0.4, c1 - (c1 - c0) * (1.0 - f)
            cs = [ca, ca + 0.02, (ca + cb) * 0.5, cb - 0.02, cb]
            lc, lb = [], []
            for j, c in enumerate(cs):
                beira = i in (0, len(xs) - 1) or j in (0, len(cs) - 1)
                lc.append(ar_p(x, c, alto * (0.15 if beira else 1.0) + (0.0 if j < 3 else alto * 0.6 * (not beira))))
                lb.append(ar_p(x, c, -0.08))
            cima.append(lc)
            baixo.append(lb)
        ferr = cor("#40201a", 0.48, gasto="#5e2e20", escala=1.5, sem=20 + k)
        osso = cor("#ecd9ac", 0.45, sem=30 + k)
        ni, nj = len(cima), len(cima[0])

        def pintor(i, j, em_cima, co, nrm, ferr=ferr, osso=osso, ni=ni, nj=nj):
            if i in (0, ni - 1) or j in (0, nj - 1) or not em_cima:
                return osso(co, nrm)
            return ferr(co, nrm)
        casca(corpo, cima, baixo, PECAS, pintor, smooth=False)
        # a brasa na fresta de trás de cada telha
        cb = c1 - 0.004
        chapa(corpo, [ar_p(-0.62, cb - 0.035, alto * 0.75), ar_p(0.0, cb, alto * 0.9), ar_p(0.62, cb - 0.035, alto * 0.75),
                      ar_p(0.62, cb - 0.045, 0.02), ar_p(0.0, cb - 0.008, 0.02), ar_p(-0.62, cb - 0.045, 0.02)],
              luz(LARANJA), liso("#ffa860", 0.3), (0.0, 0.3, 1.0))
    # os dois lóbulos da frente, de cada lado da boca
    for sx in (-1.0, 1.0):
        x = sx * 0.95
        z0 = ar_frente(x) + 0.5
        y = AR_Y + 0.12
        prisma(corpo, [(x - 0.26, y, z0), (x + 0.26, y, z0), (x + 0.2 * sx + 0.1, y - 0.1, z0 - 1.15),
                       (x + 0.2 * sx - 0.1, y - 0.1, z0 - 1.15)], 0.24, PECAS, cor("#8a5234", 0.6, sem=40),
               cor(OSSO, 0.5, sem=41), chanfro=0.05)
        chapa(corpo, [(x - 0.07, y + 0.012, z0 - 0.25), (x + 0.07, y + 0.012, z0 - 0.25),
                      (x + 0.2 * sx + 0.04, y - 0.06, z0 - 0.95), (x + 0.2 * sx - 0.04, y - 0.06, z0 - 0.95)],
              luz(LARANJA), liso("#ffa860", 0.3), (0.0, 1.0, 0.0))
    # as fendas do casco, na beira da frente (a viseira) e na de trás
    for x in (-0.95, -0.45, 0.45, 0.95):
        ar_fenda(corpo, x, 0.012, 0.085, 0.15)
        ar_fenda(corpo, x * 0.8, 0.89, 0.975, 0.12)
    # o brilho das dobradiças: a parede de lado do casco, que aparece quando a asa desce
    for sx in (-1.0, 1.0):
        x = sx * (AR_X1 + 0.004)
        pts = [ar_p(x, c, -0.03) for c in AR_C[1:-1]] + [ar_p(x, c, -0.03, cima=False) for c in reversed(AR_C[1:-1])]
        chapa(corpo, pts, luz(LARANJA), liso("#ff9a50", 0.3), (sx, 0.0, 0.0))
    O.sombrear([corpo], raios=12, dist=1.5, forca=0.4, chao_y=-5.0)
    nos = [corpo]

    for nome, sx in (("E", -1.0), ("D", 1.0)):
        asa = O.no("Asa_" + nome, (sx * AR_X1, AR_Y + 0.07, 0.0), corpo)
        ar_tabua(asa, [sx * AR_X1, sx * 2.9, sx * AR_X2], 3)
        a, b = sorted((sx * (AR_X1 + 0.12), sx * (AR_X2 - 0.12)))
        ar_placa(asa, a, b, 0.24, 0.56, 0.13, 50, nx=2, ncd=2)
        ar_placa(asa, a, b, 0.52, 0.84, 0.09, 52, nx=2, ncd=2)
        for x in (1.85, 2.4, 2.95, 3.5, 4.0):
            ar_fenda(asa, sx * x, 0.03, 0.2, 0.17)
            ar_fenda(asa, sx * x, 0.87, 0.975, 0.12)
        xw = sx * (AR_X2 + 0.004)
        pts = [ar_p(xw, c, -0.02) for c in AR_C[1:-1]] + [ar_p(xw, c, -0.02, cima=False) for c in reversed(AR_C[1:-1])]
        chapa(asa, pts, luz(LARANJA), liso("#ff9a50", 0.3), (sx, 0.0, 0.0))
        O.sombrear([asa], raios=10, dist=1.2, forca=0.35, chao_y=-5.0)
        nos.append(asa)
        ponta = O.no("Ponta_" + nome, (sx * AR_X2, AR_Y + 0.03, 0.15), asa)
        ar_tabua(ponta, [sx * AR_X2, sx * 5.75, sx * 6.9, sx * ENV], 5)
        a, b = sorted((sx * (AR_X2 + 0.12), sx * 6.3))
        ar_placa(ponta, a, b, 0.26, 0.8, 0.08, 54, nx=2, ncd=2, cunha=0.1 if sx > 0 else 0.0)
        for x in (4.75, 5.3, 5.85, 6.35):
            ar_fenda(ponta, sx * x, 0.04, 0.22, 0.15)
        O.sombrear([ponta], raios=10, dist=1.0, forca=0.35, chao_y=-5.0)
        nos.append(ponta)

    # as duas fitas da cauda: quatro gomos chatos cada, um filho do outro
    comp = 2.35
    for nome, sx in (("E", -1.0), ("D", 1.0)):
        pai = corpo
        for k in range(4):
            raiz = V((sx * 0.42, AR_Y + 0.05, 4.15 + comp * k))
            fita = O.no("Fita_%s%d" % (nome, k + 1), raiz, pai)
            w0, w1 = 0.5 - 0.1 * k, 0.4 - 0.1 * k
            fim = raiz + V((0.0, 0.0, comp + 0.08))
            pts = [raiz + V((-w0, 0.0, -0.1)), raiz + V((w0, 0.0, -0.1)), fim + V((w1, 0.0, 0.0)), fim + V((-w1, 0.0, 0.0))]
            if k == 3:
                pts = pts[:2] + [fim + V((0.0, 0.0, 0.5))]
            prisma(fita, pts, 0.09 - 0.012 * k, PECAS, cor("#8a5234", 0.6, gasto="#6a3a26", escala=1.2, sem=60 + k),
                   cor(OSSO, 0.5, sem=61 + k), chanfro=0.03, n=(0.0, 1.0, 0.0))
            chapa(fita, [raiz + V((-0.05, 0.012, 0.25)), raiz + V((0.05, 0.012, 0.25)),
                         raiz + V((0.03, 0.012, comp - 0.25)), raiz + V((-0.03, 0.012, comp - 0.25))], luz(LARANJA),
                  liso("#ffa860", 0.3), (0.0, 1.0, 0.0))
            nos.append(fita)
            pai = fita
    return nos


BICHOS = {"tatu_pedra": tatu_pedra, "escorpiao_vela": escorpiao_vela, "gafanhoto_mola": gafanhoto_mola,
          "arraia_dunas": arraia_dunas}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
