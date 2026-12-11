#!/usr/bin/env python3
"""Os insetos que ele fez no Tripo, cortados nas peças do jogo: o rastejador (relatório §262–§263) e o corredor
(§264). Cada espécie tem uma ficha em ESPECIES (onde ficam o corpo, a cabeça, as juntas da cauda, quais pontas são
as foices ou as pinças, a pose de morto).

Cada modelo vem numa malha só (`tools/referencias/<espécie>_tripo/modelo.fbx`) com a textura de cor em 2k. O jogo
anima os insetos por peças rígidas (`PECAS` do `enxame_no.gd`: tórax, abdome, cabeça, mandíbulas, coxa e canela de
cada par de patas, braço e foice, os três pedaços da cauda), cada uma no próprio espaço (a junta na origem, a frente
em +Z, o alto em +Y; os segmentos ao longo de +Z, com +Y para o lado do joelho). Aqui:
- as juntas: os pés são os pontos mais baixos; de cada pé (e da ponta de cada foice ou pinça) o caminho pela malha
  até o corpo dá a linha do meio do membro (os anéis de mesma distância pela malha), o quadril (onde o caminho chega
  no corpo) e o joelho (o ponto mais longe da reta quadril–pé);
- cada triângulo vai para o osso mais perto (a distância dividida pela grossura do osso);
- o abdome é cortado de novo nas juntas da cauda;
- cada peça é desbastada até o alvo e levada para o espaço dela; a carcaça é o bicho morto de barriga no chão;
- o esqueleto do jogo sai das mesmas juntas, então o bicho parado fica na pose do modelo.

  blender -b --factory-startup -P tools/tripo_insetos.py -- analise <espécie>   (as juntas, em fotos)
  blender -b --factory-startup -P tools/tripo_insetos.py -- corte <espécie>     (o corte, uma cor por peça)
  blender -b --factory-startup -P tools/tripo_insetos.py -- carcaca <espécie>   (a carcaça, em fotos)
  blender -b --factory-startup -P tools/tripo_insetos.py -- exportar <espécie>  (o .glb, a textura e o esqueletos.json)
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
INSETOS = os.path.join(RAIZ, "assets", "insetos")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

G2B = Matrix(((1.0, 0.0, 0.0), (0.0, 0.0, -1.0), (0.0, 1.0, 0.0)))  # (o jogo, Y para cima, no Blender, Z para cima)
# (o C++ inclina a cabeça -0,12 rad parada e o abdome 0,06: as peças vêm desfeitas disso; as mandíbulas paradas
# abrem uns 0,15 rad)
GIRO_CABECA = 0.12
GIRO_ABDOMEN = 0.06
BOCA = 0.25 * 0.6
RABO_DOBRA = 0.025  # a peça de depois entra um pouco na de antes: a junta dobrada não abre buraco

# As fichas, nas unidades do esqueleto (o modelo vezes K; o jogo multiplica pelo TAMANHO do enxame_no.gd). Os eixos
# do corpo: (y, z) de cada ponto pelo meio (x = 0), ou (x, y, z), e a grossura.
ESPECIES = {
    "rastejador": {
        "K": 2.0, "YAW": 0.0, "DESLOCA": (0.0, 0.0, 0.0),
        "EIXO_CABECA": [((0.62, 0.53), 0.17), ((0.55, 0.75), 0.15), ((0.5, 0.97), 0.1)],
        "EIXO_TORAX": [((0.6, 0.5), 0.24), ((0.56, 0.2), 0.25), ((0.56, -0.12), 0.24)],
        "EIXO_ABDOMEN": [((0.58, -0.15), 0.22), ((0.66, -0.36), 0.18), ((0.9, -0.62), 0.14), ((1.16, -0.8), 0.11),
                         ((1.36, -0.92), 0.08), ((1.44, -1.0), 0.05)],
        "PIVO_CABECA": (0.0, 0.62, 0.53),
        "PIVO_ABDOMEN": (0.0, 0.56, -0.16),
        "ORIGEM": (0.0, 0.5, 0.1),  # a origem do tórax (o jogo põe o corpo nela, na `altura` sobre o chão)
        "CENTRO": (0.0, 0.55, 0.15),  # (de onde o caminho de cada membro parte, no meio do tórax)
        "RAIO": 0.55,
        # as mandíbulas de baixo (as presas que sobem), pela foto de lado e de frente: a junta e a ponta
        "MAND": ((0.1, 0.41, 0.56), (0.11, 0.29, 0.84)),
        "PE_Y": 0.1, "PE_JUNTA": 0.18,  # (os pés: os vértices abaixo de PE_Y, juntos até PE_JUNTA)
        "PE_FILTRO": lambda p: True,
        "LADO_PAR": {},  # (de cada par, o lado que vale; sem ele, o mais dobrado)
        "BARRIGA": 0.0,  # (a carcaça: a fração da barriga que afunda no chão)
        "PAR": lambda pe: 0 if pe.z > 0.45 else (1 if pe.z > -0.3 else 2),
        # as pontas das foices: o vértice mais à frente de cada lado acima do meio do corpo
        "PONTA_BRACO": lambda v, lado: v.co.x * lado > 0.15 and v.co.y > 0.55 and v.co.z > 0.6,
        "BRACO_LADO": 1,  # (de que lado é a foice que vale)
        # o golpe na frente da boca, rente ao chão; erguida: as foices para o alto (do lado de +x)
        "GOLPE": (0.2, 0.08, 1.15), "ERGUIDA": (0.3, 1.35, 0.7),
        # a cauda em juntas (§263): as três que ele marcou na foto (a base da cauda, a curva lá no alto e o começo
        # do ferrão) e a ponta; o corte em cada junta é um plano
        "RABO": [(0.0, 0.85, -0.33), (0.0, 1.37, -0.63), (0.0, 1.44, -0.86)],
        "PONTA_RABO": (0.0, 1.43, -1.0),
        "RABO_LINHA": None,
        "RABO_BALANCO": 0.12, "CAUDA": 0.3,
        "ALVO": {"torax": 1100, "abdomen": 1800, "cabeca": 1000, "mandibula": 160, "coxa": 200, "canela": 220,
                 "braco": 220, "foice": 380, "carcaca": 750},
        # a carcaça: os pés um pouco mais para fora; as foices caídas na frente; a cauda deitada para trás
        "PE_FORA": 1.12,
        "BRACO_MORTO": lambda ombro, o2: V((ombro.x * 1.9, 0.04, o2.z + 0.8)),
        "GIROS_MORTO": [-1.3, 0.0, 0.25], "LADOS_MORTO": [0.3, 0.15, 0.1],
    },
    # o corredor (§264): o escorpião de quatro patas finas, duas pinças rentes ao chão na frente e a cauda enrolada
    # por cima do corpo; a cabeça pequena, com as presas presas nela (sem mandíbulas soltas). O modelo vem virado uns
    # 32° de lado: o YAW o endireita
    "corredor": {
        "K": 2.0, "YAW": 0.56, "DESLOCA": (0.0, 0.0, 0.0),
        "EIXO_CABECA": [((0.55, 0.45), 0.2), ((0.48, 0.62), 0.17), ((0.4, 0.78), 0.11)],
        "EIXO_TORAX": [((0.66, 0.4), 0.28), ((0.7, 0.1), 0.33), ((0.72, -0.2), 0.3)],
        # o abdome é curto: logo atrás do tórax a cauda sobe para trás, dá a volta lá em cima e desce o ferrão na
        # frente, por cima do meio do corpo (a linha do meio pelos anéis a partir da ponta do ferrão)
        "EIXO_ABDOMEN": [((0, 0.72, -0.22), 0.28), ((0, 0.86, -0.45), 0.2), ((0.03, 0.97, -0.62), 0.16), ((0.06, 1.1, -0.76), 0.14), ((0.12, 1.35, -0.84), 0.13), ((0.14, 1.58, -0.8), 0.12), ((0.12, 1.72, -0.7), 0.11), ((0.08, 1.8, -0.55), 0.1), ((0.04, 1.85, -0.4), 0.09), ((0, 1.8, -0.26), 0.08), ((-0.02, 1.66, -0.17), 0.07), ((-0.04, 1.55, -0.1), 0.05), ((-0.05, 1.42, -0.06), 0.04), ((-0.04, 1.29, -0.06), 0.03)],
        "PIVO_CABECA": (0.0, 0.58, 0.42),
        "PIVO_ABDOMEN": (0.0, 0.72, -0.22),
        "ORIGEM": (0.0, 0.7, 0.1),
        "CENTRO": (0.0, 0.7, 0.1),
        "RAIO": 0.45,
        "MAND": None,
        "PE_Y": 0.13, "PE_JUNTA": 0.32,
        "PE_FILTRO": lambda p: not (p.z > 0.7 and abs(p.x) < 0.55),  # (as pinças também encostam no chão)
        "PAR": lambda pe: 0 if pe.z > -0.2 else 1,
        # as pinças: rentes ao chão na frente, entre as patas da frente; a da direita vai mais para fora
        "PONTA_BRACO": lambda v, lado: (v.co.x > 0.3 if lado > 0 else v.co.x < 0.25) and v.co.z > 0.7
        and v.co.y < 0.4 and abs(v.co.x) < 0.55,
        # a pinça da esquerda cruza para o meio: vale a da direita. As patas: a da frente que abre de lado e a de trás
        # que abre para trás e de lado (a aranha larga)
        "LADO_PAR": {0: 1, 1: -1},
        "BARRIGA": 0.05,
        "BRACO_LADO": 1,
        "GOLPE": (0.25, 0.15, 1.2), "ERGUIDA": (0.45, 0.85, 0.85),
        # três juntas: a base da cauda, a volta de trás e o começo do ferrão
        "RABO": [(0.0, 0.86, -0.45), (0.13, 1.45, -0.83), (-0.01, 1.68, -0.18)],
        "PONTA_RABO": (-0.04, 1.29, -0.06),
        "RABO_LINHA": [(0, 0.72, -0.22), (0, 0.86, -0.45), (0.03, 0.97, -0.62), (0.06, 1.1, -0.76), (0.12, 1.35, -0.84), (0.14, 1.58, -0.8), (0.12, 1.72, -0.7), (0.08, 1.8, -0.55), (0.04, 1.85, -0.4), (0, 1.8, -0.26), (-0.02, 1.66, -0.17), (-0.04, 1.55, -0.1), (-0.05, 1.42, -0.06), (-0.04, 1.29, -0.06)],
        "RABO_BALANCO": 0.1, "CAUDA": 0.15,
        "ALVO": {"torax": 1400, "abdomen": 2000, "cabeca": 600, "coxa": 200, "canela": 240, "braco": 220,
                 "foice": 400, "carcaca": 750},
        "PE_FORA": 1.45,
        "BRACO_MORTO": lambda ombro, o2: V((ombro.x * 1.5, 0.05, o2.z + 0.5)),
        # a cauda desenrola e deita para trás
        "GIROS_MORTO": [-1.2, -1.5, -0.9], "LADOS_MORTO": [0.25, 0.15, 0.1],
    },
}
NOME = ""


def usar(nome):
    """Põe a ficha da espécie nos nomes do módulo (os vetores viram Vector)."""
    global NOME, REF, SAIDA
    NOME = nome
    f = dict(ESPECIES[nome])
    for k in ("PIVO_CABECA", "PIVO_ABDOMEN", "ORIGEM", "CENTRO", "PONTA_RABO", "GOLPE", "ERGUIDA", "DESLOCA"):
        f[k] = V(f[k])
    f["RABO"] = [V(p) for p in f["RABO"]]
    f["MAND"] = tuple(V(p) for p in f["MAND"]) if f["MAND"] else None
    f["RABO_LINHA"] = [V(p) for p in f["RABO_LINHA"]] if f["RABO_LINHA"] else None
    globals().update(f)
    REF = os.path.join(AQUI, "referencias", "%s_tripo" % nome)
    SAIDA = os.path.join(AQUI, "capturas", "%s_tripo" % nome)


# ================================================================ o modelo

def carregar():
    """A malha dele no espaço do jogo (x, y, z) = (X, Z, -Y)·K, com o UV."""
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    bpy.ops.import_scene.fbx(filepath=os.path.join(REF, "modelo.fbx"))
    ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    t = bmesh.new()
    t.from_mesh(ob.data)
    m = (Matrix.Translation(DESLOCA) @ Matrix.Rotation(YAW, 4, "Y") @ G2B.inverted().to_4x4() @ Matrix.Scale(K, 4)
         @ ob.matrix_world)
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
    return [V((0.0, *p)) if len(p) == 2 else V(p) for p, _ in pts], [r for _, r in pts]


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
    baixo = [v for v in t.verts if v.co.y < PE_Y and PE_FILTRO(v.co)]
    grupos = []
    for v in baixo:
        for g in grupos:
            if (V((v.co.x, 0, v.co.z)) - V((g[0].co.x, 0, g[0].co.z))).length < PE_JUNTA:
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
                 key=lambda i: (t.verts[i].co - CENTRO).length)  # (na malha da ponta)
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
    # as pontas das foices (ou das pinças): o vértice mais à frente de cada lado, entre os da ficha
    for lado in (1, -1):
        cand = [v for v in t.verts if PONTA_BRACO(v, lado)]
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
    for e in (EIXO_CABECA, EIXO_TORAX, EIXO_ABDOMEN):
        for p in eixo(e)[0]:
            bola(p, 0.02, (1, 1, 1, 1))
    for p in RABO + [PONTA_RABO]:
        bola(p, 0.04, (0.0, 1.0, 1.0, 1))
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


def partes(t):
    """As juntas que valem: de cada par de patas e das foices, o lado mais dobrado (o C++ espelha o outro)."""
    a = achar(t)
    pares = {}
    for linha, (pe, joelho, quadril, k) in a["pernas"]:
        par = PAR(pe)
        razao = desvio(joelho, pe, quadril) / (quadril - pe).length
        pares.setdefault(par, []).append((razao, linha, pe, joelho, quadril, k))
    escolhidas = {}
    for par, lst in sorted(pares.items()):
        lst.sort(key=lambda x: -x[0])
        if par in LADO_PAR:  # (a ficha escolhe o lado)
            lst.sort(key=lambda x: x[2].x * LADO_PAR[par] < 0.0)
        escolhidas[par] = lst[0][1:]
        print("PAR %s: o lado x=%+.2f (dobra %.2f contra %.2f)" % (PE_DE[par], lst[0][2].x, lst[0][0],
                                                                   lst[1][0] if len(lst) > 1 else -1))
    foices = sorted(a["foices"], key=lambda f: -f[1][0].x * BRACO_LADO)  # (o que vale primeiro)
    return escolhidas, foices, a


def ossos(escolhidas, foices, todas):
    """Os ossos do corte: (nome, pontos, grossuras). As patas e foices dos dois lados (as do lado que não vale
    também cortam: assim o corpo não come a pata do outro lado), com o nome da peça só no lado que vale."""
    out = []
    for e, nome in ((EIXO_CABECA, "cabeca"), (EIXO_TORAX, "torax"), (EIXO_ABDOMEN, "abdomen")):
        ps, rs = eixo(e)
        out.append((nome, ps, rs))
    for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")) if MAND else ():
        a, b = MAND
        out.append((nome, [V((a.x * s_, a.y, a.z)), V((b.x * s_, b.y, b.z))], [0.06, 0.05]))
    vale = {id(v[0]) for v in escolhidas.values()}
    for linha, (pe, joelho, quadril, k) in todas["pernas"]:
        par = PAR(pe)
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
    esq = {"escala": 1.0, "altura": round(ORIGEM.y, 3), "raio": RAIO, "voa": False}
    # o corpo
    pc["torax"] = (pedacos["torax"], Matrix.Translation(-ORIGEM))
    pc["cabeca"] = (pedacos["cabeca"], rot_x(GIRO_CABECA) @ Matrix.Translation(-PIVO_CABECA))
    # a carcaça sai das peças inteiras, antes do desbaste
    car = carcaca(pedacos, escolhidas, foices, todas)
    # o abdome e a cauda em três pedaços, cada um girando na junta dele (o C++ encadeia: a junta e a base de cada
    # pedaço no espaço do abdome parado; a peça tem +Z ao longo do osso e o X no eixo da curva da cauda)
    m_ab = rot_x(-GIRO_ABDOMEN) @ Matrix.Translation(-PIVO_ABDOMEN)
    rabo = dividir_rabo(pedacos.pop("abdomen"))
    soma = sum(len(b.faces) for b in rabo.values())
    alvos = {n: max(120, round(ALVO["abdomen"] * len(b.faces) / soma)) for n, b in rabo.items()}
    pc["abdomen"] = (rabo["abdomen"], m_ab)
    esq["rabo"], esq["rabo_base"] = [], []
    for k, (j, b) in enumerate(rabo_ossos()):
        f = m_ab @ (Matrix.Translation(j) @ b.to_4x4())  # (o osso no espaço do abdome)
        esq["rabo"].append(curto(f.translation))
        esq["rabo_base"].append([round(f[r][c], 5) for c in range(3) for r in range(3)])  # (as colunas X, Y, Z)
        pc["cauda_%d" % k] = (rabo["cauda_%d" % k], f.inverted() @ m_ab)
    esq["rabo_balanco"] = RABO_BALANCO
    esq["cauda"] = CAUDA
    esq["cabeca"] = curto(PIVO_CABECA - ORIGEM)
    esq["abdomen"] = curto(PIVO_ABDOMEN - ORIGEM)
    mand = []
    for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")) if MAND else ():
        j = V((MAND[0].x * s_, MAND[0].y, MAND[0].z))
        na_cabeca = rot_x(GIRO_CABECA) @ (j - PIVO_CABECA)  # (a junta no espaço da cabeça)
        mand.append(curto(PIVO_CABECA - ORIGEM + na_cabeca))
        pc[nome] = (pedacos[nome], rot_y(-s_ * BOCA) @ Matrix.Translation(-na_cabeca) @ rot_x(GIRO_CABECA)
                    @ Matrix.Translation(-PIVO_CABECA))
    if mand:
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
    # as foices ou as pinças (o lado que vale; o esqueleto vai do lado de +x)
    linha, (ponta, cot, ombro, k) = foices[0]
    dir_ = (ponta - ombro).normalized()
    perp = ((cot - ombro) - dir_ * (cot - ombro).dot(dir_)).normalized()
    s_ = 1.0 if ombro.x > 0 else -1.0
    rel = lambda v: [round(v.x * s_, 4), round(v.y, 4), round(v.z, 4)]  # noqa: E731
    esq["bracos"] = {"ombro": rel(ombro - ORIGEM), "l1": round((cot - ombro).length, 4),
                     "l2": round((ponta - cot).length, 4), "guarda": rel(ponta - ORIGEM),
                     "golpe": curto(GOLPE - ORIGEM), "erguida": curto(ERGUIDA - ORIGEM), "polo": rel(perp)}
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

def rabo_param(p):
    """Quanto `p` passou de cada junta da cauda (positivo: depois dela). Sem RABO_LINHA, pelo plano da junta (a
    normal no meio da direção de antes e da de depois: a cauda do rastejador, quase reta); com ela, pelo comprimento
    ao longo da linha do meio da cauda até o ponto da linha mais perto (a do corredor, enrolada por cima do corpo)."""
    if RABO_LINHA is None:
        pts = [PIVO_ABDOMEN] + RABO + [PONTA_RABO]
        out = []
        for k in range(len(RABO)):
            a = (pts[k + 1] - pts[k]).normalized()
            b = (pts[k + 2] - pts[k + 1]).normalized()
            out.append((p - RABO[k]).dot((a + b).normalized()))
        return out
    s = ao_longo(p)
    return [s - ao_longo(j) for j in RABO]


def ao_longo(p):
    """O comprimento ao longo da RABO_LINHA até o ponto dela mais perto de `p`."""
    melhor, s_melhor, s = math.inf, 0.0, 0.0
    for a, b in zip(RABO_LINHA, RABO_LINHA[1:]):
        ab = b - a
        L = ab.length
        u = max(0.0, min(1.0, (p - a).dot(ab) / max(L * L, 1e-12)))
        d = (p - (a + ab * u)).length
        if d < melhor:
            melhor, s_melhor = d, s + u * L
        s += L
    return s_melhor


def rabo_ossos():
    """Os ossos da cauda no espaço do modelo: (a junta, a base em colunas X, Y, Z). Z ao longo do osso; X no eixo da
    curva da cauda (a soma dos giros de um osso para o outro), para o lado de +x: em volta dele o golpe curva a
    cauda para a frente, e em volta do Y ela balança de lado."""
    pts = RABO + [PONTA_RABO]
    ds = [(pts[k + 1] - pts[k]).normalized() for k in range(len(RABO))]
    n = V((0.0, 0.0, 0.0))
    for a, b in zip([(RABO[0] - PIVO_ABDOMEN).normalized()] + ds, ds):
        n += a.cross(b)
    n = n.normalized() if n.length > 1e-6 else V((1.0, 0.0, 0.0))
    if n.x < 0.0:
        n = -n
    out = []
    for k, z in enumerate(ds):
        x = (n - z * n.dot(z)).normalized()
        out.append((pts[k], Matrix((x, z.cross(x), z)).transposed()))
    return out


def dividir_rabo(ab):
    """O abdome em abdome + cauda_0..2, pelas juntas (cada face pelo meio dela). A peça de depois leva também as
    faces até RABO_DOBRA antes da junta: dobrada, a junta não abre."""
    nomes = ["abdomen"] + ["cauda_%d" % k for k in range(len(RABO))]
    grupos = {n: set() for n in nomes}
    ab.faces.ensure_lookup_table()
    for f in ab.faces:
        k = 0
        for i, s in enumerate(rabo_param(f.calc_center_median())):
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
    ys = sorted([v.co.y for v in pecas["torax"].verts] +
                [v.co.y for v in pecas["abdomen"].verts if rabo_param(v.co)[0] < 0.0])
    # (BARRIGA: a fração dos vértices que pode afundar no chão; o tórax do corredor tem as bases das pinças e das
    # patas penduradas embaixo, e pelo ponto mais baixo o corpo ficava no ar em cima das patas)
    barriga = ys[int(BARRIGA * (len(ys) - 1))]
    print("BARRIGA: o mais baixo %.2f, 2%% %.2f, 5%% %.2f, 10%% %.2f, 20%% %.2f; vale %.2f" % (
        ys[0], ys[len(ys) // 50], ys[len(ys) // 20], ys[len(ys) // 10], ys[len(ys) // 5], barriga))
    desce = V((0.0, -(barriga - 0.01), 0.0))
    poe = {}  # nome: matriz
    for n in ("torax",):
        poe[n] = Matrix.Translation(desce)
    # a cabeça: gira para cima (as presas no chão) até nada dela passar do chão
    for giro in [x * 0.05 for x in range(0, 14)]:
        mc = Matrix.Translation(desce + PIVO_CABECA) @ rot_x(-giro) @ Matrix.Translation(-PIVO_CABECA)
        mm = {}
        for s_, nome in ((1, "mandibula_e"), (-1, "mandibula_d")) if MAND else ():
            j = V((MAND[0].x * s_, MAND[0].y, MAND[0].z))
            mm[nome] = mc @ Matrix.Translation(j) @ rot_y(s_ * 0.35) @ Matrix.Translation(-j)
        baixo = min(min((m @ v.co).y for v in pecas[n].verts) for n, m in [("cabeca", mc)] + list(mm.items()))
        if baixo > -0.03:
            break
    poe["cabeca"] = mc
    poe.update(mm)
    # as patas (dos dois lados): o quadril desce com o corpo; o pé no chão, um pouco mais para fora
    for linha, (pe, joelho, quadril, k) in todas["pernas"]:
        par = PAR(pe)
        suf = "_%d" % par if id(linha) in vale else "_x%d" % par
        q2 = quadril + desce
        fora = V((pe.x - quadril.x, 0.0, pe.z - quadril.z)) * PE_FORA
        alvo = V((q2.x + fora.x, 0.02, q2.z + fora.z))
        poe["coxa" + suf], poe["canela" + suf] = pose_membro(quadril, joelho, pe, q2, alvo, V((0.0, 0.6, 0.0)))
    # as foices: caídas na frente, a ponta no chão
    for linha, (ponta, cot, ombro, k) in todas["foices"]:
        suf = "" if linha is foices[0][0] else "_x"
        o2 = ombro + desce
        alvo = BRACO_MORTO(ombro, o2)
        poe["braco" + suf], poe["foice" + suf] = pose_membro(ombro, cot, ponta, o2, alvo, V((0.0, 0.8, 0.0)))
    # a cauda: cada osso gira na junta dele (como no C++), em cima do anterior: para trás (em volta do X) e de lado
    # (em volta do Y); cada vértice mistura os ossos pela distância às juntas, e a cauda dobra lisa
    fr = [Matrix.Translation(j) @ b.to_4x4() for j, b in rabo_ossos()]
    g_ant, f_ant = Matrix.Translation(desce), Matrix.Identity(4)
    ossos_r = [Matrix.Translation(desce)]
    for k, f in enumerate(fr):
        g = g_ant @ f_ant.inverted() @ f @ rot_y(LADOS_MORTO[k]) @ rot_x(GIROS_MORTO[k])
        ossos_r.append(g @ f.inverted())
        g_ant, f_ant = g, f
    ab = pecas.pop("abdomen")
    for v in ab.verts:
        h = [suave(-0.07, 0.07, s) for s in rabo_param(v.co)]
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
    bpy.ops.export_scene.gltf(filepath=os.path.join(INSETOS, NOME + ".glb"), export_format="GLB",
                              use_selection=True, export_apply=False, export_yup=True, export_image_format="NONE")
    caminho_j = os.path.join(INSETOS, "esqueletos.json")
    with open(caminho_j) as f:
        esqs = json.load(f)
    esqs[NOME] = esq
    with open(caminho_j, "w") as f:
        json.dump(esqs, f, indent=1)
    # a cor em 1k (a 2k dele fica na referência)
    img = bpy.data.images.load(os.path.join(REF, "textura.jpg"))
    img.scale(1024, 1024)
    img.filepath_raw = os.path.join(INSETOS, "foto", NOME + "_cor.png")
    os.makedirs(os.path.dirname(img.filepath_raw), exist_ok=True)
    img.file_format = "PNG"
    img.save()
    print("INSETO %s: %d triângulos vivos, carcaça %d (%s)" % (
        NOME, total, tri["carcaca"], ", ".join("%s %d" % kv for kv in sorted(tri.items()))))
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
    usar(ARGS[1] if len(ARGS) > 1 else "rastejador")
    {"analise": analise, "corte": corte, "carcaca": foto_carcaca, "exportar": exportar}[ARGS[0]]()
