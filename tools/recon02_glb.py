#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md §9): a RECON-02 e a mente A do desenho viram os modelos 3D do jogo.

O desenho 2D (tools/recon02.py e tools/recon02_mente.py) já é um modelo 3D de peças convexas; aqui as mesmas peças
saem num .glb, sem passar pelo Blender, para o jogo e a prancha nunca se separarem:
- cada peça fica na junta em que o desenho a pôs (`proposta_sonda.no`): o casco, a torre, as armas, o quadril, a
  coxa, a canela e o pé de cada pata, e os pistões que cruzam uma junta viram um par (o corpo de um lado, a haste do
  outro), que o jogo vira um para o outro a cada passo;
- as juntas descansam sem giro (o `Andador` dobra as patas a partir disso), só os pistões e as marcas giram;
- o desenho tem a frente em +z e o jogo em -Z, com a direita em +X nos dois: o jogo é o desenho espelhado em z
  (as faces trocam de sentido);
- as cores vão nos vértices (a aspereza no alfa), num material só por junta (`chapa_maquina`, `cor_vertice`); o que
  brilha vai em materiais à parte, um por cor, e o que o jogo acende e apaga tem nome próprio (a faixa da mente, o
  encaixe, o olho, o pulso);
- a normal é lisa dentro de cada peça onde as faces dobram menos que 38° (os cilindros e as esferas ficam redondos,
  as quinas das caixas ficam vivas);
- nos modelos com `QUINAS` (a pele da relatório §248), cada face das peças vira um leque do centro dela, e o UV de
  cada vértice guarda a distância até a quina viva daquele triângulo (x, em metros; 1 quando a beira não é quina
  viva) e o raio da face (y, a menor distância do centro a uma beira): o shader gasta a tinta nas quinas sem
  imagem assada (docs/PADRAO-MODELOS.md: nada de cor assada em imagem).

Saída: assets/armaduras/recon02.glb e assets/armaduras/mente.glb. Rodar: python3 tools/recon02_glb.py
"""
import copy
import json
import math
import os
import struct

import proposta_sonda as ps
import recon02 as r
import recon02_mente as rm
import sonda_fable as sf
import sonda_refino as sr

RAIZ = os.path.dirname(r.AQUI)
SAIDA = os.path.join(RAIZ, "assets", "armaduras")
LISO = math.cos(math.radians(38.0))
# os modelos que levam a distância às quinas no UV (a pele, relatório §248): o drone escaneador, a sonda e os
# destacáveis
QUINAS = {"mente", "recon02", "drone", "drone_arma", "drone_solda", "caixa_municao", "aranha"}
LONGE = 1.0  # o UV.x de uma beira que não é quina viva (m)
RAIO_MIN = 0.006  # a face mais miúda que isso (m, do centro à beira) não gasta: o gasto dela não se veria

# a aspereza de cada cor da prancha (vai no alfa do vértice; o metal sai dela no shader: 1,05 - aspereza)
ASPERO = {
    "casco": 0.68, "laranja": 0.62, "grafite": 0.55, "escuro": 0.6, "furo": 0.92, "prata": 0.32, "cinza": 0.5,
    "friso": 0.75, "parafuso": 0.45, "vidro": 0.12, "mente": 0.3, "pupila": 0.2, "farol": 0.3, "chama": 0.4,
}
# os que ficam fora do material das peças mesmo apagados: o jogo troca o material deles
TROCAM = ("faixa_mente", "encaixe", "olho", "olho_fundo", "pupila", "pulso")


# ---------------------------------------------------------------- vetores e cores

def jogo(p):
    return (p[0], p[1], -p[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(dot(a, a))
    return (a[0] / n, a[1] / n, a[2] / n) if n > 1e-12 else (0.0, 0.0, 0.0)


def mat_vec(m, v):  # m: três colunas
    return (m[0][0] * v[0] + m[1][0] * v[1] + m[2][0] * v[2],
            m[0][1] * v[0] + m[1][1] * v[1] + m[2][1] * v[2],
            m[0][2] * v[0] + m[1][2] * v[1] + m[2][2] * v[2])


def mat_t_vec(m, v):  # a transposta (a inversa de uma rotação)
    return (dot(m[0], v), dot(m[1], v), dot(m[2], v))


IDENT = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))


def quat(m):
    """O quatérnio (x, y, z, w) de uma rotação dada pelas colunas."""
    (m00, m10, m20), (m01, m11, m21), (m02, m12, m22) = m
    tr = m00 + m11 + m22
    if tr > 0:
        s = math.sqrt(tr + 1.0) * 2
        return ((m21 - m12) / s, (m02 - m20) / s, (m10 - m01) / s, 0.25 * s)
    if m00 > m11 and m00 > m22:
        s = math.sqrt(1.0 + m00 - m11 - m22) * 2
        return (0.25 * s, (m01 + m10) / s, (m02 + m20) / s, (m21 - m12) / s)
    if m11 > m22:
        s = math.sqrt(1.0 + m11 - m00 - m22) * 2
        return ((m01 + m10) / s, 0.25 * s, (m12 + m21) / s, (m02 - m20) / s)
    s = math.sqrt(1.0 + m22 - m00 - m11) * 2
    return ((m02 + m20) / s, (m12 + m21) / s, 0.25 * s, (m10 - m01) / s)


def mira(de, para, cima):
    """As colunas da rotação cujo -Z vai de `de` para `para` e o +Y fica do lado de `cima` (como o `look_at` da
    Godot), tudo no espaço do jogo."""
    z = unit(sub(de, para))
    y = unit(sub(cima, tuple(c * dot(cima, z) for c in z)))
    x = cross(y, z)
    return (x, y, z)


def eixo_y(y):
    y = unit(y)
    x = unit(cross(y, (0.0, 0.0, 1.0)))
    return (x, y, cross(x, y))


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (1, 3, 5))


def linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


_PERTO = {}


def aspero(cor):
    """A aspereza da cor da prancha mais perto (as cores tiradas de outra, como o fundo dos painéis, puxam a dela)."""
    if cor not in _PERTO:
        c = rgb(cor)
        melhor, dist = "casco", 9.0
        for nome, h in r.COR.items():
            if nome not in ASPERO:
                continue
            q = rgb(h)
            # pela cor, não pelo claro: o fundo escuro de um painel branco ainda é do casco
            sc, sq = max(sum(c), 1e-3), max(sum(q), 1e-3)
            dd = sum((a / sc - b / sq) ** 2 for a, b in zip(c, q)) + 0.02 * abs(sum(c) - sum(q))
            if dd < dist:
                melhor, dist = nome, dd
        _PERTO[cor] = ASPERO[melhor]
    return _PERTO[cor]


def material_de(p):
    if p.mat:
        return p.mat
    if p.emite:
        return "luz_" + p.cor.lstrip("#").lower()
    return "pecas"


# ---------------------------------------------------------------- as juntas

class No:
    def __init__(self, nome, pai, pos, rot=IDENT):
        self.nome = nome
        self.pai = pai
        self.pos = pos  # no mundo do jogo, parado
        self.rot = rot
        self.filhos = []
        self.pecas = []


def montar(pecas):
    """As juntas (com as peças de cada uma) e as marcas, no espaço do jogo; devolve as raízes."""
    nos = {}

    def pegar(nome):
        if nome in nos:
            return nos[nome]
        info = ps.NOS[nome]
        pos = jogo(info["pivo"])
        rot = IDENT
        if info["mira"] is not None:
            rot = mira(pos, jogo(info["mira"]), jogo(info["cima"]))
        n = No(nome, info["pai"], pos, rot)
        nos[nome] = n
        if info["pai"] is not None:
            pegar(info["pai"]).filhos.append(n)
        return n
    for p in pecas:
        if p.no is None:
            raise SystemExit("peça sem junta: %s" % p.cor)
        pegar(p.no).pecas.append(p)
    for nome, m in ps.MARCAS.items():
        if m["pai"] not in nos and m["pai"] not in ps.NOS:
            continue
        pai = pegar(m["pai"])
        rot = eixo_y(jogo(m["eixo_y"])) if m["eixo_y"] is not None else IDENT
        n = No(nome, m["pai"], jogo(m["em"]), rot)
        nos[nome] = n
        pai.filhos.append(n)
    return [n for n in nos.values() if n.pai is None], nos


# ---------------------------------------------------------------- a malha

def _chave(v):
    return (round(v[0], 5), round(v[1], 5), round(v[2], 5))


def _dist_reta(p, a, b):
    """A distância de `p` à reta de `a` a `b`."""
    ab = sub(b, a)
    n = math.sqrt(dot(ab, ab))
    if n < 1e-9:
        return 0.0
    c = cross(ab, sub(p, a))
    return math.sqrt(dot(c, c)) / n


def malha(no, quinas=False):
    """Por material: (posições, normais, cores, índices e, com `quinas`, os UVs das quinas) no espaço da junta."""
    prims = {}
    # com as quinas: as faces de todas as peças da junta (a quina encostada em outra peça não é viva)
    todas = []
    if quinas:
        for k, p in enumerate(no.pecas):
            for f, n in zip(p.faces, p.normais):
                if len(f) >= 3:
                    todas.append((k, [jogo(v) for v in f], jogo(n)))
    for k, p in enumerate(no.pecas):
        mat = material_de(p)
        pr = prims.setdefault(mat, {"pos": [], "nor": [], "cor": [], "uv": [], "idx": [], "chave": {}})
        cor = rgb(p.cor) + (aspero(p.cor),)
        faces = [[jogo(v) for v in f] for f in p.faces]
        normais = [jogo(n) for n in p.normais]
        if quinas and mat == "pecas":
            _leques(no, pr, faces, normais, cor, k, todas)
            continue
        # a normal lisa: em cada canto, a média das faces da peça que dobram pouco
        canto = {}
        for f, n in zip(faces, normais):
            for v in f:
                k = (round(v[0], 5), round(v[1], 5), round(v[2], 5))
                lst = canto.setdefault(k, [])
                if all(dot(n, m) < 0.9999 for m in lst):
                    lst.append(n)
        for f, n in zip(faces, normais):
            if len(f) < 3:
                continue
            # o sentido: anti-horário visto de fora (pela normal da face)
            nw = [0.0, 0.0, 0.0]
            for i, a in enumerate(f):
                b = f[(i + 1) % len(f)]
                nw[0] += (a[1] - b[1]) * (a[2] + b[2])
                nw[1] += (a[2] - b[2]) * (a[0] + b[0])
                nw[2] += (a[0] - b[0]) * (a[1] + b[1])
            if dot(nw, n) < 0:
                f = f[::-1]
            ids = []
            for v in f:
                k = (round(v[0], 5), round(v[1], 5), round(v[2], 5))
                s = [0.0, 0.0, 0.0]
                for m in canto[k]:
                    if dot(m, n) >= LISO:
                        s = [s[0] + m[0], s[1] + m[1], s[2] + m[2]]
                nn = unit(tuple(s)) if any(s) else n
                lv = mat_t_vec(no.rot, sub(v, no.pos))
                ln = mat_t_vec(no.rot, nn)
                ch = (round(lv[0], 5), round(lv[1], 5), round(lv[2], 5), round(ln[0], 3), round(ln[1], 3),
                      round(ln[2], 3), cor)
                if ch not in pr["chave"]:
                    pr["chave"][ch] = len(pr["pos"])
                    pr["pos"].append(lv)
                    pr["nor"].append(unit(ln))
                    pr["cor"].append(cor)
                ids.append(pr["chave"][ch])
            for i in range(1, len(ids) - 1):
                a, b, c = ids[0], ids[i], ids[i + 1]
                if a == b or b == c or a == c:
                    continue
                pa, pb, pc = pr["pos"][a], pr["pos"][b], pr["pos"][c]
                if dot(cross(sub(pb, pa), sub(pc, pa)), cross(sub(pb, pa), sub(pc, pa))) < 1e-14:
                    continue
                pr["idx"] += [a, b, c]
    return prims


def _dentro(q, f, n):
    """Se `q` (no plano da face convexa `f`, de normal `n`) cai dentro dela."""
    for i, a in enumerate(f):
        b = f[(i + 1) % len(f)]
        if dot(cross(sub(b, a), sub(q, a)), n) < -1e-7:
            return False
    return True


def _tapada(a, b, s, ns, k, todas):
    """Se a face `s` (normal `ns`) da peça `k`, junto da beira `a`-`b`, está encostada numa face de outra peça (a
    quina de `a`-`b` é então uma emenda, não uma beira solta): 4 mm para dentro de `s`, no meio da beira, há uma face
    de outra peça virada contra ela, no mesmo plano."""
    cs = tuple(sum(v[i] for v in s) / len(s) for i in range(3))
    meio = tuple((a[i] + b[i]) * 0.5 for i in range(3))
    para = unit(cross(ns, sub(b, a)))
    if dot(para, sub(cs, meio)) < 0:
        para = tuple(-x for x in para)
    q = tuple(meio[i] + para[i] * 0.004 for i in range(3))
    for kk, g, ng in todas:
        if kk == k or dot(ng, ns) > -0.98 or abs(dot(sub(q, g[0]), ng)) > 0.003:
            continue
        if _dentro(q, g if dot(_normal_poligono(g), ng) >= 0 else g[::-1], ng):
            return True
    return False


def _normal_poligono(f):
    nw = [0.0, 0.0, 0.0]
    for i, a in enumerate(f):
        b = f[(i + 1) % len(f)]
        nw[0] += (a[1] - b[1]) * (a[2] + b[2])
        nw[1] += (a[2] - b[2]) * (a[0] + b[0])
        nw[2] += (a[0] - b[0]) * (a[1] + b[1])
    return tuple(nw)


def _leques(no, pr, faces, normais, cor, k_peca, todas):
    """As faces de uma peça em leques do centro, com o UV das quinas (ver o topo)."""
    canto = {}
    beiras = {}  # a beira (as duas pontas, sem ordem) e as faces que a usam (o índice)
    for j, (f, n) in enumerate(zip(faces, normais)):
        for i, v in enumerate(f):
            lst = canto.setdefault(_chave(v), [])
            if all(dot(n, m) < 0.9999 for m in lst):
                lst.append(n)
            k = tuple(sorted((_chave(v), _chave(f[(i + 1) % len(f)]))))
            beiras.setdefault(k, []).append(j)

    def vert(v, nn, uv):
        lv = mat_t_vec(no.rot, sub(v, no.pos))
        ln = unit(mat_t_vec(no.rot, nn))
        ch = (round(lv[0], 5), round(lv[1], 5), round(lv[2], 5), round(ln[0], 3), round(ln[1], 3), round(ln[2], 3),
              cor, round(uv[0], 4), round(uv[1], 4))
        if ch not in pr["chave"]:
            pr["chave"][ch] = len(pr["pos"])
            pr["pos"].append(lv)
            pr["nor"].append(ln)
            pr["cor"].append(cor)
            pr["uv"].append(uv)
        return pr["chave"][ch]

    for jf, (f, n) in enumerate(zip(faces, normais)):
        if len(f) < 3:
            continue
        if dot(_normal_poligono(f), n) < 0:
            f = f[::-1]
        nl = []
        for v in f:
            s = [0.0, 0.0, 0.0]
            for m in canto[_chave(v)]:
                if dot(m, n) >= LISO:
                    s = [s[0] + m[0], s[1] + m[1], s[2] + m[2]]
            nl.append(unit(tuple(s)) if any(s) else n)
        c = tuple(sum(v[i] for v in f) / len(f) for i in range(3))
        nc = unit(tuple(sum(m[i] for m in nl) for i in range(3)))
        raio = min(_dist_reta(c, f[i], f[(i + 1) % len(f)]) for i in range(len(f)))
        if raio < 1e-5:
            continue
        forcas = []
        for i in range(len(f)):
            a, b = f[i], f[(i + 1) % len(f)]
            outras = [j for j in beiras.get(tuple(sorted((_chave(a), _chave(b)))), []) if j != jf]
            # viva: a outra face da beira dobra mais que o liso (ou não há outra: a beira solta), e essa outra face
            # não está encostada em outra peça (aí é uma emenda); quanto mais a dobra, mais gasta (as de 80° ou mais,
            # inteiras; as de 38°, nada), e o degrau baixo gasta pouco (a beira de um disco de 4 mm, como os aros da
            # lente, some de 14 mm para baixo): a distância vai dividida por isso
            forca = 1.0 if not outras else 0.0
            for j in outras:
                cosd = dot(normais[j], n)
                if cosd < LISO and not _tapada(a, b, faces[j], normais[j], k_peca, todas):
                    ang = math.degrees(math.acos(max(-1.0, min(1.0, cosd))))
                    degrau = max(_dist_reta(v, a, b) for v in faces[j])
                    forca = max(forca, min(1.0, (ang - 38.0) / 42.0) * min(1.0, max(0.0, (degrau - 0.004) / 0.01)))
            forcas.append(forca)
        if raio < RAIO_MIN or max(forcas) <= 0.05:
            # sem quina que se veja gastar (a face miúda, como a de um parafuso, ou sem quina viva): o leque do
            # primeiro canto, como sem as quinas, para não gastar triângulos
            ids = [vert(v, nl[i], (LONGE, raio)) for i, v in enumerate(f)]
            for i in range(1, len(ids) - 1):
                pa, pb, pc = f[0], f[i], f[i + 1]
                if dot(cross(sub(pb, pa), sub(pc, pa)), cross(sub(pb, pa), sub(pc, pa))) >= 1e-14:
                    pr["idx"] += [ids[0], ids[i], ids[i + 1]]
            continue
        for i in range(len(f)):
            a, b = f[i], f[(i + 1) % len(f)]
            if dot(cross(sub(a, c), sub(b, c)), cross(sub(a, c), sub(b, c))) < 1e-14:
                continue
            if forcas[i] > 0.05:
                uvs = ((0.0, raio), (0.0, raio), (_dist_reta(c, a, b) / forcas[i], raio))
            else:
                uvs = ((LONGE, raio),) * 3
            pr["idx"] += [vert(a, nl[i], uvs[0]), vert(b, nl[(i + 1) % len(f)], uvs[1]), vert(c, nc, uvs[2])]


# ---------------------------------------------------------------- o glb

class Glb:
    cor_sempre = False  # a cor nos vértices de todos os materiais (os lugares, tools/lugares_glb.py), não só nas peças

    def __init__(self, quinas=False):
        self.quinas = quinas
        self.bin = bytearray()
        self.g = {"asset": {"version": "2.0", "generator": "fagulha tools/recon02_glb.py"}, "scene": 0,
                  "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [], "accessors": [],
                  "bufferViews": [], "buffers": [{"byteLength": 0}]}
        self.mats = {}
        self.tris = 0

    def _vista(self, dados, alvo=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(dados)}
        if alvo:
            v["target"] = alvo
        self.bin += dados
        self.g["bufferViews"].append(v)
        return len(self.g["bufferViews"]) - 1

    def _acessor(self, dados, tipo, comp, n, alvo, minmax=None):
        a = {"bufferView": self._vista(dados, alvo), "componentType": comp, "count": n, "type": tipo}
        if minmax:
            a["min"], a["max"] = minmax
        self.g["accessors"].append(a)
        return len(self.g["accessors"]) - 1

    def material(self, nome, amostra):
        if nome in self.mats:
            return self.mats[nome]
        m = {"name": nome, "pbrMetallicRoughness": {"baseColorFactor": [1.0, 1.0, 1.0, 1.0], "metallicFactor": 0.3,
                                                    "roughnessFactor": 0.6}}
        if nome != "pecas":
            c = linear(rgb(amostra.cor))
            m["pbrMetallicRoughness"]["baseColorFactor"] = [c[0], c[1], c[2], 1.0]
            if amostra.emite:
                m["emissiveFactor"] = list(c)
        self.g["materials"].append(m)
        self.mats[nome] = len(self.g["materials"]) - 1
        return self.mats[nome]

    def no(self, n, pai_pos, pai_rot):
        # a junta no espaço do pai
        t = mat_t_vec(pai_rot, sub(n.pos, pai_pos))
        rl = tuple(mat_t_vec(pai_rot, c) for c in n.rot)
        g = {"name": n.nome}
        if any(abs(x) > 1e-9 for x in t):
            g["translation"] = [round(x, 6) for x in t]
        if rl != IDENT:
            g["rotation"] = [round(x, 7) for x in quat(rl)]
        prims = malha(n, self.quinas) if n.pecas else {}
        if prims:
            gp = []
            amostra = {}
            for p in n.pecas:
                amostra.setdefault(material_de(p), p)
            for nome, pr in sorted(prims.items()):
                if not pr["idx"]:
                    continue
                pos = pr["pos"]
                mn = [min(v[i] for v in pos) for i in range(3)]
                mx = [max(v[i] for v in pos) for i in range(3)]
                ap = self._acessor(b"".join(struct.pack("<3f", *v) for v in pos), "VEC3", 5126, len(pos), 34962, (mn, mx))
                an = self._acessor(b"".join(struct.pack("<3f", *v) for v in pr["nor"]), "VEC3", 5126, len(pos), 34962)
                at = {"POSITION": ap, "NORMAL": an}
                if nome == "pecas" or self.cor_sempre:
                    at["COLOR_0"] = self._acessor(b"".join(struct.pack("<4f", *c) for c in pr["cor"]), "VEC4", 5126,
                                                  len(pos), 34962)
                if pr.get("uv") and len(pr["uv"]) == len(pos):
                    at["TEXCOORD_0"] = self._acessor(b"".join(struct.pack("<2f", *u) for u in pr["uv"]), "VEC2", 5126,
                                                     len(pos), 34962)
                if len(pos) < 65536:
                    ai = self._acessor(struct.pack("<%dH" % len(pr["idx"]), *pr["idx"]), "SCALAR", 5123,
                                       len(pr["idx"]), 34963)
                else:
                    ai = self._acessor(struct.pack("<%dI" % len(pr["idx"]), *pr["idx"]), "SCALAR", 5125,
                                       len(pr["idx"]), 34963)
                self.tris += len(pr["idx"]) // 3
                gp.append({"attributes": at, "indices": ai, "material": self.material(nome, amostra[nome])})
            if gp:
                self.g["meshes"].append({"name": n.nome, "primitives": gp})
                g["mesh"] = len(self.g["meshes"]) - 1
        self.g["nodes"].append(g)
        i = len(self.g["nodes"]) - 1
        filhos = [self.no(f, n.pos, n.rot) for f in sorted(n.filhos, key=lambda f: f.nome)]
        if filhos:
            self.g["nodes"][i]["children"] = filhos
        return i

    def gravar(self, raizes, caminho):
        for n in raizes:
            self.g["scenes"][0]["nodes"].append(self.no(n, (0.0, 0.0, 0.0), IDENT))
        while len(self.bin) % 4:
            self.bin.append(0)
        self.g["buffers"][0]["byteLength"] = len(self.bin)
        js = json.dumps(self.g, separators=(",", ":")).encode("utf-8")
        while len(js) % 4:
            js += b" "
        total = 12 + 8 + len(js) + 8 + len(self.bin)
        with open(caminho, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, total))
            f.write(struct.pack("<I4s", len(js), b"JSON"))
            f.write(js)
            f.write(struct.pack("<I4s", len(self.bin), b"BIN\x00"))
            f.write(self.bin)
        return total


# ---------------------------------------------------------------- os dois modelos

# o que só existe sem a peça comprada: o vão do canhão, a tampa da metralhadora esquerda, as chapas das costas
SO_SEM = {"Vao", "Tampa_E", "Costas_Chapas"}


def sonda():
    ps.NOS.clear()
    ps.MARCAS.clear()
    # a sonda do refino (tools/sonda_refino.py, relatório §300 a §304): a base da RECON-02 mais curta, a 70 %, com a
    # canela em duas, e a torre da folha de conceito dele (tools/sonda_fable.py, §298)
    tudo = sr.sonda(r.TUDO)
    # (cada montagem refaz as juntas e as escala: ficam as da primeira, com tudo, mais as que só existem sem a peça)
    nos, marcas = copy.deepcopy(ps.NOS), copy.deepcopy(ps.MARCAS)
    ps.NOS.clear()
    ps.MARCAS.clear()
    sem = [p for p in sr.sonda(r.COMECO) if p.no in SO_SEM]
    for k, v in ps.NOS.items():
        if k in SO_SEM:
            nos[k] = v
    ps.NOS.clear()
    ps.NOS.update(nos)
    ps.MARCAS.clear()
    ps.MARCAS.update(marcas)
    return tudo + sem


def mente():
    ps.NOS.clear()
    ps.MARCAS.clear()
    # o drone cérebro da sonda do refino: o da RECON-02 no tamanho da base, 70 % do desenho (36 cm de casco, §301)
    pecas = sf.encolher(rm.mente_a((0.0, 0.0, 0.0), doca=False, pulso=True), sr.K)
    for n in ps.NOS.values():
        n["pivo"] = ps.vez(n["pivo"], sr.K)
        if n.get("mira") is not None:
            n["mira"] = ps.vez(n["mira"], sr.K)
    for m in ps.MARCAS.values():
        m["em"] = ps.vez(m["em"], sr.K)
    return pecas


def destacavel(fn, *args, **kw):
    """Um destacável (tools/destacavel.py, VISUAL-SONDA §11.3) com as juntas do jogo, no centro."""
    import destacavel as dv

    def gerar():
        ps.NOS.clear()
        ps.MARCAS.clear()
        ps.no(None)
        P = []
        getattr(dv, fn)(P, dv.Ref(), *args, nos=True, **kw)
        return P
    return gerar


# os destacáveis: o drone padrão (o corpo, as hélices e a marca do engate), as ferramentas que encaixam no engate, a
# caixa de munição do drone de carga e a aranha de guarda (parada, as patas no chão)
DESTACAVEIS = (
    ("drone", destacavel("drone_b", voa=True)),
    ("drone_arma", destacavel("arma", (0.0, 0.0, 0.0))),
    ("drone_solda", destacavel("solda", (0.0, 0.0, 0.0))),
    ("caixa_municao", destacavel("caixote", (0.0, 0.0, 0.0))),
    ("aranha", destacavel("aranha_a", pose="parada")),
)


def main():
    ps.EXPORTANDO = True
    os.makedirs(SAIDA, exist_ok=True)
    for nome, fn in (("recon02", sonda), ("mente", mente)) + DESTACAVEIS:
        pecas = fn()
        raizes, nos = montar(pecas)
        g = Glb(quinas=nome in QUINAS)
        tam = g.gravar(raizes, os.path.join(SAIDA, nome + ".glb"))
        print("%s.glb: %d peças, %d juntas, %d triângulos, %.0f KB" % (nome, len(pecas), len(nos), g.tris, tam / 1024.0))


if __name__ == "__main__":
    main()
