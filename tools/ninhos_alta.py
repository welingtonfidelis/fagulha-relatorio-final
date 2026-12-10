#!/usr/bin/env python3
"""Os ninhos da horda em alta (relatório §243): a toca, a colmeia e a planta gigante, em duas variações cada, pelo kit
dos marcos em alta (tools/kit_alta.py). As formas são as de antes (scripts/jogo/ninhos.gd, doc §37), com o ângulo
do ninho em 0 (o jogo gira o modelo pelo `ang`): as bocas ficam onde o `Mundo` as põe, e a cratera do relevo
(`Mundo.cratera`) vem desenhada no chão da folha para conferir. Ele deixou a escolha comigo (2026-12-10).

- a toca: a boca funda no meio da cratera, o beiço de carne, a garganta acesa, os espinhos de quitina que se curvam
  por cima, as veias que descem para a boca, as cascas de ovo, as placas de quitina e os torrões da borda;
- a colmeia: o pé largo de barro, a torre do meio com as caneluras e as do lado, inclinadas para fora; os capuzes
  das três bocas viradas para fora, com os dentes de quitina; os respiros acesos nas torres e os torrões;
- a planta gigante: o tronco torcido com a casca em sulcos, as raízes em arco (fora das bocas), as duas tocas entre
  elas, os sacos de ovos pendurados na copa com as veias acesas e as folhas caídas.

O que acende (`luz_ff611f`) é a brasa das bocas, das veias e dos sacos: no jogo o `Ninhos` troca pelo
`ninho_brasa.gdshader`, que acorda com o ninho. As peles `alto_ninho_*` são tingidas pelo bioma no jogo.

Uso (Blender em segundo plano, `--python tools/ninhos_alta.py --`):
  previa [tipos]   → tools/capturas/ninhos_alta/<tipo>_<v>_heroi.png (no Cycles)
  jogo [tipos]     → assets/ninhos/<tipo>_<v>.glb
"""
import math
import os
import random
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import achados_alta as AA  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "ninhos_alta")
V = Vector
NADA = MA.KA_NADA
TAU = math.tau
CIMA = V((0.0, 1.0, 0.0))

CARNE = O.material("alto_ninho_carne")
QUIT = O.material("alto_ninho_quitina")
BARRO = O.material("alto_ninho_barro")
CASCA = O.material("alto_ninho_casca")
FOLHA = O.material("alto_ninho_folha")
BRASA = O.material("luz_ff611f")
BRASA_FN = O.cor_fn("#ff611f", 0.4)

# os triângulos de cada tipo no jogo e os do corpo sólido
ALVO = {"toca": 30000, "colmeia": 40000, "planta": 45000}
COL_ALVO = 3000
# onde a folha de cada tipo é fotografada
BIOMA_PREVIA = {"toca": "deserto", "colmeia": "deserto", "planta": "floresta"}


def G(p):
    """Um ponto do jogo (a frente em -Z) na folha (a frente em +z), onde o kit monta."""
    return V((p[0], p[1], -p[2]))


def _sm(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def cratera(x, z, cx, cz, fundo, r):
    """A cratera de uma boca, a mesma conta do `Mundo.cratera` (x, z do jogo)."""
    dx, dz = x - cx, z - cz
    d2 = dx * dx + dz * dz
    if d2 > r * r * 2.6:
        return 0.0
    d = math.sqrt(d2)
    return -fundo * (1.0 - _sm(r * 0.06, r * 0.72, d)) + fundo * 0.3 * math.exp(-((d - r * 0.8) / (r * 0.24)) ** 2)


CHAO = [lambda x, z: 0.0]  # o relevo do ninho que está sendo montado (x, z do jogo)


def chao(x, z):
    return CHAO[0](x, z)


# ================================================================ as máscaras (coordenadas do jogo)

def _pe(co):
    return 1.0 - O.suave(-0.25, 0.45, co.y - chao(co.x, co.z))


def masc_carne(co, nr):
    n = noise.fractal(co * 0.5 + V((3.0, 1.0, 4.0)), 0.6, 2.0, 3)
    molhado = 0.55 * O.suave(0.2, 0.6, noise.noise(co * 1.3 + V((5.0, 2.0, 0.0))))
    return (O.suave(-0.2, 0.3, n), molhado, _pe(co))


def masc_quitina(co, nr):
    n = noise.fractal(co * 0.4 + V((1.0, 6.0, 2.0)), 0.6, 2.0, 3)
    ponta = O.suave(2.0, 5.0, co.y - chao(co.x, co.z))
    return (O.suave(-0.25, 0.25, n), min(1.0, 0.85 * ponta + 0.2 * O.suave(0.3, 0.7, noise.noise(co * 2.0))), _pe(co))


def masc_barro(co, nr):
    camada = (co.y / 1.2) % 1.0
    n = noise.fractal(co * 0.14 + V((3.0, 1.0, 7.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, 0.75 * O.suave(0.72, 0.95, 1.0 - camada) + O.suave(0.05, 0.35, n) * 0.6))
    escorre = O.suave(0.62, 0.85, 0.5 + 0.5 * noise.noise(V((co.x * 2.2, co.y * 0.25, co.z * 2.2)) + V((4.0, 0.0, 9.0))))
    return (r, 0.9 * escorre * O.suave(0.5, 3.0, co.y), _pe(co))


def masc_casca(co, nr):
    r = O.suave(-0.15, 0.3, noise.noise(V((co.x * 1.2, co.y * 0.1, co.z * 1.2)) + V((3.0, 0.0, 1.0))))
    resina = O.suave(0.66, 0.85, 0.5 + 0.5 * noise.noise(V((co.x * 1.8, co.y * 0.3, co.z * 1.8)) + V((7.0, 1.0, 2.0))))
    return (r, 0.85 * resina, _pe(co))


def masc_folha(co, nr):
    n = noise.fractal(co * 0.5 + V((1.0, 1.0, 6.0)), 0.6, 2.0, 3)
    return (O.suave(-0.2, 0.3, n), 0.5 * O.suave(0.3, 0.6, noise.noise(co * 0.8)), _pe(co))


MASCARAS = {CARNE: masc_carne, QUIT: masc_quitina, BARRO: masc_barro, CASCA: masc_casca, FOLHA: masc_folha}


def novo(*peles):
    m = KA.Marco()
    for p in peles:
        m.mascara[p] = MASCARAS[p]
    return m


# ================================================================ as peças

def _chao_medio(cx, cz, r):
    return sum(chao(cx + math.cos(a) * r, cz + math.sin(a) * r) for a in (0.0, 1.57, 3.14, 4.71)) / 4.0


def boca_funda(lab, luz, cx, cz, r, sem, fundo=3.0):
    """A boca no fundo da cratera (x, z do jogo): o beiço de carne, a garganta que desce, as dobras dela e a brasa
    no fundo."""
    y0 = _chao_medio(cx, cz, r * 0.5)
    k = r / 2.3
    perfil = [(r * 1.6, _chao_medio(cx, cz, r * 1.6) - 0.35), (r * 1.38, _chao_medio(cx, cz, r * 1.38) + 0.3 * k),
              (r * 1.15, _chao_medio(cx, cz, r * 1.15) + 0.55 * k), (r * 0.97, _chao_medio(cx, cz, r * 0.97) + 0.25 * k),
              (r * 0.84, y0 - 0.45 * k), (r * 0.72, y0 - 1.4 * k), (r * 0.64, y0 - fundo * k)]
    AA.torno(lab, G((cx, 0.0, cz)), perfil, CARNE, sem, lados=44, forma=0.22, tampa=False)
    for j, (f, dy) in enumerate(((0.76, -0.9), (0.69, -1.9))):  # as dobras da garganta
        pts = []
        for i in range(25):
            a = i * TAU / 24
            rr = r * f * (1.0 + 0.1 * noise.noise(V((math.cos(a) * 2.0, math.sin(a) * 2.0, sem * 0.3 + j))))
            pts.append(G((cx + math.cos(a) * rr, y0 + dy * k + 0.15 * math.sin(a * 3.0 + j), cz + math.sin(a) * rr)))
        pts[-1] = pts[0]
        O.tubo(lab, pts, lambda u: 0.2 * k, CARNE, NADA, lados=7, sem=sem + 7 + j, ruido=0.05)
    O.bolha(luz, G((cx, y0 - fundo * k - 0.1, cz)), (r * 0.72, r * 0.3, r * 0.72), BRASA, BRASA_FN, sub=3,
            ruido=0.12, sem=sem + 3)


def dentes(no, cx, cz, r, n, sem, alto=0.9):
    """Os dentes de quitina na beira da boca, virados para dentro e para baixo."""
    rng = random.Random(sem)
    for j in range(n):
        a = j * TAU / n + rng.uniform(-0.12, 0.12)
        d = V((math.cos(a), 0.0, math.sin(a)))
        rr = r * 1.05
        b = V((cx, 0.0, cz)) + d * rr
        b.y = _chao_medio(cx, cz, rr) + 0.35 * r / 2.3
        t = b - d * rng.uniform(0.6, 0.9) * alto + V((0.0, -0.45 * alto, 0.0))
        O.lamina(no, G(b), G(t), 0.16 * r / 2.3, 0.11 * r / 2.3, QUIT, NADA, lados=5, sem=sem + j)


def veias_chao(luz, cx, cz, r0, r1, n, sem, grossa=0.07):
    """As veias acesas que sobem da boca pelo chão da cratera."""
    rng = random.Random(sem)
    for k in range(n):
        a = k * TAU / n + rng.uniform(-0.25, 0.25)
        pts = []
        for j in range(12):
            t = j / 11.0
            rr = r0 + (r1 - r0) * t * rng.uniform(0.85, 1.0)
            aa = a + 0.3 * noise.noise(V((k * 1.7, t * 3.0, sem * 0.1)))
            x, z = cx + math.cos(aa) * rr, cz + math.sin(aa) * rr
            pts.append(G((x, chao(x, z) + 0.01, z)))
        O.tubo(luz, O.catmull(pts, 30), lambda u: grossa * (1.0 - 0.6 * u) + 0.02, BRASA, BRASA_FN, lados=6,
               sem=sem + k)


def espinho(no, p0, p1, p2, grosso, sem):
    """O espinho de quitina curvo, com os anéis dos gomos."""
    pts = O.bezier(G(p0), G(p1), G(p1.lerp(p2, 0.5)), G(p2), 26)
    O.tubo(no, pts, lambda u: (grosso * (1.0 - u) ** 1.15 + 0.03) * (1.0 + 0.09 * max(0.0, math.cos(u * 52.0)) ** 6),
           QUIT, NADA, lados=12, ponta=True, ruido=0.03, sem=sem)


def casca_ovo(no, c, s, sem, pele=QUIT):
    """A casca de um ovo aberto: a metade de baixo de uma bola, a borda quebrada."""
    b = O.no("_casca")
    O.bolha(b, (0.0, 0.0, 0.0), (s, s * 1.25, s), pele, NADA, sub=3, ruido=0.06, sem=sem)
    corte = [f for f in b.bm.faces if f.calc_center_median().y > s * (0.1 + 0.35 * noise.noise(
        f.calc_center_median() * 3.0 + V((sem, 0.0, 0.0))))]
    bmesh.ops.delete(b.bm, geom=corte, context="FACES")
    gira = KA.gira(rx=random.Random(sem).uniform(-35, 35), rz=random.Random(sem + 1).uniform(-35, 35))
    O.juntar(no, b, Matrix.Translation(G(c)) @ gira)


def torroes(no, c, r_de, r_ate, n, sem, tam=(0.3, 0.7)):
    """Os torrões da terra revirada em volta (o pé deles na cor do chão)."""
    rng = random.Random(sem)
    for k in range(n):
        a = rng.uniform(0, TAU)
        d = rng.uniform(r_de, r_ate)
        s = rng.uniform(*tam)
        x, z = c[0] + math.cos(a) * d, c[2] + math.sin(a) * d
        O.bolha(no, G((x, chao(x, z) + s * 0.05, z)), (s * 1.3, s * 0.5, s * 1.1), BARRO, NADA, sub=2, ruido=0.35,
                sem=sem + k, rot=KA.gira(ry=math.degrees(a)), achata_base=-s * 0.2)


def boca_capuz(no, luz, de, para, w, hh, fundo, sem, beira=1.2):
    """O buraco na superfície do nó (como o `marcos_alta.buraco`): as faces tiradas, a brasa no fundo (a metade de
    trás de uma bola, virada do avesso) e o beiço de carne. `de`, `para` no jogo. Devolve (ponto, normal, base) na
    folha."""
    achou = O.superficie(no.bm, G(de), G(para) - G(de))
    if not achou:
        return None
    p, nr = achou
    MA.furar(no.bm, p, nr, w, hh)
    base = nr.to_track_quat("Z", "Y").to_matrix()
    b = O.no("_fundo")
    O.bolha(b, p + nr * 0.1, (w * 0.6, hh * 0.6, fundo), BRASA, BRASA_FN, sub=3, ruido=0.1, sem=sem,
            rot=base.to_4x4())
    inv = base.transposed()
    bmesh.ops.delete(b.bm, geom=[f for f in b.bm.faces if (inv @ (f.calc_center_median() - p)).z > -0.02],
                     context="FACES")
    bmesh.ops.reverse_faces(b.bm, faces=b.bm.faces)
    O.juntar(luz, b)
    pts, raios = [], []
    for j in range(25):
        t = j * TAU / 24
        r = 1.0 + 0.14 * noise.noise(V((math.cos(t) * 2.0, math.sin(t) * 2.0, sem * 0.37)))
        y = max(math.sin(t), -0.6)
        pts.append(p + base @ V((math.cos(t) * w * 0.53 * r, y * hh * 0.53 * r, 0.02)))
        raios.append(beira * (0.07 + 0.05 * w) * (0.7 + 0.6 * (0.5 + 0.5 * math.sin(t))) * r)
    pts[-1], raios[-1] = pts[0], raios[0]
    O.tubo(no, pts, raios, CARNE, NADA, lados=8, cima=nr, sem=sem, ruido=0.03)
    return p, nr, base


# ================================================================ a toca

def toca(v):
    """A toca: a boca funda no meio da cratera (fundo 4,6 m, raio 9,5 m), os espinhos curvos por cima."""
    CHAO[0] = lambda x, z: cratera(x, z, 0.0, 0.0, 4.6, 9.5)
    KA.RELEVO_EXTRA, KA.RELEVO_RAIO = CHAO[0], 16.0
    sem0 = 4100 + v * 500
    m = novo(CARNE, QUIT, BARRO)
    lab = m.parte("Boca", subdiv=1, ruido=0.03, desbaste=0.5, solido=False)
    esp = m.parte("Espinhos", subdiv=1, ruido=0.02, desbaste=0.5)
    resto = m.parte("Restos", subdiv=1, ruido=0.04, desbaste=0.45, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    boca_funda(lab, luz, 0.0, 0.0, 2.3, sem0, fundo=3.4)
    dentes(lab, 0.0, 0.0, 2.3, 13 if v == 0 else 11, sem0 + 20)
    veias_chao(luz, 0.0, 0.0, 3.4, 7.4, 12 if v == 0 else 9, sem0 + 40)
    rng = random.Random(sem0)
    n = 9 if v == 0 else 8
    for k in range(n):  # os espinhos grandes, da borda até por cima da boca
        a = k * TAU / n + rng.uniform(-0.15, 0.15)
        d = V((math.cos(a), 0.0, math.sin(a)))
        r0 = rng.uniform(6.6, 7.6)
        p0 = d * r0
        p0.y = chao(p0.x, p0.z) - 0.5
        alto = rng.uniform(3.6, 5.6) * (1.12 if v == 1 else 1.0)
        p1 = p0 - d * 1.2 + V((0.0, alto * 0.78, 0.0))
        p2 = d * rng.uniform(2.2, 3.4)
        p2.y = p0.y + alto
        espinho(esp, p0 + d * 0.5 - V((0.0, 0.6, 0.0)), p1, p2, rng.uniform(0.5, 0.7), sem0 + 60 + k)
    for k in range(10 if v == 0 else 13):  # os menores, na encosta
        a = rng.uniform(0, TAU)
        d = V((math.cos(a), 0.0, math.sin(a)))
        r0 = rng.uniform(4.2, 5.6)
        p0 = d * r0
        p0.y = chao(p0.x, p0.z) - 0.3
        alto = rng.uniform(1.2, 2.3)
        espinho(esp, p0, p0 - d * 0.3 + V((0.0, alto * 0.7, 0.0)), p0 - d * rng.uniform(0.8, 1.4) +
                V((0.0, alto, 0.0)), rng.uniform(0.18, 0.28), sem0 + 90 + k)
    for k in range(9):  # as cascas de ovo pela encosta
        a = rng.uniform(0, TAU)
        r0 = rng.uniform(3.8, 8.5)
        x, z = math.cos(a) * r0, math.sin(a) * r0
        casca_ovo(resto, (x, chao(x, z) + 0.05, z), rng.uniform(0.32, 0.5), sem0 + 120 + k)
    for k in range(8):  # as placas de quitina soltas
        a = rng.uniform(0, TAU)
        r0 = rng.uniform(5.0, 11.0)
        x, z = math.cos(a) * r0, math.sin(a) * r0
        O.laje(resto, G((x, chao(x, z) + 0.08, z)), rng.uniform(0.45, 0.8), 0.12, QUIT, NADA, lados=6,
               rot=KA.gira(rx=rng.uniform(-25, 25), ry=rng.uniform(0, 360), rz=rng.uniform(-25, 25)),
               sem=sem0 + 140 + k)
    torroes(resto, (0.0, 0.0, 0.0), 7.0, 10.5, 20, sem0 + 160)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((6.0, 0.0, 13.0)), 205.0)
    m.tam, m.alto = 11.0, 6.0
    return m


# ================================================================ a colmeia

def _torre(no, c, h, r0, sem, inclina, flautas=7):
    """Uma torre de barro com as caneluras (`marcos_alta.fuste`), inclinada `inclina` graus para fora."""
    t = O.no("_torre")
    MA.fuste(t, (0.0, 0.0, 0.0), h, MA._r_torre(h, r0, sem, flautas=flautas, flauta=0.16, pe=0.3), BARRO, lados=40,
             passo=0.3, y0=-0.5)
    fora = V((c[0], 0.0, c[2]))
    if fora.length < 0.1 or abs(inclina) < 0.01:
        rot = Matrix.Identity(4)
    else:
        eixo = G(fora.normalized()).cross(CIMA)
        rot = Matrix.Rotation(math.radians(-inclina), 4, eixo)
    O.juntar(no, t, Matrix.Translation(G(c)) @ rot)


def colmeia(v):
    """A colmeia: o cupinzeiro de torres sobre o pé largo, as três bocas em capuz no pé (a 5,4 m, nos ângulos 0, 120
    e 240 graus do jogo) e os respiros acesos nas torres."""
    CHAO[0] = lambda x, z: 0.0
    KA.RELEVO_EXTRA, KA.RELEVO_RAIO = None, 0.0
    sem0 = 5100 + v * 500
    rng = random.Random(sem0)
    m = novo(BARRO, CARNE, QUIT)
    pe = m.parte("Pe", subdiv=1, ruido=0.06, desbaste=0.45)
    tor = m.parte("Torres", subdiv=1, ruido=0.05, desbaste=0.45)
    det = m.parte("Dentes", subdiv=1, ruido=0.02, desbaste=0.5, solido=False)
    resto = m.parte("Restos", subdiv=1, ruido=0.04, desbaste=0.45, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    AA.torno(pe, (0.0, 0.0, 0.0), [(6.2, -0.4), (5.7, 0.5), (4.9, 1.5), (3.9, 2.4), (2.8, 3.1), (1.8, 3.4)], BARRO,
             sem0, lados=64, forma=0.14)
    altos = (13.5, 12.0)
    _torre(tor, (0.0, 0.0, 0.0), altos[v], 2.4, sem0 + 1, 0.0)
    for k in range(3):  # as do lado, entre as bocas
        a = math.pi / 3.0 + k * TAU / 3.0 + rng.uniform(-0.2, 0.2)
        d = V((math.cos(a), 0.0, math.sin(a)))
        _torre(tor, d * rng.uniform(2.4, 2.9), rng.uniform(7.0, 10.5), rng.uniform(1.35, 1.65), sem0 + 10 + k,
               rng.uniform(5.0, 9.0), flautas=6)
        O.bolha(tor, G(d * 1.3 + V((0.0, 2.6, 0.0))), (1.6, 2.4, 1.6), BARRO, NADA, sub=3, ruido=0.2, sem=sem0 + 20 + k)
    for k in range(2 if v == 0 else 3):  # as baixinhas
        a = math.pi / 3.0 + (k * 2 + 1) * TAU / 6.0 + rng.uniform(-0.25, 0.25)
        d = V((math.cos(a), 0.0, math.sin(a)))
        _torre(tor, d * 3.6, rng.uniform(4.0, 5.5), rng.uniform(0.8, 1.0), sem0 + 30 + k, rng.uniform(8.0, 14.0),
               flautas=5)
    for b in range(3):  # as bocas: o capuz, o buraco aceso, o beiço e os dentes
        a = b * TAU / 3.0
        d = V((math.cos(a), 0.0, math.sin(a)))
        O.bolha(pe, G(d * 4.3 + V((0.0, 0.9, 0.0))), (2.1, 2.0, 2.1), BARRO, NADA, sub=4, ruido=0.15,
                sem=sem0 + 40 + b, achata_base=-0.9)
        r = boca_capuz(pe, luz, d * 30.0 + V((0.0, 1.05, 0.0)), V((0.0, 1.05, 0.0)), 2.3, 2.1, 2.2, sem0 + 50 + b)
        if r:
            p, nr, base = r
            for j in range(7):
                t = math.pi * (0.06 + 0.88 * j / 6.0)
                q = p + base @ V((math.cos(t) * 2.3 * 0.6, math.sin(t) * 2.1 * 0.6, 0.05))
                ponta = q + nr * 0.8 + base @ V((math.cos(t) * -0.3, math.sin(t) * -0.3 - 0.35, 0.0))
                O.lamina(det, q, ponta, 0.17, 0.12, QUIT, NADA, lados=5, sem=sem0 + 60 + b * 10 + j)
    for k in range(4):  # os respiros: bocas pequenas viradas para fora, a dois terços das torres
        a = math.pi / 3.0 + k * TAU / 3.0 if k < 3 else math.pi / 3.0 + 0.4
        d = V((math.cos(a), 0.0, math.sin(a)))
        y = rng.uniform(4.0, 6.5) if k < 3 else altos[v] * 0.62
        boca_capuz(tor, luz, d * 30.0 + V((0.0, y, 0.0)), V((0.0, y, 0.0)), 0.8, 0.65, 0.6, sem0 + 80 + k, beira=0.9)
    torroes(resto, (0.0, 0.0, 0.0), 6.4, 9.5, 16, sem0 + 100)
    for k in range(6):  # cascas de ovo na frente das bocas
        a = (k % 3) * TAU / 3.0 + rng.uniform(-0.5, 0.5)
        r0 = rng.uniform(7.0, 9.5)
        casca_ovo(resto, (math.cos(a) * r0, 0.05, math.sin(a) * r0), rng.uniform(0.3, 0.45), sem0 + 120 + k)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((5.0, 0.0, 14.0)), 200.0)
    m.tam, m.alto = 10.0, 13.5
    return m


# ================================================================ a planta gigante

TORCE = V((math.cos(-0.8), 0.0, math.sin(-0.8)))


def espinha_planta():
    """A linha do tronco, a mesma do `Ninhos._planta` com o ângulo 0 (o jogo acha a copa por ela)."""
    lado_t = V((-TORCE.z, 0.0, TORCE.x))
    pts = []
    for i in range(14):
        t = i / 13.0
        lado = TORCE * (math.sin(t * 2.4) * 2.6 + t * 1.2) + lado_t * math.sin(t * 4.0) * 0.8
        pts.append(lado + V((0.0, -1.0 + 22.0 * t, 0.0)))
    return pts


def tronco(no, pts, sem, lados=36):
    """O tronco torcido: os anéis pela curva, com os sulcos da casca girando para cima e o pé alargado."""
    curva = O.catmull(pts, 70)
    qs = O._quadros(curva, CIMA)
    off = V((sem * 1.3, sem * 0.7, sem * 2.1))
    rings = []
    n = len(curva)
    for i, (p, (tg, nr, bn)) in enumerate(zip(curva, qs)):
        t = i / (n - 1)
        base = (2.1 + (0.85 - 2.1) * t) * (1.0 + 0.8 * (1.0 - t) ** 6)
        anel = []
        for k in range(lados):
            a = k * TAU / lados
            sulco = 0.1 * max(0.0, math.cos(9.0 * a + t * 7.0)) ** 2 - 0.05
            ru = 0.06 * noise.fractal(V((math.cos(a) * 1.5, t * 6.0, math.sin(a) * 1.5)) + off, 0.6, 2.0, 3)
            r = base * (1.0 + sulco + ru)
            anel.append(G(p + (nr * math.cos(a) + bn * math.sin(a)) * r))
        rings.append(anel)
    O.aneis(no, rings, CASCA, NADA, tampa0=False, tampa1=True)


def planta(v):
    """A planta gigante: o tronco torcido de 22 m, as raízes em arco, as tocas entre elas (a 4,4 m, nos ângulos 0,6
    e 0,6 + pi), os sacos de ovos na copa e as folhas caídas."""
    bocas = [(math.cos(0.6) * 4.4, math.sin(0.6) * 4.4), (math.cos(0.6 + math.pi) * 4.4, math.sin(0.6 + math.pi) * 4.4)]
    CHAO[0] = lambda x, z: sum(cratera(x, z, bx, bz, 2.4, 4.6) for bx, bz in bocas)
    KA.RELEVO_EXTRA, KA.RELEVO_RAIO = CHAO[0], 12.0
    sem0 = 6100 + v * 500
    rng = random.Random(sem0)
    m = novo(CASCA, CARNE, FOLHA, QUIT)
    tr = m.parte("Tronco", subdiv=1, ruido=0.04, desbaste=0.45)
    rz = m.parte("Raizes", subdiv=1, ruido=0.04, desbaste=0.45)
    lab = m.parte("Bocas", subdiv=1, ruido=0.03, desbaste=0.5, solido=False)
    sac = m.parte("Sacos", subdiv=1, ruido=0.03, desbaste=0.5, solido=False)
    fol = m.parte("Folhas", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    pts = espinha_planta()
    tronco(tr, pts, sem0)
    topo = pts[-1]
    O.bolha(tr, G(topo + V((0.0, 0.3, 0.0))), (1.6, 1.3, 1.6), CASCA, NADA, sub=3, ruido=0.2, sem=sem0 + 1)
    angs = [0.6, 0.6 + math.pi]
    for k in range(8 if v == 0 else 9):  # as raízes em arco, fora das bocas
        a = k * TAU / (8 if v == 0 else 9) + rng.uniform(-0.1, 0.1)
        if any(abs(math.remainder(a - ab, TAU)) < 0.42 for ab in angs):
            continue
        d = V((math.cos(a), 0.0, math.sin(a)))
        p0 = d * 1.4 + V((0.0, rng.uniform(2.2, 3.4), 0.0))
        p1 = d * 4.2 + V((0.0, rng.uniform(2.6, 3.6), 0.0))
        p2 = d * rng.uniform(7.0, 8.6)
        p2.y = chao(p2.x, p2.z) - 0.8
        meio = p1.lerp(p2, 0.5) + V((0.0, 0.5, 0.0))
        rr = rng.uniform(0.8, 1.0)
        O.tubo(rz, O.catmull([G(p0 - d * 0.6 + V((0.0, 0.6, 0.0))), G(p0), G(p1), G(meio), G(p2)], 26),
               lambda u, rr=rr: rr * (1.0 - 0.65 * u) + 0.25, CASCA, NADA, lados=14, ruido=0.12, ruido_escala=1.4,
               sem=sem0 + 10 + k)
    for k in range(5):  # as raízes finas entre as grossas
        a = rng.uniform(0, TAU)
        if any(abs(math.remainder(a - ab, TAU)) < 0.5 for ab in angs):
            continue
        d = V((math.cos(a), 0.0, math.sin(a)))
        p0 = d * 1.8 + V((0.0, 1.2, 0.0))
        p2 = d * rng.uniform(4.5, 6.0)
        p2.y = chao(p2.x, p2.z) - 0.3
        O.tubo(rz, O.catmull([G(p0), G(p0.lerp(p2, 0.5) + V((0.0, 0.7, 0.0))), G(p2)], 16),
               lambda u: 0.35 * (1.0 - 0.6 * u) + 0.1, CASCA, NADA, lados=9, ruido=0.06, sem=sem0 + 30 + k)
    for j, (bx, bz) in enumerate(bocas):  # as tocas entre as raízes
        boca_funda(lab, luz, bx, bz, 1.3, sem0 + 40 + j * 10, fundo=2.6)
        dentes(lab, bx, bz, 1.3, 9, sem0 + 45 + j * 10, alto=0.6)
        veias_chao(luz, bx, bz, 2.0, 4.6, 6, sem0 + 50 + j * 10, grossa=0.08)
    for k in range(5):  # os sacos de ovos pendurados, com as veias acesas
        a = k * TAU / 5.0 + 0.3
        s = rng.uniform(0.8, 1.15)
        p = topo + V((math.cos(a) * 2.0, -1.4 - (k % 2) * 1.1, math.sin(a) * 2.0))
        O.bolha(sac, G(p), (1.2 * s, 1.8 * s, 1.2 * s), CARNE, NADA, sub=3, ruido=0.12, sem=sem0 + 60 + k)
        O.tubo(sac, [G(topo + V((math.cos(a) * 0.6, 0.2, math.sin(a) * 0.6))), G(p + V((0.0, 1.5 * s, 0.0)))],
               [0.25, 0.18], CASCA, NADA, lados=7, sem=sem0 + 70 + k)
        for j in range(5):
            fi = j * TAU / 5.0 + rng.uniform(-0.3, 0.3)
            vp = []
            for i in range(14):
                th = 0.2 + i * 0.055 * math.pi
                if th > 0.85 * math.pi:
                    break
                f2 = fi + 0.35 * noise.noise(V((k * 1.3 + j, i * 0.25, sem0 * 0.01)))
                vp.append(G(p + V((math.sin(th) * math.cos(f2) * 1.2 * s, math.cos(th) * 1.8 * s,
                                   math.sin(th) * math.sin(f2) * 1.2 * s)) * 1.02))
            O.tubo(luz, O.catmull(vp, 24), lambda u: 0.07 * (1.0 - 0.5 * u), BRASA, BRASA_FN, lados=5,
                   sem=sem0 + 80 + k * 5 + j)
    for k in range(7 if v == 0 else 8):  # as folhas que caem da copa
        a = k * TAU / (7 if v == 0 else 8) + rng.uniform(-0.2, 0.2)
        d = V((math.cos(a), 0.0, math.sin(a)))
        comp = rng.uniform(8.5, 12.0)
        fp = []
        for i in range(12):
            t = i / 11.0
            fp.append(G(topo + d * (0.6 + t * comp) + V((0.0, 1.0 + 2.6 * math.sin(t * math.pi * 0.7) - 5.5 * t * t, 0.0))))
        O.tubo(fol, O.catmull(fp, 30), lambda u: 1.2 * math.sin(math.pi * min(u * 1.15 + 0.08, 1.0)) + 0.06, FOLHA,
               NADA, lados=10, secao=(0.08, 1.0), cima=CIMA, ponta=True, sem=sem0 + 100 + k)
        O.tubo(fol, O.catmull(fp, 30)[:26], lambda u: 0.1 * (1.0 - 0.7 * u) + 0.02, CASCA, NADA, lados=6,
               sem=sem0 + 110 + k)
    for k in range(3):  # as folhas velhas no chão
        a = rng.uniform(0, TAU)
        d = V((math.cos(a), 0.0, math.sin(a)))
        c = d * rng.uniform(6.5, 9.5)
        lado = V((-d.z, 0.0, d.x))
        fp = []
        for i in range(10):
            t = i / 9.0
            q = c + lado * (t - 0.5) * rng.uniform(5.0, 6.5) + d * math.sin(t * 2.0) * 0.8
            q.y = chao(q.x, q.z) + 0.1 + 0.25 * math.sin(t * math.pi)
            fp.append(G(q))
        O.tubo(fol, O.catmull(fp, 22), lambda u: 0.9 * math.sin(math.pi * min(u * 1.1 + 0.05, 1.0)) + 0.05, FOLHA,
               NADA, lados=10, secao=(0.08, 1.0), cima=CIMA, ponta=True, sem=sem0 + 130 + k)
    for k in range(5):  # cascas de ovo perto das tocas
        bx, bz = bocas[k % 2]
        a = rng.uniform(0, TAU)
        x, z = bx + math.cos(a) * rng.uniform(2.5, 4.0), bz + math.sin(a) * rng.uniform(2.5, 4.0)
        casca_ovo(sac, (x, chao(x, z) + 0.05, z), rng.uniform(0.3, 0.42), sem0 + 140 + k, pele=CARNE)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((6.0, 0.0, 15.0)), 200.0)
    m.tam, m.alto = 11.0, 22.0
    return m


TIPOS = {"toca": toca, "colmeia": colmeia, "planta": planta}


def previa(so=()):
    for tipo, fn in TIPOS.items():
        if so and tipo not in so:
            continue
        for v in (0, 1):
            m = fn(v)
            KA.fotografar(m, BIOMA_PREVIA[tipo], SAIDA, "%s_%d" % (tipo, v), so=("heroi",))
    KA.RELEVO_EXTRA = None


def jogo(so=()):
    for tipo, fn in TIPOS.items():
        if so and tipo not in so:
            continue
        for v in (0, 1):
            m = fn(v)
            m.alvo, m.col_alvo = ALVO[tipo], COL_ALVO
            KA.exportar(m, os.path.join(RAIZ, "assets", "ninhos", "%s_%d.glb" % (tipo, v)))
    KA.RELEVO_EXTRA = None


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if args and args[0] == "jogo":
        jogo(args[1:])
    else:
        previa(args[1:] if args else ())


if __name__ == "__main__":
    main()
