#!/usr/bin/env python3
"""A 3ª rodada dos rascunhos 2D do HUD e dos menus: o caminho C (Mínimo) com os ajustes dele (docs/VISUAL-HUD.md §7).

O pedido dele (2026-12-08):

> gostei do C, principalmente o minimalismo dos medidores em volta da mira, mas tem informação demais concentrada ali,
> talvez deixar apenas o medidor de calor da metralhadora e o carregamento do canhao seja melhor, os outros contadores
> talvez no canto inferior direito, e os contadores de tempo/energia dos destacaveis ao lado esquerdo com mini icones
> estilo o que fez na opcao A. a vida da sonda e do drone poderiam ficar no canto superior direito.
>
> o menu de manutenção esta legal na opcao c, mas da um card destacado mostrando detalhes e repesentacao de cada upgrade

O card usa a peça de perto: o bot `--foto-sonda --oficina` grava também `telas/peca_<nome>.png`.

Saída em tools/capturas/rascunhos_hud/r3/: luta.png, menu_lanca_chamas.png, menu_escaner_rapido.png e folha.png.

    python3 tools/rascunhos_hud3.py
"""
import math
import os

import rascunhos_hud2 as r2
from rascunhos_hud import (ESTUDO, ONDA, SONDA, DRONE, MARCAS, ARMAS, ORDENS, XP, MELHORIAS, W, H, ico, ico_svg,
                           rel, arco, anel, estado_item, foto)
from rascunhos_hud2 import CURTO, LUGAR_NA_TELA, TELAS_DIR, ancoras, pagina, svg_abre, frac_arma

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_hud", "r3")

CSS = r2.CSS_C + """
.mini{position:absolute;width:58px;height:58px;background:rgba(14,16,18,.62);
  clip-path:polygon(7px 0,100% 0,100% calc(100% - 7px),calc(100% - 7px) 100%,0 100%,0 7px);
  display:flex;flex-direction:column;align-items:center;justify-content:center;gap:5px}
.mini .med{width:40px;height:3px;background:rgba(244,241,234,.2)}
.mini .med i{display:block;height:3px}
.mini .pips{display:flex;gap:2px}.mini .pips i{width:4px;height:5px;background:rgba(244,241,234,.2)}
.mini .pips i.c{background:var(--br)}
.mini .res{position:absolute;right:5px;top:3px;font-size:10px;color:var(--fr);font-variant-numeric:tabular-nums}
.vida{display:flex;align-items:center;gap:10px;height:22px}
.vida .linha{width:230px;height:4px;background:rgba(244,241,234,.22);position:relative}
"""

# os números das fichas (os do jogo: SondaArmas, ModoSonda e o estudo de nível 2 em 67 s)
FICHA = {
    "lanca_chamas": {"tipo": "arma", "foto": "peca_lanca_chamas.png", "pos": "center 76%", "dados": [
        ("alcance", "8 m", 8 / 20), ("abertura", "64°", 64 / 120), ("tanque", "6 s", 6 / 10), ("reserva", "24 s", 24 / 40)]},
    "escaner_rapido": {"tipo": "drone", "foto": "peca_drone.png", "pos": "center 60%", "dados": [
        ("estudo de nível 2", "67 → 50 s", 0.75), ("drone exposto", "−25%", 0.75)]},
}


BALAS, BALAS_MAX = 1312, 1500
OBUSES, OBUSES_MAX = 30, 30


def mini(icone, medidor, cor="var(--br)", res="", borda=""):
    return (f'<div class="mini" style="{borda}"><span style="color:{cor}">{ico(icone, 26, 1.5)}</span>{medidor}'
            f'{f"<span class=res>{res}</span>" if res else ""}</div>')


def med(f, cor):
    return f'<div class="med"><i style="width:{f * 100:.0f}%;background:{cor}"></i></div>'


def pips(n, de):
    return '<div class="pips">' + "".join(f'<i class="{"c" if i < n else ""}"></i>' for i in range(de)) + "</div>"


def luta():
    s = [svg_abre("abs sombra")]
    # a bússola: a linha fina com os pontos e a horda em vermelho
    x0, w, y0 = 600, 400, 30
    px, meio = w / 180.0, x0 + w / 2
    s.append(f'<line x1="{x0}" y1="{y0}" x2="{x0 + w}" y2="{y0}" stroke="rgba(244,241,234,.55)"/>')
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
    s.append(ico_svg("desconhecido", 1030, 30, 22, "var(--fr)") + '<text x="1046" y="36" font-size="13" fill="var(--fr)">2</text>')
    # o estudo: o anel em volta do lugar e as quatro ondas
    lx, ly = LUGAR_NA_TELA
    s.append(anel(lx, ly, 36, ESTUDO["frac"], "var(--cia)", 2.5, "rgba(244,241,234,.18)"))
    for i in range(ONDA["de"]):
        s.append(f'<circle cx="{lx - 15 + i * 10}" cy="{ly + 48}" r="3" fill="{"var(--ver)" if i < ONDA["n"] else "rgba(244,241,234,.25)"}"/>')
    # a mira: o calor da metralhadora à direita e a recarga do canhão à esquerda, os dois enchendo de baixo para cima
    mx, my = 800, 450
    s.append(f'<circle cx="{mx}" cy="{my}" r="2" fill="var(--br)"/>')
    s.append(f'<path d="{arco(mx, my, 40, -40, 40)}" fill="none" stroke="rgba(244,241,234,.22)" stroke-width="3"/>')
    s.append(f'<path d="{arco(mx, my, 40, 40 - 80 * 0.42, 40)}" fill="none" stroke="var(--lar)" stroke-width="3"/>')
    s.append(f'<path d="{arco(mx, my, 40, 140, 220)}" fill="none" stroke="rgba(244,241,234,.22)" stroke-width="3"/>')
    s.append(f'<path d="{arco(mx, my, 40, 140, 140 + 80 * 0.65)}" fill="none" stroke="var(--br)" stroke-width="3"/>')
    s.append("</svg>")
    c = ["".join(s)]
    # em cima à direita: a vida da sonda e a do drone
    vida = SONDA["vida"] / SONDA["max"]
    c.append(f'''<div class="abs sombra" style="right:30px;top:20px;display:flex;flex-direction:column;gap:6px;align-items:flex-end">
      <div class="vida">{ico("sonda", 20, 1.5)}<div class="linha"><i class="abs" style="left:0;top:0;height:4px;width:{(vida - 0.04) * 100:.0f}%;background:var(--br)"></i>
        <i class="abs" style="left:{(vida - 0.04) * 100:.0f}%;top:0;height:4px;width:4%;background:var(--ver)"></i></div></div>
      <div class="vida" style="color:var(--cia)">{ico("drone", 20, 1.5)}<div class="linha"><i class="abs" style="left:0;top:0;height:4px;width:{DRONE["vida"] * 100:.0f}%;background:var(--cia)"></i></div></div></div>''')
    # embaixo à esquerda: os destacáveis e o pulso (tempo, energia, quantas)
    tiles = []
    for b, icone, nome, estado, f, aceso in [ORDENS[0], ORDENS[3], ORDENS[2], ORDENS[1]]:
        if icone == "minas":
            m = pips(6, 6)
        else:
            m = med(f, "var(--cia)" if aceso else "var(--br)")
        borda = "box-shadow:inset 0 0 0 1.5px var(--cia);" if aceso else ""
        tiles.append(mini(icone, m, "var(--cia)" if aceso else "var(--br)", borda=borda))
    c.append('<div class="abs sombra" style="left:28px;bottom:26px;display:flex;gap:6px">' +
             "".join(t.replace('class="mini"', 'class="mini" style="position:relative"', 1) if False else t for t in tiles) + "</div>")
    # embaixo à direita: os contadores das outras armas
    outros = []
    # a munição das metralhadoras (as balas das duas juntas, SondaArmas.BALAS) e a do canhão (OBUSES) vêm primeiro
    outros.append(mini("metralhadora2", med(BALAS / BALAS_MAX, "var(--br)"), res=str(BALAS)))
    outros.append(mini("canhao", med(OBUSES / OBUSES_MAX, "var(--br)"), res=str(OBUSES)))
    for icone, nome, b, m, nota in ARMAS:
        if icone in ("metralhadora", "canhao"):
            continue
        if m[0] == "pips":
            medidor, res = pips(m[1], m[2]), nota.split()[-1]
        elif icone == "lanca_chamas":
            medidor, res = med(m[1], "var(--lar)"), "24s"
        else:
            medidor, res = med(m[1], "rgba(244,241,234,.6)"), ""
        outros.append(mini(icone, medidor, res=res))
    c.append('<div class="abs sombra" style="right:28px;bottom:26px;display:flex;gap:6px">' + "".join(outros) + "</div>")
    c.append('<div class="abs" style="inset:0;background:linear-gradient(90deg,rgba(255,82,72,.38),transparent 1.4%)"></div>')
    corpo = "".join(c).replace('<div class="mini"', '<div class="mini" style="position:relative"')
    return pagina(CSS, corpo, "fundo_luta.png")


def menu(escolhida):
    anc = ancoras()
    c = ['<div class="abs" style="inset:0;background:radial-gradient(ellipse 36% 55% at 44% 50%,transparent 45%,rgba(8,6,4,.72) 100%)"></div>']
    s = [svg_abre("abs sombra")]
    juntas = {}
    for m in MELHORIAS:
        if m[0] != "projetos":
            juntas.setdefault(tuple(anc[m[1]]), []).append(m)
    sel_xy = None
    for (ax, ay), ms in juntas.items():
        for k, m in enumerate(ms):
            e = estado_item(m)
            sel = m[1] == escolhida
            x = ax + (0 if k == 0 else 46 * math.cos(math.radians(-30 + (k - 1) * 60)))
            y = ay + (0 if k == 0 else 46 * math.sin(math.radians(-30 + (k - 1) * 60)))
            if sel:
                sel_xy = (x, y)
            if k:
                s.append(f'<line x1="{ax}" y1="{ay}" x2="{x:.1f}" y2="{y:.1f}" stroke="rgba(244,241,234,.4)"/>')
            if e == "instalada" and not sel:
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="9" fill="rgba(20,16,12,.65)" stroke="rgba(244,241,234,.55)" stroke-width="1.2"/>')
                s.append(ico_svg("check", x, y, 11, "var(--br)", 2.6))
            else:
                cor = "var(--lar)" if e == "pode" else ("var(--cia)" if e == "a caminho" else "rgba(244,241,234,.6)")
                r = 22 if sel else 17
                s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="rgba(20,16,12,.78)" stroke="{cor}" stroke-width="{2.4 if sel else 1.6}"/>')
                s.append(ico_svg(m[1], x, y, 22 if sel else 18, cor, 1.6))
                if sel:
                    s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="32" fill="none" stroke="var(--lar)" stroke-width="1" stroke-dasharray="3 4"/>')
    # a linha da peça até o card
    cx0, cy0 = 1150, 150
    sx, sy = sel_xy
    s.append(f'<path d="M{sx + 24:.0f} {sy:.0f} L{sx + 90:.0f} {sy:.0f} L{cx0 - 30} {cy0 + 150} H{cx0}" fill="none" stroke="var(--lar)" stroke-width="1.4"/>')
    s.append("</svg>")
    c.append("".join(s))
    # o card: a peça de perto, o nome, a linha do que faz, os números, o custo e o pedido
    m = next(x for x in MELHORIAS if x[1] == escolhida)
    fi = FICHA[escolhida]
    foto_url = "file://" + os.path.join(TELAS_DIR, fi["foto"])
    dados = "".join(
        f'<div style="display:flex;align-items:center;gap:12px;height:30px"><span style="flex:1;color:var(--fr);font-size:15px">{n}</span>'
        f'<div style="width:120px;height:3px;background:rgba(244,241,234,.2)"><div style="width:{f * 100:.0f}%;height:3px;background:var(--br)"></div></div>'
        f'<span class="num" style="width:92px;text-align:right;font-size:16px">{v}</span></div>' for n, v, f in fi["dados"])
    e = estado_item(m)
    c.append(f'''<div class="abs" style="left:{cx0}px;top:{cy0}px;width:410px;background:rgba(14,12,10,.88);border:1.5px solid var(--lar);
        border-radius:14px;overflow:hidden;box-shadow:0 0 30px rgba(255,154,60,.25),0 20px 50px rgba(0,0,0,.6)">
      <div style="height:230px;background:url({foto_url}) {fi["pos"]}/180% auto no-repeat;position:relative">
        <div class="abs" style="inset:0;background:linear-gradient(180deg,transparent 55%,rgba(14,12,10,.95))"></div>
        <div class="abs fino" style="left:18px;top:14px;font-size:12px;letter-spacing:.24em;color:var(--lar);font-weight:500">{fi["tipo"]}</div>
        <div class="abs" style="left:18px;bottom:10px;display:flex;align-items:center;gap:12px"><span style="color:var(--lar)">{ico(m[1], 34, 1.4)}</span>
          <span class="fino" style="font-size:28px;font-weight:300;letter-spacing:.05em">{m[2]}</span></div></div>
      <div style="padding:10px 18px 18px">
        <div style="font-size:16px;margin-bottom:12px">{CURTO[m[1]]}</div>{dados}
        <div style="display:flex;align-items:center;justify-content:space-between;margin-top:18px;padding-top:14px;border-top:1px solid rgba(244,241,234,.15)">
          <span class="num" style="font-size:26px;color:{"var(--lar)" if e == "pode" else "var(--fr)"}">{ico("faisca", 20, 1.8)} {m[3]}
            <span style="font-size:14px;color:var(--fr)">· fica {XP - m[3]}</span></span>
          <span style="background:var(--lar);color:#1a0f05;border-radius:20px;padding:8px 26px;font-size:17px;font-weight:600">pedir</span></div></div></div>''')
    # em cima: a experiência e o conserto; embaixo: os projetos da Terra
    c.append(f'<div class="abs sombra" style="left:0;width:1100px;top:34px;text-align:center"><span style="color:var(--lar)">{ico("faisca", 24, 1.8)}</span> <span class="num" style="font-size:30px;font-weight:300">{XP}</span></div>')
    c.append(f'''<div class="abs sombra" style="left:48px;top:36px;display:flex;align-items:center;gap:12px">{ico("conserto", 28, 1.5)}
      <div style="width:140px;height:3px;background:rgba(244,241,234,.25)"><div style="width:70%;height:3px;background:var(--br)"></div></div></div>''')
    fila = ""
    for p in [x for x in MELHORIAS if x[0] == "projetos"]:
        ep = estado_item(p)
        cor = {"instalada": "var(--fr)", "fechado": "rgba(244,241,234,.22)"}.get(ep, "var(--ouro)")
        marca = {"instalada": ico("check", 12, 2.4), "fechado": ico("cadeado", 12, 2)}.get(ep, f'<span class="num" style="font-size:13px">{p[3]}</span>')
        fila += f'<div style="text-align:center;color:{cor};width:64px">{ico(p[1], 30, 1.4)}<div style="height:18px;margin-top:2px">{marca}</div></div>'
    c.append(f'<div class="abs sombra" style="left:0;width:1100px;top:812px;display:flex;justify-content:center;gap:20px;align-items:flex-start"><span style="color:var(--ouro);margin-right:10px">{ico("terra", 26, 1.4)}</span>{fila}</div>')
    return pagina(CSS, "".join(c), "fundo_oficina.png", "filter:brightness(.95)")


def main():
    os.makedirs(SAIDA, exist_ok=True)
    telas = [("luta", luta), ("menu_lanca_chamas", lambda: menu("lanca_chamas")), ("menu_escaner_rapido", lambda: menu("escaner_rapido"))]
    for nome, f in telas:
        base = os.path.join(SAIDA, nome)
        with open(base + ".html", "w") as arq:
            arq.write(f())
        foto(base + ".html", base + ".png")
        print("RASCUNHO", base + ".png")
    cab = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box}
      body{background:#111;color:#eee;font-family:'Avenir Next';padding:30px}h1{font-size:34px;font-weight:600}
      h2{font-size:20px;font-weight:500;color:#aaa;margin:22px 0 10px}p{font-size:17px;color:#bbb;margin-top:4px}img{display:block}</style></head><body>"""
    corpo = '<h1>C. Mínimo, com os ajustes</h1><p>a mira só com o calor (à direita) e o canhão (à esquerda); a munição de todas as armas embaixo à direita; os destacáveis embaixo à esquerda; as vidas em cima à direita; o card da melhoria escolhida</p>'
    for nome, t in [("luta", "a luta"), ("menu_lanca_chamas", "as melhorias: o lança-chamas"), ("menu_escaner_rapido", "as melhorias: o escâner rápido (no leque do drone)")]:
        corpo += f'<h2>{t}</h2><img src="{nome}.png" width="{W}" height="{H}">'
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), W + 60, 30 + 90 + 3 * (H + 56) + 20)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
