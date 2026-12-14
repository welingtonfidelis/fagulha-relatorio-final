#!/usr/bin/env python3
"""A fauna do gelo (relatório §318, a lista nova dele, no lugar da §310): três criaturas comuns e um gigante raro,
pelo kit orgânico (tools/kit_organico.py, PADRAO-MODELOS §6). Nada aqui lembra bicho da Terra: não há cabeça, olho,
boca, antena, asa, cauda nem pata de inseto. São cristais, anéis e monólitos: simetria de cristal, peças que flutuam
e giram, o miolo aceso à mostra e a casca geométrica de quitina, como a colônia do jogo (placas duras e brilho por
dentro). Tudo facetado (sem alisar): a cor nos vértices no material `pecas`, o que brilha sempre em `luz_<cor>` e o
que se vê através em `transl_<cor>`.

- o octaedro-salto (`octaedro_salto`, 0,74 m de alto): o cristal de oito faces de gelo de ver através, numa armação
  de quitina branco-azulada (as doze arestas e as seis pontas), com o núcleo aceso solto no meio (`Nucleo`, o pivô no
  meio do cristal: gira e incha a cada pulso) e o anel do pulso no chão (`Pulso`: o jogo o mostra só no salto).
- a drusa-móvel (`drusa_movel`, 1,2 m de base, 1,45 m de alto): três cristais azuis tortos, de tamanhos desiguais,
  numa base de pedra escura com neve em cima. Por baixo, o ventre aceso e as quatro garras curtas (`Garra_0`–
  `Garra_3`, o pivô onde nascem, espalhadas sem par nem lado): parada, o jogo a abaixa na neve e recolhe as garras,
  e só sobra a pedra com cristais.
- a fita-aurora (`fita_aurora`, 1,5 m de diâmetro): o núcleo fino de seis lados, escuro, com as faixas acesas, e
  dois anéis de membrana azul-gelo de ver através, um dentro do outro (`Anel_1` o de fora, `Anel_2` o de dentro, o
  pivô no meio do núcleo): cada um tem a borda acesa, as nervuras escuras e umas contas de quitina. Deitados no
  modelo; o jogo os gira em eixos opostos.
- o arado-monolito (`arado_monolito`, 27 m): a proa em cunha de três lados, maciça, de quitina negra (`Proa`, o
  pivô no chão embaixo do meio dela; entra meio metro na neve), e cinco blocos que flutuam em fila atrás dela
  (`Bloco_1`–`Bloco_5`, o pivô no chão embaixo de cada um): duas cascas negras presas pela viga da cumeeira e pela
  quilha, com o núcleo azul-ciano à mostra no meio (`Nucleo_1`–`Nucleo_5`, o pivô no meio do bloco). Soltos, os
  blocos de gelo que ele quebra (`Gelo_0`–`Gelo_2`) e os cacos que saltam (`Caco_0`–`Caco_2`): o jogo os tira da
  criatura e espalha no caminho.

Coordenadas do Godot (Y para cima, -Z a frente, +X a direita), o pivô de cada criatura no chão, embaixo do meio do
corpo, metros de verdade.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_gelo.py \\
      [-- octaedro_salto drusa_movel fita_aurora arado_monolito]
Saída: assets/fauna/gelo/<id>.glb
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
SAIDA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "fauna", "gelo")
PECAS = O.material("pecas")

# O `transl_*` do kit de exportar comum sai sem o alfa (só o kit dos marcos em alta o grava): aqui ele vai no
# material, que é de onde o jogo o lê (`LugaresVisual._material_bioma`).
_material_do_kit = K.material


def _material(nome):
    novo = nome not in K._mats_cache
    m = _material_do_kit(nome)
    if novo and nome.startswith("transl_"):
        p = m.node_tree.nodes.get("Principled BSDF")
        p.inputs["Base Color"].default_value = (*O.linear(O.rgb(nome[7:])), 1.0)
        p.inputs["Alpha"].default_value = O.ALFA.get(nome, 0.45)
        m.surface_render_method = "BLENDED"
    return m


K.material = _material


def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def transl(cor, alfa):
    return O.material("transl_" + cor.lstrip("#"), alfa)


def liso(cor, aspero=0.5):
    c = O.rgb(cor)
    return lambda co, nrm: (*c, aspero)


def pele(cor, aspero=0.5, gasto=None, escala=3.0, topo=None, y0=0.0, y1=1.0, sem=0):
    """A cor da quitina: a `cor` com manchas de `gasto` pelo ruído e a cor `topo` subindo de `y0` a `y1`."""
    c0 = O.rgb(cor)
    g = O.rgb(gasto) if gasto else None
    tp = O.rgb(topo) if topo else None
    off = V((sem * 13.1, sem * 7.3, sem * 3.7))

    def fn(co, nrm):
        c = c0
        if g:
            c = O.mistura(c, g, O.suave(-0.15, 0.45, noise.fractal(co * escala + off, 0.8, 2.0, 3)))
        if tp:
            c = O.mistura(c, tp, O.suave(y0, y1, co.y))
        return (*c, aspero)
    return fn


def anel_y(c, rx, rz, n=6, fase=0.0):
    """A seção de `n` pontas deitada (no plano XZ), no y de `c`."""
    return [V((c[0] + rx * math.cos(fase + k * TAU / n), c[1], c[2] + rz * math.sin(fase + k * TAU / n)))
            for k in range(n)]


def bloco(no_, rings, mat, fn, tampa0=True, tampa1=True):
    """O sólido facetado entre anéis."""
    O.aneis(no_, rings, mat, fn, tampa0=tampa0, tampa1=tampa1, smooth=False)


def espeto(no_, pts, raios, mat, fn, lados=4, secao=(1.0, 1.0), cima=None, ponta=True):
    """A barra, a garra: o tubo facetado de poucos lados (que acaba em ponta ou numa tampa)."""
    O.tubo(no_, pts, raios, mat, fn, lados=lados, secao=secao, cima=cima, ponta=ponta, smooth=False)


def face(no_, pts, mat, fn, fora):
    """Uma face só, com a normal para o lado de `fora`."""
    t = bmesh.new()
    f = t.faces.new([t.verts.new(V(p)) for p in pts])
    f.normal_update()
    if f.normal.dot(V(fora)) < 0.0:
        f.normal_flip()
    O.anexar(no_, t, mat, fn, smooth=False)


def casca(no_, pts, mat, fn):
    """O sólido facetado que embrulha os pontos (as faces no mesmo plano viram uma só)."""
    t = bmesh.new()
    for p in pts:
        t.verts.new(V(p))
    r = bmesh.ops.convex_hull(t, input=list(t.verts))
    lixo = list({g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if lixo:
        bmesh.ops.delete(t, geom=lixo, context="VERTS")
    bmesh.ops.dissolve_limit(t, angle_limit=0.02, verts=list(t.verts), edges=list(t.edges))
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    O.anexar(no_, t, mat, fn, smooth=False)


def caixa(no_, c, eixo_x, eixo_y, eixo_z, mat, fn):
    """A caixa de meio `c` com os três meios-lados dados (vetores)."""
    c, ex, ey, ez = V(c), V(eixo_x), V(eixo_y), V(eixo_z)
    casca(no_, [c + ex * a + ey * b + ez * d for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)], mat, fn)


def pedra(no_, c, raios, mat, fn, sem=0, ruido=0.28, sub=1, base=None):
    """O bloco de gelo, a pedra: a esfera de poucas faces amassada pelo ruído, facetada."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1.0)
    rnd = random.Random(sem)
    off = V((rnd.uniform(0, 9), rnd.uniform(0, 9), rnd.uniform(0, 9)))
    for v in t.verts:
        d = v.co.normalized()
        f = 1.0 + ruido * noise.noise(d * 1.7 + off) + ruido * 0.6 * (rnd.random() - 0.5)
        v.co = V(c) + V((d.x * raios[0], d.y * raios[1], d.z * raios[2])) * f
        if base is not None and v.co.y < base:
            v.co.y = base
    O.anexar(no_, t, mat, fn, smooth=False)


def placa(no_, cantos, esp, fora, mat, fn, aperta=0.14):
    """A placa levantada `esp` em cima dos `cantos` (em volta), com a beira chanfrada; `fora` diz o lado de cima."""
    cs = [V(p) for p in cantos]
    n = (cs[1] - cs[0]).cross(cs[-1] - cs[0]).normalized()
    if n.dot(V(fora)) < 0.0:
        n = -n
    meio = sum(cs, V((0, 0, 0))) / len(cs)
    base = [p - n * 0.03 for p in cs]
    topo = [p.lerp(meio, aperta) + n * esp for p in cs]
    bloco(no_, [base, topo], mat, fn, tampa0=False)


def aro(no_, c, raio, larg, alto, n, mat, fn, fase=0.0):
    """O aro deitado em volta de `c` (o eixo em Y): a seção em losango de `larg` (no raio) por `alto`, fechado."""
    c = V(c)
    t = bmesh.new()
    secs = []
    for k in range(n):
        a = fase + k * TAU / n
        d = V((math.cos(a), 0.0, math.sin(a)))
        secs.append([t.verts.new(c + d * (raio + dx) + V((0.0, dy, 0.0)))
                     for dx, dy in ((larg, 0.0), (0.0, alto), (-larg, 0.0), (0.0, -alto))])
    for k in range(n):
        a, b = secs[k], secs[(k + 1) % n]
        for i in range(4):
            t.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    O.anexar(no_, t, mat, fn, smooth=False)


# ================================================================ o octaedro-salto

def octaedro_salto():
    corpo = O.no("Corpo")
    C = V((0.0, 0.36, 0.0))  # o meio do cristal (a ponta de baixo toca o chão)
    R, HU, HD = 0.27, 0.38, 0.36
    topo, fundo = C + V((0.0, HU, 0.0)), C - V((0.0, HD, 0.0))
    eq = [C + V((R * math.cos(a), 0.0, R * math.sin(a))) for a in (math.pi / 4 + k * TAU / 4 for k in range(4))]
    # as oito faces: gelo azulado de ver através (o núcleo aparece por dentro)
    gelo = transl("#7fbdf2", 0.62)
    cor_gelo = liso("#7fbdf2", 0.1)
    for k in range(4):
        a, b = eq[k], eq[(k + 1) % 4]
        for tri in ((topo, a, b), (fundo, b, a)):
            m = (tri[0] + tri[1] + tri[2]) / 3.0
            face(corpo, [p.lerp(m, 0.03) for p in tri], gelo, cor_gelo, m - C)
    # a armação de quitina branco-azulada: as doze arestas (mais grossas na cintura) e as seis pontas
    quit_ = pele("#eaf2fb", 0.32, gasto="#b9cfe8", escala=9.0, sem=1)
    for k in range(4):
        a, b = eq[k], eq[(k + 1) % 4]
        espeto(corpo, [topo, a], [0.02, 0.027], PECAS, quit_, ponta=False)
        espeto(corpo, [fundo, a], [0.02, 0.027], PECAS, quit_, ponta=False)
        espeto(corpo, [a, b], [0.027, 0.027], PECAS, quit_, ponta=False)
    ponta = pele("#9fb9da", 0.3, gasto="#7f9cc4", escala=9.0, sem=2)
    for v, viz in ((topo, eq), (fundo, eq), (eq[0], (topo, fundo, eq[1], eq[3])), (eq[1], (topo, fundo, eq[0], eq[2])),
                   (eq[2], (topo, fundo, eq[1], eq[3])), (eq[3], (topo, fundo, eq[0], eq[2]))):
        fora = (v - C).normalized()
        casca(corpo, [v + fora * 0.035] + [v + (o - v).normalized() * 0.105 + fora * 0.012 for o in viz]
              + [v - fora * 0.03], PECAS, ponta)
    O.sombrear([corpo], raios=16, dist=0.5, forca=0.4)
    # o núcleo: um octaedro menor, aceso, virado de quina para as faces da casca
    nucleo = O.no("Nucleo", C, corpo)
    ciano = luz("#35d6ff")
    casca(nucleo, [C + V((0.0, 0.17, 0.0)), C - V((0.0, 0.17, 0.0))]
          + [C + V((0.115 * math.cos(a), 0.0, 0.115 * math.sin(a))) for a in (k * TAU / 4 for k in range(4))], ciano,
          liso("#c9f6ff", 0.3))
    # o anel do pulso, deitado no chão (o jogo só o mostra no salto)
    pulso = O.no("Pulso", (0.0, 0.0, 0.0), corpo)
    aro(pulso, (0.0, 0.03, 0.0), 0.2, 0.035, 0.012, 10, ciano, liso("#c9f6ff", 0.3))
    return [corpo, nucleo, pulso]


# ================================================================ a drusa-móvel

DRUSA_Y = 0.22  # m: a altura do ventre com as garras estendidas (o jogo a abaixa na neve quando ela para)


def _cristal(no_, p0, p1, r, sem):
    """Um cristal de seis lados, azul (escuro no pé, claro em cima), com a ponta acesa (como os tufos de cristal do
    planeta)."""
    p0, p1 = V(p0), V(p1)
    d = (p1 - p0).normalized()
    rnd = random.Random(sem)
    c0, c1 = O.rgb("#2a62c4"), O.rgb("#86c8ff")
    comp = (p1 - p0).length

    def cor(co, nrm):
        f = O.suave(0.0, 1.0, (co - p0).dot(d) / comp)
        return (*O.mistura(c0, c1, f * (0.75 + 0.25 * rnd.random())), 0.14)
    espeto(no_, [p0, p0.lerp(p1, 0.74), p0.lerp(p1, 0.87)], [r, r * 0.9, r * 0.45], PECAS, cor, lados=6, ponta=False)
    ciano = luz("#35d6ff")
    espeto(no_, [p0.lerp(p1, 0.868), p1], [r * 0.45, 0.0], ciano, liso("#c9f6ff", 0.3), lados=6, ponta=False)


def drusa_movel():
    corpo = O.no("Corpo")
    Y = DRUSA_Y

    def cor_base(co, nrm):
        # a pedra escura do gelo, com a neve pousada em cima (como as pedras do planeta)
        c = O.mistura(O.rgb("#3b445b"), O.rgb("#262d3f"),
                      O.suave(-0.15, 0.45, noise.fractal(co * 5.0 + V((3.1, 0.7, 5.2)), 0.8, 2.0, 3)))
        neve = O.suave(0.35, 0.75, nrm.y) * O.suave(Y + 0.1, Y + 0.24, co.y)
        c = O.mistura(c, O.rgb("#e8f0fa"), 0.92 * neve)
        return (*c, 0.62)
    pedra(corpo, (0.03, Y + 0.12, 0.0), (0.56, 0.26, 0.46), PECAS, cor_base, sem=4, ruido=0.2, sub=2, base=Y)
    pedra(corpo, (-0.36, Y + 0.07, 0.22), (0.3, 0.19, 0.27), PECAS, cor_base, sem=7, ruido=0.25, sub=1, base=Y)
    pedra(corpo, (0.3, Y + 0.06, -0.26), (0.25, 0.16, 0.22), PECAS, cor_base, sem=9, ruido=0.25, sub=1, base=Y)
    # os três cristais, desiguais e tortos (nenhum de par com outro)
    _cristal(corpo, (0.05, Y + 0.16, 0.04), (-0.14, Y + 1.24, -0.1), 0.175, 1)
    _cristal(corpo, (0.27, Y + 0.14, -0.1), (0.62, Y + 0.84, -0.3), 0.125, 2)
    _cristal(corpo, (-0.24, Y + 0.12, 0.2), (-0.5, Y + 0.56, 0.47), 0.095, 3)
    # o ventre: a placa escura de quitina e o miolo aceso por baixo (dentro da neve quando ela está parada)
    ciano = luz("#35d6ff")
    bloco(corpo, [anel_y((0.0, Y + 0.01, 0.0), 0.43, 0.35, n=8, fase=0.2),
                  anel_y((0.0, Y - 0.07, 0.0), 0.36, 0.29, n=8, fase=0.2)], ciano, liso("#c9f6ff", 0.3), tampa0=False)
    bloco(corpo, [anel_y((0.0, Y - 0.065, 0.0), 0.3, 0.24, n=8, fase=0.2),
                  anel_y((0.0, Y - 0.105, 0.0), 0.22, 0.17, n=8, fase=0.2)], PECAS, liso("#141a28", 0.5), tampa0=False)
    O.sombrear([corpo], raios=16, dist=0.7, forca=0.45)
    # as quatro garras curtas, espalhadas sem par: a coxa sai de baixo da pedra e a unha desce em gancho
    nos = [corpo]
    coxa = pele("#1c2436", 0.45, gasto="#2c3852", escala=6.0, sem=3)

    def cor_unha(co, nrm):
        return (*O.mistura(O.rgb("#dfeaf8"), O.rgb("#1c2436"), O.suave(0.02, 0.2, co.y)), 0.3)
    for k, graus in enumerate((38.0, 152.0, 221.0, 308.0)):
        a = math.radians(graus)
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        h = V((d.x * 0.3, Y - 0.03, d.z * 0.25))
        garra = O.no("Garra_%d" % k, h, corpo)
        j = V((d.x * 0.5, Y - 0.005, d.z * 0.43))
        pe = V((d.x * 0.56, 0.0, d.z * 0.48))
        espeto(garra, [h, j], [0.085, 0.075], PECAS, coxa, secao=(0.6, 1.0), cima=(0, 1, 0), ponta=False)
        espeto(garra, [j + V((0, 0.03, 0)), j.lerp(pe, 0.45) + d * 0.045, pe], [0.075, 0.055, 0.012], PECAS, cor_unha,
               secao=(0.6, 1.0), cima=tuple(d))
        casca(garra, [j + lado * s * 0.05 + V((0.0, dy, 0.0)) + d * dx for s in (-1, 1)
                      for dy, dx in ((0.075, 0.0), (0.03, 0.05), (0.02, -0.03))], ciano, liso("#c9f6ff", 0.3))
        nos.append(garra)
    O.sombrear(nos[1:], raios=12, dist=0.4, forca=0.35)
    return nos


# ================================================================ a fita-aurora

FITA_Y = 0.76  # m: o meio do núcleo acima do pivô (pousada, o anel de fora quase toca o chão)


def _anel_fita(nome, pai, c, r0, r1, n, nervuras, contas, sem):
    """Um anel de membrana, deitado: a fita de ver através de `r0` a `r1`, a borda de fora acesa, a de dentro e as
    nervuras escuras, e as contas de quitina presas na borda (em ângulos sem simetria)."""
    c = V(c)
    no_ = O.no(nome, c, pai)
    memb = transl("#4fa6f5", 0.5)
    cor_memb = liso("#4fa6f5", 0.1)
    escuro = pele("#16223d", 0.4, gasto="#22335a", escala=7.0, sem=sem)
    for k in range(n):
        a0, a1 = k * TAU / n, (k + 1) * TAU / n
        q = [c + V((math.cos(a) * r, 0.0, math.sin(a) * r)) for a, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]
        face(no_, q, memb, cor_memb, (0, 1, 0))
        face(no_, q, memb, cor_memb, (0, -1, 0))
    aro(no_, c, r1, 0.02, 0.02, n, luz("#22b8ff"), liso("#bdeeff", 0.3))
    aro(no_, c, r0, 0.014, 0.016, n, PECAS, escuro)
    for k in range(nervuras):
        a = (k + 0.5) * TAU / nervuras
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        caixa(no_, c + d * (r0 + r1) * 0.5, lado * 0.011, V((0, 0.009, 0)), d * (r1 - r0) * 0.5, PECAS, escuro)
    for graus in contas:
        a = math.radians(graus)
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        m = c + d * (r0 + r1) * 0.5
        casca(no_, [m + lado * s * w + V((0.0, y, 0.0)) + d * e for s in (-1, 1)
                    for w, y, e in ((0.055, 0.0, (r1 - r0) * 0.5 + 0.035), (0.055, 0.0, -(r1 - r0) * 0.5 - 0.02),
                                    (0.035, 0.034, 0.03), (0.035, -0.034, 0.03))], PECAS, escuro)
        caixa(no_, m + d * ((r1 - r0) * 0.5 + 0.04), lado * 0.03, V((0, 0.014, 0)), d * 0.012, luz("#22b8ff"),
              liso("#bdeeff", 0.3))
    return no_


def fita_aurora():
    corpo = O.no("Corpo")
    C = V((0.0, FITA_Y, 0.0))
    escuro = pele("#16223d", 0.4, gasto="#263a66", escala=9.0, sem=1)
    ciano = luz("#22b8ff")
    cl = liso("#bdeeff", 0.3)

    def gomo(y0, y1, r0, r1, mat=PECAS, fn=escuro):
        bloco(corpo, [anel_y((0.0, C.y + y0, 0.0), r0, r0), anel_y((0.0, C.y + y1, 0.0), r1, r1)], mat, fn)
    # o núcleo: gomos escuros de seis lados com as faixas acesas entre eles, o cubo do meio e as duas pontas
    for s in (-1.0, 1.0):
        gomo(s * 0.34, s * 0.285, 0.012, 0.05)
        gomo(s * 0.285, s * 0.175, 0.05, 0.058)
        gomo(s * 0.175, s * 0.15, 0.04, 0.04, ciano, cl)
        gomo(s * 0.15, s * 0.06, 0.062, 0.066)
        gomo(s * 0.06, s * 0.03, 0.045, 0.045, ciano, cl)
    gomo(-0.03, 0.03, 0.092, 0.092)
    O.sombrear([corpo], raios=12, dist=0.3, forca=0.3)
    a1 = _anel_fita("Anel_1", corpo, C, 0.6, 0.74, 24, 8, (15.0, 148.0, 251.0), 2)
    a2 = _anel_fita("Anel_2", corpo, C, 0.38, 0.5, 20, 6, (80.0, 262.0), 3)
    return [corpo, a1, a2]


# ================================================================ o arado-monolito

PROA_EST = [(-4.7, 0.07, 0.4), (-3.6, 0.78, 1.6), (-2.0, 1.8, 3.0), (0.2, 2.75, 4.3), (2.4, 3.1, 4.9)]  # z, a meia
# largura e a altura de cada seção da proa
PROA_FUNDO = -0.5  # m: o quanto a proa entra na neve
BLOCO_Z = [5.7, 10.0, 14.1, 17.9, 21.4]  # m atrás do pivô da proa: o meio de cada bloco
BLOCO_S = [1.0, 0.94, 0.86, 0.76, 0.64]  # o tamanho de cada um
BLOCO_Y = 0.9  # m: a altura em que flutuam


def _perfil_proa(z, w, h):
    return [V((-w, PROA_FUNDO, z)), V((-0.6 * w, 0.5 * h, z)), V((0.0, h, z)), V((0.6 * w, 0.5 * h, z)),
            V((w, PROA_FUNDO, z))]


def _negro(sem, gume=None):
    """A quitina negra do arado: quase preta, azulada nas manchas, e clara onde o gelo a gastou (`gume(co)` de 0 a
    1)."""
    def fn(co, nrm):
        c = O.mistura(O.rgb("#10141d"), O.rgb("#222b3e"),
                      O.suave(-0.1, 0.5, noise.fractal(co * 0.8 + V((sem * 3.3, 1.7, sem * 5.9)), 0.8, 2.0, 3)))
        if gume:
            c = O.mistura(c, O.rgb("#8fa3c4"), gume(co))
        return (*c, 0.36)
    return fn


def _proa(raiz):
    proa = O.no("Proa", (0.0, 0.0, 0.0), raiz)
    rings = [_perfil_proa(*e) for e in PROA_EST]
    z1, w1, h1 = PROA_EST[-1]
    rings.append(_perfil_proa(z1 + 0.6, w1 * 0.84, h1 * 0.86))

    def gume(co):
        # o fio da cunha (a aresta de cima, na frente) e a beira de baixo, gastos pelo gelo
        f = (co.z - PROA_EST[0][0]) / (z1 - PROA_EST[0][0])
        h = 0.4 + (h1 - 0.4) * f
        fio = O.suave(0.86, 0.99, co.y / max(h, 0.1)) * (1.0 - O.suave(0.55, 0.95, f))
        return max(fio, 0.55 * (1.0 - O.suave(0.0, 0.7, co.y)) * (1.0 - O.suave(0.5, 1.0, f)))
    bloco(proa, rings, PECAS, _negro(1, gume))
    ciano = luz("#19c8f5")
    cl = liso("#a8f0ff", 0.25)

    def pt(s, u, v):
        """O ponto do flanco `s` (-1 o esquerdo, +1 o direito): `u` do bico (0) à popa (1), `v` da neve (0) ao fio."""
        x = u * (len(PROA_EST) - 1)
        i = min(int(x), len(PROA_EST) - 2)
        f = x - i
        idx = (0, 1, 2) if s < 0 else (4, 3, 2)

        def no_anel(r):
            a, b, c = r[idx[0]], r[idx[1]], r[idx[2]]
            return a.lerp(b, v * 2.0) if v < 0.5 else b.lerp(c, v * 2.0 - 1.0)
        return no_anel(rings[i]).lerp(no_anel(rings[i + 1]), f)
    # as placas dos flancos, em degraus cada vez mais grossos para trás, com a fresta acesa na frente de cada uma
    cor_placa = _negro(2)
    for s in (-1.0, 1.0):
        fora = (s, 0.6, -0.3)
        for u0, u1, v0, v1, esp in ((0.3, 0.53, 0.07, 0.47, 0.09), (0.52, 0.77, 0.07, 0.47, 0.13),
                                    (0.76, 0.985, 0.07, 0.47, 0.17), (0.45, 0.72, 0.55, 0.92, 0.1),
                                    (0.71, 0.985, 0.55, 0.92, 0.15)):
            d = 0.07 if v0 < 0.5 else 0.1
            placa(proa, [pt(s, u0 + d, v0), pt(s, u1, v0), pt(s, u1, v1), pt(s, u0, v1)], esp, fora, PECAS,
                  cor_placa, aperta=0.06)
            placa(proa, [pt(s, u0 + d - 0.03, v0 + 0.03), pt(s, u0 + d - 0.006, v0 + 0.03),
                         pt(s, u0 - 0.006, v1 - 0.03), pt(s, u0 - 0.03, v1 - 0.03)], 0.035, fora, ciano, cl,
                  aperta=0.02)
    # a popa: o miolo aceso à mostra, num rasgo de três lados (ilumina o primeiro bloco)
    zp = z1 + 0.6
    placa(proa, [(-1.35, 0.55, zp), (1.35, 0.55, zp), (0.0, 3.1, zp)], 0.07, (0, 0, 1), ciano, cl, aperta=0.05)
    for s in (-1.0, 1.0):
        placa(proa, [(s * 1.75, 0.3, zp), (s * 2.3, 0.3, zp), (s * 0.95, 3.0, zp), (s * 0.62, 3.0, zp)], 0.16,
              (0, 0, 1), PECAS, cor_placa, aperta=0.05)
    return proa


def _perfil_bloco(z, b, h, f=1.0):
    """A seção de um bloco (de frente): a quilha estreita, os dois ombros e a cumeeira, como a popa da proa. `f`
    encolhe em volta do meio."""
    cy = BLOCO_Y + 0.45 * h
    return [V((x * b * f, cy + (y * h - 0.45 * h) * f, z)) for x, y in (
        (-0.55, 0.0), (-1.0, 0.42), (0.0, 1.0), (1.0, 0.42), (0.55, 0.0))]


def _bloco(k, raiz):
    s = BLOCO_S[k]
    z = BLOCO_Z[k]
    a, b, h = 1.7 * s, 1.9 * s, 3.1 * s
    cy = BLOCO_Y + 0.45 * h
    no_ = O.no("Bloco_%d" % (k + 1), (0.0, 0.0, z), raiz)
    cor = _negro(3 + k)
    cor_placa = _negro(9 + k)
    ciano = luz("#19c8f5")
    cl = liso("#a8f0ff", 0.25)
    # as duas cascas (a da frente e a de trás), chanfradas nas pontas
    for lado in (-1.0, 1.0):
        rings = [_perfil_bloco(z + lado * a, b, h, 0.78), _perfil_bloco(z + lado * 0.8 * a, b, h),
                 _perfil_bloco(z + lado * 0.4 * a, b, h), _perfil_bloco(z + lado * 0.34 * a, b, h, 0.88)]
        bloco(no_, rings, PECAS, cor)
        # as placas dos flancos (em cima e embaixo do ombro), um degrau acima
        r0, r1 = rings[1], rings[2]
        for sx, (i0, i1, i2) in ((-1.0, (0, 1, 2)), (1.0, (4, 3, 2))):
            for ia, ib in ((i0, i1), (i1, i2)):
                q = [r0[ia].lerp(r0[ib], 0.1), r0[ia].lerp(r0[ib], 0.9), r1[ia].lerp(r1[ib], 0.9),
                     r1[ia].lerp(r1[ib], 0.1)]
                q = [p.lerp(sum(q, V((0, 0, 0))) / 4.0, 0.05) for p in q]
                placa(no_, q, 0.1 * s + 0.03, (sx, 0.5 if ia != i0 else -0.2, 0.0), PECAS, cor_placa, aperta=0.07)
    # a viga da cumeeira e a quilha, que prendem as duas cascas por cima e por baixo do núcleo
    caixa(no_, (0.0, BLOCO_Y + h - 0.22 * s, z), (0.17 * s, 0, 0), (0, 0.15 * s, 0), (0, 0, 0.5 * a), PECAS, cor_placa)
    caixa(no_, (0.0, BLOCO_Y + 0.1 * s, z), (0.36 * s, 0, 0), (0, 0.12 * s, 0), (0, 0, 0.5 * a), PECAS, cor_placa)
    # o núcleo azul-ciano à mostra entre as cascas: um cristal de seis lados atravessado, com as duas pontas para
    # fora dos flancos
    nucleo = O.no("Nucleo_%d" % (k + 1), (0.0, cy, z), no_)
    anel = [V((0.0, cy + 0.36 * h * math.cos(t), z + 0.3 * a * math.sin(t))) for t in (i * TAU / 6 for i in range(6))]
    casca(nucleo, [V((-1.08 * b, cy, z)), V((1.08 * b, cy, z))] + [p + V((sx * 0.5 * b, 0, 0)) for p in anel
                                                                for sx in (-1, 1)], ciano, cl)
    # tudo um pouco deitado para trás, como o fio da proa
    for n in (no_, nucleo):
        for v in n.bm.verts:
            v.co.z += 0.2 * (v.co.y - cy)
    return no_, nucleo


def _bloco_gelo(nome, raios, sem, pai, onde):
    """Um bloco de gelo do caminho (o pivô no pé; o jogo o enterra um pouco)."""
    n = O.no(nome, onde, pai)
    cor = pele("#b3d6f2", 0.16, gasto="#8dbbe6", escala=1.2, topo="#f1f8ff", y0=raios[1] * 0.9, y1=raios[1] * 1.9,
               sem=sem)
    c = V(onde) + V((0.0, raios[1] * 0.7, 0.0))
    pedra(n, c, raios, PECAS, cor, sem=sem, ruido=0.3, base=onde[1] - 0.3)
    rnd = random.Random(sem)
    for k in range(3):
        a = rnd.uniform(0, TAU)
        p = c + V((math.cos(a) * raios[0] * 0.5, -raios[1] * 0.2, math.sin(a) * raios[2] * 0.5))
        O.lamina(n, p, p + V((math.cos(a) * 0.5, raios[1] * rnd.uniform(1.0, 1.5), math.sin(a) * 0.5)),
                 raios[0] * 0.32, raios[0] * 0.26, PECAS, cor, lados=5, sem=sem * 3 + k, torto=0.3)
    return n


def _caco_gelo(nome, tam, sem, pai, onde):
    """Um caco que salta quando o bloco quebra (o pivô no meio)."""
    n = O.no(nome, onde, pai)
    cor = pele("#c2e0f7", 0.14, gasto="#9cc6ea", escala=2.5, sem=sem)
    pedra(n, onde, (tam, tam * 0.7, tam * 0.85), PECAS, cor, sem=sem, ruido=0.45, sub=1)
    return n


def arado_monolito():
    meio = 0.5 * (PROA_EST[0][0] + BLOCO_Z[-1] + 1.7 * BLOCO_S[-1])
    raiz = K.NoBuilder("Arado", (0.0, 0.0, meio), vazio=True)
    proa = _proa(raiz)
    nos = [raiz, proa]
    acesos = []
    for k in range(len(BLOCO_Z)):
        b, n = _bloco(k, raiz)
        nos.append(b)
        acesos.append(n)
    O.sombrear(nos[1:], raios=14, dist=2.5, forca=0.55, extra=acesos)
    nos += acesos
    # os blocos de gelo do caminho e os cacos (soltos: o jogo os tira daqui)
    for k, r in enumerate(((1.0, 0.75, 0.85), (0.75, 0.95, 0.7), (1.25, 0.6, 1.0))):
        nos.append(_bloco_gelo("Gelo_%d" % k, r, 60 + k, raiz, (0.0, 0.0, BLOCO_Z[k])))
    for k, t in enumerate((0.42, 0.3, 0.52)):
        nos.append(_caco_gelo("Caco_%d" % k, t, 70 + k, raiz, (0.0, 1.2, BLOCO_Z[k])))
    return nos


BICHOS = {"octaedro_salto": octaedro_salto, "drusa_movel": drusa_movel, "fita_aurora": fita_aurora,
          "arado_monolito": arado_monolito}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


if __name__ == "__main__":
    main()
