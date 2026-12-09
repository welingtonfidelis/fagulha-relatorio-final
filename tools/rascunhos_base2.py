#!/usr/bin/env python3
"""A base, 2ª rodada (docs/VISUAL-BASE.md §8): a nave que se abre, com a obra que ele pensou.

O módulo desce, abre os painéis solares (as pétalas da A) e solta os robôs; os robôs começam a extração e depois
imprimem os prédios em volta com o chão do planeta: a refinaria, o hangar dos drones e a fábrica, onde nasce o corpo
da sonda. Leva tempo: os prédios sobem camada por camada; as peças brancas e laranja (portas, luzes, pousos) entram
quando a casca fica pronta.

A folha mostra a obra (a descida, a abertura, a extração com as estacas marcando os prédios) e três jeitos de
imprimir:

  A1. O pórtico: uma impressora de pórtico anda em trilhos; galpões de abóbada e blocos em degraus.
  A2. O braço que gira: um mastro no meio de cada prédio, com um braço que deposita em espiral; cúpulas e silos.
  A3. Os drones que imprimem: os drones voam em volta do topo com o bico; torres de seis lados, altas.

Rodar: python3 tools/rascunhos_base2.py  ->  tools/capturas/base/folha_obra.png
Metros; x para a direita, y para cima, z para a frente. O chão em y = 0. Usa as peças de `rascunhos_base.py`.
"""
import math
import os
import subprocess

import proposta_sonda as ps
import rascunhos_base as rb
from proposta_sonda import anel_deitado, caixa, cilindro, esfera, loft, prisma_y
from rascunhos_base import (C, P, berco, corpo_em_obra, disco, drone_m, esteira, extrator, farol, jazida, luz, mover,
                            plano, poca, portico, pouso_drone, sonda_rc, tremonha, trilha, viga)

C.update({
    "impresso": "#a59683",    # o chão do planeta, impresso (uma camada sim, outra não)
    "impresso2": "#938572",
    "solar": "#203d6c",
    "grade": "#5379b4",
    "poeira": "#7d746a",
})
SAIDA = rb.SAIDA

# onde fica cada coisa (o módulo no meio, a rampa para a câmera)
RAMPA = 45.0
FAB = ((3.0, 0.0, 19.0), 30.0)
HANG = ((21.0, 0.0, 2.0), 90.0)
REF = (-11.0, 0.0, -10.0)
TREM = (-17.5, 0.0, -4.0)
EXTRA = ((-21.0, 0.0, 12.0), -50.0)
JAZ = [(-31.0, 0.0, -3.0), (-24.0, 0.0, -22.0), (-6.0, 0.0, -31.0)]
SONDA = ((13.0, 0.0, 11.0), 45.0)
CHAO = 36.0


def poli(n, r, fase=0.0, c=(0.0, 0.0)):
    return [(c[0] + r * math.cos(fase + k * math.tau / n), c[1] + r * math.sin(fase + k * math.tau / n)) for k in range(n)]


def hexs(r, c=(0.0, 0.0)):
    return poli(6, r, math.pi / 6, c)


# ---------------------------------------------------------------- a nave


def petala(aberta, dy):
    """Uma pétala (a frente em +z): aberta, o painel solar deitado para fora; fechada, o bico da nave."""
    r0, y0, w0 = 4.4, 11.2 + dy, 5.6
    if aberta:
        r1, y1, w1 = 14.5, 9.4 + dy, 10.5
    else:
        r1, y1, w1 = 0.7, 16.6 + dy, 1.0

    def q(t, s, dy_=0.0):
        r = r0 + (r1 - r0) * t
        w = w0 + (w1 - w0) * t
        return (s * w / 2, y0 + (y1 - y0) * t + dy_, r)
    out = []
    baixo = [q(0, -1, -0.35), q(0, 1, -0.35), q(1, 1, -0.35), q(1, -1, -0.35)]
    cima = [q(0, -1), q(0, 1), q(1, 1), q(1, -1)]
    out.append(P(loft([baixo, cima]), C["casco"]))
    if not aberta:
        out.append(P(loft([[q(0.02, s, 0.02) for s in (-0.12, 0.12)] + [q(0.9, s, 0.02) for s in (0.12, -0.12)],
                           [q(0.02, s, 0.06) for s in (-0.12, 0.12)] + [q(0.9, s, 0.06) for s in (0.12, -0.12)]]),
                     C["laranja"], contorno=False, vies=0.05))
        return out
    sol = [q(0.03, -0.94, 0.02), q(0.03, 0.94, 0.02), q(0.93, 0.94, 0.02), q(0.93, -0.94, 0.02)]
    out.append(P(loft([sol, [(a, b + 0.06, c) for a, b, c in sol]]), C["solar"], contorno=False, vies=0.05))
    for t in (0.25, 0.48, 0.71):
        tira = [q(t - 0.006, -0.94, 0.09), q(t - 0.006, 0.94, 0.09), q(t + 0.006, 0.94, 0.09), q(t + 0.006, -0.94, 0.09)]
        out.append(P(loft([tira, [(a, b + 0.02, c) for a, b, c in tira]]), C["grade"], contorno=False, vies=0.1))
    for s in (-0.33, 0.33):
        tira = [q(0.03, s - 0.012, 0.09), q(0.03, s + 0.012, 0.09), q(0.93, s + 0.012, 0.09), q(0.93, s - 0.012, 0.09)]
        out.append(P(loft([tira, [(a, b + 0.02, c) for a, b, c in tira]]), C["grade"], contorno=False, vies=0.1))
    borda = [q(0.95, -1, 0.02), q(0.95, 1, 0.02), q(1, 1, 0.02), q(1, -1, 0.02)]
    out.append(P(loft([borda, [(a, b + 0.08, c) for a, b, c in borda]]), C["laranja"], contorno=False, vies=0.1))
    meio = q(0.5, 0, -0.4)
    out.append(viga((0, 8.6 + dy, 4.1), meio, 0.16, C["grafite"], vies=-0.5))
    return out


def modulo(fase):
    """A nave: fase 0 descendo (fechada, no ar, com os jatos); fase 1 pousada e aberta."""
    dy = 10.5 if fase == 0 else 0.0
    out = []
    for k in range(6):
        a = math.radians(30 + k * 60)
        f = (math.sin(a), 0.0, math.cos(a))
        quadril = (f[0] * 4.3, 5.4 + dy, f[2] * 4.3)
        joelho = (f[0] * 6.6, 5.9 + dy, f[2] * 6.6)
        pe = (f[0] * 7.6, 0.25 + dy, f[2] * 7.6)
        out.append(viga(quadril, joelho, 0.5, C["grafite"]))
        out.append(viga(joelho, pe, 0.42, C["casco"]))
        out.append(viga((f[0] * 4.6, 3.4 + dy, f[2] * 4.6), (f[0] * 7.2, 1.6 + dy, f[2] * 7.2), 0.16, C["laranja"]))
        out.append(cilindro(pe, (pe[0], dy, pe[2]), 0.95, n=10, cor=C["escuro"]))
        out.append(cilindro(joelho, (joelho[0] + 0.01, joelho[1] + 0.01, joelho[2]), 0.62, n=10, cor=C["escuro"]))
    o = math.pi / 8
    out.append(prisma_y((0, 0, 0), 4.0, 8, 2.2 + dy, 3.4 + dy, cor=C["grafite"], fase=o))
    out.append(prisma_y((0, 0, 0), 4.6, 8, 3.4 + dy, 11.0 + dy, cor=C["casco"], fase=o))
    out.append(prisma_y((0, 0, 0), 4.67, 8, 6.1 + dy, 6.6 + dy, cor=C["laranja"], fase=o))
    out.append(prisma_y((0, 0, 0), 4.66, 8, 9.0 + dy, 9.3 + dy, cor=C["mente"], fase=o, emite=True))
    out.append(prisma_y((0, 0, 0), 3.6, 8, 11.0 + dy, 11.9 + dy, cor=C["grafite"], fase=o))
    for ang in (0, 90, 180, 270):
        out += mover(petala(fase > 0, dy), (0, 0, 0), ang)
    frente = []
    if fase == 0:
        frente.append(caixa((0, 5.1 + dy, 4.27), (2.9, 3.4, 0.1), cor=C["grafite"]))
        for k in range(4):
            a = math.radians(45 + k * 90)
            b = (math.sin(a) * 2.3, 2.2 + dy, math.cos(a) * 2.3)
            out.append(cilindro(b, (b[0], b[1] - 0.8, b[2]), 0.45, 0.7, n=8, cor=C["escuro"]))
            out.append(cilindro((b[0], b[1] - 0.8, b[2]), (b[0], b[1] - 7.5, b[2]), 0.75, 0.08, n=8, cor=C["chama"],
                                emite=True))
            out.append(cilindro((b[0], b[1] - 0.8, b[2]), (b[0], b[1] - 3.8, b[2]), 0.4, 0.05, n=8, cor=C["farol"],
                                emite=True))
        for k in range(16):
            a = k * math.tau / 16 + 0.2
            d = 5.5 + (k % 3) * 2.2
            r_ = 2.2 + (k % 4) * 0.6
            nuvem = esfera((math.cos(a) * d, 0.0, math.sin(a) * d), r_, 0.0, 90.0, n=12, m=4, cor=C["poeira"])
            out.append(P([[(x, y * 0.42, z) for x, y, z in f] for f in nuvem.faces], "#8c8379"))
        out.append(poca((0, 0, 0), 6.0, C["chama"]))
    else:
        topo = [(-1.5, 3.4, 4.3), (1.5, 3.4, 4.3), (1.5, 0.05, 10.0), (-1.5, 0.05, 10.0)]
        frente.append(P(loft([[(x, y - 0.3, z) for x, y, z in topo], topo]), C["deck"]))
        for t in (0.2, 0.45, 0.7):
            def r(s, tt):
                return (s, 3.4 + (0.05 - 3.4) * tt + 0.03, 4.3 + 5.7 * tt)
            tira = [r(-1.3, t), r(1.3, t), r(1.3, t + 0.06), r(-1.3, t + 0.06)]
            frente.append(P(loft([tira, [(a, b + 0.03, c) for a, b, c in tira]]), C["laranja"], contorno=False, vies=0.1))
        for s in (-1.55, 1.55):
            frente.append(viga((s, 3.6, 4.3), (s, 0.25, 10.0), 0.09, C["laranja"]))
        frente += [caixa((0, 5.1, 4.22), (2.9, 3.4, 0.12), cor=C["furo"]),
                   caixa((0, 6.6, 4.3), (2.4, 0.12, 0.05), cor=C["farol"], emite=True)]
        frente.append(poca((0, 0, 8.5), 3.0))
        # o mastro com o farol e a antena
        out.append(viga((0, 11.9, 0), (0, 21.0, 0), 0.28, C["grafite"]))
        for y in (14.5, 17.5):
            out.append(cilindro((0, y, 0), (0, y + 0.3, 0), 0.6, n=8, cor=C["laranja"]))
        out += farol((0, 21.5, 0))
        out.append(cilindro((1.3, 13.6, 0.5), (1.7, 14.6, 1.1), 1.3, n=16, cor=C["casco"]))
    out += mover(frente, (0, 0, 0), RAMPA)
    return out


# ---------------------------------------------------------------- a obra


_LISO = [0]


def obra(secao, h, f, passo=0.5):
    """O prédio impresso até a fração f: as camadas, uma cor sim, outra não; na obra, o topo aberto (escuro por
    dentro); antes de começar (f = 0), o lugar marcado no chão com as estacas."""
    _LISO[0] += 1
    liso = "obra%d" % _LISO[0]
    out = []
    if f <= 0:
        pts = secao(0.05)
        out.append(plano(pts, 0.02, 0.05, C["batido"], contorno=False, vies=-7900.0))
        out += tracejado(pts)
        passo_e = max(1, len(pts) // 6)
        for x, z in pts[::passo_e]:
            out += estaca((x, 0.0, z))
        return out, 0.0
    n = max(2, int(round(h / passo)))
    feitas = min(n, max(1, int(round(n * f))))
    topo, ultimo = 0.0, None
    for k in range(feitas):
        y0, y1 = k * h / n, (k + 1) * h / n
        pts = secao((y0 + y1) / 2)
        if pts is None:
            break
        p = plano(pts, y0, y1, C["impresso"] if k % 2 == 0 else C["impresso2"])
        p.liso = liso
        out.append(p)
        topo, ultimo = y1, pts
    if f < 1 and ultimo:
        cx = sum(q[0] for q in ultimo) / len(ultimo)
        cz = sum(q[1] for q in ultimo) / len(ultimo)
        dentro = [(cx + (x - cx) * 0.8, cz + (z - cz) * 0.8) for x, z in ultimo]
        out.append(plano(dentro, topo, topo + 0.03, C["furo"], contorno=False))
    return out, topo


def tracejado(pts, cor=None):
    """O contorno do prédio por vir: o traço aceso no chão."""
    out = []
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        L = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(L / 1.7))
        for k in range(n):
            t0, t1 = k / n, k / n + 0.55 / n
            p0 = (a[0] + (b[0] - a[0]) * t0, 0.0, a[1] + (b[1] - a[1]) * t0)
            p1 = (a[0] + (b[0] - a[0]) * t1, 0.0, a[1] + (b[1] - a[1]) * t1)
            fx = rb.faixa(p0, p1, 0.22, cor or C["mente"], vies=-7800.0, y=0.06)
            fx.emite = True
            out.append(fx)
    return out


def estaca(c):
    return [viga((c[0], 0.0, c[2]), (c[0], 1.3, c[2]), 0.06, C["grafite"]), luz((c[0], 1.4, c[2]), 0.14, C["mente"])]


def portal(z, larg, alto):
    """A porta que entra depois da casca: o vão, os batentes brancos, a verga laranja e a luz."""
    return [caixa((0, alto / 2, z + 0.02), (larg, alto, 0.1), cor=C["furo"]),
            caixa((-larg / 2 - 0.25, alto / 2, z + 0.15), (0.5, alto + 0.2, 0.35), cor=C["casco"]),
            caixa((larg / 2 + 0.25, alto / 2, z + 0.15), (0.5, alto + 0.2, 0.35), cor=C["casco"]),
            caixa((0, alto + 0.3, z + 0.15), (larg + 1.0, 0.6, 0.4), cor=C["laranja"]),
            caixa((0, alto - 0.2, z + 0.12), (larg * 0.8, 0.1, 0.05), cor=C["mente"], emite=True)]


def bico(p):
    return [cilindro((p[0], p[1] + 0.8, p[2]), (p[0], p[1] + 0.15, p[2]), 0.34, 0.1, n=8, cor=C["escuro"]),
            luz((p[0], p[1] + 0.08, p[2]), 0.3, C["chama"])]


def berco_corpo(z):
    """O berço na frente da fábrica, com o corpo novo e o pórtico pequeno."""
    return (berco((0, 0, z), 0.0, 4.6, 5.0) + corpo_em_obra((0, 0.6, z), 0.0) + portico((0, 0, z), 0.0, 7.0, 6.2) +
            [poca((0, 0, z - 0.4), 4.6, "#174456")])


def vapor(c, n=3):
    return [esfera((c[0] + k * 0.6, c[1] + k * 1.3, c[2] - k * 0.2), 0.8 + k * 0.4, n=12, m=6, cor=C["vapor"])
            for k in range(n)]


# ---------------------------------------------------------------- A1. o pórtico


def a1_portico(vao, comp, alto, zv, ponta):
    """A impressora de pórtico: os trilhos, as pernas com as rodas, as vigas, o carro e o bico em `ponta`."""
    out = []
    for s in (-1, 1):
        out.append(caixa((s * vao / 2, 0.12, 0), (0.7, 0.24, comp), cor=C["grafite"], vies=-600.0))
        for dz in (-1.3, 1.3):
            out.append(caixa((s * vao / 2, alto / 2, zv + dz), (0.45, alto, 0.45), cor=C["grafite"]))
        out.append(caixa((s * vao / 2, 0.55, zv), (1.0, 0.8, 3.6), cor=C["escuro"]))
        out.append(caixa((s * vao / 2, alto + 0.35, zv), (0.8, 0.7, 3.4), cor=C["laranja"]))
    out.append(caixa((0, alto + 0.5, zv), (vao + 0.8, 0.9, 1.0), cor=C["laranja"]))
    out.append(caixa((ponta[0], alto - 0.1, zv), (1.5, 0.9, 1.7), cor=C["grafite"]))
    out.append(viga((ponta[0], alto - 0.5, zv), (ponta[0], ponta[1] + 0.8, zv), 0.16, C["prata"]))
    out += bico((ponta[0], ponta[1], zv))
    out.append(viga((-vao / 2, alto + 0.2, zv), (ponta[0], alto + 0.2, zv + 0.6), 0.1, C["escuro"]))
    return out


def a1_abobada(larg, comp, parede):
    R = larg / 2

    def s(y):
        if y <= parede:
            hw = R
        else:
            d = y - parede
            if d >= R * 0.97:
                return None
            hw = math.sqrt(R * R - d * d)
        return [(-hw, -comp / 2), (hw, -comp / 2), (hw, comp / 2), (-hw, comp / 2)]
    return s, parede + R


def a1_fabrica(em, yaw, f):
    larg, comp, parede = 11.0, 13.0, 1.6
    s, h = a1_abobada(larg, comp, parede)
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        hw = s(max(0.05, topo - 0.1))[1][0]
        out += a1_portico(larg + 3.0, comp + 8.0, h + 2.5, comp * 0.15, (hw * 0.9, topo, 0))
    if f >= 1:
        out += portal(comp / 2, 5.0, 5.2)
        out.append(caixa((0, h - 0.12, 0), (0.9, 0.12, comp * 0.8), cor=C["mente"], emite=True))
        out += berco_corpo(comp / 2 + 3.6)
    return mover(out, em, yaw)


def a1_hangar(em, yaw, f, h=4.4):
    hx = 4.6

    def s(y):
        k = 1 - 0.06 * y / h
        return [(-hx * k, -hx * k), (hx * k, -hx * k), (hx * k, hx * k), (-hx * k, hx * k)]
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        out += a1_portico(2 * hx + 3.0, 2 * hx + 9.0, h + 3.0, 0.8, (hx * 0.85, topo, 0))
    if f >= 1:
        out += portal(hx * 0.94, 5.4, 2.9)
        out += pouso_drone((-2.0, h, 0.0), 2.0, 0.3)
        out += pouso_drone((2.1, h, 0.0), 2.0, 0.3)
        out += drone_m((-2.0, h + 0.85, 0.0), 15.0)
        out.append(caixa((0, h + 0.4, -hx * 0.9), (hx * 1.8, 0.8, 0.35), cor=C["grafite"]))
    return mover(out, em, yaw)


def a1_refinaria(em, f):
    h = 10.0

    def s(y):
        hw = 3.1 - 0.4 * int(y / 2.5)
        return [(-hw, -hw), (hw, -hw), (hw, hw), (-hw, hw)]
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        out += a1_portico(9.0, 14.0, h + 2.5, 0.5, (1.6, topo, 0))
    if f >= 1:
        out.append(caixa((0, h + 0.3, 0), (3.0, 0.6, 3.0), cor=C["grafite"]))
        out.append(cilindro((0.5, h + 0.6, 0.5), (0.5, h + 3.0, 0.5), 0.45, n=8, cor=C["grafite"]))
        out += vapor((0.6, h + 3.9, 0.5))
        out.append(caixa((0, 6.0, 1.92), (1.6, 0.12, 0.05), cor=C["mente"], emite=True))
    return mover(out, em, 0.0)


def a1_extra(em, yaw, f):
    s, h = a1_abobada(7.0, 8.0, 1.2)
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        hw = s(max(0.05, topo - 0.1))[1][0]
        out += a1_portico(10.0, 15.0, h + 2.5, -1.0, (-hw * 0.9, topo, 0))
    return mover(out, em, yaw)


# ---------------------------------------------------------------- A2. o braço que gira


def a2_braco(alto, ponta, topo):
    """O mastro no meio do prédio, o braço até o bico, o contrapeso; a parte de baixo do mastro some dentro da casca."""
    out = [viga((0, 0, 0), (0, topo, 0), 0.32, C["grafite"], vies=-60.0),
           viga((0, topo, 0), (0, alto, 0), 0.32, C["grafite"]),
           cilindro((0, alto, 0), (0, alto + 0.8, 0), 0.9, n=10, cor=C["laranja"])]
    d = math.hypot(ponta[0], ponta[2]) or 1.0
    u = (ponta[0] / d, 0.0, ponta[2] / d)
    out.append(viga((-u[0] * 2.6, alto + 0.4, -u[2] * 2.6), (ponta[0], alto + 0.4, ponta[2]), 0.26, C["laranja"]))
    out.append(caixa((-u[0] * 2.9, alto + 0.4, -u[2] * 2.9), (1.2, 1.2, 1.2), cor=C["escuro"]))
    out.append(caixa((ponta[0], alto - 0.1, ponta[2]), (1.0, 0.8, 1.0), cor=C["grafite"]))
    out.append(viga((ponta[0], alto - 0.4, ponta[2]), (ponta[0], ponta[1] + 0.8, ponta[2]), 0.14, C["prata"]))
    out += bico(ponta)
    return out


def a2_cupula(R, parede, n=20):
    def s(y):
        if y <= parede:
            rr = R
        else:
            d = y - parede
            if d >= R * 0.96:
                return None
            rr = math.sqrt(R * R - d * d)
        return poli(n, rr)
    return s, parede + R


def _raio(pts):
    return max(math.hypot(x, z) for x, z in pts)


def a2_fabrica(em, yaw, f):
    R, parede = 7.0, 1.2
    s, h = a2_cupula(R, parede)
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        rr = _raio(s(max(0.05, topo - 0.1)))
        a = 0.6
        out += a2_braco(h + 3.0, (rr * math.sin(a), topo, rr * math.cos(a)), topo)
    if f >= 1:
        vest, _ = obra(lambda y: [(-2.6, R - 1.6), (2.6, R - 1.6), (2.6, R + 1.8), (-2.6, R + 1.8)], 5.0, 1.0)
        out += vest
        out += portal(R + 1.8, 3.6, 3.9)
        out.append(prisma_y((0, 0, 0), 1.7, 12, h - 0.4, h + 0.2, cor=C["grafite"]))
        out.append(prisma_y((0, 0, 0), 1.75, 12, h - 0.15, h + 0.0, cor=C["mente"], emite=True))
        out += berco_corpo(R + 5.6)
    return mover(out, em, yaw)


def a2_hangar(em, yaw, f):
    R, h = 4.8, 3.6
    out, topo = obra(lambda y: poli(18, R), h, f)
    t2, _ = obra(lambda y: poli(14, 2.3, c=(5.4, -2.6)), 7.0, f)
    out += t2
    if 0 < f < 1:
        a = 0.4
        out += a2_braco(h + 3.0, (R * math.sin(a), topo, R * math.cos(a)), topo)
    if f >= 1:
        out += portal(R - 0.1, 4.2, 2.6)
        out += pouso_drone((0, h, 0), 3.1, 0.3)
        out += pouso_drone((5.4, 7.0, -2.6), 1.9, 0.25)
        out += drone_m((0.0, h + 0.9, 0.0), 30.0)
    return mover(out, em, yaw)


def a2_refinaria(em, f):
    h = 11.0
    s = lambda y: poli(16, 3.2 - 0.8 * y / h)
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        rr = 3.2 - 0.8 * topo / h
        out += a2_braco(h + 3.0, (rr * 0.7, topo, rr * 0.7), topo)
    if f >= 1:
        out.append(esfera((0, h, 0), 2.4, 0.0, 90.0, n=16, m=4, cor=C["grafite"]))
        out.append(prisma_y((0, 0, 0), 2.48, 16, h - 0.5, h, cor=C["laranja"]))
        out.append(cilindro((0.6, h + 1.6, 0.4), (0.6, h + 3.6, 0.4), 0.42, n=8, cor=C["grafite"]))
        out += vapor((0.7, h + 4.5, 0.4))
    return mover(out, em, 0.0)


def a2_extra(em, yaw, f):
    s, h = a2_cupula(4.2, 0.8, 16)
    out, topo = obra(s, h, f)
    if 0 < f < 1:
        rr = _raio(s(max(0.05, topo - 0.1)))
        out += a2_braco(h + 3.0, (rr * math.sin(2.2), topo, rr * math.cos(2.2)), topo)
    return mover(out, em, yaw)


# ---------------------------------------------------------------- A3. os drones que imprimem


def drones_imprimindo(c, rr, topo, n=3, fase=0.4):
    out = []
    for k in range(n):
        a = fase + k * math.tau / n
        alvo = (c[0] + rr * math.cos(a), topo, c[1] + rr * math.sin(a))
        pos = (alvo[0] + math.cos(a) * 0.5, topo + 2.0, alvo[2] + math.sin(a) * 0.5)
        out += drone_m(pos, math.degrees(a))
        out.append(viga((pos[0], pos[1] - 0.35, pos[2]), alvo, 0.07, C["chama"], emite=True))
        out.append(luz(alvo, 0.28, C["chama"]))
    return out


def a3_torre(c, r0, r1, h, f, chanfro=1.0, drones=True, n=3):
    def s(y):
        rr = r0 + (r1 - r0) * y / h
        if y > h - chanfro:
            rr *= 1 - 0.4 * (y - (h - chanfro)) / chanfro
        return hexs(rr, c)
    out, topo = obra(s, h, f)
    if 0 < f < 1 and drones:
        rr = r0 + (r1 - r0) * topo / h
        out += drones_imprimindo(c, rr * 0.95, topo, n)
    return out, h


def a3_fabrica(em, yaw, f):
    R, h = 7.0, 6.5
    out, _ = a3_torre((0, 0), R, R * 0.9, h, f, 1.4, n=4)
    for x, z, ht in ((-4.6, -3.6, 11.0), (4.6, -3.6, 9.0)):
        t, _ = a3_torre((x, z), 1.5, 1.2, ht, min(1.0, f * 1.3) if f < 1 else 1.0, 0.6, drones=False)
        out += t
        if f >= 1:
            out.append(luz((x, ht + 0.3, z), 0.3, C["farol"]))
    if f >= 1:
        vest, _ = obra(lambda y: [(-2.6, R * 0.8 - 1.6), (2.6, R * 0.8 - 1.6), (2.6, R * 0.87 + 1.8),
                                  (-2.6, R * 0.87 + 1.8)], 5.0, 1.0)
        out += vest
        out += portal(R * 0.87 + 1.8, 3.6, 3.9)
        out.append(prisma_y((0, 0, 0), 2.2, 6, h - 0.1, h + 0.25, cor=C["mente"], emite=True, fase=math.pi / 6))
        out += berco_corpo(R * 0.87 + 5.6)
    return mover(out, em, yaw)


def a3_hangar(em, yaw, f):
    out = []
    for (x, z, r, h) in ((0.0, 0.0, 2.6, 12.0), (4.3, 2.7, 2.2, 9.0), (4.0, -3.1, 2.0, 6.5)):
        t, _ = a3_torre((x, z), r, r * 0.92, h, f, 0.5, drones=(x == 0.0))
        out += t
        if f >= 1:
            out += pouso_drone((x, h, z), r * 0.95, 0.25)
            out.append(caixa((x + r * 0.8, h * 0.45, z), (0.1, h * 0.5, 0.8), cor=C["mente"], emite=True))
    if f >= 1:
        out += drone_m((0.0, 12.0 + 0.9, 0.0), 20.0)
        out += drone_m((4.3, 9.0 + 0.9, 2.7), -40.0, carga=True)
        out += portal(2.4, 2.4, 2.8)
    return mover(out, em, yaw)


def a3_refinaria(em, f):
    h = 14.0
    out, _ = a3_torre((0, 0), 3.3, 2.0, h, f, 0.6)
    if f >= 1:
        out.append(prisma_y((0, 0, 0), 2.5, 6, h - 0.2, h + 0.7, cor=C["grafite"], fase=math.pi / 6))
        out.append(prisma_y((0, 0, 0), 2.55, 6, h - 0.2, h + 0.05, cor=C["laranja"], fase=math.pi / 6))
        out += vapor((0.3, h + 1.8, 0.0))
        out.append(caixa((0, 4.0, 2.7), (1.2, 0.12, 0.05), cor=C["mente"], emite=True))
    return mover(out, em, 0.0)


def a3_extra(em, yaw, f):
    out, _ = a3_torre((0, 0), 2.6, 2.3, 10.0, f, 0.6)
    return mover(out, em, yaw)


ESTILOS = {
    "a1": (a1_fabrica, a1_hangar, a1_refinaria, a1_extra),
    "a2": (a2_fabrica, a2_hangar, a2_refinaria, a2_extra),
    "a3": (a3_fabrica, a3_hangar, a3_refinaria, a3_extra),
}


# ---------------------------------------------------------------- as cenas


def chao(batido, queimado=9.0):
    out = [disco((0, 0, 0), CHAO, C["chao"], vies=-10000.0, n=48)]
    if batido > 0:
        out.append(disco((0, 0, 0), batido, C["batido"], vies=-9800.0, n=40, y=0.01))
    if queimado > 0:
        out.append(disco((0, 0, 0), queimado, C["queimado"], vies=-9600.0, n=36, y=0.02))
    return out


def trilhas(com_tremonha):
    out = []
    sai = TREM if com_tremonha else (REF[0] - 2.5, 0.0, REF[2] + 5.0)
    for k, j in enumerate(JAZ):
        meio = ((sai[0] + j[0]) / 2 + (0, -3.0, 2.0)[k], 0.0, (sai[2] + j[2]) / 2 + (2.5, 0.0, -1.0)[k])
        out += trilha([sai, meio, j], semente=k + 1)
    pe = (7.2, 0.0, 7.2)
    out += trilha([pe, (-2.0, 0.0, 11.0), (-10.0, 0.0, 6.0), sai], w=1.3, semente=9)
    return out


def monte(c):
    """O monte de minério que os extratores juntam antes da refinaria existir."""
    out = [prisma_y((c[0], 0, c[2]), 2.6, 9, 0.0, 0.8, cor=C["pedra"]),
           prisma_y((c[0], 0, c[2]), 1.7, 9, 0.8, 1.4, cor=C["pedra"])]
    for k, (dx, dz, h) in enumerate(((0.0, 0.0, 2.2), (0.9, 0.5, 1.7), (-0.8, 0.6, 1.9), (0.3, -0.9, 1.6), (-0.6, -0.5, 1.5))):
        b = (c[0] + dx, 1.0, c[2] + dz)
        out.append(cilindro(b, (b[0] + dx * 0.4, h + 0.6, b[2] + dz * 0.4), 0.3, 0.03, n=5, cor=C["cristal"], emite=True))
    out.append(poca((c[0], 0, c[2]), 3.5))
    return out


def lote(c, r):
    """O lugar de um prédio por vir, na obra comum: o círculo tracejado e as estacas."""
    pts = poli(16, r, 0.0, (c[0], c[2]))
    out = [plano(pts, 0.02, 0.05, C["batido"], contorno=False, vies=-7900.0)] + tracejado(pts)
    for x, z in pts[::4]:
        out += estaca((x, 0.0, z))
    return out


def cena(estilo, fase):
    """0 a nave desce; 1 pousa, abre e solta os robôs; 2 a extração e as estacas; 3 o meio da obra; 4 pronta."""
    out = chao((0, 0, 9, 18, 21)[fase], 0.0 if fase == 0 else 9.0)
    for k, j in enumerate(JAZ):
        out += jazida(j, k + 3, 0.9)
    out += modulo(0 if fase == 0 else 1)
    if fase == 0:
        return out
    out += sonda_rc(SONDA[0], SONDA[1])
    if fase == 1:
        a = math.radians(RAMPA)
        d = (math.sin(a), 0.0, math.cos(a))
        out += extrator((d[0] * 7.0, 1.95, d[2] * 7.0), RAMPA, False)
        out += extrator((d[0] * 11.5 - 1.5, 0.0, d[2] * 11.5 + 1.0), RAMPA + 40, False)
        out += extrator((d[0] * 12.0 + 2.5, 0.0, d[2] * 12.0 - 2.5), RAMPA - 50, False)
        out += drone_m((d[0] * 6.0, 8.0, d[2] * 6.0 + 1.0), 20.0)
        out += drone_m((d[0] * 9.0 + 2.0, 6.0, d[2] * 9.0 - 1.0), -30.0, carga=True)
        return out
    out += trilhas(fase >= 3)
    fab, hang, ref, extra = ESTILOS.get(estilo, ESTILOS["a1"])
    if fase == 2:
        out += monte((REF[0] - 1.0, 0.0, REF[2] + 2.0))
        out += lote(FAB[0], 7.5)
        out += lote(HANG[0], 5.5)
        out += extrator((-21.0, 0.0, -10.0), -120.0, True)
        out += extrator((-15.0, 0.0, -21.0), 150.0, False)
        out += extrator((-6.0, 0.0, 9.0), 240.0, True)
        out += drone_m((-4.0, 9.0, -8.0), 40.0, carga=True)
        return out
    out += ref(REF, 1.0)
    out += tremonha(TREM)
    out += esteira((TREM[0], 3.7, TREM[2]), (REF[0] - 2.0, 8.6, REF[2] + 2.0))
    out.append(poca(TREM, 3.8))
    out += extrator((TREM[0] - 3.2, 0.0, TREM[2] + 1.0), -80.0, True)
    out += extrator((-22.5, 0.0, -11.5), -120.0, True)
    out += extrator((-13.0, 0.0, -20.0), 150.0, False)
    out += extrator((-25.0, 0.0, 0.0), 80.0, False)
    out += drone_m((-6.0, 10.0, -4.0), 40.0, carga=True)
    if fase == 3:
        out += hang(HANG[0], HANG[1], 0.5)
        out += fab(FAB[0], FAB[1], 0.0)
        return out
    out += hang(HANG[0], HANG[1], 1.0)
    out += fab(FAB[0], FAB[1], 1.0)
    out += extra(EXTRA[0], EXTRA[1], 0.4)
    out += drone_m((10.0, 13.0, 4.0), 70.0)
    out += drone_m((16.0, 9.5, 12.0), -20.0, carga=True)
    out.append(poca((0, 0, 0), 12.0, "#3a2817"))
    return out


# ---------------------------------------------------------------- a folha


OBRA = [
    (0, "1. A nave desce", "os jatos levantam a poeira; a nave vem fechada, as pétalas formam o bico"),
    (1, "2. Pousa, abre e solta", "as pétalas abrem e viram os painéis solares; a rampa desce; saem os extratores e "
                               "os drones; a sonda fica de guarda"),
    (2, "3. A extração e as estacas", "os extratores abrem as trilhas e juntam o minério; as estacas acesas marcam "
                                      "onde vão os prédios"),
]

CAMINHOS = [
    ("a1", "A1. O pórtico",
     "Uma impressora de pórtico anda sobre trilhos e deposita o chão do planeta em camadas. Saem galpões de "
     "abóbada (a fábrica, com o berço do corpo novo na porta), o hangar baixo com os pousos no teto e a refinaria em "
     "degraus. Pronto um prédio, o pórtico anda até o próximo.",
     "Dá: a máquina de imprimir é a peça mais vista; a obra se lê de longe.",
     "Custa: os prédios ficam retos, mais galpão que nave."),
    ("a2", "A2. O braço que gira",
     "Cada prédio nasce em volta de um mastro no meio, com um braço que gira e deposita em espiral. Saem cúpulas e "
     "silos listrados: a fábrica é a cúpula grande, o hangar é um cilindro baixo com o pouso em cima, a refinaria é "
     "o silo alto. Pronto o prédio, o mastro desce e vai para o próximo.",
     "Dá: formas redondas que combinam com a nave; a mais simples de animar (o braço gira, a camada sobe).",
     "Custa: de longe, as cúpulas se parecem."),
    ("a3", "A3. Os drones que imprimem",
     "Os drones imprimem voando: cada um leva o bico e deposita a camada em volta do topo. Os prédios são torres de "
     "seis lados: a fábrica é o salão largo com duas torres, o hangar são três torres com os pousos no alto, a "
     "refinaria é a chaminé.",
     "Dá: o céu cheio de drones trabalhando (a base viva) e torres que se veem de longe.",
     "Custa: muitos drones na tela ao mesmo tempo; as torres disputam com o mastro da nave."),
]


def main():
    ps.VISTAS["base34"] = lambda p: rb._tres_quartos(p, 34.0, 30.0)
    ps.VISTAS["base34_longe"] = lambda p: rb._tres_quartos(p, 34.0, 4.0)
    os.makedirs(SAIDA, exist_ok=True)
    faixa = []
    for fase, titulo, rot in OBRA:
        nome, L, A = rb.desenha(cena("a1", fase), "base34", 8.6, "obra_%d.svg" % fase)
        faixa.append((nome, L, A, titulo, rot))
    blocos = []
    for chave, titulo, texto, da, custa in CAMINHOS:
        pronta = cena(chave, 4)
        meio = cena(chave, 3)
        imgs = [rb.desenha(pronta, "base34", 16.5, "obra_%s_pronta.svg" % chave) + ("pronta, com a sonda de guarda",),
                rb.desenha(meio, "base34", 6.4, "obra_%s_meio.svg" % chave) + ("no meio da obra",),
                rb.desenha(pronta, "topo", 6.6, "obra_%s_planta.svg" % chave) + ("a planta",),
                rb.desenha(rb.de_noite(pronta), "base34_longe", 7.0, "obra_%s_noite.svg" % chave, noite=True, sem=()) +
                ("de noite, chegando de longe",)]
        blocos.append((titulo, texto, da, custa, imgs))
        print("CAMINHO", chave, len(pronta), "peças")
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2400px}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:2250px;line-height:1.45}'
            '.faixa{display:flex;justify-content:space-between;align-items:flex-end;margin:10px 32px 26px;padding:18px;'
            'background:#22262d;border-radius:10px}.passo{display:flex;flex-direction:column;align-items:center;'
            'width:740px}.passo b{font-size:21px;color:#f0a060;margin-top:6px}.passo span{font-size:15px;color:#c9ccd2;'
            'text-align:center;max-width:620px;line-height:1.4;margin-top:4px}'
            '.linha{display:flex;align-items:flex-start;gap:18px;margin:10px 32px 26px;padding:18px;background:#22262d;'
            'border-radius:10px}.txt{width:330px;flex:none}.txt h2{font-size:26px;margin:2px 0 12px;color:#f0a060}'
            '.txt p{font-size:16px;line-height:1.45;color:#c9ccd2;margin:0 0 12px}.txt .c{color:#9ad8ea}'
            '.q{display:flex;flex-direction:column;align-items:center}.q span{font-size:13px;color:#8f949c;margin-top:4px}'
            '.col{display:flex;flex-direction:column;gap:12px}.col2{display:flex;gap:12px}.noite{background:#0c1018;'
            'border-radius:6px}</style></head><body><h1>A nave que se abre: a obra</h1><div class="sub">A ideia dele: '
            'o módulo desce, abre os painéis solares e solta os robôs; os robôs começam a extração e depois imprimem '
            'os prédios em volta com o chão do planeta (a refinaria, o hangar dos drones, a fábrica onde nasce o corpo '
            'da sonda). Leva tempo: cada prédio sobe camada por camada, e as peças brancas e laranja (portas, luzes, '
            'pousos) entram quando a casca fica pronta. Tudo só visual. A obra começa igual nos três caminhos; muda o '
            'jeito de imprimir.</div><div class="faixa">']
    for nome, L, A, titulo, rot in faixa:
        html.append('<div class="passo"><img src="%s" width="%d" height="%d"><b>%s</b><span>%s</span></div>' % (
            nome, L, A, titulo, rot))
    html.append("</div>")
    for titulo, texto, da, custa, imgs in blocos:
        html.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p><p class="c">%s</p><p>%s</p></div>' % (
            titulo, texto, da, custa))
        nome, L, A, rot = imgs[0]
        html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div><div class="col">' % (
            nome, L, A, rot))
        for nome, L, A, rot in imgs[1:]:
            cls = ' class="noite"' if "noite" in nome else ""
            html.append('<div class="q"><img%s src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                cls, nome, L, A, rot))
        html.append("</div></div>")
    html.append("</body></html>")
    altura = 80 + max(i[2] for i in faixa) + 110
    altura += sum(max(b[4][0][2], sum(i[2] + 34 for i in b[4][1:])) + 70 for b in blocos)
    caminho = os.path.join(SAIDA, "folha_obra.html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, "folha_obra.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,%d" % altura,
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png, altura)


if __name__ == "__main__":
    main()
