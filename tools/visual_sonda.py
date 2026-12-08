#!/usr/bin/env python3
"""A fase visual, primeira peça (docs/VISUAL-SONDA.md): três caminhos para a sonda e o drone escaneador.

Cada caminho tem a sonda de lado, com tudo instalado (os lugares da §153); a sonda por trás, como a câmera vê; o
drone encaixado e voando com o raio; e o teste de leitura, a silhueta por trás nos quatro chãos.

Saída: tools/capturas/rascunho2d_visual_sonda.svg/.png. Rodar: python3 tools/visual_sonda.py
Medidas em metros, y para cima, o chão em 0. De lado, a frente fica à esquerda (-x).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import Folha, Vista, elipse, salvar  # noqa: E402

PAL = {
    "A": dict(casco="#ebe9e3", casco2="#c4c1b9", sombra="#97948c", det="#d6a640", det2="#9c7428",
              esc="#2b2c31", esc2="#1e1f23", sinal="#ee7c2c", luz="#8be0ff", metal="#8b8f96"),
    "B": dict(casco="#d9a52f", casco2="#a97c1d", sombra="#7a5915", det="#9aa0a7", det2="#6d7279",
              esc="#36373c", esc2="#25262a", sinal="#1b1b1e", luz="#ffcf7a", metal="#8b8f96"),
    "C": dict(casco="#3a3d45", casco2="#2a2c32", sombra="#1c1d21", det="#ddd6c6", det2="#a9a291",
              esc="#18191c", esc2="#111215", sinal="#5fe8ff", luz="#5fe8ff", metal="#6b6f77"),
}
NOMES = {
    "A": ("A · Expedição", "a ciência no lugar errado: um instrumento caro e cuidadoso no meio da horda"),
    "B": ("B · Máquina de campo", "a ferramenta que aguenta: chapa grossa, pistão e conserto"),
    "C": ("C · Caçadora", "a forma do inimigo, feita pela Terra: baixa, esguia, um olho só"),
}
TEXTOS = {
    "A": [
        ("Forma", "casco baixo e redondo de módulo de pouso; painéis térmicos; manta dourada na barriga e nas juntas;"),
        ("", "mastro de instrumentos; patas finas com pés largos de pouso."),
        ("Cara", "um cacho de lentes, como os olhos de uma câmera."),
        ("Cores", "branco, dourado e preto; faixas laranja de sinalização; luzes azuis."),
        ("Drone", "esfera branca com anel de quatro turbinas e um olho grande; encaixa numa cúpula aberta"),
        ("", "e fica olhando para a frente, como a cabeça da sonda."),
        ("Risco", "o branco no gelo: as faixas laranja e o dourado é que a seguram lá."),
    ],
    "B": [
        ("Forma", "chapas grossas parafusadas e anguladas; gaiola sobre a torre; escapes; lâmina na frente"),
        ("", "para a pancada; patas hidráulicas de escavadeira com os pistões à mostra; pés de garra."),
        ("Cara", "uma viseira de faróis."),
        ("Cores", "mostarda industrial, grafite e aço; listras de perigo; luzes âmbar."),
        ("Drone", "caixa blindada com duas turbinas carenadas e um visor em fenda; mora num hangar atrás"),
        ("", "da torre, com portas que abrem para cima."),
        ("Risco", "o mostarda perto do deserto: o grafite nas costas e as listras é que separam."),
    ],
    "C": [
        ("Forma", "placas curvas em gomos, como a carapaça de um besouro; patas longas e finas com pontas"),
        ("", "de lâmina; linhas de luz nas bordas das placas."),
        ("Cara", "um olho grande e único."),
        ("Cores", "grafite e branco-osso; linhas de luz azuis. Nada de marrom nem vermelho (são dos insetos)."),
        ("Drone", "a fagulha: um núcleo de luz em três pétalas; fechadas para encaixar, abertas em voo como"),
        ("", "hélices. Com ele fora, a carapaça das costas fica aberta e acesa."),
        ("Risco", "a silhueta perto da dos insetos: as linhas de luz e o olho azul é que separam."),
    ],
}
CHAOS = [("deserto", "#b4603a"), ("alagado", "#2c3a33"), ("gelo", "#dfe7ec"), ("floresta", "#3f4d2c")]


def escurece(hexa, f):
    r, g, b = (int(hexa[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % (int(r * f), int(g * f), int(b * f))


# ---------------------------------------------------------------- as patas

def pata(v, k, hip, joelho, pe, longe=False):
    P = PAL[k]
    casco = escurece(P["casco2"], 0.8) if longe else P["casco"]
    esc = P["esc2"] if longe else P["esc"]
    det = P["det2"] if longe else P["det"]
    if k == "A":
        v.barra(hip, joelho, 0.13, casco, 0.05)
        v.barra(joelho, (pe[0], pe[1] + 0.22), 0.1, casco, 0.04)
        v.caixa((joelho[0] + hip[0]) / 2, (joelho[1] + hip[1]) / 2, 0.2, 0.17, det, 0.06,
                math.degrees(math.atan2(joelho[1] - hip[1], joelho[0] - hip[0])))
        v.circ(joelho, 0.1, det)
        v.circ(joelho, 0.045, esc)
        v.barra((pe[0], pe[1] + 0.24), (pe[0], pe[1] + 0.06), 0.07, esc, 0.02)
        elipse(v, (pe[0], 0.05), 0.24, 0.05, esc)
        v.caixa(pe[0], 0.09, 0.3, 0.05, det, 0.02)
        v.circ(hip, 0.09, det)
    elif k == "B":
        v.barra(hip, joelho, 0.22, casco, 0.03)
        v.barra(joelho, (pe[0], pe[1] + 0.25), 0.17, casco, 0.03)
        # o pistão por fora da coxa e da canela
        ang = math.atan2(joelho[1] - hip[1], joelho[0] - hip[0])
        n = (-math.sin(ang) * 0.16, math.cos(ang) * 0.16)
        v.barra((hip[0] + n[0], hip[1] + n[1]), (joelho[0] + n[0] * 0.6, joelho[1] + n[1] * 0.6), 0.07, esc, 0.02)
        v.linha((hip[0] + n[0], hip[1] + n[1]), ((hip[0] + joelho[0]) / 2 + n[0], (hip[1] + joelho[1]) / 2 + n[1]),
                det, 3)
        v.circ(joelho, 0.13, esc)
        v.circ(joelho, 0.06, det)
        v.circ(hip, 0.13, esc)
        v.circ(hip, 0.06, det)
        x = pe[0]
        v.poli([(x - 0.2, 0.25), (x + 0.2, 0.25), (x + 0.26, 0.08), (x + 0.12, 0.0), (x, 0.08), (x - 0.12, 0.0),
                (x - 0.26, 0.08)], esc)
    else:
        v.barra(hip, joelho, 0.16, casco, 0.06)
        v.linha(hip, joelho, P["luz"] if not longe else escurece(P["luz"], 0.4), 1.6, brilho=not longe)
        # a canela é uma lâmina que afina até a ponta
        dx, dy = pe[0] - joelho[0], pe[1] - joelho[1]
        l = math.hypot(dx, dy)
        nx, ny = -dy / l, dx / l
        v.poli([(joelho[0] + nx * 0.08, joelho[1] + ny * 0.08), (joelho[0] - nx * 0.08, joelho[1] - ny * 0.08),
                (pe[0] - nx * 0.01, pe[1] + 0.02), (pe[0], pe[1])], casco)
        v.poli([(joelho[0] + nx * 0.04, joelho[1] + ny * 0.04), (joelho[0] - nx * 0.02, joelho[1] - ny * 0.02),
                (pe[0] + dx * -0.35 / l * 1.0 + nx * 0.0, pe[1] - dy * 0.35 / l)], det)
        v.circ(joelho, 0.08, esc)
        v.circ(hip, 0.08, esc)


def patas_lado(v, k, longe):
    d = 0.16 if longe else 0.0
    hy = 1.62 if k != "C" else 1.45
    alto = {"A": 2.45, "B": 2.35, "C": 2.65}[k]
    for hx, jx, px in ((-1.15, -1.95, -2.6), (0.05, 0.3, 0.45), (1.25, 2.0, 2.65)):
        pata(v, k, (hx + d, hy), (jx + d, alto), (px + d * 1.5, 0.0), longe)


# ---------------------------------------------------------------- de lado

def drone_desenho(v, k, c, e=1.0, voando=False, de_lado=True):
    """O drone em `c` (o meio dele), na escala `e`. De lado, a frente à esquerda."""
    P = PAL[k]
    x, y = c
    if k == "A":
        if voando:
            v.luz(x, y - 0.24 * e, 0.36 * e, 0.05 * e, c=P["luz"])
        elipse(v, (x, y - 0.02 * e), 0.38 * e, 0.07 * e, P["esc"])
        for s in (-1, 1):
            v.caixa(x + s * 0.33 * e, y - 0.02 * e, 0.12 * e, 0.12 * e, P["casco2"], 0.03 * e)
            if voando:
                v.luz(x + s * 0.33 * e, y - 0.1 * e, 0.08 * e, 0.03 * e, c=P["luz"])
        v.circ((x, y + 0.04 * e), 0.23 * e, P["casco"])
        v.caminho([("M", x - 0.2 * e, y - 0.05 * e), ("Q", x, y - 0.17 * e, x + 0.2 * e, y - 0.05 * e),
                   ("L", x + 0.22 * e, y + 0.02 * e), ("L", x - 0.22 * e, y + 0.02 * e)], P["det"])
        v.circ((x - 0.15 * e, y + 0.07 * e), 0.085 * e, P["esc"])
        v.circ((x - 0.17 * e, y + 0.07 * e), 0.055 * e, P["luz"], brilho=True)
        v.linha((x + 0.06 * e, y + 0.25 * e), (x + 0.16 * e, y + 0.48 * e), "#9aa0a8", 2)
        v.circ((x + 0.16 * e, y + 0.48 * e), 0.02 * e, P["sinal"])
    elif k == "B":
        if voando:
            for s in (-1, 1):
                elipse(v, (x + s * 0.3 * e, y + 0.22 * e), 0.2 * e, 0.035 * e, "#cfd5db", contorno=False)
        for s in (-1, 1):
            v.caixa(x + s * 0.3 * e, y + 0.13 * e, 0.22 * e, 0.14 * e, P["esc"], 0.04 * e)
        v.caixa(x, y, 0.58 * e, 0.28 * e, P["casco"], 0.04 * e)
        v.caixa(x + 0.05 * e, y - 0.08 * e, 0.44 * e, 0.07 * e, P["esc"], 0.02 * e)
        for i in range(4):
            v.linha((x + (0.0 + i * 0.07) * e, y - 0.11 * e), (x + (0.04 + i * 0.07) * e, y - 0.05 * e), "#e9c95a", 2)
        v.luz(x - 0.22 * e, y + 0.04 * e, 0.1 * e, 0.05 * e, c=P["luz"])
        for s in (-1, 1):
            v.barra((x + s * 0.18 * e, y - 0.14 * e), (x + s * 0.22 * e, y - 0.24 * e), 0.03 * e, P["esc"], 0.01)
        v.barra((x - 0.26 * e, y - 0.25 * e), (x + 0.26 * e, y - 0.25 * e), 0.03 * e, P["esc"], 0.01)
    else:
        n = 3
        if voando:
            # as pétalas abertas em roda, girando
            for i in range(n):
                a = math.radians(90 + i * 120)
                ponta = (x + math.cos(a) * 0.42 * e, y + 0.06 * e + math.sin(a) * 0.12 * e)
                v.poli([(x, y + 0.04 * e), (ponta[0], ponta[1] + 0.03 * e), (ponta[0], ponta[1] - 0.03 * e)],
                       P["det"])
            elipse(v, (x, y + 0.06 * e), 0.42 * e, 0.12 * e, "none", contorno=False)
            v.traco([(x - 0.42 * e, y + 0.06 * e), (x + 0.42 * e, y + 0.06 * e)], P["luz"], 1.2, opac=0.5)
            v.circ((x, y), 0.11 * e, P["luz"], brilho=True)
            v.circ((x, y), 0.055 * e, "#ffffff", brilho=True)
            v.caminho([("M", x - 0.06 * e, y - 0.08 * e), ("Q", x, y - 0.3 * e, x + 0.06 * e, y - 0.08 * e)], P["casco"])
        else:
            # a semente fechada: três pétalas que se juntam numa ponta
            v.caminho([("M", x - 0.2 * e, y), ("Q", x - 0.18 * e, y + 0.28 * e, x, y + 0.34 * e),
                       ("Q", x + 0.18 * e, y + 0.28 * e, x + 0.2 * e, y), ("Q", x, y - 0.16 * e, x - 0.2 * e, y)],
                      P["det"])
            v.linha((x, y + 0.33 * e), (x, y - 0.1 * e), P["det2"], 2)
            v.circ((x, y + 0.06 * e), 0.06 * e, P["luz"], brilho=True)


def lado(v, k):
    P = PAL[k]
    patas_lado(v, k, True)
    # o drone de apoio do outro lado e a aranha, atrás de tudo
    if k == "A":
        # a barriga dourada, o casco redondo e as faixas
        v.caminho([("M", -1.9, 1.38), ("Q", -1.95, 1.18, -1.6, 1.12), ("L", 1.6, 1.12), ("Q", 1.95, 1.18, 1.9, 1.38)],
                  P["det"])
        for i in range(9):
            x = -1.5 + i * 0.37
            v.linha((x, 1.14), (x + 0.12, 1.36), P["det2"], 1.5)
        v.caminho([("M", -2.0, 1.36), ("Q", -2.1, 2.05, -1.5, 2.12), ("L", 1.7, 2.12), ("Q", 2.15, 2.05, 2.05, 1.36)],
                  P["casco"])
        v.caminho([("M", -1.95, 1.42), ("L", 2.0, 1.42), ("L", 2.0, 1.36), ("L", -1.95, 1.36)], P["casco2"])
        for x in (-1.1, -0.2, 0.7, 1.55):
            v.linha((x, 1.45), (x, 2.08), P["casco2"], 1.5)
        v.caixa(0.1, 1.72, 3.5, 0.07, P["sinal"], 0.01, contorno=False)
        # a cara: o cacho de lentes
        v.caixa(-2.05, 1.72, 0.42, 0.5, P["esc"], 0.12)
        for (dx, dy, r) in ((-0.06, 0.1, 0.075), (-0.08, -0.08, 0.06), (0.08, 0.02, 0.05), (0.07, -0.15, 0.035)):
            v.circ((-2.1 + dx, 1.72 + dy), r, P["esc2"])
            v.circ((-2.12 + dx, 1.72 + dy), r * 0.55, P["luz"], brilho=True)
        # o mastro de instrumentos com a antena
        v.barra((-1.45, 2.12), (-1.45, 3.15), 0.05, P["metal"], 0.01)
        elipse(v, (-1.45, 3.18), 0.17, 0.05, P["casco"], rot=-12)
        v.circ((-1.45, 2.95), 0.04, P["sinal"])
    elif k == "B":
        v.poli([(-2.25, 1.15), (-1.95, 0.95), (-1.55, 0.95), (-1.6, 1.25)], P["det"])  # a lâmina da frente
        for i in range(3):
            v.poli([(-2.17 + i * 0.18, 1.12 - i * 0.0), (-2.08 + i * 0.18, 1.05), (-1.98 + i * 0.18, 1.12),
                    (-2.07 + i * 0.18, 1.19)], P["sinal"], contorno=False)
        v.poli([(-2.05, 1.3), (-2.15, 1.75), (-1.85, 2.15), (1.75, 2.15), (2.05, 1.9), (2.05, 1.3)], P["casco"])
        v.poli([(-2.05, 1.3), (2.05, 1.3), (2.05, 1.48), (-2.08, 1.48)], P["esc"])
        for x in (-1.3, -0.4, 0.5, 1.4):
            v.linha((x, 1.5), (x, 2.12), P["casco2"], 2)
            for y in (1.58, 2.05):
                v.circ((x + 0.08, y), 0.022, P["casco2"])
        # as listras de perigo na traseira
        for i in range(4):
            v.poli([(1.7 + i * 0.09, 1.5), (1.78 + i * 0.09, 1.5), (1.88 + i * 0.09, 1.85), (1.8 + i * 0.09, 1.85)],
                   P["sinal"], contorno=False)
        # a viseira de faróis
        v.caixa(-2.0, 1.85, 0.2, 0.32, P["esc"], 0.03)
        for dy in (0.08, -0.06):
            v.luz(-2.08, 1.85 + dy, 0.06, 0.08, c=P["luz"])
        # os escapes
        for x in (1.55, 1.75):
            v.barra((x, 2.1), (x, 2.75), 0.09, P["esc"], 0.02)
            v.caixa(x, 2.75, 0.13, 0.06, P["det2"], 0.01)
    else:
        # o tórax por baixo e os gomos da carapaça por cima
        elipse(v, (0.0, 1.38), 1.9, 0.28, P["casco2"])
        for i, (cx, w) in enumerate(((-1.35, 0.75), (-0.5, 0.85), (0.4, 0.85), (1.3, 0.8))):
            elipse(v, (cx, 1.66), w, 0.36, P["casco"], rot=-4 + i * 2)
            v.traco([(cx - w * 0.85, 1.52), (cx - w * 0.2, 1.86), (cx + w * 0.6, 1.9)], P["luz"], 1.6, brilho=True)
        # a cabeça em cunha com o olho
        v.poli([(-2.45, 1.55), (-1.75, 1.95), (-1.55, 1.4), (-1.85, 1.25)], P["casco"])
        v.circ((-2.02, 1.6), 0.15, P["esc"])
        v.circ((-2.05, 1.6), 0.1, P["luz"], brilho=True)
        v.circ((-2.07, 1.62), 0.035, "#ffffff")
    # a barriga: o tambor das minas e o bico do lança-chamas
    yb = 1.12 if k != "C" else 1.12
    v.caixa(0.55, yb - 0.08, 0.6, 0.26, P["esc"], 0.06)
    for x in (0.35, 0.55, 0.75):
        v.circ((x, yb - 0.08), 0.06, P["metal"])
    v.barra((-1.45, yb), (-1.95, yb - 0.12), 0.09, P["esc"], 0.02)
    v.circ((-1.97, yb - 0.12), 0.04, "#ffb35c", brilho=True)
    # a aranha guardada na traseira
    ax, ay = (2.15, 1.5) if k != "C" else (2.05, 1.32)
    for s in (-1, 1):
        v.traco([(ax - 0.1, ay + 0.05), (ax - 0.05 + s * 0.15, ay + 0.3), (ax + 0.25 + s * 0.08, ay - 0.15)],
                P["esc"], 3)
    v.caixa(ax, ay + 0.05, 0.42, 0.22, P["casco2"] if k != "C" else P["det2"], 0.05)
    v.luz(ax - 0.2, ay + 0.06, 0.03, 0.05, c=P["luz"])
    # o drone de apoio do lado de cá, no encaixe de trás
    sx, sy = 1.35, 2.3 if k != "C" else 2.15
    v.caixa(sx, sy - 0.12, 0.5, 0.08, P["esc"], 0.02)
    v.caixa(sx, sy, 0.36, 0.16, P["casco2"] if k != "C" else P["det"], 0.04)
    v.luz(sx - 0.17, sy, 0.04, 0.05, c=P["luz"])
    for s in (-1, 1):
        v.linha((sx + s * 0.1, sy + 0.08), (sx + s * 0.1, sy + 0.15), P["esc"], 2)
        elipse(v, (sx + s * 0.1, sy + 0.16), 0.13, 0.02, P["esc"])
    # o berço com o drone e o morteiro em ferradura
    bx, by = 0.45, 2.12 if k != "C" else 2.0
    if k == "A":
        v.caminho([("M", bx - 0.45, by), ("Q", bx - 0.45, by + 0.35, bx, by + 0.38), ("Q", bx + 0.45, by + 0.35,
                   bx + 0.45, by)], P["casco2"])
        drone_desenho(v, k, (bx, by + 0.42), 1.05)
        v.caminho([("M", bx - 0.5, by), ("Q", bx - 0.5, by + 0.22, bx - 0.36, by + 0.3), ("L", bx + 0.36, by + 0.3),
                   ("Q", bx + 0.5, by + 0.22, bx + 0.5, by)], P["casco"])
        v.caixa(bx, by + 0.28, 0.75, 0.04, P["sinal"], 0.01, contorno=False)
    elif k == "B":
        v.caixa(bx, by + 0.3, 0.95, 0.6, P["esc"], 0.03)
        drone_desenho(v, k, (bx, by + 0.28), 0.95)
        # as portas abertas para cima
        v.barra((bx - 0.47, by + 0.6), (bx - 0.75, by + 1.05), 0.06, P["casco"], 0.01)
        v.barra((bx + 0.47, by + 0.6), (bx + 0.75, by + 1.05), 0.06, P["casco"], 0.01)
        v.caixa(bx, by + 0.02, 1.0, 0.08, P["casco2"], 0.01)
    else:
        # os élitros levantados e a fagulha no meio
        v.poli([(bx - 0.05, by + 0.05), (bx - 0.6, by + 0.55), (bx - 0.75, by + 0.4), (bx - 0.45, by - 0.02)], P["casco"])
        v.poli([(bx + 0.05, by + 0.05), (bx + 0.6, by + 0.55), (bx + 0.75, by + 0.4), (bx + 0.45, by - 0.02)], P["casco"])
        v.traco([(bx - 0.6, by + 0.53), (bx - 0.08, by + 0.07)], P["luz"], 1.6, brilho=True)
        v.traco([(bx + 0.6, by + 0.53), (bx + 0.08, by + 0.07)], P["luz"], 1.6, brilho=True)
        drone_desenho(v, k, (bx, by + 0.2), 0.95)
    # o morteiro: três dos seis tubos, do lado de cá, abertos para cima
    for i, dx in enumerate((-0.62, 0.62, 0.0) if k != "B" else (-0.62, 0.62)):
        if dx == 0.0:
            continue
        v.barra((bx + dx, by + 0.02), (bx + dx * 1.15, by + 0.45), 0.13, P["esc"], 0.02)
        v.caixa(bx + dx * 1.15, by + 0.45, 0.15, 0.05, P["metal"], 0.01)
    # a torre: as duas metralhadoras, os foguetes e o canhão
    tx, ty = -0.75, 2.12 if k != "C" else 1.98
    if k == "A":
        v.caixa(tx, ty + 0.05, 1.1, 0.1, P["det"], 0.03)
        v.caminho([("M", tx - 0.55, ty + 0.1), ("Q", tx - 0.6, ty + 0.62, tx - 0.1, ty + 0.62),
                   ("L", tx + 0.45, ty + 0.62), ("Q", tx + 0.6, ty + 0.5, tx + 0.55, ty + 0.1)], P["casco"])
        v.caixa(tx, ty + 0.36, 1.0, 0.05, P["sinal"], 0.01, contorno=False)
    elif k == "B":
        v.poli([(tx - 0.55, ty + 0.05), (tx - 0.62, ty + 0.4), (tx - 0.4, ty + 0.62), (tx + 0.5, ty + 0.62),
                (tx + 0.58, ty + 0.05)], P["esc"])
        v.traco([(tx - 0.62, ty + 0.4), (tx - 0.45, ty + 0.92), (tx + 0.5, ty + 0.92), (tx + 0.6, ty + 0.5)],
                P["det"], 5)
    else:
        elipse(v, (tx, ty + 0.3), 0.6, 0.3, P["casco"])
        v.traco([(tx - 0.55, ty + 0.22), (tx, ty + 0.46), (tx + 0.5, ty + 0.3)], P["luz"], 1.6, brilho=True)
    # a metralhadora rotativa e o cano de cima (o canhão)
    my = ty + 0.3
    v.barra((tx - 0.45, my), (tx - 1.55, my), 0.13, P["esc"], 0.02)
    for dy in (-0.035, 0.035):
        v.linha((tx - 1.0, my + dy), (tx - 1.6, my + dy), P["metal"], 2)
    v.caixa(tx + 0.1, my - 0.05, 0.36, 0.26, P["casco2"], 0.04)  # os foguetes
    for dx in (-0.08, 0.02, 0.12):
        v.circ((tx + 0.12 + dx * 0.0 - 0.06 + dx, my - 0.05), 0.035, P["esc"])
    cy = ty + (0.82 if k != "B" else 1.0)
    v.caixa(tx + 0.1, cy, 0.5, 0.2, P["esc"], 0.04)
    v.barra((tx - 0.1, cy), (tx - 1.85, cy), 0.11 if k != "C" else 0.08, P["esc2"] if k != "A" else P["esc"], 0.02)
    v.caixa(tx - 1.85, cy, 0.16 if k == "B" else 0.1, 0.16 if k == "B" else 0.12, P["metal"], 0.02)
    # as luzes da potência na espinha
    for i in range(4):
        v.luz(-0.2 + i * 0.32, (1.95 if k != "C" else 1.25), 0.12, 0.035, c=P["luz"])
    patas_lado(v, k, False)


# ---------------------------------------------------------------- por trás (a câmera)

def tras(v, k, pequeno=False):
    P = PAL[k]
    hy = 1.62 if k != "C" else 1.45
    alto = {"A": 2.45, "B": 2.35, "C": 2.65}[k]
    # as patas: as da frente e do meio atrás, as de trás na frente
    for s in (-1, 1):
        pata(v, k, (s * 0.7, hy), (s * 1.75, alto - 0.1), (s * 2.45, 0.0), True)
        pata(v, k, (s * 0.7, hy), (s * 1.55, alto + 0.05), (s * 2.1, 0.0), True)
    w = 1.55
    if k == "A":
        v.caminho([("M", -w / 2, 1.15), ("L", w / 2, 1.15), ("L", w / 2 + 0.05, 1.42), ("L", -w / 2 - 0.05, 1.42)],
                  P["det"])
        v.caminho([("M", -w / 2 - 0.08, 1.4), ("Q", -w / 2 - 0.1, 2.1, -w / 2 + 0.25, 2.14),
                   ("L", w / 2 - 0.25, 2.14), ("Q", w / 2 + 0.1, 2.1, w / 2 + 0.08, 1.4)], P["casco"])
        for s in (-1, 1):
            for i in range(3):
                v.poli([(s * (0.5 + i * 0.1), 1.45), (s * (0.56 + i * 0.1), 1.45), (s * (0.62 + i * 0.1), 1.62),
                        (s * (0.56 + i * 0.1), 1.62)], P["sinal"], contorno=False)
    elif k == "B":
        v.poli([(-w / 2 - 0.1, 1.28), (-w / 2 - 0.12, 1.9), (-w / 2 + 0.15, 2.16), (w / 2 - 0.15, 2.16),
                (w / 2 + 0.12, 1.9), (w / 2 + 0.1, 1.28)], P["esc"])
        v.poli([(-w / 2, 1.3), (w / 2, 1.3), (w / 2, 1.5), (-w / 2, 1.5)], P["casco"])
        for i in range(10):
            x = -w / 2 + 0.05 + i * 0.15
            v.poli([(x, 1.31), (x + 0.07, 1.31), (x + 0.12, 1.49), (x + 0.05, 1.49)], P["sinal"], contorno=False)
        for s in (-1, 1):
            v.barra((s * 0.55, 2.1), (s * 0.55, 2.75), 0.09, P["esc2"], 0.02)
    else:
        elipse(v, (0.0, 1.38), 0.85, 0.24, P["casco2"])
        for s in (-1, 1):
            elipse(v, (s * 0.42, 1.74), 0.55, 0.36, P["casco"], rot=s * 18)
            v.traco([(s * 0.05, 2.0), (s * 0.55, 1.95), (s * 0.9, 1.55)], P["luz"], 1.6, brilho=not pequeno)
    # a aranha guardada embaixo da traseira
    ay = 1.4 if k != "C" else 1.2
    v.caixa(0.0, ay, 0.55, 0.26, P["casco2"] if k != "C" else P["det2"], 0.05)
    for s in (-1, 1):
        v.traco([(s * 0.2, ay + 0.1), (s * 0.4, ay + 0.3), (s * 0.35, ay - 0.15)], P["esc"], 3)
    # os drones de apoio nas laterais de trás
    for s in (-1, 1):
        sy = 2.25 if k != "C" else 2.1
        v.caixa(s * 1.0, sy, 0.32, 0.18, P["casco2"] if k != "C" else P["det"], 0.04)
        elipse(v, (s * 1.0, sy + 0.14), 0.24, 0.03, P["esc"])
    # a torre por trás: a caixa e o canhão por cima
    ty = 2.12 if k != "C" else 1.98
    if k == "B":
        v.poli([(-0.55, ty), (-0.6, ty + 0.62), (0.6, ty + 0.62), (0.55, ty)], P["esc"])
        v.traco([(-0.62, ty + 0.35), (-0.5, ty + 0.92), (0.5, ty + 0.92), (0.62, ty + 0.35)], P["det"], 5)
    elif k == "A":
        v.caminho([("M", -0.55, ty), ("Q", -0.6, ty + 0.62, -0.2, ty + 0.62), ("L", 0.2, ty + 0.62),
                   ("Q", 0.6, ty + 0.62, 0.55, ty)], P["casco"])
    else:
        elipse(v, (0.0, ty + 0.3), 0.55, 0.3, P["casco"])
    for s in (-1, 1):
        v.circ((s * 0.66, ty + 0.3), 0.09, P["esc"])  # as duas metralhadoras, de costas
    v.caixa(0.0, ty + (0.82 if k != "B" else 1.0), 0.42, 0.2, P["esc"], 0.04)
    # o berço com o drone, na frente da torre (o que a câmera mais vê) e a ferradura do morteiro
    by = ty
    for i in range(6):
        a = math.radians(200 + i * 28)
        tx, tyy = math.cos(a) * 0.62, by + 0.25 + math.sin(a) * 0.12
        v.barra((tx, tyy - 0.05), (tx * 1.1, tyy + 0.35), 0.11, P["esc"], 0.02)
    if k == "A":
        v.caminho([("M", -0.45, by), ("Q", -0.45, by + 0.3, 0.0, by + 0.32), ("Q", 0.45, by + 0.3, 0.45, by)], P["casco2"])
        v.circ((0.0, by + 0.42), 0.23, P["casco"])
        elipse(v, (0.0, by + 0.38), 0.38, 0.07, P["esc"])
        v.luz(0.0, by + 0.5, 0.08, 0.05, c=P["luz"])
        v.caixa(0.0, by + 0.2, 0.75, 0.04, P["sinal"], 0.01, contorno=False)
    elif k == "B":
        v.caixa(0.0, by + 0.3, 0.95, 0.6, P["esc"], 0.03)
        v.caixa(0.0, by + 0.3, 0.58, 0.28, P["casco"], 0.04)
        v.luz(0.0, by + 0.3, 0.22, 0.04, c=P["luz"])
        for s in (-1, 1):
            v.barra((s * 0.47, by + 0.6), (s * 0.75, by + 1.05), 0.06, P["casco"], 0.01)
    else:
        for s in (-1, 1):
            v.poli([(s * 0.05, by + 0.05), (s * 0.6, by + 0.55), (s * 0.75, by + 0.4), (s * 0.45, by - 0.02)], P["casco"])
        v.circ((0.0, by + 0.25), 0.12, P["luz"], brilho=not pequeno)
        v.circ((0.0, by + 0.25), 0.06, "#ffffff")
    # as luzes de trás
    for s in (-1, 1):
        v.luz(s * 0.62, 1.7 if k != "C" else 1.5, 0.08, 0.05, c=P["luz"] if k != "B" else "#ff9a3c")
    for s in (-1, 1):
        pata(v, k, (s * 0.72, hy), (s * 1.45, alto), (s * 1.85, 0.0), False)


# ---------------------------------------------------------------- a folha

def coluna(f, k, x0):
    P = PAL[k]
    nome, frase = NOMES[k]
    f.texto(x0, 118, nome, 30, "#f1f2f4", "bold")
    f.texto(x0, 146, frase, 15, "#a9adb6")
    # de lado
    v = Vista(f, x0 + 400, 560, 98)
    v.regua(-2.95, 3.5)
    lado(v, k)
    v.chao(-2.9, 2.95, "de lado, com tudo instalado · a frente à esquerda")
    # por trás
    f.texto(x0, 680, "por trás, como a câmera vê", 17, "#d6d8dd", "bold")
    t = Vista(f, x0 + 195, 970, 72)
    tras(t, k)
    t.chao(-2.6, 2.6, "")
    # o drone encaixado e voando
    f.texto(x0 + 430, 680, "o drone", 17, "#d6d8dd", "bold")
    d = Vista(f, x0 + 520, 900, 175)
    d.f.add("")
    drone_desenho(d, k, (0.0, 0.55), 1.0, voando=False)
    f.texto(x0 + 520, 1000, "encaixado", 14, "#9a9ea8", ancora="middle")
    d2 = Vista(f, x0 + 700, 900, 175)
    drone_desenho(d2, k, (0.0, 0.85), 1.0, voando=True)
    # o raio do estudo
    d2.poli([(0.0, 0.6), (-0.35, -0.1), (0.35, -0.1)], P["luz"], contorno=False)
    f.add("")
    f.texto(x0 + 700, 1000, "voando, com o raio", 14, "#9a9ea8", ancora="middle")
    # o teste de leitura
    f.texto(x0, 1050, "a silhueta por trás nos quatro chãos", 17, "#d6d8dd", "bold")
    for j, (nome_c, c) in enumerate(CHAOS):
        bx = x0 + j * 197
        f.add(f'<rect x="{bx}" y="1064" width="186" height="128" rx="6" fill="{c}"/>')
        mini = Vista(f, bx + 93, 1176, 21)
        tras(mini, k, pequeno=True)
        f.texto(bx + 8, 1084, nome_c, 13, "#ffffff" if nome_c != "gelo" else "#333")
    # o texto
    y = 1232
    for titulo, linha in TEXTOS[k]:
        if titulo:
            f.texto(x0, y, titulo, 15, P["luz"] if k != "B" else "#e9c95a", "bold")
        f.texto(x0 + 62, y, linha, 15, "#c9ccd3")
        y += 23


def folha_visual_sonda():
    f = Folha(2520, 1480)
    f.texto(30, 50, "A sonda e o drone · três caminhos", 34, "#f4f5f7", "bold")
    f.texto(30, 80, "Fase visual, peça 1 (docs/VISUAL-SONDA.md). Os três mantêm as seis patas, o tamanho e os lugares "
            "das armas da §153; muda a cara. A cabine da frente sai.", 16, "#a9adb6")
    for i, k in enumerate("ABC"):
        coluna(f, k, 30 + i * 835)
        if i:
            f.add(f'<line x1="{12 + i * 835}" y1="100" x2="{12 + i * 835}" y2="1410" stroke="#33363c" stroke-width="2"/>')
    f.texto(30, 1450, "Dá para misturar: o corpo de um caminho com o drone de outro. Depois da escolha, a folha é "
            "ajustada até ficar boa, e só então vem o 3D.", 16, "#a9adb6")
    return f


if __name__ == "__main__":
    salvar(folha_visual_sonda(), "rascunho2d_visual_sonda")
