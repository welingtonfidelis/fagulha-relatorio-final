#!/usr/bin/env python3
"""Folha 2D da fauna (relatório §273): três caminhos para o planeta ter outros seres vivos além da horda.

O pedido (ele, 2026-12-11, PLANO-SONDA §7): "outros seres vivos de cada bioma, além dos insetos da horda, para o
planeta parecer mais vivo. Não precisa ser um número gigante de espécies novas; a ideia é diversificar."

Hoje o planeta só tem a horda (as ondas, os bandos da noite e o vigia na crista). A regra da calma (P5) pede que cada
sinal diga alguma coisa a quem joga; os caminhos diferem no papel dos bichos:

- A. Os gigantes de longe: um gigante manso por bioma, só ao longe, e os piões no céu. Não mudam o jogo.
- B. Os que avisam: um bando arisco por bioma; o jeito de fugir mostra de onde a onda vem.
- C. A cadeia: uma presa por bioma, que a horda caça, e o carniceiro que come as carcaças.

Todos são de outro mundo (nada de bicho da Terra). Os quadros são de lado, em metros, com a sonda em cinza para a
escala; as luzes são as da noite, nas cores da flora de cada bioma.

    python3 tools/rascunhos_fauna.py

Saída: tools/capturas/rascunhos_fauna/folha.png (+ .html).
"""
import math
import os
import random

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_fauna")

W = 1700
ALTURA = 1500
AMBAR = "#e8b04a"
CQ, HQ = 200, 200  # o quadro de cada bicho

BIOMAS = {
    "deserto": {"ceu": ("#3b2b24", "#1c1a1d"), "chao": "#6f5741", "borda": "#a7865f", "luz": "#ff8c40"},
    "gelo": {"ceu": ("#2a3644", "#19202a"), "chao": "#aab8c6", "borda": "#e4ecf3", "luz": "#73d9ff"},
    "floresta": {"ceu": ("#25302a", "#151a18"), "chao": "#28331f", "borda": "#4b5c3d", "luz": "#f259e6"},
    "alagado": {"ceu": ("#23343a", "#151c20"), "chao": "#1f3a42", "borda": "#5f8a92", "luz": "#4dffd9"},
}
LILAS = "#cc80ff"
ROSA = "#ff99d9"
GOTA = "#99f2ff"
SONDA_COR = "#58606b"
SONDA_BORDA = "#7a838f"


# ------------------------------------------------------------------------------------------------ o desenho

class V:
    """Um quadro em metros: x para a direita, y para cima; (x0, gy) em px é o ponto (0, 0)."""

    def __init__(self, w=CQ, h=HQ, s=50.0, x0=100.0, gy=170.0, bioma="deserto", ceu=True):
        self.w, self.h, self.s, self.x0, self.gy, self.bioma = w, h, s, x0, gy, bioma
        self.el = []
        if ceu:
            c0, c1 = BIOMAS[bioma]["ceu"]
            self.el.append(f"<defs><linearGradient id='ceu_{bioma}' x1='0' y1='0' x2='0' y2='1'>"
                           f"<stop offset='0' stop-color='{c1}'/><stop offset='1' stop-color='{c0}'/>"
                           "</linearGradient></defs>")
            self.el.append(f"<rect width='{w}' height='{h}' fill='url(#ceu_{bioma})'/>")
        self.el.append("<defs><filter id='bl' x='-80%' y='-80%' width='260%' height='260%'>"
                       "<feGaussianBlur stdDeviation='2.2'/></filter>"
                       "<filter id='bl2' x='-80%' y='-80%' width='260%' height='260%'>"
                       "<feGaussianBlur stdDeviation='7'/></filter></defs>")

    def p(self, x, y):
        return (self.x0 + x * self.s, self.gy - y * self.s)

    @staticmethod
    def _f(q):
        return f"{q[0]:.1f},{q[1]:.1f}"

    def suave(self, pts, fill="none", stroke=None, sw=1.0, op=1.0, fechado=True, filtro=None):
        """Uma curva por Catmull-Rom pelos pontos (em metros)."""
        q = [self.p(*a) for a in pts]
        n = len(q)
        if n < 3:
            return
        d = "M" + self._f(q[0])
        lim = n if fechado else n - 1
        for i in range(lim):
            p0 = q[(i - 1) % n] if (fechado or i > 0) else q[i]
            p1, p2 = q[i], q[(i + 1) % n]
            p3 = q[(i + 2) % n] if (fechado or i + 2 < n) else p2
            c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
            c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
            d += f" C{self._f(c1)} {self._f(c2)} {self._f(p2)}"
        if fechado:
            d += "Z"
        st = f" stroke='{stroke}' stroke-width='{sw}' stroke-linejoin='round' stroke-linecap='round'" if stroke else ""
        fl = f" filter='url(#{filtro})'" if filtro else ""
        self.el.append(f"<path d='{d}' fill='{fill}'{st} opacity='{op}'{fl}/>")

    def poli(self, pts, fill, stroke=None, sw=1.0, op=1.0):
        st = f" stroke='{stroke}' stroke-width='{sw}' stroke-linejoin='round'" if stroke else ""
        self.el.append(f"<polygon points='{' '.join(self._f(self.p(*a)) for a in pts)}' fill='{fill}'{st} "
                       f"opacity='{op}'/>")

    def linha(self, pts, larg, cor, op=1.0, suave=False, tracejado=None, filtro=None):
        larg = max(0.7, larg)
        tr = f" stroke-dasharray='{tracejado}'" if tracejado else ""
        fl = f" filter='url(#{filtro})'" if filtro else ""
        if suave and len(pts) > 2:
            self.suave(pts, "none", cor, larg, op, fechado=False, filtro=filtro)
            return
        self.el.append(f"<polyline points='{' '.join(self._f(self.p(*a)) for a in pts)}' fill='none' "
                       f"stroke='{cor}' stroke-width='{larg:.2f}' stroke-linecap='round' stroke-linejoin='round' "
                       f"opacity='{op}'{tr}{fl}/>")

    def ell(self, x, y, rx, ry, fill, rot=0.0, op=1.0, stroke=None, sw=1.0, filtro=None):
        c = self.p(x, y)
        st = f" stroke='{stroke}' stroke-width='{sw}'" if stroke else ""
        fl = f" filter='url(#{filtro})'" if filtro else ""
        self.el.append(f"<ellipse cx='{c[0]:.1f}' cy='{c[1]:.1f}' rx='{max(0.4, rx * self.s):.1f}' "
                       f"ry='{max(0.4, ry * self.s):.1f}' fill='{fill}'{st} opacity='{op}' "
                       f"transform='rotate({-rot:.1f} {c[0]:.1f} {c[1]:.1f})'{fl}/>")

    def luz(self, x, y, r, cor, forca=1.0):
        """Uma luz acesa: o halo borrado e o miolo."""
        rp = max(1.1, r * self.s)
        c = self.p(x, y)
        self.el.append(f"<circle cx='{c[0]:.1f}' cy='{c[1]:.1f}' r='{rp * 2.6:.1f}' fill='{cor}' "
                       f"opacity='{0.45 * forca:.2f}' filter='url(#bl)'/>")
        self.el.append(f"<circle cx='{c[0]:.1f}' cy='{c[1]:.1f}' r='{rp:.1f}' fill='#ffffff' opacity='0.9'/>")
        self.el.append(f"<circle cx='{c[0]:.1f}' cy='{c[1]:.1f}' r='{rp:.1f}' fill='{cor}' opacity='0.55'/>")

    def brilho(self, x, y, r, cor, op=0.35):
        c = self.p(x, y)
        self.el.append(f"<circle cx='{c[0]:.1f}' cy='{c[1]:.1f}' r='{r * self.s:.1f}' fill='{cor}' opacity='{op}' "
                       "filter='url(#bl2)'/>")

    def texto(self, x, y, t, cor=CINZA, tam=10.5, anc="start", px=False, peso=400):
        if not px:
            x, y = self.p(x, y)
        self.el.append(f"<text x='{x:.1f}' y='{y:.1f}' fill='{cor}' font-size='{tam}' text-anchor='{anc}' "
                       f"font-weight='{peso}'>{t}</text>")

    def raw(self, s):
        self.el.append(s)

    def svg(self):
        return (f"<svg width='{self.w}' height='{self.h}' xmlns='http://www.w3.org/2000/svg' "
                f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(self.el)}</svg>")


def pata(v, pts, larg, cor, op=1.0):
    """Uma pata fina: a linha e as juntas."""
    v.linha(pts, larg, cor, op)
    for q in pts[1:-1]:
        v.ell(q[0], q[1], larg / v.s * 0.75, larg / v.s * 0.75, cor, op=op)


# ------------------------------------------------------------------------------------------------ o chão e a sonda

def chao(v, tipo=None, rng=None):
    """O chão do bioma do quadro, de ponta a ponta (em px, para não depender da escala)."""
    b = BIOMAS[v.bioma]
    rng = rng or random.Random(7)
    tipo = tipo or v.bioma
    w, h, gy = v.w, v.h, v.gy
    if tipo == "alagado":
        v.raw(f"<rect x='0' y='{gy:.1f}' width='{w}' height='{h - gy:.1f}' fill='{b['chao']}' opacity='0.95'/>")
        v.raw(f"<line x1='0' y1='{gy:.1f}' x2='{w}' y2='{gy:.1f}' stroke='{b['borda']}' stroke-width='1.2' "
              "opacity='0.8'/>")
        for _ in range(9):
            x = rng.uniform(0, w)
            y = rng.uniform(gy + 6, h - 4)
            v.raw(f"<line x1='{x:.1f}' y1='{y:.1f}' x2='{x + rng.uniform(8, 26):.1f}' y2='{y:.1f}' "
                  f"stroke='{b['borda']}' stroke-width='1' opacity='0.35'/>")
        return
    v.raw(f"<rect x='0' y='{gy:.1f}' width='{w}' height='{h - gy:.1f}' fill='{b['chao']}'/>")
    v.raw(f"<line x1='0' y1='{gy:.1f}' x2='{w}' y2='{gy:.1f}' stroke='{b['borda']}' stroke-width='1.4'/>")
    if tipo == "deserto":
        for _ in range(7):
            x = rng.uniform(0, w)
            y = rng.uniform(gy + 5, h - 3)
            v.raw(f"<path d='M{x:.1f},{y:.1f} q10,-3 20,0' fill='none' stroke='{b['borda']}' stroke-width='1' "
                  "opacity='0.45'/>")
    elif tipo == "gelo":
        for _ in range(4):
            x = rng.uniform(0, w)
            y = gy + rng.uniform(4, 14)
            v.raw(f"<polyline points='{x:.1f},{y:.1f} {x + 9:.1f},{y + 4:.1f} {x + 14:.1f},{y + 2:.1f} "
                  f"{x + 24:.1f},{y + 7:.1f}' fill='none' stroke='#7d8b99' stroke-width='1' opacity='0.7'/>")
    elif tipo == "floresta":
        for _ in range(9):
            x = rng.uniform(0, w)
            a = rng.uniform(5, 11)
            v.raw(f"<path d='M{x:.1f},{gy:.1f} q-3,-{a:.1f} -{a * 0.9:.1f},-{a:.1f} M{x:.1f},{gy:.1f} "
                  f"q3,-{a:.1f} {a * 0.9:.1f},-{a * 0.9:.1f}' fill='none' stroke='#4f6a40' stroke-width='1.2' "
                  "opacity='0.8'/>")


def sonda(v, xc, vira=1, op=1.0, rotulo=True):
    """A sonda de lado, em cinza, com o centro em xc e a frente para `vira` (1 direita, -1 esquerda)."""
    def q(u, y):
        return (xc + vira * u, y)
    larg = max(0.8, 0.2 * v.s)
    for h, k, f, o in (((0.0, 1.45), (0.35, 2.3), (0.25, 0.0), 0.65), ((1.0, 1.55), (1.85, 2.35), (2.3, 0.0), 1.0),
                       ((-1.0, 1.55), (-1.85, 2.35), (-2.3, 0.0), 1.0)):
        v.linha([q(*h), q(*k), q(*f)], larg, SONDA_COR, op * o)
        v.ell(*q(f[0], 0.08), 0.22, 0.08, SONDA_COR, op=op * o)
    v.poli([q(-1.35, 1.2), q(1.35, 1.2), q(1.55, 1.6), q(1.35, 2.05), q(-1.35, 2.05), q(-1.55, 1.6)], SONDA_COR,
           SONDA_BORDA, max(0.6, 0.02 * v.s), op)
    v.ell(*q(0.15, 2.45), 0.5, 0.5, SONDA_COR, op=op, stroke=SONDA_BORDA, sw=max(0.6, 0.02 * v.s))
    v.linha([q(0.55, 2.5), q(1.75, 2.55)], max(0.7, 0.14 * v.s), SONDA_COR, op)
    if rotulo:
        a = v.p(*q(0.0, 2.95))
        if a[0] > v.w - 24:
            v.texto(v.w - 6, max(13.0, a[1] - 3), "a sonda", CINZA, 9.5, "end", px=True)
        else:
            v.texto(a[0], a[1] - 3, "a sonda", CINZA, 9.5, "middle", px=True)


# ------------------------------------------------------------------------------------------------ A. os gigantes

def a_andarilho():
    v = V(s=3.0, x0=80, gy=178, bioma="deserto")
    v.brilho(-4, 2, 22, "#ff8c40", 0.22)
    v.raw("<path d='M0,166 q40,-14 80,-4 t90,-6 t40,2 L200,178 L0,178Z' fill='#4a3a2d' opacity='0.8'/>")
    chao(v)
    fios = BIOMAS["deserto"]["luz"]
    pata(v, [(0.0, 39.0), (4.0, 52.0), (6.0, 0.0)], 1.6, "#5b4c40", 0.55)
    for x in (-4.5, -3.0, -1.5, 0.0, 1.5, 3.0, 4.5):
        ponta = 13.0 + 6.0 * math.sin(x * 1.7 + 1.0)
        v.linha([(x, 38.5), (x + 0.6, 30.0), (x + 1.4, ponta)], 0.8, "#a8957c", 0.6, suave=True)
        v.luz(x + 1.4, ponta, 0.25, fios, 0.9)
    pata(v, [(-2.0, 39.0), (-13.0, 49.0), (-18.0, 0.0)], 2.2, "#3a302a")
    pata(v, [(2.0, 39.0), (14.0, 50.0), (20.0, 0.0)], 2.2, "#3a302a")
    v.suave([(-6.5, 40.0), (-3.5, 42.6), (3.0, 43.0), (6.8, 40.6), (4.0, 38.2), (-4.0, 38.0)], "#463a31", "#7a6553",
            1.0)
    for x in (4.2, 5.3, 6.2):
        v.luz(x, 40.6 + (x - 5.0) * 0.3, 0.3, fios)
    sonda(v, 30.0, -1)
    return v.svg()


def a_monte():
    v = V(s=4.2, x0=92, gy=170, bioma="gelo")
    v.raw("<path d='M0,150 l30,-22 l22,12 l30,-30 l40,34 l30,-16 l48,26 L200,170 L0,170Z' fill='#26303b' "
          "opacity='0.9'/>")
    chao(v)
    for i in range(15):
        x = -12.5 + i * 1.8
        v.linha([(x, 1.6), (x + 0.2, 0.0)], 2.6, "#2a313a")
    v.suave([(-15.5, 1.6), (-13.5, 6.8), (-7.0, 11.5), (0.0, 12.5), (7.0, 11.0), (13.0, 6.6), (15.8, 1.8),
             (10.0, 1.1), (0.0, 0.9), (-10.0, 1.1)], "#6d7b8a", "#93a3b4", 1.0)
    v.suave([(-12.8, 7.2), (-6.6, 11.4), (0.0, 12.4), (6.9, 10.9), (12.7, 6.7), (8.0, 8.3), (2.0, 9.5),
             (-4.0, 9.3), (-9.0, 8.3)], "#e9f0f6", None, op=0.95)
    for x, h, inc in ((-8.0, 3.2, 0.6), (-4.2, 4.0, 0.4), (-0.6, 4.6, 0.2), (3.0, 3.8, 0.0), (6.6, 3.0, -0.3)):
        y0 = 12.3 - abs(x) * 0.22
        v.poli([(x - 0.7, y0 - 0.4), (x - inc, y0 + h), (x + 0.7, y0 - 0.4)], "#bfe3ff", "#e8f6ff", 0.8, 0.85)
        v.luz(x - inc * 0.4, y0 + h * 0.35, 0.22, BIOMAS["gelo"]["luz"], 0.7)
    for i in range(12):
        x = -13.0 + i * 2.4
        y = 2.3 + 0.9 * math.sin((x + 13.0) / 26.0 * math.pi)
        v.luz(x, y, 0.22, BIOMAS["gelo"]["luz"])
    v.suave([(-17.5, 0.0), (-16.5, 1.2), (-15.5, 0.0)], "#e4ecf3", None)
    sonda(v, 20.0, -1)
    return v.svg()


def a_cacho():
    v = V(s=3.6, x0=92, gy=182, bioma="floresta")
    rng = random.Random(3)
    luz = BIOMAS["floresta"]["luz"]
    for i in range(13):
        x = -30.0 + i * 5.3 + rng.uniform(-1.2, 1.2)
        h = rng.uniform(13.0, 19.0)
        r = rng.uniform(0.8, 1.3)
        v.poli([(x - r, 0.0), (x - r * 0.8, h), (x + r * 0.8, h), (x + r, 0.0)], "#1c261e", None, op=0.95)
        v.ell(x, h, r * 0.9, 0.5, "#33402f")
        v.luz(x, h + 0.2, 0.3, "#ff8c40", 0.6)
    chao(v)
    for cx, cy, k, op in ((18.0, 38.0, 0.42, 0.45), (-3.0, 30.0, 1.0, 0.92)):
        def q(x, y):
            return (cx + x * k, cy + y * k)
        # as duas fitas que descem até as copas, com as luzes
        for x0, fim, dx in ((-2.5, -20.0, -2.5), (2.0, -17.0, 2.0)):
            pts = [q(x0, -3.0), q(x0 + dx * 0.4, -8.0), q(x0 - dx * 0.2, -13.0), q(x0 + dx, fim)]
            v.linha(pts, 4.0 * k + 0.5, "#8f6fb0", 0.55 * op, suave=True)
            v.linha(pts, 1.2, "#e5d4f7", 0.5 * op, suave=True)
            v.luz(*q(x0 + dx, fim), 0.3 * k, luz, op)
            v.luz(*q(x0 - dx * 0.2, -13.0), 0.22 * k, luz, op)
        v.linha([q(-6.5, 0.5), q(-2.0, 2.5), q(2.5, 1.5), q(6.5, 3.0)], 2.2 * k + 0.4, "#5d4a72", op, suave=True)
        for bx, by, r in ((-5.5, 1.8, 3.0), (-1.8, 4.2, 4.3), (2.8, 3.0, 3.6), (6.0, 4.6, 2.4), (0.6, -0.6, 3.0),
                          (-3.8, -1.2, 2.2)):
            v.ell(*q(bx, by), r * k, r * k * 0.92, "#a77fcb", op=0.42 * op, stroke="#dcc6f2", sw=1.0)
            v.ell(*q(bx - r * 0.35, by + r * 0.4), r * k * 0.25, r * k * 0.15, "#f3e9fb", op=0.5 * op)
            v.linha([q(bx - r * 0.7, by - r * 0.3), q(bx, by - r * 0.55), q(bx + r * 0.7, by - r * 0.3)], 0.8,
                    "#e5d4f7", 0.45 * op, suave=True)
            v.luz(*q(bx, by - r * 0.15), 0.25 * k, luz, 0.8 * op)
    sonda(v, -20.0, 1)
    return v.svg()


def a_coroa():
    v = V(s=4.4, x0=104, gy=148, bioma="alagado")
    v.raw("<path d='M0,148 L0,136 q20,-8 42,-2 L48,148Z' fill='#2e3a30'/>")
    chao(v)
    luz = BIOMAS["alagado"]["luz"]
    aletas = []
    for k in range(9):
        t = math.radians(k * 40.0 + 15.0)
        aletas.append((math.sin(t), 10.5 * math.cos(t), 8.0 + 2.0 * math.cos(3.0 * t)))
    aletas.sort()
    v.ell(0.0, 0.0, 9.0, 1.6, "#34423f")
    for longe, x, h in aletas:
        perto = longe < 0.0
        cor = "#2a3734" if perto else "#4d5d5a"
        op = 1.0 if perto else 0.7
        k = 1.0 if perto else 0.8
        h *= k
        dobra = 0.15 * x
        v.suave([(x - 1.2 * k, 0.0), (x - 0.7 * k, h * 0.55), (x + dobra, h), (x + 0.9 * k + dobra * 0.5, h * 0.5),
                 (x + 1.2 * k, 0.0)], cor, "#7f9a98" if perto else None, 0.9, op)
        v.luz(x + dobra, h - 0.2, 0.22, luz, op)
        if perto:
            v.linha([(x + 1.0, h * 0.45), (x + 1.3, 0.2)], 1.0, "#dff3f6", 0.5)
    for r in (12.5, 15.0):
        v.ell(0.0, 0.0, r, 0.9, "none", stroke="#8fb9c0", sw=1.0, op=0.35)
    sonda(v, -19.5, 1)
    return v.svg()


def a_pioes():
    v = V(s=22.0, x0=96, gy=186, bioma="deserto")
    chao(v)
    sonda(v, -1.6, 1)
    v.ell(1.9, 0.02, 0.9, 0.07, "#000000", op=0.35)

    def piao(cx, cy, k, op, giro):
        for i in range(3):
            a = math.radians(giro + i * 120.0)
            ca, sa = math.cos(a), math.sin(a) * 0.38
            pts = []
            for t, w in ((0.1, 0.0), (0.45, 0.22), (1.0, 0.12), (1.45, 0.0), (1.0, -0.1), (0.45, -0.12)):
                x = (t * ca - w * math.sin(a)) * k
                y = (t * sa + w * math.cos(a) * 0.38) * k
                pts.append((cx + x, cy + y))
            v.suave(pts, "#d9cdb4", "#f3ead6", 0.8, op)
        v.ell(cx, cy, 0.16 * k, 0.12 * k, "#5a4a3e", op=op)
        v.luz(cx, cy + 0.02, 0.06 * k, BIOMAS["deserto"]["luz"], op)
        v.ell(cx, cy, 1.55 * k, 0.6 * k, "none", stroke="#f3ead6", sw=0.8, op=0.35 * op)

    piao(-2.6, 7.4, 0.35, 0.45, 40.0)
    piao(3.0, 6.8, 0.5, 0.6, 75.0)
    piao(1.9, 4.9, 1.0, 1.0, 10.0)
    return v.svg()


def a_mapa():
    w, h = 260, CQ
    e = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    cx, cy, r = 130, 100, 86
    e.append(f"<circle cx='{cx}' cy='{cy}' r='{r}' fill='none' stroke='#5c4c3c' stroke-width='9' opacity='0.85'/>")
    e.append(f"<text x='{w - 8}' y='16' fill='{CINZA}' font-size='10' text-anchor='end'>a serra</text>")
    rng = random.Random(5)
    for _ in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(18, 70)
        x, y = cx + d * math.cos(a), cy + d * math.sin(a)
        e.append(f"<rect x='{x - 2.5:.1f}' y='{y - 2.5:.1f}' width='5' height='5' fill='#6b7480' "
                 f"transform='rotate(45 {x:.1f} {y:.1f})'/>")
    e.append(f"<polygon points='{cx},{cy - 6} {cx + 5.2},{cy - 3} {cx + 5.2},{cy + 3} {cx},{cy + 6} {cx - 5.2},"
             f"{cy + 3} {cx - 5.2},{cy - 3}' fill='#b9c0c8'/>")
    e.append(f"<circle cx='{cx}' cy='{cy}' r='72' fill='none' stroke='{LARANJA}' stroke-width='1.6' "
             "stroke-dasharray='6 5'/>")
    for a in (0.6, 3.4):
        x, y = cx + 72 * math.cos(a), cy + 72 * math.sin(a)
        e.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='6' fill='{LARANJA}'/>")
        ax, ay = cx + 72 * math.cos(a + 0.3), cy + 72 * math.sin(a + 0.3)
        e.append(f"<line x1='{x:.1f}' y1='{y:.1f}' x2='{ax:.1f}' y2='{ay:.1f}' stroke='{LARANJA}' "
                 "stroke-width='2'/>")
    sx, sy = cx - 22, cy + 18
    e.append(f"<circle cx='{sx}' cy='{sy}' r='4' fill='{TEXTO}'/>")
    e.append(f"<circle cx='{sx}' cy='{sy}' r='32' fill='none' stroke='{CINZA}' stroke-width='1' "
             "stroke-dasharray='3 3'/>")
    e.append(f"<text x='8' y='{h - 8}' fill='{CINZA}' font-size='10'>pontilhado: 150 m da sonda</text>")
    e.append(f"<text x='8' y='16' fill='{LARANJA}' font-size='10'>a volta dos gigantes</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' " \
           f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(e)}</svg>"


# ------------------------------------------------------------------------------------------------ B. os que avisam

def aro(v, cx, k=1.0, op=1.0, deitado=False):
    luz = BIOMAS["deserto"]["luz"]
    if deitado:
        v.ell(cx, 0.06 * k, 0.55 * k, 0.07 * k, "#cdb78a", op=op, stroke="#8c7450", sw=0.8)
        for i in range(9):
            x = cx + (-0.5 + i * 0.125) * k
            v.linha([(x, 0.1 * k), (x + (x - cx) * 0.25, 0.32 * k)], 1.1, "#efe3c4", op)
        v.luz(cx + 0.1 * k, 0.12 * k, 0.03 * k, luz, op)
        return
    cy = 0.56 * k
    for i in range(16):
        a = math.radians(i * 22.5)
        r0, r1 = 0.54 * k, 0.72 * k
        v.poli([(cx + r0 * math.cos(a - 0.08), cy + r0 * math.sin(a - 0.08)), (cx + r1 * math.cos(a), cy + r1 * math.sin(a)),
                (cx + r0 * math.cos(a + 0.08), cy + r0 * math.sin(a + 0.08))], "#efe3c4", None, op=op)
    v.ell(cx, cy, 0.56 * k, 0.56 * k, "#d4bd8f", op=op, stroke="#8c7450", sw=1.0)
    v.ell(cx, cy, 0.38 * k, 0.38 * k, "#7fb1c6", op=0.55 * op, stroke="#8c7450", sw=0.8)
    v.ell(cx, cy, 0.12 * k, 0.12 * k, "#a68b5e", op=op)
    for a in (60.0, 90.0, 120.0):
        r = math.radians(a)
        v.luz(cx + 0.26 * k * math.cos(r), cy + 0.26 * k * math.sin(r), 0.035 * k, luz, op)


def b_aros():
    v = V(s=56.0, x0=78, gy=170, bioma="deserto")
    chao(v)
    sonda(v, 3.6, -1)
    aro(v, -0.95, 0.55, 0.6, deitado=True)
    for i, r in enumerate((0.55, 0.7, 0.85)):
        v.linha([(-0.25 - r, 0.25 + i * 0.25), (-0.65 - r, 0.25 + i * 0.25)], 1.2, "#e8d9b8", 0.5)
    v.ell(-0.55, 0.05, 0.18, 0.06, "#cdb38a", op=0.6, filtro="bl")
    aro(v, 0.15)
    return v.svg()


def lente(v, cx, k=1.0, op=1.0, foge=False):
    def q(x, y):
        return (cx + x * k, y * k)
    luz = BIOMAS["gelo"]["luz"]
    if not foge:
        pata(v, [q(0.35, 0.32), q(0.25, 0.82), q(-0.2, 0.0)], 1.8 * k, "#5b6876", op)
        pata(v, [q(0.05, 0.32), q(-0.15, 0.75), q(-0.75, 0.0)], 1.8 * k, "#5b6876", op)
    for x, h, inc in ((-0.42, 0.28, 0.12), (-0.14, 0.38, 0.1), (0.14, 0.42, 0.06), (0.4, 0.3, 0.02)):
        y0 = 0.5 - abs(x) * 0.12
        v.poli([q(x - 0.1, y0 - 0.04), q(x - inc, y0 + h), q(x + 0.1, y0 - 0.04)], "#bfe3ff", "#e8f6ff", 0.7, 0.85 * op)
        v.luz(*q(x - inc * 0.4, y0 + h * 0.3), 0.025 * k, LILAS, op)
    v.suave([q(-0.78, 0.26), q(-0.45, 0.48), q(0.2, 0.55), q(0.72, 0.38), q(0.8, 0.2), q(0.3, 0.06), q(-0.5, 0.08)],
            "#e3ebf3", "#9fb2c4", 1.0, op)
    v.suave([q(-0.7, 0.18), q(0.0, 0.1), q(0.7, 0.18), q(0.3, 0.06), q(-0.5, 0.08)], "#9fb2c4", None, op=op)
    if foge:
        pata(v, [q(0.0, 0.3), q(-0.3, 0.42), q(-0.62, 0.3)], 1.6 * k, "#5b6876", op)
    for i in range(4):
        v.luz(*q(0.7 + i * 0.02, 0.2 + i * 0.05), 0.022 * k, LILAS, op)
    v.luz(*q(0.0, 0.05), 0.04 * k, luz, 0.5 * op)


def b_lentes():
    v = V(s=56.0, x0=86, gy=170, bioma="gelo")
    chao(v)
    sonda(v, 3.5, -1)
    v.linha([(-1.6, 0.01), (-0.9, 0.01)], 1.0, "#e4ecf3", 0.8)
    v.linha([(-1.5, -0.08), (-0.8, -0.08)], 1.0, "#e4ecf3", 0.6)
    lente(v, -1.2, 0.5, 0.5)
    lente(v, 0.2)
    return v.svg()


def novelo(v, cx, cy, k=1.0, op=1.0, fechado=False):
    """Uma bola de fios que bóia baixo; fechada, vira um caroço duro e cai."""
    luz = BIOMAS["floresta"]["luz"]
    if fechado:
        v.ell(cx, cy, 0.16 * k, 0.13 * k, "#31403a", op=op, stroke="#6f9a83", sw=1.0)
        for dx in (-0.08, 0.0, 0.08):
            v.linha([(cx + dx * k, cy + 0.12 * k), (cx + dx * 1.3 * k, cy - 0.12 * k)], 0.9, "#6f9a83", op)
        v.luz(cx, cy, 0.025 * k, ROSA, 0.6 * op)
        return
    v.ell(cx, 0.02, 0.35 * k, 0.05 * k, "#000000", op=0.3 * op)
    v.brilho(cx, cy, 0.35 * k, luz, 0.25 * op)
    rng = random.Random(int(cx * 10) + 3)
    for i in range(15):
        rot = i * 24.0 + rng.uniform(-6, 6)
        v.ell(cx, cy, 0.46 * k, (0.12 + 0.3 * (i % 4) / 3) * k, "none", rot=rot, op=0.55 * op, stroke="#9fdccf",
              sw=0.9)
    for i in range(9):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.2, 0.44)
        v.luz(cx + r * math.cos(a) * k, cy + r * math.sin(a) * 0.8 * k, 0.018 * k, ROSA, op)
    v.ell(cx, cy, 0.13 * k, 0.13 * k, "#3a5a52", op=op, stroke="#9fdccf", sw=0.9)
    v.luz(cx, cy, 0.06 * k, luz, op)


def b_novelos():
    v = V(s=56.0, x0=96, gy=172, bioma="floresta")
    v.poli([(-1.75, 0.0), (-1.62, 3.4), (-1.22, 3.4), (-1.1, 0.0)], "#1c261e")
    v.luz(-1.42, 2.55, 0.06, "#ff8c40", 0.7)
    chao(v)
    sonda(v, 4.0, -1)
    novelo(v, 1.0, 1.55, 0.5, 0.45)
    novelo(v, -0.05, 0.95)
    return v.svg()


def boia(v, cx, k=1.0, op=1.0, afunda=0.0):
    def q(x, y):
        return (cx + x * k, (y - afunda) * k)
    luz = BIOMAS["alagado"]["luz"]
    for i in range(8):
        x = -0.42 + i * 0.12
        v.linha([q(x, -0.02), q(x + 0.05, -0.25), q(x - 0.03, -0.5 - 0.06 * (i % 3))], 1.0, "#c9b878", 0.3 * op,
                suave=True)
    v.ell(*q(0.0, 0.03), 0.5 * k, 0.09 * k, "#9a8a4c", op=op, stroke="#c9b878", sw=0.9)
    for x in (-0.3, -0.05, 0.22, 0.38):
        v.ell(*q(x, 0.07), 0.04 * k, 0.015 * k, "#5d5330", op=op)
    for (x0, y0), (x1, y1) in (((-0.2, 0.09), (-0.32, 0.55)), ((0.05, 0.11), (0.1, 0.63)), ((0.25, 0.09), (0.38, 0.5))):
        v.linha([q(x0, y0), q((x0 + x1) / 2 - 0.06, (y0 + y1) / 2), q(x1, y1)], 2.6 * k, "#7d7040", op, suave=True)
        v.ell(*q(x1, y1), 0.06 * k, 0.06 * k, "#e9f9f3", op=op)
        v.luz(*q(x1, y1), 0.04 * k, luz, op)


def b_boias():
    v = V(s=56.0, x0=86, gy=150, bioma="alagado")
    chao(v)
    sonda(v, 3.4, -1)
    boia(v, -1.0, 0.5, 0.5)
    boia(v, 0.1)
    for r in (0.65, 0.85):
        v.ell(0.1, 0.0, r, 0.06, "none", stroke="#8fb9c0", sw=1.0, op=0.45)
    return v.svg()


def b_fuga():
    """Os quatro jeitos de fugir, um quadrinho por bioma."""
    partes = []
    for i, (bioma, nome) in enumerate((("deserto", "rola"), ("gelo", "desliza"), ("floresta", "fecha e cai"),
                                       ("alagado", "afunda"))):
        v = V(w=99, h=99, s=40.0, x0=55, gy=82 if bioma != "alagado" else 66, bioma=bioma)
        chao(v, rng=random.Random(i))
        if bioma == "deserto":
            for j in range(3):
                v.linha([(-0.55, 0.3 + j * 0.25), (-1.1, 0.3 + j * 0.25)], 1.1, "#e8d9b8", 0.55)
            aro(v, 0.0, 0.8)
        elif bioma == "gelo":
            for j in range(3):
                v.linha([(-0.9, 0.12 + j * 0.13), (-1.35, 0.12 + j * 0.13)], 1.1, "#e4ecf3", 0.55)
            lente(v, 0.1, 0.8, foge=True)
        elif bioma == "floresta":
            novelo(v, -0.55, 1.2, 0.5, 0.35)
            v.linha([(-0.35, 1.0), (0.05, 0.35)], 1.0, ROSA, 0.6, tracejado="3 3")
            novelo(v, 0.15, 0.12, 0.9, fechado=True)
        else:
            boia(v, 0.0, 0.8, afunda=0.48)
            for r in (0.35, 0.6):
                v.ell(0.0, 0.0, r, 0.05, "none", stroke="#8fb9c0", sw=1.0, op=0.5)
            for x, y in ((-0.2, -0.3), (0.15, -0.5), (0.05, -0.15)):
                v.ell(x, y, 0.04, 0.04, "none", stroke="#cfeff2", sw=0.8, op=0.6)
        v.texto(6, 14, nome, TEXTO, 10.5, px=True)
        partes.append(v.svg())
    return ("<div style='display:grid;grid-template-columns:99px 99px;gap:2px;width:200px;height:200px'>"
            + "".join(partes) + "</div>")


def _seta(e, x0, y0, x1, y1, cor, larg=1.8, ponta=6.0):
    a = math.atan2(y1 - y0, x1 - x0)
    e.append(f"<line x1='{x0:.1f}' y1='{y0:.1f}' x2='{x1:.1f}' y2='{y1:.1f}' stroke='{cor}' stroke-width='{larg}'/>")
    p1 = (x1 - ponta * math.cos(a - 0.45), y1 - ponta * math.sin(a - 0.45))
    p2 = (x1 - ponta * math.cos(a + 0.45), y1 - ponta * math.sin(a + 0.45))
    e.append(f"<polygon points='{x1:.1f},{y1:.1f} {p1[0]:.1f},{p1[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}' fill='{cor}'/>")


def _bando(e, x, y, cor, n=6, sem=1, r=2.3):
    rng = random.Random(sem)
    for _ in range(n):
        e.append(f"<circle cx='{x + rng.uniform(-9, 9):.1f}' cy='{y + rng.uniform(-7, 7):.1f}' r='{r}' fill='{cor}'/>")


def _insetos(e, x, y, sem=2):
    rng = random.Random(sem)
    for _ in range(7):
        px, py = x + rng.uniform(-10, 10), y + rng.uniform(-6, 6)
        e.append(f"<path d='M{px - 2.5:.1f},{py:.1f} l2.5,-2.5 l2.5,2.5 l-2.5,2.5Z' fill='#d0574a'/>")


def _lugar(e, x, y):
    e.append(f"<circle cx='{x}' cy='{y}' r='9' fill='none' stroke='{CIANO}' stroke-width='1.5'/>")
    e.append(f"<circle cx='{x}' cy='{y}' r='3.5' fill='{CIANO}'/>")


def b_aviso():
    w, h = 260, CQ
    e = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    cx, cy = 132, 108
    _lugar(e, cx, cy)
    e.append(f"<circle cx='{cx + 14}' cy='{cy + 10}' r='4' fill='{TEXTO}'/>")
    e.append(f"<circle cx='{cx}' cy='{cy}' r='80' fill='none' stroke='#3a4350' stroke-width='1' "
             "stroke-dasharray='3 4'/>")
    e.append(f"<text x='{cx + 44}' y='{cy + 84}' fill='{CINZA}' font-size='9.5'>85 m</text>")
    for a, rot in ((3.55, "a onda nasce"), (0.25, "")):
        x, y = cx + 80 * math.cos(a), cy + 80 * math.sin(a)
        _insetos(e, x, y, sem=int(a * 10))
        _seta(e, x + 12 * math.cos(a + math.pi), y + 12 * math.sin(a + math.pi), x + 42 * math.cos(a + math.pi),
              y + 42 * math.sin(a + math.pi), "#d0574a", 1.6)
        if rot:
            e.append(f"<text x='{x - 34:.1f}' y='{y - 14:.1f}' fill='#e08a7e' font-size='10'>{rot}</text>")
    for (x, y), (dx, dy), sem in (((cx - 42, cy - 2), (-6, -38), 3), ((cx + 44, cy + 14), (14, 36), 4)):
        _bando(e, x, y, CIANO, sem=sem)
        _seta(e, x, y - 6 if dy < 0 else y + 6, x + dx, y + dy, CIANO, 1.6)
    _bando(e, cx + 10, cy - 52, "#4d7f92", sem=9)
    e.append(f"<text x='8' y='{h - 20}' fill='{CIANO}' font-size='10'>os bandos disparam</text>")
    e.append(f"<text x='8' y='{h - 8}' fill='{CIANO}' font-size='10'>para longe dela</text>")
    nx, ny = 226, 26
    e.append(f"<circle cx='{nx}' cy='{ny}' r='6' fill='#8a4a8a'/>")
    e.append(f"<circle cx='{nx}' cy='{ny}' r='24' fill='none' stroke='#8a4a8a' stroke-width='1' "
             "stroke-dasharray='3 3'/>")
    e.append(f"<text x='{nx - 92}' y='{ny + 4}' fill='#b98ab9' font-size='9.5'>ninho: sem bicho</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' " \
           f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(e)}</svg>"


# ------------------------------------------------------------------------------------------------ C. a cadeia

def saltao(v, cx, cy, k=1.0, op=1.0, no_chao=False):
    def q(x, y):
        return (cx + x * k, cy + y * k)
    luz = BIOMAS["deserto"]["luz"]
    if no_chao:
        pata(v, [q(0.05, -0.3), q(-0.4, -0.55), q(0.05, -cy / k + 0.06)], 3.2 * k, "#8e6c49", op)
        v.ell(cx + 0.08 * k, 0.05, 0.24 * k, 0.05 * k, "#8e6c49", op=op)
    else:
        pata(v, [q(0.05, -0.3), q(-0.38, -0.62), q(0.12, -1.1)], 3.2 * k, "#8e6c49", op)
        v.ell(*q(0.17, -1.13), 0.24 * k, 0.06 * k, "#8e6c49", op=op)
    v.suave([q(-0.36, 0.0), q(-0.25, 0.25), q(0.1, 0.3), q(0.38, 0.08), q(0.3, -0.22), q(0.0, -0.33), q(-0.3, -0.2)],
            "#c79b6a", "#e6c294", 1.0, op)
    v.ell(*q(-0.04, 0.38), 0.27 * k, 0.21 * k, GOTA, op=0.4 * op, stroke="#d4fbff", sw=0.9)
    v.brilho(*q(-0.04, 0.38), 0.2 * k, GOTA, 0.3 * op)
    for i in range(7):
        a = math.radians(20 + i * 23)
        v.linha([q(-0.04 + 0.27 * math.cos(a), 0.38 + 0.21 * math.sin(a)),
                 q(-0.04 + 0.36 * math.cos(a), 0.38 + 0.3 * math.sin(a))], 1.0, "#e6c294", op)
    for x, y in ((0.3, 0.05), (0.33, -0.06), (0.26, 0.15)):
        v.luz(*q(x, y), 0.025 * k, luz, op)


def c_saltoes():
    v = V(s=45.0, x0=92, gy=172, bioma="deserto")
    chao(v)
    sonda(v, 4.3, -1)
    v.linha([(-1.6, 0.05), (-1.1, 1.2), (-0.35, 1.55)], 1.0, "#e8d9b8", 0.5, suave=True, tracejado="3 3")
    v.ell(-1.6, 0.06, 0.25, 0.07, "#cdb38a", op=0.6, filtro="bl")
    saltao(v, 1.3, 0.62, 0.6, 0.6, no_chao=True)
    saltao(v, 0.0, 2.1)
    return v.svg()


def vela(v, cx, k=1.0, op=1.0):
    def q(x, y):
        return (cx + x * k, y * k)
    v.suave([q(-0.62, 0.16), q(-0.5, 1.0), q(-0.15, 1.85), q(0.1, 2.15), q(0.35, 1.6), q(0.66, 0.8), q(0.76, 0.16)],
            "#d6e6f5", "#eef5fb", 1.0, 0.75 * op)
    for x1, y1 in ((-0.35, 1.2), (-0.05, 1.9), (0.3, 1.45), (0.55, 0.7)):
        v.linha([q(0.05, 0.2), q(x1, y1)], 1.0, "#a9bccf", 0.7 * op)
    for x1, y1 in ((-0.2, 1.5), (0.4, 1.1)):
        v.linha([q(0.05, 0.25), q(x1, y1)], 1.8, LILAS, 0.75 * op)
        v.linha([q(0.05, 0.25), q(x1, y1)], 4.0, LILAS, 0.3 * op, filtro="bl")
    v.ell(*q(0.07, 0.17), 0.72 * k, 0.12 * k, "#8798a8", op=op)
    v.linha([q(-0.75, 0.02), q(0.85, 0.02)], 2.0, "#eef5fb", op)
    v.luz(*q(0.72, 0.2), 0.03 * k, BIOMAS["gelo"]["luz"], op)


def c_velas():
    v = V(s=45.0, x0=92, gy=172, bioma="gelo")
    chao(v)
    sonda(v, 4.4, -1)
    for y in (1.1, 1.6, 2.1):
        v.linha([(-2.0, y), (-1.3, y)], 1.0, "#e4ecf3", 0.45, tracejado="5 4")
    vela(v, -1.2, 0.5, 0.5)
    vela(v, 0.2)
    return v.svg()


def lampiao(v, cx, k=1.0, op=1.0):
    def q(x, y):
        return (cx + x * k, y * k)
    for i in range(9):
        x = -0.32 + i * 0.08
        v.linha([q(x, 0.36), q(x * 1.25, 0.0)], 3.0 * k, "#2f4a3c", op)
    v.suave([q(-0.38, 0.36), q(-0.47, 0.62), q(-0.3, 0.95), q(-0.12, 1.08), q(0.12, 1.08), q(0.3, 0.95),
             q(0.47, 0.62), q(0.38, 0.36), q(0.0, 0.31)], "#3e5f4d", "#6f9a83", 1.0, op)
    for x in (-0.22, 0.0, 0.22):
        v.linha([q(x * 1.4, 0.42), q(x * 1.7, 0.66), q(x * 0.8, 1.0)], 1.0, "#6f9a83", 0.7 * op, suave=True)
    v.linha([q(0.0, 1.06), q(0.15, 1.6), q(0.5, 1.92), q(0.7, 1.76)], 2.0 * k, "#6f9a83", op, suave=True)
    v.brilho(*q(0.72, 1.58), 0.5 * k, BIOMAS["floresta"]["luz"], 0.4 * op)
    v.ell(*q(0.72, 1.58), 0.11 * k, 0.15 * k, ROSA, op=op, stroke="#ffffff", sw=0.8)
    v.luz(*q(0.72, 1.58), 0.05 * k, BIOMAS["floresta"]["luz"], op)


def c_lampioes():
    v = V(s=45.0, x0=92, gy=172, bioma="floresta")
    v.poli([(-2.05, 0.0), (-1.92, 3.8), (-1.5, 3.8), (-1.38, 0.0)], "#1c261e")
    chao(v)
    sonda(v, 4.4, -1)
    lampiao(v, -0.9, 0.55, 0.5)
    lampiao(v, 0.3)
    return v.svg()


def c_tapetes():
    v = V(s=38.0, x0=100, gy=150, bioma="alagado")
    chao(v)
    v.raw("<path d='M0,150 L0,132 q12,-6 34,-2 q8,10 4,20Z' fill='#3a3424'/>")
    sonda(v, 4.4, -1)
    # um inseto da horda na margem (só a forma, como os do diagrama)
    for x0, x1 in ((-2.35, -2.5), (-2.15, -2.2), (-2.0, -1.88)):
        v.linha([(x0, 0.56), (x1, 0.47)], 1.3, "#d0574a")
    v.suave([(-2.5, 0.56), (-2.25, 0.76), (-1.95, 0.66), (-2.05, 0.54)], "#2b2522", "#d0574a", 1.1)
    v.texto(-2.2, 0.95, "horda", "#e08a7e", 9.5, "middle")
    luz = BIOMAS["alagado"]["luz"]
    for cx, k, op in ((0.3, 1.0, 1.0), (1.85, 0.45, 0.5)):
        for i in range(14):
            x = cx + (-1.4 + i * 0.21) * k
            v.linha([(x, -0.02), (x + 0.04, -0.2 * k), (x - 0.02, -0.38 * k)], 1.0, "#a8b56a", 0.3 * op, suave=True)
        top = [(cx + (-1.5 + i * 0.25) * k, (0.09 + 0.035 * math.sin(i * 1.7)) * k) for i in range(13)]
        v.suave([(cx - 1.55 * k, 0.0)] + top + [(cx + 1.55 * k, 0.0), (cx + 1.2 * k, -0.04 * k),
                                                  (cx - 1.2 * k, -0.04 * k)], "#6f7d3c", "#a8b56a", 0.9, op)
        for i in range(7):
            x = cx + (-1.1 + i * 0.36) * k
            v.linha([(x, 0.1 * k), (x + 0.02, 0.24 * k)], 1.0, "#a8b56a", op)
            v.luz(x + 0.02, 0.26 * k, 0.025 * k, luz, op)
    return v.svg()


def c_carniceiro():
    v = V(s=45.0, x0=96, gy=172, bioma="floresta")
    chao(v)
    luz = "#ff8c40"
    for (h, f), o in ((((-0.2, 1.95), (-0.45, 0.0)), 0.55), (((0.25, 1.95), (0.4, 0.0)), 0.55),
                      (((-0.5, 1.98), (-1.15, 0.0)), 1.0), (((0.55, 1.98), (1.2, 0.0)), 1.0)):
        v.linha([h, ((h[0] + f[0]) / 2 + (0.12 if f[0] > 0 else -0.12), 1.0), f], 1.8, "#4a3d4e", o, suave=True)
    # a carcaça embaixo: um inseto morto de patas para cima
    v.suave([(-0.42, 0.1), (-0.3, 0.32), (0.05, 0.38), (0.4, 0.26), (0.46, 0.08), (0.0, 0.02)], "#2b2522",
            "#6a4a3a", 0.9)
    for x0, x1 in ((-0.25, -0.38), (-0.05, -0.1), (0.15, 0.22), (0.32, 0.45)):
        v.linha([(x0, 0.34), (x1, 0.6), (x1 + 0.06, 0.66)], 1.3, "#2b2522")
    for x0, x1 in ((-1.25, -0.75), (-0.75, -0.25), (-0.25, 0.25), (0.25, 0.75), (0.75, 1.25)):
        v.poli([(x0, 1.96), (x1, 1.96), (x1 * 1.08, 1.58), (x0 * 1.08, 1.64)], "#4a3d4e", "#8b7690", 0.8, 0.85)
    v.poli([(-1.3, 1.98), (-0.75, 2.38), (0.0, 2.62), (0.75, 2.38), (1.3, 1.98)], "#5a4a5e", "#8b7690", 1.0)
    for x in (-0.75, 0.0, 0.75):
        v.linha([(0.0, 2.62), (x * 1.6, 1.98)], 1.0, "#8b7690", 0.9)
    for i in range(9):
        x = -1.1 + i * 0.275
        v.luz(x, 1.96 - abs(x) * 0.03, 0.025, luz)
    sonda(v, 4.6, -1)
    return v.svg()


def c_cadeia():
    w, h = 260, CQ
    e = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    cx, cy = 110, 104
    _lugar(e, cx, cy)
    e.append(f"<circle cx='{cx + 13}' cy='{cy + 10}' r='4' fill='{TEXTO}'/>")
    x, y = cx - 82, cy - 50
    _insetos(e, x, y, 7)
    _seta(e, x + 14, y + 9, cx - 22, cy - 13, "#d0574a", 1.6)
    x2, y2 = cx + 30, cy - 82
    _insetos(e, x2, y2, 8)
    _seta(e, x2 - 4, y2 + 12, cx + 6, cy - 22, "#d0574a", 1.6)
    hx, hy = 212, 92
    _bando(e, hx, hy, AMBAR, 7, 5, 2.6)
    e.append(f"<path d='M{x2 + 10},{y2 + 6} q60,10 {hx - x2 - 26},{hy - y2 - 14}' fill='none' stroke='#d0574a' "
             "stroke-width='1.6' stroke-dasharray='5 3'/>")
    _seta(e, hx - 26, hy - 12, hx - 16, hy - 8, "#d0574a", 1.6)
    e.append(f"<text x='{w - 6}' y='{hy - 44}' fill='#e08a7e' font-size='10' text-anchor='end'>1 em cada 3</text>")
    e.append(f"<text x='{hx - 30}' y='{hy + 22}' fill='{AMBAR}' font-size='10'>as presas</text>")
    for px, py in ((cx - 34, cy + 40), (cx - 10, cy + 52), (cx + 34, cy + 44)):
        e.append(f"<path d='M{px - 4},{py - 4} l8,8 M{px + 4},{py - 4} l-8,8' stroke='#8b96a3' stroke-width='1.6'/>")
    ux, uy = cx - 10, cy + 52
    e.append(f"<path d='M{ux - 11},{uy - 3} q11,-14 22,0Z' fill='#8b7690'/>")
    e.append(f"<text x='{cx - 92}' y='{cy + 84}' fill='{CINZA}' font-size='10'>depois: o carniceiro cobre as "
             "carcaças</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' " \
           f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(e)}</svg>"


# ------------------------------------------------------------------------------------------------ a folha

CAMINHOS = [
    {"letra": "A", "titulo": "Os gigantes de longe", "cor": LARANJA,
     "frase": "Bichos enormes e mansos que só se veem ao longe, na beira da serra: o planeta fica do tamanho que tem.",
     "itens": [
         ("Os bichos", "um gigante por bioma, de 25 a 45 m, e os piões no céu de todo planeta. Andam devagar numa "
                       "volta perto da serra, sempre a 150 m ou mais da sonda; de noite, as luzes deles se veem de "
                       "qualquer ponto."),
         ("No jogar", "nada muda: não avisam nem atrapalham. É o único caminho que fere a regra da calma."),
         ("No PC", "leve: de 1 a 3 gigantes por planeta, sem física, com pouco detalhe (estão longe)."),
         ("Para fazer", "médio: 4 modelos grandes e os piões pelo kit, e a volta de cada um na beira da serra."),
     ],
     "quadros": [(a_andarilho, "O andarilho · 45 m", "o tripé varre a areia com os fios"),
                 (a_monte, "O monte que anda · 30 m", "parado, é um morro de neve"),
                 (a_cacho, "O cacho · 18 m", "bolhas de gás que boiam sobre as copas"),
                 (a_coroa, "A coroa · 24 m", "um anel de barbatanas sobe e afunda"),
                 (a_pioes, "Os piões · 3 m", "três lâminas que giram planando, em todo planeta")],
     "extra": (a_mapa, "de cima: a volta deles")},
    {"letra": "B", "titulo": "Os que avisam", "cor": CIANO,
     "frase": "Bandos pequenos e ariscos perto dos caminhos; o jeito como fogem diz a quem joga o que vem.",
     "itens": [
         ("Os bichos", "um bando por bioma, de 5 a 8 bichos de 1 m, uns 6 bandos por planeta. Cada espécie foge do "
                       "seu jeito: os aros rolam, as lentes deslizam, os novelos fecham e caem, as boias afundam."),
         ("O que dizem", "abrem caminho quando a sonda chega a 15 m. Quando uma onda nasce, os bandos perto do "
                         "estudo disparam para longe dela: a poeira e o barulho mostram de que lado ela vem, uns "
                         "segundos antes. Perto de ninho vivo (80 m) não há bicho; com o ninho morto, eles voltam."),
         ("No PC", "leve: até 40 bichos no mapa; só os perto da sonda se mexem."),
         ("Para fazer", "médio: 4 modelos pequenos com o andar no shader, o bando (fugir, voltar) e o aviso ligado "
                        "às ondas."),
     ],
     "quadros": [(b_aros, "Os aros · 1,1 m", "parados, deitam e abrem os espinhos"),
                 (b_lentes, "As lentes · 1,4 m", "remam no gelo de barriga"),
                 (b_novelos, "Os novelos · 0,9 m", "bolas de fios que boiam rente ao chão"),
                 (b_boias, "As boias · 1 m", "três olhos acesos de noite"),
                 (b_fuga, "Fugindo", "um jeito por bioma")],
     "extra": (b_aviso, "de cima: o aviso da onda")},
    {"letra": "C", "titulo": "A cadeia", "cor": AMBAR,
     "frase": "Os bichos entram na luta: a horda caça as presas, e o carniceiro come as carcaças.",
     "itens": [
         ("Os bichos", "uma presa por bioma, em bandos perto dos lugares, e o carniceiro de todo planeta, que chega "
                       "depois da luta."),
         ("Na luta", "com um bando perto do estudo, 1 de cada 3 insetos da onda corre atrás dele: levar a onda até "
                     "as presas alivia o drone, mas o bando acaba."),
         ("Depois", "o carniceiro cobre uma carcaça e a come em 40 s: a espécie nova tem de ser lida antes."),
         ("No PC", "médio: o enxame ganha outro alvo, e as carcaças passam a sumir."),
         ("Para fazer", "pesado: o enxame em C++ caça os bichos; 5 modelos; o carniceiro e a corrida pelas "
                        "carcaças."),
     ],
     "quadros": [(c_saltoes, "Os saltões · 1,6 m", "um pé de mola, a bolsa d'água acesa"),
                 (c_velas, "As velas · 2,1 m", "uma lâmina só, o vento leva"),
                 (c_lampioes, "Os lampiões · 1,9 m", "um vaso em pés curtos; de noite, a luz chama a horda"),
                 (c_tapetes, "Os tapetes · 3 m", "comem na água; a horda caça na margem"),
                 (c_carniceiro, "O carniceiro · 2,5 m", "cobre a carcaça e a come, em todo planeta")],
     "extra": (c_cadeia, "de cima: a onda dividida")},
]

TABELA = [
    ("", "Espécies", "Perto da sonda", "Diz a quem joga", "No PC", "Para fazer"),
    ("Hoje", "a horda", "—", "os sinais da calma: rastros, sons, o vigia", "—", "—"),
    ("A. Os gigantes de longe", "4 gigantes e os piões", "nunca: a 150 m ou mais", "nada: é o tamanho do planeta",
     "leve", "médio"),
    ("B. Os que avisam", "4 bandos, um por bioma", "abrem caminho a 15 m",
     "de que lado vem a onda; onde há ninho", "leve", "médio"),
    ("C. A cadeia", "4 presas e o carniceiro", "no meio da luta", "a onda se divide; a carcaça tem pressa",
     "médio", "pesado (o enxame em C++)"),
]


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .hoje{{margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:10px 14px;font-size:13px;color:#c3cad3}}
    .hoje b{{color:#eef1f4}}
    .linha{{display:flex;gap:14px;margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:12px 14px}}
    .txt{{width:300px;flex:none}}
    .letra{{font-size:30px;font-weight:700;margin-right:8px}}
    .tit{{font-size:20px;font-weight:600}}
    .frase{{margin:6px 0 10px;font-size:13.5px;line-height:1.4;color:#eef1f4}}
    .item{{margin:0 0 6px;font-size:12.3px;line-height:1.38;color:#c3cad3}}
    .item b{{color:#eef1f4;font-weight:600}}
    .quadros{{display:flex;gap:8px;align-items:flex-start}}
    .q{{display:flex;flex-direction:column;gap:3px;width:200px}}
    .q.x{{width:260px}}
    .q .n{{color:#eef1f4;font-size:12px;font-weight:600}}
    .q .d{{color:{CINZA};font-size:11.3px;line-height:1.3}}
    .q svg{{border-radius:6px;display:block}}
    .q > div:first-child{{border-radius:6px;overflow:hidden}}
    table.t{{margin:4px 16px 14px;border-collapse:collapse;width:{W - 32}px;font-size:13px}}
    .t td{{padding:7px 10px;border-bottom:1px solid #2a3039}}
    .t tr:first-child td{{color:{CINZA};font-size:12px;text-transform:uppercase;letter-spacing:.5px}}
    .t td:first-child{{font-weight:600;width:190px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A fauna dos planetas — três caminhos</div>",
         "<div class='sub'>O pedido: outros seres vivos em cada bioma, além da horda, para o planeta parecer vivo; "
         "poucas espécies, para diversificar (PLANO-SONDA §7). Todos são de outro mundo, nada de bicho da Terra. Os "
         "quadros são de lado, com a sonda em cinza para a escala; as luzes são as da noite, nas cores da flora de "
         "cada bioma (deserto, gelo, floresta, alagado).</div>",
         "<div class='hoje'><b>Hoje:</b> o planeta só tem a horda (as ondas, os bandos da noite e o vigia na crista). "
         "As plantas acendem de noite, mas nada mais se mexe. A regra da calma (P5): cada sinal diz alguma coisa a "
         "quem joga, não é só enfeite.</div>"]
    for c in CAMINHOS:
        h.append("<div class='linha'><div class='txt'>"
                 f"<span class='letra' style='color:{c['cor']}'>{c['letra']}</span><span class='tit'>{c['titulo']}</span>"
                 f"<div class='frase'>{c['frase']}</div>"
                 + "".join(f"<div class='item'><b>{k}:</b> {v}</div>" for k, v in c["itens"])
                 + "</div><div class='quadros'>")
        for f, nome, desc in c["quadros"]:
            h.append(f"<div class='q'><div>{f()}</div><span class='n'>{nome}</span><span class='d'>{desc}</span></div>")
        f, nome = c["extra"]
        h.append(f"<div class='q x'><div>{f()}</div><span class='n'>{nome}</span></div></div></div>")
    h.append("<table class='t'>" + "".join("<tr>" + "".join(f"<td>{x}</td>" for x in linha) + "</tr>"
                                            for linha in TABELA) + "</table>")
    h.append("<div class='nota'>Os números são para começar e se acertam jogando. Nos três, a sonda não fere os "
             "bichos. Dá para juntar: o B agora e um gigante do A no acabamento.</div>")
    h.append("</body></html>")
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
