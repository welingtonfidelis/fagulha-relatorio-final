#!/usr/bin/env python3
"""A sonda com todas as armas e equipamentos (relatório §152): um rascunho de lugar, não de arte.

Ele pediu para ver como ficaria a sonda com tudo instalado, para escolher as armas da proposta (docs/PLANO-SONDA.md,
P2) e decidir se tudo se soma ou se o corpo tem encaixes. Pela regra dele (a arte vem por último), é o andador como
está no jogo (o corpo R1 da §58, com as pontas de ferrugem da §149) e as peças novas em blocos simples, numeradas.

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


def torre_guarda_dobrada(v, x, y):
    """A torre de guarda dobrada, presa na traseira: a caixa da arma, o cano curto e as três pernas recolhidas."""
    v.caixa(x, y, 0.22, 0.62, COR["casco"], 0.04)
    for k in range(3):
        v.barra((x + 0.1, y - 0.28 + k * 0.03), (x + 0.12, y + 0.26 - k * 0.03), 0.035, COR["metal"], 0.0)
    v.caixa(x - 0.02, y + 0.12, 0.16, 0.2, COR["escuro"], 0.03)
    v.barra((x - 0.02, y + 0.2), (x - 0.02, y + 0.46), 0.06, COR["metal"], 0.0)
    v.caixa(x - 0.02, y - 0.22, 0.12, 0.08, COR["laranja"], 0.01)


def torre_guarda_cravada(v, x):
    """A torre de guarda no chão: o tripé cravado, a cabeça que gira e a metralhadora curta."""
    for dx in (-0.45, 0.45):
        v.barra((x, 0.55), (x + dx, 0.0), 0.06, COR["metal"], 0.01)
    v.barra((x, 0.55), (x + 0.05, 0.0), 0.06, COR["metal2"], 0.01)
    v.caixa(x, 0.62, 0.28, 0.16, COR["escuro"], 0.03)
    v.caixa(x, 0.82, 0.42, 0.26, COR["casco"], 0.05)
    v.luz(x - 0.2, 0.86, 0.04, 0.1)
    v.caixa(x - 0.12, 0.78, 0.22, 0.12, COR["escuro"], 0.02)
    v.barra((x - 0.22, 0.78), (x - 0.75, 0.78), 0.07, COR["metal"], 0.0)
    v.caixa(x + 0.05, 0.62, 0.3, 0.04, COR["laranja"], 0.0, contorno=False)


def mina(v, x, y=0.0):
    v.caixa(x, y + 0.04, 0.3, 0.08, COR["escuro"], 0.03)
    v.caixa(x, y + 0.09, 0.18, 0.04, COR["metal"], 0.01)
    v.circ((x, y + 0.12), 0.025, "#ff5a3c", brilho=True)


def morteiro(v, base, n=3):
    """Os tubos do morteiro, de pé e inclinados para trás, presos nas costas."""
    for k in range(n):
        b = (base[0] + k * 0.16, base[1] + k * 0.02)
        p = (b[0] + 0.16, b[1] + 0.44)
        v.barra(b, p, 0.13, COR["casco"], 0.02)
        v.barra(_lerp(b, p, 0.8), p, 0.14, COR["laranja"], 0.0)
    v.caixa(base[0] + 0.2, base[1] - 0.02, 0.6, 0.1, COR["escuro"], 0.02)


def lanca_chamas(v, y0):
    """O tanque embaixo da cápsula e o bico no queixo, com a chama piloto."""
    v.caixa(-0.85, y0 - 0.2, 0.72, 0.22, VERMELHO, 0.1)
    for k in range(3):
        v.caixa(-1.1 + k * 0.25, y0 - 0.2, 0.03, 0.22, COR["escuro"], 0.0, contorno=False)
    v.traco([(-0.5, y0 - 0.26), (-0.3, y0 - 0.36), (-0.1, y0 - 0.32)], COR["escuro2"], 4)
    v.barra((-1.2, y0 - 0.22), (-1.62, y0 - 0.34), 0.08, COR["escuro"], 0.01)
    v.barra((-1.55, y0 - 0.32), (-1.72, y0 - 0.37), 0.1, COR["metal"], 0.01)
    v.circ((-1.78, y0 - 0.38), 0.04, COR["fogo"], brilho=True)


def tambor_minas(v, y0):
    """O tambor das minas embaixo da traseira, com a calha para o chão."""
    v.caixa(1.25, y0 - 0.32, 0.5, 0.34, COR["casco"], 0.08)
    listras(v, (1.02, y0 - 0.45), (1.48, y0 - 0.45), 0.05, 6)
    v.barra((1.4, y0 - 0.5), (1.55, y0 - 0.72), 0.1, COR["escuro"], 0.01)
    mina(v, 1.62, y0 - 0.86)


def blindagem(v, y0):
    """As placas por cima do motor e da cápsula."""
    v.caixa(0.0, y0 - 0.38, 1.12, 0.34, "#a9a7a0", 0.05)
    for x in (-0.45, -0.15, 0.15, 0.45):
        v.circ((x, y0 - 0.25), 0.02, COR["escuro"], contorno=False)
        v.circ((x, y0 - 0.51), 0.02, COR["escuro"], contorno=False)
    v.caixa(-0.82, y0 + 0.3, 1.15, 0.14, "#a9a7a0", 0.03)
    for k in range(5):
        v.circ((-1.3 + k * 0.24, y0 + 0.3), 0.018, COR["escuro"], contorno=False)


# ---------------------------------------------------------------- as vistas

Y0 = 1.6  # a espinha do andador


def sonda_lado(v):
    R.r1(v, "lado")
    yt = Y0 + 0.92
    e = 0.82
    a = 0.45
    blindagem(v, Y0)
    lanca_chamas(v, Y0)
    tambor_minas(v, Y0)
    # a corrida: as luzes da potência na espinha
    v.luz(-0.55, Y0, 0.6, 0.05, c=COR["fogo"])
    v.luz(0.6, Y0, 0.25, 0.05, c=COR["fogo"])
    # o morteiro nas costas, a torre de guarda dobrada na traseira
    morteiro(v, (0.98, Y0 + 0.6))
    torre_guarda_dobrada(v, 1.78, Y0 + 0.4)
    # o canhão em cima da torre
    v.caixa(a + 0.1, yt + 0.72 * e, 0.42, 0.16, COR["escuro"], 0.03)
    canhao_lado(v, (a + 0.2, yt + 0.8 * e), 2.2, 0.02)
    # o drone guardado em cima, atrás da torre
    v.barra((1.3, Y0 + 0.62), (1.3, Y0 + 1.3), 0.06, COR["escuro"], 0.01)
    v.caixa(1.3, Y0 + 1.33, 0.46, 0.06, COR["escuro"], 0.02)
    drone(v, (1.3, Y0 + 1.52), 1.0)
    # os números
    marca(v, 1, (a - 1.0 * e, yt + 0.26 * e), -40, 40)
    marca(v, 2, (a - 0.6 * e, yt + 0.26 * e), -10, 60)
    marca(v, 3, (a + 0.1 * e, yt + 0.62 * e), -60, -40)
    marca(v, 4, (a - 1.2, yt + 0.81 * e), -20, -40)
    marca(v, 5, (1.2, Y0 + 0.95), 70, -15)
    marca(v, 6, (1.25, Y0 - 0.32), 55, 25)
    marca(v, 7, (-1.0, Y0 - 0.2), -30, 55)
    marca(v, 8, (1.8, Y0 + 0.4), 55, 0)
    marca(v, 9, (1.68, Y0 + 1.52), 45, -10)
    marca(v, 10, (0.0, Y0 - 0.38), 20, 70)
    marca(v, 11, (-1.65, 1.0), -45, 0)
    marca(v, 12, (-0.55, Y0), -20, -55)
    marca(v, 13, (1.25, Y0 + 1.63), 0, -55)
    marca(v, 14, (1.38, Y0 + 1.82), 50, -35)


def sonda_cima(v):
    R.r1(v, "cima")
    a, e = 0.45, 0.82
    # o canhão no meio da torre
    v.caixa(a + 0.1, 0.0, 0.42, 0.24, COR["escuro"], 0.03)
    v.barra((a + 0.1, 0.0), (a - 2.0, 0.0), 0.14, COR["metal"], 0.01)
    v.caixa(a - 2.05, 0.0, 0.24, 0.24, COR["escuro"], 0.03)
    # o morteiro nas costas, dos dois lados do drone
    for k in (-1, 1):
        v.caixa(1.2, k * 0.42, 0.5, 0.2, COR["casco"], 0.03)
        for j in range(3):
            v.circ((1.02 + j * 0.16, k * 0.42), 0.055, COR["laranja"])
    # o drone em cima, atrás da torre
    elipse(v, (1.3, 0.0), 0.4, 0.4, COR["laranja2"])
    elipse(v, (1.3, 0.0), 0.33, 0.33, COR["escuro"])
    elipse(v, (1.3, 0.0), 0.2, 0.2, "#a3a5a8")
    # a torre de guarda dobrada na traseira
    v.caixa(1.78, 0.0, 0.22, 0.5, COR["casco"], 0.04)
    v.caixa(1.76, 0.0, 0.14, 0.16, COR["escuro"], 0.02)
    # o que fica embaixo: o tanque do lança-chamas e o tambor das minas (tracejado)
    tracejado(v, [(-1.2, -0.13), (-0.5, -0.13), (-0.5, 0.13), (-1.2, 0.13)], VERMELHO)
    v.barra((-1.2, 0.0), (-1.72, 0.0), 0.06, COR["escuro"], 0.0)
    v.circ((-1.78, 0.0), 0.04, COR["fogo"], brilho=True)
    tracejado(v, [(1.0, -0.25), (1.5, -0.25), (1.5, 0.25), (1.0, 0.25)])
    marca(v, 4, (a - 1.6, 0.0), 0, -45)
    marca(v, 5, (1.2, -0.42), -20, -60)
    marca(v, 9, (1.3, 0.32), 40, 40)
    marca(v, 8, (1.82, 0.0), 45, 10)
    marca(v, 7, (-1.0, 0.13), -10, 45)
    marca(v, 6, (1.25, 0.25), -40, 55)


# ---------------------------------------------------------------- a folha

PECAS = [
    ("armas", [
        (1, "Metralhadora rotativa", "torre, à direita", "começo"),
        (2, "Segunda metralhadora", "torre, à esquerda", "150"),
        (3, "Foguetes", "duas caixas dos lados da torre", "250"),
        (4, "Canhão", "em cima da torre, entre os foguetes", "300"),
        (5, "Morteiro", "seis tubos nas costas, três de cada lado do drone", "300"),
        (6, "Minas", "tambor embaixo da traseira, com a calha", "200"),
        (7, "Lança-chamas", "tanque embaixo da cápsula, bico no queixo", "250"),
        (8, "Torre de guarda", "dobrada na traseira; cravada no chão no estudo", "350"),
        (9, "Pulso do drone", "a bobina laranja em volta do anel do drone", "300"),
    ]),
    ("corpo e drone", [
        (10, "Blindagem", "placas por cima do motor e da cápsula", "150"),
        (11, "Pernas rápidas", "as mesmas patas, com atuadores mais fortes", "150"),
        (12, "Marcha de corrida", "as luzes da potência na espinha", "200"),
        (13, "Drone reforçado", "a casca cinza por cima do drone", "200"),
        (14, "Escâner rápido", "o prato em cima do drone", "250"),
    ]),
]


def folha_sonda_armada():
    f = Folha(1920, 1400)
    f.texto(40, 52, "A sonda com tudo instalado · rascunho de lugar", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "As armas da proposta (docs/PLANO-SONDA.md, P2) e as melhorias de hoje, no andador como ele está no "
            "jogo. As peças novas são blocos, não arte (a regra: a arte vem por último).", 17, "#a9adb6")
    # de lado
    Vista(f, 70, 760, 135).regua(0, 3.5)
    v = Vista(f, 520, 760, 135)
    v.chao(-2.7, 2.6, "de lado · a frente à esquerda")
    sonda_lado(v)
    Vista(f, 930, 760, 135).robo(0)
    # de cima
    f.texto(1090, 140, "de cima", 18, "#c9ccd3", "bold")
    v = Vista(f, 1470, 430, 92)
    sonda_cima(v)
    f.texto(1090, 162, "tracejado: o que fica embaixo do corpo", 14, "#80858f")
    # os detalhes
    f.add('<rect x="1080" y="680" width="810" height="330" rx="10" fill="#26292f" stroke="#33363d"/>')
    f.texto(1100, 712, "o drone com as três melhorias dele", 16, "#c9ccd3", "bold")
    v = Vista(f, 1260, 930, 330)
    drone(v, (0.0, 0.25), 1.0)
    for r in (0.6, 0.78):  # o pulso
        v.traco([(math.cos(t * math.tau / 40) * r, 0.25 + math.sin(t * math.tau / 40) * r * 0.32) for t in range(40)],
                COR["azul"], 2.0, tracejado=True, fechado=True, opac=0.7)
    f.texto(1100, 990, "o pulso: um anel de choque sai da bobina", 14, "#9a9ea8")
    f.texto(1530, 712, "a torre de guarda cravada", 16, "#c9ccd3", "bold")
    v = Vista(f, 1720, 960, 150)
    v.chao(-1.1, 1.0, "")
    torre_guarda_cravada(v, 0.0)
    for x in (-0.95, 0.6):
        mina(v, x)
    f.texto(1530, 990, "e as minas em volta do lugar", 14, "#9a9ea8")
    # a lista
    y = 1060
    for c, (titulo, linhas) in enumerate(PECAS):
        x0 = 40 + c * 940
        f.texto(x0, y, titulo.upper(), 15, "#9a9ea8", "bold")
        for k, (n, nome, onde, custo) in enumerate(linhas):
            yy = y + 30 + k * 25
            f.add(f'<circle cx="{x0 + 12}" cy="{yy - 5}" r="11" fill="#202227" stroke="{NUM}" stroke-width="2"/>')
            f.texto(x0 + 12, yy, str(n), 12, "#ffffff", "bold", "middle")
            f.texto(x0 + 34, yy, nome, 16, "#ffffff", "bold")
            f.texto(x0 + 230, yy, onde, 15, "#c9ccd3")
            f.texto(x0 + 860, yy, custo, 15, "#e8c98a", "normal", "end")
    soma = [sum(int(c) for _, _, _, c in linhas if c.isdigit()) for _, linhas in PECAS]
    f.texto(980, y + 30 + 6 * 25, "Tudo junto: %s de experiência (as armas %s, o resto %s)." % tuple(
        "{:,}".format(n).replace(",", ".") for n in (sum(soma), soma[0], soma[1])), 15, "#c9ccd3")
    linhas = [
        "Com tudo, a torre e as costas ficam cheias, e a sonda leva tudo de uma vez. Se for por encaixes, ela leva um de "
        "cada: duas armas na torre, uma nas costas, uma embaixo e uma no drone.",
        "A cabine da frente ainda está aí: sai na P6, com a arte. O drone é a esfera cinza da P1.",
    ]
    for k, t in enumerate(linhas):
        f.texto(40, 1338 + k * 24, t, 15, "#a9adb6")
    return f


if __name__ == "__main__":
    salvar(folha_sonda_armada(), "rascunho2d_sonda_armada")
