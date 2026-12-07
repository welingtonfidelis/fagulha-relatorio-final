#!/usr/bin/env python3
"""A sonda com todas as armas e equipamentos (relatório §152 e §153): um rascunho de lugar, não de arte.

Ele pediu para ver como ficaria a sonda com tudo instalado, para escolher as armas da proposta (docs/PLANO-SONDA.md,
P2) e decidir se tudo se soma ou se o corpo tem encaixes. Pela regra dele (a arte vem por último), é o corpo R1 da
§58 com as pontas de ferrugem da §149 e as peças novas em blocos simples, numeradas. Na §153, a pedido dele: o
chassi mais comprido, com o drone encaixado atrás e os morteiros em volta dele; a torre de guarda aranha na
traseira; e os dois drones de apoio nas laterais de trás.

Saída: tools/capturas/rascunho2d_sonda_armada.svg/.png. Rodar: python3 tools/rascunho_sonda.py
Medidas em metros, y para cima, o chão em 0. De lado, a frente fica à esquerda (-x).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rascunhos_2d as R  # noqa: E402
from rascunhos_2d import COR, Folha, Vista, _lerp, _proj, canhao_lado, cor, elipse, listras, salvar  # noqa: E402

FERRUGEM = "#8f4a26"
FERRUGEM2 = "#6a381e"
VERMELHO = "#c8432b"
NUM = "#ee7c2c"


def pe_sonda(v, tipo, p, longe=False, cravada=False):
    """A ponta da pata da sonda (§149.1): a viga do casco que afina, a junta escura e o bloco de ferrugem."""
    F = _proj(tipo, p.F)
    if tipo == "cima":
        v.caixa(F[0], F[1], 0.2, 0.24, cor("casco", longe), 0.03)
        v.caixa(F[0], F[1], 0.14, 0.17, FERRUGEM2 if longe else FERRUGEM, 0.02)
        return
    A = _proj(tipo, p.A)
    x = F[0]
    v.poli([(A[0] - 0.1, A[1] - 0.04), (A[0] + 0.1, A[1] - 0.04), (x + 0.075, 0.16), (x - 0.075, 0.16)],
           cor("casco", longe))
    v.linha((A[0] + 0.03, A[1] - 0.1), (x + 0.03, 0.22), COR["escuro2"], 2)  # o rasgo de fora
    v.caixa(x, 0.155, 0.17, 0.03, cor("escuro", longe), 0.0)
    v.caixa(x, 0.075, 0.165, 0.15, FERRUGEM2 if longe else FERRUGEM, 0.015)
    v.junta(A, 0.08, longe)


R.pe_garras = pe_sonda  # as patas do R1 com os pés da sonda


def marca(v, n, ponto, dx, dy):
    """O número `n` de uma peça: um círculo laranja a `dx, dy` pixels do `ponto` (em metros), com o fio até ele."""
    X, Y = v.p(*ponto)
    x, y = X + dx, Y + dy
    v.f.add(f'<line x1="{X:.1f}" y1="{Y:.1f}" x2="{x:.1f}" y2="{y:.1f}" stroke="{NUM}" stroke-width="1.6" '
            f'opacity="0.85"/>')
    v.f.add(f'<circle cx="{X:.1f}" cy="{Y:.1f}" r="3.5" fill="{NUM}"/>')
    v.f.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="14" fill="#202227" stroke="{NUM}" stroke-width="2.2"/>')
    v.f.texto(x, y + 5.5, str(n), 15, "#ffffff", "bold", "middle")


def tracejado(v, pts, c="#cfd3da", larg=1.6):
    v.traco(pts, c, larg, tracejado=True, fechado=True, opac=0.8)


# ---------------------------------------------------------------- as peças

def drone(v, c, e=1.0, tudo=True):
    """O drone escaneador (a esfera cinza da P1), com as três melhorias dele: a casca, o prato e a bobina."""
    x, y = c
    if tudo:  # a bobina do pulso, em volta do anel
        elipse(v, (x, y - 0.01 * e), 0.4 * e, 0.075 * e, COR["laranja2"])
    elipse(v, (x, y - 0.01 * e), 0.33 * e, 0.055 * e, COR["escuro"])
    elipse(v, (x, y), 0.2 * e, 0.15 * e, "#a3a5a8")
    if tudo:  # a casca do drone reforçado
        v.poli([(x - 0.2 * e, y + 0.02 * e), (x - 0.15 * e, y + 0.12 * e), (x, y + 0.16 * e), (x + 0.15 * e, y + 0.12 * e),
                (x + 0.2 * e, y + 0.02 * e), (x + 0.1 * e, y + 0.06 * e), (x - 0.1 * e, y + 0.06 * e)], "#7d7f84")
        for k in (-1, 1):
            v.circ((x + k * 0.1 * e, y + 0.09 * e), 0.012 * e, COR["escuro"], contorno=False)
        # o prato do escâner rápido, em cima
        v.barra((x + 0.05 * e, y + 0.15 * e), (x + 0.08 * e, y + 0.27 * e), 0.025 * e, COR["metal"], 0.0)
        v.poli([(x - 0.02 * e, y + 0.31 * e), (x + 0.18 * e, y + 0.24 * e), (x + 0.15 * e, y + 0.29 * e),
                (x + 0.06 * e, y + 0.33 * e)], COR["aco"])
    v.circ((x - 0.15 * e, y - 0.05 * e), 0.045 * e, COR["azul"], brilho=True)


def mina(v, x, y=0.0):
    v.caixa(x, y + 0.04, 0.3, 0.08, COR["escuro"], 0.03)
    v.caixa(x, y + 0.09, 0.18, 0.04, COR["metal"], 0.01)
    v.circ((x, y + 0.12), 0.025, "#ff5a3c", brilho=True)


def lanca_chamas(v, y0):
    """O tanque embaixo da cápsula e o bico no queixo, com a chama piloto."""
    v.caixa(-0.85, y0 - 0.2, 0.72, 0.22, VERMELHO, 0.1)
    for k in range(3):
        v.caixa(-1.1 + k * 0.25, y0 - 0.2, 0.03, 0.22, COR["escuro"], 0.0, contorno=False)
    v.traco([(-0.5, y0 - 0.26), (-0.3, y0 - 0.36), (-0.1, y0 - 0.32)], COR["escuro2"], 4)
    v.barra((-1.2, y0 - 0.22), (-1.62, y0 - 0.34), 0.08, COR["escuro"], 0.01)
    v.barra((-1.55, y0 - 0.32), (-1.72, y0 - 0.37), 0.1, COR["metal"], 0.01)
    v.circ((-1.78, y0 - 0.38), 0.04, COR["fogo"], brilho=True)


def blindagem(v, y0):
    """As placas por cima do motor e da cápsula."""
    v.caixa(0.0, y0 - 0.38, 1.12, 0.34, "#a9a7a0", 0.05)
    for x in (-0.45, -0.15, 0.15, 0.45):
        v.circ((x, y0 - 0.25), 0.02, COR["escuro"], contorno=False)
        v.circ((x, y0 - 0.51), 0.02, COR["escuro"], contorno=False)
    v.caixa(-0.82, y0 + 0.3, 1.15, 0.14, "#a9a7a0", 0.03)
    for k in range(5):
        v.circ((-1.3 + k * 0.24, y0 + 0.3), 0.018, COR["escuro"], contorno=False)


def aranha(v, x, estado, longe=False):
    """A torre de guarda aranha (ideia dele, §153): seis patinhas, o corpo baixo e a metralhadora curta em cima.
    `estado`: "andando", "cravada" (patas abertas e pontas no chão) ou "guardada" (patas dobradas por cima)."""
    h = {"andando": 0.5, "cravada": 0.3, "guardada": 0.3}[estado]
    abre = {"andando": 0.55, "cravada": 0.78, "guardada": 0.0}[estado]
    # as patas de trás (escuras) e as da frente
    for lado, escura in ((1, True), (-1, False)):
        for k, dx in enumerate((-0.18, 0.0, 0.18)):
            quadril = (x + dx, h)
            c = COR["metal2"] if escura else COR["metal"]
            if estado == "guardada":
                joelho = (x + dx * 1.6, h + 0.3)
                ponta = (x + dx * 0.6, h + 0.42)
            else:
                pe = x + dx * 1.5 + (abre if dx > 0 else -abre if dx < 0 else (0.2 if not escura else -0.2)) * 0.6
                joelho = ((quadril[0] + pe) / 2 + dx * 0.4, h + 0.24)
                ponta = (pe, -0.1 if estado == "cravada" else 0.0)
            v.barra(quadril, joelho, 0.06, c, 0.01)
            v.barra(joelho, ponta, 0.05, c, 0.01)
            v.circ(joelho, 0.03, COR["escuro"], contorno=False)
            if estado == "cravada":
                v.poli([(ponta[0] - 0.03, 0.02), (ponta[0] + 0.03, 0.02), (ponta[0], -0.12)], COR["escuro"])
    v.caixa(x, h, 0.56, 0.2, COR["casco"], 0.07)
    v.caixa(x, h - 0.04, 0.5, 0.04, COR["laranja"], 0.0, contorno=False)
    v.caixa(x + 0.02, h + 0.17, 0.3, 0.16, COR["casco"], 0.05)
    v.luz(x - 0.12, h + 0.19, 0.035, 0.08)
    v.caixa(x - 0.1, h + 0.13, 0.18, 0.09, COR["escuro"], 0.02)
    v.barra((x - 0.18, h + 0.13), (x - 0.52, h + 0.13), 0.05, COR["metal"], 0.0)


def aranha_cima(v, c, guardada=True):
    """A aranha de cima, guardada (as patas dobradas por cima do corpo)."""
    x, y = c
    for k, a in enumerate((-50, 0, 50, 130, 180, 230)):
        t = math.radians(a)
        r = 0.32 if guardada else 0.7
        v.barra((x, y), (x + math.cos(t) * r, y + math.sin(t) * r), 0.05, COR["metal"], 0.01)
    v.caixa(x, y, 0.4, 0.34, COR["casco"], 0.07)
    v.caixa(x - 0.02, y, 0.22, 0.2, COR["escuro"], 0.04)
    v.barra((x - 0.1, y), (x - 0.4, y), 0.05, COR["metal"], 0.0)


def apoio(v, c, e=1.0, longe=False):
    """Um drone de apoio (ideia dele, §153): pequeno, de quatro hélices, com uma metralhadora leve embaixo."""
    x, y = c
    for k in (-1, 1):
        v.barra((x, y + 0.02 * e), (x + k * 0.26 * e, y + 0.05 * e), 0.03 * e, COR["escuro"], 0.0)
        elipse(v, (x + k * 0.26 * e, y + 0.08 * e), 0.15 * e, 0.025 * e, "#3a3c41" if longe else "#55585e")
    v.caixa(x, y, 0.34 * e, 0.12 * e, cor("casco", longe), 0.04 * e)
    v.caixa(x, y - 0.01 * e, 0.34 * e, 0.025 * e, COR["laranja"], 0.0, contorno=False)
    v.caixa(x - 0.04 * e, y - 0.09 * e, 0.12 * e, 0.06 * e, COR["escuro"], 0.01)
    v.barra((x - 0.08 * e, y - 0.09 * e), (x - 0.28 * e, y - 0.09 * e), 0.025 * e, COR["metal"], 0.0)
    v.circ((x - 0.15 * e, y + 0.01 * e), 0.02 * e, COR["azul"], brilho=True)


def apoio_cima(v, c, e=1.0):
    x, y = c
    for kx in (-1, 1):
        for ky in (-1, 1):
            p = (x + kx * 0.16 * e, y + ky * 0.16 * e)
            v.barra((x, y), p, 0.03 * e, COR["escuro"], 0.0)
            v.circ(p, 0.1 * e, "#55585e")
    v.caixa(x, y, 0.3 * e, 0.16 * e, COR["casco"], 0.04 * e)
    v.circ((x - 0.12 * e, y), 0.025 * e, COR["azul"], brilho=True)


# ---------------------------------------------------------------- o corpo mais comprido (§153)

Y0 = 1.6  # a espinha
L = 0.9  # m a mais atrás
TR = 1.65 + L  # a ponta de trás da espinha
HIPS = (-1.05, 0.3, 1.65)  # as patas de trás recuam com o corpo
BERCO = 1.55  # o meio do berço do drone
TUBOS = (-100, -60, -20, 20, 60, 100)  # o morteiro em ferradura atrás do drone (graus a partir de trás)


def patas():
    return R.patas6(False, HIPS, (38.0, 0.0, -38.0))


def corpo_lado(v):
    y0 = Y0
    # o motor pendurado, com as placas da blindagem
    v.caixa(0.1, y0 - 0.38, 1.25, 0.46, COR["casco"], 0.08)
    blindagem(v, y0)
    v.barra((-0.62, y0 - 0.17), (0.75, y0 - 0.17), 0.05, COR["laranja"], 0.0, contorno=False)
    # a espinha, mais comprida
    v.barra((-1.65, y0), (TR, y0), 0.24, COR["escuro"], 0.05)
    for k in range(int((TR + 1.5) / 0.3) + 1):
        v.circ((-1.5 + k * 0.3, y0), 0.025, COR["metal"], contorno=False)
    v.luz(-0.55, y0, 0.6, 0.05, c=COR["fogo"])  # a marcha de corrida
    v.luz(0.75, y0, 0.25, 0.05, c=COR["fogo"])
    # a cápsula da frente (a cabine ainda está aí: sai na P6)
    v.barra((-1.25, y0 + 0.08), (-1.15, y0 + 0.2), 0.12, COR["metal"], 0.01)
    v.caixa(-0.82, y0 + 0.52, 1.4, 0.7, COR["casco"], 0.26)
    v.poli([(-1.5, y0 + 0.42), (-1.36, y0 + 0.78), (-1.05, y0 + 0.84), (-1.17, y0 + 0.46)], COR["azul"], brilho=True)
    v.barra((-1.42, y0 + 0.3), (-0.2, y0 + 0.3), 0.05, COR["laranja"], 0.0, contorno=False)
    v.caixa(-0.82, y0 + 0.3, 1.15, 0.14, "#a9a7a0", 0.03)
    lanca_chamas(v, y0)
    # o deque de trás, com o berço do drone
    v.caixa(1.55, y0 + 0.2, 1.65, 0.28, COR["casco"], 0.05)
    listras(v, (0.8, y0 + 0.08), (2.35, y0 + 0.08), 0.04, 14)
    # o tambor das minas embaixo do berço, com a calha
    v.caixa(BERCO, y0 - 0.32, 0.5, 0.34, COR["casco"], 0.08)
    listras(v, (BERCO - 0.23, y0 - 0.45), (BERCO + 0.23, y0 - 0.45), 0.05, 6)
    v.barra((BERCO + 0.15, y0 - 0.5), (BERCO + 0.3, y0 - 0.72), 0.1, COR["escuro"], 0.01)
    mina(v, BERCO + 0.37, y0 - 0.86)
    # o mastro e a torre, com o canhão por cima
    v.barra((0.45, y0 + 0.1), (0.45, y0 + 0.86), 0.28, COR["escuro"], 0.04)
    v.caixa(0.45, y0 + 0.88, 0.75, 0.08, COR["escuro"], 0.02)
    R.torre_c(v, "lado", 0.45, y0 + 0.92, 0.82)
    yt, e = y0 + 0.92, 0.82
    v.caixa(0.55, yt + 0.72 * e, 0.42, 0.16, COR["escuro"], 0.03)
    canhao_lado(v, (0.65, yt + 0.8 * e), 2.2, 0.02)
    # o morteiro: a ferradura de tubos atrás do drone (os de trás aparecem por cima do berço)
    for k, x in enumerate((1.98, 2.14, 2.3)):
        b = (x, y0 + 0.36)
        p = (x + 0.14, y0 + 0.82)
        v.barra(b, p, 0.13, COR["casco"], 0.02)
        v.barra(_lerp(b, p, 0.8), p, 0.14, COR["laranja"], 0.0)
    # o berço: as paredes baixas e o drone encaixado
    v.poli([(BERCO - 0.42, y0 + 0.34), (BERCO + 0.42, y0 + 0.34), (BERCO + 0.42, y0 + 0.5), (BERCO + 0.3, y0 + 0.5),
            (BERCO + 0.3, y0 + 0.4), (BERCO - 0.3, y0 + 0.4), (BERCO - 0.3, y0 + 0.5), (BERCO - 0.42, y0 + 0.5)],
           COR["escuro"])
    drone(v, (BERCO, y0 + 0.62), 1.0)
    v.circ((BERCO + 0.36, y0 + 0.44), 0.025, "#6cff8a", brilho=True)  # a luz da carga
    # os drones de apoio nas laterais de trás, no encaixe de carga (o de perto)
    v.barra((2.05, y0 + 0.05), (2.05, y0 - 0.12), 0.05, COR["escuro"], 0.0)
    apoio(v, (2.05, y0 - 0.2), 1.0)
    v.circ((2.13, y0 - 0.02), 0.022, "#6cff8a", brilho=True)
    # a placa de trás e a torre aranha guardada nela
    v.caixa(TR + 0.03, y0 + 0.05, 0.08, 1.05, COR["escuro"], 0.02)
    listras(v, (TR + 0.03, y0 - 0.4), (TR + 0.03, y0 + 0.5), 0.06, 8)
    v.circ((TR - 0.02, y0 - 0.35), 0.04, "#ff5a3c", brilho=True)
    # a prateleira na traseira, onde a aranha fica guardada com as patas dobradas
    v.barra((TR + 0.05, y0 - 0.5), (TR + 0.78, y0 - 0.5), 0.06, COR["escuro"], 0.01)
    v.barra((TR + 0.05, y0 - 0.1), (TR + 0.6, y0 - 0.47), 0.04, COR["metal"], 0.0)
    aranha(Vista(v.f, v.ox, v.oy - (y0 - 0.47) * v.S, v.S), TR + 0.42, "guardada")


def corpo_cima(v):
    v.barra((-1.65, 0), (TR, 0), 0.24, COR["escuro"], 0.05)
    for a in HIPS:
        v.barra((a, -0.93), (a, 0.93), 0.2, COR["escuro"], 0.04)
    # o que fica embaixo (tracejado): o tanque do lança-chamas e o tambor das minas
    tracejado(v, [(-1.2, -0.13), (-0.5, -0.13), (-0.5, 0.13), (-1.2, 0.13)], VERMELHO)
    v.barra((-1.2, 0.0), (-1.72, 0.0), 0.06, COR["escuro"], 0.0)
    v.circ((-1.78, 0.0), 0.04, COR["fogo"], brilho=True)
    v.caixa(-0.82, 0, 1.4, 0.95, COR["casco"], 0.32)
    v.caixa(-1.4, 0, 0.14, 0.62, COR["azul"], 0.05, brilho=True)
    # o deque e o berço
    v.caixa(1.55, 0, 1.65, 0.92, COR["casco"], 0.08)
    tracejado(v, [(BERCO - 0.25, -0.25), (BERCO + 0.25, -0.25), (BERCO + 0.25, 0.25), (BERCO - 0.25, 0.25)])
    elipse(v, (BERCO, 0), 0.43, 0.43, COR["escuro"])
    elipse(v, (BERCO, 0), 0.4, 0.4, COR["laranja2"])
    elipse(v, (BERCO, 0), 0.33, 0.33, COR["escuro"])
    elipse(v, (BERCO, 0), 0.2, 0.2, "#a3a5a8")
    for a in TUBOS:  # a ferradura do morteiro
        t = math.radians(a)
        v.circ((BERCO + math.cos(t) * 0.58, math.sin(t) * 0.58), 0.075, COR["casco"])
        v.circ((BERCO + math.cos(t) * 0.58, math.sin(t) * 0.58), 0.045, COR["laranja"], contorno=False)
    # os drones de apoio nas laterais de trás
    for k in (-1, 1):
        v.barra((2.05, k * 0.45), (2.05, k * 0.62), 0.05, COR["escuro"], 0.0)
        apoio_cima(v, (2.05, k * 0.8))
    # a torre, com o canhão no meio
    R.torre_c(v, "cima", 0.45, 0, 0.82)
    v.caixa(0.55, 0.0, 0.42, 0.24, COR["escuro"], 0.03)
    v.barra((0.55, 0.0), (-1.55, 0.0), 0.14, COR["metal"], 0.01)
    v.caixa(-1.6, 0.0, 0.24, 0.24, COR["escuro"], 0.03)
    # a placa de trás e a aranha guardada
    v.caixa(TR + 0.03, 0, 0.08, 0.84, COR["escuro"], 0.02)
    aranha_cima(v, (TR + 0.32, 0.0))


def sonda_lado(v):
    R._desenha(v, "lado", patas(), lambda: corpo_lado(v))
    yt, e, a = Y0 + 0.92, 0.82, 0.45
    marca(v, 1, (a - 1.0 * e, yt + 0.26 * e), -40, 40)
    marca(v, 2, (a - 0.6 * e, yt + 0.26 * e), -10, 60)
    marca(v, 3, (a + 0.1 * e, yt + 0.62 * e), -40, -60)
    marca(v, 4, (-0.9, yt + 0.81 * e), -20, -40)
    marca(v, 5, (2.2, Y0 + 0.82), 30, -45)
    marca(v, 6, (BERCO, Y0 - 0.32), -10, 75)
    marca(v, 7, (-1.0, Y0 - 0.2), -30, 55)
    marca(v, 8, (TR + 0.45, Y0 - 0.2), 60, -30)
    marca(v, 9, (BERCO + 0.38, Y0 + 0.62), 15, -70)
    marca(v, 10, (2.05, Y0 - 0.2), 60, 45)
    marca(v, 11, (0.1, Y0 - 0.38), 30, 80)
    marca(v, 12, (-1.65, 1.0), -45, 0)
    marca(v, 13, (-0.55, Y0), -20, -55)
    marca(v, 14, (BERCO - 0.05, Y0 + 0.76), -45, -75)
    marca(v, 15, (BERCO + 0.12, Y0 + 0.93), -5, -95)


def sonda_cima(v):
    R._desenha(v, "cima", patas(), lambda: corpo_cima(v))
    marca(v, 4, (-1.2, 0.0), 0, -45)
    marca(v, 5, (BERCO + 0.58, 0.0), 10, -55)
    marca(v, 9, (BERCO - 0.33, 0.25), -40, -60)
    marca(v, 10, (2.05, 0.8), 45, -25)
    marca(v, 8, (TR + 0.4, 0.0), 45, 25)
    marca(v, 7, (-1.0, 0.13), -10, 45)
    marca(v, 6, (BERCO - 0.25, -0.25), -45, 55)


# ---------------------------------------------------------------- a folha

PECAS = [
    ("armas", [
        (1, "Metralhadora rotativa", "torre, à direita", "começo"),
        (2, "Segunda metralhadora", "torre, à esquerda", "150"),
        (3, "Foguetes", "duas caixas dos lados da torre", "250"),
        (4, "Canhão", "em cima da torre, entre os foguetes", "300"),
        (5, "Morteiro", "seis tubos em ferradura atrás do drone", "300"),
        (6, "Minas", "tambor embaixo do berço do drone, com a calha", "200"),
        (7, "Lança-chamas", "tanque embaixo da cápsula, bico no queixo", "250"),
        (8, "Torre de guarda aranha", "presa na traseira; desce, crava e sobe quando pedir", "350"),
        (9, "Pulso do drone", "a bobina laranja em volta do anel do drone", "300"),
        (10, "Drones de apoio", "dois, nas laterais de trás, no encaixe de carga", "300"),
    ]),
    ("corpo e drone", [
        (11, "Blindagem", "placas por cima do motor e da cápsula", "150"),
        (12, "Pernas rápidas", "as mesmas patas, com atuadores mais fortes", "150"),
        (13, "Marcha de corrida", "as luzes da potência na espinha", "200"),
        (14, "Drone reforçado", "a casca cinza por cima do drone", "200"),
        (15, "Escâner rápido", "o prato em cima do drone", "250"),
    ]),
]


def caixa_detalhe(f, x, y, w, h, titulo):
    f.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="#26292f" stroke="#33363d"/>')
    f.texto(x + 18, y + 30, titulo, 16, "#c9ccd3", "bold")


def folha_sonda_armada():
    f = Folha(1920, 1620)
    f.texto(40, 52, "A sonda com tudo instalado · rascunho de lugar", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "O chassi 0,9 m mais comprido: atrás da torre, o drone encaixado num berço com o morteiro em volta; "
            "na traseira, a torre de guarda aranha; nas laterais de trás, os drones de apoio. Blocos, não arte.", 17,
            "#a9adb6")
    # de lado
    Vista(f, 50, 800, 128).regua(0, 3.5)
    v = Vista(f, 470, 800, 128)
    v.chao(-2.6, 3.5, "de lado · a frente à esquerda")
    sonda_lado(v)
    Vista(f, 990, 800, 128).robo(0)
    # de cima
    f.texto(1110, 140, "de cima", 18, "#c9ccd3", "bold")
    f.texto(1110, 162, "tracejado: o que fica embaixo do corpo", 14, "#80858f")
    v = Vista(f, 1500, 470, 86)
    sonda_cima(v)
    # os detalhes
    y = 870
    caixa_detalhe(f, 30, y, 520, 330, "o drone escaneador e o pulso")
    v = Vista(f, 290, y + 230, 280)
    drone(v, (0.0, 0.2), 1.0)
    for r in (0.55, 0.72):
        v.traco([(math.cos(t * math.tau / 40) * r, 0.2 + math.sin(t * math.tau / 40) * r * 0.32) for t in range(40)],
                COR["azul"], 2.0, tracejado=True, fechado=True, opac=0.7)
    f.texto(48, y + 312, "o pulso: um anel de choque sai da bobina e joga longe quem chegou", 14, "#9a9ea8")

    caixa_detalhe(f, 570, y, 800, 330, "a torre de guarda aranha")
    for k, (estado, rot) in enumerate((("guardada", "guardada na traseira"), ("andando", "desce e anda até onde pedir"),
                                       ("cravada", "crava as patas e guarda um lado"))):
        v = Vista(f, 700 + k * 255, y + 250, 150)
        v.chao(-0.85, 0.85, rot)
        aranha(v, 0.0, estado)
        if estado == "cravada":
            v.traco([(-0.55, 0.43), (-1.0, 0.75), (-1.0, 0.1)], COR["azul"], 1.6, tracejado=True, fechado=True, opac=0.6)
    f.texto(588, y + 318, "destruída na luta, a base põe outra quando os drones de manutenção vêm consertar", 14, "#9a9ea8")

    caixa_detalhe(f, 1390, y, 500, 330, "os drones de apoio")
    v = Vista(f, 1560, y + 250, 260)
    apoio(v, (0.0, 0.45), 1.0)
    v.traco([(-0.3, 0.36), (-0.52, 0.24)], COR["fogo"], 2.5, brilho=True)
    # a barra da energia
    for k, (q, rot) in enumerate(((1.0, "cheia"), (0.25, "acabando"))):
        x0 = 1700
        yy = y + 120 + k * 60
        f.add(f'<rect x="{x0}" y="{yy}" width="150" height="12" fill="#14161a" stroke="#3a3d44"/>')
        f.add(f'<rect x="{x0}" y="{yy}" width="{150 * q:.0f}" height="12" fill="{"#8be0ff" if q > 0.5 else "#ffb35c"}"/>')
        f.texto(x0, yy - 8, "energia · " + rot, 13, "#9a9ea8")
    f.texto(1700, y + 250, "vazia: volta ao encaixe", 14, "#c9ccd3")
    f.texto(1700, y + 270, "e carrega", 14, "#c9ccd3")
    f.texto(1408, y + 318, "lutam um tempo e voltam para carregar no encaixe de trás", 14, "#9a9ea8")
    # a lista
    y = 1250
    for c, (titulo, linhas) in enumerate(PECAS):
        x0 = 40 + c * 940
        f.texto(x0, y, titulo.upper(), 15, "#9a9ea8", "bold")
        for k, (n, nome, onde, custo) in enumerate(linhas):
            yy = y + 30 + k * 25
            f.add(f'<circle cx="{x0 + 12}" cy="{yy - 5}" r="11" fill="#202227" stroke="{NUM}" stroke-width="2"/>')
            f.texto(x0 + 12, yy, str(n), 12, "#ffffff", "bold", "middle")
            f.texto(x0 + 34, yy, nome, 16, "#ffffff", "bold")
            f.texto(x0 + 250, yy, onde, 15, "#c9ccd3")
            f.texto(x0 + 860, yy, custo, 15, "#e8c98a", "normal", "end")
    soma = [sum(int(c) for _, _, _, c in linhas if c.isdigit()) for _, linhas in PECAS]
    f.texto(980, y + 30 + 6 * 25, "Tudo junto: %s de experiência (as armas %s, o resto %s)." % tuple(
        "{:,}".format(n).replace(",", ".") for n in (sum(soma), soma[0], soma[1])), 15, "#c9ccd3")
    linhas = [
        "Se for por encaixes, ela leva um de cada: duas armas na torre, uma nas costas (o morteiro ou a aranha), uma "
        "embaixo (as minas ou o lança-chamas) e uma no drone.",
        "A cabine da frente ainda está aí: sai na P6, com a arte. O drone é a esfera cinza da P1.",
    ]
    for k, t in enumerate(linhas):
        f.texto(40, 1552 + k * 24, t, 15, "#a9adb6")
    return f


if __name__ == "__main__":
    salvar(folha_sonda_armada(), "rascunho2d_sonda_armada")
