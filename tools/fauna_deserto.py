#!/usr/bin/env python3
"""A fauna do deserto (relatório §318, a lista nova dele no lugar da §310): três criaturas comuns e um gigante raro,
pelo kit orgânico (tools/kit_organico.py, PADRAO-MODELOS §6). Nada que lembre bicho da Terra: simetria radial (3 e 6
lados), andar por giro, peças que flutuam, órgãos expostos e exoesqueleto geométrico, com silhuetas blocadas e poucas
peças que mexem. O padrão é o da colônia de insetoides do jogo: placas duras de quitina com a beira clara e brilho
por dentro. A cor vai nos vértices (`pecas`), o que brilha sempre em `luz_<cor>` e o vidro em `transl_<cor>`. A
família do deserto é pedra, osso e ferrugem, com as luzes em âmbar e laranja.

- `monolito_roda` (1,04 m de roda fechada; 1,5 m de pé, aberta, nos roletes): o anel de pé, de seis placas grossas
  de pedra iguais em volta de um furo. Nós: `Anel` (vazio, o pivô no meio da roda: o jogo o gira em X para rolar),
  com `Placa_1`…`Placa_6` (o jogo afasta cada uma do meio, aberta, e encosta, fechada; o pivô delas fica 1,6 m
  abaixo do meio para a poeira do material do jogo, que vai pela altura da malha, não pintar só as de baixo),
  `Forro` (o tendão escuro que aparece nas frestas), `Nucleo` (o miolo âmbar, que o jogo cresce de 0 a 1 ao fechar)
  e `Sombra` (o anel simples que faz a sombra de todos); `Trem` (os três garfos, que sobem para dentro da placa de
  baixo) com `Rolete_1`…`Rolete_3` (giram em X). O arquivo guarda a roda aberta, nos roletes.
- `prisma_solar` (1,65 m): `Corpo` (o tripé baixo de quitina fosca: o cubo de três lados e as três escoras),
  `Mastro` (o pivô no alto do cubo: o jogo o gira em Y atrás do sol) com `Vela_E` e `Vela_D` (as duas metades da
  vela triangular de vidro laranja, com os veios acesos por dentro; a dobradiça é o mastro: fecham como um livro).
- `tripode_pistao` (1,1 m): `Corpo` (a cápsula de seis lados, de pé; o jogo a sobe e desce), `Bulbo` (o órgão aceso
  pendurado embaixo, que o jogo amassa e estica), `Haste_1`…`Haste_3` (a camisa de cada pistão, a 120°: o pivô no
  ombro, a haste ao longo de -Y do nó) com `Pistao_1`…`Pistao_3` (a vareta acesa e o pé de bola: o pivô no pé; o
  jogo a põe em y = -comprimento).
- `fita_sismica` (o gigante, 15,2 m por 3 m): `Placa_01`…`Placa_10` (as lajes retangulares, soltas: o jogo põe
  cada uma no mundo; o pivô fica 1,5 m abaixo do meio da laje, pela mesma poeira) e `Elo_1`…`Elo_9` (a membrana de energia
  entre duas lajes: o pivô no meio, o comprimento ao longo de Z; o jogo a estica pela escala em Z). A `Placa_01`
  tem a fenda sensorial na frente.

Coordenadas do Godot (Y para cima, -Z a frente, +X a direita); o pivô no chão, embaixo do meio do corpo.

Uso:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python tools/fauna_deserto.py \\
      [-- monolito_roda prisma_solar tripode_pistao fita_sismica]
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
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
        else:
            m.blend_method = "BLEND"
    return m


K.material = _material

# a paleta do deserto
OSSO = "#efe2c2"
PEDRA = "#8a6a50"
PEDRA_ESC = "#644735"
PEDRA_CLARA = "#b39672"
FERRUGEM = "#a9552b"
FERRUGEM_ESC = "#74371f"
QUITINA = "#3d2b25"  # a quitina fosca
QUITINA_ESC = "#2a1c18"
CARNE = "#2c1814"
AMBAR = "#ffa033"
AMBAR_CLARO = "#ffd08a"
BRASA_COR = "#9a4a14"  # a cor (apagada) do que brilha: o brilho do material vai por cima
LARANJA = "#ff7a1e"
VIDRO = "#d2500f"


def luz(cor):
    return O.material("luz_" + cor.lstrip("#"))


def transl(cor, alfa):
    return O.material("transl_" + cor.lstrip("#"), alfa)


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


def caixa(no_, c, tam, mat, topo, borda=None, chanfro=0.015):
    """A caixa de lados retos (x, y, z), com a beira chanfrada: `c` é o meio."""
    c = V(c)
    hx, hy, hz = tam[0] * 0.5, tam[1] * 0.5, tam[2] * 0.5
    y = c.y + hy
    prisma(no_, [(c.x - hx, y, c.z - hz), (c.x - hx, y, c.z + hz), (c.x + hx, y, c.z + hz), (c.x + hx, y, c.z - hz)],
           tam[1], mat, topo, borda, chanfro, n=(0.0, 1.0, 0.0))


def loft(no_, rings, mat, pintor, volta=False, tampas=True, smooth=False):
    """O loft entre anéis de pontos (o mesmo número em cada um). `pintor(i, j, co, normal)` dá a cor do vértice j do
    anel i. `volta`: o último anel liga no primeiro (o anel fechado, sem tampas)."""
    t = bmesh.new()
    t.verts.layers.float_color.new(O.COL)
    qual = t.verts.layers.int.new("qual")
    vs = []
    for i, r in enumerate(rings):
        linha = []
        for j, p in enumerate(r):
            v = t.verts.new(V(p))
            v[qual] = i * 1000 + j
            linha.append(v)
        vs.append(linha)
    m = len(vs[0])
    n = len(vs)
    for i in range(n if volta else n - 1):
        i2 = (i + 1) % n
        for k in range(m):
            k2 = (k + 1) % m
            t.faces.new((vs[i][k], vs[i][k2], vs[i2][k2], vs[i2][k]))
    if tampas and not volta:
        t.faces.new(list(reversed(vs[0])))
        t.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _fechar(no_, t, mat, smooth, lambda v: pintor(v[qual] // 1000, v[qual] % 1000, v.co, v.normal))


def viga(no_, pts, secs, mat, fn, cima=(0.0, 1.0, 0.0), smooth=False):
    """A escora, a vareta: a seção retangular (`secs`: (largura, altura) em cada ponto) pelos pontos `pts`."""
    pts = [V(p) for p in pts]
    qs = O._quadros(pts, cima)
    rings = []
    for p, (tg, nr, bn), (w, h) in zip(pts, qs, secs):
        rings.append([p + bn * (w * 0.5 * sx) + nr * (h * 0.5 * sy) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
    O.aneis(no_, rings, mat, fn, smooth=smooth)


def chapa(no_, pts, mat, fn, para):
    """Uma face solta (a fenda acesa, a marca): `pts` em volta, virada para `para`."""
    pts = [V(p) for p in pts]
    if newell(pts).dot(V(para)) < 0.0:
        pts.reverse()
    t = bmesh.new()
    t.faces.new([t.verts.new(p) for p in pts])
    _fechar(no_, t, mat, False, lambda v: fn(v.co, V(para)))


def folha(no_, pts, mat, fn, n, afasta=0.0):
    """A face de dois lados (o vidro, o veio): `pts` em volta, uma face para `n` e outra para `-n`, cada uma
    afastada `afasta` do plano."""
    n = V(n).normalized()
    chapa(no_, [V(p) + n * afasta for p in pts], mat, fn, n)
    chapa(no_, [V(p) - n * afasta for p in pts], mat, fn, -n)


def poligono(c, r, lados, eixo="y", fase=0.0, achata=(1.0, 1.0)):
    """Os pontos de um polígono regular de raio `r` em volta de `c`, no plano de normal `eixo`."""
    c = V(c)
    out = []
    for k in range(lados):
        a = fase + k * TAU / lados
        u, w = math.cos(a) * r * achata[0], math.sin(a) * r * achata[1]
        out.append(c + (V((u, 0.0, w)) if eixo == "y" else V((0.0, u, w)) if eixo == "x" else V((u, w, 0.0))))
    return out


# ================================================================ o monólito-roda

MR_RO = 0.52  # o raio de fora da roda fechada
MR_RI = 0.20  # o raio do furo, fechada
MR_ABRE = 0.09  # o quanto cada placa se afasta do meio, aberta
MR_LIFT = 0.14  # a folga do chão, nos roletes
MR_BASE = -1.6  # o pivô das placas, abaixo do meio da roda
MR_C = V((0.0, MR_RO + MR_ABRE + MR_LIFT, 0.0))  # o meio da roda aberta
MR_ROLETE = 0.085
# o perfil da placa (o raio, o x): mais grossa no ombro, com a banda de rodar chanfrada
MR_PERFIL = [(0.20, 0.115), (0.25, 0.19), (0.45, 0.19), (0.50, 0.15), (0.52, 0.10), (0.52, -0.10), (0.50, -0.15),
             (0.45, -0.19), (0.25, -0.19), (0.20, -0.115)]


def _mr_p(th, r, x):
    """Um ponto da roda em volta do meio dela (a origem): o ângulo `th` no plano YZ (-90°: embaixo)."""
    return V((x, r * math.sin(th), r * math.cos(th)))


def _mr_placa():
    """A placa de baixo (de -120° a -60°) em volta da origem, num nó à parte: as seis são cópias giradas dela."""
    tmp = O.no("tmp")
    th0 = R(-90.0)
    angs = [-29.6, -28.2, -10.0, 10.0, 28.2, 29.6]
    rings = []
    for i, a in enumerate(angs):
        enc = 0.014 if i in (0, len(angs) - 1) else 0.0  # (a beira encolhida: o chanfro da junta)
        rings.append([_mr_p(th0 + R(a), r + (enc if r < 0.3 else -enc), x - math.copysign(enc, x)) for r, x in MR_PERFIL])
    pedra = cor(PEDRA, 0.7, gasto=PEDRA_ESC, escala=6.0, sem=3)
    banda = cor(PEDRA_CLARA, 0.75, gasto=PEDRA, escala=9.0, sem=5)
    osso = cor(OSSO, 0.5, sem=7)
    dentro = liso(CARNE, 0.8)

    def pintor(i, j, co, nrm):
        if j in (0, 9):
            return dentro(co, nrm)  # a face do furo
        if i in (0, len(angs) - 1):
            return osso(co, nrm)  # a beira clara da junta
        if j in (3, 4, 5, 6):
            return banda(co, nrm)  # a banda de rodar, gasta
        return pedra(co, nrm)

    loft(tmp, rings, PECAS, pintor)
    # a placa de quitina de cada lado, com a fenda acesa
    for lado in (1.0, -1.0):
        x = lado * 0.218
        pts = [_mr_p(th0 + R(a), r, x) for a, r in ((-21.0, 0.44), (0.0, 0.452), (21.0, 0.44), (17.0, 0.30), (0.0, 0.285),
                                                     (-17.0, 0.30))]
        prisma(tmp, pts, 0.03, PECAS, cor(FERRUGEM, 0.55, gasto=FERRUGEM_ESC, escala=8.0, sem=9), osso, chanfro=0.014,
               n=(lado, 0.0, 0.0))
        chapa(tmp, [_mr_p(th0, 0.325, x + lado * 0.002) + V((0.0, 0.0, -0.014)), _mr_p(th0, 0.325, x + lado * 0.002) +
                    V((0.0, 0.0, 0.014)), _mr_p(th0, 0.415, x + lado * 0.002) + V((0.0, 0.0, 0.014)),
                    _mr_p(th0, 0.415, x + lado * 0.002) + V((0.0, 0.0, -0.014))], luz(AMBAR), liso(BRASA_COR, 0.3),
              (lado, 0.0, 0.0))
    # o dente da banda de rodar
    rd = MR_RO + 0.026
    prisma(tmp, [_mr_p(th0 + R(a), rd, x) for a, x in ((-7.5, -0.085), (-7.5, 0.085), (7.5, 0.085), (7.5, -0.085))],
           0.034, PECAS, cor("#cdb48c", 0.7, sem=11), cor(PEDRA_ESC, 0.7, sem=12), chanfro=0.012, n=(0.0, -1.0, 0.0))
    O.sombrear([tmp], raios=12, dist=0.22, forca=0.4, chao_y=-5.0)
    return tmp


def monolito_roda():
    anel = K.NoBuilder("Anel", MR_C, vazio=True)
    nos = [anel]
    for k in range(6):
        # a direção da placa k no plano da roda: (0, -cos 60k, sen 60k)
        e = V((0.0, -math.cos(R(60.0 * k)), math.sin(R(60.0 * k))))
        meio = MR_C + e * MR_ABRE
        p = O.no("Placa_%d" % (k + 1), meio + V((0.0, MR_BASE, 0.0)), anel)
        O.juntar(p, _mr_placa(), Matrix.Translation(meio) @ Matrix.Rotation(R(-60.0 * k), 4, "X"))
        nos.append(p)
    # o forro: o tendão escuro de doze lados, que aparece nas frestas da roda aberta
    forro = O.no("Forro", MR_C + V((0.0, MR_BASE, 0.0)), anel)
    rings = []
    for i in range(12):
        th = i * TAU / 12
        rings.append([MR_C + _mr_p(th, r, x) for r, x in ((0.285, 0.085), (0.47, 0.085), (0.47, -0.085), (0.285, -0.085))])
    tend = liso("#3a1e18", 0.85)
    veia = liso("#5a2a1c", 0.8)
    loft(forro, rings, PECAS, lambda i, j, co, nrm: (veia if i % 2 == 0 else tend)(co, nrm), volta=True)
    nos.append(forro)
    # o miolo: a lente âmbar de seis lados que enche o furo quando a roda fecha
    nucleo = O.no("Nucleo", MR_C, anel)
    t = bmesh.new()
    lay = t.verts.layers.float_color.new(O.COL)
    fora = [t.verts.new(MR_C + _mr_p(R(30.0) + k * TAU / 6, 0.215, 0.0)) for k in range(6)]
    claras = []
    for lado in (1.0, -1.0):
        meio_ = [t.verts.new(MR_C + _mr_p(R(30.0) + k * TAU / 6, 0.105, lado * 0.06)) for k in range(6)]
        bico = t.verts.new(MR_C + V((lado * 0.085, 0.0, 0.0)))
        for k in range(6):
            k2 = (k + 1) % 6
            t.faces.new((fora[k], fora[k2], meio_[k2], meio_[k]))
            claras.append(t.faces.new((meio_[k], meio_[k2], bico)))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    mi_a, mi_c = K.M_IDX[luz("#ff8a1a")], K.M_IDX[luz("#ffb347")]
    for f in t.faces:
        f.material_index = mi_c if f in claras else mi_a
        f.smooth = False
    for v in t.verts:
        v[lay] = (*O.rgb(BRASA_COR), 0.3)
    nucleo.anexar(t)
    nos.append(nucleo)
    # a sombra: o anel simples de doze lados
    sombra = O.no("Sombra", MR_C, anel)
    rings = []
    for i in range(12):
        th = i * TAU / 12
        rings.append([MR_C + _mr_p(th, r, x) for r, x in ((0.26, 0.16), (0.5, 0.16), (0.5, -0.16), (0.26, -0.16))])
    loft(sombra, rings, PECAS, lambda i, j, co, nrm: (0.1, 0.07, 0.06, 0.8), volta=True)
    nos.append(sombra)

    # o trem: os três garfos e os roletes (um na frente, dois atrás)
    trem = O.no("Trem", (0.0, 0.0, 0.0))
    garfo = cor(QUITINA, 0.75, gasto=QUITINA_ESC, escala=9.0, sem=21)
    nos.append(trem)
    for k, (x, z) in enumerate(((0.0, -0.2), (-0.088, 0.18), (0.088, 0.18))):
        for sx in (-1.0, 1.0):
            caixa(trem, (x + sx * 0.07, 0.17, z), (0.024, 0.2, 0.07), PECAS, garfo, chanfro=0.008)
        rol = O.no("Rolete_%d" % (k + 1), (x, MR_ROLETE, z), trem)
        rings = []
        for xx, rr in ((-0.055, 0.06), (-0.045, MR_ROLETE), (0.045, MR_ROLETE), (0.055, 0.06)):
            rings.append([V((x + xx, MR_ROLETE + rr * math.sin(a), z + rr * math.cos(a))) for a in
                          (j * TAU / 8 for j in range(8))])
        claro = cor(OSSO, 0.5, sem=23)
        escuro = cor(FERRUGEM_ESC, 0.6, sem=24)
        # (as faixas alternadas: de perto, vê-se o rolete girar)
        loft(rol, rings, PECAS, lambda i, j, co, nrm: (claro if (j // 2) % 2 == 0 else escuro)(co, nrm))
        nos.append(rol)
    return nos


# ================================================================ o prisma-solar

PS_Y = 0.31  # o alto do cubo: o pé do mastro
PS_TOPO = 1.62
PS_MEIA = 0.5  # a meia largura da vela embaixo


def _ps_borda(y):
    """O x da beira de fora da vela na altura `y`."""
    return PS_MEIA * (PS_TOPO - y) / (PS_TOPO - 0.44)


def prisma_solar():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    fosca = cor(QUITINA, 0.92, gasto="#57392b", escala=7.0, sem=1)
    fosca_esc = cor(QUITINA_ESC, 0.92, sem=2)
    osso = cor(OSSO, 0.55, sem=3)
    # o cubo de três lados: seis cantos, os das escoras mais para fora
    rings = []
    for y, f in ((0.12, 0.6), (0.17, 1.0), (0.28, 1.0), (PS_Y, 0.62)):
        rings.append([V((math.cos(a) * r * f, y, math.sin(a) * r * f)) for a, r in
                      ((R(90.0) + j * TAU / 6, 0.2 if j % 2 == 0 else 0.115) for j in range(6))])
    loft(corpo, rings, PECAS, lambda i, j, co, nrm: (fosca_esc if i in (0, 3) else fosca)(co, nrm))
    # as três escoras retas, a 120°, com a sapata de osso
    for k in range(3):
        a = R(90.0) + k * TAU / 3
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        viga(corpo, [d * 0.13 + V((0.0, 0.245, 0.0)), d * 0.3 + V((0.0, 0.16, 0.0)), d * 0.44 + V((0.0, 0.045, 0.0))],
             [(0.12, 0.1), (0.1, 0.085), (0.075, 0.07)], PECAS, fosca)
        # a placa de cima da escora
        placa = [d * 0.15 + lado * 0.07 + V((0.0, 0.305, 0.0)), d * 0.15 - lado * 0.07 + V((0.0, 0.305, 0.0)),
                 d * 0.33 - lado * 0.045 + V((0.0, 0.2, 0.0)), d * 0.33 + lado * 0.045 + V((0.0, 0.2, 0.0))]
        n_placa = newell(placa)
        prisma(corpo, placa, 0.03, PECAS, cor(FERRUGEM_ESC, 0.85, gasto=QUITINA, escala=8.0, sem=4 + k), fosca_esc,
               chanfro=0.012, n=n_placa if n_placa.y > 0.0 else -n_placa)
        pe = d * 0.455
        prisma(corpo, [pe + d * 0.085 + V((0.0, 0.05, 0.0)), pe - d * 0.05 + lado * 0.08 + V((0.0, 0.06, 0.0)),
                       pe - d * 0.05 - lado * 0.08 + V((0.0, 0.06, 0.0))], 0.075, PECAS, osso, chanfro=0.015,
               n=(0.0, 1.0, 0.0))
    O.sombrear([corpo], raios=12, dist=0.3, forca=0.4, chao_y=0.0)

    mastro = O.no("Mastro", (0.0, PS_Y, 0.0))
    # o colar e o mastro
    loft(mastro, [poligono((0.0, PS_Y - 0.01, 0.0), 0.085, 6), poligono((0.0, PS_Y + 0.05, 0.0), 0.085, 6),
                  poligono((0.0, PS_Y + 0.085, 0.0), 0.05, 6)], PECAS,
         lambda i, j, co, nrm: cor(FERRUGEM, 0.7, gasto=FERRUGEM_ESC, escala=9.0, sem=8)(co, nrm))
    viga(mastro, [(0.0, PS_Y + 0.05, 0.0), (0.0, 0.9, 0.0), (0.0, PS_TOPO + 0.02, 0.0)],
         [(0.05, 0.05), (0.036, 0.036), (0.016, 0.016)], PECAS, fosca_esc, cima=(0.0, 0.0, 1.0))
    nos = [corpo, mastro]

    vidro = transl(VIDRO, 0.72)
    veio_m = luz("#ffa530")
    veio_c = liso(BRASA_COR, 0.3)

    def veio(no_, pts, larg):
        """O veio aceso por dentro do vidro: a tira pelos pontos `pts` (x, y), dos dois lados."""
        for i in range(len(pts) - 1):
            a, b = V((pts[i][0], pts[i][1], 0.0)), V((pts[i + 1][0], pts[i + 1][1], 0.0))
            u = (b - a).normalized()
            w = V((-u.y, u.x, 0.0)) * larg * 0.5
            folha(no_, [a - w - u * larg * 0.3, a + w - u * larg * 0.3, b + w + u * larg * 0.3, b - w + u * larg * 0.3],
                  veio_m, veio_c, (0.0, 0.0, 1.0), 0.0015)

    for nome, s in (("E", -1.0), ("D", 1.0)):
        vela = O.no("Vela_" + nome, (0.0, PS_Y, 0.0), mastro)
        p0, p1, p2 = V((s * 0.012, 0.4, 0.0)), V((s * PS_MEIA, 0.44, 0.0)), V((s * 0.012, PS_TOPO, 0.0))
        # o vidro: a cunha, grossa junto do mastro e fina na beira (duas faces, uma de cada lado), com os veios no
        # meio dela
        for lado in (1.0, -1.0):
            chapa(vela, [p0 + V((0.0, 0.0, lado * 0.04)), p1 + V((0.0, 0.0, lado * 0.008)),
                         p2 + V((0.0, 0.0, lado * 0.008))], vidro, liso(VIDRO, 0.15), (0.0, 0.0, lado))
        # a moldura: a beira de fora e a de baixo
        viga(vela, [p1, p2], [(0.03, 0.026), (0.014, 0.014)], PECAS, fosca_esc, cima=(0.0, 0.0, 1.0))
        viga(vela, [p0, p1 + V((s * 0.012, 0.0, 0.0))], [(0.034, 0.03), (0.034, 0.03)], PECAS, fosca_esc,
             cima=(0.0, 0.0, 1.0))
        # os veios: do mastro para a beira, subindo, com a quebra no meio e um ramo para baixo
        for i, y in enumerate((0.52, 0.74, 0.95, 1.15, 1.33)):
            ye = y + 0.19 - 0.013 * i
            xe = _ps_borda(ye) * 0.95
            xm = xe * 0.52
            ym = y + (ye - y) * 0.52 - 0.04
            veio(vela, [(s * 0.02, y), (s * xm, ym), (s * xe, ye)], 0.02 - 0.002 * i)
            if i < 4:
                yr = ym - 0.075
                veio(vela, [(s * xm, ym), (s * min(xm + 0.13, _ps_borda(yr) * 0.93), yr)], 0.012)
        nos.append(vela)
    return nos


# ================================================================ o trípode-pistão

TP_OMBRO_Y = 0.70  # a altura do ombro dos pistões, de pé
TP_OMBRO_R = 0.16
TP_PE_R = 0.46  # o raio dos pés no chão, de pé
TP_CAMISA = 0.40  # o comprimento da camisa
TP_VARETA = 0.42


def tp_base(k, abre):
    """A rotação (Godot) da haste `k`: -Y do nó ao longo da haste, aberta `abre` radianos da vertical."""
    a = R(90.0) + k * TAU / 3
    psi = math.atan2(-math.cos(a), -math.sin(a))
    return Matrix.Rotation(psi, 4, "Y") @ Matrix.Rotation(abre, 4, "X")


def tripode_pistao():
    corpo = O.no("Corpo", (0.0, 0.0, 0.0))
    osso = cor(OSSO, 0.5, gasto="#d8c49a", escala=7.0, sem=1)
    areia = cor("#d9bd8e", 0.55, gasto="#b99a6c", escala=7.0, sem=2)
    ferr = cor(FERRUGEM, 0.55, gasto=FERRUGEM_ESC, escala=8.0, sem=3)
    escuro = cor(QUITINA, 0.7, sem=4)
    # a cápsula de seis lados (as faces viradas para 30°, 90°...: as dos pistões são as de 90°, 210° e 330°)
    perfil = [(0.47, 0.05), (0.55, 0.135), (0.68, 0.178), (0.72, 0.178), (0.86, 0.178), (0.9, 0.165), (1.03, 0.115),
              (1.1, 0.055)]
    rings = [poligono((0.0, y, 0.0), r / math.cos(R(30.0)), 6, fase=R(0.0)) for y, r in perfil]

    def pintor(i, j, co, nrm):
        if i in (0, 7):
            return escuro(co, nrm)
        if i == 1:
            return areia(co, nrm)
        if i in (2, 5):
            return ferr(co, nrm)  # as duas cintas
        if i in (3, 4):
            return osso(co, nrm)
        return areia(co, nrm)

    loft(corpo, rings, PECAS, pintor)
    for k in range(3):
        # a fenda acesa nas faces entre os pistões
        a = R(30.0) + k * TAU / 3
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        c0 = d * 0.181
        chapa(corpo, [c0 + lado * 0.022 + V((0.0, 0.735, 0.0)), c0 - lado * 0.022 + V((0.0, 0.735, 0.0)),
                      c0 - lado * 0.022 + V((0.0, 0.85, 0.0)), c0 + lado * 0.022 + V((0.0, 0.85, 0.0))], luz(AMBAR),
              liso(BRASA_COR, 0.3), d)
        # o ombro: a placa de quitina onde o pistão prende
        a = R(90.0) + k * TAU / 3
        d = V((math.cos(a), 0.0, math.sin(a)))
        lado = V((-d.z, 0.0, d.x))
        c1 = d * 0.205
        prisma(corpo, [c1 + lado * 0.085 + V((0.0, 0.8, 0.0)), c1 - lado * 0.085 + V((0.0, 0.8, 0.0)),
                       c1 - lado * 0.06 + V((0.0, 0.63, 0.0)), c1 + lado * 0.06 + V((0.0, 0.63, 0.0))], 0.04, PECAS,
               cor(FERRUGEM_ESC, 0.6, gasto=QUITINA, escala=8.0, sem=6 + k), osso, chanfro=0.012, n=d)
    # a válvula de cima
    loft(corpo, [poligono((0.0, 1.095, 0.0), 0.04, 6, fase=R(30.0)), poligono((0.0, 1.125, 0.0), 0.03, 6, fase=R(30.0))],
         luz(AMBAR), lambda i, j, co, nrm: (*O.rgb(BRASA_COR), 0.3))
    O.sombrear([corpo], raios=12, dist=0.25, forca=0.35, chao_y=-5.0)
    nos = [corpo]

    # o bulbo: o órgão aceso pendurado embaixo da cápsula
    bulbo = O.no("Bulbo", (0.0, 0.475, 0.0), corpo)
    rings = [poligono((0.0, y, 0.0), r, 6, fase=R(30.0)) for y, r in ((0.48, 0.045), (0.43, 0.08), (0.37, 0.07),
                                                                       (0.325, 0.03))]
    loft(bulbo, rings, luz("#ff8a1a"), lambda i, j, co, nrm: (*O.rgb(BRASA_COR), 0.3))
    nos.append(bulbo)

    abre = math.atan2(TP_PE_R - TP_OMBRO_R, TP_OMBRO_Y)
    comp = math.hypot(TP_PE_R - TP_OMBRO_R, TP_OMBRO_Y)
    camisa = cor(FERRUGEM_ESC, 0.6, gasto=QUITINA, escala=9.0, sem=11)
    for k in range(3):
        a = R(90.0) + k * TAU / 3
        d = V((math.cos(a), 0.0, math.sin(a)))
        ombro = d * TP_OMBRO_R + V((0.0, TP_OMBRO_Y, 0.0))
        rot = tp_base(k, abre)
        # a camisa, no espaço do nó: de (0, 0, 0) a (0, -TP_CAMISA, 0), com a junta no ombro e o colar na ponta
        haste = K.NoBuilder("Haste_%d" % (k + 1), ombro, corpo, rot_godot=rot)
        haste.bm.verts.layers.float_color.new(O.COL)
        perfil_h = [(0.045, 0.05), (0.02, 0.075), (-0.035, 0.075), (-0.06, 0.056), (-TP_CAMISA + 0.05, 0.05),
                    (-TP_CAMISA + 0.045, 0.066), (-TP_CAMISA, 0.066), (-TP_CAMISA - 0.012, 0.04)]
        rings = [poligono((0.0, y, 0.0), r, 6) for y, r in perfil_h]
        loft(haste, rings, PECAS,
             lambda i, j, co, nrm: (osso if i in (5, 6) else escuro if i in (0, 7) else camisa)(co, nrm))
        nos.append(haste)
        # a vareta acesa e o pé de bola: o pivô no pé, a vareta para cima (+Y do nó da haste)
        pe = ombro + rot.to_3x3() @ V((0.0, -comp, 0.0))
        pist = O.no("Pistao_%d" % (k + 1), pe, haste)
        loft(pist, [poligono(pe + V((0.0, y, 0.0)), 0.023, 6) for y in (0.03, TP_VARETA)], luz("#ff8a1a"),
             lambda i, j, co, nrm: (*O.rgb(BRASA_COR), 0.3))
        # os dois anéis de quitina da vareta
        for y in (0.16, 0.29):
            loft(pist, [poligono(pe + V((0.0, y - 0.012, 0.0)), 0.032, 6), poligono(pe + V((0.0, y + 0.012, 0.0)), 0.032, 6)],
                 PECAS, lambda i, j, co, nrm: escuro(co, nrm))
        O.bolha(pist, pe + V((0.0, 0.012, 0.0)), (0.062, 0.05, 0.062), PECAS, cor(OSSO, 0.5, sem=13), sub=1, ruido=0.0)
        nos.append(pist)
    return nos


# ================================================================ a fita-sísmica

FS_N = 10
FS_L = 1.22  # o comprimento de cada laje
FS_VAO = 0.33  # o vão entre duas lajes (a membrana)
FS_H = 0.40
FS_PIVO = 1.5  # o pivô de cada laje, abaixo do meio dela
FS_LARG = [2.9, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 2.9, 2.6, 2.25]


def _fs_laje(no_, c, larg, k):
    """A laje `k` em volta de `c`: o miolo escuro de beira clara, as três telhas de cima com as costuras acesas, a
    quilha acesa embaixo e a fenda em cada ponta."""
    hl, hw = FS_L * 0.5, larg * 0.5
    escura = cor("#40221a", 0.5, gasto="#5c2f20", escala=1.6, sem=20 + k)
    osso = cor("#dcc79c", 0.45, sem=30 + k)
    ferr = cor("#8a4a2c", 0.55, gasto="#6a3622", escala=2.2, sem=40 + k)
    brasa = liso(BRASA_COR, 0.3)
    caixa(no_, c + V((0.0, -0.03, 0.0)), (larg, FS_H - 0.06, FS_L), PECAS, escura,
          cor("#55291c", 0.5, gasto="#3a1c15", escala=1.6, sem=50 + k), chanfro=0.05)
    # as telhas: a do meio mais alta e escura, as de lado cor de ferrugem
    xm = 0.54
    y1 = c.y + FS_H * 0.5
    for x0, x1, alto, pint, z_rec in ((-hw + 0.07, -xm - 0.05, 0.06, ferr, 0.09), (-xm + 0.05, xm - 0.05, 0.1, escura, 0.05),
                                      (xm + 0.05, hw - 0.07, 0.06, ferr, 0.09)):
        yt = y1 - 0.06 + alto
        prisma(no_, [c + V((x0, 0.0, -hl + z_rec)) + V((0.0, yt - c.y, 0.0)), c + V((x0, yt - c.y, hl - z_rec)),
                     c + V((x1, yt - c.y, hl - z_rec)), c + V((x1, yt - c.y, -hl + z_rec))], alto + 0.01, PECAS, pint,
               osso, chanfro=0.03, n=(0.0, 1.0, 0.0))
    # as costuras acesas entre as telhas
    ys = y1 - 0.055
    for sx in (-1.0, 1.0):
        chapa(no_, [c + V((sx * (xm - 0.05), ys - c.y, -hl + 0.12)), c + V((sx * (xm + 0.05), ys - c.y, -hl + 0.12)),
                    c + V((sx * (xm + 0.05), ys - c.y, hl - 0.12)), c + V((sx * (xm - 0.05), ys - c.y, hl - 0.12))],
              luz(LARANJA), brasa, (0.0, 1.0, 0.0))
    # a quilha e a travessa acesas embaixo (aparecem no arco)
    yb = c.y - FS_H * 0.5 - 0.004
    chapa(no_, [c + V((-0.07, yb - c.y, -hl + 0.12)), c + V((0.07, yb - c.y, -hl + 0.12)),
                c + V((0.07, yb - c.y, hl - 0.12)), c + V((-0.07, yb - c.y, hl - 0.12))], luz(LARANJA), brasa,
          (0.0, -1.0, 0.0))
    chapa(no_, [c + V((-hw + 0.2, yb - c.y, -0.05)), c + V((hw - 0.2, yb - c.y, -0.05)),
                c + V((hw - 0.2, yb - c.y, 0.05)), c + V((-hw + 0.2, yb - c.y, 0.05))], luz(LARANJA), brasa,
          (0.0, -1.0, 0.0))
    # a fenda de cada ponta
    for sx in (-1.0, 1.0):
        x = sx * (hw + 0.004)
        chapa(no_, [c + V((x, -0.075, -0.36)), c + V((x, -0.075, 0.36)), c + V((x, 0.005, 0.36)), c + V((x, 0.005, -0.36))],
              luz(LARANJA), brasa, (sx, 0.0, 0.0))


def fita_sismica():
    nos = []
    comp = FS_N * FS_L + (FS_N - 1) * FS_VAO
    y = FS_H * 0.5
    for k in range(FS_N):
        z = -comp * 0.5 + FS_L * 0.5 + k * (FS_L + FS_VAO)
        c = V((0.0, y, z))
        laje = O.no("Placa_%02d" % (k + 1), c - V((0.0, FS_PIVO, 0.0)))
        _fs_laje(laje, c, FS_LARG[k], k)
        if k == 0:
            # a fenda sensorial: a faixa acesa na face da frente, entre a aba de cima e a de baixo
            hl, hw = FS_L * 0.5, FS_LARG[0] * 0.5
            zf = z - hl
            chapa(laje, [(-hw + 0.3, y - 0.085, zf - 0.004), (hw - 0.3, y - 0.085, zf - 0.004),
                         (hw - 0.3, y + 0.03, zf - 0.004), (-hw + 0.3, y + 0.03, zf - 0.004)], luz("#ffb860"),
                  liso("#ffd9a0", 0.3), (0.0, 0.0, -1.0))
            osso = cor("#ecd9ac", 0.45, sem=77)
            escura = cor("#40221a", 0.5, sem=78)
            for ya, alto in ((y + 0.115, 0.085), (y - 0.085, 0.085)):
                prisma(laje, [(-hw + 0.12, ya, zf - 0.1), (-hw + 0.12, ya, zf + 0.06), (hw - 0.12, ya, zf + 0.06),
                              (hw - 0.12, ya, zf - 0.1)], alto, PECAS, escura, osso, chanfro=0.025, n=(0.0, 1.0, 0.0))
        O.sombrear([laje], raios=10, dist=0.5, forca=0.35, chao_y=-5.0)
        nos.append(laje)
    # a membrana de energia entre as lajes: a folha funda e as cordas mais claras
    for k in range(FS_N - 1):
        z = -comp * 0.5 + FS_L + FS_VAO * 0.5 + k * (FS_L + FS_VAO)
        larg = min(FS_LARG[k], FS_LARG[k + 1]) - 0.5
        elo = O.no("Elo_%d" % (k + 1), (0.0, y, z))
        caixa(elo, (0.0, y, z), (larg, 0.05, FS_VAO), luz("#f0600f"), liso("#b8480e", 0.3), chanfro=0.005)
        n_cordas = 7
        for i in range(n_cordas):
            x = -larg * 0.5 + 0.12 + i * (larg - 0.24) / (n_cordas - 1)
            caixa(elo, (x, y, z), (0.08, 0.14, FS_VAO), luz("#ffa030"), liso("#c96a1e", 0.3), chanfro=0.008)
        nos.append(elo)
    return nos


BICHOS = {"monolito_roda": monolito_roda, "prisma_solar": prisma_solar, "tripode_pistao": tripode_pistao,
          "fita_sismica": fita_sismica}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome in (args or list(BICHOS)):
        K.exportar_modelo(nome, BICHOS[nome], SAIDA, cores=True)


main()
