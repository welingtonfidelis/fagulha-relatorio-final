#!/usr/bin/env python3
"""Rascunhos 2D das armaduras (doc §55), para discutir a forma antes do rascunho 3D.

Desenha duas folhas em SVG, com a pintura da base (chapa clara, juntas escuras, laranja, luzes azuis), o robô de
1,2 m e uma régua para a escala:
- tools/capturas/rascunho2d_assalto.svg/.png: três caminhos para o assalto (furar a horda), de frente e de lado;
- tools/capturas/rascunho2d_cerco.svg/.png: três caminhos para o cerco (virar torre), andando e ancorado;
- tools/capturas/rascunho2d_seis_patas.svg/.png (doc §56): o andador C com seis patas mecânicas, em três caminhos,
  de lado, de cima e numa terceira vista de cada um;
- tools/capturas/rascunho2d_robotico.svg/.png (doc §58): três corpos mais robóticos para o seis patas, como andador
  (de lado e de cima) e como cerco (de lado);
- tools/capturas/rascunho2d_rodas.svg/.png (doc §63): três caminhos para um robô de rodas, rápido e leve, para
  cruzar o mapa, cada um com uma arma leve.
- tools/capturas/rascunho2d_tres_rodas.svg/.png (doc §64): três caminhos para um buggy de três rodas com uma
  metralhadora leve: de lado e de cima (o inclinável, de frente, deitado numa curva).
- tools/capturas/rascunho2d_seis_rodas.svg/.png (doc §65): três caminhos para um buggy de seis rodas com uma
  metralhadora leve: de lado e de cima (o jipe-sonda, de lado, subindo numa pedra).
- tools/capturas/rascunho2d_caca.svg/.png (doc §78): três caminhos para o caça (voo pleno, antiaérea e mísseis), de
  lado e de cima.
- tools/capturas/rascunho2d_predio_maquinas.svg/.png (doc §129): três caminhos para o prédio das máquinas (K6), em
  corte e de cima, com as quatro máquinas em silhueta.
- tools/capturas/rascunho2d_arma_perto.svg/.png (doc §142): três caminhos para a arma de perto do RECON-01 (no lugar
  da lâmina de luz): guardada e no golpe, no antebraço de lado, e o alcance de cima.
- tools/capturas/rascunho2d_recon_magro.svg/.png (doc §143): três corpos mais magros para o RECON-01 segurar armas de
  verdade (de frente e de lado, mirando), o antebraço novo com a mão no cabo e onde as armas ficam guardadas.
- tools/capturas/rascunho2d_recon_leve.svg/.png (doc §144): três corpos leves de pernas de gente (de frente e de lado,
  andando) e três jeitos de levar duas armas grandes nas costas (guardadas e trocando).

O PNG sai pelo Chrome sem janela (`--headless`). Rodar: python3 tools/rascunhos_2d.py [assalto] [cerco] [seis] [robotico] [rodas] [tres_rodas] [seis_rodas] [caca] [predio_maquinas] [arma_perto] [recon_magro] [recon_leve]
(sem nome, faz todas as folhas).
Medidas em metros, y para cima, o chão em 0. De lado, a frente fica à esquerda (-x).
"""
import math
import os
import subprocess
from xml.sax.saxutils import escape

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
FONTE = "Helvetica Neue, Helvetica, Arial, sans-serif"

COR = {
    "casco": "#dedcd5", "casco2": "#aeaca5",
    "escuro": "#3c3d42", "escuro2": "#2b2c30",
    "laranja": "#ee7c2c", "laranja2": "#b65d1e",
    "metal": "#7a7c82", "metal2": "#5a5c61",
    "aco": "#d3d8de", "aco2": "#a2a7ae",
    "borracha": "#1e1f22", "borracha2": "#18191b",
    "azul": "#8be0ff", "fogo": "#ffb35c",
    "linha": "#141518",
}


def cor(nome, longe=False):
    return COR.get(nome + "2", COR[nome]) if longe else COR[nome]


class Folha:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.el = []

    def add(self, s):
        self.el.append(s)

    def texto(self, x, y, t, tam=17, c="#d6d8dd", peso="normal", ancora="start"):
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONTE}" font-size="{tam}" font-weight="{peso}" '
                 f'fill="{c}" text-anchor="{ancora}">{escape(t)}</text>')

    def svg(self):
        defs = ('<defs><filter id="brilho" x="-80%" y="-80%" width="260%" height="260%">'
                '<feGaussianBlur stdDeviation="3.2" result="b"/><feMerge><feMergeNode in="b"/>'
                '<feMergeNode in="SourceGraphic"/></feMerge></filter></defs>')
        fundo = f'<rect width="{self.w}" height="{self.h}" fill="#202227"/>'
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                f'viewBox="0 0 {self.w} {self.h}">{defs}{fundo}' + "".join(self.el) + "</svg>")


class Vista:
    """Um desenho na folha: `ox, oy` é onde fica o chão no meio, `S` pixels por metro."""

    def __init__(self, folha, ox, oy, S):
        self.f, self.ox, self.oy, self.S = folha, ox, oy, S

    def p(self, x, y):
        return self.ox + x * self.S, self.oy - y * self.S

    def _pts(self, pts):
        return " ".join("%.1f,%.1f" % self.p(x, y) for x, y in pts)

    def _estilo(self, c, contorno, brilho):
        if brilho:
            return f'fill="{c}" filter="url(#brilho)"'
        if contorno:
            return f'fill="{c}" stroke="{COR["linha"]}" stroke-width="2" stroke-linejoin="round"'
        return f'fill="{c}"'

    def poli(self, pts, c, contorno=True, brilho=False):
        self.f.add(f'<polygon points="{self._pts(pts)}" {self._estilo(c, contorno, brilho)}/>')

    def caixa(self, cx, cy, w, h, c, k=0.05, rot=0.0, brilho=False, contorno=True):
        k = min(k, w * 0.45, h * 0.45)
        a, b = w / 2, h / 2
        canto = [(-a + k, -b), (a - k, -b), (a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k), (-a, -b + k)]
        r = math.radians(rot)
        pts = [(cx + x * math.cos(r) - y * math.sin(r), cy + x * math.sin(r) + y * math.cos(r)) for x, y in canto]
        self.poli(pts, c, contorno, brilho)

    def barra(self, a, b, larg, c, k=0.03, brilho=False, contorno=True):
        dx, dy = b[0] - a[0], b[1] - a[1]
        comp = math.hypot(dx, dy)
        ang = math.degrees(math.atan2(dy, dx))
        self.caixa((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, comp, larg, c, k, ang, brilho, contorno)

    def circ(self, c, r, cc, brilho=False, contorno=True):
        x, y = self.p(*c)
        self.f.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r * self.S:.1f}" {self._estilo(cc, contorno, brilho)}/>')

    def junta(self, c, r, longe=False):
        self.circ(c, r, cor("escuro", longe))
        self.circ(c, r * 0.5, cor("laranja", longe))

    def linha(self, a, b, c, larg=2.0, brilho=False):
        x0, y0 = self.p(*a)
        x1, y1 = self.p(*b)
        filtro = ' filter="url(#brilho)"' if brilho else ""
        self.f.add(f'<line x1="{x0:.1f}" y1="{y0:.1f}" x2="{x1:.1f}" y2="{y1:.1f}" stroke="{c}" '
                   f'stroke-width="{larg}" stroke-linecap="round"{filtro}/>')

    def traco(self, pts, c, larg=2.0, tracejado=False, fechado=False, brilho=False, opac=1.0):
        """Uma linha por vários pontos, sem preenchimento."""
        tag = "polygon" if fechado else "polyline"
        extra = ' stroke-dasharray="7 6"' if tracejado else ""
        extra += ' filter="url(#brilho)"' if brilho else ""
        self.f.add(f'<{tag} points="{self._pts(pts)}" fill="none" stroke="{c}" stroke-width="{larg}" '
                   f'stroke-linejoin="round" stroke-linecap="round" opacity="{opac}"{extra}/>')

    def caminho(self, cmds, c):
        """`cmds`: [("M", x, y), ("L", x, y), ("Q", x1, y1, x, y), ...] em metros."""
        partes = []
        for cm in cmds:
            nums = []
            for i in range(1, len(cm), 2):
                X, Y = self.p(cm[i], cm[i + 1])
                nums.append("%.1f %.1f" % (X, Y))
            partes.append(cm[0] + " " + " ".join(nums))
        d = " ".join(partes) + " Z"
        self.f.add(f'<path d="{d}" {self._estilo(c, True, False)}/>')

    def luz(self, cx, cy, w, h, rot=0.0, c=None):
        self.caixa(cx, cy, w, h, c or COR["azul"], 0.01, rot, brilho=True)

    def chao(self, x0, x1, rotulo):
        X0, Y = self.p(x0, 0)
        X1, _ = self.p(x1, 0)
        self.f.add(f'<line x1="{X0:.1f}" y1="{Y:.1f}" x2="{X1:.1f}" y2="{Y:.1f}" stroke="#6b5a4c" stroke-width="2"/>')
        for k in range(int((X1 - X0) / 14)):
            x = X0 + 7 + k * 14
            self.f.add(f'<line x1="{x:.1f}" y1="{Y + 2:.1f}" x2="{x - 7:.1f}" y2="{Y + 9:.1f}" stroke="#4a3f36" '
                       f'stroke-width="1.5"/>')
        self.f.texto((X0 + X1) / 2, Y + 30, rotulo, 15, "#9a9ea8", ancora="middle")

    def regua(self, x, alto):
        X, Y0 = self.p(x, 0)
        _, Y1 = self.p(x, alto)
        self.f.add(f'<line x1="{X:.1f}" y1="{Y0:.1f}" x2="{X:.1f}" y2="{Y1:.1f}" stroke="#5d626c" stroke-width="1.5"/>')
        m = 0.0
        while m <= alto + 0.001:
            _, Y = self.p(x, m)
            inteiro = abs(m - round(m)) < 0.01
            larg = 9 if inteiro else 5
            self.f.add(f'<line x1="{X:.1f}" y1="{Y:.1f}" x2="{X + larg:.1f}" y2="{Y:.1f}" stroke="#5d626c" '
                       f'stroke-width="1.5"/>')
            if inteiro and m > 0:
                self.f.texto(X + 12, Y + 5, "%d m" % round(m), 13, "#7d828c")
            m += 0.5

    def robo(self, x):
        """O nosso robô, de 1,2 m, de frente."""
        for s in (-1, 1):
            self.caixa(x + s * 0.1, 0.06, 0.16, 0.12, COR["escuro"], 0.03)
            self.caixa(x + s * 0.09, 0.27, 0.13, 0.32, COR["casco"], 0.03)
            self.barra((x + s * 0.22, 0.68), (x + s * 0.27, 0.42), 0.09, COR["casco"], 0.02)
        self.caixa(x, 0.6, 0.42, 0.4, COR["casco"], 0.06)
        self.caixa(x, 0.62, 0.2, 0.18, "#2f6fd6", 0.03)
        self.circ((x, 0.96), 0.25, COR["casco"])
        self.caixa(x, 0.95, 0.34, 0.2, "#16233b", 0.06)
        for s in (-1, 1):
            self.circ((x + s * 0.08, 0.95), 0.035, COR["azul"], brilho=True)
        self.linha((x + 0.12, 1.18), (x + 0.16, 1.26), "#8a8d94", 2)
        X, Y = self.p(x, 0)
        self.f.texto(X, Y + 30, "robô 1,2 m", 13, "#7d828c", ancora="middle")


# ---------------------------------------------------------------- o assalto: três caminhos

def perna_ave(v, hip, joelho, tornoz, pe, longe=False, dedos=0.42):
    """Perna de joelho invertido: coxa para a frente, canela para trás, o pé de dedos compridos."""
    v.barra(tornoz, pe, 0.13, cor("escuro", longe))
    v.poli([(pe[0] + 0.05, 0.15), (pe[0] - dedos, 0.05), (pe[0] - dedos - 0.04, 0.0), (pe[0] + 0.06, 0.0)], cor("metal", longe))
    v.poli([(pe[0], 0.11), (pe[0] + 0.26, 0.02), (pe[0] + 0.27, 0.0), (pe[0], 0.0)], cor("metal", longe))
    v.barra(joelho, tornoz, 0.19, cor("casco", longe))
    v.barra(hip, joelho, 0.3, cor("casco", longe))
    a = (hip[0] + (joelho[0] - hip[0]) * 0.3, hip[1] + (joelho[1] - hip[1]) * 0.3)
    b = (hip[0] + (joelho[0] - hip[0]) * 0.72, hip[1] + (joelho[1] - hip[1]) * 0.72)
    v.barra(a, b, 0.09, cor("laranja", longe))
    v.junta(hip, 0.17, longe)
    v.junta(joelho, 0.12, longe)
    v.junta(tornoz, 0.09, longe)


def d1_lado(v):
    # D1 · Raptor: o corpo deitado como um pássaro correndo, as duas foices na frente, o rabo é o jato
    perna_ave(v, (0.17, 1.42), (-0.18, 0.88), (0.34, 0.48), (0.2, 0.1), True)
    v.barra((-0.5, 1.45), (-0.8, 1.1), 0.13, cor("casco", True))
    v.poli([(-0.78, 1.16), (-0.84, 1.02), (-1.62, 1.4), (-1.64, 1.48)], cor("aco", True))
    # o rabo: o jato de salto e o contrapeso
    v.poli([(0.68, 1.98), (1.45, 2.1), (1.6, 1.98), (1.52, 1.74), (0.7, 1.55)], COR["casco"])
    v.poli([(1.15, 2.05), (1.28, 2.08), (1.26, 1.7), (1.13, 1.68)], COR["laranja"])
    v.poli([(1.5, 1.76), (1.7, 1.63), (1.78, 1.83), (1.6, 1.97)], COR["escuro"])
    v.circ((1.76, 1.72), 0.07, COR["fogo"], brilho=True)
    v.caixa(1.0, 1.5, 0.5, 0.17, COR["metal"], 0.06)  # o tanque das chamas
    v.caixa(0.88, 1.5, 0.05, 0.18, COR["laranja"], 0.01, contorno=False)
    v.caixa(1.12, 1.5, 0.05, 0.18, COR["laranja"], 0.01, contorno=False)
    # o corpo, com o robô deitado dentro
    v.poli([(-1.05, 1.45), (-1.18, 1.68), (-0.9, 2.02), (0.55, 2.1), (0.8, 1.95), (0.78, 1.45), (-0.62, 1.3)], COR["casco"])
    v.poli([(-0.92, 1.55), (0.76, 1.62), (0.76, 1.7), (-0.94, 1.63)], COR["laranja"], contorno=False)
    v.linha((-0.25, 1.35), (-0.22, 2.06), "#9b998f", 1.5)
    v.linha((0.3, 1.42), (0.32, 2.08), "#9b998f", 1.5)
    v.poli([(-1.12, 1.7), (-0.92, 1.96), (-0.72, 1.96), (-0.9, 1.7)], COR["azul"], brilho=True)
    v.caixa(-0.45, 2.14, 0.34, 0.16, COR["escuro"], 0.04)
    v.luz(-0.62, 2.14, 0.04, 0.06)
    v.linha((0.3, 2.08), (0.38, 2.46), "#8a8d94", 2)
    v.circ((0.38, 2.47), 0.03, COR["fogo"], brilho=True)
    v.caixa(0.47, 2.24, 0.5, 0.05, COR["casco"], 0.01, 22)  # a escotilha de cima, aberta
    v.caixa(0.2, 2.11, 0.5, 0.04, COR["laranja"], 0.01)
    # o lança-chamas no queixo e a mangueira pela barriga
    v.linha((0.72, 1.45), (-0.55, 1.3), COR["escuro"], 4)
    v.barra((-0.88, 1.33), (-1.3, 1.27), 0.09, COR["escuro"])
    v.circ((-1.32, 1.27), 0.05, COR["fogo"], brilho=True)
    # a perna de perto e a foice de perto
    perna_ave(v, (0.05, 1.42), (-0.3, 0.88), (0.22, 0.48), (0.08, 0.1))
    v.barra((-0.62, 1.42), (-0.95, 1.05), 0.14, COR["casco"])
    v.junta((-0.62, 1.42), 0.11)
    v.poli([(-0.92, 1.12), (-0.98, 0.98), (-1.74, 1.36), (-1.76, 1.45)], COR["aco"])
    v.linha((-0.98, 0.99), (-1.72, 1.35), COR["fogo"], 3, brilho=True)
    v.junta((-0.95, 1.05), 0.09)


def d1_frente(v):
    v.caixa(0, 2.0, 0.5, 0.26, cor("casco", True), 0.05)  # o rabo, atrás
    for s in (-1, 1):
        hip, joelho, tornoz, pe = (s * 0.42, 1.42), (s * 0.5, 0.88), (s * 0.48, 0.48), (s * 0.47, 0.1)
        v.barra(tornoz, pe, 0.13, COR["escuro"])
        v.poli([(pe[0] - 0.2, 0.0), (pe[0] + 0.2, 0.0), (pe[0] + 0.14, 0.14), (pe[0] - 0.14, 0.14)], COR["metal"])
        for k in (-1, 0, 1):
            v.caixa(pe[0] + k * 0.13, 0.03, 0.08, 0.06, COR["laranja"], 0.01, contorno=False)
        v.barra(joelho, tornoz, 0.18, COR["casco"])
        v.barra(hip, joelho, 0.28, COR["casco"])
        v.junta(joelho, 0.1)
        v.junta(hip, 0.13)
    v.caixa(0, 1.7, 1.0, 0.76, COR["casco"], 0.1)
    v.caixa(0, 1.6, 1.02, 0.06, COR["laranja"], 0.01)
    v.caixa(0, 1.4, 0.7, 0.16, COR["escuro"], 0.04)
    v.luz(0, 1.86, 0.6, 0.08)
    v.caixa(0, 2.14, 0.34, 0.16, COR["escuro"], 0.04)
    v.luz(0, 2.14, 0.2, 0.04)
    v.linha((0.28, 2.07), (0.3, 2.46), "#8a8d94", 2)
    v.circ((0.3, 2.47), 0.03, COR["fogo"], brilho=True)
    v.circ((0, 1.29), 0.06, COR["escuro"])
    v.circ((0, 1.29), 0.035, COR["fogo"], brilho=True)
    for s in (-1, 1):
        v.barra((s * 0.5, 1.42), (s * 0.6, 1.08), 0.13, COR["casco"])
        v.junta((s * 0.5, 1.42), 0.1)
        v.poli([(s * 0.6 - 0.04, 1.02), (s * 0.6 + 0.04, 1.02), (s * 0.53 + 0.025, 1.5), (s * 0.53 - 0.025, 1.5)], COR["aco"])
        v.junta((s * 0.6, 1.08), 0.07)


def perna_humana(v, hip, joelho, tornoz, pe_x, longe=False, larg=1.0):
    v.caixa(pe_x, 0.08, 0.46 * larg, 0.16, cor("escuro", longe), 0.04)
    v.caixa(pe_x - 0.17 * larg, 0.05, 0.1, 0.1, cor("laranja", longe), 0.02, contorno=False)
    v.barra(tornoz, joelho, 0.24 * larg, cor("casco", longe))
    v.barra(joelho, hip, 0.28 * larg, cor("casco", longe))
    v.caixa(joelho[0] - 0.1, joelho[1] + 0.02, 0.1, 0.2, cor("laranja", longe), 0.02)
    v.junta(hip, 0.13 * larg, longe)
    v.junta(joelho, 0.1 * larg, longe)


def d2_lado(v):
    # D2 · Cavaleiro: humanoide em pé, a espada no braço esquerdo, a manopla de chamas no direito, a mochila de jatos
    perna_humana(v, (0.08, 1.32), (-0.04, 0.8), (0.08, 0.22), 0.0, True)
    v.barra((-0.05, 2.2), (-0.15, 1.75), 0.16, cor("casco", True))
    v.caixa(-0.22, 1.52, 0.38, 0.28, cor("casco", True), 0.04)  # a manopla, do outro lado
    v.circ((-0.43, 1.45), 0.04, COR["fogo"], brilho=True)
    # a mochila com os dois jatos
    v.caixa(0.46, 2.12, 0.36, 0.82, COR["casco"], 0.06)
    v.caixa(0.46, 2.3, 0.37, 0.07, COR["laranja"], 0.01)
    v.poli([(0.36, 1.71), (0.56, 1.71), (0.6, 1.58), (0.32, 1.58)], COR["escuro"])
    v.caixa(0.46, 1.56, 0.22, 0.05, COR["fogo"], 0.01, brilho=True)
    perna_humana(v, (0.0, 1.32), (-0.12, 0.8), (0.0, 0.22), -0.08)
    v.caixa(0.0, 1.42, 0.42, 0.28, COR["escuro"], 0.05)
    v.poli([(-0.28, 1.55), (0.28, 1.55), (0.32, 2.45), (-0.25, 2.45), (-0.38, 2.22), (-0.33, 1.9)], COR["casco"])
    v.poli([(-0.3, 1.72), (0.29, 1.72), (0.29, 1.78), (-0.31, 1.78)], COR["laranja"], contorno=False)
    v.luz(-0.36, 2.12, 0.04, 0.12)
    v.caixa(0.27, 2.0, 0.05, 0.6, COR["laranja"], 0.01)  # a borda da escotilha, atrás do peito
    v.caixa(-0.02, 2.53, 0.14, 0.1, COR["escuro"], 0.02)
    v.caixa(-0.02, 2.66, 0.3, 0.26, COR["casco"], 0.05)
    v.luz(-0.16, 2.67, 0.03, 0.07)
    v.linha((0.06, 2.78), (0.1, 3.0), "#8a8d94", 2)
    v.circ((0.1, 3.01), 0.03, COR["fogo"], brilho=True)
    v.caixa(0.0, 2.38, 0.44, 0.3, COR["casco"], 0.05)
    v.caixa(0.0, 2.48, 0.45, 0.06, COR["laranja"], 0.01)
    # o braço de perto: a espada, descansando para a frente e para baixo
    v.barra((0.0, 2.24), (0.05, 1.8), 0.17, COR["casco"])
    v.barra((0.05, 1.8), (-0.05, 1.34), 0.19, COR["casco"])
    v.junta((0.0, 2.24), 0.11)
    v.junta((0.05, 1.8), 0.08)
    v.caixa(-0.06, 1.27, 0.16, 0.14, COR["escuro"], 0.03)
    v.poli([(-0.12, 1.22), (-0.03, 1.2), (-0.5, 0.36), (-0.6, 0.24), (-0.6, 0.38)], COR["aco"])
    v.linha((-0.13, 1.18), (-0.59, 0.38), COR["fogo"], 3, brilho=True)


def d2_frente(v):
    for s in (-1, 1):
        v.caixa(s * 0.33, 2.56, 0.26, 0.44, cor("casco", True), 0.05)  # os jatos, atrás dos ombros
        v.caixa(s * 0.33, 2.7, 0.27, 0.06, cor("laranja", True), 0.01)
    for s in (-1, 1):
        v.caixa(s * 0.31, 0.08, 0.32, 0.16, COR["escuro"], 0.04)
        v.barra((s * 0.3, 0.22), (s * 0.32, 0.8), 0.24, COR["casco"])
        v.barra((s * 0.32, 0.8), (s * 0.27, 1.32), 0.28, COR["casco"])
        v.caixa(s * 0.32, 0.82, 0.2, 0.16, COR["laranja"], 0.03)
        v.junta((s * 0.27, 1.32), 0.12)
    v.caixa(0, 1.42, 0.55, 0.28, COR["escuro"], 0.05)
    v.poli([(-0.38, 1.55), (0.38, 1.55), (0.6, 2.0), (0.58, 2.45), (-0.58, 2.45), (-0.6, 2.0)], COR["casco"])
    v.caixa(0, 1.75, 0.86, 0.06, COR["laranja"], 0.01, contorno=False)
    v.luz(0, 2.13, 0.62, 0.09)
    v.linha((0, 1.6), (0, 2.0), "#9b998f", 1.5)
    v.caixa(0, 2.53, 0.14, 0.1, COR["escuro"], 0.02)
    v.caixa(0, 2.66, 0.34, 0.26, COR["casco"], 0.05)
    v.luz(0, 2.67, 0.24, 0.05)
    v.linha((0.12, 2.78), (0.16, 3.0), "#8a8d94", 2)
    v.circ((0.16, 3.01), 0.03, COR["fogo"], brilho=True)
    for s in (-1, 1):
        v.caixa(s * 0.75, 2.38, 0.46, 0.32, COR["casco"], 0.06, s * -12)
        v.caixa(s * 0.75, 2.47, 0.44, 0.06, COR["laranja"], 0.01, s * -12)
    # o braço da espada (o esquerdo dele fica à direita de quem olha)
    v.barra((0.78, 2.25), (0.86, 1.78), 0.18, COR["casco"])
    v.barra((0.86, 1.78), (0.88, 1.32), 0.2, COR["casco"])
    v.caixa(0.99, 1.55, 0.08, 0.4, COR["escuro"], 0.02)
    v.junta((0.78, 2.25), 0.11)
    v.junta((0.86, 1.78), 0.08)
    v.caixa(0.88, 1.24, 0.16, 0.14, COR["escuro"], 0.03)
    v.poli([(0.84, 1.18), (0.95, 1.18), (0.98, 0.38), (0.93, 0.22), (0.87, 0.36)], COR["aco"])
    v.linha((0.98, 1.15), (0.98, 0.4), COR["fogo"], 3, brilho=True)
    # a manopla de chamas
    v.barra((-0.78, 2.25), (-0.86, 1.78), 0.18, COR["casco"])
    v.caixa(-0.9, 1.52, 0.3, 0.5, COR["casco"], 0.06)
    v.caixa(-0.9, 1.6, 0.31, 0.06, COR["laranja"], 0.01)
    v.caixa(-0.9, 1.2, 0.16, 0.14, COR["escuro"], 0.03)
    v.circ((-0.9, 1.1), 0.05, COR["fogo"], brilho=True)
    v.junta((-0.78, 2.25), 0.11)
    v.junta((-0.86, 1.78), 0.08)


def patins(v, x, longe=False):
    v.caixa(x, 0.25, 0.74, 0.1, cor("escuro", longe), 0.03)
    for dx in (-0.27, 0.0, 0.27):
        v.circ((x + dx, 0.12), 0.115, cor("borracha", longe))
        v.circ((x + dx, 0.12), 0.045, cor("metal", longe))


def d3_lado(v):
    # D3 · Patinador: agachado, rodas nos pés, uma lâmina em cada antebraço, chamas no peito, jatos nas costas
    v.barra((0.12, 1.18), (-0.22, 0.78), 0.26, cor("casco", True))
    v.barra((-0.22, 0.78), (0.12, 0.34), 0.2, cor("casco", True))
    patins(v, 0.1, True)
    v.junta((-0.22, 0.78), 0.1, True)
    v.barra((0.45, 1.5), (0.62, 2.28), 0.24, COR["casco"])  # o jato
    v.barra((0.5, 1.72), (0.54, 1.9), 0.25, COR["laranja"], 0.01)
    v.poli([(0.34, 1.52), (0.56, 1.47), (0.52, 1.33), (0.32, 1.38)], COR["escuro"])
    v.circ((0.42, 1.34), 0.06, COR["fogo"], brilho=True)
    v.poli([(-0.15, 1.15), (0.4, 1.2), (0.48, 1.6), (0.2, 2.12), (-0.35, 2.05), (-0.55, 1.7), (-0.45, 1.35)], COR["casco"])
    v.poli([(-0.5, 1.47), (0.44, 1.38), (0.45, 1.45), (-0.52, 1.54)], COR["laranja"], contorno=False)
    v.poli([(-0.53, 1.72), (-0.37, 2.0), (-0.3, 1.98), (-0.46, 1.7)], COR["azul"], brilho=True)
    v.caixa(0.42, 1.42, 0.05, 0.36, COR["laranja"], 0.01, -15)  # a borda da escotilha
    v.caixa(-0.1, 2.12, 0.3, 0.12, COR["escuro"], 0.03, 8)
    v.luz(-0.25, 2.11, 0.03, 0.05)
    v.barra((-0.5, 1.5), (-0.66, 1.48), 0.08, COR["escuro"])
    v.circ((-0.68, 1.48), 0.04, COR["fogo"], brilho=True)
    v.barra((0.02, 1.18), (-0.32, 0.78), 0.26, COR["casco"])
    v.barra((-0.32, 0.78), (0.02, 0.34), 0.2, COR["casco"])
    patins(v, 0.0)
    v.junta((0.02, 1.18), 0.12)
    v.junta((-0.32, 0.78), 0.1)
    v.junta((0.02, 0.34), 0.07)
    # o braço de perto, com a lâmina para a frente
    v.barra((-0.12, 1.9), (0.12, 1.55), 0.14, COR["casco"])
    v.barra((0.12, 1.55), (-0.22, 1.44), 0.16, COR["casco"])
    v.junta((-0.12, 1.9), 0.1)
    v.junta((0.12, 1.55), 0.07)
    v.caixa(-0.27, 1.43, 0.12, 0.12, COR["escuro"], 0.02)
    v.poli([(0.05, 1.54), (0.07, 1.46), (-0.86, 1.43), (-0.9, 1.48)], COR["aco"])
    v.linha((0.06, 1.46), (-0.86, 1.43), COR["fogo"], 3, brilho=True)


def d3_frente(v):
    for s in (-1, 1):
        v.caixa(s * 0.38, 2.12, 0.2, 0.6, cor("casco", True), 0.05)
        v.caixa(s * 0.38, 2.3, 0.21, 0.06, cor("laranja", True), 0.01)
    for s in (-1, 1):
        v.barra((s * 0.44, 0.32), (s * 0.52, 0.75), 0.2, COR["casco"])
        v.barra((s * 0.52, 0.75), (s * 0.36, 1.18), 0.26, COR["casco"])
        v.caixa(s * 0.44, 0.25, 0.2, 0.12, COR["escuro"], 0.03)
        v.caixa(s * 0.44, 0.12, 0.13, 0.24, COR["borracha"], 0.05)
        v.junta((s * 0.52, 0.75), 0.1)
        v.junta((s * 0.36, 1.18), 0.11)
    v.poli([(-0.35, 1.2), (0.35, 1.2), (0.5, 1.45), (0.48, 1.95), (0.3, 2.08), (-0.3, 2.08), (-0.48, 1.95), (-0.5, 1.45)], COR["casco"])
    v.caixa(0, 1.66, 0.98, 0.06, COR["laranja"], 0.01, contorno=False)
    v.luz(0, 1.86, 0.5, 0.08)
    v.caixa(0, 2.13, 0.3, 0.12, COR["escuro"], 0.03)
    v.luz(0, 2.13, 0.18, 0.04)
    for s in (-1, 1):
        v.circ((s * 0.14, 1.45), 0.06, COR["escuro"])
        v.circ((s * 0.14, 1.45), 0.03, COR["fogo"], brilho=True)
    for s in (-1, 1):
        v.barra((s * 0.55, 1.88), (s * 0.68, 1.5), 0.14, COR["casco"])
        v.barra((s * 0.68, 1.5), (s * 0.62, 1.28), 0.16, COR["casco"])
        v.poli([(s * 0.74 - 0.025, 1.64), (s * 0.74 + 0.025, 1.64), (s * 0.71 + 0.02, 1.16), (s * 0.71 - 0.02, 1.16)], COR["aco"])
        v.caixa(s * 0.62, 1.22, 0.13, 0.12, COR["escuro"], 0.02)
        v.junta((s * 0.55, 1.88), 0.1)
        v.junta((s * 0.68, 1.5), 0.07)


# ---------------------------------------------------------------- o cerco: três caminhos

def casco_cupula(v, dy):
    v.caminho([("M", -1.45, 0.95 + dy), ("L", -1.35, 1.25 + dy), ("Q", -1.0, 2.08 + dy, 0, 2.12 + dy),
               ("Q", 1.0, 2.08 + dy, 1.35, 1.25 + dy), ("L", 1.45, 0.95 + dy)], COR["casco"])
    v.poli([(-1.45, 0.95 + dy), (1.45, 0.95 + dy), (1.4, 1.12 + dy), (-1.4, 1.12 + dy)], COR["escuro"])
    v.poli([(-1.33, 1.28 + dy), (1.33, 1.28 + dy), (1.3, 1.36 + dy), (-1.3, 1.36 + dy)], COR["laranja"], contorno=False)
    for x in (-0.75, 0.0, 0.75):
        v.linha((x, 1.38 + dy), (x * 0.8, 2.0 + dy - abs(x) * 0.25), "#9b998f", 1.5)
    v.luz(-1.2, 1.55 + dy, 0.12, 0.05, 50)
    v.caixa(1.17, 1.52 + dy, 0.07, 0.45, COR["laranja"], 0.01, -38)  # a porta de trás
    v.linha((0.95, 1.88 + dy), (1.05, 2.14 + dy), "#8a8d94", 5)
    v.circ((1.05, 2.15 + dy), 0.04, COR["fogo"], brilho=True)


def perna_toco(v, x, longe=False):
    v.barra((x, 0.97), (x - 0.12, 0.47), 0.34, cor("casco", longe))
    v.barra((x - 0.12, 0.47), (x - 0.05, 0.14), 0.3, cor("casco", longe))
    v.caixa(x - 0.05, 0.07, 0.5, 0.14, cor("escuro", longe), 0.05)
    v.junta((x - 0.12, 0.47), 0.11, longe)


def e1_andando(v):
    # E1 · Tartaruga: casco em cúpula em quatro pernas curtas; o canhão sai da frente
    perna_toco(v, -0.62, True)
    perna_toco(v, 0.98, True)
    v.caixa(-1.28, 1.56, 0.3, 0.38, COR["escuro"], 0.05)
    v.barra((-1.4, 1.58), (-1.72, 1.59), 0.17, COR["casco"])
    v.barra((-1.6, 1.585), (-1.66, 1.587), 0.18, COR["laranja"], 0.01)
    v.barra((-1.7, 1.59), (-2.45, 1.62), 0.11, COR["metal"])
    v.caixa(-2.48, 1.62, 0.18, 0.17, COR["escuro"], 0.03)
    casco_cupula(v, 0.0)
    v.caixa(0.2, 2.17, 0.75, 0.16, COR["escuro"], 0.04)
    for x in (0.0, 0.4):
        v.caixa(x, 2.27, 0.24, 0.06, COR["laranja"], 0.01)
    v.caixa(-0.35, 2.2, 0.24, 0.14, COR["escuro"], 0.03)
    v.luz(-0.48, 2.2, 0.03, 0.05)
    perna_toco(v, -0.8)
    perna_toco(v, 0.8)


def e1_ancorado(v):
    dy = -0.82
    for x in (-1.2, -0.4, 0.4, 1.2):  # as garras cravadas
        v.poli([(x - 0.09, 0.14), (x + 0.09, 0.14), (x, -0.16)], COR["metal"])
    casco_cupula(v, dy)
    # a torre sobe num mastro: o canhão no alto e os morteiros atrás
    v.caixa(0.1, 1.48, 0.42, 0.3, COR["escuro"], 0.04)
    v.caixa(0.1, 1.78, 0.32, 0.36, COR["metal"], 0.03)
    v.caixa(0.1, 2.08, 0.26, 0.3, COR["metal"], 0.03)
    v.barra((0.55, 2.35), (0.74, 3.0), 0.15, COR["casco"])
    v.barra((0.72, 2.32), (0.91, 2.97), 0.15, COR["casco"])
    v.caixa(0.75, 3.0, 0.17, 0.06, COR["escuro"], 0.01, 73)
    v.caixa(0.92, 2.97, 0.17, 0.06, COR["escuro"], 0.01, 73)
    v.caixa(0.05, 2.42, 1.0, 0.46, COR["casco"], 0.07)
    v.caixa(0.05, 2.55, 1.01, 0.06, COR["laranja"], 0.01)
    v.luz(-0.4, 2.42, 0.04, 0.07)
    v.caixa(-0.5, 2.38, 0.22, 0.3, COR["escuro"], 0.04)
    v.barra((-0.58, 2.4), (-0.9, 2.47), 0.17, COR["casco"])
    v.barra((-0.88, 2.46), (-1.95, 2.68), 0.11, COR["metal"])
    v.caixa(-1.98, 2.69, 0.18, 0.17, COR["escuro"], 0.03, 12)


def perna_carangueijo(v, hip, joelho, pe, longe=False, cravada=False):
    v.barra(hip, joelho, 0.16, cor("casco", longe))
    v.barra(joelho, (pe[0], pe[1] + 0.12), 0.13, cor("casco", longe))
    a = (joelho[0] + (pe[0] - joelho[0]) * 0.25, joelho[1] + (pe[1] - joelho[1]) * 0.25)
    b = (joelho[0] + (pe[0] - joelho[0]) * 0.55, joelho[1] + (pe[1] - joelho[1]) * 0.55)
    v.barra(a, b, 0.14, cor("laranja", longe), 0.01)
    fundo = -0.18 if cravada else 0.0
    v.poli([(pe[0] - 0.05, pe[1] + 0.14), (pe[0] + 0.05, pe[1] + 0.14), (pe[0], fundo)], cor("metal", longe))
    v.junta(joelho, 0.08, longe)
    v.junta(hip, 0.09, longe)


def e2(v, ancorado):
    # E2 · Escorpião: corpo baixo em seis pernas, o rabo é o canhão
    dy = -0.42 if ancorado else 0.0
    if ancorado:
        joelhos = [(-1.2, 1.35), (-0.05, 1.45), (1.05, 1.35)]
        pes = [(-1.75, 0.0), (-0.1, 0.0), (1.6, 0.0)]
    else:
        joelhos = [(-0.95, 1.6), (0.0, 1.66), (0.85, 1.6)]
        pes = [(-1.25, 0.0), (-0.05, 0.0), (1.1, 0.0)]
    hips = [(-0.65, 1.02 + dy), (0.0, 1.0 + dy), (0.62, 1.02 + dy)]
    for i in range(3):
        perna_carangueijo(v, (hips[i][0] + 0.12, hips[i][1]), (joelhos[i][0] + 0.12, joelhos[i][1]),
                          (pes[i][0] + 0.12, pes[i][1]), True, ancorado)
    # o rabo, em gomos; na ponta, o canhão
    if ancorado:
        gomos = [(0.88, 1.15 + dy), (1.22, 1.72), (1.18, 2.35), (0.8, 2.85), (0.22, 3.08)]
        boca = (-1.05, 3.35)
    else:
        gomos = [(0.88, 1.3), (1.3, 1.85), (1.38, 2.45), (1.1, 2.9), (0.6, 3.08)]
        boca = (-0.6, 3.0)
    for i in range(len(gomos) - 1):
        v.barra(gomos[i], gomos[i + 1], 0.34 - i * 0.04, COR["casco"], 0.06)
    for i in range(1, len(gomos) - 1):
        v.junta(gomos[i], 0.1 - i * 0.008)
    ponta = gomos[-1]
    v.caixa(ponta[0], ponta[1], 0.42, 0.3, COR["escuro"], 0.05,
            math.degrees(math.atan2(boca[1] - ponta[1], boca[0] - ponta[0])) + 180)
    v.barra(ponta, boca, 0.1, COR["metal"])
    v.caixa(boca[0], boca[1], 0.17, 0.16, COR["escuro"], 0.03)
    # os morteiros na base do rabo
    inclina = 0.06 if ancorado else 0.22
    for k in range(3):
        x = 0.42 + k * 0.13
        v.barra((x, 1.42 + dy), (x + inclina, 1.78 + dy + (0.15 if ancorado else 0.0)), 0.11, COR["casco"])
    # o corpo
    v.poli([(-1.1, 0.85 + dy), (0.9, 0.85 + dy), (1.05, 1.05 + dy), (0.95, 1.45 + dy), (-0.9, 1.5 + dy), (-1.22, 1.2 + dy)], COR["casco"])
    v.poli([(-1.12, 1.12 + dy), (1.0, 1.08 + dy), (1.01, 1.15 + dy), (-1.15, 1.2 + dy)], COR["laranja"], contorno=False)
    v.poli([(-1.2, 1.24 + dy), (-0.98, 1.44 + dy), (-0.85, 1.44 + dy), (-1.05, 1.24 + dy)], COR["azul"], brilho=True)
    v.caixa(-0.1, 1.5 + dy, 0.6, 0.04, COR["laranja"], 0.01)  # a escotilha de cima
    for i in range(3):
        perna_carangueijo(v, hips[i], joelhos[i], pes[i], False, ancorado)


def esteira(v, dy=0.0):
    v.caixa(0.0, 0.32, 2.4, 0.62, COR["borracha"], 0.28)
    for x in (-0.85, -0.3, 0.3, 0.85):
        v.circ((x, 0.3), 0.19, COR["metal"])
        v.circ((x, 0.3), 0.07, COR["escuro"])
    v.caixa(0.0, 0.66, 2.3, 0.18, COR["casco"], 0.05)
    v.caixa(0.0, 0.66, 2.31, 0.05, COR["laranja"], 0.01, contorno=False)
    v.caixa(0.1, 0.95 + dy, 1.6, 0.48, COR["casco"], 0.07)


def e3(v, ancorado):
    # E3 · Esteiras: lagartas embaixo, tronco de robô em cima; o braço direito é o canhão
    if ancorado:
        v.barra((-0.72, 0.8), (-1.5, 0.12), 0.12, COR["metal"])
        v.caixa(-1.58, 0.05, 0.42, 0.1, COR["escuro"], 0.02, -40)
        v.barra((0.92, 0.8), (1.7, 0.12), 0.12, COR["metal"])
        v.caixa(1.78, 0.05, 0.42, 0.1, COR["escuro"], 0.02, 40)
    esteira(v)
    if not ancorado:
        v.barra((-0.72, 0.85), (-1.02, 1.18), 0.12, COR["metal"])
        v.caixa(-1.08, 1.24, 0.38, 0.09, COR["escuro"], 0.02, 50)
        v.barra((0.92, 0.85), (1.22, 1.18), 0.12, COR["metal"])
        v.caixa(1.28, 1.24, 0.38, 0.09, COR["escuro"], 0.02, -50)
    giro = 12 if ancorado else 0  # ancorado, o tronco se inclina para trás

    def r(x, y):  # gira o ponto para trás (horário) em volta da cintura
        a = math.radians(giro)
        x0, y0 = x - 0.1, y - 1.3
        return (0.1 + x0 * math.cos(a) + y0 * math.sin(a), 1.3 - x0 * math.sin(a) + y0 * math.cos(a))

    def rp(pts):
        return [r(x, y) for x, y in pts]
    # os morteiros nas costas: fechados andando, abertos e de pé ancorado
    if ancorado:
        for k in range(2):
            v.barra(r(0.48 + k * 0.17, 2.3), r(0.52 + k * 0.17, 2.85), 0.15, COR["casco"])
            v.caixa(*r(0.52 + k * 0.17, 2.86), 0.15, 0.05, COR["escuro"], 0.01, -giro)
    v.caixa(*r(0.55, 2.28), 0.55, 0.36, COR["casco"], 0.06, -giro)
    v.caixa(*r(0.55, 2.38), 0.56, 0.06, COR["laranja"], 0.01, -giro)
    v.caixa(*r(0.1, 1.28), 0.7, 0.2, COR["escuro"], 0.04, -giro)
    v.poli(rp([(-0.45, 1.35), (0.55, 1.35), (0.6, 2.2), (-0.35, 2.25), (-0.55, 1.9)]), COR["casco"])
    v.poli(rp([(-0.5, 1.55), (0.57, 1.55), (0.57, 1.61), (-0.51, 1.61)]), COR["laranja"], contorno=False)
    v.poli(rp([(-0.56, 1.92), (-0.4, 2.2), (-0.33, 2.19), (-0.49, 1.9)]), COR["azul"], brilho=True)
    v.caixa(*r(0.57, 1.8), 0.05, 0.5, COR["laranja"], 0.01, -giro)  # a borda da escotilha
    v.caixa(*r(-0.05, 2.36), 0.28, 0.18, COR["escuro"], 0.03, -giro)
    v.luz(*r(-0.19, 2.36), 0.03, 0.06)
    # o braço-canhão
    elev = 16 if ancorado else 0
    ombro = r(0.05, 2.02)
    cot = r(0.0, 1.72)
    v.barra(ombro, cot, 0.2, COR["casco"])
    a = math.radians(elev)
    def c(d, h=0.0):
        return (cot[0] - d * math.cos(a) - h * math.sin(a), cot[1] + d * math.sin(a) + h * math.cos(a))
    v.caixa(*c(0.32), 0.66, 0.32, COR["escuro"], 0.05, -elev)
    v.barra(c(0.6), c(0.95), 0.18, COR["casco"])
    v.barra(c(0.78), c(0.84), 0.19, COR["laranja"], 0.01)
    v.barra(c(0.95), c(2.05), 0.12, COR["metal"])
    v.caixa(*c(2.08), 0.18, 0.17, COR["escuro"], 0.03, -elev)
    v.junta(ombro, 0.14)
    v.junta(cot, 0.1)


# ---------------------------------------------------------------- as folhas

ASSALTO = [
    ("D1 · Raptor", "corre deitado, como um pássaro", d1_frente, d1_lado, (140, 410, 605), [
        "Corpo deitado em duas pernas de ave; o robô vai deitado dentro.",
        "Duas foices de lâmina na frente, com o fio aceso; chamas no queixo.",
        "O rabo é o jato do salto e o contrapeso da corrida.",
        "Entra por cima, por uma escotilha nas costas.",
    ]),
    ("D2 · Cavaleiro", "humanoide em pé, o mais alto", d2_frente, d2_lado, (175, 440, 600), [
        "Em pé, uns 2,9 m; o robô vai sentado no peito.",
        "Espada longa no braço esquerdo, manopla de chamas no direito.",
        "Mochila com dois jatos para o salto longo.",
        "A mochila abre e o robô entra pelas costas.",
    ]),
    ("D3 · Patinador", "rodas nos pés: o mais rápido no plano", d3_frente, d3_lado, (175, 440, 600), [
        "Agachado, com três rodas em cada pé; desliza em vez de andar.",
        "Uma lâmina em cada antebraço; dois bicos de chama no peito.",
        "Dois jatos nas costas para pular muro e buraco.",
        "Entra pelas costas, entre os jatos.",
    ]),
]

CERCO = [
    ("E1 · Tartaruga", "vira um casamata", lambda v: e1_andando(v), lambda v: e1_ancorado(v), [
        "Casco em cúpula em quatro pernas curtas; o canhão sai da frente.",
        "Ancorado: recolhe as pernas, assenta no chão e crava as garras.",
        "A torre sobe num mastro: canhão no alto, morteiros atrás.",
        "Entra pela porta de trás do casco.",
    ]),
    ("E2 · Escorpião", "o rabo é o canhão", lambda v: e2(v, False), lambda v: e2(v, True), [
        "Corpo baixo em seis pernas curtas; o rabo leva o canhão por cima.",
        "Ancorado: abre as pernas, baixa o corpo, crava as pontas,",
        "e o rabo arqueia para a frente. Morteiros na base do rabo.",
        "Lembra os insetos (pode ser bom ou ruim). Entra por cima.",
    ]),
    ("E3 · Esteiras", "um centauro de lagarta", lambda v: e3(v, False), lambda v: e3(v, True), [
        "Lagartas embaixo, tronco de robô em cima; não anda, rola.",
        "O braço direito é o canhão; a bateria de morteiros nas costas.",
        "Ancorado: baixa as pás na frente e atrás, inclina o tronco",
        "e abre os morteiros. Entra pelas costas do tronco.",
    ]),
]


def folha_assalto():
    f = Folha(1920, 760)
    f.texto(40, 52, "Assalto · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Furar a horda: lâminas, lança-chamas, rápido, salto longo com jatos (doc §7). Rascunho 2D para "
            "escolher a forma antes do 3D.", 17, "#a9adb6")
    S = 100
    for i, (nome, frase, frente, lado, onde, linhas) in enumerate(ASSALTO):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="740" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        chao = 520
        Vista(f, x0 + 30, chao, S).regua(0, 3.0)
        vf = Vista(f, x0 + onde[0], chao, S)
        vf.chao(-0.85 if i == 0 else -1.15, 0.85 if i == 0 else 1.15, "frente")
        frente(vf)
        vl = Vista(f, x0 + onde[1], chao, S)
        vl.chao(-1.8 if i == 0 else -1.6, 1.8 if i == 0 else 1.6, "lado")
        lado(vl)
        Vista(f, x0 + onde[2], chao, S).robo(0)
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 600 + k * 26, "• " + t, 16)
    f.texto(40, 748, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. Pintura da base: chapa clara, "
            "juntas escuras, laranja e luzes azuis.", 14, "#80858f")
    return f


def folha_cerco():
    f = Folha(1920, 1060)
    f.texto(40, 52, "Cerco · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Virar torre: canhão e morteiro; ancora no chão e vira uma torre que anda (doc §7). Em cima andando, "
            "embaixo ancorado.", 17, "#a9adb6")
    S = 86
    for i, (nome, frase, andando, ancorado, linhas) in enumerate(CERCO):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1040" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 345
        for k, (desenho, rotulo, chao) in enumerate(((andando, "andando", 480), (ancorado, "ancorado", 830))):
            Vista(f, x0 + 30, chao, S).regua(0, 3.5)
            v = Vista(f, meio, chao, S)
            v.chao(-2.6, 2.1, rotulo)
            desenho(v)
            if k == 0:
                Vista(f, x0 + 600, chao, S).robo(0)
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 900 + k * 26, "• " + t, 16)
    f.texto(40, 1048, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. Todos com a cabine onde o robô "
            "senta e a pintura da base.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o aracnídeo de seis patas (doc §56)
# Em 3D (a, s, y): `a` ao longo do corpo (a frente em -a), `s` para o lado (+s é o lado de perto na vista de lado)
# e `y` para cima. Cada vista projeta: de lado (a, y), de cima (a, -s), de frente (s, y).

def _proj(tipo, q):
    a, s, y = q
    if tipo == "lado":
        return (a, y)
    if tipo == "cima":
        return (a, -s)
    return (s, y)


def _lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


class Pata6:
    """Uma pata do andador C: o quadril escuro, a coxa com pistão, o joelho alto, a canela com mola e o pé de três
    garras. `ang` é para onde a pata abre, em graus a partir do lado (positivo puxa para a frente)."""

    def __init__(self, a, s, ang, rk, yk, ra, ya=0.42, yh=1.6, wh=0.93, lamina=False, grossa=1.0):
        t = math.radians(ang)
        self.s, self.lamina, self.g = s, lamina, grossa
        self.d = (-math.sin(t), s * math.cos(t))
        da, ds = self.d
        self.H = (a, s * wh, yh)
        self.J = (a + da * 0.28, s * wh + ds * 0.28, yh)
        self.K = (a + da * rk, s * wh + ds * rk, yk)
        self.A = (a + da * ra, s * wh + ds * ra, ya)
        self.F = (self.A[0], self.A[1], 0.0)


def _alcance(rk, yk, ya, comp):
    """Quanto a ponta sai do quadril para a canela ter `comp` metros (a lâmina não estica)."""
    return rk + math.sqrt(max(comp * comp - (yk - ya) ** 2, 0.0))


def lamina(v, K, T, larg, longe=False, para=(-1.0, 0.0), dobra=0.16):
    """A canela em lâmina, curva como uma foice; o fio de dentro aceso."""
    dx, dy = T[0] - K[0], T[1] - K[1]
    L = math.hypot(dx, dy)
    nx, ny = -dy / L, dx / L
    if nx * para[0] + ny * para[1] < 0:
        nx, ny = -nx, -ny
    C = ((K[0] + T[0]) / 2 + nx * dobra * L, (K[1] + T[1]) / 2 + ny * dobra * L)
    ida, volta = [], []
    for i in range(17):
        t = i / 16
        px = (1 - t) ** 2 * K[0] + 2 * (1 - t) * t * C[0] + t * t * T[0]
        py = (1 - t) ** 2 * K[1] + 2 * (1 - t) * t * C[1] + t * t * T[1]
        tx = 2 * (1 - t) * (C[0] - K[0]) + 2 * t * (T[0] - C[0])
        ty = 2 * (1 - t) * (C[1] - K[1]) + 2 * t * (T[1] - C[1])
        tl = math.hypot(tx, ty)
        mx, my = -ty / tl, tx / tl
        if mx * nx + my * ny < 0:
            mx, my = -mx, -my
        w = larg * 0.5 * (1 - t) ** 0.8 + 0.004
        ida.append((px + mx * w, py + my * w))
        volta.append((px - mx * w, py - my * w))
    v.poli(ida + volta[::-1], cor("aco", longe))
    v.traco(volta[2:], COR["azul"] if not longe else "#5fa6c0", 2.5, brilho=not longe)
    # os dentes do fio, virados para a ponta
    for i in range(3, 13, 3):
        a, b = volta[i], volta[i + 1]
        mx, my = a[0] - ida[i][0], a[1] - ida[i][1]
        ml = math.hypot(mx, my) or 1.0
        v.poli([a, b, (a[0] + mx / ml * 0.07, a[1] + my / ml * 0.07)], cor("aco", longe), contorno=False)


def pe_garras(v, tipo, p, longe=False, cravada=False):
    g = p.g
    F = _proj(tipo, p.F)
    if tipo == "cima":
        ang = math.atan2(-p.d[1], p.d[0])
        for k in (-1, 0, 1):
            t = ang + k * 1.05
            b1 = (F[0] + math.cos(t + 0.3) * 0.15 * g, F[1] + math.sin(t + 0.3) * 0.15 * g)
            b2 = (F[0] + math.cos(t - 0.3) * 0.15 * g, F[1] + math.sin(t - 0.3) * 0.15 * g)
            ponta = (F[0] + math.cos(t) * (0.38 if cravada else 0.34) * g, F[1] + math.sin(t) * (0.38 if cravada else 0.34) * g)
            v.poli([b1, ponta, b2], cor("metal", longe))
        v.circ(F, 0.19 * g, cor("borracha", longe))
        v.circ(F, 0.08 * g, cor("escuro", longe))
        return
    A = _proj(tipo, p.A)
    x = F[0]
    fundo = -0.2 if cravada else 0.0
    v.barra(A, (x, 0.14 * g), 0.1 * g, cor("metal", longe), 0.01)
    for k in (-1, 1):
        v.poli([(x + k * 0.09 * g, 0.1 * g), (x + k * 0.32 * g, fundo), (x + k * 0.18 * g, 0.12 * g)], cor("metal", longe))
    if cravada:
        v.poli([(x - 0.05 * g, 0.06), (x + 0.05 * g, 0.06), (x, -0.28)], cor("metal", longe))
    v.caixa(x, 0.1 * g, 0.36 * g, 0.12 * g, cor("borracha", longe), 0.03)
    v.junta(A, 0.08 * g, longe)


def pata6(v, tipo, p, longe=False, cravada=False):
    g = p.g
    H, J, K, A = (_proj(tipo, q) for q in (p.H, p.J, p.K, p.A))
    v.barra(H, J, 0.32 * g, cor("escuro", longe), 0.04)
    if tipo != "cima":
        m = _lerp(J, K, 0.5)
        v.barra((J[0], J[1] - 0.13 * g), (m[0], m[1] - 0.11 * g), 0.07 * g, cor("metal", longe), 0.01)
    v.barra(J, K, 0.27 * g, cor("casco", longe), 0.04)
    v.junta(J, 0.13 * g, longe)
    if p.lamina:
        para = (-1.0, 0.0) if tipo != "frente" else (1.0 if p.s > 0 else -1.0, 0.0)
        lamina(v, K, A, 0.26 * g, longe, para)
        v.junta(K, 0.13 * g, longe)
        return
    v.barra(K, A, 0.23 * g, cor("casco", longe), 0.04)
    v.barra(_lerp(K, A, 0.14), _lerp(K, A, 0.4), 0.24 * g, cor("laranja", longe), 0.01)
    if tipo != "cima":
        v.barra(_lerp(K, A, 0.55), _lerp(K, A, 0.86), 0.12 * g, cor("escuro", longe), 0.01)
    v.junta(K, 0.13 * g, longe)
    pe_garras(v, tipo, p, longe, cravada)


def patas_atras(tipo, patas):
    """As patas que ficam atrás do corpo nesta vista (escuras) e as da frente."""
    if tipo == "lado":
        return [p for p in patas if p.s < 0], [p for p in patas if p.s > 0]
    if tipo == "cima":
        return patas, []
    tras = sorted([p for p in patas if p.H[0] > -0.3], key=lambda p: -p.H[0])
    return tras, [p for p in patas if p.H[0] <= -0.3]


def listras(v, a, b, larg, n):
    for i in range(n):
        v.barra(_lerp(a, b, i / n), _lerp(a, b, (i + 1) / n), larg, COR["laranja"] if i % 2 else COR["escuro"], 0.0,
                contorno=False)


def casco_c(v, tipo, a0, a1, yb, yt, w, dy=0.0):
    """O casco do andador C (frente inclinada, saia com a faixa laranja, faróis azuis, escotilha atrás), esticado."""
    yb, yt = yb + dy, yt + dy
    if tipo == "lado":
        v.poli([(a0 + 0.27, yb), (a1, yb), (a1, yt), (a0 + 0.6, yt), (a0 + 0.22, yt - 0.3), (a0, yb + 0.27)],
               COR["casco"])
        v.poli([(a0 + 0.08, yb + 0.42), (a1, yb + 0.42), (a1, yb + 0.5), (a0 + 0.06, yb + 0.5)], COR["laranja"],
               contorno=False)
        x = a0 + 0.9
        while x < a1 - 0.2:
            v.linha((x, yb + 0.55), (x, yt - 0.05), "#b9b7b0", 1.5)
            x += 0.75
        for k in range(int((a1 - a0 - 0.4) / 0.3)):
            v.circ((a0 + 0.35 + k * 0.3, yb + 0.3), 0.025, COR["escuro"], contorno=False)
        v.luz(a0 + 0.13, yb + 0.62, 0.07, 0.22, -20)
        v.caixa(a0 - 0.04, yb + 0.2, 0.12, 0.32, COR["escuro"], 0.03)
        listras(v, (a0 - 0.04, yb + 0.06), (a0 - 0.04, yb + 0.34), 0.08, 4)
        for k in range(2):
            v.caixa(a1 - 0.3 - k * 0.24, yt + 0.16, 0.13, 0.32, COR["escuro"], 0.03)
            v.caixa(a1 - 0.3 - k * 0.24, yt + 0.33, 0.17, 0.05, COR["metal"], 0.01)
        v.caixa(a1 + 0.03, (yb + yt) / 2 + 0.05, 0.08, 1.05, COR["escuro"], 0.02)
        listras(v, (a1 + 0.03, (yb + yt) / 2 - 0.45), (a1 + 0.03, (yb + yt) / 2 + 0.55), 0.06, 8)
        v.circ((a1 - 0.02, yb + 0.2), 0.04, "#ff5a3c", brilho=True)
    elif tipo == "cima":
        v.poli([(a0, -w + 0.1), (a0 + 0.22, -w), (a1, -w), (a1, w), (a0 + 0.22, w), (a0, w - 0.1)], COR["casco"])
        v.poli([(a0 + 0.6, -w + 0.15), (a1 - 0.03, -w + 0.15), (a1 - 0.03, w - 0.15), (a0 + 0.6, w - 0.15)], COR["casco"])
        for k in (-1, 1):
            v.barra((a0 + 0.25, k * (w - 0.05)), (a1, k * (w - 0.05)), 0.06, COR["laranja"], 0.0, contorno=False)
            v.luz(a0 + 0.1, k * 0.5, 0.08, 0.22)
            v.caixa(a1 - 0.3, k * 0.42, 0.18, 0.16, COR["escuro"], 0.03)
        listras(v, (a1 + 0.02, -0.42), (a1 + 0.02, 0.42), 0.06, 8)
    else:
        v.poli([(-w + 0.17, yb), (w - 0.17, yb), (w - 0.03, yb + 0.27), (w, yt - 0.3), (w - 0.15, yt),
                (-w + 0.15, yt), (-w, yt - 0.3), (-w + 0.03, yb + 0.27)], COR["casco"])
        v.poli([(-w + 0.03, yb + 0.42), (w - 0.03, yb + 0.42), (w - 0.02, yb + 0.5), (-w + 0.02, yb + 0.5)],
               COR["laranja"], contorno=False)
        for k in (-1, 1):
            v.luz(k * 0.5, yb + 0.66, 0.24, 0.1)
        v.caixa(0, yb + 0.2, 1.3, 0.2, COR["escuro"], 0.03)
        listras(v, (-0.6, yb + 0.2), (0.6, yb + 0.2), 0.12, 10)


def torre_c(v, tipo, a, yt, escala=1.0):
    """A torre do C: viseira azul, duas metralhadoras de seis canos e duas caixas de foguetes."""
    e = escala
    if tipo == "lado":
        v.caixa(a + 0.25 * e, yt + 0.62 * e, 0.6 * e, 0.5 * e, COR["casco"], 0.05)  # a caixa de foguetes do outro lado
        v.poli([(a - 0.45 * e, yt), (a + 0.7 * e, yt), (a + 0.72 * e, yt + 0.55 * e), (a + 0.6 * e, yt + 0.68 * e),
                (a - 0.3 * e, yt + 0.68 * e), (a - 0.6 * e, yt + 0.4 * e)], COR["casco"])
        v.luz(a - 0.47 * e, yt + 0.48 * e, 0.06, 0.2 * e, -42)
        v.linha((a + 0.5 * e, yt + 0.68 * e), (a + 0.5 * e, yt + 1.2 * e), "#8a8d94", 2)
        v.circ((a + 0.5 * e, yt + 1.2 * e), 0.03, "#ff5a3c", brilho=True)
        v.caixa(a - 0.15 * e, yt + 0.26 * e, 0.6 * e, 0.24 * e, COR["escuro"], 0.04)  # a metralhadora
        v.barra((a - 0.45 * e, yt + 0.26 * e), (a - 1.2 * e, yt + 0.26 * e), 0.15 * e, COR["metal"], 0.01)
        for k in range(3):
            x = a - (0.55 + k * 0.25) * e
            v.caixa(x, yt + 0.26 * e, 0.05, 0.2 * e, COR["escuro"], 0.0)
        v.caixa(a + 0.1 * e, yt + 0.62 * e, 0.6 * e, 0.5 * e, COR["casco"], 0.05)  # a caixa de foguetes de perto
        v.caixa(a - 0.21 * e, yt + 0.62 * e, 0.04, 0.48 * e, COR["laranja"], 0.0)
        v.caixa(a + 0.1 * e, yt + 0.62 * e, 0.5 * e, 0.05, COR["escuro"], 0.0, contorno=False)
    elif tipo == "cima":
        for k in (-1, 1):
            v.barra((a - 0.1 * e, k * 0.3 * e), (a - 1.2 * e, k * 0.3 * e), 0.15 * e, COR["metal"], 0.01)
            v.caixa(a - 0.15 * e, k * 0.3 * e, 0.6 * e, 0.22 * e, COR["escuro"], 0.04)
        v.poli([(a - 0.6 * e, -0.38 * e), (a - 0.45 * e, -0.5 * e), (a + 0.72 * e, -0.5 * e), (a + 0.72 * e, 0.5 * e),
                (a - 0.45 * e, 0.5 * e), (a - 0.6 * e, 0.38 * e)], COR["casco"])
        v.luz(a - 0.52 * e, 0, 0.06, 0.5 * e)
        for k in (-1, 1):
            v.caixa(a + 0.1 * e, k * 0.66 * e, 0.62 * e, 0.34 * e, COR["casco"], 0.04)
            for j in range(3):
                v.circ((a - 0.2 * e, k * (0.56 + j * 0.1) * e), 0.035, COR["laranja"], contorno=False)
        v.circ((a + 0.35 * e, 0.0), 0.12 * e, COR["casco"])
        v.circ((a + 0.5 * e, 0.25 * e), 0.04, "#ff5a3c", brilho=True)
    else:
        v.poli([(-0.5 * e, yt), (0.5 * e, yt), (0.5 * e, yt + 0.55 * e), (0.38 * e, yt + 0.68 * e),
                (-0.38 * e, yt + 0.68 * e), (-0.5 * e, yt + 0.55 * e)], COR["casco"])
        v.luz(0, yt + 0.46 * e, 0.6 * e, 0.09)
        v.linha((0.3 * e, yt + 0.68 * e), (0.3 * e, yt + 1.2 * e), "#8a8d94", 2)
        for k in (-1, 1):
            v.circ((k * 0.3 * e, yt + 0.24 * e), 0.13 * e, COR["escuro"])
            for j in range(6):
                t = j * math.pi / 3
                v.circ((k * 0.3 * e + math.cos(t) * 0.07 * e, yt + 0.24 * e + math.sin(t) * 0.07 * e), 0.025,
                       COR["metal"], contorno=False)
            v.barra((k * 0.42 * e, yt + 0.5 * e), (k * 0.56 * e, yt + 0.5 * e), 0.14 * e, COR["escuro"], 0.02)
            v.caixa(k * 0.66 * e, yt + 0.62 * e, 0.34 * e, 0.5 * e, COR["casco"], 0.04)
            for i in range(3):
                for j in range(2):
                    v.circ((k * (0.6 + j * 0.13) * e, yt + (0.47 + i * 0.15) * e), 0.045, COR["escuro"], contorno=False)
                    v.circ((k * (0.6 + j * 0.13) * e, yt + (0.47 + i * 0.15) * e), 0.025, COR["laranja"], contorno=False)


def _desenha(v, tipo, patas, corpo, cravada=False):
    atras, frente = patas_atras(tipo, patas)
    for p in atras:
        pata6(v, tipo, p, tipo == "lado" or (tipo == "frente" and p.H[0] > 0.3), cravada)
    corpo()
    for p in frente:
        pata6(v, tipo, p, False, cravada)


# F1 · o C de seis: o andador que já temos, mais comprido, com um par de patas no meio
def f1_patas():
    pts = []
    for s in (-1, 1):
        for a, ang in ((-1.05, 38), (0.0, 0), (1.05, -38)):
            pts.append(Pata6(a, s, ang, 0.88, 2.25, 1.32))
    return pts


def f1(v, tipo):
    def corpo():
        casco_c(v, tipo, -1.6, 1.6, 0.98, 2.15, 0.95)
        torre_c(v, tipo, -0.55, 2.15)
    _desenha(v, tipo, f1_patas(), corpo)
    if tipo == "cima":
        pes = {(round(p.H[0], 2), p.s): _proj("cima", p.F) for p in f1_patas()}
        a = [pes[(-1.05, 1)], pes[(0.0, -1)], pes[(1.05, 1)]]
        b = [pes[(-1.05, -1)], pes[(0.0, 1)], pes[(1.05, -1)]]
        v.traco(a, COR["laranja"], 2.5, tracejado=True, fechado=True, opac=0.85)
        v.traco(b, COR["azul"], 2.5, tracejado=True, fechado=True, opac=0.85)


# F2 · o cerco de seis: casco mais comprido e baixo, canhão longo, morteiros; ancora as seis patas
def f2_patas(ancorado):
    pts = []
    for s in (-1, 1):
        for a, ang in ((-1.25, 45), (0.0, 0), (1.25, -45)):
            if ancorado:
                pts.append(Pata6(a, s, ang, 0.95, 1.2, 2.1, 0.3, yh=0.6, wh=1.03, grossa=1.15))
            else:
                pts.append(Pata6(a, s, ang, 0.95, 2.08, 1.48, 0.42, yh=1.45, wh=1.03, grossa=1.15))
    return pts


def canhao_morteiros(v, tipo, yt, ancorado):
    sobe = 0.14 if ancorado else 0.0  # o canhão ergue um pouco ancorado
    if tipo == "lado":
        # os morteiros, atrás: deitados andando, de pé ancorado
        ang = math.radians(100 if ancorado else 22)
        v.caixa(1.2, yt + 0.12, 0.95, 0.24, COR["escuro"], 0.04)
        for k in range(3):
            base = (0.88 + k * 0.28, yt + 0.24)
            ponta = (base[0] + math.cos(ang) * 0.62 * (1 if ancorado else -1) * (-1 if ancorado else 1),
                     base[1] + math.sin(ang) * 0.62)
            if not ancorado:
                ponta = (base[0] + math.cos(ang) * 0.62, base[1] + math.sin(ang) * 0.62)
            v.barra(base, ponta, 0.17, COR["casco"], 0.03)
            v.barra(_lerp(base, ponta, 0.82), ponta, 0.18, COR["laranja"], 0.01)
            v.junta(base, 0.06)
        # a torre e o canhão
        v.poli([(-0.75, yt), (0.5, yt), (0.55, yt + 0.5), (0.4, yt + 0.62), (-0.55, yt + 0.62), (-0.85, yt + 0.32)],
               COR["casco"])
        v.luz(-0.72, yt + 0.48, 0.06, 0.18, -45)
        boca = (-3.0, yt + 0.32 + sobe * 3.2)
        raiz = (-0.75, yt + 0.32)
        v.barra(raiz, _lerp(raiz, boca, 0.28), 0.3, COR["escuro"], 0.05)
        v.barra(raiz, boca, 0.16, COR["metal"], 0.02)
        v.barra(_lerp(raiz, boca, 0.6), _lerp(raiz, boca, 0.64), 0.2, COR["escuro"], 0.01)
        v.caixa(boca[0] + 0.08, boca[1], 0.3, 0.24, COR["escuro"], 0.04,
                math.degrees(math.atan2(boca[1] - raiz[1], boca[0] - raiz[0])))
        v.caixa(-0.05, yt + 0.62, 0.5, 0.06, COR["laranja"], 0.01)
    elif tipo == "cima":
        v.caixa(1.2, 0.0, 0.95, 1.0, COR["escuro"], 0.06)
        for i in range(3):
            for j in (-1, 1):
                c = (0.88 + i * 0.28, j * 0.24)
                if ancorado:
                    v.circ(c, 0.1, COR["casco"])
                    v.circ(c, 0.06, COR["laranja"], contorno=False)
                else:
                    v.barra(c, (c[0] + 0.55, c[1]), 0.17, COR["casco"], 0.03)
                    v.circ((c[0] + 0.55, c[1]), 0.06, COR["laranja"], contorno=False)
        v.barra((-0.6, 0), (-3.0, 0), 0.16, COR["metal"], 0.02)
        v.barra((-0.6, 0), (-1.3, 0), 0.3, COR["escuro"], 0.05)
        v.caixa(-2.95, 0, 0.3, 0.26, COR["escuro"], 0.04)
        v.poli([(-0.85, -0.42), (-0.7, -0.58), (0.55, -0.58), (0.55, 0.58), (-0.7, 0.58), (-0.85, 0.42)], COR["casco"])
        v.luz(-0.78, 0, 0.06, 0.5)
        v.circ((0.25, 0.25), 0.14, COR["casco"])
    else:
        v.poli([(-0.58, yt), (0.58, yt), (0.58, yt + 0.5), (0.45, yt + 0.62), (-0.45, yt + 0.62), (-0.58, yt + 0.5)],
               COR["casco"])
        v.luz(0, yt + 0.5, 0.7, 0.08)
        v.circ((0, yt + 0.32 + sobe), 0.17, COR["escuro"])
        v.circ((0, yt + 0.32 + sobe), 0.08, "#101114")


def f2(v, tipo, ancorado=False):
    dy = -0.85 if ancorado else 0.0

    def corpo():
        if tipo == "lado":
            yb = 0.85 + dy
            v.poli([(-1.58, yb), (-2.0, yb + 0.12), (-1.98, yb + 0.6), (-1.8, yb + 0.66)], COR["escuro"])
            listras(v, (-1.97, yb + 0.16), (-1.95, yb + 0.56), 0.07, 5)
        casco_c(v, tipo, -1.85, 1.85, 0.85, 1.95, 1.05, dy)
        canhao_morteiros(v, tipo, 1.95 + dy, ancorado)
    _desenha(v, tipo, f2_patas(ancorado), corpo, cravada=ancorado)


def f2_pegada(v):
    """De cima: onde as patas pisam ancoradas (tracejado)."""
    for p in f2_patas(True):
        J, K, F = (_proj("cima", q) for q in (p.J, p.K, p.F))
        v.traco([J, K, F], "#9aa0aa", 2, tracejado=True, opac=0.8)
        v.traco([(F[0] + math.cos(t) * 0.24, F[1] + math.sin(t) * 0.24) for t in
                 [k * math.pi / 8 for k in range(17)]], "#9aa0aa", 2, tracejado=True, opac=0.8)


# F3 · a saltadora: casco curto e baixo, joelhos bem acima dele, as patas da frente em lâmina, jatos atrás
LAMINA_F3 = 2.55


def f3_patas(golpe):
    pts = []
    for s in (-1, 1):
        if golpe:
            rk, yk, ya = 0.5, 2.85, 1.25
            pts.append(Pata6(-0.8, s, 66, rk, yk, _alcance(rk, yk, ya, LAMINA_F3), ya, yh=1.4, wh=0.82, lamina=True))
        else:
            rk, yk, ya = 0.75, 2.45, 0.0
            pts.append(Pata6(-0.8, s, 50, rk, yk, _alcance(rk, yk, ya, LAMINA_F3), ya, yh=1.4, wh=0.82, lamina=True))
        pts.append(Pata6(0.05, s, 6, 0.85, 2.35, 1.35, yh=1.4, wh=0.82))
        pts.append(Pata6(0.95, s, -42, 0.98, 2.45, 1.62, yh=1.4, wh=0.82))
    return pts


def f3_corpo(v, tipo, golpe):
    if tipo == "lado":
        # os jatos atrás e o tanque
        for k, cc in ((0, COR["escuro"]),):
            v.poli([(1.15, 1.25), (1.62, 1.12), (1.68, 1.5), (1.18, 1.58)], cc)
        v.caixa(1.66, 1.31, 0.08, 0.42, COR["metal"], 0.02, -8)
        if not golpe:
            pass
        v.poli([(-1.3, 1.2), (-1.05, 0.95), (1.0, 0.95), (1.25, 1.2), (1.2, 1.7), (0.6, 1.98), (-0.45, 1.98),
                (-1.08, 1.66)], COR["casco"])
        v.poli([(-1.22, 1.3), (1.23, 1.3), (1.22, 1.38), (-1.2, 1.38)], COR["laranja"], contorno=False)
        v.poli([(-0.3, 1.98), (0.4, 1.98), (0.3, 2.08), (-0.2, 2.08)], COR["escuro"])  # a escotilha de cima
        listras(v, (-0.25, 2.03), (0.35, 2.03), 0.05, 6)
        for x, y, r in ((-1.17, 1.56, 0.07), (-1.05, 1.68, 0.045)):
            v.circ((x, y), r, COR["azul"], brilho=True)
        # o lança-chamas embaixo do nariz
        v.barra((-0.9, 1.06), (-1.55, 1.0), 0.16, COR["escuro"], 0.03)
        v.barra((-1.48, 1.0), (-1.6, 0.99), 0.2, COR["laranja"], 0.02)
        v.caixa(0.75, 1.62, 0.55, 0.22, COR["laranja"], 0.08, -24)  # o tanque de combustível
        if golpe:
            v.poli([(-1.62, 1.0), (-2.6, 1.3), (-3.05, 1.0), (-2.6, 0.72)], COR["fogo"], contorno=False, brilho=True)
            v.poli([(-1.62, 1.0), (-2.3, 1.12), (-2.6, 1.0), (-2.3, 0.88)], "#fff2c4", contorno=False, brilho=True)
    elif tipo == "cima":
        for k in (-1, 1):
            v.caixa(1.38, k * 0.42, 0.5, 0.3, COR["escuro"], 0.06)
        v.poli([(-1.3, -0.55), (-1.0, -0.85), (1.0, -0.85), (1.25, -0.6), (1.25, 0.6), (1.0, 0.85), (-1.0, 0.85),
                (-1.3, 0.55)], COR["casco"])
        v.caixa(0.1, 0, 0.9, 0.85, COR["casco"], 0.18)
        v.caixa(0.1, 0, 0.6, 0.5, COR["escuro"], 0.08)
        v.caixa(0.75, 0, 0.3, 0.55, COR["laranja"], 0.08)
        v.barra((-1.0, 0), (-1.6, 0), 0.16, COR["escuro"], 0.03)
        for k in (-1, 1):
            v.circ((-1.2, k * 0.16), 0.07, COR["azul"], brilho=True)
            v.circ((-1.1, k * 0.36), 0.045, COR["azul"], brilho=True)
            v.barra((-0.95, k * 0.84), (1.0, k * 0.84), 0.06, COR["laranja"], 0.0, contorno=False)
    else:
        v.poli([(-0.7, 0.95), (0.7, 0.95), (0.85, 1.2), (0.82, 1.66), (0.55, 1.98), (-0.55, 1.98), (-0.82, 1.66),
                (-0.85, 1.2)], COR["casco"])
        v.poli([(-0.84, 1.3), (0.84, 1.3), (0.84, 1.38), (-0.84, 1.38)], COR["laranja"], contorno=False)
        for k in (-1, 1):
            v.circ((k * 0.2, 1.58), 0.09, COR["azul"], brilho=True)
            v.circ((k * 0.45, 1.66), 0.05, COR["azul"], brilho=True)
        v.circ((0, 1.03), 0.11, COR["escuro"])
        v.circ((0, 1.03), 0.05, COR["laranja"], contorno=False)
        if golpe:
            v.circ((0, 1.03), 0.2, COR["fogo"], contorno=False, brilho=True)


def f3(v, tipo, golpe=False):
    _desenha(v, tipo, f3_patas(golpe), lambda: f3_corpo(v, tipo, golpe))


SEIS = [
    ("F1 · O C de seis", "o andador que já temos, mais comprido e com um par de patas no meio",
     lambda v, t: f1(v, t), "de frente", lambda v: f1(v, "frente"), [
         "O casco do C 0,8 m mais comprido; as mesmas patas e pés.",
         "A mesma torre: duas metralhadoras e duas caixas de foguetes.",
         "Anda em tripé (tracejado): três pés sempre no chão.",
         "Entra sentado pela escotilha de trás, como no C.",
     ]),
    ("F2 · O cerco de seis", "ancora as seis patas e vira uma torre",
     lambda v, t: f2(v, t), "ancorado", lambda v: f2(v, "lado", True), [
         "Casco do C mais comprido e baixo, com a frente de aríete.",
         "Canhão longo na torre; seis morteiros deitados atrás.",
         "Ancorado: deita a barriga, abre as patas (tracejado de",
         "cima), crava os pés e levanta os morteiros.",
     ]),
    ("F3 · A saltadora", "joelhos acima do corpo; a frente em lâmina",
     lambda v, t: f3(v, t), "golpe", lambda v: f3(v, "lado", True), [
         "Casco curto e baixo; os joelhos bem acima dele, como os insetos.",
         "As patas da frente terminam em lâmina: anda nelas e corta.",
         "Lança-chamas embaixo do nariz; dois jatos atrás para o salto.",
         "Entra por cima, pela escotilha do dorso.",
     ]),
]


def folha_seis():
    f = Folha(1920, 1270)
    f.texto(40, 52, "O aracnídeo de seis patas · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Partindo do andador C (o casco, a torre, as patas de joelho alto, os pés de três garras e a pintura "
            "da base), agora com seis patas mecânicas.", 17, "#a9adb6")
    S1, S2 = 62, 46
    for i, (nome, frase, desenho, rotulo3, terceira, linhas) in enumerate(SEIS):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1250" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 330
        Vista(f, x0 + 30, 420, S1).regua(0, 3.5)
        v = Vista(f, meio, 420, S1)
        v.chao(-2.75, 2.6, "lado")
        desenho(v, "lado")
        Vista(f, x0 + 600, 420, S1).robo(0)
        v = Vista(f, meio + 10, 645, S2)
        if i == 1:
            f2_pegada(v)
        desenho(v, "cima")
        f.texto(x0 + 40, 650, "de cima", 15, "#9a9ea8")
        if i == 0:
            f.texto(x0 + 40, 672, "tripé A", 13, COR["laranja"])
            f.texto(x0 + 40, 690, "tripé B", 13, COR["azul"])
        Vista(f, x0 + 30, 1040, S1).regua(0, 3.5)
        v = Vista(f, meio, 1040, S1)
        v.chao(-2.75, 2.6, rotulo3)
        terceira(v)
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 1110 + k * 26, "• " + t, 16)
    f.texto(40, 1258, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. O C de hoje tem quatro patas, "
            "3 m de alto e 2,4 m de casco.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- corpos mais robóticos para o seis patas (doc §58)
# As mesmas patas e armas do andador e do cerco de seis patas (§57); muda o corpo: R1 o chassi à mostra, R2 a aranha
# mecânica (cabeça, tórax e abdome), R3 um torso de robô em cima das patas.

def patas6(cerco, hips=(-1.05, 0.0, 1.05), angs=(38.0, 0.0, -38.0), baixa=0.0):
    """As seis patas do andador (ou do cerco); `baixa` desce o quadril e o joelho (o R3, para o peito aparecer)."""
    pts = []
    for s in (-1, 1):
        for a, ang in zip(hips, angs):
            if cerco:
                pts.append(Pata6(a, s, ang, 0.95, 2.08 - baixa, 1.48, 0.42, yh=1.45 - baixa, wh=1.03, grossa=1.15))
            else:
                pts.append(Pata6(a, s, ang, 0.88, 2.25 - baixa, 1.32, yh=1.6 - baixa))
    return pts


def elipse(v, c, rx, ry, cc, rot=0.0, contorno=True, brilho=False):
    r = math.radians(rot)
    pts = []
    for i in range(24):
        t = i * math.tau / 24
        x, y = math.cos(t) * rx, math.sin(t) * ry
        pts.append((c[0] + x * math.cos(r) - y * math.sin(r), c[1] + x * math.sin(r) + y * math.cos(r)))
    v.poli(pts, cc, contorno, brilho)


def canhao_lado(v, raiz, comp, pitch=0.0):
    """O canhão de lado, saindo de `raiz` para a frente (-a)."""
    boca = (raiz[0] - comp * math.cos(pitch), raiz[1] + comp * math.sin(pitch))
    v.barra(raiz, _lerp(raiz, boca, 0.25), 0.3, COR["escuro"], 0.05)
    v.barra(raiz, boca, 0.16, COR["metal"], 0.02)
    v.barra(_lerp(raiz, boca, 0.55), _lerp(raiz, boca, 0.6), 0.21, COR["escuro"], 0.01)
    v.barra(_lerp(raiz, boca, 0.7), _lerp(raiz, boca, 0.72), 0.17, COR["laranja"], 0.0)
    v.caixa(boca[0] + 0.08, boca[1], 0.3, 0.24, COR["escuro"], 0.04, -math.degrees(pitch))


def morteiros_lado(v, base, n=3, passo=0.24, ang=22.0):
    """Os tubos de morteiro deitados para trás (andando)."""
    t = math.radians(ang)
    for k in range(n):
        b = (base[0] + k * passo, base[1])
        p = (b[0] + math.cos(t) * 0.58, b[1] + math.sin(t) * 0.58)
        v.barra(b, p, 0.16, COR["casco"], 0.03)
        v.barra(_lerp(b, p, 0.82), p, 0.17, COR["laranja"], 0.01)
        v.junta(b, 0.055)


def metralhadora_lado(v, raiz, ponta, larg=0.2):
    v.barra(raiz, _lerp(raiz, ponta, 0.38), larg, COR["escuro"], 0.04)
    v.barra(_lerp(raiz, ponta, 0.34), ponta, larg * 0.72, COR["metal"], 0.01)
    for t in (0.55, 0.8, 0.98):
        q = _lerp(raiz, ponta, t)
        dx, dy = ponta[0] - raiz[0], ponta[1] - raiz[1]
        v.barra((q[0] - dx * 0.012, q[1] - dy * 0.012), (q[0] + dx * 0.012, q[1] + dy * 0.012), larg * 1.05,
                COR["escuro"], 0.0)


def foguetes_lado(v, cx, cy, w=0.55, h=0.42):
    v.caixa(cx, cy, w, h, COR["casco"], 0.05)
    v.caixa(cx - w / 2 + 0.02, cy, 0.04, h - 0.04, COR["laranja"], 0.0)
    v.caixa(cx, cy + h / 2 - 0.03, w - 0.04, 0.04, COR["escuro"], 0.0, contorno=False)


# R1 · o chassi à mostra: uma espinha de viga, o motor pendurado embaixo, a cápsula da cabine na frente e a torre
# num mastro
def r1(v, tipo, cerco=False):
    y0 = 1.45 if cerco else 1.6
    pt = patas6(cerco, (-1.2, 0.0, 1.2) if cerco else (-1.05, 0.0, 1.05), (45.0, 0.0, -45.0) if cerco else (38.0, 0.0, -38.0))

    def corpo():
        if tipo == "lado":
            v.caixa(0.0, y0 - 0.38, 1.25, 0.46, COR["casco"], 0.08)  # o motor
            for k in range(6):
                x = -0.45 + k * 0.18
                v.linha((x, y0 - 0.58), (x, y0 - 0.22), "#8f8d87", 2)
            v.barra((-0.62, y0 - 0.17), (0.62, y0 - 0.17), 0.05, COR["laranja"], 0.0, contorno=False)
            v.barra((-1.65, y0), (1.65, y0), 0.24, COR["escuro"], 0.05)  # a espinha
            for k in range(11):
                v.circ((-1.5 + k * 0.3, y0), 0.025, COR["metal"], contorno=False)
            v.barra((0.95, y0 + 0.05), (1.2, y0 - 0.25), 0.07, COR["metal"], 0.01)  # escora
            # os cabos do motor para trás
            v.traco([(0.6, y0 - 0.3), (0.85, y0 - 0.32), (1.05, y0 - 0.1), (1.05, y0 + 0.1)], "#2b2c30", 4)
            v.traco([(0.6, y0 - 0.45), (0.95, y0 - 0.45), (1.2, y0 - 0.2), (1.25, y0 + 0.1)], COR["laranja2"], 3)
            # a cápsula da cabine, com o vidro
            v.barra((-1.25, y0 + 0.08), (-1.15, y0 + 0.2), 0.12, COR["metal"], 0.01)
            v.barra((-0.35, y0 + 0.08), (-0.4, y0 + 0.2), 0.12, COR["metal"], 0.01)
            v.caixa(-0.82, y0 + 0.52, 1.4, 0.7, COR["casco"], 0.26)
            v.poli([(-1.5, y0 + 0.42), (-1.36, y0 + 0.78), (-1.05, y0 + 0.84), (-1.17, y0 + 0.46)], COR["azul"], brilho=True)
            v.barra((-1.42, y0 + 0.3), (-0.2, y0 + 0.3), 0.05, COR["laranja"], 0.0, contorno=False)
            v.caixa(-0.15, y0 + 0.52, 0.06, 0.5, COR["escuro"], 0.0)  # a escotilha de trás da cápsula
            listras(v, (-0.15, y0 + 0.3), (-0.15, y0 + 0.74), 0.04, 6)
            # o pacote de trás: a bateria e as chaminés
            v.caixa(1.28, y0 + 0.34, 0.62, 0.5, COR["casco"], 0.06)
            listras(v, (1.0, y0 + 0.6), (1.56, y0 + 0.6), 0.05, 8)
            for k in range(2):
                v.caixa(1.15 + k * 0.25, y0 + 0.74, 0.11, 0.26, COR["escuro"], 0.02)
            v.circ((1.58, y0 + 0.2), 0.035, "#ff5a3c", brilho=True)
            # o mastro e a torre
            v.barra((0.45, y0 + 0.1), (0.45, y0 + 0.86), 0.28, COR["escuro"], 0.04)
            v.barra((0.3, y0 + 0.2), (0.3, y0 + 0.7), 0.06, COR["metal"], 0.01)
            v.caixa(0.45, y0 + 0.88, 0.75, 0.08, COR["escuro"], 0.02)
            if cerco:
                v.poli([(0.0, y0 + 0.92), (0.95, y0 + 0.92), (1.0, y0 + 1.3), (0.85, y0 + 1.42), (0.15, y0 + 1.42),
                        (-0.1, y0 + 1.2)], COR["casco"])
                v.luz(0.0, y0 + 1.3, 0.06, 0.16, -45)
                canhao_lado(v, (0.0, y0 + 1.17), 2.6, 0.04)
                morteiros_lado(v, (0.98, y0 + 0.66))
            else:
                torre_c(v, "lado", 0.45, y0 + 0.92, 0.82)
        else:  # de cima
            v.barra((-1.65, 0), (1.65, 0), 0.24, COR["escuro"], 0.05)
            for a in (-1.05, 0.0, 1.05):
                v.barra((a, -0.93), (a, 0.93), 0.2, COR["escuro"], 0.04)
            v.caixa(-0.82, 0, 1.4, 0.95, COR["casco"], 0.32)
            v.caixa(-1.4, 0, 0.14, 0.62, COR["azul"], 0.05, brilho=True)
            v.caixa(1.28, 0, 0.62, 0.82, COR["casco"], 0.06)
            listras(v, (1.0, -0.38), (1.0, 0.38), 0.05, 6)
            for k in (-1, 1):
                v.circ((1.4, k * 0.22), 0.07, COR["escuro"])
            torre_c(v, "cima", 0.45, 0, 0.82)
    _desenha(v, tipo, pt, corpo)


# R2 · a aranha mecânica: a cabeça de sensores na frente (as metralhadoras embaixo, como presas), o tórax onde as
# seis patas se prendem e o abdome atrás (o motor e a munição), ligados por juntas
def r2(v, tipo, cerco=False):
    y0 = 1.45 if cerco else 1.6
    pt = patas6(cerco, (-0.72, 0.0, 0.72), (54.0, 0.0, -54.0))

    def corpo():
        if tipo == "lado":
            # o abdome, erguido atrás, em gomos
            v.junta((0.92, y0 + 0.18), 0.17)
            elipse(v, (1.62, y0 + 0.42), 0.82, 0.55, COR["casco"], 14)
            for k, x in enumerate((1.22, 1.62, 2.02)):
                v.barra((x - 0.02, y0 + 0.02 + k * 0.1), (x + 0.12, y0 + 0.82 + k * 0.1), 0.06, COR["escuro"], 0.0)
            v.barra((1.0, y0 + 0.38), (2.3, y0 + 0.7), 0.06, COR["laranja"], 0.0, contorno=False)
            v.circ((2.38, y0 + 0.55), 0.05, "#ff5a3c", brilho=True)
            if cerco:
                morteiros_lado(v, (1.2, y0 + 0.88), 3, 0.25, 12)
            # o tórax
            v.poli([(-0.88, y0 - 0.34), (0.82, y0 - 0.34), (0.98, y0 + 0.02), (0.78, y0 + 0.56), (-0.66, y0 + 0.6),
                    (-0.98, y0 + 0.12)], COR["casco"])
            for x in (-0.35, 0.15, 0.55):
                v.linha((x, y0 - 0.3), (x + 0.06, y0 + 0.55), "#b9b7b0", 1.5)
            v.barra((-0.92, y0 - 0.05), (0.92, y0 - 0.05), 0.06, COR["laranja"], 0.0, contorno=False)
            v.poli([(-0.25, y0 + 0.59), (0.35, y0 + 0.58), (0.28, y0 + 0.68), (-0.18, y0 + 0.69)], COR["escuro"])
            listras(v, (-0.2, y0 + 0.64), (0.3, y0 + 0.64), 0.04, 6)
            if not cerco:
                foguetes_lado(v, 0.35, y0 + 0.9, 0.62, 0.42)
                v.barra((0.2, y0 + 0.6), (0.3, y0 + 0.7), 0.12, COR["escuro"], 0.01)
            # o pescoço e a cabeça de sensores
            v.junta((-0.98, y0 + 0.12), 0.16)
            v.caixa(-1.42, y0 + 0.08, 0.78, 0.58, COR["casco"], 0.17, -6)
            for (x, y, r) in ((-1.78, y0 + 0.16, 0.08), (-1.76, y0 - 0.04, 0.06), (-1.66, y0 + 0.3, 0.045),
                              (-1.7, y0 - 0.17, 0.04)):
                v.circ((x, y), r, COR["azul"], brilho=True)
            v.linha((-1.25, y0 + 0.36), (-1.05, y0 + 0.75), "#8a8d94", 2)
            v.circ((-1.05, y0 + 0.75), 0.03, "#ff5a3c", brilho=True)
            if cerco:
                canhao_lado(v, (-1.5, y0 - 0.12), 1.75, 0.03)
            else:
                v.caixa(-1.42, y0 - 0.27, 0.42, 0.2, COR["escuro"], 0.04)
                metralhadora_lado(v, (-1.55, y0 - 0.28), (-2.25, y0 - 0.42), 0.17)
        else:
            elipse(v, (1.62, 0), 0.82, 0.62, COR["casco"])
            for x in (1.22, 1.62, 2.02):
                v.linha((x, -0.5), (x, 0.5), "#3c3d42", 3)
            v.junta((0.92, 0), 0.17)
            v.caixa(0, 0, 1.9, 1.5, COR["casco"], 0.45)
            v.caixa(0.05, 0, 0.6, 0.5, COR["escuro"], 0.08)
            if not cerco:
                for k in (-1, 1):
                    v.caixa(0.35, k * 0.42, 0.62, 0.32, COR["casco"], 0.04)
            v.junta((-0.98, 0), 0.16)
            v.caixa(-1.42, 0, 0.78, 0.78, COR["casco"], 0.2)
            for k in (-1, 1):
                v.circ((-1.76, k * 0.13), 0.08, COR["azul"], brilho=True)
                v.circ((-1.68, k * 0.3), 0.05, COR["azul"], brilho=True)
                v.barra((-1.55, k * 0.2), (-2.25, k * 0.2), 0.13, COR["metal"], 0.01)
                v.caixa(-1.5, k * 0.2, 0.3, 0.17, COR["escuro"], 0.03)
    _desenha(v, tipo, pt, corpo)


# R3 · o torso de robô: um peito com cabeça e ombros em cima de uma base baixa de seis patas; um braço é a arma e o
# ombro do outro lado leva os foguetes (no cerco, o braço é o canhão e os morteiros vão atrás)
def r3(v, tipo, cerco=False):
    y0 = (1.45 if cerco else 1.6) - 0.3
    pt = patas6(cerco, (-1.2, 0.0, 1.2) if cerco else (-1.05, 0.0, 1.05), (45.0, 0.0, -45.0) if cerco else (38.0, 0.0, -38.0), 0.3)

    def corpo():
        if tipo == "lado":
            # o ombro de longe, com os foguetes
            if not cerco:
                foguetes_lado(v, 0.05, y0 + 1.78, 0.62, 0.48)
            # a base baixa
            v.poli([(-1.35, y0 - 0.42), (1.35, y0 - 0.42), (1.48, y0 - 0.18), (1.38, y0 + 0.22), (-1.25, y0 + 0.22),
                    (-1.5, y0 - 0.12)], COR["casco"])
            v.barra((-1.42, y0 - 0.04), (1.42, y0 - 0.04), 0.06, COR["laranja"], 0.0, contorno=False)
            v.luz(-1.42, y0 - 0.2, 0.06, 0.16, -60)
            v.caixa(1.02, y0 + 0.42, 0.65, 0.42, COR["casco"], 0.05)  # o pacote de trás
            if cerco:
                morteiros_lado(v, (0.82, y0 + 0.66), 3, 0.24, 22)
            else:
                for k in range(2):
                    v.caixa(0.9 + k * 0.24, y0 + 0.74, 0.11, 0.26, COR["escuro"], 0.02)
            # a cintura e o peito
            v.caixa(-0.22, y0 + 0.36, 0.55, 0.3, COR["escuro"], 0.04)
            v.poli([(-0.74, y0 + 0.5), (0.3, y0 + 0.5), (0.46, y0 + 1.55), (-0.92, y0 + 1.6)], COR["casco"])
            v.poli([(-0.88, y0 + 1.28), (0.41, y0 + 1.26), (0.43, y0 + 1.34), (-0.9, y0 + 1.36)], COR["laranja"], contorno=False)
            for k in range(3):
                v.linha((-0.66 + k * 0.08, y0 + 0.68), (-0.71 + k * 0.08, y0 + 1.0), "#3c3d42", 2)
            v.luz(-0.83, y0 + 1.1, 0.05, 0.14, -8)
            v.caixa(0.4, y0 + 1.03, 0.06, 0.72, COR["escuro"], 0.0)  # a escotilha nas costas do peito
            listras(v, (0.4, y0 + 0.7), (0.4, y0 + 1.38), 0.04, 6)
            # a cabeça
            v.caixa(-0.32, y0 + 1.64, 0.18, 0.1, COR["escuro"], 0.02)
            v.caixa(-0.32, y0 + 1.84, 0.5, 0.34, COR["casco"], 0.08)
            v.caixa(-0.55, y0 + 1.86, 0.07, 0.13, COR["azul"], 0.01, brilho=True)
            v.linha((-0.15, y0 + 2.01), (-0.08, y0 + 2.3), "#8a8d94", 2)
            v.circ((-0.08, y0 + 2.3), 0.03, "#ff5a3c", brilho=True)
            # o braço de perto: a metralhadora (no cerco, o canhão)
            ombro, cotovelo = (-0.25, y0 + 1.42), (-0.48, y0 + 1.02)
            v.barra(ombro, cotovelo, 0.2, COR["casco"], 0.04)
            v.junta(ombro, 0.17)
            v.junta(cotovelo, 0.12)
            if cerco:
                canhao_lado(v, cotovelo, 2.45, 0.05)
            else:
                metralhadora_lado(v, cotovelo, (-1.7, y0 + 1.08), 0.22)
        else:
            v.caixa(0.0, 0, 2.95, 1.7, COR["casco"], 0.3)
            v.caixa(1.02, 0, 0.65, 0.9, COR["casco"], 0.05)
            for k in (-1, 1):
                v.circ((1.0, k * 0.24), 0.07, COR["escuro"])
            v.caixa(-0.22, 0, 0.75, 1.3, COR["casco"], 0.18)  # os ombros e o peito
            listras(v, (0.16, -0.3), (0.16, 0.3), 0.04, 6)
            v.caixa(-0.3, 0, 0.44, 0.42, COR["casco"], 0.08)
            v.caixa(-0.52, 0, 0.06, 0.3, COR["azul"], 0.01, brilho=True)
            v.junta((-0.22, -0.66), 0.15)
            metralhadora_lado(v, (-0.4, -0.66), (-1.65, -0.66), 0.22)
            v.caixa(0.0, 0.68, 0.6, 0.36, COR["casco"], 0.04)
            for j in range(3):
                v.circ((-0.27, 0.58 + j * 0.1), 0.035, COR["laranja"], contorno=False)
    _desenha(v, tipo, pt, corpo)


ROBOTICO = [
    ("R1 · O chassi à mostra", "a viga, o motor, a cápsula e a torre num mastro", r1, [
        "Uma espinha de viga liga os seis quadris; o motor vai pendurado.",
        "Na frente, a cápsula da cabine, com o vidro azul; entra por trás dela.",
        "A torre num mastro, por cima da cápsula; a bateria atrás.",
        "Cerco: a mesma armação, o canhão no mastro e os morteiros atrás.",
    ]),
    ("R2 · A aranha mecânica", "cabeça, tórax e abdome, ligados por juntas", r2, [
        "Cabeça de sensores com olhos azuis; as metralhadoras embaixo, como presas.",
        "As seis patas saem do tórax, mais juntas; o robô entra por cima.",
        "O abdome atrás (motor e munição) e os foguetes no dorso.",
        "Cerco: o canhão sai da cabeça e os morteiros vão no abdome.",
    ]),
    ("R3 · O torso de robô", "um peito com cabeça e ombros em cima das patas", r3, [
        "Uma base baixa de seis patas e, em cima, um peito com cabeça.",
        "Um braço é a metralhadora; o outro ombro leva os foguetes.",
        "O robô senta no peito e entra pela escotilha das costas.",
        "Cerco: o braço vira o canhão e os morteiros vão no pacote de trás.",
    ]),
]


def folha_robotico():
    f = Folha(1920, 1270)
    f.texto(40, 52, "Um corpo mais robótico para o seis patas · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "As mesmas patas, armas e pintura do andador e do cerco de seis patas (doc §57); muda o corpo. Em cima "
            "o andador, embaixo o cerco.", 17, "#a9adb6")
    S1, S2 = 62, 46
    for i, (nome, frase, desenho, linhas) in enumerate(ROBOTICO):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1250" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 320
        Vista(f, x0 + 30, 420, S1).regua(0, 3.5)
        v = Vista(f, meio, 420, S1)
        v.chao(-2.75, 2.6, "andador · lado")
        desenho(v, "lado")
        Vista(f, x0 + 600, 420, S1).robo(0)
        v = Vista(f, meio + 10, 640, S2)
        desenho(v, "cima")
        f.texto(x0 + 40, 645, "andador", 15, "#9a9ea8")
        f.texto(x0 + 40, 665, "de cima", 15, "#9a9ea8")
        Vista(f, x0 + 30, 1040, S1).regua(0, 3.5)
        v = Vista(f, meio + 20, 1040, S1)
        v.chao(-2.75, 2.6, "cerco · lado")
        desenho(v, "lado", True)
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 1110 + k * 26, "• " + t, 16)
    f.texto(40, 1258, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. As patas, os pés e a pintura são os "
            "do andador de hoje.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o robô de rodas: três caminhos (doc §63)

def roda(v, c, r, longe=False, larg=None):
    """Uma roda de lado: o pneu com os gomos, o aro escuro e o cubo laranja."""
    v.circ(c, r, cor("borracha", longe))
    for k in range(14):
        a = k * math.tau / 14
        v.circ((c[0] + math.cos(a) * r * 0.93, c[1] + math.sin(a) * r * 0.93), r * 0.1, cor("borracha", longe),
               contorno=False)
    v.circ(c, r * 0.62, cor("metal", longe))
    v.circ(c, r * 0.46, cor("escuro", longe))
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        v.barra(c, (c[0] + math.cos(a) * r * 0.44, c[1] + math.sin(a) * r * 0.44), r * 0.12, cor("metal", longe), 0.0)
    v.circ(c, r * 0.17, cor("laranja", longe))


def roda_frente(v, x, r, larg):
    """Uma roda de frente: o pneu como um retângulo de cantos redondos, com os gomos."""
    v.caixa(x, r, larg, r * 2, COR["borracha"], larg * 0.3)
    for k in range(5):
        v.caixa(x, r * (0.35 + k * 0.33), larg * 1.06, r * 0.1, COR["borracha2"], 0.0, contorno=False)
    v.caixa(x, r, larg * 0.3, r * 0.5, COR["metal"], 0.02)


def robo_sentado(v, quadril, incl=0.0, maos=None):
    """O nosso robô de lado, sentado (ou montado), olhando para a frente (-x); `incl` em graus, para a frente."""
    hx, hy = quadril
    r = math.radians(incl)
    def gira(dx, dy):
        return (hx + dx * math.cos(r) - dy * math.sin(r), hy + dx * math.sin(r) + dy * math.cos(r))
    joelho = (hx - 0.3, hy + 0.04)
    pe = (hx - 0.34, hy - 0.3)
    v.barra(quadril, joelho, 0.15, COR["casco"], 0.03)
    v.barra(joelho, pe, 0.13, COR["casco"], 0.03)
    v.caixa(pe[0] - 0.04, pe[1] - 0.03, 0.18, 0.08, COR["escuro"], 0.02)
    v.junta(joelho, 0.05)
    tronco = gira(0.0, 0.25)
    v.caixa(tronco[0], tronco[1], 0.36, 0.42, COR["casco"], 0.06, -incl)
    v.caixa(gira(-0.13, 0.27)[0], gira(-0.13, 0.27)[1], 0.08, 0.18, "#2f6fd6", 0.02, -incl)
    cab = gira(0.0, 0.66)
    v.circ(cab, 0.22, COR["casco"])
    vis = gira(-0.1, 0.65)
    v.caixa(vis[0], vis[1], 0.16, 0.18, "#16233b", 0.05, -incl)
    v.circ(gira(-0.15, 0.66), 0.03, COR["azul"], brilho=True)
    ombro = gira(-0.02, 0.38)
    mao = maos or gira(-0.42, 0.18)
    cotovelo = _lerp(ombro, mao, 0.5)
    cotovelo = (cotovelo[0] + 0.03, cotovelo[1] - 0.08)
    v.barra(ombro, cotovelo, 0.1, COR["casco"], 0.02)
    v.barra(cotovelo, mao, 0.09, COR["casco"], 0.02)
    v.junta(ombro, 0.05)


def metralhadora_leve(v, raiz, ponta, larg=0.09):
    """A arma leve: um cano fino com o quebra-chamas e o anel laranja."""
    v.barra(raiz, _lerp(raiz, ponta, 0.3), larg * 1.6, COR["escuro"], 0.02)
    v.barra(_lerp(raiz, ponta, 0.28), ponta, larg, COR["metal"], 0.0)
    q = _lerp(raiz, ponta, 0.62)
    v.circ(q, larg * 0.75, COR["laranja"], contorno=False)
    v.barra(_lerp(raiz, ponta, 0.93), ponta, larg * 1.4, COR["escuro"], 0.0)


def w1(v, tipo):
    """W1 · A moto: duas rodas em linha, a carenagem fechada na frente; o robô vai montado, à mostra."""
    if tipo == "lado":
        roda(v, (0.88, 0.36), 0.36)
        v.barra((0.88, 0.36), (0.15, 0.52), 0.13, COR["escuro"], 0.03)  # o braço de trás
        v.barra((0.5, 0.45), (0.45, 0.78), 0.07, COR["laranja"], 0.01)  # a mola
        v.caixa(0.12, 0.55, 0.55, 0.3, COR["escuro"], 0.06)  # o motor
        for k in range(3):
            v.caixa(-0.02 + k * 0.15, 0.55, 0.05, 0.24, COR["metal"], 0.0, contorno=False)
        v.poli([(0.2, 0.78), (0.55, 0.86), (1.02, 0.98), (1.02, 0.86), (0.6, 0.66), (0.2, 0.66)], COR["casco"])  # o rabo
        v.luz(1.0, 0.9, 0.04, 0.08, c="#ff5a3c")
        v.barra((-0.85, 0.36), (-0.55, 1.02), 0.1, COR["metal"], 0.02)  # o garfo
        roda(v, (-0.85, 0.36), 0.36)
        # a carenagem: o bico, o vidro e a saia com a faixa laranja
        v.poli([(-1.08, 0.66), (-0.92, 0.98), (-0.62, 1.12), (-0.3, 1.0), (-0.12, 0.8), (0.25, 0.78), (0.25, 0.62),
                (-0.3, 0.5), (-0.82, 0.5)], COR["casco"])
        v.poli([(-0.62, 1.12), (-0.48, 1.3), (-0.36, 1.27), (-0.3, 1.0)], "#2a3b55")
        v.poli([(-1.0, 0.66), (-0.3, 0.6), (-0.3, 0.66), (-0.98, 0.72)], COR["laranja"], contorno=False)
        v.luz(-1.02, 0.84, 0.05, 0.12)
        # a arma: duas metralhadoras leves nas bochechas da carenagem
        metralhadora_leve(v, (-0.75, 0.62), (-1.38, 0.62))
        robo_sentado(v, (0.02, 0.82), incl=28, maos=(-0.5, 1.0))
    else:
        roda_frente(v, 0.0, 0.36, 0.2)
        v.caixa(0.0, 0.82, 0.62, 0.5, COR["casco"], 0.14)  # a carenagem
        v.caixa(0.0, 1.12, 0.38, 0.3, "#2a3b55", 0.08)  # o vidro
        v.caixa(0.0, 0.66, 0.6, 0.06, COR["laranja"], 0.0, contorno=False)
        v.luz(0.0, 0.86, 0.14, 0.07)
        for s in (-1, 1):
            v.circ((s * 0.36, 0.62), 0.07, COR["escuro"])  # as bocas das metralhadoras
            v.circ((s * 0.36, 0.62), 0.035, COR["metal"])
            v.barra((s * 0.3, 1.1), (s * 0.5, 1.12), 0.05, COR["escuro"], 0.0)  # o guidão
        v.circ((0.0, 1.5), 0.22, COR["casco"])  # o robô atrás do vidro
        v.caixa(0.0, 1.49, 0.32, 0.18, "#16233b", 0.06)
        for s in (-1, 1):
            v.circ((s * 0.07, 1.49), 0.03, COR["azul"], brilho=True)


def w2(v, tipo):
    """W2 · O buggy: quatro rodas em braços longos, a gaiola aberta e uma torreta leve no teto."""
    if tipo == "lado":
        for x in (-1.05, 1.05):
            roda(v, (x, 0.42), 0.42, longe=True)
        v.poli([(-1.35, 0.72), (-1.15, 0.95), (-0.5, 0.92), (0.6, 0.92), (1.3, 0.98), (1.38, 0.74), (1.1, 0.5),
                (-1.0, 0.5)], COR["casco"])  # a banheira
        v.poli([(-1.3, 0.72), (1.36, 0.76), (1.35, 0.82), (-1.28, 0.8)], COR["laranja"], contorno=False)
        for x in (-1.05, 1.05):
            v.barra((x, 0.42), (x * 0.45, 0.62), 0.11, COR["escuro"], 0.02)  # o braço
            v.barra((x * 0.9, 0.5), (x * 0.55, 0.95), 0.07, COR["laranja"], 0.01)  # a mola
            roda(v, (x, 0.42), 0.42)
        v.luz(-1.3, 0.85, 0.05, 0.1)
        v.caixa(1.0, 1.1, 0.5, 0.3, COR["escuro"], 0.05)  # o motor atrás, à mostra
        for k in range(3):
            v.caixa(0.85 + k * 0.15, 1.1, 0.05, 0.24, COR["metal"], 0.0, contorno=False)
        robo_sentado(v, (0.05, 0.98), incl=5, maos=(-0.4, 1.18))
        v.barra((-0.5, 1.18), (-0.4, 1.26), 0.05, COR["escuro"], 0.0)  # o volante
        # a gaiola
        v.traco([(-0.7, 0.92), (-0.38, 1.82), (0.45, 1.86), (0.7, 0.92)], COR["metal"], 7)
        v.traco([(-0.7, 0.92), (-0.38, 1.82), (0.45, 1.86), (0.7, 0.92)], COR["aco"], 3)
        # a torreta no teto da gaiola: uma metralhadora leve que gira sozinha para a mira
        v.caixa(0.05, 1.96, 0.42, 0.2, COR["casco"], 0.05)
        v.caixa(0.05, 2.08, 0.24, 0.06, COR["escuro"], 0.02)
        metralhadora_leve(v, (-0.15, 1.97), (-0.95, 1.97))
        v.luz(0.24, 1.96, 0.04, 0.08)
    else:
        for s in (-1, 1):
            v.barra((s * 0.85, 0.42), (s * 0.4, 0.62), 0.11, COR["escuro"], 0.02)
            v.barra((s * 0.75, 0.55), (s * 0.45, 0.92), 0.07, COR["laranja"], 0.01)
            roda_frente(v, s * 0.88, 0.42, 0.32)
        v.caixa(0.0, 0.72, 1.1, 0.42, COR["casco"], 0.1)
        v.caixa(0.0, 0.62, 1.1, 0.06, COR["laranja"], 0.0, contorno=False)
        for s in (-1, 1):
            v.luz(s * 0.4, 0.8, 0.14, 0.07)
        v.traco([(-0.55, 0.92), (-0.48, 1.84), (0.48, 1.84), (0.55, 0.92)], COR["metal"], 7)
        v.traco([(-0.55, 0.92), (-0.48, 1.84), (0.48, 1.84), (0.55, 0.92)], COR["aco"], 3)
        v.circ((0.0, 1.3), 0.22, COR["casco"])
        v.caixa(0.0, 1.29, 0.32, 0.18, "#16233b", 0.06)
        for s in (-1, 1):
            v.circ((s * 0.07, 1.29), 0.03, COR["azul"], brilho=True)
        v.caixa(0.0, 1.96, 0.46, 0.2, COR["casco"], 0.05)
        v.circ((0.0, 1.97), 0.07, COR["escuro"])
        v.circ((0.0, 1.97), 0.035, COR["metal"])


def w3_patas(agachada):
    """As quatro patas com roda (de lado: a de perto de cada par). Quadril, joelho e o cubo da roda."""
    if agachada:
        return [((-0.42, 0.72), (-0.95, 0.66), (-1.05, 0.3)), ((0.42, 0.72), (0.95, 0.66), (1.05, 0.3))]
    return [((-0.4, 1.28), (-0.92, 1.05), (-0.78, 0.3)), ((0.4, 1.28), (0.92, 1.05), (0.78, 0.3))]


def w3(v, tipo):
    """W3 · As rodas-patas: uma cápsula leve em quatro patas com roda; agacha para correr, levanta para passar."""
    agachada = tipo == "agachada"
    dy = -0.56 if agachada else 0.0
    patas = w3_patas(agachada)
    for longe in (True, False):
        for H, K, R in patas:
            off = 0.06 if longe else 0.0
            H2, K2, R2 = (H[0] + off, H[1] + off), (K[0] + off, K[1] + off), (R[0] + off, R[1])
            v.barra(H2, K2, 0.15, cor("casco", longe), 0.03)
            v.barra(K2, R2, 0.12, cor("metal", longe), 0.02)
            v.junta(K2, 0.08, longe)
            roda(v, R2, 0.3, longe)
            v.junta(H2, 0.1, longe)
    # a cápsula: o bico com o vidro azul, a faixa laranja e o motor atrás
    v.poli([(-0.95, 1.4 + dy), (-0.7, 1.72 + dy), (0.45, 1.76 + dy), (0.85, 1.55 + dy), (0.8, 1.18 + dy),
            (0.45, 1.06 + dy), (-0.6, 1.06 + dy)], COR["casco"])
    v.poli([(-0.95, 1.4 + dy), (-0.7, 1.72 + dy), (-0.42, 1.73 + dy), (-0.55, 1.34 + dy)], "#2a3b55")
    v.poli([(-0.78, 1.18 + dy), (0.8, 1.22 + dy), (0.8, 1.28 + dy), (-0.8, 1.24 + dy)], COR["laranja"], contorno=False)
    v.luz(-0.88, 1.3 + dy, 0.05, 0.1)
    v.caixa(0.6, 1.42 + dy, 0.3, 0.42, COR["escuro"], 0.05)
    for k in range(3):
        v.caixa(0.6, 1.3 + dy + k * 0.12, 0.26, 0.04, COR["metal"], 0.0, contorno=False)
    # a arma: um fuzil de rajada num braço curto, embaixo do bico (a rajada do robô, maior); agachada, o braço
    # dobra para cima e o fuzil passa por cima da roda da frente
    gy = (1.25 if agachada else 0.93) + dy
    v.barra((-0.3, 1.08 + dy), (-0.45, gy + 0.02), 0.1, COR["escuro"], 0.02)
    v.caixa(-0.62, gy - 0.01, 0.42, 0.16, COR["casco"], 0.03)
    v.caixa(-0.55, gy - 0.12, 0.1, 0.12, COR["escuro"], 0.02)
    metralhadora_leve(v, (-0.82, gy), (-1.38, gy), 0.07)
    v.luz(-0.45, gy + 0.02, 0.04, 0.05)


RODAS = [
    ("W1 · A moto", "duas rodas em linha; o robô vai montado", w1, ("lado", "frente"), [
        "A mais rápida e a mais estreita: passa entre as pedras e vira curto.",
        "O robô monta por cima e vai à mostra: parar no enxame é perigoso.",
        "Arma: duas metralhadoras leves na carenagem, atirando para a frente.",
        "Mira virando a moto; o tiro sai enquanto ela corre.",
    ]),
    ("W2 · O buggy", "quatro rodas em braços longos e uma gaiola", w2, ("lado", "frente"), [
        "Estável no chão ruim: as quatro rodas sobem e descem sozinhas.",
        "O robô senta no meio, dentro da gaiola; entra pelo lado.",
        "Arma: uma metralhadora leve numa torreta no teto da gaiola.",
        "A torreta gira sozinha para a mira enquanto o robô dirige.",
    ]),
    ("W3 · As rodas-patas", "uma cápsula leve em quatro patas com roda", w3, ("lado", "agachada"), [
        "Agachada, corre baixa; em pé, passa por cima de pedra e água rasa.",
        "As patas podem dar um salto curto; o robô vai numa cápsula, como no R1.",
        "Arma: um fuzil de rajada num braço curto, embaixo do bico.",
        "É a rajada do robô, maior, e mira junto com a cápsula.",
    ]),
]


def folha_rodas():
    f = Folha(1920, 1190)
    f.texto(40, 52, "Um robô de rodas para cruzar o mapa · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Leve e rápido, com uma arma leve que combina com ele. A pintura é a do andador; o robô de 1,2 m e a "
            "régua dão a escala.", 17, "#a9adb6")
    S = 118
    for i, (nome, frase, desenho, vistas, linhas) in enumerate(RODAS):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1170" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 330
        Vista(f, x0 + 30, 470, S).regua(0, 2.5)
        v = Vista(f, meio, 470, S)
        v.chao(-1.6, 1.6, vistas[0] if vistas[0] != "lado" else "de lado")
        desenho(v, vistas[0])
        Vista(f, x0 + 590, 470, S).robo(0)
        Vista(f, x0 + 30, 860, S).regua(0, 2.5)
        v = Vista(f, meio, 860, S)
        v.chao(-1.6, 1.6, "de frente" if vistas[1] == "frente" else "agachada, correndo")
        desenho(v, vistas[1])
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 950 + k * 28, "• " + t, 16)
    f.texto(40, 1172, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. O quanto cada um corre e o dano "
            "das armas ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o buggy de três rodas: três caminhos (doc §64)

def roda_cima(v, c, r, larg):
    """Uma roda vista de cima: o pneu comprido, os gomos e o cubo."""
    v.caixa(c[0], c[1], 2 * r, larg, COR["borracha"], larg * 0.3)
    for k in range(7):
        v.caixa(c[0] - r * 0.78 + k * r * 0.26, c[1], r * 0.07, larg * 1.04, COR["borracha2"], 0.0, contorno=False)
    v.caixa(c[0], c[1], r * 0.5, larg * 0.35, COR["metal"], 0.02)


def robo_cima(v, x, maos):
    """O nosso robô sentado, visto de cima: os braços até `maos` (x), os ombros e a cabeça com o visor na frente."""
    for s in (-1, 1):
        v.barra((x - 0.02, s * 0.2), (maos, s * 0.22), 0.09, COR["casco"], 0.02)
    v.caixa(x + 0.04, 0.0, 0.26, 0.5, COR["casco"], 0.06)
    v.circ((x, 0.0), 0.2, COR["casco"])
    v.caixa(x - 0.12, 0.0, 0.1, 0.26, "#16233b", 0.04)
    for s in (-1, 1):
        v.circ((x - 0.15, s * 0.07), 0.025, COR["azul"], brilho=True)


def escala(v, x, y):
    """Uma barra de 1 m deitada, para as vistas de cima."""
    v.linha((x, y), (x + 1.0, y), "#5d626c", 1.5)
    for k in range(3):
        v.linha((x + k * 0.5, y), (x + k * 0.5, y + (0.08 if k != 1 else 0.05)), "#5d626c", 1.5)
    X, Y = v.p(x + 1.0, y)
    v.f.texto(X + 8, Y + 5, "1 m", 13, "#7d828c")


def arco_lado(v, pts):
    v.traco(pts, COR["metal"], 7)
    v.traco(pts, COR["aco"], 3)


def t1(v, tipo):
    """T1 · O delta: uma roda na frente num garfo comprido, duas atrás; o robô vai aberto, com um arco nas costas."""
    if tipo == "lado":
        roda(v, (0.92, 0.42), 0.42, longe=True)
        v.poli([(-0.85, 0.95), (-0.55, 1.02), (0.55, 0.98), (1.2, 1.02), (1.25, 0.8), (1.05, 0.6), (-0.6, 0.6)],
               COR["casco"])
        v.poli([(-0.8, 0.8), (1.22, 0.84), (1.22, 0.9), (-0.82, 0.86)], COR["laranja"], contorno=False)
        v.barra((0.92, 0.42), (0.35, 0.62), 0.11, COR["escuro"], 0.02)  # o braço de trás
        v.barra((0.78, 0.5), (0.5, 0.95), 0.07, COR["laranja"], 0.01)  # a mola
        roda(v, (0.92, 0.42), 0.42)
        v.caixa(1.0, 1.14, 0.42, 0.3, COR["escuro"], 0.05)  # o motor, em cima das rodas de trás
        for k in range(3):
            v.caixa(0.86 + k * 0.14, 1.14, 0.05, 0.24, COR["metal"], 0.0, contorno=False)
        arco_lado(v, [(0.32, 0.98), (0.4, 1.86), (0.62, 1.88), (0.74, 0.98)])  # o arco atrás das costas
        robo_sentado(v, (0.1, 0.98), incl=8, maos=(-0.45, 1.26))
        roda(v, (-1.2, 0.36), 0.36)
        v.barra((-0.75, 1.02), (-1.2, 0.36), 0.09, COR["metal"], 0.02)  # o garfo
        v.barra((-0.72, 1.04), (-0.5, 1.3), 0.06, COR["escuro"], 0.0)  # o guidão
        v.luz(-0.88, 0.86, 0.05, 0.1)
        # a arma: uma metralhadora leve presa no bico, ao lado do garfo, que gira um pouco sozinha
        v.caixa(-0.74, 1.12, 0.24, 0.13, COR["escuro"], 0.03)
        metralhadora_leve(v, (-0.74, 1.14), (-1.5, 1.14))
        v.luz(-0.64, 1.14, 0.04, 0.06)
    else:
        for s in (-1, 1):
            v.barra((0.92, s * 0.6), (0.45, s * 0.25), 0.1, COR["escuro"], 0.02)
            roda_cima(v, (0.92, s * 0.72), 0.42, 0.3)
        roda_cima(v, (-1.2, 0.0), 0.36, 0.2)
        for s in (-1, 1):
            v.barra((-0.78, s * 0.15), (-1.2, s * 0.15), 0.05, COR["metal"], 0.0)  # as pernas do garfo
        v.poli([(-0.9, 0.14), (-0.5, 0.3), (0.5, 0.42), (1.25, 0.4), (1.25, -0.4), (0.5, -0.42), (-0.5, -0.3),
                (-0.9, -0.14)], COR["casco"])
        v.caixa(1.2, 0.0, 0.06, 0.78, COR["laranja"], 0.0, contorno=False)
        v.caixa(1.0, 0.0, 0.4, 0.5, COR["escuro"], 0.05)
        for k in range(3):
            v.caixa(1.0, -0.14 + k * 0.14, 0.34, 0.04, COR["metal"], 0.0, contorno=False)
        v.barra((-0.5, -0.3), (-0.5, 0.3), 0.05, COR["escuro"], 0.0)
        robo_cima(v, 0.1, -0.48)
        v.barra((0.62, -0.38), (0.62, 0.38), 0.07, COR["metal"], 0.02)  # o arco
        y = -0.22  # na bochecha do bico, ao lado do garfo
        v.caixa(-0.74, y, 0.24, 0.13, COR["escuro"], 0.03)
        metralhadora_leve(v, (-0.74, y), (-1.5, y))
        v.traco([(-1.5, y), (-2.05, y + 0.32)], COR["laranja"], 1.5, tracejado=True, opac=0.7)  # o giro de 30°
        v.traco([(-1.5, y), (-2.05, y - 0.32)], COR["laranja"], 1.5, tracejado=True, opac=0.7)


def t2(v, tipo):
    """T2 · A flecha: duas rodas na frente em braços longos, uma atrás; a gaiola e a torreta do W2."""
    if tipo == "lado":
        roda(v, (-1.0, 0.42), 0.42, longe=True)
        roda(v, (1.15, 0.45), 0.45)
        v.barra((1.15, 0.45), (0.5, 0.62), 0.12, COR["escuro"], 0.02)  # o braço da roda de trás
        v.barra((0.95, 0.55), (0.62, 0.98), 0.07, COR["laranja"], 0.01)
        v.poli([(-1.4, 0.74), (-1.2, 0.98), (-0.5, 0.95), (0.55, 0.95), (0.95, 1.0), (1.0, 0.78), (0.75, 0.55),
                (-1.05, 0.52)], COR["casco"])
        v.poli([(-1.35, 0.74), (0.98, 0.8), (0.97, 0.86), (-1.33, 0.8)], COR["laranja"], contorno=False)
        v.barra((-1.0, 0.42), (-0.45, 0.62), 0.11, COR["escuro"], 0.02)
        v.barra((-0.9, 0.5), (-0.55, 0.95), 0.07, COR["laranja"], 0.01)
        roda(v, (-1.0, 0.42), 0.42)
        v.luz(-1.35, 0.86, 0.05, 0.1)
        v.caixa(0.78, 1.14, 0.42, 0.3, COR["escuro"], 0.05)  # o motor, em cima da roda de trás
        for k in range(3):
            v.caixa(0.64 + k * 0.14, 1.14, 0.05, 0.24, COR["metal"], 0.0, contorno=False)
        robo_sentado(v, (-0.05, 0.98), incl=5, maos=(-0.5, 1.18))
        v.barra((-0.6, 1.15), (-0.5, 1.26), 0.05, COR["escuro"], 0.0)  # o volante
        arco_lado(v, [(-0.75, 0.95), (-0.45, 1.84), (0.35, 1.88), (0.6, 0.95)])
        v.caixa(-0.05, 1.98, 0.42, 0.2, COR["casco"], 0.05)  # a torreta
        v.caixa(-0.05, 2.1, 0.24, 0.06, COR["escuro"], 0.02)
        metralhadora_leve(v, (-0.25, 1.99), (-1.05, 1.99))
        v.luz(0.14, 1.98, 0.04, 0.08)
    else:
        roda_cima(v, (1.15, 0.0), 0.45, 0.34)
        v.barra((1.15, 0.24), (0.55, 0.3), 0.1, COR["escuro"], 0.02)
        for s in (-1, 1):
            v.barra((-1.0, s * 0.66), (-0.6, s * 0.35), 0.1, COR["escuro"], 0.02)
            roda_cima(v, (-1.0, s * 0.8), 0.42, 0.32)
        v.poli([(-1.4, 0.32), (-1.2, 0.5), (-0.5, 0.55), (0.5, 0.45), (0.95, 0.25), (0.95, -0.25), (0.5, -0.45),
                (-0.5, -0.55), (-1.2, -0.5), (-1.4, -0.32)], COR["casco"])
        v.caixa(-1.36, 0.0, 0.06, 0.56, COR["laranja"], 0.0, contorno=False)
        for s in (-1, 1):
            v.luz(-1.36, s * 0.24, 0.04, 0.1)
        v.caixa(0.78, 0.0, 0.4, 0.42, COR["escuro"], 0.05)
        for k in range(3):
            v.caixa(0.78, -0.12 + k * 0.12, 0.34, 0.04, COR["metal"], 0.0, contorno=False)
        v.barra((-0.55, -0.18), (-0.55, 0.18), 0.05, COR["escuro"], 0.0)
        robo_cima(v, -0.05, -0.52)
        q = [(-0.45, 0.48), (0.35, 0.48), (0.35, -0.48), (-0.45, -0.48)]
        v.traco(q, COR["metal"], 7, fechado=True)
        v.traco(q, COR["aco"], 3, fechado=True)
        v.circ((-0.05, 0.0), 0.21, COR["casco"])  # a torreta, por cima da cabeça
        v.circ((-0.05, 0.0), 0.11, COR["escuro"])
        metralhadora_leve(v, (-0.25, 0.0), (-1.05, 0.0))


def roda_frente_incl(v, cx, r, larg, ang):
    """Uma roda de frente, deitada `ang` graus em volta de onde toca o chão; devolve o giro em volta desse ponto."""
    a = math.radians(ang)

    def rp(dx, dy):
        return (cx + dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a))
    c = rp(0.0, r)
    v.caixa(c[0], c[1], larg, r * 2, COR["borracha"], larg * 0.3, ang)
    for k in range(5):
        q = rp(0.0, r * (0.35 + k * 0.33))
        v.caixa(q[0], q[1], larg * 1.06, r * 0.1, COR["borracha2"], 0.0, ang, contorno=False)
    v.caixa(c[0], c[1], larg * 0.3, r * 0.5, COR["metal"], 0.02, ang)
    return rp


def t3(v, tipo):
    """T3 · O inclinável: duas rodas na frente que deitam na curva, como uma moto, e uma atrás; uma concha com
    para-brisa e a metralhadora baixa no bico, entre as rodas da frente."""
    if tipo == "lado":
        roda(v, (-1.0, 0.38), 0.38, longe=True)
        roda(v, (1.1, 0.42), 0.42)
        v.barra((1.1, 0.42), (0.5, 0.6), 0.12, COR["escuro"], 0.02)
        robo_sentado(v, (0.05, 0.85), incl=12, maos=(-0.42, 1.12))
        v.poli([(-1.42, 0.62), (-1.3, 0.88), (-0.9, 1.08), (-0.45, 1.2), (0.35, 1.18), (0.75, 1.24), (1.12, 1.12),
                (1.15, 0.86), (0.7, 0.56), (-0.6, 0.48), (-1.2, 0.5)], COR["casco"])  # a concha
        v.poli([(-0.62, 1.16), (-0.36, 1.56), (-0.24, 1.55), (-0.38, 1.19)], "#2a3b55")  # o para-brisa
        v.poli([(-1.36, 0.74), (1.14, 0.94), (1.14, 1.0), (-1.33, 0.8)], COR["laranja"], contorno=False)
        v.caixa(0.86, 0.8, 0.34, 0.2, COR["escuro"], 0.04)
        for k in range(3):
            v.caixa(0.76 + k * 0.1, 0.8, 0.04, 0.16, COR["metal"], 0.0, contorno=False)
        # a arma: uma metralhadora leve baixa no bico, no meio, entre as rodas da frente
        v.caixa(-1.3, 0.6, 0.3, 0.16, COR["escuro"], 0.03)
        metralhadora_leve(v, (-1.3, 0.6), (-1.85, 0.6))
        roda(v, (-1.0, 0.38), 0.38)
        v.barra((-1.0, 0.38), (-0.96, 0.92), 0.07, COR["metal"], 0.02)  # a manga da roda
        v.barra((-1.0, 0.44), (-0.6, 0.52), 0.07, COR["escuro"], 0.01)  # os dois braços que deitam juntos
        v.barra((-0.97, 0.86), (-0.6, 0.92), 0.07, COR["escuro"], 0.01)
        v.junta((-0.6, 0.52), 0.045)
        v.junta((-0.6, 0.92), 0.045)
        v.luz(-1.36, 0.84, 0.05, 0.1)
    else:
        ang = -18.0
        a = math.radians(ang)

        def rb(dx, dy):
            return (dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a))
        q = rb(0.0, 0.42)
        v.caixa(q[0], q[1], 0.3, 0.84, COR["borracha2"], 0.09, ang)  # a roda de trás, atrás do corpo
        giros = {}
        for s in (-1, 1):
            giros[s] = roda_frente_incl(v, s * 0.62, 0.38, 0.26, ang)
        for h in (0.38, 0.86):  # os braços ficam paralelos ao chão; as rodas e o corpo deitam
            v.barra(giros[-1](0.0, h), giros[1](0.0, h), 0.07, COR["escuro"], 0.01)
        for s in (-1, 1):
            v.barra(giros[s](0.0, 0.68), giros[s](0.0, 0.98), 0.07, COR["metal"], 0.02)
            v.junta(giros[s](0.0, 0.86), 0.045)
        c = rb(0.0, 1.5)
        v.circ(c, 0.21, COR["casco"])  # o robô
        c2 = rb(0.0, 1.49)
        v.caixa(c2[0], c2[1], 0.3, 0.17, "#16233b", 0.06, ang)
        for s in (-1, 1):
            v.circ(rb(s * 0.07, 1.49), 0.03, COR["azul"], brilho=True)
        q = rb(0.0, 0.82)
        v.caixa(q[0], q[1], 0.86, 0.72, COR["casco"], 0.14, ang)  # a concha
        q = rb(0.0, 1.3)
        v.caixa(q[0], q[1], 0.6, 0.28, "#2a3b55", 0.08, ang)  # o para-brisa
        q = rb(0.0, 0.76)
        v.caixa(q[0], q[1], 0.86, 0.06, COR["laranja"], 0.0, ang, contorno=False)
        for s in (-1, 1):
            q = rb(s * 0.28, 0.95)
            v.luz(q[0], q[1], 0.14, 0.07, ang)
        q = rb(0.0, 0.58)
        v.caixa(q[0], q[1], 0.22, 0.16, COR["escuro"], 0.03, ang)
        v.circ(q, 0.065, COR["escuro"])  # a boca da metralhadora
        v.circ(q, 0.032, COR["metal"])


TRES_RODAS = [
    ("T1 · O delta", "uma roda na frente, duas atrás; o robô vai aberto", t1, [
        "Uma roda na frente vira curto; as duas de trás dão o apoio e a tração.",
        "O mais leve dos três: o robô senta aberto, só com um arco nas costas.",
        "Arma: uma metralhadora leve presa no bico, ao lado do garfo.",
        "Ela gira sozinha uns 30° para cada lado; para o resto, vira o triciclo.",
    ]),
    ("T2 · A flecha", "duas rodas na frente, uma atrás; a gaiola do W2", t2, [
        "As duas rodas da frente seguram a curva rápida sem tombar.",
        "O robô senta na gaiola, como no W2; o motor vai em cima da roda de trás.",
        "Arma: uma metralhadora leve numa torreta no teto da gaiola.",
        "A torreta gira a volta toda, sozinha, para a mira enquanto o robô dirige.",
    ]),
    ("T3 · O inclinável", "duas rodas na frente que deitam na curva, uma atrás", t3, [
        "As rodas da frente e o corpo deitam na curva, como uma moto, sem tombar.",
        "O robô senta mais baixo, numa concha com para-brisa: o mais protegido.",
        "Arma: uma metralhadora leve baixa no bico, entre as rodas da frente.",
        "Ela gira sozinha num arco de 120° à frente; para trás não atira.",
    ]),
]


def folha_tres_rodas():
    f = Folha(1920, 1090)
    f.texto(40, 52, "Um buggy de três rodas com metralhadora leve · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "O buggy da §63 com uma roda a menos. A pintura é a do andador; o robô de 1,2 m e a régua dão a "
            "escala.", 17, "#a9adb6")
    S = 118
    for i, (nome, frase, desenho, linhas) in enumerate(TRES_RODAS):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1070" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 330
        Vista(f, x0 + 30, 470, S).regua(0, 2.5)
        v = Vista(f, meio, 470, S)
        v.chao(-1.6, 1.6, "de lado")
        desenho(v, "lado")
        Vista(f, x0 + 590, 470, S).robo(0)
        if desenho is t3:
            Vista(f, x0 + 30, 860, S).regua(0, 2.0)
            v = Vista(f, meio, 860, S)
            v.chao(-1.3, 1.3, "de frente, deitado numa curva")
            desenho(v, "frente")
        else:
            v = Vista(f, meio, 750, S)
            desenho(v, "cima")
            escala(v, -1.6, -1.05)
            f.texto(meio, 890, "de cima", 15, "#9a9ea8", ancora="middle")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 945 + k * 28, "• " + t, 16)
    f.texto(40, 1072, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. A velocidade, a vida e o dano da "
            "metralhadora ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o buggy de seis rodas: três caminhos (doc §65)

class VistaGirada(Vista):
    """Uma vista que gira tudo `ang` graus em volta de `centro` e depois desloca: para uma metade que dobra ou um
    corpo que inclina."""

    def __init__(self, folha, ox, oy, S, centro=(0.0, 0.0), ang=0.0, desloc=(0.0, 0.0)):
        super().__init__(folha, ox, oy, S)
        self.c, self.a, self.d = centro, math.radians(ang), desloc

    def p(self, x, y):
        q = _gira((x, y), self.c, self.a)
        return Vista.p(self, q[0] + self.d[0], q[1] + self.d[1])


def _gira(q, c, a):
    dx, dy = q[0] - c[0], q[1] - c[1]
    return (c[0] + dx * math.cos(a) - dy * math.sin(a), c[1] + dx * math.sin(a) + dy * math.cos(a))


def gaiola_cima(v, q):
    v.traco(q, COR["metal"], 7, fechado=True)
    v.traco(q, COR["aco"], 3, fechado=True)


def s1(v, tipo):
    """S1 · O seis por seis: três eixos iguais, cada roda no seu braço, e a gaiola com a torreta do W2."""
    xs, r = (-1.12, 0.0, 1.12), 0.38
    if tipo == "lado":
        for x in xs:
            roda(v, (x, r), r, longe=True)
        v.poli([(-1.55, 0.72), (-1.35, 0.96), (-0.5, 0.94), (0.6, 0.94), (1.4, 0.98), (1.55, 0.76), (1.3, 0.5),
                (-1.3, 0.5)], COR["casco"])
        v.poli([(-1.5, 0.74), (1.52, 0.8), (1.51, 0.86), (-1.48, 0.8)], COR["laranja"], contorno=False)
        for x in xs:
            v.barra((x, r), (x + 0.42, 0.6), 0.1, COR["escuro"], 0.02)  # o braço, para trás
            v.barra((x + 0.12, 0.46), (x + 0.3, 0.92), 0.06, COR["laranja"], 0.01)  # a mola
            roda(v, (x, r), r)
        v.luz(-1.5, 0.86, 0.05, 0.1)
        v.caixa(1.12, 1.12, 0.45, 0.3, COR["escuro"], 0.05)  # o motor
        for k in range(3):
            v.caixa(0.98 + k * 0.14, 1.12, 0.05, 0.24, COR["metal"], 0.0, contorno=False)
        robo_sentado(v, (-0.2, 0.98), incl=5, maos=(-0.65, 1.18))
        v.barra((-0.75, 1.15), (-0.65, 1.26), 0.05, COR["escuro"], 0.0)  # o volante
        arco_lado(v, [(-0.9, 0.94), (-0.6, 1.84), (0.25, 1.88), (0.5, 0.94)])
        v.caixa(-0.2, 1.98, 0.42, 0.2, COR["casco"], 0.05)  # a torreta
        v.caixa(-0.2, 2.1, 0.24, 0.06, COR["escuro"], 0.02)
        metralhadora_leve(v, (-0.4, 1.99), (-1.2, 1.99))
        v.luz(-0.01, 1.98, 0.04, 0.08)
    else:
        for x in xs:
            for sd in (-1, 1):
                v.barra((x, sd * 0.66), (x + 0.3, sd * 0.42), 0.1, COR["escuro"], 0.02)
                roda_cima(v, (x, sd * 0.78), r, 0.3)
        v.poli([(-1.55, 0.3), (-1.35, 0.5), (1.35, 0.5), (1.55, 0.3), (1.55, -0.3), (1.35, -0.5), (-1.35, -0.5),
                (-1.55, -0.3)], COR["casco"])
        v.caixa(-1.5, 0.0, 0.06, 0.56, COR["laranja"], 0.0, contorno=False)
        for sd in (-1, 1):
            v.luz(-1.5, sd * 0.24, 0.04, 0.1)
        v.caixa(1.12, 0.0, 0.42, 0.5, COR["escuro"], 0.05)
        for k in range(3):
            v.caixa(1.12, -0.14 + k * 0.14, 0.36, 0.04, COR["metal"], 0.0, contorno=False)
        v.barra((-0.7, -0.18), (-0.7, 0.18), 0.05, COR["escuro"], 0.0)
        robo_cima(v, -0.2, -0.68)
        gaiola_cima(v, [(-0.6, 0.48), (0.25, 0.48), (0.25, -0.48), (-0.6, -0.48)])
        v.circ((-0.2, 0.0), 0.21, COR["casco"])  # a torreta, por cima da cabeça
        v.circ((-0.2, 0.0), 0.11, COR["escuro"])
        metralhadora_leve(v, (-0.4, 0.0), (-1.2, 0.0))


DOBRA = -24.0  # graus: o articulado, de cima, numa curva


def s2(v, tipo):
    """S2 · O articulado: a metade da frente (a cabine, duas rodas) e a de trás (o motor e um bagageiro, quatro
    rodas num balancim) presas por uma junta que dobra para virar; a metralhadora no bico da frente."""
    if tipo == "lado":
        for x in (-1.1, 0.55, 1.3):
            roda(v, (x, 0.4), 0.4, longe=True)
        # a metade de trás
        v.poli([(-0.08, 0.58), (-0.08, 1.0), (1.6, 1.0), (1.68, 0.8), (1.55, 0.55), (0.0, 0.55)], COR["casco"])
        v.poli([(-0.06, 0.74), (1.66, 0.8), (1.65, 0.86), (-0.06, 0.8)], COR["laranja"], contorno=False)
        v.caixa(0.25, 1.17, 0.45, 0.32, COR["escuro"], 0.05)  # o motor
        for k in range(3):
            v.caixa(0.11 + k * 0.14, 1.17, 0.05, 0.26, COR["metal"], 0.0, contorno=False)
        v.caixa(1.07, 1.16, 0.62, 0.3, COR["casco2"], 0.03)  # o bagageiro
        arco_lado(v, [(0.62, 1.0), (0.62, 1.4), (1.55, 1.4), (1.55, 1.0)])
        v.barra((0.55, 0.4), (1.3, 0.4), 0.12, COR["escuro"], 0.02)  # o balancim das quatro rodas de trás
        v.barra((0.92, 0.42), (0.92, 0.6), 0.08, COR["escuro"], 0.01)
        for x in (0.55, 1.3):
            roda(v, (x, 0.4), 0.4)
        v.junta((0.92, 0.42), 0.06)
        v.luz(1.64, 0.9, 0.04, 0.08, c="#ff5a3c")
        # a junta que dobra
        v.caixa(-0.22, 0.7, 0.3, 0.24, COR["escuro"], 0.04)
        v.barra((-0.22, 0.5), (-0.22, 0.92), 0.07, COR["metal"], 0.02)
        v.junta((-0.22, 0.7), 0.06)
        # a metade da frente: a cabine
        v.poli([(-1.58, 0.72), (-1.4, 0.98), (-0.42, 0.98), (-0.34, 0.56), (-1.32, 0.52)], COR["casco"])
        v.poli([(-1.54, 0.74), (-0.36, 0.76), (-0.36, 0.82), (-1.52, 0.8)], COR["laranja"], contorno=False)
        robo_sentado(v, (-0.72, 0.98), incl=5, maos=(-1.15, 1.18))
        v.barra((-1.25, 1.15), (-1.15, 1.26), 0.05, COR["escuro"], 0.0)
        arco_lado(v, [(-1.3, 0.98), (-1.05, 1.82), (-0.5, 1.84), (-0.38, 0.98)])
        v.barra((-1.1, 0.4), (-0.7, 0.6), 0.11, COR["escuro"], 0.02)
        v.barra((-1.0, 0.5), (-0.75, 0.95), 0.07, COR["laranja"], 0.01)
        roda(v, (-1.1, 0.4), 0.4)
        v.luz(-1.55, 0.86, 0.05, 0.1)
        # a arma: uma metralhadora leve no bico da cabine
        v.caixa(-1.42, 1.04, 0.24, 0.13, COR["escuro"], 0.03)
        metralhadora_leve(v, (-1.42, 1.06), (-2.05, 1.06))
        v.luz(-1.31, 1.06, 0.04, 0.06)
    else:
        for x in (0.55, 1.3):
            for sd in (-1, 1):
                roda_cima(v, (x, sd * 0.72), 0.4, 0.3)
        for sd in (-1, 1):
            v.barra((0.55, sd * 0.56), (1.3, sd * 0.56), 0.08, COR["escuro"], 0.02)
        v.poli([(-0.08, 0.48), (1.6, 0.48), (1.68, 0.3), (1.68, -0.3), (1.6, -0.48), (-0.08, -0.48)], COR["casco"])
        v.caixa(0.25, 0.0, 0.45, 0.5, COR["escuro"], 0.05)
        for k in range(3):
            v.caixa(0.25, -0.14 + k * 0.14, 0.39, 0.04, COR["metal"], 0.0, contorno=False)
        v.caixa(1.07, 0.0, 0.62, 0.5, COR["casco2"], 0.03)
        gaiola_cima(v, [(0.62, 0.42), (1.55, 0.42), (1.55, -0.42), (0.62, -0.42)])
        v.caixa(-0.22, 0.0, 0.32, 0.26, COR["escuro"], 0.04)
        v.junta((-0.22, 0.0), 0.07)
        g = VistaGirada(v.f, v.ox, v.oy, v.S, (-0.22, 0.0), DOBRA)
        for sd in (-1, 1):
            g.barra((-1.1, sd * 0.6), (-0.75, sd * 0.36), 0.1, COR["escuro"], 0.02)
            roda_cima(g, (-1.1, sd * 0.72), 0.4, 0.3)
        g.poli([(-1.58, 0.3), (-1.42, 0.48), (-0.42, 0.5), (-0.34, 0.32), (-0.34, -0.32), (-0.42, -0.5),
                (-1.42, -0.48), (-1.58, -0.3)], COR["casco"])
        g.caixa(-1.54, 0.0, 0.06, 0.5, COR["laranja"], 0.0, contorno=False)
        g.barra((-1.2, -0.18), (-1.2, 0.18), 0.05, COR["escuro"], 0.0)
        robo_cima(g, -0.72, -1.18)
        gaiola_cima(g, [(-1.05, 0.46), (-0.5, 0.46), (-0.5, -0.46), (-1.05, -0.46)])
        g.caixa(-1.42, 0.0, 0.24, 0.13, COR["escuro"], 0.03)
        metralhadora_leve(g, (-1.42, 0.0), (-2.05, 0.0))
        g.traco([(-2.05, 0.0), (-2.45, 0.4)], COR["laranja"], 1.5, tracejado=True, opac=0.7)  # o giro de 45°
        g.traco([(-2.05, 0.0), (-2.45, -0.4)], COR["laranja"], 1.5, tracejado=True, opac=0.7)


# o jipe-sonda: o balancim de cada lado (a junta no corpo B, o joelho K, a roda de trás R) e, na ponta da frente
# dele (P), o balancim pequeno das rodas do meio (M) e da frente (F)
JIPE = {"R": (1.1, 0.32), "B": (0.3, 0.85), "K": (1.0, 0.85), "P": (-0.6, 0.66), "KF": (-1.1, 0.66),
        "F": (-1.15, 0.32), "KM": (-0.15, 0.66), "M": (-0.1, 0.32)}
JIPE_R = 0.32
PEDRA = [(-1.62, 0.0), (-1.56, 0.28), (-1.38, 0.4), (-1.0, 0.43), (-0.84, 0.3), (-0.76, 0.0)]


def jipe_pose(sobe):
    """As juntas do jipe: no chão plano, ou com a roda da frente em cima da pedra (o cubo a 0,74 m) e as outras no
    chão. O balancim grande gira em volta da roda de trás; o pequeno, em volta da sua junta."""
    if not sobe:
        return dict(JIPE), 0.0
    melhor = None
    R, P0, M0, F0 = JIPE["R"], JIPE["P"], JIPE["M"], JIPE["F"]
    for i in range(-160, 161):
        phi = math.radians(i * 0.25)
        P = _gira(P0, R, phi)
        for k in range(-160, 161):
            th = math.radians(k * 0.25)
            M = _gira(M0, P0, th)
            F = _gira(F0, P0, th)
            erro = (M[1] - P0[1] + P[1] - JIPE_R) ** 2 + (F[1] - P0[1] + P[1] - 0.74) ** 2
            if melhor is None or erro < melhor[0]:
                melhor = (erro, phi, th)
    _, phi, th = melhor
    P = _gira(P0, R, phi)
    pose = {"R": R, "P": P}
    for n in ("B", "K"):
        pose[n] = _gira(JIPE[n], R, phi)
    for n in ("KF", "F", "KM", "M"):
        q = _gira(JIPE[n], P0, th)
        pose[n] = (q[0] - P0[0] + P[0], q[1] - P0[1] + P[1])
    return pose, phi


def jipe_patas(v, q, longe=False):
    off = (0.06, 0.04) if longe else (0.0, 0.0)
    q = {n: (x + off[0], y + off[1]) for n, (x, y) in q.items()}
    for a, b, larg, c in (("B", "P", 0.1, "casco"), ("B", "K", 0.1, "casco"), ("K", "R", 0.09, "metal"),
                          ("P", "KF", 0.08, "casco"), ("KF", "F", 0.08, "metal"), ("P", "KM", 0.08, "casco"),
                          ("KM", "M", 0.08, "metal")):
        v.barra(q[a], q[b], larg, cor(c, longe), 0.02)
    for n in ("F", "M", "R"):
        roda(v, q[n], JIPE_R, longe)
    for n in ("B", "K", "P", "KF", "KM"):
        v.junta(q[n], 0.07 if n in ("B", "P") else 0.05, longe)


def jipe_corpo(v):
    """O corpo do jipe, no lugar dele parado: a prancha, o robô sentado, o motor e o mastro com a arma na frente."""
    v.poli([(-0.95, 0.95), (-0.85, 1.15), (0.9, 1.15), (1.0, 0.95), (0.9, 0.8), (-0.85, 0.8)], COR["casco"])
    v.poli([(-0.92, 0.96), (0.98, 0.98), (0.97, 1.04), (-0.9, 1.02)], COR["laranja"], contorno=False)
    v.luz(-0.92, 1.06, 0.05, 0.08)
    v.caixa(0.7, 1.32, 0.4, 0.3, COR["escuro"], 0.05)  # o motor e a bateria
    for k in range(3):
        v.caixa(0.58 + k * 0.12, 1.32, 0.04, 0.24, COR["metal"], 0.0, contorno=False)
    v.linha((0.82, 1.47), (0.95, 1.85), COR["aco"], 2.5)  # a antena
    v.circ((0.95, 1.85), 0.03, COR["laranja"], contorno=False)
    robo_sentado(v, (0.15, 1.17), incl=5, maos=(-0.32, 1.4))
    v.barra((-0.38, 1.15), (-0.32, 1.4), 0.05, COR["escuro"], 0.0)  # o manche
    # a arma: uma metralhadora leve num mastro na frente do robô, que sobe para atirar por cima das pedras
    v.barra((-0.62, 1.15), (-0.62, 1.55), 0.08, COR["metal"], 0.02)
    v.caixa(-0.62, 1.62, 0.3, 0.16, COR["casco"], 0.04)
    metralhadora_leve(v, (-0.78, 1.63), (-1.5, 1.63))
    v.luz(-0.48, 1.62, 0.04, 0.07)
    v.traco([(-0.62, 1.72), (-0.62, 2.02)], COR["laranja"], 1.5, tracejado=True, opac=0.7)  # o mastro sobe


def s3(v, tipo):
    """S3 · O jipe-sonda: seis rodas em balancins, cada uma sobe e desce sozinha; o corpo fica quase reto."""
    sobe = tipo == "pedra"
    if sobe:
        v.poli(PEDRA, "#5b544c")
    pose, phi = jipe_pose(sobe)
    jipe_patas(v, pose, longe=True)
    B0, B = JIPE["B"], pose["B"]
    g = VistaGirada(v.f, v.ox, v.oy, v.S, B0, math.degrees(phi) / 2.0, (B[0] - B0[0], B[1] - B0[1]))
    jipe_corpo(g)
    jipe_patas(v, pose)


SEIS_RODAS = [
    ("S1 · O seis por seis", "três eixos iguais e a gaiola do W2", s1, "cima", [
        "Três eixos: sempre há rodas no chão, mesmo numa vala ou num degrau.",
        "Vira derrapando, como um tanque, e pode girar no lugar.",
        "Arma: uma metralhadora leve numa torreta no teto da gaiola.",
        "A torreta gira a volta toda, sozinha, enquanto o robô dirige.",
    ]),
    ("S2 · O articulado", "duas metades que dobram no meio para virar", s2, "cima", [
        "Dobra no meio para virar, e a metade de trás segue a trilha da frente.",
        "Na frente, o robô na cabine; atrás, o motor e um bagageiro.",
        "Arma: uma metralhadora leve no bico da cabine.",
        "Aponta para onde a frente dobra e gira sozinha uns 45° para cada lado.",
    ]),
    ("S3 · O jipe-sonda", "seis rodas em balancins, que sobem nas pedras", s3, "pedra", [
        "Cada roda sobe e desce sozinha; o corpo fica quase reto na pedra.",
        "Não é o mais rápido, mas passa onde os outros param.",
        "Arma: uma metralhadora leve num mastro, na frente do robô.",
        "O mastro sobe para atirar por cima das pedras e gira a volta toda.",
    ]),
]


def folha_seis_rodas():
    f = Folha(1920, 1090)
    f.texto(40, 52, "Um buggy de seis rodas com metralhadora leve · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Depois do de três rodas (§64), agora com seis. A pintura é a do andador; o robô de 1,2 m e a "
            "régua dão a escala.", 17, "#a9adb6")
    S = 118
    for i, (nome, frase, desenho, segunda, linhas) in enumerate(SEIS_RODAS):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1070" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 330
        Vista(f, x0 + 30, 470, S).regua(0, 2.5)
        v = Vista(f, meio, 470, S)
        v.chao(-1.6, 1.6, "de lado")
        desenho(v, "lado")
        Vista(f, x0 + 590, 470, S).robo(0)
        if segunda == "pedra":
            Vista(f, x0 + 30, 860, S).regua(0, 2.0)
            v = Vista(f, meio, 860, S)
            v.chao(-1.6, 1.6, "de lado, subindo numa pedra")
            desenho(v, "pedra")
        else:
            v = Vista(f, meio, 750, S)
            desenho(v, "cima")
            escala(v, 0.55 if desenho is s2 else -1.6, 1.08)
            f.texto(meio, 890, "de cima, dobrado numa curva" if desenho is s2 else "de cima", 15, "#9a9ea8",
                    ancora="middle")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 945 + k * 28, "• " + t, 16)
    f.texto(40, 1072, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. A velocidade, a vida e o dano da "
            "metralhadora ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o caça: três caminhos (doc §78)
# De lado: a frente à esquerda (-x), pairando a uns 0,6 m do chão. De cima: a frente à esquerda, y para o lado.

def sopro(v, x, y0, y1, larg):
    """O ar (ou o fogo) que desce de um duto ou de um bocal: traços tracejados claros."""
    for k in range(3):
        dx = (k - 1) * larg * 0.32
        v.traco([(x + dx, y0), (x + dx * 1.3, y1)], "#9fb6c8", 2, tracejado=True, opac=0.55)


def duto_lado(v, c, w, h, ang=0.0, longe=False):
    """Um rotor em duto visto de lado (o anel de perfil): a carenagem, a faixa laranja e o eixo."""
    v.caixa(c[0], c[1], w, h, cor("casco", longe), 0.08, ang)
    v.caixa(c[0], c[1], w * 0.92, h * 0.28, cor("escuro", longe), 0.02, ang)
    v.caixa(c[0], c[1] + h * 0.36, w * 0.9, h * 0.1, cor("laranja", longe), 0.0, ang, contorno=False)


def duto_cima(v, c, r):
    """Um rotor em duto visto de cima: o anel, as pás e o cubo laranja."""
    v.circ(c, r, COR["casco"])
    v.circ(c, r * 0.84, COR["escuro2"])
    for k in range(5):
        a = k * math.tau / 5 + 0.4
        v.barra(c, (c[0] + math.cos(a) * r * 0.8, c[1] + math.sin(a) * r * 0.8), r * 0.16, COR["metal"], 0.01)
    v.circ(c, r * 0.2, COR["laranja"])
    for k in range(4):
        a = k * math.tau / 4
        v.barra((c[0] + math.cos(a) * r * 0.84, c[1] + math.sin(a) * r * 0.84),
                (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r), 0.05, COR["escuro"], 0.0, contorno=False)


def missil_lado(v, x, y, comp=0.8, larg=0.13):
    """Um míssil deitado, a ponta para a frente (-x)."""
    v.caixa(x, y, comp, larg, COR["aco"], larg * 0.4)
    v.poli([(x - comp / 2, y + larg / 2), (x - comp / 2 - 0.16, y), (x - comp / 2, y - larg / 2)], COR["laranja"])
    v.poli([(x + comp / 2 - 0.16, y + larg / 2), (x + comp / 2, y + larg / 2 + 0.07), (x + comp / 2, y - larg / 2),
            (x + comp / 2 - 0.16, y - larg / 2)], COR["escuro"])


def visor(v, pts):
    """O visor estreito da cabine, com a luz azul dentro."""
    v.poli(pts, "#16233b")
    a, b = pts[0], pts[1]
    v.linha(_lerp(a, b, 0.2), _lerp(a, b, 0.8), COR["azul"], 2.5, brilho=True)


def perna_pouso(v, de, pe):
    v.barra(de, pe, 0.1, COR["escuro"], 0.02)
    v.junta(_lerp(de, pe, 0.45), 0.05)
    v.caixa(pe[0], pe[1] + 0.03, 0.3, 0.07, COR["escuro"], 0.02)


def c1(v, tipo):
    """C1 · Gavião: a fuselagem curta, as asas curtas e um rotor em duto na ponta de cada uma, que bascula (em pé
    para pairar, deitado para cruzar); o canhão duplo no queixo e os casulos de mísseis sob as asas."""
    if tipo == "lado":
        duto_lado(v, (0.35, 2.12), 1.65, 0.44, longe=True)
        sopro(v, 0.35, 1.85, 0.25, 1.4)
        perna_pouso(v, (-1.0, 1.32), (-1.08, 0.62))
        perna_pouso(v, (1.15, 1.36), (1.25, 0.62))
        v.poli([(-2.1, 1.58), (-1.75, 2.06), (-0.95, 2.32), (0.6, 2.36), (1.45, 2.22), (1.95, 1.98), (1.85, 1.58),
                (0.95, 1.3), (-1.3, 1.26)], COR["casco"])
        v.poli([(-2.0, 1.62), (1.86, 1.68), (1.86, 1.76), (-1.93, 1.71)], COR["laranja"], contorno=False)
        for x in (-0.6, 0.15, 0.95):
            v.linha((x, 1.3), (x + 0.08, 2.33), COR["casco2"], 1.5)
        visor(v, [(-1.72, 2.02), (-0.98, 2.28), (-0.82, 2.14), (-1.58, 1.9)])
        v.poli([(1.3, 2.22), (1.7, 2.82), (2.0, 2.82), (1.92, 2.1)], COR["casco"])
        v.caixa(1.86, 2.72, 0.24, 0.06, COR["laranja"], 0.0, contorno=False)
        v.caixa(0.35, 1.98, 0.95, 0.16, COR["escuro"], 0.03)  # a asa, de perfil
        v.caixa(0.35, 1.5, 1.0, 0.24, COR["casco"], 0.05)  # o casulo de mísseis
        for k in range(2):
            v.circ((-0.18, 1.45 + k * 0.1), 0.045, COR["laranja"], contorno=False)
        v.circ((-1.3, 1.22), 0.2, COR["escuro"])
        for dy in (0.05, -0.05):
            metralhadora_lado(v, (-1.32, 1.2 + dy), (-2.35, 1.08 + dy), 0.1)
        duto_lado(v, (0.35, 2.12), 1.65, 0.44)
        v.junta((0.35, 2.12), 0.08)
        v.luz(-2.02, 1.7, 0.04, 0.1)
        v.luz(1.9, 1.9, 0.04, 0.08, c=COR["fogo"])
    else:
        for sd in (-1, 1):
            v.caixa(0.35, sd * 1.15, 0.85, 1.6, COR["casco"], 0.06)  # a asa curta
            v.caixa(0.0, sd * 1.15, 0.08, 1.5, COR["laranja"], 0.0, contorno=False)
            v.caixa(-0.25, sd * 1.15, 0.5, 0.22, COR["aco"], 0.05)  # a ponta do casulo, à frente da asa
            v.poli([(-0.5, sd * 1.15 + 0.11), (-0.62, sd * 1.15), (-0.5, sd * 1.15 - 0.11)], COR["laranja"])
            duto_cima(v, (0.35, sd * 2.3), 0.74)
        v.poli([(-2.1, 0.0), (-1.75, 0.42), (-0.5, 0.52), (1.3, 0.42), (1.95, 0.2), (1.95, -0.2), (1.3, -0.42),
                (-0.5, -0.52), (-1.75, -0.42)], COR["casco"])
        v.caixa(1.75, 0.0, 0.42, 1.6, COR["casco"], 0.05)  # o leme de profundidade
        v.caixa(1.75, 0.0, 0.32, 0.1, COR["escuro"], 0.0)
        v.caixa(-1.3, 0.0, 0.62, 0.2, "#16233b", 0.04)
        v.linha((-1.5, 0.0), (-1.1, 0.0), COR["azul"], 2.5, brilho=True)
        v.circ((-1.55, 0.0), 0.18, COR["escuro"])
        for sd in (-1, 1):
            metralhadora_lado(v, (-1.6, sd * 0.06), (-2.45, sd * 0.06), 0.09)
        v.caixa(0.6, 0.0, 0.9, 0.42, COR["escuro"], 0.04)  # a rampa de trás, fechada
        v.caixa(0.6, 0.0, 0.8, 0.06, COR["laranja"], 0.0, contorno=False)


def c2(v, tipo):
    """C2 · Vigia: o casco redondo no meio, quatro braços em X com um duto em cada ponta; a torre de cima gira
    360° com o canhão antiaéreo, e os mísseis vão nos trilhos de baixo."""
    if tipo == "lado":
        for x in (-1.55, 1.55):
            duto_lado(v, (x, 2.05), 1.15, 0.38, ang=-8, longe=True)
            perna_pouso(v, (x, 1.86), (x - 0.05, 0.62))
        for x in (-1.55, 1.55):
            sopro(v, x, 1.8, 0.3, 1.0)
            v.barra((x * 0.35, 1.75), (x, 2.0), 0.16, COR["escuro"], 0.03)
        v.poli([(-1.15, 1.32), (-1.25, 1.78), (-0.85, 2.15), (0.8, 2.15), (1.22, 1.82), (1.12, 1.32), (0.6, 1.1),
                (-0.65, 1.1)], COR["casco"])
        v.poli([(-1.18, 1.5), (1.14, 1.5), (1.15, 1.58), (-1.2, 1.58)], COR["laranja"], contorno=False)
        visor(v, [(-1.22, 1.86), (-0.98, 2.08), (-0.9, 1.98), (-1.12, 1.76)])
        v.caixa(0.0, 1.04, 1.55, 0.16, COR["escuro"], 0.03)  # o trilho dos mísseis
        missil_lado(v, -0.05, 0.92, 0.9, 0.13)
        v.caixa(0.0, 2.27, 0.95, 0.3, COR["casco"], 0.08)  # a torre
        v.caixa(0.0, 2.4, 0.6, 0.07, COR["escuro"], 0.02)
        for dy in (0.06, -0.06):
            metralhadora_lado(v, (-0.35, 2.28 + dy), (-1.45, 2.62 + dy), 0.11)
        v.luz(0.3, 2.3, 0.05, 0.08)
        for x in (-1.55, 1.55):
            duto_lado(v, (x, 2.05), 1.15, 0.38, ang=-8)
            v.junta((x, 2.05), 0.07)
        v.luz(-1.2, 1.32, 0.04, 0.1)
    else:
        for sx in (-1, 1):
            for sy in (-1, 1):
                v.barra((sx * 0.4, sy * 0.4), (sx * 1.55, sy * 1.55), 0.24, COR["escuro"], 0.04)
                v.barra((sx * 0.5, sy * 0.5), (sx * 1.2, sy * 1.2), 0.07, COR["laranja"], 0.0, contorno=False)
        for sy in (-1, 1):
            v.caixa(0.0, sy * 0.78, 1.4, 0.16, COR["escuro"], 0.03)  # os trilhos, saindo dos lados
            v.caixa(-0.05, sy * 0.86, 0.9, 0.12, COR["aco"], 0.05)
            v.poli([(-0.5, sy * 0.86 + 0.06), (-0.62, sy * 0.86), (-0.5, sy * 0.86 - 0.06)], COR["laranja"])
        v.poli([(-1.2, 0.0), (-1.0, 0.62), (-0.4, 0.82), (0.6, 0.8), (1.15, 0.5), (1.2, -0.5), (0.6, -0.8),
                (-0.4, -0.82), (-1.0, -0.62)], COR["casco"])
        v.caixa(-1.05, 0.0, 0.14, 0.62, "#16233b", 0.03)
        v.linha((-1.05, -0.2), (-1.05, 0.2), COR["azul"], 2.5, brilho=True)
        v.circ((0.0, 0.0), 0.46, COR["casco"])
        v.circ((0.0, 0.0), 0.3, COR["escuro"])
        for sd in (-1, 1):
            metralhadora_lado(v, (-0.3, sd * 0.1), (-1.55, sd * 0.1), 0.1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                duto_cima(v, (sx * 1.6, sy * 1.6), 0.62)


def c3(v, tipo):
    """C3 · Flecha: a asa delta com o nariz comprido, dois lemes inclinados e dois bocais atrás que viram para
    baixo (decola e pousa em pé); o canhão rotativo no nariz e os mísseis sob as asas."""
    if tipo == "lado":
        perna_pouso(v, (-1.4, 1.36), (-1.45, 0.62))
        perna_pouso(v, (0.9, 1.3), (0.95, 0.62))
        # os bocais, virados para baixo, com o fogo
        for k, x in enumerate((1.75, 1.55)):
            longe = k == 1
            v.caixa(x, 1.12, 0.36, 0.5, cor("escuro", longe), 0.06)
            v.caixa(x, 0.9, 0.3, 0.08, cor("laranja", longe), 0.0, contorno=False)
        v.poli([(1.6, 0.86), (1.5, 0.3), (1.75, 0.55), (1.9, 0.86)], COR["fogo"], contorno=False, brilho=True)
        v.poli([(-2.75, 1.48), (-1.95, 1.78), (-1.0, 2.06), (1.2, 2.02), (2.3, 1.82), (2.42, 1.5), (1.6, 1.3),
                (-1.6, 1.32)], COR["casco"])
        v.poli([(-2.6, 1.52), (2.36, 1.58), (2.35, 1.66), (-2.5, 1.6)], COR["laranja"], contorno=False)
        visor(v, [(-1.72, 1.82), (-0.95, 2.07), (-0.75, 1.96), (-1.58, 1.74)])
        v.poli([(1.4, 1.98), (2.05, 2.7), (2.38, 2.7), (2.32, 1.9)], COR["casco"])
        v.caixa(2.22, 2.6, 0.26, 0.06, COR["laranja"], 0.0, contorno=False)
        v.caixa(0.35, 1.62, 1.9, 0.1, COR["escuro"], 0.02)  # a asa, de perfil
        missil_lado(v, 0.25, 1.4, 1.0, 0.14)
        metralhadora_lado(v, (-2.45, 1.45), (-3.15, 1.42), 0.12)
        v.luz(-2.55, 1.6, 0.04, 0.08)
        v.luz(2.38, 1.7, 0.04, 0.08, c=COR["fogo"])
    else:
        v.poli([(-2.75, 0.0), (-1.3, 0.48), (1.3, 1.85), (2.05, 1.85), (2.4, 0.55), (2.4, -0.55), (2.05, -1.85),
                (1.3, -1.85), (-1.3, -0.48)], COR["casco"])
        for sd in (-1, 1):
            v.barra((-1.25, sd * 0.5), (1.28, sd * 1.82), 0.07, COR["laranja"], 0.0, contorno=False)
            v.caixa(0.45, sd * 1.05, 1.0, 0.14, COR["aco"], 0.05)  # o míssil sob a asa
            v.poli([(-0.05, sd * 1.05 + 0.07), (-0.2, sd * 1.05), (-0.05, sd * 1.05 - 0.07)], COR["laranja"])
            v.barra((1.75, sd * 0.42), (2.3, sd * 0.62), 0.1, COR["escuro"], 0.02)  # o leme inclinado
            v.caixa(2.45, sd * 0.28, 0.32, 0.26, COR["escuro"], 0.05)  # o bocal
        v.caixa(-1.25, 0.0, 0.8, 0.22, "#16233b", 0.05)
        v.linha((-1.5, 0.0), (-1.0, 0.0), COR["azul"], 2.5, brilho=True)
        metralhadora_lado(v, (-2.5, 0.0), (-3.2, 0.0), 0.11)
        v.caixa(0.6, 0.0, 1.2, 0.36, COR["escuro"], 0.04)  # a capota de trás (a entrada)
        v.caixa(0.6, 0.0, 1.1, 0.05, COR["laranja"], 0.0, contorno=False)


CACA = [
    ("C1 · Gavião", "rotores que basculam: paira e cruza", c1, [
        "Dois rotores em duto nas pontas das asas curtas: em pé",
        "para pairar, deitados para cruzar (uns 25 m/s).",
        "Canhão antiaéreo duplo no queixo, que gira; casulos de",
        "mísseis sob as asas. O robô entra pela rampa de trás.",
    ]),
    ("C2 · Vigia", "quatro dutos: o mais firme parado", c2, [
        "Quatro dutos em X: anda de lado e de ré como para a frente.",
        "O mais lento (uns 18 m/s); pairando, esquenta menos.",
        "Torre de cima, 360°, com o canhão antiaéreo; mísseis nos",
        "trilhos de baixo. O robô entra por baixo, pela escotilha.",
    ]),
    ("C3 · Flecha", "asa delta: o mais rápido, paira mal", c3, [
        "Asa delta com dois bocais que viram para baixo: decola e",
        "pousa em pé, mas pairando o calor sobe depressa (uns 40 m/s).",
        "Canhão rotativo no nariz, mísseis sob as asas: ataca em",
        "passadas, não parado. O robô entra pela capota de trás.",
    ]),
]


def folha_caca():
    f = Folha(1920, 1090)
    f.texto(40, 52, "O caça · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Dono do céu: antiaérea e mísseis, voo pleno, a última armadura (doc §7, estágio 4). O zumbidor caça "
            "quem voa, e o motor esquenta. Rascunho 2D antes do 3D.", 17, "#a9adb6")
    S = 84
    for i, (nome, frase, desenho, linhas) in enumerate(CACA):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1070" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 330
        Vista(f, x0 + 30, 470, S).regua(0, 3.0)
        v = Vista(f, meio, 470, S)
        v.chao(-3.2, 2.9, "de lado, pairando" if desenho is not c3 else "de lado, decolando (os bocais para baixo)")
        desenho(v, "lado")
        Vista(f, x0 + 600, 470, S).robo(0)
        v = Vista(f, meio, 745, 62)
        desenho(v, "cima")
        escala(v, 2.0, -3.25)
        f.texto(meio, 960, "de cima", 15, "#9a9ea8", ancora="middle")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 990 + k * 24, ("• " if k % 2 == 0 else "  ") + t, 16)
    f.texto(40, 1080, "Escala: o robô tem 1,2 m; a régua marca de meio em meio metro. A velocidade, o calor e o dano "
            "ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o prédio das máquinas (K6): três caminhos

SIL = "#566179"  # as máquinas em silhueta, para o prédio ficar na frente
INTERIOR = "#292c33"
VAZIO = "#202227"


class VistaEspelho(Vista):
    """A mesma vista com o x virado: para a máquina que olha para a direita."""

    def p(self, x, y):
        return self.ox - x * self.S, self.oy - y * self.S


def sil_patas(v, x, comp, teto, h, alcance, joelho, chao=0.0):
    """Uma máquina de seis patas de lado, em silhueta, olhando para a esquerda: as três patas do lado de cá."""
    hy = teto - h * 0.6
    for hx, dx in ((-comp * 0.34, -1), (comp * 0.34, 1), (0.0, 0)):
        quad = (x + hx, hy)
        if dx == 0:
            kne, pe = (x + hx - 0.35, joelho), (x + hx - 0.15, chao)
        else:
            kne, pe = (x + hx + dx * alcance * 0.45, joelho), (x + hx + dx * alcance, chao)
        v.barra(quad, kne, 0.17, SIL, 0.03)
        v.barra(kne, pe, 0.12, SIL, 0.03)
        v.circ(kne, 0.1, SIL)
    v.caixa(x, teto - h / 2, comp, h, SIL, 0.3)


def sil_leve(v, x, chao=0.0):
    sil_patas(v, x, 2.5, 1.7 + chao, 0.7, 1.7, 2.05 + chao, chao)
    v.luz(x - 1.0, 1.42 + chao, 0.3, 0.08)


def sil_andador(v, x, chao=0.0):
    sil_patas(v, x, 2.9, 3.3 + chao, 1.5, 2.3, 2.6 + chao, chao)
    v.caixa(x + 0.5, 3.45 + chao, 1.0, 0.3, SIL, 0.08)  # os foguetes
    v.luz(x - 1.25, 2.85 + chao, 0.3, 0.1)


def sil_cerco(v, x, chao=0.0):
    sil_patas(v, x, 4.0, 2.5 + chao, 1.3, 2.6, 2.0 + chao, chao)
    v.barra((x - 0.4, 2.85 + chao), (x - 2.9, 2.95 + chao), 0.18, SIL, 0.02)  # o canhão
    v.caixa(x + 0.3, 2.85 + chao, 1.6, 0.7, SIL, 0.15)  # a torre
    v.luz(x - 1.8, 1.95 + chao, 0.3, 0.1)


def sil_caca(v, x, chao=0.0):
    """O caça de lado, pousado: a fuselagem, o rotor em duto e as pernas."""
    for dx in (-1.2, 1.0):
        v.barra((x + dx, 1.3 + chao), (x + dx * 1.15, 0.12 + chao), 0.12, SIL, 0.02)
    v.caixa(x, 0.08 + chao, 3.4, 0.14, SIL, 0.05)  # o esqui
    v.caixa(x, 1.75 + chao, 4.6, 1.0, SIL, 0.45)
    v.barra((x + 2.0, 1.9 + chao), (x + 3.3, 2.15 + chao), 0.3, SIL, 0.05)  # a cauda
    v.barra((x - 0.2, 2.2 + chao), (x + 0.4, 2.85 + chao), 0.18, SIL, 0.02)  # a asa curta
    v.caixa(x + 0.4, 3.05 + chao, 1.9, 0.62, SIL, 0.2)  # o duto
    v.barra((x - 2.2, 1.4 + chao), (x - 3.2, 1.4 + chao), 0.12, SIL, 0.02)  # o canhão do queixo
    v.poli([(x - 2.25, 1.95 + chao), (x - 1.4, 2.32 + chao), (x - 0.9, 2.25 + chao), (x - 1.2, 1.85 + chao)], "#16233b")
    v.luz(x - 1.6, 2.0 + chao, 0.5, 0.1)
    v.traco([(x - 0.85, 3.45 + chao), (x + 1.65, 3.45 + chao)], "#c9ccd3", 2, tracejado=True)  # o rotor girando


def _gira_em(x, y, lx, ly, rot):
    r = math.radians(rot)
    return x + lx * math.cos(r) - ly * math.sin(r), y + lx * math.sin(r) + ly * math.cos(r)


def sil_cima(v, x, y, comp, larg, pe_x, pe_y, rot=0.0):
    """Uma máquina de seis patas de cima, olhando para -x local (rot gira, em graus)."""
    for s in (-1, 1):
        for hx, px in ((-comp * 0.34, -pe_x), (0.0, -0.15), (comp * 0.34, pe_x)):
            quad = _gira_em(x, y, hx, s * larg * 0.45, rot)
            pe = _gira_em(x, y, px, s * (pe_y * (1.05 if hx == 0 else 1.0)), rot)
            v.barra(quad, pe, 0.16, SIL, 0.03)
    v.caixa(x, y, comp, larg, SIL, 0.3, rot)


def caca_cima(v, x, y, rot=0.0):
    for s in (-1, 1):
        a, b = _gira_em(x, y, 0.4, s * 0.5, rot), _gira_em(x, y, 0.4, s * 2.0, rot)
        v.barra(a, b, 0.5, SIL, 0.05)
        v.circ(b, 1.0, SIL)
        v.circ(b, 0.82, "#47506a", contorno=False)
    v.caixa(*_gira_em(x, y, 0.0, 0.0, rot), 4.6, 1.2, SIL, 0.5, rot)
    v.barra(_gira_em(x, y, 2.0, 0.0, rot), _gira_em(x, y, 3.3, 0.0, rot), 0.3, SIL, 0.05)
    v.barra(_gira_em(x, y, -2.2, 0.0, rot), _gira_em(x, y, -3.3, 0.0, rot), 0.12, SIL, 0.02)


def leve_cima(v, x, y, rot=0.0):
    sil_cima(v, x, y, 2.5, 1.1, 2.1, 1.65, rot)


def andador_cima(v, x, y, rot=0.0):
    sil_cima(v, x, y, 3.0, 2.2, 2.7, 2.6, rot)


def cerco_cima(v, x, y, rot=0.0):
    sil_cima(v, x, y, 4.2, 2.8, 3.1, 3.05, rot)
    v.barra(_gira_em(x, y, -0.4, 0.0, rot), _gira_em(x, y, -2.9, 0.0, rot), 0.18, SIL, 0.02)


def rotulo(v, x, y, t, tam=13, c="#a7b0c4"):
    X, Y = v.p(x, y)
    v.f.texto(X, Y, t, tam, c, ancora="middle")


def grua_cabeca(v, x, y_cabo, y_cabeca, alvo):
    """O cabo, a cabeça de solda e o feixe azul até o `alvo`."""
    v.linha((x, y_cabo), (x, y_cabeca + 0.2), "#8a8d94", 2)
    v.caixa(x, y_cabeca, 0.55, 0.38, COR["escuro"], 0.06)
    v.caixa(x, y_cabeca - 0.12, 0.5, 0.07, COR["laranja"], 0.0, contorno=False)
    v.linha((x, y_cabeca - 0.2), alvo, COR["azul"], 3, brilho=True)
    for k in range(4):
        a = math.radians(200 + k * 40)
        v.linha(alvo, (alvo[0] + 0.35 * math.cos(a), alvo[1] + 0.35 * math.sin(a) + 0.15), COR["fogo"], 1.5)


def faixa_listrada(v, x0, x1, y, h=0.22):
    """A borda listrada de laranja e escuro, de x0 a x1."""
    v.caixa((x0 + x1) / 2, y, x1 - x0, h, COR["escuro"], 0.0)
    n = max(1, int((x1 - x0) / 0.6))
    for k in range(n):
        a = x0 + k * (x1 - x0) / n
        v.poli([(a, y - h / 2), (a + 0.3, y - h / 2), (a + 0.42, y + h / 2), (a + 0.12, y + h / 2)], COR["laranja"],
               contorno=False)


# -- P1: o galpão de arcos

GALPAO_L, GALPAO_P, GALPAO_T, GALPAO_E = 5.6, 3.2, 7.6, 0.35  # meia largura, onde o arco começa, o alto, a chapa
GALPAO_VAO = 8.6


def _arco_galpao(r, h):
    pts = [(r, 0.2), (r, GALPAO_P)]
    for i in range(25):
        a = math.pi * i / 24
        pts.append((r * math.cos(a), GALPAO_P + (h - GALPAO_P) * math.sin(a)))
    pts.append((-r, 0.2))
    return pts


def galpao_corte(v):
    L, E = GALPAO_L, GALPAO_E
    dentro = _arco_galpao(L - E, GALPAO_T - E)
    v.poli(dentro, INTERIOR, contorno=False)
    v.caixa(-6.3, 0.08, 1.6, 0.16, COR["metal"], 0.02)  # a rampa da porta
    v.caixa(0, 0.1, 2 * L, 0.2, COR["metal"], 0.02)
    sil_andador(v, 0.4, 0.2)
    v.poli(_arco_galpao(L, GALPAO_T) + dentro[::-1], COR["casco"])
    for k in range(1, 6):  # as nervuras do arco, por dentro
        a = math.pi * k / 6
        p0 = ((L - E) * math.cos(a), GALPAO_P + (GALPAO_T - E - GALPAO_P) * math.sin(a))
        p1 = ((L - E - 0.25) * math.cos(a), GALPAO_P + (GALPAO_T - E - 0.25 - GALPAO_P) * math.sin(a))
        v.linha(p0, p1, COR["casco2"], 3)
    # a porta de enrolar, aberta: o vão na parede da esquerda e o rolo em cima
    v.caixa(-L + E / 2, 2.45, E + 0.1, 4.5, VAZIO, 0.0, contorno=False)
    v.circ((-L + E / 2, 4.95), 0.34, COR["escuro"])
    v.circ((-L + E / 2, 4.95), 0.14, COR["laranja"])
    faixa_listrada(v, L - 0.02, L + 0.0, 0.6)
    v.caixa(L - E / 2, 0.55, E, 0.6, COR["laranja"], 0.0)
    # a munição no fundo
    v.caixa(L - E - 0.3, 1.7, 0.5, 2.8, COR["escuro"], 0.05)
    for k in range(4):
        v.caixa(L - E - 0.33, 0.7 + k * 0.62, 0.36, 0.4, COR["laranja"], 0.04)
    # a ponte rolante: os trilhos nas paredes, a ponte, o carrinho e a cabeça soldando
    for s in (-1, 1):
        v.caixa(s * (L - E - 0.22), 5.45, 0.4, 0.4, COR["escuro"], 0.03)
        v.barra((s * (L - E - 0.05), 4.9), (s * (L - E - 0.25), 5.3), 0.12, COR["escuro"], 0.02)
    v.caixa(0, 5.72, 2 * (L - E) - 0.3, 0.42, COR["laranja"], 0.04)
    v.caixa(0, 5.72, 2 * (L - E) - 0.3, 0.1, COR["laranja2"], 0.0, contorno=False)
    v.caixa(1.0, 5.36, 1.0, 0.36, COR["escuro"], 0.05)
    grua_cabeca(v, 1.0, 5.2, 4.25, (0.9, 3.55))
    for s in (-1, 1):
        v.luz(s * 1.5, 6.92, 0.55, 0.12)
    rotulo(v, L - E - 0.9, 3.4, "munição", 12)


def galpao_planta(v):
    n, W, D = 4, GALPAO_VAO, GALPAO_L * 2
    comp = n * W
    v.caixa(0, 0, comp + 0.7, D + 0.7, COR["casco"], 0.1)
    v.caixa(0, 0, comp, D, INTERIOR, 0.0, contorno=False)
    centros = [(-1.5 + k) * W for k in range(n)]
    for k in range(1, n):  # os arcos entre os vãos
        x = -comp / 2 + k * W
        v.traco([(x, -D / 2), (x, D / 2)], COR["casco2"], 2.0, tracejado=True)
    for c in centros:  # as portas, na frente
        v.caixa(c, -D / 2 - 0.18, 6.6, 0.75, VAZIO, 0.0, contorno=False)
        v.linha((c - 3.3, -D / 2 - 0.05), (c + 3.3, -D / 2 - 0.05), COR["laranja"], 3)
        v.caixa(c, D / 2 - 0.45, 3.0, 0.5, COR["escuro"], 0.05)  # a munição no fundo
    for s in (-1, 1):  # os trilhos da ponte rolante
        v.traco([(-comp / 2 + 0.3, s * (D / 2 - 0.35)), (comp / 2 - 0.3, s * (D / 2 - 0.35))], COR["laranja2"], 2.0,
                tracejado=True)
    leve_cima(v, centros[0], -0.2, 90)
    andador_cima(v, centros[1], -0.2, 90)
    cerco_cima(v, centros[2], 0.0, 90)
    caca_cima(v, centros[3], 0.3, 90)
    # a ponte, por cima do andador
    v.traco([(centros[1] - 0.35, -D / 2 + 0.2), (centros[1] + 0.35, -D / 2 + 0.2), (centros[1] + 0.35, D / 2 - 0.2),
             (centros[1] - 0.35, D / 2 - 0.2)], COR["laranja"], 2.5, fechado=True)
    for c, nome in zip(centros, ("leve", "andador", "cerco", "caça")):
        rotulo(v, c, -D / 2 - 1.9, nome)


# -- P2: o pátio do pórtico

PATIO = 10.0  # meio lado da placa


def patio_frente(v):
    P = PATIO
    v.caixa(0, 0.15, 2 * P, 0.3, COR["metal"], 0.02)
    faixa_listrada(v, -P, P, 0.3, 0.12)
    v.caixa(0, 0.9, 0.45, 1.2, COR["casco"], 0.05)  # a mureta entre as vagas
    sil_leve(v, -5.0, 0.3)
    sil_cerco(v, 5.0, 0.3)
    # a torre da munição, fora da placa
    v.caixa(11.6, 2.9, 1.3, 5.8, COR["casco"], 0.08)
    v.poli([(10.85, 5.8), (12.35, 5.8), (12.0, 6.6), (11.2, 6.6)], COR["escuro"])
    v.barra((11.0, 4.8), (9.9, 4.2), 0.22, COR["laranja"], 0.03)  # o braço da esteira
    for k in range(3):
        v.caixa(11.6, 1.0 + k * 1.1, 0.8, 0.5, COR["laranja"], 0.04)
    v.luz(11.6, 5.3, 0.6, 0.12)
    rotulo(v, 11.6, -0.75, "munição", 12)
    # o pórtico: as pernas nos trilhos, a viga em treliça, a cabine e o carrinho
    for s in (-1, 1):
        x = s * (P - 0.4)
        v.caixa(x, 0.45, 1.5, 0.5, COR["escuro"], 0.08)
        for r in (-0.45, 0.45):
            v.circ((x + r, 0.3), 0.2, COR["metal"])
        v.caixa(x, 4.3, 0.55, 7.6, COR["laranja"], 0.05)
        for k in range(4):
            v.caixa(x, 1.5 + k * 1.8, 0.56, 0.1, COR["laranja2"], 0.0, contorno=False)
    v.caixa(0, 8.35, 2 * P + 0.4, 0.75, COR["laranja"], 0.04)
    zig = [(-P + 0.2 + k * 1.0, 8.05 if k % 2 == 0 else 8.65) for k in range(int(2 * P - 0.3) + 1)]
    v.traco(zig, COR["laranja2"], 2.5)
    v.caixa(-P + 0.4, 6.9, 1.2, 1.1, COR["casco"], 0.1)  # a cabine
    v.caixa(-P + 0.25, 6.95, 0.6, 0.45, "#16233b", 0.05)
    v.caixa(-5.0, 7.75, 1.3, 0.5, COR["escuro"], 0.06)
    grua_cabeca(v, -5.0, 7.55, 2.75, (-4.6, 2.05))
    v.luz(-P + 0.4, 7.62, 0.5, 0.1, c=COR["fogo"])


def patio_planta(v):
    P = PATIO
    v.caixa(0, 0, 2 * P, 2 * P, COR["metal2"], 0.1)
    v.traco([(-P, -P), (P, -P), (P, P), (-P, P)], COR["laranja"], 3, fechado=True)
    v.traco([(0, -P), (0, P)], COR["laranja2"], 2, tracejado=True)
    v.traco([(-P, 0), (P, 0)], COR["laranja2"], 2, tracejado=True)
    v.caixa(0, -5.0, 0.45, 8.0, COR["casco"], 0.05)  # a mureta
    leve_cima(v, -5.0, -5.0)
    cerco_cima(v, 5.0, -5.0)
    andador_cima(v, -5.0, 5.0)
    caca_cima(v, 5.0, 5.0)
    for s in (-1, 1):  # os trilhos
        for d in (-0.2, 0.2):
            v.linha((s * (P - 0.4) + d, -P - 1.0), (s * (P - 0.4) + d, P + 1.0), COR["escuro"], 2)
    # o pórtico, por cima da fileira da frente
    v.traco([(-P - 0.3, -5.45), (P + 0.3, -5.45), (P + 0.3, -4.55), (-P - 0.3, -4.55)], COR["laranja"], 2.5,
            fechado=True)
    v.traco([(-5.65, -5.55), (-4.35, -5.55), (-4.35, -4.45), (-5.65, -4.45)], COR["escuro"], 3, fechado=True)
    v.caixa(11.6, 0.0, 1.3, 1.3, COR["casco"], 0.08)  # a torre da munição
    rotulo(v, 11.6, -1.4, "munição", 12)
    for (x, y), nome in zip(((-5, -5), (5, -5), (-5, 5), (5, 5)), ("leve", "cerco", "andador", "caça")):
        rotulo(v, x, y - 3.6 if y < 0 else y + 3.3, nome)


# -- P3: a rotunda

ROT_R, ROT_PATIO, ROT_BAIA = 13.5, 4.8, 4.0  # o raio de fora, o do pátio e a meia largura da baia
ROT_ALTO_DENTRO, ROT_ALTO_FORA = 6.2, 4.8


def _teto_rot(r):
    return ROT_ALTO_DENTRO + (ROT_ALTO_FORA - ROT_ALTO_DENTRO) * (r - ROT_PATIO) / (ROT_R - ROT_PATIO)


def rotunda_corte(v, ve):
    R, r = ROT_R, ROT_PATIO
    for s in (-1, 1):
        v.poli([(s * r, 0.2), (s * r, _teto_rot(r) - 0.35), (s * R, ROT_ALTO_FORA - 0.35), (s * R, 0.2)], INTERIOR,
               contorno=False)
    v.caixa(0, 0.1, 2 * R, 0.2, COR["metal"], 0.02)
    v.linha((-r + 0.6, 0.22), (r - 0.6, 0.22), COR["laranja"], 3)
    sil_andador(v, -9.2, 0.2)
    sil_cerco(ve, -9.2, 0.2)
    sil_caca(v, 0.0, 2.3)
    v.traco([(0.4, 6.0), (0.4, 8.6)], COR["fogo"], 2.5, tracejado=True)
    v.poli([(0.4, 8.9), (0.1, 8.4), (0.7, 8.4)], COR["fogo"], contorno=False)
    for s in (-1, 1):
        # o teto inclinado, a viga da boca da baia e a verga do portão
        v.poli([(s * (r - 0.25), _teto_rot(r)), (s * (R + 0.25), ROT_ALTO_FORA), (s * (R + 0.25), ROT_ALTO_FORA - 0.35),
                (s * (r - 0.25), _teto_rot(r) - 0.35)], COR["casco"])
        v.caixa(s * r, _teto_rot(r) - 0.6, 0.45, 0.7, COR["casco"], 0.05)
        v.caixa(s * (R - 0.1), ROT_ALTO_FORA - 0.75, 0.45, 0.8, COR["casco"], 0.04)
        v.caixa(s * (R - 0.1), ROT_ALTO_FORA - 1.25, 0.6, 0.22, COR["escuro"], 0.04)
        faixa_listrada(v, s * R - 0.6, s * R + 0.6, 0.32, 0.12)
        # o braço de solda, pendurado no teto da baia
        ombro = (s * 6.0, _teto_rot(6.0) - 0.35)
        cotovelo = (s * 6.9, 4.65)
        mao = (s * 8.15, 4.3)
        v.barra(ombro, cotovelo, 0.24, COR["laranja"], 0.04)
        v.barra(cotovelo, mao, 0.18, COR["laranja"], 0.04)
        v.junta(ombro, 0.17)
        v.junta(cotovelo, 0.14)
        v.caixa(mao[0], mao[1] - 0.15, 0.3, 0.3, COR["escuro"], 0.05)
        alvo = (s * 8.4, 3.6) if s < 0 else (s * 8.8, 3.0)
        v.linha((mao[0], mao[1] - 0.3), alvo, COR["azul"], 3, brilho=True)
        v.caixa(s * 11.9, ROT_ALTO_FORA - 0.9, 0.9, 0.55, COR["escuro"], 0.05)  # a munição no teto
        v.caixa(s * 11.9, ROT_ALTO_FORA - 1.1, 0.7, 0.12, COR["laranja"], 0.0, contorno=False)
        v.luz(s * (r + 0.9), _teto_rot(r + 0.9) - 0.48, 0.5, 0.1)


def rotunda_planta(v):
    R, r, B = ROT_R, ROT_PATIO, ROT_BAIA
    v.circ((0, 0), R + 0.3, COR["casco"])
    for rot in (0, 90, 180, 270):
        x0, x1 = r - 0.8, R + 0.35
        cantos = [_gira_em(0, 0, x, y, rot) for x, y in ((x0, -B), (x1, -B), (x1, B), (x0, B))]
        v.poli(cantos, INTERIOR, contorno=False)
        a, b = _gira_em(0, 0, R + 0.1, -B + 0.4, rot), _gira_em(0, 0, R + 0.1, B - 0.4, rot)
        v.linha(a, b, COR["laranja"], 3)
        for s in (-1, 1):  # as bases dos braços, na boca da baia
            v.circ(_gira_em(0, 0, r + 0.9, s * (B - 0.5), rot), 0.32, COR["escuro"])
            v.circ(_gira_em(0, 0, r + 0.9, s * (B - 0.5), rot), 0.14, COR["laranja"])
    v.circ((0, 0), r + 0.7, COR["metal2"], contorno=False)
    v.circ((0, 0), r - 0.6, COR["metal2"])
    v.traco([(math.cos(a / 20 * math.tau) * (r - 1.2), math.sin(a / 20 * math.tau) * (r - 1.2)) for a in range(20)],
            COR["laranja"], 2.5, tracejado=True, fechado=True)
    andador_cima(v, -9.2, 0.0)
    cerco_cima(v, 9.2, 0.0, 180)
    caca_cima(v, 0.0, 9.2, -90)
    leve_cima(v, 0.0, -9.2, 90)
    for (x, y), nome in zip(((-9.5, -3.4), (9.5, -3.4), (2.7, -10.6)), ("andador", "cerco", "leve")):
        rotulo(v, x, y, nome)
    rotulo(v, 6.0, 11.0, "caça", 13, "#3c3d42")
    for (x, y), nome in zip(((-7.6, 7.2), (7.6, 7.2), (-7.6, -8.0), (7.6, -8.0)),
                            ("munição", "oficina", "munição", "painel")):
        rotulo(v, x, y, nome, 12, "#4b4e55")
    rotulo(v, 0.0, -0.35, "pátio aberto", 12)


PREDIO_MAQUINAS = [
    ("P1 · O galpão de arcos", "quatro vãos em fila, fechados", [
        "• 34 × 11 m e 7,5 m no alto: um vão por máquina, com a",
        "  porta de enrolar. Pode crescer um vão a cada compra.",
        "• Uma ponte rolante corre o galpão: monta, conserta e",
        "  rearma, um vão de cada vez.",
        "• Guarda de verdade: de porta fechada, a horda bate no",
        "  galpão, não na máquina. Contra: o maior no chão da",
        "  base, e o caça só decola lá fora.",
    ]),
    ("P2 · O pátio do pórtico", "quatro vagas abertas e um pórtico", [
        "• Uma placa de 20 × 20 m com quatro vagas e um pórtico",
        "  de 8 m que corre em trilhos por cima de todas.",
        "• O carrinho desce a cabeça de solda; a torre do canto",
        "  repõe a munição.",
        "• Aberto: a máquina sai para qualquer lado e o caça",
        "  decola da vaga. Não guarda: a horda alcança a máquina",
        "  parada, como hoje. É o que menos muda o jogo.",
    ]),
    ("P3 · A rotunda", "quatro baias em cruz em volta de um pátio", [
        "• Um prédio redondo de 27 m: quatro baias cobertas, cada",
        "  uma com o portão para fora e a boca para o pátio.",
        "• Dois braços de solda por baia e a munição no teto:",
        "  duas máquinas consertam ao mesmo tempo.",
        "• O caça sai da baia para o pátio e decola dali. Guarda",
        "  (só o pátio é aberto). Contra: as baias são fixas, e o",
        "  redondo casa mal com os muros retos.",
    ]),
]


def folha_predio_maquinas():
    f = Folha(1920, 1110)
    f.texto(40, 52, "O prédio das máquinas · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Ele pediu um prédio só delas no lugar das vagas soltas (K6): guarda, monta as compradas (e depois os "
            "veículos e o caça), conserta e rearma. O drone constrói. Rascunho 2D antes do 3D.", 17, "#a9adb6")
    for i, (nome, frase, linhas) in enumerate(PREDIO_MAQUINAS):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1080" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        if i == 0:
            S = 30
            Vista(f, x0 + 30, 470, S).regua(0, 8.0)
            v = Vista(f, x0 + 350, 470, S)
            v.chao(-7.6, 6.4, "cortado num vão: a porta aberta à esquerda")
            galpao_corte(v)
            v.robo(-7.0)
            v = Vista(f, x0 + 320, 735, 16.5)
            galpao_planta(v)
            escala(v, -17.2, 7.2)
        elif i == 1:
            S = 25
            Vista(f, x0 + 28, 470, S).regua(0, 9.0)
            v = Vista(f, x0 + 320, 470, S)
            v.chao(-10.6, 12.4, "de frente: o pórtico soldando o leve")
            patio_frente(v)
            v.robo(-8.4)
            v = Vista(f, x0 + 310, 725, 16.0)
            patio_planta(v)
            escala(v, -11.5, 12.2)
        else:
            S = 20
            Vista(f, x0 + 22, 470, S).regua(0, 9.0)
            v = Vista(f, x0 + 330, 470, S)
            ve = VistaEspelho(f, x0 + 330, 470, S)
            v.chao(-13.6, 13.6, "cortada pelo meio: o caça decola do pátio")
            rotunda_corte(v, ve)
            v = Vista(f, x0 + 330, 722, 12.4)
            rotunda_planta(v)
            escala(v, -14.5, 13.4)
            rotulo(Vista(f, x0 + 330, 470, S), 0.0, 1.2, "caça", 12)
        f.texto(x0 + 320, 912, "de cima, sem o teto", 15, "#9a9ea8", ancora="middle")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 942 + k * 22, t, 16)
    f.texto(40, 1100, "Em todos: a carta Máquina compra e a máquina nasce dentro do prédio; o robô entra a pé. As "
            "máquinas em azul-cinza, pelo tamanho de pé a pé: leve 4,3 × 3,3 m, andador 5,5 × 5,3, cerco 6,4 × 6,2, "
            "caça 6,0 × 6,7.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- a arma de perto do RECON-01 (doc §142)

AZUL_FAIXA = "#3f7fd8"
LATAO = "#c9a043"
INSETO = "#4b3a35"


def _gira(pt, piv, ang):
    r = math.radians(ang)
    dx, dy = pt[0] - piv[0], pt[1] - piv[1]
    return piv[0] + dx * math.cos(r) - dy * math.sin(r), piv[1] + dx * math.sin(r) + dy * math.cos(r)


def _canto(cx, cy, w, h, k):
    a, b = w / 2, h / 2
    return [(cx - a + k, cy - b), (cx + a - k, cy - b), (cx + a, cy - b + k), (cx + a, cy + b - k),
            (cx + a - k, cy + b), (cx - a + k, cy + b), (cx - a, cy + b - k), (cx - a, cy - b + k)]


def _poli_g(v, pts, piv, ang, c, contorno=True, brilho=False):
    v.poli([_gira(q, piv, ang) for q in pts], c, contorno, brilho)


def _transparente(v, pts, c, opac):
    v.f.add(f'<polygon points="{v._pts(pts)}" fill="{c}" fill-opacity="{opac}" stroke="{c}" stroke-opacity="0.7" '
            f'stroke-width="1.5"/>')


def mao_recon(v, ang=0.0):
    """O punho fechado do RECON-01, depois do pulso (x = -0,33), girado `ang` graus em volta do pulso."""
    piv = (-0.33, 0.005)
    _poli_g(v, _canto(-0.37, 0.01, 0.075, 0.1, 0.018), piv, ang, COR["casco"])
    for k in range(3):
        y = 0.035 - k * 0.028
        _poli_g(v, _canto(-0.418, y, 0.04, 0.022, 0.008), piv, ang, COR["escuro"])
    _poli_g(v, _canto(-0.36, -0.052, 0.05, 0.022, 0.008), piv, ang, COR["escuro"])  # o polegar


def antebraco_recon(v, mao=True, ang_mao=0.0):
    """O antebraço direito do RECON-01 de lado, esticado para a frente (a frente à esquerda): o cotovelo em
    (0, 0), o pulso em x = -0,32. Medidas em metros."""
    v.barra((0.2, 0.13), (0.0, 0.0), 0.11, COR["casco2"], 0.025)  # o braço, saindo do quadro
    v.barra((0.17, 0.2), (0.03, 0.06), 0.022, COR["escuro"], 0.008)  # o tríceps (pistão)
    v.barra((0.05, 0.08), (-0.03, 0.05), 0.012, COR["aco"], 0.004)
    v.poli([(-0.02, -0.058), (-0.295, -0.052), (-0.312, -0.032), (-0.312, 0.048), (-0.292, 0.068),
            (-0.05, 0.072), (0.012, 0.05)], COR["casco"])
    v.poli([(-0.115, -0.052), (-0.14, -0.052), (-0.1, 0.07), (-0.075, 0.07)], AZUL_FAIXA, contorno=False)
    v.poli([(-0.148, -0.052), (-0.173, -0.052), (-0.133, 0.07), (-0.108, 0.07)], COR["laranja"], contorno=False)
    v.caixa(-0.235, 0.008, 0.07, 0.055, COR["escuro"], 0.008)
    for k in range(3):
        v.linha((-0.258 + k * 0.022, -0.01), (-0.258 + k * 0.022, 0.026), COR["metal"], 2)
    v.junta((0.0, 0.0), 0.058)
    v.caixa(-0.322, 0.006, 0.026, 0.09, COR["escuro"], 0.008)
    if mao:
        mao_recon(v, ang_mao)


def faiscas(v, de, rumo, abre, n, comp, semente=1):
    """Um leque de fagulhas saindo de `de` para `rumo` (graus), com `abre` graus de abertura."""
    k = semente
    for i in range(n):
        k = (k * 1103515245 + 12345) % 2147483648
        a = math.radians(rumo + (k / 2147483648.0 - 0.5) * abre)
        k = (k * 1103515245 + 12345) % 2147483648
        r0 = comp * (0.15 + 0.6 * k / 2147483648.0)
        r1 = r0 + comp * 0.25
        v.linha((de[0] + math.cos(a) * r0, de[1] + math.sin(a) * r0),
                (de[0] + math.cos(a) * r1, de[1] + math.sin(a) * r1), COR["fogo"], 2.2, brilho=True)


def recon_de_cima(v, giro_braco, comp_braco=0.62, arma=None):
    """O RECON-01 visto de cima, olhando para cima (+y), o braço direito (+x) girado `giro_braco` graus da frente
    para a direita. `arma(v, mao, rumo)` desenha a arma na ponta do braço."""
    v.caixa(0.0, -0.21, 0.34, 0.16, COR["casco2"], 0.03)  # a mochila
    v.caixa(0.0, 0.0, 0.46, 0.3, COR["casco"], 0.05)
    v.poli([(-0.2, 0.06), (-0.17, 0.06), (-0.12, -0.1), (-0.15, -0.1)], AZUL_FAIXA, contorno=False)
    v.poli([(-0.15, 0.06), (-0.12, 0.06), (-0.07, -0.1), (-0.1, -0.1)], COR["laranja"], contorno=False)
    v.caixa(-0.29, 0.0, 0.14, 0.2, COR["casco"], 0.03)  # o ombro esquerdo
    v.caixa(0.0, 0.07, 0.2, 0.17, COR["casco"], 0.03)  # a cabeça
    for s in (-1, 1):
        v.circ((s * 0.05, 0.16), 0.025, COR["escuro2"])
    ombro = (0.29, 0.0)
    a = math.radians(giro_braco)
    rumo = (math.sin(a), math.cos(a))
    mao = (ombro[0] + rumo[0] * comp_braco, ombro[1] + rumo[1] * comp_braco)
    v.barra(ombro, mao, 0.11, COR["casco"], 0.025)
    v.caixa(0.29, 0.0, 0.15, 0.21, COR["casco"], 0.03)  # o ombro direito, por cima do braço
    if arma:
        arma(v, mao, rumo)
    return mao


def leque(v, r, a0, a1, c, opac=0.18, de=(0.0, 0.0), r0=0.0):
    """Um leque de `a0` a `a1` graus (0 é a frente, +y; positivo para a direita), de `r0` a `r`."""
    pts = []
    for i in range(25):
        a = math.radians(a0 + (a1 - a0) * i / 24)
        pts.append((de[0] + math.sin(a) * r, de[1] + math.cos(a) * r))
    for i in range(25):
        a = math.radians(a1 + (a0 - a1) * i / 24)
        pts.append((de[0] + math.sin(a) * r0, de[1] + math.cos(a) * r0))
    _transparente(v, pts, c, opac)


def inseto_de_cima(v, c, ang, tam=0.5):
    """Um inseto pequeno visto de cima, em silhueta, com a cabeça para `ang` graus (0 = +y)."""
    def g(q):
        a = math.radians(-ang)
        return c[0] + q[0] * math.cos(a) - q[1] * math.sin(a), c[1] + q[0] * math.sin(a) + q[1] * math.cos(a)
    k = tam / 0.5
    for s in (-1, 1):
        for dy, dx in ((0.08, 0.2), (0.0, 0.23), (-0.08, 0.2)):
            v.linha(g((s * 0.05 * k, dy * k)), g((s * dx * k, (dy + 0.06 * (1 if dy >= 0 else -1)) * k)), INSETO, 2)
    elipse(v, g((0, -0.07 * k)), 0.075 * k, 0.12 * k, INSETO, rot=-ang + 90)
    elipse(v, g((0, 0.1 * k)), 0.06 * k, 0.07 * k, INSETO, rot=-ang + 90)
    v.circ(g((0.03 * k, 0.15 * k)), 0.012 * k, "#e8a33c", contorno=False)
    v.circ(g((-0.03 * k, 0.15 * k)), 0.012 * k, "#e8a33c", contorno=False)


# ---- caminho A: o facão térmico, dobrado em cima do antebraço; uma dobradiça no pulso o vira para a frente

def facao(v, aberto):
    H = (-0.3, 0.078)
    lamina = [(0.0, -0.004), (0.5, -0.004), (0.6, 0.03), (0.55, 0.07), (0.03, 0.07)]
    fio = [(0.03, 0.058), (0.55, 0.058), (0.6, 0.03), (0.55, 0.072), (0.03, 0.072)]
    ang = 180.0 if aberto else 0.0
    pts = [(H[0] + x, H[1] + y) for x, y in lamina]
    _poli_g(v, pts, H, ang, COR["metal"])
    _poli_g(v, [(H[0] + x, H[1] + y) for x, y in [(0.06, 0.012), (0.46, 0.012), (0.46, 0.03), (0.06, 0.03)]], H, ang,
            COR["metal2"], contorno=False)
    _poli_g(v, [(H[0] + x, H[1] + y) for x, y in fio], H, ang, COR["fogo"] if aberto else COR["laranja2"],
            contorno=not aberto, brilho=aberto)
    v.circ(H, 0.03, COR["escuro"])
    v.circ(H, 0.013, COR["laranja"])
    if aberto:
        # as fagulhas da ponta e o caminho da virada (por cima, de trás para a frente)
        faiscas(v, (H[0] - 0.6, H[1] - 0.03), 200.0, 70.0, 7, 0.16, 3)
        v.traco([(H[0] + 0.36 * math.cos(math.radians(a)), H[1] + 0.36 * math.sin(math.radians(a)))
                 for a in range(15, 166, 10)], "#9aa0a8", 1.6, tracejado=True, opac=0.8)
        fim = (H[0] + 0.36 * math.cos(math.radians(168)), H[1] + 0.36 * math.sin(math.radians(168)))
        v.poli([(fim[0] - 0.025, fim[1] + 0.03), (fim[0], fim[1] - 0.02), (fim[0] + 0.025, fim[1] + 0.035)],
               "#9aa0a8", contorno=False)


def facao_cima(v, mao, rumo):
    fim = (mao[0] + rumo[0] * 0.62, mao[1] + rumo[1] * 0.62)
    v.barra(mao, fim, 0.05, COR["metal"], 0.01)
    v.barra((mao[0] + rumo[0] * 0.05, mao[1] + rumo[1] * 0.05), fim, 0.016, COR["fogo"], 0.005, brilho=True)


# ---- caminho B: o bate-estaca, um pistão pesado embaixo do antebraço que dispara uma estaca de aço

def bate_estaca(v, aberto):
    recua = 0.035 if aberto else 0.0
    y = -0.105
    # o tambor dos cartuchos, atrás
    v.circ((0.03 + recua, y), 0.052, COR["escuro"])
    for k in range(5):
        a = math.radians(k * 72 + (36 if aberto else 0))
        v.circ((0.03 + recua + math.cos(a) * 0.03, y + math.sin(a) * 0.03), 0.011, LATAO)
    # o cilindro
    v.caixa(-0.17 + recua, y, 0.34, 0.085, COR["escuro"], 0.02)
    v.caixa(-0.17 + recua, y + 0.02, 0.22, 0.03, COR["casco"], 0.008)
    v.poli([(-0.1 + recua, y + 0.005), (-0.12 + recua, y + 0.005), (-0.09 + recua, y + 0.035),
            (-0.07 + recua, y + 0.035)], COR["laranja"], contorno=False)
    for x in (-0.33, -0.015):
        v.caixa(x + recua, y, 0.022, 0.1, COR["laranja"], 0.006)
    # a estaca
    ponta = -0.88 if aberto else -0.39
    v.barra((-0.33 + recua, y), (ponta + 0.06, y), 0.036, COR["aco"], 0.006)
    v.poli([(ponta + 0.06, y - 0.024), (ponta, y), (ponta + 0.06, y + 0.024)], COR["aco2"])
    if aberto:
        # o tranco: o anel de choque na ponta, o vapor atrás e o cartucho vazio voando
        for r in (0.05, 0.085, 0.12):
            v.traco([(ponta - r * math.cos(math.radians(a)) * 0.6, y + r * math.sin(math.radians(a)))
                     for a in range(-60, 61, 10)], "#d6e4f0", 2.0, opac=0.8 - r * 3)
        for k, (dx, dy, r) in enumerate(((0.1, 0.02, 0.035), (0.15, 0.06, 0.045), (0.2, 0.0, 0.04),
                                         (0.24, 0.07, 0.05))):
            v.f.add(f'<circle cx="{v.p(dx, y + dy)[0]:.1f}" cy="{v.p(dx, y + dy)[1]:.1f}" r="{r * v.S:.1f}" '
                    f'fill="#b8bec6" fill-opacity="{0.45 - k * 0.07:.2f}"/>')
        v.caixa(0.13, 0.03, 0.045, 0.02, LATAO, 0.005, rot=35)
        v.traco([(0.06, -0.06), (0.09, -0.01), (0.12, 0.02)], LATAO, 1.4, tracejado=True)
        v.linha((0.02, -0.175), (0.1, -0.175), "#9aa0a8", 2)
        v.poli([(0.1, -0.165), (0.12, -0.175), (0.1, -0.185)], "#9aa0a8", contorno=False)


def estaca_cima(v, mao, rumo):
    fim = (mao[0] + rumo[0] * 0.55, mao[1] + rumo[1] * 0.55)
    v.barra(mao, fim, 0.035, COR["aco"], 0.006)
    for r in (0.08, 0.15):
        v.traco([(fim[0] + rumo[0] * r * 0.5 + rumo[1] * r * t, fim[1] + rumo[1] * r * 0.5 - rumo[0] * r * t)
                 for t in (-1, -0.5, 0, 0.5, 1)], "#d6e4f0", 2.0, opac=0.7)


# ---- caminho C: a serra de disco, guardada de lado no antebraço; um braço curto a leva para a frente da mão

def serra(v, aberto):
    c = (-0.6, -0.005) if aberto else (-0.16, 0.0)
    r = 0.17
    if aberto:
        # o braço da serra, da dobradiça do pulso ao eixo do disco, com o motor
        v.barra((-0.3, 0.0), c, 0.05, COR["escuro"], 0.012)
        v.barra((-0.29, 0.02), (c[0] + 0.05, c[1] + 0.03), 0.014, COR["aco"], 0.004)
    dentes = []
    for i in range(48):
        a = math.tau * i / 48
        rr = r if i % 2 == 0 else r * 0.93
        dentes.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr))
    v.poli(dentes, COR["metal"])
    v.circ(c, r * 0.8, COR["aco2"], contorno=False)
    for k in range(6):
        a = math.tau * k / 6 + 0.3
        v.circ((c[0] + math.cos(a) * r * 0.5, c[1] + math.sin(a) * r * 0.5), 0.022, COR["metal2"], contorno=False)
    v.circ(c, 0.045, COR["escuro"])
    v.circ(c, 0.02, COR["laranja"])
    # a capa: em cima do disco, guardada; atrás dele (o lado da mão), aberta
    a0, a1 = (20, 200) if not aberto else (-40, 110)
    capa = [(c[0] + math.cos(math.radians(a)) * (r + 0.02), c[1] + math.sin(math.radians(a)) * (r + 0.02))
            for a in range(a0, a1 + 1, 10)]
    capa += [(c[0] + math.cos(math.radians(a)) * (r - 0.05), c[1] + math.sin(math.radians(a)) * (r - 0.05))
             for a in range(a1, a0 - 1, -10)]
    v.poli(capa, COR["casco"])
    meio = math.radians((a0 + a1) / 2)
    v.barra((c[0] + math.cos(meio - 0.25) * (r - 0.015), c[1] + math.sin(meio - 0.25) * (r - 0.015)),
            (c[0] + math.cos(meio + 0.05) * (r - 0.015), c[1] + math.sin(meio + 0.05) * (r - 0.015)),
            0.02, COR["laranja"], 0.005, contorno=False)
    if aberto:
        for k in range(3):
            rr = r + 0.04 + k * 0.025
            v.traco([(c[0] + math.cos(math.radians(a)) * rr, c[1] + math.sin(math.radians(a)) * rr)
                     for a in range(150 + k * 10, 260 - k * 10, 8)], "#c7ccd3", 1.6, opac=0.7 - k * 0.15)
        faiscas(v, (c[0] - r * 0.7, c[1] - r * 0.7), 200.0, 50.0, 12, 0.2, 7)


def serra_cima(v, mao, rumo):
    c = (mao[0] + rumo[0] * 0.3, mao[1] + rumo[1] * 0.3)
    v.barra(mao, c, 0.05, COR["escuro"], 0.012)
    elipse(v, c, 0.17, 0.035, COR["metal"], rot=math.degrees(math.atan2(rumo[1], rumo[0])) + 90)


def folha_arma_perto():
    f = Folha(1800, 1160)
    f.texto(40, 50, "RECON-01: a arma de perto, três caminhos (doc §142)", 28, "#ffffff", "bold")
    f.texto(40, 82, "Hoje: uma lâmina de luz azul de 0,8 m que sai do punho direito, a única peça de ficção num robô de "
            "obra. O golpe continua no quadrado (X no teclado), só no chão; a arma de tiro do mesmo braço sai do antebraço.",
            15, "#9a9ea8")
    caminhos = [
        ("A. Facão térmico dobrável", facao, facao_cima, (-80, 80), 1.4, 0.0, [
            "Uma folha de aço de 0,6 m deitada em cima do antebraço, presa",
            "por uma dobradiça com motor no pulso. No golpe ela vira 180° para",
            "a frente do punho e o fio esquenta até ficar laranja vivo (as",
            "faixas do robô); depois esfria e volta a deitar.",
            "Mexe: a dobradiça, o fio que acende e apaga, as fagulhas.",
            "Jogo: igual ao de hoje, golpe em arco de 160°, 1,4 m.",
            "Melhoria: uma segunda folha encaixa e a lâmina fica mais longa."]),
        ("B. Bate-estaca de pulso", bate_estaca, estaca_cima, (-12, 12), 2.0, 0.0, [
            "Um pistão pesado embaixo do antebraço, com um tambor de",
            "cartuchos atrás. No golpe o braço estica e a estaca de aço",
            "dispara 0,5 m num tranco: o cilindro recua, sai vapor e o",
            "cartucho vazio voa; o tambor gira para o próximo.",
            "Mexe: a estaca, o recuo, o tambor, o vapor e o cartucho.",
            "Jogo: muda. Estocada reta (cone de 25°, 2 m), mais dano num",
            "alvo só e um empurrão. Melhoria: curso maior, dois tiros seguidos."]),
        ("C. Serra de disco", serra, serra_cima, (-80, 80), 1.6, 0.0, [
            "Um disco dentado de 0,34 m guardado de lado no antebraço, meio",
            "coberto pela capa. No golpe um braço curto o leva para a frente",
            "da mão, ele acelera (o zumbido) e varre em arco soltando um leque",
            "de fagulhas; ainda gira um instante depois e volta para a capa.",
            "Mexe: o braço da serra, o disco girando, a capa, as fagulhas.",
            "Jogo: quase igual ao de hoje, arco de 160°, 1,6 m.",
            "Melhoria: disco maior e mais rápido (mais dano)."]),
    ]
    for i, (titulo, desenho, de_cima, arco, alcance, _, linhas) in enumerate(caminhos):
        x0 = 40 + i * 590
        f.add(f'<rect x="{x0 - 14}" y="108" width="570" height="1030" rx="10" fill="#26292f" stroke="#33363d"/>')
        f.texto(x0, 140, titulo, 22, "#ffffff", "bold")
        S = 420
        v = Vista(f, x0 + 420, 290, S)
        f.texto(x0, 180, "guardada", 15, "#9a9ea8")
        if desenho is bate_estaca:
            desenho(v, False)
            antebraco_recon(v)
        elif desenho is serra:
            antebraco_recon(v)
            desenho(v, False)
        else:
            antebraco_recon(v)
            desenho(v, False)
        v = Vista(f, x0 + 420, 500, S)
        f.texto(x0, 390, "no golpe", 15, "#9a9ea8")
        if desenho is bate_estaca:
            desenho(v, True)
            antebraco_recon(v)
        elif desenho is serra:
            antebraco_recon(v, ang_mao=-70)
            desenho(v, True)
        else:
            antebraco_recon(v)
            desenho(v, True)
        Vista(f, x0 + 30, 600, S).linha((0, 0), (0.25, 0), "#5d626c", 1.5)
        f.texto(x0 + 30 + 0.25 * S + 8, 605, "25 cm", 13, "#7d828c")
        # de cima: o alcance do golpe e os insetos em volta
        v = Vista(f, x0 + 270, 880, 105)
        f.texto(x0, 640, "de cima, no golpe", 15, "#9a9ea8")
        de = (0.29, 0.0) if desenho is bate_estaca else (0.0, 0.0)
        leque(v, alcance, arco[0], arco[1], COR["laranja"] if desenho is not bate_estaca else "#9cc8ff", 0.16, de)
        v.traco([(de[0] + math.sin(math.radians(a)) * alcance, de[1] + math.cos(math.radians(a)) * alcance)
                 for a in range(arco[0], arco[1] + 1, 4)], "#c9ccd3", 1.5, tracejado=True)
        insetos = [(-0.8, 1.15, 160), (1.05, 0.9, 230), (-1.3, 0.35, 110), (-0.3, 2.25, 175)]
        insetos.append((0.31, 1.95, 185) if desenho is bate_estaca else (0.2, 1.45, 190))
        for x, y, a in insetos:
            inseto_de_cima(v, (x, y), a, 0.45)
        giro = 0.0 if desenho is bate_estaca else arco[1] * 0.45
        recon_de_cima(v, giro, 0.55, de_cima)
        if desenho is bate_estaca:
            v.linha((0.31, 2.2), (0.31, 2.45), "#9cc8ff", 2.4)
            v.poli([(0.27, 2.42), (0.31, 2.5), (0.35, 2.42)], "#9cc8ff", contorno=False)
            rotulo(v, 0.75, 2.4, "empurra", 13, "#9cc8ff")
        rotulo(v, 0.0, -0.55, ("alcance %.1f m" % alcance).replace(".", ","), 14, "#c9ccd3")
        escala(v, -2.3, -0.5)
        for k, t in enumerate(linhas):
            f.texto(x0, 985 + k * 21, t, 15)
    return f


# ---------------------------------------------------------------- o RECON-01 mais magro, com arma na mão (doc §143)
# Medidas do jogo (o robô tem 2,6 m). De frente, x para a direita de quem olha (a direita do robô fica à esquerda);
# de lado, a frente à esquerda (-x). O fuzil é o de um pacote humano (como o da Quaternius) na escala de 1,44.

CORPOS = {
    # ombro: meia distância entre as juntas dos ombros; peito: largura e fundura; ombreira: largura e altura
    "hoje": {"titulo": "Hoje", "ombro": 0.45, "peito": (0.9, 0.55), "cintura": 0.5, "quadril": 0.26,
             "ombreira": (0.38, 0.34), "braco": 0.39, "ante": 0.41, "mao": 0.2, "coxa": 0.25, "canela": 0.2,
             "mochila": (0.72, 0.62, 0.3), "cabeca": (0.5, 0.3), "ante_larg": 0.17},
    "m1": {"titulo": "M1. O atleta", "ombro": 0.25, "peito": (0.56, 0.36), "cintura": 0.28, "quadril": 0.15,
           "ombreira": (0.2, 0.17), "braco": 0.42, "ante": 0.4, "mao": 0.15, "coxa": 0.17, "canela": 0.13,
           "mochila": (0.46, 0.5, 0.22), "cabeca": (0.42, 0.26), "ante_larg": 0.11},
    "m2": {"titulo": "M2. O blindado enxuto", "ombro": 0.29, "peito": (0.7, 0.46), "cintura": 0.34, "quadril": 0.17,
           "ombreira": (0.34, 0.28), "braco": 0.44, "ante": 0.42, "mao": 0.16, "coxa": 0.21, "canela": 0.16,
           "mochila": (0.6, 0.58, 0.26), "cabeca": (0.46, 0.28), "ante_larg": 0.14, "ombreira_no_peito": True},
    "m3": {"titulo": "M3. O batedor", "ombro": 0.22, "peito": (0.48, 0.32), "cintura": 0.22, "quadril": 0.13,
           "ombreira": (0.15, 0.12), "braco": 0.46, "ante": 0.44, "mao": 0.15, "coxa": 0.14, "canela": 0.11,
           "mochila": (0.38, 0.44, 0.2), "cabeca": (0.4, 0.24), "ante_larg": 0.1, "espinha": True},
}
Y_OMBRO, Y_CINTURA, Y_QUADRIL, Y_JOELHO = 1.87, 1.32, 1.23, 0.78


def _ik(S, T, a, b, dobra):
    """O cotovelo e a mão de um braço de `a` + `b` do ombro `S` até `T` (no plano), dobrando para o lado `dobra`.
    Se não alcança, o braço estica para lá e a mão fica no fim."""
    dx, dy = T[0] - S[0], T[1] - S[1]
    d = math.hypot(dx, dy)
    alcanca = d <= a + b - 1e-6
    if not alcanca:
        d = a + b - 1e-6
    T2 = (S[0] + dx / max(math.hypot(dx, dy), 1e-6) * d, S[1] + dy / max(math.hypot(dx, dy), 1e-6) * d)
    cos_a = max(-1.0, min(1.0, (a * a + d * d - b * b) / (2 * a * d)))
    ang = math.atan2(T2[1] - S[1], T2[0] - S[0]) + dobra * math.acos(cos_a)
    E = (S[0] + math.cos(ang) * a, S[1] + math.sin(ang) * a)
    return E, T2, alcanca


def fuzil(v, coronha, ang, longe=False, tipo="fuzil"):
    """O fuzil de lado (um do pacote, com a nossa pintura): a coronha em `coronha`, o cano para `ang` graus (180 é
    para a esquerda). Devolve o cabo e a empunhadura da frente. 1,3 m da coronha à boca."""
    piv = coronha
    vira = ang > 90 or ang < -90

    def P(u, w):
        w = -w if vira else w
        r = math.radians(ang)
        return (piv[0] + u * math.cos(r) - w * math.sin(r), piv[1] + u * math.sin(r) + w * math.cos(r))

    def pol(pts, c, contorno=True, brilho=False):
        v.poli([P(u, w) for u, w in pts], c, contorno, brilho)
    claro, escuro = cor("casco", longe), cor("escuro", longe)
    pol([(1.0, -0.016), (1.3, -0.016), (1.3, 0.026), (1.0, 0.026)], cor("aco", longe))  # o cano
    pol([(1.22, -0.03), (1.3, -0.03), (1.3, 0.04), (1.22, 0.04)], escuro)  # o freio da boca
    pol([(0.8, -0.05), (1.04, -0.04), (1.04, 0.06), (0.8, 0.07)], cor("metal", longe))  # a proteção do cano
    for k in range(3):
        u = 0.85 + k * 0.06
        pol([(u, -0.02), (u + 0.03, -0.02), (u + 0.03, 0.035), (u, 0.035)], cor("metal2", longe), contorno=False)
    pol([(0.84, -0.04), (0.9, -0.04), (0.88, -0.17), (0.84, -0.17)], escuro)  # a empunhadura da frente
    if tipo == "pesada":
        c = P(0.6, -0.17)
        v.circ(c, 0.12, escuro)  # o tambor
        v.circ(c, 0.05, LATAO if not longe else "#8f7535")
        pol([(0.48, 0.12), (0.52, 0.2), (0.74, 0.2), (0.78, 0.12)], escuro)  # a alça
    else:
        pol([(0.55, -0.05), (0.66, -0.05), (0.64, -0.3), (0.55, -0.28)], escuro)  # o carregador
        pol([(0.555, -0.06), (0.655, -0.06), (0.65, -0.09), (0.56, -0.09)], LATAO, contorno=False)  # as balas
    pol([(0.4, -0.05), (0.48, -0.05), (0.44, -0.22), (0.37, -0.21)], escuro)  # o cabo
    pol([(0.34, -0.06), (0.82, -0.06), (0.82, 0.08), (0.36, 0.1), (0.34, 0.06)], claro)  # o corpo
    pol([(0.6, -0.06), (0.65, -0.06), (0.71, 0.08), (0.66, 0.08)], cor("laranja", longe), contorno=False)
    pol([(0.68, -0.06), (0.71, -0.06), (0.77, 0.08), (0.74, 0.08)], AZUL_FAIXA, contorno=False)
    pol([(0.45, 0.1), (0.7, 0.1), (0.7, 0.17), (0.45, 0.17)], escuro)  # a mira
    pol([(0.69, 0.11), (0.72, 0.11), (0.72, 0.16), (0.69, 0.16)], COR["azul"], contorno=False, brilho=not longe)
    pol([(0.0, -0.09), (0.05, -0.11), (0.36, -0.05), (0.36, 0.07), (0.0, 0.07)], claro)  # a coronha
    pol([(0.0, -0.1), (0.04, -0.1), (0.04, 0.07), (0.0, 0.07)], escuro)
    return P(0.43, -0.13), P(0.87, -0.11)


def braco_recon(v, P, S, T, dobra, longe=False, mao_ang=None):
    """Um braço do ombro `S` à mão em `T` (o cabo da arma). Devolve se alcançou."""
    E, H, alcanca = _ik(S, T, P["braco"], P["ante"] + P["mao"] * 0.35, dobra)
    claro, escuro = cor("casco", longe), cor("escuro", longe)
    v.barra(S, E, P["ante_larg"] * 1.05, claro, 0.03)
    v.circ(E, P["ante_larg"] * 0.55, escuro)
    v.circ(E, P["ante_larg"] * 0.25, cor("laranja", longe))
    # o antebraço até o pulso (a mão é o resto do comprimento)
    dx, dy = H[0] - E[0], H[1] - E[1]
    d = math.hypot(dx, dy)
    W = (E[0] + dx / d * P["ante"], E[1] + dy / d * P["ante"])
    v.barra(E, W, P["ante_larg"] * 1.15, claro, 0.03)
    faixa = (E[0] + dx / d * (P["ante"] - 0.05), E[1] + dy / d * (P["ante"] - 0.05))
    v.barra(faixa, W, P["ante_larg"] * 1.2, AZUL_FAIXA if not longe else "#33598f", 0.01)
    # a mão fechada no cabo: a palma e os dedos
    v.circ(H, P["mao"] * 0.42, escuro)
    v.barra(W, H, P["mao"] * 0.6, escuro, 0.02)
    if not alcanca:
        v.traco([H, T], "#ff6b6b", 2.0, tracejado=True)
    return alcanca


def perna_lobo_lado(v, P, x, longe=False):
    k = P["coxa"]
    quadril, joelho = (x, Y_QUADRIL), (x - 0.22, Y_JOELHO)
    n = ((joelho[0] - quadril[0]), (joelho[1] - quadril[1]))
    nl = math.hypot(*n)
    tornoz = (x, 0.17)
    jarrete = (tornoz[0] - n[0] / nl * 0.43, tornoz[1] - n[1] / nl * 0.43)
    claro, escuro = cor("casco", longe), cor("escuro", longe)
    v.barra(quadril, joelho, k, claro, 0.04)
    v.barra(joelho, jarrete, k * 0.55, escuro, 0.02)
    v.barra(jarrete, tornoz, k * 0.8, claro, 0.03)
    v.barra((jarrete[0] + 0.07, jarrete[1] - 0.02), (tornoz[0] + 0.08, tornoz[1] + 0.06), 0.035, COR["laranja"]
            if not longe else COR["laranja2"], 0.01)  # o amortecedor
    v.circ(joelho, k * 0.42, escuro)
    v.circ(joelho, k * 0.2, cor("laranja", longe))
    v.circ(jarrete, k * 0.3, escuro)
    v.poli([(x + 0.16, 0.0), (x + 0.12, 0.14), (x - 0.04, 0.17), (x - 0.24, 0.06), (x - 0.26, 0.0)], claro)
    v.circ(tornoz, k * 0.3, escuro)


def corpo_lado(v, P, x0):
    """O corpo de lado, mirando o fuzil para a esquerda: o tronco virado 25° (o ombro de apoio à frente)."""
    sx, (pw, pd) = P["ombro"], P["peito"]
    th = math.radians(25)
    S_tiro = (x0 + sx * math.sin(th), Y_OMBRO)  # o ombro do gatilho, atrás (longe)
    S_apoio = (x0 - sx * math.sin(th), Y_OMBRO)
    rx = 0.08
    coronha_z = -sx * math.sin(th) + pd * 0.35
    y_f = Y_OMBRO + 0.06
    coronha = (x0 - coronha_z, y_f)
    mw, mh, md = P["mochila"]
    # o braço do gatilho, longe
    dz_t = sx * math.cos(th) - rx
    a_t = math.sqrt(max(P["braco"] ** 2 - (dz_t * 0.5) ** 2, 0.01))
    cabo, frente = (coronha[0] - 0.43, y_f - 0.13), (coronha[0] - 0.87, y_f - 0.11)
    perna_lobo_lado(v, P, x0 + 0.03, longe=True)
    Pl = dict(P)
    Pl["braco"] = a_t
    ok_t = braco_recon(v, Pl, S_tiro, cabo, 1, longe=True)
    # a mochila, o tronco e a perna de cá
    v.caixa(x0 + pd / 2 + md / 2, 1.82, md, mh, COR["casco2"], 0.04)
    v.poli([(x0 - pd / 2, 1.45), (x0 - pd / 2 - 0.02, 1.9), (x0 - pd * 0.3, 1.98), (x0 + pd / 2, 1.98),
            (x0 + pd / 2, 1.45), (x0 + P["cintura"] * 0.4, Y_CINTURA), (x0 - P["cintura"] * 0.4, Y_CINTURA)],
           COR["casco"])
    v.poli([(x0 - pd / 2 + 0.05, 1.5), (x0 - pd / 2 + 0.12, 1.5), (x0 + 0.02, 1.88), (x0 - 0.05, 1.88)],
           COR["laranja"], contorno=False)
    if P.get("espinha"):
        for k in range(4):
            v.caixa(x0 + 0.06, Y_CINTURA - 0.02 - k * 0.05, 0.1, 0.035, COR["escuro"], 0.01)
    else:
        v.caixa(x0, Y_CINTURA - 0.05, P["cintura"] * 0.75, 0.14, COR["escuro"], 0.03)
    v.caixa(x0, Y_QUADRIL, P["cintura"] * 0.8, 0.14, COR["casco"], 0.03)
    perna_lobo_lado(v, P, x0 - 0.03)
    ow, oh = P["ombreira"]
    oc = (x0 + (0.04 if P.get("ombreira_no_peito") else 0.0), Y_OMBRO + 0.08)
    ok_a = braco_recon(v, P, S_apoio, frente, 1)
    fuzil(v, coronha, 180.0)
    v.circ(frente, P["mao"] * 0.42, COR["escuro"])  # a mão de apoio, embaixo da proteção do cano
    # a cabeça olhando pela mira
    cw, ch = P["cabeca"]
    v.barra((x0 + 0.02, 1.98), (x0 - 0.02, 2.13), 0.09, COR["escuro"], 0.02)
    v.caixa(x0 - 0.04, 2.24, cw * 0.95, ch, COR["casco"], 0.04, rot=-6)
    v.circ((x0 - 0.04 - cw * 0.47, 2.22), ch * 0.24, COR["escuro2"])
    v.circ((x0 - 0.04 - cw * 0.47, 2.22), ch * 0.1, COR["azul"], brilho=True)
    v.linha((x0 + 0.1, 2.36), (x0 + 0.16, 2.6), "#8a8d94", 2)
    v.caixa(oc[0], oc[1], ow * 0.9, oh, COR["casco"], 0.05)
    v.poli([(oc[0] - ow * 0.3, oc[1] - oh * 0.4), (oc[0] - ow * 0.15, oc[1] - oh * 0.4),
            (oc[0] + ow * 0.05, oc[1] + oh * 0.4), (oc[0] - ow * 0.1, oc[1] + oh * 0.4)], AZUL_FAIXA, contorno=False)
    return ok_t and ok_a


def corpo_frente(v, P, x0):
    """O corpo de frente, com o fuzil em diagonal na frente do peito (pronto para mirar), as duas mãos nele."""
    sx, (pw, pd) = P["ombro"], P["peito"]
    mw, mh, md = P["mochila"]
    v.caixa(x0, 1.84, mw, mh, COR["casco2"], 0.05)  # a mochila, atrás
    v.linha((x0 + mw * 0.35, 2.1), (x0 + mw * 0.38, 2.5), "#8a8d94", 2)
    for s in (-1, 1):
        q = x0 + s * P["quadril"]
        v.caixa(q, 1.0, P["coxa"], 0.5, COR["casco"], 0.05)
        v.circ((q, Y_JOELHO), P["coxa"] * 0.42, COR["escuro"])
        v.caixa(q, Y_JOELHO, P["coxa"] * 0.7, 0.14, COR["laranja"], 0.02)
        v.caixa(q, 0.45, P["canela"], 0.5, COR["casco"], 0.04)
        v.caixa(q, 0.6, P["canela"] * 0.35, 0.3, COR["escuro"], 0.01)
        v.caixa(q + s * 0.01, 0.07, P["canela"] * 1.5, 0.14, COR["casco"], 0.04)
    v.caixa(x0, Y_QUADRIL, P["cintura"] * 1.1, 0.16, COR["casco"], 0.04)
    if P.get("espinha"):
        for k in range(3):
            v.caixa(x0, Y_CINTURA + 0.02 + k * 0.05, P["cintura"] * (0.45 - k * 0.04), 0.035, COR["escuro"], 0.01)
    else:
        v.caixa(x0, Y_CINTURA + 0.05, P["cintura"], 0.14, COR["escuro"], 0.03)
    v.poli([(x0 - pw / 2, 1.95), (x0 + pw / 2, 1.95), (x0 + pw / 2, 1.62), (x0 + P["cintura"] / 2, 1.44),
            (x0 - P["cintura"] / 2, 1.44), (x0 - pw / 2, 1.62)], COR["casco"])
    v.poli([(x0 - pw * 0.3, 1.5), (x0 - pw * 0.18, 1.5), (x0 + pw * 0.12, 1.9), (x0 + 0.0, 1.9)], COR["laranja"],
           contorno=False)
    v.poli([(x0 - pw * 0.14, 1.5), (x0 - pw * 0.02, 1.5), (x0 + pw * 0.28, 1.9), (x0 + pw * 0.16, 1.9)], AZUL_FAIXA,
           contorno=False)
    cw, ch = P["cabeca"]
    v.barra((x0, 1.95), (x0, 2.12), 0.12, COR["escuro"], 0.02)
    v.caixa(x0, 2.24, cw, ch, COR["casco"], 0.05)
    for dx, dy, r in ((0.0, 2.24, 0.07), (-0.13, 2.25, 0.045), (0.13, 2.25, 0.045), (0.0, 2.14, 0.04)):
        v.circ((x0 + dx * cw / 0.5, dy), r, COR["escuro2"])
        v.circ((x0 + dx * cw / 0.5, dy), r * 0.4, COR["azul"], brilho=True)
    # os braços soltos, um pouco dobrados para fora
    ok = True
    for s in (-1, 1):
        L = P["braco"] + P["ante"]
        alvo = (x0 + s * (sx + 0.07), Y_OMBRO - L * 0.97)
        ok = braco_recon(v, P, (x0 + s * sx, Y_OMBRO), alvo, s) and ok
    # a cota de ombro a ombro, em cima
    y = 2.55
    v.linha((x0 - sx, y), (x0 + sx, y), "#c9ccd3", 1.5)
    for s in (-1, 1):
        v.linha((x0 + s * sx, y - 0.05), (x0 + s * sx, y + 0.05), "#c9ccd3", 1.5)
        v.linha((x0 + s * sx, Y_OMBRO + 0.1), (x0 + s * sx, y - 0.06), "#5d626c", 1.0)
    rotulo(v, x0, y + 0.07, "%d%%" % round(200 * sx / 2.6), 14, "#c9ccd3")
    ow, oh = P["ombreira"]
    for s in (-1, 1):
        ox = x0 + s * (sx + (0.06 if P.get("ombreira_no_peito") else 0.0))
        v.caixa(ox, Y_OMBRO + 0.06, ow, oh, COR["casco"], 0.05)
        v.poli([(ox - ow * 0.35, Y_OMBRO + 0.06 - oh * 0.35), (ox - ow * 0.2, Y_OMBRO + 0.06 - oh * 0.35),
                (ox + ow * 0.05, Y_OMBRO + 0.06 + oh * 0.35), (ox - ow * 0.1, Y_OMBRO + 0.06 + oh * 0.35)],
               AZUL_FAIXA if s > 0 else COR["laranja"], contorno=False)
    return ok


def mao_no_cabo(v, c):
    """O antebraço novo e a mão de três dedos e polegar fechada no cabo de uma pistola, de lado, em escala grande:
    `c` é o pulso; o antebraço vem da direita."""
    # o antebraço: a casca blindada com o painel cinza e os riscos, o pistão por dentro e a faixa azul do pulso
    v.barra((c[0] + 0.42, c[1] + 0.03), (c[0] + 0.02, c[1]), 0.15, COR["casco"], 0.03)
    v.barra((c[0] + 0.36, c[1] - 0.075), (c[0] + 0.08, c[1] - 0.07), 0.025, COR["escuro"], 0.008)
    v.barra((c[0] + 0.2, c[1] - 0.072), (c[0] + 0.06, c[1] - 0.068), 0.012, COR["aco"], 0.004)
    v.caixa(c[0] + 0.24, c[1] + 0.025, 0.14, 0.06, COR["casco2"], 0.01)
    for k in range(3):
        v.linha((c[0] + 0.19 + k * 0.03, c[1] + 0.008), (c[0] + 0.21 + k * 0.03, c[1] + 0.045), AZUL_FAIXA, 2.5)
    v.caixa(c[0] + 0.035, c[1] + 0.002, 0.05, 0.16, AZUL_FAIXA, 0.01)
    v.circ((c[0] + 0.44, c[1] + 0.03), 0.07, COR["escuro"])
    v.circ((c[0] + 0.44, c[1] + 0.03), 0.03, COR["laranja"])
    # a pistola: o cabo inclinado, o gatilho, o corpo para a esquerda e o carregador no cabo
    g = (c[0] - 0.08, c[1] - 0.02)
    v.poli([(g[0] - 0.03, g[1] + 0.06), (g[0] + 0.04, g[1] + 0.06), (g[0] + 0.0, g[1] - 0.16),
            (g[0] - 0.07, g[1] - 0.15)], COR["escuro"])
    v.caixa(g[0] - 0.06, g[1] - 0.175, 0.07, 0.03, LATAO, 0.005)
    v.poli([(g[0] + 0.06, g[1] + 0.06), (g[0] - 0.32, g[1] + 0.06), (g[0] - 0.33, g[1] + 0.15),
            (g[0] + 0.06, g[1] + 0.15)], COR["casco"])
    v.poli([(g[0] - 0.1, g[1] + 0.06), (g[0] - 0.13, g[1] + 0.06), (g[0] - 0.1, g[1] + 0.15),
            (g[0] - 0.07, g[1] + 0.15)], COR["laranja"], contorno=False)
    v.barra((g[0] - 0.33, g[1] + 0.105), (g[0] - 0.4, g[1] + 0.105), 0.03, COR["aco"], 0.005)
    v.traco([(g[0] - 0.05, g[1] + 0.06), (g[0] - 0.08, g[1] + 0.0), (g[0] - 0.12, g[1] + 0.0),
             (g[0] - 0.12, g[1] + 0.06)], COR["escuro"], 3)
    # a palma e os dedos: o indicador no gatilho, os outros dois e o polegar fechados no cabo
    v.caixa(c[0] - 0.035, c[1] - 0.005, 0.1, 0.13, COR["escuro"], 0.025)
    v.barra((c[0] - 0.07, c[1] + 0.02), (c[0] - 0.13, c[1] + 0.02), 0.028, COR["metal"], 0.008)
    v.barra((c[0] - 0.13, c[1] + 0.02), (c[0] - 0.155, c[1] - 0.01), 0.024, COR["metal"], 0.008)
    for k in range(2):
        y = c[1] - 0.04 - k * 0.045
        v.barra((c[0] - 0.07, y), (c[0] - 0.115, y), 0.032, COR["metal"], 0.008)
        v.barra((c[0] - 0.115, y), (c[0] - 0.115, y - 0.03), 0.028, COR["metal"], 0.008)
        v.circ((c[0] - 0.07, y), 0.014, COR["escuro2"])
    v.barra((c[0] - 0.02, c[1] + 0.05), (c[0] - 0.085, c[1] + 0.085), 0.03, COR["metal"], 0.008)  # o polegar
    rotulo(v, c[0] - 0.12, c[1] - 0.28, "o dedo no gatilho", 13)


def guardadas(v, x0):
    """De costas: o fuzil preso na mochila, em diagonal, e a pistola no coldre da coxa direita."""
    P = CORPOS["m1"]
    mw, mh, md = P["mochila"]
    for s in (-1, 1):
        q = x0 + s * P["quadril"]
        v.caixa(q, 1.0, P["coxa"], 0.5, COR["casco"], 0.05)
        v.caixa(q, 0.45, P["canela"], 0.5, COR["casco"], 0.04)
        v.caixa(q, 0.07, P["canela"] * 1.5, 0.14, COR["casco"], 0.04)
        v.barra((x0 + s * P["ombro"], Y_OMBRO), (x0 + s * (P["ombro"] + 0.08), 1.1), 0.11, COR["casco"], 0.03)
    v.poli([(x0 - 0.28, 1.95), (x0 + 0.28, 1.95), (x0 + 0.28, 1.62), (x0 + 0.14, 1.44), (x0 - 0.14, 1.44),
            (x0 - 0.28, 1.62)], COR["casco"])
    v.caixa(x0, 2.24, 0.42, 0.26, COR["casco"], 0.05)
    v.caixa(x0, 1.84, mw, mh, COR["casco2"], 0.05)
    d = (0.8, -0.6)
    fuzil(v, (x0 - 0.42, 2.18), math.degrees(math.atan2(d[1], d[0])))
    for y in (1.98, 1.72):
        v.caixa(x0 + (y - 1.85) * -0.9, y, 0.1, 0.05, COR["escuro"], 0.01)
    # o coldre na coxa direita do robô (de costas, à direita de quem olha)
    q = x0 + P["quadril"] + 0.1
    v.caixa(q, 1.02, 0.1, 0.26, COR["escuro"], 0.02)
    v.caixa(q, 1.14, 0.12, 0.08, COR["casco"], 0.02)


def folha_recon_magro():
    f = Folha(1900, 1260)
    f.texto(40, 50, "RECON-01 mais magro, com arma de verdade na mão: três caminhos (doc §143)", 28, "#ffffff", "bold")
    f.texto(40, 82, "Armas com gatilho, carregador e bala; a mão não entra mais no antebraço. O fuzil é o de um pacote "
            "humano (como o da Quaternius) na escala do robô de 2,6 m, com a nossa pintura. As pernas de lobo ficam.",
            15, "#9a9ea8")
    notas = {
        "hoje": ["Ombros a 35% da altura (humano: 18%)", "e mãos 50% maiores que as de gente.",
                 "A animação humana (Mixamo) e a arma do", "pacote pedem muita correção."],
        "m1": ["Ombros a 19% da altura, quase humano.", "Peito e ombreiras pequenos, cintura fina.",
               "A animação humana cai quase sem correção;", "o mais leve dos três."],
        "m2": ["Ombros a 22%; as ombreiras grandes presas", "no peito, por cima da junta: a silhueta",
               "pesada do seu rascunho, mas o braço mexe", "como o de gente. Braços um pouco mais longos."],
        "m3": ["Ombros a 17%, braços e pernas longos,", "a espinha à mostra e a placa só no peito,",
               "antebraço e canela. Ágil e rápido; a", "mochila menor e mais alta."],
    }
    for i, nome in enumerate(["hoje", "m1", "m2", "m3"]):
        P = CORPOS[nome]
        x0 = 30 + i * 468
        f.add(f'<rect x="{x0 - 10}" y="104" width="456" height="600" rx="10" '
              f'fill="{"#2a2528" if nome == "hoje" else "#26292f"}" stroke="#33363d"/>')
        f.texto(x0 + 4, 136, P["titulo"], 21, "#ffffff", "bold")
        S = 126
        v = Vista(f, x0 + 95, 520, S)
        v.chao(-0.62, 0.62, "de frente")
        ok_f = corpo_frente(v, P, 0.0)
        v = Vista(f, x0 + 330, 520, S)
        v.chao(-1.0, 0.85, "de lado, mirando")
        ok_l = corpo_lado(v, P, 0.0)
        if nome == "hoje":
            Vista(f, x0 + 2, 520, S).regua(0, 2.6)
        for k, t in enumerate(notas[nome]):
            f.texto(x0 + 4, 590 + k * 21, t, 15, "#ffb0b0" if nome == "hoje" else "#d6d8dd")
    # embaixo: o antebraço novo e a mão, e onde as armas ficam guardadas (vale para os três)
    f.add('<rect x="20" y="720" width="1860" height="520" rx="10" fill="#26292f" stroke="#33363d"/>')
    f.texto(40, 755, "Para os três: o antebraço do seu rascunho e a mão que segura", 21, "#ffffff", "bold")
    v = Vista(f, 330, 930, 470)
    mao_no_cabo(v, (0.0, 0.0))
    v.linha((-0.55, -0.33), (-0.3, -0.33), "#5d626c", 1.5)
    X, Y = v.p(-0.3, -0.33)
    f.texto(X + 8, Y + 5, "25 cm", 13, "#7d828c")
    linhas = ["Antebraço maciço, blindado: o painel cinza com os riscos azuis,",
              "a faixa azul do pulso e o pistão por dentro, à mostra.",
              "Mão de três dedos e polegar, cada dedo com duas juntas: fecha",
              "no cabo, o indicador vai ao gatilho e a outra mão apoia na frente.",
              "A mão fica do tamanho certo para as armas do pacote."]
    for k, t in enumerate(linhas):
        f.texto(40, 1110 + k * 22, t, 15)
    f.texto(40, 790, "o antebraço e a mão, de lado", 15, "#9a9ea8")
    f.texto(1000, 790, "guardadas, de costas", 15, "#9a9ea8")
    v = Vista(f, 1180, 1160, 150)
    guardadas(v, 0.0)
    v.chao(-0.7, 0.7, "")
    linhas = ["O fuzil preso na mochila, em diagonal (trava", "magnética); a pistola no coldre da coxa direita.",
              "Trocar de arma: a mão vai às costas ou à coxa.", "Os lançadores dos ombros continuam onde estão."]
    for k, t in enumerate(linhas):
        f.texto(1430, 930 + k * 22, t, 15)
    return f


# ---------------------------------------------------------------- o RECON-01 leve, pernas de gente (doc §144)
# Referência dele: o robô batedor leve do filme Chappie (as proporções, as juntas à mostra e as placas por cima; a cara
# e as antenas dele não), com a nossa cabeça de sensores e a pintura. Medidas do jogo (2,6 m); de lado, a frente à
# esquerda.

LEVES = {
    "l1": {"titulo": "L1. O patrulheiro", "ombro": 0.24, "peito": (0.56, 0.36), "cintura": 0.24, "quadril": 0.14,
           "ombreira": (0.18, 0.14), "braco": 0.44, "ante": 0.42, "mao": 0.15, "coxa": 0.17, "canela": 0.15,
           "mochila": (0.44, 0.5, 0.2), "cabeca": (0.42, 0.26), "ante_larg": 0.11, "espinha": True, "pe": 0.36},
    "l2": {"titulo": "L2. O operário", "ombro": 0.27, "peito": (0.64, 0.42), "cintura": 0.32, "quadril": 0.16,
           "ombreira": (0.26, 0.2), "braco": 0.43, "ante": 0.42, "mao": 0.16, "coxa": 0.21, "canela": 0.19,
           "mochila": (0.52, 0.56, 0.24), "cabeca": (0.46, 0.28), "ante_larg": 0.14, "pe": 0.42, "pistoes": True},
    "l3": {"titulo": "L3. O corredor", "ombro": 0.22, "peito": (0.5, 0.32), "cintura": 0.2, "quadril": 0.13,
           "ombreira": (0.14, 0.1), "braco": 0.47, "ante": 0.45, "mao": 0.15, "coxa": 0.15, "canela": 0.13,
           "mochila": (0.38, 0.44, 0.18), "cabeca": (0.38, 0.24), "ante_larg": 0.1, "espinha": True, "pe": 0.32,
           "inclina": 8.0},
}
COXA_L, CANELA_L = 0.58, 0.55


def _dir(a):
    """A direção de um osso a `a` graus da vertical para baixo, positivo para a frente (-x)."""
    r = math.radians(a)
    return -math.sin(r), -math.cos(r)


def pe_bota(v, P, tornoz, ponta, longe=False):
    """O pé de bota de lado: `ponta` em graus, positivo com os dedos para cima."""
    L = P["pe"]
    pts = [(0.1, -0.02), (0.11, -0.12), (-L + 0.06, -0.12), (-L + 0.02, -0.07), (-L * 0.4, 0.03), (0.05, 0.05)]
    v.poli([_gira((tornoz[0] + x, tornoz[1] + y), tornoz, -ponta) for x, y in pts], cor("casco", longe))
    sola = [(0.11, -0.1), (0.11, -0.13), (-L + 0.06, -0.13), (-L + 0.04, -0.1)]
    v.poli([_gira((tornoz[0] + x, tornoz[1] + y), tornoz, -ponta) for x, y in sola], cor("borracha", longe))


def perna_gente_lado(v, P, quadril, a_coxa, dobra, ponta, longe=False):
    """A perna de gente de lado: a coxa a `a_coxa` graus da vertical (para a frente), o joelho dobrado `dobra`."""
    d1 = _dir(a_coxa)
    joelho = (quadril[0] + d1[0] * COXA_L, quadril[1] + d1[1] * COXA_L)
    d2 = _dir(a_coxa - dobra)
    tornoz = (joelho[0] + d2[0] * CANELA_L, joelho[1] + d2[1] * CANELA_L)
    claro, escuro = cor("casco", longe), cor("escuro", longe)
    v.barra(quadril, joelho, P["coxa"] * 0.55, escuro, 0.02)  # o osso
    a = (quadril[0] + d1[0] * 0.08, quadril[1] + d1[1] * 0.08)
    b = (quadril[0] + d1[0] * 0.46, quadril[1] + d1[1] * 0.46)
    v.barra(a, b, P["coxa"], claro, 0.04)  # a placa da coxa
    v.barra(joelho, tornoz, P["canela"] * 0.5, escuro, 0.02)
    a = (joelho[0] + d2[0] * 0.1, joelho[1] + d2[1] * 0.1)
    b = (joelho[0] + d2[0] * 0.44, joelho[1] + d2[1] * 0.44)
    v.barra((a[0] - d2[1] * 0.02, a[1] + d2[0] * 0.02), (b[0] - d2[1] * 0.02, b[1] + d2[0] * 0.02), P["canela"], claro,
            0.04)  # a canela, a placa na frente
    if P.get("pistoes"):
        v.barra((joelho[0] + 0.05, joelho[1] - 0.06), (tornoz[0] + 0.06, tornoz[1] + 0.1), 0.035,
                cor("laranja", longe), 0.01)  # o pistão da panturrilha
    v.circ(joelho, P["coxa"] * 0.4, escuro)
    v.circ(joelho, P["coxa"] * 0.18, cor("laranja", longe))
    v.circ(tornoz, P["canela"] * 0.38, escuro)
    pe_bota(v, P, tornoz, ponta, longe)


def braco_solto(v, P, ombro, ang, dobra, longe=False):
    """Um braço solto de lado, balançando: o braço a `ang` graus da vertical (para a frente), o cotovelo dobrado."""
    d1 = _dir(ang)
    E = (ombro[0] + d1[0] * P["braco"], ombro[1] + d1[1] * P["braco"])
    d2 = _dir(ang + dobra)
    H = (E[0] + d2[0] * (P["ante"] + P["mao"] * 0.35), E[1] + d2[1] * (P["ante"] + P["mao"] * 0.35))
    braco_recon(v, P, ombro, H, 1 if ang >= 0 else -1, longe)


def armas_costas_lado(v, x0, longe=True):
    """As duas armas grandes nas costas, de lado (o genérico das folhas dos corpos)."""
    fuzil(v, (x0 + 0.3, 2.2), -118.0, longe=True)
    fuzil(v, (x0 + 0.42, 2.12), -106.0, longe=True, tipo="pesada")


def corpo_leve_lado(v, P, x0):
    """De lado, andando: a perna de cá à frente pisando com o calcanhar, a de lá atrás empurrando; os braços
    balançam pouco (o peso)."""
    inc = P.get("inclina", 0.0)
    q = (x0, 1.19)
    sx, (pw, pd) = P["ombro"], P["peito"]
    topo = (x0 - math.tan(math.radians(inc)) * 0.6, Y_OMBRO)
    perna_gente_lado(v, P, q, -16, 18, -20, longe=True)
    braco_solto(v, P, (topo[0] + 0.03, Y_OMBRO), 12, 22, longe=True)
    mw, mh, md = P["mochila"]
    v.caixa(topo[0] + pd / 2 + md / 2, 1.84, md, mh, COR["casco2"], 0.04)
    if P.get("espinha"):
        for k in range(4):
            v.caixa(x0 + 0.05 - k * 0.01, Y_CINTURA - 0.04 + k * 0.06, 0.1, 0.04, COR["escuro"], 0.01)
    else:
        v.caixa(x0, Y_CINTURA + 0.02, P["cintura"] * 0.8, 0.2, COR["escuro"], 0.03)
    v.poli([(topo[0] - pd / 2, 1.5), (topo[0] - pd / 2 - 0.02, 1.9), (topo[0] - pd * 0.3, 1.98),
            (topo[0] + pd / 2, 1.98), (topo[0] + pd / 2, 1.5), (topo[0] + pd * 0.2, 1.44),
            (topo[0] - pd * 0.3, 1.44)], COR["casco"])
    v.poli([(topo[0] - pd / 2 + 0.05, 1.52), (topo[0] - pd / 2 + 0.12, 1.52), (topo[0] + 0.02, 1.88),
            (topo[0] - 0.05, 1.88)], COR["laranja"], contorno=False)
    v.caixa(x0, Y_QUADRIL + 0.02, pd * 0.8, 0.16, COR["casco"], 0.03)
    perna_gente_lado(v, P, q, 20, 4, 8)
    cw, ch = P["cabeca"]
    v.barra((topo[0] + 0.02, 1.98), (topo[0] - 0.02, 2.12), 0.09, COR["escuro"], 0.02)
    v.caixa(topo[0] - 0.05, 2.23, cw * 0.95, ch, COR["casco"], 0.04)
    v.circ((topo[0] - 0.05 - cw * 0.47, 2.21), ch * 0.24, COR["escuro2"])
    v.circ((topo[0] - 0.05 - cw * 0.47, 2.21), ch * 0.1, COR["azul"], brilho=True)
    v.linha((topo[0] + 0.1, 2.35), (topo[0] + 0.15, 2.6), "#8a8d94", 2)
    braco_solto(v, P, (topo[0] - 0.02, Y_OMBRO), -14, 26)
    ow, oh = P["ombreira"]
    v.caixa(topo[0] - 0.02, Y_OMBRO + 0.07, ow * 0.9, oh, COR["casco"], 0.04)


def pernas_gente_frente(v, P, x0, coldre=None):
    """As pernas de gente de frente (ou de costas), com o coldre da pistola na coxa do lado `coldre` (-1 ou 1)."""
    for s in (-1, 1):
        q = x0 + s * P["quadril"]
        v.caixa(q, 0.96, P["coxa"] * 0.5, 0.56, COR["escuro"], 0.02)
        v.caixa(q, 1.02, P["coxa"], 0.38, COR["casco"], 0.05)
        v.circ((q, 0.68), P["coxa"] * 0.4, COR["escuro"])
        v.circ((q, 0.68), P["coxa"] * 0.18, COR["laranja"])
        v.caixa(q, 0.4, P["canela"] * 0.5, 0.5, COR["escuro"], 0.02)
        v.caixa(q, 0.42, P["canela"], 0.36, COR["casco"], 0.04)
        if P.get("pistoes"):
            v.caixa(q + s * P["canela"] * 0.55, 0.4, 0.035, 0.34, COR["laranja"], 0.01)
        v.caixa(q + s * 0.01, 0.07, P["canela"] * 1.4, 0.14, COR["casco"], 0.04)
        v.caixa(q + s * 0.01, 0.01, P["canela"] * 1.45, 0.03, COR["borracha"], 0.01)
        if coldre == s:
            c = q + s * (P["coxa"] * 0.5 + 0.05)
            v.caixa(c, 1.0, 0.1, 0.3, "#2b2c30", 0.02)
            v.caixa(c, 1.14, 0.08, 0.1, "#2b2c30", 0.02)  # o cabo da pistola
            v.caixa(c, 1.06, 0.12, 0.03, "#ee7c2c", 0.005)


def tronco_frente(v, P, x0, costas=False):
    sx, (pw, pd) = P["ombro"], P["peito"]
    v.caixa(x0, Y_QUADRIL, P["cintura"] * 1.15, 0.16, COR["casco"], 0.04)
    if P.get("espinha"):
        for k in range(3):
            v.caixa(x0, Y_CINTURA + 0.02 + k * 0.05, P["cintura"] * (0.5 - k * 0.05), 0.035, COR["escuro"], 0.01)
    else:
        v.caixa(x0, Y_CINTURA + 0.06, P["cintura"], 0.16, COR["escuro"], 0.03)
    v.poli([(x0 - pw / 2, 1.95), (x0 + pw / 2, 1.95), (x0 + pw / 2, 1.62), (x0 + P["cintura"] / 2, 1.44),
            (x0 - P["cintura"] / 2, 1.44), (x0 - pw / 2, 1.62)], COR["casco"])
    if not costas:
        v.poli([(x0 - pw * 0.3, 1.5), (x0 - pw * 0.18, 1.5), (x0 + pw * 0.12, 1.9), (x0, 1.9)], COR["laranja"],
               contorno=False)
        v.poli([(x0 - pw * 0.14, 1.5), (x0 - pw * 0.02, 1.5), (x0 + pw * 0.28, 1.9), (x0 + pw * 0.16, 1.9)],
               AZUL_FAIXA, contorno=False)
    cw, ch = P["cabeca"]
    v.barra((x0, 1.95), (x0, 2.12), 0.12, COR["escuro"], 0.02)
    v.caixa(x0, 2.24, cw, ch, COR["casco"], 0.05)
    if not costas:
        for dx, dy, r in ((0.0, 2.24, 0.07), (-0.13, 2.25, 0.045), (0.13, 2.25, 0.045), (0.0, 2.14, 0.04)):
            v.circ((x0 + dx * cw / 0.5, dy), r, COR["escuro2"])
            v.circ((x0 + dx * cw / 0.5, dy), r * 0.4, COR["azul"], brilho=True)
    v.linha((x0 + cw * 0.35 * (-1 if costas else 1), 2.36), (x0 + cw * 0.4 * (-1 if costas else 1), 2.6), "#8a8d94", 2)


def ombreiras_frente(v, P, x0):
    ow, oh = P["ombreira"]
    for s in (-1, 1):
        ox = x0 + s * P["ombro"]
        v.caixa(ox, Y_OMBRO + 0.05, ow, oh, COR["casco"], 0.04)


def corpo_leve_frente(v, P, x0):
    """De frente, parado, com a pistola na coxa direita."""
    mw, mh, md = P["mochila"]
    v.caixa(x0, 1.84, mw, mh, COR["casco2"], 0.05)
    pernas_gente_frente(v, P, x0, coldre=-1)  # a direita do robô fica à esquerda de quem olha
    tronco_frente(v, P, x0)
    sx = P["ombro"]
    for s in (-1, 1):
        L = P["braco"] + P["ante"]
        braco_recon(v, P, (x0 + s * sx, Y_OMBRO), (x0 + s * (sx + 0.06), Y_OMBRO - L * 0.97), s)
    ombreiras_frente(v, P, x0)
    y = 2.62
    v.linha((x0 - sx, y), (x0 + sx, y), "#c9ccd3", 1.5)
    for s in (-1, 1):
        v.linha((x0 + s * sx, y - 0.05), (x0 + s * sx, y + 0.05), "#c9ccd3", 1.5)
    rotulo(v, x0, y + 0.07, "%d%%" % round(200 * sx / 2.6), 14, "#c9ccd3")


# ---- as duas armas grandes nas costas: três jeitos (de costas; a direita do robô à direita de quem olha)

class _Cinza:
    """Desenha o corpo em cinza liso, para o suporte e as armas (na cor) aparecerem por cima."""
    TROCA = {"casco": "#5b606a", "casco2": "#4f545d", "escuro": "#3b3f47", "escuro2": "#33363d", "laranja": "#5b606a",
             "laranja2": "#4f545d", "borracha": "#2e3137", "metal": "#4f545d", "aco": "#5b606a"}

    def __enter__(self):
        global AZUL_FAIXA
        self.antes = dict(COR)
        self.azul = AZUL_FAIXA
        COR.update(self.TROCA)
        AZUL_FAIXA = "#5b606a"

    def __exit__(self, *a):
        global AZUL_FAIXA
        COR.clear()
        COR.update(self.antes)
        AZUL_FAIXA = self.azul


def costas_leve(v, P, x0, braco_dir=None, armas=None):
    """O corpo de costas, em cinza. `armas(v)` desenha as armas e o suporte (na cor) por cima da mochila;
    `braco_dir` é para onde vai a mão direita (senão, solta)."""
    with _Cinza():
        _costas_corpo(v, P, x0)
    if armas:
        armas(v)
    sx = P["ombro"]
    L = P["braco"] + P["ante"]
    with _Cinza():
        alvo = braco_dir or (x0 + sx + 0.06, Y_OMBRO - L * 0.97)
        braco_recon(v, P, (x0 + sx, Y_OMBRO), alvo, 1)
        ombreiras_frente(v, P, x0)
    if braco_dir:
        v.circ(braco_dir, P["mao"] * 0.42, "#e8eaee")  # a mão que pega, em destaque


def _costas_corpo(v, P, x0):
    pernas_gente_frente(v, P, x0, coldre=1)
    tronco_frente(v, P, x0, costas=True)
    mw, mh, md = P["mochila"]
    v.caixa(x0, 1.82, mw, mh, COR["casco2"], 0.05)
    for k in range(3):
        v.linha((x0 - mw * 0.3, 1.7 + k * 0.05), (x0 - mw * 0.1, 1.7 + k * 0.05), COR["escuro"], 2)
    sx = P["ombro"]
    L = P["braco"] + P["ante"]
    braco_recon(v, P, (x0 - sx, Y_OMBRO), (x0 - sx - 0.06, Y_OMBRO - L * 0.97), -1)


def trava(v, c, ang=0.0, larg=0.16):
    v.caixa(c[0], c[1], larg, 0.07, COR["escuro"], 0.015, rot=ang)
    v.caixa(c[0], c[1], larg * 0.6, 0.025, COR["azul"], 0.005, rot=ang, brilho=True)


def suporte_x(v, x0, falta=None):
    """C1: duas placas magnéticas na mochila e as armas em X. A de cima sai por cima do ombro direito; a de baixo,
    pela cintura do lado direito."""
    if falta != "a":
        fuzil(v, (x0 + 0.36, 2.3), -128.0)
    if falta != "b":
        fuzil(v, (x0 + 0.42, 1.36), 145.0, tipo="pesada")
    trava(v, (x0 + 0.02, 1.93), -52)
    trava(v, (x0 - 0.02, 1.62), 35)


def suporte_giro(v, x0, girando=False):
    """C2: um disco com duas travas no meio da mochila; as armas em pé, a coronha para cima. Na troca o disco gira
    180° e põe a escolhida atrás do ombro direito."""
    g = 25.0 if girando else 0.0
    c = (x0, 1.82)
    for lado, tipo in ((1, "fuzil"), (-1, "pesada")):
        topo = _gira((x0 + lado * 0.17, 2.36), c, g)
        fuzil(v, topo, -90.0 + g, tipo=tipo)
    v.circ(c, 0.13, COR["escuro"])
    v.circ(c, 0.09, COR["laranja"])
    v.circ(c, 0.035, COR["escuro2"])
    for lado in (1, -1):
        trava(v, _gira((x0 + lado * 0.17, 1.92), c, g), 90.0 + g, 0.12)
    if girando:
        v.traco([(c[0] + 0.24 * math.cos(math.radians(a)), c[1] + 0.24 * math.sin(math.radians(a)))
                 for a in range(200, 341, 10)], "#c9ccd3", 2.0)
        fim = (c[0] + 0.24 * math.cos(math.radians(342)), c[1] + 0.24 * math.sin(math.radians(342)))
        v.poli([(fim[0] - 0.05, fim[1] + 0.03), (fim[0] + 0.02, fim[1] + 0.03), (fim[0], fim[1] - 0.04)], "#c9ccd3",
               contorno=False)


def suporte_braco(v, x0, entregando=False):
    """C3: um braço curto de duas juntas na mochila; as armas deitadas uma sobre a outra, o cabo para a direita. Na
    troca, o braço leva a escolhida para o lado direito e entrega o cabo na mão, na altura da cintura."""
    piv = (x0 + 0.2, 1.66)
    if not entregando:
        fuzil(v, (x0 + 0.62, 2.02), 180.0)
        fuzil(v, (x0 + 0.64, 1.74), 180.0, tipo="pesada")
        v.barra(piv, (x0 + 0.1, 1.9), 0.06, COR["escuro"], 0.015)
        v.circ(piv, 0.05, COR["laranja"])
        trava(v, (x0 + 0.1, 1.9), 90, 0.12)
    else:
        fuzil(v, (x0 + 0.64, 1.74), 180.0, tipo="pesada")
        j = (x0 + 0.52, 1.52)
        pega = (x0 + 0.66, 1.38)
        v.barra(piv, j, 0.06, COR["escuro"], 0.015)
        v.barra(j, pega, 0.05, COR["escuro"], 0.015)
        v.circ(piv, 0.05, COR["laranja"])
        v.circ(j, 0.045, COR["laranja"])
        fuzil(v, (x0 + 0.42, 1.95), -72.0)
        trava(v, pega, 18, 0.12)


def folha_recon_leve():
    f = Folha(1900, 1360)
    f.texto(40, 50, "RECON-01 leve, pernas de gente, duas armas nas costas (doc §144)", 28, "#ffffff", "bold")
    f.texto(40, 82, "Referência: o robô batedor do filme Chappie (as proporções, as juntas à mostra e as placas por cima; a "
            "cara e as antenas dele não), com a nossa cabeça de sensores e a pintura. 2,6 m no jogo.", 15, "#9a9ea8")
    notas = {
        "l1": ["Proporção de gente (ombros a 18%), a espinha", "à mostra na cintura, placas finas por cima",
               "das juntas. O mais perto da referência."],
        "l2": ["Um pouco mais largo (21%), barriga blindada,", "botas grandes e os pistões laranja nas canelas:",
               "o peso de máquina à mostra."],
        "l3": ["O mais esguio (17%): braços e pernas longos,", "placas mínimas, o tronco inclinado para a",
               "frente; o mais rápido de ver."],
    }
    for i, nome in enumerate(["l1", "l2", "l3"]):
        P = LEVES[nome]
        x0 = 30 + i * 625
        f.add(f'<rect x="{x0 - 10}" y="104" width="612" height="560" rx="10" fill="#26292f" stroke="#33363d"/>')
        f.texto(x0 + 4, 136, P["titulo"], 21, "#ffffff", "bold")
        S = 128
        v = Vista(f, x0 + 140, 540, S)
        v.chao(-0.75, 0.75, "de frente (a pistola na coxa direita)")
        corpo_leve_frente(v, P, 0.0)
        v = Vista(f, x0 + 430, 540, S)
        v.chao(-1.0, 1.05, "de lado, andando")
        corpo_leve_lado(v, P, 0.0)
        if i == 0:
            Vista(f, x0 + 4, 540, S).regua(0, 2.6)
        for k, t in enumerate(notas[nome]):
            f.texto(x0 + 4, 600 + k * 21, t, 15)
    # embaixo: as duas armas nas costas
    P = LEVES["l1"]
    sx = P["ombro"]
    jeitos = [
        ("C1. Placas magnéticas em X",
         lambda v: costas_leve(v, P, 0.0, armas=lambda w: suporte_x(w, 0.0)),
         lambda v: costas_leve(v, P, 0.0, braco_dir=(0.33, 2.1), armas=lambda w: suporte_x(w, 0.0)),
         ["Duas placas na mochila seguram as armas em X.", "Uma sai por cima do ombro direito; a outra, pela",
          "cintura do lado direito, como espada nas costas.", "Sem peça móvel: a mão faz o trabalho."]),
        ("C2. Disco giratório",
         lambda v: costas_leve(v, P, 0.0, armas=lambda w: suporte_giro(w, 0.0)),
         lambda v: costas_leve(v, P, 0.0, braco_dir=(0.22, 2.22), armas=lambda w: suporte_giro(w, 0.0, True)),
         ["Um disco com duas travas no meio da mochila;", "as armas em pé, coronha para cima. Na troca o",
          "disco gira 180° e põe a escolhida atrás do", "ombro direito; a mão pega por cima e devolve."]),
        ("C3. Braço de entrega",
         lambda v: costas_leve(v, P, 0.0, armas=lambda w: suporte_braco(w, 0.0)),
         lambda v: costas_leve(v, P, 0.0, braco_dir=(0.52, 1.36), armas=lambda w: suporte_braco(w, 0.0, True)),
         ["Um braço curto de duas juntas na mochila; as", "armas deitadas uma sobre a outra. Na troca ele",
          "leva a escolhida para o lado e entrega o cabo", "na mão, na cintura. O mais mecânico de ver."]),
    ]
    for i, (titulo, parado, trocando, linhas) in enumerate(jeitos):
        x0 = 30 + i * 625
        f.add(f'<rect x="{x0 - 10}" y="684" width="612" height="560" rx="10" fill="#26292f" stroke="#33363d"/>')
        f.texto(x0 + 4, 716, titulo, 21, "#ffffff", "bold")
        S = 120
        v = Vista(f, x0 + 150, 1110, S)
        v.chao(-0.85, 0.85, "guardadas, de costas")
        parado(v)
        v = Vista(f, x0 + 445, 1110, S)
        v.chao(-0.85, 0.95, "trocando")
        trocando(v)
        for k, t in enumerate(linhas):
            f.texto(x0 + 4, 1170 + k * 21, t, 15)
    linhas = [
        "O andar: de gente, com o pé inteiro no chão, mas com peso. A passada é mais curta e firme, a bacia afunda a cada "
        "pisada (o tranco da §141), os braços balançam pouco e o tronco quase não gira.",
        "Com as pernas de gente, o andar e a corrida da Mixamo também servem: mais lentos e com o tranco por cima. A "
        "pistola fica na coxa direita; as armas grandes, nas costas, uma de cada vez na mão.",
    ]
    for k, t in enumerate(linhas):
        f.texto(40, 1290 + k * 24, t, 15)
    return f


def salvar(folha, nome):
    os.makedirs(SAIDA, exist_ok=True)
    svg = os.path.join(SAIDA, nome + ".svg")
    png = os.path.join(SAIDA, nome + ".png")
    with open(svg, "w") as arq:
        arq.write(folha.svg())
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    f"--screenshot={png}", f"--window-size={folha.w},{folha.h}", "file://" + svg],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


if __name__ == "__main__":
    import sys
    FOLHAS = {"assalto": (folha_assalto, "rascunho2d_assalto"), "cerco": (folha_cerco, "rascunho2d_cerco"),
              "seis": (folha_seis, "rascunho2d_seis_patas"), "robotico": (folha_robotico, "rascunho2d_robotico"),
              "rodas": (folha_rodas, "rascunho2d_rodas"),
              "tres_rodas": (folha_tres_rodas, "rascunho2d_tres_rodas"),
              "seis_rodas": (folha_seis_rodas, "rascunho2d_seis_rodas"), "caca": (folha_caca, "rascunho2d_caca"),
              "predio_maquinas": (folha_predio_maquinas, "rascunho2d_predio_maquinas"),
              "arma_perto": (folha_arma_perto, "rascunho2d_arma_perto"),
              "recon_magro": (folha_recon_magro, "rascunho2d_recon_magro"),
              "recon_leve": (folha_recon_leve, "rascunho2d_recon_leve")}
    for nome in sys.argv[1:] or list(FOLHAS):
        fazer, arquivo = FOLHAS[nome]
        salvar(fazer(), arquivo)
