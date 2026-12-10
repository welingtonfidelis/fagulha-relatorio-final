#!/usr/bin/env python3
"""Os marcos da floresta, do alagado e do gelo em alta (relatório §239), pelo kit dos marcos em alta
(tools/kit_alta.py), como a ossada do deserto (tools/ossada_alta.py, §237–§238). Cada marco tem três caminhos de
composição para a folha, renderizados no Cycles; o escolhido vai para o jogo.

- A colmeia (floresta): A a catedral (a torre com as caneluras e as torres grudadas), B a colmeia aberta (quebrada,
  com os favos à mostra e a ponta caída), C as cúpulas (o ninho de montes ligados por túneis, com a boca grande).
- Os monólitos (alagado): A o círculo (com dois pórticos), B a avenida (as duas filas até o portal meio afundado),
  C o tombado (o monólito colossal caído e partido, com os sinais para cima).
- O bicho sob o lago (gelo): A a garra, B as costas (as placas do dorso furando o gelo em fila), C a cabeça (as
  mandíbulas e os olhos saindo do gelo).

Rodar: /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/marcos_alta.py
       -- colmeia [A B C]      →  tools/capturas/marcos_alta/colmeia_<caminho>_<vista>.png e a folha
       -- jogo colmeia A       →  assets/lugares/floresta/marco.glb
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import kit_alta as KA  # noqa: E402
import kit_organico as O  # noqa: E402
import rascunhos_biomas as rb  # noqa: E402
import rascunhos_lugares as rl  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "marcos_alta")
L, G, Fl, A = rl.L, rb.G, rb.F, rb.A
V = Vector
R = math.radians
gira = KA.gira


# ================================================================ comum


def fuste(no, c, h, raio, pele, lados=48, passo=0.32, y0=-0.5, tampa=True):
    """A torre (ou cúpula) torneada: os anéis de `y0` até `h`, o raio de cada ponto por `raio(y, ângulo)`."""
    n = max(4, int((h - y0) / passo))
    rings = []
    for j in range(n + 1):
        y = y0 + (h - y0) * j / n
        anel = []
        for k in range(lados):
            a = k * math.tau / lados
            r = raio(y, a)
            anel.append(V((c[0] + math.cos(a) * r, y, c[2] + math.sin(a) * r)))
        rings.append(anel)
    O.aneis(no, rings, pele, KA_NADA, tampa0=False, tampa1=tampa)


KA_NADA = O.cor_fn("#ffffff")  # (a cor das peles vem das máscaras)


def furar(t, p, nr, w, hh):
    """Tira do bmesh `t` as faces dentro da elipse (`w` de largura, `hh` de altura) em volta de `p`, na face de
    normal `nr`."""
    base = nr.to_track_quat("Z", "Y").to_matrix()
    inv = base.transposed()
    fora = []
    for f in t.faces:
        q = inv @ (f.calc_center_median() - p)
        if (q.x / (w * 0.5)) ** 2 + (q.y / (hh * 0.5)) ** 2 < 1.0 and abs(q.z) < 0.6 * max(w, hh):
            fora.append(f)
    bmesh.ops.delete(t, geom=fora, context="FACES")


def buraco(no, de, para, w, hh, fundo, pele, cor_dentro, noite, sem, beira=1.0):
    """O buraco na superfície do nó (o raio de `de` para `para` acha o lugar): as faces tiradas, o escuro de dentro
    (o `noite_*`, que acende) e a beira torta, mais grossa em cima. Devolve o ponto e a normal."""
    achou = O.superficie(no.bm, de, V(para) - V(de))
    if not achou:
        return None
    p, nr = achou
    furar(no.bm, p, nr, w, hh)
    base = nr.to_track_quat("Z", "Y").to_matrix()
    mat = O.material("noite_" + cor_dentro.lstrip("#"), noite)
    # o fundo: a metade de trás de uma bola, virada do avesso (a concha que se vê pelo furo, na própria sombra)
    b = O.no("_fundo")
    escuro = O.cor_fn("#120907", 0.95)  # (no jogo não há a sombra do Cycles lá dentro: o fundo vem escuro de dia)
    O.bolha(b, p + nr * 0.1, (w * 0.6, hh * 0.6, fundo), mat, escuro, sub=3, ruido=0.1, sem=sem, rot=base.to_4x4())
    inv = base.transposed()
    bmesh.ops.delete(b.bm, geom=[f for f in b.bm.faces if (inv @ (f.calc_center_median() - p)).z > -0.02],
                     context="FACES")
    bmesh.ops.reverse_faces(b.bm, faces=b.bm.faces)
    O.juntar(no, b)
    pts, raios = [], []
    for j in range(25):
        t = j * math.tau / 24
        r = 1.0 + 0.14 * noise.noise(V((math.cos(t) * 2.0, math.sin(t) * 2.0, sem * 0.37)))
        y = max(math.sin(t), -0.6)
        pts.append(p + base @ V((math.cos(t) * w * 0.53 * r, y * hh * 0.53 * r, 0.02)))
        raios.append(beira * (0.07 + 0.05 * w) * (0.7 + 0.6 * (0.5 + 0.5 * math.sin(t))) * r)
    pts[-1], raios[-1] = pts[0], raios[0]
    O.tubo(no, pts, raios, pele, KA_NADA, lados=8, cima=nr, sem=sem, ruido=0.03)
    return p, nr


def subida(c, raio, h, sem, a0=None, ate=None):
    """A trepadeira que sobe torta pela parede: do chão até `ate` (uma fração de `h`), virando devagar para um lado e
    para o outro. `raio(y, a)` dá a parede."""
    rng = random.Random(sem)
    a = rng.uniform(0, math.tau) if a0 is None else a0
    topo = h * (ate if ate is not None else rng.uniform(0.45, 0.85))
    pts = []
    y, k = -0.2, 0
    vira = rng.choice((-1, 1)) * rng.uniform(0.04, 0.12)
    while y < topo:
        pts.append(V((c[0], y, c[2])) + V((math.cos(a), 0, math.sin(a))) * (raio(y, a) + 0.2))
        y += 0.9
        a += vira + 0.18 * noise.noise(V((sem * 0.3, y * 0.15, 0.0)))
        k += 1
    return pts


def cipo(no, pts, raio, sem, folhas=5):
    """A trepadeira pela curva, com as folhas."""
    folha = O.cor_fn(Fl["folha"], 0.7, gasto=Fl["musgo"], gasto_escala=1.5, sem=sem)
    caule = O.cor_fn(Fl["musgo"], 0.8, gasto=Fl["tronco2"], gasto_escala=0.8, sem=sem)
    curva = O.catmull(pts, 40)
    O.tubo(no, curva, lambda u: raio * (1.0 - 0.5 * u), "pecas", caule, lados=7, sem=sem)
    for i in range(3, len(curva) - 2, folhas):
        p = curva[i]
        tg = (curva[i + 1] - curva[i - 1]).normalized()
        fora = V((p.x, 0.0, p.z)).normalized() if V((p.x, 0.0, p.z)).length > 0.1 else V((0, 0, 1))
        for s in (-1, 1):
            ponta = p + fora * 0.45 + tg.cross(V((0, 1, 0))).normalized() * s * 0.8 + V((0, -0.2, 0))
            O.lamina(no, p + fora * 0.08, ponta, 0.48, 0.05, "pecas", folha, lados=5, sem=sem + i * 3 + s)


def caminhos(nome):
    return MARCOS[nome][2]


# ================================================================ a colmeia (floresta)

TOCA = L["toca"]
TOCA_NOITE = rl.NOITE_COR[TOCA]
PELE_C = O.material("alto_colmeia")


def _masc_colmeia(co, nr):
    camada = (co.y / 1.35) % 1.0
    n = noise.fractal(co * 0.12 + V((3.0, 1.0, 7.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, 0.8 * O.suave(0.72, 0.95, 1.0 - camada) + O.suave(0.05, 0.35, n) * 0.6))
    musgo = O.suave(0.15, 0.6, nr.y) * O.suave(-0.15, 0.25, noise.fractal(co * 0.35 + V((9.0, 0, 2.0)), 0.6, 2.0, 3))
    musgo = max(musgo, 0.45 * O.suave(3.0, 0.5, co.y) * O.suave(-0.1, 0.3, noise.noise(co * 0.6)))
    pe = 1.0 - O.suave(-0.3, 1.2, co.y)
    return (r, min(1.0, musgo), pe)


def _r_torre(h, r0, sem, flautas=7, flauta=0.16, pe=0.35):
    off = V((sem * 3.1, sem * 0.7, sem * 1.9))

    def raio(y, a):
        f = max(0.0, min(1.0, y / h))
        b = r0 * (1.0 - 0.84 * f ** 1.15) + 0.2
        fl = 1.0 + flauta * max(0.0, math.cos(flautas * a + 0.15 * y + sem)) ** 3 * (1.0 - 0.5 * f)
        camada = (max(y, 0.0) / 1.35) % 1.0
        lip = 1.0 + 0.075 * (1.0 - camada) ** 3
        ru = 1.0 + 0.06 * noise.fractal(V((math.cos(a) * 1.6, y * 0.22, math.sin(a) * 1.6)) + off, 0.6, 2.0, 3)
        base = 1.0 + pe * O.suave(1.6, -0.3, y)
        return b * fl * lip * ru * base
    return raio


def _r_cupula(h, r0, sem):
    off = V((sem * 2.3, sem * 1.1, sem * 0.4))

    def raio(y, a):
        f = max(0.0, min(1.0, y / h))
        b = r0 * max(0.04, (1.0 - f ** 1.7)) ** 0.62
        camada = (max(y, 0.0) / 1.1) % 1.0
        lip = 1.0 + 0.05 * (1.0 - camada) ** 3
        fl = 1.0 + 0.08 * max(0.0, math.cos(9 * a + sem)) ** 3
        ru = 1.0 + 0.07 * noise.fractal(V((math.cos(a) * 1.4, y * 0.25, math.sin(a) * 1.4)) + off, 0.6, 2.0, 3)
        base = 1.0 + 0.2 * O.suave(1.0, -0.3, y)
        return b * lip * fl * ru * base
    return raio


def _tocas(no, c, h, quantas, w0, sem, y_de=0.18, y_ate=0.78):
    for j in range(quantas):
        y = h * (y_de + (y_ate - y_de) * j / max(1, quantas - 1))
        a = sem * 0.7 + j * 2.4
        d = V((math.cos(a), 0.0, math.sin(a)))
        w = w0 * (1.0 - 0.35 * j / max(1, quantas))
        buraco(no, V((c[0], y, c[2])) + d * 30.0, (c[0], y, c[2]), w, w * 0.75, w * 0.9, PELE_C, TOCA, TOCA_NOITE,
               sem + j)


def _torroes(no, sem, n, r_de, r_ate):
    rng = random.Random(sem)
    for k in range(n):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(r_de, r_ate)
        s = rng.uniform(0.35, 1.0)
        O.bolha(no, (math.cos(a) * d, 0.0, math.sin(a) * d), (s * 1.2, s * 0.8, s), PELE_C, KA_NADA, sub=2,
                ruido=0.3, sem=sem + k, achata_base=0.0)


def colmeia_a():
    """A catedral: a torre alta com as caneluras e três torres grudadas, as tocas, as trepadeiras e a boca no pé."""
    m = KA.Marco()
    m.mascara["alto_colmeia"] = _masc_colmeia
    t = m.parte("Torre", subdiv=1, ruido=0.08, desbaste=0.45)
    fuste(t, (0, 0, 0), 28.0, _r_torre(28.0, 7.0, 1), PELE_C)
    for k, (a, dd, h, r0) in enumerate(((0.9, 4.4, 17.0, 2.9), (2.7, 4.6, 13.0, 2.5), (4.5, 4.2, 10.0, 2.1))):
        c = (math.cos(a) * dd, 0.0, math.sin(a) * dd)
        fuste(t, c, h, _r_torre(h, r0, 10 + k, flautas=5, flauta=0.12, pe=0.25), PELE_C, lados=32)
    _tocas(t, (0, 0, 0), 28.0, 8, 1.7, 40)
    # a boca no pé, de frente (o ponto de leitura)
    b = m.parte("Boca", subdiv=1, ruido=0.1, desbaste=0.45)
    O.bolha(b, (0.0, 0.0, 8.0), (4.6, 3.4, 3.8), PELE_C, KA_NADA, sub=4, ruido=0.18, sem=7, achata_base=-0.2)
    buraco(b, (0.0, 1.3, 30.0), (0.0, 1.3, 8.0), 3.4, 2.5, 3.0, PELE_C, TOCA, TOCA_NOITE, 77, beira=1.3)
    for k, (x, z, h, r0) in enumerate(((-11.0, -3.0, 6.0, 3.6), (10.0, -7.0, 5.0, 3.0), (-7.0, 10.0, 3.5, 2.4))):
        fuste(b, (x, 0.0, z), h, _r_cupula(h, r0, 20 + k), PELE_C, lados=32, passo=0.35)
    _torroes(b, 90, 14, 10.0, 19.0)
    v = m.parte("Cipos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    raio = _r_torre(28.0, 7.0, 1)
    for k in range(6):
        cipo(v, subida((0, 0, 0), raio, 28.0, 500 + k * 7, a0=k * 1.05 + 0.3), 0.2, 500 + k)
    m.leitura = V((0.0, 0.0, 15.0))
    m.sonda = (V((4.0, 0.0, 17.5)), 200.0)
    m.tam, m.alto = 18.0, 28.0
    return m


def favos(no, raio, recuo, a_de, a_ate, y_de, y_ate, s, fora_fn, sem, alto=0.45):
    """Os favos forrando a parede de dentro (o raio `raio(y, a) - recuo`): as células de seis lados (pontudas em
    cima), com o fundo escuro, das `a_de` às `a_ate` (radianos) e de `y_de` a `y_ate`. `fora_fn(a, y)`: True onde
    não vai célula (a brecha)."""
    rng = random.Random(sem)
    paredes, fundos = bmesh.new(), bmesh.new()
    passo_y, passo_u = 1.5 * s, math.sqrt(3.0) * s
    fila = 0
    y0 = y_de
    while y0 < y_ate:
        r_med = raio(y0, (a_de + a_ate) * 0.5) - recuo
        n = int((a_ate - a_de) * r_med / passo_u)
        for k in range(n):
            a0 = a_de + (k + 0.5 * (fila % 2)) * passo_u / r_med
            if fora_fn(a0, y0):
                continue
            fundo = alto * rng.uniform(0.8, 1.2)
            aneis = []
            for esc, dentro in ((1.0, 0.0), (1.0, fundo), (0.78, fundo), (0.62, 0.04)):
                anel = []
                for q in range(6):
                    t = math.radians(90.0 + 60.0 * q)
                    ay = a0 + math.cos(t) * s * esc / r_med
                    yy = y0 + math.sin(t) * s * esc
                    rr = raio(yy, ay) - recuo - dentro
                    anel.append(V((math.cos(ay) * rr, yy, math.sin(ay) * rr)))
                aneis.append(anel)
            vs = [[paredes.verts.new(p) for p in a] for a in aneis]
            for a, b in zip(vs, vs[1:]):
                for q in range(6):
                    paredes.faces.new((a[q], a[(q + 1) % 6], b[(q + 1) % 6], b[q]))
            fundos.faces.new([fundos.verts.new(p) for p in aneis[-1]])
        y0 += passo_y
        fila += 1
    for t in (paredes, fundos):
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        t.normal_update()
        # (as faces viradas para o eixo da torre: o recalc pode inverter as abertas)
        for f in t.faces:
            c = f.calc_center_median()
            if f.normal.dot(V((-c.x, 0.0, -c.z))) < 0:
                f.normal_flip()
    O.anexar(no, paredes, PELE_C, KA_NADA, smooth=False)
    O.anexar(no, fundos, O.material("noite_" + TOCA.lstrip("#"), TOCA_NOITE), O.cor_fn(TOCA, 0.95), smooth=False)


def colmeia_b():
    """A colmeia aberta: a torre com a ponta quebrada (caída do lado) e a parede da frente desabada, mostrando os
    favos que forram o lado de dentro."""
    m = KA.Marco()
    m.mascara["alto_colmeia"] = _masc_colmeia
    h, r0, corte, grosso = 26.0, 7.4, 17.0, 0.9
    raio = _r_torre(h, r0, 3)
    rng = random.Random(5)
    frente = math.pi / 2  # (+z: a brecha olha para a leitura)
    b_y, b_alto, b_larg = 7.5, 12.5, 9.5

    def na_brecha(a, y, folga=0.0):
        da = (a - frente + math.pi) % math.tau - math.pi
        u = da * (raio(y, a) - grosso * 0.5)
        return (u / (b_larg * 0.5 + folga)) ** 2 + ((y - b_y) / (b_alto * 0.5 + folga)) ** 2 < 1.0
    t = m.parte("Torre", subdiv=1, ruido=0.08, desbaste=0.45)
    lados, n = 64, int((corte + 0.5) / 0.3)
    fora, dentro = [], []
    quebra = [corte + 1.6 * noise.fractal(V((math.cos(k * math.tau / lados) * 1.3, 0.0,
                                                 math.sin(k * math.tau / lados) * 1.3)), 0.7, 2.0, 3)
              + 1.4 * math.sin(k * math.tau / lados + 0.6) for k in range(lados)]
    for j in range(n + 1):
        f = j / n
        anel, anel2 = [], []
        for k in range(lados):
            a = k * math.tau / lados
            y = -0.5 + (quebra[k] + 0.5) * f
            r = raio(y, a)
            anel.append(V((math.cos(a) * r, y, math.sin(a) * r)))
            anel2.append(V((math.cos(a) * (r - grosso), y, math.sin(a) * (r - grosso))))
        fora.append(anel)
        dentro.append(anel2)
    O.aneis(t, fora, PELE_C, KA_NADA, tampa0=False, tampa1=False)
    O.aneis(t, list(reversed(dentro)), PELE_C, KA_NADA, tampa0=False, tampa1=False)
    O.aneis(t, [fora[-1], dentro[-1]], PELE_C, KA_NADA, tampa0=False, tampa1=False)
    # a brecha: tira a parede (as duas faces) e põe a beira quebrada, grossa e torta
    tira = []
    for f in t.bm.faces:
        c = f.calc_center_median()
        if c.y > -0.3 and na_brecha(math.atan2(c.z, c.x), c.y):
            tira.append(f)
    bmesh.ops.delete(t.bm, geom=tira, context="FACES")
    beira, raios_b = [], []
    for k in range(49):
        q = k * math.tau / 48
        y = b_y + math.sin(q) * b_alto * 0.5
        if y < 0.2:
            y = 0.2 + 0.25 * math.sin(q * 3.0)
        r_m = raio(y, frente) - grosso * 0.5
        a = frente + math.cos(q) * b_larg * 0.5 / r_m
        rr = raio(y, a) - grosso * 0.5
        beira.append(V((math.cos(a) * rr, y, math.sin(a) * rr)))
        raios_b.append(0.5 + 0.45 * noise.fractal(V((q * 1.3, 0.3, 5.0)), 0.7, 2.0, 3) ** 2 * 2.0)
    beira[-1], raios_b[-1] = beira[0], raios_b[0]
    O.tubo(t, beira, raios_b, PELE_C, KA_NADA, lados=8, cima=(0, 1, 0), ruido=0.22, ruido_escala=1.6, sem=31)
    for k in range(0, 48, 3):  # os cacos presos na beira
        if rng.random() < 0.6:
            O.bolha(t, beira[k] + V((0, 0.1, 0)), (0.6 + 0.5 * rng.random(), 0.4 + 0.3 * rng.random(),
                                                   0.5 + 0.4 * rng.random()), PELE_C, KA_NADA, sub=2, ruido=0.3,
                    sem=300 + k)
    _tocas(t, (0, 0, 0), corte, 3, 1.5, 61, y_de=0.25, y_ate=0.7)
    # os favos por dentro, e o chão de dentro
    fv = m.parte("Favos", subdiv=0, ruido=0.0, desbaste=0.7, solido=False)
    favos(fv, raio, grosso, 0.0, math.tau, 0.4, corte - 1.5, 0.62, lambda a, y: na_brecha(a, y, 0.6), 9)
    O.bolha(fv, (0.0, -0.2, 0.0), (raio(0.0, 0.0) - grosso, 0.6, raio(0.0, 0.0) - grosso), PELE_C, KA_NADA, sub=3,
            ruido=0.1, sem=12)
    # a ponta caída do lado, fechada
    p = m.parte("Ponta", subdiv=1, ruido=0.08, desbaste=0.45)
    anel_p = []
    n2 = int((h - corte) / 0.3)
    for j in range(n2 + 1):
        y = corte + (h - corte) * j / n2
        a1 = []
        for k in range(lados):
            a = k * math.tau / lados
            yq = y + (0.0 if j else 1.2 * noise.noise(V((math.cos(a), 0.5, math.sin(a))) * 1.5))
            r = raio(yq, a)
            a1.append(V((math.cos(a) * r, yq - corte, math.sin(a) * r)))
        anel_p.append(a1)
    O.aneis(p, anel_p, PELE_C, KA_NADA, tampa0=True, tampa1=True)
    rb0 = raio(corte, 0.0)
    bmesh.ops.transform(p.bm, matrix=Matrix.Translation((10.5, rb0 * 0.8, -2.0)) @ gira(ry=-30.0) @ gira(rz=-96.0),
                        verts=p.bm.verts)
    # o entulho que caiu da brecha, e os torrões
    c = m.parte("Pedacos", subdiv=1, ruido=0.1, desbaste=0.45)
    for k in range(14):
        a = frente + rng.uniform(-0.7, 0.7)
        d = rng.uniform(5.0, 12.0)
        s_ = rng.uniform(0.5, 1.6)
        O.bolha(c, (math.cos(a) * d, 0.0, math.sin(a) * d), (s_ * 1.3, s_ * 0.8, s_), PELE_C, KA_NADA, sub=2,
                ruido=0.35, sem=200 + k, achata_base=-0.1)
    _torroes(c, 91, 10, 12.0, 20.0)
    v = m.parte("Cipos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    for k in range(4):
        cipo(v, subida((0, 0, 0), raio, corte, 520 + k * 7, a0=frente + 1.3 + k * 1.1, ate=0.9), 0.2, 520 + k)
    m.leitura = V((0.0, 0.0, 15.0))
    m.sonda = (V((3.5, 0.0, 17.5)), 190.0)
    m.tam, m.alto = 20.0, 17.0
    return m


def colmeia_c():
    """As cúpulas: o ninho de montes de barro ligados por túneis, com a boca grande na frente."""
    m = KA.Marco()
    m.mascara["alto_colmeia"] = _masc_colmeia
    t = m.parte("Cupulas", subdiv=1, ruido=0.1, desbaste=0.45)
    cups = [((0.0, 0.0, 4.0), 12.0, 8.5, 1), ((-10.0, 0.0, -6.0), 9.0, 6.0, 2), ((9.0, 0.0, -9.0), 8.0, 5.5, 3),
            ((-15.0, 0.0, 6.0), 6.0, 4.2, 4), ((14.0, 0.0, 3.0), 5.5, 4.0, 5), ((0.0, 0.0, -17.0), 15.0, 7.5, 6)]
    for c, h, r0, sem in cups:
        fuste(t, c, h, _r_cupula(h, r0, sem), PELE_C, lados=48, passo=0.3, tampa=True)
    # a boca, na cúpula da frente (o ponto de leitura)
    buraco(t, (0.0, 2.2, 40.0), (0.0, 2.2, 4.0), 4.6, 3.6, 4.5, PELE_C, TOCA, TOCA_NOITE, 70, beira=1.5)
    for k, (c, h, r0, sem) in enumerate(cups[1:]):
        _tocas(t, c, h, 2, 1.3, 80 + k * 5, y_de=0.3, y_ate=0.6)
    # os túneis de barro entre as cúpulas, em arco
    for i, j in ((0, 1), (0, 2), (1, 5), (2, 5), (1, 3), (2, 4), (0, 5)):
        a, b = V(cups[i][0]), V(cups[j][0])
        d = (b - a)
        meio = (a + b) * 0.5 + V((0, 4.5 + 0.15 * d.length, 0))
        pts = O.catmull([a + d * 0.22 + V((0, 2.0, 0)), meio, b - d * 0.22 + V((0, 2.0, 0))], 30)
        O.tubo(t, pts, lambda u: 1.1 + 0.25 * math.sin(u * 9.0), PELE_C, KA_NADA, lados=14, ruido=0.12, sem=i * 9 + j)
    _torroes(t, 92, 18, 13.0, 24.0)
    v = m.parte("Cipos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    for k, (c, h, r0, sem) in enumerate(cups[:4]):
        cipo(v, subida(c, _r_cupula(h, r0, sem), h, 540 + k * 7, a0=1.0 + k * 1.3), 0.2, 540 + k)
    m.leitura = V((0.0, 0.0, 16.0))
    m.sonda = (V((3.5, 0.0, 19.0)), 195.0)
    m.tam, m.alto = 22.0, 15.0
    return m


# ================================================================ os monólitos (alagado)

GLIFO = L["glifo0"]
GLIFO_NOITE = rl.NOITE_COR[GLIFO]
PELE_P = O.material("alto_pedra")


def _masc_pedra(co, nr):
    n = noise.fractal(co * 0.1 + V((1.0, 4.0, 2.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(-0.1, 0.3, n) + 0.6 * O.suave(0.3, 0.8, nr.y)))
    limo = 0.85 * O.suave(1.8, 0.4, co.y) * O.suave(-0.3, 0.2, noise.fractal(co * 0.5, 0.6, 2.0, 2) + 0.1)
    limo = max(limo, 0.7 * O.suave(0.55, 0.9, nr.y) * O.suave(-0.1, 0.3, noise.noise(co * 0.4 + V((5, 0, 0)))))
    escorre = O.suave(0.25, 0.6, noise.noise(V((co.x * 1.8, co.y * 0.12, co.z * 1.8))))
    limo = max(limo, 0.35 * escorre * O.suave(6.0, 1.0, co.y))
    pe = 1.0 - O.suave(-0.6, 0.35, co.y)
    return (r, min(1.0, limo), pe)


def laje(no, w, d, h, y0, sem, perfil=None, lados=32, cortes=40, lasca=1.0, pele=None):
    """A lâmina de pedra: afina para cima, gasta nas quinas, com o topo lascado e torto e as lascas tiradas das quinas.
    No próprio eixo: a base em `y0`, a face dos sinais em +z."""
    rng = random.Random(sem)
    perfil = perfil or ((0.0, 1.0, 1.0, 0.0), (0.5, 0.96, 0.95, 0.03), (0.85, 0.84, 0.86, 0.06),
                        (1.0, 0.55, 0.72, 0.22 * rng.choice((-1, 1))))

    def em(fy):
        for a, b in zip(perfil, perfil[1:]):
            if fy <= b[0]:
                t = (fy - a[0]) / (b[0] - a[0])
                return [x + (y - x) * t for x, y in zip(a[1:], b[1:])]
        return list(perfil[-1][1:])
    off = V((sem * 3.0, sem * 0.7, sem * 5.0))
    lascas = [(rng.uniform(0, 1), rng.randrange(lados), rng.uniform(0.25, 0.6)) for _ in range(int(5 * lasca))]
    rings = []
    for j in range(cortes + 1):
        fy = j / cortes
        fw, fd, dx = em(fy)
        hw, hd = w * fw / 2, d * fd / 2
        anel = []
        for k in range(lados):
            a = k * math.tau / lados + math.pi / lados
            ca, sa = math.cos(a), math.sin(a)
            x = hw * math.copysign(abs(ca) ** 0.3, ca)
            z = hd * math.copysign(abs(sa) ** 0.3, sa)
            y = y0 + h * fy
            if j == cortes:
                y += 0.5 * h / 12.0 * (rng.random() - 0.5) - 0.3 * x / max(hw, 0.1) * (1 if dx > 0 else -1)
            p = V((x + dx * w, y, z))
            nr = V((ca, 0.0, sa))
            corte = 0.0
            for fy0, k0, fundo in lascas:
                dk = min(abs(k - k0), lados - abs(k - k0))
                corte = max(corte, fundo * max(0.0, 1.0 - dk / 2.5) * max(0.0, 1.0 - abs(fy - fy0) / 0.12))
            p += nr * (0.1 * noise.fractal(p * 0.6 + off, 0.75, 2.0, 4) - corte)
            anel.append(p)
        rings.append(anel)
    O.aneis(no, rings, pele or PELE_P, KA_NADA, tampa0=False)


def sinais(no, alvo, quantos, w, y_de, y_ate, sem, minimo_y=0.6, face=1.0):
    """Os sinais entalhados na face +z (ou -z, com `face` -1) da pedra `alvo` (bmesh no lugar): as barras e os traços,
    fundos (escuros de dia, acesos de noite)."""
    rng = random.Random(sem)
    mat = O.material("noite_" + GLIFO.lstrip("#"), GLIFO_NOITE)
    fn = O.cor_fn(GLIFO, 0.6)
    alvo = KA.denso(alvo, 1, 0.0)  # (a pedra como fica no jogo, sem o relevo do ruído, que mexe só ±3 cm)
    for k in range(quantos):
        y = y_de + (y_ate - y_de) * k / max(1, quantos)
        if y < minimo_y:
            continue
        gw = w * rng.uniform(0.25, 0.5)
        x = rng.uniform(-0.18, 0.18) * w
        tracos = [(x, y, gw, 0.16)]
        if rng.random() < 0.7:
            tracos.append((x + gw * 0.55, y + 0.25, 0.16, 0.5))
        if rng.random() < 0.5:
            tracos.append((x - gw * 0.55, y - 0.22, 0.16, 0.36))
        if rng.random() < 0.4:
            tracos.append((x, y + 0.42, gw * 0.35, 0.12))
        for tx, ty, sw, sh in tracos:
            achou = O.superficie(alvo, (tx, ty, 8.0 * face), (0.0, 0.0, -face))
            if not achou:
                continue
            p, nr = achou
            t = bmesh.new()
            bmesh.ops.create_cube(t, size=1.0)
            bmesh.ops.scale(t, vec=V((sw, sh, 0.04)), verts=t.verts)
            bmesh.ops.transform(t, matrix=Matrix.Translation(p + nr * 0.026) @ nr.to_track_quat("Z", "Y").to_matrix()
                                .to_4x4(), verts=t.verts)
            O.anexar(no, t, mat, fn, smooth=False)
    alvo.free()


def pedra(m, corpo, glifos, w, d, h, y0, sem, matriz, n_sinais=5, perfil=None, sinais_de=0.12, sinais_ate=0.74,
          face=1.0):
    """Uma lâmina com os sinais, montada à parte e posta no lugar (`matriz`)."""
    p = O.no("_p")
    laje(p, w, d, h, y0, sem, perfil=perfil)
    g = O.no("_g")
    if n_sinais:
        sinais(g, p.bm, n_sinais, w, y0 + h * sinais_de, y0 + h * sinais_ate, sem, face=face)
    O.juntar(corpo, p, matriz)
    O.juntar(glifos, g, matriz)


def passos(no, c, raio, n, sem, larg=1.0):
    """As pedras de passar, meio na água, em roda (ou em fila, com `raio` 0 e `c` uma lista)."""
    rng = random.Random(sem)
    lugares = c if raio == 0 else [(c[0] + math.cos(k * math.tau / n) * raio, 0.0,
                                    c[2] + math.sin(k * math.tau / n) * raio) for k in range(n)]
    for k, q in enumerate(lugares):
        a = rng.uniform(0, 360)
        O.bolha(no, (q[0], 0.05, q[2]), (larg * rng.uniform(0.85, 1.15), 0.4, larg * rng.uniform(0.7, 0.95)), PELE_P,
                KA_NADA, sub=2, ruido=0.18, sem=sem + k, achata_base=-0.25, rot=gira(ry=a))


def ilha(no, c, rx, rz, sem):
    O.bolha(no, (c[0], -0.6, c[2]), (rx, 0.95, rz), PELE_P, KA_NADA, sub=3, ruido=0.25, sem=sem, achata_base=-0.2)


def monolitos_a():
    """O círculo: as nove lâminas em roda, afundadas na lama, com dois pórticos (a verga em cima de duas), e o altar
    com os sinais na ilha do meio."""
    m = KA.Marco()
    m.mascara["alto_pedra"] = _masc_pedra
    corpo = m.parte("Pedras", subdiv=1, ruido=0.06, desbaste=0.4)
    glifos = m.parte("Sinais", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(24)
    n, raio = 10, 15.0
    portico = {2, 7}  # (a pedra k e a k+1 seguram a verga)
    hs = {}
    for k in range(n):
        a = k * math.tau / n + 0.15
        c = V((math.cos(a) * raio, 0.0, math.sin(a) * raio))
        em_portico = k in portico or (k - 1) in portico
        h = 12.0 if em_portico else rng.uniform(9.0, 15.5)
        hs[k] = h
        rx, rz = (0.0, 0.0) if em_portico else (rng.uniform(-10, 6), rng.uniform(-6, 6))
        if k == 5:
            rx, rz = -24.0, 8.0  # (uma caindo para fora)
        perfil = ((0.0, 1.0, 1.0, 0.0), (0.6, 0.97, 0.96, 0.0), (1.0, 0.86, 0.9, 0.0)) if em_portico else None
        pedra(m, corpo, glifos, 3.0, 1.3, h + 3.5, -3.5, 60 + k,
              Matrix.Translation(c) @ gira(ry=-math.degrees(a) - 90.0) @ gira(rx=rx, rz=rz), perfil=perfil)
    for k in portico:  # as vergas
        a1, a2 = k * math.tau / n + 0.15, (k + 1) * math.tau / n + 0.15
        c1 = V((math.cos(a1) * raio, 0.0, math.sin(a1) * raio))
        c2 = V((math.cos(a2) * raio, 0.0, math.sin(a2) * raio))
        meio = (c1 + c2) * 0.5
        comp = (c2 - c1).length + 3.6
        p = O.no("_v")
        laje(p, 1.6, 1.4, comp, -comp * 0.5, 90 + k, perfil=((0.0, 1.0, 1.0, 0.0), (1.0, 1.0, 1.0, 0.0)),
             lasca=1.6)
        rumo = math.degrees(math.atan2(c2.z - c1.z, c2.x - c1.x))
        O.juntar(corpo, p, Matrix.Translation(meio + V((0, 12.0 + 0.6, 0))) @ gira(ry=-rumo) @ gira(rz=90.0)
                 @ gira(rx=4.0))
    # a ilha de lama no meio, o altar com os sinais em cima (o ponto de leitura) e as pedras de passar
    ilha(corpo, (0.0, 0.0, 0.0), 6.5, 5.5, 5)
    pedra(m, corpo, glifos, 4.2, 2.4, 2.2, -0.2, 99, Matrix.Translation((0.0, 0.0, 1.0)),
          perfil=((0.0, 1.0, 1.0, 0.0), (0.7, 0.97, 0.95, 0.0), (1.0, 0.86, 0.8, 0.05)), n_sinais=3, sinais_de=0.25,
          sinais_ate=0.85)
    passos(corpo, (0.0, 0.0, 0.0), 10.0, 22, 140)
    passos(corpo, [(1.0, 0, 7.5 + k * 2.1) for k in range(4)], 0, 0, 170, larg=1.1)
    m.leitura = V((0.0, 0.0, 5.0))
    m.sonda = (V((2.0, 0.0, 7.5)), 195.0)
    m.tam, m.alto = 19.0, 13.0
    return m


def monolitos_b():
    """A avenida: as duas filas de lâminas, cada vez mais altas, até o portal meio afundado e torto no fim."""
    m = KA.Marco()
    m.mascara["alto_pedra"] = _masc_pedra
    corpo = m.parte("Pedras", subdiv=1, ruido=0.06, desbaste=0.4)
    glifos = m.parte("Sinais", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(31)
    for k in range(6):
        z = 14.0 - k * 5.0
        h = 6.0 + k * 1.6
        for s_ in (-1, 1):
            x = s_ * (5.0 + 0.3 * rng.uniform(-1, 1))
            rx, rz = rng.uniform(-5, 5), s_ * rng.uniform(-4, 9)
            if (k, s_) == (2, 1):
                rz = 35.0
            pedra(m, corpo, glifos, 2.4, 1.1, h + 3.5, -3.5, 200 + k * 2 + (s_ > 0),
                  Matrix.Translation((x, 0.0, z)) @ gira(ry=-90.0 * s_) @ gira(rx=rx, rz=rz), n_sinais=3)
    # o portal: dois pilares enormes, a verga, tudo torto e afundado de um lado
    portal = O.no("_portal")
    gl_portal = O.no("_glp")
    for s_ in (-1, 1):
        p = O.no("_pp")
        laje(p, 3.6, 2.4, 20.0, -4.0, 260 + s_, perfil=((0.0, 1.0, 1.0, 0.0), (0.8, 0.94, 0.94, 0.0),
                                                       (1.0, 0.9, 0.9, 0.0)), lasca=1.5)
        g = O.no("_pg")
        sinais(g, p.bm, 7, 3.6, 0.8, 13.0, 260 + s_)
        O.juntar(portal, p, Matrix.Translation((s_ * 5.2, 0.0, 0.0)))
        O.juntar(gl_portal, g, Matrix.Translation((s_ * 5.2, 0.0, 0.0)))
    p = O.no("_pv")
    laje(p, 2.6, 2.6, 16.5, -8.25, 270, perfil=((0.0, 1.0, 1.0, 0.0), (1.0, 1.0, 1.0, 0.0)), lasca=2.0)
    O.juntar(portal, p, Matrix.Translation((0.0, 17.2, 0.0)) @ gira(rz=90.0))
    torto = Matrix.Translation((0.0, -1.5, -18.0)) @ gira(rz=-9.0, rx=-5.0)
    O.juntar(corpo, portal, torto)
    O.juntar(glifos, gl_portal, torto)
    # a lama em volta do pé do portal, as ilhas e as pedras de passar pela avenida
    ilha(corpo, (0.0, 0.0, -17.0), 9.0, 4.5, 6)
    for k, (x, z) in enumerate(((-9.0, 4.0), (8.5, -6.0), (-10.0, -12.0))):
        ilha(corpo, (x, 0.0, z), 3.0, 2.2, 20 + k)
    passos(corpo, [(rng.uniform(-1.2, 1.2), 0, 16.0 - k * 2.4) for k in range(13)], 0, 0, 180, larg=1.1)
    m.leitura = V((0.0, 0.0, -12.5))
    m.sonda = (V((1.5, 0.0, -9.0)), 180.0)
    m.fora = (0.35, 1.0)
    m.tam, m.alto = 20.0, 16.0
    return m


def monolitos_c():
    """O tombado: o monólito colossal caído na lama, partido em três, com a face dos sinais para cima; a base ainda
    meio de pé; as pedras pequenas de pé em volta."""
    m = KA.Marco()
    m.mascara["alto_pedra"] = _masc_pedra
    corpo = m.parte("Pedras", subdiv=1, ruido=0.06, desbaste=0.4)
    glifos = m.parte("Sinais", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(41)
    junto = Matrix.Translation((2.0, 0.0, 13.0)) @ gira(ry=28.0)
    deita = gira(rx=-90.0)  # (o comprimento da lâmina vai para -z e a face dos sinais para cima)
    pedacos = [(0.0, 9.0, Matrix.Translation((0.0, -2.2, 0.0)) @ gira(rx=-58.0)),
               (9.0, 21.0, Matrix.Translation((0.5, 0.75, 1.3)) @ gira(rz=-4.0) @ deita),
               (21.0, 31.0, Matrix.Translation((2.4, 0.6, 2.0)) @ gira(ry=9.0, rz=6.0) @ deita)]
    for k, (de, ate, mat) in enumerate(pedacos):
        p = O.no("_t")
        perfil = []
        for fy in (0.0, 0.5, 1.0):
            f = 1.0 - 0.3 * (de + (ate - de) * fy) / 31.0
            perfil.append((fy, f, f, 0.0))
        laje(p, 6.0, 2.4, ate - de, de, 400 + k, perfil=tuple(perfil), lados=36, cortes=int((ate - de) * 2.5),
             lasca=2.5)
        g = O.no("_tg")
        sinais(g, p.bm, int((ate - de) / 1.3), 6.0, de + 0.6, ate - 0.5, 400 + k, minimo_y=-1.0)
        O.juntar(corpo, p, junto @ mat)
        O.juntar(glifos, g, junto @ mat)
    # a lama empurrada pela queda, os cacos e as pedras pequenas de pé, longe
    for k, (x, z, rx, rz) in enumerate(((0.0, -2.0, 6.0, 4.0), (5.0, -14.0, 5.0, 3.5), (8.0, -24.0, 4.5, 4.0))):
        q = junto @ V((x, 0.0, z))
        ilha(corpo, (q.x, 0.0, q.z), rx, rz, 30 + k)
    for k in range(12):
        q = junto @ V((rng.uniform(-5, 7), 0.0, -rng.uniform(4, 26)))
        s_ = rng.uniform(0.4, 1.1)
        O.bolha(corpo, (q.x, 0.1, q.z), (s_ * 1.3, s_ * 0.6, s_), PELE_P, KA_NADA, sub=2, ruido=0.25, sem=480 + k,
                achata_base=-0.2)
    for k in range(5):
        a = k * math.tau / 5 + 0.9
        d = rng.uniform(21.0, 25.0)
        h = rng.uniform(3.5, 6.5)
        pedra(m, corpo, glifos, 1.6, 0.8, h + 2.0, -2.0, 450 + k,
              Matrix.Translation((math.cos(a) * d, 0.0, math.sin(a) * d)) @ gira(ry=-math.degrees(a) - 90.0)
              @ gira(rx=rng.uniform(-8, 8), rz=rng.uniform(-8, 8)), n_sinais=2)
    lt = junto @ V((7.5, 0.0, -14.0))
    m.leitura = V((lt.x, 0.0, lt.z))
    m.sonda = (V((lt.x + 2.0, 0.0, lt.z + 2.5)), 230.0)
    m.fora = (1.0, 0.25)
    m.tam, m.alto = 20.0, 8.0
    return m


# ================================================================ o bicho sob o lago (gelo)

PELE_Q = O.material("alto_quitina")
PELE_G = O.material("alto_gelo")


def _masc_quitina(co, nr):
    n = noise.fractal(co * 0.15 + V((7.0, 2.0, 1.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(-0.1, 0.35, n)))
    geada = 0.5 * O.suave(0.82, 0.98, nr.y) * O.suave(-0.2, 0.25, noise.fractal(co * 0.5, 0.6, 2.0, 3))
    geada = max(geada, 0.7 * O.suave(0.8, 0.05, co.y) * O.suave(-0.3, 0.2, noise.noise(co * 0.8)))
    pe = 1.0 - O.suave(-0.5, 0.2, co.y)
    return (r, min(1.0, geada), pe)


def _masc_gelo(co, nr):
    n = noise.fractal(co * 0.2 + V((3.0, 9.0, 1.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(-0.2, 0.3, n)))
    neve = 0.95 * O.suave(0.55, 0.9, nr.y) * O.suave(-0.3, 0.2, noise.noise(co * 0.6))
    return (r, neve, 0.0)


def placas(no, centro, r_de, r_ate, n, sem, alto=(15, 45), tam=(1.4, 2.6)):
    """As placas do gelo do lago quebradas e levantadas em volta do furo, viradas para fora."""
    rng = random.Random(sem)
    for k in range(n):
        a = k * math.tau / n + rng.uniform(-0.25, 0.25)
        d = rng.uniform(r_de, r_ate)
        c = V(centro) + V((math.cos(a) * d, 0.15, math.sin(a) * d))
        rot = gira(ry=-math.degrees(a) + 90.0) @ gira(rx=-rng.uniform(*alto))
        O.laje(no, c, rng.uniform(*tam), rng.uniform(0.35, 0.6), PELE_G, KA_NADA, lados=7, rot=rot, sem=sem + k)
    for k in range(int(n * 1.5)):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(r_ate, r_ate * 1.6)
        O.laje(no, V(centro) + V((math.cos(a) * d, 0.08, math.sin(a) * d)), rng.uniform(0.35, 0.8), 0.18, PELE_G,
               KA_NADA, lados=5, rot=gira(rx=rng.uniform(-15, 15), ry=rng.uniform(0, 360)), sem=sem + 100 + k)


def gomo(no, pts, raio, sem, secao=(1.0, 0.85), anel=True):
    """Um gomo de quitina pela curva, com os anéis das juntas (a borda da placa) nas pontas."""
    O.tubo(no, pts, raio, PELE_Q, KA_NADA, lados=20, secao=secao, ruido=0.04, sem=sem, ponta=not anel)
    if anel:
        for u, i in ((0.0, 0), (1.0, len(pts) - 1)):
            r = raio(u) if callable(raio) else raio[i]
            tg = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            base = tg.to_track_quat("Z", "Y").to_matrix()
            O.tubo(no, [pts[i] + base @ V((math.cos(t) * r * 1.06, math.sin(t) * r * 1.06 * secao[1], 0.0))
                        for t in (q * math.tau / 24 for q in range(25))], [0.16] * 25, PELE_Q, KA_NADA, lados=6,
                   sem=sem + 1)


def garra_a():
    """A garra: a pata gigante de três gomos furando o gelo do lago, a unha em gancho com os dois dedos, os espinhos
    nas costas; as placas de gelo levantadas em volta."""
    m = KA.Marco()
    m.mascara["alto_quitina"] = _masc_quitina
    m.mascara["alto_gelo"] = _masc_gelo
    q = m.parte("Pata", subdiv=1, ruido=0.03, desbaste=0.4)
    j0, j1, j2, j3 = V((0.0, -2.0, 0.0)), V((-1.5, 9.5, -2.0)), V((5.0, 15.5, 1.0)), V((10.0, 5.4, 4.0))
    seg = [(j0, j1, 2.2, 1.7), (j1, j2, 1.7, 1.3), (j2, j3, 1.3, 0.8)]
    for k, (a, b, r0, r1) in enumerate(seg):
        meio = (a + b) * 0.5 + V((0, 0.8, 0)) * (1 if k else 0)
        pts = O.catmull([a, meio, b], 24)
        gomo(q, pts, lambda u, r0=r0, r1=r1: (r0 + (r1 - r0) * u) * (1.0 + 0.16 * math.sin(u * math.pi) ** 2), 10 + k)
        # os espinhos nas costas do gomo
        for i in range(4, 22, 4):
            p = pts[i]
            tg = (pts[i + 1] - pts[i - 1]).normalized()
            fora = tg.cross(V((0, 0, 1))).normalized()
            if fora.y < 0:
                fora = -fora
            r = r0 + (r1 - r0) * i / 23
            O.tubo(q, [p + fora * r * 0.8, p + fora * (r + 1.0 + 0.3 * k) - tg * 0.5], [0.3, 0.03], PELE_Q, KA_NADA,
                   lados=8, ponta=True, sem=40 + i + k * 10)
    # a unha em gancho e os dois dedos
    O.tubo(q, O.bezier(j3, j3 + V((1.6, -1.0, 0.6)), j3 + V((2.2, -3.6, 0.8)), j3 + V((0.6, -5.2, 0.4)), 18),
           lambda u: 0.85 * (1.0 - u) + 0.03, PELE_Q, KA_NADA, lados=14, ponta=True, sem=60)
    for s_ in (-1, 1):
        O.tubo(q, O.bezier(j3, j3 + V((0.6, -1.2, s_ * 1.4)), j3 + V((0.2, -2.6, s_ * 2.0)),
                           j3 + V((-0.6, -3.2, s_ * 1.6)), 14), lambda u: 0.5 * (1.0 - u) + 0.02, PELE_Q, KA_NADA,
               lados=10, ponta=True, sem=61 + s_)
    g = m.parte("Gelo", subdiv=0, ruido=0.0, desbaste=1.0)
    placas(g, (0.0, 0.0, 0.0), 2.8, 4.8, 11, 700)
    placas(g, (10.0, 0.0, 4.0), 1.2, 2.2, 6, 760, alto=(10, 30), tam=(0.8, 1.4))
    m.leitura = V((10.0, 0.0, 12.0))
    m.sonda = (V((12.0, 0.0, 15.0)), 200.0)
    m.tam, m.alto = 16.0, 16.0
    return m


def garra_b():
    """As costas: o dorso do bicho furando o gelo em arco, as placas da carapaça uma atrás da outra com os espinhos,
    afundando nas duas pontas."""
    m = KA.Marco()
    m.mascara["alto_quitina"] = _masc_quitina
    m.mascara["alto_gelo"] = _masc_gelo
    q = m.parte("Costas", subdiv=1, ruido=0.03, desbaste=0.4)
    g = m.parte("Gelo", subdiv=0, ruido=0.0, desbaste=1.0)
    eixo = O.catmull([V((-20.0, -4.0, -6.0)), V((-8.0, 2.5, -2.0)), V((4.0, 3.5, 1.0)), V((16.0, -3.0, 8.0))], 11)
    for k in range(len(eixo) - 1):
        a, b = eixo[k], eixo[k + 1]
        tg = (b - a).normalized()
        lado = tg.cross(V((0, 1, 0))).normalized()
        cima = lado.cross(tg).normalized()
        r = 5.2 - 1.6 * abs(k - 5) / 5
        # a placa: a meia casca, mais larga atrás, que encavala na seguinte
        pts = [a - tg * 0.6, a.lerp(b, 0.5), b + tg * 0.9]
        O.tubo(q, O.catmull(pts, 10), lambda u, r=r: r * (1.0 - 0.12 * u), PELE_Q, KA_NADA, lados=28,
               secao=(0.75, 1.0), cima=cima, ruido=0.04, sem=100 + k)
        borda = [b + tg * 0.9 + (lado * math.cos(t) * r * 0.88 + cima * math.sin(t) * r * 0.75 * 0.88 * 1.0)
                 for t in (math.pi * i / 20 for i in range(21))]
        O.tubo(q, borda, [0.3] * len(borda), PELE_Q, KA_NADA, lados=6, sem=150 + k)
        # o espinho no meio da placa, e os dois do lado
        topo = a.lerp(b, 0.5) + cima * r * 0.72
        alto = 3.0 + 3.5 * (1.0 - abs(k - 5) / 5)
        O.tubo(q, O.catmull([topo - cima * 0.5, topo + cima * alto * 0.6 - tg * 0.8, topo + cima * alto - tg * 2.2],
                            12), lambda u: 0.8 * (1.0 - u) + 0.03, PELE_Q, KA_NADA, lados=12, ponta=True, sem=200 + k)
        for s_ in (-1, 1):
            base = a.lerp(b, 0.5) + cima * r * 0.4 + lado * s_ * r * 0.6
            O.tubo(q, [base, base + (cima + lado * s_ * 0.9).normalized() * 1.6 - tg * 0.6], [0.35, 0.03], PELE_Q,
                   KA_NADA, lados=8, ponta=True, sem=220 + k * 2 + (s_ > 0))
        if 1 <= k <= 9 and k % 2:
            meio = a.lerp(b, 0.5)
            placas(g, (meio.x, 0.0, meio.z), r * 0.85, r * 1.2, 5, 800 + k * 10, tam=(1.6, 2.8))
    m.leitura = V((2.0, 0.0, 12.0))
    m.sonda = (V((4.0, 0.0, 15.0)), 195.0)
    m.tam, m.alto = 20.0, 11.0
    return m


def garra_c():
    """A cabeça: o bicho pondo a cabeça para fora do gelo, a cúpula da carapaça com os dois olhos grandes, as
    mandíbulas em foice e a antena quebrada; o gelo estilhaçado em volta."""
    m = KA.Marco()
    m.mascara["alto_quitina"] = _masc_quitina
    m.mascara["alto_gelo"] = _masc_gelo
    q = m.parte("Cabeca", subdiv=1, ruido=0.03, desbaste=0.4)
    # a cabeça: o casco achatado, inclinado para a frente (+z), metade no gelo
    O.bolha(q, (0.0, 0.5, 0.0), (8.5, 6.5, 9.5), PELE_Q, KA_NADA, sub=4, ruido=0.06, sem=3,
            rot=gira(rx=18.0))
    # a crista do meio e as placas do casco
    O.tubo(q, O.catmull([V((0.0, 4.0, -9.0)), V((0.0, 7.4, -3.0)), V((0.0, 7.0, 3.5)), V((0.0, 4.6, 8.0))], 24),
           lambda u: 0.9 + 0.5 * math.sin(u * math.pi), PELE_Q, KA_NADA, lados=12, secao=(0.5, 1.0), sem=4)
    for s_ in (-1, 1):
        O.tubo(q, O.catmull([V((s_ * 3.0, 6.0, -6.0)), V((s_ * 5.4, 5.4, 0.0)), V((s_ * 5.6, 3.0, 6.5))], 20),
               lambda u: 0.45 + 0.25 * math.sin(u * math.pi), PELE_Q, KA_NADA, lados=10, sem=5 + s_)
    # os olhos: o par grande, achatado e puxado para o lado, e os dois pares pequenos na testa (escuros de dia, de
    # noite acendem)
    olho = "#1c2539"
    mat_olho = O.material("noite_" + olho.lstrip("#"), "#55d8ee")
    for s_ in (-1, 1):
        c = V((s_ * 5.9, 3.4, 4.2))
        rot = gira(ry=s_ * 50.0, rz=-s_ * 15.0)
        O.bolha(q, c, (1.6, 1.25, 2.6), mat_olho, O.cor_fn(olho, 0.15), sub=3, ruido=0.0, sem=8, rot=rot)
        O.tubo(q, [c + rot.to_3x3() @ V((math.cos(t) * 1.7, math.sin(t) * 1.35, -0.5))
                   for t in (i * math.tau / 24 for i in range(25))], [0.3] * 25, PELE_Q, KA_NADA, lados=6, sem=9)
        for k, (x, y, z, r) in enumerate(((1.6, 5.6, 5.4, 0.55), (2.6, 6.2, 3.6, 0.42))):
            O.bolha(q, (s_ * x, y, z), (r, r * 0.8, r), mat_olho, O.cor_fn(olho, 0.15), sub=2, ruido=0.0, sem=10 + k)
    # as mandíbulas em foice, grossas, cruzando na frente, com os dentes por dentro
    for s_ in (-1, 1):
        base = V((s_ * 3.4, 1.2, 7.6))
        cv = O.bezier(base, base + V((s_ * 3.6, 0.9, 4.8)), base + V((s_ * 1.4, 1.4, 10.5)),
                      base + V((-s_ * 4.2, 0.9, 11.4)), 30)
        O.tubo(q, cv, lambda u: 1.9 * (1.0 - u) ** 0.75 + 0.05, PELE_Q, KA_NADA, lados=16, secao=(0.55, 1.0),
               ponta=True, sem=20 + s_)
        for i in range(4):
            p = cv[8 + i * 4]
            dentro = V((-s_, 0.0, -0.25)).normalized()
            O.tubo(q, [p + dentro * 0.4, p + dentro * (1.6 - i * 0.2)], [0.45, 0.02], PELE_Q, KA_NADA, lados=6,
                   ponta=True, sem=30 + i + s_ * 5)
    # as antenas: uma inteira, curvada para trás, e uma quebrada
    O.tubo(q, O.catmull([V((-2.0, 6.5, 6.0)), V((-4.5, 12.0, 4.0)), V((-6.5, 15.0, -3.0)), V((-6.0, 13.0, -9.0))], 30),
           lambda u: 0.45 * (1.0 - u) + 0.05, PELE_Q, KA_NADA, lados=8, ponta=True, sem=40)
    O.tubo(q, [V((2.0, 6.5, 6.0)), V((3.4, 9.5, 5.5)), V((4.4, 11.0, 5.0))], [0.45, 0.36, 0.3], PELE_Q, KA_NADA,
           lados=8, sem=41)
    g = m.parte("Gelo", subdiv=0, ruido=0.0, desbaste=1.0)
    placas(g, (0.0, 0.0, 1.0), 8.5, 11.0, 16, 900, alto=(20, 55), tam=(2.0, 3.6))
    m.leitura = V((0.0, 0.0, 22.0))
    m.sonda = (V((3.0, 0.0, 24.5)), 185.0)
    m.tam, m.alto = 18.0, 14.0
    return m


MARCOS = {
    "colmeia": ("floresta", "A COLMEIA DA FLORESTA · três caminhos em alta", {
        "A": ("A catedral", "a torre alta com as caneluras e três torres grudadas, as tocas e a boca no pé",
              colmeia_a),
        "B": ("A colmeia aberta", "a ponta quebrada e caída, a parede da frente desabada mostrando os favos",
              colmeia_b),
        "C": ("As cúpulas", "o ninho de montes de barro ligados por túneis em arco, com a boca grande na frente",
              colmeia_c),
    }),
    "monolitos": ("alagado", "OS MONÓLITOS DO ALAGADO · três caminhos em alta", {
        "A": ("O círculo", "dez lâminas em roda com dois pórticos, o altar dos sinais na ilha do meio", monolitos_a),
        "B": ("A avenida", "duas filas de lâminas cada vez mais altas até o portal torto, meio afundado", monolitos_b),
        "C": ("O tombado", "o monólito colossal caído e partido em três, os sinais para cima; pedras de pé em volta",
              monolitos_c),
    }),
    "garra": ("gelo", "O BICHO SOB O LAGO DO GELO · três caminhos em alta", {
        "A": ("A garra", "a pata gigante de três gomos furando o gelo, a unha em gancho, as placas levantadas",
              garra_a),
        "B": ("As costas", "o dorso furando o gelo em arco, placa atrás de placa, com os espinhos", garra_b),
        "C": ("A cabeça", "a cabeça para fora do gelo: os olhos, as mandíbulas em foice, a antena quebrada", garra_c),
    }),
}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if args and args[0] == "jogo":
        nome, chave = args[1], args[2]
        bioma, _, cams = MARCOS[nome]
        marco = cams[chave][2]()
        KA.exportar(marco, os.path.join(RAIZ, "assets", "lugares", bioma, "marco.glb"))
        print("LEITURA", tuple(marco.leitura))
        return
    nome = args[0]
    so = args[1:]
    bioma, titulo, cams = MARCOS[nome]
    pasta = os.path.join(SAIDA, nome)
    for chave, (rot, txt, fn) in cams.items():
        if so and chave not in so:
            continue
        KA.fotografar(fn(), bioma, pasta, chave)
    KA.folha(titulo, [(k, v[0], v[1]) for k, v in cams.items()], pasta, os.path.join(pasta, "folha.png"))


if __name__ == "__main__":
    main()
