#!/usr/bin/env python3
"""Rascunho 2D da K1 e da K4 (doc §131): as silhuetas novas das espécies, em três caminhos, e as placas e os
espinhos a mais por estágio.

O corredor, o ferrão, o cuspidor e a matriz têm hoje o mesmo perfil de pernas altas. Cada caminho dá um traço
exagerado a cada um, para ler a 40 m de cima e de trás. Cada bicho é descrito uma vez em 3D simples (elipsoides,
segmentos e espinhos) e desenhado de lado, de cima e de trás pela mesma descrição; na faixa de areia, as três vistas
saem em sombra, no tamanho de quem olha de longe.

Sai em tools/capturas/rascunho2d_especies.svg/.png. Rodar: python3 tools/rascunhos_especies.py
Medidas em metros: x para trás (a cabeça fica em -x), y para cima, z para o lado.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import Folha, Vista, salvar  # noqa: E402
from rascunhos_insetos import C, _esc, lamina, tapa  # noqa: E402

SOMBRA = "#1d1712"
VERDE = "#a6ff70"


# ---------------------------------------------------------------- as peças em 3D

def E(c, r, cor, rot=0.0, brilho=False, aneis=0):
    """Um elipsoide: centro, raios (x, y, z), cor, inclinação no plano x-y (graus)."""
    return ("e", c, r, cor, rot, brilho, aneis)


def Sg(a, b, wa, wb, cor):
    return ("s", a, b, wa, wb, cor)


def L(a, b, w):
    return ("l", a, b, w)


def P(a, b, w, cor=None):
    return ("p", a, b, w, cor or C["ponta"])


def O(c, r=0.035):
    return ("o", c, r)


def espelho(pecas):
    """As peças e a cópia delas do outro lado (z trocado)."""
    def troca(p):
        return (p[0], p[1], -p[2])
    out = []
    for pc in pecas:
        out.append(pc)
        t = pc[0]
        if t == "e":
            out.append(("e", troca(pc[1])) + pc[2:])
        elif t in ("s", "l", "p"):
            out.append((t, troca(pc[1]), troca(pc[2])) + pc[3:])
        elif t == "o":
            out.append(("o", troca(pc[1]), pc[2]))
    return out


def perna(quad, joelho, pe, w=0.07, espigao=0.18):
    pc = [Sg(quad, joelho, w, w * 0.85, C["ocre"]), L(joelho, pe, w * 1.05),
          E(joelho, (w * 0.42,) * 3, C["junta"])]
    if espigao:
        d = [joelho[k] - quad[k] for k in range(3)]
        n = math.sqrt(sum(x * x for x in d)) or 1.0
        pc.insert(1, P(joelho, tuple(joelho[k] + d[k] / n * espigao for k in range(3)), w * 0.6))
    return pc


def seis_patas(quads, joelhos, pes, w=0.07, espigao=0.18):
    """Três pares: `quads`, `joelhos` e `pes` são (x, y, z) do lado +z; o outro lado sai no espelho."""
    pc = []
    for q, j, p in zip(quads, joelhos, pes):
        pc += perna(q, j, p, w, espigao)
    return espelho(pc)


def cauda(pts, r0, r1, cor=None, ponta=None, bulbo=None):
    """Gomos ao longo de `pts`, do raio r0 ao r1; o ferrão em `ponta`, o bulbo aceso opcional."""
    pc = []
    n = len(pts)
    for i, p in enumerate(pts):
        r = r0 + (r1 - r0) * i / max(1, n - 1)
        pc.append(E(p, (r, r * 0.9, r * 0.9), cor or (C["ocre"] if i % 2 == 0 else C["ocre_claro"])))
        if i + 1 < n:  # os gomos do meio, para a cauda não virar contas soltas
            q = pts[i + 1]
            d = math.dist(p, q)
            m = int(d / (r * 0.8))
            for k in range(1, m + 1):
                t = k / (m + 1)
                rr = r0 + (r1 - r0) * (i + t) / max(1, n - 1)
                pc.append(E(tuple(p[j] + (q[j] - p[j]) * t for j in range(3)), (rr * 0.92, rr * 0.82, rr * 0.82),
                            C["ocre"]))
    if bulbo:
        pc.append(E(pts[-1], (bulbo, bulbo, bulbo), "#ff9a3c", brilho=True))
    if ponta:
        pc.append(P(pts[-1], ponta, r1 * 1.2, C["osso"]))
    return pc


# ---------------------------------------------------------------- as vistas

def _proj(vista, p):
    x, y, z = p
    if vista == "lado":
        return (x, y), z
    if vista == "cima":
        return (x, z), y
    return (-z, y), x  # de trás: a câmera atrás do bicho (+x), olhando para a cabeça


def _hull(pts):
    pts = sorted(set((round(a, 4), round(b, 4)) for a, b in pts))
    if len(pts) < 3:
        return pts

    def cruz(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    baixo, cima = [], []
    for p in pts:
        while len(baixo) >= 2 and cruz(baixo[-2], baixo[-1], p) <= 0:
            baixo.pop()
        baixo.append(p)
    for p in reversed(pts):
        while len(cima) >= 2 and cruz(cima[-2], cima[-1], p) <= 0:
            cima.pop()
        cima.append(p)
    return baixo[:-1] + cima[:-1]


def _elip_pts(c, r, rot):
    a = math.radians(rot)
    pts = []
    for j in range(-6, 7):
        phi = math.pi / 2 * j / 6
        for i in range(16):
            th = math.tau * i / 16
            x, y, z = r[0] * math.cos(phi) * math.cos(th), r[1] * math.sin(phi), r[2] * math.cos(phi) * math.sin(th)
            x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
            pts.append((c[0] + x, c[1] + y, c[2] + z))
    return pts


def desenha(v, pecas, vista, sombra=False):
    """Desenha as peças na `vista` ('lado', 'cima' ou 'tras'), das de trás para as da frente."""
    fila = []
    for pc in pecas:
        t = pc[0]
        if t == "e":
            prof = _proj(vista, pc[1])[1]
        elif t == "o":
            prof = _proj(vista, pc[1])[1] + 0.05
        else:
            prof = (_proj(vista, pc[1])[1] + _proj(vista, pc[2])[1]) / 2
        fila.append((prof, pc))
    fila.sort(key=lambda q: q[0])
    for prof, pc in fila:
        t = pc[0]
        longe = vista == "lado" and prof < -0.05

        def cor(c0):
            if sombra:
                return SOMBRA
            return _esc(c0, 0.62) if longe else c0
        if t == "e":
            _, c, r, c0, rot, brilho, aneis = pc
            pts = [_proj(vista, p)[0] for p in _elip_pts(c, r, rot)]
            h = _hull(pts)
            if sombra:
                v.poli(h, SOMBRA, contorno=False)
                continue
            v.poli(h, cor(c0), contorno=True, brilho=False)
            if brilho:
                cx = sum(p[0] for p in h) / len(h)
                cy = sum(p[1] for p in h) / len(h)
                v.poli([(cx + (p[0] - cx) * 0.72, cy + (p[1] - cy) * 0.72) for p in h], c0, contorno=False,
                       brilho=True)
            if aneis and vista == "lado":
                a = math.radians(rot)
                for k in range(1, aneis):
                    tt = -1 + 2 * k / aneis
                    hx = tt * r[0]
                    hy = r[1] * math.sqrt(max(0.0, 1 - tt * tt)) * 0.95
                    p0 = (c[0] + hx * math.cos(a) - hy * math.sin(a), c[1] + hx * math.sin(a) + hy * math.cos(a))
                    p1 = (c[0] + hx * math.cos(a) + hy * math.sin(a), c[1] + hx * math.sin(a) - hy * math.cos(a))
                    v.linha(p0, p1, C["junta"], 2)
        elif t == "s":
            _, a, b, wa, wb, c0 = pc
            a2, b2 = _proj(vista, a)[0], _proj(vista, b)[0]
            tapa(v, a2, b2, wa, wb, cor(c0), not sombra)
            v.circ(a2, wa * 0.48, cor(c0), contorno=False)
        elif t == "l":
            _, a, b, w = pc
            a2, b2 = _proj(vista, a)[0], _proj(vista, b)[0]
            if vista == "lado" and not sombra:
                lamina(v, a2, b2, w, cor(C["escura"]), 3, 1, 0.06)
            else:
                tapa(v, a2, b2, w, w * 0.15, cor(C["escura"]), not sombra)
        elif t == "p":
            _, a, b, w, c0 = pc
            tapa(v, _proj(vista, a)[0], _proj(vista, b)[0], w, 0.0, cor(c0), not sombra)
        elif t == "o" and not sombra:
            v.circ(_proj(vista, pc[1])[0], pc[2], C["brasa"], brilho=True)


# ---------------------------------------------------------------- o corpo comum

def corpo_comum(y=0.78, cabeca=True, mandibula=0.25):
    pc = [E((-0.15, y, 0), (0.28, 0.16, 0.18), C["ocre_claro"]),
          E((0.35, y + 0.04, 0), (0.38, 0.2, 0.22), C["ocre"], rot=-10, aneis=4)]
    if cabeca:
        pc += [E((-0.5, y - 0.04, 0), (0.15, 0.12, 0.13), C["ocre"])]
        pc += espelho([O((-0.62, y, 0.07)), Sg((-0.6, y - 0.1, 0.05), (-0.6 - mandibula, y - 0.18, 0.02), 0.06, 0.015,
                                                C["osso"])])
    return pc


def patas_altas(esc=1.0, y=0.75, joelho=1.25, w=0.07):
    xs = (-0.3, -0.12, 0.06)
    return seis_patas([(x * esc, y * esc, 0.12 * esc) for x in xs],
                      [((x + d) * esc, joelho * esc, 0.55 * esc) for x, d in zip(xs, (-0.35, 0.0, 0.35))],
                      [((x + d) * esc, 0.0, 0.95 * esc) for x, d in zip(xs, (-0.75, -0.05, 0.75))], w * esc)


def escalar(pecas, k, desloc=(0.0, 0.0, 0.0)):
    def m(p):
        return (p[0] * k + desloc[0], p[1] * k + desloc[1], p[2] * k + desloc[2])
    out = []
    for pc in pecas:
        t = pc[0]
        if t == "e":
            out.append(("e", m(pc[1]), tuple(r * k for r in pc[2])) + pc[3:])
        elif t == "s":
            out.append(("s", m(pc[1]), m(pc[2]), pc[3] * k, pc[4] * k, pc[5]))
        elif t == "l":
            out.append(("l", m(pc[1]), m(pc[2]), pc[3] * k))
        elif t == "p":
            out.append(("p", m(pc[1]), m(pc[2]), pc[3] * k, pc[4]))
        elif t == "o":
            out.append(("o", m(pc[1]), pc[2] * k))
    return out


# ---------------------------------------------------------------- hoje

def corredor_hoje():
    return patas_altas() + corpo_comum()


def ferrao_hoje():
    return patas_altas() + corpo_comum() + cauda(
        [(0.72, 0.95, 0), (0.86, 1.25, 0), (0.84, 1.55, 0), (0.66, 1.78, 0), (0.42, 1.84, 0), (0.25, 1.7, 0)],
        0.12, 0.08, ponta=(0.2, 1.48, 0))


def cuspidor_hoje():
    return patas_altas() + corpo_comum()[:1] + corpo_comum()[2:] + [
        E((0.42, 1.12, 0), (0.42, 0.38, 0.36), VERDE, brilho=True, aneis=5)]


def matriz_hoje():
    xs = (-0.9, -0.6, -0.3)
    pc = seis_patas([(x, 1.6, 0.4) for x in xs], [(x + d, 3.0, 1.4) for x, d in zip(xs, (-0.6, 0.3, 1.0))],
                    [(x + d, 0.0, 2.2) for x, d in zip(xs, (-1.3, 0.4, 1.9))], 0.14, 0.3)
    pc += [E((-0.75, 1.75, 0), (0.48, 0.35, 0.42), C["ocre"], rot=10, aneis=3),
           E((0.85, 1.95, 0), (1.35, 0.95, 1.0), "#e0a060", rot=-8, brilho=True),
           E((-1.35, 1.6, 0), (0.28, 0.22, 0.25), C["ocre_claro"], rot=-15)]
    pc += espelho([O((-1.5, 1.66, 0.12), 0.045)])
    return pc


# ---------------------------------------------------------------- S1: o traço de hoje, maior

def corredor_s1():
    pc = patas_altas() + corpo_comum(mandibula=0.1)
    pc += espelho([Sg((-0.6, 0.7, 0.06), (-1.0, 0.74, 0.26), 0.09, 0.07, C["osso"]),
                   Sg((-1.0, 0.74, 0.26), (-1.22, 0.6, 0.1), 0.07, 0.01, C["osso"]),
                   P((0.25, 0.98, 0.08), (0.8, 1.55, 0.3), 0.16, C["ocre_claro"])])
    return pc


def ferrao_s1():
    return patas_altas() + corpo_comum() + cauda(
        [(0.72, 0.98, 0), (0.95, 1.35, 0), (1.0, 1.78, 0), (0.85, 2.15, 0), (0.55, 2.38, 0), (0.22, 2.36, 0),
         (0.0, 2.15, 0)], 0.2, 0.13, ponta=(-0.08, 1.8, 0), bulbo=0.16)


def cuspidor_s1():
    return patas_altas(joelho=1.35) + corpo_comum()[:1] + corpo_comum()[2:] + [
        E((0.55, 1.3, 0), (0.62, 0.56, 0.55), VERDE, brilho=True, aneis=6)]


def matriz_s1():
    pc = matriz_hoje()
    pc = [p for p in pc if not (p[0] == "e" and p[3] == "#e0a060")]
    pc += [E((0.95, 2.1, 0), (1.75, 1.2, 1.3), "#e0a060", rot=-8, brilho=True)]
    for k in range(9):
        a = math.tau * k / 9
        base = (0.95 + 1.2 * math.cos(a), 2.95, 0.95 * math.sin(a))
        pc.append(P(base, (0.95 + 1.6 * math.cos(a), 3.9, 1.3 * math.sin(a)), 0.22))
    return pc


# ---------------------------------------------------------------- S2: uma altura por espécie

def corredor_s2():
    xs = (-0.35, -0.05, 0.25)
    pc = seis_patas([(x, 0.32, 0.18) for x in xs], [(x + d, 0.62, 0.95) for x, d in zip(xs, (-0.4, 0.0, 0.4))],
                    [(x + d, 0.0, 1.5) for x, d in zip(xs, (-0.9, 0.0, 0.9))], 0.075, 0.12)
    pc += [E((-0.15, 0.34, 0), (0.32, 0.12, 0.24), C["ocre_claro"]),
           E((0.55, 0.32, 0), (0.55, 0.13, 0.32), C["ocre"], aneis=5),
           E((-0.58, 0.3, 0), (0.16, 0.1, 0.16), C["ocre"])]
    pc += espelho([O((-0.7, 0.34, 0.08)), Sg((-0.7, 0.26, 0.07), (-1.0, 0.24, 0.16), 0.07, 0.015, C["osso"])])
    return pc


def ferrao_s2():
    xs = (0.05, 0.3)
    pc = seis_patas([(x, 0.85, 0.14) for x in xs], [(x + d, 1.2, 0.6) for x, d in zip(xs, (-0.1, 0.35))],
                    [(x + d, 0.0, 0.9) for x, d in zip(xs, (-0.3, 0.8))], 0.075)
    pc += espelho([Sg((-0.3, 1.25, 0.14), (-0.55, 1.72, 0.32), 0.1, 0.09, C["ocre"]),
                   Sg((-0.55, 1.72, 0.32), (-0.95, 1.62, 0.3), 0.12, 0.08, C["ocre_claro"]),
                   P((-0.95, 1.62, 0.3), (-1.15, 1.45, 0.24), 0.08, C["osso"]),
                   O((-0.6, 1.58, 0.07))])
    pc += [E((-0.15, 1.1, 0), (0.32, 0.18, 0.2), C["ocre_claro"], rot=40),
           E((-0.42, 1.45, 0), (0.15, 0.13, 0.14), C["ocre"], rot=40),
           E((0.4, 0.78, 0), (0.38, 0.2, 0.22), C["ocre"], rot=-5, aneis=4)]
    pc += cauda([(0.8, 0.8, 0), (1.12, 1.0, 0), (1.25, 1.38, 0), (1.12, 1.75, 0), (0.85, 1.95, 0), (0.6, 1.88, 0)],
                0.13, 0.09, ponta=(0.48, 1.62, 0))
    return pc


def cuspidor_s2():
    xs = (-0.3, -0.05, 0.2)
    pc = seis_patas([(x, 0.42, 0.16) for x in xs], [(x + d, 0.72, 0.62) for x, d in zip(xs, (-0.3, 0.0, 0.3))],
                    [(x + d, 0.0, 0.95) for x, d in zip(xs, (-0.55, 0.0, 0.55))], 0.08, 0.1)
    pc += [E((-0.1, 0.48, 0), (0.34, 0.2, 0.26), C["ocre_claro"]),
           E((-0.5, 0.42, 0), (0.15, 0.12, 0.14), C["ocre"]),
           E((0.38, 0.95, 0), (0.62, 0.3, 0.32), C["ocre"], rot=62, aneis=5),
           E((0.66, 1.5, 0), (0.2, 0.08, 0.2), VERDE, rot=62, brilho=True)]
    pc += espelho([O((-0.62, 0.46, 0.06))])
    return pc


def matriz_s2():
    xs = (-1.0, -0.3, 0.4)
    pc = seis_patas([(x, 2.3, 0.6) for x in xs], [(x + d, 4.0, 2.0) for x, d in zip(xs, (-0.8, 0.0, 0.8))],
                    [(x + d, 0.0, 3.0) for x, d in zip(xs, (-1.7, 0.0, 1.7))], 0.16, 0.32)
    pc += [E((0.3, 2.05, 0), (1.2, 0.55, 0.95), "#e0a060", brilho=True),
           E((0.2, 2.75, 0), (1.95, 0.85, 1.65), C["ocre"], aneis=6),
           E((-1.85, 2.35, 0), (0.32, 0.26, 0.3), C["ocre_claro"], rot=-15)]
    pc += espelho([O((-2.02, 2.42, 0.13), 0.05)])
    return pc


# ---------------------------------------------------------------- S3: uma forma de cima

def corredor_s3():
    xs = (-0.3, -0.1, 0.1)
    pc = seis_patas([(x, 0.6, 0.1) for x in xs], [(x + 0.15, 0.98, 0.42) for x in xs],
                    [(x + 0.7, 0.0, 0.66) for x in xs], 0.065, 0.1)
    pc += [E((-0.1, 0.62, 0), (0.42, 0.14, 0.14), C["ocre_claro"]),
           E((0.62, 0.66, 0), (0.52, 0.15, 0.15), C["ocre"], rot=-6, aneis=5),
           P((-0.5, 0.6, 0), (-1.0, 0.56, 0), 0.2, C["ocre"])]
    pc += espelho([O((-0.5, 0.68, 0.07)), P((0.95, 0.72, 0.08), (1.4, 0.92, 0.5), 0.14, C["ocre_claro"])])
    return pc


def ferrao_s3():
    return patas_altas() + corpo_comum() + cauda(
        [(0.72, 0.95, 0), (1.0, 1.2, 0.15), (1.12, 1.5, 0.45), (0.95, 1.72, 0.8), (0.62, 1.68, 1.0), (0.38, 1.5, 1.0)],
        0.13, 0.09, ponta=(0.3, 1.25, 0.85), bulbo=0.1)


def cuspidor_s3():
    xs = (-0.3, 0.0, 0.3)
    pc = seis_patas([(x, 0.62, 0.16) for x in xs], [(x + d, 0.85, 0.62) for x, d in zip(xs, (-0.2, 0.0, 0.2))],
                    [(x + d, 0.0, 0.95) for x, d in zip(xs, (-0.45, 0.0, 0.45))], 0.07, 0.1)
    pc += [E((0.1, 0.95, 0), (0.8, 0.09, 0.8), VERDE, brilho=True),
           E((0.1, 1.02, 0), (0.68, 0.18, 0.68), C["ocre"], aneis=6),
           E((-0.82, 0.86, 0), (0.15, 0.12, 0.13), C["ocre"])]
    pc += espelho([O((-0.94, 0.9, 0.06))])
    return pc


def matriz_s3():
    pc = matriz_hoje()
    pc = [p for p in pc if not (p[0] == "e" and p[3] == "#e0a060")]
    pc += [E((0.6, 2.0, 0), (1.15, 0.75, 1.0), "#e0a060", brilho=True)]
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        base = (0.6 + 0.6 * math.cos(a), 2.6, 0.6 * math.sin(a))
        pc.append(P(base, (0.6 + 2.9 * math.cos(a), 2.85, 2.9 * math.sin(a)), 0.5, C["ocre_claro"]))
    return pc


# ---------------------------------------------------------------- K4: os estágios

ESTAGIO = [(None, 0.0, 1.0), ((0.85, 0.38, 0.16), 0.6, 0.85), ((0.6, 0.66, 0.38), 0.65, 0.8),
           ((0.46, 0.48, 0.6), 0.75, 0.66)]  # a tinta, quanto dela e o escuro: os mesmos da K4 (enxame_no.gd)


def tinge(hexa, e):
    """A conta do shader da K4: puxa a cor para a tinta com a mesma luminância e escurece."""
    tinta, a, esc = ESTAGIO[e]
    h = hexa.lstrip("#")
    c = [int(h[k:k + 2], 16) / 255.0 for k in (0, 2, 4)]
    if tinta is None:
        return hexa
    lum = c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114
    out = [max(0.02, (c[i] * (1 - a) + lum * tinta[i] * a) * esc) for i in range(3)]
    return "#%02x%02x%02x" % tuple(min(255, int(x * 255)) for x in out)


def corredor_estagio(e):
    pc = corredor_hoje()
    if e >= 1:  # estágio 2: placas no dorso
        pc += [E((-0.15, 0.96, 0), (0.25, 0.08, 0.18), C["ocre_claro"]),
               E((0.22, 1.08, 0), (0.2, 0.08, 0.2), C["ocre_claro"], rot=-10),
               E((0.55, 1.03, 0), (0.18, 0.07, 0.18), C["ocre_claro"], rot=-18)]
    if e >= 2:  # estágio 3: espinhos no dorso e nas patas
        pc += [P((x, 1.0 + 0.04 * (k % 2), 0), (x + 0.12, 1.32, 0), 0.08) for k, x in enumerate((-0.2, 0.1, 0.4))]
        pc += espelho([P((x, 0.25, 0.85), (x + 0.12 * (1 if x > 0 else -1), 0.42, 1.0), 0.06)
                       for x in (-0.65, 0.45)])
    if e >= 3:  # estágio 4: a crista e as placas grossas
        pc += [E((0.0, 0.88, 0.0), (0.5, 0.1, 0.27), C["escura"]),
               E((0.45, 0.95, 0.0), (0.42, 0.12, 0.28), C["escura"], rot=-10)]
        pc += [P((x, 1.05, 0), (x + 0.2, 1.62 - abs(x - 0.15) * 0.4, 0), 0.12) for x in (-0.3, -0.05, 0.2, 0.45)]
        pc += espelho([P((-0.58, 0.74, 0.08), (-0.7, 1.0, 0.18), 0.06)])
    out = []
    for pc_ in pc:
        if pc_[0] == "e" and not pc_[5]:
            out.append(pc_[:3] + (tinge(pc_[3], e),) + pc_[4:])
        elif pc_[0] == "s":
            out.append(pc_[:5] + (tinge(pc_[5], e),))
        else:
            out.append(pc_)
    return out


# ---------------------------------------------------------------- a folha

ESPECIES = [("corredor", 1.0), ("ferrão", 1.0), ("cuspidor", 1.0), ("matriz", 0.4)]

LINHAS = [
    ("Hoje", "o mesmo perfil de pernas altas", (corredor_hoje, ferrao_hoje, cuspidor_hoje, matriz_hoje), [
        "De lado se separam (a cauda, a bola verde, o saco).",
        "De cima e de trás, a 40 m, as pernas mandam:",
        "quatro aranhas, de tamanhos diferentes.",
    ]),
    ("S1 · O traço de hoje, maior", "a mesma família, cada marca dobrada", (corredor_s1, ferrao_s1, cuspidor_s1, matriz_s1), [
        "• Corredor: mandíbulas em foice e duas barbatanas",
        "  para trás (um V visto de trás).",
        "• Ferrão: a cauda grossa, em arco alto, com o bulbo",
        "  aceso. Cuspidor: a bola verde maior que o corpo.",
        "• Matriz: o saco maior, com uma coroa de espinhos.",
        "• O menos trabalho: os corpos de hoje, peças maiores.",
    ]),
    ("S2 · Uma altura por espécie", "cada um com a sua postura", (corredor_s2, ferrao_s2, cuspidor_s2, matriz_s2), [
        "• Corredor rente ao chão, de patas abertas (uma barata).",
        "• Ferrão empinado: as pinças da frente no ar, a cauda",
        "  atrás. Cuspidor agachado, o abdome em pé: um morteiro.",
        "• Matriz alta, com uma cúpula por cima do saco.",
        "• Lê pela altura até no meio da horda; pede andar e",
        "  ataque novos para o ferrão e o cuspidor.",
    ]),
    ("S3 · Uma forma vista de cima", "flecha, anzol, disco e estrela", (corredor_s3, ferrao_s3, cuspidor_s3, matriz_s3), [
        "• Corredor em flecha: o corpo fino, as patas para trás.",
        "• Ferrão em anzol: a cauda curva para um lado.",
        "• Cuspidor em disco, com a borda verde acesa.",
        "• Matriz em estrela: seis placas largas em volta.",
        "• Feito para a vista do drone e a de trás do robô;",
        "  de lado muda pouco.",
    ]),
]


def faixa_areia(f, x0, y0, w, h):
    f.add(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="6" fill="#a8835a"/>')


def folha_especies():
    f = Folha(1920, 1450)
    f.texto(40, 52, "As espécies · três caminhos de silhueta", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "K1: um traço exagerado por espécie, para ler a 40 m de cima e de trás. Embaixo, a K4: as placas e os "
            "espinhos a mais por estágio. Rascunho 2D antes do 3D.", 17, "#a9adb6")
    S_LADO, S_LONGE = 74, 14.0
    y0 = 110
    for i, (nome, frase, fazer, linhas) in enumerate(LINHAS):
        alto = 260
        if i > 0:
            f.add(f'<line x1="30" y1="{y0}" x2="1890" y2="{y0}" stroke="#30333a" stroke-width="2"/>')
        chao = y0 + alto - 62
        for k, ((esp, k_esc), fn) in enumerate(zip(ESPECIES, fazer)):
            cx0 = 40 + k * 345
            x = cx0 + 108
            pc = fn()
            v = Vista(f, x, chao, S_LADO * k_esc)
            v.chao(-1.4 if k < 3 else -3.5, 1.4 if k < 3 else 3.5, esp + ("" if k_esc == 1.0 else " (a 40%)"))
            desenha(v, pc, "lado")
            # a faixa de areia: de cima e de trás, em sombra, como a 40 m
            bx, by, bw, bh = cx0 + 222, y0 + 16, 112, 212
            faixa_areia(f, bx, by, bw, bh)
            f.texto(bx + 6, by + 15, "de cima", 11.5, "#5a4128")
            f.texto(bx + 6, by + bh - 74, "de trás", 11.5, "#5a4128")
            desenha(Vista(f, bx + bw / 2, by + 68, S_LONGE), pc, "cima", sombra=True)
            desenha(Vista(f, bx + bw / 2, by + bh - 10, S_LONGE), pc, "tras", sombra=True)
        nx = 1460
        f.texto(nx, y0 + 38, nome, 24, "#ee7c2c", "bold")
        f.texto(nx, y0 + 62, frase, 16, "#c9ccd3")
        for k, t in enumerate(linhas):
            f.texto(nx, y0 + 94 + k * 24, t, 15.5)
        if i == 0:
            f.texto(nx, y0 + 94 + len(linhas) * 24 + 8, "Na areia: de cima e de trás, em sombra, como a 40 m.", 14,
                    "#80858f")
        y0 += alto
    # a K4
    f.add(f'<line x1="30" y1="{y0}" x2="1890" y2="{y0}" stroke="#30333a" stroke-width="2"/>')
    chao = y0 + 215
    for e in range(4):
        x = 40 + e * 345 + 150
        v = Vista(f, x, chao, 100)
        v.chao(-1.3, 1.3, "estágio %d" % (e + 1))
        desenha(v, corredor_estagio(e), "lado")
    nx = 1460
    f.texto(nx, y0 + 38, "K4 · Os estágios", 24, "#ee7c2c", "bold")
    f.texto(nx, y0 + 62, "o corredor de hoje, do estágio 1 ao 4", 16, "#c9ccd3")
    for k, t in enumerate([
        "• A cor já entrou (§127): ocre, ferrugem, bronze-oliva,",
        "  carvão azulado. Aqui, com a mesma conta do shader.",
        "• 2: placas no dorso. 3: espinhos no dorso e nas patas.",
        "  4: placas grossas e a crista de espinhos.",
        "• Vale para todas as espécies, na forma do caminho",
        "  escolhido; peças a mais no mesmo corpo, sem animação.",
    ]):
        f.texto(nx, y0 + 94 + k * 24, t, 15.5)
    f.texto(40, 1438, "Escala de lado: 74 px por metro (a matriz a 40%; os estágios a 100 px). Na areia, as vistas de "
            "cima e de trás, todas na mesma escala (14 px por metro), como de longe.", 14, "#80858f")
    return f


if __name__ == "__main__":
    salvar(folha_especies(), "rascunho2d_especies")
