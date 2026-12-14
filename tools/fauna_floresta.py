#!/usr/bin/env python3
"""A fauna da floresta (relatório §318, a lista nova dele, no lugar da §310): três criaturas comuns e um gigante raro,
pelo kit orgânico (tools/kit_organico.py, PADRAO-MODELOS §6). Nada que lembre bicho da Terra: simetria de três lados,
sem cabeça, olhos, boca, antenas, asas, cauda nem patas de inseto. Silhuetas blocadas, placas de quitina de face reta
e brilho por dentro: a cor nos vértices no material `pecas`, as luzes de sempre em `luz_<cor>`, as que acendem de
noite em `noite_<cor do dia>` e a geleia de ver através em `transl_<cor>`.

- a cúpula-faro (`cupula_faro`, 0,8 m de largura, 0,6 m de alto): a semiesfera achatada de casca escura, em três
  placas (`Corpo`), sobre a base de geleia de beira ondulada (`Base`, de ver através, com o pé escuro dentro), e
  três presas que sobem da casca e seguram no ar, sem tocar, a esfera verde-ácido (`Esfera`, o pivô no meio dela: o
  jogo a faz pulsar e a esconde para piscar; dentro fica o miolo apagado, do `Corpo`). O pivô é o meio da base: no
  tronco, é o ponto da casca em que ela desliza.
- a haste-bifurcada (`haste_bifurcada`, 3,4 m de alto): o "Y" de ponta-cabeça de casca fóssil. Três pernas retas de
  ponta fina, sem junta, saem do nó do meio (`Corpo`) e a haste de prismas de três lados sobe dele (`Haste`, o pivô
  no nó: balança como uma planta). As pontas das pernas ficam a 0,744 m do meio, em -90°, 30° e 150° em volta
  de Y (o x = cos, o z = sin): o jogo anda girando o corpo inteiro em volta de uma delas.
- o disco-esporo (`disco_esporo`, 1,15 m de largura, 1,5 m com os bocais): o prato fundo de boca para baixo, rígido,
  em três gomos (`Corpo`, o pivô no meio da beira: o jogo o gira em volta de Y), com três bocais de lado, a 120°, por onde sopra
  (a luz deles e das frestas entre os gomos é o `Brilho`, filho do corpo: apaga no disfarce), as lamelas de baixo
  (acendem de noite) e o pêndulo de equilíbrio que pende do meio (`Pendulo`, o pivô no alto da vara). O pivô do
  modelo é a ponta de baixo do pêndulo; a beira do disco fica `DISCO_BEIRA` m acima.
- a torre-pêndulo (`torre_pendulo`, 54 m de alto): a cúpula alta e estreita de placas de musgo (`Corpo`, o pivô no
  meio da barriga, a `T_ALTO` m do chão), com a boca acesa no topo, a barriga acesa e o prumo que pende dela
  (`Pendulo`, filho do corpo); três pernas de telescópio, retas e sem joelho, cada uma em três canos que correm um
  dentro do outro por -Y (`Perna_<A|B|C>`, o pivô no quadril; `Meio_<..>`, filho dela; `Ponta_<..>`, filha do meio,
  que acaba na estaca) e a sapata de três abas (`Pe_<..>`, filha da ponta, o pivô no chão); e os oito discos de
  esporo que rodam em volta do topo (`Esporo_1` a `Esporo_8`, o pivô no meio de cada um). O pivô do modelo é o chão
  embaixo do meio do corpo.

Coordenadas do Godot (Y para cima, -Z a frente), em metros.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_floresta.py \\
      [-- cupula_faro haste_bifurcada disco_esporo torre_pendulo] [previa=<pasta>]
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
ACIDO = "#7dff2a"  # o verde-ácido (o das frestas da colônia)
MUSGO = "#3f7a62"
MUSGO_CLARO = "#5a9a6a"
# a quitina da colônia na floresta (aliens_alta: a carne, o casco, o osso)
CARNE = "#1e1022"
CASCO = "#3e2a4a"
CASCO_CLARO = "#5d4a70"
OSSO = "#ddd6bc"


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


def revolucao(no, c, perfil, lados, mat, fn, smooth=False, fase=0.0, tampa0=True, tampa1=True, onda=None):
    """O torno de face reta: o `perfil` [(raio, y)] em volta de Y a partir de `c`, com `lados` lados. `onda(a, i)`
    multiplica o raio do anel `i` no ângulo `a` (a beira ondulada)."""
    c = V(c)
    rings = []
    for i, (r, y) in enumerate(perfil):
        anel = []
        for k in range(lados):
            a = TAU * k / lados + fase
            rr = r * (onda(a, i) if onda else 1.0)
            anel.append(c + V((math.cos(a) * rr, y, math.sin(a) * rr)))
        rings.append(anel)
    O.aneis(no, rings, mat, fn, tampa0=tampa0, tampa1=tampa1, smooth=smooth)


def torno(no, p, eixo, perfil, lados, mat, fn, smooth=False, tampa0=True, tampa1=True):
    """O torno em volta de um eixo qualquer: o `perfil` [(raio, metros pelo eixo)] a partir de `p`. (O `O.tubo` não
    serve para um perfil que volta para trás, como o beiço de um bocal: o anel vira ao contrário.)"""
    p, e = V(p), V(eixo).normalized()
    u = V((0.0, 1.0, 0.0)) if abs(e.y) < 0.9 else V((1.0, 0.0, 0.0))
    nr = (u - e * u.dot(e)).normalized()
    bn = e.cross(nr)
    rings = [[p + e * s_ + (nr * math.cos(TAU * k / lados) + bn * math.sin(TAU * k / lados)) * r for k in range(lados)]
             for r, s_ in perfil]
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


def prisma(no, a, b, r0, r1, mat, fn, lados=3, giro=0.0, cima=(1, 0, 0)):
    """O prisma de `a` a `b` com `lados` lados (a primeira quina para o lado de `cima`), torcido `giro` radianos até
    o alto, com as duas pontas chanfradas."""
    a, b = V(a), V(b)
    d = b - a
    comp = d.length
    u = d / comp
    ch = min(0.12 * comp, max(r0, r1) * 0.5)
    pts = [a, a + u * ch, b - u * ch, b]
    rs = [r0 * 0.72, r0, r1, r1 * 0.72]
    O.tubo(no, pts, rs, mat, fn, lados=lados, cima=cima, smooth=False, torcao=giro)


def vara(no, pts, raios, mat, fn, lados=4, ponta=True, cima=None, secao=(1.0, 1.0)):
    """O tubo fino de face reta (a presa, o fio, a perna de ponta)."""
    O.tubo(no, pts, raios, mat, fn, lados=lados, ponta=ponta, cima=cima, smooth=False, secao=secao)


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


# ================================================================ a cúpula-faro

GELEIA = "#8fe8b4"


def cupula_faro():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    y0 = 0.1  # a beira da casca
    r0 = 0.33
    c_esc, c_cla, c_borda, c_musgo = O.rgb("#17111f"), O.rgb(CASCO), O.rgb(CASCO_CLARO), O.rgb(MUSGO)

    def casca(co, nrm):
        """A casca escura: a beira mais clara, o gasto pelo ruído e um pouco de musgo em cima."""
        n = noise.fractal(co * 9.0 + V((3.1, 0.0, 1.7)), 0.8, 2.0, 3)
        c = O.mistura(c_esc, c_cla, O.suave(0.0, 0.6, n))
        c = O.mistura(c, c_borda, 0.85 * (1.0 - O.suave(y0 + 0.01, y0 + 0.06, co.y)))
        if nrm.y > 0.55:
            c = O.mistura(c, c_musgo, 0.3 * O.suave(-0.1, 0.4, noise.noise(co * 14.0)))
        return (*c, 0.3)

    def domo(a, f, fora=0.0):
        """O ponto da semiesfera achatada: `a` em volta de Y, `f` da beira (0) ao topo (1)."""
        fi = f * math.pi * 0.5
        r, y = r0 * math.cos(fi), 0.185 * math.sin(fi)
        return V((math.cos(a) * (r + fora), y0 + y + fora * 0.6 * math.sin(fi), math.sin(a) * (r + fora)))

    # a casca de baixo (o fundo das frestas): doze lados, de face reta
    perfil = [(r0 * 0.9, y0 - 0.03), (r0 * 1.0, y0)] + [(r0 * math.cos(f * math.pi * 0.5) - 0.012,
                                                        y0 + 0.185 * math.sin(f * math.pi * 0.5) - 0.006)
                                                       for f in (0.2, 0.42, 0.62, 0.8, 0.93)]
    revolucao(corpo, (0, 0, 0), perfil, 12, PECAS, liso("#0f0b15", 0.6))
    # as três placas, com as frestas nos três meridianos das presas
    for k in range(3):
        a0 = TAU * k / 3 + R(30.0)
        meia = R(60.0 - 7.0)
        baixo = [domo(a0 + meia * t, 0.0, 0.012) - V((0, 0.02, 0)) for t in (-1.0, -0.5, 0.0, 0.5, 1.0)]
        meio = [domo(a0 + meia * t, 0.42, 0.014) for t in (1.0, 0.5, 0.0, -0.5, -1.0)]
        t = bmesh.new()
        alto = [domo(a0 + meia * 0.86 * t_, 0.8, 0.012) for t_ in (1.0, 0.5, 0.0, -0.5, -1.0)]
        vb = [t.verts.new(p) for p in baixo]
        vm = [t.verts.new(p) for p in reversed(meio)]
        va = [t.verts.new(p) for p in reversed(alto)]
        for i in range(4):
            t.faces.new((vb[i], vb[i + 1], vm[i + 1], vm[i]))
            t.faces.new((vm[i], vm[i + 1], va[i + 1], va[i]))
        # (as beiras descem até a casca de baixo)
        cen = V((0.0, y0 + 0.05, 0.0))
        for linha in (vb, va):
            dentro = [t.verts.new(v.co.lerp(cen, 0.07)) for v in linha]
            for i in range(4):
                t.faces.new((linha[i], linha[i + 1], dentro[i + 1], dentro[i]))
        for i0 in (0, 4):
            col = [vb[i0], vm[i0], va[i0]]
            dentro = [t.verts.new(v.co.lerp(cen, 0.07)) for v in col]
            for i in range(2):
                t.faces.new((col[i], col[i + 1], dentro[i + 1], dentro[i]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        t.normal_update()
        if sum(f.normal.dot(f.calc_center_median() - cen) for f in t.faces) < 0.0:
            bmesh.ops.reverse_faces(t, faces=t.faces)
        O.anexar(corpo, t, PECAS, casca, smooth=False)
    # a fresta acesa debaixo da beira (acende de noite) e o bocal do topo
    revolucao(corpo, (0, 0, 0), [(r0 * 0.93, y0 - 0.034), (r0 * 0.97, y0 - 0.012)], 12, noite("#2c4a2a", ACIDO),
              liso("#2c4a2a", 0.4), tampa0=False, tampa1=False)
    revolucao(corpo, (0, 0, 0), [(0.09, y0 + 0.165), (0.078, y0 + 0.2), (0.045, y0 + 0.208)], 6, PECAS,
              liso(CASCO_CLARO, 0.35), tampa0=False)
    # as três presas: sobem da casca pelas frestas e se fecham em volta da esfera, sem tocar
    ye = y0 + 0.31
    c_osso, c_presa = O.rgb(OSSO), O.rgb(CASCO_CLARO)

    def presa(co, nrm):
        return (*O.mistura(c_presa, c_osso, O.suave(ye - 0.03, ye + 0.14, co.y)), 0.35)

    for k in range(3):
        a = TAU * k / 3 - R(30.0)
        d = V((math.cos(a), 0.0, math.sin(a)))
        pts = O.catmull([domo(a, 0.12, 0.004), domo(a, 0.5, 0.012), d * 0.205 + V((0, y0 + 0.215, 0)),
                         d * 0.21 + V((0, ye - 0.01, 0)), d * 0.185 + V((0, ye + 0.075, 0)),
                         d * 0.14 + V((0, ye + 0.125, 0))], 9)
        vara(corpo, pts, lambda u: 0.042 * (1.0 - 0.6 * u) + 0.004, PECAS, presa, lados=4, cima=d, secao=(0.75, 1.0))
    # o miolo apagado da esfera (fica à vista quando ela pisca)
    gema(corpo, (0.0, ye, 0.0), (0.04, 0.04, 0.04), PECAS, liso("#22401a", 0.25), sub=1)
    # o pé escuro, dentro da geleia
    revolucao(corpo, (0, 0, 0), [(0.2, -0.05), (0.28, 0.0), (0.3, y0 - 0.03)], 12, PECAS, liso(CARNE, 0.7),
              tampa1=False)
    # a esfera suspensa
    esfera = O.no("Esfera", (0.0, ye, 0.0), corpo)
    gema(esfera, (0.0, ye, 0.0), (0.09, 0.09, 0.09), luz(ACIDO), liso("#e2ffb0", 0.3), sub=2, smooth=True)
    # a base de geleia: a saia de beira ondulada, que desce abaixo do pivô para moldar no tronco
    base = O.no("Base", (0.0, 0.0, 0.0), corpo)
    revolucao(base, (0, 0, 0), [(0.315, y0 - 0.005), (0.38, 0.07), (0.415, 0.02), (0.4, -0.045), (0.22, -0.075)], 24,
              transl(GELEIA, 0.5), liso(GELEIA, 0.1), smooth=True,
              onda=lambda a, i: 1.0 + (0.075 if i in (1, 2, 3) else 0.0) * math.cos(6.0 * a))
    O.sombrear([corpo], raios=16, dist=0.3, forca=0.5)
    return [corpo, esfera, base]


def _cupula():
    nos = cupula_faro()
    vidro("transl_" + GELEIA.lstrip("#"))
    return nos


# ================================================================ a haste-bifurcada

HASTE_PE = 0.62  # m do meio: as três pontas no chão
HASTE_NO = 1.15  # m: a altura do nó em que o "Y" se abre
HASTE_ESCALA = 1.2  # (o modelo é montado menor e passado para este tamanho: as pontas ficam a 0,744 m do meio)
FOSSIL = "#4f4248"
FOSSIL_CLARO = "#857570"
FOSSIL_ESCURO = "#272029"


def _fossil(sem=0, pe=False, tom=0.0):
    """A casca fóssil: os veios ao comprido (o ruído esticado em Y), a mancha clara, o musgo em cima e, com `pe`, o
    osso da ponta. `tom`: de -1 (mais escura) a 1 (mais clara), a lasca inteira."""
    c0, c1, c2, cm, co_ = O.rgb(FOSSIL), O.rgb(FOSSIL_CLARO), O.rgb(FOSSIL_ESCURO), O.rgb(MUSGO), O.rgb(OSSO)
    off = V((sem * 3.7, sem * 1.3, sem * 5.1))

    def fn(co, nrm):
        veio = noise.fractal(V((co.x * 16.0, co.y * 1.6, co.z * 16.0)) + off, 0.9, 2.0, 3)
        mancha = noise.fractal(co * 2.2 + off, 0.8, 2.0, 2)
        c = O.mistura(c0, c2, O.suave(0.05, 0.5, veio))
        c = O.mistura(c, c1, 0.8 * O.suave(0.0, 0.5, mancha))
        c = O.mistura(c, c1 if tom > 0.0 else c2, 0.6 * abs(tom))
        if nrm.y > 0.25:
            c = O.mistura(c, cm, 0.45 * O.suave(0.25, 0.8, nrm.y))
        if pe:
            c = O.mistura(c, co_, 0.7 * (1.0 - O.suave(0.02, 0.3, co.y)))
        return (*c, 0.85)
    return fn


def _lasca(no, rnd, eixo, a, b, fora, lado, larg0, larg1, esp=0.03, sobe=0.0):
    """A lasca de casca fóssil: a placa de seis cantos tortos deitada na face de `a` a `b` (`fora`: a normal da
    face; `lado`: o vetor de lado), com a meia largura de `larg0` a `larg1`. `sobe`: o pé da lasca levanta."""
    a, b, fora, lado = V(a), V(b), V(fora), V(lado)
    m = a.lerp(b, 0.5 + rnd.uniform(-0.1, 0.1))
    lm = (larg0 + larg1) * 0.5
    j = rnd.uniform
    cont = [a - lado * larg0 * j(0.7, 0.95) + fora * sobe, a + lado * larg0 * j(0.65, 0.9) + eixo * j(0.0, 0.05) + fora * sobe,
            m + lado * lm * j(0.95, 1.08), b + lado * larg1 * j(0.5, 0.8), b - lado * larg1 * j(0.6, 0.9) - eixo * j(0.0, 0.06),
            m - lado * lm * j(0.95, 1.08) - eixo * j(-0.05, 0.05)]
    placa(no, cont, fora * -esp, PECAS, _fossil(rnd.randint(0, 90), tom=j(-0.7, 0.9)), encolhe=0.84)


def haste_bifurcada():
    rnd = random.Random(41)
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    no_c = V((0.0, HASTE_NO, 0.0))
    miolo = liso("#1d1720", 0.9)
    # as três pernas: retas, de quatro faces, da grossura do nó até a ponta fina no chão, com as lascas nas costas
    for k in range(3):
        g = R(-90.0 + 120.0 * k)
        d = V((math.cos(g), 0.0, math.sin(g)))
        l = V((-d.z, 0.0, d.x))
        alto = no_c + d * 0.08 + V((0, 0.08, 0))
        pe = d * HASTE_PE
        eixo = (pe - alto).normalized()
        fora = (d - eixo * d.dot(eixo)).normalized()  # (a normal das costas da perna)
        pts = [alto, alto.lerp(pe, 0.2), alto.lerp(pe, 0.42) + fora * 0.03, alto.lerp(pe, 0.65) + fora * 0.015,
               alto.lerp(pe, 0.86), pe + V((0, 0.012, 0))]
        vara(corpo, pts, [0.135, 0.132, 0.118, 0.09, 0.055, 0.01], PECAS, _fossil(k + 1, pe=True), lados=4, ponta=False,
             cima=d, secao=(1.0, 0.7))
        for f0, f1, w0, w1 in ((0.06, 0.4, 0.095, 0.078), (0.36, 0.7, 0.074, 0.045)):
            ra = 0.135 - 0.075 * f0
            rb = 0.135 - 0.09 * f1
            _lasca(corpo, rnd, eixo, alto.lerp(pe, f0) + fora * (ra + 0.02), alto.lerp(pe, f1) + fora * (rb + 0.022), fora, l,
                   w0, w1, sobe=0.012)
    # o nó: o poliedro em que as pernas e a haste se juntam, com três frestas acesas entre as pernas
    gema(corpo, no_c + V((0, 0.03, 0)), (0.22, 0.25, 0.22), PECAS, _fossil(5), sub=1, rot=Matrix.Rotation(R(20.0), 4, "Y"))
    for k in range(3):
        g = R(-30.0 + 120.0 * k)
        d = V((math.cos(g), 0.0, math.sin(g)))
        gema(corpo, no_c + d * 0.185 + V((0, 0.03, 0)), (0.022, 0.095, 0.022), luz(CIANO), liso("#c8fff2", 0.3), sub=1)
    # a haste: três prismas de três lados (o miolo escuro), cada um mais fino e virado 60° sobre o de baixo, vestidos
    # de lascas de casca fóssil, e o bico cortado
    haste = O.no("Haste", (0.0, HASTE_NO + 0.14, 0.0), corpo)
    gomos = [(HASTE_NO + 0.12, 1.74, 0.235, 0.205), (1.72, 2.2, 0.19, 0.16), (2.18, 2.54, 0.145, 0.115)]
    torto = [V((rnd.uniform(-0.035, 0.035), 0.0, rnd.uniform(-0.035, 0.035))) for _ in range(len(gomos) + 1)]
    torto[0] = V((0, 0, 0))
    liquen = noite("#7fae9a", CIANO)
    for i, (ya, yb, ra, rb) in enumerate(gomos):
        a = V((0, ya, 0)) + torto[i]
        b = V((0, yb, 0)) + torto[i + 1]
        eixo = (b - a).normalized()
        g = R(60.0 * i + 10.0)
        prisma(haste, a, b, ra, rb, PECAS, miolo, lados=3, cima=(math.cos(g), 0.0, math.sin(g)))
        if i > 0:  # o anel do nó entre um prisma e o outro
            revolucao(haste, a, [(ra * 0.9, -0.04), (ra * 1.08, 0.0), (ra * 0.86, 0.045)], 6, PECAS, _fossil(20 + i),
                      fase=g)
        for k in range(3):  # as três faces: duas lascas em cada, uma por cima da outra
            fi = g + R(60.0 + 120.0 * k)
            fora = V((math.cos(fi), 0.0, math.sin(fi)))
            l = V((-fora.z, 0.0, fora.x))
            cortes = [0.04, rnd.uniform(0.42, 0.58), 0.97]
            for n in range(2):
                if rnd.random() < 0.12:
                    continue  # (a casca caiu: aparece o miolo)
                f0, f1 = cortes[n] - (0.05 if n else 0.0), cortes[n + 1]
                r0_, r1_ = ra + (rb - ra) * f0, ra + (rb - ra) * f1
                _lasca(haste, rnd, eixo, a.lerp(b, f0) + fora * (r0_ * 0.5 + 0.022 + 0.012 * n),
                       a.lerp(b, f1) + fora * (r1_ * 0.5 + 0.02), fora, l, r0_ * 0.86, r1_ * 0.8, sobe=0.014 * n)
            # o líquen que acende de noite, na quina
            q = g - R(120.0 * k)
            dq = V((math.cos(q), 0.0, math.sin(q)))
            f = rnd.uniform(0.25, 0.8)
            gema(haste, a.lerp(b, f) + dq * (ra + (rb - ra) * f) * 0.93, (0.024, 0.05, 0.024), liquen, liso("#7fae9a", 0.5),
                 sub=1)
    topo = V((0, 2.52, 0)) + torto[3]
    O.lamina(haste, topo, topo + V((0.06, 0.3, -0.035)), 0.105, 0.085, PECAS, _fossil(14, tom=0.5), lados=3, sem=3,
             torto=0.1)
    O.sombrear([corpo, haste], raios=16, dist=0.5, forca=0.5)
    escalar([corpo, haste], HASTE_ESCALA)
    return [corpo, haste]


# ================================================================ o disco-esporo

DISCO_BEIRA = 0.5  # m: a beira do disco acima da ponta do pêndulo (o pivô do modelo)
DISCO_R = 0.575
PRATO = "#3b4a6b"
PRATO_CLARO = "#6878a0"
PRATO_ESCURO = "#161c2c"


def disco_esporo():
    yb = DISCO_BEIRA
    centro = V((0.0, yb, 0.0))
    corpo = O.no("Corpo", centro)
    c0, c1, c2, cm, cb = O.rgb(PRATO), O.rgb(PRATO_CLARO), O.rgb(PRATO_ESCURO), O.rgb(MUSGO), O.rgb("#2a1836")

    def prato(co, nrm):
        """O prato: três gomos com o sulco escuro entre eles, a beira clara e, por baixo, a concha escura."""
        r = math.hypot(co.x, co.z)
        if nrm.y < -0.1 and r < DISCO_R - 0.03:
            return (*cb, 0.6)
        a = math.atan2(co.z, co.x)
        sulco = abs(math.sin(1.5 * (a - R(30.0))))
        n = noise.fractal(co * 6.0 + V((1.3, 0.0, 4.1)), 0.8, 2.0, 3)
        c = O.mistura(c0, c1, O.suave(0.0, 0.55, n))
        c = O.mistura(c, c1, 0.7 * O.suave(DISCO_R - 0.1, DISCO_R, r))
        if nrm.y > 0.6:
            c = O.mistura(c, cm, 0.3 * O.suave(0.0, 0.5, noise.noise(co * 9.0)))
        c = O.mistura(c2, c, O.suave(0.02, 0.1, sulco) if r > 0.1 else 1.0)
        return (*c, 0.35)

    # a casca fechada: por fora, da beira ao topo; por dentro, de volta até a beira (o prato fundo de boca para baixo)
    fora = [(0.555, -0.022), (DISCO_R, 0.008), (0.555, 0.05), (0.47, 0.125), (0.345, 0.195), (0.19, 0.245),
            (0.06, 0.262)]
    dentro = [(0.06, 0.215), (0.19, 0.2), (0.34, 0.152), (0.455, 0.085), (0.515, 0.012)]
    revolucao(corpo, centro, fora + dentro + [fora[0]], 18, PECAS, prato, tampa0=False, tampa1=False, fase=R(10.0))
    # o topo: o botão de três lados
    revolucao(corpo, centro, [(0.1, 0.25), (0.085, 0.3), (0.03, 0.325)], 3, PECAS, liso(PRATO_CLARO, 0.35),
              tampa0=False, fase=R(90.0))
    # os três bocais de lado, a 120°: o cano curto de seis lados no flanco, com a boca acesa (o `Brilho`)
    brilho = O.no("Brilho", centro, corpo)
    bocal = quitina(PRATO_ESCURO, PRATO, aspero=0.4, escala=9.0, sem=3)
    for k in range(3):
        a = TAU * k / 3 + R(90.0)
        d = V((math.cos(a), 0.0, math.sin(a)))
        p0 = centro + d * 0.36 + V((0, 0.14, 0))
        eixo = (d * 0.96 - V((0, 0.28, 0))).normalized()
        # (a boca fura a beira do prato e passa dela: vê-se de lado, de cima e de baixo)
        torno(corpo, p0, eixo, [(0.07, 0.0), (0.1, 0.17), (0.135, 0.35), (0.108, 0.32)], 6, PECAS, bocal)
        torno(brilho, p0, eixo, [(0.106, 0.316), (0.106, 0.326)], 6, luz(ROSA), liso("#ffd0f6", 0.3))
        # a fresta acesa entre um gomo e o outro, do botão até a beira
        g = TAU * k / 3 + R(30.0)
        dg = V((math.cos(g), 0.0, math.sin(g)))
        vara(brilho, [centro + dg * r_ + V((0, y_ + 0.004, 0)) for r_, y_ in ((0.12, 0.254), (0.19, 0.245), (0.345, 0.195),
                                                                              (0.47, 0.125), (0.552, 0.052))],
             [0.011] * 5, luz(ROSA), liso("#ffd0f6", 0.3), lados=3, ponta=False, cima=(0, 1, 0))
    # as lamelas de baixo, em roda (acendem de noite)
    lam = noite("#a88ab0", ROSA)
    for k in range(9):
        a = TAU * (k + 0.5) / 9
        d = V((math.cos(a), 0.0, math.sin(a)))
        l = V((-d.z, 0.0, d.x))
        cont = [centro + d * 0.1 + V((0, 0.2, 0)), centro + d * 0.3 + V((0, 0.16, 0)), centro + d * 0.46 + V((0, 0.07, 0)),
                centro + d * 0.44 + V((0, 0.01, 0)), centro + d * 0.28 + V((0, 0.1, 0)), centro + d * 0.11 + V((0, 0.15, 0))]
        placa(corpo, [q + l * 0.008 for q in cont], l * -0.016, lam, liso("#a88ab0", 0.5), encolhe=1.0)
    # o pêndulo de equilíbrio: a vara fina e o peso de duas pirâmides, com o anel que acende de noite
    yp = yb + 0.2
    pend = O.no("Pendulo", (0.0, yp, 0.0), None)
    vara(pend, [V((0, yp, 0)), V((0, 0.2, 0))], [0.02, 0.014], PECAS, liso(PRATO_ESCURO, 0.4), lados=4, ponta=False)
    revolucao(pend, (0, 0, 0), [(0.012, 0.245), (0.085, 0.14), (0.085, 0.115), (0.012, 0.0)], 6, PECAS,
              quitina(PRATO, PRATO_CLARO, aspero=0.35, escala=12.0, sem=5))
    revolucao(pend, (0, 0, 0), [(0.089, 0.138), (0.089, 0.117)], 6, noite("#a88ab0", ROSA), liso("#a88ab0", 0.4),
              tampa0=False, tampa1=False)
    O.sombrear([corpo], raios=16, dist=0.4, forca=0.5, chao_y=-10.0)
    return [corpo, brilho, pend]


# ================================================================ a torre-pêndulo

T_ALTO = 36.0  # m: a barriga da cúpula acima do chão
T_CANO = 15.0  # m: cada um dos três canos da perna
T_QUADRIL_R = 3.5
T_QUADRIL_Y = -0.3
T_PE_R = 11.0
T_DOMO_R = 4.0
T_DOMO_H = 16.0
T_PERNAS = {"A": -90.0, "B": 30.0, "C": 150.0}  # graus em volta de Y (o x = cos, o z = sin)
CASCA = "#4a3344"
CASCA_CLARA = "#6e5560"
CASCA_ESCURA = "#2a1d28"


def _casca_fn(sem, musgo=0.3):
    return quitina(CASCA, CASCA_CLARA, aspero=0.85, escala=0.5, sem=sem, cima=MUSGO, cima_forca=musgo)


def _placa_musgo(sem):
    """A placa de musgo: quase toda verde, com a casca aparecendo nas manchas e na beira de baixo."""
    c_casca, c_clara, c_m, c_mc = O.rgb(CASCA), O.rgb(CASCA_CLARA), O.rgb(MUSGO), O.rgb(MUSGO_CLARO)
    off = V((sem * 2.3, sem * 0.7, sem * 4.9))

    def fn(co, nrm):
        n = noise.fractal(co * 0.55 + off, 0.8, 2.0, 3)
        m = noise.fractal(co * 1.7 + off, 0.8, 2.0, 2)
        c = O.mistura(c_casca, c_clara, O.suave(0.0, 0.5, m))
        verde = O.mistura(c_m, c_mc, O.suave(-0.1, 0.5, m))
        c = O.mistura(c, verde, 0.9 * O.suave(-0.32, 0.05, n))
        return (*c, 0.9)
    return fn


def _base_perna(h, f, pole):
    """A base (as colunas X, Y, Z) da perna reta do quadril `h` ao pé `f`: o -Y aponta para o pé."""
    n = (f - h).normalized()
    x = n.cross(pole).normalized()
    y = -n
    z = x.cross(y).normalized()
    return Matrix((x, y, z)).transposed()


def _cano(no, comp, r, fn, sem=0, colar0=1.0, colar1=1.22, lados=8, estaca=0.0):
    """Um cano da perna no espaço do nó, de 0 a -`comp` em Y: reto, de face reta, com o colar grosso na boca de baixo
    (de onde sai o cano seguinte). `estaca`: os metros finais que afinam numa ponta (o último cano)."""
    pts = [V((0, 0, 0)), V((0, -0.5, 0)), V((0, -0.9, 0))]
    rs = [r * colar0 * 0.9, r * colar0, r]
    if estaca > 0.0:
        pts += [V((0, -(comp - estaca), 0)), V((0, -(comp - estaca * 0.45), 0)), V((0, -comp - 0.9, 0))]
        rs += [r, r * 0.62, 0.05]
    else:
        pts += [V((0, -(comp - 1.3), 0)), V((0, -(comp - 1.1), 0)), V((0, -(comp - 0.15), 0)), V((0, -comp, 0))]
        rs += [r, r * colar1, r * colar1, r * colar1 * 0.82]
    O.tubo(no, pts, rs, PECAS, fn, lados=lados, cima=(1, 0, 0), smooth=False, torcao=0.0)


def torre_pendulo():
    rnd = random.Random(91)
    centro = V((0.0, T_ALTO, 0.0))
    corpo = O.no("Corpo", centro)

    def raio(u):
        if u < 0.0:
            return T_DOMO_R * (1.0 + 1.1 * u)
        return T_DOMO_R * (1.0 - min(1.0, u) ** 2.4) ** 0.6

    def sup(th, u, fora=0.0):
        """O ponto da cúpula alta: `th` em volta de Y, `u` da barriga (0) ao topo (1); abaixo de 0, a saia."""
        r = raio(u)
        du = 0.01
        inc = (raio(u + du) - raio(u - du)) / (2.0 * du * T_DOMO_H)
        nrm = V((math.cos(th), -inc, math.sin(th))).normalized()
        return centro + V((math.cos(th) * r, T_DOMO_H * u, math.sin(th) * r)) + nrm * fora

    # a cúpula de baixo das placas: as frestas, que acendem de noite
    fresta = noite(CASCA_ESCURA, CIANO)
    us = (-0.07, 0.0, 0.12, 0.3, 0.48, 0.64, 0.78, 0.88, 0.95)
    rings = [[sup(TAU * k / 15, u, -0.14) for k in range(15)] for u in us]
    O.aneis(corpo, rings, fresta, liso(CASCA_ESCURA, 0.9), tampa0=False, tampa1=True, smooth=False)
    # as placas de musgo, em seis fiadas de telha (9, 9, 9, 6, 6 e 3: de três em três)
    fiadas = [(9, -0.075, 0.17, 0.34), (9, 0.125, 0.36, 0.32), (9, 0.315, 0.54, 0.3), (6, 0.5, 0.71, 0.28),
              (6, 0.67, 0.85, 0.26), (3, 0.81, 0.955, 0.25)]
    for linha, (n, u0, u1, fora) in enumerate(fiadas):
        for k in range(n):
            t0 = TAU * (k + 0.5 * linha) / n + rnd.uniform(-0.04, 0.04)
            dt = TAU / n * rnd.uniform(0.4, 0.45)
            ua, ub = u0 + rnd.uniform(-0.015, 0.015), u1 + rnd.uniform(-0.02, 0.02)
            um = (ua + ub) * 0.5
            fo = fora + rnd.uniform(-0.05, 0.07)
            cont = [sup(t0 - dt * 0.85, ua, fo * 0.6), sup(t0, ua - 0.012, fo * 0.7), sup(t0 + dt * 0.85, ua, fo * 0.6),
                    sup(t0 + dt * 1.06, um, fo), sup(t0 + dt * 0.72, ub, fo * 0.5), sup(t0 - dt * 0.72, ub, fo * 0.5),
                    sup(t0 - dt * 1.06, um, fo)]
            cen = sum(cont, V()) / len(cont)
            eixo = V((0.0, cen.y, 0.0))
            placa(corpo, cont, (eixo - cen).normalized() * 0.4, PECAS, _placa_musgo(40 + linha * 10 + k), encolhe=0.86)
    # os tufos de musgo e as barbas que pendem das placas
    musgo = O.cor_fn(MUSGO, aspero=0.9, gasto=MUSGO_CLARO, gasto_escala=0.9, sem=22)
    for _ in range(9):
        th, u = rnd.uniform(0, TAU), rnd.uniform(0.25, 0.9)
        r = rnd.uniform(0.6, 1.05)
        gema(corpo, sup(th, u, 0.3), (r, r * 0.45, r), PECAS, musgo, sub=1, rot=Matrix.Rotation(rnd.uniform(0, TAU), 4, "Y"))
    for k in range(12):
        th = TAU * k / 12 + rnd.uniform(-0.2, 0.2)
        p0 = sup(th, rnd.choice((-0.06, 0.16, 0.38)), 0.34)
        comp = rnd.uniform(1.6, 4.2)
        vara(corpo, [p0, p0 + V((0.06, -comp * 0.5, 0.04)), p0 + V((-0.04, -comp, 0.07))], [0.09, 0.065, 0.025], PECAS, musgo,
             lados=3)
    # a boca do topo: o funil de casca, aceso por dentro (de onde saem os esporos)
    topo = centro + V((0.0, T_DOMO_H * 0.94, 0.0))
    perfil = [(1.0, 0.0), (0.95, 0.9), (1.3, 1.55), (1.95, 2.2), (1.75, 2.2), (1.05, 1.5), (0.5, 0.9)]
    t = bmesh.new()
    vs = [[t.verts.new(topo + V((math.cos(a) * pr, py, math.sin(a) * pr))) for a in (i * TAU / 9 for i in range(9))]
          for pr, py in perfil]
    for i in range(len(vs) - 1):
        for k in range(9):
            f = t.faces.new((vs[i][k], vs[i][(k + 1) % 9], vs[i + 1][(k + 1) % 9], vs[i + 1][k]))
            f.material_index = K.M_IDX[PECAS] if i < 3 else K.M_IDX[luz(CIANO)]
    t.faces.new(list(reversed(vs[-1]))).material_index = K.M_IDX[luz(CIANO)]
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    lay = t.verts.layers.float_color.new(O.COL)
    for v in t.verts:
        v[lay] = (*O.rgb(CASCA_CLARA), 0.7)
    corpo.anexar(t)
    # a barriga: a saia, o teto fundo e as nove lamelas acesas em roda
    saia_r, saia_y = raio(-0.07) - 0.14, T_DOMO_H * -0.07
    teto = [[centro + V((math.cos(TAU * k / 15) * r, y, math.sin(TAU * k / 15) * r)) for k in range(15)]
            for r, y in ((saia_r, saia_y), (2.8, -0.5), (1.5, 0.25), (0.55, 0.4))]
    O.aneis(corpo, teto, PECAS, liso("#1c1420", 0.9), tampa0=False, tampa1=True, smooth=False)
    for k in range(9):
        a = TAU * (k + 0.5) / 9
        d = V((math.cos(a), 0.0, math.sin(a)))
        l = V((-d.z, 0.0, d.x))
        cont = [centro + d * 0.9 + V((0, 0.3, 0)), centro + d * 3.05 + V((0, -0.5, 0)), centro + d * 3.4 + V((0, -1.5, 0)),
                centro + d * 2.1 + V((0, -1.25, 0)), centro + d * 0.95 + V((0, -0.5, 0))]
        placa(corpo, [q + l * 0.11 for q in cont], l * -0.22, luz(CIANO), liso("#b9fff0", 0.4), encolhe=1.0)
    # o prumo: a vara que pende da barriga e o peso de duas pirâmides, com o anel aceso
    yp = T_ALTO + 0.1
    pend = O.no("Pendulo", (0.0, yp, 0.0), corpo)
    O.tubo(pend, [V((0, yp, 0)), V((0, yp - 3.0, 0)), V((0, yp - 3.2, 0)), V((0, yp - 3.4, 0)), V((0, yp - 6.4, 0))],
           [0.26, 0.19, 0.34, 0.19, 0.16], PECAS, _casca_fn(26, 0.0), lados=6, smooth=False)
    revolucao(pend, (0, yp, 0), [(0.12, -6.2), (1.3, -7.5), (1.3, -7.85), (0.1, -9.3)], 6, PECAS,
              quitina(CASCA_ESCURA, CASCA, aspero=0.6, escala=0.9, sem=27))
    revolucao(pend, (0, yp, 0), [(1.37, -7.47), (1.37, -7.88)], 6, luz(CIANO), liso("#b9fff0", 0.4), tampa0=False,
              tampa1=False)
    nos = [corpo, pend]
    # as três pernas de telescópio
    pinta = noite(CASCA_CLARA, CIANO)
    for nome, graus in T_PERNAS.items():
        d = V((math.cos(R(graus)), 0.0, math.sin(R(graus))))
        l = V((-d.z, 0.0, d.x))
        h = centro + d * T_QUADRIL_R + V((0.0, T_QUADRIL_Y, 0.0))
        f = d * T_PE_R
        base = _base_perna(h, f, (d + V((0.0, 0.35, 0.0))).normalized())
        comp = (f - h).length
        passo = (comp - T_CANO) * 0.5
        dirp = (f - h).normalized()
        # o quadril (no corpo): o nó facetado e a placa de casca por cima
        gema(corpo, h + V((0.0, 0.1, 0.0)), (1.55, 1.15, 1.55), PECAS, _casca_fn(28, 0.3), sub=1)
        placa(corpo, [h + l * 1.2 + V((0, 1.2, 0)) + d * 0.6, h - l * 1.2 + V((0, 1.2, 0)) + d * 0.6,
                      h - l * 0.95 + V((0, -0.4, 0)) + d * 1.5, h + l * 0.95 + V((0, -0.4, 0)) + d * 1.5], d * -0.45, PECAS,
              _placa_musgo(60), encolhe=0.85)
        sem = 30 + len(nos)
        perna = O.no("Perna_" + nome, h, None)
        perna.rot_godot = base
        _cano(perna, T_CANO, 0.85, _casca_fn(sem, 0.35), sem=sem, colar0=1.25)
        meio = O.no("Meio_" + nome, h + dirp * passo, perna)
        meio.rot_godot = base
        _cano(meio, T_CANO, 0.63, quitina(CASCA_CLARA, "#8d6f7c", aspero=0.6, escala=0.7, sem=sem + 1), sem=sem + 1)
        ponta = O.no("Ponta_" + nome, h + dirp * passo * 2.0, meio)
        ponta.rot_godot = base
        _cano(ponta, T_CANO, 0.44, quitina(OSSO, "#b8ab94", aspero=0.5, escala=0.6, sem=sem + 2), sem=sem + 2,
              estaca=2.6)
        # as pintas que acendem de noite, em fila pelos canos
        for no_, r_, n_ in ((perna, 0.85, 5), (meio, 0.63, 4), (ponta, 0.44, 3)):
            for k in range(n_):
                y = -2.0 - (T_CANO - 5.0) * k / max(1, n_ - 1)
                gema(no_, V((0.0, y, r_ * 0.93)), (0.16, 0.45, 0.13), pinta, liso(CASCA_CLARA, 0.5), sub=1)
        # a sapata: o colar e as três abas, deitada no chão (o jogo a mantém reta)
        pe = O.no("Pe_" + nome, f, ponta)
        pe.rot_godot = Matrix.Identity(3)
        sap = _casca_fn(sem + 3, 0.2)
        revolucao(pe, (0, 0, 0), [(0.66, 1.6), (0.95, 0.6), (1.3, -0.4)], 9, PECAS, sap, tampa0=False, tampa1=False)
        for k in range(3):
            a = TAU * k / 3 + 0.5
            dd = V((math.cos(a), 0.0, math.sin(a)))
            ll = V((-dd.z, 0.0, dd.x))
            placa(pe, [dd * 0.8 + ll * 0.65 + V((0, 0.6, 0)), dd * 2.6 + ll * 0.47 + V((0, 0.28, 0)), dd * 3.25 + V((0, 0.15, 0)),
                       dd * 2.6 - ll * 0.47 + V((0, 0.28, 0)), dd * 0.8 - ll * 0.65 + V((0, 0.6, 0))], (0.0, -0.8, 0.0), PECAS,
                  sap, encolhe=1.05)
        nos += [perna, meio, ponta, pe]
    # os oito discos de esporo que rodam em volta do topo: o chapéu escuro com a beira e o fundo acesos
    for i in range(8):
        c = centro + V((8.0 * math.cos(i * 0.8), T_DOMO_H + 0.4 * i, 8.0 * math.sin(i * 0.8)))
        e = O.no("Esporo_%d" % (i + 1), c, None)
        cor = ACIDO if i % 2 else ROSA
        revolucao(e, c, [(1.05, 0.03), (0.8, 0.24), (0.32, 0.42), (0.08, 0.45)], 9, PECAS, liso(CASCO, 0.4), tampa0=False)
        revolucao(e, c, [(0.32, -0.19), (0.96, -0.11), (1.15, -0.03), (1.05, 0.03)], 9, luz(cor),
                  liso("#f4ffe0" if i % 2 else "#ffe0fa", 0.3), tampa1=False)
        nos.append(e)
    O.sombrear([corpo], raios=12, dist=3.0, forca=0.6, chao_y=-100.0)
    return nos


# ================================================================ a prévia no Blender

def previa(nome, pasta):
    """Fotos do modelo que ficou na cena (a exportação o deixa lá): de três quartos, de trás, de baixo e de lado."""
    for m in bpy.data.materials:
        p = m.node_tree.nodes.get("Principled BSDF")
        if m.name == "pecas" or m.name.startswith("noite_"):
            at = m.node_tree.nodes.new("ShaderNodeAttribute")
            at.attribute_name = O.COL
            g = m.node_tree.nodes.new("ShaderNodeGamma")
            g.inputs["Gamma"].default_value = 2.2
            m.node_tree.links.new(at.outputs["Color"], g.inputs["Color"])
            m.node_tree.links.new(g.outputs["Color"], p.inputs["Base Color"])
            p.inputs["Roughness"].default_value = 0.6
            if m.name.startswith("noite_"):
                p.inputs["Emission Strength"].default_value = 0.0
        elif m.name.startswith("luz_"):
            p.inputs["Emission Strength"].default_value = 3.0
    sc = bpy.context.scene
    obs = [o for o in sc.objects if o.type == "MESH"]
    lo, hi = V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))
    for o in obs:
        for c in o.bound_box:
            w = o.matrix_world @ V(c)
            lo = V((min(lo.x, w.x), min(lo.y, w.y), min(lo.z, w.z)))
            hi = V((max(hi.x, w.x), max(hi.y, w.y), max(hi.z, w.z)))
    meio, tam = (lo + hi) * 0.5, max((hi - lo).x, (hi - lo).y, (hi - lo).z)
    if nome in FOCO:  # (Blender: Z para cima)
        meio, tam = V(FOCO[nome][0]), FOCO[nome][1]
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
                      ("d", V((1.0, 0.0, 0.06))), ("e", V((0.1, 0.25, 1.0))), ("f", V((0.9, 0.5, -0.3)))):
        ob_chao.hide_render = sufixo in "cf"
        cam.location = meio + d.normalized() * tam * 2.1
        cam.rotation_euler = (meio - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(pasta, "%s_%s.png" % (nome, sufixo))
        bpy.ops.render.render(write_still=True)
        print("PREVIA", sc.render.filepath)


FOCO = {}  # nome -> (o meio, o tamanho): a prévia olha só para esse pedaço

BICHOS = {"cupula_faro": _cupula, "haste_bifurcada": haste_bifurcada, "disco_esporo": disco_esporo,
          "torre_pendulo": torre_pendulo}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    pasta = next((a.split("=", 1)[1] for a in args if a.startswith("previa=")), "")
    if "foco=torre" in args:
        FOCO["torre_pendulo"] = ((0.0, 0.0, T_ALTO + 5.0), 28.0)
    nomes = [a for a in args if "=" not in a]
    for nome in (nomes or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)
        if pasta:
            previa(nome, pasta)


main()
