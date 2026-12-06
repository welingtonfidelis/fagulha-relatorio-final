#!/usr/bin/env python3
"""Rascunho 2D da H9 pelo rascunho dele (doc §134): os cinco da tropa como robôs utilitários de quatro patas, em
três caminhos para levar o desenho dele ao jogo.

O rascunho dele (docs/rascunhos/h9_robos_utilitarios_dele.jpg) traz o atirador, o antiaéreo, o lança-chamas, o pesado
e o reparador, não humanoides, brancos com chapas laranja e juntas escuras. Aqui cada robô é descrito em 3D simples
(caixas, prismas e cilindros, as peças que o 3D vai usar) e desenhado em 3/4 por uma árvore BSP (as faces na ordem
certa, cortadas onde se cruzam), com a luz fixa e a sombra no chão, na escala do robô do jogador (1,2 m). As
"juntas" de cada um (as partes que se mexem, cada uma um desenho na tela) saem da descrição.

Sai em tools/capturas/rascunho2d_tropa_patas.svg/.png. Rodar: python3 tools/rascunhos_tropa_patas.py
Medidas em metros: x para o lado, y para cima, z para a frente do robô.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import Folha, salvar  # noqa: E402

sys.setrecursionlimit(20000)

BRANCO = "#e3e1da"
CINZA = "#a3a5aa"
ESCURO = "#3b3c41"
LARANJA = "#e8792b"
VIDRO = "#1c2a40"
LENTE = "#8be0ff"
FOGO = "#ffb35c"
AZUL = "#2f6fd6"
LINHA = "#141518"


# ---------------------------------------------------------------- vetores

def soma(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cruz(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / n, a[1] / n, a[2] / n)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


# ---------------------------------------------------------------- a vista em 3/4

TH = math.radians(58)  # a frente do robô vai para a direita e um pouco para quem olha
PH = math.radians(24)  # de cima
LUZ = unit((-0.35, 0.8, 0.5))  # na vista: x para a direita, y para cima, d para quem olha
SOMBRA = (0.4, 0.0, -0.3)  # quanto a sombra anda no chão por metro de altura


def vis(p):
    """Do mundo para a vista: (x na tela, y na tela para cima, d para quem olha)."""
    x, y, z = p
    x1 = x * math.cos(TH) + z * math.sin(TH)
    z1 = -x * math.sin(TH) + z * math.cos(TH)
    return (x1, y * math.cos(PH) - z1 * math.sin(PH), z1 * math.cos(PH) + y * math.sin(PH))


# ---------------------------------------------------------------- o modelo

class Modelo:
    """As peças de um robô. `grupo` marca a junta das peças que vêm a seguir; `k` e `o` escalam e deslocam."""

    def __init__(self, nome):
        self.nome = nome
        self.prims = []  # [(faces, pontos)], faces = [(pts, cor, brilho, normal)]
        self.grupos = set()
        self.grupo = "corpo"
        self.k = 1.0
        self.o = (0.0, 0.0, 0.0)
        self.faiscas = []  # pontos onde sai uma faísca (desenhada por cima)
        self.alto = 0.0

    def t(self, p):
        return soma(self.o, mul(p, self.k))

    def _prim(self, faces):
        pts = [q for f in faces for q in f[0]]
        c = mul((sum(q[0] for q in pts), sum(q[1] for q in pts), sum(q[2] for q in pts)), 1.0 / len(pts))
        saida = []
        for f_pts, cor, brilho in faces:
            n = (0.0, 0.0, 0.0)
            for i in range(len(f_pts)):  # Newell
                a, b = f_pts[i], f_pts[(i + 1) % len(f_pts)]
                n = soma(n, ((a[1] - b[1]) * (a[2] + b[2]), (a[2] - b[2]) * (a[0] + b[0]),
                             (a[0] - b[0]) * (a[1] + b[1])))
            n = unit(n)
            fc = mul((sum(q[0] for q in f_pts), sum(q[1] for q in f_pts), sum(q[2] for q in f_pts)), 1.0 / len(f_pts))
            if dot(n, sub(fc, c)) < 0:
                n = mul(n, -1.0)
            saida.append((f_pts, cor, brilho, n))
        self.prims.append((saida, pts))
        self.grupos.add(self.grupo)
        self.alto = max(self.alto, max(q[1] for q in pts))

    def prisma(self, perfil, o, u, v, w, comp, cor, tampa=None, brilho=False):
        """O `perfil` [(a, b)] no plano (u, v) em `o`, puxado por `comp` ao longo de `w` (já no mundo)."""
        base = [soma(o, soma(mul(u, a), mul(v, b))) for a, b in perfil]
        topo = [soma(q, mul(w, comp)) for q in base]
        faces = [(base, tampa or cor, brilho), (topo, tampa or cor, brilho)]
        for i in range(len(base)):
            j = (i + 1) % len(base)
            faces.append(([base[i], base[j], topo[j], topo[i]], cor, brilho))
        self._prim(faces)

    def caixa(self, c, s, cor, tampa=None, brilho=False, yaw=0.0):
        k = self.k
        a = math.radians(yaw)
        u = (math.cos(a), 0.0, -math.sin(a))
        w = (math.sin(a), 0.0, math.cos(a))
        v = (0.0, 1.0, 0.0)
        sx, sy, sz = s[0] * k, s[1] * k, s[2] * k
        o = soma(self.t(c), mul(w, -sz / 2))
        perfil = [(-sx / 2, -sy / 2), (sx / 2, -sy / 2), (sx / 2, sy / 2), (-sx / 2, sy / 2)]
        self.prisma(perfil, o, u, v, w, sz, cor, tampa, brilho)

    def chanfro(self, c, sx, sy, z0, z1, ch, cor, tampa=None):
        """Um corpo de chapa: o octógono (sx × sy, cantos de `ch`) em volta de `c` (x, y), de z0 a z1."""
        k = self.k
        a, b, e = sx / 2 * k, sy / 2 * k, ch * k
        perfil = [(-a + e, -b), (a - e, -b), (a, -b + e), (a, b - e), (a - e, b), (-a + e, b), (-a, b - e), (-a, -b + e)]
        o = self.t((c[0], c[1], z0))
        self.prisma(perfil, o, (1, 0, 0), (0, 1, 0), (0, 0, 1), (z1 - z0) * k, cor, tampa)

    def topo(self, pts_xz, y0, y1, cor, tampa=None):
        """Um corpo visto de cima: o polígono (x, z) de y0 a y1."""
        k = self.k
        o = self.t((0.0, y0, 0.0))
        self.prisma([(x * k, z * k) for x, z in pts_xz], o, (1, 0, 0), (0, 0, 1), (0, 1, 0), (y1 - y0) * k, cor,
                    tampa)

    def _eixos(self, a, b):
        d = unit(sub(b, a))
        cima = (0.0, 1.0, 0.0) if abs(d[1]) < 0.95 else (0.0, 0.0, 1.0)
        u = unit(cruz(cima, d))
        v = cruz(d, u)
        return d, u, v

    def barra(self, a, b, w, h, cor, tampa=None):
        a, b = self.t(a), self.t(b)
        d, u, v = self._eixos(a, b)
        w, h = w * self.k / 2, h * self.k / 2
        self.prisma([(-w, -h), (w, -h), (w, h), (-w, h)], a, u, v, d, math.dist(a, b), cor, tampa)

    def cil(self, a, b, r, cor, n=10, tampa=None, brilho=False):
        a, b = self.t(a), self.t(b)
        d, u, v = self._eixos(a, b)
        r *= self.k
        perfil = [(r * math.cos(math.tau * (i + 0.5) / n), r * math.sin(math.tau * (i + 0.5) / n)) for i in range(n)]
        self.prisma(perfil, a, u, v, d, math.dist(a, b), cor, tampa, brilho)

    def garra(self, p, d, cor=LARANJA, larg=0.09, comp=0.16):
        """Um pé em garra: a cunha apontando para `d` (no chão), com a ponta cravada."""
        p = self.t(p)
        d = unit((d[0], 0.0, d[2]))
        u = unit(cruz((0, 1, 0), d))
        larg, comp = larg * self.k, comp * self.k
        perfil = [(-comp * 0.35, 0.0), (comp * 0.65, -0.02 * self.k), (-comp * 0.1, 0.12 * self.k)]
        self.prisma(perfil, soma(p, mul(u, -larg / 2)), d, (0, 1, 0), u, larg, cor)

    def pata(self, quadril, d, alcance, joelho, g, pe="garra", cor=BRANCO, pistao=False):
        """Uma pata de duas partes: a coxa sobe e sai para `d`, a canela desce até o chão."""
        d = unit((d[0], 0.0, d[2]))
        kn = soma(quadril, (d[0] * alcance * 0.45, joelho, d[2] * alcance * 0.45))
        pe_p = soma(quadril, (d[0] * alcance, 0.0, d[2] * alcance))
        pe_p = (pe_p[0], 0.1 if pe != "pata" else 0.09, pe_p[2])
        idx = len([g_ for g_ in self.grupos if g_.startswith("coxa")])
        antes = self.grupo
        self.grupo = "coxa%d" % idx
        self.barra(quadril, kn, g, g * 1.25, cor)
        lado = unit(cruz((0, 1, 0), d))
        self.cil(soma(quadril, mul(lado, -g * 0.75)), soma(quadril, mul(lado, g * 0.75)), g * 0.62, ESCURO, 8)
        if pistao:
            self.cil(soma(quadril, (0, -g * 0.9, 0)), soma(lerp(quadril, kn, 0.75), (0, -g * 0.7, 0)), g * 0.22, CINZA, 6)
        self.grupo = "canela%d" % idx
        self.cil(soma(kn, mul(lado, -g * 0.7)), soma(kn, mul(lado, g * 0.7)), g * 0.6, ESCURO, 8)
        self.cil(soma(kn, mul(lado, -g * 0.72)), soma(kn, mul(lado, -g * 0.55)), g * 0.34, LARANJA, 8)
        self.barra(kn, pe_p, g * 0.85, g, cor)
        if pe == "garra":
            self.garra(soma(pe_p, (0, -0.1, 0)), d, LARANJA, g * 1.2, g * 2.2)
        elif pe == "ancora":
            for s in (-1, 1):
                dd = unit(soma(d, mul(lado, 0.6 * s)))
                self.garra(soma(pe_p, (0, -0.1, 0)), dd, LARANJA, g * 0.9, g * 2.0)
        elif pe == "pata":
            self.cil(soma(pe_p, (0, -0.06, 0)), soma(pe_p, (0, 0.02, 0)), g * 1.25, LARANJA, 8)
        self.grupo = antes

    def quatro_patas(self, sx, sz, y, alcance, joelho, g, pe="garra", cor=BRANCO, abre=0.7, pistao=False):
        for lx in (-1, 1):
            for lz in (-1, 1):
                self.pata((lx * sx, y, lz * sz), (lx, 0, lz * abre), alcance, joelho, g, pe, cor, pistao)


# ---------------------------------------------------------------- a BSP

EPS = 1e-6


def _recorta(pts, orig, s, lado):
    out = []
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        a, b = pts[i], pts[j]
        sa, sb = s[i] * lado, s[j] * lado
        ina, inb = sa >= -EPS, sb >= -EPS
        if ina and inb:
            out.append((b, orig[i]))
        elif ina:
            out.append((lerp(a, b, sa / (sa - sb)), orig[i]))
        elif inb:
            out.append((lerp(a, b, sa / (sa - sb)), False))
            out.append((b, orig[i]))
    if len(out) < 3:
        return None
    vs = [v for v, _ in out]
    ch = [c for _, c in out]
    return vs, [ch[(i + 1) % len(out)] for i in range(len(out))]


def _bsp(polis):
    if not polis:
        return None
    raiz = polis[0]
    n = raiz["n"]
    w = dot(n, raiz["pts"][0])
    frente, tras, junto = [], [], [raiz]
    for p in polis[1:]:
        s = [dot(n, q) - w for q in p["pts"]]
        if all(abs(x) <= 1e-4 for x in s):
            junto.append(p)
        elif all(x >= -1e-4 for x in s):
            frente.append(p)
        elif all(x <= 1e-4 for x in s):
            tras.append(p)
        else:
            for lado, lista in ((1, frente), (-1, tras)):
                r = _recorta(p["pts"], p["orig"], s, lado)
                if r:
                    q = dict(p)
                    q["pts"], q["orig"] = r
                    lista.append(q)
    return (junto, _bsp(frente), _bsp(tras), n)


def _ordem(no, saida):
    if no is None:
        return
    junto, frente, tras, n = no
    if n[2] >= 0:
        _ordem(tras, saida)
        saida.extend(junto)
        _ordem(frente, saida)
    else:
        _ordem(frente, saida)
        saida.extend(junto)
        _ordem(tras, saida)


def _tom(c, i):
    r, g, b = int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16)
    return "#%02x%02x%02x" % tuple(max(0, min(255, round(x * i))) for x in (r, g, b))


def _hull(pts):
    pts = sorted(set((round(a, 2), round(b, 2)) for a, b in pts))
    if len(pts) < 3:
        return pts

    def cz(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cz(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cz(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def ladrilho(m):
    """O meio lado do ladrilho do chão: o que as patas ocupam e um pouco mais."""
    return max(abs(c) for _, ps in m.prims for q in ps for c in (q[0], q[2]) if q[1] < 0.3) + 0.12


def caixa_tela(m):
    """O retângulo do modelo na vista (em metros da vista), com o ladrilho do chão."""
    pts = [vis(q) for _, ps in m.prims for q in ps]
    pts += [vis((q[0] + SOMBRA[0] * q[1], 0.0, q[2] + SOMBRA[2] * q[1])) for _, ps in m.prims for q in ps]
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), max(xs), min(ys), max(ys)


def desenhar(f, m, ox, oy, S):
    """O modelo com a origem (o chão embaixo do meio dele) em (ox, oy), `S` pixels por metro."""
    def tela(p):
        q = vis(p)
        return (ox + q[0] * S, oy - q[1] * S)

    def pts_svg(ps):
        return " ".join("%.1f,%.1f" % p for p in ps)
    r = ladrilho(m) * 1.15
    chao = [tela((r * math.cos(a * math.tau / 32), 0, r * math.sin(a * math.tau / 32))) for a in range(32)]
    f.add(f'<polygon points="{pts_svg(chao)}" fill="#272a31"/>')
    # a sombra no chão, uma mancha por peça, na mesma opacidade
    manchas = []
    for _, ps in m.prims:
        h = _hull([tela((q[0] + SOMBRA[0] * q[1], 0.0, q[2] + SOMBRA[2] * q[1])) for q in ps])
        if len(h) >= 3:
            manchas.append(f'<polygon points="{pts_svg(h)}"/>')
    f.add('<g fill="#0e0f12" opacity="0.38">' + "".join(manchas) + "</g>")
    polis = []
    for faces, _ in m.prims:
        for f_pts, cor, brilho, n in faces:
            nv = vis(n)
            if nv[2] <= 1e-3:
                continue
            polis.append({"pts": [vis(q) for q in f_pts], "orig": [True] * len(f_pts), "cor": cor, "brilho": brilho,
                          "n": nv})
    ordem = []
    _ordem(_bsp(polis), ordem)
    for p in ordem:
        ps = [(ox + q[0] * S, oy - q[1] * S) for q in p["pts"]]
        if p["brilho"]:
            c = p["cor"]
            f.add(f'<polygon points="{pts_svg(ps)}" fill="{c}" stroke="{c}" stroke-width="1" filter="url(#brilho)"/>')
        else:
            i = 0.46 + 0.62 * max(0.0, dot(p["n"], LUZ))
            c = _tom(p["cor"], i)
            f.add(f'<polygon points="{pts_svg(ps)}" fill="{c}" stroke="{c}" stroke-width="0.9" '
                  f'stroke-linejoin="round"/>')
        d = []
        for k in range(len(ps)):
            if p["orig"][k]:
                a, b = ps[k], ps[(k + 1) % len(ps)]
                d.append("M%.1f %.1fL%.1f %.1f" % (a[0], a[1], b[0], b[1]))
        if d:
            f.add(f'<path d="{"".join(d)}" stroke="{LINHA}" stroke-width="1.3" stroke-linecap="round" fill="none"/>')
    for p in m.faiscas:
        X, Y = tela(p)
        raios = []
        for a in range(8):
            ang = math.tau * a / 8 + 0.2
            comp = 9 if a % 2 == 0 else 15
            raios.append("M%.1f %.1fL%.1f %.1f" % (X + math.cos(ang) * 3, Y + math.sin(ang) * 3,
                                                  X + math.cos(ang) * comp, Y + math.sin(ang) * comp))
        f.add(f'<path d="{"".join(raios)}" stroke="#fff3c4" stroke-width="2" fill="none" filter="url(#brilho)"/>')
        f.add(f'<circle cx="{X:.1f}" cy="{Y:.1f}" r="4" fill="{FOGO}" filter="url(#brilho)"/>')


# ---------------------------------------------------------------- o robô do jogador (a escala)

def robo(m):
    for s in (-1, 1):
        m.grupo = "perna"
        m.caixa((s * 0.09, 0.04, 0.03), (0.15, 0.08, 0.22), ESCURO)
        m.caixa((s * 0.09, 0.26, 0.0), (0.12, 0.34, 0.13), BRANCO)
        m.grupo = "braco"
        m.barra((s * 0.26, 0.76, 0.0), (s * 0.29, 0.46, 0.06), 0.09, 0.1, BRANCO)
    m.grupo = "corpo"
    m.chanfro((0, 0.6), 0.42, 0.4, -0.12, 0.14, 0.07, BRANCO)
    m.caixa((0, 0.62, 0.145), (0.2, 0.16, 0.02), AZUL)
    m.grupo = "cabeca"
    m.chanfro((0, 0.96), 0.34, 0.3, -0.14, 0.14, 0.08, BRANCO)
    m.caixa((0, 0.95, 0.145), (0.27, 0.15, 0.02), VIDRO)
    for s in (-1, 1):
        m.caixa((s * 0.07, 0.95, 0.158), (0.05, 0.05, 0.01), LENTE, brilho=True)
    m.cil((0.12, 1.1, 0.0), (0.16, 1.22, 0.0), 0.012, CINZA, 6)


# ---------------------------------------------------------------- U1: como no rascunho dele

def u1_atirador(m):
    m.topo([(-0.36, -0.5), (0.36, -0.5), (0.4, 0.15), (0.22, 0.55), (-0.22, 0.55), (-0.4, 0.15)], 0.5, 0.72, BRANCO)
    m.topo([(-0.28, -0.42), (0.28, -0.42), (0.31, 0.1), (0.17, 0.42), (-0.17, 0.42), (-0.31, 0.1)], 0.72, 0.82, BRANCO,
           CINZA)
    m.caixa((0, 0.61, 0.555), (0.34, 0.16, 0.04), LARANJA)
    for x in (-0.1, 0.0, 0.1):
        m.caixa((x, 0.61, 0.58), (0.03, 0.12, 0.02), ESCURO)
    m.caixa((-0.395, 0.61, -0.18), (0.03, 0.12, 0.42), LARANJA)
    m.caixa((0.0, 0.9, 0.05), (0.26, 0.14, 0.5), CINZA)
    m.cil((0, 0.9, 0.3), (0, 0.9, 1.3), 0.055, CINZA, 10)
    m.cil((0, 0.9, 0.62), (0, 0.9, 0.7), 0.066, LARANJA, 10)
    m.cil((0, 0.9, 1.18), (0, 0.9, 1.34), 0.085, ESCURO, 10)
    m.grupo = "mira"
    m.caixa((0, 1.05, -0.08), (0.36, 0.15, 0.22), CINZA, ESCURO)
    m.caixa((0, 1.15, -0.1), (0.14, 0.06, 0.14), ESCURO)
    for s in (-1, 1):
        m.cil((s * 0.1, 1.05, 0.03), (s * 0.1, 1.05, 0.07), 0.045, LENTE, 10, brilho=True)
    m.quatro_patas(0.34, 0.33, 0.6, 0.62, 0.26, 0.1, "ancora", abre=0.8)


def _aa_canhoes(m, y, larg, prof=0.0):
    m.grupo = "canhoes"
    ang = math.radians(38)
    d = (0.0, math.sin(ang), math.cos(ang))
    for s in (-1, 1):
        a = (s * larg, y, prof)
        b = soma(a, mul(d, 0.42))
        m.cil(a, b, 0.085, BRANCO, 10)
        m.cil(soma(a, mul(d, -0.08)), a, 0.07, LARANJA, 10)
        c = soma(b, mul(d, 0.36))
        for k in range(3):
            ang2 = math.tau * k / 3
            off = (math.cos(ang2) * 0.03, math.sin(ang2) * 0.03 * math.cos(ang), -math.sin(ang2) * 0.03 * math.sin(ang))
            m.cil(soma(b, off), soma(c, off), 0.016, ESCURO, 6)
        m.cil(soma(c, mul(d, -0.06)), c, 0.055, ESCURO, 10)


def _radar(m, base, alto):
    m.grupo = "radar"
    topo = soma(base, (0, alto, -0.04))
    m.cil(base, topo, 0.025, CINZA, 6)
    m.caixa(soma(topo, (0, 0.1, 0)), (0.42, 0.24, 0.03), BRANCO, CINZA, yaw=25)
    m.caixa(soma(topo, (0, 0.1, 0.03)), (0.05, 0.05, 0.05), ESCURO)


def u1_antiaereo(m):
    m.cil((0, 0.44, 0), (0, 0.6, 0), 0.42, BRANCO, 8, CINZA)
    m.cil((0, 0.5, 0), (0, 0.55, 0), 0.43, LARANJA, 8)
    m.quatro_patas(0.28, 0.28, 0.5, 0.64, 0.3, 0.115, "pata", abre=1.0)
    m.grupo = "torre"
    m.cil((0, 0.6, 0), (0, 0.68, 0), 0.32, ESCURO, 12)
    m.cil((0, 0.68, 0), (0, 1.02, 0), 0.29, BRANCO, 8, CINZA)
    m.caixa((-0.2, 0.84, 0.18), (0.14, 0.18, 0.03), LARANJA, yaw=-45)
    m.chanfro((0, 1.18), 0.5, 0.32, -0.22, 0.22, 0.07, BRANCO, CINZA)
    m.caixa((0, 1.2, 0.225), (0.3, 0.07, 0.02), VIDRO)
    _aa_canhoes(m, 1.2, 0.33)
    _radar(m, (0, 1.34, -0.15), 0.36)


def u1_chama(m):
    m.chanfro((0, 0.64), 0.64, 0.42, -0.42, 0.38, 0.11, BRANCO, CINZA)
    m.caixa((0, 0.55, 0.39), (0.5, 0.18, 0.03), LARANJA)
    m.caixa((0, 0.73, 0.39), (0.28, 0.05, 0.02), VIDRO)
    for s in (-1, 1):
        a, b = (s * 0.165, 0.99, -0.46), (s * 0.165, 0.99, 0.24)
        m.cil(a, b, 0.16, BRANCO, 12, CINZA)
        for z in (-0.3, 0.06):
            m.cil((a[0], a[1], z), (a[0], a[1], z + 0.06), 0.168, LARANJA, 12)
        m.cil((a[0], a[1], -0.5), a, 0.1, ESCURO, 10)
        m.cil((s * 0.12, 0.92, 0.24), (s * 0.07, 0.5, 0.34), 0.022, ESCURO, 6)
    m.grupo = "bocal"
    m.cil((0, 0.46, 0.34), (0, 0.45, 0.74), 0.07, CINZA, 10)
    m.cil((0, 0.45, 0.68), (0, 0.45, 0.8), 0.092, ESCURO, 10)
    m.cil((0, 0.45, 0.8), (0, 0.45, 0.86), 0.045, FOGO, 8, brilho=True)
    m.quatro_patas(0.29, 0.26, 0.56, 0.5, 0.2, 0.095, "garra", abre=0.8)


def u1_pesado(m):
    m.chanfro((0, 0.98), 1.0, 0.6, -0.6, 0.5, 0.16, BRANCO, CINZA)
    m.caixa((0, 0.9, 0.515), (0.44, 0.22, 0.04), LARANJA)
    for x in (-0.12, 0.0, 0.12):
        m.caixa((x, 0.9, 0.54), (0.04, 0.17, 0.02), ESCURO)
    for s in (-1, 1):
        m.caixa((s * 0.33, 1.04, 0.52), (0.12, 0.06, 0.02), LENTE, brilho=True)
        m.caixa((s * 0.56, 0.74, 0.32), (0.06, 0.52, 0.46), BRANCO, CINZA)
        m.caixa((s * 0.565, 0.5, 0.32), (0.065, 0.1, 0.46), LARANJA)
    m.grupo = "morteiros"
    m.caixa((0, 1.34, -0.12), (0.66, 0.12, 0.4), ESCURO)
    ang = math.radians(58)
    d = (0.0, math.sin(ang), math.cos(ang))
    for s in (-1, 1):
        a = (s * 0.2, 1.36, -0.2)
        b = soma(a, mul(d, 0.62))
        m.cil(a, b, 0.13, BRANCO, 12, ESCURO)
        m.cil(soma(b, mul(d, -0.14)), soma(b, mul(d, -0.04)), 0.138, LARANJA, 12)
    m.quatro_patas(0.46, 0.4, 0.86, 0.66, 0.24, 0.17, "pata", abre=0.75, pistao=True)


def u1_reparador(m):
    m.chanfro((0, 0.8), 0.48, 0.32, -0.32, 0.32, 0.08, BRANCO, CINZA)
    m.caixa((-0.245, 0.78, -0.02), (0.02, 0.14, 0.34), LARANJA)
    m.caixa((0, 0.86, 0.38), (0.22, 0.15, 0.13), CINZA, ESCURO)
    for s in (-1, 1):
        m.cil((s * 0.06, 0.87, 0.44), (s * 0.06, 0.87, 0.465), 0.035, LENTE, 8, brilho=True)
    m.caixa((0, 0.84, -0.42), (0.34, 0.22, 0.18), LARANJA, CINZA)
    m.caixa((0, 0.84, -0.515), (0.12, 0.06, 0.02), ESCURO)
    m.grupo = "guindaste"
    m.cil((0.12, 0.96, -0.16), (0.12, 1.34, -0.16), 0.04, CINZA, 8)
    m.barra((0.12, 1.32, -0.2), (0.12, 1.62, 0.42), 0.06, 0.08, BRANCO)
    m.barra((0.12, 1.55, 0.27), (0.12, 1.63, 0.45), 0.065, 0.085, LARANJA)
    m.cil((0.12, 1.6, 0.44), (0.12, 1.22, 0.44), 0.008, ESCURO, 4)
    m.caixa((0.12, 1.2, 0.44), (0.05, 0.07, 0.05), ESCURO)
    m.garra((0.12, 1.12, 0.44), (0, 0, -1), LARANJA, 0.03, 0.08)
    m.grupo = "solda"
    m.barra((-0.18, 0.8, 0.28), (-0.4, 0.98, 0.5), 0.06, 0.07, BRANCO)
    m.cil((-0.42, 0.98, 0.48), (-0.38, 0.98, 0.52), 0.05, ESCURO, 8)
    m.barra((-0.4, 0.98, 0.5), (-0.52, 0.76, 0.74), 0.05, 0.06, BRANCO)
    m.cil((-0.52, 0.76, 0.74), (-0.56, 0.7, 0.84), 0.025, LARANJA, 6)
    m.faiscas.append((-0.57, 0.68, 0.87))
    m.grupo = "pinca"
    m.barra((0.18, 0.78, 0.28), (0.34, 0.96, 0.5), 0.06, 0.07, BRANCO)
    m.barra((0.34, 0.96, 0.5), (0.38, 0.8, 0.72), 0.05, 0.06, BRANCO)
    for s in (-1, 1):
        m.barra((0.38, 0.8, 0.72), (0.38 + s * 0.05, 0.72, 0.8), 0.025, 0.03, ESCURO)
    m.quatro_patas(0.2, 0.2, 0.74, 0.74, 0.34, 0.065, "garra", abre=0.9)


# ---------------------------------------------------------------- U2: um chassi, cinco cargas

def chassi(m):
    m.chanfro((0, 0.7), 0.72, 0.36, -0.46, 0.46, 0.1, BRANCO, CINZA)
    for s in (-1, 1):
        m.caixa((s * 0.362, 0.68, 0.0), (0.02, 0.08, 0.6), LARANJA)
    m.caixa((0, 0.7, 0.465), (0.32, 0.12, 0.02), VIDRO)
    for s in (-1, 1):
        m.caixa((s * 0.09, 0.7, 0.477), (0.06, 0.04, 0.01), LENTE, brilho=True)
    m.quatro_patas(0.32, 0.32, 0.66, 0.56, 0.24, 0.1, "pata", abre=0.8)


def u2_atirador(m):
    chassi(m)
    m.grupo = "arma"
    m.caixa((0, 0.94, 0.0), (0.3, 0.12, 0.5), CINZA, ESCURO)
    m.cil((0, 0.95, 0.25), (0, 0.95, 1.12), 0.05, CINZA, 10)
    m.cil((0, 0.95, 0.5), (0, 0.95, 0.57), 0.06, LARANJA, 10)
    m.cil((0, 0.95, 1.0), (0, 0.95, 1.14), 0.078, ESCURO, 10)
    m.caixa((0, 1.06, -0.12), (0.24, 0.1, 0.16), CINZA, ESCURO)
    m.cil((0, 1.06, -0.04), (0, 1.06, 0.0), 0.04, LENTE, 8, brilho=True)


def u2_antiaereo(m):
    chassi(m)
    m.grupo = "torre"
    m.cil((0, 0.88, 0), (0, 0.95, 0), 0.26, ESCURO, 12)
    m.chanfro((0, 1.08), 0.44, 0.26, -0.2, 0.2, 0.06, BRANCO, CINZA)
    m.caixa((0, 1.1, 0.205), (0.26, 0.06, 0.02), VIDRO)
    _aa_canhoes(m, 1.1, 0.29)
    _radar(m, (0, 1.21, -0.14), 0.3)


def u2_chama(m):
    chassi(m)
    m.grupo = "carga"
    for s in (-1, 1):
        a, b = (s * 0.15, 1.03, -0.44), (s * 0.15, 1.03, 0.2)
        m.cil(a, b, 0.15, BRANCO, 12, CINZA)
        m.cil((a[0], a[1], -0.2), (a[0], a[1], -0.14), 0.158, LARANJA, 12)
        m.cil((s * 0.1, 0.96, 0.2), (s * 0.06, 0.58, 0.42), 0.02, ESCURO, 6)
    m.grupo = "bocal"
    m.cil((0, 0.55, 0.42), (0, 0.55, 0.74), 0.06, CINZA, 10)
    m.cil((0, 0.55, 0.7), (0, 0.55, 0.8), 0.08, ESCURO, 10)
    m.cil((0, 0.55, 0.8), (0, 0.55, 0.85), 0.04, FOGO, 8, brilho=True)


def u2_pesado(m):
    m.k = 1.3
    chassi(m)
    for s in (-1, 1):
        m.caixa((s * 0.4, 0.62, 0.3), (0.05, 0.4, 0.36), BRANCO, CINZA)
        m.caixa((s * 0.405, 0.44, 0.3), (0.055, 0.07, 0.36), LARANJA)
    m.grupo = "morteiros"
    m.caixa((0, 0.92, -0.1), (0.5, 0.1, 0.34), ESCURO)
    ang = math.radians(58)
    d = (0.0, math.sin(ang), math.cos(ang))
    for s in (-1, 1):
        a = (s * 0.15, 0.94, -0.16)
        b = soma(a, mul(d, 0.46))
        m.cil(a, b, 0.1, BRANCO, 12, ESCURO)
        m.cil(soma(b, mul(d, -0.11)), soma(b, mul(d, -0.03)), 0.106, LARANJA, 12)


def u2_reparador(m):
    chassi(m)
    m.caixa((0, 0.74, -0.52), (0.3, 0.2, 0.12), LARANJA, CINZA)
    m.grupo = "guindaste"
    m.cil((0.14, 0.88, -0.2), (0.14, 1.2, -0.2), 0.035, CINZA, 8)
    m.barra((0.14, 1.18, -0.24), (0.14, 1.46, 0.36), 0.055, 0.07, BRANCO)
    m.barra((0.14, 1.4, 0.22), (0.14, 1.47, 0.38), 0.06, 0.075, LARANJA)
    m.cil((0.14, 1.44, 0.37), (0.14, 1.1, 0.37), 0.007, ESCURO, 4)
    m.caixa((0.14, 1.08, 0.37), (0.045, 0.06, 0.045), ESCURO)
    m.grupo = "solda"
    m.barra((-0.2, 0.74, 0.4), (-0.36, 0.9, 0.6), 0.055, 0.065, BRANCO)
    m.barra((-0.36, 0.9, 0.6), (-0.42, 0.7, 0.8), 0.045, 0.055, BRANCO)
    m.cil((-0.42, 0.7, 0.8), (-0.44, 0.64, 0.88), 0.022, LARANJA, 6)
    m.faiscas.append((-0.45, 0.62, 0.9))


# ---------------------------------------------------------------- U3: compactos, em bando

FUNCAO = {"atirador": "#c4473a", "antiaereo": "#4f9fb0", "chama": "#e8792b", "pesado": "#8f9460",
          "reparador": "#7fbf6a"}


def pequeno(m, tipo, larg=0.44, comp=0.5, y=0.42, alto=0.22):
    m.chanfro((0, y), larg, alto, -comp / 2, comp / 2, 0.07, BRANCO, CINZA)
    m.caixa((0, y + alto / 2 + 0.008, -0.04), (larg * 0.55, 0.016, comp * 0.5), FUNCAO[tipo])
    m.caixa((0, y + 0.01, comp / 2 + 0.006), (larg * 0.5, 0.06, 0.012), VIDRO)
    m.caixa((0, y + 0.01, comp / 2 + 0.014), (larg * 0.18, 0.03, 0.008), LENTE, brilho=True)
    k = 0
    for lx in (-1, 1):
        for lz in (-1, 1):
            m.grupo = "pata%d" % k
            k += 1
            a = (lx * (larg / 2 - 0.04), y - 0.02, lz * (comp / 2 - 0.08))
            b = (lx * (larg / 2 + 0.2), 0.04, lz * (comp / 2 + 0.06))
            m.barra(a, b, 0.06, 0.07, BRANCO)
            m.cil(soma(a, (-lx * 0.05, 0, 0)), soma(a, (lx * 0.05, 0, 0)), 0.045, ESCURO, 8)
            m.cil((b[0], 0.0, b[2]), (b[0], 0.05, b[2]), 0.06, LARANJA, 8)
    m.grupo = "corpo"


def u3_atirador(m):
    pequeno(m, "atirador")
    m.grupo = "arma"
    m.cil((0, 0.6, 0.05), (0, 0.6, 0.72), 0.04, CINZA, 8)
    m.caixa((0, 0.6, 0.0), (0.16, 0.1, 0.24), CINZA, ESCURO)
    m.cil((0, 0.6, 0.64), (0, 0.6, 0.74), 0.058, ESCURO, 8)


def u3_antiaereo(m):
    pequeno(m, "antiaereo")
    m.grupo = "arma"
    m.cil((0, 0.53, 0), (0, 0.62, 0), 0.16, ESCURO, 10)
    _aa_canhoes(m, 0.68, 0.12)
    m.chanfro((0, 0.68), 0.2, 0.14, -0.1, 0.1, 0.04, BRANCO, CINZA)


def u3_chama(m):
    pequeno(m, "chama")
    m.grupo = "arma"
    m.cil((0, 0.66, -0.26), (0, 0.66, 0.12), 0.12, BRANCO, 10, CINZA)
    m.cil((0, 0.66, -0.08), (0, 0.66, -0.03), 0.126, LARANJA, 10)
    m.cil((0, 0.38, 0.25), (0, 0.38, 0.5), 0.045, CINZA, 8)
    m.cil((0, 0.38, 0.5), (0, 0.38, 0.54), 0.03, FOGO, 6, brilho=True)


def u3_pesado(m):
    pequeno(m, "pesado", larg=0.6, comp=0.66, y=0.5, alto=0.3)
    m.grupo = "arma"
    ang = math.radians(58)
    d = (0.0, math.sin(ang), math.cos(ang))
    for s in (-1, 1):
        a = (s * 0.11, 0.64, -0.12)
        m.cil(a, soma(a, mul(d, 0.34)), 0.08, BRANCO, 10, ESCURO)


def u3_reparador(m):
    pequeno(m, "reparador")
    m.grupo = "arma"
    m.cil((0.08, 0.53, -0.1), (0.08, 0.78, -0.1), 0.025, CINZA, 6)
    m.barra((0.08, 0.77, -0.13), (0.08, 0.9, 0.3), 0.04, 0.05, LARANJA)
    m.cil((0.08, 0.88, 0.3), (0.08, 0.66, 0.3), 0.006, ESCURO, 4)
    m.barra((-0.12, 0.42, 0.24), (-0.22, 0.5, 0.44), 0.04, 0.045, BRANCO)
    m.cil((-0.22, 0.5, 0.44), (-0.24, 0.44, 0.52), 0.018, LARANJA, 6)
    m.faiscas.append((-0.25, 0.42, 0.55))


# ---------------------------------------------------------------- a folha

NOMES = [("atirador", "Atirador"), ("antiaereo", "Antiaéreo"), ("chama", "Lança-chamas"), ("pesado", "Pesado"),
         ("reparador", "Reparador")]

CAMINHOS = [
    ("U1 · Como no rascunho", "cada um com o seu corpo", "u1", [
        "• Os cinco como você desenhou: cada um com o",
        "  seu chassi, as suas patas e a sua arma.",
        "• De longe se lê pela forma: o canhão comprido,",
        "  o radar, os tanques, os morteiros, o guindaste.",
        "• Do 1,2 m do atirador aos 2 m do pesado.",
        "• Cinco esqueletos e cinco andares (o pesado pisa",
        "  devagar, o reparador anda como aranha).",
        "• O que dá mais trabalho dos três.",
    ]),
    ("U2 · Um chassi, cinco cargas", "a mesma base; muda o que vai em cima", "u2", [
        "• Um chassi só (o corpo e as quatro patas); a",
        "  função é o módulo de cima, que a fábrica monta.",
        "• O pesado é o mesmo chassi 1,3 vez maior.",
        "• Um esqueleto e um andar para os cinco.",
        "• De longe se lê pelo módulo; de perto os cinco",
        "  ficam parecidos (uma frota da colônia).",
        "• Trabalho médio.",
    ]),
    ("U3 · Compactos, em bando", "menores, mais simples, muitos", "u3", [
        "• O corpo a 0,4 m do chão; patas de uma peça só.",
        "• Poucas juntas: o corpo, as quatro patas e a arma.",
        "  A tropa de 16 fica a mais barata de desenhar.",
        "• A cor da função numa placa em cima, para ler",
        "  da vista do drone.",
        "• Anda aos pulinhos, como bicho pequeno: um",
        "  enxame nosso contra o deles. Menos imponentes.",
    ]),
]


def montar(prefixo, tipo):
    m = Modelo(tipo)
    globals()["%s_%s" % (prefixo, tipo)](m)
    return m


def folha_tropa_patas():
    f = Folha(1920, 1340)
    f.texto(40, 52, "A tropa pelo seu rascunho · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "H9: os cinco como robôs utilitários de quatro patas, não humanoides (docs/rascunhos/"
            "h9_robos_utilitarios_dele.jpg), brancos com chapas laranja. Rascunho 2D antes do 3D.", 17, "#a9adb6")
    linhas = []
    for nome, frase, prefixo, notas in CAMINHOS:
        ms = [montar(prefixo, t) for t, _ in NOMES]
        r = Modelo("robo")
        robo(r)
        linhas.append((nome, frase, notas, [r] + ms))
    # uma escala só para as três fileiras: a mais larga cabe entre x 40 e 1420
    S = 999.0
    for _, _, _, ms in linhas:
        larg = sum(caixa_tela(m)[1] - caixa_tela(m)[0] for m in ms)
        S = min(S, (1358 - 34 * (len(ms) - 1)) / larg)
    S = min(S, 230.0)
    for i, (nome, frase, notas, ms) in enumerate(linhas):
        y0 = 108 + i * 405
        if i > 0:
            f.add(f'<line x1="30" y1="{y0}" x2="1890" y2="{y0}" stroke="#30333a" stroke-width="2"/>')
        caixas = [caixa_tela(m) for m in ms]
        larg = sum(c[1] - c[0] for c in caixas) * S
        gap = (1358 - larg) / (len(ms) - 1)
        x = 62.0
        base = y0 + 36 + max(c[3] for c in caixas) * S  # o alto do mais alto encosta no topo da fileira
        for (m, c), (tipo, rot) in zip(zip(ms, caixas), [("robo", "o robô (você)")] + NOMES):
            ox = x - c[0] * S
            desenhar(f, m, ox, base, S)
            yl = base - c[2] * S + 26
            f.texto(ox, yl, rot, 16, "#d6d8dd", "bold", "middle")
            if tipo != "robo":
                juntas = len(m.grupos)
                f.texto(ox, yl + 20, ("%.1f m · %d juntas" % (m.alto, juntas)).replace(".", ","), 13, "#80858f",
                        ancora="middle")
            else:
                f.texto(ox, yl + 20, "1,2 m, para a escala", 13, "#80858f", ancora="middle")
            x += (c[1] - c[0]) * S + gap
        nx = 1450
        f.texto(nx, y0 + 40, nome, 25, "#ee7c2c", "bold")
        f.texto(nx, y0 + 66, frase, 16, "#c9ccd3")
        for k, t in enumerate(notas):
            f.texto(nx, y0 + 102 + k * 25, t, 16)
    f.texto(40, 1328, "Juntas: as partes que se mexem (o corpo, a torre ou a arma, as partes das patas, os braços); cada "
            "uma é um desenho na tela. A tropa de hoje: 1,2 a 1,55 m e 53 a 60 peças por robô.", 14, "#80858f")
    return f


if __name__ == "__main__":
    salvar(folha_tropa_patas(), "rascunho2d_tropa_patas")
