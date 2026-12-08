#!/usr/bin/env python3
"""A 2ª rodada dos rascunhos 2D do HUD e dos menus (docs/VISUAL-HUD.md §6).

O retorno dele à 1ª rodada (`tools/rascunhos_hud.py`, §5): "queria um hud mais limpo, menos texto e mais visual. os
botoes de controles nao precisam ficar na tela" e "achei interessante a ideia de apontar na sonda onde cada peça entra".

As regras desta rodada:
- nenhum botão do controle na tela;
- nada de rótulo que um ícone ou um medidor resolve;
- o menu das melhorias aponta na sonda onde cada peça entra.

Os três caminhos:
- A. Chapas: placas grafite chanfradas nos cantos, segmentos e ícones.
- B. Anéis: o holograma da mente, com arcos e anéis.
- C. Mínimo: quase nada fixo na tela; o estado das armas na mira e o resto preso às coisas do mundo.

O fundo do menu é a sonda inteira com todas as peças (`godot --path . -- --foto-sonda --oficina --bioma=deserto`
grava `tools/capturas/telas/fundo_oficina.png` e `oficina.json`, onde cada peça cai na foto).

Saída em tools/capturas/rascunhos_hud/r2/: a_luta.png ... c_fim.png, caminho_a.png ... e folha.png.

    python3 tools/rascunhos_hud2.py
"""
import json
import math
import os

import rascunhos_hud as r1
from rascunhos_hud import (ESTUDO, ONDA, SONDA, DRONE, MARCAS, NA_HORDA, ARMAS, ORDENS, XP, MELHORIAS, ESCOLHIDA,
                           FIM, ICONES, W, H, CARDEAIS, ico, ico_svg, rel, arco, anel, estado_item, foto)

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_hud", "r2")
TELAS_DIR = os.path.join(AQUI, "capturas", "telas")

ICONES.update({
    "relogio": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.5 2.5"/>',
    "faisca": '<path d="M12 2.5l2.2 6.8 7.3.2-5.9 4.3 2.2 7-5.8-4.3-5.8 4.3 2.2-7-5.9-4.3 7.3-.2z"/>',
    "corpo_perdido": '<rect x="7" y="4.5" width="10" height="7" rx="1"/><path d="M9 11.5L4 20.5M15 11.5l5 9M12 11.5v9M3 3l18 18"/>',
    "onda": '<path d="M2 17c3-6 5-6 8 0s5 6 8 0 3-4 4-2"/><path d="M2 10c3-6 5-6 8 0s5 6 8 0"/>',
    "ninho": '<path d="M2.5 13c0 5 4.2 8 9.5 8s9.5-3 9.5-8z"/><path d="M4 16h16"/><circle cx="8.8" cy="10.2" r="2.3"/><circle cx="15" cy="10.2" r="2.3"/><circle cx="12" cy="6.4" r="2.1"/>',
})

# os textos curtos das melhorias, sem botão nenhum (o texto do jogo diz qual botão)
CURTO = {
    "metralhadora2": "a segunda metralhadora rotativa", "foguetes": "rajada de 12 foguetes da torre",
    "canhao": "tiro pesado onde está a mira", "morteiro": "seis tubos que caem onde você marca",
    "minas": "seis minas soltas embaixo da sonda", "lanca_chamas": "jato curto que queima quem chega",
    "aranha": "desce, anda até a mira e crava", "apoio": "dois drones que lutam no alto",
    "blindagem": "metade a mais de vida no corpo", "pernas": "anda a 4,6 m/s e vira mais rápido",
    "corrida": "corre a 7 m/s para a frente", "pulso": "anel de choque em volta do drone",
    "drone_forte": "metade a mais de vida no drone", "escaner_rapido": "o estudo leva um quarto a menos",
}

LUGAR_NA_TELA = (782, 250)  # o marcador do lugar na foto da luta (o jogo desenha no mundo)
DRONE_NA_TELA = (1043, 432)  # o drone escaneador na foto da luta, com o feixe no cristal


def ancoras():
    """Onde cada peça cai na foto da oficina (oficina.json) e para onde aponta cada melhoria."""
    with open(os.path.join(TELAS_DIR, "oficina.json")) as f:
        p = json.load(f)
    casco = ((p["torre"][0] + p["drone"][0]) / 2, (p["torre"][1] + p["drone"][1]) / 2 + 20)
    return {
        "metralhadora2": p["metralhadora2"], "foguetes": p["foguetes"], "canhao": p["canhao"], "morteiro": p["morteiro"],
        "minas": p["minas"], "lanca_chamas": p["lanca_chamas"], "aranha": p["aranha"], "apoio": p["apoio"],
        "blindagem": casco, "pernas": p["pata_md"], "corrida": p["pata_fd"],
        "pulso": p["drone"], "drone_forte": p["drone"], "escaner_rapido": p["drone"],
    }


def pagina(css, corpo, fundo, filtro=""):
    url = "file://" + os.path.join(TELAS_DIR, fundo)
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:{W}px;height:{H}px;overflow:hidden;background:#000}}
.tela{{position:absolute;inset:0;width:{W}px;height:{H}px;overflow:hidden}}
.fundo{{position:absolute;inset:-20px;background:url({url}) center/{W}px {H}px no-repeat;{filtro}}}
.abs{{position:absolute}}
.ico{{display:inline-block;vertical-align:middle;flex:none}}
{css}
</style></head><body><div class="tela"><div class="fundo"></div>{corpo}</div></body></html>"""


def svg_abre(cls="abs"):
    return f'<svg class="{cls}" width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="left:0;top:0" font-family="Avenir Next">'


def frac_arma(m):
    return m[1] / m[2] if m[0] == "pips" else m[1]


def colunas(anc, itens):
    """Reparte as melhorias (sem os projetos) em duas colunas pelo lado da âncora, na ordem da altura."""
    esq = sorted([m for m in itens if anc[m[1]][0] < 760], key=lambda m: anc[m[1]][1])
    dir_ = sorted([m for m in itens if anc[m[1]][0] >= 760], key=lambda m: anc[m[1]][1])
    return esq, dir_


def cor_estado(e, parte, base, fraco, ouro):
    if e == "instalada":
        return fraco
    if e == "fechado":
        return "rgba(255,255,255,.25)"
    if parte == "projetos" and e in ("pode", "falta"):
        return ouro
    return base


# ===============================================================================================================
# A. Chapas
# ===============================================================================================================

CSS_A = """
:root{--g:rgba(14,16,18,.80);--g2:rgba(14,16,18,.92);--br:#E9EDF0;--fr:rgba(233,237,240,.5);--lar:#F28C28;
--cia:#4CD4FF;--ver:#FF4B3E;--ouro:#E3BF63;--linha:rgba(233,237,240,.16)}
body{font-family:"Avenir Next Condensed";color:var(--br)}
.ch{clip-path:polygon(10px 0,100% 0,100% calc(100% - 10px),calc(100% - 10px) 100%,0 100%,0 10px);background:var(--g)}
.ch2{clip-path:polygon(7px 0,100% 0,100% calc(100% - 7px),calc(100% - 7px) 100%,0 100%,0 7px)}
.num{font-family:"DIN Alternate";font-weight:bold;font-variant-numeric:tabular-nums}
.tit{font-family:"DIN Condensed";font-weight:bold;letter-spacing:.1em;text-transform:uppercase}
.seg{display:flex;gap:2px}.seg span{flex:1}
"""


def segs_a(frac, n, cor, alto, vazio="rgba(255,255,255,.12)", perigo=0.0):
    r = []
    for i in range(n):
        f = (i + 0.5) / n
        c = cor if f < frac - perigo else ("var(--ver)" if f < frac else vazio)
        r.append(f'<span style="height:{alto}px;background:{c}"></span>')
    return f'<div class="seg">{"".join(r)}</div>'


def luta_a():
    c = []
    # a bússola: a régua, o N, os ícones e a horda em vermelho; sem número
    x0, w, y0 = 540, 520, 16
    px, meio = w / 180.0, x0 + w / 2
    c.append(f'<div class="abs ch" style="left:{x0}px;top:{y0}px;width:{w}px;height:40px"></div>')
    for g in range(-90, 91, 5):
        x = meio + g * px
        alto = 9 if g % 15 == 0 else 4
        c.append(f'<div class="abs" style="left:{x:.0f}px;top:{y0 + 30 - alto}px;width:1px;height:{alto}px;background:rgba(233,237,240,.4)"></div>')
    r = rel(0)
    c.append(f'<div class="abs tit" style="left:{meio + r * px - 10:.0f}px;width:20px;text-align:center;top:{y0 + 7}px;font-size:15px;color:var(--lar)">N</div>')
    for m in MARCAS:
        r = rel(m["rumo"])
        x = meio + max(-86, min(86, r)) * px
        if m["tipo"] == "onda":
            lw = m["larg"] * px
            c.append(f'<div class="abs" style="left:{x - lw / 2:.0f}px;top:{y0 + 32}px;width:{lw:.0f}px;height:6px;background:var(--ver)"></div>')
        elif abs(r) > 88:
            c.append(f'<div class="abs" style="left:{x0 - 30 if r < 0 else x0 + w + 8}px;top:{y0 + 10}px;color:var(--fr)">{ico(m["tipo"], 20, 1.8)}</div>')
        else:
            cor = "var(--cia)" if m["tipo"] == "lugar" else "var(--fr)"
            c.append(f'<div class="abs" style="left:{x - 9:.0f}px;top:{y0 + 3}px;color:{cor}">{ico(m["tipo"], 18, 2)}</div>')
    c.append(f'<div class="abs" style="left:{meio - 5}px;top:{y0 + 41}px;border-left:5px solid transparent;border-right:5px solid transparent;border-bottom:7px solid var(--br)"></div>')
    # o estudo e as ondas, embaixo da bússola
    pips = "".join(f'<span style="width:14px;height:6px;background:{"var(--ver)" if i < ONDA["n"] else "rgba(255,255,255,.15)"}"></span>' for i in range(ONDA["de"]))
    c.append(f'''<div class="abs ch2" style="left:640px;top:68px;width:320px;height:40px;background:var(--g);display:flex;align-items:center;gap:10px;padding:0 12px">
      <span style="color:var(--cia)">{ico("lugar", 20, 1.8)}</span><div style="flex:1">{segs_a(ESTUDO["frac"], 20, "var(--cia)", 8)}</div>
      <div style="display:flex;gap:3px">{pips}</div></div>''')
    # o drone, em cima à direita
    c.append(f'''<div class="abs ch" style="left:1316px;top:16px;width:260px;height:40px;display:flex;align-items:center;gap:10px;padding:0 14px">
      <span style="color:var(--cia)">{ico("drone", 22, 1.7)}</span><div style="flex:1">{segs_a(DRONE["vida"], 12, "var(--cia)", 10)}</div></div>''')
    # as espécies da horda: ícones, as não lidas tracejadas
    esp = "".join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:2px;color:{"var(--br)" if n else "var(--fr)"}">'
                  f'{ico("inseto" if n else "desconhecido", 24, 1.6)}<span class="num" style="font-size:12px">{q}</span></div>' for n, q in NA_HORDA)
    c.append(f'<div class="abs ch2" style="left:1376px;top:64px;width:200px;height:54px;background:var(--g);display:flex;justify-content:space-around;align-items:center;border-left:3px solid var(--ver)">{esp}</div>')
    # a sonda: a vida em segmentos e as armas em quadros de ícone com medidor
    c.append(f'''<div class="abs ch" style="left:24px;top:770px;width:452px;height:34px;display:flex;align-items:center;gap:10px;padding:0 12px">
      <span>{ico("sonda", 20, 1.7)}</span><div style="flex:1">{segs_a(SONDA["vida"] / SONDA["max"], 30, "var(--br)", 12, perigo=0.04)}</div></div>''')
    for i, (icone, nome, b, m, nota) in enumerate(ARMAS):
        f = frac_arma(m)
        if m[0] == "pips":
            med = segs_a(f, m[2], "var(--br)", 5)
        elif m[0] == "calor":
            med = f'<div style="height:5px;background:rgba(255,255,255,.12)"><div style="width:{f * 100:.0f}%;height:5px;background:linear-gradient(90deg,#E9EDF0,#F28C28 60%,#FF4B3E)"></div></div>'
        else:
            med = f'<div style="height:5px;background:rgba(255,255,255,.12)"><div style="width:{f * 100:.0f}%;height:5px;background:{"var(--br)" if f >= 1 or m[0] != "carga" else "var(--fr)"}"></div></div>'
        ic = "metralhadora2" if icone == "metralhadora" else icone
        c.append(f'''<div class="abs ch2" style="left:{24 + i * 76}px;top:812px;width:70px;height:64px;background:var(--g);padding:8px 9px 0">
          <div style="text-align:center;height:34px">{ico(ic, 30, 1.6)}</div>{med}</div>''')
    # as ordens: uma cruz de quatro ícones, embaixo à direita
    cx, cy = 1490, 790
    pos = {"cima": (0, -64), "baixo": (0, 64), "esq": (-64, 0), "dir": (64, 0)}
    for b, icone, nome, estado, f, aceso in ORDENS:
        dx, dy = pos[b]
        borda = "box-shadow:inset 0 0 0 2px var(--cia);" if aceso else ""
        c.append(f'''<div class="abs ch2" style="left:{cx + dx - 28}px;top:{cy + dy - 28}px;width:56px;height:56px;background:var(--g);{borda}
            display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;color:{"var(--cia)" if aceso else "var(--br)"}">
          {ico(icone, 26, 1.6)}<div style="width:36px;height:3px;background:rgba(255,255,255,.12)"><div style="width:{f * 100:.0f}%;height:3px;background:currentColor"></div></div></div>''')
    # a mira, a onda que chega (uma seta vermelha na direção dela) e o lado da mordida
    c.append('<svg class="abs" style="left:770px;top:420px" width="60" height="60" viewBox="0 0 60 60" fill="none" stroke="#E9EDF0" stroke-width="1.6">'
             '<circle cx="30" cy="30" r="8"/><path d="M30 14v7M30 39v7M14 30h7M39 30h7"/></svg>')
    a = math.radians(-90 + rel(52))
    sx, sy = 800 + 150 * math.cos(a), 450 + 150 * math.sin(a)
    c.append(f'<svg class="abs" style="left:{sx - 16:.0f}px;top:{sy - 16:.0f}px;transform:rotate({math.degrees(a) + 90:.0f}deg)" width="32" height="32" viewBox="0 0 32 32">'
             '<path d="M6 22 L16 8 L26 22" fill="none" stroke="#FF4B3E" stroke-width="4"/></svg>')
    c.append('<div class="abs" style="left:0;top:300px;width:14px;height:300px;background:linear-gradient(90deg,rgba(255,75,62,.75),transparent)"></div>')
    return pagina(CSS_A, "".join(c), "fundo_luta.png")


def menu_a():
    anc = ancoras()
    c = ['<div class="abs" style="inset:0;background:radial-gradient(ellipse 34% 52% at 50% 50%,transparent 40%,rgba(6,7,8,.78) 100%)"></div>']
    itens = [m for m in MELHORIAS if m[0] != "projetos"]
    esq, dir_ = colunas(anc, itens)
    linhas = [f'<svg class="abs" width="{W}" height="{H}" style="left:0;top:0">']
    caixas = []

    def tile(m, x, y, lado):
        e = estado_item(m)
        sel = m[1] == ESCOLHIDA
        cor = cor_estado(e, m[0], "var(--br)", "var(--fr)", "var(--ouro)")
        base = {"instalada": ico("check", 14, 2.4), "a caminho": '<span style="color:var(--cia)">···</span>',
                "pode": f'<span class="num" style="color:var(--lar)">{m[3]}</span>',
                "falta": f'<span class="num" style="color:var(--fr)">{m[3]}</span>', "fechado": ico("cadeado", 13, 2)}[e]
        fundo = "background:rgba(242,140,40,.22);box-shadow:inset 0 0 0 2px var(--lar);" if sel else "background:var(--g);"
        caixas.append(f'''<div class="abs ch2" style="left:{x - 32}px;top:{y - 32}px;width:64px;height:64px;{fundo}display:flex;flex-direction:column;
            align-items:center;justify-content:center;gap:2px;color:{cor}">{ico(m[1], 30, 1.5)}<span style="font-size:13px;height:16px">{base}</span></div>''')
        if m[0] == "projetos":
            return
        ax, ay = anc[m[1]]
        cor_l = "#F28C28" if sel else ("rgba(233,237,240,.22)" if e == "instalada" else "rgba(233,237,240,.5)")
        meio_x = x + 32 * lado + 30 * lado
        linhas.append(f'<path d="M{x + 32 * lado} {y} H{meio_x} L{ax} {ay}" fill="none" stroke="{cor_l}" stroke-width="{2 if sel else 1.2}"/>'
                      f'<circle cx="{ax}" cy="{ay}" r="{5 if sel else 3}" fill="{cor_l}"/>')
        if sel:
            linhas.append(f'<circle cx="{ax}" cy="{ay}" r="16" fill="none" stroke="#F28C28" stroke-width="1.2" stroke-dasharray="4 3"/>')

    for i, m in enumerate(esq):
        tile(m, 150, 200 + i * 86, 1)
    for i, m in enumerate(dir_):
        tile(m, 1450, 150 + i * 82, -1)
    # os projetos da Terra numa fileira embaixo, sem linha (não são peças da sonda)
    proj = [m for m in MELHORIAS if m[0] == "projetos"]
    c.append(f'<div class="abs" style="left:68px;top:776px;color:var(--ouro)">{ico("terra", 22, 1.6)}</div>')
    for i, m in enumerate(proj):
        tile(m, 150 + i * 72, 840, 1)
    linhas.append("</svg>")
    c.append("".join(linhas))
    c.extend(caixas)
    # a experiência e o conserto
    c.append(f'''<div class="abs ch" style="left:700px;top:22px;width:200px;height:56px;display:flex;align-items:center;justify-content:center;gap:10px">
      <span style="color:var(--lar)">{ico("faisca", 26, 1.7)}</span><span class="num" style="font-size:34px">{XP}</span></div>''')
    c.append(f'''<div class="abs ch" style="left:40px;top:22px;width:240px;height:64px;display:flex;align-items:center;gap:12px;padding:0 14px;box-shadow:inset 3px 0 0 var(--lar)">
      {ico("conserto", 30, 1.6)}<div style="flex:1">{segs_a(0.7, 14, "var(--br)", 8)}<div style="display:flex;gap:6px;margin-top:6px;color:var(--fr)">
      {ico("foguetes", 16, 1.6)}<span class="num" style="font-size:13px">−4</span>{ico("minas", 16, 1.6)}<span class="num" style="font-size:13px">−6</span></div></div></div>''')
    # a escolhida, perto dela
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    c.append(f'''<div class="abs ch" style="left:1090px;top:744px;width:300px;height:142px;background:var(--g2);padding:14px 16px;box-shadow:inset 3px 0 0 var(--lar)">
      <div style="display:flex;align-items:center;gap:12px"><span style="color:var(--lar)">{ico(m[1], 40, 1.4)}</span>
        <div class="tit" style="font-size:24px">{m[2]}</div></div>
      <div style="font-size:16px;color:var(--fr);margin:8px 0 12px">{CURTO[m[1]]}</div>
      <div style="display:flex;align-items:center;justify-content:space-between">
        <span class="num" style="font-size:22px;color:var(--lar)">{ico("faisca", 18, 1.8)} {m[3]}</span>
        <span class="ch2 tit" style="background:var(--lar);color:#15100a;padding:7px 18px 5px;font-size:17px">pedir</span></div></div>''')
    return pagina(CSS_A, "".join(c), "fundo_oficina.png", "filter:brightness(.92)")


def numeros_fim():
    return [("relogio", "52:10"), ("lugar", str(FIM["estudos"])), ("faisca", FIM["xp"]), ("inseto", FIM["insetos"]),
            ("corpo_perdido", str(FIM["corpos"]))]


def fim_a(vitoria=True):
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    c = ['<div class="abs" style="inset:0;background:rgba(6,7,8,.6)"></div>']
    x0, w = 260, 1080
    c.append(f'<div class="abs ch" style="left:{x0}px;top:110px;width:{w}px;height:660px;background:var(--g2)"></div>')
    c.append(f'''<div class="abs" style="left:{x0 + 40}px;top:150px;width:{w - 80}px;display:flex;justify-content:space-between;align-items:flex-end">
      <div class="tit" style="font-size:72px;color:{cor};line-height:.9">Planeta estudado</div>
      <div style="text-align:right"><div class="tit" style="font-size:28px">{FIM["planeta"]}</div><div style="color:var(--fr);font-size:16px">{FIM["bioma"]}</div></div></div>''')
    tw = (w - 80 - 4 * 14) / 5
    for i, (icone, v) in enumerate(numeros_fim()):
        c.append(f'''<div class="abs ch2" style="left:{x0 + 40 + i * (tw + 14):.0f}px;top:270px;width:{tw:.0f}px;height:110px;background:rgba(255,255,255,.05);
            display:flex;flex-direction:column;align-items:center;justify-content:center;gap:8px;color:{"var(--ver)" if icone == "corpo_perdido" else "var(--br)"}">
          {ico(icone, 30, 1.6)}<span class="num" style="font-size:36px">{v}</span></div>''')
    # a partida minuto a minuto: os estudos (a altura é o nível) e os corpos perdidos
    lx, ly, lw = x0 + 40, 470, w - 80
    c.append(f'<div class="abs" style="left:{lx}px;top:{ly}px;width:{lw}px;height:1px;background:var(--fr)"></div>')
    for mn, nv in FIM["linha"]:
        x = lx + mn / 54 * lw
        alto = 14 + nv * 12
        c.append(f'<div class="abs" style="left:{x - 7:.0f}px;top:{ly - alto}px;width:14px;height:{alto}px;background:var(--cia)"></div>')
    for mn in FIM["perdas"]:
        x = lx + mn / 54 * lw
        c.append(f'<div class="abs" style="left:{x - 10:.0f}px;top:{ly - 26}px;color:var(--ver)">{ico("corpo_perdido", 20, 1.8)}</div>')
    # o que foi à Terra: as figuras com o nome embaixo
    figs = [("inseto", e) for e in FIM["especies"]] + [("tripe", "Tripé firme"), ("casco", "Casco antigo")]
    fw = lw / len(figs)
    c.append(f'<div class="abs" style="left:{lx}px;top:520px;color:var(--ouro)">{ico("terra", 24, 1.6)}</div>')
    for i, (icone, nome) in enumerate(figs):
        c.append(f'''<div class="abs" style="left:{lx + 40 + i * (fw - 8):.0f}px;top:520px;width:{fw - 20:.0f}px;text-align:center;color:var(--ouro)">
          {ico(icone, 44, 1.3)}<div style="font-size:15px;color:var(--br);margin-top:6px">{nome}</div></div>''')
    c.append(f'''<div class="abs" style="left:{lx}px;top:676px;width:{lw}px;display:flex;justify-content:flex-end;gap:14px">
      <div class="ch2 tit" style="height:52px;padding:16px 26px 0;background:rgba(255,255,255,.08);font-size:18px">ficar</div>
      <div class="ch2 tit" style="height:52px;padding:16px 26px 0;background:var(--lar);color:#15100a;font-size:18px">próximo planeta</div></div>''')
    return pagina(CSS_A, "".join(c), "fundo_calma.png", "filter:blur(5px) brightness(.7)")


# ===============================================================================================================
# B. Anéis
# ===============================================================================================================

CSS_B = r1.CSS_C


def txt(x, y, t, tam=14, cor="var(--br)", anc="start", peso=400, extra=""):
    return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{tam}" fill="{cor}" text-anchor="{anc}" font-weight="{peso}" {extra}>{t}</text>'


def luta_b():
    s = [svg_abre("abs brilho")]
    # a bússola em arco: as marcas, o N, os ícones e a horda
    cx, cy, R, k = 800, 1700, 1640, 0.13
    s.append(f'<path d="{arco(cx, cy, R, -90 - 90 * k, -90 + 90 * k)}" fill="none" stroke="var(--cia2)" stroke-width="1.2"/>')
    for g in range(-90, 91, 5):
        a = math.radians(-90 + g * k)
        alto = 11 if g % 15 == 0 else 5
        s.append(f'<line x1="{cx + R * math.cos(a):.1f}" y1="{cy + R * math.sin(a):.1f}" x2="{cx + (R + alto) * math.cos(a):.1f}" y2="{cy + (R + alto) * math.sin(a):.1f}" stroke="var(--cia2)"/>')
    a = math.radians(-90 + rel(0) * k)
    s.append(txt(cx + (R + 22) * math.cos(a), cy + (R + 22) * math.sin(a) + 5, "N", 15, "var(--lar)", "middle", 400))
    for m in MARCAS:
        r = rel(m["rumo"])
        if abs(r) > 88:
            continue
        a = math.radians(-90 + r * k)
        x, y = cx + (R - 14) * math.cos(a), cy + (R - 14) * math.sin(a)
        if m["tipo"] == "onda":
            s.append(f'<path d="{arco(cx, cy, R - 8, -90 + (r - m["larg"] / 2) * k, -90 + (r + m["larg"] / 2) * k)}" fill="none" stroke="var(--ver)" stroke-width="5" stroke-linecap="round"/>')
        else:
            s.append(ico_svg(m["tipo"], x, y + 2, 16, "var(--cia)" if m["tipo"] == "lugar" else "var(--cia2)"))
    # o estudo: o anel em volta do lugar, e as ondas em quatro pontos embaixo dele
    lx, ly = LUGAR_NA_TELA
    s.append(anel(lx, ly, 38, ESTUDO["frac"], "var(--cia)", 3))
    for i in range(ONDA["de"]):
        s.append(f'<circle cx="{lx - 21 + i * 14}" cy="{ly + 52}" r="4" fill="{"var(--ver)" if i < ONDA["n"] else "rgba(98,228,255,.2)"}"/>')
    # o drone: o anel em volta dele, no mundo, e o anel fixo em cima à direita
    dx, dy = DRONE_NA_TELA
    s.append(anel(dx, dy, 22, DRONE["vida"], "var(--cia)", 2.5))
    s.append(anel(1520, 80, 40, DRONE["vida"], "var(--cia)", 4))
    s.append(ico_svg("drone", 1520, 80, 34, "var(--cia)"))
    # as espécies: os ícones embaixo do drone
    for i, (n, q) in enumerate(NA_HORDA):
        x = 1442 + i * 38
        s.append(ico_svg("inseto" if n else "desconhecido", x, 152, 22, "var(--br)" if n else "var(--cia2)"))
        s.append(txt(x, 178, str(q), 11, "var(--cia)", "middle"))
    # a horda: arcos vermelhos em volta da mira
    for m in MARCAS:
        if m["tipo"] == "onda":
            r = rel(m["rumo"])
            s.append(f'<path d="{arco(800, 450, 300, -90 + r - m["larg"], -90 + r + m["larg"])}" fill="none" stroke="var(--ver)" stroke-width="{2 + m["n"] / 12:.1f}" opacity=".85"/>')
    s.append('<circle cx="800" cy="450" r="10" fill="none" stroke="var(--br)" stroke-width="1.2"/><circle cx="800" cy="450" r="1.6" fill="var(--br)"/>')
    # a sonda: o arco da vida e as armas em nós com o anel do que resta
    ox, oy = 26, 884
    vida = SONDA["vida"] / SONDA["max"]
    s.append(f'<path d="{arco(ox, oy, 290, -86, -4)}" fill="none" stroke="rgba(98,228,255,.16)" stroke-width="10"/>')
    s.append(f'<path d="{arco(ox, oy, 290, -86, -86 + 82 * vida)}" fill="none" stroke="var(--br)" stroke-width="10"/>')
    s.append(f'<path d="{arco(ox, oy, 290, -86 + 82 * vida, -86 + 82 * (vida + 0.05))}" fill="none" stroke="var(--ver)" stroke-width="10"/>')
    for i, (icone, nome, b, m, nota) in enumerate(ARMAS):
        a = math.radians(-80 + i * 14.5)
        x, y = ox + 215 * math.cos(a), oy + 215 * math.sin(a)
        s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="25" fill="rgba(4,20,26,.55)"/>')
        s.append(anel(round(x, 1), round(y, 1), 25, frac_arma(m), "var(--lar)" if m[0] == "calor" else "var(--cia)", 3))
        s.append(ico_svg("metralhadora2" if icone == "metralhadora" else icone, x, y, 24, "var(--br)"))
    # as ordens: quatro nós em losango, sem nome
    ox2, oy2 = 1460, 760
    pos = {"cima": (0, -70), "baixo": (0, 70), "esq": (-70, 0), "dir": (70, 0)}
    s.append(f'<path d="M{ox2} {oy2 - 44} L{ox2 + 44} {oy2} L{ox2} {oy2 + 44} L{ox2 - 44} {oy2} Z" fill="none" stroke="var(--cia3)"/>')
    for b, icone, nome, estado, f, aceso in ORDENS:
        x, y = ox2 + pos[b][0], oy2 + pos[b][1]
        s.append(f'<circle cx="{x}" cy="{y}" r="28" fill="rgba(4,20,26,.55)"/>')
        s.append(anel(x, y, 28, f, "var(--cia)" if aceso else "var(--br)", 3 if aceso else 1.5))
        s.append(ico_svg(icone, x, y, 26, "var(--cia)" if aceso else "var(--br)"))
    s.append("</svg>")
    s.append('<div class="abs brv" style="left:0;top:250px;width:60px;height:400px;background:radial-gradient(ellipse at 0% 50%,rgba(255,82,72,.55),transparent 70%)"></div>')
    return pagina(CSS_B, "".join(s), "fundo_luta.png")


def menu_b():
    anc = ancoras()
    c = ['<div class="abs" style="inset:0;background:radial-gradient(ellipse 34% 52% at 50% 50%,transparent 40%,rgba(2,10,14,.8) 100%)"></div>',
         '<div class="scan"></div>']
    itens = [m for m in MELHORIAS if m[0] != "projetos"]
    esq, dir_ = colunas(anc, itens)
    s = [svg_abre("abs brilho")]

    def no(m, x, y, lado):
        e = estado_item(m)
        sel = m[1] == ESCOLHIDA
        cor = cor_estado(e, m[0], "var(--br)", "var(--cia2)", "var(--ouro)")
        anel_cor = "var(--lar)" if sel else ("var(--cia2)" if e != "fechado" else "rgba(98,228,255,.2)")
        if m[0] != "projetos":
            ax, ay = anc[m[1]]
            lc = "var(--lar)" if sel else ("rgba(98,228,255,.25)" if e == "instalada" else "rgba(98,228,255,.55)")
            mx = x + lado * 120
            s.append(f'<path d="M{x + 30 * lado} {y} C{mx} {y} {ax - lado * 60} {ay} {ax} {ay}" fill="none" stroke="{lc}" stroke-width="{1.8 if sel else 1}"/>')
            s.append(f'<circle cx="{ax}" cy="{ay}" r="{5 if sel else 3}" fill="{lc}"/>')
            if sel:
                s.append(f'<circle cx="{ax}" cy="{ay}" r="18" fill="none" stroke="var(--lar)" stroke-width="1.2" stroke-dasharray="3 3"/>')
        s.append(f'<circle cx="{x}" cy="{y}" r="30" fill="{"rgba(255,154,60,.16)" if sel else "rgba(4,20,26,.6)"}" stroke="{anel_cor}" stroke-width="{2 if sel else 1.2}"/>')
        s.append(ico_svg(m[1], x, y - 3, 28, cor))
        if e == "instalada":
            s.append(ico_svg("check", x + 22, y + 22, 14, "var(--cia)", 2.4))
        elif e in ("pode", "falta"):
            s.append(txt(x, y + 46, str(m[3]), 13, "var(--lar)" if e == "pode" else "var(--cia2)", "middle", 600))
        elif e == "a caminho":
            s.append(f'<circle cx="{x}" cy="{y}" r="34" fill="none" stroke="var(--cia)" stroke-width="1.5" stroke-dasharray="2 5"/>')
        elif e == "fechado":
            s.append(ico_svg("cadeado", x + 22, y + 22, 13, "rgba(98,228,255,.35)", 2))

    for i, m in enumerate(esq):
        no(m, 160, 200 + i * 90, 1)
    for i, m in enumerate(dir_):
        no(m, 1440, 140 + i * 84, -1)
    proj = [m for m in MELHORIAS if m[0] == "projetos"]
    s.append(ico_svg("terra", 70, 840, 24, "var(--ouro)"))
    for i, m in enumerate(proj):
        no(m, 140 + i * 80, 836, 1)
    # a experiência e o conserto: dois anéis no alto
    s.append(ico_svg("faisca", 760, 62, 26, "var(--lar)"))
    s.append(txt(782, 72, str(XP), 30, "var(--br)", "start", 300))
    s.append(anel(120, 70, 38, 0.7, "var(--br)", 4))
    s.append(ico_svg("conserto", 120, 70, 30, "var(--cia)"))
    s.append(ico_svg("foguetes", 186, 58, 18, "var(--cia2)") + txt(200, 64, "−4", 12, "var(--cia2)"))
    s.append(ico_svg("minas", 186, 86, 18, "var(--cia2)") + txt(200, 92, "−6", 12, "var(--cia2)"))
    s.append("</svg>")
    c.append("".join(s))
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    c.append(f'''<div class="abs vidro brilho" style="left:1070px;top:744px;width:290px;height:142px;padding:14px 18px;border-color:rgba(255,154,60,.7)">
      <div style="display:flex;gap:12px;align-items:center"><span style="color:var(--lar)">{ico(m[1], 40, 1.2)}</span>
        <div class="fino" style="font-size:20px;letter-spacing:.06em">{m[2]}</div></div>
      <div style="font-size:15px;margin:8px 0 12px;color:var(--cia)">{CURTO[m[1]]}</div>
      <div style="display:flex;justify-content:space-between;align-items:center"><span class="num" style="color:var(--lar);font-size:20px">{ico("faisca", 16, 1.8)} {m[3]}</span>
        <span class="vidro" style="border-radius:16px;padding:4px 18px;border-color:var(--lar);color:var(--br);font-size:15px">pedir</span></div></div>''')
    return pagina(CSS_B, "".join(c), "fundo_oficina.png", "filter:brightness(.8) saturate(.75)")


def fim_b(vitoria=True):
    c = ['<div class="abs" style="inset:0;background:rgba(2,10,14,.78)"></div>', '<div class="scan"></div>']
    s = [svg_abre("abs brilho")]
    px, py, R = 520, 450, 260
    s.append(f'<circle cx="{px}" cy="{py}" r="{R}" fill="rgba(98,228,255,.04)" stroke="var(--cia)" stroke-width="1.4"/>')
    for k in range(1, 6):
        yy = py - R * math.sin(math.radians(90 - k * 30))
        rr = R * math.sin(math.radians(k * 30))
        s.append(f'<ellipse cx="{px}" cy="{yy:.1f}" rx="{rr:.1f}" ry="{rr * 0.18:.1f}" fill="none" stroke="var(--cia3)"/>')
    for k in range(6):
        s.append(f'<ellipse cx="{px}" cy="{py}" rx="{R * abs(math.cos(math.radians(k * 30 + 10))):.1f}" ry="{R}" fill="none" stroke="var(--cia3)"/>')
    pontos = [(-0.55, -0.25, "pedra"), (-0.3, 0.1, "ninho"), (-0.1, -0.45, "ossada"), (0.15, 0.25, "pedra"), (0.32, -0.12, "sonda"),
              (0.05, 0.5, "resina"), (-0.45, 0.42, "ninho"), (0.5, 0.3, "ossada"), (0.2, -0.6, "pedra")]
    for u, v, t in pontos:
        s.append(ico_svg(t, px + u * R, py + v * R, 20, "var(--cia)"))
    s.append(f'<circle cx="{px - 0.12 * R:.1f}" cy="{py - 0.05 * R:.1f}" r="7" fill="var(--lar)"/>')
    s.append(f'<path d="M{px + 180} {py - 190} Q 1000 60 1460 70" fill="none" stroke="var(--ouro)" stroke-width="1.2" stroke-dasharray="6 6"/>')
    s.append(ico_svg("terra", 1490, 70, 34, "var(--ouro)"))
    s.append("</svg>")
    c.append("".join(s))
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    nums = "".join(f'<div style="display:flex;flex-direction:column;align-items:center;gap:6px;color:{"var(--ver)" if i == "corpo_perdido" else "var(--br)"}">'
                   f'<span style="color:{"var(--ver)" if i == "corpo_perdido" else "var(--cia)"}">{ico(i, 30, 1.4)}</span><span class="num" style="font-size:28px;font-weight:300">{v}</span></div>'
                   for i, v in numeros_fim())
    figs = "".join(f'<div style="text-align:center;color:var(--ouro)">{ico(i, 40, 1.2)}<div style="font-size:14px;color:var(--br);margin-top:4px">{n}</div></div>'
                   for i, n in [("inseto", e) for e in FIM["especies"]] + [("tripe", "Tripé firme"), ("casco", "Casco antigo")])
    c.append(f'''<div class="abs brilho" style="left:880px;top:200px;width:640px">
      <div class="fino" style="font-size:60px;font-weight:200;color:{cor};letter-spacing:.08em;line-height:1.05">planeta<br>estudado</div>
      <div class="fino" style="font-size:16px;color:var(--cia);margin-top:10px">{FIM["planeta"]} · {FIM["bioma"]}</div>
      <div style="display:flex;justify-content:space-between;margin-top:40px;padding:18px 0;border-top:1px solid var(--cia3);border-bottom:1px solid var(--cia3)">{nums}</div>
      <div style="display:flex;justify-content:space-between;margin-top:26px;align-items:flex-start"><span style="color:var(--ouro)">{ico("terra", 26, 1.4)}</span>{figs}</div>
      <div style="display:flex;gap:16px;margin-top:40px">
        <div class="vidro" style="height:48px;border-radius:24px;padding:0 28px;display:flex;align-items:center;font-size:17px;border-color:var(--lar);box-shadow:0 0 16px rgba(255,154,60,.4)">próximo planeta</div>
        <div class="vidro" style="height:48px;border-radius:24px;padding:0 28px;display:flex;align-items:center;font-size:17px">ficar</div></div></div>''')
    return pagina(CSS_B, "".join(c), "fundo_calma.png", "filter:blur(4px) brightness(.6)")


# ===============================================================================================================
# C. Mínimo
# ===============================================================================================================

CSS_C = """
:root{--br:#F4F1EA;--fr:rgba(244,241,234,.5);--lar:#FF9A3C;--cia:#6FE0FF;--ver:#FF5248;--ouro:#F2CF73}
body{font-family:"Avenir Next";color:var(--br)}
.sombra{filter:drop-shadow(0 0 2px rgba(0,0,0,.9)) drop-shadow(0 0 6px rgba(0,0,0,.5))}
.fino{font-family:"Avenir Next";font-weight:200;letter-spacing:.12em;text-transform:uppercase}
.num{font-family:"Avenir Next";font-weight:400;font-variant-numeric:tabular-nums}
"""


def arco_seg(cx, cy, r, a0, a1, n, aceso, cor, larg=3, vazio="rgba(244,241,234,.22)", fol=2.0):
    """Um arco em n segmentos (graus), os primeiros `aceso` com a cor."""
    s = []
    passo = (a1 - a0) / n
    for i in range(n):
        b0, b1 = a0 + i * passo + fol / 2, a0 + (i + 1) * passo - fol / 2
        s.append(f'<path d="{arco(cx, cy, r, b0, b1)}" fill="none" stroke="{cor if i < aceso else vazio}" stroke-width="{larg}"/>')
    return "".join(s)


def luta_c():
    s = [svg_abre("abs sombra")]
    # a bússola: uma linha fina com os pontos; a horda em traços vermelhos
    x0, w, y0 = 600, 400, 30
    px, meio = w / 180.0, x0 + w / 2
    s.append(f'<line x1="{x0}" y1="{y0}" x2="{x0 + w}" y2="{y0}" stroke="rgba(244,241,234,.55)" stroke-width="1"/>')
    s.append(f'<line x1="{meio + rel(0) * px:.1f}" y1="{y0 - 6}" x2="{meio + rel(0) * px:.1f}" y2="{y0 + 6}" stroke="var(--lar)" stroke-width="2"/>')
    s.append(f'<line x1="{meio}" y1="{y0 + 4}" x2="{meio}" y2="{y0 + 12}" stroke="var(--br)" stroke-width="2"/>')
    for m in MARCAS:
        r = rel(m["rumo"])
        if abs(r) > 88:
            continue
        x = meio + r * px
        if m["tipo"] == "onda":
            lw = m["larg"] * px
            s.append(f'<line x1="{x - lw / 2:.1f}" y1="{y0}" x2="{x + lw / 2:.1f}" y2="{y0}" stroke="var(--ver)" stroke-width="5"/>')
        elif m["tipo"] == "lugar":
            s.append(f'<path d="M{x:.1f} {y0 - 9} l6 9 -6 9 -6 -9z" fill="var(--cia)"/>')
        else:
            s.append(f'<circle cx="{x:.1f}" cy="{y0}" r="3.5" fill="var(--fr)"/>')
    # o estudo: o anel em volta do lugar; as ondas em quatro pontos
    lx, ly = LUGAR_NA_TELA
    s.append(anel(lx, ly, 36, ESTUDO["frac"], "var(--cia)", 2.5, "rgba(244,241,234,.18)"))
    for i in range(ONDA["de"]):
        s.append(f'<circle cx="{lx - 15 + i * 10}" cy="{ly + 48}" r="3" fill="{"var(--ver)" if i < ONDA["n"] else "rgba(244,241,234,.25)"}"/>')
    # o drone: só o anel em volta dele, no mundo
    dx, dy = DRONE_NA_TELA
    s.append(anel(dx, dy, 20, DRONE["vida"], "var(--cia)", 2.5, "rgba(244,241,234,.18)"))
    # a mira carrega as armas: o calor à esquerda, os foguetes à direita, o morteiro em cima, o canhão embaixo
    mx, my = 800, 450
    s.append(f'<circle cx="{mx}" cy="{my}" r="2" fill="var(--br)"/>')
    s.append(f'<path d="{arco(mx, my, 40, 140, 220)}" fill="none" stroke="rgba(244,241,234,.22)" stroke-width="3"/>')
    s.append(f'<path d="{arco(mx, my, 40, 220 - 80 * 0.42, 220)}" fill="none" stroke="var(--lar)" stroke-width="3"/>')
    s.append(arco_seg(mx, my, 40, -40, 40, 12, 8, "var(--br)"))
    s.append(arco_seg(mx, my, 40, -120, -60, 6, 4, "var(--br)"))
    s.append(f'<path d="{arco(mx, my, 40, 60, 120)}" fill="none" stroke="var(--br)" stroke-width="3"/>')
    s.append(f'<path d="{arco(mx, my, 50, 95, 145)}" fill="none" stroke="rgba(244,241,234,.22)" stroke-width="2"/>'
             f'<path d="{arco(mx, my, 50, 145 - 50 * 0.7, 145)}" fill="none" stroke="var(--lar)" stroke-width="2"/>')
    s.append(f'<circle cx="{mx + 34}" cy="{my + 38}" r="3" fill="rgba(244,241,234,.45)"/>')
    # a sonda: a vida numa linha embaixo, no meio, e as ordens em quatro ícones dos lados dela
    vida = SONDA["vida"] / SONDA["max"]
    bx, bw, by = 640, 320, 872
    s.append(f'<line x1="{bx}" y1="{by}" x2="{bx + bw}" y2="{by}" stroke="rgba(244,241,234,.25)" stroke-width="4"/>')
    s.append(f'<line x1="{bx}" y1="{by}" x2="{bx + bw * (vida - 0.04):.0f}" y2="{by}" stroke="var(--br)" stroke-width="4"/>')
    s.append(f'<line x1="{bx + bw * (vida - 0.04):.0f}" y1="{by}" x2="{bx + bw * vida:.0f}" y2="{by}" stroke="var(--ver)" stroke-width="4"/>')
    lugares = {"esq": (bx - 80, by), "cima": (bx - 40, by), "dir": (bx + bw + 40, by), "baixo": (bx + bw + 80, by)}
    for b, icone, nome, estado, f, aceso in ORDENS:
        x, y = lugares[b]
        cor = "var(--cia)" if aceso else "var(--br)"
        s.append(ico_svg(icone, x, y - 4, 24, cor, 1.5))
        if aceso:
            s.append(f'<line x1="{x - 12}" y1="{y + 14}" x2="{x - 12 + 24 * f:.1f}" y2="{y + 14}" stroke="var(--cia)" stroke-width="2"/>')
    # as espécies: só a marca de que há espécie não lida na horda
    s.append(ico_svg("desconhecido", 1030, 30, 22, "var(--fr)") + f'<text x="1046" y="36" font-size="13" fill="var(--fr)">2</text>')
    s.append("</svg>")
    s.append('<div class="abs" style="left:0;top:0;width:100%;height:100%;background:radial-gradient(ellipse 60% 70% at 50% 50%,transparent 70%,rgba(255,82,72,.0) 70%),'
             'linear-gradient(90deg,rgba(255,82,72,.45),transparent 2.5%)"></div>')
    return pagina(CSS_C, "".join(s), "fundo_luta.png")


def menu_c():
    anc = ancoras()
    c = ['<div class="abs" style="inset:0;background:radial-gradient(ellipse 36% 55% at 50% 50%,transparent 45%,rgba(8,6,4,.7) 100%)"></div>']
    s = [svg_abre("abs sombra")]
    # cada peça é um ponto na própria sonda; a escolhida abre a ficha. Várias melhorias num mesmo ponto viram um leque.
    juntas = {}
    for m in MELHORIAS:
        if m[0] != "projetos":
            juntas.setdefault(tuple(anc[m[1]]), []).append(m)
    for (ax, ay), ms in juntas.items():
        for k, m in enumerate(ms):
            e = estado_item(m)
            sel = m[1] == ESCOLHIDA
            # o leque: o primeiro no ponto, os outros em volta
            x = ax + (0 if k == 0 else 46 * math.cos(math.radians(-30 + (k - 1) * 60)))
            y = ay + (0 if k == 0 else 46 * math.sin(math.radians(-30 + (k - 1) * 60)))
            if k:
                s.append(f'<line x1="{ax}" y1="{ay}" x2="{x:.1f}" y2="{y:.1f}" stroke="rgba(244,241,234,.4)"/>')
            if e == "instalada":
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="9" fill="rgba(20,16,12,.65)" stroke="rgba(244,241,234,.55)" stroke-width="1.2"/>')
                s.append(ico_svg("check", x, y, 11, "var(--br)", 2.6))
            else:
                cor = "var(--lar)" if e == "pode" else ("var(--cia)" if e == "a caminho" else "rgba(244,241,234,.6)")
                r = 22 if sel else 17
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="rgba(20,16,12,.78)" stroke="{cor}" stroke-width="{2.4 if sel else 1.6}"/>')
                s.append(ico_svg(m[1], x, y, 22 if sel else 18, cor, 1.6))
                if sel:
                    s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="32" fill="none" stroke="var(--lar)" stroke-width="1" stroke-dasharray="3 4"/>')
    # a ficha da escolhida, ligada ao ponto
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    ax, ay = anc[m[1]]
    s.append(f'<path d="M{ax + 22} {ay + 8} L{ax + 120} {ay + 70} H1130" fill="none" stroke="var(--lar)" stroke-width="1.4"/>')
    s.append("</svg>")
    c.append("".join(s))
    c.append(f'''<div class="abs sombra" style="left:1130px;top:{ay + 40}px;width:360px">
      <div class="fino" style="font-size:30px;font-weight:300;letter-spacing:.06em">{m[2]}</div>
      <div style="font-size:16px;color:var(--fr);margin:6px 0 14px">{CURTO[m[1]]}</div>
      <div style="display:flex;align-items:center;gap:18px"><span class="num" style="font-size:24px;color:var(--lar)">{ico("faisca", 20, 1.8)} {m[3]}</span>
        <span style="border:1.5px solid var(--lar);border-radius:18px;padding:5px 20px;font-size:16px">pedir</span></div></div>''')
    # em cima: a experiência no meio, o conserto à esquerda
    c.append(f'<div class="abs sombra" style="left:0;right:0;top:34px;text-align:center"><span style="color:var(--lar)">{ico("faisca", 24, 1.8)}</span> <span class="num" style="font-size:30px;font-weight:300">{XP}</span></div>')
    c.append(f'''<div class="abs sombra" style="left:48px;top:36px;display:flex;align-items:center;gap:12px">{ico("conserto", 28, 1.5)}
      <div style="width:140px;height:3px;background:rgba(244,241,234,.25)"><div style="width:70%;height:3px;background:var(--br)"></div></div></div>''')
    # embaixo: o que não é peça da sonda (os projetos da Terra), numa fileira de ícones
    proj = [m for m in MELHORIAS if m[0] == "projetos"]
    fila = ""
    for m in proj:
        e = estado_item(m)
        cor = {"instalada": "var(--fr)", "fechado": "rgba(244,241,234,.22)"}.get(e, "var(--ouro)")
        marca = {"instalada": ico("check", 12, 2.4), "fechado": ico("cadeado", 12, 2)}.get(e, f'<span class="num" style="font-size:13px">{m[3]}</span>')
        fila += f'<div style="text-align:center;color:{cor};width:64px">{ico(m[1], 30, 1.4)}<div style="height:18px;margin-top:2px">{marca}</div></div>'
    c.append(f'<div class="abs sombra" style="left:0;right:0;top:812px;display:flex;justify-content:center;gap:20px;align-items:flex-start"><span style="color:var(--ouro);margin-right:10px">{ico("terra", 26, 1.4)}</span>{fila}</div>')
    return pagina(CSS_C, "".join(c), "fundo_oficina.png", "filter:brightness(.95)")


def fim_c(vitoria=True):
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    c = ['<div class="abs" style="inset:0;background:linear-gradient(180deg,rgba(8,6,4,.2),rgba(8,6,4,.75) 70%)"></div>']
    nums = "".join(f'<div style="display:flex;align-items:center;gap:12px;color:{"var(--ver)" if i == "corpo_perdido" else "var(--br)"}">'
                   f'{ico(i, 30, 1.4)}<span class="num" style="font-size:34px;font-weight:300">{v}</span></div>' for i, v in numeros_fim())
    figs = "".join(f'<div style="color:var(--ouro)">{ico(i, 36, 1.2)}</div>'
                   for i in ["inseto", "inseto", "inseto", "tripe", "casco"])
    c.append(f'''<div class="abs sombra" style="left:0;right:0;top:250px;text-align:center">
      <div class="fino" style="font-size:96px;color:{cor};letter-spacing:.14em">planeta estudado</div>
      <div class="fino" style="font-size:18px;margin-top:6px">{FIM["planeta"]} · {FIM["bioma"]}</div>
      <div style="display:flex;justify-content:center;gap:56px;margin-top:70px">{nums}</div>
      <div style="display:flex;justify-content:center;gap:26px;margin-top:40px;align-items:center">{figs}</div>
      <div style="display:flex;justify-content:center;gap:16px;margin-top:70px;font-size:18px">
        <span style="border:1.5px solid var(--lar);border-radius:24px;padding:10px 32px">próximo planeta</span>
        <span style="border:1.5px solid var(--fr);border-radius:24px;padding:10px 32px;color:var(--fr)">ficar</span></div></div>''')
    return pagina(CSS_C, "".join(c), "fundo_calma.png", "filter:brightness(.8)")


# ===============================================================================================================
# A saída
# ===============================================================================================================

CAMINHOS = [
    ("a", "A. Chapas", "placas grafite chanfradas nos cantos, segmentos e ícones; sem nome nas armas nem nas ordens", [luta_a, menu_a, fim_a]),
    ("b", "B. Anéis", "o holograma da mente: arcos e anéis com brilho; o estudo e o drone com anel no mundo", [luta_b, menu_b, fim_b]),
    ("c", "C. Mínimo", "quase nada fixo: as armas na mira, a vida numa linha, o estudo e o drone em anéis no mundo; no menu, os pontos na própria sonda", [luta_c, menu_c, fim_c]),
]
TELAS = ["luta", "menu", "fim"]
NOMES_TELAS = {"luta": "a luta", "menu": "as melhorias (apontando na sonda)", "fim": "o fim"}


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for letra, nome, _, funcs in CAMINHOS:
        for tela, f in zip(TELAS, funcs):
            base = os.path.join(SAIDA, f"{letra}_{tela}")
            with open(base + ".html", "w") as arq:
                arq.write(f())
            foto(base + ".html", base + ".png")
            print("RASCUNHO", base + ".png")
    cab = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box}
      body{background:#111;color:#eee;font-family:'Avenir Next';padding:30px}
      h1{font-size:34px;font-weight:600}h2{font-size:20px;font-weight:500;color:#aaa;margin:20px 0 10px}
      p{font-size:17px;color:#bbb;margin-top:4px}img{display:block}.l{display:flex;gap:16px}.l div{flex:1}</style></head><body>"""
    for letra, nome, desc, _ in CAMINHOS:
        corpo = f"<h1>{nome}</h1><p>{desc}</p>"
        for tela in TELAS:
            corpo += f'<h2>{NOMES_TELAS[tela]}</h2><img src="{letra}_{tela}.png" width="{W}" height="{H}">'
        caminho = os.path.join(SAIDA, f"caminho_{letra}.html")
        with open(caminho, "w") as arq:
            arq.write(cab + corpo + "</body></html>")
        foto(caminho, os.path.join(SAIDA, f"caminho_{letra}.png"), W + 60, 30 + 80 + 3 * (H + 52) + 20)
        print("CAMINHO", caminho.replace(".html", ".png"))
    tw, th = 760, 428
    corpo = '<h1>Os menus e o HUD: 2ª rodada, mais limpa</h1><p>sem os botões do controle, pouco texto, o menu apontando na sonda (docs/VISUAL-HUD.md §6)</p>'
    corpo += '<div class="l" style="margin-top:16px;padding-left:180px">' + "".join(f'<div><h2 style="margin:0">{NOMES_TELAS[t]}</h2></div>' for t in TELAS) + "</div>"
    for letra, nome, desc, _ in CAMINHOS:
        corpo += f'<div class="l" style="margin-top:14px;align-items:center"><div style="flex:none;width:164px"><h1 style="font-size:26px">{nome}</h1><p style="font-size:13px">{desc}</p></div>'
        corpo += "".join(f'<img src="{letra}_{t}.png" width="{tw}" height="{th}">' for t in TELAS) + "</div>"
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), 60 + 180 + 3 * tw + 2 * 16, 150 + 3 * (th + 14) + 40)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
