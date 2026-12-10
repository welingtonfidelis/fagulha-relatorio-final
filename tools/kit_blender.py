#!/usr/bin/env python3
"""O kit de modelagem hard-surface em Blender (docs/PADRAO-MODELOS.md; relatório §222).

Tirado de tools/base_blender.py (a base refeita na §221), para todo gerador de modelo do jogo usar a mesma régua:
cada peça nasce já com quina chanfrada (bevel de 1 segmento nas arestas acima de ~35°), painel rebaixado (inset)
onde a face é grande, acabamento num material próprio (ouro, grafite, laranja, listras, luzes) e as quinas vivas
separadas na exportação, para o sombreamento ficar duro nas quinas e liso nas curvas.

Coordenadas de trabalho: Godot (Y cima, -Z frente, +X direita). Cada nó (`NoBuilder`) junta as peças num bmesh;
`exportar_modelo` converte para o Blender (G2B), monta a hierarquia de nós e grava o .glb com export_yup=True, que
volta exatamente para Godot. Os nomes de material são os do `Andador._material` (scripts/jogo/andador.gd): o jogo
troca cada um pela chapa dele; as cores daqui são só a prévia no Blender.

Uso, num gerador (rodado pelo Blender em segundo plano):
  import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
  from kit_blender import *
  ...
  exportar_modelo("nome", construir, pasta_de_saida)
"""
import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

R = math.radians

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

# o brilho exato (linear) dos materiais que o jogo lê do arquivo: os `noite_*` e `luz_*` dos lugares de estudo
# (tools/kit_organico.py), onde o jogo pega a cor do brilho do material importado
EMISSAO = {}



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
    if nome in EMISSAO:
        p.inputs["Emission Color"].default_value = (*EMISSAO[nome], 1.0)
        p.inputs["Emission Strength"].default_value = 1.0
    elif luz > 0.0:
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


def _rot_godot_para_blender(rot_g):
    """Converte matriz 4x4 de rotação pura Godot para Quaternion Blender."""
    B = G2B @ rot_g.to_3x3() @ G2B.transposed()
    return B.to_quaternion()


def exportar_modelo(nome, builder_fn, saida, cores=False):
    """`cores`: a cor dos vértices (o atributo "Col", com a aspereza no alfa) vai no arquivo, como nos lugares de
    estudo (tools/kit_organico.py)."""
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
    os.makedirs(saida, exist_ok=True)
    caminho = os.path.join(saida, nome + ".glb")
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
        **({"export_vertex_color": "NAME", "export_vertex_color_name": "Col"} if cores else {}),
    )
    tris = sum(len(ob.data.polygons) for ob, _ in obs.values() if ob.type == "MESH")
    if cores:  # (os orgânicos vão em triângulos e quadrados: a conta que vale é a de triângulos)
        tris = sum(len(p.vertices) - 2 for ob, _ in obs.values() if ob.type == "MESH" for p in ob.data.polygons)
    sups = sum(len({p.material_index for p in ob.data.polygons}) for ob, _ in obs.values() if ob.type == "MESH")
    tam = os.path.getsize(caminho) / 1024.0
    print(f"OK {nome}.glb: {len(obs)} nós, {tris} {'triângulos' if cores else 'polígonos'}, {sups} superfícies, "
          f"{tam:.0f} KB")


__all__ = [n for n in dir() if not n.startswith("__")]
