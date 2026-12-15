#!/usr/bin/env python3
"""O cofre do povo antigo em alta (relatório §327): a flor fechada, o caminho B da folha `tools/rascunhos_cofre.py`
(§325), pelo kit dos marcos em alta (tools/kit_alta.py), nos quatro biomas.

As medidas são as da folha (`flor_w`, `FLOR_R`, `FLOR_H`, `FLOR_BASE`, `TORCE`): cinco pétalas curvas e torcidas num
botão de 8,6 m, de pé num piso redondo e polido de 14 m.

- **As pétalas** são cascas de 28 cm em duas camadas: a de fora de uma cobre, numa aba de 13 cm, a de dentro da
  vizinha (a língua). Fechada, a emenda é só um sulco escuro. O jogo abre cada pétala girando 3,5° para fora em volta
  da dobradiça (a origem do nó `Petala<k>`, embaixo dela, no piso): a aba desliza para fora de cima da língua, que é
  de luz, e a fresta mostra o miolo (0,18 m no meio da altura, depois de descontada a aba). A aba fica na pétala do
  lado para onde as emendas giram ao subir, que é a que mais se afasta do meio: nenhuma atravessa a vizinha.
- **A crosta de pedra** (a rocha do bioma) vai em placas na parte de baixo, cada uma numa pétala só (quebrou pelas
  emendas) e presa nela: abre junto.
- **O piso** é um disco polido com a linha clara na beira (a pele, pelo R da máscara) e a saia que desce 1,5 m, para o
  relevo não descobrir a borda. `LuzPiso` é a mesma linha em luz, um nada acima, cortada onde o chão a cobriu.
- **O núcleo** é a coluna de discos claros lá dentro, sempre aceso (fechado, não se vê).
- **O bioma**: o chão que cobriu o piso (a máscara do pé e os montes: a areia, a neve, a terra, a lama), a geada, o
  musgo e o limo no corpo, as lajes de gelo, as raízes e os cipós, os juncos.

Os nós do arquivo (o contrato com o `LugaresVisual.abrir_cofre`):
  Petala0…4   (vazio, na dobradiça)  →  Petala<k>_alto (a casca), Crosta<k>_alto, LuzEmenda<k>_alto, Cipo<k>_alto
  Nucleo      (vazio, no pé do miolo) →  Nucleo_alto
  LuzPiso     (vazio)                 →  LuzPiso_alto
  Piso_alto, Montes_alto, Bioma_alto, Colisao
Os `Luz*` são o que o jogo só mostra no cofre lido. Toda malha termina em `_alto`: o corpo sólido é só a `Colisao`.

Rodar: /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/cofre_alta.py
       -- jogo [biomas]     →  assets/lugares/<bioma>/cofre_alto.glb e as medidas em tools/achados_alta.json
       -- fotos [biomas]    →  as vistas no Cycles em tools/capturas/cofre_alta/
       -- folha             →  tools/capturas/cofre_alta/folha_cofre_alta.png (a folha 2D ao lado das vistas)
       -- confere           →  abre as pétalas de 0° a 4° e mede a fresta e se alguma atravessa a vizinha
"""
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

import achados_alta as AA  # noqa: E402
import achados_biomas as B  # noqa: E402
import achados_comuns as C  # noqa: E402
import cofre_pecas as CP  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402
import quedas_alta as Q  # noqa: E402
import rascunhos_cofre as RC  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "cofre_alta")
MEDIDAS = AA.MEDIDAS
BIOMAS = ("deserto", "gelo", "floresta", "alagado")
V = Vector
R = math.radians
NADA = MA.KA_NADA
gira = KA.gira

# ---------------------------------------------------------------- as medidas (as da folha)

N = 5
PASSO = math.tau / N
FASE = 0.35  # rad: onde cai a primeira emenda (a da folha, `emendas`)
H, Y0, R0, TORCE = RC.FLOR_H, RC.FLOR_BASE, RC.FLOR_R, RC.TORCE
PISO_R = CP.PISO_R
LINHA = (6.55, 6.75)  # m: a linha clara da beira do piso
SAIA = 1.5  # m: quanto a borda do piso desce
ESP = 0.28  # m: a espessura da pétala (duas camadas de 14 cm)
ABA = 0.13  # m: quanto a camada de fora cobre a língua da vizinha
SULCO = (0.045, 0.03)  # m: a emenda calada, a largura de cada lado e a fundura
FOLGA = 0.012  # m: entre a aba e a língua
T_AFUNDA = -0.08 / H  # a pétala desce 8 cm dentro do piso: aberta, o pé não descola dele
T_TOPO = 0.994
ABRE = 3.5  # graus: o `COFRE_ABRE` do jogo
LINHAS, COLUNAS, COLUNAS_DENTRO = 32, 8, 4
RN, RA, ALTO = CP.RN, CP.RA, CP.ALTO  # as medidas do lugar (a volta do drone passa por cima da linha da beira)

CIANO = O.material("luz_5ff0d8")  # as emendas e o lado de dentro (a cor dos glifos dos lugares)
CIANO_PISO = O.material("luz_5ff0d9")  # a linha da beira do piso, num material só dela
CLARO = O.material("luz_c9fff4")  # os discos do núcleo
LUZ_FN = O.cor_fn("#10403a", 0.4)
CLARO_FN = O.cor_fn("#3b6e66", 0.4)

PELE = {b: O.material("alto_cofre_" + b) for b in BIOMAS}
ROCHA = C.ROCHA
TERRA = Q.TERRA
GELO = O.material("alto_gelo")
RAIZ_F = O.material("alto_tronco_floresta")
O.material("pecas")

# de onde o vento traz o chão (rad, na folha: 0 é a frente, +z), e o quanto ele cobriu
VENTO = CP.VENTO
COBRE = {"deserto": 0.0, "gelo": 0.05, "floresta": 0.2, "alagado": 0.1}
SOBE = {"deserto": (0.35, 1.5), "gelo": (0.3, 0.7), "floresta": (0.5, 1.6), "alagado": (0.3, 0.35)}  # m no pé da flor


def w(t):
    """O raio da flor na fração `t` da altura (a folha)."""
    return RC.flor_w(t)


def esp(t):
    return min(ESP, 0.5 * w(t))


def emenda(k, t):
    """O ângulo da emenda `k` (a beira de menos da pétala `k`) na altura `t`."""
    return k * PASSO + FASE + TORCE * t


def P(a, r, t):
    """O ponto da folha no ângulo `a` (0 na frente), no raio `r` e na altura `t`."""
    return V((r * math.sin(a), Y0 + H * t, r * math.cos(a)))


def dobradica(k):
    """A dobradiça da pétala `k`: no meio da beira de baixo dela, em cima do piso."""
    return P(emenda(k, 0.0) + PASSO / 2.0, w(0.0), 0.0)


def sup(k, f, t, fora=0.0):
    """O ponto da face de fora da pétala `k` na fração `f` da largura e `t` da altura, `fora` m para fora."""
    a = emenda(k, t) + f * PASSO
    p = P(a, w(t), t)
    if fora:
        t2 = min(t + 1e-3, 0.999)
        n = (P(a + 1e-3, w(t), t) - p).cross(P(emenda(k, t2) + f * PASSO, w(t2), t2) - p)
        p = p + n.normalized() * fora
    return p


# ---------------------------------------------------------------- as pétalas


def _linhas():
    out = []
    for i in range(LINHAS + 1):
        s = i / LINHAS
        out.append(T_AFUNDA + (T_TOPO - T_AFUNDA) * (0.35 * s + 0.65 * (1.0 - (1.0 - s) ** 2)))
    return out[:1] + [0.0] + out[1:]  # (a fileira na altura da dobradiça: dali para baixo fica dentro do piso)


def _secao(k, t):
    """A volta da seção da pétala `k` em `t`: a face de fora (da beira de menos à de mais, com o sulco nas duas), a
    parede de mais, a língua, o fim dela, a face de dentro (voltando), a parede de dentro, o lado de baixo da aba e a
    parede de menos. Devolve os pontos e os índices que separam as faixas."""
    ww, e = w(t), esp(t)
    arco = ww * PASSO
    cw, cd = min(SULCO[0], 0.08 * arco), min(SULCO[1], 0.22 * e)
    ex = min(0.07, 0.1 * arco)
    a0 = emenda(k, t)
    a1 = a0 + PASSO
    rm, ri = ww - e / 2.0, ww - e
    rt = rm - min(FOLGA, 0.1 * e)
    d = min(ABA, 0.22 * ww) / rm
    pts = [P(a0, ww - cd, t)]
    offs = [cw, cw + ex] + [cw + ex + (arco - 2.0 * (cw + ex)) * j / COLUNAS for j in range(1, COLUNAS)]
    offs += [arco - cw - ex, arco - cw]
    pts += [P(a0 + o / ww, ww, t) for o in offs]
    pts.append(P(a1, ww - cd, t))
    i_r = len(pts) - 1
    pts += [P(a1, rt, t), P(a1 + d, rt, t), P(a1 + d, ri, t)]
    pts += [P(a1 + d - PASSO * j / COLUNAS_DENTRO, ri, t) for j in range(1, COLUNAS_DENTRO)]
    pts += [P(a0 + d, ri, t), P(a0 + d, rm, t), P(a0, rm, t)]
    return pts, i_r


def _faixas(t, linhas, colunas, apice, vivas=()):
    """As faces das faixas entre as `colunas` (pares de índices da seção) pelas `linhas` (as seções), fechando no
    `apice(coluna)`; as arestas ao longo das colunas `vivas` ficam vivas."""
    usados = sorted({c for par in colunas for c in par})
    vs = [{c: t.verts.new(sec[c]) for c in usados} for sec in linhas]
    pontas = {}
    topo = {}
    for c in usados:
        p = apice(c)
        ch = tuple(round(x, 5) for x in p)
        if ch not in pontas:
            pontas[ch] = t.verts.new(p)
        topo[c] = pontas[ch]
    vs.append(topo)
    for i in range(len(vs) - 1):
        for a, b in colunas:
            quad = []
            for v in (vs[i][a], vs[i][b], vs[i + 1][b], vs[i + 1][a]):
                if v not in quad:
                    quad.append(v)
            if len(quad) >= 3:
                try:
                    t.faces.new(quad)
                except ValueError:
                    pass
    for i in range(len(vs) - 1):
        for c in vivas:
            if c in vs[i] and vs[i][c] is not vs[i + 1][c]:
                e = t.edges.get((vs[i][c], vs[i + 1][c]))
                if e:
                    e.smooth = False


def petala(no, luz, k, pele):
    """A casca da pétala `k` em `no` (a pele) e, em `luz`, a língua e o lado de dentro (o que acende no cofre lido)."""
    ts = _linhas()
    linhas, i_r = [], 0
    for t in ts:
        pts, i_r = _secao(k, t)
        linhas.append(pts)
    n = len(linhas[0])
    i_t0, i_t1, i_i0 = i_r + 1, i_r + 2, i_r + 3
    i_ie = i_i0 + COLUNAS_DENTRO
    i_m, i_m2 = i_ie + 1, i_ie + 2
    assert i_m2 == n - 1
    topo_fora, topo_dentro = V((0.0, Y0 + H, 0.0)), V((0.0, Y0 + H - 0.1, 0.0))

    def apice(c):
        return topo_fora if c <= i_r else topo_dentro
    t = bmesh.new()
    fora = [(c, c + 1) for c in range(i_r)] + [(i_r, i_t0), (i_m, i_m2), (i_m2, 0)]
    _faixas(t, linhas, fora, apice, vivas=(0, i_r, i_m2))
    O.anexar(no, t, pele, NADA)
    t = bmesh.new()
    dentro = [(i_t0, i_t1), (i_t1, i_i0)] + [(c, c + 1) for c in range(i_i0, i_ie)] + [(i_ie, i_m)]
    _faixas(t, linhas, dentro, apice)
    O.anexar(luz, t, CIANO, LUZ_FN, smooth=False)


# ---------------------------------------------------------------- a crosta


def _placas(sem):
    """As placas de crosta de cada pétala: [(k, f, t, raio em m, grossura, semente)], sem se tocarem: uma ou duas
    grandes no pé, que o piso corta, as médias acima e uns cacos até quase a metade da altura."""
    rng = random.Random(sem)
    out = []
    for k in range(N):
        feitas = []
        pedidos = [(0.03, 0.13, 1.0, 1.5)] * rng.choice((1, 2, 2)) + [(0.13, 0.3, 0.55, 0.95)] * rng.choice((1, 2))
        pedidos += [(0.24, 0.45, 0.24, 0.45)] * rng.choice((1, 2, 3))
        for t0, t1, r0, r1 in pedidos:
            for _ in range(60):
                t, f, raio = rng.uniform(t0, t1), rng.uniform(0.14, 0.86), rng.uniform(r0, r1)
                c = sup(k, f, t)
                if any((c - c2).length < (raio + r2) * 0.9 + 0.08 for c2, r2 in feitas):
                    continue
                feitas.append((c, raio))
                out.append((k, f, t, raio, rng.uniform(0.17, 0.3) * (0.55 + 0.45 * min(1.0, raio)),
                            rng.randint(0, 9999)))
                break
    return out


def placa(no, k, f, t, raio, grossa, sem, pele):
    """Uma placa de crosta grudada na pétala: o contorno em quinas (a crosta partiu), o topo quase chato e a beira
    quebrada a pique; cortada reta na emenda (partiu por ela) e no piso."""
    rng = random.Random(sem)
    lados = rng.choice((5, 6, 6, 7))
    arco = w(t) * PASSO
    fase = rng.uniform(0.0, math.tau)
    quinas = []
    for i in range(lados):
        a = fase + (i + rng.uniform(-0.28, 0.28)) * math.tau / lados
        r = raio * rng.uniform(0.72, 1.2)
        quinas.append((math.cos(a) * r, math.sin(a) * r))
    borda = []  # (três pontos por lado: a quina e dois no meio, quase retos)
    for i in range(lados):
        (x0, y0), (x1, y1) = quinas[i], quinas[(i + 1) % lados]
        for u in (0.0, 0.34, 0.67):
            j = 0.0 if u == 0.0 else rng.uniform(-0.05, 0.05) * raio
            borda.append((x0 + (x1 - x0) * u + j, y0 + (y1 - y0) * u + j))
    n = len(borda)

    def ponto(frac, i, fora):
        ff = max(0.03, min(0.97, f + borda[i][0] * frac / arco))
        tt = max(0.0, t + borda[i][1] * frac / H)
        return sup(k, ff, tt, fora)
    bm = bmesh.new()
    meio = bm.verts.new(sup(k, f, max(0.0, t), grossa))
    aneis = [[bm.verts.new(ponto(frac, i, grossa * g * rng.uniform(0.82, 1.12))) for i in range(n)]
             for frac, g in ((0.4, 1.0), (0.72, 0.92), (0.93, 0.74))]
    aneis.append([bm.verts.new(ponto(1.0, i, -0.05)) for i in range(n)])
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((meio, aneis[0][i], aneis[0][j]))
        for q in range(len(aneis) - 1):
            bm.faces.new((aneis[q][i], aneis[q + 1][i], aneis[q + 1][j], aneis[q][j]))
        bm.edges.get((aneis[-2][i], aneis[-2][j])).smooth = False  # a quina da beira quebrada
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    if sum(fc.normal.dot(V((meio.co.x, 0.0, meio.co.z))) for fc in meio.link_faces) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    O.anexar(no, bm, pele, NADA)


# ---------------------------------------------------------------- o piso, o núcleo e o corpo sólido


def _disco(raios, segs, y_de=None):
    """Um disco em anéis: `raios` = [(raio, y)]; com o vértice do meio na altura do primeiro anel."""
    bm = bmesh.new()
    meio = bm.verts.new((0.0, raios[0][1] if y_de is None else y_de, 0.0))
    aneis = [[bm.verts.new((math.sin(i * math.tau / segs) * r, y, math.cos(i * math.tau / segs) * r))
              for i in range(segs)] for r, y in raios]
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new((meio, aneis[0][i], aneis[0][j]))
        for q in range(len(aneis) - 1):
            bm.faces.new((aneis[q][i], aneis[q + 1][i], aneis[q + 1][j], aneis[q][j]))
    bm.normal_update()
    return bm, aneis


def piso(no, pele):
    """O piso polido: a face de cima em anéis (a máscara do chão que o cobriu e a linha clara pedem os vértices), a
    quina chanfrada e a saia."""
    raios = [(r, Y0) for r in (3.2, 3.5, 3.8, 4.2, 4.7, 5.2, 5.7, 6.15, LINHA[0] - 0.02, LINHA[0], LINHA[1],
                               LINHA[1] + 0.02, PISO_R - 0.1)]
    raios += [(PISO_R, Y0 - 0.1), (PISO_R, -SAIA)]
    bm, aneis = _disco(raios, 72)
    for q in (len(raios) - 3, len(raios) - 2):  # a quina de cima e a de baixo do chanfro, vivas
        for i in range(72):
            bm.edges.get((aneis[q][i], aneis[q][(i + 1) % 72])).smooth = False
    O.anexar(no, bm, pele, NADA)


def luz_piso(no, coberto):
    """A linha da beira em luz, um nada acima da clara; some onde o chão cobriu (`coberto(x, z)` acima de 0,4)."""
    segs = 144
    bm = bmesh.new()
    for i in range(segs):
        a0, a1 = i * math.tau / segs, (i + 1) * math.tau / segs
        am = (a0 + a1) / 2.0
        rmeio = (LINHA[0] + LINHA[1]) / 2.0
        if coberto(math.sin(am) * rmeio, math.cos(am) * rmeio) > 0.4:
            continue
        q = [bm.verts.new((math.sin(a) * r, Y0 + 0.006, math.cos(a) * r))
             for a, r in ((a0, LINHA[0]), (a0, LINHA[1]), (a1, LINHA[1]), (a1, LINHA[0]))]
        bm.faces.new(q)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    O.anexar(no, bm, CIANO_PISO, LUZ_FN, smooth=False)


def nucleo(no):
    """O miolo: a haste fina e a coluna de discos claros, o arquivo, do pé até perto da ponta."""
    O.tubo(no, [V((0.0, Y0, 0.0)), V((0.0, Y0 + H * 0.93, 0.0))], [0.06, 0.03], CIANO, LUZ_FN, lados=6)
    n = 15
    for i in range(n):
        t = 0.07 + 0.8 * i / (n - 1)
        r = 0.3 * (w(t) - esp(t) - 0.1) * (0.82 + 0.18 * math.sin(i * 2.4 + 0.6))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=14, radius1=r, radius2=r, depth=0.05,
                              matrix=Matrix.Translation((0.0, Y0 + H * t, 0.0)) @ Matrix.Rotation(R(90.0), 4, "X"))
        O.anexar(no, bm, CLARO, CLARO_FN, smooth=False)


def corpo_solido(no):
    """O corpo sólido, só ele: o botão fechado em 16 lados e o piso com a saia."""
    ts = (0.0, 0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.96)
    aneis = [[P(i * math.tau / 16, w(t) + 0.04, t) for i in range(16)] for t in ts]
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in anel] for anel in aneis]
    topo = bm.verts.new((0.0, Y0 + H, 0.0))
    for i in range(16):
        j = (i + 1) % 16
        for q in range(len(vs) - 1):
            bm.faces.new((vs[q][i], vs[q][j], vs[q + 1][j], vs[q + 1][i]))
        bm.faces.new((vs[-1][i], vs[-1][j], topo))
    O.anexar(no, bm, "pecas", NADA)
    bm, _ = _disco([(PISO_R - 0.1, Y0), (PISO_R, Y0 - 0.1), (PISO_R, -SAIA)], 24)
    O.anexar(no, bm, "pecas", NADA)


# ---------------------------------------------------------------- o bioma: o chão que cobriu o piso

MONTES = {
    # (o ângulo a partir do vento em graus, a distância do meio, o raio para o meio, o raio de lado, a altura, o pé)
    "deserto": ((0.0, 4.7, 2.6, 3.6, 1.25, 0.1), (28.0, 7.4, 2.8, 4.6, 0.8, 0.0), (-75.0, 7.0, 2.0, 3.0, 0.6, 0.0),
                (165.0, 6.8, 1.6, 2.6, 0.5, 0.0)),
    "gelo": ((0.0, 4.6, 2.2, 3.2, 0.9, 0.1), (35.0, 7.2, 2.6, 4.0, 0.8, 0.0), (-80.0, 6.9, 2.0, 2.8, 0.65, 0.0),
             (150.0, 7.0, 1.8, 2.6, 0.55, 0.0), (-150.0, 5.2, 1.4, 1.8, 0.5, 0.1)),
    "floresta": ((10.0, 7.2, 2.4, 3.8, 0.55, 0.0), (-95.0, 7.0, 2.0, 3.0, 0.5, 0.0), (140.0, 7.1, 1.8, 2.8, 0.45, 0.0)),
    "alagado": ((0.0, 7.0, 2.6, 4.2, 0.5, 0.0), (70.0, 7.3, 2.2, 3.4, 0.45, 0.0), (-110.0, 6.9, 2.4, 3.2, 0.5, 0.0),
                (170.0, 7.2, 2.0, 3.0, 0.42, 0.0)),
}


def _montes(bioma):
    """Os montes do bioma na folha: [(x, z, o raio para o meio, o de lado, a altura, o pé, o rumo em graus)]."""
    out = []
    for da, d, rr, rl_, h, pe in MONTES[bioma]:
        a = VENTO[bioma] + R(da)
        out.append((math.sin(a) * d, math.cos(a) * d, rr, rl_, h, pe, math.degrees(a) - 90.0))
    return out


def coberto_fn(bioma):
    """O quanto o chão do bioma cobre o piso em (x, z) da folha, de 0 a 1: mais na beira, do lado do vento, em volta
    dos montes e no pé da flor."""
    vx, vz = math.sin(VENTO[bioma]), math.cos(VENTO[bioma])
    montes = _montes(bioma)
    sem = V((BIOMAS.index(bioma) * 7.3, 0.0, 3.1))

    def fn(x, z):
        rr = math.hypot(x, z)
        n = noise.fractal(V((x * 0.22, 0.0, z * 0.22)) + sem, 0.6, 2.0, 3)
        c = 0.6 * O.suave(4.4, 7.0, rr) + 0.45 * n + 0.22 * (x * vx + z * vz) / PISO_R - 0.5 + COBRE[bioma]
        c += 0.35 * (1.0 - O.suave(3.5, 4.7, rr)) * (0.6 + noise.noise(V((x * 0.5, 4.0, z * 0.5)) + sem))
        for mx, mz, r1, r2, h, pe, _ in montes:
            d = math.hypot(x - mx, z - mz) / max(r1, r2)
            c = max(c, 0.9 * (1.0 - O.suave(0.55, 1.25, d)))
        return O.suave(0.0, 0.28, c)
    return fn


def masc_cofre(bioma):
    """A máscara da pele do cofre. R: o corpo escuro (0), o perolado em faixas pela pétala (até 0,2), o piso (0,1) e
    a linha clara da beira (1). G: a geada (o gelo), o limo (o alagado), a terra (a floresta). A: o chão que cobriu o
    piso e subiu no pé da flor (a areia, a neve, o musgo, a lama)."""
    coberto = coberto_fn(bioma)
    vento = VENTO[bioma]
    sobe0, sobe1 = SOBE[bioma]
    sem = V((BIOMAS.index(bioma) * 3.7, 1.0, 5.0))

    def fn(co, nr):
        x, y, z = co.x, co.y, -co.z  # (na folha)
        rr = math.hypot(x, z)
        h = y - Y0
        a = math.atan2(x, z)
        if h < 0.01 and (nr.y > 0.5 or rr > R0 + 0.6):  # o piso
            cima = nr.y > 0.5 and rr < PISO_R - 0.05
            r = 1.0 if (cima and LINHA[0] - 0.005 <= rr <= LINHA[1] + 0.005) else (0.1 if cima else 0.18)
            pe = coberto(x, z) if cima else 1.0 - O.suave(-0.9, -0.05, h)
            g = 0.0
            n = noise.fractal(V((x * 0.35, 2.0, z * 0.35)) + sem, 0.6, 2.0, 3)
            if bioma == "gelo":
                g = 0.7 * O.suave(-0.15, 0.3, n)
            elif bioma == "alagado":
                g = 0.75 * O.suave(-0.2, 0.25, n + 0.5 * O.suave(5.0, 7.0, rr))
            elif bioma == "floresta":
                g = 0.6 * O.suave(-0.1, 0.3, n + 0.4 * O.suave(4.5, 7.0, rr))
            return (r, g if cima else 0.0, pe)
        t = max(0.0, min(1.0, h / H))
        u = (a - TORCE * t) * 2.6
        faixa = noise.noise(V((math.cos(u) * 1.6, math.sin(u) * 1.6, h * 0.16)) + sem)
        r = 0.03 + 0.17 * O.suave(-0.35, 0.45, faixa)
        lado = 0.5 + 0.5 * math.cos(a - vento)  # 1 do lado do vento
        n = noise.fractal(V((x * 0.5, h * 0.35, z * 0.5)) + sem, 0.6, 2.0, 3)
        alto = sobe0 + (sobe1 - sobe0) * lado ** 2
        if bioma == "floresta":  # o musgo sobe em línguas
            lingua = O.suave(-0.15, 0.45, noise.noise(V((math.cos(a) * 2.2, math.sin(a) * 2.2, h * 0.1)) + sem))
            alto += 3.6 * lingua
        pe = 1.0 - O.suave(alto * 0.45, alto, h + 0.35 * alto * n)
        pe = max(pe, coberto(x, z) * (1.0 - O.suave(0.0, 0.5, h)))  # (encostado nos montes)
        g = 0.0
        if bioma == "gelo":
            g = 0.75 * O.suave(-0.2, 0.35, n + 0.3 * lado) * (1.0 - O.suave(2.0, 6.5, h))
        elif bioma == "alagado":
            g = 0.9 * (1.0 - O.suave(0.5, 2.1, h + 0.7 * n))
        elif bioma == "floresta":
            g = 0.5 * (1.0 - O.suave(0.3, 1.6, h + 0.5 * n))
        return (r, g, min(1.0, pe))
    return fn


def montes(no, bioma):
    for i, (x, z, r1, r2, h, pe, rumo) in enumerate(_montes(bioma)):
        O.monte(no, (x, pe, z), r1, r2, h, TERRA[bioma], NADA, rumo=rumo, crista=0.12, aneis_n=8, lados=24,
                ruido=0.1, sem=40 + i, saia=0.3)


def raiz(no, a0, sem, de=9.6, ate=4.6, grossa=0.2):
    """Uma raiz que vem de fora, sobe a beira do piso e anda por cima dele até perto da flor."""
    rng = random.Random(sem)
    pts, a = [], a0
    n = 9
    for i in range(n):
        f = i / (n - 1)
        r = de + (ate - de) * f
        a += rng.uniform(-0.09, 0.09)
        y = -0.35 if r > PISO_R + 1.6 else (Y0 + 0.06 if r < PISO_R - 0.1 else 0.12)
        pts.append(V((math.sin(a) * r, y + 0.05 * math.sin(i * 1.7 + sem), math.cos(a) * r)))
    O.tubo(no, O.catmull(pts, 14), lambda u: grossa * (1.0 - 0.8 * u) + 0.03, RAIZ_F, NADA, lados=7,
           secao=(0.75, 1.0), cima=(0.0, 1.0, 0.0), ponta=True, ruido=0.02, ruido_escala=2.0, sem=sem)
    return pts


def cipo(no, k, sem, f0, t_ate):
    """O cipó que sobe pela pétala `k`, sem sair dela, com as folhas."""
    rng = random.Random(sem)
    folha = O.cor_fn(MA.Fl["folha"], 0.7, gasto=MA.Fl["musgo"], gasto_escala=1.5, sem=sem)
    caule = O.cor_fn(MA.Fl["musgo"], 0.8, gasto=MA.Fl["tronco2"], gasto_escala=0.8, sem=sem)
    pts, f, t = [], f0, 0.0
    vira = rng.choice((-1.0, 1.0)) * rng.uniform(0.01, 0.03)
    while t < t_ate:
        pts.append(sup(k, f, t, 0.06))
        t += 0.04
        f = max(0.12, min(0.88, f + vira + rng.uniform(-0.035, 0.035)))
    curva = O.catmull(pts, 22)
    O.tubo(no, curva, lambda u: 0.075 * (1.0 - 0.6 * u), "pecas", caule, lados=5, sem=sem, ponta=True)
    for i in range(2, len(curva) - 1, 3):
        p = curva[i]
        tg = (curva[i + 1] - curva[i - 1]).normalized()
        fora = V((p.x, 0.0, p.z)).normalized()
        lado = tg.cross(fora).normalized() * (1.0 if (i // 3) % 2 else -1.0)
        O.lamina(no, p + fora * 0.03, p + fora * 0.22 + lado * 0.46 - V((0.0, 0.14, 0.0)), 0.27, 0.035, "pecas", folha,
                 lados=4, sem=sem + i)


def bioma_pecas(m, bioma, mo, bi):
    """O que o bioma pôs em volta: os montes do chão dele em `mo` e o resto em `bi` (parados, ficam no piso)."""
    montes(mo, bioma)
    rng = random.Random(900 + BIOMAS.index(bioma))
    if bioma == "gelo":  # as lajes de gelo encostadas no pé da flor e caídas na beira
        for i in range(7):
            a = VENTO[bioma] + rng.uniform(-2.4, 2.4)
            r = rng.uniform(3.9, 4.5)
            O.laje(bi, (math.sin(a) * r, Y0 + rng.uniform(0.3, 0.55), math.cos(a) * r), rng.uniform(0.6, 1.1),
                   rng.uniform(0.14, 0.24), GELO, NADA, lados=6, sem=910 + i,
                   rot=gira(ry=math.degrees(a)) @ gira(rx=-rng.uniform(52.0, 74.0), rz=rng.uniform(-18.0, 18.0)))
        for i in range(6):
            a = rng.uniform(0.0, math.tau)
            r = rng.uniform(5.2, 7.6)
            O.laje(bi, (math.sin(a) * r, (Y0 if r < PISO_R else 0.0) + 0.1, math.cos(a) * r), rng.uniform(0.45, 0.9),
                   rng.uniform(0.12, 0.2), GELO, NADA, lados=6, sem=930 + i,
                   rot=gira(ry=rng.uniform(0.0, 360.0), rx=rng.uniform(-14.0, 14.0), rz=rng.uniform(-10.0, 10.0)))
    elif bioma == "floresta":  # as raízes por cima do piso
        for i, (a, ate, g) in enumerate(((0.3, 4.4, 0.22), (1.5, 5.2, 0.17), (2.9, 4.2, 0.24), (4.3, 5.0, 0.19),
                                         (5.4, 4.6, 0.2))):
            pts = raiz(bi, a, 950 + i, ate=ate, grossa=g)
            q = pts[5]  # o galho que sai do meio dela
            a2 = math.atan2(q.x, q.z) + (0.5 if i % 2 else -0.5)
            fim = V((math.sin(a2) * (q.length - 1.6), Y0 + 0.05, math.cos(a2) * (q.length - 1.6)))
            O.tubo(bi, O.catmull([q, q.lerp(fim, 0.5) + V((0.0, 0.04, 0.0)), fim], 8), lambda u: g * 0.4 * (1.0 - 0.8 * u)
                   + 0.02, RAIZ_F, NADA, lados=6, secao=(0.75, 1.0), cima=(0.0, 1.0, 0.0), ponta=True, sem=970 + i)
    elif bioma == "alagado":  # os juncos na beira, na lama
        for i in range(6):
            a = rng.uniform(0.0, math.tau)
            r = rng.uniform(6.9, 8.6)
            B.juncos(bi, (math.sin(a) * r, 0.25 if r < PISO_R + 0.4 else 0.05, math.cos(a) * r), 6, 0.6,
                     rng.uniform(1.3, 2.0), 980 + i * 9, pendao=(i % 2 == 0))


# ---------------------------------------------------------------- o modelo


def modelo(bioma):
    """O cofre do bioma como um `Marco` do kit, com as partes de cada nó do jogo; `m.nos`: parte -> o vazio dela."""
    pele, rocha = PELE[bioma], ROCHA[bioma]
    m = KA.Marco()
    m.mascara[pele] = masc_cofre(bioma)
    m.mascara[rocha] = AA._masc_arenito if bioma == "deserto" else C.masc_rocha
    m.mascara[TERRA[bioma]] = Q.MASCARAS[TERRA[bioma]]
    m.mascara[GELO] = MA._masc_gelo
    m.mascara[RAIZ_F] = B.masc_tronco
    m.nos = {}  # o nome da parte -> o nome do vazio de que ela pende
    m.vazios = {"Nucleo": V((0.0, Y0, 0.0)), "LuzPiso": V((0.0, 0.0, 0.0))}
    placas = _placas(5 + BIOMAS.index(bioma))
    for k in range(N):
        casca = m.parte("Petala%d" % k, subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
        luz = m.parte("LuzEmenda%d" % k, subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
        crosta = m.parte("Crosta%d" % k, subdiv=0, ruido=0.03, desbaste=1.0, solido=False)
        petala(casca, luz, k, pele)
        for kk, f, t, raio, grossa, sem in placas:
            if kk == k:
                placa(crosta, k, f, t, raio, grossa, sem, rocha)
        m.vazios["Petala%d" % k] = dobradica(k)
        for parte in ("Petala%d", "LuzEmenda%d", "Crosta%d"):
            m.nos[parte % k] = "Petala%d" % k
        if bioma == "floresta" and k in (0, 2, 3):
            cp = m.parte("Cipo%d" % k, subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
            cipo(cp, k, 300 + k, (0.3, 0.0, 0.62, 0.45)[k], (0.52, 0.0, 0.4, 0.6)[k])
            if k == 3:
                cipo(cp, k, 340, 0.75, 0.3)
            m.nos["Cipo%d" % k] = "Petala%d" % k
    p = m.parte("Piso", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    piso(p, pele)
    lp = m.parte("LuzPiso", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    luz_piso(lp, coberto_fn(bioma))
    m.nos["LuzPiso"] = "LuzPiso"
    nu = m.parte("Nucleo", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    nucleo(nu)
    m.nos["Nucleo"] = "Nucleo"
    mo = m.parte("Montes", subdiv=0, ruido=0.0, desbaste=1.0, solido=True)
    bi = m.parte("Bioma", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    bioma_pecas(m, bioma, mo, bi)
    corpo_solido(m.parte("SoColisaoCofre", subdiv=0, ruido=0.0, desbaste=1.0, solido=True))
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((9.3, 0.0, 2.0)), 200.0)
    m.tam, m.alto, m.ra = PISO_R + 2.0, ALTO, RA
    m.alvo, m.col_alvo = 20000, 5000
    return m


def _jogo(p):
    """Um ponto da folha (a frente em +z) no jogo (a frente em -Z)."""
    return V((p.x, p.y, -p.z))


def _escurecer_emendas(densas):
    """O fundo do sulco e as paredes das emendas mais escuros (o B da máscara, a oclusão): a emenda calada é um risco
    escuro, e aberta a parede não rouba a luz da língua."""
    for nome, t in densas:
        if not nome.startswith("Petala"):
            continue
        lay = t.verts.layers.float_color[O.COL]
        for v in t.verts:
            tt = (v.co.y - Y0) / H
            if 0.0 <= tt < 1.0 and math.hypot(v.co.x, v.co.z) < w(tt) - 0.4 * min(SULCO[1], 0.22 * esp(tt)):
                c = v[lay]
                v[lay] = (c[0], c[1], c[2] * 0.3, c[3])


def objetos(m, mats, com_colisao=True):
    """As partes do cofre como objetos do Blender, com os vazios (`m.vazios`) e as malhas pendendo deles (`m.nos`).
    Devolve {nome: objeto} (as malhas em `<parte>_alto`)."""
    densas, col = KA.preparar(m, True)
    _escurecer_emendas(densas)
    sc = bpy.context.scene
    obs = {}
    for nome, pos in m.vazios.items():
        ob = bpy.data.objects.new(nome, None)
        ob.empty_display_size = 0.3
        ob.location = K.G2B @ _jogo(pos)
        sc.collection.objects.link(ob)
        obs[nome] = ob
    todas = densas + ([("Colisao", col)] if com_colisao else [])
    for nome, t in todas:
        pai = m.nos.get(nome)
        if pai:
            bmesh.ops.translate(t, vec=-_jogo(m.vazios[pai]), verts=t.verts)
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        if nome == "Colisao":
            for f in t.faces:
                f.material_index = K.M_IDX["pecas"]
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)
        t.free()
        for mt in mats:
            me.materials.append(mt)
        ob = bpy.data.objects.new(nome if nome == "Colisao" else nome + "_alto", me)
        sc.collection.objects.link(ob)
        if pai:
            ob.parent = obs[pai]
        obs[ob.name] = ob
    if not com_colisao and col is not None:
        col.free()
    return obs


def abrir(obs, graus):
    """Abre as pétalas como o jogo (`LugaresVisual.abrir_cofre`): cada uma gira `graus` em volta do eixo deitado que
    passa na dobradiça (cima × a direção do meio até ela)."""
    for k in range(N):
        ob = obs["Petala%d" % k]
        g = K.G2B.inverted() @ ob.location
        eixo = K.G2B @ V((0.0, 1.0, 0.0)).cross(V((g.x, 0.0, g.z)).normalized())
        ob.rotation_mode = "AXIS_ANGLE"
        ob.rotation_axis_angle = (R(graus), eixo.x, eixo.y, eixo.z)


# ---------------------------------------------------------------- o jogo


def exportar(bioma):
    K.limpar_cena()
    m = modelo(bioma)
    mats = []
    for nome in K.MATS:
        mt = bpy.data.materials.new(nome)
        if nome in K.EMISSAO:
            mt.use_nodes = True
            p = mt.node_tree.nodes["Principled BSDF"]
            p.inputs["Emission Color"].default_value = (*K.EMISSAO[nome], 1.0)
            p.inputs["Emission Strength"].default_value = 1.0
        mats.append(mt)
    obs = objetos(m, mats)
    caminho = os.path.join(RAIZ, "assets", "lugares", bioma, "cofre_alto.glb")
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs.values():
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs["Colisao"]
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=False,
                              export_yup=True, export_image_format="NONE", export_vertex_color="NAME",
                              export_vertex_color_name="Col")
    total = 0
    for nome, ob in obs.items():
        if ob.type == "MESH":
            n = len(ob.data.polygons)
            total += 0 if nome == "Colisao" else n
            usados = sorted({K.MATS[p.material_index] for p in ob.data.polygons})
            print("  %s: %d triângulos (%s)%s" % (nome, n, ", ".join(usados),
                                                  " em " + ob.parent.name if ob.parent else ""))
    print("OK %s: %d triângulos à vista, %.0f KB" % (os.path.relpath(caminho, RAIZ), total,
                                                     os.path.getsize(caminho) / 1024.0))
    return total


def jogo(biomas):
    med = json.load(open(MEDIDAS)) if os.path.exists(MEDIDAS) else {}
    for bioma in biomas:
        exportar(bioma)
        med["%s/cofre" % bioma] = {"c": [0.0, 0.0], "ra": RA, "rn": RN, "alto": ALTO, "caminho": "cofre B",
                                   "manter": []}
    with open(MEDIDAS, "w") as f:
        json.dump(dict(sorted(med.items())), f, indent=1, ensure_ascii=False)
        f.write("\n")
    KA.gravar_peles()
    KA.copiar_texturas([PELE[b] for b in biomas])


# ---------------------------------------------------------------- conferir a abertura


def confere():
    """Abre as pétalas de grau em grau: a fresta entre as cascas de fora no meio da altura (menos a aba, o que se vê
    através) e se a casca de uma pétala atravessa a da vizinha."""
    K.limpar_cena()
    m = modelo("deserto")
    mats = [bpy.data.materials.new(n) for n in K.MATS]
    obs = objetos(m, mats, com_colisao=False)
    for graus in (0.0, 0.1, 0.25, 0.5, 1.0, 2.0, 3.0, ABRE, 4.0, 5.0):
        abrir(obs, graus)
        bpy.context.view_layer.update()
        arvores = []
        for k in range(N):
            vs, ps = [], []
            for nome in ("Petala%d_alto" % k, "LuzEmenda%d_alto" % k):
                ob = obs[nome]
                off = len(vs)
                vs += [ob.matrix_world @ v.co for v in ob.data.vertices]
                piso_z = Y0 - ob.parent.location.z - 1e-4  # (a altura do piso na malha, que pende da dobradiça)
                ps += [[off + i for i in p.vertices] for p in ob.data.polygons
                       if all(ob.data.vertices[i].co.z >= piso_z for i in p.vertices)]  # (só o que fica fora do piso)
            arvores.append((BVHTree.FromPolygons(vs, ps, epsilon=0.0), vs, ps))
        cruza, alturas = 0, []
        for k in range(N):
            (a0, vs0, ps0), (a1, _, _) = arvores[k], arvores[(k + 1) % N]
            pares = a0.overlap(a1)
            cruza += len(pares)
            alturas += [sum(vs0[i].z for i in ps0[f]) / len(ps0[f]) - Y0 for f, _ in pares]  # (no Blender, z é a altura)
        if alturas:
            print("   as faces que se cruzam vão de %.2f a %.2f m acima do piso" % (min(alturas), max(alturas)))
        # a fresta no meio da altura: da beira de mais da casca de fora da pétala 0 à de menos da pétala 1
        ob0, ob1 = obs["Petala0"], obs["Petala1"]
        linha = []
        for t in (0.1, 0.25, 0.5, 0.75, 0.95):
            a = emenda(1, t)
            p = K.G2B @ _jogo(P(a, w(t), t))
            q0 = _gira_em(ob0, p)
            q1 = _gira_em(ob1, p)
            linha.append("%.2f: %.3f" % (t, (q0 - q1).length))
        print("CONFERE %.2f°: %d pares de faces se cruzando; a fresta de fora por altura: %s" % (
            graus, cruza, ", ".join(linha)))


def _gira_em(ob, p):
    """O ponto `p` (do Blender, na pose fechada) levado pela pétala `ob` na pose de agora."""
    fechada = Matrix.Translation(ob.location)
    return ob.matrix_world @ fechada.inverted() @ p


# ---------------------------------------------------------------- as fotos e a folha

VISTAS = {  # nome -> (de, para, a lente), no jogo (a frente em -Z)
    "frente": ((0.0, 2.4, -25.0), (0.0, 3.9, 0.0), 35.0),
    "lado": ((25.0, 2.4, 0.0), (0.0, 3.9, 0.0), 35.0),
    "costas": ((0.0, 2.4, 25.0), (0.0, 3.9, 0.0), 35.0),
    "cima": ((0.0, 27.0, -0.01), (0.0, 0.0, 0.0), 35.0),
    "heroi": ((-13.0, 6.5, -18.5), (0.0, 3.3, 0.0), 35.0),
}
ROTULOS = {"frente": "de frente", "lado": "de lado", "costas": "de costas", "cima": "de cima"}
BRILHO = 6.0  # a força das luzes na folha, no cofre lido


def cena(bioma):
    """A cena do Cycles do bioma com o cofre, fechado. Devolve a cena, os objetos e as luzes do cofre lido."""
    m = modelo(bioma)
    amb = KA.AMBIENTES[bioma]
    sc = KA._cena_base(amb)
    sc.render.resolution_x, sc.render.resolution_y = 960, 540
    sc.cycles.samples = 48
    KA._chao(amb)
    mats = [None] * len(K.MATS)
    obs = objetos(m, mats, com_colisao=False)
    usados = {p.material_index for ob in obs.values() if ob.type == "MESH" for p in ob.data.polygons}
    feitos = {}
    for i in usados:
        nome = K.MATS[i]
        feitos[i] = KA.material_pele(nome, amb["chao_cor"]) if KA._ehpele(nome) else KA.material_vertices(nome, BRILHO)
    for ob in obs.values():
        if ob.type == "MESH":
            for i, mt in feitos.items():
                ob.data.materials[i] = mt
    sp, rumo = m.sonda
    KA._sonda(sp, rumo)
    lz = bpy.data.lights.new("cofre", "POINT")
    lz.energy = 0.0
    lz.color = (0.37, 0.94, 0.85)
    lz.shadow_soft_size = 0.6
    luz = bpy.data.objects.new("cofre", lz)
    luz.location = K.G2B @ V((0.0, 3.5, 0.0))
    sc.collection.objects.link(luz)
    return sc, obs, lz


def estado(obs, lz, lido):
    """Calado: fechado, os `Luz*` escondidos. Lido: aberto `ABRE` graus, os `Luz*` à vista e a luz de dentro."""
    abrir(obs, ABRE if lido else 0.0)
    for nome, ob in obs.items():
        if nome.startswith("Luz"):
            ob.hide_render = not lido
    lz.energy = 2500.0 if lido else 0.0


def fotos(biomas):
    os.makedirs(SAIDA, exist_ok=True)
    for bioma in biomas:
        sc, obs, lz = cena(bioma)
        vistas = [(v, lido) for lido in (False, True) for v in ROTULOS] if bioma == "deserto" else []
        vistas += [("heroi", False), ("heroi", True)]
        for vista, lido in vistas:
            estado(obs, lz, lido)
            de, para, lente = VISTAS[vista]
            KA._camera(sc, de, para, lente)
            sc.render.filepath = os.path.join(SAIDA, "%s_%s_%s.png" % (bioma, vista, "lido" if lido else "calado"))
            bpy.ops.render.render(write_still=True)
            print("FOTO", sc.render.filepath)


def folha():
    """A folha: o desenho 2D escolhido (o cartão B de `tools/rascunhos_cofre.py`) ao lado das vistas do Blender,
    calado e lido, e os quatro biomas."""
    from rascunhos_hud import foto
    L, A = 470, 264

    def img(nome, rot, larg=L, alt=A):
        return ("<div style='position:relative'><img src='file://%s/%s.png' style='width:%dpx;height:%dpx;"
                "display:block;border-radius:4px'><div style='position:absolute;left:8px;bottom:6px;font-size:13px;"
                "color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>" % (SAIDA, nome, larg, alt, rot))
    h = ["<html><head><meta charset='utf-8'></head><body style='margin:0;background:#15181d;"
         "font:15px -apple-system,Helvetica,sans-serif;color:#d8dde4'>",
         "<div style='padding:16px 20px 2px;font-size:23px'>O cofre do povo antigo · a flor fechada em alta "
         "<span style='font-size:14px;color:#8b96a3'>(o desenho escolhido e o modelo do jogo no Cycles, com as "
         "texturas CC0 do kit; a sonda dá a escala)</span></div>",
         "<div style='padding:10px 20px 0;color:#dd7631;font-size:18px'>A folha 2D · o caminho B</div>",
         "<div style='display:flex;gap:12px;padding:6px 20px'>%s%s%s</div>" % (RC.flor_lado(False), RC.flor_lado(True),
                                                                             RC.flor_cima())]
    for lido, nome, txt in ((False, "Calado", "como se acha: as emendas escuras, a linha da beira apagada"),
                            (True, "Lido", "as pétalas %s° para fora: a aba sai de cima da língua de luz, a fresta "
                             "mostra o miolo, a linha da beira acende" % str(ABRE).replace(".", ","))):
        h.append("<div style='padding:10px 20px 0'><b style='font-size:18px;color:#dd7631'>%s</b> <span "
                 "style='color:#8b96a3'>— %s (deserto)</span></div><div style='display:flex;gap:6px;padding:6px 20px'>"
                 % (nome, txt))
        for v, rot in ROTULOS.items():
            h.append(img("deserto_%s_%s" % (v, "lido" if lido else "calado"), rot))
        h.append("</div>")
    h.append("<div style='padding:10px 20px 0'><b style='font-size:18px;color:#dd7631'>Os quatro biomas</b> <span "
             "style='color:#8b96a3'>— calado em cima, lido embaixo</span></div>")
    nomes = {"deserto": "deserto · a areia no piso e subindo no pé", "gelo": "gelo · a neve, a geada e as lajes",
             "floresta": "floresta · o musgo, os cipós e as raízes", "alagado": "alagado · a lama, o limo e os juncos"}
    for est in ("calado", "lido"):
        h.append("<div style='display:flex;gap:6px;padding:6px 20px'>")
        for b in BIOMAS:
            h.append(img("%s_heroi_%s" % (b, est), nomes[b]))
        h.append("</div>")
    h.append("</body></html>")
    base = os.path.join(SAIDA, "folha_cofre_alta")
    with open(base + ".html", "w") as f:
        f.write("".join(h))
    foto(base + ".html", base + ".png", 4 * L + 58, 56 + 30 + RC.PH + 14 + 4 * (A + 12) + 3 * 34 + 20)
    os.remove(base + ".html")
    print("FOLHA", base + ".png")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    biomas = [a for a in args[1:] if a in BIOMAS] or list(BIOMAS)
    if args and args[0] == "jogo":
        jogo(biomas)
    elif args and args[0] == "fotos":
        fotos(biomas)
    elif args and args[0] == "confere":
        confere()
    elif args and args[0] == "folha":
        folha()
    else:
        print(__doc__)


if __name__ == "__main__":
    main()
