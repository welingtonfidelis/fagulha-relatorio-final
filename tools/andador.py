# O andador pesado (Etapa 4, doc §7, §43 a §45, §57, §59, §60) e o cerco, os dois de seis patas (o F1 e o F2 da
# §56). O andador tem o corpo R1 da §59, escolhido no rascunho 2D da §58 (o chassi à mostra: longarinas, o motor
# pendurado, a cápsula da cabine na frente, a torre do C num mastro e a bateria atrás). O cerco é o tanque F2 da §57
# (o casco de tanque com aríete, a torre baixa com o canhão longo e os morteiros atrás): o torso de robô R3 que ele
# teve na §59 saiu na §60. O desenho é nosso: chapa clara com chanfro e painéis rebaixados, juntas escuras, faixas
# laranja, listras de aviso e luzes azuis, como a base.
#
# O leve (doc §69) é o "modelo leve aracnídeo" da segunda folha que ele mandou: o chassi em três segmentos, seis
# patas de aranha em três partes (fêmur, tíbia e tarso com o espinho), a arma leve embaixo da cabeça e a traseira
# (a porta) afilada, sem propulsores.
#
#   blender -b --factory-startup -P tools/andador.py -- exportar assets/armaduras [andador|cerco|leve]
#   blender -b --factory-startup -P tools/andador.py -- previa /caminho/folha.png [andador|cerco|leve]
#
# Sai um .glb com uma malha por peça, cada uma com a origem na própria junta (o pivô), já na hierarquia em que o
# jogo mexe:
#   Casco                  o corpo (o chassi do andador; o casco de tanque do cerco)
#     Porta                a dobradiça em cima: no andador, a capota da cápsula (abre para a frente); no cerco, a
#                          escotilha de trás (abre para trás); no leve, a traseira inteira (sobe por cima)
#     Torre                gira em volta do anel (no andador, em cima do mastro)
#       Arma_E, Arma_D     o andador: as metralhadoras (sobem e descem)
#         Canos_E, Canos_D os seis canos, que giram no eixo
#       Foguetes_E, _D     as caixas de foguetes
#       Canhao             o cerco: o canhão (sobe e desce em volta do munhão)
#       Arma_D             o cerco: a metralhadora do lado direito (sobe e desce; doc §67); o leve: a arma leve
#         Canos_D          os seis canos dela (no leve, o cano só)
#     Morteiros            o cerco: o caixote dos seis morteiros (levanta em volta da dobradiça de trás)
#     Quadril_XX           gira a pata em volta do eixo vertical (XX: FE, FD, ME, MD, TE, TD: frente/meio/trás,
#                          esquerda/direita)
#       Coxa_XX            a junta do quadril
#         Canela_XX        o joelho
#           Pe_XX          o tornozelo
# Coordenadas da Godot (y para cima, a frente em -Z, a direita em +X). Materiais por nome (o jogo troca pelos dele):
# casco, escuro, laranja, metal, listras, luz_azul, luz_fogo, dentro, borracha, luz_potencia (as luzes que o jogo
# acende com o motor do leve no máximo).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])
TIPO = argv[2] if len(argv) > 2 else "andador"

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    bpy.data.meshes.remove(me)
col = bpy.context.scene.collection
R = math.radians

# Godot (x, y, z) -> Blender (x, -z, y)
G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
MATS = ["casco", "escuro", "laranja", "metal", "listras", "luz_azul", "luz_fogo", "dentro", "borracha", "luz_potencia"]
CASCO, ESCURO, LARANJA, METAL, LISTRAS, AZUL, FOGO, DENTRO, BORRACHA, POTENCIA = range(10)
CORES = {
    "casco": ((0.8, 0.79, 0.75), 0.35, 0.55, 0.0),
    "escuro": ((0.2, 0.2, 0.21), 0.6, 0.45, 0.0),
    "laranja": ((0.92, 0.45, 0.14), 0.25, 0.5, 0.0),
    "metal": ((0.4, 0.4, 0.42), 0.85, 0.3, 0.0),
    "listras": ((0.95, 0.6, 0.1), 0.2, 0.55, 0.0),
    "luz_azul": ((0.35, 0.8, 1.0), 0.0, 0.4, 4.0),
    "luz_fogo": ((1.0, 0.45, 0.15), 0.0, 0.4, 4.0),
    "dentro": ((0.04, 0.05, 0.06), 0.2, 0.9, 0.0),
    "borracha": ((0.08, 0.08, 0.08), 0.0, 0.95, 0.0),
    "luz_potencia": ((1.0, 0.55, 0.15), 0.0, 0.4, 2.0),
}

UP = Vector((0, 1, 0))


def V(x, y, z):
    return Vector((x, y, z))


# ---------------------------------------------------------------- as peças (cada uma, uma malha com o pivô)
class Peca:
    def __init__(self, nome, pivo, pai=None):
        self.nome = nome
        self.pivo = Vector(pivo)
        self.pai = pai
        self.bm = bmesh.new()

    def anexar(self, t):
        me = bpy.data.meshes.new("tmp")
        t.to_mesh(me)
        t.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def mover(self, d):
        """Leva a peça inteira (a malha e o pivô) por `d`."""
        bmesh.ops.translate(self.bm, vec=Vector(d), verts=self.bm.verts)
        self.pivo = self.pivo + Vector(d)


def _mat(t, mat, liso=False):
    for f in t.faces:
        f.material_index = mat
        f.smooth = liso


def _chanfro(t, k, segs=2, angulo=35):
    if k <= 0.0:
        return
    t.normal_update()
    arestas = [e for e in t.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(angulo)]
    if arestas:
        bmesh.ops.bevel(t, geom=arestas, offset=k, offset_type="OFFSET", segments=segs, profile=0.5, affect="EDGES",
                        clamp_overlap=True)


def _paineis(t, borda, area_min, fundo=0.012):
    """Os painéis rebaixados: cada face grande ganha uma moldura e o meio afunda um pouco."""
    t.normal_update()
    fs = [f for f in t.faces if f.calc_area() > area_min]
    if fs:
        bmesh.ops.inset_individual(t, faces=fs, thickness=borda, depth=-fundo, use_even_offset=True)


def _por(t, M):
    bmesh.ops.transform(t, matrix=M, verts=t.verts)


def caixa(p, centro, tam, mat, k=0.03, giro=(0, 0, 0), painel=0.0, area=None):
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector(tam), verts=t.verts)
    _mat(t, mat)
    _chanfro(t, min(k, min(tam) * 0.45))
    if painel > 0.0:
        _paineis(t, painel, area if area else (painel * 5.0) ** 2)
    _por(t, Matrix.Translation(Vector(centro)) @ Euler(giro, "XYZ").to_matrix().to_4x4())
    p.anexar(t)


def casca(p, pontos, mat, k=0.03, painel=0.0, area=None):
    """O casco convexo dos pontos, com as faces planas juntadas, o chanfro e os painéis."""
    t = bmesh.new()
    vs = [t.verts.new(Vector(q)) for q in pontos]
    r = bmesh.ops.convex_hull(t, input=vs, use_existing_faces=False)
    sobra = [g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    if sobra:
        bmesh.ops.delete(t, geom=sobra, context="VERTS")
    bmesh.ops.dissolve_limit(t, angle_limit=R(2), verts=list(t.verts), edges=list(t.edges))
    _mat(t, mat)
    _chanfro(t, k)
    if painel > 0.0:
        _paineis(t, painel, area if area else (painel * 5.0) ** 2)
    p.anexar(t)


def cilindro(p, a, b, r, mat, n=20, k=0.0, r2=None, liso=True):
    a = Vector(a)
    b = Vector(b)
    d = b - a
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=n, radius1=r, radius2=r if r2 is None else r2,
                          depth=d.length)
    _mat(t, mat, liso)
    t.normal_update()
    for f in t.faces:
        if abs(f.normal.z) > 0.95:
            f.smooth = False
    _chanfro(t, k, 2, 50)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    _por(t, Matrix.Translation((a + b) * 0.5) @ rot)
    p.anexar(t)


def esfera(p, c, r, mat, n=16):
    t = bmesh.new()
    bmesh.ops.create_uvsphere(t, u_segments=n, v_segments=max(6, n // 2), radius=r)
    _mat(t, mat, True)
    _por(t, Matrix.Translation(Vector(c)))
    p.anexar(t)


def viga(p, a, b, s0, s1, mat, lado, k=0.03, painel=0.0):
    """Uma viga de `a` a `b` que afina de `s0` para `s1` (largura no eixo `lado`, altura no outro)."""
    a = Vector(a)
    b = Vector(b)
    d = (b - a).normalized()
    l = Vector(lado)
    l = (l - d * l.dot(d)).normalized()
    n = d.cross(l).normalized()
    pts = []
    for q, (w, h) in ((a, s0), (b, s1)):
        for su in (-1, 1):
            for sv in (-1, 1):
                pts.append(q + l * su * w * 0.5 + n * sv * h * 0.5)
    casca(p, pts, mat, k, painel)


def mola(p, a, b, r, voltas, mat):
    """O amortecedor: a haste e as voltas da mola (anéis finos)."""
    a = Vector(a)
    b = Vector(b)
    cilindro(p, a, b, r * 0.35, METAL, 10)
    for i in range(voltas):
        c = a.lerp(b, (i + 0.5) / voltas)
        d = (b - a).normalized() * 0.012
        cilindro(p, c - d, c + d, r, ESCURO, 14)


# ---------------------------------------------------------------- as medidas de cada tipo
# As patas são as da §57 (o F1 e o F2). O andador tem o corpo R1 da §59 (o chassi à mostra). O cerco é o tanque
# F2 da §57 (o R3 da §59, o torso de robô, saiu na §60): o casco é o convexo de quatro "andares" (barriga, quina de
# baixo, quina de cima, teto): x é a meia largura de cada um, y a altura; z dá a frente de cada andar e o fundo.
TIPOS = {
    "andador": dict(
        hull_y=1.55,
        quadril=(0.93, 1.6), patas=(("F", -1.3, 40.0), ("M", 0.0, 0.0), ("T", 1.3, 40.0)),
        joelho=(0.89, 2.25), tornozelo=(1.32, 0.42), grossa=1.0),
    "cerco": dict(
        x=(0.88, 1.02, 1.05, 0.9), y=(0.85, 1.1, 1.7, 1.95), z=(-1.55, -1.85, -1.62, -1.25, 1.85),
        hull_y=1.4, esc_c=(0.0, 1.42, 1.85), esc=(0.8, 0.9),
        quadril=(1.03, 1.45), patas=(("F", -1.25, 45.0), ("M", 0.0, 0.0), ("T", 1.25, 45.0)),
        joelho=(0.95, 2.08), tornozelo=(1.48, 0.42), grossa=1.15),
    # o leve aracnídeo (doc §69): seis patas finas de aranha, o joelho acima do casco e o tarso até o chão
    "leve": dict(
        hull_y=1.3,
        quadril=(0.42, 1.0), patas=(("F", -0.6, 38.0), ("M", 0.0, 0.0), ("T", 0.6, 38.0)),
        joelho=(0.8, 1.95), tornozelo=(1.5, 0.55), grossa=0.55),
}
CFG = TIPOS[TIPO]
G = CFG["grossa"]
HULL_Y = CFG["hull_y"]
if TIPO == "cerco":
    XB, XL, XM, XT = CFG["x"]
    YB, YL, YM, YT = CFG["y"]
    ZFB, ZFL, ZFM, ZFT, ZB = CFG["z"]
    ESC_C = V(*CFG["esc_c"])  # o meio da escotilha, na face de trás
    ESC = CFG["esc"]
    TORRE = V(0, YT + 0.08, -0.25)  # a torre baixa
elif TIPO == "leve":
    TORRE = V(0, 1.7, -0.1)  # a torre do teto, em cima do tórax: a arma leve gira nela os 360° (doc §70)
else:
    TORRE = V(0, 2.25, -0.15)  # a torre do C, desenhada onde era (sobe para o mastro com `TORRE_SOBE`)
TORRE_SOBE = V(0, 0.15, 0.15)


def quadris():
    """Onde ficam os seis quadris: (frente/meio/trás, lado, z)."""
    r = []
    for fr, z, ang in CFG["patas"]:
        for sx, ld in ((-1, "E"), (1, "D")):
            r.append((fr + ld, sx, z, ang))
    return r


def _linha(y0, y1, z0, z1, y):
    """O z da frente inclinada na altura `y`, entre duas quinas."""
    return z0 + (z1 - z0) * (y - y0) / (y1 - y0)


def _perfil(perfil, y):
    """O z de um perfil [(y, z), ...] (de baixo para cima) na altura `y`."""
    for (y0, z0), (y1, z1) in zip(perfil[:-1], perfil[1:]):
        if y <= y1:
            return _linha(y0, y1, z0, z1, y)
    return perfil[-1][1]


def casas_quadris(pc):
    """As casas escuras dos seis quadris, com a tampa laranja e a luzinha azul."""
    qx, qy = CFG["quadril"]
    for s in (-1, 1):
        for _, z, _ in CFG["patas"]:
            cilindro(pc, V(s * qx, qy - 0.3, z), V(s * qx, qy + 0.32, z), 0.25 * G, ESCURO, 24, 0.02)
            cilindro(pc, V(s * qx, qy + 0.32, z), V(s * qx, qy + 0.37, z), 0.17 * G, LARANJA, 20, 0.01)
            caixa(pc, V(s * (qx + 0.24 * G), qy + 0.15, z), V(0.03, 0.05, 0.05), AZUL, 0.005)


# ---------------------------------------------------------------- o R1 (o andador): o chassi à mostra
# Duas longarinas ligam os seis quadris; o motor vai pendurado embaixo delas. Na frente, a cápsula da cabine, com a
# capota de vidro: ela é a porta (a dobradiça em cima, abre para a frente e para cima) e o robô entra pela frente.
# A torre do C num mastro, no meio; atrás, a bateria com as chaminés.
CAPSULA = [(1.0, -1.48), (1.3, -1.74), (1.7, -1.57), (1.95, -1.17)]  # o perfil da cápsula (y, z da frente)
CAPSULA_W = (0.5, 0.62, 0.62, 0.46)  # a meia largura em cada altura
CAPSULA_FIM = -0.3  # o fundo da cápsula (1,3 m por dentro: o robô sentado, doc §46, cabe)
PORTA_R1 = [(1.08, -1.6), (1.3, -1.82), (1.7, -1.65), (1.97, -1.22)]  # o perfil de fora da capota
PORTA_R1_W = (0.42, 0.5, 0.5, 0.38)
DOBRA_R1 = V(0, 1.97, -1.22)  # a dobradiça da capota


def fazer_chassi_r1(pc):
    # as longarinas (com os rebites), os braços da cápsula e as travessas dos quadris do meio e de trás
    for s in (-1, 1):
        caixa(pc, V(s * 0.42, 1.62, (CAPSULA_FIM + 1.62) * 0.5 - 0.02), V(0.16, 0.22, 1.62 - CAPSULA_FIM + 0.04), ESCURO, 0.03)
        for k in range(7):
            z = CAPSULA_FIM + 0.2 + k * 0.3
            cilindro(pc, V(s * 0.5, 1.62, z), V(s * 0.515, 1.62, z), 0.025, METAL, 8)
        caixa(pc, V(s * 0.77, 1.6, -1.3), V(0.36, 0.2, 0.22), ESCURO, 0.03)
    for z in (0.0, 1.3):
        caixa(pc, V(0, 1.6, z), V(1.86, 0.2, 0.22), ESCURO, 0.03)
        caixa(pc, V(0, 1.71, z), V(1.2, 0.03, 0.08), LARANJA, 0.008)
    casas_quadris(pc)
    # a cápsula da cabine
    pts = []
    for s in (-1, 1):
        for (y, z), w in zip(CAPSULA, CAPSULA_W):
            pts += [V(s * w, y, z), V(s * w, y, CAPSULA_FIM)]
    casca(pc, pts, CASCO, 0.05, 0.04, area=0.1)
    # o escuro de dentro, atrás da capota (aparece com ela aberta), e as duas telinhas
    abre = []
    for s in (-1, 1):
        for (y, z), w in zip(PORTA_R1, (0.36, 0.42, 0.42, 0.3)):
            abre += [V(s * w, y + 0.01, z + 0.075), V(s * w, y + 0.01, z + 0.1)]
    casca(pc, abre, DENTRO, 0.004)
    for s in (-1, 1):
        y = 1.6
        caixa(pc, V(s * 0.22, y, _perfil(PORTA_R1, y) + 0.068), V(0.14, 0.1, 0.012), AZUL, 0.003, (0.4, 0, 0))
    for s in (-1, 1):
        # a faixa laranja e a janelinha de lado
        caixa(pc, V(s * 0.625, 1.38, -1.05), V(0.02, 0.07, 1.1), LARANJA, 0.006)
        caixa(pc, V(s * 0.62, 1.62, -0.85), V(0.02, 0.12, 0.3), AZUL, 0.004)
        caixa(pc, V(s * 0.62, 1.62, -0.85), V(0.012, 0.16, 0.34), ESCURO, 0.004)
    # o para-choque embaixo da cápsula, com os faróis, e o esqui da barriga
    caixa(pc, V(0, 0.98, -1.45), V(1.1, 0.16, 0.2), ESCURO, 0.03)
    caixa(pc, V(0, 0.98, -1.552), V(0.42, 0.06, 0.012), LISTRAS, 0.004)
    for s in (-1, 1):
        caixa(pc, V(s * 0.38, 0.98, -1.555), V(0.2, 0.09, 0.02), ESCURO, 0.006)
        caixa(pc, V(s * 0.38, 0.98, -1.567), V(0.16, 0.05, 0.01), AZUL, 0.003)
    caixa(pc, V(0, 0.96, -0.95), V(0.7, 0.06, 0.9), ESCURO, 0.02)
    # o motor pendurado, com as aletas, as alças e os cabos
    caixa(pc, V(0, 1.23, 0.33), V(1.0, 0.44, 1.05), CASCO, 0.05, painel=0.03, area=0.08)
    caixa(pc, V(0, 1.42, 0.33), V(1.02, 0.05, 1.07), LARANJA, 0.01)
    for s in (-1, 1):
        for k in range(7):
            caixa(pc, V(s * 0.52, 1.2, -0.1 + k * 0.145), V(0.05, 0.32, 0.025), METAL, 0.006)
        for z in (-0.1, 0.75):
            caixa(pc, V(s * 0.42, 1.48, z), V(0.06, 0.16, 0.05), METAL, 0.01)
        cilindro(pc, V(s * 0.3, 1.02, -0.15), V(s * 0.3, 1.02, 0.85), 0.045, ESCURO, 10)  # o coletor de baixo
        # os cabos do motor aos quadris do meio e de trás
        cilindro(pc, V(s * 0.5, 1.3, 0.3), V(s * 0.72, 1.45, 0.05), 0.03, ESCURO, 8)
        cilindro(pc, V(s * 0.5, 1.35, 0.7), V(s * 0.75, 1.48, 1.2), 0.03, ESCURO, 8)
        cilindro(pc, V(s * 0.45, 1.15, 0.8), V(s * 0.6, 1.4, 1.25), 0.022, LARANJA, 8)
    # o mastro da torre, com dois pistões, e o anel
    t = TORRE + TORRE_SOBE
    cilindro(pc, V(0, 1.7, t.z), V(0, t.y - 0.06, t.z), 0.22, ESCURO, 24, 0.02)
    cilindro(pc, V(0, 1.95, t.z), V(0, 2.0, t.z), 0.235, LARANJA, 24)
    for s in (-1, 1):
        cilindro(pc, V(s * 0.38, 1.74, t.z + 0.25), V(s * 0.17, t.y - 0.15, t.z + 0.12), 0.04, METAL, 10)
        cilindro(pc, V(s * 0.38, 1.74, t.z + 0.25), V(s * 0.3, 1.95, t.z + 0.2), 0.06, ESCURO, 12)
    cilindro(pc, V(0, t.y - 0.08, t.z), V(0, t.y + 0.02, t.z), 0.56, ESCURO, 32, 0.015)
    # a bateria de trás, com as chaminés e as luzes
    pts = []
    for s in (-1, 1):
        pts += [V(s * 0.55, 1.73, 0.95), V(s * 0.55, 1.73, 1.62), V(s * 0.55, 2.1, 0.95), V(s * 0.55, 2.1, 1.62),
                V(s * 0.45, 2.22, 1.05), V(s * 0.45, 2.22, 1.55)]
    casca(pc, pts, CASCO, 0.03, 0.035, area=0.06)
    caixa(pc, V(0, 2.16, 1.63), V(0.94, 0.05, 0.03), LISTRAS, 0.006)
    for s in (-1, 1):
        cilindro(pc, V(s * 0.3, 2.2, 1.38), V(s * 0.3, 2.62, 1.38), 0.07, METAL, 16, 0.01)
        cilindro(pc, V(s * 0.3, 2.62, 1.38), V(s * 0.3, 2.66, 1.38), 0.085, ESCURO, 16, 0.008)
        cilindro(pc, V(s * 0.3, 2.64, 1.38), V(s * 0.3, 2.665, 1.38), 0.055, FOGO, 14)
        caixa(pc, V(s * 0.3, 2.4, 1.47), V(0.18, 0.3, 0.03), ESCURO, 0.01)  # o escudo de calor
        caixa(pc, V(s * 0.4, 1.92, 1.628), V(0.14, 0.06, 0.02), FOGO, 0.005)
    caixa(pc, V(0, 1.45, 1.66), V(1.0, 0.14, 0.12), ESCURO, 0.03)  # o para-choque de trás
    caixa(pc, V(0, 1.45, 1.722), V(0.96, 0.05, 0.02), LISTRAS, 0.006)


def fazer_porta_r1(pp):
    """A capota da frente: chapa clara com o vidro azul grande; a dobradiça em cima."""
    pts = []
    for s in (-1, 1):
        for (y, z), w in zip(PORTA_R1, PORTA_R1_W):
            pts += [V(s * w, y, z), V(s * w, y + 0.012, z + 0.06)]
    casca(pp, pts, CASCO, 0.02)
    vidro = []
    for s in (-1, 1):
        for y, w in ((1.36, 0.4), (1.7, 0.4), (1.88, 0.3)):
            z = _perfil(PORTA_R1, y)
            vidro += [V(s * w, y, z - 0.012), V(s * w, y, z + 0.01)]
    casca(pp, vidro, AZUL, 0.006)
    y = 1.14
    caixa(pp, V(0, y, _perfil(PORTA_R1, y) - 0.012), V(0.78, 0.06, 0.03), LISTRAS, 0.008, (-0.785, 0, 0))
    y = 1.25
    z = _perfil(PORTA_R1, y)
    cilindro(pp, V(-0.16, y, z - 0.04), V(0.16, y, z - 0.04), 0.016, METAL, 8)  # a alça
    for s in (-1, 1):
        cilindro(pp, V(s * 0.14, y, z - 0.045), V(s * 0.14, y, z + 0.01), 0.018, METAL, 8)
    d = DOBRA_R1
    cilindro(pp, d + V(-0.34, 0, 0), d + V(0.34, 0, 0), 0.035, ESCURO, 12, 0.006)


# ---------------------------------------------------------------- o cerco: o tanque F2 (§57; de volta na §60)
# O casco de tanque com o aríete na frente e a escotilha atrás, a torre baixa com o canhão longo (sobe e desce no
# munhão) e o caixote dos seis morteiros no teto de trás (levanta ancorado).
CANHAO_P = TORRE + V(0, 0.27, -0.78)  # o munhão do canhão (sobe e desce em volta dele)
MORT_P = V(0, YT + 0.06, 1.62) if TIPO == "cerco" else None  # a dobradiça dos morteiros (levantam em volta dela)
METRALHA_P = TORRE + V(0.82, 0.36, -0.37)  # o cerco: o pivô da metralhadora, no lado direito da torre (doc §67)


def fazer_casco(pc):
    """O casco de tanque do cerco (o F2 da §57)."""
    pts = []
    for s in (-1, 1):
        pts += [V(s * XB, YB, ZFB), V(s * XB, YB, ZB),
                V(s * XL, YL, ZFL), V(s * XL, YL, ZB),
                V(s * XM, YM, ZFM), V(s * XM, YM, ZB),
                V(s * XT, YT, ZFT), V(s * XT, YT, ZB)]
    casca(pc, pts, CASCO, 0.035, 0.045, area=0.12)
    # a barriga escura
    z0, z1 = ZFB + 0.12, ZB - 0.15
    caixa(pc, V(0, YB - 0.05, (z0 + z1) * 0.5), V(XB * 1.67, 0.1, z1 - z0), ESCURO, 0.03)
    fazer_ariete(pc)
    zs = sorted(z for _, z, _ in CFG["patas"])
    for s in (-1, 1):
        # as saias de lado, entre os quadris, com a faixa laranja e os rebites
        yc = (YL + YM) * 0.5 + 0.01
        for a, b in zip(zs[:-1], zs[1:]):
            z0, z1 = a + 0.28 * G, b - 0.28 * G
            zc, lz = (z0 + z1) * 0.5, z1 - z0
            caixa(pc, V(s * (XM + 0.035), yc, zc), V(0.07, YM - YL + 0.02, lz), CASCO, 0.02, (0, 0, s * 0.06), 0.035, 0.05)
            caixa(pc, V(s * (XM + 0.025), YL + 0.06, zc), V(0.08, 0.07, lz + 0.01), LARANJA, 0.015, (0, 0, s * 0.06))
            n = max(2, int(lz / 0.3))
            for i in range(n):
                z = z0 + 0.1 + (lz - 0.2) * i / (n - 1)
                for y in (YM - 0.04, YL + 0.15):
                    x0 = XM + 0.055 + (yc - y) * 0.06
                    cilindro(pc, V(s * x0, y, z), V(s * (x0 + 0.03), y, z), 0.018, METAL, 8)
        # os faróis no peito
        yf = (YL + YM) * 0.5 + 0.07
        zf = _linha(YL, YM, ZFL, ZFM, yf) - 0.035
        inc = math.atan2(ZFM - ZFL, YM - YL)
        caixa(pc, V(s * 0.6, yf, zf), V(0.26, 0.16, 0.1), ESCURO, 0.025, (inc, 0, 0))
        caixa(pc, V(s * 0.6, yf + 0.017, zf - 0.047), V(0.19, 0.085, 0.02), AZUL, 0.006, (inc, 0, 0))
        # as casas dos quadris
        qx, qy = CFG["quadril"]
        for z in zs:
            cilindro(pc, V(s * qx, qy - 0.3, z), V(s * qx, qy + 0.32, z), 0.25 * G, ESCURO, 24, 0.02)
            cilindro(pc, V(s * qx, qy + 0.32, z), V(s * qx, qy + 0.37, z), 0.17 * G, LARANJA, 20, 0.01)
            caixa(pc, V(s * (qx + 0.24 * G), qy + 0.15, z), V(0.03, 0.05, 0.05), AZUL, 0.005)
        # as luzes de trás
        caixa(pc, V(s * 0.72, YM + 0.13, ZB + 0.008), V(0.12, 0.06, 0.02), FOGO, 0.005)
    # o anel da torre
    cilindro(pc, V(0, YT - 0.03, TORRE.z), V(0, YT + 0.1, TORRE.z), 0.6, ESCURO, 32, 0.015)
    # o berço dos morteiros no teto de trás e as dobradiças
    caixa(pc, V(0, YT + 0.02, 1.22), V(1.02, 0.04, 0.84), ESCURO, 0.01)
    for s in (-1, 1):
        caixa(pc, V(s * 0.5, YT + 0.09, MORT_P.z), V(0.08, 0.16, 0.16), ESCURO, 0.02)
        caixa(pc, V(s * 0.56, YT + 0.04, 1.2), V(0.04, 0.06, 0.7), LISTRAS, 0.006)
    # a moldura da escotilha, o escuro de dentro, a luz
    c = ESC_C
    w, h = ESC
    caixa(pc, c + V(0, h * 0.5 + 0.04, 0.015), V(w + 0.16, 0.08, 0.04), LISTRAS, 0.01)
    caixa(pc, c + V(0, -h * 0.5 - 0.04, 0.015), V(w + 0.16, 0.08, 0.04), LISTRAS, 0.01)
    for s in (-1, 1):
        caixa(pc, c + V(s * (w * 0.5 + 0.04), 0, 0.015), V(0.08, h, 0.04), LISTRAS, 0.01)
    caixa(pc, c + V(0, 0, 0.004), V(w, h, 0.02), DENTRO, 0.004)
    caixa(pc, c + V(0, h * 0.45, 0.016), V(w * 0.7, 0.02, 0.01), AZUL, 0.003)
    # lá dentro: o encosto do berço (onde o robô encaixa) e as duas telinhas dos lados
    caixa(pc, c + V(0, -h * 0.05, 0.018), V(w * 0.46, h * 0.62, 0.012), ESCURO, 0.006)
    caixa(pc, c + V(0, -h * 0.05, 0.026), V(w * 0.3, h * 0.46, 0.008), DENTRO, 0.004)
    for s in (-1, 1):
        caixa(pc, c + V(s * w * 0.36, h * 0.18, 0.016), V(0.08, 0.12, 0.01), ESCURO, 0.004)
        caixa(pc, c + V(s * w * 0.36, h * 0.19, 0.022), V(0.06, 0.07, 0.006), AZUL, 0.002)
        caixa(pc, c + V(s * w * 0.36, h * 0.07, 0.022), V(0.06, 0.02, 0.006), FOGO, 0.002)
    # (sem escada embaixo da escotilha: o andador se agacha para o robô entrar e sair, doc §52)


def fazer_ariete(pc):
    """A frente do cerco: um aríete escuro em cunha embaixo do peito, com a faixa de aviso na ponta."""
    pts = []
    for s in (-1, 1):
        pts += [V(s * (XB + 0.04), YB + 0.02, ZFB + 0.2), V(s * (XL - 0.02), YL + 0.16, ZFL + 0.14),
                V(s * 0.8, YB + 0.1, ZFL - 0.3), V(s * 0.86, YL + 0.02, ZFL - 0.28)]
    casca(pc, pts, ESCURO, 0.03)
    caixa(pc, V(0, (YB + YL) * 0.5 + 0.06, ZFL - 0.31), V(1.5, 0.07, 0.03), LISTRAS, 0.008)
    for s in (-0.5, 0.0, 0.5):  # três dentes de empurrar
        casca(pc, [V(s - 0.08, YB + 0.12, ZFL - 0.29), V(s + 0.08, YB + 0.12, ZFL - 0.29),
                   V(s - 0.08, YB + 0.26, ZFL - 0.3), V(s + 0.08, YB + 0.26, ZFL - 0.3),
                   V(s, YB + 0.19, ZFL - 0.46)], METAL, 0.01)


def fazer_porta(pp):
    c = ESC_C + V(0, 0, 0.05)
    w, h = ESC
    caixa(pp, c, V(w + 0.02, h + 0.02, 0.06), CASCO, 0.02, painel=0.04, area=0.2)
    caixa(pp, c + V(0, -h * 0.5 + 0.06, 0.004), V(w + 0.02, 0.08, 0.064), LISTRAS, 0.01)
    caixa(pp, c + V(0, h * 0.28, 0.026), V(0.3, 0.1, 0.02), AZUL, 0.006)  # a janelinha
    cilindro(pp, c + V(-0.12, -h * 0.15, 0.04), c + V(0.12, -h * 0.15, 0.04), 0.018, METAL, 8)  # a alça
    for s in (-1, 1):
        cilindro(pp, c + V(s * 0.12, -h * 0.15, 0.03), c + V(s * 0.12, -h * 0.15, 0.045), 0.02, METAL, 8)
    cilindro(pp, V(-w * 0.45, c.y + h * 0.5 + 0.04, c.z), V(w * 0.45, c.y + h * 0.5 + 0.04, c.z), 0.035, ESCURO, 12, 0.006)


def fazer_torre_cerco(pt):
    y0, tz = TORRE.y, TORRE.z
    pts = []
    for s in (-1, 1):
        pts += [V(s * 0.62, y0, tz - 0.6), V(s * 0.62, y0, tz + 0.75), V(s * 0.48, y0, tz + 0.9),
                V(s * 0.55, y0 + 0.2, tz - 0.86),
                V(s * 0.6, y0 + 0.38, tz - 0.64), V(s * 0.6, y0 + 0.38, tz + 0.78), V(s * 0.46, y0 + 0.38, tz + 0.92),
                V(s * 0.45, y0 + 0.55, tz - 0.4), V(s * 0.45, y0 + 0.55, tz + 0.7)]
    casca(pt, pts, CASCO, 0.03, 0.035, area=0.08)
    for s in (-1, 1):
        # os blocos de visão, com a luz azul, nos dois lados do canhão
        caixa(pt, V(s * 0.34, y0 + 0.47, tz - 0.52), V(0.18, 0.1, 0.12), ESCURO, 0.02, (0.6, 0, 0))
        caixa(pt, V(s * 0.34, y0 + 0.47, tz - 0.585), V(0.13, 0.05, 0.02), AZUL, 0.004, (0.6, 0, 0))
        # a faixa laranja e os lança-fumaça
        caixa(pt, V(s * 0.615, y0 + 0.22, tz + 0.05), V(0.03, 0.07, 1.1), LARANJA, 0.01, (0, 0, -s * 0.05))
        for k in range(3):
            base = V(s * 0.45, y0 + 0.5, tz - 0.1 + k * 0.1)
            cilindro(pt, base, base + V(s * 0.07, 0.08, -0.06), 0.028, METAL, 10, 0.004)
    # a escotilha de cima, o olho e a antena
    cilindro(pt, V(0.2, y0 + 0.54, tz + 0.25), V(0.2, y0 + 0.59, tz + 0.25), 0.17, CASCO, 24, 0.012)
    cilindro(pt, V(0.2, y0 + 0.59, tz + 0.25), V(0.2, y0 + 0.6, tz + 0.25), 0.11, ESCURO, 20)
    caixa(pt, V(-0.24, y0 + 0.63, tz - 0.05), V(0.24, 0.16, 0.24), ESCURO, 0.03)
    cilindro(pt, V(-0.24, y0 + 0.63, tz - 0.17), V(-0.24, y0 + 0.63, tz - 0.2), 0.055, METAL, 16, 0.005)
    cilindro(pt, V(-0.24, y0 + 0.63, tz - 0.195), V(-0.24, y0 + 0.63, tz - 0.21), 0.04, AZUL, 16)
    cilindro(pt, V(0.36, y0 + 0.54, tz + 0.6), V(0.36, y0 + 0.62, tz + 0.6), 0.045, ESCURO, 12, 0.006)
    cilindro(pt, V(0.36, y0 + 0.62, tz + 0.6), V(0.38, y0 + 1.1, tz + 0.66), 0.012, METAL, 8)
    esfera(pt, V(0.38, y0 + 1.11, tz + 0.66), 0.025, FOGO, 10)
    # o baú de trás
    caixa(pt, V(0, y0 + 0.24, tz + 0.95), V(0.76, 0.28, 0.2), ESCURO, 0.03, painel=0.025, area=0.05)


def fazer_canhao(pc):
    c = CANHAO_P
    # o mantelete (a blindagem que sobe e desce com o cano), a camisa, o evacuador e o freio de boca
    caixa(pc, c + V(0, 0, -0.06), V(0.5, 0.38, 0.32), ESCURO, 0.04, painel=0.02, area=0.04)
    cilindro(pc, c + V(-0.27, 0, 0), c + V(0.27, 0, 0), 0.1, METAL, 16, 0.01)
    cilindro(pc, c + V(0, 0, -0.2), c + V(0, 0, -0.62), 0.14, ESCURO, 24, 0.012)
    cilindro(pc, c + V(0, 0, -0.62), c + V(0, 0, -1.95), 0.075, METAL, 20, 0.006)
    cilindro(pc, c + V(0, 0, -1.0), c + V(0, 0, -1.22), 0.105, ESCURO, 20, 0.012)
    cilindro(pc, c + V(0, 0, -1.4), c + V(0, 0, -1.44), 0.085, LARANJA, 20)
    caixa(pc, c + V(0, 0, -2.04), V(0.26, 0.2, 0.22), ESCURO, 0.03)
    for s in (-1, 1):
        for k in range(3):
            caixa(pc, c + V(s * 0.131, 0, -1.97 - k * 0.06), V(0.01, 0.13, 0.03), DENTRO, 0.002)
    cilindro(pc, c + V(0, 0, -2.15), c + V(0, 0, -2.16), 0.06, DENTRO, 16)
    # o cabo de cima, da torre para o cano
    cilindro(pc, c + V(0, 0.19, -0.1), c + V(0, 0.12, -0.6), 0.02, ESCURO, 8)


def fazer_morteiros(pm):
    """Seis tubos num caixote deitado no teto de trás, a boca para a frente; ancorado, levanta em volta da
    dobradiça de trás e fica de boca para cima."""
    p = MORT_P
    z0, z1 = p.z - 0.8, p.z  # o caixote, da frente até a dobradiça
    y0, y1 = p.y, p.y + 0.34
    caixa(pm, V(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), V(0.98, y1 - y0, z1 - z0), CASCO, 0.03, painel=0.03, area=0.06)
    for s in (-1, 1):
        caixa(pm, V(s * 0.495, (y0 + y1) * 0.5, (z0 + z1) * 0.5), V(0.02, 0.08, z1 - z0 - 0.12), LISTRAS, 0.005)
    caixa(pm, V(0, y0 + 0.02, z1 - 0.02), V(0.9, 0.06, 0.06), ESCURO, 0.01)
    cilindro(pm, V(-0.44, y0, z1), V(0.44, y0, z1), 0.05, ESCURO, 14, 0.008)
    for i in range(3):
        for k in range(2):
            o = V((i - 1) * 0.3, y0 + 0.09 + k * 0.16, 0)
            cilindro(pm, o + V(0, 0, z0 - 0.06), o + V(0, 0, z0 + 0.02), 0.075, ESCURO, 16, 0.006)
            cilindro(pm, o + V(0, 0, z0 - 0.061), o + V(0, 0, z0 - 0.05), 0.058, DENTRO, 14)
            cilindro(pm, o + V(0, 0, z0 - 0.04), o + V(0, 0, z0 - 0.02), 0.079, LARANJA, 16)


# ---------------------------------------------------------------- as patas
def pata(sx, zq, ang):
    """As quatro peças de uma pata e os pivôs: o quadril (gira em volta do eixo vertical), a coxa, a canela e o pé.
    A pata abre `ang` graus para a frente (zq < 0) ou para trás (zq > 0) a partir do lado."""
    qx, qy = CFG["quadril"]
    rk, yk = CFG["joelho"]
    ra, ya = CFG["tornozelo"]
    t = R(ang)
    d = Vector((sx * math.cos(t), 0, math.copysign(math.sin(t), zq) if zq != 0.0 else 0.0)).normalized()
    H = V(sx * qx, qy, zq)
    K = V(H.x + d.x * rk, yk, H.z + d.z * rk)
    # o tornozelo no mesmo plano do quadril e do joelho (o jogo dobra a pata nesse plano)
    A = V(H.x + d.x * ra, ya, H.z + d.z * ra)
    lado = Vector((d.z, 0, -d.x))  # o eixo das juntas
    J = H + d * 0.3
    return H, J, K, A, d, lado


def fazer_quadril(pq, sx, zq, ang):
    H, J, K, A, d, lado = pata(sx, zq, ang)
    viga(pq, H, J + d * 0.02, (0.3 * G, 0.32 * G), (0.26 * G, 0.3 * G), ESCURO, lado, 0.03)
    cilindro(pq, J - lado * 0.19 * G, J + lado * 0.19 * G, 0.14 * G, ESCURO, 24, 0.015)
    cilindro(pq, J - lado * 0.21 * G, J + lado * 0.21 * G, 0.08 * G, LARANJA, 18, 0.008)


def _cima(a, b, lado):
    n = (b - a).normalized().cross(lado).normalized()
    return n if n.y > 0 else -n


def fazer_coxa(pc, sx, zq, ang):
    H, J, K, A, d, lado = pata(sx, zq, ang)
    u = (K - J).normalized()
    n = _cima(J, K, lado)
    viga(pc, J + u * 0.05, K - u * 0.04, (0.26 * G, 0.36 * G), (0.22 * G, 0.28 * G), CASCO, lado, 0.03, 0.025)
    viga(pc, J.lerp(K, 0.42), J.lerp(K, 0.58), (0.27 * G, 0.35 * G), (0.25 * G, 0.32 * G), LARANJA, lado, 0.012)
    viga(pc, J.lerp(K, 0.12) + n * 0.17 * G, J.lerp(K, 0.82) + n * 0.14 * G, (0.28 * G, 0.05), (0.24 * G, 0.05), CASCO, lado, 0.015)
    # o pistão embaixo
    p0 = J + u * 0.1 - n * 0.2 * G
    p1 = J.lerp(K, 0.78) - n * 0.17 * G
    cilindro(pc, p0, p0.lerp(p1, 0.6), 0.055 * G, ESCURO, 14, 0.008)
    cilindro(pc, p0.lerp(p1, 0.55), p1, 0.03 * G, METAL, 10)
    esfera(pc, p0, 0.05 * G, METAL, 10)
    esfera(pc, p1, 0.045 * G, METAL, 10)
    cilindro(pc, p0, J + u * 0.05 - n * 0.08, 0.025, ESCURO, 8)


def fazer_canela(pc, sx, zq, ang):
    H, J, K, A, d, lado = pata(sx, zq, ang)
    u = (A - K).normalized()
    fora = (d - u * d.dot(u)).normalized()  # o lado de fora da canela, no plano da pata
    cilindro(pc, K - lado * 0.17 * G, K + lado * 0.17 * G, 0.17 * G, ESCURO, 28, 0.02)
    cilindro(pc, K - lado * 0.19 * G, K + lado * 0.19 * G, 0.1 * G, LARANJA, 20, 0.01)
    viga(pc, K + u * 0.08, A - u * 0.05, (0.28 * G, 0.34 * G), (0.2 * G, 0.24 * G), CASCO, lado, 0.03, 0.025)
    viga(pc, K.lerp(A, 0.3), K.lerp(A, 0.42), (0.29 * G, 0.35 * G), (0.27 * G, 0.33 * G), LARANJA, lado, 0.012)
    viga(pc, K.lerp(A, 0.12) + fora * 0.18 * G, K.lerp(A, 0.6) + fora * 0.14 * G, (0.3 * G, 0.05), (0.24 * G, 0.05), CASCO, lado, 0.015)
    mola(pc, K.lerp(A, 0.66) - fora * 0.16 * G, A + u * 0.04 - fora * 0.12 * G, 0.05 * G, 5, ESCURO)
    cilindro(pc, K.lerp(A, 0.2) - fora * 0.15 * G, K.lerp(A, 0.62) - fora * 0.15 * G, 0.02, ESCURO, 8)  # o cabo


def fazer_pe(pp, sx, zq, ang):
    H, J, K, A, d, lado = pata(sx, zq, ang)
    chao = V(A.x, 0.0, A.z)
    esfera(pp, A, 0.11 * G, ESCURO, 18)
    cilindro(pp, A, chao + V(0, 0.2, 0), 0.075 * G, METAL, 14)
    cilindro(pp, chao + V(0, 0.18, 0), chao + V(0, 0.23, 0), 0.2 * G, ESCURO, 24, 0.012)
    cilindro(pp, chao + V(0, 0.03, 0), chao + V(0, 0.18, 0), 0.27 * G, BORRACHA, 28, 0.03)
    # as três garras, abertas para fora (as do cerco, mais compridas, cravam no chão ancorado)
    comp = 0.46 if TIPO == "andador" else 0.56
    for ang_g in (-50, 0, 50):
        g = Matrix.Rotation(R(ang_g), 3, "Y") @ d
        pp_ = Vector((g.z, 0, -g.x))
        b = chao + g * 0.2 * G
        t = chao + g * comp * G
        pts = [b + pp_ * 0.075 + V(0, 0.03, 0), b - pp_ * 0.075 + V(0, 0.03, 0),
               b + pp_ * 0.06 + V(0, 0.17, 0), b - pp_ * 0.06 + V(0, 0.17, 0),
               t + pp_ * 0.02 + V(0, 0.01, 0), t - pp_ * 0.02 + V(0, 0.01, 0), t + V(0, 0.06, 0)]
        casca(pp, pts, METAL, 0.012)
        pts2 = [t + pp_ * 0.024 + V(0, 0.005, 0), t - pp_ * 0.024 + V(0, 0.005, 0), t + V(0, 0.065, 0),
                t + g * 0.06 + V(0, 0.005, 0)]
        casca(pp, pts2, LARANJA, 0.006)


# ---------------------------------------------------------------- a torre do andador (as armas do C)


def fazer_torre(pt):
    pts = []
    for s in (-1, 1):
        pts += [V(s * 0.66, 2.27, -0.62), V(s * 0.66, 2.27, 0.5), V(s * 0.5, 2.27, 0.68),
                V(s * 0.5, 2.42, -0.98),
                V(s * 0.68, 2.6, -0.7), V(s * 0.68, 2.6, 0.55), V(s * 0.52, 2.6, 0.72),
                V(s * 0.5, 2.86, -0.55), V(s * 0.5, 2.86, 0.5)]
    casca(pt, pts, CASCO, 0.03, 0.035, area=0.08)
    # a viseira, na face inclinada da frente
    tilt = 0.77
    n = V(0, math.sin(tilt), -math.cos(tilt))
    mid = V(0, 2.64, -0.765)
    caixa(pt, mid + n * 0.006, V(0.72, 0.14, 0.02), ESCURO, 0.006, (tilt, 0, 0))
    caixa(pt, mid + n * 0.016, V(0.62, 0.07, 0.02), AZUL, 0.004, (tilt, 0, 0))
    # o escudo entre as armas
    caixa(pt, V(0, 2.47, -0.98), V(0.34, 0.3, 0.22), ESCURO, 0.03)
    # o olho de cima
    caixa(pt, V(-0.28, 2.95, -0.3), V(0.26, 0.17, 0.26), ESCURO, 0.03)
    cilindro(pt, V(-0.28, 2.95, -0.43), V(-0.28, 2.95, -0.46), 0.06, METAL, 16, 0.005)
    cilindro(pt, V(-0.28, 2.95, -0.455), V(-0.28, 2.95, -0.47), 0.042, AZUL, 16)
    # a escotilha de cima e a alça
    cilindro(pt, V(0.18, 2.85, 0.12), V(0.18, 2.9, 0.12), 0.18, CASCO, 24, 0.012)
    cilindro(pt, V(0.18, 2.9, 0.12), V(0.18, 2.91, 0.12), 0.12, ESCURO, 20)
    cilindro(pt, V(0.08, 2.93, 0.12), V(0.28, 2.93, 0.12), 0.012, METAL, 8)
    # a antena
    cilindro(pt, V(0.38, 2.85, 0.38), V(0.38, 2.93, 0.38), 0.045, ESCURO, 12, 0.006)
    cilindro(pt, V(0.38, 2.93, 0.38), V(0.4, 3.4, 0.43), 0.012, METAL, 8)
    esfera(pt, V(0.4, 3.41, 0.43), 0.025, FOGO, 10)
    # a faixa laranja dos lados e o baú de trás
    for s in (-1, 1):
        caixa(pt, V(s * 0.675, 2.46, -0.07), V(0.03, 0.07, 1.0), LARANJA, 0.01, (0, 0, -s * 0.06))
        # os lança-fumaça, três de cada lado
        for k in range(3):
            base = V(s * 0.5, 2.8, -0.42 + k * 0.1)
            cilindro(pt, base, base + V(s * 0.07, 0.08, -0.06), 0.028, METAL, 10, 0.004)
        # o braço das caixas de foguetes
        caixa(pt, V(s * 0.72, 2.56, -0.15), V(0.16, 0.14, 0.32), ESCURO, 0.025)
    caixa(pt, V(0, 2.5, 0.78), V(0.82, 0.32, 0.26), ESCURO, 0.03, painel=0.025, area=0.05)
    for x in (-0.25, 0.25):
        caixa(pt, V(x, 2.5, 0.785), V(0.05, 0.34, 0.27), METAL, 0.008)


def fazer_arma(pa, s, c=None):
    """O corpo da metralhadora de seis canos em volta do pivô `c` (no andador, V(s * 0.3, 2.5, -0.9)); `s` diz o
    lado de fora, onde fica a caixa da fita."""
    c = V(s * 0.3, 2.5, -0.9) if c is None else c
    cilindro(pa, c + V(0, 0, 0.12), c + V(0, 0, -0.16), 0.15, ESCURO, 24, 0.015)
    cilindro(pa, c + V(0, 0, -0.09), c + V(0, 0, -0.13), 0.158, LARANJA, 24)
    caixa(pa, c + V(s * 0.17, -0.04, 0.02), V(0.12, 0.18, 0.28), METAL, 0.02)
    cilindro(pa, c + V(0, 0, -0.16), c + V(0, 0, -0.18), 0.11, METAL, 20)


def fazer_canos(pc, s, c=None):
    """Os seis canos, a partir do pivô `c` deles (no andador, V(s * 0.3, 2.5, -1.07)), girando no eixo z."""
    c = V(s * 0.3, 2.5, -1.07) if c is None else c
    for i in range(6):
        a = R(60 * i)
        o = c + V(math.cos(a) * 0.085, math.sin(a) * 0.085, 0)
        cilindro(pc, o, o + V(0, 0, -0.55), 0.028, METAL, 10)
    cilindro(pc, c, c + V(0, 0, -0.53), 0.03, ESCURO, 10)
    for z in (-0.15, -0.43):
        cilindro(pc, c + V(0, 0, z), c + V(0, 0, z - 0.04), 0.125, ESCURO, 20, 0.006)
    cilindro(pc, c + V(0, 0, -0.51), c + V(0, 0, -0.56), 0.12, ESCURO, 20, 0.006)


def fazer_suporte_metralha(pt, c):
    """O cerco (doc §67): o suporte da metralhadora no lado direito da torre, com o munhão em que ela sobe e desce
    e a caixa da fita encostada atrás."""
    caixa(pt, V(0.6, c.y, c.z + 0.02), V(0.08, 0.26, 0.34), ESCURO, 0.02)
    cilindro(pt, V(0.56, c.y, c.z), V(0.66, c.y, c.z), 0.075, METAL, 16, 0.008)
    caixa(pt, V(0.7, c.y - 0.1, c.z + 0.36), V(0.16, 0.2, 0.32), METAL, 0.02, painel=0.015, area=0.02)
    caixa(pt, V(0.7, c.y - 0.1, c.z + 0.36), V(0.165, 0.04, 0.33), LARANJA, 0.01)


def fazer_foguetes(pf, s):
    x = s * 0.9
    caixa(pf, V(x, 2.62, -0.2), V(0.4, 0.56, 0.72), CASCO, 0.03, painel=0.03, area=0.06)
    caixa(pf, V(x, 2.915, -0.2), V(0.42, 0.04, 0.74), ESCURO, 0.012)
    caixa(pf, V(x + s * 0.205, 2.42, -0.15), V(0.02, 0.1, 0.5), LISTRAS, 0.006)
    caixa(pf, V(x, 2.62, 0.17), V(0.34, 0.5, 0.03), METAL, 0.008)
    for i in range(3):
        for j in range(2):
            c = V(x + (j - 0.5) * 0.16, 2.62 + (i - 1) * 0.16, -0.56)
            cilindro(pf, c + V(0, 0, 0.0), c + V(0, 0, -0.025), 0.064, ESCURO, 16, 0.004)
            cilindro(pf, c + V(0, 0, -0.024), c + V(0, 0, -0.03), 0.05, DENTRO, 14)
            cilindro(pf, c + V(0, 0, -0.01), c + V(0, 0, -0.085), 0.038, LARANJA, 12, r2=0.0)



# ---------------------------------------------------------------- o leve aracnídeo (doc §69)
# A segunda folha dele: o chassi ultracompacto em três segmentos com as juntas escuras entre eles (a cabeça com a cara
# na moldura laranja e o olho do sensor; o tórax com a torre da arma leve no teto, que gira os 360° (doc §70); a
# traseira afilada, sem propulsores, com a antena), em cima de seis patas de aranha. Cada pata tem três partes, como a de um inseto: o fêmur sobe até o
# joelho alto, a tíbia desce e o tarso termina num espinho laranja no chão. A traseira é a porta: sobe por cima, e o
# robô entra por trás. As luzes da potência (`luz_potencia`: as faixas dos lados e os joelhos) o jogo acende com o
# motor no máximo.
LEVE_SECAO = ((0.3, 0.95), (0.52, 1.1), (0.52, 1.5), (0.3, 1.68))  # (meia largura, altura) de cada quina, de baixo para cima
LEVE_Y = 1.3  # o meio da seção: a cabeça e a traseira afinam em volta dele
LEVE_DOBRA = V(0, 1.69, 0.48)  # a dobradiça da traseira (a porta), em cima, na frente dela
LEVE_ARMA = V(0, 1.97, -0.1)  # o munhão da arma leve, no garfo da torre do teto (alto: o cano passa por cima de tudo)
LEVE_CANO = V(0, 1.97, -0.32)  # o pivô do cano (a boca fica 0,58 m à frente)
LEVE_TARSO = 0.22  # o espinho fica isto além do tornozelo, para fora, no chão


def _secao(z, k=1.0, dy=0.0):
    """Os oito pontos da seção do leve em `z`, encolhida `k` em volta do meio e erguida `dy`."""
    pts = []
    for x, y in LEVE_SECAO:
        for s in (-1, 1):
            pts.append(V(s * x * k, LEVE_Y + (y - LEVE_Y) * k + dy, z))
    return pts


def fazer_casco_leve(pc):
    # a cabeça, afinando para a cara
    casca(pc, _secao(-0.62) + _secao(-1.0, 0.9) + _secao(-1.2, 0.64, -0.03), CASCO, 0.025, 0.025, area=0.03)
    # a cara: a moldura laranja, o visor escuro e o olho do sensor embaixo
    casca(pc, _secao(-1.15, 0.72, -0.025) + _secao(-1.212, 0.62, -0.03), LARANJA, 0.012)
    casca(pc, _secao(-1.205, 0.5, -0.01) + _secao(-1.22, 0.47, -0.01), ESCURO, 0.008)
    cilindro(pc, V(0, 1.14, -1.2), V(0, 1.14, -1.235), 0.07, ESCURO, 18, 0.006)
    cilindro(pc, V(0, 1.14, -1.23), V(0, 1.14, -1.242), 0.05, FOGO, 18)
    for s in (-1, 1):  # as quinas laranja da cara, como na folha
        caixa(pc, V(s * 0.3, 1.13, -1.1), V(0.04, 0.04, 0.2), LARANJA, 0.008, (0, -s * 0.5, 0))
    # as juntas escuras entre os segmentos
    casca(pc, _secao(-0.64, 0.93) + _secao(-0.54, 0.93), ESCURO, 0.015)
    casca(pc, _secao(0.4, 0.93) + _secao(0.48, 0.93), ESCURO, 0.015)
    # o tórax
    casca(pc, _secao(-0.55) + _secao(-0.3, 1.04) + _secao(0.18, 1.04) + _secao(0.41), CASCO, 0.025, 0.03, area=0.04)
    for s in (-1, 1):
        caixa(pc, V(s * 0.545, 1.4, -0.06), V(0.02, 0.05, 0.78), LARANJA, 0.006)  # a faixa laranja
        caixa(pc, V(s * 0.545, 1.2, -0.06), V(0.02, 0.028, 0.7), POTENCIA, 0.004)  # a luz da potência
        caixa(pc, V(s * 0.47, 1.2, -1.0), V(0.02, 0.024, 0.22), POTENCIA, 0.004, (0, -s * 0.33, 0))  # e na cabeça
        for k in range(3):  # as frestas de cima, na frente do tórax
            caixa(pc, V(s * 0.4, 1.66, -0.42 + k * 0.08), V(0.1, 0.02, 0.035), ESCURO, 0.005, (0, 0, s * 0.68))
    # o sensor da cabeça: as duas lentes pequenas dos lados do olho, na cara
    for s in (-1, 1):
        cilindro(pc, V(s * 0.15, 1.18, -1.2), V(s * 0.15, 1.18, -1.232), 0.035, ESCURO, 14, 0.004)
        cilindro(pc, V(s * 0.15, 1.18, -1.228), V(s * 0.15, 1.18, -1.238), 0.024, FOGO, 12)
    # o escuro de dentro, atrás da traseira (aparece com ela aberta)
    caixa(pc, V(0, 1.3, 0.485), V(0.62, 0.44, 0.01), DENTRO, 0.004)
    # a barriga escura, as casas dos seis quadris e o anel do queixo
    caixa(pc, V(0, 0.93, -0.05), V(0.62, 0.08, 1.05), ESCURO, 0.02)
    qx, qy = CFG["quadril"]
    for s in (-1, 1):
        for _, z, _ in CFG["patas"]:
            cilindro(pc, V(s * qx, qy - 0.1, z), V(s * qx, qy + 0.1, z), 0.1, ESCURO, 20, 0.012)
            cilindro(pc, V(s * qx, qy - 0.12, z), V(s * qx, qy - 0.1, z), 0.065, LARANJA, 16, 0.005)
    # o anel da torre no teto do tórax
    cilindro(pc, TORRE + V(0, -0.02, 0), TORRE + V(0, 0.03, 0), 0.24, ESCURO, 28, 0.01)


def fazer_porta_leve(pp):
    """A traseira afilada, com a ponta escura e a fresta: sobe por cima na dobradiça da frente dela."""
    casca(pp, _secao(0.49, 0.98) + _secao(0.88, 0.84, 0.03) + _secao(1.26, 0.42, 0.08), CASCO, 0.025, 0.025, area=0.03)
    casca(pp, _secao(1.2, 0.48, 0.075) + _secao(1.31, 0.34, 0.08), ESCURO, 0.012)
    caixa(pp, V(0, 1.4, 1.315), V(0.16, 0.03, 0.01), DENTRO, 0.003)
    # a faixa laranja dos lados, acompanhando o afilado
    for s in (-1, 1):
        a = V(s * 0.505, 1.42, 0.52)
        b = V(s * 0.25, 1.46, 1.2)
        d = b - a
        caixa(pp, (a + b) * 0.5 + V(s * 0.012, 0, 0), V(0.02, 0.045, d.length), LARANJA, 0.006, (0, math.atan2(d.x, d.z), 0))
    cilindro(pp, LEVE_DOBRA + V(-0.26, 0, 0), LEVE_DOBRA + V(0.26, 0, 0), 0.026, ESCURO, 12, 0.004)
    # a antena, na ponta da traseira (longe do cano, que gira por cima)
    cilindro(pp, V(0.16, 1.56, 1.08), V(0.16, 1.62, 1.08), 0.028, ESCURO, 10, 0.004)
    cilindro(pp, V(0.16, 1.62, 1.08), V(0.19, 2.1, 1.18), 0.009, METAL, 8)
    esfera(pp, V(0.19, 2.11, 1.18), 0.02, FOGO, 10)


def fazer_torre_leve(pt):
    """A torre do teto: o tambor que gira no anel, a faixa laranja e o garfo que segura a arma leve pelo munhão."""
    t = TORRE
    cilindro(pt, t + V(0, 0.03, 0), t + V(0, 0.1, 0), 0.21, CASCO, 28, 0.015)
    cilindro(pt, t + V(0, 0.055, 0), t + V(0, 0.075, 0), 0.215, LARANJA, 28, 0.004)
    cilindro(pt, t + V(0, 0.1, 0), t + V(0, 0.12, 0), 0.15, ESCURO, 24, 0.008)
    for s in (-1, 1):
        caixa(pt, V(s * 0.105, (t.y + 0.1 + LEVE_ARMA.y + 0.05) * 0.5, LEVE_ARMA.z), V(0.03, LEVE_ARMA.y + 0.05 - t.y - 0.1, 0.17), ESCURO, 0.01)


def fazer_arma_leve(pa):
    c = LEVE_ARMA
    cilindro(pa, c + V(-0.12, 0, 0), c + V(0.12, 0, 0), 0.032, METAL, 12)  # o munhão
    caixa(pa, c + V(0, 0, -0.06), V(0.13, 0.13, 0.38), ESCURO, 0.018)
    caixa(pa, c + V(0, 0, -0.12), V(0.135, 0.135, 0.05), LARANJA, 0.008)
    caixa(pa, c + V(0, 0.09, -0.08), V(0.05, 0.05, 0.2), METAL, 0.01)  # a luneta
    cilindro(pa, c + V(0, 0.09, -0.185), c + V(0, 0.09, -0.19), 0.02, FOGO, 10)
    caixa(pa, c + V(0, -0.11, 0.0), V(0.07, 0.12, 0.1), METAL, 0.01, (0.25, 0, 0))  # o carregador


def fazer_cano_leve(pc):
    c = LEVE_CANO
    cilindro(pc, c, c + V(0, 0, -0.58), 0.024, METAL, 12)
    cilindro(pc, c, c + V(0, 0, -0.22), 0.04, ESCURO, 14, 0.004)  # a capa
    cilindro(pc, c + V(0, 0, -0.5), c + V(0, 0, -0.58), 0.04, ESCURO, 14, 0.004)  # o freio de boca


# as patas de aranha: o toco da coxa (no quadril), o fêmur, a tíbia e o tarso com o espinho
def fazer_quadril_leve(pq, sx, zq, ang):
    H, J, K, A, d, lado = pata(sx, zq, ang)
    viga(pq, H, J + d * 0.02, (0.12, 0.14), (0.11, 0.13), ESCURO, lado, 0.02)
    cilindro(pq, J - lado * 0.1, J + lado * 0.1, 0.095, METAL, 22, 0.012)
    cilindro(pq, J - lado * 0.115, J + lado * 0.115, 0.05, LARANJA, 16, 0.006)


def fazer_coxa_leve(pc, sx, zq, ang):
    """O fêmur: sobe do quadril até o joelho alto."""
    H, J, K, A, d, lado = pata(sx, zq, ang)
    u = (K - J).normalized()
    n = _cima(J, K, lado)
    viga(pc, J + u * 0.07, K - u * 0.07, (0.14, 0.19), (0.12, 0.16), CASCO, lado, 0.02, 0.015)
    viga(pc, J.lerp(K, 0.52), J.lerp(K, 0.64), (0.145, 0.18), (0.14, 0.17), LARANJA, lado, 0.008)
    viga(pc, J.lerp(K, 0.14) - n * 0.085, J.lerp(K, 0.86) - n * 0.07, (0.08, 0.03), (0.07, 0.03), ESCURO, lado, 0.008)


def fazer_canela_leve(pc, sx, zq, ang):
    """A tíbia: o joelho redondo (com a luz da potência dos dois lados) e a perna descendo, com os dentes por
    dentro, como na folha."""
    H, J, K, A, d, lado = pata(sx, zq, ang)
    u = (A - K).normalized()
    fora = (d - u * d.dot(u)).normalized()
    cilindro(pc, K - lado * 0.1, K + lado * 0.1, 0.125, METAL, 26, 0.015)
    cilindro(pc, K - lado * 0.112, K + lado * 0.112, 0.075, ESCURO, 20, 0.008)
    for s in (-1, 1):
        cilindro(pc, K + lado * s * 0.11, K + lado * s * 0.122, 0.038, POTENCIA, 14)
    viga(pc, K + u * 0.1, A - u * 0.06, (0.14, 0.19), (0.1, 0.13), CASCO, lado, 0.02, 0.015)
    viga(pc, K.lerp(A, 0.2), K.lerp(A, 0.3), (0.145, 0.18), (0.14, 0.17), LARANJA, lado, 0.008)
    for k in range(5):  # os dentes por dentro
        c = K.lerp(A, 0.45 + k * 0.1) - fora * 0.075
        caixa(pc, c, V(0.05, 0.04, 0.04), ESCURO, 0.006)


def fazer_pe_leve(pp, sx, zq, ang):
    """O tarso: a junta do tornozelo e a ponta descendo para fora até o espinho laranja no chão."""
    H, J, K, A, d, lado = pata(sx, zq, ang)
    T = V(A.x + d.x * LEVE_TARSO, 0.0, A.z + d.z * LEVE_TARSO)
    u = (T - A).normalized()
    cilindro(pp, A - lado * 0.08, A + lado * 0.08, 0.075, METAL, 20, 0.01)
    cilindro(pp, A - lado * 0.092, A + lado * 0.092, 0.042, ESCURO, 14)
    viga(pp, A + u * 0.05, T - u * 0.17, (0.1, 0.12), (0.07, 0.085), CASCO, lado, 0.015)
    cilindro(pp, T - u * 0.19, T, 0.045, LARANJA, 12, r2=0.0)


# ---------------------------------------------------------------- montar e exportar
_mats = {}


def material(nome):
    if nome in _mats:
        return _mats[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    cor, metal, aspero, luz = CORES[nome]
    p.inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = aspero
    if luz > 0:
        p.inputs["Emission Color"].default_value = (*cor, 1)
        p.inputs["Emission Strength"].default_value = luz
    _mats[nome] = m
    return m


def objeto(pc):
    me = bpy.data.meshes.new(pc.nome)
    bm = pc.bm
    M = G2B.to_4x4() @ Matrix.Translation(-pc.pivo)
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    bm.normal_update()
    vivas = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(50)]
    bmesh.ops.split_edges(bm, edges=vivas)
    bm.to_mesh(me)
    bm.free()
    for nm in MATS:
        me.materials.append(material(nm))
    ob = bpy.data.objects.new(pc.nome, me)
    col.objects.link(ob)
    return ob


def construir():
    pecas = []
    casco = Peca("Casco", V(0, HULL_Y, 0))
    torre = Peca("Torre", TORRE, casco)
    pecas += [casco, torre]
    if TIPO == "andador":
        fazer_chassi_r1(casco)
        porta = Peca("Porta", DOBRA_R1, casco)
        fazer_porta_r1(porta)
        fazer_torre(torre)
        alto = [torre]  # a torre do C e as armas, levadas para o alto do mastro
        for s, lado in ((-1, "E"), (1, "D")):
            arma = Peca("Arma_" + lado, V(s * 0.3, 2.5, -0.9), torre)
            fazer_arma(arma, s)
            canos = Peca("Canos_" + lado, V(s * 0.3, 2.5, -1.07), arma)
            fazer_canos(canos, s)
            fog = Peca("Foguetes_" + lado, V(s * 0.8, 2.6, -0.15), torre)
            fazer_foguetes(fog, s)
            alto += [arma, canos, fog]
        for pc in alto:
            pc.mover(TORRE_SOBE)
        pecas += [porta] + alto[1:]
    elif TIPO == "leve":
        fazer_casco_leve(casco)
        porta = Peca("Porta", LEVE_DOBRA, casco)
        fazer_porta_leve(porta)
        fazer_torre_leve(torre)
        arma = Peca("Arma_D", LEVE_ARMA, torre)
        fazer_arma_leve(arma)
        cano = Peca("Canos_D", LEVE_CANO, arma)
        fazer_cano_leve(cano)
        pecas += [porta, arma, cano]
    else:
        fazer_casco(casco)
        porta = Peca("Porta", V(0, ESC_C.y + ESC[1] * 0.5 + 0.04, ESC_C.z + 0.05), casco)
        fazer_porta(porta)
        fazer_torre_cerco(torre)
        canhao = Peca("Canhao", CANHAO_P, torre)
        fazer_canhao(canhao)
        mort = Peca("Morteiros", MORT_P, casco)
        fazer_morteiros(mort)
        # a metralhadora (doc §67): uma só, igual às do andador, no lado direito da torre
        fazer_suporte_metralha(torre, METRALHA_P)
        arma = Peca("Arma_D", METRALHA_P, torre)
        fazer_arma(arma, 1, METRALHA_P)
        canos = Peca("Canos_D", METRALHA_P + V(0, 0, -0.17), arma)
        fazer_canos(canos, 1, METRALHA_P + V(0, 0, -0.17))
        pecas += [porta, canhao, mort, arma, canos]
    for nome, sx, zq, ang in quadris():
        H, J, K, A, d, lado = pata(sx, zq, ang)
        leve = TIPO == "leve"
        q = Peca("Quadril_" + nome, H, casco)
        (fazer_quadril_leve if leve else fazer_quadril)(q, sx, zq, ang)
        c = Peca("Coxa_" + nome, J, q)
        (fazer_coxa_leve if leve else fazer_coxa)(c, sx, zq, ang)
        k = Peca("Canela_" + nome, K, c)
        (fazer_canela_leve if leve else fazer_canela)(k, sx, zq, ang)
        p = Peca("Pe_" + nome, A, k)
        (fazer_pe_leve if leve else fazer_pe)(p, sx, zq, ang)
        pecas += [q, c, k, p]
    obs = {}
    for pc in pecas:
        obs[pc.nome] = objeto(pc)
    for pc in pecas:
        ob = obs[pc.nome]
        if pc.pai is None:
            ob.location = G2B @ pc.pivo
        else:
            ob.parent = obs[pc.pai.nome]
            ob.location = G2B @ (pc.pivo - pc.pai.pivo)
    return obs


def exportar():
    os.makedirs(SAIDA, exist_ok=True)
    obs = construir()
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs.values():
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs["Casco"]
    caminho = os.path.join(SAIDA, TIPO + ".glb")
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_image_format="NONE")
    tris = sum(len(ob.data.polygons) for ob in obs.values())
    print("ok %s (%d peças, %d faces)" % (caminho, len(obs), tris))


if MODO == "exportar":
    exportar()


def previa():
    """Quatro vistas do andador (EEVEE) com o robô do jogador ao lado, numa folha só: para ver a forma antes do jogo."""
    import numpy as np
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    scene = bpy.context.scene
    obs = construir()
    bpy.ops.import_scene.gltf(filepath=os.path.join(raiz, "assets/vale/robo_v2.glb"))
    for o in bpy.context.selected_objects:
        if any(k in o.name for k in ("chama", "brasa")):
            o.hide_render = True
        if o.parent is None:
            o.location = G2B @ V(3.4, 0, -0.6)
    chao = bpy.data.objects.new("chao", bpy.data.meshes.new("chao"))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60.0)
    bm.to_mesh(chao.data)
    bm.free()
    mc = bpy.data.materials.new("chao")
    mc.use_nodes = True
    mc.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.21, 0.13, 0.09, 1)
    mc.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    chao.data.materials.append(mc)
    col.objects.link(chao)

    def luz(nome, tipo, loc, alvo, energia, tam=1.0, cor=(1, 1, 1)):
        d = bpy.data.lights.new(nome, tipo)
        d.energy = energia
        d.color = cor
        if tipo == "AREA":
            d.size = tam
        o = bpy.data.objects.new(nome, d)
        o.location = loc
        o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        col.objects.link(o)

    luz("sol", "SUN", (-6, 4, 9), (0, 0, 0), 3.5, cor=(1.0, 0.9, 0.78))
    luz("preenche", "AREA", (8, 8, 4), (0, 0, 1), 1800, 10.0, (0.7, 0.8, 1.0))
    luz("recorte", "AREA", (0, -9, 6), (0, 0, 1), 3500, 8.0, (1.0, 0.75, 0.5))
    world = bpy.data.worlds.new("ceu")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.28, 0.24, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6
    PW, PH = 960, 720
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = PW
    scene.render.resolution_y = PH
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
        scene.eevee.taa_render_samples = 32
    except Exception as ex:
        print("eevee", ex)
    cam_d = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_d)
    col.objects.link(cam)
    scene.camera = cam
    tmp = SAIDA + "_vistas"
    os.makedirs(tmp, exist_ok=True)
    vistas = [("frente", V(-6.5, 3.2, -9.0), V(0.4, 1.5, 0), 40),
              ("costas", V(6.0, 3.6, 8.5), V(0, 1.4, 0), 40),
              ("lado", V(-11.5, 1.6, 0.4), V(0, 1.6, 0), 40),
              ("perto", V(-2.6, 3.4, -4.2), V(0, 2.4, -0.6), 30)]
    if TIPO == "leve":
        vistas[3] = ("perto", V(-2.3, 2.2, -3.4), V(0, 1.2, -0.6), 32)
    linhas = []
    for nome, de, para, lente in vistas:
        cam.location = G2B @ de
        cam.rotation_euler = (G2B @ (para - de)).to_track_quat("-Z", "Y").to_euler()
        cam_d.lens = lente
        caminho = os.path.join(tmp, nome + ".png")
        scene.render.filepath = caminho
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(caminho)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
        linhas.append(px)
    folha = np.zeros((PH * 2, PW * 2, 4), dtype=np.float32)
    for i, px in enumerate(linhas):
        r, c = 1 - i // 2, i % 2  # as linhas da imagem do Blender começam embaixo
        folha[r * PH:(r + 1) * PH, c * PW:(c + 1) * PW] = px
    out = bpy.data.images.new("folha", PW * 2, PH * 2, alpha=True)
    out.pixels = folha.ravel()
    out.filepath_raw = SAIDA
    out.file_format = "PNG"
    out.save()
    print("FOLHA", SAIDA)


if MODO == "previa":
    previa()
