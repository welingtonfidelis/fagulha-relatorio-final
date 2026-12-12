#!/usr/bin/env python3
"""Folha 2D da animação da Arca (relatório §278): três caminhos para a animação e três formas para a Arca.

O pedido (ele, 2026-12-11): "poderiamos colocar uma animacao simples mostrando a nave colonia pelo espaço enorme e o
modulo com a base se aproximando de algum planeta. se precisar de arte 3d podemos procurar".

Hoje o menu é a órbita: a nave (`Nave`: o módulo de pouso, o mesmo do meio da base, preso ao estágio de órbita) sobre
o planeta sorteado. Novo jogo corta para a página do relatório, a tela de carga (§228: a descida de 12 s saiu, pela
escolha dele). O céu, a nebulosa e o planeta já são shaders; a Arca é a única forma nova.

- A animação: 1 o prólogo (uma vez, uns 30 s), 2 a viagem a cada planeta (uns 10 s, com a carga por baixo),
  3 o menu na Arca (o fundo do menu, sem espera).
- A Arca: A o fuso com o anel, B o cacho, C o escudo e o trem.

    python3 tools/rascunhos_arca.py

Saída: tools/capturas/rascunhos_arca/folha.png (+ .html).
"""
import math
import os
import random

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_arca")

W = 1700
ALTURA = 1540
FW, FH = 248, 140  # um quadro do roteiro
BRANCO = "#eef1f4"
AMBAR = "#e8b04a"
CASCO = "#8a929c"
CASCO_ESCURO = "#4a515b"
JANELA = "#ffd08a"
VIGIA = "#ffb04a"
MOTOR = "#9fd8ff"
FONTE = "font-family='-apple-system,Helvetica,sans-serif'"


# ------------------------------------------------------------------------------------------------ o espaço

def espaco(e, w, h, semente, nebulosa="#2a2346", n=70):
    rng = random.Random(semente)
    e.append(f"<defs><radialGradient id='neb{semente}' cx='.7' cy='.3' r='.8'><stop offset='0' "
             f"stop-color='{nebulosa}' stop-opacity='.55'/><stop offset='1' stop-color='#05070b' stop-opacity='0'/>"
             f"</radialGradient></defs>")
    e.append(f"<rect width='{w}' height='{h}' fill='#05070b'/>")
    e.append(f"<rect width='{w}' height='{h}' fill='url(#neb{semente})'/>")
    for _ in range(n):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        r = rng.choice((0.5, 0.6, 0.8, 1.1))
        e.append(f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r}' fill='#dfe8ff' fill-opacity='{rng.uniform(.35, .95):.2f}'/>")


def planeta(e, cx, cy, r, cor="#c77a45", ar="#ffb07a", k=0):
    e.append(f"<defs><radialGradient id='pl{k}' cx='.35' cy='.35' r='.75'><stop offset='0' stop-color='{cor}'/>"
             f"<stop offset='.75' stop-color='#3a2418'/><stop offset='1' stop-color='#120b08'/></radialGradient>"
             f"<radialGradient id='at{k}' cx='.5' cy='.5' r='.5'><stop offset='.86' stop-color='{ar}' "
             f"stop-opacity='0'/><stop offset='.93' stop-color='{ar}' stop-opacity='.45'/><stop offset='1' "
             f"stop-color='{ar}' stop-opacity='0'/></radialGradient></defs>")
    e.append(f"<circle cx='{cx}' cy='{cy}' r='{r * 1.08:.1f}' fill='url(#at{k})'/>")
    e.append(f"<circle cx='{cx}' cy='{cy}' r='{r}' fill='url(#pl{k})'/>")


def modulo(e, x, y, k=1.0, ang=0.0, fogo=0.0):
    """O módulo de pouso com a base dobrada (o da `Nave`): branco, a faixa laranja, o prato do escudo."""
    g = [f"<g transform='translate({x},{y}) rotate({ang}) scale({k})'>"]
    if fogo:
        g.append(f"<path d='M-14,0 L{-14 - 26 * fogo},-3 L{-14 - 30 * fogo},0 L{-14 - 26 * fogo},3Z' "
                 f"fill='{MOTOR}' fill-opacity='.85'/>")
    g.append("<path d='M-14,-6 h18 l8,4 v4 l-8,4 h-18Z' fill='#d4d7dc'/>")
    g.append(f"<rect x='-6' y='-6' width='3' height='12' fill='{LARANJA}'/>")
    g.append("<ellipse cx='12' cy='0' rx='2.6' ry='8' fill='#6b5a4a'/>")
    g.append("</g>")
    e.append("".join(g))


def legenda(e, w, h, txt, cor=BRANCO):
    if txt:
        e.append(f"<text x='{w / 2}' y='{h - 10}' fill='{cor}' font-size='10.5' text-anchor='middle' "
                 f"font-style='italic'>{txt}</text>")


# ------------------------------------------------------------------------------------------------ as três Arcas

def arca_fuso(e, x, y, k=1.0, escura=False, vigia=True):
    """A. O fuso com o anel: a espinha, o escudo na frente, o anel que gira com os módulos de sono, o motor atrás."""
    g = [f"<g transform='translate({x},{y}) scale({k})'>"]
    g.append(f"<rect x='-120' y='-3' width='230' height='6' fill='{CASCO}'/>")
    g.append(f"<ellipse cx='114' cy='0' rx='7' ry='22' fill='#aab3bd'/>")
    g.append(f"<path d='M-120,-10 h-22 l-8,10 l8,10 h22Z' fill='{CASCO_ESCURO}'/>")
    g.append(f"<path d='M-150,0 l-30,-6 l-8,6 l8,6Z' fill='{MOTOR}' fill-opacity='.7'/>")
    g.append(f"<ellipse cx='-10' cy='0' rx='12' ry='44' fill='none' stroke='{CASCO}' stroke-width='5'/>")
    for i in range(10):
        a = i / 10 * math.tau
        py, px = 44 * math.cos(a), 12 * math.sin(a)
        cor = "#2b3038" if (escura and i == 3) else "#c3cad3"
        g.append(f"<rect x='{-10 + px - 4:.1f}' y='{py - 3:.1f}' width='8' height='6' fill='{cor}'/>")
    for sx in (-80, -60, 30, 60):
        g.append(f"<rect x='{sx}' y='-22' width='14' height='16' fill='{CASCO_ESCURO}' opacity='.9'/>")
        g.append(f"<rect x='{sx}' y='6' width='14' height='16' fill='{CASCO_ESCURO}' opacity='.9'/>")
    if vigia:
        g.append(f"<circle cx='44' cy='0' r='2.2' fill='{VIGIA}'/><circle cx='44' cy='0' r='6' fill='{VIGIA}' "
                 "fill-opacity='.25'/>")
    g.append("</g>")
    e.append("".join(g))


def arca_cacho(e, x, y, k=1.0, escura=False, vigia=True):
    """B. O cacho: a espinha com cachos de cápsulas de sono, como uvas; cada cacho é um módulo numerado."""
    g = [f"<g transform='translate({x},{y}) scale({k})'>"]
    g.append(f"<rect x='-140' y='-3' width='270' height='6' fill='{CASCO}'/>")
    g.append(f"<path d='M130,-8 l14,8 l-14,8Z' fill='#aab3bd'/>")
    g.append(f"<path d='M-140,-9 h-14 l-6,9 l6,9 h14Z' fill='{CASCO_ESCURO}'/>")
    g.append(f"<path d='M-160,0 l-28,-5 l-6,5 l6,5Z' fill='{MOTOR}' fill-opacity='.7'/>")
    rng = random.Random(7)
    for c, cx in enumerate(range(-110, 120, 30)):
        escuro = escura and c == 4
        for lado in (-1, 1):
            for j in range(5):
                px = cx + rng.uniform(-9, 9)
                py = lado * (9 + j * 5 + rng.uniform(-2, 2))
                cor = "#2b3038" if escuro else "#bfc6cf"
                g.append(f"<circle cx='{px:.1f}' cy='{py:.1f}' r='{3.6 - j * 0.35:.1f}' fill='{cor}'/>")
                if not escuro and rng.random() < 0.18:
                    g.append(f"<circle cx='{px:.1f}' cy='{py:.1f}' r='1' fill='{JANELA}'/>")
        if escuro:
            g.append(f"<text x='{cx}' y='44' fill='#e0675a' font-size='8' text-anchor='middle'>14</text>")
    if vigia:
        g.append(f"<circle cx='100' cy='0' r='2.2' fill='{VIGIA}'/><circle cx='100' cy='0' r='6' fill='{VIGIA}' "
                 "fill-opacity='.25'/>")
    g.append("</g>")
    e.append("".join(g))


def arca_escudo(e, x, y, k=1.0, escura=False, vigia=True):
    """C. O escudo e o trem: um bloco de gelo na frente (contra a poeira da viagem) e o trem de módulos atrás dele,
    com as aletas dos radiadores."""
    g = [f"<g transform='translate({x},{y}) scale({k})'>"]
    g.append("<path d='M96,-26 C128,-24 140,-10 140,0 C140,10 128,24 96,26 C102,10 102,-10 96,-26Z' "
             "fill='#b9d8ea'/>")
    g.append("<path d='M100,-20 C118,-16 126,-6 126,0' stroke='#e6f4ff' stroke-width='1.4' fill='none'/>")
    g.append(f"<rect x='-150' y='-2' width='250' height='4' fill='{CASCO}'/>")
    for i, mx in enumerate(range(-140, 90, 26)):
        cor = "#2b3038" if (escura and i == 5) else "#c3cad3"
        g.append(f"<rect x='{mx}' y='-9' width='20' height='18' rx='3' fill='{cor}'/>")
        if not (escura and i == 5):
            g.append(f"<rect x='{mx + 4}' y='-2' width='12' height='2' fill='{JANELA}' fill-opacity='.6'/>")
    for fx in (-120, -40, 40):
        g.append(f"<path d='M{fx},-9 l-8,-34 h10 l6,34Z' fill='{CASCO_ESCURO}' opacity='.9'/>")
        g.append(f"<path d='M{fx},9 l-8,34 h10 l6,-34Z' fill='{CASCO_ESCURO}' opacity='.9'/>")
    g.append(f"<path d='M-150,0 l-34,-6 l-8,6 l8,6Z' fill='{MOTOR}' fill-opacity='.7'/>")
    if vigia:
        g.append(f"<circle cx='86' cy='0' r='2.2' fill='{VIGIA}'/><circle cx='86' cy='0' r='6' fill='{VIGIA}' "
                 "fill-opacity='.25'/>")
    g.append("</g>")
    e.append("".join(g))


# ------------------------------------------------------------------------------------------------ os quadros

def quadro(fn, semente, txt=""):
    e = []
    espaco(e, FW, FH, semente)
    fn(e)
    legenda(e, FW, FH, txt)
    return f"<svg width='{FW}' height='{FH}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


def p1_longe(e):
    e.append("<circle cx='70' cy='60' r='1.6' fill='#ffe0b0'/><circle cx='70' cy='60' r='5' fill='#ffe0b0' "
             "fill-opacity='.2'/>")
    e.append("<path d='M70,60 L40,64' stroke='#9fd8ff' stroke-opacity='.35' stroke-width='1'/>")


def p1_casco(e):
    arca_fuso(e, 130, 62, 1.25)


def p1_solta(e):
    arca_fuso(e, 110, 50, 0.7)
    modulo(e, 150, 96, 0.9, 20)
    e.append("<path d='M128,66 L146,90' stroke='#9fd8ff' stroke-opacity='.35' stroke-dasharray='2 3'/>")


def p1_sozinho(e):
    planeta(e, 210, 70, 44, k=1)
    arca_fuso(e, 30, 34, 0.12)
    modulo(e, 104, 74, 1.1, 8, fogo=0.8)


def p1_orbita(e):
    planeta(e, 190, 150, 110, k=2)
    modulo(e, 90, 50, 1.6, 30)


def p2_solta(e):
    arca_fuso(e, 120, 56, 0.75)
    modulo(e, 166, 96, 0.9, 25)


def p2_vira(e):
    planeta(e, 230, 60, 30, cor="#8fb7c9", ar="#cfefff", k=3)
    arca_fuso(e, 50, 40, 0.28)
    modulo(e, 120, 84, 1.1, -10, fogo=0.5)


def p2_queima(e):
    planeta(e, 200, 74, 66, cor="#8fb7c9", ar="#cfefff", k=4)
    modulo(e, 84, 64, 1.3, 5, fogo=1.0)


def p2_pagina(e):
    e.append(f"<rect x='34' y='16' width='180' height='108' rx='4' fill='#e9e4d8'/>")
    for i in range(6):
        e.append(f"<rect x='48' y='{34 + i * 12}' width='{150 - (i % 3) * 30}' height='4' fill='#b9b1a0'/>")
    e.append(f"<rect x='48' y='22' width='70' height='6' fill='{LARANJA}'/>")


def p3_menu(e):
    arca_fuso(e, 168, 64, 0.72)
    planeta(e, 232, 22, 10, k=5)
    for i in range(5):
        e.append(f"<rect x='14' y='{34 + i * 15}' width='{50 if i else 62}' height='5' "
                 f"fill='{LARANJA if i == 1 else '#c3cad3'}' fill-opacity='.85'/>")


def p3_solta(e):
    arca_fuso(e, 150, 64, 0.85)
    planeta(e, 232, 22, 10, k=6)
    modulo(e, 196, 92, 0.9, -30, fogo=0.6)


def p3_vai(e):
    arca_fuso(e, 120, 70, 0.6)
    planeta(e, 220, 30, 16, k=7)
    modulo(e, 196, 44, 0.55, -30, fogo=0.6)


def p3_continuar(e):
    planeta(e, 124, 150, 110, k=8)
    e.append(f"<circle cx='124' cy='52' r='3' fill='{LARANJA}'/><circle cx='124' cy='52' r='8' fill='none' "
             f"stroke='{LARANJA}' stroke-opacity='.6'/>")


ANIMA = [
    {"num": "1", "titulo": "O prólogo", "cor": LARANJA,
     "frase": "Um filme curto, uma vez só: a primeira partida de quem joga. Depois, revisto no Arquivo da Terra.",
     "itens": [("Quando", "na primeira partida; pula com ✕ e fica no arquivo para rever."),
               ("Quanto", "uns 30 s, em cinco planos: a Arca muito longe, o casco passando, o módulo se soltando, o "
                          "módulo sozinho rumo ao planeta, a órbita de hoje."),
               ("O texto", "a primeira fala da Arca, em legenda, uma linha por plano."),
               ("Para fazer", "médio: a Arca, os planos de câmera e a legenda. A carga corre por baixo do último "
                              "plano.")],
     "quadros": [(p1_longe, "a Arca, um ponto", "Arca."),
                 (p1_casco, "o casco passando", "3.400 dormindo."),
                 (p1_solta, "o módulo se solta", "Arca para a sonda 9."),
                 (p1_sozinho, "rumo ao planeta", "Aguardamos o seu relatório."),
                 (p1_orbita, "a órbita de hoje", "")]},
    {"num": "2", "titulo": "A viagem a cada planeta", "cor": AMBAR,
     "frase": "Uma versão curta a cada Novo jogo: a Arca solta o módulo e ele vai até o planeta sorteado, com as "
              "cores dele.",
     "itens": [("Quando", "a cada Novo jogo (e no salto ao próximo planeta); pula com ✕. Continuar vai direto "
                          "para a página."),
               ("Quanto", "uns 10 s: soltar, virar para o planeta, queimar o motor; a página do relatório cobre no "
                          "fim, como hoje."),
               ("O texto", "a fala da descida daquele planeta (a do roteiro) em legenda: é o canal da descida."),
               ("Para fazer", "médio: a Arca e os planos. A carga corre por baixo dos 10 s, então a espera não "
                              "cresce (era assim na descida antiga).")],
     "quadros": [(p2_solta, "a Arca solta o módulo", "Arca para a sonda 9."),
                 (p2_vira, "o planeta sorteado", "Segundo planeta."),
                 (p2_queima, "o motor queima", "A viagem segue."),
                 (p2_pagina, "a página do relatório", "")]},
    {"num": "3", "titulo": "O menu na Arca", "cor": CIANO,
     "frase": "A Arca vira o fundo do menu, no espaço enorme, com o planeta pequeno ao longe e o módulo preso a "
              "ela.",
     "itens": [("Quando", "sempre que o menu está aberto. Novo jogo solta o módulo; Continuar vai direto para a "
                          "página."),
               ("Quanto", "o menu fica como está; a saída leva uns 5 s."),
               ("O texto", "nenhum no menu; a fala da descida vai na página do relatório."),
               ("Para fazer", "baixo a médio: a Arca no lugar do estágio de órbita de hoje; o módulo (a `Nave`) "
                              "continua o mesmo.")],
     "quadros": [(p3_menu, "o menu, a Arca ao fundo", ""),
                 (p3_solta, "Novo jogo: o módulo solta", ""),
                 (p3_vai, "rumo ao planeta", ""),
                 (p3_continuar, "Continuar: direto", "")]},
]


def forma(fn, escura):
    w, h = 520, 210
    e = []
    espaco(e, w, h, 11, n=90)
    fn(e, 270, 100, 1.45, escura=escura)
    modulo(e, 70, 176, 0.8)
    e.append("<text x='86' y='180' fill='#8b96a3' font-size='10'>o módulo da base, fora de escala: a Arca tem uns "
             "2 km; o módulo, uns 12 m</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


FORMAS = [
    {"letra": "A", "titulo": "O fuso com o anel", "cor": LARANJA, "fn": arca_fuso,
     "frase": "A espinha longa, o escudo redondo na frente e o anel que gira para dar peso a quem dorme. Os "
              "módulos de sono ficam no anel.",
     "detalhe": "depois do 3º planeta, um módulo do anel fica apagado (o 14)."},
    {"letra": "B", "titulo": "O cacho", "cor": AMBAR, "fn": arca_cacho,
     "frase": "A espinha com cachos de cápsulas de sono, como uvas, um cacho por módulo. De perto, cada cápsula é "
              "uma pessoa.",
     "detalhe": "o cacho 14 apaga e fica escuro no meio dos outros."},
    {"letra": "C", "titulo": "O escudo e o trem", "cor": CIANO, "fn": arca_escudo,
     "frase": "Um bloco de gelo na frente, contra a poeira da viagem, e o trem de módulos atrás, com as aletas "
              "dos radiadores.",
     "detalhe": "um vagão do trem fica escuro; o gelo do escudo vai gastando a cada planeta."},
]


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .hoje{{margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:10px 14px;font-size:13px;color:#c3cad3;
          line-height:1.45}}
    .hoje b{{color:{BRANCO}}}
    .sec{{padding:6px 22px 8px;font-size:19px;font-weight:600}}
    .linha{{display:flex;gap:14px;margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:12px 14px}}
    .txt{{width:330px;flex:none}}
    .letra{{font-size:30px;font-weight:700;margin-right:8px}}
    .tit{{font-size:20px;font-weight:600}}
    .frase{{margin:6px 0 10px;font-size:13.5px;line-height:1.4;color:{BRANCO}}}
    .item{{margin:0 0 6px;font-size:12.3px;line-height:1.38;color:#c3cad3}}
    .item b{{color:{BRANCO};font-weight:600}}
    .quadros{{display:flex;gap:8px;align-items:flex-start}}
    .q{{display:flex;flex-direction:column;gap:3px;width:{FW}px}}
    .q .n{{color:{BRANCO};font-size:12px;font-weight:600}}
    svg{{display:block;border-radius:6px}}
    .tres{{display:flex;gap:14px;margin:0 16px 14px}}
    .f{{flex:1;background:{CARTAO};border-radius:10px;padding:12px 14px;display:flex;flex-direction:column;gap:8px}}
    .fd{{font-size:12.3px;color:#c3cad3;line-height:1.38}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A Arca e o módulo — a animação, três caminhos, e a forma da Arca</div>",
         "<div class='sub'>O pedido: uma animação simples com a nave-colônia no espaço enorme e o módulo com a base se "
         "aproximando de um planeta. Os quadros são o roteiro de câmera; a Arca desenhada neles é a A, só para "
         "mostrar. A forma dela se escolhe embaixo.</div>",
         "<div class='hoje'><b>Hoje:</b> o menu é a órbita: o módulo de pouso (o mesmo do meio da base) preso ao "
         "estágio de órbita, sobre o planeta sorteado. Novo jogo corta para a página do relatório, a tela de carga "
         "(a descida de 12 s saiu na §228, pela escolha dele). O céu estrelado, a nebulosa e o planeta já são feitos "
         "no jogo; a única forma nova é a Arca. <b>Arte de fora:</b> não precisa. A Arca nasce no kit Blender como os "
         "outros modelos (a cara do jogo fica igual); se faltar detalhe no casco, entram texturas CC0, como nos "
         "marcos.</div>",
         "<div class='sec'>A animação: três caminhos</div>"]
    for c in ANIMA:
        h.append("<div class='linha'><div class='txt'>"
                 f"<span class='letra' style='color:{c['cor']}'>{c['num']}</span><span class='tit'>{c['titulo']}</span>"
                 f"<div class='frase'>{c['frase']}</div>"
                 + "".join(f"<div class='item'><b>{k}:</b> {v}</div>" for k, v in c["itens"])
                 + "</div><div class='quadros'>")
        for i, (fn, nome, txt) in enumerate(c["quadros"]):
            h.append(f"<div class='q'>{quadro(fn, 100 + i + 10 * int(c['num']), txt)}<span class='n'>{nome}</span></div>")
        h.append("</div></div>")
    h.append("<div class='sec'>A Arca: três formas</div><div class='tres'>")
    for c in FORMAS:
        h.append(f"<div class='f'><div><span class='letra' style='color:{c['cor']}'>{c['letra']}</span>"
                 f"<span class='tit'>{c['titulo']}</span></div><div class='frase' style='margin:0'>{c['frase']}</div>"
                 f"{forma(c['fn'], True)}<div class='fd'><b style='color:{BRANCO}'>a história no casco:</b> a luz "
                 f"âmbar é o corredor da vigia, sempre aceso; {c['detalhe']}</div></div>")
    h.append("</div>")
    h.append("<div class='nota'>Dá para juntar: o 3 no menu e o 1 na primeira partida. Em qualquer caminho, a Arca "
             "da animação acompanha a história: o módulo que falha no 3º planeta fica escuro dali em diante.</div>")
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
