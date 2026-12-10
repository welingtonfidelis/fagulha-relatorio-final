#!/usr/bin/env python3
"""Folha 2D da órbita do menu (relatório §229): três conjuntos com a nave da base fechada, para ele escolher.

O pedido (ele, 2026-12-10): "o modelo do módulo que desce e vira base está ótimo hoje, então vale levar esse modelo pra
tela inicial, que ainda usa um modelo diferente na órbita do planeta. Vale refazer o conjunto todo da sonda na órbita
e o módulo que pousa (usando o modelo que já temos na base, mas fechado pronto pra descer)."

A nave é a de verdade: `nave.glb` fechada pela `BaseNave.fechar`, renderizada sozinha com o fundo transparente
(`godot --path . -- --foto-sonda --nave-fechada` → tools/capturas/nave_fechada/). O fundo é a órbita sem a nave
(`godot --path . -- --foto-orbita --sem-nave` → tools/capturas/inicio_0_*.png). O resto de cada conjunto é desenho.

- A. A nave sozinha: a nave da base com um anel de empuxo entre as pernas (quatro motores e duas asas de painel).
- B. O rebocador: como a de hoje, uma treliça com tanques, o motor grande e duas asas de painel, e a nave presa pela
  coroa das pétalas na ponta.
- C. A nave-mãe: a nave num berço embaixo do casco de uma nave maior, com outros berços (cheios e vazios).

    python3 tools/rascunhos_orbita.py

Saída: tools/capturas/rascunhos_orbita/folha.png (+ .html).
"""
import os

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(AQUI, "capturas")
SAIDA = os.path.join(CAP, "rascunhos_orbita")

W, H = 1600, 2470
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
OURO = "#c8913f"
PAINEL = "#1b2a4a"
TRELICA = "#9aa3ad"
QW, QH = 740, 416  # cada quadro (16:9)


def arq(nome):
    return "file://" + os.path.join(CAP, nome)


NAVE_LADO = arq("nave_fechada/lado.png")
NAVE_34 = arq("nave_fechada/tres_quartos.png")
# a nave na imagem de 1200 px: o meio e a altura dela (21 m), medidos nas vistas
NAVE_MEIO = (600, 640)
NAVE_ALTA = 910


def nave(cx, cy, alto_px, giro=0.0, img=NAVE_34, filtro=""):
    """A nave fechada com o meio em (cx, cy), `alto_px` de altura e girada `giro` graus."""
    k = alto_px / NAVE_ALTA
    lado = 1200 * k
    x = cx - NAVE_MEIO[0] * k
    y = cy - NAVE_MEIO[1] * k
    f = f" style='filter:{filtro}'" if filtro else ""
    return (f"<g transform='rotate({giro} {cx} {cy})'><image href='{img}' x='{x:.1f}' y='{y:.1f}' width='{lado:.1f}' "
            f"height='{lado:.1f}'{f}/></g>")


def painel(x, y, w, h, giro=0.0, cx=None, cy=None, celulas=(6, 2)):
    """Uma asa de painel solar: o retângulo azul-escuro com a grade e a moldura."""
    cx = x + w / 2 if cx is None else cx
    cy = y + h / 2 if cy is None else cy
    s = f"<g transform='rotate({giro} {cx} {cy})'><rect x='{x}' y='{y}' width='{w}' height='{h}' fill='{PAINEL}' stroke='#7d8794' stroke-width='2'/>"
    for i in range(1, celulas[0]):
        s += f"<line x1='{x + w * i / celulas[0]:.1f}' y1='{y}' x2='{x + w * i / celulas[0]:.1f}' y2='{y + h}' stroke='#3c4d70' stroke-width='1.5'/>"
    for j in range(1, celulas[1]):
        s += f"<line x1='{x}' y1='{y + h * j / celulas[1]:.1f}' x2='{x + w}' y2='{y + h * j / celulas[1]:.1f}' stroke='#3c4d70' stroke-width='1.5'/>"
    return s + "</g>"


def trelica(x0, y0, x1, y1, largura, passo):
    """Uma treliça reta de (x0, y0) a (x1, y1): as duas longarinas e os X entre elas."""
    import math
    dx, dy = x1 - x0, y1 - y0
    comp = math.hypot(dx, dy)
    ux, uy = dx / comp, dy / comp
    nx, ny = -uy * largura / 2, ux * largura / 2
    s = (f"<line x1='{x0 + nx:.1f}' y1='{y0 + ny:.1f}' x2='{x1 + nx:.1f}' y2='{y1 + ny:.1f}' stroke='{TRELICA}' stroke-width='3'/>"
         f"<line x1='{x0 - nx:.1f}' y1='{y0 - ny:.1f}' x2='{x1 - nx:.1f}' y2='{y1 - ny:.1f}' stroke='{TRELICA}' stroke-width='3'/>")
    n = max(1, int(comp / passo))
    for i in range(n):
        a = (x0 + ux * comp * i / n, y0 + uy * comp * i / n)
        b = (x0 + ux * comp * (i + 1) / n, y0 + uy * comp * (i + 1) / n)
        s += (f"<line x1='{a[0] + nx:.1f}' y1='{a[1] + ny:.1f}' x2='{b[0] - nx:.1f}' y2='{b[1] - ny:.1f}' stroke='{TRELICA}' stroke-width='1.6'/>"
              f"<line x1='{a[0] - nx:.1f}' y1='{a[1] - ny:.1f}' x2='{b[0] + nx:.1f}' y2='{b[1] + ny:.1f}' stroke='{TRELICA}' stroke-width='1.6'/>")
    return s


def tanque(cx, cy, r):
    return (f"<circle cx='{cx}' cy='{cy}' r='{r}' fill='{OURO}' stroke='#5a3f16' stroke-width='2'/>"
            f"<ellipse cx='{cx - r * 0.3:.1f}' cy='{cy - r * 0.35:.1f}' rx='{r * 0.35:.1f}' ry='{r * 0.22:.1f}' fill='#f3d08a' opacity='0.6'/>")


def sino(cx, cy, w, h, giro=0.0):
    """O bocal de um motor, com a boca para baixo antes do giro."""
    return (f"<g transform='rotate({giro} {cx} {cy})'><path d='M{cx - w * 0.25} {cy} L{cx + w * 0.25} {cy} L{cx + w / 2} {cy + h} "
            f"L{cx - w / 2} {cy + h} Z' fill='#3a3d42' stroke='#14161a' stroke-width='2'/>"
            f"<rect x='{cx - w * 0.3}' y='{cy - h * 0.18}' width='{w * 0.6}' height='{h * 0.2}' fill='#6f747b'/></g>")


# ---------------------------------------------------------------- A. a nave sozinha

def anel(cx, cy, raio, alto, giro=0.0):
    """O anel de empuxo entre as pernas: o aro, quatro motores pequenos e duas asas de painel."""
    s = f"<g transform='rotate({giro} {cx} {cy})'>"
    s += painel(cx - raio - 230, cy - 18, 220, 36, celulas=(8, 2))
    s += painel(cx + raio + 10, cy - 18, 220, 36, celulas=(8, 2))
    s += f"<rect x='{cx - raio - 12}' y='{cy - 3}' width='24' height='6' fill='{TRELICA}'/><rect x='{cx + raio - 12}' y='{cy - 3}' width='24' height='6' fill='{TRELICA}'/>"
    for k in range(4):
        x = cx - raio * 0.75 + k * raio * 0.5
        s += sino(x, cy + alto * 0.35, raio * 0.28, raio * 0.3)
    s += (f"<ellipse cx='{cx}' cy='{cy}' rx='{raio}' ry='{alto}' fill='none' stroke='#5c636d' stroke-width='{alto * 0.9:.1f}'/>"
          f"<ellipse cx='{cx}' cy='{cy}' rx='{raio}' ry='{alto}' fill='none' stroke='{LARANJA}' stroke-width='3' opacity='0.9'/>")
    return s + "</g>"


def cena_a():
    cx, cy, alto = 1010, 330, 340
    s = anel(cx - 10, cy + 150, 120, 26, giro=-14) + nave(cx, cy, alto, giro=-14)
    return s


def planta_a(x0, y0, px_m):
    alto = 21 * px_m
    cx, cy = x0 + 330, y0 + 30 + alto * 0.5
    s = nave(cx, cy, alto, img=NAVE_LADO) + anel(cx, cy + alto * 0.36, 6 * px_m, 1.2 * px_m)
    return s, [("a nave", "21 m"), ("o anel", "12 m, com 4 motores"), ("as asas", "2 × 11 m")]


# ---------------------------------------------------------------- B. o rebocador

def rebocador(x0, y0, x1, y1, escala=1.0):
    """A treliça de (x0, y0), onde a nave prende, até (x1, y1), o motor."""
    import math
    ang = math.degrees(math.atan2(y1 - y0, x1 - x0))
    s = trelica(x0, y0, x1, y1, 34 * escala, 46 * escala)
    # as asas, no meio, de través
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    s += painel(mx - 300 * escala, my - 26 * escala, 260 * escala, 52 * escala, giro=ang + 90, cx=mx, cy=my, celulas=(9, 2))
    s += painel(mx + 40 * escala, my - 26 * escala, 260 * escala, 52 * escala, giro=ang + 90, cx=mx, cy=my, celulas=(9, 2))
    # os tanques, perto do motor
    for t in (0.62, 0.74):
        tx, ty = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        s += tanque(tx, ty, 30 * escala)
    s += sino(x1, y1, 70 * escala, 80 * escala, giro=ang - 90)
    # o colar de engate, onde a coroa das pétalas encaixa
    s += (f"<g transform='rotate({ang} {x0} {y0})'><rect x='{x0 - 14 * escala}' y='{y0 - 34 * escala}' width='{22 * escala}' "
          f"height='{68 * escala}' rx='4' fill='#4a4f57' stroke='{LARANJA}' stroke-width='2'/></g>")
    return s


def cena_b():
    # a treliça sobe para a direita; a nave, deitada, presa pela coroa na ponta de baixo
    s = rebocador(905, 430, 1440, 140)
    s += nave(769, 504, 300, giro=61.5, img=NAVE_LADO)  # a coroa das pétalas no colar
    return s


def planta_b(x0, y0, px_m):
    alto = 21 * px_m
    cy = y0 + 178
    nx = x0 + alto * 0.5 + 10
    s = nave(nx, cy, alto, giro=90, img=NAVE_LADO)
    s += rebocador(nx + alto * 0.52, cy, nx + alto * 0.52 + 46 * px_m, cy, escala=px_m / 9.5)
    return s, [("a nave", "21 m"), ("o rebocador", "46 m, com 2 tanques e o motor"), ("as asas", "2 × 27 m")]


# ---------------------------------------------------------------- C. a nave-mãe

def casco(berco_naves, x0=640, escala=1.0):
    """O casco da nave-mãe, que sai da tela em cima e à direita, com a fila de berços embaixo."""
    s = (f"<polygon points='{x0},0 1600,0 1600,{300 * escala} {x0 + 120},{120 * escala}' fill='#20252c' stroke='#3b434d' stroke-width='3'/>"
         f"<polygon points='{x0 + 120},{120 * escala} 1600,{300 * escala} 1600,{330 * escala} {x0 + 110},{140 * escala}' fill='#14181d'/>")
    # as placas e as luzes do casco
    for i in range(9):
        x = x0 + 170 + i * 92
        s += f"<line x1='{x}' y1='0' x2='{x + 30}' y2='{130 * escala + i * 18 * escala:.0f}' stroke='#2d343d' stroke-width='2'/>"
    for i, (x, y) in enumerate([(820, 60), (980, 95), (1180, 140), (1390, 190), (1530, 230)]):
        s += f"<circle cx='{x}' cy='{y * escala:.0f}' r='3.5' fill='{CIANO if i % 2 else LARANJA}'/>"
    # os berços: do perto (maior) para o longe
    for i, (bx, by, k, cheio) in enumerate(berco_naves):
        s += (f"<rect x='{bx - 46 * k:.0f}' y='{by - 12 * k:.0f}' width='{92 * k:.0f}' height='{24 * k:.0f}' rx='4' fill='#2c333c' stroke='{LARANJA}' stroke-width='2'/>"
              f"<line x1='{bx - 30 * k:.0f}' y1='{by + 12 * k:.0f}' x2='{bx - 22 * k:.0f}' y2='{by + 40 * k:.0f}' stroke='{TRELICA}' stroke-width='{3 * k:.1f}'/>"
              f"<line x1='{bx + 30 * k:.0f}' y1='{by + 12 * k:.0f}' x2='{bx + 22 * k:.0f}' y2='{by + 40 * k:.0f}' stroke='{TRELICA}' stroke-width='{3 * k:.1f}'/>")
        if cheio:
            s += nave(bx, by + 40 * k + 95 * k, 190 * k, img=NAVE_LADO, filtro="brightness(0.55) saturate(0.7)")
    return s


def cena_c():
    s = casco([(1180, 190, 0.8, True), (1370, 238, 0.62, False), (1520, 276, 0.5, True)])
    # a nossa: descendo do berço da frente num braço
    s += (f"<rect x='920' y='118' width='100' height='26' rx='4' fill='#2c333c' stroke='{LARANJA}' stroke-width='2'/>"
          f"<line x1='950' y1='144' x2='975' y2='230' stroke='{TRELICA}' stroke-width='6'/>"
          f"<line x1='990' y1='144' x2='975' y2='230' stroke='{TRELICA}' stroke-width='6'/>"
          f"<circle cx='975' cy='230' r='9' fill='#4a4f57' stroke='{LARANJA}' stroke-width='2'/>")
    s += nave(985, 395, 330, giro=-6)
    return s


def planta_c(x0, y0, px_m):
    alto = 21 * px_m
    s = f"<rect x='{x0}' y='{y0 + 10}' width='700' height='{14 * px_m:.0f}' fill='#20252c' stroke='#3b434d' stroke-width='2'/>"
    s += f"<text x='{x0 + 690}' y='{y0 + 10 + 14 * px_m * 0.62:.0f}' fill='{CINZA}' font-size='13' text-anchor='end'>o casco continua → (uns 400 m)</text>"
    for i in range(4):
        bx = x0 + 80 + i * 26 * px_m
        by = y0 + 10 + 14 * px_m
        s += f"<rect x='{bx - 6 * px_m:.0f}' y='{by:.0f}' width='{12 * px_m:.0f}' height='{2 * px_m:.0f}' fill='#2c333c' stroke='{LARANJA}' stroke-width='1.5'/>"
        if i != 1:
            s += nave(bx, by + 2 * px_m + alto * 0.5, alto, img=NAVE_LADO, filtro="brightness(0.55)" if i else "")
    return s, [("a nave", "21 m"), ("os berços", "a cada 26 m"), ("a nave-mãe", "uns 400 m, só um pedaço na tela")]


# ---------------------------------------------------------------- a folha

def quadro(fundo, svg, legenda):
    return (f"<div class='q'><div class='tela' style=\"background:url('{fundo}') center/cover\"></div>"
            f"<svg class='por_cima' viewBox='0 0 1600 900' xmlns='http://www.w3.org/2000/svg'>{svg}</svg>"
            f"<div class='leg'>{legenda}</div></div>")


def planta(fn, legenda, px_m):
    corpo, medidas = fn(30, 30, px_m)
    regua = (f"<line x1='30' y1='{QH * 2 - 40}' x2='{30 + 10 * px_m:.0f}' y2='{QH * 2 - 40}' stroke='{CINZA}' stroke-width='3'/>"
             f"<text x='{38 + 10 * px_m:.0f}' y='{QH * 2 - 34}' fill='{CINZA}' font-size='22'>10 m</text>")
    lista = "".join(f"<div><b>{a}</b> {b}</div>" for a, b in medidas)
    return (f"<div class='q'><div class='tela planta'></div>"
            f"<svg class='por_cima' viewBox='0 0 {QW * 2} {QH * 2}' xmlns='http://www.w3.org/2000/svg'><g transform='scale(2)'>{corpo}</g>{regua}</svg>"
            f"<div class='medidas'>{lista}</div><div class='leg'>{legenda}</div></div>")


CAMINHOS = [
    ("A", "A nave sozinha", cena_a, planta_a, 7.5,
     "A nave da base, fechada, quase sozinha na tela, com um anel de empuxo preso entre as pernas: quatro motores "
     "pequenos e duas asas de painel. A mais simples e a que mais diz \"esta é a base\". Quando o jogo começa, o anel "
     "acende e a página do relatório cobre a tela.",
     "pequeno: o anel, um modelo novo no kit Blender; a nave é a de hoje"),
    ("B", "O rebocador", cena_b, planta_b, 6.0,
     "O jeito da de hoje, com a nave da base no lugar do módulo antigo: uma treliça comprida com os tanques dourados, o "
     "motor grande e duas asas de painel, e a nave deitada, presa pela coroa das pétalas na ponta. Quando o jogo começa, "
     "as garras soltam.",
     "médio: o rebocador, um modelo novo no kit Blender (a treliça, os tanques, o motor, as asas)"),
    ("C", "A nave-mãe", cena_c, planta_c, 3.0,
     "A nave pendurada num braço embaixo do casco de uma nave maior, que sai da tela; mais berços em fila, uns com "
     "naves iguais, outros vazios (as sondas que já desceram: o arquivo da Terra pode contar quantos). Conta que a "
     "missão vai a muitos planetas. Quando o jogo começa, o braço solta a nave.",
     "grande: um pedaço do casco com os berços, o braço e as naves de longe (cópias da de hoje)"),
]


def html():
    linhas = [f"""
<div class='cartao'>
  <div class='titulo'><b class='hoje'>Hoje:</b> o estágio dourado com o módulo antigo, e a nave da base fechada</div>
  <div class='quadros'>
    <div class='q'><div class='tela' style="background:url('{arq("inicio_1_orbita.png")}') center/cover"></div><div class='leg'>a órbita de hoje: o módulo antigo (não é a nave da base)</div></div>
    <div class='q'><div class='tela planta' style="display:flex;gap:6px;align-items:center;justify-content:center">
      <img src='{NAVE_LADO}' style='height:390px'><img src='{NAVE_34}' style='height:390px'></div>
      <div class='leg'>a nave da base fechada (o modelo do jogo, as pétalas dobradas): 21 m de altura</div></div>
  </div>
  <div class='texto'>O módulo da órbita é outro desenho: branco, com o escudo térmico, preso a um estágio dourado. A nave
  que desce e vira base é a do jogo (<code>nave.glb</code>), e a função <code>BaseNave.fechar</code> já a deixa fechada. Os
  três caminhos levam a mesma nave; muda o que a segura na órbita.</div>
</div>"""]
    for letra, nome, cena, pl, px_m, texto, custo in CAMINHOS:
        linhas.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='quadros'>{quadro(arq("inicio_0_sem_nave.png"), cena(), "no menu")}{planta(pl, "a planta, em escala", px_m)}</div>
  <div class='texto'>{texto}</div>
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
.q {{ position:relative; width:{QW}px; }}
.tela {{ width:{QW}px; height:{QH}px; border-radius:8px; }}
.planta {{ background:#0f1318 repeating-linear-gradient(0deg, transparent 0 37px, #1a2027 37px 38px),
  repeating-linear-gradient(90deg, transparent 0 37px, #1a2027 37px 38px); background-color:#0f1318; }}
.por_cima {{ position:absolute; left:0; top:0; width:{QW}px; height:{QH}px; border-radius:8px; }}
.medidas {{ position:absolute; right:14px; bottom:34px; font-size:13px; color:{CINZA}; text-align:right; line-height:1.5; }}
.medidas b {{ color:{TEXTO}; font-weight:500; }}
.leg {{ color:{CINZA}; font-size:12.5px; margin-top:5px; }}
.texto {{ color:{TEXTO}; line-height:1.45; margin-top:8px; max-width:1500px; font-size:14px; }}
.custo {{ color:{CINZA}; margin-top:6px; font-size:13px; }}
code {{ color:{CIANO}; font-size:13px; }}
</style></head><body>
<div class='topo'><h1>A órbita do menu: três conjuntos com a nave da base</h1>
<p>A nave que desce e vira base vai para a órbita, fechada, pronta para descer. Muda o que a segura lá em cima. A nave é
o modelo do jogo renderizado; o resto é desenho.</p></div>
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
