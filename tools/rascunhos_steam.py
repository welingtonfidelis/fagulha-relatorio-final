#!/usr/bin/env python3
"""Folha 2D da arte da Steam (relatório §314): três caminhos, para ele escolher antes de fazer as imagens finais.

O atalho do jogo na Steam do PC (o Modo Jogo do Bazzite) entrou sem arte (2026-12-03): a biblioteca mostra o quadro
cinza com o nome. A Steam pede, para um jogo de fora da loja:

- a capa em pé (600×900): a grade da biblioteca;
- a capa deitada (920×430): os jogos recentes, na tela inicial;
- o fundo (3840×1240): a faixa larga no topo da página do jogo, com o logo por cima;
- o logo (PNG transparente);
- o ícone: já é o emblema da §228.

Os caminhos:

- A. A foto do jogo: as fotos do bot `--foto-sonda --arte-steam` (a floresta da semente 12: a sonda guardando, o
  drone estudando, o planeta de anéis atrás). A mais viva; fica velha quando os modelos mudarem (refaz-se pelo bot).
- B. O emblema: o desenho do ícone ampliado (o planeta laranja, a sonda em traço, a mente em órbita). Não depende dos
  modelos e casa com o ícone.
- C. A página do relatório: o molde da tela de carga (§228): a página escura, o título, a linha laranja, as seis
  perguntas da colônia e o olho da mente. Não depende dos modelos; a mais calma.

    python3 tools/rascunhos_steam.py

Saída: tools/capturas/rascunhos_steam/folha.png (+ .html).
"""
import os
import re

from rascunhos_hud import foto
from rascunhos_icone import icone_c

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_steam")
FOTOS = os.path.join(AQUI, "capturas", "arte_steam")
ICONE = os.path.join(RAIZ, "assets", "ui", "icone.png")

W, H = 1600, 1960
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
TRACO = "#f1ece2"
PAGINA = "#0e1117"
FONTE = "'Avenir Next', -apple-system, 'Helvetica Neue', sans-serif"

# as medidas na folha (as proporções da Steam)
PE = (300, 450)  # 600×900
FUNDO_STEAM = (900, 290)  # 3840×1240
DEITADA = (300, 140)  # 920×430
LOGO = (300, 140)
ICONE_TAM = 140


def _icones():
    s = open(os.path.join(RAIZ, "scripts", "jogo", "icones.gd")).read()
    return {m.group(1): m.group(2) for m in re.finditer(r'\t"([a-z_0-9]+)": "(.*)",\n', s)}


ICONES = _icones()
PERGUNTAS = [("agua", "água"), ("ar", "ar"), ("solo", "solo"), ("energia", "energia"), ("abrigo", "abrigo"),
             ("perigo", "perigo")]


def ico(nome, x, y, tam, cor, sw=1.6):
    """Um ícone do jogo (os traços do `Icones`) dentro de um SVG, em x, y."""
    return (f"<svg x='{x}' y='{y}' width='{tam}' height='{tam}' viewBox='0 0 24 24' fill='none' stroke='{cor}' "
            f"stroke-width='{sw}' stroke-linecap='round' stroke-linejoin='round'>{ICONES[nome]}</svg>")


def foto_de(nome):
    return "file://" + os.path.join(FOTOS, nome + ".png")


# ---------------------------------------------------------------- os letreiros

def marca_a(tam=1.0, alinhar="left"):
    """O letreiro do menu do jogo: FAGULHA espaçado em laranja e RELATÓRIO FINAL grosso, com sombra para a foto."""
    return (f"<div style='text-align:{alinhar};font-family:{FONTE};text-shadow:0 2px 10px rgba(0,0,0,0.7)'>"
            f"<div style='color:{LARANJA};font-size:{13 * tam:.1f}px;letter-spacing:{5 * tam:.1f}px;font-weight:600'>FAGULHA</div>"
            f"<div style='color:#fff;font-size:{30 * tam:.1f}px;font-weight:800;line-height:1.0;letter-spacing:0.5px'>RELATÓRIO FINAL</div></div>")


def marca_b(tam=1.0, emblema=True, ident="m"):
    """O emblema pequeno ao lado do letreiro, em creme."""
    e = (f"<div style='width:{56 * tam:.0f}px;height:{56 * tam:.0f}px;flex:none'>{icone_c(ident)}</div>" if emblema else "")
    return (f"<div style='display:flex;align-items:center;gap:{12 * tam:.0f}px;font-family:{FONTE}'>{e}<div>"
            f"<div style='color:{LARANJA};font-size:{12 * tam:.1f}px;letter-spacing:{5 * tam:.1f}px;font-weight:600'>FAGULHA</div>"
            f"<div style='color:{TRACO};font-size:{28 * tam:.1f}px;font-weight:800;line-height:1.0'>RELATÓRIO FINAL</div>"
            f"</div></div>")


def marca_c(tam=1.0, largura=None):
    """O título da página do relatório: FAGULHA pequeno e cinza, o título grande, a linha laranja embaixo."""
    lg = f"width:{largura}px;" if largura else ""
    return (f"<div style='{lg}font-family:{FONTE}'>"
            f"<div style='color:{CINZA};font-size:{11 * tam:.1f}px;letter-spacing:{4 * tam:.1f}px;font-weight:600'>FAGULHA</div>"
            f"<div style='color:#eef1f4;font-size:{34 * tam:.1f}px;font-weight:600;line-height:1.1'>Relatório Final</div>"
            f"<div style='height:{max(2, 3 * tam):.0f}px;background:{LARANJA};margin-top:{6 * tam:.0f}px'></div></div>")


# ---------------------------------------------------------------- A. a foto do jogo

def a_pe():
    return (f"<div class='peca' style='width:{PE[0]}px;height:{PE[1]}px;background:url({foto_de('floresta_7_retrato')}) "
            f"51% 50%/auto 100% no-repeat'>"
            f"<div style='position:absolute;inset:0 0 auto 0;height:30%;background:linear-gradient(rgba(6,10,12,0.75),transparent)'></div>"
            f"<div style='position:absolute;left:0;right:0;top:22px'>{marca_a(0.95, 'center')}</div></div>")


def a_fundo():
    return (f"<div class='peca' style='width:{FUNDO_STEAM[0]}px;height:{FUNDO_STEAM[1]}px;"
            f"background:url({foto_de('floresta_7_retrato')}) 50% 64%/100% auto no-repeat'>"
            f"<div style='position:absolute;left:34px;top:24px'>{marca_a(1.15)}</div></div>")


def a_deitada():
    return (f"<div class='peca' style='width:{DEITADA[0]}px;height:{DEITADA[1]}px;"
            f"background:url({foto_de('floresta_4_frente')}) 50% 60%/100% auto no-repeat'>"
            f"<div style='position:absolute;left:112px;top:14px'>{marca_a(0.55)}</div></div>")


def a_logo():
    return f"<div class='peca xadrez' style='width:{LOGO[0]}px;height:{LOGO[1]}px;display:flex;align-items:center;justify-content:center'>{marca_a(0.95)}</div>"


# ---------------------------------------------------------------- B. o emblema

def _sonda_traco(cx, chao, s, sw):
    """A sonda em traço, como no ícone: o casco, as três pernas, a antena (`s` px por unidade do ícone)."""
    def p(x, y):
        return f"{cx + x * s:.1f} {chao - y * s:.1f}"
    return (f"<g fill='none' stroke='{TRACO}' stroke-width='{sw}' stroke-linecap='round' stroke-linejoin='round'>"
            f"<rect x='{cx - 60 * s:.1f}' y='{chao - 132 * s:.1f}' width='{120 * s:.1f}' height='{58 * s:.1f}' rx='{10 * s:.1f}'/>"
            f"<path d='M{p(-42, 74)} L{p(-80, 0)} M{p(0, 74)} L{p(0, -2)} M{p(42, 74)} L{p(80, 0)}'/>"
            f"<path d='M{p(-28, 132)} L{p(-28, 156)}'/></g>")


def _mente(x, y, r, sw):
    return (f"<circle cx='{x}' cy='{y}' r='{r}' fill='#20242b' stroke='{TRACO}' stroke-width='{sw}'/>"
            f"<circle cx='{x}' cy='{y}' r='{r * 0.46:.1f}' fill='{CIANO}'/>")


def _estrelas(w, h, n, semente):
    import random
    rng = random.Random(semente)
    return "".join(f"<circle cx='{rng.uniform(0, w):.0f}' cy='{rng.uniform(0, h * 0.7):.0f}' r='{rng.uniform(0.8, 2.2):.1f}' "
                   f"fill='#fff' opacity='{rng.uniform(0.3, 0.8):.2f}'/>" for _ in range(n))


def _ceu_b(ident, w, h):
    return (f"<defs><radialGradient id='cb{ident}' cx='0.5' cy='0.35' r='0.8'>"
            f"<stop offset='0' stop-color='#22364d'/><stop offset='1' stop-color='#0c1520'/></radialGradient></defs>"
            f"<rect width='{w}' height='{h}' fill='url(#cb{ident})'/>{_estrelas(w, h, int(w * h / 4000), len(ident) + w)}")


def b_pe():
    w, h = 600, 900
    cx, chao = 300, 700
    s = (f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg'>{_ceu_b('p', w, h)}"
         f"<circle cx='{cx}' cy='{chao + 620}' r='640' fill='#c8643a'/><circle cx='{cx}' cy='{chao + 634}' r='640' fill='#a24c32'/>"
         f"<circle cx='{cx}' cy='{chao + 620}' r='668' fill='none' stroke='{LARANJA}' stroke-width='6' opacity='0.7'/>"
         f"<ellipse cx='{cx}' cy='{chao - 120}' rx='230' ry='80' fill='none' stroke='{CIANO}' stroke-width='5' "
         f"stroke-dasharray='16 13' opacity='0.85' transform='rotate(-14 {cx} {chao - 120})'/>"
         f"{_sonda_traco(cx, chao, 1.25, 16)}{_mente(cx + 205, chao - 205, 30, 6)}</svg>")
    return (f"<div class='peca' style='width:{PE[0]}px;height:{PE[1]}px'>{s}"
            f"<div style='position:absolute;left:0;right:0;top:34px;text-align:center'>"
            f"<div style='display:inline-block;text-align:left'>{marca_b(0.95, False)}</div></div></div>")


def b_fundo():
    w, h = 1550, 500
    cx, chao = 1060, 380
    s = (f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg' preserveAspectRatio='xMidYMid slice'>{_ceu_b('f', w, h)}"
         f"<circle cx='{w / 2}' cy='{chao + 2400}' r='2410' fill='#c8643a'/><circle cx='{w / 2}' cy='{chao + 2416}' r='2410' fill='#a24c32'/>"
         f"<circle cx='{w / 2}' cy='{chao + 2400}' r='2440' fill='none' stroke='{LARANJA}' stroke-width='5' opacity='0.6'/>"
         f"<ellipse cx='{cx}' cy='{chao - 110}' rx='250' ry='70' fill='none' stroke='{CIANO}' stroke-width='4' "
         f"stroke-dasharray='15 12' opacity='0.85' transform='rotate(-10 {cx} {chao - 110})'/>"
         f"{_sonda_traco(cx, chao, 1.0, 13)}{_mente(cx + 230, chao - 170, 26, 5)}</svg>")
    return (f"<div class='peca' style='width:{FUNDO_STEAM[0]}px;height:{FUNDO_STEAM[1]}px'>{s}"
            f"<div style='position:absolute;left:40px;top:54px'>{marca_b(1.15, True, 'bf')}</div></div>")


def b_deitada():
    w, h = 920, 430
    s = f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg'>{_ceu_b('d', w, h)}</svg>"
    return (f"<div class='peca' style='width:{DEITADA[0]}px;height:{DEITADA[1]}px'>{s}"
            f"<div style='position:absolute;inset:0;display:flex;align-items:center;justify-content:center'>"
            f"<div style='display:flex;align-items:center;gap:14px'><div style='width:104px;height:104px'>{icone_c('bd')}</div>"
            f"{marca_b(0.72, False)}</div></div></div>")


def b_logo():
    return (f"<div class='peca xadrez' style='width:{LOGO[0]}px;height:{LOGO[1]}px;display:flex;align-items:center;"
            f"justify-content:center'>{marca_b(0.8, True, 'bl')}</div>")


# ---------------------------------------------------------------- C. a página do relatório

def _olho(x, y, r):
    return (f"<circle cx='{x}' cy='{y}' r='{r}' fill='#20242b' stroke='#5c6570' stroke-width='{r * 0.15:.1f}'/>"
            f"<circle cx='{x}' cy='{y}' r='{r * 0.46:.1f}' fill='{CIANO}'/>")


def _perguntas(x0, y0, passo, tam, colunas, cores, rotulo=True, fs=12):
    s = ""
    for i, (nome, txt) in enumerate(PERGUNTAS):
        x = x0 + (i % colunas) * passo
        y = y0 + (i // colunas) * (tam + (fs + 18 if rotulo else 14))
        cor = cores[i]
        s += ico(nome, x - tam / 2, y, tam, cor)
        if rotulo:
            s += (f"<text x='{x}' y='{y + tam + fs + 6}' fill='{cor}' font-size='{fs}' text-anchor='middle' "
                  f"font-family=\"{FONTE}\">{txt}</text>")
    return s


def c_pe():
    w, h = 600, 900
    cores = [CINZA, CINZA, LARANJA, CINZA, CINZA, CINZA]
    s = (f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg'><rect width='{w}' height='{h}' fill='{PAGINA}'/>"
         f"{_olho(520, 92, 24)}"
         f"{_perguntas(150, 450, 150, 66, 3, cores, True, 24)}</svg>")
    return (f"<div class='peca' style='width:{PE[0]}px;height:{PE[1]}px'>{s}"
            f"<div style='position:absolute;left:30px;right:30px;top:96px'>{marca_c(0.95)}</div></div>")


def c_fundo():
    w, h = 1550, 500
    cores = ["#3a414b"] * 6
    cores[2] = "#7a4a2c"
    s = (f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg'><rect width='{w}' height='{h}' fill='{PAGINA}'/>"
         f"{_perguntas(780, 170, 140, 70, 6, cores, False)}"
         f"<rect x='90' y='330' width='{w - 180}' height='3' fill='#232931'/><rect x='90' y='330' width='{(w - 180) * 0.62:.0f}' height='3' fill='{LARANJA}'/>"
         f"{_olho(w - 110, 90, 30)}</svg>")
    return (f"<div class='peca' style='width:{FUNDO_STEAM[0]}px;height:{FUNDO_STEAM[1]}px'>{s}"
            f"<div style='position:absolute;left:52px;top:62px'>{marca_c(1.05, 300)}</div></div>")


def c_deitada():
    w, h = 920, 430
    cores = [CINZA] * 6
    cores[2] = LARANJA
    s = (f"<svg viewBox='0 0 {w} {h}' xmlns='http://www.w3.org/2000/svg'><rect width='{w}' height='{h}' fill='{PAGINA}'/>"
         f"{_perguntas(150, 270, 124, 50, 6, cores, False)}{_olho(850, 70, 22)}</svg>")
    return (f"<div class='peca' style='width:{DEITADA[0]}px;height:{DEITADA[1]}px'>{s}"
            f"<div style='position:absolute;left:30px;right:30px;top:18px'>{marca_c(0.62)}</div></div>")


def c_logo():
    return (f"<div class='peca xadrez' style='width:{LOGO[0]}px;height:{LOGO[1]}px;display:flex;align-items:center;"
            f"justify-content:center'>{marca_c(0.85, 230)}</div>")


CAMINHOS = [
    ("A", "A foto do jogo", (a_pe, a_fundo, a_deitada, a_logo),
     "As fotos do próprio jogo, tiradas por um bot: a sonda de guarda, o drone escaneando um lugar e o planeta de "
     "anéis atrás. É a mais viva e mostra o jogo como ele é.",
     "Fica velha quando os modelos mudarem; o bot refaz as fotos."),
    ("B", "O emblema", (b_pe, b_fundo, b_deitada, b_logo),
     "O desenho do ícone ampliado: o planeta laranja, a sonda em traço e a mente em órbita. Casa com o ícone e "
     "lê bem pequeno.",
     "Não depende dos modelos; não mostra o jogo."),
    ("C", "A página do relatório", (c_pe, c_fundo, c_deitada, c_logo),
     "O molde da tela de carga: a página escura, o título, a linha laranja, as seis perguntas da colônia e o olho "
     "da mente. A mais calma; conta a missão.",
     "Não depende dos modelos; a mais fria na grade."),
]


def esquema():
    """Onde cada imagem aparece no Modo Jogo, em caixas."""
    cx = "border:1.5px dashed #5c6570;border-radius:4px;color:#8b96a3;font-size:11px;display:flex;align-items:center;justify-content:center;text-align:center"
    return (f"<div style='width:330px;background:#0f1216;border-radius:8px;padding:10px;font-family:{FONTE}'>"
            f"<div style='{cx};height:64px;margin-bottom:8px'>fundo + logo<br>(a página do jogo)</div>"
            f"<div style='display:flex;gap:6px'>"
            f"<div style='{cx};width:52px;height:78px'>capa<br>em pé</div>"
            f"<div style='{cx};width:52px;height:78px;opacity:.45'></div>"
            f"<div style='{cx};width:52px;height:78px;opacity:.45'></div>"
            f"<div style='{cx};flex:1;height:52px;align-self:flex-start'>capa<br>deitada</div></div>"
            f"<div style='color:#5c6570;font-size:10px;margin-top:6px'>a grade da biblioteca · os recentes</div></div>")


def html():
    linhas = []
    for letra, nome, (pe, fu, de, lo), texto, nota in CAMINHOS:
        linhas.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='linha'>
    <div><div class='leg'>capa em pé · 600×900</div>{pe()}</div>
    <div class='direita'>
      <div class='leg'>fundo · 3840×1240, com o logo por cima</div>{fu()}
      <div class='baixo'>
        <div><div class='leg'>capa deitada · 920×430</div>{de()}</div>
        <div><div class='leg'>logo · transparente</div>{lo()}</div>
        <div><div class='leg'>ícone</div><img src='file://{ICONE}' style='width:{ICONE_TAM}px;height:{ICONE_TAM}px;display:block'></div>
      </div>
    </div>
    <div class='texto'>{texto}<div class='nota'>{nota}</div></div>
  </div>
</div>""")
    return f"""<html><head><meta charset='utf-8'><style>
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px {FONTE}; }}
.topo {{ padding:24px 34px 6px; display:flex; gap:30px; align-items:center; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1080px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:14px 18px 18px; margin:14px 34px; }}
.titulo {{ font-size:20px; margin-bottom:6px; }}
.titulo b {{ color:{LARANJA}; }}
.linha {{ display:flex; gap:22px; align-items:flex-start; }}
.direita {{ width:{FUNDO_STEAM[0]}px; }}
.baixo {{ display:flex; gap:20px; margin-top:6px; }}
.leg {{ color:#6b7581; font-size:11.5px; margin:4px 0 4px; }}
.peca {{ position:relative; overflow:hidden; border-radius:6px; box-shadow:0 8px 16px rgba(0,0,0,0.35); }}
.peca > svg {{ position:absolute; inset:0; width:100%; height:100%; display:block; }}
.peca div svg {{ width:100%; height:100%; display:block; }}
.xadrez {{ background-color:#2a2f36; background-image:linear-gradient(45deg,#353b43 25%,transparent 25%,transparent 75%,#353b43 75%),
  linear-gradient(45deg,#353b43 25%,transparent 25%,transparent 75%,#353b43 75%); background-size:20px 20px;
  background-position:0 0,10px 10px; }}
.texto {{ color:{CINZA}; line-height:1.5; font-size:14.5px; padding-top:22px; flex:1; }}
.nota {{ color:{TEXTO}; margin-top:10px; }}
</style></head><body>
<div class='topo'>
  <div style='flex:1'><h1>A arte da Steam: três caminhos</h1>
  <p>O atalho do jogo entrou na Steam sem arte: a biblioteca mostra o quadro cinza com o nome. Faltam quatro
  imagens, nas proporções que a Steam pede; o ícone já é o emblema que você escolheu. Cada caminho aparece com as
  quatro no tamanho de verdade, reduzidas.</p></div>
  {esquema()}
</div>
{''.join(linhas)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
