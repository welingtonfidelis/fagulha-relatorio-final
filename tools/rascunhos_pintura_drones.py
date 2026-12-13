#!/usr/bin/env python3
"""A folha 2D da pintura feita pelos drones (relatório §306): três caminhos, antes de fazer no jogo.

O pedido dele (2026-12-13): "pintar a sonda deveria ser uma ação que os drones vêm fazer, igual manutenção, pra dar
uma sensação mais realista. Eu cheguei a cogitar que pintar fosse possível apenas posicionado onde a sonda é
construída, mas não sei ainda se vale a pena."

Hoje a tinta escolhida na oficina (a parte "pintura" do `MenuOficina`, §269) vale na hora. As fotos de fundo são do
jogo (o bot `--foto-sonda --rascunho-pintura-drones`): a sonda pintada pela metade (o corpo e a torre já na tinta da noite, o
resto de fábrica) e os dois drones de manutenção em volta, no campo e no berço da base.

- A. Os drones de manutenção, onde a sonda estiver: a tinta entra no pedido, como o conserto; mesmas regras (a
  calma, a sonda parada, o drone guardado).
- B. Só no berço: no campo a oficina mostra a tinta, mas a pintura espera a sonda no berço da base.
- C. Os dois: no berço é na hora; no campo os drones vêm, mais devagar.

Saída em tools/capturas/rascunhos_pintura_drones/: a.png, b.png, c.png e folha.png.

    python3 tools/rascunhos_pintura_drones.py
"""
import json
import os

import rascunhos_hud as r1
import rascunhos_hud2 as r2
from rascunhos_hud import W, H, ico, foto

AQUI = os.path.dirname(os.path.abspath(__file__))
FOTOS = os.path.join(AQUI, "capturas", "pintura_drones")
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_pintura_drones")

r1.ICONES["pincel"] = ('<path d="M14.5 4.5l5 5-8 8-5-5z"/><path d="M6.5 12.5c-2 .3-3 1.8-3 3.6 0 1.4-.6 2.3-1.5 2.9 '
                       '3 .7 6.3-.2 7.5-3.5"/><path d="M16.5 2.5l5 5"/>')
r1.ICONES["torre"] = '<rect x="5" y="9" width="14" height="7" rx="1.5"/><path d="M8 9V6.5h8V9M19 12h3M12 16v4M8 20h8"/>'
r1.ICONES["relogio"] = '<circle cx="12" cy="12" r="8.5"/><path d="M12 7v5l3.5 2"/>'

NOITE = ["#2f343b", "#c43a30", "#16181b"]
FABRICA = ["#ddd7c8", "#dd7631", "#3e4146"]
# as partes na ordem da pintura: [id, ícone, quanto já foi]
PARTES = [("corpo", "casco", 1.0), ("torre", "torre", 1.0), ("armas", "metralhadora", 0.55), ("patas", "pernas", 0.4),
          ("drone", "drone", 0.0)]
CSS = r2.CSS_C + """
.ficha{width:46px;height:46px;border-radius:50%;overflow:hidden;position:relative;border:1.5px solid rgba(244,241,234,.5)}
.ficha i{position:absolute;left:0;right:0}
.card{background:rgba(14,12,10,.84);border:1.5px solid rgba(244,241,234,.22);border-radius:14px;padding:14px 18px;
  box-shadow:0 14px 40px rgba(0,0,0,.55)}
"""

with open(os.path.join(FOTOS, "pontos.json")) as _f:
    PONTOS = json.load(_f)


def pagina(corpo, fundo="", extra_fundo=""):
    bg = (f'<div class="fundo" style="background:url(file://{os.path.join(FOTOS, fundo)}) center/{W}px {H}px no-repeat">'
          f'</div>' if fundo else "")
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:{W}px;height:{H}px;overflow:hidden;background:#000}}
.tela{{position:absolute;inset:0;width:{W}px;height:{H}px;overflow:hidden}}
.fundo{{position:absolute;inset:0}}
.abs{{position:absolute}}
.ico{{display:inline-block;vertical-align:middle;flex:none}}
{CSS}
</style></head><body><div class="tela">{bg}{extra_fundo}{corpo}</div></body></html>"""


def ficha(cores, tam=46, borda="rgba(244,241,234,.5)", larg=1.5):
    c, l, g = cores
    return (f'<div class="ficha" style="width:{tam}px;height:{tam}px;border:{larg}px solid {borda}">'
            f'<i style="top:0;height:55%;background:{c}"></i><i style="top:55%;height:25%;background:{l}"></i>'
            f'<i style="top:80%;bottom:0;background:{g}"></i></div>')


def nevoa(d, a, dx=0, uid="n"):
    """O jato de tinta do drone `d` até o ponto `a` (na tela): um cone de névoa clara e as gotas."""
    x0, y0 = d[0] + dx, d[1]
    x1, y1 = a[0] + dx, a[1]
    vx, vy = x1 - x0, y1 - y0
    n = max(1.0, (vx * vx + vy * vy) ** 0.5)
    px, py = -vy / n, vx / n
    lar = 34.0
    s = [f'<defs><linearGradient id="{uid}" x1="{x0}" y1="{y0}" x2="{x1}" y2="{y1}" gradientUnits="userSpaceOnUse">'
         f'<stop offset="0" stop-color="#cfd6de" stop-opacity=".85"/><stop offset="1" stop-color="#9aa6b2" stop-opacity=".18"/>'
         f'</linearGradient></defs>',
         f'<path d="M{x0} {y0} L{x1 + px * lar:.1f} {y1 + py * lar:.1f} Q{x1 + vx / n * 18:.1f} {y1 + vy / n * 18:.1f} '
         f'{x1 - px * lar:.1f} {y1 - py * lar:.1f} Z" fill="url(#{uid})"/>']
    for k in range(14):
        t = 0.25 + 0.75 * ((k * 37) % 14) / 14.0
        o = ((k * 53) % 11 - 5) / 5.0
        gx, gy = x0 + vx * t + px * lar * t * o, y0 + vy * t + py * lar * t * o
        s.append(f'<circle cx="{gx:.1f}" cy="{gy:.1f}" r="{1.2 + (k % 3) * 0.6:.1f}" fill="#e8edf2" opacity=".7"/>')
    return "".join(s)


def anel_em(p, frac, dx=0, r=22):
    x, y = p[0] + dx, p[1]
    return (r2.anel(x, y, r, frac, "var(--cia)", 2.5, "rgba(244,241,234,.22)") if frac < 1.0 else
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="var(--cia)" stroke-width="2.5"/>')


def faixa_partes(x0, y0, tam=34):
    """A linha das partes: a tinta nova e o quanto cada parte já recebeu (o anel), as feitas com o check."""
    h = [f'<div class="abs sombra" style="left:{x0}px;top:{y0}px;display:flex;align-items:center;gap:18px">',
         f'<span style="color:var(--lar)">{ico("pincel", 30, 1.6)}</span>{ficha(NOITE, 40, "var(--lar)", 2)}',
         '<div style="width:1px;height:40px;background:rgba(244,241,234,.25);margin:0 4px"></div>']
    for _, ic, frac in PARTES:
        cor = "var(--cia)" if frac >= 1.0 else ("var(--br)" if frac > 0 else "var(--fr)")
        r = tam * 0.82
        aro = (f'<svg width="{2 * r + 6:.0f}" height="{2 * r + 6:.0f}" style="position:absolute;left:-{r - tam / 2 + 3:.0f}px;'
               f'top:-{r - tam / 2 + 3:.0f}px">' + (r2.anel(r + 3, r + 3, r, frac, "var(--cia)", 2.2, "rgba(244,241,234,.2)")
                                                    if 0 < frac < 1 else "") + '</svg>')
        marca = (f'<span class="abs" style="right:-10px;bottom:-8px;color:var(--cia)">{ico("check", 18, 2.4)}</span>'
                 if frac >= 1.0 else "")
        h.append(f'<div style="position:relative;color:{cor}">{aro}{ico(ic, tam, 1.5)}{marca}</div>')
    h.append('</div>')
    return "".join(h)


def noticia(icone, titulo, sub, cor="var(--cia)", x=0, w=W, y=118):
    return (f'<div class="abs sombra" style="left:{x}px;width:{w}px;top:{y}px;text-align:center">'
            f'<span style="color:{cor}">{ico(icone, 26, 1.7)}</span> '
            f'<span class="fino" style="font-size:20px;font-weight:400;color:{cor}">{titulo}</span>'
            f'<div style="font-size:16px;color:var(--fr);margin-top:4px">{sub}</div></div>')


def drones_pintando(pts, dx=0):
    s = [r2.svg_abre("abs")]
    s.append(nevoa(pts["drone0"], pts["alvo0"], dx, f"n0{dx}"))
    s.append(nevoa(pts["drone1"], pts["alvo1"], dx, f"n1{dx}"))
    s.append("</svg>")
    s.append(r2.svg_abre("abs sombra"))
    s.append(anel_em(pts["alvo0"], 0.4, dx))
    s.append(anel_em(pts["alvo1"], 0.55, dx))
    s.append("</svg>")
    return "".join(s)


def caminho_a():
    pts = PONTOS["campo"]
    c = [faixa_partes(560, 40), noticia("pincel", "pintando", "com a sonda parada, os drones de manutenção pintam · uns 20 s"),
         drones_pintando(pts)]
    # na oficina: a tinta escolhida vira um pedido, ao lado do conserto
    c.append(f'''<div class="abs card" style="left:1170px;top:600px;width:360px">
      <div class="fino" style="font-size:12px;letter-spacing:.24em;color:var(--lar)">o pedido aos drones</div>
      <div style="display:flex;align-items:center;gap:14px;margin-top:12px">
        <span style="color:var(--br)">{ico("conserto", 26, 1.5)}</span><span style="font-size:15px;color:var(--fr)">conserto</span>
        <span style="margin-left:auto;color:var(--cia)">{ico("check", 20, 2.2)}</span></div>
      <div style="display:flex;align-items:center;gap:14px;margin-top:10px">
        <span style="color:var(--lar)">{ico("pincel", 26, 1.5)}</span>{ficha(NOITE, 30, "var(--lar)", 2)}
        <span style="font-size:15px;color:var(--br)">noite</span>
        <span style="margin-left:auto;font-size:14px;color:var(--fr)">{ico("relogio", 18, 1.6)} 20 s</span></div></div>''')
    return pagina("".join(c), "campo_meio.png")


def caminho_b():
    pts = PONTOS["berco"]
    c = [faixa_partes(560, 40), noticia("base", "pintando no berço", "a sonda no berço, os drones da base pintam"),
         drones_pintando(pts)]
    # no campo: a tinta fica escolhida, esperando o berço
    c.append(f'''<div class="abs card" style="left:1150px;top:560px;width:380px">
      <div class="fino" style="font-size:12px;letter-spacing:.24em;color:var(--fr)">no campo</div>
      <div style="display:flex;align-items:center;gap:14px;margin-top:12px">
        <span style="color:var(--lar)">{ico("pincel", 26, 1.5)}</span>{ficha(NOITE, 34, "var(--lar)", 2)}
        <span style="font-size:16px;color:var(--br)">noite</span>
        <span style="margin-left:auto;color:var(--fr)">{ico("cadeado", 20, 1.6)}</span></div>
      <div style="display:flex;align-items:center;gap:12px;margin-top:14px;padding-top:12px;border-top:1px solid rgba(244,241,234,.15)">
        <span style="color:var(--cia)">{ico("base", 24, 1.6)}</span>
        <span style="font-size:15px;color:var(--fr)">espera a sonda no berço</span>
        <span class="num" style="margin-left:auto;font-size:18px;color:var(--cia)">320 m</span></div></div>''')
    return pagina("".join(c), "berco_meio.png")


def caminho_c():
    # as duas fotos lado a lado, cortadas na sonda (ela fica no x 737 das duas)
    corte = 337
    metade = W // 2
    fundos = (f'<div class="abs" style="left:0;top:0;width:{metade}px;height:{H}px;background:url(file://'
              f'{os.path.join(FOTOS, "campo_meio.png")}) -{corte}px 0/{W}px {H}px no-repeat"></div>'
              f'<div class="abs" style="left:{metade}px;top:0;width:{metade}px;height:{H}px;background:url(file://'
              f'{os.path.join(FOTOS, "berco_inteira.png")}) -{corte}px 0/{W}px {H}px no-repeat"></div>'
              f'<div class="abs" style="left:{metade - 1}px;top:0;width:2px;height:{H}px;background:rgba(244,241,234,.5)"></div>')
    c = [drones_pintando(PONTOS["campo"], -corte)]
    c.append(noticia("pincel", "no campo", "os drones de manutenção vêm · uns 40 s, só na calma", "var(--cia)", 0, metade, 60))
    c.append(noticia("base", "no berço", "na hora, sem esperar", "var(--cia)", metade, metade, 60))
    # no berço: a sonda já inteira na tinta nova (o check grande)
    bx = PONTOS["berco"]["corpo"][0] - corte + metade
    by = PONTOS["berco"]["corpo"][1]
    c.append(f'<div class="abs sombra" style="left:{bx - 30}px;top:{by - 250}px;color:var(--cia)">{ico("check", 60, 2.6)}</div>')
    c.append(f'<div class="abs sombra" style="left:{metade + 260}px;top:780px;display:flex;align-items:center;gap:12px">'
             f'{ficha(FABRICA, 34)}<span style="color:var(--fr)">→</span>{ficha(NOITE, 34, "var(--lar)", 2)}</div>')
    return pagina("".join(c), "", fundos)


CAMINHOS = [
    ("a", "A. Os drones de manutenção, onde a sonda estiver",
     "a tinta escolhida na oficina entra no pedido aos drones, junto com o conserto; eles vêm da base e, com a sonda "
     "parada, pintam parte por parte (cada parte muda de cor por onde o jato passa). Mesmas regras do conserto: só na "
     "calma e com o drone guardado; se a horda vem, eles voltam e terminam depois", caminho_a),
    ("b", "B. Só no berço",
     "no campo a oficina deixa escolher a tinta, mas ela espera: a pintura só acontece com a sonda no berço da base, "
     "onde ela é construída, pelos drones da base", caminho_b),
    ("c", "C. Os dois",
     "no berço a tinta vale na hora; no campo os drones de manutenção vêm, como no A, mas mais devagar",
     caminho_c),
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
      h2{font-size:22px;font-weight:600;margin:26px 0 4px}p{font-size:17px;color:#bbb;margin:2px 0 10px;max-width:1560px}
      img{display:block}</style></head><body>"""
    corpo = ('<h1>A pintura feita pelos drones</h1><p>as fotos de fundo são do jogo: a sonda pintada pela metade (o corpo e '
             'a torre já na tinta da noite, o resto de fábrica) e os dois drones de manutenção em volta; o jato e os '
             'anéis são desenho</p>')
    for letra, titulo, texto, _ in CAMINHOS:
        corpo += f'<h2>{titulo}</h2><p>{texto}</p><img src="{letra}.png" width="{W}" height="{H}">'
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), W + 60, 30 + 90 + 3 * (H + 122) + 20)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
