#!/usr/bin/env python3
"""O rastejador pelo modelo dele (relatório §262): o modelo que ele fez no Tripo a partir do rascunho (§261),
cortado nas peças do jogo.

O modelo vem numa malha só (`tools/referencias/rastejador_tripo/modelo.fbx`, ~14 mil triângulos) com a textura de
cor em 2k. O jogo anima os insetos por peças rígidas (`PECAS` do `enxame_no.gd`: tórax, abdome, cabeça, mandíbulas,
coxa e canela de cada par de patas, braço e foice), cada uma no próprio espaço (a junta na origem, a frente em +Z, o
alto em +Y; os segmentos ao longo de +Z, com +Y para o lado do joelho). Aqui:
- as juntas: os pés são os pontos mais baixos; de cada pé (e da ponta de cada foice) o caminho pela malha até o
  corpo dá a linha do meio do membro (os anéis de mesma distância pela malha), o quadril (onde o caminho chega no
  corpo) e o joelho (o ponto mais longe da reta quadril–pé);
- cada triângulo vai para o osso mais perto (a distância dividida pela grossura do osso);
- cada peça é desbastada até o alvo e levada para o espaço dela; a carcaça é o bicho inteiro, de costas;
- o esqueleto do jogo sai das mesmas juntas, então o bicho parado fica na pose do modelo.

  blender -b --factory-startup -P tools/rastejador_tripo.py -- analise     (as juntas e o corte, em fotos)
  blender -b --factory-startup -P tools/rastejador_tripo.py -- exportar    (o .glb, a textura e o esqueletos.json)
"""
import heapq
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
REF = os.path.join(AQUI, "referencias", "rastejador_tripo")
INSETOS = os.path.join(RAIZ, "assets", "insetos")
SAIDA = os.path.join(AQUI, "capturas", "rastejador_tripo")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

K = 2.0  # o modelo (1 de comprimento) nas unidades do esqueleto; o jogo multiplica pelo TAMANHO do enxame_no.gd
G2B = Matrix(((1.0, 0.0, 0.0), (0.0, 0.0, -1.0), (0.0, 1.0, 0.0)))  # (o jogo, Y para cima, no Blender, Z para cima)

# o corpo pelo meio (x = 0), nas unidades do jogo: (y, z) de cada ponto e a grossura
EIXO_CABECA = [((0.62, 0.53), 0.17), ((0.55, 0.75), 0.15), ((0.5, 0.97), 0.1)]
EIXO_TORAX = [((0.6, 0.5), 0.24), ((0.56, 0.2), 0.25), ((0.56, -0.12), 0.24)]
EIXO_ABDOMEN = [((0.58, -0.15), 0.22), ((0.66, -0.36), 0.18), ((0.9, -0.62), 0.14), ((1.16, -0.8), 0.11),
                ((1.36, -0.92), 0.08), ((1.44, -1.0), 0.05)]
PIVO_CABECA = V((0.0, 0.62, 0.53))
PIVO_ABDOMEN = V((0.0, 0.56, -0.16))
ORIGEM = V((0.0, 0.5, 0.1))  # a origem do tórax (o jogo põe o corpo nela, na `altura` sobre o chão)
OMBRO = V((0.3, 0.68, 0.44))  # (aproximado: o caminho da foice acha o certo)
# a cauda em juntas (relatório §263): as três juntas que ele marcou na foto (a base da cauda, a curva lá no alto e o
# começo do ferrão) e a ponta, pelo meio da cauda
RABO = [V((0.0, 0.85, -0.33)), V((0.0, 1.37, -0.63)), V((0.0, 1.44, -0.86))]
PONTA_RABO = V((0.0, 1.43, -1.0))
RABO_DOBRA = 0.025  # a peça de depois entra um pouco na de antes: a junta dobrada não abre buraco
RABO_BALANCO = 0.12  # o balanço de lado de cada pedaço no andar (rad)


# ================================================================ o modelo

def carregar():
    """A malha dele no espaço do jogo (x, y, z) = (X, Z, -Y)·K, com o UV."""
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    bpy.ops.import_scene.fbx(filepath=os.path.join(REF, "modelo.fbx"))
    ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    t = bmesh.new()
    t.from_mesh(ob.data)
    m = G2B.inverted().to_4x4() @ Matrix.Scale(K, 4) @ ob.matrix_world
    bmesh.ops.transform(t, matrix=m, verts=t.verts)
    bmesh.ops.triangulate(t, faces=t.faces)
    t.verts.ensure_lookup_table()
    t.verts.index_update()
    t.faces.index_update()
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    return t


def vizinhos(t):
    viz = [[] for _ in t.verts]
    for e in t.edges:
        a, b = e.verts
        d = (a.co - b.co).length
        viz[a.index].append((b.index, d))
        viz[b.index].append((a.index, d))
    return viz


def dijkstra(viz, ini):
    dist = [math.inf] * len(viz)
    ant = [-1] * len(viz)
    dist[ini] = 0.0
    fila = [(0.0, ini)]
    while fila:
        d, i = heapq.heappop(fila)
        if d > dist[i]:
            continue
        for j, w in viz[i]:
            nd = d + w
            if nd < dist[j]:
                dist[j] = nd
                ant[j] = i
                heapq.heappush(fila, (nd, j))
    return dist, ant


def dist_linha(p, pts):
    """A distância de `p` à linha quebrada `pts`."""
    melhor = math.inf
    for a, b in zip(pts, pts[1:]):
        ab = b - a
        L2 = ab.length_squared
        u = 0.0 if L2 < 1e-12 else max(0.0, min(1.0, (p - a).dot(ab) / L2))
        melhor = min(melhor, (p - (a + ab * u)).length)
    return melhor


def eixo(pts):
    return [V((0.0, y, z)) for (y, z), _ in pts], [r for _, r in pts]


def dist_corpo(p):
    """Quanto `p` está fora do corpo (a distância ao eixo do meio, dividida pela grossura de lá)."""
    melhor = math.inf
    for e in (EIXO_CABECA, EIXO_TORAX, EIXO_ABDOMEN):
        ps, rs = eixo(e)
        for (a, b), (ra, rb) in zip(zip(ps, ps[1:]), zip(rs, rs[1:])):
            ab = b - a
            u = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
            melhor = min(melhor, (p - (a + ab * u)).length / (ra + (rb - ra) * u))
    return melhor


# ================================================================ as juntas

def pes(t):
    """Os pés: os grupos de vértices rentes ao chão (o ponto mais baixo de cada um)."""
    baixo = [v for v in t.verts if v.co.y < 0.1]
    grupos = []
    for v in baixo:
        for g in grupos:
            if (V((v.co.x, 0, v.co.z)) - V((g[0].co.x, 0, g[0].co.z))).length < 0.18:
                g.append(v)
                break
        else:
            grupos.append([v])
    out = []
    for g in grupos:
        v = min(g, key=lambda v: v.co.y)
        out.append(v.index)
    return out


def membro(t, viz, ini, alvo_corpo=1.25, passo=0.035):
    """De `ini` (a ponta do membro) até o corpo: a linha do meio (os anéis de mesma distância pela malha), o ponto
    onde ela chega no corpo e o mais longe da reta (o joelho ou o cotovelo)."""
    dist, ant = dijkstra(viz, ini)
    # o caminho até o meio do tórax
    centro = min((i for i in range(len(t.verts)) if dist[i] < math.inf),
                 key=lambda i: (t.verts[i].co - V((0.0, 0.55, 0.15))).length)  # (na malha da ponta)
    caminho = []
    i = centro
    while i != -1:
        caminho.append(i)
        i = ant[i]
    caminho.reverse()  # da ponta para o corpo
    linha = []
    for i in caminho:
        p = t.verts[i].co
        if dist_corpo(p) < alvo_corpo:
            break
        d0 = dist[i]
        anel = [v.co for v in t.verts if abs(dist[v.index] - d0) < passo * 0.6 and (v.co - p).length < 0.22]
        c = sum(anel, V()) / len(anel) if anel else p.copy()
        if not linha or (c - linha[-1]).length > passo:
            linha.append(c)
    return linha, dist


def desvio(p, a, b):
    ab = (b - a).normalized()
    return ((p - a) - ab * (p - a).dot(ab)).length


def juntas(linha):
    """A ponta, a junta do meio (o mais longe da reta ponta–raiz) e a raiz, e o índice da junta na linha."""
    a, b = linha[0], linha[-1]
    k = max(range(len(linha)), key=lambda i: desvio(linha[i], a, b))
    return a, linha[k], b, k


def achar(t):
    viz = vizinhos(t)
    out = {"pernas": [], "foices": []}
    for i in pes(t):
        linha, _ = membro(t, viz, i)
        out["pernas"].append((linha, juntas(linha)))
    # as pontas das foices: o vértice mais à frente de cada lado acima do meio do corpo
    for lado in (1, -1):
        cand = [v for v in t.verts if v.co.x * lado > 0.15 and v.co.y > 0.55 and v.co.z > 0.6]
        ponta = max(cand, key=lambda v: v.co.z)
        linha, _ = membro(t, viz, ponta.index, alvo_corpo=1.1)
        out["foices"].append((linha, juntas(linha)))
    return out


# ================================================================ a análise (fotos com as juntas e o corte)

def bola(p, r, cor):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=G2B @ p, segments=10, ring_count=6)
    o = bpy.context.object
    m = bpy.data.materials.new("m")
    m.diffuse_color = cor
    o.data.materials.append(m)
    return o


def analise():
    os.makedirs(SAIDA, exist_ok=True)
    t = carregar()
    a = achar(t)
    for k, (linha, (pe, joelho, quadril, _)) in enumerate(a["pernas"]):
        print("PERNA %d pé %s joelho %s quadril %s" % (k, tuple(round(x, 3) for x in pe),
                                                       tuple(round(x, 3) for x in joelho),
                                                       tuple(round(x, 3) for x in quadril)))
    for k, (linha, (ponta, cotovelo, ombro, _)) in enumerate(a["foices"]):
        print("FOICE %d ponta %s cotovelo %s ombro %s" % (k, tuple(round(x, 3) for x in ponta),
                                                          tuple(round(x, 3) for x in cotovelo),
                                                          tuple(round(x, 3) for x in ombro)))
    me = bpy.data.meshes.new("bicho")
    t2 = t.copy()
    bmesh.ops.transform(t2, matrix=G2B.to_4x4(), verts=t2.verts)
    t2.to_mesh(me)
    ob = bpy.data.objects.new("bicho", me)
    bpy.context.scene.collection.objects.link(ob)
    m = bpy.data.materials.new("cinza")
    m.diffuse_color = (0.6, 0.6, 0.6, 0.35)
    me.materials.append(m)
    for linha, js in a["pernas"] + a["foices"]:
        for p in linha:
            bola(p, 0.012, (0.1, 0.4, 1.0, 1))
        for p, cor in zip(js[:3], ((0.1, 1.0, 0.2, 1), (1.0, 0.9, 0.1, 1), (1.0, 0.1, 0.1, 1))):
            bola(p, 0.03, cor)
    for p in (PIVO_CABECA, PIVO_ABDOMEN, ORIGEM):
        bola(p, 0.035, (1, 0, 1, 1))
    fotos(ob, "juntas")


def fotos(ob, nome):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "MATERIAL"
    if nome == "juntas":
        sc.display.shading.show_xray = True
        sc.display.shading.xray_alpha = 0.5
    sc.render.resolution_x = sc.render.resolution_y = 1200
    cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    if cam.name not in sc.collection.objects:
        sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.5
    for v, de, rot in (("lado", (6, 0, 0.7), (math.pi / 2, 0, math.pi / 2)), ("cima", (0, 0, 6), (0, 0, 0)),
                       ("frente", (0, -6, 0.7), (math.pi / 2, 0, 0))):
        cam.location = de
        cam.rotation_euler = rot
        sc.render.filepath = os.path.join(SAIDA, "%s_%s.png" % (nome, v))
        bpy.ops.render.render(write_still=True)


# ================================================================ o corte e as peças

PE_DE = {0: "frente", 1: "meio", 2: "tras"}
ALVO = {"torax": 1100, "abdomen": 1800, "cabeca": 1000, "mandibula": 160, "coxa": 200, "canela": 220, "braco": 220,
        "foice": 380, "carcaca": 750}
GIRO_CABECA = 0.12  # (o C++ inclina a cabeça -0,12 rad parada e o abdome 0,06: as peças vêm desfeitas disso)
GIRO_ABDOMEN = 0.06
BOCA = 0.25 * 0.6  # (as mandíbulas paradas abrem uns 0,15 rad)
# as mandíbulas de baixo (as presas que sobem), pela foto de lado e de frente: a junta e a ponta
MAND = (V((0.1, 0.41, 0.56)), V((0.11, 0.29, 0.84)))


def partes(t):
    """As juntas que valem: de cada par de patas e das foices, o lado mais dobrado (o C++ espelha o outro)."""
    a = achar(t)
    pares = {}
    for linha, (pe, joelho, quadril, k) in a["pernas"]:
        par = 0 if pe.z > 0.45 else (1 if pe.z > -0.3 else 2)
        razao = desvio(joelho, pe, quadril) / (quadril - pe).length
        pares.setdefault(par, []).append((razao, linha, pe, joelho, quadril, k))
    escolhidas = {}
    for par, lst in sorted(pares.items()):
        lst.sort(key=lambda x: -x[0])
        escolhidas[par] = lst[0][1:]
        print("PAR %s: o lado x=%+.2f (dobra %.2f contra %.2f)" % (PE_DE[par], lst[0][2].x, lst[0][0],
                                                                   lst[1][0] if len(lst) > 1 else -1))
    foices = sorted(a["foices"], key=lambda f: -f[1][0].x)  # (o lado de +x)
    return escolhidas, foices, a


def ossos(escolhidas, foices, todas):
    """Os ossos do corte: (nome, pontos, grossuras). As patas e foices dos dois lados (as do lado que não vale
    também cortam: assim o corpo não come a pata do outro lado), com o nome da peça só no lado que vale."""
    out = []
    for e, nome in ((EIXO_CABECA, "cabeca"), (EIXO_TORAX, "torax"), (EIXO_ABDOMEN, "abdomen")):
        ps, rs = eixo(e)
        out.append((nome, ps, rs))
    for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")):
        a, b = MAND
        out.append((nome, [V((a.x * s_, a.y, a.z)), V((b.x * s_, b.y, b.z))], [0.06, 0.05]))
    vale = {id(v[0]) for v in escolhidas.values()}
    for linha, (pe, joelho, quadril, k) in todas["pernas"]:
        par = 0 if pe.z > 0.45 else (1 if pe.z > -0.3 else 2)
        sufixo = "_%d" % par if id(linha) in vale else "_x%d" % par
        out.append(("canela" + sufixo, linha[:k + 1], [0.05] * (k + 1)))
        out.append(("coxa" + sufixo, linha[k:], [0.06] * (len(linha) - k)))
    for i, (linha, (ponta, cot, ombro, k)) in enumerate(todas["foices"]):
        sufixo = "" if linha is foices[0][0] else "_x"
        out.append(("foice" + sufixo, linha[:k + 1], [0.07] * (k + 1)))
        out.append(("braco" + sufixo, linha[k:], [0.07] * (len(linha) - k)))
    return out


def dist_osso(p, ps, rs):
    melhor = math.inf
    for (a, b), (ra, rb) in zip(zip(ps, ps[1:]), zip(rs, rs[1:])):
        ab = b - a
        u = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
        melhor = min(melhor, (p - (a + ab * u)).length / (ra + (rb - ra) * u))
    return melhor


def cortar(t, os_):
    """Cada triângulo para o osso mais perto do meio dele: {nome: bmesh}."""
    t.faces.ensure_lookup_table()
    grupos = {}
    for f in t.faces:
        c = f.calc_center_median()
        nome = min(os_, key=lambda o: dist_osso(c, o[1], o[2]))[0]
        grupos.setdefault(nome, []).append(f.index)
    out = {}
    for nome, ids in grupos.items():
        c = t.copy()
        c.faces.ensure_lookup_table()
        fica = set(ids)
        bmesh.ops.delete(c, geom=[f for f in c.faces if f.index not in fica], context="FACES")
        bmesh.ops.delete(c, geom=[v for v in c.verts if not v.link_faces], context="VERTS")
        out[nome] = c
    return out


def base(a, b, perp):
    """O espaço do osso de `a` para `b` com +Y para o `perp` (o `seg` do enxame_corpo.cpp): a matriz que leva do
    corpo para a peça."""
    z = (b - a).normalized()
    y = perp - z * perp.dot(z)
    y = y.normalized() if y.length > 1e-6 else V((0.0, 1.0, 0.0))
    x = y.cross(z)
    m = Matrix((x, y, z))  # (as linhas: o inverso da base)
    return m.to_4x4() @ Matrix.Translation(-a)


def leve(t, alvo):
    """`t` com uns `alvo` triângulos (o Decimate do Blender, que guarda o UV)."""
    if len(t.faces) <= alvo * 1.1:
        return t
    me = bpy.data.meshes.new("_leve")
    t.to_mesh(me)
    ob = bpy.data.objects.new("_leve", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("dec", "DECIMATE")
    md.ratio = alvo / len(t.faces)
    md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get()
    out = bmesh.new()
    out.from_object(ob, dg)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    t.free()
    return out


def curto(v):
    return [round(x, 4) for x in v]


def rot_x(a):
    return Matrix.Rotation(a, 4, "X")


def rot_y(a):
    return Matrix.Rotation(a, 4, "Y")


def montar():
    """As peças no espaço de cada uma, o esqueleto do jogo e a carcaça."""
    t = carregar()
    escolhidas, foices, todas = partes(t)
    pedacos = cortar(t, ossos(escolhidas, foices, todas))
    pc = {}
    esq = {"escala": 1.0, "altura": round(ORIGEM.y, 3), "raio": 0.55, "voa": False, "cauda": 0.45}
    # o corpo
    pc["torax"] = (pedacos["torax"], Matrix.Translation(-ORIGEM))
    pc["cabeca"] = (pedacos["cabeca"], rot_x(GIRO_CABECA) @ Matrix.Translation(-PIVO_CABECA))
    # a carcaça sai das peças inteiras, antes do desbaste
    car = carcaca(pedacos, escolhidas, foices, todas)
    # o abdome e a cauda em três pedaços, cada um girando na junta dele (o C++ encadeia: a junta e o ângulo de
    # cada pedaço no espaço do abdome parado; a peça tem +Z ao longo do osso)
    m_ab = rot_x(-GIRO_ABDOMEN) @ Matrix.Translation(-PIVO_ABDOMEN)
    rabo = dividir_rabo(pedacos.pop("abdomen"))
    soma = sum(len(b.faces) for b in rabo.values())
    alvos = {n: max(120, round(ALVO["abdomen"] * len(b.faces) / soma)) for n, b in rabo.items()}
    pc["abdomen"] = (rabo["abdomen"], m_ab)
    js = [m_ab @ p for p in RABO + [PONTA_RABO]]
    esq["rabo"], esq["rabo_ang"] = [], []
    for k in range(len(RABO)):
        d_ = js[k + 1] - js[k]
        a = math.atan2(-d_.y, d_.z)
        if esq["rabo_ang"] and a - esq["rabo_ang"][-1] > math.pi:  # (sem pular de -π para π)
            a -= 2.0 * math.pi
        esq["rabo"].append(curto(js[k]))
        esq["rabo_ang"].append(round(a, 4))
        pc["cauda_%d" % k] = (rabo["cauda_%d" % k], rot_x(-a) @ Matrix.Translation(-js[k]) @ m_ab)
    esq["rabo_balanco"] = RABO_BALANCO
    esq["cauda"] = 0.3
    esq["cabeca"] = curto(PIVO_CABECA - ORIGEM)
    esq["abdomen"] = curto(PIVO_ABDOMEN - ORIGEM)
    mand = []
    for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")):
        j = V((MAND[0].x * s_, MAND[0].y, MAND[0].z))
        na_cabeca = rot_x(GIRO_CABECA) @ (j - PIVO_CABECA)  # (a junta no espaço da cabeça)
        mand.append(curto(PIVO_CABECA - ORIGEM + na_cabeca))
        pc[nome] = (pedacos[nome], rot_y(-s_ * BOCA) @ Matrix.Translation(-na_cabeca) @ rot_x(GIRO_CABECA)
                    @ Matrix.Translation(-PIVO_CABECA))
    esq["mandibulas"] = mand
    # as patas: do lado que vale, o corte e o osso; o C++ espelha o x para o outro lado
    esq["pernas"] = []
    for par, (linha, pe, joelho, quadril, k) in sorted(escolhidas.items()):
        dir_ = (pe - quadril).normalized()
        perp = (joelho - quadril) - dir_ * (joelho - quadril).dot(dir_)
        perp = perp.normalized()
        l1, l2 = (joelho - quadril).length, (pe - joelho).length
        s_ = 1.0 if quadril.x > 0 else -1.0
        esp = lambda v: [round(v.x * s_, 4), round(v.y, 4), round(v.z, 4)]  # noqa: E731 (do lado de +x)
        esq["pernas"].append({"par": par, "quadril": esp(quadril - ORIGEM), "l1": round(l1, 4), "l2": round(l2, 4),
                              "pe": esp(pe - V((0.0, ORIGEM.y, ORIGEM.z))), "polo": esp(perp)})
        pc["coxa_%d" % par] = (pedacos["coxa_%d" % par], base(quadril, joelho, perp))
        pc["canela_%d" % par] = (pedacos["canela_%d" % par], base(joelho, pe, perp))
    # as foices (o lado de +x)
    linha, (ponta, cot, ombro, k) = foices[0]
    dir_ = (ponta - ombro).normalized()
    perp = ((cot - ombro) - dir_ * (cot - ombro).dot(dir_)).normalized()
    rel = lambda v: [round(v.x, 4), round(v.y, 4), round(v.z, 4)]  # noqa: E731
    esq["bracos"] = {"ombro": rel(ombro - ORIGEM), "l1": round((cot - ombro).length, 4),
                     "l2": round((ponta - cot).length, 4), "guarda": rel(ponta - ORIGEM),
                     # o golpe na frente da boca, rente ao chão; erguida: as foices para o alto
                     "golpe": rel(V((0.2, 0.08, 1.15)) - ORIGEM), "erguida": rel(V((0.3, 1.35, 0.7)) - ORIGEM),
                     "polo": rel(perp)}
    pc["braco"] = (pedacos["braco"], base(ombro, cot, perp))
    pc["foice"] = (pedacos["foice"], base(cot, ponta, perp))
    # cada peça: desbastada e no próprio espaço
    d = {}
    for nome, (bm_, m) in pc.items():
        alvo = alvos[nome] if nome in alvos else ALVO.get(nome.split("_")[0], 300)
        bm_ = leve(bm_, alvo)
        bmesh.ops.transform(bm_, matrix=m, verts=bm_.verts)
        d[nome] = bm_
    car = leve(car, ALVO["carcaca"])
    bmesh.ops.translate(car, vec=V((0.0, 0.0, -ORIGEM.z)), verts=car.verts)
    d["carcaca"] = car
    return d, esq


# ================================================================ a cauda e a carcaça (relatório §263)

def rabo_planos():
    """Em cada junta da cauda, o plano do corte: a normal no meio da direção de antes e da de depois."""
    pts = [PIVO_ABDOMEN] + RABO + [PONTA_RABO]
    out = []
    for k in range(len(RABO)):
        a = (pts[k + 1] - pts[k]).normalized()
        b = (pts[k + 2] - pts[k + 1]).normalized()
        out.append((RABO[k], (a + b).normalized()))
    return out


def dividir_rabo(ab):
    """O abdome em abdome + cauda_0..2, pelos planos das juntas (cada face pelo meio dela). A peça de depois leva
    também as faces até RABO_DOBRA antes do plano: dobrada, a junta não abre."""
    planos = rabo_planos()
    nomes = ["abdomen"] + ["cauda_%d" % k for k in range(len(RABO))]
    grupos = {n: set() for n in nomes}
    ab.faces.ensure_lookup_table()
    for f in ab.faces:
        c = f.calc_center_median()
        k = 0
        for i, (p, n) in enumerate(planos):
            s = (c - p).dot(n)
            if s <= 0.0:
                if s > -RABO_DOBRA:
                    grupos[nomes[i + 1]].add(f.index)
                break
            k = i + 1
        grupos[nomes[k]].add(f.index)
    # (uma face na dobra fica em duas peças; mas não em três: só a de antes e a de depois)
    out = {}
    for nome, fica in grupos.items():
        c = ab.copy()
        c.faces.ensure_lookup_table()
        bmesh.ops.delete(c, geom=[f for f in c.faces if f.index not in fica], context="FACES")
        bmesh.ops.delete(c, geom=[v for v in c.verts if not v.link_faces], context="VERTS")
        out[nome] = c
    ab.free()
    return out


def ik(a, alvo, l1, l2, polo):
    """O joelho e a ponta de um membro de dois ossos de `a` até `alvo`, com o joelho para o `polo`."""
    d = alvo - a
    dist = min(d.length, (l1 + l2) * 0.995)
    dir_ = d.normalized()
    x = (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
    h = math.sqrt(max(l1 * l1 - x * x, 0.0))
    p = (polo - dir_ * polo.dot(dir_)).normalized()
    return a + dir_ * x + p * h, a + dir_ * dist


def pose_membro(raiz, meio, ponta, raiz2, alvo, polo_extra):
    """As duas matrizes que levam um membro da pose do modelo para a nova (a raiz em `raiz2`, a ponta no `alvo`),
    com o joelho para o mesmo lado de antes (mais o `polo_extra`)."""
    dir_ = (ponta - raiz).normalized()
    perp = ((meio - raiz) - dir_ * (meio - raiz).dot(dir_)).normalized()
    meio2, ponta2 = ik(raiz2, alvo, (meio - raiz).length, (ponta - meio).length, perp + polo_extra)
    dir2 = (ponta2 - raiz2).normalized()
    perp2 = ((meio2 - raiz2) - dir2 * (meio2 - raiz2).dot(dir2)).normalized()
    return (base(raiz2, meio2, perp2).inverted() @ base(raiz, meio, perp),
            base(meio2, ponta2, perp2).inverted() @ base(meio, ponta, perp))


def suave(a, b, x):
    u = max(0.0, min(1.0, (x - a) / (b - a)))
    return u * u * (3.0 - 2.0 * u)


def carcaca(pedacos, escolhidas, foices, todas):
    """O bicho morto, de barriga no chão: o corpo deitado, as patas abertas com os pés no chão, as foices caídas
    na frente, a cabeça apoiada nas presas e a cauda deitada para trás, a ponta no chão (antes ele ficava de costas
    em cima da cauda, que apontava para baixo: o bicho todo flutuava). A cauda dobra lisa (cada vértice entre os
    ossos das juntas, pela distância ao plano), sem abrir buraco; as patas e as foices, peça a peça."""
    vale = {id(v[0]) for v in escolhidas.values()}
    pecas = {n: b.copy() for n, b in pedacos.items()}
    # quanto o corpo desce: a barriga (o tórax e o abdome antes da cauda) encosta no chão
    p0, n0 = rabo_planos()[0]
    barriga = min([v.co.y for v in pecas["torax"].verts] +
                  [v.co.y for v in pecas["abdomen"].verts if (v.co - p0).dot(n0) < 0.0])
    desce = V((0.0, -(barriga - 0.01), 0.0))
    poe = {}  # nome: matriz
    for n in ("torax",):
        poe[n] = Matrix.Translation(desce)
    # a cabeça: gira para cima (as presas no chão) até nada dela passar do chão
    for giro in [x * 0.05 for x in range(0, 14)]:
        mc = Matrix.Translation(desce + PIVO_CABECA) @ rot_x(-giro) @ Matrix.Translation(-PIVO_CABECA)
        mm = {}
        for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")):
            j = V((MAND[0].x * s_, MAND[0].y, MAND[0].z))
            mm[nome] = mc @ Matrix.Translation(j) @ rot_y(s_ * 0.35) @ Matrix.Translation(-j)
        baixo = min(min((m @ v.co).y for v in pecas[n].verts) for n, m in [("cabeca", mc)] + list(mm.items()))
        if baixo > -0.03:
            break
    poe["cabeca"] = mc
    poe.update(mm)
    # as patas (dos dois lados): o quadril desce com o corpo; o pé no chão, um pouco mais para fora
    for linha, (pe, joelho, quadril, k) in todas["pernas"]:
        par = 0 if pe.z > 0.45 else (1 if pe.z > -0.3 else 2)
        suf = "_%d" % par if id(linha) in vale else "_x%d" % par
        q2 = quadril + desce
        fora = V((pe.x - quadril.x, 0.0, pe.z - quadril.z)) * 1.12
        alvo = V((q2.x + fora.x, 0.02, q2.z + fora.z))
        poe["coxa" + suf], poe["canela" + suf] = pose_membro(quadril, joelho, pe, q2, alvo, V((0.0, 0.6, 0.0)))
    # as foices: caídas na frente, a ponta no chão
    for linha, (ponta, cot, ombro, k) in todas["foices"]:
        suf = "" if linha is foices[0][0] else "_x"
        o2 = ombro + desce
        alvo = V((ombro.x * 1.9, 0.04, o2.z + 0.8))
        poe["braco" + suf], poe["foice" + suf] = pose_membro(ombro, cot, ponta, o2, alvo, V((0.0, 0.8, 0.0)))
    # a cauda: os ossos parados e os deitados (a base gira para trás e um pouco de lado; a ponta toca o chão)
    pts = RABO + [PONTA_RABO]
    ang = [math.atan2(-(pts[k + 1] - pts[k]).y, (pts[k + 1] - pts[k]).z) for k in range(len(RABO))]
    pr = [Matrix.Translation(pts[k]) @ rot_x(ang[k]) for k in range(len(RABO))]
    giros = [-1.3, 0.0, 0.25]  # (em cada junta: a base deita a cauda para trás; o ferrão volta um pouco no fim)
    lados = [0.3, 0.15, 0.1]  # (e cada junta a vira um pouco de lado)
    pd, p_ = [], pts[0] + desce
    for k in range(len(RABO)):
        rk = rot_y(sum(lados[:k + 1])) @ rot_x(ang[k] + sum(giros[:k + 1]))
        pd.append(Matrix.Translation(p_) @ rk)
        p_ = p_ + (rk @ V((0.0, 0.0, (pts[k + 1] - pts[k]).length)))
    ossos_r = [Matrix.Translation(desce)] + [pd[k] @ pr[k].inverted() for k in range(len(RABO))]
    planos = rabo_planos()
    ab = pecas.pop("abdomen")
    for v in ab.verts:
        h = [suave(-0.07, 0.07, (v.co - p).dot(n)) for p, n in planos]
        w = [1.0 - h[0], h[0] * (1.0 - h[1]), h[0] * h[1] * (1.0 - h[2]), h[0] * h[1] * h[2]]
        v.co = sum(((m @ v.co) * wk for m, wk in zip(ossos_r, w)), V((0.0, 0.0, 0.0)))
    # tudo junto
    out = bmesh.new()
    me = bpy.data.meshes.new("_car")
    for nome, b in list(pecas.items()) + [("abdomen", ab)]:
        if nome != "abdomen":
            bmesh.ops.transform(b, matrix=poe.get(nome, Matrix.Translation(desce)), verts=b.verts)
        b.to_mesh(me)
        out.from_mesh(me)
        b.free()
    bpy.data.meshes.remove(me)
    print("CARCACA: desce %.2f, cabeça %.2f rad, de %.2f a %.2f de altura" % (
        -desce.y, giro, min(v.co.y for v in out.verts), max(v.co.y for v in out.verts)))
    return out


def rot_z(a):
    return Matrix.Rotation(a, 4, "Z")


def objeto(nome, t):
    t = t.copy()
    bmesh.ops.transform(t, matrix=G2B.to_4x4(), verts=t.verts)
    for f in t.faces:
        f.smooth = True
    me = bpy.data.meshes.new(nome)
    t.to_mesh(me)
    t.free()
    mat = bpy.data.materials.get("foto") or bpy.data.materials.new("foto")
    me.materials.clear()
    me.materials.append(mat)
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def contar(d):
    tri = {k: len(t.faces) for k, t in d.items()}
    dobro = sum(v for k, v in tri.items() if k.startswith(("coxa", "canela", "braco", "foice")))
    return sum(v for k, v in tri.items() if k != "carcaca") + dobro, tri


def exportar():
    d, esq = montar()
    total, tri = contar(d)
    obs = [objeto(nome, t) for nome, t in d.items()]
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(INSETOS, "rastejador.glb"), export_format="GLB",
                              use_selection=True, export_apply=False, export_yup=True, export_image_format="NONE")
    caminho_j = os.path.join(INSETOS, "esqueletos.json")
    with open(caminho_j) as f:
        esqs = json.load(f)
    esqs["rastejador"] = esq
    with open(caminho_j, "w") as f:
        json.dump(esqs, f, indent=1)
    # a cor em 1k (a 2k dele fica na referência)
    img = bpy.data.images.load(os.path.join(REF, "textura.jpg"))
    img.scale(1024, 1024)
    img.filepath_raw = os.path.join(INSETOS, "foto", "rastejador_cor.png")
    os.makedirs(os.path.dirname(img.filepath_raw), exist_ok=True)
    img.file_format = "PNG"
    img.save()
    print("INSETO rastejador: %d triângulos vivos, carcaça %d (%s)" % (
        total, tri["carcaca"], ", ".join("%s %d" % kv for kv in sorted(tri.items()))))
    print("ESQ", json.dumps(esq))


def corte():
    """A foto do corte: cada peça de uma cor, na pose do modelo."""
    os.makedirs(SAIDA, exist_ok=True)
    t = carregar()
    escolhidas, foices, todas = partes(t)
    pedacos = cortar(t, ossos(escolhidas, foices, todas))
    pedacos.update(dividir_rabo(pedacos.pop("abdomen")))
    cores = [(0.9, 0.2, 0.2, 1), (0.2, 0.8, 0.3, 1), (0.25, 0.4, 1.0, 1), (1.0, 0.85, 0.1, 1), (0.9, 0.3, 0.9, 1),
             (0.2, 0.9, 0.9, 1), (1.0, 0.55, 0.1, 1), (0.6, 0.6, 0.6, 1), (0.5, 0.25, 0.1, 1), (1, 1, 1, 1)]
    obs = []
    for i, (nome, bm_) in enumerate(sorted(pedacos.items())):
        print("PECA", nome, len(bm_.faces))
        ob = objeto(nome, bm_)
        m = bpy.data.materials.new("c%d" % i)
        m.diffuse_color = {"torax": (0.25, 0.4, 1.0, 1), "abdomen": (0.9, 0.2, 0.2, 1), "cabeca": (1.0, 0.85, 0.1, 1),
                           "mandibula_e": (1, 1, 1, 1), "mandibula_d": (1, 1, 1, 1)}.get(nome, cores[i % len(cores)])
        if nome.startswith("cauda"):
            m.diffuse_color = [(1.0, 0.55, 0.1, 1), (0.2, 0.9, 0.9, 1), (1, 1, 1, 1)][int(nome[-1])]
        if nome.startswith(("coxa", "braco")):
            m.diffuse_color = (0.2, 0.8, 0.3, 1)
        elif nome.startswith(("canela", "foice")):
            m.diffuse_color = (0.9, 0.3, 0.9, 1)
        ob.data.materials.clear()
        ob.data.materials.append(m)
        obs.append(ob)
    bpy.context.scene.display.shading.show_xray = False
    fotos(obs[0], "corte")


def foto_carcaca():
    """A carcaça como vai para o jogo (desbastada), de lado, de cima e de frente."""
    os.makedirs(SAIDA, exist_ok=True)
    t = carregar()
    escolhidas, foices, todas = partes(t)
    pedacos = cortar(t, ossos(escolhidas, foices, todas))
    car = leve(carcaca(pedacos, escolhidas, foices, todas), ALVO["carcaca"])
    print("CARCACA: %d triângulos" % len(car.faces))
    ob = objeto("carcaca", car)
    m = bpy.data.materials.new("c")
    m.diffuse_color = (0.75, 0.55, 0.4, 1)
    ob.data.materials.clear()
    ob.data.materials.append(m)
    bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0))
    chao = bpy.context.object
    mc = bpy.data.materials.new("chao")
    mc.diffuse_color = (0.25, 0.3, 0.35, 1)
    chao.data.materials.append(mc)
    fotos(ob, "carcaca")


if __name__ == "__main__":
    if "carcaca" in ARGS:
        foto_carcaca()
    elif "analise" in ARGS:
        analise()
    elif "corte" in ARGS:
        corte()
    elif "exportar" in ARGS:
        exportar()
