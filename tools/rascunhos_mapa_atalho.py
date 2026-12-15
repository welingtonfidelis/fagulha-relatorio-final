#!/usr/bin/env python3
"""Folha 2D de onde abrir o mapa (relatório §329): três caminhos antes de mexer no jogo.

O pedido (ele, 2026-12-15, depois de ver a carta na pausa da §328): "quais as outras opcoes pra colocarmos o
botao/atalho pro mapa? nao gostei dele no menu de pausa". A carta continua a mesma (o caminho A da §326); muda só
por onde se chega a ela. No controle, todos os botões já têm dono menos o clique do analógico esquerdo (L3): o R3 é
o zoom, o Create (Select na Steam) a oficina, as setas as ordens da sonda (scripts/controles.gd).

- A. Um botão só dele: o toque no L3 (no teclado, N) abre a carta e o jogo para.
- B. Na oficina do drone: o mapa vira a primeira parte da coluna, acima do conserto.
- C. Espiar segurando: segurar o L3 põe a carta por cima do jogo, que segue; o toque abre a carta inteira.

As fotos são do jogo (tools/capturas/telas, do bot `--foto-sonda --mapa` e do `--oficina`); só o que muda é
desenhado por cima. O controle no canto de cada caminho é da folha, não vai para a tela do jogo.

    python3 tools/rascunhos_mapa_atalho.py

Saída: tools/capturas/rascunhos_mapa/folha_atalho.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_mapa import CARTAO, CIANO, CINZA, FUNDO, ICONES, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_mapa")
TELAS = os.path.join(AQUI, "capturas", "telas")
JOGO = os.path.join(TELAS, "jogo_04_mapa_bussola.png")
CARTA = os.path.join(TELAS, "jogo_02_mapa.png")
OFICINA = os.path.join(TELAS, "jogo_04_menu_conserto_melhorias.png")

W, H = 1660, 2010
SW, SH = 1600, 900  # cada quadro, na medida da tela do jogo
QW = 775  # a largura do quadro na folha

ICONES = dict(ICONES)
ICONES["pincel"] = '<path d="M16.5 3.5l4 4L9 19l-5 1 1-5z"/><path d="M14 6l4 4"/>'
ICONES["mapa"] = '<path d="M3 6.2l6-2.6 6 2.6 6-2.6v14.6l-6 2.6-6-2.6-6 2.6z"/><path d="M9 3.6v14.6M15 6.2v14.6"/>'


def ico(nome, x, y, tam, cor, sw=1.6):
    e = tam / 24.0
    return (f"<g transform='translate({x - tam / 2:.1f},{y - tam / 2:.1f}) scale({e:.3f})' fill='none' "
            f"stroke='{cor}' stroke-width='{sw / e:.2f}' stroke-linecap='round' stroke-linejoin='round'>"
            f"{ICONES[nome]}</g>")


def imagem(caminho, x=0, y=0, w=SW, h=SH, extra=""):
    return f"<image href='file://{caminho}' x='{x}' y='{y}' width='{w}' height='{h}' {extra}/>"


def quadro(corpo):
    return (f"<svg width='{QW}' height='{QW * SH / SW:.0f}' viewBox='0 0 {SW} {SH}' style='display:block;"
            f"border-radius:8px'>{corpo}</svg>")


def nota(x, y, t, ancora="start"):
    """Uma anotação da folha (tracejada, para não confundir com o que vai para a tela)."""
    w = 18 * len(t) + 40
    x0 = x if ancora == "start" else x - w
    return (f"<rect x='{x0}' y='{y - 34}' width='{w}' height='52' rx='26' fill='#000' fill-opacity='0.55' "
            f"stroke='#fff' stroke-dasharray='8 6' stroke-width='2'/>"
            f"<text x='{x0 + w / 2}' y='{y + 2}' fill='#fff' font-size='30' text-anchor='middle' "
            f"font-family='-apple-system, Helvetica Neue, sans-serif'>{t}</text>")


# ---------------------------------------------------------------- os quadros

def jogo_puro():
    return quadro(imagem(JOGO) + nota(40, 760, "toque no L3"))


def carta():
    return quadro(imagem(CARTA) + nota(1560, 880, "o jogo parado", "end"))


def coluna(x, y0, sel, partes):
    """A coluna da oficina (MenuOficina.COLUNA, QUADRO 52, passo 64), com o nome só na escolhida."""
    s = ""
    for k, nome in enumerate(partes):
        y = y0 + 64 * k
        cor = LARANJA if k == sel else "#59606a"
        s += (f"<rect x='{x - 26}' y='{y - 26}' width='52' height='52' fill='#14161a' fill-opacity='0.8' "
              f"stroke='{cor}' stroke-width='{2.2 if k == sel else 1.4}'/>" + ico(nome, x, y, 26, cor if k == sel
                                                                                else "#c9ced6", 1.5))
    return s


PARTES = ["mapa", "conserto", "metralhadora", "sonda", "drone", "terra", "pincel"]


def oficina_mapa():
    # a foto da oficina com a coluna desenhada de novo: o mapa entra em cima e é o escolhido
    s = imagem(OFICINA)
    s += "<rect x='20' y='150' width='240' height='470' fill='#0e1012'/>"  # a coluna velha sai
    s += "<rect x='1140' y='140' width='440' height='470' fill='#0b0c0e' fill-opacity='0.93'/>"  # o card do conserto sai
    s += coluna(70, 186, 0, PARTES)
    s += (f"<text x='110' y='195' fill='{LARANJA}' font-size='17' font-family='Exo 2' letter-spacing='0.6'>MAPA</text>")
    # o card do mapa: a carta pequena e o que ela tem
    s += (f"<rect x='1150' y='150' width='410' height='450' rx='12' fill='#16130f' stroke='{LARANJA}' "
          f"stroke-width='2'/>")
    s += (f"<clipPath id='cm'><rect x='1168' y='168' width='374' height='240' rx='6'/></clipPath>"
          + imagem(CARTA, 1168 - 300 * 0.62, 168 - 230 * 0.62, SW * 0.62, SH * 0.62, "clip-path='url(#cm)'"))
    s += ico("mapa", 1192, 446, 30, LARANJA, 1.7)
    s += f"<text x='1220' y='456' fill='#f4f1ea' font-size='28' font-family='Exo 2'>MAPA</text>"
    s += f"<text x='1168' y='500' fill='#d8dde4' font-size='19' font-family='Exo 2'>o que o drone já viu do planeta</text>"
    s += f"<text x='1168' y='540' fill='#8b96a3' font-size='19' font-family='Exo 2'>✓ 0   ◆ 7   de 13</text>"
    s += nota(1560, 880, "Create ou M, como hoje", "end")
    return quadro(s)


def oficina_carta():
    # o pedido no mapa: a carta inteira, a coluna da oficina fica à esquerda
    s = "<rect width='1600' height='900' fill='#0d0e10'/>"
    s += imagem(CARTA, 110, 0, SW, SH)
    s += "<rect x='0' y='0' width='150' height='900' fill='#0d0e10'/>"
    s += coluna(70, 186, 0, PARTES)
    s += nota(1560, 880, "o pedido abre a carta", "end")
    return quadro(s)


def espiar():
    # segurando o L3: a carta redonda por cima do jogo, meio transparente; o jogo segue
    cx, cy, r = 800, 330, 280
    mx, my = 520, 400  # o ponto da carta que fica no meio do círculo (perto da sonda e do cofre)
    esc = 1.0
    s = imagem(JOGO)
    s += (f"<clipPath id='ce'><circle cx='{cx}' cy='{cy}' r='{r}'/></clipPath>"
          f"<circle cx='{cx}' cy='{cy}' r='{r}' fill='#0b0c0e' fill-opacity='0.72'/>"
          + imagem(CARTA, cx - mx * esc, cy - my * esc, SW * esc, SH * esc,
                   "clip-path='url(#ce)' opacity='0.86'"))
    s += (f"<circle cx='{cx}' cy='{cy}' r='{r}' fill='none' stroke='{CIANO}' stroke-opacity='0.55' "
          f"stroke-width='2.5'/>")
    s += (f"<text x='{cx}' y='{cy - r + 34}' fill='{LARANJA}' font-size='24' text-anchor='middle' "
          f"font-family='Exo 2'>N</text>")
    s += nota(40, 760, "segurando o L3")
    s += nota(1560, 880, "o jogo segue", "end")
    return quadro(s)


def carta_toque():
    return quadro(imagem(CARTA) + nota(40, 880, "um toque no L3: a carta inteira") + nota(1560, 880, "o jogo parado", "end"))


# ---------------------------------------------------------------- o controle da folha

def controle(botao):
    """Um controle pequeno com o botão do caminho aceso (só na folha)."""
    acesos = {"L3": "<circle cx='58' cy='62' r='11' fill='{c}'/>",
              "create": "<rect x='72' y='34' width='9' height='14' rx='3' fill='{c}'/>"}
    corpo = ("<path d='M30 26h100c18 0 26 12 30 30l8 40c3 16-10 26-22 16l-22-22H52l-22 22c-12 10-25 0-22-16l8-40"
             "c4-18 12-30 30-30z' fill='none' stroke='#8b96a3' stroke-width='2.4'/>"
             "<circle cx='58' cy='62' r='11' fill='none' stroke='#8b96a3' stroke-width='2'/>"
             "<circle cx='102' cy='62' r='11' fill='none' stroke='#8b96a3' stroke-width='2'/>"
             "<rect x='72' y='34' width='9' height='14' rx='3' fill='none' stroke='#8b96a3' stroke-width='1.8'/>"
             "<rect x='86' y='34' width='9' height='14' rx='3' fill='none' stroke='#8b96a3' stroke-width='1.8'/>")
    return (f"<svg width='128' height='76' viewBox='0 10 176 106'>{corpo}"
            f"{acesos[botao].format(c=LARANJA)}</svg>")


CAMINHOS = [
    ("A", "Um botão só dele: o clique do analógico esquerdo", "L3", jogo_puro, "toque", carta,
     "Um toque no L3 abre a carta e o jogo para; outro toque, ou o ○, fecha. É o único botão que sobrou no controle, "
     "e faz par com o R3: um analógico olha longe (o zoom), o outro olha o mapa. No teclado, N. A pausa volta a ter "
     "só o que é dela.",
     "O mais simples. Risco: quem afunda o analógico correndo abre o mapa sem querer; dá para ignorar o L3 enquanto "
     "a sonda corre."),
    ("B", "Na oficina do drone: o mapa em cima do conserto", "create", oficina_mapa, "pedido", oficina_carta,
     "Sem botão novo: o botão do drone (Create, M) abre a oficina, e o mapa é a primeira parte da coluna; cima e "
     "baixo trocam como hoje. Casa com a história: é o drone quem escaneia e guarda o que viu. O card mostra a carta "
     "pequena; o pedido abre a carta inteira. O L3 fica livre para outra coisa.",
     "Ver o mapa leva dois passos, e a câmera ainda vai até a sonda antes (meio segundo). A oficina pode reabrir na "
     "última parte vista, então quem usa o mapa cai direto nele."),
    ("C", "Espiar segurando, abrir com um toque", "L3", espiar, "toque", carta_toque,
     "Segurando o L3, a carta aparece redonda por cima do jogo, meio transparente, e o jogo segue: dá para conferir "
     "o rumo no meio da luta. Soltou, some. Um toque rápido abre a carta inteira com o jogo parado, para escolher e "
     "marcar (igual ao A).",
     "Um pouco mais que o A. Segurar o L3 prende o polegar no analógico de andar: enquanto espia, a sonda anda "
     "devagar."),
]


def html():
    letra = os.path.join(AQUI, "..", "assets", "ui", "letras", "exo2", "Exo2-SemiBold.ttf")
    cartoes = ""
    for letra_c, nome, botao, f1, seta, f2, txt, custo in CAMINHOS:
        cartoes += f"""
<div class='cartao'>
  <div class='cab'><div class='titulo'><b>{letra_c}.</b> {nome}</div>{controle(botao)}</div>
  <div class='par'>{f1()}<div class='seta'>→<span>{seta}</span></div>{f2()}</div>
  <div class='texto'>{txt}</div>
  <div class='custo'>{custo}</div>
</div>"""
    return f"""<html><head><meta charset='utf-8'><style>
@font-face {{ font-family:'Exo 2'; src:url('file://{os.path.abspath(letra)}'); }}
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1560px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:14px 18px 16px; margin:16px 17px; }}
.cab {{ display:flex; justify-content:space-between; align-items:center; margin-bottom:6px; }}
.titulo {{ font-size:19px; }}
.titulo b {{ color:{LARANJA}; }}
.par {{ display:flex; align-items:center; justify-content:space-between; }}
.seta {{ width:40px; text-align:center; font-size:26px; color:{CINZA}; line-height:1; }}
.seta span {{ display:block; font-size:11px; margin-top:4px; }}
.texto {{ line-height:1.45; margin-top:10px; font-size:14.5px; }}
.custo {{ color:{CINZA}; margin-top:5px; font-size:13.5px; }}
</style></head><body>
<div class='topo'><h1>Onde abrir o mapa: três caminhos</h1>
<p>A carta é a mesma da pausa; muda só por onde se chega a ela, e a pausa perde o “Mapa” nos três. No controle, só o
clique do analógico esquerdo (L3) está sem uso. As fotos são do jogo; as etiquetas tracejadas e o controle no canto
são só da folha.</p></div>
{cartoes}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_atalho")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
