#!/usr/bin/env python3
"""Folha 2D da pancada do □ reimaginada (relatório §224): três caminhos, para ele escolher antes de ir ao jogo.

O pedido (ele, 2026-12-08, PLANO-SONDA §7): "reimaginar a pancada do □". Hoje (`Pilotagem._pancada`, `Num`) o casco
sobe 32 cm e bate; a onda pega 4,2 m em volta dos pés, dá 12 de dano (os pequenos morrem), joga os outros para fora,
tontos, fere um ninho perto e sacode os grudados. Volta em 8 s. Num bicho de seis patas e 3 m, o gesto quase não
aparece.

- A. O bote: segurando □ a sonda empina com as patas da frente no ar; soltando, crava as duas num leque à frente.
- B. O salto: os seis pistões disparam, a sonda pula por cima do cerco e cai com uma onda.
- C. A descarga: os pés cravam no chão, um raio desce pelas patas e paralisa o bando em volta, sem espalhar.

Cada caminho tem três quadros de lado (a sonda em silhueta, as patas pelo mesmo IK de duas peças do jogo), a vista de
cima com a área e o que acontece com os insetos, e os números para começar.

    python3 tools/rascunhos_pancada.py

Saída: tools/capturas/rascunhos_pancada/folha.png (+ .html).
"""
import math
import os
import random

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_pancada")

W = 1600
ALTURA = 1900
FUNDO = "#15181d"
CARTAO = "#1c2027"
CHAO = "#3a332c"
CASCO = "#ddd7c8"
CASCO_LONGE = "#8f8a7e"
LARANJA = "#dd7631"
GRAFITE = "#3e4146"
ESCURO = "#24262a"
CIANO = "#58d6ff"
INSETO = "#b8452e"
INSETO_ESC = "#7a2d1f"
CINZA = "#8b96a3"
TEXTO = "#d8dde4"
POEIRA = "#b49a7c"

COXA, CANELA = 1.35, 1.75  # m: as duas peças da pata (o IK do jogo também é de duas peças)
QUADRIS = [(1.05, -0.2), (0.0, -0.25), (-1.05, -0.2)]  # frente, meio, trás (x para a frente)
PES = [(2.3, 0.0), (0.2, 0.0), (-2.1, 0.0)]


# ------------------------------------------------------------------------------------------------ o desenho de lado

def gira(p, graus):
    a = math.radians(graus)
    return (p[0] * math.cos(a) - p[1] * math.sin(a), p[0] * math.sin(a) + p[1] * math.cos(a))


def joelho(h, f):
    """O joelho da pata de h até f, dobrado para cima (como a sonda)."""
    dx, dy = f[0] - h[0], f[1] - h[1]
    d = max(abs(COXA - CANELA) + 0.01, min(COXA + CANELA - 0.01, math.hypot(dx, dy)))
    ux, uy = dx / max(1e-6, math.hypot(dx, dy)), dy / max(1e-6, math.hypot(dx, dy))
    a = (COXA ** 2 - CANELA ** 2 + d ** 2) / (2 * d)
    hh = math.sqrt(max(0.0, COXA ** 2 - a ** 2))
    px, py = h[0] + ux * a, h[1] + uy * a
    k1 = (px - uy * hh, py + ux * hh)
    k2 = (px + uy * hh, py - ux * hh)
    k = k1 if k1[1] > k2[1] else k2
    # o pé no fim da canela (se o alvo estava longe demais, para onde a pata alcança)
    kx, ky = f[0] - k[0], f[1] - k[1]
    kd = max(1e-6, math.hypot(kx, ky))
    pe = (k[0] + kx / kd * CANELA, k[1] + ky / kd * CANELA)
    return k, pe


class Quadro:
    """Um quadro de lado: metros com o chão em y = 0, x para a direita."""

    def __init__(self, w=288, h=215, chao=192, s=33.0, cx=144):
        self.w, self.h, self.chao, self.s, self.cx = w, h, chao, s, cx
        self.el = []

    def px(self, p):
        return (self.cx + p[0] * self.s, self.chao - p[1] * self.s)

    def poli(self, pts, cor, contorno=ESCURO, w=1.6, extra=""):
        d = " ".join("%.1f,%.1f" % self.px(p) for p in pts)
        self.el.append(f"<polygon points='{d}' fill='{cor}' stroke='{contorno}' stroke-width='{w}' "
                       f"stroke-linejoin='round' {extra}/>")

    def linha(self, a, b, cor, w=2.0, extra=""):
        (x1, y1), (x2, y2) = self.px(a), self.px(b)
        self.el.append(f"<line x1='{x1:.1f}' y1='{y1:.1f}' x2='{x2:.1f}' y2='{y2:.1f}' stroke='{cor}' "
                       f"stroke-width='{w}' stroke-linecap='round' {extra}/>")

    def circ(self, c, r_m, cor, contorno=ESCURO, w=1.2, extra=""):
        x, y = self.px(c)
        self.el.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r_m * self.s:.1f}' fill='{cor}' stroke='{contorno}' "
                       f"stroke-width='{w}' {extra}/>")

    def caminho(self, pts, cor, w=2.0, extra=""):
        d = "M" + " L".join("%.1f,%.1f" % self.px(p) for p in pts)
        self.el.append(f"<path d='{d}' fill='none' stroke='{cor}' stroke-width='{w}' stroke-linecap='round' "
                       f"stroke-linejoin='round' {extra}/>")

    def texto(self, p, t, cor=CINZA, tam=11, ancora="middle"):
        x, y = self.px(p)
        self.el.append(f"<text x='{x:.1f}' y='{y:.1f}' fill='{cor}' font-size='{tam}' text-anchor='{ancora}'>{t}</text>")

    def legenda(self, t):
        t = t.replace("□", "<tspan font-family='Apple Symbols' font-size='15'>□</tspan>")
        self.el.append(f"<text x='{self.w / 2:.1f}' y='20' fill='{TEXTO}' font-size='12' text-anchor='middle'>{t}</text>")

    def svg(self):
        chao = (f"<rect x='0' y='{self.chao}' width='{self.w}' height='{self.h - self.chao}' fill='{CHAO}'/>"
                f"<line x1='0' y1='{self.chao}' x2='{self.w}' y2='{self.chao}' stroke='#544a3f' stroke-width='1.5'/>")
        return (f"<svg width='{self.w}' height='{self.h}' viewBox='0 0 {self.w} {self.h}' xmlns='http://www.w3.org/2000/svg'>"
                f"<rect width='{self.w}' height='{self.h}' fill='#20252d'/>{chao}{''.join(self.el)}</svg>")


def sonda(q, x=0.0, alto=1.55, inclina=0.0, pes=None, brilho=None, cravos=False, de_tras=True):
    """A sonda de lado (a frente para a direita): o chassi, a torre com o canhão, o drone no peito e três patas
    (as de trás, mais escuras, um pouco atrás)."""
    pes = pes or PES
    centro = (x, alto)

    def mundo(p):
        g = gira(p, inclina)
        return (centro[0] + g[0], centro[1] + g[1])

    def pata(i, desloca, cor_coxa, cor_canela, largura):
        h = mundo(QUADRIS[i])
        f = (x + pes[i][0] + desloca, pes[i][1])
        k, pe = joelho(h, f)
        q.linha(h, k, ESCURO, largura + 3)
        q.linha(h, k, cor_coxa, largura)
        q.linha(k, pe, ESCURO, largura + 2)
        q.linha(k, pe, cor_canela, largura - 2)
        if brilho:
            q.linha(h, k, brilho, 2.2, "opacity='0.95'")
            q.linha(k, pe, brilho, 2.0, "opacity='0.95'")
        q.circ(k, 0.13, LARANJA, w=1.4)
        q.poli([(pe[0] - 0.22, pe[1]), (pe[0] + 0.22, pe[1]), (pe[0] + 0.12, pe[1] + 0.14), (pe[0] - 0.12, pe[1] + 0.14)],
               GRAFITE, w=1.0)
        if cravos and pe[1] < 0.05:
            q.poli([(pe[0] - 0.09, 0.0), (pe[0] + 0.09, 0.0), (pe[0], -0.42)], "#9aa3ad", w=0.8)
        return pe

    if de_tras:
        for i in range(3):
            pata(i, 0.18, CASCO_LONGE, "#5b5f66", 6)
    corpo = [(-1.55, 0.1), (-1.5, -0.35), (1.3, -0.38), (1.62, -0.02), (1.45, 0.42), (-1.2, 0.48)]
    q.poli([mundo(p) for p in corpo], CASCO, w=2.0)
    q.caminho([mundo((-1.35, 0.06)), mundo((1.48, 0.06))], LARANJA, 4)
    torre = [(-0.55, 0.46), (0.75, 0.46), (0.68, 0.98), (-0.45, 0.98)]
    q.poli([mundo(p) for p in torre], CASCO, w=2.0)
    q.poli([mundo(p) for p in [(0.7, 0.66), (2.05, 0.68), (2.05, 0.8), (0.7, 0.82)]], GRAFITE, w=1.2)
    q.poli([mundo(p) for p in [(-0.3, 0.78), (0.4, 0.78), (0.4, 0.9), (-0.3, 0.9)]], LARANJA, w=0.8)
    q.circ(mundo((1.42, 0.02)), 0.17, CIANO, w=1.4)
    pes_mundo = [pata(i, 0.0, CASCO, CASCO, 8) for i in range(3)]
    return pes_mundo


def inseto(q, x, y=0.0, vira=0.0, cor=INSETO, morto=False, voa=None, tonto=False, preso=False, esq=False):
    """Um inseto de lado (um corredor): o corpo, a cabeça e as patas."""
    s = -1.0 if esq else 1.0
    c = (x, y + 0.32)
    corpo = [(c[0] + s * math.cos(math.radians(a + vira)) * 0.5 * (1 if a % 180 else 1),
              c[1] + math.sin(math.radians(a + vira)) * 0.2) for a in range(0, 360, 30)]
    for k in (-0.3, 0.0, 0.3):
        q.linha((c[0] + s * k, c[1]), (c[0] + s * (k + 0.18), y), INSETO_ESC, 1.6)
    q.poli(corpo, cor if not morto else "#6b6f76", INSETO_ESC if not morto else "#44474d", 1.0)
    q.circ((c[0] + s * 0.55, c[1] + 0.06), 0.16, cor if not morto else "#6b6f76", INSETO_ESC, 1.0)
    if morto:
        a, b = q.px((c[0] - 0.25, c[1] + 0.35)), q.px((c[0] + 0.25, c[1] + 0.85))
        q.el.append(f"<path d='M{a[0]:.1f},{a[1]:.1f} L{b[0]:.1f},{b[1]:.1f} M{a[0]:.1f},{b[1]:.1f} L{b[0]:.1f},{a[1]:.1f}' "
                    f"stroke='#e8e2d6' stroke-width='2' stroke-linecap='round'/>")
    if voa:
        dx, dy = voa
        for k in (0, 1, 2):
            q.linha((c[0] - dx * (0.35 + 0.25 * k), c[1] - dy * (0.35 + 0.25 * k) + 0.1 * (k - 1)),
                    (c[0] - dx * (0.7 + 0.25 * k), c[1] - dy * (0.7 + 0.25 * k) + 0.1 * (k - 1)), "#e8e2d6", 1.2,
                    "opacity='0.6'")
    if tonto:
        for k in range(3):
            a = k * 2.1
            q.circ((c[0] + math.cos(a) * 0.35, c[1] + 0.6 + math.sin(a) * 0.12), 0.06, "#ffd36b", "none", 0)
    if preso:
        pts = []
        for k in range(25):
            a = k / 24 * math.tau
            r = 0.66 + (0.1 if k % 2 else -0.04)
            pts.append((c[0] + math.cos(a) * r * 1.1, c[1] + 0.05 + math.sin(a) * r * 0.62))
        q.caminho(pts, CIANO, 1.4, "opacity='0.95'")


def raio_eletrico(q, a, b, partes=7, desvio=0.18, cor=CIANO, w=2.2, semente=1):
    rnd = random.Random(semente)
    pts = [a]
    for k in range(1, partes):
        t = k / partes
        p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        nx, ny = -(b[1] - a[1]), b[0] - a[0]
        n = max(1e-6, math.hypot(nx, ny))
        d = rnd.uniform(-desvio, desvio)
        pts.append((p[0] + nx / n * d, p[1] + ny / n * d))
    pts.append(b)
    q.caminho(pts, "#ffffff", w * 0.45, "opacity='0.9'")
    q.caminho(pts, cor, w, "opacity='0.75'")


def onda(q, x, lados=(-1, 1), alcance=3.0, cor=LARANJA, k=3, alto=0.9):
    """Os arcos da onda que sai do chão para os lados."""
    for lado in lados:
        for i in range(k):
            r = alcance * (0.45 + 0.28 * i)
            pts = [(x + lado * r * math.cos(a), r * math.sin(a) * alto / alcance)
                   for a in [math.radians(t) for t in range(5, 80, 8)]]
            q.caminho(pts, cor, 2.6 - 0.6 * i, f"opacity='{0.95 - 0.25 * i:.2f}'")


def poeira(q, x, larg=1.2, n=5, semente=3):
    rnd = random.Random(semente)
    for _ in range(n):
        q.circ((x + rnd.uniform(-larg, larg), rnd.uniform(0.05, 0.35)), rnd.uniform(0.12, 0.28), POEIRA, "none", 0,
               "opacity='0.55'")


# ------------------------------------------------------------------------------------------------ os quadros

def q_hoje_1():
    q = Quadro()
    sonda(q, -0.6, alto=1.87)
    q.linha((-0.6, 3.0), (-0.6, 3.45), CINZA, 1.4)
    q.texto((-0.6, 3.6), "+32 cm", CINZA, 11)
    for xi in (-3.6, 2.6, 3.7):
        inseto(q, xi, esq=xi > 0)
    return q.svg()


def q_hoje_2():
    q = Quadro()
    sonda(q, -0.6, alto=1.41)
    onda(q, -0.6, alcance=3.4)
    poeira(q, -0.6, 2.4, 8)
    inseto(q, -4.3, 0.5, vira=20, voa=(-1, 0.3), tonto=True)
    inseto(q, 3.9, 0.6, vira=-25, voa=(1, 0.3), esq=True, tonto=True)
    inseto(q, 2.6, morto=True, esq=True)
    return q.svg()


def q_a1():
    q = Quadro()
    pes = [(2.25, 2.55), (0.35, 0.0), (-2.05, 0.0)]
    sonda(q, -1.6, alto=2.0, inclina=24, pes=pes)
    for xi in (1.8, 2.9, 3.9):
        inseto(q, xi, esq=True)
    q.legenda("segura □: empina")
    return q.svg()


def q_a2():
    q = Quadro()
    pes = [(3.3, 0.0), (0.3, 0.0), (-2.2, 0.0)]
    sonda(q, -1.9, alto=1.25, inclina=-10, pes=pes)
    xf = -1.9 + 3.3
    # as rachaduras e o leque à frente
    for k, (dx, dy) in enumerate([(1.4, 0.0), (2.6, 0.0), (3.6, 0.0)]):
        q.caminho([(xf + dx - 0.5, 0.0), (xf + dx - 0.2, -0.12), (xf + dx + 0.2, 0.0)], "#141210", 2.2)
    onda(q, xf, lados=(1,), alcance=3.6, k=3, alto=1.4)
    poeira(q, xf, 0.6, 6)
    inseto(q, xf + 1.5, 0.0, morto=True, esq=True)
    inseto(q, xf + 2.4, 0.9, vira=-30, voa=(1, 0.4), esq=True)
    inseto(q, -4.5, 0.0)
    q.legenda("solta: crava as duas da frente")
    return q.svg()


def q_a3():
    q = Quadro()
    sonda(q, -1.7)
    inseto(q, 1.6, morto=True, esq=True)
    inseto(q, 2.7, morto=True, esq=True)
    inseto(q, 4.1, 1.1, vira=-40, voa=(1, 0.5), esq=True, tonto=True)
    inseto(q, -4.4, 0.0, tonto=True)
    q.legenda("à frente: 30 de dano; atrás: só o tranco")
    return q.svg()


def q_b1():
    q = Quadro()
    pes = [(2.5, 0.0), (0.2, 0.0), (-2.4, 0.0)]
    sonda(q, -1.8, alto=0.95, pes=pes)
    poeira(q, -1.8, 2.6, 9)
    for xi in (-4.3, 1.2, 2.3):
        inseto(q, xi, esq=xi > -1.8)
    q.legenda("toque □: agacha e os pistões disparam")
    return q.svg()


def q_b2():
    q = Quadro(cx=150)
    # a trajetória: de -3,2 até 3,4 m
    traj = [(-3.2 + 6.6 * t, 0.9 + 3.2 * math.sin(math.pi * t)) for t in [k / 20 for k in range(21)]]
    q.caminho(traj, CINZA, 1.6, "stroke-dasharray='5 5' opacity='0.8'")
    pes = [(1.45, 2.65), (0.3, 2.35), (-1.35, 2.6)]
    sonda(q, 0.0, alto=3.55, inclina=-6, pes=pes)
    inseto(q, -3.4, 0.0)
    inseto(q, -2.1, 0.0)
    inseto(q, 1.3, 1.1, vira=70, esq=True)  # o saltador que estava grudado cai
    q.linha((1.4, 1.75), (1.35, 2.3), "#e8e2d6", 1.2, "opacity='0.6'")
    inseto(q, 2.4, 0.0, esq=True)
    q.legenda("sobe ~3 m, vai até 8 m; quem estava grudado cai")
    return q.svg()


def q_b3():
    q = Quadro()
    pes = [(2.8, 0.0), (0.35, 0.0), (-2.7, 0.0)]
    sonda(q, 0.2, alto=1.2, pes=pes)
    onda(q, 0.2, alcance=4.4, k=3, alto=1.0)
    poeira(q, 0.2, 3.2, 10, 7)
    inseto(q, -4.3, 0.8, vira=25, voa=(-1, 0.35), tonto=True)
    inseto(q, 4.4, 0.7, vira=-25, voa=(1, 0.35), esq=True, tonto=True)
    inseto(q, 2.9, morto=True, esq=True)
    q.legenda("a queda: onda de 6 m")
    return q.svg()


def q_c1():
    q = Quadro()
    pes = [(2.6, 0.0), (0.1, 0.0), (-2.5, 0.0)]
    sonda(q, -0.4, alto=1.3, pes=pes, cravos=True)
    for xi in (-4.4, 3.0, 4.1):
        inseto(q, xi, esq=xi > 0)
    q.legenda("toque □: os seis pés cravam no chão")
    return q.svg()


def q_c2():
    q = Quadro()
    pes = [(2.6, 0.0), (0.1, 0.0), (-2.5, 0.0)]
    x0 = -0.4
    pe = sonda(q, x0, alto=1.3, pes=pes, cravos=True, brilho=CIANO)
    # o anel no chão: o raio corre pelo chão dos dois lados e pula nos insetos
    for lado, semente in ((-1, 11), (1, 12)):
        raio_eletrico(q, (x0 + lado * 2.4, 0.02), (x0 + lado * 4.8, 0.02), 9, 0.12, semente=semente)
    for i, p in enumerate(pe):
        q.circ((p[0], 0.05), 0.32, CIANO, "none", 0, "opacity='0.35'")
    for xi, sem in ((-4.4, 21), (3.0, 22), (4.1, 23)):
        inseto(q, xi, esq=xi > 0, preso=True)
        raio_eletrico(q, (xi + (0.0 if xi > 0 else 0.0), 0.05), (xi, 0.75), 4, 0.15, semente=sem, w=1.6)
    q.legenda("o raio desce pelas patas e corre pelo chão")
    return q.svg()


def q_c3():
    q = Quadro()
    x0 = -0.6
    sonda(q, x0)
    for xi in (2.0, 3.2, 4.3):
        inseto(q, xi, esq=True, preso=True)
    inseto(q, -4.3, preso=True)
    inseto(q, -3.0, morto=True)
    # a torre metralha o bando parado
    boca = (x0 + 2.05, 2.29)
    for xi, yi in ((3.2, 0.42), (4.3, 0.42)):
        q.linha(boca, (xi, yi), "#ffd36b", 1.4, "stroke-dasharray='6 5' opacity='0.85'")
    q.legenda("parados 2,5 s, na mira da torre")
    return q.svg()


# ------------------------------------------------------------------------------------------------ a vista de cima

class Cima:
    def __init__(self, w=288, h=288, s=12.5):
        self.w, self.h, self.s = w, h, s
        self.el = []

    def px(self, p):
        return (self.w / 2 + p[0] * self.s, self.h / 2 - p[1] * self.s)

    def add(self, t):
        self.el.append(t)

    def sonda(self, c=(0.0, 0.0), rumo=0.0, fantasma=False):
        op = "0.35" if fantasma else "1"
        x, y = self.px(c)
        g = [f"<g transform='translate({x:.1f},{y:.1f}) rotate({-rumo:.1f})' opacity='{op}'>"]
        for (hx, hy), (fx, fy) in [((1.0, 0.6), (2.2, 1.9)), ((0.0, 0.7), (0.1, 2.5)), ((-1.0, 0.6), (-2.1, 1.9))]:
            for sy in (1, -1):
                g.append(f"<line x1='{hx * self.s:.1f}' y1='{-hy * sy * self.s:.1f}' x2='{fx * self.s:.1f}' "
                         f"y2='{-fy * sy * self.s:.1f}' stroke='{CASCO}' stroke-width='4' stroke-linecap='round'/>")
                g.append(f"<circle cx='{fx * self.s:.1f}' cy='{-fy * sy * self.s:.1f}' r='2.6' fill='{GRAFITE}'/>")
        g.append(f"<rect x='{-1.55 * self.s:.1f}' y='{-0.85 * self.s:.1f}' width='{3.1 * self.s:.1f}' "
                 f"height='{1.7 * self.s:.1f}' rx='8' fill='{CASCO}' stroke='{ESCURO}' stroke-width='1.6'/>")
        g.append(f"<circle cx='0' cy='0' r='{0.62 * self.s:.1f}' fill='{CASCO}' stroke='{ESCURO}' stroke-width='1.4'/>")
        g.append(f"<line x1='0' y1='0' x2='{1.9 * self.s:.1f}' y2='0' stroke='{GRAFITE}' stroke-width='4'/>")
        g.append(f"<circle cx='{1.45 * self.s:.1f}' cy='0' r='3' fill='{CIANO}'/>")
        g.append("</g>")
        self.add("".join(g))

    def inseto(self, p, estado="vivo", seta=None):
        x, y = self.px(p)
        cor = {"vivo": INSETO, "morto": "#6b6f76", "tonto": INSETO, "preso": INSETO}[estado]
        self.add(f"<ellipse cx='{x:.1f}' cy='{y:.1f}' rx='4.6' ry='3.2' fill='{cor}' stroke='{INSETO_ESC}' stroke-width='1'/>")
        if estado == "morto":
            self.add(f"<path d='M{x - 4},{y - 4} L{x + 4},{y + 4} M{x - 4},{y + 4} L{x + 4},{y - 4}' stroke='#e8e2d6' "
                     f"stroke-width='1.6'/>")
        if estado == "tonto":
            self.add(f"<circle cx='{x + 5:.1f}' cy='{y - 5:.1f}' r='1.8' fill='#ffd36b'/>")
        if estado == "preso":
            self.add(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='7.5' fill='none' stroke='{CIANO}' stroke-width='1.4' "
                     f"stroke-dasharray='3 2'/>")
        if seta:
            ex, ey = self.px((p[0] + seta[0], p[1] + seta[1]))
            self.add(f"<line x1='{x:.1f}' y1='{y:.1f}' x2='{ex:.1f}' y2='{ey:.1f}' stroke='#e8e2d6' stroke-width='1.3' "
                     f"marker-end='url(#ponta)' opacity='0.8'/>")

    def anel(self, c, r, cor, w=2.0, extra="", fill="none"):
        x, y = self.px(c)
        self.add(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r * self.s:.1f}' fill='{fill}' stroke='{cor}' "
                 f"stroke-width='{w}' {extra}/>")

    def leque(self, c, rumo, abre, r, cor):
        x, y = self.px(c)
        a0, a1 = math.radians(rumo - abre / 2), math.radians(rumo + abre / 2)
        p0 = (x + math.cos(a0) * r * self.s, y - math.sin(a0) * r * self.s)
        p1 = (x + math.cos(a1) * r * self.s, y - math.sin(a1) * r * self.s)
        self.add(f"<path d='M{x:.1f},{y:.1f} L{p0[0]:.1f},{p0[1]:.1f} A{r * self.s:.1f},{r * self.s:.1f} 0 0 0 "
                 f"{p1[0]:.1f},{p1[1]:.1f} Z' fill='{cor}' fill-opacity='0.22' stroke='{cor}' stroke-width='2'/>")

    def texto(self, p, t, cor=CINZA, tam=11, ancora="middle"):
        x, y = self.px(p)
        self.add(f"<text x='{x:.1f}' y='{y:.1f}' fill='{cor}' font-size='{tam}' text-anchor='{ancora}'>{t}</text>")

    def svg(self):
        defs = ("<defs><marker id='ponta' viewBox='0 0 10 10' refX='8' refY='5' markerWidth='6' markerHeight='6' "
                "orient='auto-start-reverse'><path d='M0,0 L10,5 L0,10 z' fill='#e8e2d6'/></marker></defs>")
        grade = "".join(f"<line x1='0' y1='{k}' x2='{self.w}' y2='{k}' stroke='#262c35' stroke-width='1'/>"
                        f"<line x1='{k}' y1='0' x2='{k}' y2='{self.h}' stroke='#262c35' stroke-width='1'/>"
                        for k in range(0, self.w + 1, int(self.s * 2)))
        return (f"<svg width='{self.w}' height='{self.h}' viewBox='0 0 {self.w} {self.h}' xmlns='http://www.w3.org/2000/svg'>"
                f"{defs}<rect width='{self.w}' height='{self.h}' fill='#20252d'/>{grade}{''.join(self.el)}</svg>")


def bando(semente, n, r0, r1, c=(0.0, 0.0)):
    rnd = random.Random(semente)
    out = []
    for _ in range(n):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(r0, r1)
        out.append((c[0] + math.cos(a) * r, c[1] + math.sin(a) * r))
    return out


def cima_hoje():
    v = Cima()
    v.anel((0, 0), 4.2, LARANJA, 2.2, "fill-opacity='0.15'", LARANJA)
    v.sonda()
    for p in bando(5, 16, 2.4, 9.5):
        d = math.hypot(*p)
        if d < 3.0:
            v.inseto(p, "morto")
        elif d < 4.2:
            v.inseto(p, "tonto", (p[0] / d * 3.2, p[1] / d * 3.2))
        else:
            v.inseto(p)
    v.texto((0, -9.7), "4,2 m em roda", CINZA)
    return v.svg()


def cima_a():
    v = Cima()
    v.anel((0, 0), 2.5, CINZA, 1.4, "stroke-dasharray='4 4'")
    v.leque((0, 0), 0, 70, 8.0, LARANJA)
    v.leque((0, 0), 0, 70, 5.0, LARANJA)
    v.sonda()
    for p in bando(9, 20, 2.2, 10.0):
        a = math.degrees(math.atan2(p[1], p[0]))
        d = math.hypot(*p)
        if abs(a) < 35 and d < 7.0:
            v.inseto(p, "morto" if d < 5.5 else "tonto", None if d < 5.5 else (p[0] / d * 3, p[1] / d * 3))
        elif d < 2.5:
            v.inseto(p, "vivo", (p[0] / d * 1.4, p[1] / d * 1.4))
        else:
            v.inseto(p)
    v.texto((5.2, 5.6), "leque 70°, 5 a 8 m", LARANJA)
    v.texto((0, -9.7), "atrás e dos lados: só o tranco (2,5 m)", CINZA)
    return v.svg()


def cima_b():
    v = Cima()
    ini, fim = (-4.5, 0.0), (3.5, 0.0)
    v.anel(fim, 6.0, LARANJA, 2.2, "fill-opacity='0.13'", LARANJA)
    v.sonda(ini, fantasma=True)
    x0, y0 = v.px(ini)
    x1, y1 = v.px(fim)
    v.add(f"<path d='M{x0:.1f},{y0:.1f} Q{(x0 + x1) / 2:.1f},{y0 - 60:.1f} {x1:.1f},{y1:.1f}' fill='none' "
          f"stroke='{TEXTO}' stroke-width='1.6' stroke-dasharray='5 4' marker-end='url(#ponta)'/>")
    v.sonda(fim)
    for p in bando(13, 9, 2.3, 3.6, ini):
        v.inseto(p)  # o cerco ficou para trás
    for p in bando(17, 12, 1.8, 9.0, fim):
        d = math.hypot(p[0] - fim[0], p[1] - fim[1])
        u = ((p[0] - fim[0]) / d, (p[1] - fim[1]) / d)
        if d < 3.0:
            v.inseto(p, "morto")
        elif d < 6.0:
            v.inseto(p, "tonto", (u[0] * 3.0, u[1] * 3.0))
        else:
            v.inseto(p)
    v.texto((-4.5, -5.4), "o cerco fica para trás", CINZA)
    v.texto((3.5, -7.4), "a queda: 6 m, 20 no meio", LARANJA)
    return v.svg()


def cima_c():
    v = Cima()
    pts = []
    for k in range(73):
        a = k / 72 * math.tau
        r = 6.0 + (0.35 if k % 2 else -0.25)
        pts.append(v.px((math.cos(a) * r, math.sin(a) * r)))
    d = "M" + " L".join("%.1f,%.1f" % p for p in pts) + " Z"
    v.add(f"<path d='{d}' fill='{CIANO}' fill-opacity='0.1' stroke='{CIANO}' stroke-width='1.8'/>")
    v.sonda()
    for p in bando(21, 20, 2.2, 10.0):
        dd = math.hypot(*p)
        if dd < 3.0:
            v.inseto(p, "morto")
        elif dd < 6.0:
            v.inseto(p, "preso")
        else:
            v.inseto(p)
    # a torre metralhando os parados
    x0, y0 = v.px((1.9, 0.0))
    for p in [q for q in bando(21, 20, 2.2, 10.0) if 3.0 <= math.hypot(*q) < 6.0 and q[0] > 1.0][:3]:
        x1, y1 = v.px(p)
        v.add(f"<line x1='{x0:.1f}' y1='{y0:.1f}' x2='{x1:.1f}' y2='{y1:.1f}' stroke='#ffd36b' stroke-width='1.2' "
              f"stroke-dasharray='5 4'/>")
    v.texto((0, -9.7), "6 m em roda: parados, ninguém voa longe", CIANO)
    return v.svg()


# ------------------------------------------------------------------------------------------------ a folha

HOJE = {
    "titulo": "Hoje",
    "frase": "O casco sobe 32 cm e bate. Num bicho de seis patas e 3 m, o gesto quase não aparece.",
    "itens": ["Onda em roda: 4,2 m, 12 de dano (os pequenos morrem), joga os outros para fora, tontos.",
              "Fere um ninho perto e sacode os grudados. Volta em 8 s."],
    "quadros": [(q_hoje_1, "sobe"), (q_hoje_2, "bate")],
    "cima": cima_hoje,
}

CAMINHOS = [
    {"letra": "A", "titulo": "O bote", "cor": LARANJA,
     "frase": "A aranha empina e crava as patas da frente: um golpe forte, para onde a frente aponta.",
     "itens": [
         ("Gesto", "segurando □, a sonda empina com as duas patas da frente no ar; soltando, crava as duas no chão à "
                   "frente. Na mira, o anel enche enquanto segura."),
         ("Efeito", "leque de 70° à frente: 30 de dano (corredor e rastejador morrem, os grandes sentem), joga para a "
                    "frente. Atrás e dos lados, só o tranco: sacode os grudados, sem dano."),
         ("Números", "leque de 5 m (toque) a 8 m (segurando 0,8 s) · recarga 6 s · fere ninho no leque."),
         ("No jogar", "pede virar a frente para o bando e mirar; o cerco por trás pede girar antes."),
         ("Para fazer", "médio: a pose nova das patas (o IK já existe) e o dano em leque, com três áreas em fila, sem "
                        "mexer no C++."),
     ],
     "quadros": [q_a1, q_a2, q_a3], "cima": cima_a},
    {"letra": "B", "titulo": "O salto", "cor": "#e8b04a",
     "frase": "Os seis pistões disparam: a sonda pula por cima do cerco e cai com uma onda.",
     "itens": [
         ("Gesto", "toque □: agacha, os pistões das seis patas disparam e ela sobe uns 3 m, indo até 8 m para onde o "
                   "analógico aponta (parado, cai no mesmo lugar). No ar, as patas se encolhem."),
         ("Efeito", "saindo do chão, os grudados caem. Na queda, onda de 6 m: 20 de dano no meio, 8 na borda, joga para "
                    "fora e deixa tontos 1,5 s."),
         ("Números", "salto de até 8 m · onda de 6 m · recarga 10 s · fere ninho onde cai."),
         ("No jogar", "vira fuga e ataque: sair do cerco, cair no meio do bando que cerca o drone."),
         ("Para fazer", "pesado: a sonda hoje anda presa ao chão. Entra o voo, as pedras e os lugares sólidos no "
                        "caminho, a câmera e o drone no ar, e o risco de cair presa (§199)."),
     ],
     "quadros": [q_b1, q_b2, q_b3], "cima": cima_b},
    {"letra": "C", "titulo": "A descarga", "cor": CIANO,
     "frase": "Os pés cravam e o reator descarrega no chão: o bando fica parado em volta, na mira da torre.",
     "itens": [
         ("Gesto", "toque □: os seis pés cravam com o estalo dos pistões, as patas acendem em azul e um raio desce "
                   "por cada uma; o chão estala num anel, com arcos pulando de inseto em inseto."),
         ("Efeito", "anel de 6 m: 10 de dano (o rastejador e os grudados fritam) e o resto paralisado, tremendo no "
                    "lugar, 2,5 s (os grandes, 1,2 s). Ninguém é jogado longe."),
         ("Números", "anel de 6 m · cravada 0,6 s (não anda) · recarga 9 s · fere ninho perto."),
         ("No jogar", "em vez de espalhar o bando, segura ele parado em volta: paralisa e metralha."),
         ("Para fazer", "médio: o enxame já tem o estado tonto (o empurrão sem força); falta o raio, o anel no chão e "
                        "as patas acesas."),
     ],
     "quadros": [q_c1, q_c2, q_c3], "cima": cima_c},
]

TABELA = [
    ("", "Alcance", "Dano", "Recarga", "O papel", "Para fazer"),
    ("Hoje", "4,2 m em roda", "12", "8 s", "afasta quem cerca", "—"),
    ("A. O bote", "leque de 70°, 5–8 m", "30", "6 s", "golpe forte, mirado", "médio"),
    ("B. O salto", "salto de 8 m, onda de 6 m", "20 no meio, 8 na borda", "10 s", "fuga e ataque", "pesado"),
    ("C. A descarga", "6 m em roda", "10 + paralisa 2,5 s", "9 s", "segura o bando parado", "médio"),
]


def bt(t):
    return t.replace("□", "<span class='bt'>□</span>")


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .linha{{display:flex;gap:14px;margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:12px 14px}}
    .txt{{width:320px;flex:none}}
    .bt{{font-family:'Apple Symbols';font-size:1.2em;line-height:1}}
    .letra{{font-size:30px;font-weight:700;margin-right:8px}}
    .tit{{font-size:20px;font-weight:600}}
    .frase{{margin:6px 0 10px;font-size:13.5px;line-height:1.4;color:#eef1f4}}
    .item{{margin:0 0 6px;font-size:12.3px;line-height:1.38;color:#c3cad3}}
    .item b{{color:#eef1f4;font-weight:600}}
    .quadros{{display:flex;gap:8px;align-items:flex-start}}
    .q{{display:flex;flex-direction:column;gap:4px}}
    .q span{{color:{CINZA};font-size:11.5px;text-align:center}}
    .q svg{{border-radius:6px;display:block}}
    table{{margin:4px 16px 18px;border-collapse:collapse;width:{W - 32}px;font-size:13px}}
    td{{padding:7px 10px;border-bottom:1px solid #2a3039}}
    tr:first-child td{{color:{CINZA};font-size:12px;text-transform:uppercase;letter-spacing:.5px}}
    td:first-child{{font-weight:600;width:150px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A pancada do " + bt("□") + " reimaginada — três caminhos</div>",
         "<div class='sub'>O pedido: reimaginar a pancada (PLANO-SONDA §7). Cada caminho muda o papel do □, não só o "
         "gesto. Os quadros são de lado (a frente da sonda para a direita); a vista de cima mostra a área e o que "
         "acontece com os insetos: <span style='color:#e8e2d6'>✕ morto</span>, "
         "<span style='color:#ffd36b'>● tonto</span>, <span style='color:" + CIANO + "'>◌ paralisado</span>, seta = "
         "jogado para longe. A mira continua sem quadrinho: o anel abre quando o □ volta.</div>"]
    h[2] = bt(h[2])
    # hoje
    h.append("<div class='linha'><div class='txt'><span class='tit'>Hoje</span>"
             f"<div class='frase'>{HOJE['frase']}</div>"
             + "".join(f"<div class='item'>{t}</div>" for t in HOJE["itens"]) + "</div><div class='quadros'>")
    for f, nome in HOJE["quadros"]:
        h.append(f"<div class='q'>{f()}<span>{nome}</span></div>")
    h.append(f"<div class='q'>{HOJE['cima']()}<span>de cima</span></div></div></div>")
    for c in CAMINHOS:
        h.append("<div class='linha'><div class='txt'>"
                 f"<span class='letra' style='color:{c['cor']}'>{c['letra']}</span><span class='tit'>{c['titulo']}</span>"
                 f"<div class='frase'>{c['frase']}</div>"
                 + "".join(f"<div class='item'><b>{k}:</b> {bt(v)}</div>" for k, v in c["itens"])
                 + "</div><div class='quadros'>")
        for k, f in enumerate(c["quadros"]):
            h.append(f"<div class='q'>{f()}<span>{k + 1}</span></div>")
        h.append(f"<div class='q'>{c['cima']()}<span>de cima</span></div></div></div>")
    h.append("<table>" + "".join("<tr>" + "".join(f"<td>{x}</td>" for x in linha) + "</tr>" for linha in TABELA)
             + "</table>")
    h.append("<div class='nota'>Os números são para começar e se acertam jogando. Dá para juntar ideias (por exemplo, "
             "a descarga na queda do salto).</div>")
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
