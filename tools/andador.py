# O andador pesado (Etapa 4, doc §7, §43 a §45): o C, quatro patas, com 3 m, que o usuário escolheu nos rascunhos
# e pediu "mais trabalhado". O desenho é nosso: um tanque pequeno que anda, de chapa clara com chanfro e painéis
# rebaixados, juntas escuras, faixas laranja, listras de aviso e luzes azuis, como a base.
#
#   blender -b --factory-startup -P tools/andador.py -- exportar assets/armaduras
#
# Sai um .glb com uma malha por peça, cada uma com a origem na própria junta (o pivô), já na hierarquia em que o
# jogo mexe:
#   Casco                  o corpo (o centro do casco)
#     Porta                a escotilha de trás (a dobradiça em cima)
#     Torre                gira em volta do anel
#       Arma_E, Arma_D     as metralhadoras (sobem e descem)
#         Canos_E, Canos_D os seis canos, que giram no eixo
#       Foguetes_E, _D     as caixas de foguetes
#     Quadril_XX           gira a pata em volta do eixo vertical (XX: FE, FD, TE, TD: frente/trás, esquerda/direita)
#       Coxa_XX            a junta do quadril
#         Canela_XX        o joelho
#           Pe_XX          o tornozelo
# Coordenadas da Godot (y para cima, a frente em -Z, a direita em +X). Materiais por nome (o jogo troca pelos dele):
# casco, escuro, laranja, metal, listras, luz_azul, luz_fogo, dentro, borracha.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
for me in list(bpy.data.meshes):
    bpy.data.meshes.remove(me)
col = bpy.context.scene.collection
R = math.radians

# Godot (x, y, z) -> Blender (x, -z, y)
G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
MATS = ["casco", "escuro", "laranja", "metal", "listras", "luz_azul", "luz_fogo", "dentro", "borracha"]
CASCO, ESCURO, LARANJA, METAL, LISTRAS, AZUL, FOGO, DENTRO, BORRACHA = range(9)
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


# ---------------------------------------------------------------- o casco
HULL_Y = 1.55
ESC_C = V(0, 1.52, 1.22)  # o meio da escotilha, na face de trás
ESC = (0.82, 1.05)


def fazer_casco(pc):
    pts = []
    for s in (-1, 1):
        pts += [V(s * 0.78, 0.98, -0.95), V(s * 0.78, 0.98, 1.22),
                V(s * 0.92, 1.25, -1.22), V(s * 0.92, 1.25, 1.22),
                V(s * 0.95, 1.85, -1.0), V(s * 0.95, 1.85, 1.22),
                V(s * 0.8, 2.15, -0.62), V(s * 0.8, 2.15, 1.22)]
    casca(pc, pts, CASCO, 0.035, 0.045, area=0.12)
    # a barriga escura e o para-choque de empurrar (e pisar)
    caixa(pc, V(0, 0.93, 0.12), V(1.3, 0.1, 1.9), ESCURO, 0.03)
    caixa(pc, V(0, 1.1, -1.22), V(1.44, 0.2, 0.24), ESCURO, 0.04)
    caixa(pc, V(0, 1.17, -1.35), V(1.46, 0.07, 0.04), LISTRAS, 0.01)
    # as saias de lado, com a faixa laranja e os rebites
    for s in (-1, 1):
        caixa(pc, V(s * 0.985, 1.56, 0.0), V(0.07, 0.62, 1.12), CASCO, 0.02, (0, 0, s * 0.06), 0.035, 0.05)
        caixa(pc, V(s * 0.975, 1.31, 0.0), V(0.08, 0.07, 1.13), LARANJA, 0.015, (0, 0, s * 0.06))
        for z in (-0.48, -0.16, 0.16, 0.48):
            for y in (1.81, 1.4):
                cilindro(pc, V(s * 1.005 + s * (1.56 - y) * 0.06, y, z), V(s * 1.035 + s * (1.56 - y) * 0.06, y, z), 0.018, METAL, 8)
        # os faróis no peito
        caixa(pc, V(s * 0.6, 1.62, -1.12), V(0.26, 0.16, 0.1), ESCURO, 0.025, (0.35, 0, 0))
        caixa(pc, V(s * 0.6, 1.637, -1.167), V(0.19, 0.085, 0.02), AZUL, 0.006, (0.35, 0, 0))
        # as casas dos quadris, nos cantos
        for sz in (-1, 1):
            cilindro(pc, V(s * 0.93, 1.3, sz * 0.9), V(s * 0.93, 1.92, sz * 0.9), 0.25, ESCURO, 24, 0.02)
            cilindro(pc, V(s * 0.93, 1.92, sz * 0.9), V(s * 0.93, 1.97, sz * 0.9), 0.17, LARANJA, 20, 0.01)
            caixa(pc, V(s * 1.17, 1.75, sz * 0.9), V(0.03, 0.05, 0.05), AZUL, 0.005)
        # as chaminés atrás, com o escudo de calor
        cilindro(pc, V(s * 0.6, 2.1, 1.0), V(s * 0.6, 2.58, 1.0), 0.075, METAL, 16, 0.01)
        cilindro(pc, V(s * 0.6, 2.58, 1.0), V(s * 0.6, 2.62, 1.0), 0.09, ESCURO, 16, 0.008)
        cilindro(pc, V(s * 0.6, 2.6, 1.0), V(s * 0.6, 2.625, 1.0), 0.06, FOGO, 14)
        caixa(pc, V(s * 0.6, 2.3, 1.09), V(0.2, 0.32, 0.03), ESCURO, 0.01)
        # as luzes de trás
        caixa(pc, V(s * 0.72, 1.98, 1.228), V(0.12, 0.06, 0.02), FOGO, 0.005)
        # as alças em cima
        a = V(s * 0.66, 2.15, 0.2)
        b = V(s * 0.66, 2.15, 0.75)
        cilindro(pc, a, a + V(0, 0.09, 0), 0.016, METAL, 8)
        cilindro(pc, b, b + V(0, 0.09, 0), 0.016, METAL, 8)
        cilindro(pc, a + V(0, 0.09, 0), b + V(0, 0.09, 0), 0.016, METAL, 8)
    # o anel da torre e a grade do motor
    cilindro(pc, V(0, 2.12, -0.15), V(0, 2.25, -0.15), 0.64, ESCURO, 32, 0.015)
    caixa(pc, V(0, 2.155, 0.78), V(0.9, 0.03, 0.48), DENTRO, 0.005)
    for i in range(6):
        caixa(pc, V(0, 2.175, 0.58 + i * 0.08), V(0.86, 0.03, 0.035), METAL, 0.006)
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
    # a escadinha embaixo da escotilha
    for s in (-1, 1):
        cilindro(pc, V(s * 0.22, 0.99, 1.17), V(s * 0.22, 0.5, 1.28), 0.02, METAL, 8)
    for y, z in ((0.86, 1.2), (0.7, 1.24), (0.56, 1.27)):
        cilindro(pc, V(-0.22, y, z), V(0.22, y, z), 0.016, METAL, 8)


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


# ---------------------------------------------------------------- a torre
TORRE = V(0, 2.25, -0.15)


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


def fazer_arma(pa, s):
    x = s * 0.3
    cilindro(pa, V(x, 2.5, -0.78), V(x, 2.5, -1.06), 0.15, ESCURO, 24, 0.015)
    cilindro(pa, V(x, 2.5, -0.99), V(x, 2.5, -1.03), 0.158, LARANJA, 24)
    caixa(pa, V(s * 0.47, 2.46, -0.88), V(0.12, 0.18, 0.28), METAL, 0.02)
    cilindro(pa, V(x, 2.5, -1.06), V(x, 2.5, -1.08), 0.11, METAL, 20)


def fazer_canos(pc, s):
    x = s * 0.3
    for i in range(6):
        a = R(60 * i)
        o = V(x + math.cos(a) * 0.085, 2.5 + math.sin(a) * 0.085, 0)
        cilindro(pc, o + V(0, 0, -1.07), o + V(0, 0, -1.62), 0.028, METAL, 10)
    cilindro(pc, V(x, 2.5, -1.07), V(x, 2.5, -1.6), 0.03, ESCURO, 10)
    for z in (-1.22, -1.5):
        cilindro(pc, V(x, 2.5, z), V(x, 2.5, z - 0.04), 0.125, ESCURO, 20, 0.006)
    cilindro(pc, V(x, 2.5, -1.58), V(x, 2.5, -1.63), 0.12, ESCURO, 20, 0.006)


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


# ---------------------------------------------------------------- as patas
def pata(sx, sz):
    """As quatro peças de uma pata e os pivôs: o quadril (gira em volta do eixo vertical), a coxa, a canela e o pé."""
    H = V(sx * 0.93, 1.6, sz * 0.9)
    K = V(sx * 1.68, 2.25, sz * 1.38)
    d = Vector((K.x - H.x, 0, K.z - H.z)).normalized()  # para fora, no chão
    # o tornozelo no mesmo plano do quadril e do joelho (o jogo dobra a pata nesse plano), a 1,32 m do quadril
    A = V(H.x + d.x * 1.32, 0.42, H.z + d.z * 1.32)
    lado = Vector((d.z, 0, -d.x))  # o eixo das juntas
    J = H + d * 0.3
    return H, J, K, A, d, lado


def fazer_quadril(pq, sx, sz):
    H, J, K, A, d, lado = pata(sx, sz)
    viga(pq, H, J + d * 0.02, (0.3, 0.32), (0.26, 0.3), ESCURO, lado, 0.03)
    cilindro(pq, J - lado * 0.19, J + lado * 0.19, 0.14, ESCURO, 24, 0.015)
    cilindro(pq, J - lado * 0.21, J + lado * 0.21, 0.08, LARANJA, 18, 0.008)


def _cima(a, b, lado):
    n = (b - a).normalized().cross(lado).normalized()
    return n if n.y > 0 else -n


def fazer_coxa(pc, sx, sz):
    H, J, K, A, d, lado = pata(sx, sz)
    u = (K - J).normalized()
    n = _cima(J, K, lado)
    viga(pc, J + u * 0.05, K - u * 0.04, (0.26, 0.36), (0.22, 0.28), CASCO, lado, 0.03, 0.025)
    viga(pc, J.lerp(K, 0.42), J.lerp(K, 0.58), (0.27, 0.35), (0.25, 0.32), LARANJA, lado, 0.012)
    viga(pc, J.lerp(K, 0.12) + n * 0.17, J.lerp(K, 0.82) + n * 0.14, (0.28, 0.05), (0.24, 0.05), CASCO, lado, 0.015)
    # o pistão embaixo
    p0 = J + u * 0.1 - n * 0.2
    p1 = J.lerp(K, 0.78) - n * 0.17
    cilindro(pc, p0, p0.lerp(p1, 0.6), 0.055, ESCURO, 14, 0.008)
    cilindro(pc, p0.lerp(p1, 0.55), p1, 0.03, METAL, 10)
    esfera(pc, p0, 0.05, METAL, 10)
    esfera(pc, p1, 0.045, METAL, 10)
    cilindro(pc, p0 + n * 0.0, J + u * 0.05 - n * 0.08, 0.025, ESCURO, 8)


def fazer_canela(pc, sx, sz):
    H, J, K, A, d, lado = pata(sx, sz)
    u = (A - K).normalized()
    fora = (d - u * d.dot(u)).normalized()  # o lado de fora da canela, no plano da pata
    cilindro(pc, K - lado * 0.17, K + lado * 0.17, 0.17, ESCURO, 28, 0.02)
    cilindro(pc, K - lado * 0.19, K + lado * 0.19, 0.1, LARANJA, 20, 0.01)
    viga(pc, K + u * 0.08, A - u * 0.05, (0.28, 0.34), (0.2, 0.24), CASCO, lado, 0.03, 0.025)
    viga(pc, K.lerp(A, 0.3), K.lerp(A, 0.42), (0.29, 0.35), (0.27, 0.33), LARANJA, lado, 0.012)
    viga(pc, K.lerp(A, 0.12) + fora * 0.18, K.lerp(A, 0.6) + fora * 0.14, (0.3, 0.05), (0.24, 0.05), CASCO, lado, 0.015)
    mola(pc, K.lerp(A, 0.66) - fora * 0.16, A + u * 0.04 - fora * 0.12, 0.05, 5, ESCURO)
    cilindro(pc, K.lerp(A, 0.2) - fora * 0.15, K.lerp(A, 0.62) - fora * 0.15, 0.02, ESCURO, 8)  # o cabo


def fazer_pe(pp, sx, sz):
    H, J, K, A, d, lado = pata(sx, sz)
    chao = V(A.x, 0.0, A.z)
    esfera(pp, A, 0.11, ESCURO, 18)
    cilindro(pp, A, chao + V(0, 0.2, 0), 0.075, METAL, 14)
    cilindro(pp, chao + V(0, 0.18, 0), chao + V(0, 0.23, 0), 0.2, ESCURO, 24, 0.012)
    cilindro(pp, chao + V(0, 0.03, 0), chao + V(0, 0.18, 0), 0.27, BORRACHA, 28, 0.03)
    # as três garras, abertas para fora
    for ang in (-50, 0, 50):
        g = Matrix.Rotation(R(ang), 3, "Y") @ d
        pp_ = Vector((g.z, 0, -g.x))
        b = chao + g * 0.2
        t = chao + g * 0.46
        pts = [b + pp_ * 0.075 + V(0, 0.03, 0), b - pp_ * 0.075 + V(0, 0.03, 0),
               b + pp_ * 0.06 + V(0, 0.17, 0), b - pp_ * 0.06 + V(0, 0.17, 0),
               t + pp_ * 0.02 + V(0, 0.01, 0), t - pp_ * 0.02 + V(0, 0.01, 0), t + V(0, 0.06, 0)]
        casca(pp, pts, METAL, 0.012)
        pts2 = [t + pp_ * 0.024 + V(0, 0.005, 0), t - pp_ * 0.024 + V(0, 0.005, 0), t + V(0, 0.065, 0),
                t + g * 0.06 + V(0, 0.005, 0)]
        casca(pp, pts2, LARANJA, 0.006)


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
    fazer_casco(casco)
    pecas.append(casco)
    porta = Peca("Porta", V(0, ESC_C.y + ESC[1] * 0.5 + 0.04, ESC_C.z + 0.05), casco)
    fazer_porta(porta)
    pecas.append(porta)
    torre = Peca("Torre", TORRE, casco)
    fazer_torre(torre)
    pecas.append(torre)
    for s, lado in ((-1, "E"), (1, "D")):
        arma = Peca("Arma_" + lado, V(s * 0.3, 2.5, -0.9), torre)
        fazer_arma(arma, s)
        canos = Peca("Canos_" + lado, V(s * 0.3, 2.5, -1.07), arma)
        fazer_canos(canos, s)
        fog = Peca("Foguetes_" + lado, V(s * 0.8, 2.6, -0.15), torre)
        fazer_foguetes(fog, s)
        pecas += [arma, canos, fog]
    for sz, fr in ((-1, "F"), (1, "T")):
        for sx, ld in ((-1, "E"), (1, "D")):
            H, J, K, A, d, lado = pata(sx, sz)
            q = Peca("Quadril_" + fr + ld, H, casco)
            fazer_quadril(q, sx, sz)
            c = Peca("Coxa_" + fr + ld, J, q)
            fazer_coxa(c, sx, sz)
            k = Peca("Canela_" + fr + ld, K, c)
            fazer_canela(k, sx, sz)
            p = Peca("Pe_" + fr + ld, A, k)
            fazer_pe(p, sx, sz)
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
    caminho = os.path.join(SAIDA, "andador.glb")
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
