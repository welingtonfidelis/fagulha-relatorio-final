#!/usr/bin/env python3
"""Folha 2D do espaço do mapa na tela (relatório §331): três jeitos antes de mexer no jogo.

O pedido (ele, 2026-12-15, vendo o mapa na oficina da §330): "o espaço do mapa na tela parece mal aproveitado, esse
card lateral que mostra as informaçoes do local selecionado no mapa pode ser menor ou ser flutuante em cima do mapa".

A tela é 16:9 e o território é um círculo (os lugares vão até 660 m da base, num mundo de 1440 m): o quadrado do mapa
fica preso pela altura. Hoje ele tem 840 px (0,58 px por metro) e o card largo sobra à direita.

- A. Card menor ao lado: o mapa com 880 px no meio e o card estreito, com o título pequeno.
- B. Card flutuante junto do ponto: o mapa cortado no território (as quinas do quadrado não têm nada) ocupa a altura
  toda; o título e as contas vão nas quinas; o card pequeno abre ao lado do ponto escolhido.
- C. Mapa de ponta a ponta: a carta toma a tela inteira com quase o dobro do tamanho; a vista anda com a mira; o card
  fica num canto, por cima, e um mapinha mostra onde se está.

O planeta e a partida são os da folha da §326 (tools/rascunhos_mapa.py: o deserto da semente 914154241, a sonda que
estudou cinco lugares, o cofre preso pelo zoom e marcado). Em todos, a coluna da oficina à esquerda com o mapa
escolhido.

    python3 tools/rascunhos_mapa_card.py

Saída: tools/capturas/rascunhos_mapa/folha_card.png (+ .html).
"""
import math
import os

from rascunhos_hud import foto
from rascunhos_mapa import (BRANCO, CARTAO, CIANO, CINZA, ESCOLHIDO, ESTUDADOS, FERRUGEM, FUNDO, LARANJA, NIVEIS,
                            SONDA, TEXTO, VERMELHO, DADOS, amostras, carregar, conhecido, ico, linhas_do, losango,
                            mascara, nome_maiusculo, ponto, sonda_seta, texto, visto)
from rascunhos_mapa_atalho import PARTES, coluna

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_mapa")
SW, SH = 1600, 900
W, H = 1660, 3330
LONGE = 660  # m: o território
ESC_HOJE = 840 / 1440

COFRE = 99  # o escolhido nas três (o cofre, marcado)


def carta(d, am, M, esc, ident, clip=None, escala=1.0, nomes=True, nome_escolhido=True):
    """A carta: o chão, a névoa, o território, a base, os ninhos, os destroços, os lugares e a sonda."""
    mapa = os.path.join(DADOS, "mapa.png")
    x0, y0 = M(-720, -720)
    lado = 1440 * esc
    cp = f"clip-path='url(#{clip})'" if clip else ""
    out = f"<defs>{mascara('nv_' + ident, am, M, esc, borra=10 * esc / ESC_HOJE)}</defs>"
    out += f"<g {cp}>"
    out += f"<rect x='-100' y='-100' width='{SW + 200}' height='{SH + 200}' fill='#07090c'/>"
    out += f"<image href='file://{mapa}' x='{x0:.1f}' y='{y0:.1f}' width='{lado:.1f}' height='{lado:.1f}'/>"
    out += (f"<rect x='{x0:.1f}' y='{y0:.1f}' width='{lado:.1f}' height='{lado:.1f}' fill='#0c0f14' opacity='0.93' "
            f"mask='url(#nv_{ident})'/>")
    cx, cy = M(0, 0)
    out += (f"<circle cx='{cx:.1f}' cy='{cy:.1f}' r='{LONGE * esc:.1f}' fill='none' stroke='{BRANCO}' "
            f"stroke-opacity='0.22' stroke-dasharray='{4 * escala} {7 * escala}'/>")
    out += ico("base", cx, cy, 20 * escala, "#9fe0a0", 2.0)
    for n in d["ninhos"]:
        if visto(n, am):
            x, y = M(*n)
            out += ico("ninho", x, y, 18 * escala, VERMELHO, 1.8)
    for k, p in enumerate(d["destrocos"]):
        if visto(p, am) and k != 0:
            x, y = M(*p)
            out += ico("sonda", x, y, 16 * escala, FERRUGEM, 1.7)
    for l in d["lugares"]:
        if conhecido(l, am):
            x, y = M(l["x"], l["z"])
            out += ponto(l, x, y, escala, nomes=nomes and (nome_escolhido or l["id"] != COFRE),
                         escolhido=l["id"] == COFRE)
    x, y = M(SONDA[0], SONDA[1])
    out += sonda_seta(x, y, SONDA[2], 13 * escala)
    out += "</g>"
    return out


def cartao(l, x, y, w, tam=15, passo=27, titulo=18, opaco=0.9):
    """O card do escolhido, compacto: o nome e as linhas de ícone, menores que as de hoje (21/16 px, 34 de passo)."""
    linhas = linhas_do(l)
    alto = titulo + 30 + passo * len(linhas)
    out = (f"<rect x='{x}' y='{y}' width='{w}' height='{alto}' rx='4' fill='#0e1012' opacity='{opaco}'/>"
           f"<rect x='{x}' y='{y}' width='3' height='{alto}' fill='{LARANJA}'/>")
    out += texto(x + 18, y + titulo + 12, nome_maiusculo(l), titulo, BRANCO, peso=600)
    yy = y + titulo + 12 + passo + 2
    for ic, cor_i, t, extra in linhas:
        out += ico(ic, x + 28, yy - 5, 17, cor_i, 1.7) if ic else ""
        out += texto(x + 46, yy, t, tam, TEXTO)
        if extra and t.startswith("nível"):
            nv = l["nivel"]
            out += "".join(f"<circle cx='{x + 46 + 62 + i * 9:.1f}' cy='{yy - 5:.1f}' r='3' fill='{NIVEIS[nv - 1]}'/>"
                           for i in range(nv))
        yy += passo
    return out, alto


def contas(d, am, x, y, tam=16):
    conh = [l for l in d["lugares"] if conhecido(l, am)]
    est = sum(1 for l in conh if l["id"] in ESTUDADOS)
    out = ico("check", x + 10, y - 6, 18, "#9aa3ad", 2.4) + texto(x + 26, y, f"{est}", tam, TEXTO)
    out += losango(x + 64, y - 6, 5.5, CIANO) + texto(x + 76, y, f"{len(conh) - est}", tam, TEXTO)
    out += texto(x + 104, y, f"de {len(d['lugares'])} no planeta", tam - 2, CINZA)
    return out


def a_coluna():
    return coluna(70, 250, 0, PARTES)


def fundo_mundo():
    # o mundo da oficina por trás, escurecido (a carta cobre com 92 %)
    return (f"<rect width='{SW}' height='{SH}' fill='#2a1a12'/>"
            f"<rect width='{SW}' height='{SH}' fill='#03050a' opacity='0.92'/>")


def cofre(d):
    return next(l for l in d["lugares"] if l["id"] == COFRE)


# ---------------------------------------------------------------- A. card menor ao lado

def tela_a(d, am):
    lado = 880
    esc = lado / 1440
    mx, my = 210, 10

    def M(x, z):
        return (mx + (x + 720) * esc, my + (z + 720) * esc)
    s = fundo_mundo()
    s += f"<clipPath id='ca'><rect x='{mx}' y='{my}' width='{lado}' height='{lado}'/></clipPath>"
    s += carta(d, am, M, esc, "a", "ca")
    s += f"<rect x='{mx}' y='{my}' width='{lado}' height='{lado}' fill='none' stroke='#2a2f37'/>"
    s += texto(mx + lado - 22, my + 32, "N", 16, LARANJA, "middle", 700)
    x = mx + lado + 50
    s += texto(x, 62, "MAPA", 30, LARANJA, peso=600)
    s += texto(x + 1, 88, "Brilyshaen V · deserto", 15, CINZA)
    c, alto = cartao(cofre(d), x, 118, 360)
    s += c
    s += contas(d, am, x, 118 + alto + 40)
    return s + a_coluna()


# ---------------------------------------------------------------- B. card flutuante junto do ponto

def tela_b(d, am):
    # o território inteiro na altura toda: o círculo de 660 m mais a folga dos nomes em 900 px
    esc = SH / (2 * LONGE + 60)
    cx_t, cy_t = SW / 2 + 30, SH / 2

    def M(x, z):
        return (cx_t + x * esc, cy_t + z * esc)
    lado = 1440 * esc
    x0, y0 = M(-720, -720)
    s = fundo_mundo()
    s += f"<clipPath id='cb'><rect x='{x0:.1f}' y='0' width='{lado:.1f}' height='{SH}'/></clipPath>"
    s += carta(d, am, M, esc, "b", "cb", nome_escolhido=False)  # (o nome está no card)
    s += f"<rect x='{x0:.1f}' y='0' width='{lado:.1f}' height='{SH}' fill='none' stroke='#2a2f37'/>"
    # nas quinas do mapa (fora do território): o título, o norte e as contas
    s += texto(x0 + 24, 48, "MAPA", 26, LARANJA, peso=600)
    s += texto(x0 + 25, 72, "Brilyshaen V · deserto", 14, CINZA)
    s += texto(x0 + lado - 24, 46, "N", 16, LARANJA, "middle", 700)
    s += contas(d, am, x0 + 20, SH - 28, 15)
    # o card ao lado do ponto, com a linha até ele (vira para o lado que tem espaço)
    px, py = M(cofre(d)["x"], cofre(d)["z"])
    w = 300
    cx, cy = px + 46, py - 26
    c, alto = cartao(cofre(d), cx, cy, w, tam=14, passo=24, titulo=16, opaco=0.93)
    s += f"<polyline points='{px + 22:.1f},{py:.1f} {cx:.1f},{py:.1f}' fill='none' stroke='{LARANJA}' stroke-width='1.4'/>"
    s += c
    return s + a_coluna()


# ---------------------------------------------------------------- C. mapa de ponta a ponta

def tela_c(d, am):
    esc = 1.1  # px por metro (hoje 0,58): a vista anda com a mira
    l = cofre(d)
    vx, vz = (l["x"] + SONDA[0]) / 2 + 40, (l["z"] + SONDA[1]) / 2 + 40  # o meio da vista, em metros

    def M(x, z):
        return (SW / 2 + 60 + (x - vx) * esc, SH / 2 + (z - vz) * esc)
    s = f"<rect width='{SW}' height='{SH}' fill='#07090c'/>"
    s += carta(d, am, M, esc, "c", None, escala=1.25)
    # a sombra das beiras (o card e o título leem por cima)
    s += ("<defs><linearGradient id='gc' x1='0' x2='1'><stop offset='0' stop-color='#000' stop-opacity='0.55'/>"
          "<stop offset='0.12' stop-color='#000' stop-opacity='0'/><stop offset='0.75' stop-color='#000' "
          "stop-opacity='0'/><stop offset='1' stop-color='#000' stop-opacity='0.5'/></linearGradient></defs>")
    s += f"<rect width='{SW}' height='{SH}' fill='url(#gc)'/>"
    s += texto(140, 58, "MAPA", 26, LARANJA, peso=600)
    s += texto(141, 82, "Brilyshaen V · deserto", 14, CINZA)
    # o card no canto de cima, por cima do mapa
    c, alto = cartao(l, SW - 30 - 330, 26, 330, opaco=0.86)
    s += c
    # o mapinha embaixo à direita: o território inteiro, o visto e o retângulo da vista
    r_m = 70
    mcx, mcy = SW - 30 - r_m, SH - 30 - r_m
    e2 = r_m / LONGE

    def m2(x, z):
        return (mcx + x * e2, mcy + z * e2)
    s += f"<circle cx='{mcx}' cy='{mcy}' r='{r_m + 8}' fill='#0e1012' opacity='0.85'/>"
    for x, z, r in am[::3]:
        px, py = m2(x, z)
        s += f"<circle cx='{px:.1f}' cy='{py:.1f}' r='{r * e2:.1f}' fill='#c0703c' opacity='0.35'/>"
    s += f"<circle cx='{mcx}' cy='{mcy}' r='{r_m}' fill='none' stroke='{BRANCO}' stroke-opacity='0.3'/>"
    for lg in d["lugares"]:
        if conhecido(lg, am):
            px, py = m2(lg["x"], lg["z"])
            cor = "#9aa3ad" if lg["id"] in ESTUDADOS else CIANO
            s += f"<circle cx='{px:.1f}' cy='{py:.1f}' r='1.8' fill='{cor}'/>"
    vw, vh = SW / esc, SH / esc
    ax, ay = m2(vx - (SW / 2 + 60) / esc, vz - SH / 2 / esc)
    s += (f"<rect x='{ax:.1f}' y='{ay:.1f}' width='{vw * e2:.1f}' height='{vh * e2:.1f}' fill='none' "
          f"stroke='{LARANJA}' stroke-width='1.4'/>")
    s += contas(d, am, SW - 30 - 2 * r_m - 260, SH - 36, 15)
    # a mira da carta (anda com o analógico; perto da beira, a vista anda junto)
    px, py = M(l["x"], l["z"])
    for vxx, vyy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        s += (f"<line x1='{px + vxx * 30:.1f}' y1='{py + vyy * 30:.1f}' x2='{px + vxx * 40:.1f}' "
              f"y2='{py + vyy * 40:.1f}' stroke='{BRANCO}' stroke-opacity='0.7' stroke-width='1.6'/>")
    return s + a_coluna()


CAMINHOS = [
    ("A", "Card menor ao lado", tela_a,
     "O card encolhe (letras de 15 px, linhas mais juntas, 360 px de largura no lugar de 520) e o título fica "
     "pequeno. O mapa vai para o meio e cresce um pouco, de 840 para 880 px.",
     "O mais simples, só a arrumação. O ganho é pequeno: o mapa é quadrado e já está preso pela altura da tela."),
    ("B", "Card flutuante junto do ponto", tela_b,
     "O mapa é cortado no território (as quinas do quadrado não têm lugar nenhum) e ocupa a altura toda: fica 13% "
     "maior que hoje. O título, o norte e as contas vão para as quinas do mapa. O card, pequeno, abre ao lado do ponto "
     "escolhido, com uma linha até ele, e vira para o outro lado perto da beira.",
     "Pouco trabalho. As faixas dos lados ficam com o mundo da oficina escurecido, como hoje."),
    ("C", "Mapa de ponta a ponta", tela_c,
     "A carta toma a tela inteira, com quase o dobro do tamanho (1,1 px por metro; hoje 0,58): pontos e nomes "
     "maiores, bons de ler na TV. Não cabe o território todo: a vista anda junto com a mira quando ela chega perto da "
     "beira, e um mapinha no canto mostra onde a vista está. O card fica no canto de cima, por cima do mapa.",
     "O mais trabalhoso: a vista que anda e o mapinha. O chão de cima de hoje (384 px) borraria nesse tamanho; "
     "precisa de um com o dobro de lado, feito aos poucos na carga."),
]


def html():
    d = carregar()
    am = amostras()
    letra = os.path.join(AQUI, "..", "assets", "ui", "letras", "exo2", "Exo2-SemiBold.ttf")
    cartoes = ""
    for letra_c, nome, fn, txt, custo in CAMINHOS:
        cartoes += f"""
<div class='cartao'>
  <div class='titulo'><b>{letra_c}.</b> {nome}</div>
  <svg width='1590' height='{1590 * SH / SW:.0f}' viewBox='0 0 {SW} {SH}' font-family='Exo 2, sans-serif'
       style='display:block;border-radius:8px'>{fn(d, am)}</svg>
  <div class='texto'>{txt}</div>
  <div class='custo'>{custo}</div>
</div>"""
    return f"""<html><head><meta charset='utf-8'><style>
@font-face {{ font-family:'Exo 2'; src:url('file://{os.path.abspath(letra)}'); }}
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1560px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:14px 17px 16px; margin:16px 17px; }}
.titulo {{ font-size:19px; margin-bottom:10px; }}
.titulo b {{ color:{LARANJA}; }}
.texto {{ line-height:1.45; margin-top:10px; font-size:14.5px; }}
.custo {{ color:{CINZA}; margin-top:5px; font-size:13.5px; }}
</style></head><body>
<div class='topo'><h1>O espaço do mapa: três jeitos</h1>
<p>A tela é larga e o território é redondo: o mapa quadrado fica preso pela altura, e hoje o card largo sobra à
direita. O planeta é o deserto de verdade; a partida é a da folha do mapa (o cofre preso pelo zoom, escolhido e
marcado). A coluna da oficina fica à esquerda nos três.</p></div>
{cartoes}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_card")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
