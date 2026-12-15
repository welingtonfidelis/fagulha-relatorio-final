#!/usr/bin/env python3
"""A língua de lava da boca de magma (relatório §323, o caminho C da folha `tools/boca_magma_alta.py`): no lugar da
fileira de lajes e da faixa de magma, a lava que transborda da boca de cima, desce entre as colunas e escorre numa
língua de uns 10 m (o canal aceso no meio com as cascas boiando, as beiras de crosta, a frente que racha acesa e os
dedos de lava embaixo dela); do outro lado, duas línguas velhas e frias, de cordas de lava.

`achados_comuns.energia` chama `montar(m)` (o modelo do jogo, `assets/lugares/<bioma>/energia_alto.glb`); a folha
também. Tudo nas coordenadas do jogo (a frente em -Z); `G` passa para as da folha, onde o kit monta. No jogo o chão é
liso (`CHAO`): quem deita o lugar no relevo é o `LugaresVisual.deitar`. A folha troca o `CHAO` pelo relevo dela.
"""
import math
import random

import bmesh
from mathutils import Vector, noise

import kit_alta as KA
import kit_organico as O
import marcos_alta as MA

V = Vector
NADA = MA.KA_NADA
CROSTA = O.material("alto_crosta")
BRASA = O.material("luz_ff611f")
BRASA_FRACA = O.material("luz_c8401a")
QUENTE = O.cor_fn("#2a1208", aspero=0.5)  # (a cor de baixo da lava acesa: com a branca, o brilho saía branco)
CHAO = [lambda x, z: 0.0]


def chao(x, z):
    return CHAO[0](x, z)


def G(p):
    """Um ponto do jogo (a frente em -Z) na folha (a frente em +z), onde o kit monta."""
    return V((p[0], p[1], -p[2]))


def CIMA(c):
    return V((0.0, 1.0, 0.0))


def _pe(co, de=-0.25, ate=0.35):
    """1 no pé (rente ao chão), 0 em cima: a pele vira a do chão embaixo."""
    return 1.0 - O.suave(de, ate, co.y - chao(co.x, co.z))


def lona(no, grade, mat, fn=NADA, quer=None, smooth=True):
    """A superfície aberta pela grade de pontos `grade[i][k]` (na folha); `quer(centro)`: para onde as faces olham."""
    t = bmesh.new()
    vs = [[t.verts.new(p) for p in linha] for linha in grade]
    for i in range(len(vs) - 1):
        for k in range(len(vs[0]) - 1):
            try:
                t.faces.new((vs[i][k], vs[i][k + 1], vs[i + 1][k + 1], vs[i + 1][k]))
            except ValueError:
                pass
    t.normal_update()
    if quer is not None:
        s = sum(f.normal.dot(quer(f.calc_center_median())) * f.calc_area() for f in t.faces)
        if s < 0.0:
            bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth)


class Curva:
    """Uma linha pelo chão (no jogo: x, z), com o ponto, a tangente e o lado em `u` (0 a 1)."""

    def __init__(self, pontos, n=60, sem=0):
        self.sem = sem
        self.p = O.catmull([V((x, 0.0, z)) for x, z in pontos], n)
        comp = [0.0]
        for i in range(1, n):
            comp.append(comp[-1] + (self.p[i] - self.p[i - 1]).length)
        self.comp = comp[-1]
        self.u = [c / comp[-1] for c in comp]
        self.tg = [(self.p[min(n - 1, i + 1)] - self.p[max(0, i - 1)]).normalized() for i in range(n)]
        self.nr = [V((-t.z, 0.0, t.x)) for t in self.tg]

    def perto(self, x, z):
        """(distância, u) do ponto à linha."""
        best = (1e18, 0.0)
        for i in range(len(self.p) - 1):
            a, b = self.p[i], self.p[i + 1]
            abx, abz = b.x - a.x, b.z - a.z
            t = max(0.0, min(1.0, ((x - a.x) * abx + (z - a.z) * abz) / (abx * abx + abz * abz)))
            dx, dz = x - a.x - abx * t, z - a.z - abz * t
            d2 = dx * dx + dz * dz
            if d2 < best[0]:
                best = (d2, self.u[i] + (self.u[i + 1] - self.u[i]) * t)
        return math.sqrt(best[0]), best[1]


# a viva sai do pé das colunas para o lado da sonda; as velhas, frias, para o outro lado
VIVA = Curva([(2.3, -0.9), (4.4, -2.0), (6.6, -2.6), (8.8, -3.9), (10.6, -5.6), (11.8, -7.4)], sem=1)
VELHAS = [Curva([(-2.3, 1.0), (-4.6, 2.2), (-7.2, 2.5), (-9.4, 3.8)], sem=10),
          Curva([(-1.2, 2.4), (-2.4, 4.6), (-2.9, 6.8)], sem=11)]


def largura_c(u, w0, w1, frente=0.8, cv=None, f=0.0):
    """A meia largura da língua: estreita na saída, cheia no meio, a frente redonda; com a curva, a beira do lado de
    `f` sai e entra em lóbulos (diferente dos dois lados)."""
    w = w0 + (w1 - w0) * O.suave(0.0, 0.55, u)
    if u > frente:
        w *= math.sqrt(max(0.0, 1.0 - ((u - frente) / (1.0 - frente)) ** 2))
    if cv is not None:
        s = 1.0 if f >= 0.0 else -1.0
        w *= 1.0 + 0.22 * noise.noise(V((u * cv.comp * 0.45, s * 3.7, cv.sem * 1.3))) * O.suave(0.02, 0.2, u)
    return w


def perfil_y(f, h):
    """O lombo da língua: o alto chato e a beira em degrau (a lava grossa para e esfria pela borda)."""
    a = abs(f)
    if a > 1.0:
        return -0.12 * (a - 1.0) / 0.12
    return h * max(0.0, 1.0 - a ** 4.5) ** 0.45


def alto_c(u, alto):
    return alto * (0.55 + 0.45 * O.suave(0.0, 0.4, u)) * (1.0 if u < 0.85 else max(0.1, (1.0 - u) / 0.15) ** 0.5)


def _corpo(no, cv, w0, w1, alto, pele, canal=None, sem=0):
    """O corpo da língua: o lombo de crosta (com o canal rebaixado no meio até `canal(u)`, a meia largura do canal)."""
    grade = []
    n = len(cv.p)
    for i in range(n):
        u = cv.u[i]
        h = alto_c(u, alto)
        g = canal(u) if canal else 0.0
        perfil = []
        for k in range(19):
            f = -1.12 + 2.24 * k / 18.0
            w = max(0.02, largura_c(u, w0, w1, cv=cv, f=f))
            d = abs(f) * w
            y = perfil_y(f, h)
            if g > 0.0 and d < g + 0.25:  # o canal: as beiras sobem um pouco e o fundo desce
                y += 0.06 * O.suave(g - 0.1, g + 0.15, d) - 0.12 * (1.0 - O.suave(g - 0.05, g + 0.12, d))
            y += 0.04 * noise.noise(V((u * 18.0, f * 2.0, sem)))
            q = cv.p[i] + cv.nr[i] * (f * w)
            perfil.append(G((q.x, y + chao(q.x, q.z), q.z)))
        grade.append(perfil)
    lona(no, grade, pele, quer=CIMA)


def _alto_em(cv, u, f, w0, w1, alto):
    return perfil_y(max(-1.0, min(1.0, f)), alto_c(u, alto))


def _no_lombo(cv, u, f, w0, w1, alto, sobe=0.0):
    """O ponto (na folha) da superfície da língua em `u`, na fração `f` da largura."""
    p, tg, nr = _em(cv, u)
    q = p + nr * (f * largura_c(min(0.995, u), w0, w1, cv=cv, f=f))
    return G((q.x, _alto_em(cv, min(0.995, u), f, w0, w1, alto) + chao(q.x, q.z) + sobe, q.z))


def _em(cv, u):
    u = max(0.0, min(1.0, u))
    i = min(len(cv.p) - 2, int(u * (len(cv.p) - 1)))
    f = u * (len(cv.p) - 1) - i
    return cv.p[i].lerp(cv.p[i + 1], f), cv.tg[i].lerp(cv.tg[i + 1], f).normalized(), cv.nr[i].lerp(cv.nr[i + 1], f)


def _cordas(no, cv, w0, w1, alto, pele, n, sem, u_de=0.15, u_ate=0.9):
    """As cordas da lava fria (a pele que enrugou andando): os arcos virados para a frente da língua."""
    rng = random.Random(sem)
    for k in range(n):
        u0 = u_de + (u_ate - u_de) * (k + rng.uniform(0.0, 0.8)) / n
        f0, f1 = rng.uniform(-0.8, -0.3), rng.uniform(0.3, 0.8)
        bojo = rng.uniform(0.4, 1.0) * 0.6 / cv.comp
        pts = []
        for j in range(9):
            f = f0 + (f1 - f0) * j / 8.0
            m = (f - f0) / (f1 - f0) * 2.0 - 1.0
            u = u0 + bojo * (1.0 - m * m) + rng.uniform(-0.004, 0.004)
            pts.append(_no_lombo(cv, u, f, w0, w1, alto, 0.012))
        O.tubo(no, pts, lambda t: 0.028 + 0.016 * math.sin(math.pi * t), pele, NADA, lados=5, secao=(0.55, 1.0),
               cima=(0.0, 1.0, 0.0), sem=sem + k)


def masc_lingua(co, nr):
    """A crosta: a pedra escura e a queimada misturadas; a enferrujada perto da lava acesa; o pé no chão."""
    n = noise.fractal(co * 0.5 + V((3.0, 3.0, 8.0)), 0.6, 2.0, 3)
    r = O.suave(-0.15, 0.35, n)
    d, u = VIVA.perto(co.x, co.z)
    g = 0.0
    if u < 0.97:
        perto = 1.0 - O.suave(canal_c(u) + 0.05, canal_c(u) + 0.7, d)
        g = 0.85 * perto * O.suave(-0.3, 0.2, noise.noise(co * 1.1 + V((5.0, 2.0, 2.0))))
    return (r, g, _pe(co, -0.2, 0.08))  # (o pé só rente ao chão: as línguas velhas são baixas e saíam todas na cor dele)


def canal_c(u):
    """A meia largura do canal aceso da língua viva (some antes da frente, que é crosta)."""
    return (0.32 + 0.3 * O.suave(0.0, 0.3, u)) * (1.0 - O.suave(0.62, 0.8, u))


VW0, VW1, VALTO = 0.9, 2.1, 0.55


def montar(m):
    """Põe as línguas no marco `m` da boca (as partes Crosta, Cascas e Lava, e a máscara da crosta). Devolve as colunas
    de vapor [(centro, raio, meia altura)] e as luzes da lava (no jogo: x, y, z), para a folha."""
    m.mascara[CROSTA] = masc_lingua
    crosta = m.parte("Crosta", subdiv=1, ruido=0.03, desbaste=0.5)
    cascas = m.parte("Cascas", subdiv=1, ruido=0.02, desbaste=0.5)
    luz = m.parte("Lava", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    # a viva
    _corpo(crosta, VIVA, VW0, VW1, VALTO, CROSTA, canal=canal_c, sem=1)
    grade = []
    for i in range(len(VIVA.p)):
        u = VIVA.u[i]
        g = canal_c(u)
        if g < 0.03:
            continue
        h = _alto_em(VIVA, u, 0.0, VW0, VW1, VALTO) - 0.07
        linha = []
        for f in (-1.0, -0.5, 0.0, 0.5, 1.0):
            q = VIVA.p[i] + VIVA.nr[i] * (f * (g + 0.04))
            linha.append(G((q.x, h + chao(q.x, q.z) + 0.015 * (1.0 - abs(f)), q.z)))
        grade.append(linha)
    lona(luz, grade, BRASA, QUENTE, quer=CIMA)
    rng = random.Random(7100)
    # as cascas boiando no canal (mais juntas para a frente, onde a lava esfria)
    for k in range(40):
        u = rng.uniform(0.08, 0.74) ** 0.8
        p, tg, nr = _em(VIVA, u)
        g = canal_c(u)
        if g < 0.08:
            continue
        q = p + nr * rng.uniform(-0.55, 0.55) * g
        q.y = _alto_em(VIVA, u, 0.0, VW0, VW1, VALTO) - 0.05 + chao(q.x, q.z)
        O.laje(cascas, G(q), g * rng.uniform(0.4, 0.8) * (0.7 + 0.6 * u), 0.05, CROSTA, NADA, lados=6,
               rot=KA.gira(rx=rng.uniform(-5, 5), ry=rng.uniform(0, 360), rz=rng.uniform(-5, 5)), sem=7200 + k,
               torto=0.35)
    # a frente: a crosta racha acesa (a rede de rachaduras) e a lava escapa embaixo dela, nos dedos
    # (atravessadas, como a crosta racha quando a frente empurra; umas com galho)
    for k in range(16):
        u0 = 0.6 + 0.36 * (k + rng.uniform(0.0, 0.7)) / 16
        f = rng.uniform(-0.9, -0.2)
        u = u0
        pts = []
        for j in range(12):
            pts.append(_no_lombo(VIVA, u, f, VW0, VW1, VALTO, 0.006))
            f += rng.uniform(0.06, 0.16)
            u += rng.uniform(-0.012, 0.012)
            if f > 0.92:
                break
        if len(pts) < 3:
            continue
        O.tubo(luz, pts, lambda t: 0.018 * (1.0 - 0.5 * abs(2.0 * t - 1.0)) + 0.006, BRASA_FRACA, QUENTE,
               lados=4, secao=(0.3, 1.0), cima=(0.0, 1.0, 0.0))
        if rng.random() < 0.5 and len(pts) > 5:
            j0 = rng.randint(2, len(pts) - 3)
            uu, ff = u0 + rng.uniform(-0.01, 0.01), -0.9 + (j0 / len(pts)) * 1.6
            gal = [_no_lombo(VIVA, min(0.99, uu + 0.012 * j), ff + rng.uniform(-0.03, 0.03), VW0, VW1, VALTO, 0.006)
                   for j in range(5)]
            O.tubo(luz, gal, lambda t: 0.012 * (1.0 - 0.6 * t) + 0.004, BRASA_FRACA, QUENTE, lados=4,
                   secao=(0.3, 1.0), cima=(0.0, 1.0, 0.0))
    for k in range(5):  # os dedos: a lava que escapa embaixo da crosta, na beira da frente
        u = rng.uniform(0.84, 0.97)
        s = rng.choice((-1.0, 1.0))
        q = _no_lombo(VIVA, u, s * 1.0, VW0, VW1, VALTO)
        r = rng.uniform(0.12, 0.2)
        O.bolha(luz, V((q.x, q.y + r * 0.1, q.z)), (r * 1.4, r * 0.35, r), BRASA_FRACA, QUENTE, sub=2,
                ruido=0.3, sem=7300 + k, achata_base=-r * 0.15)
    # a lava que transborda da boca de cima (a 2,2 m, dentro do colar) e desce entre as colunas até a língua
    sai = V((0.0, 2.15, 0.0))
    pe = VIVA.p[0]
    meio = sai.lerp(V((pe.x, 0.0, pe.z)), 0.5)
    pts = [V((sai.x + 0.25, sai.y + 0.06, sai.z - 0.1)), V((0.75, 2.05, -0.3)), V((meio.x + 0.2, 1.35, meio.z)),
           V((pe.x - 0.4, 0.55, pe.z + 0.15)), V((pe.x + 0.15, 0.32, pe.z - 0.05))]
    O.tubo(luz, [G(q) for q in O.catmull(pts, 16)], lambda t: 0.16 + 0.22 * t, BRASA, QUENTE, lados=8,
           secao=(0.35, 1.0), cima=(0.0, 1.0, 0.0))
    # as cordas na parte que já esfriou da viva (na frente e nas beiras) e as velhas, frias, do outro lado
    _cordas(crosta, VIVA, VW0, VW1, VALTO, CROSTA, 5, 7400, u_de=0.72, u_ate=0.95)
    for k, cv in enumerate(VELHAS):
        w0, w1, alto = (0.9, 1.9, 0.3) if k == 0 else (0.7, 1.3, 0.24)
        _corpo(crosta, cv, w0, w1, alto, CROSTA, sem=10 + k)
        _cordas(crosta, cv, w0, w1, alto, CROSTA, 12 if k == 0 else 7, 7500 + 50 * k)
    vap = []
    for u in (0.12, 0.35, 0.6, 0.9):
        p, _, _ = _em(VIVA, u)
        vap.append((V((p.x, 1.4, p.z)), 0.5, 1.6))
    luzes = [V((p.x, 0.6, p.z)) for p in (VIVA.p[8], VIVA.p[30], VIVA.p[52])]
    return vap, luzes
