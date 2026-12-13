#!/usr/bin/env python3
"""A fauna do gelo (relatório §310, a lista dele): três bichos comuns e um gigante raro, pelo kit orgânico
(tools/kit_organico.py, PADRAO-MODELOS §6), no jeito que ele pediu: formas blocadas, placas de quitina simples,
poucos membros e detalhes que brilham. Tudo facetado (sem alisar): a cor nos vértices no material `pecas`, o que
brilha sempre em `luz_<cor>`, o que acende de noite em `noite_<cor do dia>` e o que se vê através em `transl_<cor>`.

- a pulga-de-gelo (`pulga_gelo`, 0,4 m): o corpo facetado branco-azulado, os espinhos de gelo nas costas (como
  estalactites) e as duas pernas de pular (`Perna_E`, `Perna_D`, o pivô no quadril).
- o caranguejo-cristal (`caranguejo_cristal`, 1,1 m de casco): a carapaça hexagonal chata, três cristais azuis
  espetados nas costas e seis patas pontudas (`Pata_E1`–`Pata_E3`, `Pata_D1`–`Pata_D3`, o pivô no quadril; 1 é a
  da frente).
- a mariposa-geada (`mariposa_geada`, 1,5 m de asa a asa): o corpo peludo em blocos e quatro asas geométricas que
  se vê através, com a borda acesa em azul-gelo (`Asa_FE`, `Asa_FD`, `Asa_TE`, `Asa_TD`, o pivô na raiz; batem
  girando em volta do Z de cada uma).
- o leviatã-geleira (`leviata_geleira`, 29 m): oito segmentos blindados em cunha (`Seg_0` a cabeça … `Seg_7` o rabo,
  cada um com o pivô no chão embaixo do meio dele), as placas das costas acesas em azul-ciano, um par de patas por
  segmento do meio (`Pata_<i>_E`, `Pata_<i>_D`, o pivô no quadril) e, soltos, os blocos de gelo que ele quebra
  (`Bloco_0`–`Bloco_2`) e os cacos que saltam (`Caco_0`–`Caco_2`): o jogo os tira do bicho e espalha no caminho.

Coordenadas do Godot (Y para cima, -Z a frente, +X a direita: E é -X, D é +X), o pivô de cada bicho no chão, embaixo
do meio do corpo, metros de verdade.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_gelo.py \\
      [-- pulga_gelo caranguejo_cristal mariposa_geada leviata_geleira]
Saída: assets/fauna/gelo/<id>.glb
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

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


def noite(cor_dia, cor_noite):
    return O.material("noite_" + cor_dia.lstrip("#"), noite=cor_noite)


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


def anel_z(c, rx, ry, n=6, fase=math.pi / 2):
    """A seção de `n` pontas em pé (no plano XY), no z de `c`."""
    return [V((c[0] + rx * math.cos(fase + k * TAU / n), c[1] + ry * math.sin(fase + k * TAU / n), c[2]))
            for k in range(n)]


def anel_y(c, rx, rz, n=6, fase=0.0):
    """A seção de `n` pontas deitada (no plano XZ), no y de `c`."""
    return [V((c[0] + rx * math.cos(fase + k * TAU / n), c[1], c[2] + rz * math.sin(fase + k * TAU / n)))
            for k in range(n)]


def bloco(no_, rings, mat, fn, tampa0=True, tampa1=True):
    """O sólido facetado entre anéis."""
    O.aneis(no_, rings, mat, fn, tampa0=tampa0, tampa1=tampa1, smooth=False)


def espeto(no_, pts, raios, mat, fn, lados=4, secao=(1.0, 1.0), cima=None, ponta=True):
    """A pata, o chifre: o tubo facetado de poucos lados que acaba em ponta."""
    O.tubo(no_, pts, raios, mat, fn, lados=lados, secao=secao, cima=cima, ponta=ponta, smooth=False)


def pedra(no_, c, raios, mat, fn, sem=0, ruido=0.28, sub=1, base=None):
    """O bloco de gelo: a esfera de poucas faces amassada pelo ruído, facetada."""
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


# ================================================================ a pulga-de-gelo

def pulga_gelo():
    corpo = O.no("Corpo")
    cor = pele("#dfeaf6", 0.35, gasto="#b4cde6", escala=9.0, topo="#f6fbff", y0=0.12, y1=0.3, sem=1)
    # o corpo: uma gema de seis lados, mais alta atrás (a quilha em cima, onde nascem os espinhos)
    secoes = [(-0.21, 0.135, 0.022, 0.022), (-0.14, 0.15, 0.075, 0.062), (-0.02, 0.17, 0.118, 0.10),
              (0.09, 0.18, 0.108, 0.108), (0.18, 0.165, 0.062, 0.062), (0.225, 0.15, 0.02, 0.02)]
    bloco(corpo, [anel_z((0.0, cy, z), rx, ry) for z, cy, rx, ry in secoes], PECAS, cor)

    def quilha(z):
        for (z0, c0, _, r0), (z1, c1, _, r1) in zip(secoes, secoes[1:]):
            if z0 <= z <= z1:
                f = (z - z0) / (z1 - z0)
                return c0 + r0 + (c1 + r1 - c0 - r0) * f
        return 0.2
    # os espinhos das costas: gelo de ver através, como estalactites de cabeça para cima, caídos para trás
    gelo = transl("#9fd6ff", 0.8)
    cor_gelo = liso("#9fd6ff", 0.1)
    miolo = noite("#e4f5ff", "#7fe9ff")
    for k, (z, h, w) in enumerate(((-0.10, 0.11, 0.026), (-0.03, 0.19, 0.034), (0.05, 0.26, 0.04),
                                   (0.125, 0.19, 0.034), (0.185, 0.1, 0.024))):
        y = quilha(z) - 0.02
        O.lamina(corpo, (0.0, y, z), (0.0, y + h, z + 0.38 * h), w, w * 0.8, gelo, cor_gelo, lados=4, sem=k,
                 torto=0.2)
        if h > 0.15:  # o miolo dos espinhos grandes acende de noite
            O.lamina(corpo, (0.0, y, z), (0.0, y + h * 0.62, z + 0.38 * h * 0.62), w * 0.42, w * 0.34, miolo,
                     liso("#e4f5ff", 0.2), lados=4, sem=k, torto=0.1)
    for s in (-1.0, 1.0):
        for k, (z, h) in enumerate(((0.0, 0.1), (0.1, 0.085))):
            p = V((s * 0.075, quilha(z) - 0.055, z))
            O.lamina(corpo, p, p + V((s * 0.05, h, 0.03)), 0.022, 0.018, gelo, cor_gelo, lados=4, sem=10 + k,
                     torto=0.2)
    # a linha acesa no pé dos espinhos e os olhos
    ciano = luz("#7fe9ff")
    espeto(corpo, [(0.0, quilha(z) + 0.002, z) for z in (-0.12, -0.02, 0.09, 0.18)], [0.007] * 4, ciano,
           liso("#c8f6ff", 0.3), lados=3, ponta=False)
    for s in (-1.0, 1.0):
        O.bolha(corpo, (s * 0.05, 0.168, -0.155), (0.014, 0.016, 0.014), ciano, liso("#c8f6ff", 0.3), sub=1,
                ruido=0.0)
    # as patinhas da frente (paradas) e as duas pernas de pular (nós)
    escuro = pele("#8fa9c6", 0.4, topo="#e8f1fa", y0=0.0, y1=0.06)
    nos = [corpo]
    for s in (-1.0, 1.0):
        espeto(corpo, [(s * 0.06, 0.115, -0.10), (s * 0.115, 0.075, -0.145), (s * 0.125, 0.0, -0.14)],
               [0.016, 0.013, 0.004], PECAS, escuro)
        h = V((s * 0.085, 0.165, 0.05))
        perna = O.no("Perna_E" if s < 0 else "Perna_D", h, corpo)
        j = V((s * 0.175, 0.31, 0.175))
        pe = V((s * 0.185, 0.0, 0.085))
        espeto(perna, [h, h.lerp(j, 0.45) + V((s * 0.01, 0.01, 0.0)), j], [0.036, 0.046, 0.026], PECAS, cor,
               secao=(1.0, 0.7), ponta=False)
        espeto(perna, [j, j.lerp(pe, 0.6), pe], [0.024, 0.016, 0.005], PECAS, escuro)
        nos.append(perna)
    O.sombrear(nos, raios=16, dist=0.4, forca=0.45)
    return nos


# ================================================================ o caranguejo-cristal

def caranguejo_cristal():
    corpo = O.no("Corpo")
    RX, RZ = 0.56, 0.46

    def hexa(y, s, sz=None):
        return anel_y((0.0, y, 0.0), RX * s, RZ * (sz if sz is not None else s))

    def cor_casco(co, nrm):
        # a pedra escura do gelo, com a beira do casco mais clara (a placa lê de longe) e a barriga escura
        c = O.mistura(O.rgb("#5b6885"), O.rgb("#3f4a66"),
                      O.suave(-0.15, 0.45, noise.fractal(co * 4.0 + V((3.1, 0.7, 5.2)), 0.8, 2.0, 3)))
        c = O.mistura(c, O.rgb("#aab9d2"), O.suave(0.25, 0.265, co.y) * (1.0 - O.suave(0.305, 0.32, co.y)))
        c = O.mistura(O.rgb("#2c3447"), c, O.suave(0.19, 0.25, co.y))
        return (*c, 0.55)
    bloco(corpo, [hexa(0.19, 0.66), hexa(0.26, 1.0), hexa(0.31, 1.0), hexa(0.40, 0.74), hexa(0.44, 0.54)], PECAS,
          cor_casco)
    # a placa do meio, um degrau acima, e os dentes nas seis pontas do casco
    bloco(corpo, [hexa(0.435, 0.46), hexa(0.475, 0.42), hexa(0.485, 0.3)], PECAS,
          pele("#6d7b99", 0.5, gasto="#4d5a78", escala=5.0, sem=2), tampa0=False)
    dente = pele("#c3d0e4", 0.4)
    for k, p in enumerate(hexa(0.285, 1.0)):
        d = V((p.x, 0.0, p.z)).normalized()
        O.lamina(corpo, p - d * 0.06, p + d * 0.13 + V((0, 0.02, 0)), 0.055, 0.03, PECAS, dente, lados=4, sem=k,
                 torto=0.1)
    # os cristais azuis espetados nas costas (acendem de noite) e a fresta acesa no pé de cada um
    cristal = noite("#86c4ff", "#59d0ff")
    cor_cristal = liso("#86c4ff", 0.12)
    ciano = luz("#59e0ff")
    for k, (b, tp, w) in enumerate((((-0.09, 0.44, 0.05), (-0.2, 0.98, 0.13), 0.095),
                                    ((0.15, 0.43, -0.03), (0.3, 0.8, -0.1), 0.075),
                                    ((0.03, 0.43, 0.17), (0.07, 0.7, 0.33), 0.06))):
        O.lamina(corpo, b, tp, w, w * 0.85, cristal, cor_cristal, lados=6, sem=20 + k, torto=0.18)
        bloco(corpo, [anel_y((b[0], b[1] + 0.012, b[2]), w * 1.55, w * 1.55, fase=0.3 * k),
                      anel_y((b[0], b[1] + 0.03, b[2]), w * 1.15, w * 1.15, fase=0.3 * k)], ciano,
              liso("#bdf3ff", 0.3), tampa0=False)
    # os olhos de talo e as duas placas da boca, na frente
    for s in (-1.0, 1.0):
        pe = V((s * 0.13, 0.3, -0.4))
        tp = V((s * 0.16, 0.43, -0.48))
        espeto(corpo, [pe, tp], [0.026, 0.018], PECAS, dente, ponta=False)
        O.bolha(corpo, tp + V((0, 0.02, -0.01)), (0.036, 0.036, 0.036), ciano, liso("#bdf3ff", 0.3), sub=1,
                ruido=0.0)
        O.lamina(corpo, (s * 0.055, 0.235, -0.36), (s * 0.03, 0.08, -0.47), 0.045, 0.028, PECAS, dente, lados=4,
                 sem=30, torto=0.1)
    # as seis patas pontudas: a coxa sobe até o joelho, a canela desce em ponta
    nos = [corpo]
    cor_pata = pele("#4a5672", 0.5, gasto="#343e57", escala=6.0, topo="#5d6b89", y0=0.1, y1=0.4, sem=3)

    def cor_canela(co, nrm):
        return (*O.mistura(O.rgb("#d5e2f2"), O.rgb("#4a5672"), O.suave(0.04, 0.3, co.y)), 0.4)
    for s in (-1.0, 1.0):
        for i, z in enumerate((-0.23, 0.0, 0.23)):
            h = V((s * 0.33, 0.235, z))
            pata = O.no("Pata_%s%d" % ("E" if s < 0 else "D", i + 1), h, corpo)
            j = V((s * 0.7, 0.45, z * 1.6))
            pe = V((s * 0.85, 0.0, z * 1.85))
            espeto(pata, [h, j], [0.06, 0.045], PECAS, cor_pata, secao=(1.0, 0.7), cima=(0, 1, 0), ponta=False)
            espeto(pata, [j + V((0, 0.02, 0)), j.lerp(pe, 0.5) + V((s * 0.02, 0.0, 0.0)), pe], [0.048, 0.034, 0.008],
                   PECAS, cor_canela, secao=(1.0, 0.7), cima=(s, 0, 0))
            O.lamina(pata, j - V((0, 0.03, 0)), j + V((s * 0.05, 0.1, 0.0)), 0.04, 0.03, PECAS, dente, lados=4,
                     sem=40 + i, torto=0.1)
            nos.append(pata)
    O.sombrear(nos, raios=16, dist=0.7, forca=0.5)
    return nos


# ================================================================ a mariposa-geada

def _asa(no_, raiz, pontas, veias):
    """A asa geométrica deitada (no y da raiz): a membrana de ver através, dos dois lados, a borda acesa e as
    nervuras. `pontas`: o contorno (x, z) a partir da raiz, em volta."""
    y = raiz[1]
    borda = luz("#8fe6ff")
    memb = transl("#a9d8ff", 0.5)
    nerv = noite("#eaf4ff", "#8fe6ff")
    cont = [V((x, y, z)) for x, z in pontas]
    meio = sum(cont, V((0, 0, 0))) / len(cont)
    for lado in (1.0, -1.0):
        d = V((0.0, 0.003 * lado, 0.0))
        face = [p + d for p in cont]
        bloco_face(no_, face, memb, liso("#bfe4ff", 0.1), lado)
        # a borda: a fita por dentro do contorno (menos no lado do corpo)
        e = V((0.0, 0.006 * lado, 0.0))
        for k in range(1, len(cont)):
            a, b = cont[k], cont[(k + 1) % len(cont)]
            ai, bi = a.lerp(meio, 0.11), b.lerp(meio, 0.11)
            q = [a + e, b + e, bi + e, ai + e]
            bloco_face(no_, q, borda, liso("#d9f7ff", 0.3), lado)
        # as nervuras: da raiz a algumas pontas
        r0 = V(raiz)
        for k in veias:
            alvo = cont[k].lerp(meio, 0.11)
            lat = (alvo - r0).cross(V((0, 1, 0))).normalized() * 0.011
            q = [r0 + lat + e * 0.8, alvo + lat * 0.4 + e * 0.8, alvo - lat * 0.4 + e * 0.8, r0 - lat + e * 0.8]
            bloco_face(no_, q, nerv, liso("#eaf4ff", 0.3), lado)


def bloco_face(no_, pts, mat, fn, cima):
    """Uma face só, de um lado: a normal para cima (`cima` > 0) ou para baixo."""
    t = bmesh.new()
    f = t.faces.new([t.verts.new(p) for p in pts])
    f.normal_update()
    if f.normal.y * cima < 0.0:
        f.normal_flip()
    O.anexar(no_, t, mat, fn, smooth=False)


def mariposa_geada():
    corpo = O.no("Corpo")
    Y = 0.24  # o meio do corpo (pousada: a barriga a 0,13 m do chão)
    pelo = pele("#f2f7fd", 0.75, gasto="#cfdcee", escala=7.0, sem=5)
    azul = pele("#b7cfea", 0.7, gasto="#9dbbe0", escala=7.0, sem=6)
    # a cabeça, o tórax gordo e o abdome em três blocos que afinam (um branco, um azulado)
    bloco(corpo, [anel_z((0, Y - 0.01, -0.3), 0.03, 0.03), anel_z((0, Y, -0.26), 0.065, 0.06),
                  anel_z((0, Y, -0.19), 0.07, 0.065)], PECAS, azul)
    bloco(corpo, [anel_z((0, Y, -0.19), 0.085, 0.08), anel_z((0, Y + 0.01, -0.1), 0.13, 0.12),
                  anel_z((0, Y + 0.01, 0.03), 0.125, 0.115), anel_z((0, Y, 0.1), 0.095, 0.09)], PECAS, pelo)
    for k, (z0, z1, r0, r1) in enumerate(((0.1, 0.2, 0.1, 0.088), (0.2, 0.3, 0.085, 0.068), (0.3, 0.385, 0.064, 0.04))):
        bloco(corpo, [anel_z((0, Y - 0.005 * k, z0), r0, r0 * 0.92), anel_z((0, Y - 0.005 * k, z0 + 0.03), r0 * 1.06, r0),
                      anel_z((0, Y - 0.01 * k, z1), r1, r1 * 0.92)], PECAS, azul if k % 2 == 0 else pelo)
    # a lanterna do rabo e os olhos
    gelo = luz("#8fe6ff")
    O.bolha(corpo, (0.0, Y - 0.03, 0.41), (0.035, 0.035, 0.045), gelo, liso("#d9f7ff", 0.3), sub=1, ruido=0.0)
    for s in (-1.0, 1.0):
        O.bolha(corpo, (s * 0.055, Y + 0.015, -0.265), (0.024, 0.028, 0.03), gelo, liso("#d9f7ff", 0.3), sub=1,
                ruido=0.0)
    # o pelo: tufos em pirâmide, a gola em volta do tórax e as fileiras nas costas
    rnd = random.Random(11)
    for z, r, n, comp in ((-0.15, 0.1, 8, 0.1), (-0.05, 0.12, 8, 0.09), (0.05, 0.11, 7, 0.08)):
        for k in range(n):
            a = k * TAU / n + rnd.uniform(-0.15, 0.15) + z * 9.0
            if math.sin(a) < -0.75:
                continue  # (a barriga fica lisa)
            d = V((math.cos(a), math.sin(a), 0.0))
            p = V((0.0, Y + 0.01, z)) + d * r * 0.8
            O.lamina(corpo, p, p + d * comp + V((0, 0.0, comp * 0.8)), 0.035, 0.03, PECAS, pelo, lados=3,
                     sem=rnd.randrange(999), torto=0.2)
    # as antenas de pena: duas lâminas chatas abertas para a frente, com a ponta acesa
    for s in (-1.0, 1.0):
        p0 = V((s * 0.035, Y + 0.05, -0.25))
        p1 = V((s * 0.2, Y + 0.2, -0.46))
        O.lamina(corpo, p0, p1, 0.022, 0.007, PECAS, pelo, lados=4, sem=50, torto=0.1)
        O.bolha(corpo, p1, (0.018, 0.018, 0.018), gelo, liso("#d9f7ff", 0.3), sub=1, ruido=0.0)
    # (o corpo mais gordo: lê melhor de longe, debaixo das asas)
    bmesh.ops.scale(corpo.bm, vec=V((1.35, 1.35, 1.12)), space=Matrix.Translation(V((0.0, -Y, 0.0))), verts=corpo.bm.verts)
    # as quatro asas (nós): as da frente grandes e pontudas, as de trás menores
    nos = [corpo]
    for s in (-1.0, 1.0):
        lado = "E" if s < 0 else "D"
        raiz = V((s * 0.1, Y + 0.06, -0.08))
        asa = O.no("Asa_F" + lado, raiz, corpo)
        _asa(asa, raiz, [(s * 0.1, -0.02), (s * 0.1, -0.15), (s * 0.52, -0.5), (s * 0.82, -0.38),
                         (s * 0.76, -0.05), (s * 0.42, 0.07)], (2, 3, 4, 5))
        nos.append(asa)
        raiz = V((s * 0.095, Y + 0.045, 0.06))
        asa = O.no("Asa_T" + lado, raiz, corpo)
        _asa(asa, raiz, [(s * 0.095, 0.13), (s * 0.095, 0.0), (s * 0.44, 0.1), (s * 0.62, 0.3), (s * 0.45, 0.52),
                         (s * 0.17, 0.38)], (2, 3, 4, 5))
        nos.append(asa)
    O.sombrear([corpo], raios=16, dist=0.4, forca=0.4)
    return nos


# ================================================================ o leviatã-geleira

LEV_L = 2.9  # m entre os meios de dois segmentos
LEV_W = [2.1, 2.5, 2.6, 2.55, 2.4, 2.1, 1.7, 1.2]  # a meia largura de cada segmento
LEV_H = [2.4, 3.0, 3.2, 3.1, 2.9, 2.5, 2.0, 1.5]  # a altura


def _perfil(z, w, h, cx=0.0):
    """A seção de uma placa do leviatã (de frente): a barriga chata, a saia que abre, o ombro e a quilha."""
    return [V((cx + x * w, y * h, z)) for x, y in (
        (-0.5, 0.1), (-1.0, 0.27), (-0.8, 0.64), (-0.42, 0.93), (0.0, 1.0), (0.42, 0.93), (0.8, 0.64), (1.0, 0.27),
        (0.5, 0.1))]


def _casco_seg(no_, z, w, h, sem):
    """A placa em cunha de um segmento: nasce baixa e estreita debaixo da placa da frente e sobe até a aba de trás,
    que cobre a seguinte. Devolve os anéis (para pousar as placas acesas)."""
    def cor(co, nrm):
        c = O.mistura(O.rgb("#2f3f60"), O.rgb("#1d2740"),
                      O.suave(-0.15, 0.45, noise.fractal(co * 0.9 + V((sem * 3.3, 1.7, sem * 5.9)), 0.8, 2.0, 3)))
        # a aba de trás mais clara (o gume da placa) e a barriga escura
        c = O.mistura(c, O.rgb("#7b93bb"), O.suave(z + 0.5 * LEV_L - 0.15, z + 0.5 * LEV_L + 0.25, co.z) * 0.8)
        c = O.mistura(O.rgb("#141b2c"), c, O.suave(0.2, 0.9, co.y))
        return (*c, 0.42)
    rings = [_perfil(z - 0.5 * LEV_L - 0.35, w * 0.74, h * 0.7), _perfil(z - 0.22 * LEV_L, w * 0.92, h * 0.9),
             _perfil(z + 0.3 * LEV_L, w, h), _perfil(z + 0.5 * LEV_L + 0.3, w * 0.98, h * 0.97),
             _perfil(z + 0.5 * LEV_L + 0.05, w * 0.86, h * 0.84)]
    bloco(no_, rings, PECAS, cor)
    return rings


def _miolo_seg(no_, z, w, h):
    """O corpo escuro por baixo das placas (aparece nas frestas quando ele dobra)."""
    r0 = [V((math.cos(a) * w * 0.62, h * 0.42 + math.sin(a) * h * 0.36, z - 0.62 * LEV_L))
          for a in (k * TAU / 8 for k in range(8))]
    r1 = [p + V((0.0, 0.0, 1.24 * LEV_L)) for p in r0]
    bloco(no_, [r0, r1], PECAS, liso("#10151f", 0.7))


def _placas_acesas(no_, rings, w):
    """As placas das costas, acesas em azul-ciano: duas cunhas grandes dos lados da quilha (estreitas na frente,
    largas atrás), uma menor no ombro e a guelra comprida no flanco (o que se vê do chão)."""
    ciano = luz("#35e8ff")
    cor = liso("#a8f6ff", 0.25)
    a, b = rings[1], rings[2]

    def pt(i0, i1, u, v):
        return (a[i0].lerp(a[i1], u)).lerp(b[i0].lerp(b[i1], u), v)
    for s in (-1.0, 1.0):
        i = 4 + int(s)  # (o alto deste lado: 3 à esquerda, 5 à direita)
        j = 4 + 2 * int(s)  # (o ombro)
        k = 4 + 3 * int(s)  # (a saia)
        placa(no_, [pt(4, i, 0.22, 0.1), pt(4, i, 0.55, 0.1), pt(4, i, 1.0, 0.92), pt(4, i, 0.22, 0.92)], 0.1,
              (s, 2.0, 0.0), ciano, cor)
        placa(no_, [pt(i, j, 0.3, 0.52), pt(i, j, 0.55, 0.45), pt(i, j, 0.8, 0.9), pt(i, j, 0.12, 0.9)], 0.09,
              (2.0 * s, 1.0, 0.0), ciano, cor)
        placa(no_, [pt(j, k, 0.34, 0.12), pt(j, k, 0.46, 0.12), pt(j, k, 0.62, 0.9), pt(j, k, 0.3, 0.9)], 0.07,
              (s, 0.2, 0.0), ciano, cor, aperta=0.1)


def _gelo_nas_costas(no_, z, w, h, sem):
    """A crista da quilha (uma barbatana de quitina que sobe para trás), os espinhos da saia e os cacos de geleira
    presos nas costas."""
    rnd = random.Random(sem)
    quit_ = pele("#3a4c70", 0.4, topo="#93a9cc", y0=h, y1=h + 0.9)
    O.lamina(no_, (0.0, h * 0.9, z + 0.05 * LEV_L), (0.0, h + 0.85, z + 0.62 * LEV_L), 0.6, 0.12, PECAS, quit_,
             lados=4, sem=sem, torto=0.1)
    osso = pele("#dfeaf6", 0.3, gasto="#b4cde6", escala=1.5, sem=sem)
    for s in (-1.0, 1.0):
        p = V((s * w * 0.97, h * 0.3, z + 0.3 * LEV_L))
        O.lamina(no_, p - V((s * 0.3, 0, 0.5)), p + V((s * 0.75, -0.1, 1.15)), 0.3, 0.2, PECAS, osso, lados=4,
                 sem=sem + 1, torto=0.15)
    gelo = pele("#bcdcf5", 0.15, topo="#f1f8ff", y0=h * 0.7, y1=h + 0.5)
    for k in range(3):
        s = -1.0 if k % 2 == 0 else 1.0
        x = s * w * rnd.uniform(0.5, 0.72)
        zz = z + rnd.uniform(-0.3, 0.2) * LEV_L
        y = h * (0.7 - 0.25 * (abs(x) / w - 0.5))
        O.lamina(no_, (x, y, zz), (x + s * rnd.uniform(0.1, 0.4), y + rnd.uniform(0.6, 1.1) * (0.6 + 0.15 * w),
                               zz + rnd.uniform(0.2, 0.6)), rnd.uniform(0.22, 0.34), rnd.uniform(0.18, 0.26), PECAS,
                 gelo, lados=5, sem=sem * 7 + k, torto=0.3)


def _pata_lev(i, s, z, w, pai):
    h = V((s * w * 0.55, 0.55, z))
    pata = O.no("Pata_%d_%s" % (i, "E" if s < 0 else "D"), h, pai)
    j = V((s * (w + 0.55), 0.85, z))
    pe = V((s * (w + 0.8), 0.0, z + 0.3))
    espeto(pata, [h, j], [0.3, 0.24], PECAS, pele("#27344f", 0.5), secao=(1.0, 0.7), cima=(0, 1, 0), ponta=False)

    def cor(co, nrm):
        return (*O.mistura(O.rgb("#dfeaf6"), O.rgb("#27344f"), O.suave(0.15, 0.95, co.y)), 0.35)
    espeto(pata, [j + V((0, 0.08, 0)), j.lerp(pe, 0.5) + V((s * 0.08, 0, 0)), pe], [0.25, 0.17, 0.03], PECAS, cor,
           secao=(1.0, 0.65), cima=(s, 0, 0))
    return pata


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
        b = c + V((math.cos(a) * raios[0] * 0.5, -raios[1] * 0.2, math.sin(a) * raios[2] * 0.5))
        O.lamina(n, b, b + V((math.cos(a) * 0.5, raios[1] * rnd.uniform(1.0, 1.5), math.sin(a) * 0.5)),
                 raios[0] * 0.32, raios[0] * 0.26, PECAS, cor, lados=5, sem=sem * 3 + k, torto=0.3)
    return n


def _caco_gelo(nome, tam, sem, pai, onde):
    """Um caco que salta quando o bloco quebra (o pivô no meio)."""
    n = O.no(nome, onde, pai)
    cor = pele("#c2e0f7", 0.14, gasto="#9cc6ea", escala=2.5, sem=sem)
    pedra(n, onde, (tam, tam * 0.7, tam * 0.85), PECAS, cor, sem=sem, ruido=0.45, sub=1)
    return n


def leviata_geleira():
    n = len(LEV_W)
    meio = (n - 1) * LEV_L * 0.5
    raiz = K.NoBuilder("Leviata", (0.0, 0.0, meio), vazio=True)
    nos = [raiz]
    segs = []
    for i in range(n):
        z, w, h = i * LEV_L, LEV_W[i], LEV_H[i]
        seg = O.no("Seg_%d" % i, (0.0, 0.0, z), raiz)
        segs.append(seg)
        nos.append(seg)
        if i == 0:
            _cabeca(seg, z, w, h)
        elif i == n - 1:
            _rabo(seg, z, w, h)
        else:
            _miolo_seg(seg, z, w, h)
            rings = _casco_seg(seg, z, w, h, i)
            _placas_acesas(seg, rings, w)
            _gelo_nas_costas(seg, z, w, h, i)
            for s in (-1.0, 1.0):
                nos.append(_pata_lev(i, s, z, w, seg))
    O.sombrear(nos[1:], raios=14, dist=2.5, forca=0.55)
    # os blocos de gelo do caminho e os cacos (soltos: o jogo os tira daqui)
    for k, r in enumerate(((1.0, 0.75, 0.85), (0.75, 0.95, 0.7), (1.25, 0.6, 1.0))):
        nos.append(_bloco_gelo("Bloco_%d" % k, r, 60 + k, raiz, (0.0, 0.0, (k + 2) * LEV_L)))
    for k, t in enumerate((0.42, 0.3, 0.52)):
        nos.append(_caco_gelo("Caco_%d" % k, t, 70 + k, raiz, (0.0, 1.2, (k + 2) * LEV_L)))
    return nos


def _cabeca(seg, z, w, h):
    """A cabeça: o escudo em cunha que abre a neve como um arado, a fileira de olhos debaixo da aba e as duas presas
    de gelo que vão na frente."""
    def cor(co, nrm):
        c = O.mistura(O.rgb("#2f3f60"), O.rgb("#1d2740"),
                      O.suave(-0.15, 0.45, noise.fractal(co * 0.9 + V((9.3, 1.7, 2.9)), 0.8, 2.0, 3)))
        c = O.mistura(c, O.rgb("#7b93bb"), O.suave(z + 1.4, z + 1.8, co.z) * 0.8)
        c = O.mistura(c, O.rgb("#93a9cc"), 1.0 - O.suave(z - 3.3, z - 2.2, co.z))  # (o gume do arado, gasto)
        c = O.mistura(O.rgb("#141b2c"), c, O.suave(0.15, 0.8, co.y))
        return (*c, 0.42)
    _miolo_seg(seg, z + 0.2, w * 0.9, h * 0.9)
    rings = [_perfil(z - 3.3, w * 0.34, h * 0.2), _perfil(z - 2.3, w * 0.74, h * 0.52),
             _perfil(z - 1.0, w * 0.95, h * 0.86), _perfil(z + 0.9, w, h), _perfil(z + 1.8, w * 0.98, h * 0.97),
             _perfil(z + 1.55, w * 0.86, h * 0.84)]
    bloco(seg, rings, PECAS, cor)
    ciano = luz("#35e8ff")
    cl = liso("#a8f6ff", 0.25)
    a, b = rings[2], rings[3]
    for i0, i1 in ((4, 3), (4, 5)):
        def pt(u, v):
            return (a[i0].lerp(a[i1], u)).lerp(b[i0].lerp(b[i1], u), v)
        fora = V((-1.0 if i1 == 3 else 1.0, 2.0, 0.0))
        placa(seg, [pt(0.25, 0.1), pt(0.95, 0.25), pt(0.95, 0.92), pt(0.25, 0.92)], 0.09, fora, ciano, cl)
    # os olhos: três de cada lado, na face do ombro da frente
    a, b = rings[1], rings[2]
    for s, i0, i1 in ((-1.0, 3, 2), (1.0, 5, 6)):
        for k in range(3):
            p = (a[i0].lerp(a[i1], 0.55)).lerp(b[i0].lerp(b[i1], 0.6), 0.2 + 0.27 * k)
            O.bolha(seg, p + V((s * 0.05, 0.04, 0.0)), (0.13, 0.13, 0.17), luz("#d9fbff"), liso("#ffffff", 0.2),
                    sub=1, ruido=0.0)
    # a crista da cabeça e as presas
    quit_ = pele("#3a4c70", 0.4, topo="#93a9cc", y0=h, y1=h + 0.8)
    O.lamina(seg, (0.0, h * 0.85, z + 0.2), (0.0, h + 0.8, z + 2.0), 0.6, 0.12, PECAS, quit_, lados=4, sem=5,
             torto=0.1)
    osso = pele("#dfeaf6", 0.3, gasto="#b4cde6", escala=1.5, sem=8)
    for s in (-1.0, 1.0):
        espeto(seg, O.catmull([(s * w * 0.72, 0.75, z - 1.5), (s * w * 0.95, 0.6, z - 2.7),
                               (s * w * 0.7, 0.4, z - 3.5), (s * w * 0.34, 0.3, z - 3.95)], 7),
               lambda u: 0.34 * (1.0 - 0.8 * u), PECAS, osso, lados=5, secao=(1.0, 0.75))
        p = V((s * w * 0.97, h * 0.3, z + 0.9))
        O.lamina(seg, p - V((s * 0.3, 0, 0.5)), p + V((s * 0.75, -0.1, 1.15)), 0.3, 0.2, PECAS, osso, lados=4,
                 sem=9, torto=0.15)


def _rabo(seg, z, w, h):
    """O rabo: a última placa, que afina, e os dois espinhos compridos com a ponta acesa."""
    def cor(co, nrm):
        c = O.mistura(O.rgb("#2f3f60"), O.rgb("#1d2740"),
                      O.suave(-0.15, 0.45, noise.fractal(co * 0.9 + V((4.3, 1.7, 7.9)), 0.8, 2.0, 3)))
        c = O.mistura(O.rgb("#141b2c"), c, O.suave(0.15, 0.7, co.y))
        return (*c, 0.42)
    _miolo_seg(seg, z - 0.4, w * 0.85, h * 0.85)
    rings = [_perfil(z - 0.5 * LEV_L - 0.35, w * 0.74, h * 0.7), _perfil(z - 0.2 * LEV_L, w * 0.95, h * 0.95),
             _perfil(z + 0.3 * LEV_L, w * 0.8, h * 0.85), _perfil(z + 0.75 * LEV_L, w * 0.42, h * 0.5),
             _perfil(z + 1.0 * LEV_L, w * 0.12, h * 0.22)]
    bloco(seg, rings, PECAS, cor)
    ciano = luz("#35e8ff")
    cl = liso("#a8f6ff", 0.25)
    a, b = rings[1], rings[2]
    for i0, i1 in ((4, 3), (4, 5)):
        def pt(u, v):
            return (a[i0].lerp(a[i1], u)).lerp(b[i0].lerp(b[i1], u), v)
        fora = V((-1.0 if i1 == 3 else 1.0, 2.0, 0.0))
        placa(seg, [pt(0.2, 0.1), pt(0.95, 0.1), pt(0.95, 0.9), pt(0.2, 0.9)], 0.08, fora, ciano, cl)
    osso = pele("#dfeaf6", 0.3, gasto="#b4cde6", escala=1.5, sem=12)
    for s in (-1.0, 1.0):
        pts = O.catmull([(s * w * 0.3, h * 0.35, z + 0.6 * LEV_L), (s * w * 0.75, h * 0.5, z + 1.2 * LEV_L),
                         (s * w * 1.0, h * 0.95, z + 1.2 * LEV_L + 1.8)], 7)
        espeto(seg, pts, lambda u: 0.2 * (1.0 - 0.85 * u), PECAS, osso, lados=5)
        O.bolha(seg, pts[-1], (0.11, 0.11, 0.11), ciano, cl, sub=1, ruido=0.0)


BICHOS = {"pulga_gelo": pulga_gelo, "caranguejo_cristal": caranguejo_cristal, "mariposa_geada": mariposa_geada,
          "leviata_geleira": leviata_geleira}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
