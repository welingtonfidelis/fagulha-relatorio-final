#!/usr/bin/env python3
"""Gerador hard-surface em Blender para a base A3 (assets/base/*.glb).

Substitui os prismas lisos de tools/base_glb.py por modelos industriais/aeroespaciais
alinhados ao nível de detalhe da RECON-02, mantendo exatamente a hierarquia de nós,
marcas e materiais esperados por scripts/jogo/base_nave.gd.

Coordenadas de trabalho: Godot (Y cima, -Z frente, +X direita).
Conversão para Blender antes da exportação glTF (export_yup=True):
  G2B: (gx, gy, gz) -> (gx, -gz, gy)

Executar:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/base_blender.py
"""
import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

R = math.radians
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "base")

# Godot (x, y, z) -> Blender (x, -z, y); com export_yup=True volta exatamente para Godot (x, y, z).
G2B = Matrix(((1.0, 0.0, 0.0), (0.0, 0.0, -1.0), (0.0, 1.0, 0.0)))

MATS = [
    "casco",
    "escuro",
    "grafite",
    "laranja",
    "metal",
    "listras",
    "ouro",
    "solar",
    "vidro",
    "furo",
    "luz_azul",
    "luz_fogo",
    "cristal",
    "impresso",
]
M_IDX = {nome: i for i, nome in enumerate(MATS)}

CORES_PREVIA = {
    "casco": ((0.80, 0.79, 0.75), 0.35, 0.55, 0.0),
    "escuro": ((0.18, 0.18, 0.20), 0.60, 0.45, 0.0),
    "grafite": ((0.24, 0.25, 0.28), 0.55, 0.46, 0.0),
    "laranja": ((0.92, 0.45, 0.14), 0.25, 0.50, 0.0),
    "metal": ((0.44, 0.45, 0.48), 0.85, 0.30, 0.0),
    "listras": ((0.95, 0.55, 0.10), 0.20, 0.55, 0.0),
    "ouro": ((0.84, 0.63, 0.20), 0.88, 0.26, 0.0),
    "solar": ((0.08, 0.15, 0.28), 0.75, 0.22, 0.0),
    "vidro": ((0.14, 0.20, 0.26), 0.85, 0.10, 0.0),
    "furo": ((0.04, 0.04, 0.05), 0.10, 0.92, 0.0),
    "luz_azul": ((0.35, 0.85, 1.00), 0.00, 0.40, 3.0),
    "luz_fogo": ((1.00, 0.48, 0.16), 0.00, 0.40, 3.0),
    "cristal": ((0.35, 0.85, 1.00), 0.10, 0.25, 2.0),
    "impresso": ((0.41, 0.39, 0.37), 0.18, 0.88, 0.0),
}

DOBRA_R = 4.4
DOBRA_Y = 11.2
PORTA_PIVO = (0.0, 3.4, -4.3)
ARANHA_K = 2.6


def limpar_cena():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    for ma in list(bpy.data.materials):
        bpy.data.materials.remove(ma)


_mats_cache = {}


def material(nome):
    if nome in _mats_cache:
        return _mats_cache[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    cor, metal, aspero, luz = CORES_PREVIA[nome]
    p.inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1.0)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = aspero
    if luz > 0.0:
        if "Emission Color" in p.inputs:
            p.inputs["Emission Color"].default_value = (*cor, 1.0)
        if "Emission Strength" in p.inputs:
            p.inputs["Emission Strength"].default_value = luz
    _mats_cache[nome] = m
    return m


class NoBuilder:
    def __init__(self, nome, pivo=(0.0, 0.0, 0.0), pai=None, rot_godot=None, vazio=False):
        self.nome = nome
        self.pivo = Vector(pivo)
        self.pai = pai
        self.rot_godot = rot_godot
        self.vazio = vazio
        self.bm = None if vazio else bmesh.new()

    def anexar(self, t):
        if self.vazio:
            t.free()
            return
        me = bpy.data.meshes.new("_tmp")
        t.to_mesh(me)
        t.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)


def _prep(t, mat_nome, smooth=False, bevel=0.0, bevel_ang=35.0, inset=0.0, inset_area=0.0, inset_depth=0.02):
    mi = M_IDX[mat_nome]
    t.normal_update()
    if bevel > 0.0:
        arestas = [e for e in t.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(bevel_ang)]
        if arestas:
            bmesh.ops.bevel(
                t,
                geom=arestas,
                offset=bevel,
                offset_type="OFFSET",
                segments=1,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
    if inset > 0.0:
        t.normal_update()
        fs = [f for f in t.faces if f.calc_area() > inset_area]
        if fs:
            bmesh.ops.inset_individual(t, faces=fs, thickness=inset, depth=-inset_depth, use_even_offset=True)
    for f in t.faces:
        f.material_index = mi
        f.smooth = smooth


def _xform(t, mat4):
    bmesh.ops.transform(t, matrix=mat4, verts=t.verts)


def box(no, center, size, mat, bevel=0.03, rot=(0.0, 0.0, 0.0), inset=0.0, inset_area=0.15, inset_depth=0.02):
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector(size), verts=t.verts)
    b = min(bevel, min(size) * 0.42) if bevel > 0.0 else 0.0
    _prep(t, mat, smooth=False, bevel=b, inset=inset, inset_area=inset_area, inset_depth=inset_depth)
    M = Matrix.Translation(Vector(center)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    _xform(t, M)
    no.anexar(t)


def cyl(no, a, b, r0, mat, r1=None, n=16, bevel=0.0, smooth=True):
    va = Vector(a)
    vb = Vector(b)
    d = vb - va
    if d.length < 1e-5:
        return
    t = bmesh.new()
    bmesh.ops.create_cone(
        t,
        cap_ends=True,
        cap_tris=False,
        segments=n,
        radius1=r0,
        radius2=r0 if r1 is None else r1,
        depth=d.length,
    )
    _prep(t, mat, smooth=smooth, bevel=bevel, bevel_ang=45.0)
    if smooth:
        t.normal_update()
        for f in t.faces:
            if abs(f.normal.z) > 0.92:
                f.smooth = False
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    _xform(t, Matrix.Translation((va + vb) * 0.5) @ rot)
    no.anexar(t)


def prism(no, center_base, r0, r1, h, n, mat, fase=0.0, bevel=0.025, smooth=False):
    """Prisma vertical em Godot Y de center_base.y até center_base.y + h."""
    c = Vector(center_base)
    t = bmesh.new()
    bmesh.ops.create_cone(
        t,
        cap_ends=True,
        cap_tris=False,
        segments=n,
        radius1=r0,
        radius2=r1,
        depth=h,
    )
    _prep(t, mat, smooth=smooth, bevel=bevel, bevel_ang=40.0)
    M = (
        Matrix.Translation(Vector((c.x, c.y + h * 0.5, c.z)))
        @ Matrix.Rotation(fase, 4, "Y")
        @ Matrix.Rotation(R(-90.0), 4, "X")
    )
    _xform(t, M)
    no.anexar(t)


def strut(no, a, b, w, h, mat, bevel=0.015, rot_roll=0.0):
    """Viga retangular chanfrada de a até b."""
    va = Vector(a)
    vb = Vector(b)
    d = vb - va
    L = d.length
    if L < 1e-5:
        return
    t = bmesh.new()
    bmesh.ops.create_cube(t, size=1.0)
    bmesh.ops.scale(t, vec=Vector((w, h, L)), verts=t.verts)
    b_lim = min(bevel, w * 0.35, h * 0.35)
    _prep(t, mat, smooth=False, bevel=b_lim)
    dir_n = d.normalized()
    up = Vector((0.0, 1.0, 0.0)) if abs(dir_n.y) < 0.96 else Vector((1.0, 0.0, 0.0))
    quat_dir = dir_n.to_track_quat("Z", "Y")
    M = Matrix.Translation((va + vb) * 0.5) @ quat_dir.to_matrix().to_4x4() @ Matrix.Rotation(rot_roll, 4, "Z")
    _xform(t, M)
    no.anexar(t)


def loft_rings(no, rings, mat, smooth=False, cap=True, bevel=0.0):
    """Loft fechado entre uma lista de anéis [(x, y, z), ...] com mesmo nº de pontos."""
    t = bmesh.new()
    b_rings = [[t.verts.new(Vector(p)) for p in ring] for ring in rings]
    n = len(b_rings[0])
    for i in range(len(b_rings) - 1):
        r_a = b_rings[i]
        r_b = b_rings[i + 1]
        for k in range(n):
            k2 = (k + 1) % n
            t.faces.new([r_a[k], r_a[k2], r_b[k2], r_b[k]])
    if cap and n >= 3:
        t.faces.new(list(reversed(b_rings[0])))
        t.faces.new(b_rings[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _prep(t, mat, smooth=smooth, bevel=bevel)
    no.anexar(t)


def esfera(no, c, r, mat, n=14):
    t = bmesh.new()
    bmesh.ops.create_uvsphere(t, u_segments=n, v_segments=max(6, n // 2), radius=r)
    _prep(t, mat, smooth=True)
    _xform(t, Matrix.Translation(Vector(c)))
    no.anexar(t)


def torre_trelica(no, a, b, raio, bays, r_tube, mat_chords, mat_brace=None):
    """Torre treliçada quadrada de a até b com 4 montantes e contraventamentos em X."""
    mat_brace = mat_brace or mat_chords
    va = Vector(a)
    vb = Vector(b)
    d = vb - va
    L = d.length
    if L < 1e-4:
        return
    ez = d.normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(ez.z) < 0.9 else Vector((1.0, 0.0, 0.0))
    ex = ez.cross(ref).normalized()
    ey = ex.cross(ez).normalized()
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def pt(f, sx, sy):
        return va + d * f + (ex * sx + ey * sy) * raio

    for sx, sy in corners:
        cyl(no, pt(0.0, sx, sy), pt(1.0, sx, sy), r_tube, mat_chords, n=8, smooth=False)
    for i in range(bays):
        f0 = i / bays
        f1 = (i + 1) / bays
        for k in range(4):
            c0 = corners[k]
            c1 = corners[(k + 1) % 4]
            cyl(no, pt(f1, c0[0], c0[1]), pt(f1, c1[0], c1[1]), r_tube * 0.72, mat_brace, n=6, smooth=False)
            p0 = pt(f0, c0[0], c0[1])
            p1 = pt(f1, c1[0], c1[1])
            p2 = pt(f0, c1[0], c1[1])
            p3 = pt(f1, c0[0], c0[1])
            cyl(no, p0, p1, r_tube * 0.58, mat_brace, n=6, smooth=False)
            if i % 2 == 0:
                cyl(no, p2, p3, r_tube * 0.52, mat_brace, n=6, smooth=False)


def prato_parabolico(no, centro, direcao, raio, prof, mat_dish, mat_feed):
    """Antena parabólica côncava virada para `direcao`."""
    c = Vector(centro)
    ez = Vector(direcao).normalized()
    ref = Vector((0.0, 1.0, 0.0)) if abs(ez.y) < 0.9 else Vector((1.0, 0.0, 0.0))
    ex = ref.cross(ez).normalized()
    ey = ez.cross(ex).normalized()
    n_seg = 18
    aneis_frente = []
    aneis_costas = []
    for s in (0.18, 0.5, 0.82, 1.0):
        rr = raio * s
        zz = prof * (s * s)
        ring_f = []
        ring_b = []
        for k in range(n_seg):
            a = k * math.tau / n_seg
            v_xy = ex * (math.cos(a) * rr) + ey * (math.sin(a) * rr)
            ring_f.append(c + v_xy + ez * zz)
            ring_b.append(c + v_xy + ez * (zz - 0.08))
        aneis_frente.append(ring_f)
        aneis_costas.append(ring_b)
    # Montar a concha fechada: frente + borda + costas
    rings = list(aneis_frente) + list(reversed(aneis_costas))
    loft_rings(no, rings, mat_dish, smooth=True, cap=False)
    # Hub central e haste do receptor
    foco = c + ez * (prof + 0.55)
    cyl(no, c - ez * 0.12, c + ez * 0.14, raio * 0.22, "grafite", n=12, smooth=True)
    for k in range(3):
        a = k * math.tau / 3.0 + 0.3
        borda = c + (ex * math.cos(a) + ey * math.sin(a)) * (raio * 0.86) + ez * (prof * 0.74)
        cyl(no, borda, foco, 0.032, mat_feed, n=8, smooth=False)
    cyl(no, foco - ez * 0.14, foco + ez * 0.08, 0.09, "grafite", r1=0.06, n=12, smooth=True)
    esfera(no, foco + ez * 0.09, 0.06, "luz_azul", n=10)


def mira_basis(pivo, alvo, cima):
    """Rotação Godot onde -Z aponta de pivo -> alvo e +Y alinha com cima."""
    z = (Vector(pivo) - Vector(alvo)).normalized()
    c = Vector(cima)
    y = (c - z * c.dot(z)).normalized()
    x = y.cross(z).normalized()
    return Matrix((
        (x.x, y.x, z.x, 0.0),
        (x.y, y.y, z.y, 0.0),
        (x.z, y.z, z.z, 0.0),
        (0.0, 0.0, 0.0, 1.0),
    ))


# ==============================================================================
# 1. NAVE-MÃE (nave.glb)
# ==============================================================================

def build_nave():
    nos = []
    corpo = NoBuilder("Corpo", (0.0, 0.0, 0.0))
    nos.append(corpo)

    o = math.pi / 8.0

    # --- Escudo térmico inferior e baia de propulsão (y = 1.9 .. 3.4)
    prism(corpo, (0.0, 2.15, 0.0), 3.45, 4.30, 1.25, 8, "escuro", fase=o, bevel=0.06)
    prism(corpo, (0.0, 1.95, 0.0), 2.75, 3.35, 0.25, 8, "ouro", fase=o, bevel=0.02)
    prism(corpo, (0.0, 3.25, 0.0), 4.48, 4.55, 0.28, 8, "grafite", fase=o, bevel=0.04)

    # 4 Propulsores vetorizados detalhados
    for k in range(4):
        a = R(45.0 + k * 90.0)
        bx, bz = math.sin(a) * 2.25, math.cos(a) * 2.25
        # Gimbal e turbobomba
        cyl(corpo, (bx, 2.35, bz), (bx, 2.02, bz), 0.42, "grafite", n=14)
        cyl(corpo, (bx, 2.02, bz), (bx, 1.88, bz), 0.48, "laranja", n=14)
        # Sino principal do motor
        cyl(corpo, (bx, 1.90, bz), (bx, 1.15, bz), 0.36, "escuro", r1=0.68, n=16)
        cyl(corpo, (bx, 1.48, bz), (bx, 1.38, bz), 0.56, "metal", r1=0.60, n=16)
        nos.append(NoBuilder("Jato_%d" % k, (bx, 1.15, bz), corpo, vazio=True))

    # --- Corpo principal segmentado: núcleo interno + 8 módulos de baia
    prism(corpo, (0.0, 3.45, 0.0), 4.05, 4.05, 7.55, 8, "escuro", fase=o, bevel=0.03)
    # 8 pilares estruturais entre baias
    for k in range(8):
        a = k * math.pi / 4.0 + o
        px, pz = math.sin(a) * 4.42, math.cos(a) * 4.42
        box(corpo, (px, 7.20, pz), (0.65, 7.55, 0.72), "grafite", bevel=0.04, rot=(0.0, a, 0.0))

    # Painéis de blindagem / tanques / radiadores por face (frente -Z é k=4, yaw=0)
    # Face k=0 está em +Z (costas); face k=4 em -Z (porta/rampa)
    for k in range(8):
        ang = k * math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        # Em Godot: frente é -Z -> dir = (sin(ang), 0, cos(ang)), k=4 => ang=pi => (0,0,-1)
        nx, nz = math.sin(ang), math.cos(ang)
        if k == 4:
            # Frente (-Z): câmara da porta / escotilha
            box(corpo, (0.0, 7.55, -4.42), (3.4, 1.4, 0.45), "casco", bevel=0.04, inset=0.14, inset_area=0.4)
            box(corpo, (0.0, 5.10, -4.18), (2.7, 3.3, 0.32), "furo", bevel=0.02)
            # Moldura chanfrada da porta
            box(corpo, (-1.55, 5.10, -4.35), (0.42, 3.5, 0.36), "grafite", bevel=0.03)
            box(corpo, (1.55, 5.10, -4.35), (0.42, 3.5, 0.36), "grafite", bevel=0.03)
            box(corpo, (0.0, 6.90, -4.38), (3.55, 0.42, 0.40), "laranja", bevel=0.03)
            box(corpo, (0.0, 6.60, -4.45), (2.3, 0.14, 0.12), "luz_fogo", bevel=0.01)
            box(corpo, (0.0, 3.45, -4.38), (3.1, 0.18, 0.32), "listras", bevel=0.02)
        elif k in (2, 6):
            # Laterais (+X e -X): radiadores com aletas e janela da mente
            box(corpo, (nx * 4.28, 6.20, nz * 4.28), (2.5, 4.8, 0.35), "casco", bevel=0.04, rot=(0.0, ang, 0.0), inset=0.18, inset_area=0.6)
            for s in (-0.8, 0.0, 0.8):
                tx, tz = nx * 4.46 + ca * s, nz * 4.46 - sa * s
                box(corpo, (tx, 6.0, tz), (0.14, 3.2, 0.20), "metal", bevel=0.01, rot=(0.0, ang, 0.0))
            box(corpo, (nx * 4.35, 9.75, nz * 4.35), (2.2, 0.50, 0.25), "luz_azul", bevel=0.02, rot=(0.0, ang, 0.0))
        elif k in (1, 3, 5, 7):
            # Diagonais: tanques pressurizados expostos com manta térmica dourada e tubos
            box(corpo, (nx * 4.15, 7.20, nz * 4.15), (2.1, 6.8, 0.22), "grafite", bevel=0.03, rot=(0.0, ang, 0.0))
            for ty in (5.0, 7.6):
                c_tk = (nx * 4.45, ty, nz * 4.45)
                esfera(corpo, c_tk, 0.82, "ouro" if ty < 6.0 else "casco", n=14)
                cyl(corpo, (nx * 4.45, ty - 0.9, nz * 4.45), (nx * 4.45, ty + 0.9, nz * 4.45), 0.14, "metal", n=10)
            # Tubulação vertical lateral
            for s in (-0.65, 0.65):
                p0 = (nx * 4.35 + ca * s, 3.8, nz * 4.35 - sa * s)
                p1 = (nx * 4.35 + ca * s, 10.4, nz * 4.35 - sa * s)
                cyl(corpo, p0, p1, 0.09, "metal", n=8)
        else:
            # Costas (+Z): painel de serviço pesado com grade e acesso
            box(corpo, (nx * 4.32, 7.0, nz * 4.32), (2.7, 6.2, 0.36), "casco", bevel=0.05, rot=(0.0, ang, 0.0), inset=0.2, inset_area=0.6)
            box(corpo, (nx * 4.48, 6.4, nz * 4.48), (1.8, 0.38, 0.18), "laranja", bevel=0.02, rot=(0.0, ang, 0.0))

    # Cintas superiores e faixa da mente
    prism(corpo, (0.0, 8.85, 0.0), 4.62, 4.62, 0.28, 8, "luz_azul", fase=o, bevel=0.01)
    prism(corpo, (0.0, 10.75, 0.0), 4.55, 4.15, 0.75, 8, "casco", fase=o, bevel=0.05)
    prism(corpo, (0.0, 11.45, 0.0), 4.05, 3.50, 0.55, 8, "grafite", fase=o, bevel=0.04)
    prism(corpo, (0.0, 11.00, 0.0), 4.60, 4.60, 0.22, 8, "laranja", fase=o, bevel=0.02)

    # --- 6 Pernas articuladas com pistões hidráulicos e sapatas
    for k in range(6):
        a = R(30.0 + k * 60.0)
        fx, fz = math.sin(a), math.cos(a)
        lat_x, lat_z = math.cos(a), -math.sin(a)
        quadril = Vector((fx * 4.25, 5.45, fz * 4.25))
        joelho = Vector((fx * 6.55, 5.85, fz * 6.55))
        pe = Vector((fx * 7.65, 0.35, fz * 7.65))
        ancora = Vector((fx * 4.45, 3.25, fz * 4.45))

        # Suporte do quadril no casco
        box(corpo, quadril, (0.95, 0.90, 0.95), "grafite", bevel=0.04, rot=(0.0, a, 0.0))
        # Braço superior duplo (wishbone)
        for s in (-0.28, 0.28):
            off = Vector((lat_x * s, 0.0, lat_z * s))
            strut(corpo, quadril + off, joelho + off * 0.75, 0.24, 0.28, "grafite", bevel=0.02)
        # Articulação do joelho
        cyl(corpo, joelho - Vector((lat_x * 0.45, 0.0, lat_z * 0.45)), joelho + Vector((lat_x * 0.45, 0.0, lat_z * 0.45)), 0.48, "escuro", n=14)
        cyl(corpo, joelho - Vector((lat_x * 0.48, 0.0, lat_z * 0.48)), joelho + Vector((lat_x * 0.48, 0.0, lat_z * 0.48)), 0.30, "laranja", n=14)
        # Perna inferior telescópica
        meio_pe = joelho.lerp(pe, 0.52)
        strut(corpo, joelho, meio_pe, 0.46, 0.46, "casco", bevel=0.04)
        cyl(corpo, meio_pe, pe, 0.22, "metal", r1=0.18, n=12)
        # Pistão amortecedor diagonal (casco -> meia perna)
        mid_pist = ancora.lerp(meio_pe, 0.55)
        cyl(corpo, ancora, mid_pist, 0.16, "laranja", n=10)
        cyl(corpo, mid_pist, meio_pe, 0.10, "metal", n=10)
        # Sapata articulada no chão
        prism(corpo, (pe.x, 0.0, pe.z), 1.05, 0.85, 0.24, 8, "escuro", fase=o, bevel=0.03)
        cyl(corpo, (pe.x, 0.22, pe.z), (pe.x, 0.42, pe.z), 0.32, "grafite", n=12)

    nos.append(NoBuilder("Luz_Porta", (0.0, 4.6, -7.0), corpo, vazio=True))
    nos.append(NoBuilder("Saida", (0.0, 0.0, -10.5), corpo, vazio=True))

    # --- 4 Pétalas Solares articuladas (pivô em DOBRA_R, DOBRA_Y; desenhadas abertas)
    for k, ang_deg in enumerate((180, 90, 0, 270)):
        # k=0 em -Z (ang=180 em torno de Y onde 0 é +Z), garantindo todos os 4 lados
        a = R(ang_deg)
        pivo = (math.sin(a) * DOBRA_R, DOBRA_Y, math.cos(a) * DOBRA_R)
        pet = NoBuilder("Petala_%d" % k, pivo, corpo)
        nos.append(pet)

        # Construir no referencial da pétala (+Z local na direção radial fora) e girar por `ang_deg`
        ex, ez = Vector((math.cos(a), 0.0, -math.sin(a))), Vector((math.sin(a), 0.0, math.cos(a)))

        def wp(lx, ly, lz):
            p = Vector((0.0, DOBRA_Y, 0.0)) + ex * lx + Vector((0.0, ly, 0.0)) + ez * (DOBRA_R + lz)
            return p

        # Estrutura de sustentação da pétala (y0=0, y1=-1.5 ao longo de 9.4m de comprimento)
        w0, w1, L_pet, dy_pet = 3.2, 4.2, 9.4, -1.55
        # Moldura externa da pétala (loft chanfrado)
        quad_b = [wp(-w0, -0.26, 0.0), wp(w0, -0.26, 0.0), wp(w1, dy_pet - 0.24, L_pet), wp(-w1, dy_pet - 0.24, L_pet)]
        quad_t = [wp(-w0, 0.0, 0.0), wp(w0, 0.0, 0.0), wp(w1, dy_pet, L_pet), wp(-w1, dy_pet, L_pet)]
        loft_rings(pet, [quad_b, quad_t], "casco", smooth=False, bevel=0.025)

        # Borda laranja aerodinâmica na ponta
        borda_b = [wp(-w1 * 0.99, dy_pet - 0.26, L_pet * 0.94), wp(w1 * 0.99, dy_pet - 0.26, L_pet * 0.94),
                   wp(w1 * 1.01, dy_pet - 0.26, L_pet * 1.01), wp(-w1 * 1.01, dy_pet - 0.26, L_pet * 1.01)]
        borda_t = [wp(-w1 * 0.99, dy_pet + 0.05, L_pet * 0.94), wp(w1 * 0.99, dy_pet + 0.05, L_pet * 0.94),
                   wp(w1 * 1.01, dy_pet + 0.05, L_pet * 1.01), wp(-w1 * 1.01, dy_pet + 0.05, L_pet * 1.01)]
        loft_rings(pet, [borda_b, borda_t], "laranja", smooth=False, bevel=0.015)

        # Sub-painéis solares no topo (3 faixas x 2 colunas)
        for row in range(3):
            t0 = 0.05 + row * 0.295
            t1 = t0 + 0.265
            for col_s in (-1, 1):
                u0 = 0.04 if col_s > 0 else -0.92
                u1 = 0.92 if col_s > 0 else -0.04
                wa0 = w0 + (w1 - w0) * t0
                wa1 = w0 + (w1 - w0) * t1
                ya0, ya1 = dy_pet * t0, dy_pet * t1
                za0, za1 = L_pet * t0, L_pet * t1
                sb = [wp(u0 * wa0, ya0 + 0.01, za0), wp(u1 * wa0, ya0 + 0.01, za0),
                      wp(u1 * wa1, ya1 + 0.01, za1), wp(u0 * wa1, ya1 + 0.01, za1)]
                st_ = [wp(u0 * wa0, ya0 + 0.07, za0), wp(u1 * wa0, ya0 + 0.07, za0),
                       wp(u1 * wa1, ya1 + 0.07, za1), wp(u0 * wa1, ya1 + 0.07, za1)]
                loft_rings(pet, [sb, st_], "solar", smooth=False)

        # Treliça visível por baixo da pétala (muito visível na câmera do jogo!)
        for s in (-0.82, 0.0, 0.82):
            p_a = wp(s * w0, -0.34, 0.25)
            p_b = wp(s * w1, dy_pet - 0.32, L_pet * 0.92)
            strut(pet, p_a, p_b, 0.18, 0.20, "grafite", bevel=0.02)
        for t in (0.33, 0.66):
            wt = w0 + (w1 - w0) * t
            yt = dy_pet * t - 0.33
            zt = L_pet * t
            strut(pet, wp(-wt * 0.85, yt, zt), wp(wt * 0.85, yt, zt), 0.16, 0.18, "grafite", bevel=0.015)
        # Atuadores na dobradiça
        for s in (-1.4, 1.4):
            cyl(pet, wp(s, -0.15, -0.25), wp(s, -0.15, 0.25), 0.20, "laranja", n=10)
            cyl(pet, wp(s, -0.45, 0.1), wp(s, -0.55, 2.2), 0.09, "metal", n=8)

    # --- Rampa articulada (pivô em PORTA_PIVO = (0, 3.4, -4.3), desenhada no chão)
    rampa = NoBuilder("Rampa", PORTA_PIVO, corpo)
    nos.append(rampa)
    # Laje inclinada de (0, 3.4, -4.3) até (0, 0.06, -9.5)
    p_top = Vector((0.0, 3.4, -4.3))
    p_bot = Vector((0.0, 0.08, -9.5))
    r_len = (p_bot - p_top).length
    r_ang = math.atan2(p_top.y - p_bot.y, abs(p_bot.z - p_top.z))
    mid_r = (p_top + p_bot) * 0.5
    box(rampa, mid_r - Vector((0.0, 0.14, 0.0)), (2.85, 0.26, r_len), "grafite", bevel=0.03, rot=(-r_ang, 0.0, 0.0))
    for t in (0.15, 0.35, 0.55, 0.75, 0.90):
        pt_t = p_top.lerp(p_bot, t)
        box(rampa, pt_t + Vector((0.0, 0.02, 0.0)), (2.45, 0.06, 0.18), "laranja", bevel=0.01, rot=(-r_ang, 0.0, 0.0))
    for s in (-1.48, 1.48):
        strut(rampa, p_top + Vector((s, 0.16, 0.0)), p_bot + Vector((s, 0.16, 0.0)), 0.12, 0.16, "laranja", bevel=0.02)
        strut(rampa, p_top + Vector((s, 0.75, -0.3)), p_bot + Vector((s, 0.55, 0.2)), 0.07, 0.07, "metal", bevel=0.01)
        for tt in (0.15, 0.55, 0.92):
            pb = p_top.lerp(p_bot, tt) + Vector((s, 0.0, 0.0))
            cyl(rampa, pb, pb + Vector((0.0, 0.62, 0.0)), 0.045, "grafite", n=8)

    # --- Mastro telescópico em treliça + Antena Parabólica + Farol
    mastro = NoBuilder("Mastro", (0.0, 11.9, 0.0), corpo)
    nos.append(mastro)
    cyl(mastro, (0.0, 10.8, 0.0), (0.0, 12.2, 0.0), 0.75, "grafite", n=12)
    torre_trelica(mastro, (0.0, 11.8, 0.0), (0.0, 20.8, 0.0), 0.34, 9, 0.055, "grafite", "metal")
    for y in (14.4, 17.5, 20.6):
        prism(mastro, (0.0, y, 0.0), 0.60, 0.60, 0.24, 8, "laranja", bevel=0.02)
    # Antena parabólica voltada para cima/lado
    prato_parabolico(mastro, (1.15, 14.3, 0.65), (0.7, 0.65, 0.4), 1.45, 0.42, "casco", "metal")
    strut(mastro, (0.0, 13.7, 0.0), (1.05, 14.2, 0.6), 0.14, 0.14, "grafite")
    # Gaiola e Farol no topo
    prism(mastro, (0.0, 20.9, 0.0), 0.52, 0.42, 0.25, 8, "escuro", bevel=0.02)
    esfera(mastro, (0.0, 21.48, 0.0), 0.38, "luz_fogo", n=14)
    for k in range(4):
        ang_g = k * math.pi * 0.5 + math.pi * 0.25
        gx, gz = math.cos(ang_g) * 0.44, math.sin(ang_g) * 0.44
        cyl(mastro, (gx, 21.1, gz), (gx * 0.7, 21.95, gz * 0.7), 0.03, "grafite", n=6)
    cyl(mastro, (0.0, 21.95, 0.0), (0.0, 22.8, 0.0), 0.035, "metal", r1=0.015, n=8)
    nos.append(NoBuilder("Farol", (0.0, 21.5, 0.0), mastro, vazio=True))

    return nos


# ==============================================================================
# 2. FÁBRICA E BERÇO ABERTO (fabrica.glb)
#    (Em BaseNave: rotacionada 180°, então -Z local aponta para +Z no mundo!)
# ==============================================================================

def build_fabrica():
    nos = []
    raiz = NoBuilder("Fabrica", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # Salão de manufatura atrás do berço (+Z local)
    salao = NoBuilder("Casca_Salao", (0.0, 0.0, 0.0), raiz)
    nos.append(salao)
    sz = 2.2
    # Fundação profunda (-1.2m) + corpo octogonal chanfrado
    prism(salao, (0.0, -1.2, sz), 6.9, 6.2, 5.4, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    prism(salao, (0.0, 4.1, sz), 6.0, 4.4, 1.5, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    # 8 contrafortes externos impressos
    for k in range(8):
        a = k * math.pi / 4.0 + math.pi / 8.0
        if abs(math.sin(a)) < 0.45 and math.cos(a) < 0:
            continue  # deixa frente para o túnel livre
        rx, rz = math.sin(a) * 6.25, sz + math.cos(a) * 6.25
        box(salao, (rx, 1.5, rz), (0.85, 5.4, 1.35), "impresso", bevel=0.04, rot=(0.0, a, 0.0))

    # Dois silos de matéria-prima (pó metálico / regolito sinterizado)
    for idx, (sx, sz_t, ht) in enumerate(((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2))):
        t_no = NoBuilder("Casca_Torre%d" % (idx + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(t_no)
        prism(t_no, (sx, -1.2, sz_t), 1.75, 1.40, ht + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
        for k in range(6):
            a = k * math.pi / 3.0
            box(t_no, (sx + math.cos(a) * 1.45, ht * 0.42, sz_t + math.sin(a) * 1.45),
                (0.28, ht * 0.78, 0.36), "impresso", bevel=0.02, rot=(0.0, -a, 0.0))

    # Túnel de transferência impresso ligando o salão ao berço aberto (-Z)
    vest = NoBuilder("Casca_Vestibulo", (0.0, 0.0, 0.0), raiz)
    nos.append(vest)
    box(vest, (0.0, 1.4, -4.1), (4.8, 5.2, 3.8), "impresso", bevel=0.06)

    # Peças industriais da Terra acopladas aos prédios impressos
    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # Domo técnico no teto do salão
    prism(pecas, (0.0, 5.55, sz), 2.7, 2.3, 0.45, 8, "grafite", fase=math.pi / 8, bevel=0.03)
    prism(pecas, (0.0, 5.95, sz), 1.9, 1.6, 0.22, 8, "luz_azul", fase=math.pi / 8)
    # Tanques dourados e coletores no topo dos silos + tubulação descendo até o berço
    for sx, sz_t, ht in ((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2)):
        prism(pecas, (sx, ht, sz_t), 1.55, 1.25, 0.55, 6, "grafite", fase=math.pi / 6, bevel=0.03)
        cyl(pecas, (sx, ht + 0.5, sz_t), (sx, ht + 1.35, sz_t), 0.72, "ouro", n=14)
        cyl(pecas, (sx, ht + 1.35, sz_t), (sx, ht + 1.55, sz_t), 0.55, "laranja", n=14)
        esfera(pecas, (sx, ht + 1.72, sz_t), 0.22, "luz_fogo", n=10)
        # Duto descendo dos silos até uma caixa de junção ao lado do berço
        sign = -1.0 if sx < 0 else 1.0
        cyl(pecas, (sx, ht * 0.6, sz_t - 1.2), (sign * 4.2, 3.2, -3.5), 0.22, "metal", n=10)
        cyl(pecas, (sign * 4.2, 3.2, -3.5), (sign * 4.05, 0.45, -7.85), 0.20, "grafite", n=10)
        box(pecas, (sign * 4.05, 0.35, -7.85), (0.65, 0.70, 0.65), "escuro", bevel=0.03)

    # Portal aberto de saída do túnel para o berço (sem parede preta!)
    z_portal = -6.0
    box(pecas, (-2.35, 2.1, z_portal), (0.65, 4.2, 0.75), "grafite", bevel=0.04)
    box(pecas, (2.35, 2.1, z_portal), (0.65, 4.2, 0.75), "grafite", bevel=0.04)
    box(pecas, (0.0, 4.35, z_portal), (5.5, 0.65, 0.85), "laranja", bevel=0.04)
    box(pecas, (0.0, 3.95, z_portal - 0.38), (3.8, 0.14, 0.12), "luz_azul", bevel=0.01)
    box(pecas, (0.0, 1.9, z_portal + 0.2), (3.6, 3.8, 0.25), "furo", bevel=0.01)

    nos.append(NoBuilder("Luz_Porta", (0.0, 3.6, -9.2), pecas, vazio=True))

    # --- BERÇO ABERTO DE IMPRESSÃO 3D DA SONDA (em z = -9.4, aberto para -Z!)
    zb = -9.4
    berco = NoBuilder("Berco", (0.0, 0.0, zb), raiz)
    nos.append(berco)

    # Fundação impressa + plataforma rente ao chão (piso interno a ~0.06m para os pés da sonda pisarem certo)
    prism(berco, (0.0, -1.2, zb), 5.1, 4.7, 1.24, 8, "impresso", fase=math.pi / 8, bevel=0.04)
    prism(berco, (0.0, 0.02, zb), 4.45, 4.35, 0.05, 8, "grafite", fase=math.pi / 8, bevel=0.02)
    prism(berco, (0.0, 0.05, zb), 3.85, 3.85, 0.03, 8, "escuro", fase=math.pi / 8)

    # Anel lateral de proteção nas bordas laterais/traseiras (deixando a frente -Z livre)
    for k in range(8):
        ang_b = k * math.pi / 4.0
        if math.cos(ang_b) < -0.5:
            continue
        bx, bz = math.sin(ang_b) * 4.15, zb + math.cos(ang_b) * 4.15
        box(berco, (bx, 0.16, bz), (2.4, 0.22, 0.45), "grafite", bevel=0.03, rot=(0.0, ang_b, 0.0))

    # Faixa de aviso na saída (-Z)
    box(berco, (0.0, 0.06, zb - 4.05), (3.5, 0.04, 0.42), "listras", bevel=0.01)

    # Grade central luminosa + 6 apoios de calibração das patas
    for gz in (-1.8, -0.6, 0.6, 1.8):
        box(berco, (0.0, 0.085, zb + gz), (4.2, 0.025, 0.10), "luz_azul")
    for k in range(6):
        a = R(30.0 + k * 60.0)
        fx, fz = math.sin(a) * 2.55, zb + math.cos(a) * 2.55
        prism(berco, (fx, 0.06, fz), 0.42, 0.36, 0.06, 6, "laranja", bevel=0.01)

    # 2 Braços robóticos impressores laterais convergindo para o berço (deixa -Z livre!)
    for ang_d in (116.0, -116.0):
        a = R(ang_d)
        bx, bz = math.sin(a) * 4.35, zb + math.cos(a) * 4.35
        base_p = Vector((bx, 0.15, bz))
        ombro = Vector((bx * 0.96, 2.9, zb + math.cos(a) * 3.85))
        cotovelo = Vector((math.sin(a) * 2.95, 5.05, zb + math.cos(a) * 2.95))
        cabecote = Vector((math.sin(a) * 1.95, 4.05, zb + math.cos(a) * 1.95))
        prism(berco, base_p, 0.65, 0.52, 0.65, 8, "escuro", bevel=0.03)
        strut(berco, base_p + Vector((0.0, 0.5, 0.0)), ombro, 0.42, 0.42, "grafite", bevel=0.03)
        esfera(berco, ombro, 0.34, "laranja", n=12)
        strut(berco, ombro, cotovelo, 0.32, 0.32, "casco", bevel=0.025)
        cyl(berco, base_p + Vector((0.0, 0.9, 0.0)), ombro.lerp(cotovelo, 0.45), 0.10, "metal", n=10)
        esfera(berco, cotovelo, 0.28, "laranja", n=12)
        strut(berco, cotovelo, cabecote, 0.24, 0.24, "grafite", bevel=0.02)
        # Cabeçote impressor laser apontado para o centro do berço
        cyl(berco, cabecote, cabecote + (Vector((0.0, 2.0, zb)) - cabecote).normalized() * 0.55, 0.16, "metal", r1=0.07, n=12)
        esfera(berco, cabecote + (Vector((0.0, 2.0, zb)) - cabecote).normalized() * 0.58, 0.09, "luz_azul", n=10)

    # Arco estrutural traseiro sobre o berço com cabeçote impressor central suspenso
    for s in (-1, 1):
        strut(berco, (s * 3.8, 0.15, zb + 1.8), (s * 3.4, 5.4, zb + 1.6), 0.32, 0.32, "grafite", bevel=0.03)
    torre_trelica(berco, (-3.4, 5.4, zb + 1.6), (3.4, 5.4, zb + 1.6), 0.26, 7, 0.05, "laranja", "grafite")
    box(berco, (0.0, 5.15, zb + 1.6), (1.1, 0.45, 0.75), "escuro", bevel=0.03)
    cyl(berco, (0.0, 4.95, zb + 1.6), (0.0, 4.15, zb + 0.55), 0.16, "metal", r1=0.08, n=12)
    esfera(berco, (0.0, 4.10, zb + 0.52), 0.12, "luz_azul", n=10)
    esfera(berco, (0.0, 4.88, zb + 1.25), 0.16, "luz_fogo", n=10)

    nos.append(NoBuilder("Vaga", (0.0, 0.08, zb), berco, vazio=True))
    return nos


# ==============================================================================
# 3. REFINARIA (refinaria.glb)
# ==============================================================================

def build_refinaria():
    nos = []
    raiz = NoBuilder("Refinaria", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # Torre impressa escalonada com contrafortes verticais
    chamine = NoBuilder("Casca_Chamine", (0.0, 0.0, 0.0), raiz)
    nos.append(chamine)
    prism(chamine, (0.0, -1.2, 0.0), 3.45, 3.05, 4.8, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    prism(chamine, (0.0, 3.5, 0.0), 2.85, 2.05, 7.7, 6, "impresso", fase=math.pi / 6, bevel=0.05)
    for k in range(6):
        a = k * math.pi / 3.0 + math.pi / 6.0
        rx, rz = math.cos(a) * 2.55, math.sin(a) * 2.55
        box(chamine, (rx, 2.8, rz), (0.48, 7.6, 0.72), "impresso", bevel=0.03, rot=(0.0, -a, 0.0))
    # Pedestal impresso do ciclone lateral
    prism(chamine, (2.9, -1.2, 1.4), 1.45, 1.25, 4.2, 6, "impresso", bevel=0.04)

    # Hardware da Terra acoplado à refinaria pronta
    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # Coroa e exaustor treliçado no topo (h = 11.2 .. 12.2)
    prism(pecas, (0.0, 11.05, 0.0), 2.45, 2.45, 0.35, 6, "grafite", fase=math.pi / 6, bevel=0.03)
    prism(pecas, (0.0, 11.38, 0.0), 2.52, 2.52, 0.20, 6, "laranja", fase=math.pi / 6, bevel=0.02)
    for k in range(6):
        a = k * math.pi / 3.0
        px, pz = math.cos(a) * 1.85, math.sin(a) * 1.85
        cyl(pecas, (px, 11.4, pz), (px, 12.3, pz), 0.11, "grafite", n=8)
    prism(pecas, (0.0, 12.15, 0.0), 2.05, 1.75, 0.32, 6, "escuro", fase=math.pi / 6, bevel=0.02)
    # Ciclone separador metálico lateral + tanque dourado + tubulação
    cyl(pecas, (2.9, 3.0, 1.4), (2.9, 7.4, 1.4), 1.05, "casco", r1=1.05, n=16, bevel=0.03)
    cyl(pecas, (2.9, 7.4, 1.4), (2.9, 8.2, 1.4), 1.05, "laranja", r1=0.35, n=16)
    cyl(pecas, (2.9, 5.0, 1.4), (2.9, 6.2, 1.4), 1.10, "ouro", n=16)
    cyl(pecas, (2.9, 8.2, 1.4), (0.8, 9.2, 0.4), 0.24, "metal", n=10)
    # Banco de radiadores frontais
    for rx in (-0.8, 0.0, 0.8):
        box(pecas, (rx, 4.6, 2.85), (0.16, 2.6, 0.45), "metal", bevel=0.01)
    box(pecas, (0.0, 3.1, 3.08), (1.4, 0.16, 0.14), "luz_azul", bevel=0.01)
    nos.append(NoBuilder("Vapor", (0.0, 12.45, 0.0), pecas, vazio=True))

    # Máquinas de entrada (Tremonha + Esteira blindada com minério): sempre visíveis
    maquinas = NoBuilder("Maquinas", (0.0, 0.0, 0.0), raiz)
    nos.append(maquinas)
    tx, tz = -6.0, -4.6  # Tremonha em GLB (era (-6, 0, 4.6) no rascunho)
    # Base e pernas da tremonha
    prism(maquinas, (tx, -1.2, tz), 2.2, 1.9, 1.35, 8, "impresso", bevel=0.04)
    for sx in (-1.35, 1.35):
        for sz in (-1.35, 1.35):
            strut(maquinas, (tx + sx, 0.1, tz + sz), (tx + sx * 0.82, 3.1, tz + sz * 0.82), 0.22, 0.22, "escuro", bevel=0.02)
    # Funil da tremonha com anel aberto, interior escuro e rolos trituradores visíveis
    cyl(maquinas, (tx, 1.4, tz), (tx, 3.45, tz), 0.72, "grafite", r1=2.05, n=8, bevel=0.03, smooth=False)
    for k in range(8):
        a = k * math.pi / 4.0
        ax, az = tx + math.sin(a) * 1.92, tz + math.cos(a) * 1.92
        box(maquinas, (ax, 3.58, az), (1.65, 0.28, 0.32), "laranja", bevel=0.025, rot=(0.0, a, 0.0))
    cyl(maquinas, (tx, 3.10, tz), (tx, 3.52, tz), 1.68, "furo", n=8, smooth=False)
    for off in (-0.42, 0.42):
        cyl(maquinas, (tx - 1.25, 3.54, tz + off), (tx + 1.25, 3.54, tz + off), 0.20, "metal", n=12)
        for rx in (-0.75, -0.25, 0.25, 0.75):
            cyl(maquinas, (tx + rx - 0.06, 3.54, tz + off), (tx + rx + 0.06, 3.54, tz + off), 0.26, "grafite", n=10)
    esfera(maquinas, (tx + 1.85, 3.78, tz + 0.7), 0.14, "luz_fogo", n=8)
    esfera(maquinas, (tx - 1.85, 3.78, tz - 0.7), 0.14, "luz_fogo", n=8)

    # Esteira coberta com arcos e cristais subindo até a refinaria
    a_est = Vector((tx, 2.2, tz))
    b_est = Vector((-1.55, 7.6, -1.2))
    d_est = b_est - a_est
    L_est = d_est.length
    torre_trelica(maquinas, a_est - Vector((0.0, 0.25, 0.0)), b_est - Vector((0.0, 0.25, 0.0)), 0.48, 6, 0.055, "grafite", "escuro")
    strut(maquinas, a_est, b_est, 1.15, 0.28, "grafite", bevel=0.02)
    for s in (-0.58, 0.58):
        strut(maquinas, a_est + Vector((s * 0.6, 0.22, -s * 0.6)), b_est + Vector((s * 0.6, 0.22, -s * 0.6)), 0.10, 0.22, "laranja", bevel=0.01)
    # Pilares de apoio da esteira + arcos protetores + blocos de cristal azul
    for f in (0.28, 0.58):
        p = a_est.lerp(b_est, f)
        strut(maquinas, (p.x, -0.5, p.z), p - Vector((0.0, 0.3, 0.0)), 0.26, 0.26, "escuro", bevel=0.02)
        box(maquinas, p + Vector((0.0, 0.52, 0.0)), (1.28, 0.45, 0.65), "casco", bevel=0.03,
            rot=(0.0, math.atan2(d_est.x, d_est.z), 0.0))
    for f in (0.18, 0.42, 0.68, 0.86):
        p = a_est.lerp(b_est, f) + Vector((0.0, 0.28, 0.0))
        prism(maquinas, p, 0.24, 0.05, 0.42, 5, "cristal", fase=f * 4.0)

    nos.append(NoBuilder("Tremonha", (tx, 0.0, tz), maquinas, vazio=True))
    return nos


# ==============================================================================
# 4. HANGAR DE DRONES ESCALONADO (hangar.glb)
#    (Em BaseNave: rotacionado 180°, então -Z local aponta para +Z no mundo!)
# ==============================================================================

HANGAR_PLATAFORMAS = (
    (0.0, 0.0, 2.55, 6.4),
    (-4.1, -2.5, 2.15, 4.8),
    (-3.7, 2.9, 1.95, 3.4),
)


def build_hangar():
    nos = []
    raiz = NoBuilder("Hangar", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # 3 torres escalonadas baixas/médias impressas em 3D (não competem com o mastro da nave)
    for k, (x, z, r, h) in enumerate(HANGAR_PLATAFORMAS):
        c_no = NoBuilder("Casca_%d" % (k + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(c_no)
        prism(c_no, (x, -1.2, z), r * 1.14, r * 0.92, h + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
        for j in range(6):
            a = j * math.pi / 3.0
            box(c_no, (x + math.cos(a) * r * 0.96, h * 0.45, z + math.sin(a) * r * 0.96),
                (0.32, h * 0.85, 0.44), "impresso", bevel=0.025, rot=(0.0, -a, 0.0))

    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)

    # Pontes treliçadas ligando os níveis
    for idx_b in (1, 2):
        x0, z0, _, h0 = HANGAR_PLATAFORMAS[0]
        x1, z1, _, h1 = HANGAR_PLATAFORMAS[idx_b]
        torre_trelica(pecas, (x0, h0 - 1.1, z0), (x1, h1 - 0.7, z1), 0.30, 4, 0.05, "grafite", "metal")

    # 3 Pads de pouso detalhados no topo
    for k, (x, z, r, h) in enumerate(HANGAR_PLATAFORMAS):
        prism(pecas, (x, h, z), r * 1.08, r * 1.02, 0.30, 6, "grafite", fase=math.pi / 6, bevel=0.03)
        prism(pecas, (x, h + 0.28, z), r * 0.88, r * 0.88, 0.08, 6, "escuro", fase=math.pi / 6)
        prism(pecas, (x, h + 0.34, z), r * 0.56, r * 0.56, 0.06, 6, "laranja", fase=math.pi / 6)
        prism(pecas, (x, h + 0.38, z), r * 0.44, r * 0.44, 0.04, 6, "grafite", fase=math.pi / 6)
        for j in range(6):
            a = j * math.pi / 3.0 + math.pi / 6.0
            lx, lz = x + math.cos(a) * r * 0.90, z + math.sin(a) * r * 0.90
            esfera(pecas, (lx, h + 0.38, lz), 0.11, "luz_azul", n=8)
        # Defletor lateral e haste de antena no pad principal
        if k == 0:
            box(pecas, (x + r * 0.86, h * 0.5, z), (0.24, h * 0.55, 0.75), "luz_azul", bevel=0.02)
        nos.append(NoBuilder("Pouso_%d" % (k + 1), (x, h + 0.42, z), pecas, vazio=True))

    # Baia de serviço na base da torre principal (-Z)
    box(pecas, (0.0, 1.35, -2.28), (2.2, 2.7, 0.35), "furo", bevel=0.02)
    box(pecas, (-1.25, 1.35, -2.35), (0.35, 2.8, 0.42), "grafite", bevel=0.03)
    box(pecas, (1.25, 1.35, -2.35), (0.35, 2.8, 0.42), "grafite", bevel=0.03)
    box(pecas, (0.0, 2.85, -2.38), (3.0, 0.36, 0.45), "laranja", bevel=0.03)
    box(pecas, (0.0, 2.52, -2.42), (1.85, 0.11, 0.08), "luz_azul", bevel=0.01)
    nos.append(NoBuilder("Luz_Porta", (0.0, 2.4, -3.8), pecas, vazio=True))
    return nos


# ==============================================================================
# 5. TORRE EXTRA / RELÉ DE EXPANSÃO (extra.glb)
# ==============================================================================

def build_extra():
    nos = []
    raiz = NoBuilder("Extra", (0.0, 0.0, 0.0))
    nos.append(raiz)

    torre = NoBuilder("Casca_Torre", (0.0, 0.0, 0.0), raiz)
    nos.append(torre)
    h = 8.4
    prism(torre, (0.0, -1.2, 0.0), 2.8, 1.85, h + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
    for k in range(6):
        a = k * math.pi / 3.0
        box(torre, (math.cos(a) * 2.1, h * 0.44, math.sin(a) * 2.1),
            (0.36, h * 0.84, 0.55), "impresso", bevel=0.03, rot=(0.0, -a, 0.0))

    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # Exoesqueleto / andaime externo de impressão contínua e relé orbital no topo
    for k in range(4):
        a = k * math.pi * 0.5 + math.pi * 0.25
        cx, cz = math.cos(a) * 2.55, math.sin(a) * 2.55
        strut(pecas, (cx, 0.0, cz), (cx * 0.82, h + 1.4, cz * 0.82), 0.22, 0.22, "grafite", bevel=0.02)
    for ry in (3.0, 6.0, h + 0.1):
        sc = 1.0 - (ry / (h + 2.0)) * 0.18
        for k in range(4):
            a0 = k * math.pi * 0.5 + math.pi * 0.25
            a1 = (k + 1) * math.pi * 0.5 + math.pi * 0.25
            p0 = (math.cos(a0) * 2.55 * sc, ry, math.sin(a0) * 2.55 * sc)
            p1 = (math.cos(a1) * 2.55 * sc, ry, math.sin(a1) * 2.55 * sc)
            strut(pecas, p0, p1, 0.16, 0.18, "laranja" if ry > 7.0 else "metal", bevel=0.015)
    torre_trelica(pecas, (0.0, h, 0.0), (0.0, h + 3.2, 0.0), 0.42, 4, 0.05, "grafite", "metal")
    esfera(pecas, (0.0, h + 3.45, 0.0), 0.26, "luz_azul", n=12)
    return nos


# ==============================================================================
# 6. ARANHA DE OBRA / EXTRATOR AUTÔNOMO (extrator.glb)
#    (Escala ARANHA_K = 2.6; frente -Z; 6 patas compatíveis com BaseNave._patas)
# ==============================================================================

PATAS_EXTRATOR = ((-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1))  # 0..5 = FE, FD, ME, MD, TE, TD


def build_extrator():
    K = ARANHA_K
    nos = []
    aranha = NoBuilder("Aranha", (0.0, 0.0, 0.0))
    nos.append(aranha)

    # Chassi de carregadeira industrial (distinto da aranha de combate!)
    box(aranha, (0.0, -0.02 * K, 0.0), (0.54 * K, 0.15 * K, 0.74 * K), "grafite", bevel=0.02 * K)
    box(aranha, (0.0, 0.06 * K, -0.02 * K), (0.58 * K, 0.11 * K, 0.72 * K), "casco", bevel=0.025 * K, inset=0.03 * K, inset_area=0.05)
    # Para-choque dianteiro industrial (-Z) com listras de aviso e barra de faróis âmbar
    box(aranha, (0.0, 0.02 * K, -0.39 * K), (0.52 * K, 0.12 * K, 0.08 * K), "listras", bevel=0.015 * K)
    box(aranha, (0.0, 0.08 * K, -0.395 * K), (0.36 * K, 0.045 * K, 0.03 * K), "luz_fogo", bevel=0.005 * K)
    # Pacotes de bateria dourados nas laterais + proteção laranja
    for s in (-1, 1):
        box(aranha, (s * 0.28 * K, 0.04 * K, 0.06 * K), (0.07 * K, 0.10 * K, 0.42 * K), "ouro", bevel=0.01 * K)
        box(aranha, (s * 0.29 * K, 0.095 * K, 0.0), (0.04 * K, 0.028 * K, 0.62 * K), "laranja", bevel=0.006 * K)
        esfera(aranha, (s * 0.18 * K, 0.06 * K, 0.36 * K), 0.025 * K, "luz_fogo", n=8)

    # Caçamba fixa com grade protetora + Carga separada (`Carga`)
    y0 = 0.12 * K
    box(aranha, (0.0, y0 + 0.02 * K, 0.04 * K), (0.46 * K, 0.04 * K, 0.54 * K), "grafite", bevel=0.01 * K)
    for s in (-1, 1):
        box(aranha, (s * 0.22 * K, y0 + 0.09 * K, 0.04 * K), (0.03 * K, 0.14 * K, 0.54 * K), "casco", bevel=0.008 * K)
        box(aranha, (s * 0.22 * K, y0 + 0.17 * K, 0.04 * K), (0.04 * K, 0.024 * K, 0.56 * K), "laranja", bevel=0.005 * K)
    box(aranha, (0.0, y0 + 0.09 * K, 0.30 * K), (0.46 * K, 0.14 * K, 0.03 * K), "casco", bevel=0.008 * K)
    box(aranha, (0.0, y0 + 0.06 * K, -0.22 * K), (0.46 * K, 0.08 * K, 0.03 * K), "casco", bevel=0.008 * K)

    carga = NoBuilder("Carga", (0.0, y0 + 0.03 * K, 0.04 * K), aranha)
    nos.append(carga)
    cristais = (
        (-0.08, -0.04, 0.16, (-0.3, 0.2), 0.055),
        (0.08, -0.06, 0.19, (0.3, -0.1), 0.060),
        (0.00, 0.09, 0.15, (0.1, 0.3), 0.050),
        (-0.11, 0.14, 0.12, (-0.2, 0.2), 0.042),
        (0.11, 0.12, 0.13, (0.3, 0.2), 0.045),
        (0.00, -0.14, 0.11, (0.0, -0.2), 0.040),
    )
    for cx, cz, alt_c, inc, r0 in cristais:
        p0 = Vector((cx * K, y0 + 0.03 * K, (0.04 + cz) * K))
        p1 = p0 + Vector((inc[0] * alt_c * 0.35 * K, alt_c * K, inc[1] * alt_c * 0.35 * K))
        cyl(carga, p0, p1, r0 * K, "cristal", r1=0.008 * K, n=6, smooth=False)

    # Broca frontal giratória (`Broca` gira em torno de Vector3.FORWARD = -Z)
    p_broca = (0.0, -0.045 * K, -0.40 * K)
    box(aranha, (0.0, -0.035 * K, -0.36 * K), (0.14 * K, 0.09 * K, 0.08 * K), "grafite", bevel=0.01 * K)
    broca = NoBuilder("Broca", p_broca, aranha)
    nos.append(broca)
    pb = Vector(p_broca)
    cyl(broca, pb, pb + Vector((0.0, 0.0, -0.04 * K)), 0.055 * K, "grafite", n=14)
    cyl(broca, pb + Vector((0.0, 0.0, -0.04 * K)), pb + Vector((0.0, 0.0, -0.06 * K)), 0.062 * K, "laranja", n=14)
    cyl(broca, pb + Vector((0.0, 0.0, -0.06 * K)), pb + Vector((0.0, 0.0, -0.22 * K)), 0.052 * K, "metal", r1=0.006 * K, n=10)
    for j in range(3):
        a = j * math.tau / 3.0
        q0 = pb + Vector((math.cos(a) * 0.042 * K, math.sin(a) * 0.042 * K, -0.065 * K))
        q1 = pb + Vector((math.cos(a + 1.3) * 0.015 * K, math.sin(a + 1.3) * 0.015 * K, -0.19 * K))
        cyl(broca, q0, q1, 0.010 * K, "escuro", r1=0.004 * K, n=6)

    # 6 Patas articuladas (geometria exata de AranhaGuarda * ARANHA_K)
    # Em Godot: frente = -Z, então fila = +1 é frente -> z = -fila * ...
    for kj, (sx, fila) in enumerate(PATAS_EXTRATOR):
        fz = -fila  # em Godot: frente (0,1) tem z < 0; trás (4,5) tem z > 0
        H = Vector((sx * 0.25 * K, -0.03 * K, fz * 0.21 * K))
        H1 = Vector((sx * 0.29 * K, H.y, H.z))
        Pe = Vector((sx * 0.66 * K, -0.55 * K, fz * 0.40 * K))
        Kn = Vector((sx * 0.43 * K, (H.y + Pe.y) * 0.5 + 0.22 * K, (H.z + Pe.z) * 0.5))

        # Tambor do quadril no chassi
        cyl(aranha, (H.x, -0.09 * K, H.z), (H.x, 0.03 * K, H.z), 0.052 * K, "grafite", n=14)
        cyl(aranha, (H.x, 0.03 * K, H.z), (H.x, 0.045 * K, H.z), 0.042 * K, "laranja", n=14)

        # Coxa: mira de H1 -> Kn com cima = -Z (em Godot)
        rot_coxa = mira_basis(H1, Kn, (0.0, 0.0, -1.0))
        coxa = NoBuilder("Ar_Coxa_%d" % kj, H1, aranha, rot_godot=rot_coxa)
        nos.append(coxa)
        l1 = (Kn - H1).length
        # No espaço local da coxa: segmento vai de (0,0,0) até (0,0,-l1)
        strut(coxa, (0.0, 0.0, 0.0), (0.0, 0.0, -l1), 0.072 * K, 0.086 * K, "casco", bevel=0.012 * K)
        strut(coxa, (0.0, 0.0, -0.06 * K), (0.0, 0.04 * K, -l1 * 0.82), 0.036 * K, 0.036 * K, "laranja", bevel=0.006 * K)
        # Disco do joelho
        cyl(coxa, (0.0, -0.04 * K, -l1), (0.0, 0.04 * K, -l1), 0.042 * K, "grafite", n=14)
        cyl(coxa, (0.0, -0.045 * K, -l1), (0.0, 0.045 * K, -l1), 0.028 * K, "laranja", n=14)

        # Canela: de Kn -> Pe (irmã da coxa, filha direta de Aranha, como em destacavel.py!)
        rot_can = mira_basis(Kn, Pe, (0.0, 0.0, -1.0))
        canela = NoBuilder("Ar_Canela_%d" % kj, Kn, aranha, rot_godot=rot_can)
        nos.append(canela)
        l2 = (Pe - Kn).length
        ponta0 = l2 - 0.09 * K
        cyl(canela, (0.0, 0.0, 0.0), (0.0, 0.0, -ponta0), 0.024 * K, "grafite", n=12)
        strut(canela, (0.0, 0.0, -ponta0 * 0.14), (0.0, 0.0, -ponta0 * 0.72), 0.056 * K, 0.068 * K, "casco", bevel=0.01 * K)
        strut(canela, (0.0, 0.0, -ponta0 * 0.35), (0.0, 0.0, -ponta0 * 0.44), 0.060 * K, 0.072 * K, "laranja", bevel=0.008 * K)
        cyl(canela, (0.0, 0.0, -ponta0), (0.0, 0.0, -l2 - 0.02 * K), 0.030 * K, "metal", r1=0.006 * K, n=12)
        # Marca Ar_Pe_k no fim da canela (local: (0, 0, -l2))
        nos.append(NoBuilder("Ar_Pe_%d" % kj, Pe, canela, vazio=True))

    return nos


# ==============================================================================
# MONTAGEM E EXPORTAÇÃO BLENDER -> GLB
# ==============================================================================

def _rot_godot_para_blender(rot_g):
    """Converte matriz 4x4 de rotação pura Godot para Quaternion Blender."""
    B = G2B @ rot_g.to_3x3() @ G2B.transposed()
    return B.to_quaternion()


def exportar_modelo(nome, builder_fn):
    limpar_cena()
    _mats_cache.clear()
    col = bpy.context.scene.collection
    nos = builder_fn()

    obs = {}
    # 1) Criar objetos com vértices no espaço local do próprio pivô
    for n in nos:
        if n.vazio:
            ob = bpy.data.objects.new(n.nome, None)
            ob.empty_display_size = 0.25
        else:
            me = bpy.data.meshes.new(n.nome)
            bm = n.bm
            # Primeiro tira o pivô em espaço Godot; se o nó tiver rotação própria em Godot,
            # as peças filhas do construtor (ex. coxa/canela) já foram geradas em espaço local!
            if n.rot_godot is not None:
                M = G2B.to_4x4()
            else:
                M = G2B.to_4x4() @ Matrix.Translation(-n.pivo)
            bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
            bm.normal_update()
            vivas = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(48.0)]
            if vivas:
                bmesh.ops.split_edges(bm, edges=vivas)
            bm.to_mesh(me)
            bm.free()
            for m_nm in MATS:
                me.materials.append(material(m_nm))
            ob = bpy.data.objects.new(n.nome, me)
        col.objects.link(ob)
        obs[n.nome] = (ob, n)

    # 2) Hierarquia e posições locais
    raizes = []
    for n in nos:
        ob, _ = obs[n.nome]
        if n.pai is None:
            ob.location = G2B @ n.pivo
            raizes.append(ob)
        else:
            ob_pai, n_pai = obs[n.pai.nome]
            ob.parent = ob_pai
            delta_g = n.pivo - n_pai.pivo
            if n_pai.rot_godot is not None:
                delta_g = n_pai.rot_godot.transposed() @ delta_g
            ob.location = G2B @ delta_g
        if n.rot_godot is not None:
            ob.rotation_mode = "QUATERNION"
            if n.pai is not None and n.pai.rot_godot is not None:
                rel_g = n.pai.rot_godot.transposed() @ n.rot_godot
                ob.rotation_quaternion = _rot_godot_para_blender(rel_g)
            else:
                ob.rotation_quaternion = _rot_godot_para_blender(n.rot_godot)

    # 3) Exportar GLB
    os.makedirs(SAIDA, exist_ok=True)
    caminho = os.path.join(SAIDA, nome + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    for ob, _ in obs.values():
        ob.select_set(True)
    bpy.context.view_layer.objects.active = raizes[0]
    bpy.ops.export_scene.gltf(
        filepath=caminho,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_image_format="NONE",
    )
    tris = sum(len(ob.data.polygons) for ob, _ in obs.values() if ob.type == "MESH")
    tam = os.path.getsize(caminho) / 1024.0
    print(f"OK {nome}.glb: {len(obs)} nós, {tris} polígonos, {tam:.0f} KB")


MODELOS = (
    ("nave", build_nave),
    ("fabrica", build_fabrica),
    ("refinaria", build_refinaria),
    ("hangar", build_hangar),
    ("extra", build_extra),
    ("extrator", build_extrator),
)


def main():
    for nome, fn in MODELOS:
        exportar_modelo(nome, fn)


if __name__ == "__main__":
    main()
