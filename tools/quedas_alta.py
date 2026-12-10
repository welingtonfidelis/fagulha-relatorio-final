#!/usr/bin/env python3
"""A queda em alta (relatório §243): o chão em volta das sondas de antes que caíram (os destroços do `Destrocos`) e o
da nave de quem veio antes, pelo kit dos marcos em alta (tools/kit_alta.py). Ele deixou a escolha comigo (2026-12-10).

- os destroços: a sonda tombada veio raspando de trás (o sulco queimado, a terra levantada dos dois lados e as lajes
  do chão quebradas), empurrou um monte na frente e largou pedaços pelo caminho (as chapas tortas, uma pata
  arrancada, os tubos). Duas variações por bioma, `assets/destrocos/<bioma>_<v>.glb`, no rumo da sonda (a frente em
  -Z do jogo), deitadas no relevo pelo jogo.
- a nave: o rastro (a queda a) ou a cratera (b, c) do tools/nave_caida.py com a borda de terra e de lajes, as pedras
  jogadas longe, o chão queimado e a sucata: `assets/lugares/<bioma>/nave_<q>_alto.glb`. O glb do lugar perde as
  bordas e os caquinhos de antes (o grupo "queda" do tools/rascunhos_biomas.py) e guarda o resto do enfeite.

Uso (Blender em segundo plano, `--python tools/quedas_alta.py --`):
  previa [biomas]  → tools/capturas/quedas_alta/<bioma>_<x>_heroi.png
  jogo [biomas]    → os glb e as medidas da nave em tools/achados_alta.json
"""
import json
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import achados_alta as AA  # noqa: E402
import achados_comuns as C  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402
import nave_caida as nc  # noqa: E402
import rascunhos_biomas as rbio  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "quedas_alta")
V = Vector
NADA = MA.KA_NADA
TAU = math.tau
CIMA = V((0.0, 1.0, 0.0))
BIOMAS = ("deserto", "gelo", "floresta", "alagado")

TERRA = {"deserto": "alto_areia", "gelo": "alto_neve", "floresta": "alto_terra", "alagado": "alto_lama"}
LAJE = {"deserto": "alto_arenito", "gelo": "alto_gelo", "floresta": "alto_rocha_floresta",
        "alagado": "alto_rocha_alagado"}
PEDRA = {"deserto": "alto_arenito", "gelo": "alto_rocha_gelo", "floresta": "alto_rocha_floresta",
         "alagado": "alto_rocha_alagado"}
SUCATA = O.material("alto_sucata")
QUEIMADO = O.material("alto_queimado")
for _p in set(TERRA.values()) | set(LAJE.values()) | set(PEDRA.values()):
    O.material(_p)

# os triângulos no jogo: cada destroço (quatro no mapa) e o chão da nave; o corpo sólido (as lajes e as pedras)
ALVO_DESTROCO, COL_DESTROCO = 14000, 600
ALVO_NAVE, COL_NAVE = 26000, 1800


def G(p):
    """Um ponto do jogo (a frente em -Z) na folha (a frente em +z), onde o kit monta."""
    return V((p[0], p[1], -p[2]))


# ================================================================ as máscaras (coordenadas do jogo)

QUEIMAS = []  # [("disco", x, z, r) | ("faixa", [(x, z)...], meia_largura)]: onde o chão queimou


def _dist_seg(x, z, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((x - a[0]) * dx + (z - a[1]) * dz) / max(dx * dx + dz * dz, 1e-9)))
    return math.hypot(x - a[0] - dx * t, z - a[1] - dz * t)


def _queima(x, z):
    """0 no meio do chão queimado, 1 na borda e fora."""
    q = 1.0
    for f in QUEIMAS:
        if f[0] == "disco":
            q = min(q, math.hypot(x - f[1], z - f[2]) / f[3])
        else:
            pts, w = f[1], f[2]
            d = min(_dist_seg(x, z, pts[i], pts[i + 1]) for i in range(len(pts) - 1))
            q = min(q, d / w)
    return q


def masc_queimado(co, nr):
    n = noise.fractal(co * 0.3 + V((2.0, 6.0, 1.0)), 0.6, 2.0, 3)
    cinza = 0.7 * O.suave(0.1, 0.5, noise.noise(co * 0.45 + V((7.0, 0.0, 3.0))))
    borda = _queima(co.x, co.z) + 0.18 * noise.noise(co * 0.6 + V((1.0, 9.0, 2.0)))
    return (O.suave(-0.2, 0.3, n), cinza, O.suave(0.45, 0.95, borda))


def masc_sucata(co, nr):
    ferrugem = O.suave(-0.15, 0.25, noise.fractal(co * 1.4 + V((3.0, 1.0, 5.0)), 0.6, 2.0, 3))
    ferrugem = max(ferrugem, O.suave(0.35, -0.05, co.y))
    fuligem = 0.85 * O.suave(0.0, 0.4, noise.noise(co * 0.9 + V((5.0, 2.0, 8.0)))) * O.suave(0.4, 0.9, 1.0 -
                                                                                              _queima(co.x, co.z))
    return (min(1.0, ferrugem), fuligem, 1.0 - O.suave(-0.25, 0.12, co.y))


def masc_terra(co, nr):
    n = noise.fractal(co * 0.25 + V((3.0, 1.0, 7.0)), 0.6, 2.0, 3)
    musgo = 0.4 * O.suave(0.5, 0.9, nr.y) * O.suave(-0.1, 0.35, noise.fractal(co * 0.5, 0.6, 2.0, 2))
    return (O.suave(-0.2, 0.3, n), musgo * O.suave(0.4, 0.9, _queima(co.x, co.z)), 1.0 - O.suave(-0.3, 0.35, co.y))


def masc_neve(co, nr):
    n = noise.fractal(co * 0.2 + V((2.0, 5.0, 1.0)), 0.6, 2.0, 3)
    return (O.suave(-0.2, 0.3, n), 0.35 * O.suave(0.1, 0.5, noise.noise(co * 0.5)), 1.0 - O.suave(-0.3, 0.3, co.y))


MASCARAS = {"alto_areia": AA._masc_duna, "alto_neve": masc_neve, "alto_terra": masc_terra, "alto_lama": masc_terra,
            "alto_arenito": AA._masc_arenito, "alto_gelo": MA._masc_gelo, "alto_rocha_gelo": C.masc_rocha,
            "alto_rocha_floresta": C.masc_rocha, "alto_rocha_alagado": C.masc_rocha, SUCATA: masc_sucata,
            QUEIMADO: masc_queimado}


def novo(bioma):
    m = KA.Marco()
    for p in {TERRA[bioma], LAJE[bioma], PEDRA[bioma], SUCATA, QUEIMADO}:
        m.mascara[p] = MASCARAS[p]
    return m


# ================================================================ as peças (pontos do jogo)

def _anexar_jogo(no, t, mat):
    """Junta a malha `t`, feita nas coordenadas do jogo com as faces para cima, ao nó (na folha)."""
    bmesh.ops.transform(t, matrix=Matrix.Scale(-1.0, 4, (0.0, 0.0, 1.0)), verts=t.verts)
    bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, mat, NADA, smooth=True)


def chao_disco(no, x, z, r, sem, passo=0.5):
    """O chão queimado redondo: os anéis até a borda torta (a máscara apaga a borda na cor do chão)."""
    QUEIMAS.append(("disco", x, z, r))
    t = bmesh.new()
    n_r = max(3, int(r / passo))
    lados = max(20, int(TAU * r / (passo * 1.6)))
    centro = t.verts.new((x, 0.07, z))
    aneis = []
    for i in range(1, n_r + 1):
        f = i / n_r
        anel = []
        for k in range(lados):
            a = k * TAU / lados
            torto = 1.0 + 0.22 * noise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, sem * 0.13))) * f
            rr = r * 1.15 * f * torto
            y = 0.07 if f < 0.8 else 0.07 - 0.22 * (f - 0.8) / 0.2
            anel.append(t.verts.new((x + math.cos(a) * rr, y, z + math.sin(a) * rr)))
        aneis.append(anel)
    for k in range(lados):
        k2 = (k + 1) % lados
        t.faces.new((centro, aneis[0][k2], aneis[0][k]))
        for i in range(n_r - 1):
            t.faces.new((aneis[i][k], aneis[i][k2], aneis[i + 1][k2], aneis[i + 1][k]))
    _anexar_jogo(no, t, QUEIMADO)


def chao_faixa(no, pts, larg, sem, passo=0.5):
    """O chão raspado e queimado pelo caminho `pts` [(x, z)], com `larg` de meia largura."""
    QUEIMAS.append(("faixa", list(pts), larg))
    curva = O.catmull([V((p[0], 0.0, p[1])) for p in pts], max(8, int(sum(
        math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1)) / passo)))
    t = bmesh.new()
    n_l = max(3, int(larg * 2.3 / passo))
    linhas = []
    for i, p in enumerate(curva):
        a = curva[max(0, i - 1)]
        b = curva[min(len(curva) - 1, i + 1)]
        d = (b - a)
        d.y = 0.0
        d.normalize()
        lado = V((-d.z, 0.0, d.x))
        u = i / (len(curva) - 1)  # (o raspão começa estreito lá atrás e alarga até onde ela parou)
        w = larg * 1.15 * (1.0 + 0.18 * noise.noise(V((i * 0.21, sem * 0.1, 0.0)))) * (1.0 - 0.4 * u * u)
        linhas.append([t.verts.new(p + lado * w * (j / n_l * 2.0 - 1.0) + V((0.0, 0.08 if 0 < j < n_l else -0.12, 0.0)))
                       for j in range(n_l + 1)])
    for i in range(len(linhas) - 1):
        for j in range(n_l):
            t.faces.new((linhas[i][j], linhas[i + 1][j], linhas[i + 1][j + 1], linhas[i][j + 1]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    for f in t.faces:
        if f.normal.y < 0.0:
            f.normal_flip()
    _anexar_jogo(no, t, QUEIMADO)


def cordao(no, pts, alto, larg, pele, sem, livre=None, dentro=0.0, passo=0.4):
    """A terra levantada pelo caminho `pts` [(x, z)]: o chão em faixa com a crista no meio, a borda enterrada e o
    lado de `dentro` (+1 à esquerda do caminho, -1 à direita) mais em pé; `alto(u)` a altura pelo caminho (0 a 1) e
    `larg` a meia largura; `livre(x, z)` corta onde não cabe."""
    comp = sum(math.dist(pts[i], pts[i + 1]) for i in range(len(pts) - 1))
    curva = O.catmull([V((p[0], 0.0, p[1])) for p in pts], max(8, int(comp / passo)))
    n_s = 10
    off = V((sem * 0.37, sem * 0.11, 0.0))
    t = bmesh.new()
    linhas = []
    for i, p in enumerate(curva):
        u = i / (len(curva) - 1)
        a = curva[max(0, i - 1)]
        b = curva[min(len(curva) - 1, i + 1)]
        d = b - a
        d.y = 0.0
        d.normalize()
        lado = V((-d.z, 0.0, d.x))
        w = larg * (1.0 + 0.3 * noise.noise(V((u * comp * 0.25, 0.0, 0.0)) + off))
        # a terra em montinhos: a altura sobe e desce pelo caminho, quase some em uns pontos
        mont = max(0.0, min(1.0, 0.55 + 0.9 * noise.noise(V((u * comp * 0.45, 3.0, 0.0)) + off)))
        h = alto(u) * (0.2 + 0.8 * mont)
        if livre is not None and not livre(p.x, p.z):
            linhas.append(None)
            continue
        linha = []
        c = 0.35 * dentro + 0.2 * noise.noise(V((u * comp * 0.3, 7.0, 0.0)) + off)  # (a crista perto do sulco)
        for j in range(n_s + 1):
            s = j / n_s * 2.0 - 1.0
            q = p + lado * (s * w)
            if dentro != 0.0 and (s - c) * dentro > 0.0:
                k = (s - c) / (dentro - c)
                y = h * max(0.0, 1.0 - k ** 1.6)
            else:
                k = abs(s - c) / (1.0 + abs(c))
                y = h * max(0.0, 1.0 - k * k) ** 1.3
            y += h * (0.18 * noise.fractal(q * 1.3 + off, 0.6, 2.0, 2) + 0.2 * noise.noise(q * 3.1 + off))
            if j == 0 or j == n_s:
                y = -0.15
            linha.append(t.verts.new((q.x, y, q.z)))
        linhas.append(linha)
    for i in range(len(linhas) - 1):
        if linhas[i] is None or linhas[i + 1] is None:
            continue
        for j in range(n_s):
            t.faces.new((linhas[i][j], linhas[i + 1][j], linhas[i + 1][j + 1], linhas[i][j + 1]))
    if not t.faces:
        t.free()
        return
    bmesh.ops.delete(t, geom=[v for v in t.verts if not v.link_faces], context="VERTS")
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    for f in t.faces:
        if f.normal.y < 0.0:
            f.normal_flip()
    _anexar_jogo(no, t, pele)


def monte(no, x, z, rx, rz, h, rumo_jogo, pele, sem):
    """O monte de terra empurrada (`rx` na direção `rumo_jogo`, graus no chão do jogo)."""
    O.monte(no, G((x, 0.0, z)), rx, rz, h, pele, NADA, rumo=-rumo_jogo, crista=0.15, aneis_n=9, lados=30,
            ruido=0.12, sem=sem, saia=0.35)


def torroes(no, pts, de, ate, n, pele, sem, tam=(0.2, 0.55)):
    """Os torrões pelo caminho `pts` [(x, z)], a uma distância entre `de` e `ate` dos dois lados."""
    rng = random.Random(sem)
    for k in range(n):
        i = rng.randrange(len(pts) - 1)
        p = V((pts[i][0], 0.0, pts[i][1])).lerp(V((pts[i + 1][0], 0.0, pts[i + 1][1])), rng.random())
        d = V((pts[i + 1][0] - pts[i][0], 0.0, pts[i + 1][1] - pts[i][1])).normalized()
        lado = V((-d.z, 0.0, d.x)) * (1.0 if rng.random() < 0.5 else -1.0)
        c = p + lado * rng.uniform(de, ate)
        s = rng.uniform(*tam)
        O.bolha(no, G((c.x, s * 0.1, c.z)), (s * 1.3, s * 0.55, s), pele, NADA, sub=2, ruido=0.35, sem=sem + k,
                rot=KA.gira(ry=rng.uniform(0, 360)), achata_base=-s * 0.25)


def lajes(no, pts, lado_de, lado_ate, n, raio, esp, pele, sem, livre=None):
    """As lajes do chão quebradas e levantadas pelo caminho, deitadas para fora."""
    rng = random.Random(sem)
    feitas = 0
    for _ in range(n * 6):
        if feitas >= n:
            break
        i = rng.randrange(len(pts) - 1)
        p = V((pts[i][0], 0.0, pts[i][1])).lerp(V((pts[i + 1][0], 0.0, pts[i + 1][1])), rng.random())
        d = V((pts[i + 1][0] - pts[i][0], 0.0, pts[i + 1][1] - pts[i][1])).normalized()
        s = 1.0 if rng.random() < 0.5 else -1.0
        lado = V((-d.z, 0.0, d.x)) * s
        c = p + lado * rng.uniform(lado_de, lado_ate)
        if livre is not None and not livre(c.x, c.z):
            continue
        r = raio * rng.uniform(0.6, 1.15)
        # deitada para fora: gira em volta do caminho (na folha, z ao contrário)
        eixo = G(d)
        inclina = math.radians(rng.uniform(18.0, 52.0)) * s
        rot = Matrix.Rotation(inclina, 4, eixo) @ Matrix.Rotation(rng.uniform(0, TAU), 4, "Y")
        O.laje(no, G((c.x, r * 0.25, c.z)), r, esp * rng.uniform(0.8, 1.3), pele, NADA, lados=rng.randint(6, 9),
               rot=rot, sem=sem + feitas, torto=0.4)
        feitas += 1


def pedras(no, c, de, ate, n, tam, pele, sem, livre=None):
    """As pedras jogadas longe, em volta de `c` (x, z)."""
    rng = random.Random(sem)
    feitas = 0
    for _ in range(n * 6):
        if feitas >= n:
            break
        a = rng.uniform(0, TAU)
        d = rng.uniform(de, ate)
        x, z = c[0] + math.cos(a) * d, c[1] + math.sin(a) * d
        if livre is not None and not livre(x, z):
            continue
        s = tam * rng.uniform(0.45, 1.2)
        O.bolha(no, G((x, 0.0, z)), (s, s * 0.7 * rng.uniform(0.7, 1.2), s * rng.uniform(0.7, 1.0)), pele, NADA,
                sub=2, ruido=0.3, sem=sem + feitas, achata_base=-s * 0.35,
                rot=KA.gira(ry=rng.uniform(0, 360), rz=rng.uniform(-14, 14)))
        feitas += 1


def chapa_torta(no, x, z, raio, sem, rng):
    """Um pedaço de chapa arrancado: a placa fina de borda rasgada, amassada, meio enterrada e torta."""
    t = O.no("_chapa")
    O.laje(t, (0.0, 0.0, 0.0), raio, 0.045, SUCATA, NADA, lados=rng.randint(8, 11), sem=sem, torto=0.5)
    dobra = rng.uniform(0.15, 0.5) * raio
    for v in t.bm.verts:
        v.co.y += dobra * (v.co.x / raio) ** 2 + 0.06 * raio * noise.noise(v.co * 3.0 + V((sem, 0.0, 0.0)))
    rot = KA.gira(rx=rng.uniform(-35, 35), ry=rng.uniform(0, 360), rz=rng.uniform(-35, 35))
    O.juntar(no, t, Matrix.Translation(G((x, raio * 0.12, z))) @ rot)


def tubo_torto(no, x, z, comp, sem, rng):
    """Um tubo ou uma barra do chassi, torto."""
    a = rng.uniform(0, TAU)
    d = V((math.cos(a), 0.0, math.sin(a)))
    lado = V((-d.z, 0.0, d.x))
    c = V((x, 0.0, z))
    pts = [c - d * comp * 0.5 + V((0, 0.05, 0)), c + lado * rng.uniform(-0.3, 0.3) + V((0, rng.uniform(0.1, 0.35), 0)),
           c + d * comp * 0.5 + lado * rng.uniform(-0.6, 0.6) + V((0, rng.uniform(-0.05, 0.3), 0))]
    r = rng.uniform(0.06, 0.11)
    O.tubo(no, O.catmull([G(p) for p in pts], 14), lambda u: r, SUCATA, NADA, lados=8, sem=sem)


def pata_arrancada(no, x, z, rumo, sem):
    """A pata que a sonda perdeu na queda: a coxa, o joelho dobrado, a canela e o pé, deitada no chão."""
    a = math.radians(rumo)
    d = V((math.cos(a), 0.0, math.sin(a)))
    lado = V((-d.z, 0.0, d.x))
    o = V((x, 0.0, z))
    quadril = o + V((0, 0.25, 0))
    joelho = o + d * 1.5 + V((0, 0.55, 0))
    pe = joelho + d * 0.6 + lado * 1.3 + V((0, -0.5, 0))
    O.tubo(no, [G(quadril), G(joelho)], [0.2, 0.17], SUCATA, NADA, lados=10, secao=(1.0, 0.75), cima=CIMA, sem=sem)
    O.tubo(no, [G(joelho), G(pe)], [0.15, 0.11], SUCATA, NADA, lados=10, secao=(1.0, 0.75), cima=CIMA, sem=sem + 1)
    O.bolha(no, G(joelho), (0.24, 0.24, 0.24), SUCATA, NADA, sub=2, sem=sem + 2)
    O.bolha(no, G(quadril - d * 0.1), (0.28, 0.24, 0.28), SUCATA, NADA, sub=2, ruido=0.05, sem=sem + 3)
    O.laje(no, G(pe + V((0, -0.05, 0))), 0.38, 0.12, SUCATA, NADA, lados=6, sem=sem + 4, torto=0.2,
           rot=KA.gira(rx=12.0, rz=-8.0))
    # o pistão da coxa, solto de um lado
    O.tubo(no, [G(quadril + lado * 0.22 + V((0, 0.1, 0))), G(quadril.lerp(joelho, 0.7) + lado * 0.24)], [0.06, 0.06], SUCATA,
           NADA, lados=6, sem=sem + 5)


def sucata(no, pts, de, ate, n, sem, livre=None, pata=False):
    """As chapas, os tubos e (com `pata`) a pata arrancada pelo caminho `pts` [(x, z)]."""
    rng = random.Random(sem)
    feitas = 0
    for _ in range(n * 6):
        if feitas >= n:
            break
        i = rng.randrange(len(pts) - 1)
        p = V((pts[i][0], 0.0, pts[i][1])).lerp(V((pts[i + 1][0], 0.0, pts[i + 1][1])), rng.random())
        d = V((pts[i + 1][0] - pts[i][0], 0.0, pts[i + 1][1] - pts[i][1])).normalized()
        c = p + V((-d.z, 0.0, d.x)) * rng.uniform(-ate, ate)
        if abs((c - p).length) < de and de > 0.0:
            continue
        if livre is not None and not livre(c.x, c.z):
            continue
        if feitas % 4 == 3:
            tubo_torto(no, c.x, c.z, rng.uniform(1.0, 2.2), sem + feitas * 7, rng)
        else:
            chapa_torta(no, c.x, c.z, rng.uniform(0.35, 0.95), sem + feitas * 7, rng)
        feitas += 1
    if pata:
        i = len(pts) // 2
        p = pts[i]
        d = (pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])
        pata_arrancada(no, p[0] + 0.3, p[1], math.degrees(math.atan2(d[1], d[0])) + 70.0, sem + 900)


def gelo_cacos(no, c, de, ate, n, sem, livre=None):
    """Os cacos de gelo espalhados (o gelo do chão que a queda quebrou)."""
    rng = random.Random(sem)
    feitas = 0
    for _ in range(n * 6):
        if feitas >= n:
            break
        a, d = rng.uniform(0, TAU), rng.uniform(de, ate)
        x, z = c[0] + math.cos(a) * d, c[1] + math.sin(a) * d
        if livre is not None and not livre(x, z):
            continue
        r = rng.uniform(0.25, 0.6)
        O.laje(no, G((x, 0.05, z)), r, rng.uniform(0.08, 0.16), "alto_gelo", NADA, lados=rng.randint(5, 7),
               rot=KA.gira(rx=rng.uniform(-30, 30), ry=rng.uniform(0, 360), rz=rng.uniform(-30, 30)),
               sem=sem + feitas, torto=0.45)
        feitas += 1


# ================================================================ os destroços

CAMINHOS = [
    [(0.0, 1.2), (0.15, 5.0), (0.35, 9.0), (0.6, 13.5)],  # reto
    [(0.0, 1.2), (0.7, 5.0), (2.3, 9.5), (5.2, 14.5)],  # na curva
]


def destroco(bioma, v):
    """O chão em volta da sonda morta (no meio, tombada, a frente em -Z): ela veio de trás (+Z) raspando."""
    QUEIMAS.clear()
    sem0 = 7100 + v * 300 + BIOMAS.index(bioma) * 40
    m = novo(bioma)
    terra = m.parte("Terra", subdiv=1, ruido=0.05, desbaste=0.45, solido=False)
    lj = m.parte("Lajes", subdiv=1, ruido=0.04, desbaste=0.45)
    suc = m.parte("Sucata", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    qm = m.parte("Queimado", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    cam = CAMINHOS[v]
    chao_disco(qm, 0.0, 0.2, 3.4, sem0)
    chao_faixa(qm, cam, 1.25, sem0 + 1)
    T, L, P = TERRA[bioma], LAJE[bioma], PEDRA[bioma]
    for s in (-1.0, 1.0):  # as bermas dos dois lados, mais altas perto da sonda
        lado = []
        for i, (x, z) in enumerate(cam):
            a = cam[max(0, i - 1)]
            b = cam[min(len(cam) - 1, i + 1)]
            d = V((b[0] - a[0], 0.0, b[1] - a[1])).normalized()
            n = V((-d.z, 0.0, d.x)) * s * (1.85 + 0.25 * i / (len(cam) - 1))
            lado.append((x + n.x, z + n.z))
        cordao(terra, lado, lambda u: 0.42 - 0.26 * u, 1.25, T, sem0 + 10 + int(s > 0), dentro=-s)
    rumo = math.degrees(math.atan2(cam[1][1] - cam[0][1], cam[1][0] - cam[0][0]))
    monte(terra, 0.0, -3.1, 1.5, 2.8, 0.85, rumo, T, sem0 + 20)
    torroes(terra, cam, 1.3, 3.2, 40, T, sem0 + 30, tam=(0.14, 0.42))
    torroes(terra, [(-2.5, -3.8), (2.5, -3.8)], 0.0, 1.6, 10, T, sem0 + 40)
    lajes(lj, cam, 2.4, 3.4, 9, 0.75, 0.22 if bioma != "gelo" else 0.35, L, sem0 + 50)
    lajes(lj, [(-2.8, -4.2), (2.8, -4.2)], 0.0, 1.2, 3, 0.65, 0.22 if bioma != "gelo" else 0.35, L, sem0 + 60)
    fora = lambda x, z: min(_dist_seg(x, z, cam[i], cam[i + 1]) for i in range(len(cam) - 1)) > 3.0 and \
        math.hypot(x, z) > 4.0
    pedras(lj, (0.0, 2.0), 3.5, 10.0, 9, 0.42, P, sem0 + 70, livre=fora)
    sucata(suc, cam, 0.0, 1.0, 6, sem0 + 80, pata=True)
    sucata(suc, [(-4.0, -5.5), (4.0, -5.5)], 0.0, 1.5, 2, sem0 + 90)
    if bioma == "gelo":
        gelo_cacos(lj, (0.0, 4.0), 2.0, 8.0, 10, sem0 + 100, livre=lambda x, z: abs(x) > 1.6)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((5.0, 0.0, -9.0)), 150.0)
    m.tam, m.alto = 8.0, 2.0
    return m


# ================================================================ a nave

def nave(bioma, q):
    """O chão em volta da nave caída `q` (tools/nave_caida.py): o rastro com as bordas e o monte da frente (a) ou a
    cratera com a borda (b, c), as lajes, as pedras jogadas, o chão queimado e a sucata, fora do casco, das peças soltas
    e da leitura (`rascunhos_biomas._livre`)."""
    QUEIMAS.clear()
    d = nc.DADOS[q]
    sem0 = 8100 + ord(q) * 37 + BIOMAS.index(bioma) * 11
    rng = random.Random(sem0)
    m = novo(bioma)
    terra = m.parte("Terra", subdiv=1, ruido=0.05, desbaste=0.45)
    lj = m.parte("Lajes", subdiv=1, ruido=0.04, desbaste=0.45)
    suc = m.parte("Sucata", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    qm = m.parte("Queimado", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    T, L, P = TERRA[bioma], LAJE[bioma], PEDRA[bioma]
    esp = 0.25 if bioma != "gelo" else 0.4

    def livre(folga):
        return lambda x, z: rbio._livre(q, bioma, x, z, folga)
    cx, cz = d["centro"]
    if q == "a":
        rastro = list(d["rastro"])
        if bioma != "alagado":  # (no alagado a água da folha cobre o chão da queda)
            chao_faixa(qm, rastro, 3.4, sem0)
        for s in (-1.0, 1.0):
            lado = []
            for i, (x, z) in enumerate(rastro):
                a = rastro[max(0, i - 1)]
                b = rastro[min(len(rastro) - 1, i + 1)]
                dd = V((b[0] - a[0], 0.0, b[1] - a[1])).normalized()
                n = V((-dd.z, 0.0, dd.x)) * s * 4.7
                lado.append((x + n.x, z + n.z))
            cordao(terra, lado, lambda u: 0.35 + 0.45 * u, 2.0, T, sem0 + 10 + int(s > 0), livre=livre(-1.5), dentro=-s)
        fx, fz = d["frente"]
        ux, uz = rastro[-1][0] - rastro[-2][0], rastro[-1][1] - rastro[-2][1]
        monte(terra, fx, fz, 3.4, 5.6, 1.5, math.degrees(math.atan2(uz, ux)), T, sem0 + 20)
        torroes(terra, rastro, 3.6, 6.5, 40, T, sem0 + 30, tam=(0.3, 0.8))
        lajes(lj, rastro, 5.6, 7.2, 12, 1.1, esp, L, sem0 + 40, livre=livre(0.0))
        pedras(lj, rastro[1], 6.0, 20.0, 14, 0.55, P, sem0 + 50, livre=livre(0.3))
        sucata(suc, rastro, 0.0, 6.0, 12, sem0 + 60, livre=livre(-2.0))
        meio = rastro[1]
    else:
        x0, z0, r = d["cratera"]
        if bioma != "alagado":
            chao_disco(qm, x0, z0, r * 0.95, sem0)
        anel = []
        for k in range(49):  # (a borda torta: a terra não caiu igual em volta)
            a = (k % 48) * TAU / 48
            rr = r + 1.4 + 1.1 * noise.noise(V((math.cos(a) * 1.3, math.sin(a) * 1.3, sem0 * 0.01)))
            anel.append((x0 + math.cos(a) * rr, z0 + math.sin(a) * rr))
        cordao(terra, anel, lambda u: 0.55 + 0.3 * noise.noise(V((math.cos(u * TAU) * 2.0, math.sin(u * TAU) * 2.0,
                                                                     5.0))), 2.0, T, sem0 + 10, livre=livre(-1.2),
               dentro=1.0)
        torroes(terra, anel, 1.2, 3.5, 40, T, sem0 + 30, tam=(0.3, 0.8))
        lajes(lj, anel, 2.0, 3.2, 14, 1.0, esp, L, sem0 + 40, livre=livre(0.0))
        pedras(lj, (x0, z0), r + 4.0, r + 14.0, 16, 0.55, P, sem0 + 50, livre=livre(0.3))
        sucata(suc, anel, 0.0, 5.0, 12, sem0 + 60, livre=livre(-2.0))
        meio = (x0, z0)
    if bioma == "gelo":
        gelo_cacos(lj, meio, 4.0, 16.0, 14, sem0 + 70, livre=livre(0.2))
    lx, lz = nc.LEITURA
    m.leitura = G((lx, 0.0, lz))
    m.sonda = (V((-14.0, 0.0, 22.0)), 210.0)
    m.tam, m.alto = 18.0, 4.0
    return m


# ================================================================ a saída

def _caminho_destroco(bioma, v):
    return os.path.join(RAIZ, "assets", "destrocos", "%s_%d.glb" % (bioma, v))


def previa(so=()):
    for bioma in BIOMAS:
        if so and bioma not in so:
            continue
        for v in (0, 1):
            KA.fotografar(destroco(bioma, v), bioma, SAIDA, "%s_destroco_%d" % (bioma, v), so=("heroi",))
        for q in "abc":
            KA.fotografar(nave(bioma, q), bioma, SAIDA, "%s_nave_%s" % (bioma, q), so=("heroi",))


def jogo(so=()):
    med = json.load(open(AA_JSON)) if os.path.exists(AA_JSON) else {}
    for bioma in BIOMAS:
        if so and bioma not in so:
            continue
        for v in (0, 1):
            m = destroco(bioma, v)
            m.alvo, m.col_alvo = ALVO_DESTROCO, COL_DESTROCO
            KA.exportar(m, _caminho_destroco(bioma, v))
        for q in "abc":
            m = nave(bioma, q)
            m.alvo, m.col_alvo = ALVO_NAVE, COL_NAVE
            KA.exportar(m, os.path.join(RAIZ, "assets", "lugares", bioma, "nave_%s_alto.glb" % q))
            # a leitura fica a de antes (a sonda morta no pé da nave); o glb do lugar guarda o enfeite do bioma
            med["%s/nave_%s" % (bioma, q)] = {"c": [8.0, 9.5], "manter": ["enfeite", "noite", "nuvem"]}
    with open(AA_JSON, "w") as f:
        json.dump(dict(sorted(med.items())), f, indent=1, ensure_ascii=False)
        f.write("\n")


AA_JSON = os.path.join(RAIZ, "tools", "achados_alta.json")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if args and args[0] == "jogo":
        jogo(args[1:])
    else:
        previa(args[1:] if args else ())


if __name__ == "__main__":
    main()
