#!/usr/bin/env python3
"""Folha 2D da escalada (relatório §271): três caminhos para a sonda subir morros, antes de ir ao jogo.

O pedido (ele, 2026-12-11, PLANO-SONDA §7): "é possível ter um tipo de animação e andar diferente enquanto a sonda sobe
uma inclinação maior (tipo montanhas ou morros) de uns 40 graus ou mais? estilo escalada, mas como uma máquina faria".

Hoje (`Andador._corpo`) o casco copia o chão e a passada é a do plano: ela sobe qualquer rampa igual, até a borda do
mapa. A medida (`tools/rampas.gd`): no gelo, 24% do chão passa de 40°; no deserto, 6% (os lados das mesas); na
floresta e no alagado, quase nada.

- A. A garra: o casco cola no morro, uma pata por vez, o pé gira e crava a ponta.
- B. A âncora: um arpão sobe o morro e o cabo puxa; as patas só acompanham.
- C. O nível: o casco fica de nível e as patas de baixo esticam, como uma escavadeira aranha.

Os quadros são de lado (a frente da sonda para a direita), com as patas pelo mesmo IK de duas peças do jogo e da folha
da pancada (`rascunhos_pancada.py`).

    python3 tools/rascunhos_escalada.py

Saída: tools/capturas/rascunhos_escalada/folha.png (+ .html).
"""
import math
import os
import random

from rascunhos_hud import foto
from rascunhos_pancada import (CANELA, CARTAO, CASCO, CASCO_LONGE, CIANO, CINZA, COXA, ESCURO, FUNDO, GRAFITE,
                               LARANJA, QUADRIS, TEXTO, gira)

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_escalada")

W = 1600
ALTURA = 1800
CHAO = "#3d3731"
BORDA_CHAO = "#6c5f51"
NEVE = "#dfe6ee"
CABO = "#c9ced6"
PES_JOGO = (2.3, 0.2, -2.1)  # os pés no descanso, na horizontal (frente, meio, trás)


# ------------------------------------------------------------------------------------------------ o chão

def joelho(h, f, cima=(0.0, 1.0), lado=1.2):
    """O joelho da pata de h até f, dobrado para `cima` (o alto do casco, não o do mundo: no morro, o joelho sobe
    para fora do chão). O pé fica `lado` m para fora do quadril (as patas abrem para os lados, o que de lado não se
    vê): o IK de duas peças é feito em 3D e o desenho é a sombra dele. Devolve o joelho e o pé (se o alvo estava
    longe demais, onde a pata alcança)."""
    v = (f[0] - h[0], f[1] - h[1], lado)
    n = max(1e-6, math.sqrt(v[0] ** 2 + v[1] ** 2 + v[2] ** 2))
    u = (v[0] / n, v[1] / n, v[2] / n)
    d = max(abs(COXA - CANELA) + 0.01, min(COXA + CANELA - 0.01, n))
    a = (COXA ** 2 - CANELA ** 2 + d ** 2) / (2 * d)
    hh = math.sqrt(max(0.0, COXA ** 2 - a ** 2))
    c = (cima[0], cima[1], 0.0)
    cu = c[0] * u[0] + c[1] * u[1]
    pp = (c[0] - cu * u[0], c[1] - cu * u[1], -cu * u[2])
    pn = max(1e-6, math.sqrt(pp[0] ** 2 + pp[1] ** 2 + pp[2] ** 2))
    k = (h[0] + u[0] * a + pp[0] / pn * hh, h[1] + u[1] * a + pp[1] / pn * hh, u[2] * a + pp[2] / pn * hh)
    kv = (h[0] + v[0] - k[0], h[1] + v[1] - k[1], v[2] - k[2])
    kd = max(1e-6, math.sqrt(kv[0] ** 2 + kv[1] ** 2 + kv[2] ** 2))
    return (k[0], k[1]), (k[0] + kv[0] / kd * CANELA, k[1] + kv[1] / kd * CANELA)


def rampa(graus, x0=None):
    """A rampa passando pela origem; com x0, um chão plano (y = 0) até x0 e, dali, a rampa."""
    t = math.tan(math.radians(graus))
    if x0 is None:
        return [(-60.0, -60.0 * t), (60.0, 60.0 * t)]
    return [(-60.0, 0.0), (x0, 0.0), (60.0, (60.0 - x0) * t)]


def chao_y(chao, x):
    for (x0, y0), (x1, y1) in zip(chao, chao[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return chao[-1][1] if x > chao[-1][0] else chao[0][1]


def chao_ang(chao, x):
    for (x0, y0), (x1, y1) in zip(chao, chao[1:]):
        if x0 <= x <= x1:
            return math.degrees(math.atan2(y1 - y0, x1 - x0))
    return 0.0


def raio_chao(chao, p, d):
    """Onde o raio que sai de p na direção d bate no chão."""
    melhor = None
    for (x0, y0), (x1, y1) in zip(chao, chao[1:]):
        ex, ey = x1 - x0, y1 - y0
        ax, ay = x0 - p[0], y0 - p[1]
        det = -d[0] * ey + ex * d[1]
        if abs(det) < 1e-9:
            continue
        t = (-ax * ey + ex * ay) / det
        u = (d[0] * ay - d[1] * ax) / det
        if t > 0.0 and -1e-6 <= u <= 1.0 + 1e-6 and (melhor is None or t < melhor):
            melhor = t
    melhor = melhor or 0.0
    return (p[0] + d[0] * melhor, p[1] + d[1] * melhor)


def no_chao(chao, x, acima=0.0, normal=False):
    """O ponto do chão em x, levantado `acima` m (na vertical, ou pela normal do chão)."""
    y = chao_y(chao, x)
    if not normal:
        return (x, y + acima)
    n = gira((0.0, 1.0), chao_ang(chao, x))
    return (x + n[0] * acima, y + n[1] * acima)


def pes(chao, centro, xs=PES_JOGO, modo="jogo", inclina=0.0, ergue=None, longe=0.0):
    """Os pés no chão. modo "jogo": cada x é um passo na horizontal a partir do centro, e o pé cai na vertical (como
    o `Andador._alvo` de hoje); modo "colado": cada x é medido no casco, e o pé desce pela normal do casco. `ergue`:
    {pata: (m acima do chão, m adiante)}, a pata no ar. `longe` empurra os pés das patas do outro lado."""
    out = []
    for i, bx in enumerate(xs):
        bx += longe
        if modo == "jogo":
            f = raio_chao(chao, (centro[0] + bx, centro[1] + 40.0), (0.0, -1.0))
        else:
            o = gira((bx, 0.0), inclina)
            f = raio_chao(chao, (centro[0] + o[0], centro[1] + o[1]), gira((0.0, -1.0), inclina))
        if ergue and i in ergue:
            cima, adiante = ergue[i]
            a = chao_ang(chao, f[0])
            n, t = gira((0.0, 1.0), a), gira((1.0, 0.0), a)
            f = (f[0] + n[0] * cima + t[0] * adiante, f[1] + n[1] * cima + t[1] * adiante)
        out.append(f)
    return out


# ------------------------------------------------------------------------------------------------ o quadro

class Quadro:
    """Um quadro de lado em metros: x para a direita, y para cima; `centro` é o meio do quadro."""

    def __init__(self, chao, centro=(0.0, 1.5), w=288, h=240, s=27.0, fundo="#20252d"):
        self.chao, self.c, self.w, self.h, self.s, self.fundo = chao, centro, w, h, s, fundo
        self.el = []

    def px(self, p):
        return (self.w / 2 + (p[0] - self.c[0]) * self.s, self.h / 2 - (p[1] - self.c[1]) * self.s)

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

    def nota(self, t, cor, y=42):
        """Um texto no canto de cima, à esquerda."""
        self.el.append(f"<text x='10' y='{y}' fill='{cor}' font-size='11'>{t}</text>")

    def legenda(self, t):
        self.el.append(f"<text x='{self.w / 2:.1f}' y='19' fill='{TEXTO}' font-size='12' text-anchor='middle'>{t}</text>")

    def seta(self, a, b, cor=TEXTO, w=1.6):
        self.linha(a, b, cor, w)
        dx, dy = b[0] - a[0], b[1] - a[1]
        n = max(1e-6, math.hypot(dx, dy))
        ux, uy = dx / n, dy / n
        k = 0.32
        self.poli([b, (b[0] - ux * k - uy * k * 0.6, b[1] - uy * k + ux * k * 0.6),
                   (b[0] - ux * k + uy * k * 0.6, b[1] - uy * k - ux * k * 0.6)], cor, cor, 0.8)

    def angulo(self, base, graus, r=1.6, cor="#e8b04a"):
        """O arco entre o plano e a rampa, com os graus. base None: onde a rampa passa perto do pé do quadro."""
        if base is None:
            y = self.c[1] - (self.h / 2 - 34.0) / self.s
            a, b = -60.0, 60.0
            for _ in range(60):
                m = (a + b) / 2
                a, b = (m, b) if chao_y(self.chao, m) < y else (a, m)
            base = (a, chao_y(self.chao, a))
        pts = [(base[0] + math.cos(math.radians(a)) * r, base[1] + math.sin(math.radians(a)) * r)
               for a in range(0, int(graus) + 1, 3)]
        self.caminho(pts, cor, 1.4)
        self.linha(base, (base[0] + r * 1.5, base[1]), cor, 1.0, "stroke-dasharray='3 3'")
        m = math.radians(graus / 2)
        self.texto((base[0] + math.cos(m) * (r + 0.95), base[1] + math.sin(m) * (r + 0.5) - 0.2), f"{int(graus)}°",
                   cor, 12)

    def svg(self):
        fundo = min(p[1] for p in self.chao) - 50.0
        pts = list(self.chao) + [(self.chao[-1][0], fundo), (self.chao[0][0], fundo)]
        d = " ".join("%.1f,%.1f" % self.px(p) for p in pts)
        borda = "M" + " L".join("%.1f,%.1f" % self.px(p) for p in self.chao)
        return (f"<svg width='{self.w}' height='{self.h}' viewBox='0 0 {self.w} {self.h}' "
                f"xmlns='http://www.w3.org/2000/svg'><rect width='{self.w}' height='{self.h}' fill='{self.fundo}'/>"
                f"<polygon points='{d}' fill='{CHAO}'/><path d='{borda}' fill='none' stroke='{BORDA_CHAO}' "
                f"stroke-width='1.6'/>{''.join(self.el)}</svg>")


# ------------------------------------------------------------------------------------------------ a sonda de lado

def _pe(q, pe, graus, crava=False, neve=False, semente=1):
    """O pé: a sapata no ângulo do chão; cravando, ela gira com a ponta para dentro e o cravo desce."""
    a = graus - (22.0 if crava else 0.0)

    def m(p):
        g = gira(p, a)
        return (pe[0] + g[0], pe[1] + g[1])

    q.poli([m((-0.22, 0.0)), m((0.22, 0.0)), m((0.12, 0.14)), m((-0.12, 0.14))], GRAFITE, w=1.0)
    if crava:
        q.poli([m((0.12, 0.02)), m((0.26, 0.02)), m((0.2, -0.42))], "#b9c1ca", w=0.8)
        q.poli([m((-0.2, 0.02)), m((-0.08, 0.02)), m((-0.14, -0.3))], "#b9c1ca", w=0.8)
    if neve:
        rnd = random.Random(semente)
        for _ in range(5):
            o = gira((rnd.uniform(-0.5, 0.4), rnd.uniform(0.05, 0.45)), graus)
            q.circ((pe[0] + o[0], pe[1] + o[1]), rnd.uniform(0.08, 0.17), NEVE, "none", 0, "opacity='0.6'")


def sonda(q, centro, inclina, pes_perto, pes_longe, torre=0.0, cano=None, crava=(), neve=(), vapor=(), brilho=None,
          cabo=None):
    """A sonda de lado (a frente para a direita): o casco em `centro` inclinado `inclina` graus (o nariz para cima),
    a torre girada `torre` graus em volta da bola, o cano no ângulo do mundo `cano` (None: o da torre), as três patas
    de perto e as três de longe (mais escuras). `crava`, `neve`, `vapor`: as patas (0 frente, 1 meio, 2 trás) com o
    cravo, o jato de neve e o vapor no joelho. `cabo`: o ponto da âncora."""

    def mundo(p, rel=0.0, pivo=(0.1, 0.46)):
        if rel:
            p = gira((p[0] - pivo[0], p[1] - pivo[1]), rel)
            p = (p[0] + pivo[0], p[1] + pivo[1])
        g = gira(p, inclina)
        return (centro[0] + g[0], centro[1] + g[1])

    def pata(i, f, cor_coxa, cor_canela, largura, perto):
        h = mundo(QUADRIS[i])
        k, pe = joelho(h, f, gira((0.0, 1.0), inclina))
        q.linha(h, k, ESCURO, largura + 3)
        q.linha(h, k, cor_coxa, largura)
        q.linha(k, pe, ESCURO, largura + 2)
        q.linha(k, pe, cor_canela, largura - 2)
        if brilho and perto:
            q.linha(h, k, brilho, 2.0, "opacity='0.9'")
            q.linha(k, pe, brilho, 1.8, "opacity='0.9'")
        q.circ(k, 0.13, LARANJA, w=1.4)
        no = abs(pe[1] - chao_y(q.chao, pe[0])) < 0.08
        _pe(q, pe, chao_ang(q.chao, pe[0]), crava=(i in crava) and no, neve=perto and (i in neve) and no, semente=i + 3)
        if perto and i in vapor:
            for j in range(3):
                q.circ((k[0] - 0.15 - 0.2 * j, k[1] + 0.25 + 0.22 * j), 0.1 + 0.06 * j, "#e9edf2", "none", 0,
                       f"opacity='{0.55 - 0.15 * j:.2f}'")

    for i in range(3):
        pata(i, pes_longe[i], CASCO_LONGE, "#5b5f66", 6, False)
    if cabo:
        boca = mundo((1.15, -0.34))
        q.linha(boca, cabo, ESCURO, 3.4)
        q.linha(boca, cabo, CABO, 1.8)
    corpo = [(-1.55, 0.1), (-1.5, -0.35), (1.3, -0.38), (1.62, -0.02), (1.45, 0.42), (-1.2, 0.48)]
    q.poli([mundo(p) for p in corpo], CASCO, w=2.0)
    q.caminho([mundo((-1.35, 0.06)), mundo((1.48, 0.06))], LARANJA, 4)
    q.poli([mundo(p, torre) for p in [(-0.55, 0.46), (0.75, 0.46), (0.68, 0.98), (-0.45, 0.98)]], CASCO, w=2.0)
    q.poli([mundo(p, torre) for p in [(-0.3, 0.78), (0.4, 0.78), (0.4, 0.9), (-0.3, 0.9)]], LARANJA, w=0.8)
    if cano is None:
        q.poli([mundo(p, torre) for p in [(0.7, 0.66), (2.05, 0.68), (2.05, 0.8), (0.7, 0.82)]], GRAFITE, w=1.2)
    else:
        base = mundo((0.7, 0.74), torre)
        d = gira((1.0, 0.0), cano)
        n = (-d[1], d[0])
        q.poli([(base[0] + n[0] * 0.08, base[1] + n[1] * 0.08), (base[0] + d[0] * 1.35 + n[0] * 0.06,
                base[1] + d[1] * 1.35 + n[1] * 0.06), (base[0] + d[0] * 1.35 - n[0] * 0.06,
                base[1] + d[1] * 1.35 - n[1] * 0.06), (base[0] - n[0] * 0.08, base[1] - n[1] * 0.08)], GRAFITE, w=1.2)
    q.circ(mundo((1.42, 0.02)), 0.17, CIANO, w=1.4)
    for i in range(3):
        pata(i, pes_perto[i], CASCO, CASCO, 8, True)


def ancora(q, p, graus, voando=False):
    """A âncora: um dardo com três unhas, cravado no chão (ou voando, apontado para lá)."""
    def m(a):
        g = gira(a, graus)
        return (p[0] + g[0], p[1] + g[1])
    q.poli([m((-0.55, -0.07)), m((0.15, -0.07)), m((0.15, 0.07)), m((-0.55, 0.07))], GRAFITE, w=1.0)
    q.poli([m((0.15, -0.16)), m((0.5, 0.0)), m((0.15, 0.16))], "#b9c1ca", w=0.9)
    q.linha(m((-0.2, 0.0)), m((-0.5, 0.28)), "#b9c1ca", 2.2)
    q.linha(m((-0.2, 0.0)), m((-0.5, -0.28)), "#b9c1ca", 2.2)
    if voando:
        for k in range(3):
            q.linha(m((-0.75 - 0.3 * k, 0.12 * (k - 1))), m((-1.05 - 0.3 * k, 0.12 * (k - 1))), "#e8e2d6", 1.2,
                    "opacity='0.6'")


# ------------------------------------------------------------------------------------------------ hoje

def q_hoje_1():
    ch = [(-60.0, 0.0), (60.0, 0.0)]
    q = Quadro(ch, (0.0, 2.6))
    c = (0.0, 1.55)
    sonda(q, c, 0.0, pes(ch, c, ergue={0: (0.35, 0.2), 2: (0.35, 0.2)}), pes(ch, c, longe=0.18, ergue={1: (0.35, 0.2)}))
    q.legenda("no plano: o tripé, três patas no ar")
    return q.svg()


def _hoje_rampa(graus, legenda):
    ch = rampa(graus)
    q = Quadro(ch, (0.3, 1.2))
    c = (0.0, chao_y(ch, 0.13) + 1.55)
    sonda(q, c, graus, pes(ch, c, ergue={0: (0.35, 0.2), 2: (0.35, 0.2)}), pes(ch, c, longe=0.18, ergue={1: (0.35, 0.2)}))
    q.angulo(None, graus)
    q.legenda(legenda)
    return q.svg()


def q_hoje_2():
    return _hoje_rampa(45, "45°: o mesmo andar, o casco copia o chão")


def q_hoje_3():
    return _hoje_rampa(65, "65° (o lado da mesa): sobe igual")


def tabela_rampas():
    linhas = [("gelo", "45%", "24%", "68°"), ("deserto", "10%", "6%", "81°"), ("alagado", "0,6%", "—", "56°"),
              ("floresta", "—", "—", "51°")]
    h = ("<div class='rampas'><div class='rt'>o chão dos planetas</div><table class='rp'>"
         "<tr><td></td><td>30° ou mais</td><td>40° ou mais</td><td>o mais íngreme</td></tr>")
    for b, a, c, d in linhas:
        h += f"<tr><td>{b}</td><td>{a}</td><td>{c}</td><td>{d}</td></tr>"
    h += ("</table><div class='rn'>No gelo, as cristas; no deserto, os lados das mesas. Medido em 24 planetas, dentro "
          "da serra (<code>tools/rampas.gd</code>).</div></div>")
    return h


# ------------------------------------------------------------------------------------------------ A. a garra

def q_a1():
    ch = rampa(30)
    q = Quadro(ch, (0.3, 1.4))
    c = no_chao(ch, 0.0, 1.15, normal=True)
    xs = (2.6, 0.2, -2.5)
    sonda(q, c, 30.0, pes(ch, c, xs, "colado", 30.0, ergue={0: (0.7, 0.3)}),
          pes(ch, c, xs, "colado", 30.0, longe=0.18), torre=-15.0, cano=0.0, crava=(1, 2), vapor=(0,))
    q.angulo(None, 30)
    q.nota("uma pata no ar por vez", "#e8b04a")
    q.legenda("de 25°: o tripé vira a onda")
    return q.svg()


def q_a2():
    ch = rampa(45)
    q = Quadro(ch, (0.3, 1.2))
    c = no_chao(ch, 0.0, 1.1, normal=True)
    xs = (2.7, 0.2, -2.6)
    sonda(q, c, 45.0, pes(ch, c, xs, "colado", 45.0, ergue={2: (0.6, 0.4)}),
          pes(ch, c, xs, "colado", 45.0, longe=0.18), torre=-20.0, cano=0.0, crava=(0, 1, 2), neve=(0,), vapor=(2,))
    q.angulo(None, 45)
    q.legenda("45°: rente ao morro, a ponta crava")
    return q.svg()


def q_a3():
    ch = rampa(62)
    q = Quadro(ch, (0.3, 1.0))
    c = no_chao(ch, 0.0, 0.95, normal=True)
    xs = (2.6, 0.2, -2.5)
    sonda(q, c, 62.0, pes(ch, c, xs, "colado", 62.0, ergue={2: (0.6, 0.3)}),
          pes(ch, c, xs, "colado", 62.0, longe=0.18), torre=-20.0, cano=0.0, crava=(0, 1, 2), neve=(1,), vapor=(2, 0))
    q.angulo(None, 62)
    q.nota("acima de 65°: escorrega meio passo", "#ff8a6b")
    q.legenda("62°: devagar, os pistões no limite")
    return q.svg()


def passadas():
    """Quem está no ar ao longo do tempo: o tripé (hoje) e a onda (a garra)."""
    w, h = 288, 240
    el = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    nomes = ["FE", "ME", "TE", "FD", "MD", "TD"]
    tripe = {"FE": 0, "MD": 0, "TE": 0, "FD": 1, "ME": 1, "TD": 1}
    onda = ["TE", "ME", "FE", "TD", "MD", "FD"]

    def bloco(y0, titulo, no_ar):
        el.append(f"<text x='12' y='{y0 - 8}' fill='{TEXTO}' font-size='12'>{titulo}</text>")
        for r, n in enumerate(nomes):
            y = y0 + r * 13
            el.append(f"<text x='12' y='{y + 9}' fill='{CINZA}' font-size='9.5'>{n}</text>")
            el.append(f"<rect x='34' y='{y}' width='240' height='10' fill='#2a3039' rx='2'/>")
            for a, b in no_ar(n):
                el.append(f"<rect x='{34 + a * 240:.1f}' y='{y}' width='{(b - a) * 240:.1f}' height='10' "
                          f"fill='{LARANJA}' rx='2'/>")

    bloco(36, "no plano (hoje): o tripé",
          lambda n: [(c + tripe[n] * 0.25, c + tripe[n] * 0.25 + 0.24) for c in (0.0, 0.5)])
    bloco(146, "no morro (a garra): uma de cada vez",
          lambda n: [(onda.index(n) / 6.0, onda.index(n) / 6.0 + 1 / 6.0 - 0.01)])
    el.append(f"<text x='{w / 2}' y='{h - 8}' fill='{CINZA}' font-size='10.5' text-anchor='middle'>"
              "barra = a pata no ar · o tempo para a direita</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg'>{''.join(el)}</svg>"


# ------------------------------------------------------------------------------------------------ B. a âncora

def q_b1():
    ch = rampa(55, x0=2.2)
    q = Quadro(ch, (2.5, 2.4))
    c = (0.0, 1.4)
    sonda(q, c, 6.0, pes(ch, c), pes(ch, c, longe=0.18))
    boca = (c[0] + 1.15, c[1] - 0.2)
    alvo = no_chao(ch, 5.2)
    pts = []
    for k in range(13):
        t = k / 12.0
        pts.append((boca[0] + (alvo[0] - boca[0]) * t, boca[1] + (alvo[1] - boca[1]) * t + math.sin(math.pi * t) * 1.3))
    q.caminho(pts[:9], CABO, 1.2, "stroke-dasharray='4 4'")
    p = pts[9]
    ancora(q, p, math.degrees(math.atan2(pts[10][1] - pts[8][1], pts[10][0] - pts[8][0])), voando=True)
    q.angulo((2.2, 0.0), 55)
    q.legenda("de 35°: para e dispara a âncora")
    return q.svg()


def q_b2():
    ch = rampa(55)
    q = Quadro(ch, (0.6, 1.9))
    c = no_chao(ch, 0.0, 1.3, normal=True)
    xs = (2.0, 0.15, -1.9)
    al = no_chao(ch, 3.3)
    sonda(q, c, 52.0, pes(ch, c, xs, "colado", 52.0, ergue={0: (0.3, 0.2), 2: (0.3, 0.2)}),
          pes(ch, c, xs, "colado", 52.0, longe=0.18, ergue={1: (0.3, 0.2)}), cabo=al)
    ancora(q, (al[0] - 0.25, al[1] + 0.1), 55.0 + 180.0 - 20.0)
    a = no_chao(ch, -1.4, 3.3, normal=True)
    b = no_chao(ch, 0.2, 3.3, normal=True)
    q.seta(a, b, "#e8b04a", 1.8)
    q.texto((a[0] + 0.1, a[1] - 0.7), "2,2 m/s", "#e8b04a", 11, "start")
    q.angulo(None, 55)
    q.legenda("o cabo puxa, as patas só acompanham")
    return q.svg()


def q_b3():
    t = math.tan(math.radians(55))
    ch = [(-60.0, -60.0 * t), (0.0, 0.0), (60.0, 0.0)]
    q = Quadro(ch, (1.6, 1.2))
    c = (1.6, 1.55)
    sonda(q, c, 4.0, pes(ch, c, ergue={2: (0.4, 0.3)}), pes(ch, c, longe=0.18))
    al = (5.6, 0.0)
    boca = (c[0] + 1.15, c[1] - 0.3)
    q.caminho([boca, ((boca[0] + al[0]) / 2, 0.55), al], CABO, 1.4, "stroke-dasharray='5 4'")
    ancora(q, (al[0] + 0.1, al[1] + 0.25), 200.0)
    q.seta((5.0, 1.0), (4.1, 1.0), "#e8b04a", 1.4)
    q.texto((4.4, 2.2), "volta enrolando", "#e8b04a", 11)
    q.legenda("no alto: a âncora solta e volta")
    return q.svg()


def mapa_mesa():
    """De cima: uma mesa do deserto com as curvas de nível, a rota da âncora e a da garra, para comparar."""
    w, h = 288, 240
    el = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    cx, cy = 150, 100
    for k, (rx, ry) in enumerate([(92, 62), (84, 55), (77, 49), (71, 44), (66, 40)]):
        el.append(f"<rect x='{cx - rx}' y='{cy - ry}' width='{2 * rx}' height='{2 * ry}' rx='{22 - 2 * k}' "
                  f"fill='{'#3d3731' if k == 4 else 'none'}' stroke='#6c5f51' stroke-width='{1.6 if k in (0, 4) else 0.9}'/>")
    el.append(f"<text x='{cx}' y='{cy + 4}' fill='{CINZA}' font-size='11' text-anchor='middle'>o alto da mesa</text>")
    # a sonda embaixo, o cabo reto até a borda de cima
    sx, sy = 150, 214
    el.append(f"<circle cx='{sx}' cy='{sy}' r='7' fill='{CASCO}' stroke='{ESCURO}' stroke-width='1.5'/>")
    el.append(f"<line x1='{sx}' y1='{sy - 7}' x2='{sx}' y2='{cy + 30}' stroke='{CABO}' stroke-width='2'/>")
    el.append(f"<path d='M{sx - 5},{cy + 36} L{sx},{cy + 28} L{sx + 5},{cy + 36}' fill='none' stroke='#b9c1ca' "
              f"stroke-width='2'/>")
    el.append(f"<text x='{sx + 10}' y='{sy - 22}' fill='{CABO}' font-size='10.5'>no cabo: reto até a âncora</text>")
    el.append(f"<text x='{cx + 96}' y='{cy - 66}' fill='#e8b04a' font-size='10.5' text-anchor='end'>"
              "o lado: 70°, só com o cabo</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg'>{''.join(el)}</svg>"


# ------------------------------------------------------------------------------------------------ C. o nível

def q_c1():
    ch = rampa(20)
    q = Quadro(ch, (0.2, 1.6))
    c = (0.0, chao_y(ch, 0.1) + 1.55)
    sonda(q, c, 0.0, pes(ch, c, ergue={0: (0.35, 0.2), 2: (0.35, 0.2)}), pes(ch, c, longe=0.18, ergue={1: (0.35, 0.2)}))
    q.linha((c[0] - 2.4, c[1] + 0.06), (c[0] + 2.6, c[1] + 0.06), "#58d6ff", 1.0, "stroke-dasharray='3 4' opacity='0.8'")
    q.angulo(None, 20)
    q.legenda("20°: o casco fica de nível")
    return q.svg()


def q_c2():
    ch = rampa(34)
    q = Quadro(ch, (0.2, 1.4))
    c = (0.0, chao_y(ch, 0.1) + 1.45)
    xs = (2.1, 0.15, -1.75)
    sonda(q, c, 0.0, pes(ch, c, xs, ergue={1: (0.3, 0.15)}), pes(ch, c, xs, longe=0.18, ergue={0: (0.3, 0.1)}),
          vapor=(2,))
    q.linha((c[0] - 2.4, c[1] + 0.06), (c[0] + 2.6, c[1] + 0.06), "#58d6ff", 1.0, "stroke-dasharray='3 4' opacity='0.8'")
    q.angulo(None, 34)
    q.texto((0.4, -2.5), "as de trás no fim", "#e8b04a", 11, "start")
    q.legenda("34°: o limite, as patas de baixo esticadas")
    return q.svg()


def q_c3():
    """De frente, num morro de lado: as patas de baixo (à esquerda) esticam, as de cima dobram, o casco reto."""
    graus = 28.0
    t = math.tan(math.radians(graus))
    ch = [(-60.0, -60.0 * t), (60.0, 60.0 * t)]
    q = Quadro(ch, (0.0, 1.0))
    h = 1.45
    corpo_y = h
    for lado, cor, larg, dx in ((1, CASCO_LONGE, 6, 0.35), (1, CASCO, 8, 0.0)):
        for s in (-1, 1):
            hip = (s * (0.95 - dx * 0.3), corpo_y - 0.2)
            fx = s * (2.45 + dx)
            f = raio_chao(ch, (fx, 40.0), (0.0, -1.0))
            k, pe = joelho(hip, f, (s * 0.6, 0.8), 0.5)  # o joelho para cima e para fora
            q.linha(hip, k, ESCURO, larg + 3)
            q.linha(hip, k, cor, larg)
            q.linha(k, pe, ESCURO, larg + 2)
            q.linha(k, pe, cor if cor == CASCO else "#5b5f66", larg - 2)
            q.circ(k, 0.13, LARANJA, w=1.4)
            _pe(q, pe, graus)
    q.poli([(-1.3, h - 0.38), (1.3, h - 0.38), (1.4, h + 0.1), (1.15, h + 0.45), (-1.15, h + 0.45), (-1.4, h + 0.1)],
           CASCO, w=2.0)
    q.linha((-1.3, h + 0.06), (1.3, h + 0.06), LARANJA, 4)
    q.poli([(-0.62, h + 0.45), (0.62, h + 0.45), (0.52, h + 1.0), (-0.52, h + 1.0)], CASCO, w=2.0)
    q.circ((0.0, h + 0.72), 0.13, GRAFITE, w=1.2)
    q.circ((0.0, h - 0.05), 0.17, CIANO, w=1.4)
    q.linha((-2.0, h + 0.06), (2.0, h + 0.06), "#58d6ff", 1.0, "stroke-dasharray='3 4' opacity='0.8'")
    q.angulo(None, graus)
    q.legenda("de frente, no morro de lado: reto")
    return q.svg()


def mapa_crista():
    """De cima: uma crista do gelo; abaixo de 34° ela sobe reto, acima vai em zigue-zague."""
    w, h = 288, 240
    el = [f"<rect width='{w}' height='{h}' fill='#20252d'/>"]
    for k, y in enumerate([34, 60, 84, 104, 116, 127, 137, 146]):  # longe embaixo, juntas em cima (o íngreme)
        el.append(f"<path d='M10,{y + 6} C80,{y - 4} 200,{y + 10} 278,{y}' fill='none' stroke='#6c5f51' "
                  f"stroke-width='{1.5 if k % 4 == 0 else 0.9}'/>")
    el.append(f"<text x='272' y='24' fill='{CINZA}' font-size='10.5' text-anchor='end'>o alto da crista</text>")
    # reto embaixo (as curvas longe), zigue-zague em cima (as curvas juntas)
    zz = [(150, 222), (150, 150), (112, 136), (186, 124), (120, 112), (178, 100), (150, 86), (150, 36)]
    d = "M" + " L".join(f"{x},{y}" for x, y in zz)
    el.append(f"<path d='{d}' fill='none' stroke='{CIANO}' stroke-width='2' stroke-linejoin='round'/>")
    el.append(f"<circle cx='150' cy='222' r='7' fill='{CASCO}' stroke='{ESCURO}' stroke-width='1.5'/>")
    el.append(f"<text x='160' y='190' fill='{CINZA}' font-size='10.5'>até 34°: reto</text>")
    el.append(f"<text x='196' y='122' fill='#e8b04a' font-size='10.5'>acima: zigue-zague</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg'>{''.join(el)}</svg>"


# ------------------------------------------------------------------------------------------------ a folha

HOJE = {
    "frase": "A sonda sobe qualquer rampa do mesmo jeito: o casco copia o chão, e a passada e a velocidade são as do "
             "plano. Só a borda do mapa a segura.",
    "itens": [
        "O pé cai na vertical, onde cairia no plano; num morro de 45°, as patas de trás chegam esticadas.",
        "Subir uma crista do gelo a 3,4 m/s parece andar numa rua.",
    ],
    "quadros": [(q_hoje_1, "plano"), (q_hoje_2, "45°"), (q_hoje_3, "65°")],
}

CAMINHOS = [
    {"letra": "A", "titulo": "A garra", "cor": LARANJA,
     "frase": "O casco cola no morro e as patas sobem uma de cada vez, cravando a ponta, como quem escala.",
     "itens": [
         ("O andar", "de 25° para cima, o tripé vira a onda: uma pata no ar por vez, de trás para a frente em cada "
                     "lado. O casco desce rente ao morro, os pés giram e o cravo desce na ponta, com um jato de neve "
                     "ou de areia a cada pisada, e os pistões soltam vapor."),
         ("A mira", "a torre e as armas compensam o morro: o tiro sai reto."),
         ("Números", "velocidade cheia até 25°, 60% a 45°, 30% a 60°; acima de 65°, escorrega meio passo para trás. "
                     "No morro, sem a marcha de corrida."),
         ("No jogar", "o morro vira chão lento e firme. No gelo, um quarto do chão passa de 40°: ali ela anda pela "
                      "metade."),
         ("Para fazer", "médio: o passo em onda e o cravo no <code>Andador</code> (o IK já existe), a velocidade pela "
                        "rampa e o jato de neve."),
     ],
     "quadros": [q_a1, q_a2, q_a3], "extra": (passadas, "as passadas")},
    {"letra": "B", "titulo": "A âncora", "cor": "#e8b04a",
     "frase": "Um arpão sobe o morro e crava; o guincho puxa a sonda e as patas só acompanham.",
     "itens": [
         ("O andar", "de 35° para cima, ela para um instante e dispara a âncora de baixo do casco, 12 m morro acima. O "
                     "cabo estica e o guincho puxa; as patas dão passos curtos, sem peso. No alto, a âncora solta e "
                     "volta enrolando."),
         ("A mira", "a torre segue livre; o casco inclina com o cabo."),
         ("Números", "0,8 s para cravar · guincho a 2,2 m/s · sobe até 75°, os lados das mesas · no cabo, anda reto "
                     "até a âncora; virar forte solta."),
         ("No jogar", "subir vira escolha de rota: uma mesa vira um forte, e o bando que sobe atrás fica para trás."),
         ("Para fazer", "médio para pesado: a âncora e o cabo (peça nova, pelo kit), o estado \"no cabo\" no "
                        "<code>Andador</code> e a câmera."),
     ],
     "quadros": [q_b1, q_b2, q_b3], "extra": (mapa_mesa, "de cima: uma mesa")},
    {"letra": "C", "titulo": "O nível", "cor": CIANO,
     "frase": "O casco fica sempre reto; as patas de cima dobram e as de baixo esticam, como uma escavadeira aranha.",
     "itens": [
         ("O andar", "o tripé de sempre, mas o casco não copia o chão: fica reto, de frente e de lado. As patas de "
                     "cima dobram, as de baixo esticam, e a passada encurta."),
         ("A mira", "a torre e a câmera não mudam no morro; do alto, a mira vê longe."),
         ("Números", "80% da velocidade de 15° a 34°. Acima de 34°, as patas de baixo não alcançam: ela não sobe "
                     "reto e escorrega de volta; dá para subir em zigue-zague."),
         ("No jogar", "o morro quase não muda o andar, mas a parede manda dar a volta. No gelo, um quarto do chão "
                      "pede zigue-zague."),
         ("Para fazer", "médio: o casco reto no <code>_corpo</code> (hoje copia o chão), o limite e o escorregar."),
     ],
     "quadros": [q_c1, q_c2, q_c3], "extra": (mapa_crista, "de cima: uma crista")},
]

TABELA = [
    ("", "Começa em", "Sobe até", "A 45°", "A mira", "No gelo", "Para fazer"),
    ("Hoje", "—", "qualquer rampa", "a velocidade toda", "inclina com o casco", "igual ao plano", "—"),
    ("A. A garra", "25°", "65°", "60%", "reta", "pela metade num quarto do chão", "médio"),
    ("B. A âncora", "35°", "75°", "o guincho, 65%", "livre", "uma parada a cada morro", "médio a pesado"),
    ("C. O nível", "15°", "34°", "só em zigue-zague", "reta sempre", "zigue-zague num quarto do chão", "médio"),
]


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .linha{{display:flex;gap:14px;margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:12px 14px}}
    .txt{{width:320px;flex:none}}
    .letra{{font-size:30px;font-weight:700;margin-right:8px}}
    .tit{{font-size:20px;font-weight:600}}
    .frase{{margin:6px 0 10px;font-size:13.5px;line-height:1.4;color:#eef1f4}}
    .item{{margin:0 0 6px;font-size:12.3px;line-height:1.38;color:#c3cad3}}
    .item b{{color:#eef1f4;font-weight:600}}
    code{{font-size:11.5px;color:#d9c9a8}}
    .quadros{{display:flex;gap:8px;align-items:flex-start}}
    .q{{display:flex;flex-direction:column;gap:4px}}
    .q span{{color:{CINZA};font-size:11.5px;text-align:center}}
    .q svg{{border-radius:6px;display:block}}
    .rampas{{width:288px;height:240px;background:#20252d;border-radius:6px;padding:10px 12px;box-sizing:border-box}}
    .rt{{font-size:12px;margin-bottom:8px}}
    .rp{{border-collapse:collapse;width:100%;font-size:11.5px;margin:0}}
    .rp td{{padding:5px 4px;border-bottom:1px solid #2a3039;text-align:right;width:auto}}
    .rp td:first-child{{text-align:left;font-weight:600;width:auto}}
    .rp tr:first-child td{{color:{CINZA};font-size:10px;text-transform:none;letter-spacing:0}}
    .rn{{color:{CINZA};font-size:10.5px;line-height:1.35;margin-top:10px}}
    table.t{{margin:4px 16px 18px;border-collapse:collapse;width:{W - 32}px;font-size:13px}}
    .t td{{padding:7px 10px;border-bottom:1px solid #2a3039}}
    .t tr:first-child td{{color:{CINZA};font-size:12px;text-transform:uppercase;letter-spacing:.5px}}
    .t td:first-child{{font-weight:600;width:130px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A sonda nos morros — três caminhos</div>",
         "<div class='sub'>O pedido: um andar diferente nos morros de 40° ou mais, \"estilo escalada, mas como uma "
         "máquina faria\" (PLANO-SONDA §7). Os quadros são de lado (a frente da sonda para a direita); a linha azul "
         "tracejada é o nível. Os morros que importam são as cristas do gelo e as mesas do deserto.</div>",
         "<div class='linha'><div class='txt'><span class='tit'>Hoje</span>"
         f"<div class='frase'>{HOJE['frase']}</div>"
         + "".join(f"<div class='item'>{t}</div>" for t in HOJE["itens"]) + "</div><div class='quadros'>"]
    for f, nome in HOJE["quadros"]:
        h.append(f"<div class='q'>{f()}<span>{nome}</span></div>")
    h.append(f"<div class='q'>{tabela_rampas()}<span>a medida</span></div></div></div>")
    for c in CAMINHOS:
        h.append("<div class='linha'><div class='txt'>"
                 f"<span class='letra' style='color:{c['cor']}'>{c['letra']}</span><span class='tit'>{c['titulo']}</span>"
                 f"<div class='frase'>{c['frase']}</div>"
                 + "".join(f"<div class='item'><b>{k}:</b> {v}</div>" for k, v in c["itens"])
                 + "</div><div class='quadros'>")
        for k, f in enumerate(c["quadros"]):
            h.append(f"<div class='q'>{f()}<span>{k + 1}</span></div>")
        f, nome = c["extra"]
        h.append(f"<div class='q'>{f()}<span>{nome}</span></div></div></div>")
    h.append("<table class='t'>" + "".join("<tr>" + "".join(f"<td>{x}</td>" for x in linha) + "</tr>"
                                            for linha in TABELA) + "</table>")
    h.append("<div class='nota'>Os números são para começar e se acertam jogando. Dá para juntar: o C até 30° e a garra "
             "do A acima, ou a âncora do B só nas mesas.</div>")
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
