#!/usr/bin/env python3
"""Folha 2D da nave de quem veio antes (relatório §234): três quedas da nave da base.

O pedido (ele, 2026-12-10): "vamos seguir pra melhoria dos modelos dos itens pesquisaveis, começando pelo modulo
caido que precisa ser igual ao modulo que temos na base hoje, mas danificado ou parcialmente destruido por uma queda".
E depois das primeiras maquetes: "dobra as pernas do modulo de pouso, pra ficar claro que algo deu errado [...] nao tem
como o modulo ficar apoiado nos paines solares (sao frageis demais) e o peso faria o corpo do mudulo cair e encostar
completamente no solo".

As fotos são do jogo (tiradas pela maquete `--foto-sonda --nave-caida`, que saiu quando as três quedas entraram no
jogo, relatório §235; agora é `--foto-sonda --lugares --tipo=nave`) em tools/capturas/nave_caida_folha/: a nave da base de verdade, com as pernas dobradas de cada caminho
(`tools/base_blender.py -- nave_caida_a nave_caida_b nave_caida_c`), posta torta com o casco no chão, ferrugem e
queimado do shader e as luzes apagadas; as pétalas, a rampa e o mastro soltos são cópias postas no chão. O corte
embaixo de cada caminho é desenho, em escala: como ela caiu e o que o modelo ganha (amassados, rastro, cratera).

- A. De lado: entrou baixa, raspou e escorregou até deitar.
- B. Sentada e torta: desceu rápido demais, as pernas cederam abertas, a barriga bateu de um lado.
- C. De cabeça para baixo: capotou no fim da descida e bateu de topo; as pernas para o ar.

    python3 tools/rascunhos_nave_caida.py

Saída: tools/capturas/rascunhos_nave_caida/folha.png (+ .html).
"""
import math
import os

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(AQUI, "capturas")
SAIDA = os.path.join(CAP, "rascunhos_nave_caida")

W, H = 1600, 4130
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
VERMELHO = "#e0574a"
QW, QH = 740, 416  # cada foto (16:9)
CW, CH = 1496, 440  # o corte

# o corte: s = metros para o lado (a nave no meio), y = metros acima do chão
PXM = 17.0
S0 = -44.0
CHAO = 392.0

CASCO = "#4a4f57"
CASCO_B = "#7c838c"
ESCURO = "#2b2f35"
PAINEL = "#3b3550"
AREIA = "#6e4a33"
AREIA_ESC = "#4c3122"


def arq(nome):
    return "file://" + os.path.join(CAP, nome)


def X(s):
    return (s - S0) * PXM


def Y(y):
    return CHAO - y * PXM


def pts(lista):
    return " ".join(f"{X(s):.1f},{Y(y):.1f}" for s, y in lista)


def poli(lista, cor, borda="#8a9199", larg=1.4, op=1.0, tracejado=False):
    t = " stroke-dasharray='6 5'" if tracejado else ""
    return (f"<polygon points='{pts(lista)}' fill='{cor}' stroke='{borda}' stroke-width='{larg}' "
            f"stroke-linejoin='round' opacity='{op}'{t}/>")


def linha(lista, cor, larg=3.0, op=1.0, tracejado=False):
    t = " stroke-dasharray='7 6'" if tracejado else ""
    return (f"<polyline points='{pts(lista)}' fill='none' stroke='{cor}' stroke-width='{larg}' stroke-linecap='round' "
            f"stroke-linejoin='round' opacity='{op}'{t}/>")


def rotulo(s, y, texto, cor=CINZA, tam=15, ancora="middle", peso=400):
    return (f"<text x='{X(s):.1f}' y='{Y(y):.1f}' fill='{cor}' font-size='{tam}' font-weight='{peso}' "
            f"text-anchor='{ancora}'>{texto}</text>")


def aponta(s0, y0, alvo, texto, ancora="middle", cor=TEXTO):
    """Um rótulo em (s0, y0) com um fio até o ponto `alvo` (s, y)."""
    s1, y1 = alvo
    return (linha([(s0, y0 - 0.35 if y1 < y0 else y0 + 0.9), (s1, y1)], "#9aa3ad", 1.2) +
            f"<circle cx='{X(s1):.1f}' cy='{Y(y1):.1f}' r='3' fill='#9aa3ad'/>" + rotulo(s0, y0, texto, cor, 14, ancora))


def seta(lista, cor=LARANJA, tracejado=True):
    """A trajetória da queda: a linha e a ponta no último ponto."""
    (sa, ya), (sb, yb) = lista[-2], lista[-1]
    a = math.atan2(-(yb - ya), sb - sa)
    xb, yb_ = X(sb), Y(yb)
    p1 = (xb - 14 * math.cos(a - 0.42), yb_ - 14 * math.sin(a - 0.42))
    p2 = (xb - 14 * math.cos(a + 0.42), yb_ - 14 * math.sin(a + 0.42))
    return (linha(lista, cor, 2.6, tracejado=tracejado) +
            f"<polygon points='{xb:.1f},{yb_:.1f} {p1[0]:.1f},{p1[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}' fill='{cor}'/>")


# ---------------------------------------------------------------- a nave de lado (de tools/base_blender.py build_nave)

def gira(p, ang):
    c, s = math.cos(ang), math.sin(ang)
    return (p[0] * c - p[1] * s, p[0] * s + p[1] * c)


def nave(pose):
    """As peças da nave de lado, na pose: [(pontos, tipo)], no espaço da nave (y para cima, o meio em x = 0).

    pose: pernas {lado: [(x, y) joelho, (x, y) pé] ou [(x, y) joelho] partida}, petalas {lado: graus a partir de
    aberta ou None}, mastro: graus de torção (None: sem mastro)."""
    pecas = []
    # o escudo de baixo e os jatos
    pecas.append(([(-3.45, 1.9), (3.45, 1.9), (4.3, 3.4), (-4.3, 3.4)], "escuro"))
    for bx in (-1.8, 1.8):
        pecas.append(([(bx - 0.68, 1.15), (bx + 0.68, 1.15), (bx + 0.36, 1.9), (bx - 0.36, 1.9)], "escuro"))
    # o corpo, a faixa laranja e o topo
    pecas.append(([(-4.1, 3.4), (4.1, 3.4), (4.1, 10.75), (-4.1, 10.75)], "casco"))
    for yb in (5.0, 7.2, 9.4):
        pecas.append(([(-4.1, yb), (4.1, yb), (4.1, yb + 0.08), (-4.1, yb + 0.08)], "risco"))
    pecas.append(([(-4.6, 10.75), (4.6, 10.75), (4.6, 11.2), (-4.6, 11.2)], "laranja"))
    pecas.append(([(-4.05, 11.2), (4.05, 11.2), (3.5, 12.0), (-3.5, 12.0)], "escuro"))
    # as pétalas (painéis), dobradiça em (±4,4, 11,2), 9,4 m
    for lado, ang in pose.get("petalas", {}).items():
        if ang is None:
            continue
        a = math.radians(ang)
        d = (lado * math.cos(a), math.sin(a))
        n = (-d[1] * 0.18 * lado, d[0] * 0.18 * lado)
        h = (lado * 4.4, 11.2)
        f = (h[0] + d[0] * 9.4, h[1] + d[1] * 9.4)
        pecas.append(([(h[0] - n[0], h[1] - n[1]), (f[0] - n[0], f[1] - n[1]), (f[0] + n[0], f[1] + n[1]),
                       (h[0] + n[0], h[1] + n[1])], "painel"))
    # o mastro
    if pose.get("mastro") is not None:
        a = math.radians(pose["mastro"])
        topo = (math.sin(-a) * 9.5, 12.0 + math.cos(a) * 9.5)
        pecas.append(([(0.0, 12.0), topo], "mastro"))
    # as pernas: o quadril em (±4,25, 5,45)
    for lado, perna in pose.get("pernas", {}).items():
        q = (lado * 4.25, 5.45)
        cadeia = [q] + [(lado * x, y) for x, y in perna]
        pecas.append((cadeia, "perna" if len(perna) > 1 else "perna_partida"))
    return pecas


def desenhar_nave(pecas, ang, s, afunda):
    """A nave girada `ang` graus (anti-horário), com o meio do casco em `s` e o casco `afunda` m dentro do chão.
    Devolve o desenho e a função que leva um ponto da nave para o corte (para os rótulos)."""
    a = math.radians(ang)
    giradas = [([gira(p, a) for p in lista], tipo) for lista, tipo in pecas]
    casco = [p for lista, tipo in giradas if tipo in ("casco", "escuro", "laranja") for p in lista]
    dy = -afunda - min(p[1] for p in casco)
    dx = s - (min(p[0] for p in casco) + max(p[0] for p in casco)) / 2

    def onde(p):
        g = gira(p, a)
        return (g[0] + dx, g[1] + dy)

    out = ""
    ordem = {"perna": 0, "perna_partida": 0, "painel": 1, "mastro": 1, "escuro": 2, "casco": 2, "laranja": 3,
             "risco": 4}
    for lista, tipo in sorted(giradas, key=lambda g: ordem[g[1]]):
        q = [(x + dx, y + dy) for x, y in lista]
        if tipo == "casco":
            out += poli(q, CASCO, CASCO_B)
        elif tipo == "escuro":
            out += poli(q, ESCURO, "#5a6068")
        elif tipo == "laranja":
            out += poli(q, LARANJA, LARANJA)
        elif tipo == "risco":
            out += poli(q, "#32363c", "#32363c", 0.5)
        elif tipo == "painel":
            out += poli(q, PAINEL, "#c9b8a2", 1.6)
        elif tipo == "mastro":
            out += linha(q, "#9aa0a6", 5.0)
            out += f"<circle cx='{X(q[-1][0]):.1f}' cy='{Y(q[-1][1]):.1f}' r='9' fill='#c8ccd0'/>"
        elif tipo in ("perna", "perna_partida"):
            out += linha(q, "#a3a9b0", 6.0)
            out += f"<circle cx='{X(q[1][0]):.1f}' cy='{Y(q[1][1]):.1f}' r='5' fill='{LARANJA}'/>"
            if tipo == "perna":
                pe = q[-1]
                out += poli([(pe[0] - 0.55, pe[1] - 0.3), (pe[0] + 0.55, pe[1] - 0.3), (pe[0] + 0.45, pe[1]),
                             (pe[0] - 0.45, pe[1])], ESCURO, "#5a6068")
            else:
                out += f"<circle cx='{X(q[-1][0]):.1f}' cy='{Y(q[-1][1]):.1f}' r='4' fill='{VERMELHO}'/>"
    return out, onde


def peca_no_chao(s, comp, tipo="painel", inclina=0.0, afunda=0.1):
    """Uma pétala (ou o mastro) solta, deitada no chão a partir de `s`."""
    a = math.radians(inclina)
    p0 = (s, -afunda + 0.25)
    p1 = (s + math.cos(a) * comp, -afunda + 0.25 + math.sin(a) * comp)
    if tipo == "mastro":
        return (linha([p0, p1], "#9aa0a6", 5.0) +
                f"<circle cx='{X(p1[0]):.1f}' cy='{Y(p1[1]) - 6:.1f}' r='8' fill='#c8ccd0'/>")
    n = (-math.sin(a) * 0.36, math.cos(a) * 0.36)
    return poli([p0, p1, (p1[0] + n[0], p1[1] + n[1]), (p0[0] + n[0], p0[1] + n[1])], PAINEL, "#c9b8a2", 1.6)


def chao(sulcos=(), morros=(), crateras=()):
    """O chão: a linha, a terra embaixo, os sulcos (s0, s1, fundo), os morros de areia (s, largura, altura) e as
    crateras (s, raio, fundo)."""
    out = (f"<rect x='0' y='{CHAO:.1f}' width='{CW}' height='{CH - CHAO:.1f}' fill='{AREIA_ESC}'/>"
           f"<line x1='0' y1='{CHAO:.1f}' x2='{CW}' y2='{CHAO:.1f}' stroke='{AREIA}' stroke-width='2'/>")
    for s0, s1, fundo in sulcos:
        out += poli([(s0, 0.02), (s0 + 2.0, -fundo), (s1 - 1.0, -fundo), (s1, 0.02)], "#2e1d14", "#2e1d14", 0.5)
    for s, larg, alto in morros:
        out += poli([(s - larg / 2, 0.0), (s - larg * 0.1, alto), (s + larg * 0.15, alto * 0.85), (s + larg / 2, 0.0)],
                    AREIA, AREIA, 0.5)
    for s, r, fundo in crateras:
        out += poli([(s - r - 2.2, 0.0), (s - r - 0.8, 0.9), (s - r + 0.6, -fundo), (s + r - 0.6, -fundo),
                     (s + r + 0.8, 0.9), (s + r + 2.2, 0.0)], "#2e1d14", AREIA, 1.2)
    return out


def escala():
    """10 m de régua e a sonda (o robô) de pé, para a escala."""
    out = linha([(-42.5, -1.1), (-32.5, -1.1)], "#c8ccd0", 2.0)
    out += rotulo(-37.5, -1.75, "10 m", "#c8ccd0", 13)
    return out


def sonda(s):
    """A sonda de pé, 2,6 m, um pictograma."""
    out = ""
    for d in (-1.6, -0.6, 0.6, 1.6):
        out += linha([(s + d * 0.35, 1.3), (s + d * 0.8, 2.1), (s + d, 0.05)], "#9aa0a6", 3.0)
    out += poli([(s - 1.1, 1.0), (s + 1.1, 1.0), (s + 1.1, 2.2), (s - 1.1, 2.2)], "#d7d9dc", "#8a9097")
    out += poli([(s - 0.6, 2.2), (s + 0.6, 2.2), (s + 0.6, 2.7), (s - 0.6, 2.7)], "#bfc3c8", "#8a9097")
    return out


# ---------------------------------------------------------------- os três cortes

def corte_a():
    pose = {"pernas": {-1: [(4.9, 7.0), (5.0, 9.8)], 1: [(7.2, 7.5), (9.6, 10.5)]},
            "petalas": {1: 48.0, -1: None}}
    out = chao(sulcos=[(-34.0, -6.0, 0.9)], morros=[(9.5, 7.0, 1.7)])
    out += seta([(-43.5, 15.0), (-37.0, 4.0), (-34.0, 0.4)])
    out += linha([(-33.0, 0.3), (-8.0, 0.3)], LARANJA, 2.0, tracejado=True)
    out += peca_no_chao(-30.0, 8.6, "mastro", 2.0)
    out += peca_no_chao(-19.0, 9.4, inclina=-3.0, afunda=0.4)
    out += peca_no_chao(15.0, 9.4, inclina=4.0)
    nv, onde = desenhar_nave(nave(pose), 86.0, 0.0, 0.9)
    out += nv
    out += sonda(30.0)
    out += aponta(-38.5, 9.0, (-34.0, 0.6), "raspou aqui", "end")
    out += aponta(-13.0, 6.0, (-13.0, -0.5), "o rastro, 30 m")
    out += aponta(-24.0, 3.4, (-26.0, 0.6), "o mastro partido")
    out += aponta(-14.0, 13.0, onde((0.0, 12.0)), "o topo amassado", "end")
    out += aponta(-10.0, 20.0, onde((7.75, 14.9)), "a pétala de cima, presa, para o céu", "end")
    out += aponta(10.0, 18.0, onde((7.2, 7.5)), "as pernas de cima, tortas no ar (uma partida)", "start")
    out += aponta(13.0, 6.0, onde((-4.9, 7.0)), "as de baixo, amassadas sob o casco e enterradas", "start")
    out += aponta(21.0, 3.0, (19.5, 0.5), "pétala arrancada", "start")
    out += aponta(10.5, 3.6, (9.5, 1.5), "a areia empurrada", "middle")
    out += escala()
    return out


def corte_b():
    pose = {"pernas": {-1: [(7.0, 4.8), (9.0, 0.0)], 1: [(6.9, 3.0)]},
            "petalas": {-1: 92.0, 1: 18.0}, "mastro": 38.0}
    out = chao(crateras=[(0.0, 7.5, 0.9)], morros=[(-11.5, 4.0, 0.9)])
    nv, onde = desenhar_nave(nave(pose), -12.0, 0.0, 0.6)
    out += nv
    out += seta([(15.0, 22.0), (12.0, 16.5)])
    out += rotulo(15.5, 21.0, "rápido demais", LARANJA, 14, "start")
    out += peca_no_chao(13.0, 9.4, inclina=3.0)
    out += poli([(-22.0, 0.0), (-14.0, 0.0), (-14.4, 0.7), (-21.6, 0.7)], "#5a6068", "#8a9199")
    out += sonda(-32.0)
    out += aponta(-18.0, 3.6, (-18.0, 0.7), "a rampa caída")
    out += aponta(-22.0, 13.0, onde((-7.0, 4.8)), "as pernas cederam abertas", "end")
    out += aponta(20.0, 9.0, onde((6.9, 3.0)), "uma partida no joelho", "start")
    out += aponta(20.0, 5.0, onde((3.9, 2.6)), "a barriga bateu e cavou deste lado", "start")
    out += aponta(20.0, 13.5, onde((9.15, 12.75)), "tentou abrir as pétalas", "start")
    out += aponta(-17.0, 21.0, onde((-5.85, 19.4)), "o mastro torto", "end")
    out += aponta(27.0, 2.6, (22.0, 0.45), "pétala caída", "start")
    out += escala()
    return out


def corte_c():
    pose = {"pernas": {-1: [(6.4, 3.6), (5.2, 0.0)], 1: [(6.6, 5.2)]}, "petalas": {}}
    out = chao(crateras=[(0.0, 6.0, 1.4)])
    out += seta([(-40.0, 15.0), (-30.0, 19.0), (-18.0, 18.0), (-11.0, 14.0)])
    out += rotulo(-30.0, 20.2, "capotou", LARANJA, 14)
    nv, onde = desenhar_nave(nave(pose), 190.0, 0.0, 1.2)
    out += nv
    out += peca_no_chao(-23.5, 9.4, inclina=-2.0)
    out += peca_no_chao(13.0, 9.4, inclina=6.0)
    out += peca_no_chao(25.0, 8.6, "mastro", 1.0)
    out += sonda(-32.0)
    out += aponta(-14.0, 4.0, onde((0.0, 12.0)), "o topo amassado, enterrado", "end")
    out += aponta(-14.0, 10.5, onde((-6.4, 3.6)), "as pernas para o ar, dobradas por cima da barriga", "end")
    out += aponta(13.0, 16.0, onde((1.8, 1.15)), "os jatos para o céu", "start")
    out += aponta(13.0, 10.0, onde((6.6, 5.2)), "uma partida", "start")
    out += aponta(17.0, 3.4, (17.0, 0.9), "as quatro pétalas arrancadas", "start")
    out += aponta(30.0, 2.6, (29.0, 0.5), "o mastro", "start")
    out += escala()
    return out


def corte(fn, legenda):
    return (f"<div class='corte'><svg width='{CW}' height='{CH}' viewBox='0 0 {CW} {CH}' "
            f"font-family='-apple-system, Helvetica Neue, sans-serif'>{fn()}</svg>"
            f"<div class='leg'>{legenda}</div></div>")


def quadro(nome, legenda):
    return (f"<div class='q'><img class='tela' src='{arq(nome)}'>"
            f"<div class='leg'>{legenda}</div></div>")


BIOMAS = "<b>Deserto</b> {d} <b>Gelo</b> {g} <b>Floresta</b> {f} <b>Alagado</b> {a}"

CAMINHOS = [
    ("A", "De lado", "nave_caida_folha/a_folha.png", "nave_caida_folha/a_lado.png", corte_a,
     "Entrou baixa e de lado, raspou o chão e escorregou uns 30 m até deitar. O casco deitado na areia, com as pernas "
     "de baixo amassadas contra ele e enterradas; as de cima tortas no ar, uma partida no joelho. Três pétalas "
     "arrancadas no caminho; a de cima ainda presa, meio fechada, apontando para o céu; o mastro partido no começo do "
     "rastro e a rampa pendurada. É a que mais conta uma história: o rastro leva o olho até ela.",
     "o lado de baixo e o topo amassados, chapas soltas e dobradas, a fuligem dos jatos; o rastro no chão (um sulco de "
     "30 m) com a areia empurrada na frente da nave e as peças pelo caminho",
     dict(d="o rastro meio coberto de areia e uma duna encostada no casco.",
          g="o rastro é uma vala no gelo rachado, neve no lado de cima.",
          f="cipós subindo pelas pernas no ar, mato crescido no rastro.",
          a="o rastro virou um canal de água, o casco meio afundado."),
     "médio: a nave da base no kit Blender com as pernas desta pose e os amassados; o rastro e a areia vão no enfeite "
     "do bioma (lugares_glb.py). É a mais comprida no chão (uns 45 m com o rastro)"),
    ("B", "Sentada e torta", "nave_caida_folha/b_folha.png", "nave_caida_folha/b_lado.png", corte_b,
     "Desceu certo, mas rápido demais: os jatos falharam no fim. As seis pernas cederam abertas para os lados, uma "
     "partida no joelho, e a barriga bateu e cavou de um lado (12° de torta). Ainda tentou abrir as pétalas: duas "
     "meio abertas no alto, uma caída ao lado, uma fechada; o mastro torto e a rampa caída. É a mais parecida com a "
     "base: o jogador reconhece a nave dele na hora.",
     "as pernas abertas e dobradas, o escudo de baixo amassado onde bateu, a cratera rasa embaixo com a borda "
     "levantada; as pétalas tortas nas dobradiças",
     dict(d="uma duna encostada no lado baixo, areia dentro da rampa aberta.",
          g="a cratera congelada, gelo subindo pelas pernas.",
          f="raízes por baixo da barriga, uma árvore crescendo pela pétala caída.",
          a="o lado baixo dentro da água, as pernas de lá submersas."),
     "o mais barato: a nave da base com as pernas desta pose e os amassados de baixo; as pétalas abertas são as da "
     "base, só tortas. A mais alta das três (as pétalas e o mastro a uns 20 m): vê-se de longe"),
    ("C", "De cabeça para baixo", "nave_caida_folha/c_folha.png", "nave_caida_folha/c_lado.png", corte_c,
     "Capotou no fim da descida e bateu de topo. O topo amassado e enterrado, as pernas para o ar, dobradas por cima "
     "da barriga como as de um bicho morto, uma partida; os jatos apontando para o céu. As quatro pétalas arrancadas e "
     "espalhadas em volta, o mastro partido no chão. De longe lê como um bicho de pernas para cima: a mais dramática.",
     "o topo esmagado, a cratera do choque, as pétalas tortas e rachadas no chão em volta; os bocais dos jatos virados "
     "para cima (dá um ninho ou água de chuva dentro deles)",
     dict(d="areia acumulada entre as pernas, a cratera meio cheia.",
          g="neve em cima da barriga virada, gelo pendurado nas pernas.",
          f="um jardim crescido em cima da barriga, cipós descendo pelas pernas.",
          a="afundada até a metade, as pernas saindo da água."),
     "médio: a nave da base virada, com as pernas desta pose, o topo amassado e as pétalas soltas como peças no chão "
     "(o mesmo painel, quatro cópias tortas)"),
]


def html():
    linhas = [f"""
<div class='cartao'>
  <div class='titulo'><b class='hoje'>Hoje:</b> a nave de quem veio antes e a nave da base</div>
  <div class='quadros'>{quadro("lugares/01_deserto_nave_dia.png", "o lugar de hoje no deserto: um casco de seis lados do desenho 2D, tombado")}{quadro("nave_caida_folha/base.png", "a nave da base, o modelo que a nave caída passa a ser")}</div>
  <div class='texto'>A nave de quem veio antes passa a ser a mesma nave da base: outra missão da Terra, que não conseguiu
  pousar. Nas três quedas as pernas ficam dobradas (algo deu errado no pouso) e o casco encosta no chão: as pétalas são
  painéis solares finos e não aguentam o peso, então nenhuma escora a nave. As luzes apagadas, a ferrugem e o queimado
  são os do shader das máquinas; o enfeite de cada bioma (areia, gelo, cipós, água) e a sonda morta no pé ficam como
  estão no lugar de hoje.</div>
</div>"""]
    for letra, nome, f1, f2, fn, texto, modelo, biomas, custo in CAMINHOS:
        linhas.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='quadros'>{quadro(f1, "maquete no jogo: a nave da base com as pernas dobradas, posta no chão")}{quadro(f2, "do outro lado (a sonda à frente, para a escala)")}</div>
  {corte(fn, "o corte, de lado, em escala: como caiu e o que o modelo ganha")}
  <div class='texto'>{texto}</div>
  <div class='texto'><span class='rot'>O modelo ganha:</span> {modelo}.</div>
  <div class='texto bi'>{BIOMAS.format(**biomas)}</div>
  <div class='custo'>Para fazer: {custo}.</div>
</div>""")
    return f"""<html><head><meta charset='utf-8'><style>
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1480px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:16px 18px; margin:16px 34px; }}
.titulo {{ font-size:19px; margin-bottom:10px; }}
.titulo b {{ color:{LARANJA}; }}
.titulo b.hoje {{ color:{CINZA}; }}
.quadros {{ display:flex; gap:16px; }}
.q {{ width:{QW}px; }}
.tela {{ width:{QW}px; height:{QH}px; border-radius:8px; object-fit:cover; }}
.corte {{ margin-top:12px; }}
.corte svg {{ background:#1a1f26; border-radius:8px; display:block; }}
.leg {{ color:{CINZA}; font-size:12.5px; margin-top:5px; }}
.texto {{ color:{TEXTO}; line-height:1.45; margin-top:8px; max-width:1500px; font-size:14px; }}
.texto .rot {{ color:{LARANJA}; }}
.bi b {{ color:{CIANO}; font-weight:500; margin-left:10px; }}
.bi b:first-child {{ margin-left:0; }}
.custo {{ color:{CINZA}; margin-top:6px; font-size:13px; }}
</style></head><body>
<div class='topo'><h1>A nave de quem veio antes: três quedas da nave da base</h1>
<p>O mesmo modelo da base, que não conseguiu pousar. As fotos são do jogo: a nave da base com as pernas dobradas de
cada caminho (já feitas no Blender), posta torta com o casco no chão; as pétalas, o mastro e a rampa soltos são cópias.
Os amassados, as chapas arrancadas, o rastro e a cratera ainda não estão no modelo: estão no corte, em escala.</p></div>
{''.join(linhas)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
