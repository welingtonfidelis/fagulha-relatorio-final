#!/usr/bin/env python3
"""A folha 2D da pintura das partes da sonda (relatório §268): três caminhos para a tela, antes de fazer no jogo.

O pedido dele (2026-12-11), das ideias guardadas: "apenas pintar partes por enquanto basta" (PLANO-SONDA §7,
"Personalizar as cores": as patas, a torre, o corpo, as luzes e o drone, cada parte com a sua cor).

As fotos de fundo são do jogo de verdade (o bot `--foto-sonda --pintura`): a sonda já pintada pelas tintas por parte
do `chapa.gdshaderinc` (`tinta_casco`, `tinta_laranja`, `tinta_grafite`, instância por peça). A tela segue o caminho C
do HUD (VISUAL-HUD §7–§8): pouco texto, ícones e medidores, nada de glifo de botão, o menu apontando na sonda.

- A. Mais uma parte da oficina: o pincel na coluna; o carrossel com as partes da sonda; o card com a parte de perto
  e as tintas.
- B. Na própria sonda: um ponto em cada parte; a escolhida abre um anel de tintas em volta dela.
- C. Os esquemas da missão: a sonda inteira numa tinta; os esquemas dos biomas se ganham estudando o marco deles; o
  ajuste por parte vem depois.

Saída em tools/capturas/rascunhos_pintura/: a.png, b.png, c.png e folha.png.

    python3 tools/rascunhos_pintura.py
"""
import json
import math
import os

import rascunhos_hud as r1
import rascunhos_hud2 as r2
from rascunhos_hud import W, H, ico, ico_svg, foto

AQUI = os.path.dirname(os.path.abspath(__file__))
FOTOS = os.path.join(AQUI, "capturas", "pintura")
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_pintura")

r1.ICONES["pincel"] = ('<path d="M14.5 4.5l5 5-8 8-5-5z"/><path d="M6.5 12.5c-2 .3-3 1.8-3 3.6 0 1.4-.6 2.3-1.5 2.9 '
                       '3 .7 6.3-.2 7.5-3.5"/><path d="M16.5 2.5l5 5"/>')
r1.ICONES["torre"] = '<rect x="5" y="9" width="14" height="7" rx="1.5"/><path d="M8 9V6.5h8V9M19 12h3M12 16v4M8 20h8"/>'

# os esquemas (os mesmos do bot, `ESQUEMAS_PINTURA` em scripts/jogo/foto_sonda.gd): casco, laranja, grafite
ESQUEMAS = [
    ("fabrica", "fábrica", ["#ddd7c8", "#dd7631", "#3e4146"], ""),
    ("deserto", "deserto", ["#c9a46a", "#7a3f1d", "#4a3f33"], ""),
    ("gelo", "gelo", ["#e6edf2", "#3a7bd5", "#2f3a46"], "o marco do gelo"),
    ("floresta", "floresta", ["#66703f", "#c9a03a", "#2e3326"], "o marco da floresta"),
    ("alagado", "alagado", ["#6f7f79", "#2c9c8c", "#2b3433"], "o marco do alagado"),
    ("noite", "noite", ["#2f343b", "#c43a30", "#16181b"], ""),
    ("alerta", "alerta", ["#e2b53a", "#232326", "#3e4146"], ""),
    ("marinha", "marinha", ["#33506f", "#e3e1d8", "#1f2a38"], ""),
]
PARTES = [("corpo", "casco", "corpo"), ("torre", "torre", "torre"), ("armas", "metralhadora", "armas"),
          ("patas", "pernas", "patas"), ("drone", "drone", "drone")]
COLUNA = [("conserto", "conserto"), ("armas", "metralhadora"), ("corpo", "sonda"), ("drone", "drone"),
          ("projetos", "terra"), ("pintura", "pincel")]
CSS = r2.CSS_C + """
.ficha{width:46px;height:46px;border-radius:50%;overflow:hidden;position:relative;border:1.5px solid rgba(244,241,234,.5)}
.ficha i{position:absolute;left:0;right:0}
"""


def pagina(corpo, fundo, filtro=""):
    url = "file://" + os.path.join(FOTOS, fundo)
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:{W}px;height:{H}px;overflow:hidden;background:#000}}
.tela{{position:absolute;inset:0;width:{W}px;height:{H}px;overflow:hidden}}
.fundo{{position:absolute;inset:0;background:url({url}) center/{W}px {H}px no-repeat;{filtro}}}
.abs{{position:absolute}}
.ico{{display:inline-block;vertical-align:middle;flex:none}}
{CSS}
</style></head><body><div class="tela"><div class="fundo"></div>{corpo}</div></body></html>"""


def ficha(cores, tam=46, borda="rgba(244,241,234,.5)", larg=1.5):
    """A tinta em três faixas (o casco em cima, o laranja no meio, o grafite embaixo), num disco."""
    c, l, g = cores
    return (f'<div class="ficha" style="width:{tam}px;height:{tam}px;border:{larg}px solid {borda}">'
            f'<i style="top:0;height:55%;background:{c}"></i><i style="top:55%;height:25%;background:{l}"></i>'
            f'<i style="top:80%;bottom:0;background:{g}"></i></div>')


def ficha_svg(cx, cy, rr, cores, borda, larg):
    c, l, g = cores
    i = f"f{int(cx)}{int(cy)}"
    return (f'<clipPath id="{i}"><circle cx="{cx:.1f}" cy="{cy:.1f}" r="{rr}"/></clipPath>'
            f'<g clip-path="url(#{i})"><rect x="{cx - rr:.1f}" y="{cy - rr:.1f}" width="{2 * rr}" height="{1.1 * rr:.1f}" fill="{c}"/>'
            f'<rect x="{cx - rr:.1f}" y="{cy + 0.1 * rr:.1f}" width="{2 * rr}" height="{0.5 * rr:.1f}" fill="{l}"/>'
            f'<rect x="{cx - rr:.1f}" y="{cy + 0.6 * rr:.1f}" width="{2 * rr}" height="{0.4 * rr:.1f}" fill="{g}"/></g>'
            f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{rr}" fill="none" stroke="{borda}" stroke-width="{larg}"/>')


def vinheta():
    return ('<div class="abs" style="inset:0;background:radial-gradient(ellipse 36% 55% at 46% 50%,transparent 45%,'
            'rgba(8,6,4,.62) 100%)"></div>')


def topo():
    """Em cima, como no menu de hoje: a chave do conserto e a experiência."""
    return (f'<div class="abs sombra" style="left:0;width:1100px;top:34px;text-align:center"><span style="color:var(--lar)">'
            f'{ico("faisca" if "faisca" in r1.ICONES else "check", 24, 1.8)}</span> <span class="num" style="font-size:30px;font-weight:300">280</span></div>')


def caminho_a():
    """A. O pincel na coluna da oficina; o carrossel com as partes; o card da parte com as tintas."""
    c = [vinheta()]
    # a coluna das partes do menu, à esquerda (relatório §198), com o pincel embaixo
    col = ""
    for k, (id_, ic) in enumerate(COLUNA):
        sel = id_ == "pintura"
        cor = "var(--lar)" if sel else "rgba(244,241,234,.55)"
        col += (f'<div style="display:flex;align-items:center;gap:10px;height:58px;color:{cor}">'
                f'<div style="width:{4 if sel else 0}px;height:34px;background:var(--lar)"></div>{ico(ic, 34 if sel else 28, 1.5)}</div>')
    c.append(f'<div class="abs sombra" style="left:44px;top:250px">{col}</div>')
    # a linha da parte escolhida (as patas) até o card
    with open(os.path.join(FOTOS, "pontos.json")) as f:
        pts = json.load(f)
    px, py = pts["patas"]
    s = [r2.svg_abre("abs sombra")]
    for id_, (x, y) in pts.items():
        sel = id_ == "patas"
        s.append(f'<circle cx="{x}" cy="{y}" r="{8 if sel else 5}" fill="{"var(--lar)" if sel else "rgba(244,241,234,.7)"}"/>')
    s.append(f'<circle cx="{px}" cy="{py}" r="20" fill="none" stroke="var(--lar)" stroke-width="1.2" stroke-dasharray="3 4"/>')
    s.append(f'<path d="M{px + 22} {py} L{px + 120} {py} L1120 330 H1150" fill="none" stroke="var(--lar)" stroke-width="1.4"/>')
    s.append("</svg>")
    c.append("".join(s))
    # o card: as patas de perto (já na tinta escolhida), o nome, as tintas em grade, a escolhida acesa
    foto_url = "file://" + os.path.join(FOTOS, "perto_patas.png")
    grade = ""
    for k, (id_, nome, cores, trava) in enumerate(ESQUEMAS):
        sel = id_ == "noite"
        grade += (f'<div style="text-align:center;width:80px;opacity:{.35 if trava else 1}">'
                  f'{ficha(cores, 52 if sel else 44, "var(--lar)" if sel else "rgba(244,241,234,.45)", 2.5 if sel else 1.5)}'
                  f'<div style="font-size:12px;margin-top:4px;color:{"var(--lar)" if sel else "var(--fr)"}">{nome}</div></div>')
    c.append(f'''<div class="abs" style="left:1150px;top:150px;width:410px;background:rgba(14,12,10,.88);border:1.5px solid var(--lar);
        border-radius:14px;overflow:hidden;box-shadow:0 0 30px rgba(255,154,60,.25),0 20px 50px rgba(0,0,0,.6)">
      <div style="height:220px;background:url({foto_url}) center/170% auto no-repeat;position:relative">
        <div class="abs" style="inset:0;background:linear-gradient(180deg,transparent 55%,rgba(14,12,10,.95))"></div>
        <div class="abs fino" style="left:18px;top:14px;font-size:12px;letter-spacing:.24em;color:var(--lar);font-weight:500">pintura</div>
        <div class="abs" style="left:18px;bottom:10px;display:flex;align-items:center;gap:12px"><span style="color:var(--lar)">{ico("pernas", 34, 1.4)}</span>
          <span class="fino" style="font-size:28px;font-weight:300;letter-spacing:.05em">patas</span></div></div>
      <div style="padding:16px 14px 18px;display:flex;flex-wrap:wrap;gap:14px 10px;justify-content:center">{grade}</div></div>''')
    # embaixo: o carrossel das partes da sonda, a escolhida no meio, maior, com a tinta dela embaixo
    tinta = {"patas": ESQUEMAS[5][2]}
    fila = ""
    for id_, ic, nome in PARTES:
        sel = id_ == "patas"
        cores = tinta.get(id_, ESQUEMAS[0][2])
        fila += (f'<div style="text-align:center;width:{110 if sel else 84}px;color:{"var(--lar)" if sel else "var(--fr)"}">'
                 f'{ico(ic, 40 if sel else 30, 1.4)}<div style="display:flex;justify-content:center;margin-top:6px">'
                 f'{ficha(cores, 22 if sel else 16, "rgba(244,241,234,.5)", 1)}</div>'
                 f'<div style="font-size:{14 if sel else 12}px;margin-top:3px">{nome}</div></div>')
    c.append(f'<div class="abs sombra" style="left:0;width:1100px;top:760px;display:flex;justify-content:center;gap:18px;align-items:flex-end">{fila}</div>')
    return pagina("".join(c), "so_patas_noite.png", "filter:brightness(.97)")


def caminho_b():
    """B. Na própria sonda: um ponto por parte; a escolhida abre o anel das tintas em volta do ponto."""
    with open(os.path.join(FOTOS, "pontos.json")) as f:
        pts = json.load(f)
    c = [vinheta()]
    s = [r2.svg_abre("abs sombra")]
    icone = {p[0]: p[1] for p in PARTES}
    for id_, (x, y) in pts.items():
        if id_ == "patas":
            continue
        s.append(f'<circle cx="{x}" cy="{y}" r="17" fill="rgba(20,16,12,.78)" stroke="rgba(244,241,234,.6)" stroke-width="1.6"/>')
        s.append(ico_svg(icone[id_], x, y, 18, "rgba(244,241,234,.8)", 1.6))
    # o anel das tintas em volta das patas, a escolhida em cima e maior; o nome dela ao lado
    px, py = pts["patas"]
    px += 30
    py += 40
    R = 92
    s.append(f'<circle cx="{px}" cy="{py}" r="{R}" fill="none" stroke="rgba(244,241,234,.25)" stroke-width="18"/>')
    n = len(ESQUEMAS)
    for k, (id_, nome, cores, trava) in enumerate(ESQUEMAS):
        a = -math.pi / 2 + (k - 5) * 2 * math.pi / n  # a noite (5) em cima
        x, y = px + R * math.cos(a), py + R * math.sin(a)
        sel = id_ == "noite"
        s.append(ficha_svg(x, y, 21 if sel else 15, cores, "var(--lar)" if sel else "rgba(244,241,234,.55)", 2.5 if sel else 1.2))
        if trava:
            s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="15" fill="rgba(10,8,6,.62)"/>')
            s.append(ico_svg("cadeado", x, y, 13, "rgba(244,241,234,.85)", 2.0))
    s.append(f'<circle cx="{px}" cy="{py}" r="24" fill="rgba(20,16,12,.85)" stroke="var(--lar)" stroke-width="2.2"/>')
    s.append(ico_svg("pernas", px, py, 24, "var(--lar)", 1.6))
    s.append(f'<text x="{px + R + 34}" y="{py - 8}" fill="var(--lar)" font-size="13" letter-spacing="3" font-weight="500">PATAS</text>')
    s.append(f'<text x="{px + R + 34}" y="{py + 22}" fill="var(--br)" font-size="26" font-weight="200" letter-spacing="2">noite</text>')
    s.append("</svg>")
    c.append("".join(s))
    return pagina("".join(c), "so_patas_noite.png", "filter:brightness(.97)")


def mini(fundo, tam):
    """A sonda inteira de uma foto, recortada num quadro."""
    url = "file://" + os.path.join(FOTOS, fundo)
    k = tam / 820.0
    return (f'<div style="width:{tam}px;height:{tam}px;background:url({url}) -{360 * k:.0f}px -{30 * k:.0f}px/'
            f'{W * k:.0f}px {H * k:.0f}px no-repeat;border-radius:10px"></div>')


def caminho_c():
    """C. Os esquemas: a sonda inteira numa tinta; os dos biomas se ganham estudando o marco deles."""
    c = [vinheta()]
    fila = ""
    for id_, nome, cores, trava in ESQUEMAS:
        sel = id_ == "deserto"
        tam = 118 if sel else 84
        borda = "2px solid var(--lar)" if sel else "1px solid rgba(244,241,234,.25)"
        tranca = (f'<div class="abs" style="inset:0;background:rgba(10,8,6,.62);border-radius:10px;display:flex;'
                  f'align-items:center;justify-content:center;color:var(--br)">{ico("cadeado", 22, 2)}</div>') if trava else ""
        fila += (f'<div style="text-align:center;color:{"var(--lar)" if sel else "var(--fr)"}">'
                 f'<div style="position:relative;border:{borda};border-radius:12px;background:rgba(14,12,10,.6)">'
                 f'{mini("inteira_" + id_ + ".png", tam)}{tranca}</div>'
                 f'<div style="font-size:{14 if sel else 12}px;margin-top:4px">{nome}</div></div>')
    c.append(f'<div class="abs sombra" style="left:0;width:1600px;top:{900 - 200}px;display:flex;justify-content:center;gap:14px;align-items:flex-end">{fila}</div>')
    # o card do esquema: as três tintas, de onde ele veio e o ajuste por parte (opcional)
    cores = ESQUEMAS[1][2]
    tintas = "".join(f'<div style="flex:1;height:54px;background:{x};border-radius:6px"></div>' for x in cores)
    partes = "".join(f'<span style="color:var(--fr)">{ico(ic, 26, 1.4)}</span>' for _, ic, _ in PARTES)
    c.append(f'''<div class="abs" style="left:1150px;top:150px;width:380px;background:rgba(14,12,10,.86);border:1.5px solid var(--lar);
        border-radius:14px;padding:18px;box-shadow:0 0 30px rgba(255,154,60,.22),0 20px 50px rgba(0,0,0,.6)">
      <div class="fino" style="font-size:12px;letter-spacing:.24em;color:var(--lar);font-weight:500">esquema</div>
      <div class="fino" style="font-size:30px;font-weight:300;letter-spacing:.05em;margin:4px 0 14px">deserto</div>
      <div style="display:flex;gap:8px">{tintas}</div>
      <div style="display:flex;align-items:center;gap:10px;margin-top:16px;font-size:15px;color:var(--fr)">
        <span style="color:var(--ouro)">{ico("terra", 22, 1.5)}</span>o marco do deserto estudado</div>
      <div style="display:flex;align-items:center;justify-content:space-between;margin-top:16px;padding-top:14px;
        border-top:1px solid rgba(244,241,234,.15)">{ico("pincel", 22, 1.5)}<div style="display:flex;gap:12px">{partes}</div></div></div>''')
    return pagina("".join(c), "inteira_deserto.png", "filter:brightness(.97)")


CAMINHOS = [
    ("a", "A. Mais uma parte da oficina", "o pincel entra na coluna do menu de hoje; o carrossel embaixo passa pelas partes "
     "da sonda; o card mostra a parte de perto, já na tinta, e as oito tintas (a escolhida acesa, as dos biomas ainda "
     "fechadas apagadas)", caminho_a),
    ("b", "B. Na própria sonda", "sem card nem coluna: um ponto em cada parte; a escolhida abre o anel das tintas em volta "
     "dela, e a sonda muda na hora a cada tinta do anel", caminho_b),
    ("c", "C. Os esquemas da missão", "a sonda inteira numa tinta; os esquemas dos biomas se ganham estudando o marco deles "
     "(a recompensa); o pincel no card leva ao ajuste por parte, como no A", caminho_c),
]


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for letra, _, _, f in CAMINHOS:
        base = os.path.join(SAIDA, letra)
        with open(base + ".html", "w") as arq:
            arq.write(f())
        foto(base + ".html", base + ".png")
        print("RASCUNHO", base + ".png")
    cab = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box}
      body{background:#111;color:#eee;font-family:'Avenir Next';padding:30px}h1{font-size:34px;font-weight:600}
      h2{font-size:22px;font-weight:600;margin:26px 0 4px}p{font-size:17px;color:#bbb;margin:2px 0 10px}img{display:block}</style></head><body>"""
    corpo = ('<h1>A pintura das partes da sonda</h1><p>as fotos de fundo são do jogo, com a sonda já pintada por parte '
             '(as patas na tinta da noite, a sonda inteira na do deserto)</p>')
    for letra, titulo, texto, _ in CAMINHOS:
        corpo += f'<h2>{titulo}</h2><p>{texto}</p><img src="{letra}.png" width="{W}" height="{H}">'
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), W + 60, 30 + 90 + 3 * (H + 96) + 20)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
