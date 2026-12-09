#!/usr/bin/env python3
"""Folha 2D do menu das melhorias (relatório §197): três jeitos de andar por ele, para ele escolher antes do jogo.

O retorno dele (2026-12-09):

> escolher as opçoes de upgrade no menu ficou bem confuso, usabilidade está baixa porque as vezes eu avanço um item e
> quando volto usando a seta oposta vai pra um item diferente. Ideias pra melhorar?

e, depois das três ideias da §196: "rascunha em 2d esses menus proposta".

Hoje (`MenuOficina`) as setas andam para o ponto mais perto na tela, entre os pontos em cima das peças da sonda; a
câmera gira com a escolha e os pontos mudam de lugar. A §196 já fez a seta oposta voltar pelo mesmo caminho. Os três
caminhos daqui trocam o andar pela tela por uma ordem fixa; todos guardam a câmera da oficina, os pontos nas peças,
o card da escolhida à direita (o de hoje), o conserto e a experiência em cima.

- 1. Por partes: uma coluna com as partes à esquerda (conserto, armas, corpo, drone, projetos), cima e baixo trocam;
  embaixo, a fila só das melhorias da parte, que esquerda e direita andam. Só os pontos da parte acendem na sonda.
- 2. Uma fila só: embaixo, todas as melhorias numa fila, como um carrossel, a escolhida no meio e maior; esquerda e
  direita andam, cima e baixo pulam para o começo da parte seguinte. Todos os pontos na sonda, como hoje.
- 3. Lista ao lado: uma coluna com os nomes, por parte, e o custo ou o estado de cada uma; cima e baixo andam. A sonda
  vai um pouco para a direita; o ponto da escolhida acende nela.

As telas são da partida inventada das outras folhas (`rascunhos_hud.MELHORIAS`, 280 de experiência), com o
lança-chamas escolhido.

    python3 tools/rascunhos_menu.py

Saída em tools/capturas/rascunhos_menu/: 1_partes.png, 2_fila.png, 3_lista.png e folha.png.
"""
import math
import os

from rascunhos_hud import MELHORIAS, XP, W, H, ico, ico_svg, estado_item, foto
from rascunhos_hud2 import CSS_C, CURTO, TELAS_DIR, ancoras, pagina, svg_abre
from rascunhos_hud3 import FICHA

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_menu")
ESCOLHIDA = "lanca_chamas"
PARTES = [("conserto", "conserto", "CONSERTO"), ("armas", "metralhadora", "ARMAS"), ("corpo", "sonda", "CORPO"),
          ("drone", "drone", "DRONE"), ("projetos", "terra", "PROJETOS DA TERRA")]
CONSERTO = ("conserto", "conserto", "Conserto", 0, "os drones da base soldam e repõem", "")
CX0, CY0 = 1150, 150  # o card

CSS = CSS_C + """
.cx{display:flex;align-items:center;justify-content:center}
.painel{background:rgba(14,12,10,.78);border-radius:12px}
"""


def itens_da(parte):
    if parte == "conserto":
        return [CONSERTO]
    return [m for m in MELHORIAS if m[0] == parte]


def todos():
    return [CONSERTO] + list(MELHORIAS)


def cor_estado(e):
    return {"pode": "var(--lar)", "a caminho": "var(--cia)", "instalada": "var(--br)"}.get(e, "rgba(244,241,234,.45)")


def marca_estado(m, tam=12):
    e = estado_item(m)
    if m[1] == "conserto":
        return f'<span style="color:var(--fr);font-size:13px">70%</span>'
    if e == "instalada":
        return ico("check", tam, 2.4)
    if e == "fechado":
        return ico("cadeado", tam, 2)
    if e == "a caminho":
        return f'<span style="color:var(--cia);font-size:13px">a caminho</span>'
    return f'<span class="num" style="font-size:14px;color:{cor_estado(e)}">{ico("faisca", 12, 2)} {m[3]}</span>'


def vinheta(meio="44%"):
    return f'<div class="abs" style="inset:0;background:radial-gradient(ellipse 36% 55% at {meio} 50%,transparent 45%,rgba(8,6,4,.72) 100%)"></div>'


def em_cima(x_xp=560):
    return (f'<div class="abs sombra" style="left:{x_xp - 60}px;width:120px;top:34px;text-align:center"><span style="color:var(--lar)">{ico("faisca", 24, 1.8)}</span>'
            f' <span class="num" style="font-size:30px;font-weight:300">{XP}</span></div>'
            f'<div class="abs sombra" style="left:48px;top:36px;display:flex;align-items:center;gap:12px">{ico("conserto", 26, 1.5)}'
            f'<div style="width:140px;height:3px;background:rgba(244,241,234,.25)"><div style="width:70%;height:3px;background:var(--br)"></div></div></div>')


def pontos(so_parte=None, move=None):
    """Os pontos em cima das peças (as do drone em leque), como hoje; com `so_parte`, só os dela acesos; `move` leva um
    ponto da foto para onde ele fica com a foto movida."""
    anc = ancoras()
    s = [svg_abre("abs sombra")]
    juntas = {}
    for m in MELHORIAS:
        if m[0] != "projetos":
            juntas.setdefault(tuple(anc[m[1]]), []).append(m)
    sel_xy = None
    for (ax, ay), ms in juntas.items():
        if move:
            ax, ay = move(ax, ay)
        for k, m in enumerate(ms):
            apaga = so_parte is not None and m[0] != so_parte
            a = 0.18 if apaga else 1.0
            e = estado_item(m)
            sel = m[1] == ESCOLHIDA
            x = ax + (0 if k == 0 else 46 * math.cos(math.radians(-30 + (k - 1) * 60)))
            y = ay + (0 if k == 0 else 46 * math.sin(math.radians(-30 + (k - 1) * 60)))
            if sel:
                sel_xy = (x, y)
            if k:
                s.append(f'<line x1="{ax}" y1="{ay}" x2="{x:.1f}" y2="{y:.1f}" stroke="rgba(244,241,234,{0.4 * a})"/>')
            s.append(f'<g opacity="{a}">')
            if e == "instalada" and not sel:
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="9" fill="rgba(20,16,12,.65)" stroke="rgba(244,241,234,.55)" stroke-width="1.2"/>')
                s.append(ico_svg("check", x, y, 11, "var(--br)", 2.6))
            else:
                cor = cor_estado(e)
                r = 22 if sel else 17
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="rgba(20,16,12,.78)" stroke="{cor}" stroke-width="{2.4 if sel else 1.6}"/>')
                s.append(ico_svg(m[1], x, y, 22 if sel else 18, cor, 1.6))
                if sel:
                    s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="32" fill="none" stroke="var(--lar)" stroke-width="1" stroke-dasharray="3 4"/>')
            s.append("</g>")
    sx, sy = sel_xy
    s.append(f'<path d="M{sx + 24:.0f} {sy:.0f} L{sx + 90:.0f} {sy:.0f} L{CX0 - 30} {CY0 + 150} H{CX0}" fill="none" stroke="var(--lar)" stroke-width="1.4"/>')
    s.append("</svg>")
    return "".join(s)


def card():
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    fi = FICHA[ESCOLHIDA]
    foto_url = "file://" + os.path.join(TELAS_DIR, fi["foto"])
    dados = "".join(
        f'<div style="display:flex;align-items:center;gap:12px;height:30px"><span style="flex:1;color:var(--fr);font-size:15px">{n}</span>'
        f'<div style="width:120px;height:3px;background:rgba(244,241,234,.2)"><div style="width:{f * 100:.0f}%;height:3px;background:var(--br)"></div></div>'
        f'<span class="num" style="width:92px;text-align:right;font-size:16px">{v}</span></div>' for n, v, f in fi["dados"])
    return f'''<div class="abs" style="left:{CX0}px;top:{CY0}px;width:410px;background:rgba(14,12,10,.88);border:1.5px solid var(--lar);
        border-radius:14px;overflow:hidden;box-shadow:0 0 30px rgba(255,154,60,.25),0 20px 50px rgba(0,0,0,.6)">
      <div style="height:230px;background:url({foto_url}) {fi["pos"]}/180% auto no-repeat;position:relative">
        <div class="abs" style="inset:0;background:linear-gradient(180deg,transparent 55%,rgba(14,12,10,.95))"></div>
        <div class="abs fino" style="left:18px;top:14px;font-size:12px;letter-spacing:.24em;color:var(--lar);font-weight:500">{fi["tipo"]}</div>
        <div class="abs" style="left:18px;bottom:10px;display:flex;align-items:center;gap:12px"><span style="color:var(--lar)">{ico(m[1], 34, 1.4)}</span>
          <span class="fino" style="font-size:28px;font-weight:300;letter-spacing:.05em">{m[2]}</span></div></div>
      <div style="padding:10px 18px 18px">
        <div style="font-size:16px;margin-bottom:12px">{CURTO[m[1]]}</div>{dados}
        <div style="display:flex;align-items:center;justify-content:space-between;margin-top:18px;padding-top:14px;border-top:1px solid rgba(244,241,234,.15)">
          <span class="num" style="font-size:26px;color:var(--lar)">{ico("faisca", 20, 1.8)} {m[3]}
            <span style="font-size:14px;color:var(--fr)">· fica {XP - m[3]}</span></span>
          <span style="background:var(--lar);color:#1a0f05;border-radius:20px;padding:8px 26px;font-size:17px;font-weight:600">pedir</span></div></div></div>'''


def bola(m, r, sel=False, a=1.0):
    """Um item da fila: o ícone no círculo, na cor do estado; a escolhida maior, com o anel tracejado."""
    e = estado_item(m)
    cor = "var(--lar)" if sel else cor_estado(e)
    d = 2 * r
    anel = (f'<div class="abs" style="inset:-9px;border:1px dashed var(--lar);border-radius:50%"></div>' if sel else "")
    return (f'<div style="position:relative;width:{d}px;height:{d}px;border-radius:50%;background:rgba(20,16,12,.8);'
            f'border:{2.4 if sel else 1.5}px solid {cor};color:{cor};opacity:{a}" class="cx">{ico(m[1], int(r * 1.05), 1.6)}{anel}</div>')


# ---------------------------------------------------------------- 1. por partes

def tela_partes():
    c = [vinheta(), pontos(so_parte="armas"), em_cima(), card()]
    # a coluna das partes
    col = ""
    for k, (pid, icone, nome) in enumerate(PARTES):
        sel = pid == "armas"
        cor = "var(--lar)" if sel else "var(--fr)"
        borda = "1.8px solid var(--lar)" if sel else "1px solid rgba(244,241,234,.18)"
        rot = f'<span class="fino" style="font-size:13px;color:var(--lar);margin-left:14px;font-weight:500">{nome}</span>' if sel else ""
        col += (f'<div style="display:flex;align-items:center;height:64px"><div class="cx" style="width:52px;height:52px;border-radius:10px;'
                f'background:rgba(14,12,10,.8);border:{borda};color:{cor}">{ico(icone, 26, 1.6)}</div>{rot}</div>')
    c.append(f'<div class="abs sombra" style="left:44px;top:250px">{col}</div>')
    # a fila da parte, embaixo
    fila = ""
    armas = itens_da("armas")
    for m in armas:
        sel = m[1] == ESCOLHIDA
        fila += (f'<div style="display:flex;flex-direction:column;align-items:center;gap:6px;width:62px">{bola(m, 25 if sel else 19, sel)}'
                 f'<div style="height:16px">{marca_estado(m, 11) if not sel else ""}</div></div>')
    n = len(armas)
    i = next(k for k, m in enumerate(armas) if m[1] == ESCOLHIDA)
    c.append(f'''<div class="abs sombra" style="left:150px;width:900px;top:770px;display:flex;flex-direction:column;align-items:center;gap:6px">
      <div style="display:flex;align-items:flex-end;gap:6px">{fila}</div>
      <div style="display:flex;gap:5px;margin-top:4px">{"".join(f'<i style="display:block;width:{18 if k == i else 6}px;height:3px;background:{"var(--lar)" if k == i else "rgba(244,241,234,.3)"}"></i>' for k in range(n))}</div></div>''')
    return pagina(CSS, "".join(c), "fundo_oficina.png", "filter:brightness(.95)")


# ---------------------------------------------------------------- 2. uma fila só

def tela_fila():
    c = [vinheta(), pontos(), em_cima(), card()]
    lista = todos()
    i = next(k for k, m in enumerate(lista) if m[1] == ESCOLHIDA)
    meio_x, y = 600, 800
    s = ""
    rotulos = ""
    passo = 0.0
    xs = {}
    # da escolhida para os lados: cada uma menor e mais apagada, até 6 de cada lado
    for lado in (-1, 1):
        x = meio_x
        for d in range(0, 7):
            k = i + lado * d
            if k < 0 or k >= len(lista) or (d == 0 and lado == 1):
                continue
            r = 27 - min(d, 5) * 2.6 if d else 27
            if d:
                x += lado * (r_ant + r + 12 + (14 if lista[k][0] != lista[k - lado][0] else 0))
            xs[k] = (x, r)
            r_ant = r
        r_ant = 27
    for k, (x, r) in xs.items():
        d = abs(k - i)
        a = max(0.25, 1.0 - d * 0.13)
        s += f'<div class="abs" style="left:{x - r:.0f}px;top:{y - r:.0f}px">{bola(lista[k], r, k == i, a)}</div>'
        if k and lista[k][0] != lista[k - 1][0]:
            rotulos += f'<div class="abs" style="left:{x - r - 15:.0f}px;top:{y - 22:.0f}px;width:1px;height:44px;background:rgba(244,241,234,{a * 0.35:.2f})"></div>'
    grupos = {}
    for k, (x, r) in xs.items():
        g = grupos.setdefault(lista[k][0], [1e9, -1e9, 0.0])
        g[0], g[1], g[2] = min(g[0], x), max(g[1], x), max(g[2], max(0.25, 1.0 - abs(k - i) * 0.13))
    for parte, (x0, x1, a) in grupos.items():
        if parte == "conserto":
            continue
        nome = dict((p[0], p[2]) for p in PARTES)[parte]
        rotulos += (f'<div class="abs fino" style="left:{(x0 + x1) / 2 - 100:.0f}px;width:200px;text-align:center;top:{y - 62:.0f}px;'
                    f'font-size:11px;letter-spacing:.22em;color:rgba(244,241,234,{a * 0.8:.2f})">{nome}</div>')
    c.append(f'<div class="abs sombra" style="inset:0">{rotulos}{s}</div>')
    c.append(f'<div class="abs sombra" style="left:{meio_x - 150}px;width:300px;top:{y + 38}px;text-align:center;font-size:15px">'
             f'{marca_estado(lista[i], 12)} <span style="color:var(--fr)">· {i + 1} de {len(lista)}</span></div>')
    return pagina(CSS, "".join(c), "fundo_oficina.png", "filter:brightness(.95)")


# ---------------------------------------------------------------- 3. lista ao lado

def tela_lista():
    # a foto vai 70 px para a direita e cresce 9% (sem deixar a borda preta), e os pontos com ela
    def move(x, y):
        return 800 + (x - 800) * 1.09 + 70, 450 + (y - 450) * 1.09
    c = [vinheta("50%"), pontos(move=move), em_cima(630), card()]
    linhas = ""
    parte = None
    for m in todos():
        if m[0] != parte and m[0] != "conserto":
            parte = m[0]
            nome = dict((p[0], p[2]) for p in PARTES)[parte]
            linhas += f'<div class="fino" style="font-size:11px;letter-spacing:.22em;color:var(--fr);margin:12px 0 4px 10px">{nome}</div>'
        sel = m[1] == ESCOLHIDA
        e = estado_item(m)
        cor = "var(--br)" if e in ("pode", "a caminho", "instalada") or m[1] == "conserto" else "rgba(244,241,234,.45)"
        fundo = "background:rgba(255,154,60,.16);border-left:3px solid var(--lar);" if sel else "border-left:3px solid transparent;"
        linhas += (f'<div style="display:flex;align-items:center;gap:10px;height:27px;padding:0 10px;{fundo}">'
                   f'<span style="color:{"var(--lar)" if sel else cor}">{ico(m[1], 18, 1.6)}</span>'
                   f'<span style="flex:1;font-size:14px;color:{"var(--br)" if sel else cor};white-space:nowrap">{m[2]}</span>'
                   f'{marca_estado(m, 11)}</div>')
    c.append(f'<div class="abs painel sombra" style="left:30px;top:96px;width:330px;padding:8px 0">{linhas}</div>')
    return pagina(CSS, "".join(c), "fundo_oficina.png", "filter:brightness(.95);transform:translateX(70px) scale(1.09)")


TELAS = [
    ("1_partes", "1. Por partes", tela_partes,
     "↑ ↓ trocam a parte (conserto, armas, corpo, drone, projetos) · ← → andam pelas melhorias dela, numa ordem fixa",
     "a câmera vai para a parte e só os pontos dela acendem na sonda; a fila embaixo é curta (3 a 8). Cada passo tem uma "
     "volta certa. É o que mais lembra os menus de console."),
    ("2_fila", "2. Uma fila só", tela_fila,
     "← → andam por todas, da primeira à última (21) · ↑ ↓ pulam para o começo da parte seguinte ou da anterior",
     "a escolhida no meio, maior, e as vizinhas apagando dos lados; todos os pontos na sonda, como hoje. Um eixo só para "
     "aprender, mas para chegar longe são mais toques."),
    ("3_lista", "3. Lista ao lado", tela_lista,
     "↑ ↓ andam pela lista · ← → pulam de parte",
     "os nomes e o custo de todas à vista, sem precisar ler os ícones; mais texto na tela (o HUD limpo pede pouco). A sonda "
     "fica entre a lista e o card."),
]


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for chave, _, f, _, _ in TELAS:
        base = os.path.join(SAIDA, chave)
        with open(base + ".html", "w") as arq:
            arq.write(f())
        foto(base + ".html", base + ".png")
        print("RASCUNHO", base + ".png")
    cab = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box}
      body{background:#111;color:#eee;font-family:'Avenir Next';padding:30px}h1{font-size:34px;font-weight:600}
      h2{font-size:24px;font-weight:600;margin:30px 0 6px}p{font-size:17px;color:#bbb;margin-top:4px;max-width:1560px}
      p.anda{color:#FF9A3C;font-size:18px}img{display:block;margin-top:10px}</style></head><body>"""
    corpo = ("<h1>O menu das melhorias: três jeitos de andar</h1><p>Os três guardam a câmera da oficina, os pontos nas peças "
             "e o card de hoje. Hoje as setas andam pelo ponto mais perto na tela, e a câmera girando muda os pontos de lugar. "
             "Aqui a ordem é fixa: a seta oposta sempre volta.</p>")
    for chave, nome, _, anda, texto in TELAS:
        corpo += f'<h2>{nome}</h2><p class="anda">{anda}</p><p>{texto}</p><img src="{chave}.png" width="{W}" height="{H}">'
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), W + 60, 30 + 110 + 3 * (H + 130) + 30)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
