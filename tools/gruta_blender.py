#!/usr/bin/env python3
"""Kit de modelos esculpidos em Blender para a gruta do deserto (assets/lugares/gruta/*.glb).

Gera peças orgânicas e rochosas que se integram ao paredão e ao interior da caverna
sem alterar o nível do chão:
  - bloco_arenito_0..2.glb: contrafortes de arenito estratificado com base larga e raiz funda
    (nunca flutuam; origem na base caminhável com saia de -1.8 m até o topo estratificado)
  - cacho_casulos.glb: cacho de ovos/casulos orgânicos aninhados em ninho de resina
  - carapaca_morta.glb: carapaça quitinosa quebrada/descartada na entrada da caverna
  - arbusto_seco.glb: arbusto seco retorcido do deserto para a borda externa

(Os arcos, pilastras e crostas de resina saíram no relatório §351.)

Executar:
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/gruta_blender.py
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector, noise

R = math.radians
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "lugares", "gruta")

# Godot (x, y, z) -> Blender (x, -z, y); com export_yup=True volta para Godot (x, y, z).
G2B = Matrix(((1.0, 0.0, 0.0), (0.0, 0.0, -1.0), (0.0, 1.0, 0.0)))

CORES = {
    "rocha": ((0.58, 0.34, 0.22), 0.0, 0.95, 0.0),
    "resina": ((0.18, 0.08, 0.045), 0.05, 0.34, 0.0),
    "ovo": ((0.78, 0.40, 0.11), 0.0, 0.24, 1.2),
    "carapaca": ((0.38, 0.25, 0.17), 0.06, 0.58, 0.0),
    "arbusto": ((0.30, 0.22, 0.16), 0.0, 0.88, 0.0),
}


def limpar():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    for ma in list(bpy.data.materials):
        bpy.data.materials.remove(ma)


def fazer_mat(nome):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    cor, metal, aspero, luz = CORES[nome]
    p.inputs["Base Color"].default_value = (*[c ** 2.2 for c in cor], 1.0)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = aspero
    if luz > 0.0 and "Emission Color" in p.inputs:
        p.inputs["Emission Color"].default_value = (*cor, 1.0)
        p.inputs["Emission Strength"].default_value = luz
    return m


def exportar_bm(nome_arq, partes):
    """partes: lista de (nome_no, bmesh, lista_materiais, smooth_bool)."""
    limpar()
    col = bpy.context.scene.collection
    obs = []
    for nome_no, bm, mats, smooth in partes:
        bmesh.ops.transform(bm, matrix=G2B.to_4x4(), verts=bm.verts)
        bm.normal_update()
        for f in bm.faces:
            f.smooth = smooth
        if not smooth:
            vivas = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(46.0)]
            if vivas:
                bmesh.ops.split_edges(bm, edges=vivas)
        me = bpy.data.meshes.new(nome_no)
        bm.to_mesh(me)
        bm.free()
        for m_nm in mats:
            me.materials.append(fazer_mat(m_nm))
        ob = bpy.data.objects.new(nome_no, me)
        col.objects.link(ob)
        obs.append(ob)

    os.makedirs(SAIDA, exist_ok=True)
    caminho = os.path.join(SAIDA, nome_arq + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(
        filepath=caminho,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_image_format="NONE",
    )
    tris = sum(len(ob.data.polygons) for ob in obs)
    tam = os.path.getsize(caminho) / 1024.0
    print(f"OK {nome_arq}.glb: {tris} polys, {tam:.0f} KB")


def smoothstep_py(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


# ==============================================================================
# 1. CONTRAFORTE DE ARENITO ESTRATIFICADO (bloco_arenito_0..2.glb)
#    Base larga e saia funda (-1.8 m até +altura) para nunca flutuar em encostas.
# ==============================================================================

def _bloco_arenito(semente, tam, camadas=5):
    bm = bmesh.new()
    sx, sy, sz = tam
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    off = Vector((semente * 13.7, semente * 7.3, semente * 19.1))
    for v in bm.verts:
        p = v.co.copy()
        # y_norm: 0 na base (-1), 1 no topo (+1)
        yn = (p.y + 1.0) * 0.5
        # Contraforte mais largo embaixo (1.28) e afinando no topo (0.72) -> nunca parece rocha flutuante!
        piramide = 1.28 - 0.56 * smoothstep_py(0.15, 0.98, yn)
        # Degraus estratificados horizontais de arenito
        camada = math.floor(yn * camadas) / camadas
        degrau = (yn - camada) * camadas
        sal = 0.88 + 0.16 * math.sin(camada * 15.0 + semente) - 0.12 * smoothstep_py(0.70, 1.0, degrau)
        n_grande = noise.noise(p * 1.4 + off)
        n_fino = noise.noise(p * 3.6 + off * 2.1)
        qx = abs(p.x) ** 0.78 * (1.0 if p.x >= 0 else -1.0)
        qz = abs(p.z) ** 0.78 * (1.0 if p.z >= 0 else -1.0)
        r = (sal + 0.24 * n_grande + 0.08 * n_fino) * piramide
        # Base afunda até -1.8 m abaixo da origem (saia no chão/encosta)
        y_m = -1.8 + yn * (sy + 1.8) + 0.07 * n_fino * sy
        v.co = Vector((qx * sx * 0.5 * r, y_m, qz * sz * 0.5 * r))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build_arenitos():
    configs = [
        ("bloco_arenito_0", 11, (5.6, 8.2, 5.2), 6),
        ("bloco_arenito_1", 29, (6.8, 5.4, 5.4), 4),
        ("bloco_arenito_2", 47, (4.8, 10.5, 4.8), 7),
    ]
    for nome, sem, tam, cam in configs:
        bm = _bloco_arenito(sem, tam, cam)
        exportar_bm(nome, [(nome, bm, ["rocha"], False)])


# ==============================================================================
# 2. TUBO ORGÂNICO (os galhos do arbusto e as gavinhas do ninho dos casulos)
# ==============================================================================

def _tubo_organico(bm, pts, raios, n_seg=10, mat_idx=0, seed=1.0, deform=0.20):
    rings = []
    k_pts = len(pts)
    for i, (p, rr) in enumerate(zip(pts, raios)):
        p = Vector(p)
        if i == 0:
            tg = (Vector(pts[1]) - p).normalized()
        elif i == k_pts - 1:
            tg = (p - Vector(pts[-2])).normalized()
        else:
            tg = (Vector(pts[i + 1]) - Vector(pts[i - 1])).normalized()
        ref = Vector((0.0, 0.0, 1.0)) if abs(tg.z) < 0.9 else Vector((1.0, 0.0, 0.0))
        ex = tg.cross(ref).normalized()
        ey = ex.cross(tg).normalized()
        ring = []
        for j in range(n_seg):
            a = j * math.tau / n_seg
            costela = 1.0 + deform * math.sin(a * 4.0 + i * 0.45 + seed) + 0.14 * noise.noise(p * 0.7 + Vector((math.cos(a), math.sin(a), seed)))
            v = p + (ex * math.cos(a) + ey * math.sin(a)) * (rr * costela)
            ring.append(bm.verts.new(v))
        rings.append(ring)

    for i in range(k_pts - 1):
        ra, rb = rings[i], rings[i + 1]
        for j in range(n_seg):
            j2 = (j + 1) % n_seg
            f = bm.faces.new([ra[j], ra[j2], rb[j2], rb[j]])
            f.material_index = mat_idx
    f0 = bm.faces.new(list(reversed(rings[0])))
    f0.material_index = mat_idx
    f1 = bm.faces.new(rings[-1])
    f1.material_index = mat_idx


# ==============================================================================
# 4. CACHO DE CASULOS ORGÂNICOS (cacho_casulos.glb)
# ==============================================================================

def _ovo_organico(bm, centro, escala, rot_euler, mat_idx=0):
    t = bmesh.new()
    bmesh.ops.create_uvsphere(t, u_segments=12, v_segments=8, radius=0.5)
    for v in t.verts:
        p = v.co
        tapa = 1.0 - 0.24 * p.y
        v.co = Vector((p.x * tapa * escala.x, p.y * escala.y, p.z * tapa * escala.z))
    M = Matrix.Translation(Vector(centro)) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    bmesh.ops.transform(t, matrix=M, verts=t.verts)
    for f in t.faces:
        f.material_index = mat_idx
        f.smooth = True
    me = bpy.data.meshes.new("_tmp_ovo")
    t.to_mesh(me)
    t.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def build_cacho_casulos():
    bm = bmesh.new()
    _tubo_organico(bm, [(-1.05, -0.05, 0.1), (0.0, 0.28, -0.15), (1.05, -0.05, 0.15)], [0.36, 0.56, 0.34], n_seg=8, mat_idx=0, seed=2.1)
    _tubo_organico(bm, [(0.05, -0.05, -0.90), (0.0, 0.32, 0.0), (-0.08, -0.05, 0.88)], [0.32, 0.52, 0.30], n_seg=8, mat_idx=0, seed=6.7)
    ovos = (
        ((0.0, 0.62, 0.0), (0.68, 0.96, 0.66), (0.06, 0.2, -0.05)),
        ((-0.46, 0.48, 0.26), (0.52, 0.78, 0.50), (0.24, 0.6, 0.28)),
        ((0.48, 0.47, 0.22), (0.50, 0.74, 0.48), (0.18, -0.5, -0.32)),
        ((-0.30, 0.44, -0.40), (0.48, 0.68, 0.46), (-0.28, 0.3, 0.22)),
        ((0.38, 0.42, -0.36), (0.44, 0.64, 0.44), (-0.25, -0.4, -0.25)),
        ((-0.68, 0.30, -0.06), (0.36, 0.52, 0.36), (0.12, 0.1, 0.48)),
        ((0.12, 0.34, 0.58), (0.38, 0.54, 0.38), (0.42, -0.2, -0.10)),
    )
    for c, esc, rot in ovos:
        _ovo_organico(bm, c, Vector(esc), rot, mat_idx=1)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    exportar_bm("cacho_casulos", [("CachoCasulos", bm, ["resina", "ovo"], True)])


# ==============================================================================
# 5. CARAPAÇA MORTA & ARBUSTO SECO (carapaca_morta.glb, arbusto_seco.glb)
# ==============================================================================

def build_carapaca():
    """Carapaça quitinosa grande segmentada e quebrada para a entrada da caverna."""
    bm = bmesh.new()
    for k in range(5):
        z0 = -1.1 + k * 0.48
        w = 1.15 - k * 0.12
        h = 0.72 - k * 0.07
        pts_an = []
        for s in (0.0, 0.42):
            ring = []
            for j in range(10):
                ang = math.pi * j / 9.0
                px = math.cos(ang) * w * (1.0 - s * 0.16)
                py = math.sin(ang) * h * (1.0 - s * 0.12) - 0.05
                pz = z0 + s + 0.09 * math.sin(ang * 2.0)
                ring.append(bm.verts.new(Vector((px, py, pz))))
            pts_an.append(ring)
        for j in range(9):
            f = bm.faces.new([pts_an[0][j], pts_an[0][j + 1], pts_an[1][j + 1], pts_an[1][j]])
            f.material_index = 0
    # Pernas secas quebradas dos lados
    for s in (-1.0, 1.0):
        for zp in (-0.4, 0.25):
            _tubo_organico(bm, [(s * 0.9, 0.15, zp), (s * 1.45, 0.35, zp + 0.15), (s * 1.75, -0.05, zp + 0.3)], [0.09, 0.06, 0.02], n_seg=6, mat_idx=0, seed=s + zp)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.07)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    exportar_bm("carapaca_morta", [("Carapaca", bm, ["carapaca"], False)])


def build_arbusto():
    bm = bmesh.new()
    rng = random.Random(351)
    for k in range(7):
        ang = k * math.tau / 7.0 + rng.uniform(-0.25, 0.25)
        incl = rng.uniform(0.35, 0.82)
        comp = rng.uniform(1.0, 1.8)
        d0 = Vector((math.cos(ang) * incl, 0.9, math.sin(ang) * incl)).normalized()
        p0 = Vector((0.0, -0.1, 0.0))
        p1 = p0 + d0 * (comp * 0.5) + Vector((rng.uniform(-0.15, 0.15), 0.1, rng.uniform(-0.15, 0.15)))
        p2 = p1 + (d0 + Vector((rng.uniform(-0.3, 0.3), 0.2, rng.uniform(-0.3, 0.3)))).normalized() * (comp * 0.5)
        _tubo_organico(bm, [p0, p1, p2], [0.065, 0.040, 0.014], n_seg=6, mat_idx=0, seed=k * 2.3, deform=0.12)
        p3 = p1 + Vector((math.cos(ang + 0.6) * 0.45, 0.45, math.sin(ang + 0.6) * 0.45))
        _tubo_organico(bm, [p1, p3], [0.032, 0.010], n_seg=5, mat_idx=0, seed=k * 5.1, deform=0.10)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    exportar_bm("arbusto_seco", [("Arbusto", bm, ["arbusto"], False)])


def main():
    build_arenitos()
    build_cacho_casulos()
    build_carapaca()
    build_arbusto()


if __name__ == "__main__":
    main()
