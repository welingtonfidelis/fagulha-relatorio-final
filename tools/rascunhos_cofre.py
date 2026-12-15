#!/usr/bin/env python3
"""Folha 2D do cofre do povo antigo (relatório §325): três formas antes do modelo.

O pedido (ele, 2026-12-15): gostou da raça antiga e avançada que usa os insetos para proteger o que importa para
ela, mas achou rústicas as pedras marcadas e os murais; dos três caminhos da conversa escolheu o 2, o cofre que o
enxame guarda, "mas a luta nao precisa ser tao dificil, pode ser nivel 4".

O cofre é um lugar de estudo novo, um por planeta, longe da base. Nada talhado: o corpo é liso, sem emenda, e os
sinais são luz correndo por dentro; a idade está na crosta de pedra e no chão que o cobriu em parte.

- A. A cápsula: uma lente deitada, meio enterrada, com um fio de luz na cintura.
- B. A flor fechada: cinco pétalas num botão de pé, num piso redondo e polido.
- C. O anel e o núcleo: um anel de pé, um terço enterrado, e uma esfera flutuando no meio.

Cada caminho em três vistas: calado (como se acha), lido (o estudo acabou) e de cima, com a sonda (3,0 m até a
antena) e a régua para a escala. Desenho em SVG, PNG pelo Chrome sem janela (`rascunhos_hud.foto`).

    python3 tools/rascunhos_cofre.py

Saída: tools/capturas/rascunhos_cofre/folha_cofre.png (+ .html).
"""
import math
import os

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_cofre")

W, H = 1660, 1700
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#5ff0d8"  # a cor dos sinais do povo antigo (os glifos dos lugares, rascunhos_lugares.L["glifo"])

CORPO = "#2c323e"
CORPO_CLARO = "#5b6679"
CORPO_ESC = "#1a1e25"
FIO = "#56627a"  # o fio calado
CROSTA = "#6b5948"
CROSTA_B = "#4b3e32"
AREIA = "#8a6c4f"
CHAO = "#3a2f27"
CHAO_B = "#5a4a3c"
PAINEL = "#1a1f26"

PW, PH = 620, 330  # as vistas de lado
TW = 300  # a vista de cima


class Painel:
    """Uma vista em metros: s para o lado, y para cima (de cima, y é a profundidade)."""

    def __init__(self, w, h, pxm, s0, chao_px):
        self.w, self.h, self.pxm, self.s0, self.chao = w, h, pxm, s0, chao_px
        self.p = []

    def X(self, s):
        return (s - self.s0) * self.pxm

    def Y(self, y):
        return self.chao - y * self.pxm

    def pts(self, lista):
        return " ".join(f"{self.X(s):.1f},{self.Y(y):.1f}" for s, y in lista)

    def poli(self, lista, cor, borda="none", larg=1.2, op=1.0, extra=""):
        self.p.append(f"<polygon points='{self.pts(lista)}' fill='{cor}' stroke='{borda}' stroke-width='{larg}' "
                      f"stroke-linejoin='round' opacity='{op}' {extra}/>")

    def linha(self, lista, cor, larg=1.5, op=1.0, tracejado=False, extra=""):
        t = " stroke-dasharray='6 5'" if tracejado else ""
        self.p.append(f"<polyline points='{self.pts(lista)}' fill='none' stroke='{cor}' stroke-width='{larg}' "
                      f"stroke-linecap='round' stroke-linejoin='round' opacity='{op}'{t} {extra}/>")

    def circ(self, c, r, cor, borda="none", larg=1.2, op=1.0, extra=""):
        self.p.append(f"<circle cx='{self.X(c[0]):.1f}' cy='{self.Y(c[1]):.1f}' r='{r * self.pxm:.1f}' fill='{cor}' "
                      f"stroke='{borda}' stroke-width='{larg}' opacity='{op}' {extra}/>")

    def elipse(self, c, rx, ry, cor, borda="none", larg=1.2, op=1.0, extra=""):
        self.p.append(f"<ellipse cx='{self.X(c[0]):.1f}' cy='{self.Y(c[1]):.1f}' rx='{rx * self.pxm:.1f}' "
                      f"ry='{ry * self.pxm:.1f}' fill='{cor}' stroke='{borda}' stroke-width='{larg}' opacity='{op}' "
                      f"{extra}/>")

    def anel(self, c, r0, r1, cor, borda="none", larg=1.2, extra=""):
        """O anel entre dois círculos (o furo vazado)."""
        x, y = self.X(c[0]), self.Y(c[1])
        a, b = r1 * self.pxm, r0 * self.pxm
        d = (f"M {x - a:.1f} {y:.1f} a {a:.1f} {a:.1f} 0 1 0 {2 * a:.1f} 0 a {a:.1f} {a:.1f} 0 1 0 {-2 * a:.1f} 0 Z "
             f"M {x - b:.1f} {y:.1f} a {b:.1f} {b:.1f} 0 1 0 {2 * b:.1f} 0 a {b:.1f} {b:.1f} 0 1 0 {-2 * b:.1f} 0 Z")
        self.p.append(f"<path d='{d}' fill='{cor}' fill-rule='evenodd' stroke='{borda}' stroke-width='{larg}' {extra}/>")

    def texto(self, s, y, t, cor=CINZA, tam=13, ancora="middle"):
        self.p.append(f"<text x='{self.X(s):.1f}' y='{self.Y(y):.1f}' fill='{cor}' font-size='{tam}' "
                      f"text-anchor='{ancora}'>{t}</text>")

    def nome(self, t):
        self.p.append(f"<text x='12' y='22' fill='{CINZA}' font-size='13'>{t}</text>")

    def svg(self):
        defs = f"""<defs>
<linearGradient id='corpo' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='{CORPO_CLARO}'/>
<stop offset='0.45' stop-color='{CORPO}'/><stop offset='1' stop-color='{CORPO_ESC}'/></linearGradient>
<linearGradient id='corpo_l' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='{CORPO_CLARO}'/>
<stop offset='0.4' stop-color='{CORPO}'/><stop offset='1' stop-color='{CORPO_ESC}'/></linearGradient>
<radialGradient id='esfera' cx='0.36' cy='0.32' r='0.75'><stop offset='0' stop-color='#7d889b'/>
<stop offset='0.5' stop-color='{CORPO}'/><stop offset='1' stop-color='{CORPO_ESC}'/></radialGradient>
<radialGradient id='halo' cx='0.5' cy='0.5' r='0.5'><stop offset='0' stop-color='{CIANO}' stop-opacity='0.55'/>
<stop offset='1' stop-color='{CIANO}' stop-opacity='0'/></radialGradient>
<linearGradient id='feixe' x1='0' y1='1' x2='0' y2='0'><stop offset='0' stop-color='{CIANO}' stop-opacity='0.5'/>
<stop offset='1' stop-color='{CIANO}' stop-opacity='0'/></linearGradient>
<filter id='luz' x='-30%' y='-30%' width='160%' height='160%'><feGaussianBlur stdDeviation='3.2' result='b'/>
<feMerge><feMergeNode in='b'/><feMergeNode in='SourceGraphic'/></feMerge></filter>
</defs>"""
        return (f"<svg width='{self.w}' height='{self.h}' viewBox='0 0 {self.w} {self.h}' "
                f"font-family='-apple-system, Helvetica Neue, sans-serif' style='background:{PAINEL};border-radius:8px'>"
                f"{defs}{''.join(self.p)}</svg>")


# ---------------------------------------------------------------- o que se repete

def gira(p, ang, c=(0.0, 0.0)):
    co, si = math.cos(ang), math.sin(ang)
    x, y = p[0] - c[0], p[1] - c[1]
    return (c[0] + x * co - y * si, c[1] + x * si + y * co)


def chao(P, morros=()):
    """O chão em y = 0 com uns morrinhos (s, largura, altura); tapa o que está enterrado."""
    lista = []
    s = P.s0 - 1
    fim = P.s0 + P.w / P.pxm + 1
    while s <= fim:
        y = 0.06 * math.sin(s * 1.7) + 0.04 * math.sin(s * 4.3)
        for (m, larg, alt) in morros:
            d = (s - m) / larg
            if abs(d) < 1:
                y += alt * (1 - d * d) ** 1.5
        lista.append((s, y))
        s += 0.25
    P.poli(lista + [(fim, -20), (P.s0 - 1, -20)], CHAO, CHAO_B, 1.6)


def areia(P, s, larg, alt, cor=AREIA):
    """Um monte de terra solta encostado (desenhado por cima)."""
    lista = [(s + larg * (i / 20 - 0.5), alt * math.sin(math.pi * i / 20) ** 1.3 + 0.02 * math.sin(i * 2.1))
             for i in range(21)]
    P.poli(lista + [(s + larg / 2, -0.2), (s - larg / 2, -0.2)], cor, "#6a523c", 1.0)


def sonda_lado(P, s):
    """A sonda de lado, virada para a esquerda: 3,09 m de comprido, 1,80 m no teto, 3,0 m até a antena."""
    for d in (-1.0, 0.0, 1.0):
        q = s + d
        P.linha([(q, 1.2), (q + d * 0.5, 1.95), (q + d * 1.1, 0.05)], "#3c3d42", 4.2)
        P.linha([(q + d * 1.1 - 0.18, 0.04), (q + d * 1.1 + 0.18, 0.04)], "#1e1f22", 4.0)
        P.circ((q + d * 0.5, 1.95), 0.11, "#ee7c2c")
    P.poli([(s - 1.55, 1.1), (s - 1.35, 1.8), (s + 1.45, 1.8), (s + 1.55, 1.0), (s - 1.2, 0.95)], "#d7d9dc", "#8a9097")
    P.poli([(s - 0.55, 1.8), (s - 0.4, 2.45), (s + 0.65, 2.45), (s + 0.75, 1.8)], "#bfc3c8", "#8a9097")
    P.linha([(s - 0.45, 2.15), (s - 1.5, 2.15)], "#3c3d42", 3.2)
    P.linha([(s + 0.4, 2.45), (s + 0.4, 3.0)], "#9aa0a6", 1.6)
    P.circ((s + 0.4, 3.0), 0.06, "#ee7c2c")


def sonda_cima(P, c):
    """A sonda de cima: o casco 3,09 × 1,5 m e as seis patas até 2,94 m de largura."""
    x, y = c
    for d in (-1.0, 0.0, 1.0):
        for lado in (-1, 1):
            P.linha([(x + d, y + lado * 0.6), (x + d * 1.25, y + lado * 1.47)], "#3c3d42", 3.0)
    P.poli([(x - 1.55, y - 0.75), (x + 1.55, y - 0.75), (x + 1.55, y + 0.75), (x - 1.55, y + 0.75)], "#d7d9dc", "#8a9097")
    P.poli([(x - 0.5, y - 0.45), (x + 0.6, y - 0.45), (x + 0.6, y + 0.45), (x - 0.5, y + 0.45)], "#bfc3c8", "#8a9097")


def regua(P, s, y, m=5):
    P.linha([(s, y), (s + m, y)], "#c8ccd0", 2.0)
    P.linha([(s, y - 0.18), (s, y + 0.18)], "#c8ccd0", 2.0)
    P.linha([(s + m, y - 0.18), (s + m, y + 0.18)], "#c8ccd0", 2.0)
    P.texto(s + m / 2, y + 0.35, f"{m} m", "#c8ccd0", 12)


def placa(P, curva, a, b, grossa=0.3, sem=0):
    """Uma placa de crosta grudada na curva (lista de pontos de fora) entre as frações a e b, com rachaduras."""
    n = len(curva) - 1
    i0, i1 = int(a * n), max(int(b * n), int(a * n) + 2)
    fora = curva[i0:i1 + 1]
    # a normal de cada ponto para fora (a curva vai no sentido horário: fora fica à esquerda)
    sai = []
    for k, p in enumerate(fora):
        q0 = fora[max(k - 1, 0)]
        q1 = fora[min(k + 1, len(fora) - 1)]
        dx, dy = q1[0] - q0[0], q1[1] - q0[1]
        L = math.hypot(dx, dy) or 1.0
        ponta = math.sin(math.pi * k / max(len(fora) - 1, 1)) ** 0.45  # afina nas pontas: uma placa, não dentes
        g = grossa * (0.8 + 0.3 * math.sin(k * 0.7 + sem)) * max(ponta, 0.15)
        sai.append((p[0] - dy / L * g, p[1] + dx / L * g))
    dentro = [(p[0] + (sai[k][0] - p[0]) * -0.25, p[1] + (sai[k][1] - p[1]) * -0.25) for k, p in enumerate(fora)]
    P.poli(sai + dentro[::-1], CROSTA, CROSTA_B, 1.2)
    for k in range(2, len(fora) - 2, 4):
        P.linha([dentro[k], sai[k]], CROSTA_B, 1.2)


# ---------------------------------------------------------------- A. a cápsula

LENTE_C = (-0.5, 1.15)
LENTE_ANG = math.radians(8)


def lente(meia=2.55, comp=6.0, n=48):
    """O contorno da lente de lado, no sentido horário (de cima da esquerda para a direita, depois por baixo)."""
    cima = [(-comp + 2 * comp * i / n, meia * (1 - ((-comp + 2 * comp * i / n) / comp) ** 2) ** 0.72) for i in range(n + 1)]
    baixo = [(x, -y) for x, y in cima[::-1]]
    return [gira((x + LENTE_C[0], y + LENTE_C[1]), LENTE_ANG, LENTE_C) for x, y in cima + baixo]


def cintura():
    return [gira((x + LENTE_C[0], LENTE_C[1] + 0.05), LENTE_ANG, LENTE_C) for x in
            [-5.85 + 11.7 * i / 40 for i in range(41)]]


def veias(P, cor, larg, op, extra=""):
    """As linhas de luz por dentro do corpo: de lado, curvas que seguem a lente."""
    for f, (a, b) in ((0.45, (-4.8, 3.6)), (0.72, (-3.6, 1.6)), (-0.5, (-3.2, 4.8))):
        lista = []
        for i in range(31):
            x = a + (b - a) * i / 30
            y = f * 2.55 * (1 - (x / 6.0) ** 2) ** 0.72
            lista.append(gira((x + LENTE_C[0], y + LENTE_C[1]), LENTE_ANG, LENTE_C))
        P.linha(lista, cor, larg, op, extra=extra)


def capsula(P, lido):
    contorno = lente()
    P.poli(contorno, "url(#corpo)", "#0f1217", 1.6)
    # o brilho de cima: o corpo liso, sem emenda
    P.poli(lente(1.9, 5.2), "#9fb0c8", op=0.12)
    if lido:
        veias(P, CIANO, 2.2, 0.85, "filter='url(#luz)'")
        P.linha(cintura(), CIANO, 4.0, 1.0, extra="filter='url(#luz)'")
    else:
        veias(P, CIANO, 1.0, 0.13)
        P.linha(cintura(), FIO, 1.6)
    n = 48
    cima = contorno[:n + 1]
    placa(P, cima, 0.08, 0.3, 0.34, 1)
    placa(P, cima, 0.4, 0.55, 0.26, 3)
    placa(P, cima, 0.74, 0.93, 0.3, 5)


def capsula_lado(lido):
    P = Painel(PW, PH, 26, -11.5, 255)
    P.nome("lida: a cintura acende e o arquivo sobe" if lido else "de lado, calada")
    if lido:
        P.elipse((LENTE_C[0], 4.2), 7.5, 4.0, "url(#halo)")
    capsula(P, lido)
    chao(P, [(-5.2, 3.0, 0.35)])
    areia(P, -6.3, 4.2, 1.5)
    areia(P, 4.2, 3.2, 0.7)
    if lido:
        # o arquivo da vida do planeta: discos de luz subindo da cintura
        for k, (y, rx) in enumerate(((4.4, 3.2), (5.6, 2.6), (6.7, 2.0), (7.6, 1.4))):
            P.elipse((LENTE_C[0] + 0.4, y), rx, 0.28, "none", CIANO, 2.0, 0.85 - k * 0.15, "filter='url(#luz)'")
    sonda_lado(P, 8.6)
    regua(P, -10.6, -1.9)
    return P.svg()


def capsula_cima():
    P = Painel(TW, PH, 14, -10.7, 165)
    P.nome("de cima")
    ang = math.radians(-14)
    cont = []
    for i in range(49):
        x = -6 + 12 * i / 48
        cont.append((x, 3.0 * (1 - (x / 6) ** 2) ** 0.62))
    cont += [(x, -y) for x, y in cont[::-1]]
    cont = [gira(p, ang) for p in cont]
    P.poli(cont, "url(#corpo_l)", "#0f1217", 1.4)
    P.linha([gira((x, 0.0), ang) for x in (-5.9, 5.9)], FIO, 1.4)
    for (x, z, r) in ((-3.6, 1.0, 1.0), (-0.4, -1.3, 0.8), (3.4, 0.6, 0.9)):
        q = gira((x, z), ang)
        P.poli([(q[0] + r * math.cos(a) * (0.8 + 0.3 * math.sin(a * 3)), q[1] + r * math.sin(a) * 0.7)
                for a in [i * math.pi / 5 for i in range(10)]], CROSTA, CROSTA_B, 1.0)
    P.poli([gira(p, ang) for p in ((-6.8, -1.2), (-4.4, -3.6), (-2.0, -4.2), (-3.0, -2.2), (-5.2, 0.6))], AREIA,
           "#6a523c", 1.0, 0.9)
    sonda_cima(P, (6.4, -6.0))
    regua(P, -9.8, -9.6)
    return P.svg()


# ---------------------------------------------------------------- B. a flor fechada

FLOR_R = 3.45
FLOR_H = 8.4
FLOR_BASE = 0.22  # em cima do piso
TORCE = 0.55  # rad de giro das emendas da base ao topo


def flor_w(t):
    return FLOR_R * math.sin(math.pi * (0.38 + 0.62 * t)) ** 0.75 / math.sin(0.38 * math.pi) ** 0.75


def flor_contorno(abre=0.0):
    n = 40
    dir_ = [(flor_w(i / n) + abre * math.sin(math.pi * i / n), FLOR_BASE + FLOR_H * i / n) for i in range(n + 1)]
    return [(-x, y) for x, y in dir_] + dir_[::-1]


def emendas(fase=0.35):
    """As emendas das cinco pétalas vistas de lado (só as da frente)."""
    out = []
    for k in range(5):
        lista = []
        for i in range(41):
            t = i / 40
            a = 2 * math.pi * k / 5 + fase + TORCE * t
            if math.cos(a) <= 0.05:
                if len(lista) > 1:
                    out.append(lista)
                lista = []
                continue
            lista.append((flor_w(t) * math.sin(a), FLOR_BASE + FLOR_H * t))
        if len(lista) > 1:
            out.append(lista)
    return out


def flor(P, lido):
    abre = 0.18 if lido else 0.0
    cont = flor_contorno(abre)
    P.poli(cont, "url(#corpo_l)", "#0f1217", 1.6)
    # o brilho do lado da luz
    esq = flor_contorno()[:41]
    P.poli(esq + [(x * 0.45, y) for x, y in esq[::-1]], "#9fb0c8", op=0.10)
    for lista in emendas():
        if lido:
            P.linha(lista, CIANO, 5.0, 0.95, extra="filter='url(#luz)'")
        else:
            P.linha(lista, "#11141a", 2.2)
    if lido:
        P.circ((0, FLOR_BASE + FLOR_H - 0.3), 0.22, CIANO, extra="filter='url(#luz)'")
    # a crosta só embaixo, onde o chão subiu
    esq = cont[:41]
    placa(P, esq, 0.0, 0.2, 0.3, 2)
    placa(P, esq, 0.33, 0.45, 0.22, 4)
    dir_ = cont[41:]
    placa(P, dir_, 0.62, 0.84, 0.3, 6)


def piso(P, lido):
    """O piso redondo e polido de 14 m: a única linha perfeita do planeta, rente ao chão."""
    P.poli([(-7.0, -0.1), (7.0, -0.1), (7.0, FLOR_BASE + 0.12), (-7.0, FLOR_BASE + 0.12)], "#4c5566", "#0f1217", 1.2)
    P.linha([(-7.0, FLOR_BASE + 0.12), (7.0, FLOR_BASE + 0.12)], CIANO if lido else "#b4c0d2", 3.4 if lido else 1.8,
            extra="filter='url(#luz)'" if lido else "")


def flor_lado(lido):
    P = Painel(PW, PH, 26, -11.5, 255)
    P.nome("lida: as pétalas abrem um palmo e o piso acende" if lido else "de lado, calada")
    if lido:
        P.elipse((0, 4.6), 6.4, 5.4, "url(#halo)")
    chao(P, [(-9.5, 2.0, 0.3)])
    piso(P, lido)
    flor(P, lido)
    if lido:
        for x in (-6.2, 6.2):
            P.circ((x, FLOR_BASE + 0.12), 0.5, "url(#halo)")
    areia(P, -6.4, 3.4, 0.75)
    areia(P, 5.7, 3.0, 0.5)
    sonda_lado(P, 9.0)
    regua(P, -10.6, -1.9)
    return P.svg()


def flor_cima():
    P = Painel(TW, PH, 14, -10.7, 165)
    P.nome("de cima")
    P.circ((0, 0), 7.0, "#3f4756", "#9aa6b8", 1.6)
    P.circ((0, 0), FLOR_R * 1.06, "url(#corpo_l)", "#0f1217", 1.4)
    for k in range(5):
        lista = []
        for i in range(21):
            t = i / 20
            a = 2 * math.pi * k / 5 + TORCE * (1 - t)
            r = FLOR_R * 1.05 * (1 - t) ** 0.9
            lista.append((r * math.cos(a), r * math.sin(a)))
        P.linha(lista, "#11141a", 2.0)
    for (a, r) in ((2.4, 0.9), (4.2, 0.7)):
        q = (FLOR_R * 0.8 * math.cos(a), FLOR_R * 0.8 * math.sin(a))
        P.poli([(q[0] + r * math.cos(b) * (0.9 + 0.3 * math.sin(b * 3)), q[1] + r * math.sin(b) * 0.8)
                for b in [i * math.pi / 5 for i in range(10)]], CROSTA, CROSTA_B, 1.0)
    # o chão cobriu parte do piso
    P.poli([(-7.6, 1.0), (-5.2, 4.8), (-2.0, 7.4), (-3.2, 4.6), (-5.4, 1.6)], AREIA, "#6a523c", 1.0, 0.9)
    P.poli([(6.0, -4.4), (7.6, -1.0), (5.2, -2.6)], AREIA, "#6a523c", 1.0, 0.9)
    sonda_cima(P, (6.4, -7.4))
    regua(P, -9.8, -9.6)
    return P.svg()


# ---------------------------------------------------------------- C. o anel e o núcleo

ANEL_C = (0.0, 3.4)
ANEL_R = (3.3, 5.0)
NUCLEO_R = 1.6


def anel(P, lido):
    c = ANEL_C
    P.anel(c, ANEL_R[0], ANEL_R[1], "url(#corpo)", "#0f1217", 1.6)
    # o sulco do meio da face, e a borda de dentro
    if lido:
        P.anel(c, ANEL_R[0], ANEL_R[0] + 0.22, CIANO, extra="filter='url(#luz)'")
        P.circ(c, (ANEL_R[0] + ANEL_R[1]) / 2, "none", CIANO, 2.4, 0.9, "filter='url(#luz)'")
    else:
        P.circ(c, (ANEL_R[0] + ANEL_R[1]) / 2, "none", FIO, 1.4)
    # a crosta no alto do anel
    fora = [(c[0] + ANEL_R[1] * math.cos(a), c[1] + ANEL_R[1] * math.sin(a))
            for a in [math.radians(150 - 120 * i / 40) for i in range(41)]]
    placa(P, fora, 0.0, 0.3, 0.38, 1)
    placa(P, fora, 0.38, 0.6, 0.3, 3)
    placa(P, fora, 0.7, 0.95, 0.34, 5)


def nucleo(P, lido):
    c = ANEL_C
    P.elipse((c[0], 0.02), 1.3, 0.16, "#000", op=0.35)
    if lido:
        P.circ(c, 3.0, "url(#halo)")
        # as cascas abertas girando em volta
        for k, (rx, ry, ang) in enumerate(((2.5, 0.55, -18), (2.25, 0.5, 34), (2.0, 0.45, 82))):
            x, y = P.X(c[0]), P.Y(c[1])
            P.p.append(f"<ellipse cx='{x:.1f}' cy='{y:.1f}' rx='{rx * P.pxm:.1f}' ry='{ry * P.pxm:.1f}' fill='none' "
                       f"stroke='{CIANO}' stroke-width='3' opacity='{0.9 - k * 0.15}' transform='rotate({ang} {x:.1f} "
                       f"{y:.1f})' filter='url(#luz)'/>")
        P.circ(c, NUCLEO_R * 0.78, "url(#esfera)", "#0f1217", 1.4)
        P.circ(c, NUCLEO_R * 0.32, CIANO, op=0.9, extra="filter='url(#luz)'")
    else:
        P.circ(c, NUCLEO_R, "url(#esfera)", "#0f1217", 1.4)
        P.elipse(c, NUCLEO_R, 0.18, "none", FIO, 1.3)


def anel_lado(lido):
    P = Painel(PW, PH, 26, -11.5, 255)
    P.nome("lido: a esfera se abre em cascas e o anel acende" if lido else "de frente, calado")
    anel(P, lido)
    chao(P, [(-4.6, 2.2, 0.5), (4.8, 2.6, 0.35)])
    areia(P, -4.4, 3.0, 1.2)
    areia(P, 4.6, 2.6, 0.8)
    nucleo(P, lido)
    sonda_lado(P, 8.9)
    regua(P, -10.6, -1.9)
    return P.svg()


def anel_cima():
    P = Painel(TW, PH, 14, -10.7, 165)
    P.nome("de cima")
    P.poli([(-5.0, -0.85), (5.0, -0.85), (5.0, 0.85), (-5.0, 0.85)], "url(#corpo)", "#0f1217", 1.4)
    for (x, r) in ((-2.6, 0.9), (1.4, 0.8), (3.6, 0.6)):
        P.poli([(x + r * math.cos(b) * (0.9 + 0.3 * math.sin(b * 3)), 0.5 * r * math.sin(b))
                for b in [i * math.pi / 5 for i in range(10)]], CROSTA, CROSTA_B, 1.0)
    P.circ((0, 0), NUCLEO_R, "url(#esfera)", "#9aa6b8", 1.2, extra="stroke-dasharray='5 4'")
    P.poli([(-5.8, -2.6), (-3.4, -2.8), (-3.0, 2.4), (-5.6, 2.8), (-6.6, 0.2)], AREIA, "#6a523c", 1.0, 0.85)
    P.poli([(3.6, -2.0), (5.8, -2.4), (6.4, 1.6), (4.2, 2.0)], AREIA, "#6a523c", 1.0, 0.85)
    sonda_cima(P, (6.4, -6.6))
    regua(P, -9.8, -9.6)
    return P.svg()


# ---------------------------------------------------------------- a folha

CAMINHOS = [
    ("A", "A cápsula", capsula_lado, capsula_cima,
     "Uma lente de 12 m deitada e meio enterrada, sem porta nem emenda, só um fio na cintura. A crosta de pedra "
     "quebrou em placas e mostra o corpo liso por baixo.",
     "a mais simples: uma forma só, a crosta em placas e o chão de cada bioma por cima. Lê como objeto caído do céu."),
    ("B", "A flor fechada", flor_lado, flor_cima,
     "Cinco pétalas curvas e torcidas, fechadas num botão de 8,6 m, de pé num piso redondo e polido de 14 m, a única "
     "linha perfeita do planeta, meio coberto pelo chão.",
     "média: a mesma pétala cinco vezes e o piso rente ao relevo. A mais alta: vê-se por cima do mato."),
    ("C", "O anel e o núcleo", anel_lado, anel_cima,
     "Um anel de 10 m de pé, com um terço enterrado, e uma esfera de 3,2 m flutuando no meio, sem nada que a segure. "
     "A crosta cobre o alto do anel; a esfera está limpa, porque gira devagar.",
     "a mais trabalhosa: a esfera girando e as cascas abrindo no jogo. A mais estranha de longe: nada a segura."),
]


def html():
    cartoes = []
    for letra, nome, lado, cima, texto, custo in CAMINHOS:
        cartoes.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='vistas'>{lado(False)}{lado(True)}{cima()}</div>
  <div class='texto'>{texto}</div>
  <div class='custo'>Para fazer: {custo}</div>
</div>""")
    return f"""<html><head><meta charset='utf-8'><style>
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1560px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:16px 18px; margin:16px 34px; }}
.titulo {{ font-size:19px; margin-bottom:10px; }}
.titulo b {{ color:{LARANJA}; }}
.vistas {{ display:flex; gap:16px; }}
.texto {{ line-height:1.45; margin-top:10px; font-size:14.5px; }}
.custo {{ color:{CINZA}; margin-top:5px; font-size:13.5px; }}
ul {{ margin:6px 0 0; padding-left:20px; line-height:1.55; font-size:14.5px; }}
li b {{ color:{CIANO}; font-weight:500; }}
</style></head><body>
<div class='topo'><h1>O cofre do povo antigo: três formas</h1>
<p>Um por planeta, longe da base. Dentro, o arquivo da vida do planeta, guardado pelo povo que fez o enxame. Nada
talhado: o corpo é liso e sem emenda, e os sinais são luz correndo por dentro. A idade aparece na crosta de pedra e no
chão que cobriu parte dele.</p></div>
<div class='cartao'>
  <div class='titulo'>No jogo (igual nas três)</div>
  <ul>
    <li>Estudo de 150 s, sempre com a horda do <b>nível 4</b>; a matriz continua só no último estudo.</li>
    <li>Rende 800 de experiência, o dobro de um lugar de nível 4, e o pedaço da história daquele planeta.</li>
    <li>No 4º planeta, a leitura mostra os quatro cofres ligados, e a Dalva entende quem fez o enxame.</li>
    <li><b>Deserto</b> areia até a metade · <b>Gelo</b> gelo por cima da crosta · <b>Floresta</b> cipós e musgo ·
      <b>Alagado</b> meio dentro da água.</li>
  </ul>
</div>
{''.join(cartoes)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_cofre")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
