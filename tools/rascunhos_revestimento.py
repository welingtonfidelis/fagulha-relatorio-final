#!/usr/bin/env python3
"""O revestimento dos prédios da base (docs/VISUAL-BASE.md §13): a casca impressa é a primeira fase da obra, e os
drones vestem os prédios com o metal refinado, na língua da sonda. A folha mostra três jeitos de vestir:

  A. As chapas em níveis (a armadura da sonda): fileiras de chapas brancas entre as costelas impressas.
  B. O esqueleto por fora: colunas nas quinas, anéis e travas em X, chapas só na coroa.
  C. A carenagem lisa (o casco da nave): uma casca de metal contínua, com frisos e as portas em moldura.

Os prédios são os do jogo (tools/base_blender.py: o hangar e a fábrica); o revestimento vai por cima dos prismas
impressos deles. As chapas usam a pele da sonda (a foto CC0 da chapa pintada, relatório §248) e a casca impressa, as
camadas do `impresso.gdshader`. Cycles, na luz do deserto (tools/kit_alta.py).

Rodar (Blender em segundo plano; o Chrome monta a folha):
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/rascunhos_revestimento.py
  -> tools/capturas/revestimento/<caminho>_<vista>.png e tools/capturas/revestimento/folha.png
"""
import math
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

import base_blender as BB  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_blender as K  # noqa: E402
from revestimento import RODAPE, Caixa, Prisma, esqueleto, placa, ponto  # noqa: E402,F401

R = math.radians
V = Vector
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "tools", "capturas", "revestimento")
PELE = "blue_metal_plate"
PELE_MEDIA = 0.0456  # a luminância média linear da foto, a do jogo (o `KA.media` do Blender fica na escala do arquivo)


# ================================================================ os três jeitos de vestir

def _anel(no, c, y, alto, r0, r1, h, n, fase, mais, mat):
    """Um anel do prisma (a fatia de `y` a `y + alto`), `mais` metros para fora, na inclinação dele."""
    ra = r0 + (r1 - r0) * (y - c[1]) / h
    rb = r0 + (r1 - r0) * (y + alto - c[1]) / h
    dr = mais / math.cos(math.pi / n)
    K.prism(no, (c[0], y, c[2]), ra + dr, rb + dr, alto, n, mat, fase=fase, bevel=0.01)


def chapas(no, P, ate=1.0, coroa_alta=0.36):
    """A. As chapas em níveis: fileiras de chapas brancas entre as costelas, uma faixa laranja embaixo, a coroa
    grafite com a luz no alto."""
    topo = P.y1 - coroa_alta
    segs = [(0.03, 0.43), (0.57, 0.97)] if P.no_meio else [(0.09, 0.91)]
    filas = max(1, round((topo - P.base) / 1.45))
    passo = (topo - P.base) / filas
    cheias = filas if ate >= 1.0 else int(filas * ate)  # as fileiras prontas; a seguinte vai pela metade
    for k, F in enumerate(P.faces):
        for i in range(min(filas, cheias + 1)):
            ya, yb = P.base + i * passo, P.base + (i + 1) * passo
            if i == cheias and k % 2 == 1:
                # a face que ainda espera a chapa: a beira quente da solda em cima da fileira de baixo
                placa(no, F, 0.03, 0.97, P.v(ya - 0.03), P.v(ya + 0.02), 0.06, 0.03, "luz_fogo", bevel=0.005)
                continue
            for u0, u1 in segs:
                placa(no, F, u0, u1, P.v(ya + 0.045), P.v(yb - 0.045), 0.05, 0.07, "casco")
                if i == 0 and not P.telhado:
                    placa(no, F, u0, u1, P.v(ya + 0.07), P.v(ya + 0.24), 0.12, 0.03, "laranja", bevel=0.008)
                if i % 2 == 1:  # as chapas das fileiras ímpares com um friso grafite no meio, como a sonda
                    ym = (ya + yb) * 0.5
                    placa(no, F, u0 + 0.02, u1 - 0.02, P.v(ym - 0.03), P.v(ym + 0.03), 0.12, 0.02, "grafite",
                          bevel=0.005)
                if i == cheias:
                    placa(no, F, u0, u1, P.v(yb - 0.07), P.v(yb - 0.03), 0.12, 0.02, "luz_fogo", bevel=0.005)
        if ate >= 1.0:
            u0, u1 = (0.0, 1.0) if P.no_meio else (0.07, 0.93)
            placa(no, F, u0, u1, P.v(topo + 0.03), P.v(P.y1 - 0.02), 0.05, 0.1, "grafite")
            placa(no, F, 0.25, 0.75, P.v(topo + 0.13), P.v(topo + 0.21), 0.15, 0.02, "luz_azul", bevel=0.004)
    if isinstance(P, Caixa) and ate >= 1.0:
        P.tampo(no, "casco", 0.0)


def carenagem(no, P, ate=1.0, tampa=True):
    """C. A carenagem lisa: uma casca de metal contínua por cima de tudo (das costelas também), de quinas
    arredondadas, com frisos, uma faixa de luz, a faixa laranja embaixo e as portas em moldura."""
    if isinstance(P, Caixa):
        # o túnel: a casca por cima dos lados e do tampo, a frente atrás das colunas do portal (o vão fica aberto)
        fora, z0 = 0.12, -5.6
        y0, y1 = P.base, P.y1 + 0.12
        zc, comp = (z0 + P.z1) * 0.5, P.z1 - z0
        larg = 2.0 * (P.x + fora)
        K.box(no, (0.0, (y0 + y1) * 0.5, zc), (larg, y1 - y0, comp), "casco", bevel=0.18)
        K.box(no, (0.0, y0 + 0.13, zc), (larg + 0.06, 0.26, comp + 0.03), "laranja", bevel=0.03)
        for sx in (-1.0, 1.0):
            K.box(no, (sx * (larg * 0.5 + 0.01), y1 - 0.55, zc), (0.03, 0.08, comp * 0.8), "luz_azul", bevel=0.005)
        return
    fora = P.costela_fora + 0.12
    dr = fora / math.cos(math.pi / P.n)
    topo = P.y1 - 0.02
    linha = P.base + (topo - P.base) * ate
    alto = linha - P.base
    K.prism(no, (P.c[0], P.base, P.c[2]), P.raio(P.base) + dr, P.raio(linha) + dr, alto, P.n, "casco",
            fase=P.fase, bevel=0.22 if alto > 0.6 else 0.05)
    args = (P.c, P.r0, P.r1, P.h, P.n, P.fase)
    if not P.telhado:
        _anel(no, *args[:1], P.base, 0.26, *args[1:], fora + 0.03, "laranja")
    y = P.base + 1.6
    while y < linha - 0.6:
        _anel(no, P.c, y, 0.045, P.r0, P.r1, P.h, P.n, P.fase, fora + 0.012, "escuro")
        y += 1.6
    if ate >= 1.0:
        _anel(no, P.c, topo - 0.55, 0.08, P.r0, P.r1, P.h, P.n, P.fase, fora + 0.015, "luz_azul")
        if tampa and not P.coberto:
            K.prism(no, (P.c[0], topo - 0.05, P.c[2]), P.raio(topo) + dr - 0.05, P.raio(topo) + dr - 0.35, 0.16,
                    P.n, "grafite", fase=P.fase, bevel=0.04)
    else:
        # a linha da obra: a beira quente da solda
        _anel(no, P.c, linha - 0.03, 0.05, P.r0, P.r1, P.h, P.n, P.fase, fora + 0.01, "luz_fogo")
    if P.porta and ate >= 1.0:
        ang, alto_p, larg = P.porta
        ap = (P.raio(alto_p * 0.5) * math.cos(math.pi / P.n)) + fora
        d = V((math.cos(ang), 0.0, math.sin(ang)))
        cx = V((P.c[0], alto_p * 0.5, P.c[2])) + d * (ap + 0.06)
        rot = (0.0, -ang + math.pi / 2.0, 0.0)
        K.box(no, tuple(cx), (larg + 0.5, alto_p + 0.35, 0.22), "grafite", bevel=0.05, rot=rot)
        K.box(no, tuple(cx + d * 0.08), (larg, alto_p, 0.12), "furo", bevel=0.02, rot=rot)
        K.box(no, tuple(cx + d * 0.14 + V((0.0, alto_p * 0.5 + 0.08, 0.0))), (larg + 0.6, 0.22, 0.14), "laranja",
              bevel=0.03, rot=rot)
        K.box(no, tuple(cx + d * 0.2 + V((0.0, alto_p * 0.5 - 0.12, 0.0))), (larg * 0.8, 0.05, 0.04), "luz_azul",
              bevel=0.005, rot=rot)


JEITOS = {"a": chapas, "b": esqueleto, "c": carenagem}


# ================================================================ os prédios

def hangar_prismas():
    ps = []
    for k, (x, z, r, h) in enumerate(BB.HANGAR_PLATAFORMAS):
        porta = (-math.pi / 2.0, 2.7, 2.0) if k == 0 else None  # (a baia de serviço, em -Z)
        ps.append(Prisma((x, -1.2, z), r * 1.14, r * 0.92, h + 1.2, 6, math.pi / 6,
                         [j * math.pi / 3.0 for j in range(6)], costela_fora=0.42, porta=porta))
    return ps


def fabrica_prismas():
    sz = 2.2
    cost = [math.atan2(math.cos(a), math.sin(a)) for a in (k * math.pi / 4.0 + math.pi / 8.0 for k in range(8))]
    ps = [Prisma((0.0, -1.2, sz), 6.9, 6.2, 5.4, 8, math.pi / 8, cost, costela_fora=0.78, coberto=True),
          Prisma((0.0, 4.1, sz), 6.0, 4.4, 1.5, 8, math.pi / 8, [], costela_fora=0.0, telhado=True),
          Caixa(2.4, -1.2, 4.0, -6.0, -4.1)]
    for sx, sz_t, ht in ((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2)):
        ps.append(Prisma((sx, -1.2, sz_t), 1.75, 1.40, ht + 1.2, 6, math.pi / 6,
                         [j * math.pi / 3.0 for j in range(6)], costela_fora=0.22))
    return ps


PREDIOS = {
    "hangar": (BB.build_hangar, hangar_prismas,
               ((-16.5, 8.8, -15.0), (-2.2, 1.7, 0.1), 35.0)),
    "fabrica": (BB.build_fabrica, fabrica_prismas,
                ((18.0, 10.5, -17.0), (0.0, 2.6, 1.5), 27.0)),
}


# ================================================================ os materiais

def _no(nt, tipo, **kw):
    n = nt.nodes.new(tipo)
    for k, v in kw.items():
        setattr(n, k, v)
    return n


def mat_chapa(nome):
    """A chapa com a pele da sonda: a foto da chapa pintada pelos três eixos, o brilho dela dividido pela média vezes
    a cor do kit; a aspereza e o relevo dela."""
    cor, metal, aspero, _ = K.CORES_PREVIA[nome]
    m = bpy.data.materials.new("rv_" + nome)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    co = _no(nt, "ShaderNodeTexCoord").outputs["Object"]
    tc = KA._textura(nt, co, PELE, "diff", 1.0)
    tr = KA._textura(nt, co, PELE, "rough", 1.0, cor=False)
    tn = KA._textura(nt, co, PELE, "nor_gl", 1.0, cor=False)
    bw = _no(nt, "ShaderNodeRGBToBW")
    nt.links.new(tc.outputs["Color"], bw.inputs["Color"])
    div = _no(nt, "ShaderNodeMath", operation="MULTIPLY")
    div.inputs[1].default_value = 1.0 / PELE_MEDIA
    nt.links.new(bw.outputs["Val"], div.inputs[0])
    mul = _no(nt, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    mul.inputs["Factor"].default_value = 1.0
    mul.inputs[6].default_value = (*[c ** 2.2 for c in cor], 1.0)
    nt.links.new(div.outputs["Value"], mul.inputs[7])
    nt.links.new(mul.outputs[2], p.inputs["Base Color"])
    rb = _no(nt, "ShaderNodeRGBToBW")
    nt.links.new(tr.outputs["Color"], rb.inputs["Color"])
    rm = _no(nt, "ShaderNodeMath", operation="MULTIPLY", use_clamp=True)
    rm.inputs[1].default_value = aspero / 0.2845
    nt.links.new(rb.outputs["Val"], rm.inputs[0])
    nt.links.new(rm.outputs["Value"], p.inputs["Roughness"])
    p.inputs["Metallic"].default_value = metal
    nm = _no(nt, "ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 0.6
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], p.inputs["Normal"])
    return m


def mat_impresso():
    """As camadas da casca impressa (como o `impresso.gdshader`): cordões de 14 cm em dois tons, com o sulco."""
    m = bpy.data.materials.new("rv_impresso")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    co = _no(nt, "ShaderNodeTexCoord").outputs["Object"]
    sep = _no(nt, "ShaderNodeSeparateXYZ")
    nt.links.new(co, sep.inputs[0])
    k = _no(nt, "ShaderNodeMath", operation="MULTIPLY")
    k.inputs[1].default_value = 1.0 / 0.14
    nt.links.new(sep.outputs["Z"], k.inputs[0])
    fr = _no(nt, "ShaderNodeMath", operation="FRACT")
    nt.links.new(k.outputs["Value"], fr.inputs[0])
    # o sulco: 0 nas beiras do cordão, 1 no meio
    s1 = _no(nt, "ShaderNodeMath", operation="SINE")
    pi = _no(nt, "ShaderNodeMath", operation="MULTIPLY")
    pi.inputs[1].default_value = math.pi
    nt.links.new(fr.outputs["Value"], pi.inputs[0])
    nt.links.new(pi.outputs["Value"], s1.inputs[0])
    pw = _no(nt, "ShaderNodeMath", operation="POWER")
    pw.inputs[1].default_value = 0.35
    nt.links.new(s1.outputs["Value"], pw.inputs[0])
    # o tom de cada cordão, um sim, outro não
    meio = _no(nt, "ShaderNodeMath", operation="MULTIPLY")
    meio.inputs[1].default_value = 0.5
    nt.links.new(k.outputs["Value"], meio.inputs[0])
    fr2 = _no(nt, "ShaderNodeMath", operation="FRACT")
    nt.links.new(meio.outputs["Value"], fr2.inputs[0])
    st = _no(nt, "ShaderNodeMath", operation="GREATER_THAN")
    st.inputs[1].default_value = 0.5
    nt.links.new(fr2.outputs["Value"], st.inputs[0])
    tom = _no(nt, "ShaderNodeMix", data_type="RGBA")
    tom.inputs[6].default_value = (*[c ** 2.2 for c in (0.56, 0.52, 0.47)], 1.0)
    tom.inputs[7].default_value = (*[c ** 2.2 for c in (0.49, 0.45, 0.40)], 1.0)
    nt.links.new(st.outputs["Value"], tom.inputs["Factor"])
    sulco = _no(nt, "ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    sulco.inputs["Factor"].default_value = 1.0
    nt.links.new(tom.outputs[2], sulco.inputs[6])
    mr = _no(nt, "ShaderNodeMapRange")
    mr.inputs["To Min"].default_value = 0.68
    nt.links.new(pw.outputs["Value"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], sulco.inputs[7])
    nt.links.new(sulco.outputs[2], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.9
    p.inputs["Metallic"].default_value = 0.0
    return m


def materiais():
    K._mats_cache.clear()
    ms = []
    for nome in K.MATS:
        if nome == "impresso":
            ms.append(mat_impresso())
        elif nome in ("casco", "laranja", "grafite", "metal", "escuro", "listras"):
            ms.append(mat_chapa("laranja" if nome == "listras" else nome))
        else:
            ms.append(K.material(nome))
    return ms


# ================================================================ a cena

def por_na_cena(sc, nos, mats):
    for n in nos:
        if n.vazio or n.bm is None:
            continue
        bm = n.bm
        bmesh.ops.transform(bm, matrix=K.G2B.to_4x4(), verts=bm.verts)
        me = bpy.data.meshes.new(n.nome)
        bm.to_mesh(me)
        bm.free()
        n.bm = None
        for m in mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(n.nome, me)
        sc.collection.objects.link(ob)


def _importar(arquivo):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "armaduras", arquivo))
    return [x for x in bpy.data.objects if x not in antes]


def drone(sc, pos, olha, escala=1.4):
    """Um drone de manutenção da base como o jogo o monta (scripts/jogo/drone_padrao.gd: o corpo `drone.glb` com o
    bico `drone_solda.glb` no engate da barriga) parado no ar em `pos`, de frente para `olha`, com a faísca da solda
    no bico. (Maior que no jogo, para ler na folha.)"""
    corpo = _importar("drone.glb")
    raiz = [x for x in corpo if x.parent is None]
    engate = next((x for x in corpo if x.name.startswith("Engate")), None)
    solda = _importar("drone_solda.glb")
    for x in solda:
        if x.parent is None and engate is not None:
            x.parent = engate
    d = (olha - pos)
    d.y = 0.0
    d.normalize()
    for x in raiz:
        x.location = K.G2B @ pos
        x.rotation_mode = "XYZ"
        x.rotation_euler = (0.0, 0.0, math.atan2(-d.x, -d.z))  # (a frente do modelo é o -Z do jogo)
        x.scale = (escala, escala, escala)
    bpy.context.view_layer.update()
    bico = next((x for x in solda if x.name.startswith("Bico")), None)
    fa = bico.matrix_world.translation.copy() if bico else K.G2B @ pos.lerp(olha, 0.8)
    luz = bpy.data.lights.new("solda", "POINT")
    luz.energy = 80.0
    luz.color = (1.0, 0.55, 0.2)
    ob = bpy.data.objects.new("solda", luz)
    ob.location = fa
    sc.collection.objects.link(ob)
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=2, radius=0.06)
    me = bpy.data.meshes.new("faisca")
    t.to_mesh(me)
    t.free()
    me.materials.append(K.material("luz_fogo"))
    ob = bpy.data.objects.new("faisca", me)
    ob.location = fa
    sc.collection.objects.link(ob)


def foto(predio, jeito, ate, nome):
    build, prismas, (de, para, lente) = PREDIOS[predio]
    amb = KA.AMBIENTES["deserto"]
    sc = KA._cena_base(amb)
    sc.render.resolution_x, sc.render.resolution_y = 1120, 630
    sc.cycles.samples = 48
    KA._chao(amb)
    mats = materiais()
    nos = build()
    if jeito:
        veste = K.NoBuilder("Veste", (0.0, 0.0, 0.0))
        for P in prismas():
            JEITOS[jeito](veste, P, ate)
        nos.append(veste)
    por_na_cena(sc, nos, mats)
    if jeito and ate < 1.0:
        # dois drones soldando na linha da obra, nas faces do prédio que olham a câmera
        P = prismas()[1 if predio == "hangar" else 0]
        linha = RODAPE + (P.y1 - RODAPE) * ate
        olho = math.atan2(de[2] - P.c[2], de[0] - P.c[0])
        for ang in (olho + 0.55, olho - 0.6):
            d = V((math.cos(ang), 0.0, math.sin(ang)))
            ap = P.raio(linha) * math.cos(math.pi / P.n) + P.costela_fora + 0.2
            parede = V((P.c[0], linha, P.c[2])) + d * ap
            drone(sc, parede + d * 0.75 + V((0.0, 0.25, 0.0)), parede)
    KA._camera(sc, de, para, lente)
    os.makedirs(SAIDA, exist_ok=True)
    sc.render.filepath = os.path.join(SAIDA, nome + ".png")
    bpy.ops.render.render(write_still=True)
    print("FOTO", sc.render.filepath)


TEXTOS = {
    "a": ("As chapas em níveis", "a armadura da sonda: fileiras de chapas brancas entre as costelas impressas, a faixa "
          "laranja embaixo e a coroa com luz. Lê como impresso por dentro e blindado por fora."),
    "b": ("O esqueleto por fora", "colunas nas quinas, anéis a cada 2 m e travas em X; chapas só na coroa. A casca "
          "fica à mostra entre as vigas: obra industrial reforçada, a mais fácil de vestir aos poucos."),
    "c": ("A carenagem lisa", "o casco da nave: uma casca de metal contínua por cima de tudo, com frisos, a faixa de "
          "luz e as portas em moldura. A casca impressa só no rodapé."),
}


def montar_folha():
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 520, 293
    css = ("body{margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6}"
           ".t{padding:14px 18px 2px;font-size:22px}.s{padding:0 18px 8px;color:#9aa;font-size:13px}"
           ".n{padding:10px 18px 0}.n b{font-size:19px;color:#f0b47a}.n span{color:#b8b2a6}"
           ".l{display:flex;gap:6px;padding:6px 18px}.f{position:relative}"
           ".f img{width:%dpx;height:%dpx;display:block;border-radius:4px}"
           ".f div{position:absolute;left:8px;bottom:6px;font-size:13px;color:#fff;text-shadow:0 1px 3px #000}"
           % (L, A))
    h = ["<html><head><meta charset='utf-8'><style>%s</style></head><body>" % css,
         "<div class='t'>O revestimento dos prédios (VISUAL-BASE §13)</div>",
         "<div class='s'>A casca impressa é a primeira fase; os drones vestem o prédio com o metal refinado, de baixo "
         "para cima. O hangar e a fábrica do jogo, a pele da sonda nas chapas, Cycles no deserto.</div>",
         "<div class='n'><b>Hoje</b> <span>— a casca impressa</span></div><div class='l'>"]
    for arq, rot in (("hoje_hangar", "o hangar"), ("hoje_fabrica", "a fábrica")):
        h.append("<div class='f'><img src='file://%s/%s.png'><div>%s</div></div>" % (SAIDA, arq, rot))
    h.append("</div>")
    for j, (nome, txt) in TEXTOS.items():
        h.append("<div class='n'><b>%s · %s</b> <span>— %s</span></div><div class='l'>" % (j.upper(), nome, txt))
        for arq, rot in (("hangar_vestindo", "o hangar vestindo (os drones soldando)"),
                         ("hangar_vestido", "o hangar vestido"), ("fabrica_vestida", "a fábrica vestida")):
            h.append("<div class='f'><img src='file://%s/%s_%s.png'><div>%s</div></div>" % (SAIDA, j, arq, rot))
        h.append("</div>")
    h.append("</body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w", encoding="utf-8") as f:
        f.write("".join(h))
    W, H = 3 * L + 48, 92 + 4 * (A + 50) + 20
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    so = set(args) - {"folha"}
    trabalhos = [("hangar", None, 1.0, "hoje_hangar"), ("fabrica", None, 1.0, "hoje_fabrica")]
    for j in JEITOS:
        trabalhos += [("hangar", j, 0.6, "%s_hangar_vestindo" % j), ("hangar", j, 1.0, "%s_hangar_vestido" % j),
                      ("fabrica", j, 1.0, "%s_fabrica_vestida" % j)]
    for predio, jeito, ate, nome in trabalhos:
        if so and nome not in so:
            continue
        foto(predio, jeito, ate, nome)
    if not so or "folha" in args:
        montar_folha()


if __name__ == "__main__":
    main()
