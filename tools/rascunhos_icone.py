#!/usr/bin/env python3
"""Folha 2D do ícone do jogo (relatório §227): três caminhos, para ele escolher antes de ir ao jogo.

Hoje o ícone (`assets/ui/icone.png`, o `config/icon` do projeto) é a cabeça do robô do Fagulha antigo, da Etapa 0
(§25), e as exportações (Linux e Mac) não têm ícone próprio. O jogo agora é a sonda de seis patas que protege a
mente, o drone de olho azul que estuda o planeta para a colônia.

- A. O olho da mente: o drone de frente, grande, sobre o céu quente do planeta. A imagem é o modelo do jogo (a
  vista de frente do bot `--foto-sonda --vistas`); o ícone final sai de um bot e é refeito quando o modelo mudar.
- B. A sonda no horizonte: a silhueta da sonda numa crista, contra o disco do sol, com o drone no alto soltando o
  leque azul do escâner. Conta a história; é desenho, não depende do modelo.
- C. O emblema da missão: um distintivo redondo, o planeta embaixo, a sonda em traço como os ícones do HUD e a mente
  em órbita. Sem texto; é desenho e lê bem pequeno.

Cada caminho aparece grande (512) e nos tamanhos de verdade (128, 64, 32 e 16), no fundo claro e no escuro.

    python3 tools/rascunhos_icone.py

Saída: tools/capturas/rascunhos_icone/folha.png (+ .html).
"""
import os

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_icone")
DRONE = os.path.join(AQUI, "capturas", "vistas", "drone_frente.png")

W, H = 1600, 1180
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
CASCO = "#ddd7c8"
ESCURO = "#1d2026"

RAIO_CANTO = 114  # o canto do quadrado do ícone (o do Mac, em 512)


def moldura(dentro, ident):
    """O quadrado de cantos redondos do ícone, com `dentro` recortado nele."""
    return (f"<svg viewBox='0 0 512 512' xmlns='http://www.w3.org/2000/svg' xmlns:xlink='http://www.w3.org/1999/xlink'>"
            f"<defs><clipPath id='q{ident}'><rect x='0' y='0' width='512' height='512' rx='{RAIO_CANTO}'/></clipPath></defs>"
            f"<g clip-path='url(#q{ident})'>{dentro}</g></svg>")


def icone_a(ident):
    # o céu quente do planeta, o horizonte em arco embaixo e o drone de frente (a vista do jogo, recortada no círculo)
    return moldura(f"""
<defs>
  <linearGradient id='ca{ident}' x1='0' y1='0' x2='0' y2='1'>
    <stop offset='0' stop-color='#f3b36a'/><stop offset='0.55' stop-color='#e2774f'/><stop offset='1' stop-color='#a8424a'/>
  </linearGradient>
  <radialGradient id='ga{ident}' cx='0.5' cy='0.5' r='0.5'>
    <stop offset='0.7' stop-color='{CIANO}' stop-opacity='0.0'/><stop offset='0.86' stop-color='{CIANO}' stop-opacity='0.35'/>
    <stop offset='1' stop-color='{CIANO}' stop-opacity='0'/>
  </radialGradient>
  <clipPath id='da{ident}'><circle cx='256' cy='250' r='176'/></clipPath>
</defs>
<rect width='512' height='512' fill='url(#ca{ident})'/>
<ellipse cx='256' cy='690' rx='520' ry='300' fill='#7b2f35'/>
<ellipse cx='256' cy='700' rx='520' ry='300' fill='#5e2430' opacity='0.7'/>
<circle cx='256' cy='250' r='222' fill='url(#ga{ident})'/>
<ellipse cx='262' cy='436' rx='150' ry='22' fill='#000' opacity='0.22'/>
<image xlink:href='file://{DRONE}' x='{256 - 600 * 0.41:.1f}' y='{250 - 590 * 0.41:.1f}' width='{1200 * 0.41:.1f}' height='{1200 * 0.41:.1f}'
  clip-path='url(#da{ident})'/>
""", ident)


def icone_b(ident):
    # a noite azul, o disco do sol, a crista; a sonda em silhueta e o drone soltando o leque do escâner
    s = 34.0  # px por metro
    cx, chao = 236.0, 380.0

    def p(x, y):
        return f"{cx + x * s:.1f},{chao - y * s:.1f}"

    pernas = []
    for (hx, hy), (kx, ky), (fx, fy) in [((1.0, 1.4), (2.2, 2.6), (2.9, 0.0)), ((0.0, 1.35), (0.9, 2.55), (1.2, 0.0)),
                                       ((-1.0, 1.4), (-2.1, 2.55), (-2.6, 0.0))]:
        pernas.append(f"<polyline points='{p(hx, hy)} {p(kx, ky)} {p(fx, fy)}' fill='none' stroke='#0d1016' "
                      f"stroke-width='17' stroke-linejoin='round' stroke-linecap='round'/>")
    corpo = " ".join(p(x, y) for x, y in [(-1.7, 1.15), (-1.6, 1.85), (1.4, 1.95), (1.85, 1.55), (1.55, 1.12)])
    torre = " ".join(p(x, y) for x, y in [(-0.6, 1.9), (0.8, 1.95), (0.7, 2.55), (-0.45, 2.5)])
    cano = " ".join(p(x, y) for x, y in [(0.75, 2.2), (2.3, 2.25), (2.3, 2.38), (0.75, 2.36)])
    return moldura(f"""
<defs>
  <linearGradient id='cb{ident}' x1='0' y1='0' x2='0' y2='1'>
    <stop offset='0' stop-color='#0f2236'/><stop offset='0.62' stop-color='#2d3d55'/><stop offset='1' stop-color='#c9733f'/>
  </linearGradient>
  <radialGradient id='sb{ident}' cx='0.5' cy='0.5' r='0.5'>
    <stop offset='0' stop-color='#ffd79a'/><stop offset='0.7' stop-color='#f0904a'/><stop offset='1' stop-color='#f0904a' stop-opacity='0'/>
  </radialGradient>
  <linearGradient id='lb{ident}' x1='0' y1='0' x2='0' y2='1'>
    <stop offset='0' stop-color='{CIANO}' stop-opacity='0.75'/><stop offset='1' stop-color='{CIANO}' stop-opacity='0.05'/>
  </linearGradient>
</defs>
<rect width='512' height='512' fill='url(#cb{ident})'/>
<circle cx='300' cy='318' r='150' fill='url(#sb{ident})'/>
<path d='M0 392 C90 366 170 372 250 382 C340 392 420 368 512 376 L512 512 L0 512 Z' fill='#0d1016'/>
<polygon points='392,118 300,300 470,300' fill='url(#lb{ident})'/>
{''.join(pernas)}
<polygon points='{corpo}' fill='#0d1016'/>
<polygon points='{torre}' fill='#0d1016'/>
<polygon points='{cano}' fill='#0d1016'/>
<line x1='{cx - 0.2 * s:.1f}' y1='{chao - 2.5 * s:.1f}' x2='{cx - 0.1 * s:.1f}' y2='{chao - 3.4 * s:.1f}' stroke='#0d1016' stroke-width='4'/>
<circle cx='392' cy='112' r='30' fill='#20242b' stroke='#0d1016' stroke-width='4'/>
<circle cx='392' cy='116' r='14' fill='{CIANO}'/>
<circle cx='388' cy='112' r='4' fill='#fff'/>
<circle cx='{cx + 1.72 * s:.1f}' cy='{chao - 1.55 * s:.1f}' r='5' fill='{LARANJA}'/>
""", ident)


def icone_c(ident):
    # o distintivo: o campo azul-noite, o anel laranja, o planeta em arco, a sonda em traço e a mente em órbita
    traco = "#f1ece2"
    return moldura(f"""
<defs>
  <radialGradient id='cc{ident}' cx='0.5' cy='0.42' r='0.6'>
    <stop offset='0' stop-color='#22364d'/><stop offset='1' stop-color='#0f1a28'/>
  </radialGradient>
  <clipPath id='dc{ident}'><circle cx='256' cy='256' r='176'/></clipPath>
</defs>
<rect width='512' height='512' fill='#121820'/>
<circle cx='256' cy='256' r='212' fill='{LARANJA}'/>
<circle cx='256' cy='256' r='190' fill='#121820'/>
<circle cx='256' cy='256' r='176' fill='url(#cc{ident})'/>
<g clip-path='url(#dc{ident})'>
  <circle cx='256' cy='620' r='300' fill='#c8643a'/>
  <circle cx='256' cy='628' r='300' fill='#a24c32'/>
  <circle cx='150' cy='150' r='2.5' fill='#fff' opacity='0.8'/><circle cx='330' cy='120' r='2' fill='#fff' opacity='0.7'/>
  <circle cx='372' cy='210' r='2.5' fill='#fff' opacity='0.6'/><circle cx='120' cy='245' r='2' fill='#fff' opacity='0.6'/>
</g>
<ellipse cx='256' cy='232' rx='150' ry='54' fill='none' stroke='{CIANO}' stroke-width='5' stroke-dasharray='14 12' opacity='0.8'
  transform='rotate(-14 256 232)'/>
<g fill='none' stroke='{traco}' stroke-width='15' stroke-linecap='round' stroke-linejoin='round'>
  <rect x='196' y='246' width='120' height='58' rx='10'/>
  <path d='M214 304 L176 372 M256 304 L256 378 M298 304 L336 372'/>
  <path d='M228 246 L228 222'/>
</g>
<circle cx='388' cy='196' r='24' fill='#20242b' stroke='{traco}' stroke-width='6'/>
<circle cx='388' cy='196' r='11' fill='{CIANO}'/>
""", ident)


CAMINHOS = [
    ("A", "O olho da mente", icone_a,
     "O drone de frente, grande, no céu quente do planeta. É a imagem mais forte que o jogo tem e lê bem até 32 px. "
     "Sai do modelo do jogo por um bot: refeito quando o drone mudar."),
    ("B", "A sonda no horizonte", icone_b,
     "A silhueta da sonda numa crista, contra o sol, com o drone soltando o leque do escâner. Conta a história; "
     "pequeno (32 e 16) vira uma mancha escura."),
    ("C", "O emblema da missão", icone_c,
     "Um distintivo: o planeta, a sonda em traço como os ícones do HUD e a mente em órbita. Desenho que não depende "
     "do modelo e lê bem pequeno; o mais frio dos três."),
]

TAMANHOS = [128, 64, 32, 16]


def html():
    hoje = os.path.join(os.path.dirname(AQUI), "assets", "ui", "icone.png")
    cartoes = []
    for letra, nome, fn, texto in CAMINHOS:
        tam_claro = "".join(f"<div class='t' style='width:{t}px;height:{t}px'>{fn(letra + 'c' + str(t))}</div>" for t in TAMANHOS)
        tam_escuro = "".join(f"<div class='t' style='width:{t}px;height:{t}px'>{fn(letra + 'e' + str(t))}</div>" for t in TAMANHOS)
        cartoes.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='grande'>{fn(letra + 'g')}</div>
  <div class='faixa claro'>{tam_claro}</div>
  <div class='faixa escuro'>{tam_escuro}</div>
  <div class='texto'>{texto}</div>
</div>""")
    return f"""<html><head><meta charset='utf-8'><style>
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:26px 34px 8px; display:flex; gap:26px; align-items:center; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1150px; line-height:1.45; }}
.hoje {{ width:110px; text-align:center; color:{CINZA}; font-size:12px; }}
.hoje img {{ width:96px; height:96px; display:block; margin:0 auto 4px; }}
.linha {{ display:flex; gap:22px; padding:18px 34px; }}
.cartao {{ flex:1; background:{CARTAO}; border-radius:14px; padding:18px; }}
.titulo {{ font-size:20px; margin-bottom:12px; }}
.titulo b {{ color:{LARANJA}; }}
.grande {{ width:440px; height:440px; margin:0 auto; filter:drop-shadow(0 10px 18px rgba(0,0,0,0.45)); }}
.grande svg, .t svg {{ width:100%; height:100%; display:block; }}
.faixa {{ display:flex; gap:20px; align-items:flex-end; justify-content:center; padding:14px; border-radius:10px; margin-top:12px; }}
.claro {{ background:#e9e7e2; }}
.escuro {{ background:#0b0d10; }}
.texto {{ color:{CINZA}; line-height:1.45; margin-top:14px; min-height:66px; }}
</style></head><body>
<div class='topo'>
  <div class='hoje'><img src='file://{hoje}'>hoje</div>
  <div><h1>O ícone do jogo: três caminhos</h1>
  <p>Hoje o ícone é a cabeça do robô do Fagulha antigo (Etapa 0), e as builds do PC e do Mac saem sem ícone próprio.
  O jogo agora é a sonda que protege a mente, o drone de olho azul. Cada caminho aparece grande e nos tamanhos de
  verdade (128, 64, 32 e 16 px), no fundo claro e no escuro.</p></div>
</div>
<div class='linha'>{''.join(cartoes)}</div>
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
