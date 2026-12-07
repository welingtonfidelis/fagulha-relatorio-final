# As peças de montar as máquinas no Blender (o andador, o cerco e o leve em `andador.py`; o caça e o buggy em
# `veiculos.py`): caixas, cascas convexas, cilindros e vigas com chanfro e painéis, cada uma com o material por nome,
# juntadas numa malha por peça com a origem no pivô dela; depois, montar a hierarquia, exportar o .glb e tirar a
# folha de prévia (quatro vistas em EEVEE, com o robô do jogador ao lado para a escala).
#
# Coordenadas da Godot (y para cima, a frente em -Z, a direita em +X). Materiais por nome (o jogo troca pelos dele):
# casco, escuro, laranja, metal, listras, luz_azul, luz_fogo, dentro, borracha, luz_potencia.
import math
import os

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

R = math.radians

# Godot (x, y, z) -> Blender (x, -z, y)
G2B = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
MATS = ["casco", "escuro", "laranja", "metal", "listras", "luz_azul", "luz_fogo", "dentro", "borracha", "luz_potencia",
        "ferrugem"]
CASCO, ESCURO, LARANJA, METAL, LISTRAS, AZUL, FOGO, DENTRO, BORRACHA, POTENCIA, FERRUGEM = range(11)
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
    "ferrugem": ((0.56, 0.29, 0.15), 0.3, 0.6, 0.0),  # a ponta das patas da sonda (doc §148)
    "luz_potencia": ((1.0, 0.55, 0.15), 0.0, 0.4, 2.0),
}

UP = Vector((0, 1, 0))


def limpar():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)


limpar()
col = bpy.context.scene.collection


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
    sobra = list(dict.fromkeys(g for g in r["geom_interior"] + r["geom_unused"] if isinstance(g, bmesh.types.BMVert)))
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
        cilindro(p, c - d, c + d, r, mat, 14)


def torno(p, c, eixo, perfil, n=32, liso=True, fase=0.0):
    """Um sólido de revolução em volta de `eixo` (passando por `c`): `perfil` é um polígono fechado de pontos
    (raio, altura ao longo do eixo, material); cada trecho leva o material do ponto em que começa. Para pneus,
    dutos, cubos e volantes. O raio nunca é zero (o meio fica oco)."""
    c = Vector(c)
    a = Vector(eixo).normalized()
    e1 = a.orthogonal().normalized()
    e2 = a.cross(e1)
    t = bmesh.new()
    aneis = []
    for r, h, _ in perfil:
        aneis.append([t.verts.new(c + a * h + (e1 * math.cos(fase + j * math.tau / n) +
                                               e2 * math.sin(fase + j * math.tau / n)) * r) for j in range(n)])
    k = len(perfil)
    for i in range(k):
        i2 = (i + 1) % k
        for j in range(n):
            j2 = (j + 1) % n
            f = t.faces.new([aneis[i][j], aneis[i][j2], aneis[i2][j2], aneis[i2][j]])
            f.material_index = perfil[i][2]
            f.smooth = liso
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    p.anexar(t)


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


def montar(pecas):
    """Uma malha por peça, cada uma presa à mãe com a origem no próprio pivô. Devolve {nome: objeto}."""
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


def exportar_glb(obs, caminho, raiz="Casco"):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs.values():
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[raiz]
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_image_format="NONE")
    tris = sum(len(ob.data.polygons) for ob in obs.values())
    print("ok %s (%d peças, %d faces)" % (caminho, len(obs), tris))


def pose(ob, eixo, ang):
    """Põe o objeto `ob` (já montado) girado `ang` rad em volta do eixo da Godot `eixo` (no espaço da mãe), a partir
    do descanso: para as poses da prévia (o rotor deitado, a rampa aberta, as pernas recolhidas)."""
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Quaternion(G2B @ Vector(eixo), ang)


def previa_folha(saida, vistas, robo=V(3.4, 0, -0.6), antes_da_vista=None):
    """Quatro vistas (EEVEE) do que já está montado na cena, com o robô do jogador em `robo`, numa folha só.
    `vistas`: [(nome, de, para, lente)] em coordenadas da Godot. `antes_da_vista(i)` muda a pose antes de cada uma."""
    import numpy as np
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(raiz, "assets/robo/recon.glb"))  # o robô do jogador (doc §136)
    for o in bpy.context.selected_objects:
        if any(k in o.name for k in ("chama", "brasa")):
            o.hide_render = True
        if o.parent is None:
            o.location = G2B @ robo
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
    tmp = saida + "_vistas"
    os.makedirs(tmp, exist_ok=True)
    linhas = []
    for i, (nome, de, para, lente) in enumerate(vistas):
        if antes_da_vista:
            antes_da_vista(i)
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
    out.filepath_raw = saida
    out.file_format = "PNG"
    out.save()
    print("FOLHA", saida)
