#!/usr/bin/env python3
"""A folha 2D da tela do arquivo da Terra (relatório §216): três caminhos com menos texto.

O retorno dele (2026-12-09), ao ver a tela do arquivo da L7: "deviamos ter feito as folhas de rascunho antes, a tela
esta textual e cansativa de ler".

O que a tela mostra: as sondas mandadas e os planetas, as dez espécies (a vida, a blindagem, o ponto fraco, onde foi
lida), os lugares estudados por bioma (os achados e os marcos de cada um), os 13 projetos da Terra (abertos e fechados,
o efeito e onde abrem) e os últimos planetas.

A regra dos três: na tela, ícones e medidores; o texto só no card do item escolhido (as setas andam pelos itens,
como no menu das melhorias). Os ícones são os do jogo (`scripts/jogo/icones.gd`), e os dados, os do arquivo de exemplo
do bot (`--foto-arquivo`).

    python3 tools/rascunhos_arquivo.py

Sai em tools/capturas/rascunhos_arquivo/: a_colecao.png, b_planetas.png, c_paginas.png, c_paginas_2.png e folha.png.
"""
import os
import re
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_arquivo")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1600, 900


def _icones():
    s = open(os.path.join(RAIZ, "scripts", "jogo", "icones.gd")).read()
    return {m.group(1): m.group(2) for m in re.finditer(r'\t"([a-z_0-9]+)": "(.*)",\n', s)}


ICONES = _icones()


def ico(nome, tam=24, sw=1.6, cor="currentColor"):
    return (f'<svg width="{tam}" height="{tam}" viewBox="0 0 24 24" fill="none" stroke="{cor}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round" style="display:block;flex:none">{ICONES[nome]}</svg>')


# ---------------------------------------------------------------- os dados (o arquivo de exemplo do bot)

ESPECIES = [  # nome, vida, frente, costas, lida em, ponto fraco
    ("Corredor", 8, 1.0, 1.0, "Poeira", "frágil sozinho, perigoso em massa"),
    ("Saltador", 4, 1.0, 1.0, "Poeira", "pula para alcançar o drone"),
    ("Zumbidor", 2.5, 1.0, 1.0, None, ""),
    ("Couraçado", 40, 0.25, 1.5, "Poeira", "a frente é blindada e as costas não: o canhão ou o tiro por trás"),
    ("Cuspidor", 10, 1.0, 1.0, None, ""),
    ("Rastejador", 3, 1.0, 1.0, "Vidro", "vem em matilha colado nas patas"),
    ("Ferrão", 10, 1.0, 1.0, None, ""),
    ("Escavador", 8, 1.0, 1.0, None, ""),
    ("Vespa-bomba", 12, 1.0, 1.0, None, ""),
    ("Matriz", 200, 0.7, 2.0, "Vidro", "lenta, dura de frente e solta crias: o saco atrás é fraco"),
]
BIOMAS = [("deserto", "#c27a4a"), ("gelo", "#c2ccdb"), ("floresta", "#6a4a86"), ("alagado", "#6f8a6a")]
ACHADOS = {"deserto": ["cristal", "pedra", "ossada", "vidro", "carapaca"],
           "gelo": ["cristal", "pedra", "ossada", "preso", "cascata"],
           "floresta": ["cristal", "pedra", "ossada", "resina", "flor"],
           "alagado": ["cristal", "pedra", "ossada", "ambar", "ovo"]}
MARCOS = {"deserto": ["nave", "colosso"], "gelo": ["nave", "sob_gelo"], "floresta": ["nave", "colmeia"],
          "alagado": ["nave", "monolitos"]}
POR_BIOMA = {"deserto": {"nave": 3, "ossada": 1, "cristal": 2, "vidro": 1, "colosso": 1},
             "gelo": {"nave": 1, "ossada": 1, "cristal": 1, "pedra": 1, "preso": 2}}
NOME_LUGAR = {"cristal": "cristal de veio", "pedra": "pedra marcada", "ossada": "ossada", "vidro": "vidro de raio",
              "carapaca": "carapaça trocada", "preso": "bicho preso no gelo", "cascata": "cascata congelada",
              "resina": "árvore da resina", "flor": "flor-armadilha", "ambar": "poça de âmbar", "ovo": "ovo gigante",
              "nave": "nave de quem veio antes", "colosso": "ossada colossal", "sob_gelo": "bicho sob o lago",
              "colmeia": "colmeia", "monolitos": "monólitos", "perigo": "ninho ativo"}
PROJETOS = [  # id (o ícone), nome, efeito, custo, tipo do lugar que abre
    ("casco", "Casco das sondas antigas", "+25% de vida no corpo", 200, "nave"),
    ("pontos_fracos", "Pontos fracos", "+15% de dano das metralhadoras", 250, "ossada"),
    ("bateria", "Bateria de cristal", "+25% de vida no drone", 200, "cristal"),
    ("cheiro", "Cheiro de ninho", "os bandos da noite com metade dos insetos", 150, "perigo"),
    ("tripe", "Tripé firme", "as mordidas tiram 15% menos do corpo", 250, "pedra"),
    ("solda", "Solda de resina", "o conserto na metade do tempo", 150, "resina"),
    ("vidro", "Lente de vidro de raio", "o canhão recarrega 30% mais rápido", 200, "vidro"),
    ("carapaca", "Placas de carapaça", "as mordidas tiram 25% menos do drone", 200, "carapaca"),
    ("preso", "O frio que trava", "as ondas do estudo 25% mais espaçadas", 200, "preso"),
    ("cascata", "Água de cascata", "as metralhadoras fervem 30% mais devagar", 150, "cascata"),
    ("flor", "Visgo da flor", "+40% na área das minas", 150, "flor"),
    ("ambar", "Âmbar dos insetos", "+15% de experiência nos estudos", 250, "ambar"),
    ("ovo", "O ovo aberto", "as ondas do estudo com 15% menos insetos", 250, "ovo"),
]
ABERTOS = {"casco", "pontos_fracos", "bateria", "tripe", "vidro", "preso"}
PLANETAS = [("Poeira", "deserto", 3, 450, "perdido"), ("Vidro", "gelo", 9, 2600, "estudado"),
            ("Musgo", "floresta", 2, 300, "em curso")]
COR_BIOMA = dict(BIOMAS)

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:1600px;height:900px;overflow:hidden;background:#05070b}
:root{--br:#F4F1EA;--fr:rgba(244,241,234,.5);--ap:rgba(244,241,234,.22);--lar:#FF9A3C;--cia:#6FE0FF;--ver:#FF5248;
  --ouro:#F2CF73}
body{font-family:"Avenir Next";color:var(--br)}
.tela{position:absolute;inset:0;overflow:hidden;
  background:radial-gradient(circle at 78% 120%,#5a3020 0,#2a1810 26%,#0b0a0d 44%,#05070b 70%)}
.abs{position:absolute}
.fino{font-weight:200;letter-spacing:.14em;text-transform:uppercase}
.num{font-variant-numeric:tabular-nums}
.tit{font-size:44px;font-weight:300;letter-spacing:.16em;color:var(--lar)}
.cab{display:flex;gap:30px;align-items:center;font-size:22px}
.cab span{display:flex;gap:8px;align-items:center}
.sel{outline:2px solid var(--lar);outline-offset:4px;border-radius:6px}
.card{background:rgba(14,16,18,.82);border-left:3px solid var(--lar);padding:22px 26px;border-radius:0 8px 8px 0}
.card h2{font-size:30px;font-weight:500}
.card .tipo{font-size:14px;color:var(--lar)}
.card p{font-size:18px;color:rgba(244,241,234,.75);margin-top:10px;line-height:1.35}
.med{height:4px;background:var(--ap);position:relative}
.med i{position:absolute;left:0;top:0;height:4px}
.linha{display:flex;justify-content:space-between;font-size:16px;margin-top:14px;color:rgba(244,241,234,.8)}
.rodape{position:absolute;left:110px;bottom:34px;font-size:22px;border-left:4px solid var(--lar);padding:6px 20px;
  background:rgba(2,3,5,.55)}
"""


def pagina(corpo):
    return (f'<!DOCTYPE html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>'
            f'<div class="tela">{corpo}</div></body></html>')


def cabeca(x=110, y=50):
    return (f'<div class="abs" style="left:{x}px;top:{y}px"><div class="tit">ARQUIVO DA TERRA</div>'
            f'<div class="cab" style="margin-top:12px;color:var(--fr)">'
            f'<span>{ico("sonda", 24)}<b class="num" style="color:var(--br)">3</b></span>'
            f'<span>{ico("terra", 24)}<b class="num" style="color:var(--br)">3</b></span>'
            f'<span style="color:var(--ouro)">{ico("check", 24)}<b class="num">1</b></span>'
            f'<span>{ico("caixa", 24)}<b class="num" style="color:var(--br)">0</b></span></div></div>')


def lida(e):
    return e[4] is not None


def tile_especie(e, tam=96, sel=False):
    cor = "var(--cia)" if lida(e) else "var(--ap)"
    nome = e[0] if lida(e) else "?"
    vida = min(1.0, e[1] / 60.0) if lida(e) else 0.0
    bl = '<div style="display:flex;gap:3px;margin-top:5px">' + "".join(
        f'<i style="width:10px;height:4px;background:{"var(--lar)" if k < (2 if e[2] < 0.5 else 1 if e[2] < 1 else 0) else "var(--ap)"}"></i>'
        for k in range(2)) + "</div>" if lida(e) else ""
    return (f'<div class="{"sel" if sel else ""}" style="width:{tam}px;display:flex;flex-direction:column;align-items:center;'
            f'color:{cor}">{ico("inseto" if lida(e) else "desconhecido", tam * 0.46, 1.4)}'
            f'<div style="font-size:14px;margin-top:6px;color:{"var(--br)" if lida(e) else "var(--ap)"}">{nome}</div>'
            f'<div class="med" style="width:{tam * 0.7}px;margin-top:6px"><i style="width:{vida * 100:.0f}%;background:var(--br)"></i></div>'
            f'{bl}</div>')


def tile_lugar(b, t, tam=30, larg=62):
    n = POR_BIOMA.get(b, {}).get(t, 0)
    marco = t in MARCOS[b]
    cor = ("var(--ouro)" if marco else "var(--br)") if n else "var(--ap)"
    pontos = "".join(f'<i style="width:5px;height:5px;border-radius:3px;background:{cor}"></i>' for _ in range(min(n, 4)))
    return (f'<div style="width:{larg}px;display:flex;flex-direction:column;align-items:center;color:{cor}">'
            f'{ico(t, tam, 1.5)}<div style="display:flex;gap:3px;height:8px;margin-top:5px">{pontos}</div></div>')


def tile_projeto(p, tam=34, sel=False, larg=70):
    aberto = p[0] in ABERTOS
    cor = "var(--ouro)" if aberto else "var(--ap)"
    cad = "" if aberto else f'<div class="abs" style="right:6px;bottom:18px;color:var(--fr)">{ico("cadeado", 14, 1.8)}</div>'
    return (f'<div class="{"sel" if sel else ""}" style="position:relative;width:{larg}px;height:{tam + 30}px;display:flex;'
            f'flex-direction:column;align-items:center;justify-content:center;color:{cor}">{ico(p[0], tam, 1.5)}{cad}</div>')


def card_especie(e, x, y, w=420):
    fr = 1.0 / e[2]
    co = 1.0 / e[3]
    return (f'<div class="card abs" style="left:{x}px;top:{y}px;width:{w}px">'
            f'<div class="tipo fino">espécie · lida em {e[4]}</div><h2>{e[0]}</h2>'
            f'<div style="display:flex;gap:20px;align-items:center;margin-top:16px;color:var(--cia)">{ico("inseto", 64, 1.2)}'
            f'<div style="flex:1"><div class="linha" style="margin-top:0"><span>vida</span><b class="num">{e[1]:g}</b></div>'
            f'<div class="med" style="margin-top:6px"><i style="width:{min(1, e[1] / 60) * 100:.0f}%;background:var(--br)"></i></div>'
            f'<div class="linha"><span>de frente</span><b class="num">{round(e[1] / (12 * e[2]))} balas</b></div>'
            f'<div class="med" style="margin-top:6px"><i style="width:{min(1, fr) * 100:.0f}%;background:var(--lar)"></i></div>'
            f'<div class="linha"><span>por trás</span><b class="num">{round(e[1] / (12 * e[3]))} balas</b></div>'
            f'<div class="med" style="margin-top:6px"><i style="width:{min(1, co) * 100:.0f}%;background:var(--cia)"></i></div>'
            f'</div></div><p>{e[5]}</p></div>')


def card_projeto(p, x, y, w=420):
    aberto = p[0] in ABERTOS
    b = [bb for bb, _ in BIOMAS if p[4] in ACHADOS[bb][3:] or p[4] in MARCOS[bb][1:]]
    onde = NOME_LUGAR.get(p[4], p[4]) + (f" · {b[0]}" if b else " · todo planeta")
    return (f'<div class="card abs" style="left:{x}px;top:{y}px;width:{w}px">'
            f'<div class="tipo fino" style="color:var(--ouro)">projeto da Terra · {"aberto" if aberto else "fechado"}</div>'
            f'<h2>{p[1]}</h2><div style="display:flex;gap:20px;align-items:center;margin-top:16px;'
            f'color:{"var(--ouro)" if aberto else "var(--ap)"}">{ico(p[0], 64, 1.2)}'
            f'<div style="flex:1;font-size:19px;color:var(--br)">{p[2]}</div></div>'
            f'<div class="linha"><span style="display:flex;gap:8px;align-items:center">{ico(p[4], 20, 1.6)}{onde}</span>'
            f'<b class="num">{p[3]}</b></div></div>')


def card_lugar(b, t, x, y, w=420):
    n = POR_BIOMA.get(b, {}).get(t, 0)
    pj = [p for p in PROJETOS if p[4] == t]
    rel = (f'<div class="linha"><span style="display:flex;gap:8px;align-items:center;color:var(--ouro)">'
           f'{ico(pj[0][0], 20, 1.6)}{pj[0][1]}</span></div>') if pj else ""
    return (f'<div class="card abs" style="left:{x}px;top:{y}px;width:{w}px">'
            f'<div class="tipo fino">{"marco" if t in MARCOS[b] else "achado"} · {b}</div><h2>{NOME_LUGAR[t]}</h2>'
            f'<div style="display:flex;gap:20px;align-items:center;margin-top:16px;color:var(--br)">{ico(t, 64, 1.2)}'
            f'<div class="num" style="font-size:40px;font-weight:300">{n}<span style="font-size:16px;color:var(--fr)"> estudados</span></div></div>'
            f'{rel}</div>')


def secao(texto, x, y):
    return f'<div class="abs fino" style="left:{x}px;top:{y}px;font-size:15px;color:var(--lar)">{texto}</div>'


def planetas_mini(x, y):
    s = [f'<div class="abs" style="left:{x}px;top:{y}px;display:flex;gap:26px">']
    for nome, b, est, xp, fim in PLANETAS:
        cor = {"estudado": "var(--ouro)", "perdido": "var(--ver)", "em curso": "var(--br)"}[fim]
        s.append(f'<div style="display:flex;gap:10px;align-items:center">'
                 f'<div style="width:26px;height:26px;border-radius:13px;background:{COR_BIOMA[b]};box-shadow:0 0 0 2px {cor}"></div>'
                 f'<div><div style="font-size:16px">{nome}</div><div class="num" style="font-size:13px;color:var(--fr)">'
                 f'{est} estudos · {xp}</div></div></div>')
    s.append("</div>")
    return "".join(s)


# ---------------------------------------------------------------- A. A coleção

def a_colecao():
    c = [cabeca()]
    # as espécies: uma fileira de dez
    c.append(secao("espécies · 5 de 10", 110, 190))
    c.append('<div class="abs" style="left:110px;top:222px;display:flex;gap:6px">')
    for k, e in enumerate(ESPECIES):
        c.append(tile_especie(e, 92, sel=(k == 3)))
    c.append("</div>")
    # os lugares por bioma
    c.append(secao("lugares estudados", 110, 380))
    for k, (b, cor) in enumerate(BIOMAS):
        y = 412 + k * 56
        c.append(f'<div class="abs" style="left:110px;top:{y}px;display:flex;align-items:center;gap:8px">'
                 f'<div style="width:22px;height:22px;border-radius:11px;background:{cor}"></div>'
                 f'<div style="width:90px;font-size:16px;color:var(--fr)">{b}</div>')
        for t in ACHADOS[b] + MARCOS[b]:
            c.append(tile_lugar(b, t))
        c.append("</div>")
    # os projetos: 13 ícones
    c.append(secao("projetos da Terra · 6 de 13", 110, 650))
    c.append('<div class="abs" style="left:110px;top:680px;display:flex;gap:0">')
    for p in PROJETOS:
        c.append(tile_projeto(p, 32, larg=70))
    c.append("</div>")
    c.append(planetas_mini(110, 790))
    c.append(card_especie(ESPECIES[3], 1110, 200))
    c.append('<div class="abs fino" style="left:1110px;top:560px;font-size:13px;color:var(--fr);width:420px">'
             'as setas andam pelas espécies, pelos lugares e pelos projetos; o card mostra o escolhido</div>')
    return pagina("".join(c))


# ---------------------------------------------------------------- B. Os quatro planetas

def b_planetas():
    c = [cabeca()]
    x0, larg = 110, 250
    for k, (b, cor) in enumerate(BIOMAS):
        x = x0 + k * (larg + 16)
        foi = [p for p in PLANETAS if p[1] == b]
        c.append(f'<div class="abs" style="left:{x}px;top:190px;width:{larg}px;height:470px;background:rgba(14,16,18,.45);'
                 f'border-radius:8px;padding:18px">')
        c.append(f'<div style="display:flex;align-items:center;gap:14px"><div style="width:58px;height:58px;border-radius:29px;'
                 f'background:radial-gradient(circle at 35% 35%,{cor},#111 90%)"></div><div><div class="fino" style="font-size:18px">{b}</div>'
                 f'<div style="display:flex;gap:6px;margin-top:6px">')
        for p in foi:
            cc = {"estudado": "var(--ouro)", "perdido": "var(--ver)", "em curso": "var(--br)"}[p[4]]
            c.append(f'<i style="width:10px;height:10px;border-radius:5px;background:{cc}"></i>')
        if not foi:
            c.append('<i style="width:10px;height:10px;border-radius:5px;border:1px solid var(--ap)"></i>')
        c.append("</div></div></div>")
        # os achados do bioma: os três de todo planeta em cima, os dois só dele com o projeto embaixo, o marco
        c.append('<div style="display:flex;justify-content:space-between;margin-top:26px">')
        for t in ACHADOS[b][:3]:
            c.append(tile_lugar(b, t, 28, 68))
        c.append("</div>")
        c.append('<div style="display:flex;justify-content:space-around;margin-top:22px">')
        for t in ACHADOS[b][3:]:
            pj = [p for p in PROJETOS if p[4] == t][0]
            aberto = pj[0] in ABERTOS
            sel = (b == "deserto" and t == "vidro")
            c.append(f'<div style="display:flex;flex-direction:column;align-items:center">{tile_lugar(b, t, 34, 80)}'
                     f'<div style="width:2px;height:18px;background:{"var(--ouro)" if aberto else "var(--ap)"}"></div>'
                     f'{tile_projeto(pj, 30, sel=sel, larg=60)}</div>')
        c.append("</div>")
        c.append('<div style="display:flex;justify-content:space-around;margin-top:18px">')
        for t in MARCOS[b]:
            c.append(tile_lugar(b, t, 34, 80))
        c.append("</div></div>")
    # os projetos de todo planeta e as espécies embaixo
    c.append(secao("de todo planeta", 110, 680))
    c.append('<div class="abs" style="left:110px;top:706px;display:flex">')
    for p in PROJETOS[:6]:
        c.append(tile_projeto(p, 28, larg=60))
    c.append("</div>")
    c.append(secao("espécies · 5 de 10", 520, 680))
    c.append('<div class="abs" style="left:520px;top:706px;display:flex;gap:2px">')
    for e in ESPECIES:
        c.append(tile_especie(e, 66))
    c.append("</div>")
    c.append(card_projeto(PROJETOS[6], 1180, 190, 370))
    return pagina("".join(c))


# ---------------------------------------------------------------- C. As páginas

ABAS = [("inseto", "espécies"), ("lugar", "lugares"), ("terra", "projetos")]


def abas(ativa):
    s = ['<div class="abs" style="left:110px;top:190px;display:flex;gap:10px">']
    for k, (ic, nome) in enumerate(ABAS):
        on = k == ativa
        s.append(f'<div style="display:flex;gap:10px;align-items:center;padding:10px 18px;border-bottom:3px solid '
                 f'{"var(--lar)" if on else "transparent"};color:{"var(--br)" if on else "var(--fr)"}">{ico(ic, 26)}'
                 f'<span class="fino" style="font-size:15px">{nome}</span></div>')
    s.append("</div>")
    return "".join(s)


def c_paginas():
    c = [cabeca(), abas(0)]
    c.append('<div class="abs" style="left:110px;top:280px;display:grid;grid-template-columns:repeat(5,150px);gap:26px 10px">')
    for k, e in enumerate(ESPECIES):
        c.append(f'<div style="height:150px;display:flex;align-items:center;justify-content:center;background:rgba(14,16,18,.45);'
                 f'border-radius:8px" class="{"sel" if k == 3 else ""}">{tile_especie(e, 120)}</div>')
    c.append("</div>")
    c.append(card_especie(ESPECIES[3], 1000, 280, 480))
    c.append(planetas_mini(110, 800))
    return pagina("".join(c))


def c_paginas_2():
    c = [cabeca(), abas(2)]
    c.append('<div class="abs" style="left:110px;top:280px;display:grid;grid-template-columns:repeat(5,150px);gap:18px 10px">')
    for k, p in enumerate(PROJETOS):
        aberto = p[0] in ABERTOS
        c.append(f'<div style="height:110px;display:flex;flex-direction:column;align-items:center;justify-content:center;'
                 f'background:rgba(14,16,18,.45);border-radius:8px" class="{"sel" if k == 6 else ""}">'
                 f'{tile_projeto(p, 40, larg=80)}'
                 f'<div style="display:flex;gap:5px;align-items:center;color:{"var(--fr)" if aberto else "var(--ap)"}">'
                 f'{ico(p[4], 16, 1.8)}</div></div>')
    c.append("</div>")
    c.append(card_projeto(PROJETOS[6], 1000, 280, 480))
    return pagina("".join(c))


CAMINHOS = [
    ("a_colecao", "A. A coleção", "Tudo numa tela, em faixas de ícones: as espécies, os lugares por bioma e os projetos. "
     "As setas andam por elas, e o card à direita mostra o escolhido.", [a_colecao]),
    ("b_planetas", "B. Os quatro planetas", "Uma coluna por bioma: os planetas que as sondas visitaram (os pontos), os "
     "achados, e os dois só dele ligados ao projeto que abrem, e os marcos. Embaixo, os projetos de todo planeta e as "
     "espécies. O card abre ao lado do escolhido.", [b_planetas]),
    ("c_paginas", "C. As páginas", "Três páginas por ícone (as espécies, os lugares, os projetos), uma de cada vez, com "
     "itens grandes. O card à direita mostra o escolhido.", [c_paginas, c_paginas_2]),
]


def foto(html, png):
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--virtual-time-budget=1500", "--screenshot=" + png,
                    f"--window-size={W},{H}", "file://" + html], check=True, capture_output=True)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    blocos = []
    for nome, titulo, desc, funcs in CAMINHOS:
        imgs = []
        for k, f in enumerate(funcs):
            base = os.path.join(SAIDA, nome + ("" if k == 0 else "_%d" % (k + 1)))
            open(base + ".html", "w").write(f())
            foto(base + ".html", base + ".png")
            imgs.append(os.path.basename(base) + ".png")
            print("RASCUNHO", base + ".png")
        blocos.append((titulo, desc, imgs))
    # a folha: os três caminhos, um embaixo do outro (o C com as duas páginas lado a lado)
    cab = ("<!DOCTYPE html><html><head><meta charset='utf-8'><style>*{margin:0;padding:0;box-sizing:border-box}"
           "body{background:#16191e;color:#eee;font-family:'Avenir Next';padding:30px;width:1700px}"
           "h1{font-size:34px;font-weight:600}h2{font-size:26px;font-weight:600;color:#ff9a3c;margin:30px 0 6px}"
           "p{font-size:17px;color:#bbb;margin-top:4px;max-width:1500px}.l{display:flex;gap:16px;margin-top:10px}"
           "img{display:block;border-radius:6px}</style></head><body>")
    corpo = ("<h1>O arquivo da Terra: três caminhos com menos texto</h1><p>O retorno dele: a tela do arquivo está textual "
             "e cansativa. Nos três, ficam na tela só ícones e medidores; o texto fica no card do item escolhido (as setas "
             "andam pelos itens, como no menu das melhorias). A seleção está no Couraçado (A e C) e na Lente de vidro de "
             "raio (B e C, a página dos projetos).</p>")
    for titulo, desc, imgs in blocos:
        corpo += f"<h2>{titulo}</h2><p>{desc}</p><div class='l'>"
        larg = 1640 if len(imgs) == 1 else 812
        for i in imgs:
            corpo += f"<img src='{i}' width='{larg}' height='{larg * 9 // 16}'>"
        corpo += "</div>"
    h = os.path.join(SAIDA, "folha.html")
    open(h, "w").write(cab + corpo + "</body></html>")
    alto = 140 + 3 * 120 + 2 * 923 + 457
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--virtual-time-budget=1500",
                    "--screenshot=" + os.path.join(SAIDA, "folha.png"), f"--window-size=1700,{alto}", "file://" + h],
                   check=True, capture_output=True)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
