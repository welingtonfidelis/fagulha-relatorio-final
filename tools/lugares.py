# Os lugares de pesquisa do planeta (doc §37.3 e §51): os seis tipos que o robô estuda, feitos aqui, por código, no
# Blender. O desenho é nosso (nada baixado):
#   sonda    a sonda antiga caída: a cápsula torta, o escudo de calor comido, a asa solar quebrada, a antena, as
#            pernas, os pedaços em volta e o sulco que ela abriu no chão;
#   ossada   a ossada de um bicho grande: o crânio com as presas, a coluna meio enterrada e as costelas em arco;
#   cristal  o cristal de veio: prismas de seis lados com ponta, num pé de rocha;
#   ninho    o ninho abandonado: o monte de barro endurecido, furado, com o topo arrombado e cascas de ovo;
#   pedra    a pedra marcada: o monólito lascado com sinais entalhados que ainda brilham;
#   resina   a poça de resina: âmbar com bolhas, um monte que escorreu e insetos presos.
#
#   blender -b --factory-startup -P tools/lugares.py -- exportar assets/lugares
#   blender -b --factory-startup -P tools/lugares.py -- previa /tmp/lugares      (uma folha com as seis, no EEVEE)
#
# Sai um .glb por tipo (uma malha só, com um material por parte), com a origem no chão, no meio do lugar.
# Coordenadas da Godot (y para cima). A cor de cada vértice guarda a oclusão (o escuro das frestas, calculado aqui
# com raios) e um pouco de variação; o jogo troca os materiais pelo nome (`LugaresVisual`): casco, metal, queimado,
# painel, laranja, luz_pisca, osso, cristal, rocha, terra, furo, casca, inseto, pedra, glifo, resina, chao.
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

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
MATS = ["casco", "metal", "queimado", "painel", "laranja", "luz_pisca", "osso", "cristal", "rocha", "terra", "furo",
        "casca", "inseto", "pedra", "glifo", "resina", "chao"]
(CASCO, METAL, QUEIMADO, PAINEL, LARANJA, LUZ, OSSO, CRISTAL, ROCHA, TERRA, FURO, CASCA, INSETO, PEDRA, GLIFO,
 RESINA, CHAO) = range(len(MATS))
# só para a prévia no Blender (o jogo usa os dele): cor, metal, aspereza, brilho
CORES = {
    "casco": ((0.66, 0.64, 0.58), 0.55, 0.5, 0.0), "metal": ((0.32, 0.32, 0.33), 0.85, 0.35, 0.0),
    "queimado": ((0.1, 0.085, 0.07), 0.2, 0.9, 0.0), "painel": ((0.05, 0.08, 0.16), 0.6, 0.15, 0.0),
    "laranja": ((0.78, 0.36, 0.12), 0.2, 0.6, 0.0), "luz_pisca": ((1.0, 0.25, 0.1), 0.0, 0.4, 6.0),
    "osso": ((0.8, 0.75, 0.64), 0.0, 0.65, 0.0), "cristal": ((0.55, 0.32, 0.85), 0.3, 0.12, 1.5),
    "rocha": ((0.3, 0.27, 0.25), 0.0, 0.9, 0.0), "terra": ((0.42, 0.3, 0.2), 0.0, 0.95, 0.0),
    "furo": ((0.02, 0.015, 0.01), 0.0, 1.0, 0.0), "casca": ((0.78, 0.76, 0.62), 0.0, 0.35, 0.0),
    "inseto": ((0.08, 0.06, 0.04), 0.3, 0.35, 0.0), "pedra": ((0.2, 0.21, 0.23), 0.05, 0.85, 0.0),
    "glifo": ((0.35, 0.95, 0.85), 0.0, 0.4, 5.0), "resina": ((0.75, 0.38, 0.05), 0.0, 0.05, 0.6),
    "chao": ((0.45, 0.33, 0.24), 0.0, 0.95, 0.0),
}
UP = Vector((0, 1, 0))


def V(x, y, z):
    return Vector((x, y, z))


# ---------------------------------------------------------------- o modelo: uma malha, juntando as partes
class Modelo:
    def __init__(self, nome, semente):
        self.nome = nome
        self.bm = bmesh.new()
        self.rnd = random.Random(semente)
        self.off = Vector((semente * 13.7, semente * 7.1, semente * 3.3))

    def anexar(self, t, M=None):
        if M is not None:
            bmesh.ops.transform(t, matrix=M, verts=t.verts)
        me = bpy.data.meshes.new("tmp")
        t.to_mesh(me)
        t.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

    def r(self, a, b):
        return self.rnd.uniform(a, b)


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
        # as faces novas do chanfro levam o material da peça (sem isso, o bevel põe o índice 0)
        conta = {}
        for f in t.faces:
            conta[f.material_index] = conta.get(f.material_index, 0) + 1
        mat = max(conta, key=conta.get) if conta else 0
        bmesh.ops.bevel(t, geom=arestas, offset=k, offset_type="OFFSET", segments=segs, profile=0.5, affect="EDGES",
                        clamp_overlap=True, material=mat)


def _paineis(t, borda, area_min, fundo=0.012, faces=None):
    t.normal_update()
    fs = [f for f in (faces if faces is not None else t.faces) if f.calc_area() > area_min]
    if fs:
        bmesh.ops.inset_individual(t, faces=fs, thickness=borda, depth=-fundo, use_even_offset=True)


def ruido(p, escala=1.0, oitavas=3, off=Vector()):
    q = p * escala + off
    return noise.fractal(q, 0.6, 2.0, oitavas, noise_basis="PERLIN_ORIGINAL")


def deformar(t, f):
    for v in t.verts:
        v.co = f(v.co)


def empurrar(t, amp, escala, oitavas=3, off=Vector(), so=None):
    """Mexe cada vértice ao longo da normal pelo ruído (as formas orgânicas)."""
    t.normal_update()
    for v in t.verts:
        if so is not None and not so(v.co):
            continue
        v.co = v.co + v.normal * amp * ruido(v.co, escala, oitavas, off)


def caixa(centro, tam, mat, k=0.03, giro=(0, 0, 0), painel=0.0, area=None, cortes=0):
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector(tam), verts=t.verts)
    if cortes:
        bmesh.ops.subdivide_edges(t, edges=list(t.edges), cuts=cortes, use_grid_fill=True)
    _mat(t, mat)
    _chanfro(t, min(k, min(tam) * 0.45))
    if painel > 0.0:
        _paineis(t, painel, area if area else (painel * 5.0) ** 2)
    bmesh.ops.transform(t, matrix=Matrix.Translation(Vector(centro)) @ Euler(giro, "XYZ").to_matrix().to_4x4(),
                        verts=t.verts)
    return t


def casca_convexa(pontos, mat, k=0.03, liso=False):
    t = bmesh.new()
    vs = [t.verts.new(Vector(q)) for q in pontos]
    r = bmesh.ops.convex_hull(t, input=vs, use_existing_faces=False)
    sobra = [g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    if sobra:
        bmesh.ops.delete(t, geom=sobra, context="VERTS")
    bmesh.ops.dissolve_limit(t, angle_limit=R(2), verts=list(t.verts), edges=list(t.edges))
    _mat(t, mat, liso)
    _chanfro(t, k)
    return t


def cilindro(a, b, r, mat, n=16, k=0.0, r2=None, liso=True, tampa=True):
    a = Vector(a)
    b = Vector(b)
    d = b - a
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=tampa, cap_tris=False, segments=n, radius1=r, radius2=r if r2 is None else r2,
                          depth=max(d.length, 1e-4))
    _mat(t, mat, liso)
    t.normal_update()
    for f in t.faces:
        if abs(f.normal.z) > 0.95:
            f.smooth = False
    _chanfro(t, k, 2, 50)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(t, matrix=Matrix.Translation((a + b) * 0.5) @ rot, verts=t.verts)
    return t


def esfera(c, r, mat, sub=2, esc=(1, 1, 1), liso=True):
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1.0)
    bmesh.ops.scale(t, vec=Vector(esc) * r, verts=t.verts)
    _mat(t, mat, liso)
    bmesh.ops.translate(t, vec=Vector(c), verts=t.verts)
    return t


def torno(perfil, n, mat, liso=False, fechar_cima=False):
    """Gira o perfil [(raio, y)] em volta do eixo y, com `n` lados (faces planas: dá painéis)."""
    t = bmesh.new()
    aneis = []
    for r, y in perfil:
        anel = []
        for i in range(n):
            a = i * math.tau / n
            anel.append(t.verts.new(V(math.cos(a) * r, y, math.sin(a) * r)))
        aneis.append(anel)
    for k in range(len(aneis) - 1):
        for i in range(n):
            j = (i + 1) % n
            f = t.faces.new((aneis[k][i], aneis[k][j], aneis[k + 1][j], aneis[k + 1][i]))
            f.material_index = mat
            f.smooth = liso
    t.normal_update()
    # a normal para fora: o perfil sobe ou desce; acerta pelo primeiro anel
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    if fechar_cima:
        f = t.faces.new(list(reversed(aneis[-1])))
        f.material_index = mat
    return t, aneis


def tubo(pontos, raios, mat, n=10, liso=True, ponta=True):
    """Um tubo que segue os pontos, afinando pelos raios (costelas, presas, chifres, berma)."""
    pts = [Vector(p) for p in pontos]
    t = bmesh.new()
    aneis = []
    normal = None
    for i, p in enumerate(pts):
        if i == 0:
            tg = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            tg = (pts[-1] - pts[-2]).normalized()
        else:
            tg = (pts[i + 1] - pts[i - 1]).normalized()
        if normal is None:
            base = UP if abs(tg.dot(UP)) < 0.9 else Vector((1, 0, 0))
            normal = (base - tg * base.dot(tg)).normalized()
        else:
            normal = (normal - tg * normal.dot(tg)).normalized()
        bi = tg.cross(normal).normalized()
        r = raios[i]
        if r <= 1e-4 and ponta and i == len(pts) - 1:
            aneis.append([t.verts.new(p)])
            continue
        aneis.append([t.verts.new(p + (normal * math.cos(a) + bi * math.sin(a)) * r)
                      for a in (k * math.tau / n for k in range(n))])
    for k in range(len(aneis) - 1):
        A, B = aneis[k], aneis[k + 1]
        for i in range(n):
            j = (i + 1) % n
            if len(B) == 1:
                f = t.faces.new((A[i], A[j], B[0]))
            else:
                f = t.faces.new((A[i], A[j], B[j], B[i]))
            f.material_index = mat
            f.smooth = liso
    if len(aneis[0]) > 1:
        f = t.faces.new(list(reversed(aneis[0])))
        f.material_index = mat
    if len(aneis[-1]) > 1:
        f = t.faces.new(aneis[-1])
        f.material_index = mat
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    return t


def curva(a, b, c, n):
    """Pontos numa curva de Bézier quadrática."""
    a, b, c = Vector(a), Vector(b), Vector(c)
    return [a.lerp(b, i / n).lerp(b.lerp(c, i / n), i / n) for i in range(n + 1)]


def curva3(a, b, c, d, n):
    a, b, c, d = Vector(a), Vector(b), Vector(c), Vector(d)
    r = []
    for i in range(n + 1):
        s = i / n
        r.append(a * (1 - s) ** 3 + b * 3 * s * (1 - s) ** 2 + c * 3 * s * s * (1 - s) + d * s ** 3)
    return r


def prisma_hex(base, direcao, r, h, mat, ponta=1.4, torto=0.0, giro=0.0, k=0.015):
    """O cristal: seis lados, afinando um pouco, com a ponta em pirâmide (às vezes torta)."""
    t = bmesh.new()
    baixo = [t.verts.new(V(math.cos(giro + i * math.tau / 6) * r, 0, math.sin(giro + i * math.tau / 6) * r))
             for i in range(6)]
    cima = [t.verts.new(V(math.cos(giro + i * math.tau / 6) * r * 0.9, h, math.sin(giro + i * math.tau / 6) * r * 0.9))
            for i in range(6)]
    tip = t.verts.new(V(torto * r, h + r * ponta, 0))
    for i in range(6):
        j = (i + 1) % 6
        t.faces.new((baixo[i], baixo[j], cima[j], cima[i]))
        t.faces.new((cima[i], cima[j], tip))
    t.faces.new(list(reversed(baixo)))
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    _mat(t, mat)
    _chanfro(t, k, 1, 20)
    rot = UP.rotation_difference(Vector(direcao).normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(t, matrix=Matrix.Translation(Vector(base)) @ rot, verts=t.verts)
    return t


def cortar_baixo(t, y=-0.3):
    """Tira o que fica todo abaixo do chão (não se vê e só pesa)."""
    fora = [f for f in t.faces if all(v.co.y < y for v in f.verts)]
    if fora:
        bmesh.ops.delete(t, geom=fora, context="FACES")
    soltos = [v for v in t.verts if not v.link_faces]
    if soltos:
        bmesh.ops.delete(t, geom=soltos, context="VERTS")


# ---------------------------------------------------------------- a sonda antiga
def sonda(m):
    # a cápsula no espaço dela (o eixo em y), depois tombada e meio enterrada
    pecas = []
    # o escudo de calor: uma cúpula rasa, comida pelo calor
    esc, _ = torno([(0.05, -0.5), (0.6, -0.46), (1.1, -0.34), (1.42, -0.17), (1.56, -0.02), (1.52, 0.08)], 28, QUEIMADO,
                   liso=True)
    esc_off = m.off + V(3, 1, 2)
    bmesh.ops.subdivide_edges(esc, edges=list(esc.edges), cuts=2, use_grid_fill=True)
    for v in esc.verts:
        c = v.co.copy()
        if c.y < 0.05:
            # a ablação: caroços, mordidas e lascas
            n = ruido(c, 2.2, 4, esc_off)
            c.y += 0.05 * n - 0.09 * max(0.0, ruido(c, 5.0, 2, esc_off + V(9, 9, 9)) - 0.2)
            v.co = c
    pecas.append(esc)
    # o corpo: tronco de cone de 12 faces, com os painéis rebaixados e a faixa laranja
    perfil = [(1.44, 0.06), (1.42, 0.3), (1.34, 0.5), (1.24, 0.75), (0.98, 1.45), (0.74, 2.05), (0.6, 2.22),
              (0.38, 2.34)]
    corpo, aneis = torno(perfil, 12, CASCO, fechar_cima=True)
    corpo.normal_update()
    for f in corpo.faces:
        cy = f.calc_center_median().y
        if 0.31 < cy < 0.48:
            f.material_index = LARANJA
    _paineis(corpo, 0.05, 0.12, 0.018, [f for f in corpo.faces if f.material_index == CASCO])
    _chanfro(corpo, 0.012, 1, 25)
    pecas.append(corpo)
    # os anéis de metal e as tampas
    for y0, y1, r0, r1 in ((0.04, 0.12, 1.5, 1.49), (0.74, 0.82, 1.28, 1.25), (2.02, 2.1, 0.79, 0.76)):
        pecas.append(cilindro(V(0, y0, 0), V(0, y1, 0), r0, METAL, 24, 0.01, r1))
    pecas.append(cilindro(V(0, 2.3, 0), V(0, 2.46, 0), 0.3, METAL, 16, 0.02, 0.26))
    # a escotilha: a placa saliente com a alça
    a0 = R(15)
    nf = V(math.cos(a0), 0.32, math.sin(a0)).normalized()
    centro_h = V(math.cos(a0) * 1.13, 1.12, math.sin(a0) * 1.13)
    rot_h = Matrix.Translation(centro_h) @ Vector((0, 0, 1)).rotation_difference(nf).to_matrix().to_4x4()
    hatch = caixa(V(0, 0, 0), V(0.62, 0.78, 0.06), CASCO, 0.02, painel=0.035, area=0.05)
    bmesh.ops.transform(hatch, matrix=rot_h @ Matrix.Rotation(R(90), 4, "Z"), verts=hatch.verts)
    pecas.append(hatch)
    alca = tubo([rot_h @ V(-0.2, 0.0, 0.04), rot_h @ V(-0.2, 0.0, 0.1), rot_h @ V(0.2, 0.0, 0.1),
                 rot_h @ V(0.2, 0.0, 0.04)], [0.022] * 4, METAL, 6)
    pecas.append(alca)
    # os bocais de manobra, em volta da base
    for i in range(4):
        a = R(45 + 90 * i)
        p = V(math.cos(a) * 1.38, 0.62, math.sin(a) * 1.38)
        d = V(math.cos(a), -0.6, math.sin(a)).normalized()
        pecas.append(cilindro(p, p + d * 0.22, 0.07, METAL, 10, 0.0, 0.11, tampa=True))
    # a luz que ainda pisca, num toco em cima
    pecas.append(cilindro(V(0.14, 2.44, 0.05), V(0.14, 2.6, 0.05), 0.025, METAL, 8))
    pecas.append(esfera(V(0.14, 2.63, 0.05), 0.065, LUZ, 2))
    # o mastro torto e a antena de prato
    mastro = [V(-0.1, 2.44, -0.06), V(-0.1, 3.0, -0.06), V(-0.02, 3.3, 0.18), V(0.22, 3.48, 0.42)]
    pecas.append(tubo(mastro, [0.04, 0.04, 0.035, 0.03], METAL, 8))
    prato, _ = torno([(0.02, 0.0), (0.18, 0.025), (0.32, 0.07), (0.44, 0.15), (0.46, 0.17)], 20, METAL, liso=True)
    bmesh.ops.solidify(prato, geom=list(prato.faces), thickness=0.02)
    Mp = Matrix.Translation(V(0.24, 3.5, 0.44)) @ Euler((R(-35), R(20), R(50)), "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(prato, matrix=Mp, verts=prato.verts)
    pecas.append(prato)
    pecas.append(tubo([Mp @ V(0, 0.02, 0), Mp @ V(0, 0.34, 0)], [0.015, 0.015], METAL, 6))
    pecas.append(esfera(Mp @ V(0, 0.36, 0), 0.04, METAL, 1))
    # a asa solar presa, entortada para baixo, com a ponta quebrada
    raiz = V(-1.2, 1.05, 0.0)
    Ma = Matrix.Translation(raiz) @ Euler((R(18), R(-8), R(-48)), "XYZ").to_matrix().to_4x4()
    pecas.append(cilindro(raiz + V(0.25, 0, 0), raiz - V(0.05, 0, 0), 0.06, METAL, 10))
    for k in range(3):
        x0 = -0.15 - k * 0.78
        moldura = caixa(V(x0 - 0.37, 0, 0), V(0.74, 0.04, 0.9), METAL, 0.01)
        bmesh.ops.transform(moldura, matrix=Ma, verts=moldura.verts)
        pecas.append(moldura)
        for cz in range(3):
            for cx in range(2):
                if k == 2 and cx == 1 and cz != 1:
                    continue  # a ponta quebrada
                cel = caixa(V(x0 - 0.18 - cx * 0.36, 0.025, -0.29 + cz * 0.29), V(0.33, 0.012, 0.27), PAINEL, 0.004)
                bmesh.ops.transform(cel, matrix=Ma, verts=cel.verts)
                pecas.append(cel)
    # as pernas de pouso: duas abertas, uma dobrada
    for i, (a, dobra) in enumerate(((R(100), 0.0), (R(220), 0.0), (R(340), 1.0))):
        topo = V(math.cos(a) * 1.25, 0.95, math.sin(a) * 1.25)
        pe = V(math.cos(a) * 2.0, -0.35 + dobra * 0.9, math.sin(a) * 2.0)
        joelho = topo.lerp(pe, 0.55) + V(math.cos(a), 0.4, math.sin(a)) * 0.25 * (1 + dobra)
        pecas.append(tubo([topo, joelho, pe], [0.07, 0.06, 0.05], METAL, 8))
        pecas.append(tubo([V(math.cos(a) * 1.4, 0.45, math.sin(a) * 1.4), joelho], [0.04, 0.035], METAL, 6))
        pecas.append(cilindro(pe - V(0, 0.04, 0), pe + V(0, 0.04, 0), 0.24, METAL, 14, 0.015, 0.2))
    # tomba a cápsula: caída de lado, com o escudo cravado no chão
    Mc = Matrix.Translation(V(0.0, 0.62, -0.3)) @ Euler((R(-36), R(0), R(14)), "XYZ").to_matrix().to_4x4()
    for t in pecas:
        m.anexar(t, Mc)
    # a asa que soltou, caída no chão adiante, com células faltando
    Mw = Matrix.Translation(V(3.3, 0.06, 1.6)) @ Euler((R(4), R(38), R(-7)), "XYZ").to_matrix().to_4x4()
    for k in range(2):
        x0 = k * 0.78
        m.anexar(caixa(V(x0, 0, 0), V(0.74, 0.04, 0.9), METAL, 0.01), Mw)
        for cz in range(3):
            for cx in range(2):
                if m.rnd.random() < 0.3:
                    continue
                m.anexar(caixa(V(x0 - 0.18 + cx * 0.36, 0.025, -0.29 + cz * 0.29), V(0.33, 0.012, 0.27), PAINEL,
                               0.004), Mw)
    # os pedaços de chapa espalhados, meio enterrados
    for i in range(11):
        a = m.r(0, math.tau)
        d = m.r(2.4, 5.6)
        p = V(math.cos(a) * d, m.r(-0.02, 0.06), math.sin(a) * d)
        tam = V(m.r(0.25, 0.7), m.r(0.02, 0.05), m.r(0.2, 0.55))
        t = caixa(V(0, 0, 0), tam, m.rnd.choice((CASCO, CASCO, METAL, QUEIMADO)), 0.01, cortes=2)
        # a chapa torta
        deformar(t, lambda c, b=m.r(-0.6, 0.6): c + V(0, b * c.x * c.x, 0))
        m.anexar(t, Matrix.Translation(p) @ Euler((m.r(-0.3, 0.3), m.r(0, 6.3), m.r(-0.3, 0.3)), "XYZ")
                 .to_matrix().to_4x4())
    # o sulco: a terra que a cápsula empurrou, duas bermas e o monte na frente do escudo
    for s in (-1, 1):
        pts = [V(s * (1.25 + 0.3 * (i / 6)) + 0.12 * math.sin(i * 0.9 + s), 0.0, 1.3 + i * 0.85) for i in range(7)]
        raios = [0.62 - 0.07 * i for i in range(7)]
        b = tubo(pts, raios, TERRA, 12, ponta=False)
        bmesh.ops.subdivide_edges(b, edges=list(b.edges), cuts=1, use_grid_fill=True)
        bmesh.ops.scale(b, vec=V(1.0, 0.32, 1.0), verts=b.verts)
        empurrar(b, 0.22, 1.3, 3, m.off + V(s, 2, 0))
        cortar_baixo(b, -0.04)
        m.anexar(b)
        for i in range(7):  # torrões soltos ao longo da berma
            c = pts[i] + V(s * m.r(0.3, 0.9), 0.0, m.r(-0.4, 0.4))
            t = esfera(c, m.r(0.1, 0.22), TERRA, 1, (1.2, 0.6, 1.0))
            empurrar(t, 0.05, 4.0, 1, m.off + c)
            m.anexar(t)
    monte = esfera(V(0.0, -0.25, -2.0), 1.0, TERRA, 3, (1.9, 0.6, 0.9))
    empurrar(monte, 0.2, 1.3, 3, m.off)
    cortar_baixo(monte, -0.1)
    m.anexar(monte)


# ---------------------------------------------------------------- a ossada grande
def ossada(m):
    rnd = m.rnd
    # a coluna, quase reta, meio enterrada
    coluna = [V(-4.6 + i * 0.52, 0.32 + 0.12 * math.sin(i * 0.5), 0.25 * math.sin(i * 0.33)) for i in range(18)]
    for i, p in enumerate(coluna):
        s = 1.0 if i < 12 else max(0.4, 1.0 - (i - 11) * 0.1)
        tg = (coluna[min(i + 1, 17)] - coluna[max(i - 1, 0)]).normalized()
        m.anexar(cilindro(p - tg * 0.15 * s, p + tg * 0.15 * s, 0.26 * s, OSSO, 12, 0.05, 0.24 * s))
        # o espinho de cima, inclinado para trás, e os dois do lado
        topo = p + V(0.22, 0.75 * s, 0)
        m.anexar(casca_convexa([p + V(-0.12, 0.1, -0.06) * s, p + V(0.12, 0.1, -0.06) * s,
                                p + V(-0.12, 0.1, 0.06) * s, p + V(0.12, 0.1, 0.06) * s,
                                topo + V(-0.05, 0, -0.03), topo + V(0.05, 0, 0.03)], OSSO, 0.03, liso=True))
        for lado in (-1, 1):
            m.anexar(tubo([p + V(0, 0.05, lado * 0.2 * s), p + V(0.05, 0.12, lado * 0.55 * s)],
                          [0.08 * s, 0.03 * s], OSSO, 8))
    # as costelas: arcos que sobem dos dois lados e se curvam para dentro; umas quebradas
    for k in range(7):
        i = 2 + k * 1.5
        p = coluna[int(i)]
        alto = 3.1 + 1.3 * math.sin((k + 0.5) / 7 * math.pi)
        abre = 1.9 + 0.5 * math.sin((k + 0.5) / 7 * math.pi)
        for lado in (-1, 1):
            if k == 6 and lado == 1:
                continue
            inc = rnd.uniform(-0.15, 0.25)
            pts = curva3(p + V(0, 0.1, lado * 0.3), p + V(inc, 0.9, lado * (abre + 0.3)),
                         p + V(inc * 2 + 0.2, alto * 0.95, lado * (abre + 0.2)), p + V(inc * 2 + 0.45, alto, lado * 0.9), 14)
            quebra = 14
            if rnd.random() < 0.35:
                quebra = rnd.randint(7, 10)
            raios = [0.19 * (1 - 0.72 * j / 14) for j in range(quebra + 1)]
            if quebra < 14:
                raios[-1] *= 0.6  # a ponta quebrada, lascada
            r = tubo(pts[:quebra + 1], raios, OSSO, 9)
            empurrar(r, 0.035, 3.0, 2, m.off + V(k, lado, 0))
            m.anexar(r)
            if quebra < 14:
                # o pedaço que caiu, no chão ao lado
                c = p + V(rnd.uniform(-0.5, 0.5), 0.1, lado * (abre + 1.3))
                m.anexar(tubo(curva(c, c + V(0.6, 0.12, lado * 0.3), c + V(1.3, 0.05, lado * 0.2), 6),
                              [0.08, 0.075, 0.07, 0.065, 0.06, 0.055, 0.05], OSSO, 8))
    # o crânio: comprido, deitado meio de lado, com as órbitas fundas, a crista e as presas
    cr = esfera(V(0, 0, 0), 1.0, OSSO, 4, (1.35, 0.62, 0.7))
    for v in cr.verts:
        c = v.co.copy()
        # o focinho afina para a frente (-x) e a nuca alarga
        f = (c.x + 1.35) / 2.7
        c.y *= 0.7 + 0.45 * f
        c.z *= 0.6 + 0.5 * f
        c.y += 0.12 * (1 - f) * (1 if c.y > 0 else 0)
        v.co = c
    cr.normal_update()
    for olho in (V(-0.25, 0.22, 0.42), V(-0.25, 0.22, -0.42)):
        for v in cr.verts:
            d = (v.co - olho).length
            if d < 0.36:
                v.co = v.co - v.normal * 0.32 * (1 - d / 0.36) ** 1.5
    for v in cr.verts:  # as narinas, na ponta
        for nar in (V(-1.28, 0.08, 0.1), V(-1.28, 0.08, -0.1)):
            d = (v.co - nar).length
            if d < 0.12:
                v.co = v.co - v.normal * 0.12 * (1 - d / 0.12)
    empurrar(cr, 0.03, 4.0, 2, m.off)
    Mcr = Matrix.Translation(V(-5.75, 0.5, 0.15)) @ Euler((R(24), R(-12), R(-8)), "XYZ").to_matrix().to_4x4()
    m.anexar(cr, Mcr)
    for lado in (-1, 1):
        # os chifres para trás, da nuca
        m.anexar(tubo(curva3(V(0.9, 0.45, lado * 0.3), V(1.6, 1.0, lado * 0.6), V(2.3, 1.0, lado * 0.9),
                             V(2.7, 0.55, lado * 1.15), 12), [0.17 * (1 - j / 13) for j in range(12)] + [0.0], OSSO, 9),
                 Mcr)
        # as presas (a mandíbula), saindo de baixo e curvando para a frente
        m.anexar(tubo(curva3(V(-0.3, -0.4, lado * 0.35), V(-0.9, -0.75, lado * 0.62), V(-1.7, -0.6, lado * 0.55),
                             V(-2.2, -0.15, lado * 0.25), 12), [0.13 * (1 - j / 13) for j in range(12)] + [0.0], OSSO,
                      9), Mcr)
        for d in range(5):  # os dentes da arcada de cima
            q = V(-0.55 - d * 0.16, -0.3, lado * (0.36 - d * 0.03))
            m.anexar(cilindro(q, q + V(-0.02, -0.17, 0), 0.04, OSSO, 6, 0.0, 0.0), Mcr)
    # ossos soltos em volta
    for i in range(6):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(3.0, 5.0)
        c = V(math.cos(a) * d - 0.5, 0.05, math.sin(a) * d)
        comp = rnd.uniform(0.6, 1.3)
        dirx = V(math.cos(a + 1.3), 0, math.sin(a + 1.3)) * comp
        m.anexar(tubo([c, c + dirx * 0.5 + V(0, 0.05, 0), c + dirx], [0.07, 0.05, 0.065], OSSO, 8))
        m.anexar(esfera(c, 0.09, OSSO, 1))
        m.anexar(esfera(c + dirx, 0.08, OSSO, 1))


# ---------------------------------------------------------------- o cristal de veio
def cristal(m):
    rnd = m.rnd
    pe = esfera(V(0, 0.05, 0), 1.0, ROCHA, 3, (2.3, 0.75, 2.0))
    empurrar(pe, 0.35, 0.9, 4, m.off)
    empurrar(pe, 0.08, 3.5, 2, m.off + V(4, 4, 4))
    cortar_baixo(pe, -0.35)
    for f in pe.faces:
        f.smooth = False
    m.anexar(pe)
    # o principal, quase em pé, e o leque em volta
    m.anexar(prisma_hex(V(0.1, 0.3, 0.0), V(0.08, 1, -0.05), 0.55, 4.6, CRISTAL, 1.6, 0.25, 0.3))
    ouro = math.pi * (3 - math.sqrt(5))
    for k in range(11):
        a = k * ouro + 0.4
        d = 0.35 + 0.95 * math.sqrt((k + 1) / 11)
        base = V(math.cos(a) * d, 0.35 + 0.25 * rnd.random(), math.sin(a) * d)
        inc = R(rnd.uniform(22, 55))
        dirv = V(math.cos(a) * math.sin(inc), math.cos(inc), math.sin(a) * math.sin(inc))
        r = rnd.uniform(0.2, 0.46)
        h = rnd.uniform(1.3, 3.6) * (1.15 if k < 4 else 0.85)
        m.anexar(prisma_hex(base - dirv * 0.3, dirv, r, h, CRISTAL, rnd.uniform(1.2, 2.0), rnd.uniform(-0.3, 0.3),
                            rnd.uniform(0, 1)))
    # os cacos no chão, em volta
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(2.4, 3.8)
        base = V(math.cos(a) * d, -0.05, math.sin(a) * d)
        dirv = V(rnd.uniform(-0.6, 0.6), 1, rnd.uniform(-0.6, 0.6))
        m.anexar(prisma_hex(base, dirv, rnd.uniform(0.07, 0.16), rnd.uniform(0.25, 0.8), CRISTAL, 1.5, 0.0,
                            rnd.uniform(0, 1), 0.006))
    for k in range(5):  # pedras soltas
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(2.2, 3.6)
        s = esfera(V(math.cos(a) * d, 0.0, math.sin(a) * d), rnd.uniform(0.2, 0.4), ROCHA, 2, (1.2, 0.7, 1.0))
        empurrar(s, 0.08, 3.0, 2, m.off + V(k, 0, 0))
        for f in s.faces:
            f.smooth = False
        m.anexar(s)


# ---------------------------------------------------------------- o ninho abandonado
def ninho(m):
    rnd = m.rnd
    monte = esfera(V(0, 0, 0), 1.0, TERRA, 5, (4.1, 3.2, 4.1))
    cortar_baixo(monte, -0.35)
    # o barro em camadas, empelotado
    for v in monte.verts:
        c = v.co.copy()
        n = ruido(c, 0.35, 4, m.off)
        camadas = 0.05 * math.sin(c.y * 7.0 + 2.0 * ruido(c, 0.9, 2, m.off + V(5, 5, 5)))
        lado = V(c.x, 0, c.z)
        if lado.length > 0.01:
            c += lado.normalized() * (0.45 * n + camadas) * min(1.0, c.y / 1.2 + 0.4)
        c.y += 0.3 * n
        v.co = c
    monte.normal_update()
    # as bocas: um poço fundo com a borda levantada
    bocas = []
    for k in range(6):
        a = k * math.tau / 6 + rnd.uniform(-0.3, 0.3)
        el = rnd.uniform(0.35, 0.85)
        bocas.append((V(math.cos(a) * math.cos(el), math.sin(el), math.sin(a) * math.cos(el)), rnd.uniform(0.6, 0.85)))
    bocas.append((V(0.15, 1.0, -0.1).normalized(), 1.35))  # o topo arrombado
    centros = []
    for dirv, rb in bocas:
        # o ponto da superfície nessa direção
        melhor = max(monte.verts, key=lambda v: v.co.normalized().dot(dirv) if v.co.length > 0.1 else -2)
        c = melhor.co.copy()
        nrm = melhor.normal.copy()
        centros.append((c, nrm, rb))
        for v in monte.verts:
            d = (v.co - c).length
            if d < rb:
                v.co = v.co - nrm * (rb * 1.7) * (1 - (d / rb) ** 2)
            elif d < rb * 1.9:
                v.co = v.co + nrm * 0.22 * rb * math.sin((d - rb) / (rb * 0.9) * math.pi)
    # um lado desabou: o barro afundou numa cova larga
    caiu = V(-0.6, 0.45, 0.66).normalized()
    for v in monte.verts:
        d = v.co.normalized().dot(caiu) if v.co.length > 0.1 else -1
        if d > 0.86:
            k = (d - 0.86) / 0.14
            v.co = v.co * (1 - 0.32 * math.sin(min(1.0, k * 1.6) * math.pi * 0.5))
    empurrar(monte, 0.05, 3.5, 2, m.off + V(1, 1, 1))
    m.anexar(monte)
    # os pedaços da crosta que caíram do lado desabado
    for k in range(7):
        c = caiu * 4.3 + V(rnd.uniform(-1.4, 1.4), 0.0, rnd.uniform(-1.4, 1.4))
        c.y = 0.05
        pl = caixa(V(0, 0, 0), V(rnd.uniform(0.4, 0.9), rnd.uniform(0.12, 0.22), rnd.uniform(0.35, 0.7)), TERRA, 0.04,
                   cortes=2)
        empurrar(pl, 0.07, 3.0, 2, m.off + c)
        m.anexar(pl, Matrix.Translation(c) @ Euler((rnd.uniform(-0.5, 0.5), rnd.uniform(0, 6.3), rnd.uniform(-0.5, 0.5)),
                                                   "XYZ").to_matrix().to_4x4())
    # o escuro lá dentro de cada boca
    for c, nrm, rb in centros:
        m.anexar(esfera(c - nrm * rb * 1.75, rb * 0.72, FURO, 2))
    # as cascas de ovo quebradas, e umas cascas de inseto
    for k in range(9):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(4.2, 6.2)
        c = V(math.cos(a) * d, 0.0, math.sin(a) * d)
        ov = esfera(V(0, 0, 0), 1.0, CASCA, 3, (0.32, 0.45, 0.32))
        corte = rnd.uniform(-0.15, 0.25)
        fora = [v for v in ov.verts if v.co.y > corte + 0.08 * ruido(v.co, 9.0, 1, m.off + V(k, 0, 0))]
        bmesh.ops.delete(ov, geom=fora, context="VERTS")
        cs = esfera(V(0, 0, 0), 1.0, CASCA, 3, (0.3, 0.43, 0.3))  # a parede de dentro (a casca tem espessura)
        fora = [v for v in cs.verts if v.co.y > corte + 0.08 * ruido(v.co, 9.0, 1, m.off + V(k, 0, 0))]
        bmesh.ops.delete(cs, geom=fora, context="VERTS")
        bmesh.ops.reverse_faces(cs, faces=list(cs.faces))
        Mo = Matrix.Translation(c + V(0, 0.1, 0)) @ Euler((rnd.uniform(1.6, 2.6), rnd.uniform(0, 6.3), 0), "XYZ") \
            .to_matrix().to_4x4()
        m.anexar(ov, Mo)
        m.anexar(cs, Mo)
    for k in range(4):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(4.5, 6.0)
        c = V(math.cos(a) * d, 0.05, math.sin(a) * d)
        pl = esfera(V(0, 0, 0), 1.0, INSETO, 2, (0.55, 0.14, 0.38))
        fora = [v for v in pl.verts if v.co.y < -0.02]
        bmesh.ops.delete(pl, geom=fora, context="VERTS")
        m.anexar(pl, Matrix.Translation(c) @ Euler((0, rnd.uniform(0, 6.3), rnd.uniform(-0.3, 0.3)), "XYZ")
                 .to_matrix().to_4x4())


# ---------------------------------------------------------------- a pedra marcada
def pedra(m):
    rnd = m.rnd
    lado, alto, fundo = 2.2, 7.2, 0.95
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=V(lado, alto, fundo), verts=t.verts)
    bmesh.ops.translate(t, vec=V(0, alto * 0.5 - 0.4, 0), verts=t.verts)
    bmesh.ops.subdivide_edges(t, edges=list(t.edges), cuts=5, use_grid_fill=True)
    # afina para cima, com o topo inclinado
    deformar(t, lambda c: V(c.x * (1 - 0.14 * max(0.0, c.y) / alto), c.y - 0.35 * (c.x / lado + 0.5) * max(0.0, c.y)
                            / alto, c.z * (1 - 0.1 * max(0.0, c.y) / alto)))
    # as lascas nas quinas
    for k in range(6):
        y = rnd.uniform(0.5, alto - 0.5)
        sx = rnd.choice((-1, 1))
        sz = rnd.choice((-1, 1))
        p = V(sx * lado * 0.45, y, sz * fundo * 0.42)
        nrm = V(sx * rnd.uniform(0.6, 1), rnd.uniform(-0.4, 0.4), sz * rnd.uniform(0.6, 1)).normalized()
        bmesh.ops.bisect_plane(t, geom=list(t.verts) + list(t.edges) + list(t.faces), plane_co=p, plane_no=nrm,
                               clear_outer=True)
        aresta = [e for e in t.edges if len(e.link_faces) == 1]
        if aresta:
            bmesh.ops.holes_fill(t, edges=aresta, sides=0)
    t.normal_update()
    empurrar(t, 0.05, 1.1, 4, m.off)
    _mat(t, PEDRA)
    _chanfro(t, 0.03, 1, 40)
    Mp = Matrix.Translation(V(0, 0, 0)) @ Euler((R(4), 0, R(3)), "XYZ").to_matrix().to_4x4()
    m.anexar(t, Mp)
    # os sinais: uma coluna de sete, na face da frente (z+), feitos de arcos, traços e pontos acesos
    z = fundo * 0.5 + 0.005

    def traco(a, b, larg=0.045):
        a, b = Vector(a), Vector(b)
        d = b - a
        c = (a + b) * 0.5
        ang = math.atan2(d.y, d.x)
        return caixa(c, V(d.length + larg, larg, 0.05), GLIFO, 0.008, giro=(0, 0, ang))

    def arco(c, r, a0, a1, n=10):
        return tubo([V(c.x + math.cos(a0 + (a1 - a0) * i / n) * r, c.y + math.sin(a0 + (a1 - a0) * i / n) * r, c.z)
                     for i in range(n + 1)], [0.024] * (n + 1), GLIFO, 6, liso=False, ponta=False)

    def ponto(c):
        return cilindro(V(c.x, c.y, c.z - 0.02), V(c.x, c.y, c.z + 0.02), 0.05, GLIFO, 8)

    y = 1.35
    for k in range(7):
        c = V(rnd.uniform(-0.05, 0.05), y, z)
        forma = k % 4 if k < 6 else 4
        if forma == 0:
            m.anexar(arco(c, 0.28, 0, math.tau, 16), Mp)
            m.anexar(ponto(c), Mp)
            m.anexar(traco(c + V(-0.45, 0, 0), c + V(-0.3, 0, 0)), Mp)
        elif forma == 1:
            m.anexar(traco(c + V(-0.35, -0.2, 0), c + V(0.35, -0.2, 0)), Mp)
            m.anexar(traco(c + V(-0.2, 0.05, 0), c + V(0.2, 0.05, 0)), Mp)
            m.anexar(arco(c + V(0, 0.05, 0), 0.25, 0, math.pi, 8), Mp)
        elif forma == 2:
            m.anexar(traco(c + V(0, -0.3, 0), c + V(0, 0.3, 0)), Mp)
            m.anexar(traco(c + V(0, 0.3, 0), c + V(0.25, 0.08, 0)), Mp)
            m.anexar(traco(c + V(0, 0.0, 0), c + V(-0.25, -0.22, 0)), Mp)
            m.anexar(ponto(c + V(0.25, -0.22, 0)), Mp)
        elif forma == 3:
            m.anexar(arco(c, 0.22, R(200), R(340), 8), Mp)
            m.anexar(arco(c + V(0, 0.12, 0), 0.14, R(20), R(160), 6), Mp)
            for d in (-0.18, 0, 0.18):
                m.anexar(ponto(c + V(d, -0.32, 0)), Mp)
        else:
            m.anexar(arco(c, 0.32, 0, math.tau, 18), Mp)
            m.anexar(arco(c, 0.17, 0, math.tau, 12), Mp)
            for i in range(4):
                a = R(45 + 90 * i)
                m.anexar(traco(c + V(math.cos(a) * 0.36, math.sin(a) * 0.36, 0),
                               c + V(math.cos(a) * 0.52, math.sin(a) * 0.52, 0)), Mp)
        y += 0.8 if k < 5 else 0.85
    # o traço comprido do lado, de cima a baixo
    m.anexar(traco(V(-0.68, 1.2, z), V(-0.62, 5.6, z), 0.04), Mp)
    # o pedaço que caiu e as pedras em volta do pé
    q = caixa(V(0, 0, 0), V(1.0, 1.5, 0.7), PEDRA, 0.05, cortes=2)
    empurrar(q, 0.06, 1.5, 3, m.off + V(2, 2, 2))
    m.anexar(q, Matrix.Translation(V(1.9, 0.2, 1.3)) @ Euler((R(78), R(30), R(10)), "XYZ").to_matrix().to_4x4())
    m.anexar(traco(V(-0.25, 0.2, 0.36), V(0.2, 0.25, 0.36)),
             Matrix.Translation(V(1.9, 0.2, 1.3)) @ Euler((R(78), R(30), R(10)), "XYZ").to_matrix().to_4x4())
    for k in range(10):
        a = k * math.tau / 10 + rnd.uniform(-0.2, 0.2)
        d = rnd.uniform(1.9, 2.7)
        s = esfera(V(math.cos(a) * d, -0.08, math.sin(a) * d), rnd.uniform(0.25, 0.5), ROCHA, 2,
                   (1.3, 0.45, 1.0))
        empurrar(s, 0.07, 3.0, 2, m.off + V(k, 1, 0))
        for f in s.faces:
            f.smooth = False
        m.anexar(s)


# ---------------------------------------------------------------- a poça de resina
def inseto(m, Mi, s=1.0, pernas_para_cima=False):
    for c, r, esc in ((V(0.0, 0, 0), 0.09, (1.0, 0.75, 0.8)), (V(0.2, 0.01, 0), 0.14, (1.25, 0.7, 0.85)),
                      (V(-0.15, 0.02, 0), 0.07, (1.0, 0.85, 0.9))):
        m.anexar(esfera(c * s, r * s, INSETO, 2, esc), Mi)
    for lado in (-1, 1):
        for k in range(3):
            raiz = V(-0.04 + k * 0.07, 0.0, lado * 0.06) * s
            y = 0.18 if pernas_para_cima else 0.05
            m.anexar(tubo([raiz, raiz + V(0.04, y, lado * 0.16) * s, raiz + V(0.08 - k * 0.08, -0.02, lado * 0.28) * s],
                          [0.016 * s, 0.013 * s, 0.008 * s], INSETO, 5), Mi)
    for lado in (-1, 1):
        asa = caixa(V(0.16, 0.06, lado * 0.12) * s, V(0.32, 0.005, 0.11) * s, INSETO, 0.0, giro=(0, lado * 0.4, 0))
        m.anexar(asa, Mi)


def resina(m):
    rnd = m.rnd
    # a poça: um disco orgânico, mais alto no meio, com a borda em gomos
    t = bmesh.new()
    n_lados, n_aneis = 56, 9
    centro = t.verts.new(V(0, 0.3, 0))
    aneis = []
    for k in range(1, n_aneis + 1):
        f = k / n_aneis
        anel = []
        for i in range(n_lados):
            a = i * math.tau / n_lados
            rb = 4.0 * (1 + 0.16 * noise.noise(V(math.cos(a), math.sin(a), 0) * 1.6 + m.off)
                        + 0.06 * math.sin(a * 5 + 1))
            r = rb * f
            y = 0.3 * (1 - f ** 3.5) + 0.03 * noise.noise(V(math.cos(a) * r, math.sin(a) * r, 0) * 1.4 + m.off)
            if k == n_aneis:
                y = -0.06
            anel.append(t.verts.new(V(math.cos(a) * r, y, math.sin(a) * r)))
        aneis.append(anel)
    for i in range(n_lados):
        j = (i + 1) % n_lados
        t.faces.new((centro, aneis[0][j], aneis[0][i]))
    for k in range(n_aneis - 1):
        for i in range(n_lados):
            j = (i + 1) % n_lados
            t.faces.new((aneis[k][i], aneis[k][j], aneis[k + 1][j], aneis[k + 1][i]))
    bmesh.ops.recalc_face_normals(t, faces=list(t.faces))
    t.normal_update()
    if t.faces[0].normal.y < 0:
        bmesh.ops.reverse_faces(t, faces=list(t.faces))
    _mat(t, RESINA, True)
    m.anexar(t)
    # o monte que escorreu do chão, de lado, com os pingos
    # a rocha rachada de onde a resina escorre, e o monte que escorreu dela
    pr = esfera(V(2.5, 0.2, -1.6), 1.0, ROCHA, 3, (1.3, 0.95, 1.0))
    empurrar(pr, 0.25, 1.4, 3, m.off + V(3, 0, 0))
    cortar_baixo(pr, -0.2)
    for f in pr.faces:
        f.smooth = False
    m.anexar(pr)
    b = esfera(V(1.9, 0.25, -1.05), 1.0, RESINA, 4, (1.35, 0.55, 1.0))
    for v in b.verts:  # escorre: mais alto do lado da rocha, baixando para a poça
        c = v.co.copy()
        lado = (c - V(1.9, 0.25, -1.05)).dot(V(0.6, 0, -0.55).normalized())
        if c.y > 0.2:
            c.y += 0.45 * max(0.0, lado) + 0.12 * ruido(c, 1.6, 3, m.off + V(7, 0, 0))
        v.co = c
    empurrar(b, 0.06, 2.4, 2, m.off + V(1, 2, 3))
    cortar_baixo(b, 0.0)
    m.anexar(b)
    for k in range(6):  # os pingos que escorrem pela rocha
        a = R(-60 + k * 22)
        c = V(2.5, 0.0, -1.6) + V(math.cos(a), 0, math.sin(a)) * 1.15
        top = c + V(0, 0.75 + 0.2 * math.sin(k * 1.7), 0)
        m.anexar(tubo([top, top.lerp(c, 0.5) + V(0, 0, 0), c + V(0, 0.08, 0)], [0.05, 0.08, 0.13], RESINA, 8,
                      ponta=False))
    # as bolhas, umas estouradas (só o anel)
    for k in range(16):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.3, 3.2)
        c = V(math.cos(a) * d, 0.3 * (1 - (d / 4.0) ** 3.5) - 0.02, math.sin(a) * d)
        r = rnd.uniform(0.07, 0.3)
        if rnd.random() < 0.3:
            m.anexar(tubo([c + V(math.cos(i * math.tau / 12) * r, 0.02, math.sin(i * math.tau / 12) * r)
                           for i in range(13)], [0.025] * 13, RESINA, 6, ponta=False))
        else:
            b = esfera(c, r, RESINA, 2, (1, 0.7, 1))
            cortar_baixo(b, c.y - 0.02)
            m.anexar(b)
    # os insetos presos (dentro, logo abaixo da superfície) e um grande afundando, com as pernas para fora
    for k in range(6):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.6, 3.0)
        y = 0.3 * (1 - (d / 4.0) ** 3.5) - 0.13
        Mi = Matrix.Translation(V(math.cos(a) * d, y, math.sin(a) * d)) @ Euler((rnd.uniform(-0.3, 0.3),
                                                                                 rnd.uniform(0, 6.3), 0.0), "XYZ")\
            .to_matrix().to_4x4()
        inseto(m, Mi, rnd.uniform(0.9, 1.4))
    Mg = Matrix.Translation(V(-1.4, 0.18, 1.1)) @ Euler((R(160), R(40), R(12)), "XYZ").to_matrix().to_4x4()
    inseto(m, Mg, 3.0, True)


TIPOS = {"sonda": (sonda, 3), "ossada": (ossada, 5), "cristal": (cristal, 7), "ninho": (ninho, 11),
         "pedra": (pedra, 13), "resina": (resina, 17)}


# ---------------------------------------------------------------- montar, sombrear e exportar
_mats = {}


def material(nome):
    if nome in _mats:
        return _mats[nome]
    mt = bpy.data.materials.new(nome)
    mt.use_nodes = True
    p = mt.node_tree.nodes["Principled BSDF"]
    cor, metal, aspero, luz = CORES[nome]
    p.inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = aspero
    if luz > 0:
        p.inputs["Emission Color"].default_value = (*cor, 1)
        p.inputs["Emission Strength"].default_value = luz
    # a cor dos vértices (a oclusão) multiplica a cor, para a prévia e para o exportador levar o atributo
    attr = mt.node_tree.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    mult = mt.node_tree.nodes.new("ShaderNodeMix")
    mult.data_type = "RGBA"
    mult.blend_type = "MULTIPLY"
    mult.inputs[0].default_value = 1.0
    mult.inputs[6].default_value = (*[c ** 2.2 for c in cor], 1)
    mt.node_tree.links.new(attr.outputs["Color"], mult.inputs[7])
    mt.node_tree.links.new(mult.outputs[2], p.inputs["Base Color"])
    _mats[nome] = mt
    return mt


def oclusao(bm, raios=14, longe=2.5):
    """A oclusão de cada vértice: quantos raios da meia-esfera em volta da normal batem em algo (o chão conta)."""
    bm.normal_update()
    arvore = BVHTree.FromBMesh(bm)
    rnd = random.Random(1)
    dirs = []
    for i in range(raios):
        # espiral de Fibonacci na esfera
        y = 1 - (i + 0.5) / raios * 2
        r = math.sqrt(1 - y * y)
        a = i * math.pi * (3 - math.sqrt(5))
        dirs.append(V(math.cos(a) * r, y, math.sin(a) * r))
    ao = {}
    for v in bm.verts:
        n = v.normal
        if n.length < 0.5:
            ao[v.index] = 1.0
            continue
        livre = 0
        conta = 0
        for d in dirs:
            if d.dot(n) < 0.05:
                d = -d
            conta += 1
            o = v.co + n * 0.015
            if o.y + d.y * 0.4 < -0.05 and d.y < 0:  # o chão
                continue
            hit = arvore.ray_cast(o, d, longe)
            if hit[0] is None:
                livre += 1
        ao[v.index] = livre / max(conta, 1)
    return ao


def objeto(m):
    bm = m.bm
    bm.verts.index_update()
    ao = oclusao(bm)
    me = bpy.data.meshes.new(m.nome)
    camada = bm.verts.layers.float_color.new("Col")
    for v in bm.verts:
        a = 0.22 + 0.78 * ao[v.index] ** 1.3
        var = 0.9 + 0.1 * noise.noise(v.co * 1.7 + m.off)
        v[camada] = (a * var, a * var, a * var, 1.0)
    # as arestas vivas separadas (sombra reta nas quinas); a cor vai junto com o vértice copiado
    vivas = [e for e in bm.edges if len(e.link_faces) == 2 and (e.calc_face_angle(0) > R(80) or (
        e.calc_face_angle(0) > R(40) and not all(f.smooth for f in e.link_faces)))]
    bmesh.ops.split_edges(bm, edges=vivas)
    bm.to_mesh(me)
    me.transform(G2B.to_4x4())
    for nm in MATS:
        me.materials.append(material(nm))
    for ca in list(me.color_attributes):
        print("  cor:", ca.name, ca.data_type, ca.domain)
    for ca in [c for c in me.color_attributes if c.name != "Col"]:
        me.color_attributes.remove(ca)
    if me.color_attributes.get("Col"):
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.active_color_index
    ob = bpy.data.objects.new(m.nome, me)
    col.objects.link(ob)
    return ob


def construir(nome):
    f, semente = TIPOS[nome]
    m = Modelo(nome, semente)
    f(m)
    bmesh.ops.remove_doubles(m.bm, verts=list(m.bm.verts), dist=0.0005)
    return objeto(m)


def exportar():
    os.makedirs(SAIDA, exist_ok=True)
    for nome in TIPOS:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob)
        ob = construir(nome)
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        caminho = os.path.join(SAIDA, nome + ".glb")
        kw = dict(filepath=caminho, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                  export_image_format="NONE")
        try:
            bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
        except TypeError:
            bpy.ops.export_scene.gltf(export_colors=True, **kw)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        bb = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
        xs = [b.x for b in bb]
        ys = [b.y for b in bb]
        zs = [b.z for b in bb]
        print("ok %s: %d triângulos, %.1f × %.1f m, %.1f m de alto" % (caminho, tris, max(xs) - min(xs),
                                                                       max(ys) - min(ys), max(zs) - min(zs)))


if MODO == "exportar":
    exportar()


def previa():
    """As seis numa folha (EEVEE), cada uma de um ângulo de três quartos, com um robô de 1,2 m (um cilindro) ao lado."""
    import numpy as np
    scene = bpy.context.scene
    PW, PH = 640, 480
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = PW
    scene.render.resolution_y = PH
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
        scene.eevee.taa_render_samples = 24
    except Exception as ex:
        print("eevee", ex)
    world = bpy.data.worlds.new("ceu")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.28, 0.24, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.7
    tmp = SAIDA + "_vistas"
    os.makedirs(tmp, exist_ok=True)
    so = argv[2:] if len(argv) > 2 else list(TIPOS)
    imgs = []
    for nome in so:
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob)
        ob = construir(nome)
        chao = bpy.data.objects.new("chao", bpy.data.meshes.new("chao"))
        bm = bmesh.new()
        bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=40.0)
        bm.to_mesh(chao.data)
        bm.free()
        mc = bpy.data.materials.new("chao_previa")
        mc.use_nodes = True
        mc.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.21, 0.13, 0.09, 1)
        mc.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
        chao.data.materials.append(mc)
        col.objects.link(chao)
        robo = bpy.data.objects.new("robo", bpy.data.meshes.new("robo"))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.25, radius2=0.25, depth=1.2)
        bmesh.ops.translate(bm, vec=Vector((0, 0, 0.6)), verts=bm.verts)
        bm.to_mesh(robo.data)
        bm.free()
        robo.data.materials.append(material("laranja"))
        robo.location = G2B @ V(4.5, 0, 3.5)
        col.objects.link(robo)
        for nm, tipo, loc, en, cor in (("sol", "SUN", (-6, 4, 9), 3.5, (1.0, 0.9, 0.78)),
                                       ("ceu", "SUN", (6, -5, 6), 0.8, (0.6, 0.7, 1.0))):
            d = bpy.data.lights.new(nm, tipo)
            d.energy = en
            d.color = cor
            o = bpy.data.objects.new(nm, d)
            o.location = loc
            o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
            col.objects.link(o)
        cam_d = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_d)
        col.objects.link(cam)
        scene.camera = cam
        alto = max((ob.matrix_world @ Vector(c)).z for c in ob.bound_box)
        larg = max(abs((ob.matrix_world @ Vector(c)).x) for c in ob.bound_box)
        dist = max(alto * 1.1, larg) * 1.55 + 2
        de = V(-dist * 0.75, alto * 0.55 + dist * 0.28, dist * 0.8)
        para = V(0, alto * 0.38, 0)
        cam.location = G2B @ de
        cam.rotation_euler = (G2B @ (para - de)).to_track_quat("-Z", "Y").to_euler()
        cam_d.lens = 35
        caminho = os.path.join(tmp, nome + ".png")
        scene.render.filepath = caminho
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(caminho)
        px = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)
        imgs.append(px)
    cols = 3 if len(imgs) > 2 else len(imgs)
    linhas = math.ceil(len(imgs) / cols)
    folha = np.zeros((PH * linhas, PW * cols, 4), dtype=np.float32)
    for i, px in enumerate(imgs):
        lin = linhas - 1 - i // cols
        folha[lin * PH:(lin + 1) * PH, (i % cols) * PW:(i % cols + 1) * PW] = px
    out = bpy.data.images.new("folha", PW * cols, PH * linhas, alpha=True)
    out.pixels[:] = folha.ravel()
    out.filepath_raw = SAIDA + "_folha.png"
    out.file_format = "PNG"
    out.save()
    print("folha", out.filepath_raw)


if MODO == "previa":
    previa()
