#!/usr/bin/env python3
"""Os rascunhos 2D do HUD e dos menus (docs/VISUAL-HUD.md §5): três caminhos, cada um com a mesma tela da luta, o
mesmo menu do conserto e das melhorias e a mesma tela do fim.

- A. Telemetria: o instrumento da sonda (chapas chanfradas, réguas, números de largura fixa).
- B. Relatório: o arquivo da missão (papel escuro, etiquetas, carimbos, texto datilografado; o HUD bem discreto).
- C. A mente: o que o drone vê (holograma ciano, linhas finas, cantos curvos, brilho).

Os fundos são fotos do jogo sem o HUD (`--foto-sonda --telas` grava `tools/capturas/telas/fundo_luta.png` e
`fundo_calma.png`); os botões são os do jogo (`assets/ui/botoes/`). As letras são as do Mac, no lugar das letras
livres (OFL) que o jogo usaria; baixar a letra espera o OK dele.

Saída em tools/capturas/rascunhos_hud/: a_luta.png ... c_fim.png, caminho_a.png (as três de cada caminho) e
folha.png (as nove).

    python3 tools/rascunhos_hud.py
"""
import math
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_hud")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
BOT = "../../../assets/ui/botoes/"
FUNDO = "../telas/"
W, H = 1600, 900

# ---------------------------------------------------------------------------------------------------------------
# Os dados (os do jogo: as melhorias e os custos de ModoSonda.MELHORIAS e ArquivoTerra.PROJETOS, os botões de
# Botoes.ACOES; os números da luta e do fim são de uma partida inventada)
# ---------------------------------------------------------------------------------------------------------------

ESTUDO = {"lugar": "um cristal de veio", "nivel": 2, "frac": 0.56, "resta": "35 s", "n": 7}
ONDA = {"n": 3, "de": 4, "vivos": 142, "chega": 50, "rumo": "nordeste", "dist": "87 m"}
SONDA = {"vida": 840, "max": 1200, "corpo": 1}
DRONE = {"vida": 0.82, "estado": "estudando", "dist": "12 m"}
RUMO = 20  # para onde a câmera olha (graus)
MARCAS = [  # na bússola: rumo, tipo, distância, tamanho (para a horda)
    {"rumo": 24, "tipo": "lugar", "dist": "12 m"},
    {"rumo": 52, "tipo": "onda", "dist": "87 m", "n": 50, "larg": 24},
    {"rumo": 298, "tipo": "onda", "dist": "64 m", "n": 18, "larg": 12},
    {"rumo": 340, "tipo": "ninho", "dist": "180 m"},
    {"rumo": 205, "tipo": "base", "dist": "240 m"},
]
NA_HORDA = [("Corredor", 96), ("Saltador", 30), (None, 12), (None, 4)]  # None: espécie ainda não lida (só pelo estudo △)

# as armas na luta: ícone, nome, botão, medidor, nota
ARMAS = [
    ("metralhadora", "Metralhadoras ×2", "r2", ("calor", 0.42), "calor 42%"),
    ("foguetes", "Foguetes", "r1", ("pips", 8, 12), "reserva 24"),
    ("canhao", "Canhão", "l2", ("carga", 1.0), "30 obuses"),
    ("morteiro", "Morteiro", "l1", ("pips", 4, 6), "reserva 12"),
    ("lanca_chamas", "Lança-chamas", "o", ("barra", 0.7), "reserva 24 s"),
    ("pancada", "Pancada", "quad", ("carga", 0.6), "recarrega"),
]
# as ordens da cruz: botão, ícone, nome, estado, medidor (0..1), aceso
ORDENS = [
    ("cima", "apoio", "Apoio", "lutando · 29%", 0.29, True),
    ("esq", "pulso", "Pulso", "pronto", 1.0, False),
    ("baixo", "minas", "Minas", "6 de 6", 1.0, False),
    ("dir", "aranha", "Aranha", "cravada · 100%", 1.0, True),
]

XP = 280
# as melhorias, com o estado da partida inventada: instalada, a caminho, ou o custo
MELHORIAS = [
    ("armas", "metralhadora2", "Segunda metralhadora", 150, "a outra metralhadora rotativa, do lado da primeira", "instalada"),
    ("armas", "foguetes", "Foguetes", 250, "segure R1: a rajada de 12 das caixas da torre", "instalada"),
    ("armas", "canhao", "Canhão", 300, "L2: um tiro pesado onde está a mira", ""),
    ("armas", "morteiro", "Morteiro", 300, "segure L1: mostra onde cai; solte: seis tubos", ""),
    ("armas", "minas", "Minas", 200, "↓ solta uma embaixo da sonda; leva seis", "instalada"),
    ("armas", "lanca_chamas", "Lança-chamas", 250, "segure ○: jato curto que queima quem chega", ""),
    ("armas", "aranha", "Torre de guarda aranha", 350, "→ desce, anda até a mira e crava", "instalada"),
    ("armas", "apoio", "Drones de apoio", 300, "↑ dois drones lutam no alto um tempo", "instalada"),
    ("corpo", "blindagem", "Blindagem", 150, "metade a mais de vida no corpo", "instalada"),
    ("corpo", "pernas", "Pernas rápidas", 150, "anda a 4,6 m/s em vez de 3,4 e vira mais rápido", ""),
    ("corpo", "corrida", "Marcha de corrida", 200, "analógico até o fim, para a frente: corre a 7 m/s", "a caminho"),
    ("drone", "pulso", "Pulso do drone", 300, "← anel de choque em volta do drone", "instalada"),
    ("drone", "drone_forte", "Drone reforçado", 200, "metade a mais de vida no drone escaneador", ""),
    ("drone", "escaner_rapido", "Escâner rápido", 250, "o estudo leva um quarto a menos de tempo", ""),
    ("projetos", "casco", "Casco das sondas antigas", 200, "+25% de vida no corpo", ""),
    ("projetos", "tripe", "Tripé firme", 250, "as mordidas tiram 15% menos do corpo", ""),
    ("projetos", "cheiro", "Cheiro de ninho", 150, "os bandos da noite vêm com metade dos insetos", "instalada"),
    ("projetos", "pontos_fracos", "Pontos fracos", 250, "+15% de dano das metralhadoras", "fechado:uma ossada grande"),
    ("projetos", "bateria", "Bateria de cristal", 200, "+25% de vida no drone", "fechado:um cristal de veio"),
    ("projetos", "solda", "Solda de resina", 150, "o conserto e a reposição na metade do tempo", "fechado:uma poça de resina"),
]
ESCOLHIDA = "lanca_chamas"
PARTES = {"armas": "ARMAS", "corpo": "CORPO", "drone": "DRONE", "projetos": "PROJETOS DA TERRA"}
CONSERTO = {"vida": "840 de 1200", "repor": "4 foguetes, 6 minas"}

FIM = {
    "planeta": "Ssaethira IV", "bioma": "alagado", "tempo": "52 min 10 s", "estudos": 9, "xp": "3.450",
    "insetos": "2.871", "corpos": 3, "hora": "dia 3 · 14h32",
    "especies": ["Corredor", "Saltador", "Couraçado"],
    "projetos": ["Tripé firme", "Casco das sondas antigas"],
    "lugares": [("pedra", "pedra marcada", 3), ("ninho", "ninho abandonado", 2), ("ossada", "ossada", 2),
                ("sonda", "sonda antiga", 1), ("resina", "poça de resina", 1)],
    # a linha do tempo: minuto de cada estudo (nível) e de cada corpo perdido
    "linha": [(3, 1), (8, 1), (13, 2), (19, 1), (24, 2), (30, 2), (37, 3), (44, 2), (51, 3)],
    "perdas": [17, 33, 46],
}

# ---------------------------------------------------------------------------------------------------------------
# Os ícones (traço, 24×24), desenhados à mão para o rascunho
# ---------------------------------------------------------------------------------------------------------------

ICONES = {
    "metralhadora": '<rect x="2.5" y="8.5" width="8" height="7" rx="1"/><path d="M10.5 10h10M10.5 12h10M10.5 14h10M5 15.5v3"/>',
    "metralhadora2": '<rect x="2" y="4" width="7" height="6" rx="1"/><path d="M9 6h12M9 8h12"/><rect x="2" y="14" width="7" height="6" rx="1"/><path d="M9 16h12M9 18h12"/>',
    "foguetes": '<path d="M3 6.5h12l5 2.5-5 2.5H3z"/><path d="M3 13.5h12l5 2.5-5 2.5H3z"/><path d="M6 6.5v5M6 13.5v5"/>',
    "canhao": '<rect x="2" y="9" width="7" height="8" rx="1.2"/><path d="M9 10.5l12-2.5v7l-12-1"/><path d="M4 17v3h4"/>',
    "morteiro": '<path d="M3 21h9"/><path d="M5.5 21l4-8.5 3 1.5-2.5 7"/><path d="M12 9.5c2.2-5.5 7-5.5 9 .5" stroke-dasharray="2 2.2"/><circle cx="21" cy="12" r="1.1"/>',
    "minas": '<path d="M4.5 17.5a7.5 7.5 0 0 1 15 0z"/><path d="M12 6v3.5M6.2 8.2l2 2.6M17.8 8.2l-2 2.6M2.5 17.5h19"/>',
    "lanca_chamas": '<rect x="2" y="11" width="9" height="4.5" rx="1"/><path d="M11 13.2h2.5"/><path d="M13.5 13.2c3-3.6 5-2.6 7-6-.8 3 1.4 4.3.3 7.2-1 3-4.3 4-7.3 1.9"/>',
    "pancada": '<path d="M12 2.5l1.8 5.6 5.7-2-3 5 5 2.8-5.8.9.9 5.8-4.6-3.6-3.8 4.6-.9-5.8-5.8-.9 5-2.8-3-5 5.7 2z"/>',
    "aranha": '<circle cx="12" cy="12" r="3.4"/><path d="M12 8.6V5.5M9.2 10.2L4.5 6.2 3.3 9M14.8 10.2l4.7-4 1.2 2.8M8.6 12.2H3.2L2 15M15.4 12.2h5.4L22 15M9.4 14.3l-4 4v2.7M14.6 14.3l4 4v2.7"/>',
    "apoio": '<rect x="8" y="10" width="8" height="5" rx="1.6"/><path d="M8 12.5H4.5M16 12.5h3.5M2 9.5h5M17 9.5h5M4.5 9.5v3M19.5 9.5v3M12 15v3.5"/>',
    "pulso": '<circle cx="12" cy="12" r="2.2"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="9.8" stroke-dasharray="3 2.4"/>',
    "blindagem": '<path d="M12 2.8l8 3v6.2c0 5-3.6 8.2-8 9.4-4.4-1.2-8-4.4-8-9.4V5.8z"/><path d="M8 10.5h8M8 14.5h8"/>',
    "pernas": '<path d="M7 3l3.5 7.5-3 6.5 2 4M10.5 10.5l6 3.2 1.8 7"/><path d="M15.5 4h5.5M17 7.5h4"/>',
    "corrida": '<path d="M3 6l6 6-6 6M10 6l6 6-6 6M17 6l4 6-4 6"/>',
    "drone_forte": '<rect x="5" y="9" width="10" height="6" rx="1.8"/><path d="M5 12H2M15 12h3M1 8h4M15 8h4M10 15v3"/><path d="M20 15v6M17 18h6"/>',
    "escaner_rapido": '<rect x="8" y="2.5" width="8" height="5" rx="1.5"/><path d="M12 7.5L4.5 20.5h15z" stroke-dasharray="2.2 1.8"/><path d="M9 15.5h6"/>',
    "conserto": '<path d="M15 2.8a5 5 0 0 0-4.4 7.1l-7.4 7.4 3.5 3.5 7.4-7.4a5 5 0 0 0 7.1-4.4l-3 1.3-2.3-2.3z"/>',
    "casco": '<path d="M12 2.5l8.5 4.8v9.4L12 21.5l-8.5-4.8V7.3z"/><path d="M12 7.5v9M7.6 10l8.8 4.5"/>',
    "tripe": '<circle cx="12" cy="5" r="2.2"/><path d="M12 7.2V11M12 11L5 21.5M12 11l7 10.5M12 11v10.5"/>',
    "cheiro": '<path d="M6 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9M12 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9M18 21c-2.4-3 2.4-5 0-8.5s2.4-5.5 0-9"/>',
    "pontos_fracos": '<circle cx="12" cy="12" r="7"/><path d="M12 2v6M12 16v6M2 12h6M16 12h6"/><circle cx="12" cy="12" r="1"/>',
    "bateria": '<rect x="5.5" y="5" width="13" height="16.5" rx="1.6"/><path d="M9 2.5h6M12.8 8.5l-2.6 4.6h3.6l-2.6 4.6"/>',
    "solda": '<path d="M3.5 20.5l8-8"/><path d="M11.5 12.5l3-3 3 3-3 3z"/><path d="M18.5 5.5l2-2M19.5 9h3M15 4.5V1.5"/>',
    "drone": '<rect x="6" y="8" width="12" height="7.5" rx="2.4"/><circle cx="12" cy="11.8" r="2"/><path d="M6 11H2.5M18 11h3.5M1 7.5h5M18 7.5h5M9 15.5l-1 3M15 15.5l1 3"/>',
    "lugar": '<path d="M12 2.5l7 9.5-7 9.5-7-9.5z"/><circle cx="12" cy="12" r="2"/>',
    "base": '<path d="M3 20.5V10l9-6.3 9 6.3v10.5z"/><path d="M9 20.5v-6h6v6"/>',
    "ninho": '<ellipse cx="12" cy="15.5" rx="8.5" ry="5"/><path d="M5.5 13.5c2.2-6.5 10.8-6.5 13 0"/><circle cx="12" cy="15" r="1.6"/>',
    "inseto": '<ellipse cx="12" cy="14.5" rx="3.6" ry="5.6"/><circle cx="12" cy="6.4" r="2.4"/><path d="M8.6 11.5L3.5 8.5M8.4 15l-5 1M8.8 18.2l-4 3M15.4 11.5l5.1-3M15.6 15l5 1M15.2 18.2l4 3"/>',
    "desconhecido": '<ellipse cx="12" cy="14.5" rx="3.6" ry="5.6" stroke-dasharray="2 2"/><circle cx="12" cy="6.4" r="2.4" stroke-dasharray="2 2"/><path d="M10.6 13a1.5 1.5 0 1 1 2.2 1.3c-.6.4-.8.8-.8 1.4M12 18.2v.2"/>',
    "pedra": '<path d="M4 20.5l2-9 6-7 6 4 2 12z"/><path d="M9 12l3-2 3 3M10 16h5"/>',
    "ossada": '<path d="M4 20c2-8 6-12 16-14"/><path d="M7 14.5l-3-2M9.5 11l-2.5-3M13 8.6l-1.6-3.3M16.6 7.2l-.6-3.4"/>',
    "cristal": '<path d="M12 2.5l4 6-4 13-4-13z"/><path d="M8 8.5h8M5 21.5l2.5-8M19 21.5l-2.5-8"/>',
    "sonda": '<rect x="7" y="4.5" width="10" height="7" rx="1"/><path d="M9 11.5L4 20.5M15 11.5l5 9M12 11.5v9M10 2v2.5"/>',
    "resina": '<path d="M3 17c2-3 5-4 9-4s7 1 9 4c-2 3-5 4-9 4s-7-1-9-4z"/><path d="M12 4c2 3 3 4.5 3 6a3 3 0 0 1-6 0c0-1.5 1-3 3-6z"/>',
    "terra": '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
    "check": '<path d="M5 12.5l4.5 4.5L19 7"/>',
    "cadeado": '<rect x="5" y="10.5" width="14" height="10" rx="1.5"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/>',
    "caminho": '<path d="M3 12h13M12 7l5 5-5 5"/><path d="M20 5v14" stroke-dasharray="2 2"/>',
}


def ico(nome, tam=24, sw=1.8, cls="ico", estilo=""):
    return (f'<svg class="{cls}" width="{tam}" height="{tam}" viewBox="0 0 24 24" fill="none" stroke="currentColor" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round" style="{estilo}">{ICONES[nome]}</svg>')


def ico_svg(nome, x, y, tam, cor, sw=1.6):
    """O ícone dentro de um <svg> maior (centro em x, y)."""
    s = tam / 24.0
    return (f'<g transform="translate({x - tam / 2:.1f},{y - tam / 2:.1f}) scale({s:.3f})" fill="none" stroke="{cor}" '
            f'stroke-width="{sw / s:.2f}" stroke-linecap="round" stroke-linejoin="round">{ICONES[nome]}</g>')


def bt(nome, tam=22, cls="bt"):
    return f'<img class="{cls}" src="{BOT}{nome}.png" width="{tam}" height="{tam}">'


def rel(rumo):
    """O rumo relativo à câmera, de -180 a 180."""
    return (rumo - RUMO + 540) % 360 - 180


CARDEAIS = [(0, "N"), (45, "NE"), (90, "L"), (135, "SE"), (180, "S"), (225, "SO"), (270, "O"), (315, "NO")]


def pagina(css, corpo, fundo, filtro=""):
    return f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:{W}px;height:{H}px;overflow:hidden;background:#000}}
.tela{{position:absolute;inset:0;width:{W}px;height:{H}px;overflow:hidden}}
.fundo{{position:absolute;inset:-20px;background:url({FUNDO}{fundo}) center/{W}px {H}px no-repeat;{filtro}}}
.abs{{position:absolute}}
.bt{{display:inline-block;vertical-align:middle}}
.ico{{display:inline-block;vertical-align:middle;flex:none}}
{css}
</style></head><body><div class="tela"><div class="fundo"></div>{corpo}</div></body></html>"""


# ===============================================================================================================
# A. Telemetria
# ===============================================================================================================

CSS_A = """
:root{--g:rgba(14,16,18,.80);--g2:rgba(14,16,18,.90);--br:#E9EDF0;--fr:rgba(233,237,240,.55);--lar:#F28C28;
--cia:#4CD4FF;--ver:#FF4B3E;--ouro:#E3BF63;--linha:rgba(233,237,240,.16)}
body{font-family:"Avenir Next Condensed";color:var(--br)}
.ch{clip-path:polygon(12px 0,100% 0,100% calc(100% - 12px),calc(100% - 12px) 100%,0 100%,0 12px);background:var(--g)}
.ch2{clip-path:polygon(8px 0,100% 0,100% calc(100% - 8px),calc(100% - 8px) 100%,0 100%,0 8px)}
.rot{font-family:"DIN Condensed";font-weight:bold;letter-spacing:.12em;text-transform:uppercase;font-size:15px;line-height:1}
.num{font-family:"DIN Alternate";font-weight:bold;font-variant-numeric:tabular-nums}
.faixa{position:absolute;left:0;top:0;bottom:0;width:4px}
.regua{position:relative;height:10px;background:rgba(255,255,255,.08)}
.regua .enche{position:absolute;left:0;top:0;bottom:0}
.regua:after{content:"";position:absolute;inset:0;background:repeating-linear-gradient(90deg,transparent 0 calc(10% - 1px),rgba(0,0,0,.55) calc(10% - 1px) 10%)}
.mira{position:absolute;left:788px;top:438px;width:24px;height:24px}
.ponto{display:inline-block;width:7px;height:10px;margin-right:2px;background:rgba(255,255,255,.14)}
.ponto.c{background:var(--br)}
.tile{position:absolute;background:var(--g);padding:7px 10px 8px 12px}
.sel{outline:2px solid var(--lar);outline-offset:-2px}
"""


def regua_a(frac, cor, alto=10, extra=""):
    return (f'<div class="regua" style="height:{alto}px;{extra}"><div class="enche" style="width:{frac * 100:.0f}%;'
            f'background:{cor}"></div></div>')


def medidor_a(m):
    if m[0] == "pips":
        return "".join(f'<span class="ponto{" c" if i < m[1] else ""}"></span>' for i in range(m[2]))
    if m[0] == "calor":
        return regua_a(m[1], "linear-gradient(90deg,#E9EDF0,#F28C28 70%,#FF4B3E)", 8)
    if m[0] == "carga":
        cor = "var(--br)" if m[1] >= 1.0 else "rgba(233,237,240,.45)"
        return regua_a(m[1], cor, 8)
    return regua_a(m[1], "var(--lar)", 8)


def bussola_a(x0, y0, w):
    px = w / 180.0
    meio = x0 + w / 2
    h = []
    # as marcas da régua (cada 5°) e os cardeais
    for g in range(-90, 91, 5):
        x = meio + g * px
        alto = 10 if g % 15 == 0 else 5
        h.append(f'<div class="abs" style="left:{x:.0f}px;top:{y0 + 34 - alto}px;width:1px;height:{alto}px;background:rgba(233,237,240,.45)"></div>')
    for gr, nome in CARDEAIS:
        r = rel(gr)
        if abs(r) <= 86:
            x = meio + r * px
            cor = "var(--lar)" if nome == "N" else "var(--br)"
            h.append(f'<div class="abs rot" style="left:{x - 20:.0f}px;width:40px;text-align:center;top:{y0 + 8}px;font-size:16px;color:{cor}">{nome}</div>')
    # o rumo no meio
    h.append(f'<div class="abs" style="left:{meio - 6}px;top:{y0 + 38}px;width:0;height:0;border-left:6px solid transparent;'
             f'border-right:6px solid transparent;border-bottom:8px solid var(--br)"></div>')
    h.append(f'<div class="abs num" style="left:{meio - 22}px;width:44px;text-align:center;top:{y0 + 50}px;font-size:13px;color:var(--fr)">{RUMO:03d}°</div>')
    # as marcas: a horda em barras vermelhas embaixo da régua, os lugares em cima; a distância fora da régua
    for m in MARCAS:
        r = rel(m["rumo"])
        fora = abs(r) > 88
        x = meio + max(-88, min(88, r)) * px
        if m["tipo"] == "onda":
            lw = m["larg"] * px
            h.append(f'<div class="abs" style="left:{x - lw / 2:.0f}px;top:{y0 + 36}px;width:{lw:.0f}px;height:6px;background:var(--ver)"></div>')
            h.append(f'<div class="abs num" style="left:{x - 40:.0f}px;width:80px;text-align:center;top:{y0 + 62}px;font-size:13px;color:var(--ver)">{m["n"]} · {m["dist"]}</div>')
            continue
        cor = {"lugar": "var(--cia)", "base": "var(--br)", "ninho": "var(--fr)"}[m["tipo"]]
        nome = {"lugar": "lugar", "base": "base", "ninho": "ninho"}[m["tipo"]]
        seta = ""
        if fora:
            lado = x0 - 74 if r < 0 else x0 + w + 10
            h.append(f'<div class="abs num" style="left:{lado:.0f}px;top:{y0 + 14}px;font-size:13px;color:{cor}">{"◀ " if r < 0 else ""}{nome} {m["dist"]}{" ▶" if r > 0 else ""}</div>')
            continue
        h.append(f'<div class="abs" style="left:{x - 9:.0f}px;top:{y0 - 2}px;color:{cor}">{ico(nome, 18, 2)}</div>')
        if m["tipo"] != "lugar":
            lado = "left" if r < 0 else "right"
            h.append(f'<div class="abs num" style="{lado}:{(W - x - 12) if lado == "right" else (x + 12):.0f}px;top:{y0 + 1}px;font-size:12px;color:{cor}">{seta}{m["dist"]}</div>'
                     if False else
                     f'<div class="abs num" style="left:{x - 30:.0f}px;width:60px;text-align:center;top:{y0 + 62}px;font-size:12px;color:{cor}">{seta}{m["dist"]}</div>')
        else:
            h.append(f'<div class="abs num" style="left:{x + 10:.0f}px;top:{y0 + 1}px;font-size:13px;color:{cor}">{m["dist"]}</div>')
    return "".join(h)


def luta_a():
    c = []
    # a missão (em cima à esquerda): o estudo e a horda
    c.append(f'''<div class="abs ch" style="left:24px;top:20px;width:400px;height:118px;padding:12px 16px 0 20px">
      <div class="faixa" style="background:var(--cia)"></div>
      <div style="display:flex;justify-content:space-between;align-items:baseline">
        <span class="rot" style="color:var(--cia)">Estudo nº {ESTUDO["n"]:02d} · nível {ESTUDO["nivel"]}</span>
        <span class="num" style="font-size:20px">{ESTUDO["resta"]}</span></div>
      <div class="rot" style="font-size:28px;letter-spacing:.06em;margin:6px 0 8px">{ESTUDO["lugar"]}</div>
      {regua_a(ESTUDO["frac"], "var(--cia)")}
      <div style="display:flex;justify-content:space-between;margin-top:9px;font-size:15px">
        <span><b class="rot" style="color:var(--ver);font-size:14px">Horda</b>&nbsp; onda {ONDA["n"]} de {ONDA["de"]}</span>
        <span class="num" style="color:var(--fr)">{ONDA["vivos"]} vivos</span></div>
    </div>''')
    # a bússola (no alto, no meio)
    c.append('<div class="abs ch" style="left:500px;top:14px;width:600px;height:46px"></div>')
    c.append(bussola_a(500, 14, 600))
    # o aviso da onda (só enquanto ela chega)
    c.append(f'''<div class="abs ch2" style="left:640px;top:104px;width:320px;height:40px;background:rgba(60,10,8,.82);display:flex;align-items:center;gap:10px;padding-left:16px">
      <span class="faixa" style="background:var(--ver)"></span>
      <span class="rot" style="color:var(--ver);font-size:17px">Onda {ONDA["n"]}</span>
      <span style="font-size:16px">{ONDA["chega"]} insetos · {ONDA["rumo"]}, {ONDA["dist"]}</span></div>''')
    # o drone (em cima à direita)
    segs = "".join(f'<span style="flex:1;height:12px;background:{"var(--cia)" if i < round(DRONE["vida"] * 12) else "rgba(255,255,255,.12)"}"></span>' for i in range(12))
    c.append(f'''<div class="abs ch" style="left:1176px;top:20px;width:400px;height:96px;padding:12px 16px 0 20px">
      <div class="faixa" style="background:var(--cia)"></div>
      <div style="display:flex;justify-content:space-between;align-items:center">
        <span class="rot" style="color:var(--cia)">{ico("drone", 20, 1.8)}&nbsp; Drone escaneador</span>
        <span class="num" style="font-size:26px">{DRONE["vida"] * 100:.0f}%</span></div>
      <div style="display:flex;gap:3px;margin:6px 0 8px">{segs}</div>
      <div style="font-size:15px;color:var(--fr)">{DRONE["estado"]} · a {DRONE["dist"]} da sonda</div></div>''')
    # as espécies na horda (embaixo do drone)
    linhas = "".join(
        f'<div style="display:flex;align-items:center;gap:8px;height:24px;color:{"var(--br)" if n else "var(--fr)"}">'
        f'{ico("inseto" if n else "desconhecido", 18, 1.6)}<span style="flex:1">{n or "não lida"}</span><span class="num">{q}</span></div>'
        for n, q in NA_HORDA)
    c.append(f'''<div class="abs ch" style="left:1336px;top:128px;width:240px;padding:10px 14px 8px 18px">
      <div class="faixa" style="background:var(--ver)"></div>
      <div class="rot" style="margin-bottom:6px">Na horda</div>{linhas}
      <div style="font-size:13px;color:var(--fr);margin-top:4px">△ numa carcaça lê a espécie</div></div>''')
    # a sonda e as armas (embaixo à esquerda)
    vida = SONDA["vida"] / SONDA["max"]
    segs = []
    for i in range(30):
        f = (i + 0.5) / 30
        cor = "var(--br)" if f < vida - 0.04 else ("var(--ver)" if f < vida else "rgba(255,255,255,.10)")
        segs.append(f'<span style="flex:1;height:14px;background:{cor}"></span>')
    cels = []
    for k, (icone, nome, b, m, nota) in enumerate(ARMAS):
        cels.append(f'''<div style="height:52px;padding:6px 0">
          <div style="display:flex;align-items:center;gap:7px;height:22px">{bt(b, 22)}{ico(icone, 20, 1.7)}
            <span style="font-size:16px;font-weight:600;flex:1">{nome}</span></div>
          <div style="display:flex;align-items:center;gap:8px;margin-top:5px;padding-left:2px">
            <div style="flex:1">{medidor_a(m)}</div><span class="num" style="font-size:12px;color:var(--fr);width:72px;text-align:right">{nota}</span></div></div>''')
    c.append(f'''<div class="abs ch" style="left:24px;top:640px;width:500px;height:236px;padding:12px 18px 0 20px">
      <div class="faixa" style="background:var(--br)"></div>
      <div style="display:flex;justify-content:space-between;align-items:baseline">
        <span class="rot" style="font-size:17px">Sonda · corpo {SONDA["corpo"]}</span>
        <span class="num" style="font-size:22px">{SONDA["vida"]} <span style="color:var(--fr);font-size:15px">/ {SONDA["max"]}</span></span></div>
      <div style="display:flex;gap:2px;margin:8px 0 6px">{"".join(segs)}</div>
      <div style="display:grid;grid-template-columns:1fr 1fr;column-gap:22px">{"".join(cels)}</div></div>''')
    # as ordens da cruz (embaixo à direita, fora da sonda)
    cx, cy = 1350, 772
    pos = {"cima": (cx - 70, cy - 112), "baixo": (cx - 70, cy + 44), "esq": (cx - 214, cy - 34), "dir": (cx + 74, cy - 34)}
    for b, icone, nome, estado, f, aceso in ORDENS:
        x, y = pos[b]
        borda = "outline:2px solid var(--cia);outline-offset:-2px;" if aceso else ""
        c.append(f'''<div class="tile ch2" style="left:{x}px;top:{y}px;width:140px;height:68px;{borda}">
          <div style="display:flex;align-items:center;gap:6px">{bt(b, 20)}{ico(icone, 20, 1.7)}<span style="font-size:16px;font-weight:600">{nome}</span></div>
          <div style="font-size:13px;color:{"var(--cia)" if aceso else "var(--fr)"};margin:3px 0 4px">{estado}</div>
          {regua_a(f, "var(--cia)" if aceso else "var(--br)", 4)}</div>''')
    c.append(f'<div class="abs" style="left:{cx - 16}px;top:{cy - 16}px;width:32px;height:32px;opacity:.6">'
             f'<div class="abs" style="left:11px;top:0;width:10px;height:32px;background:var(--br)"></div>'
             f'<div class="abs" style="left:0;top:11px;width:32px;height:10px;background:var(--br)"></div></div>')
    # a mira e o lado da mordida
    c.append('<svg class="mira" viewBox="0 0 24 24" fill="none" stroke="#E9EDF0" stroke-width="1.6"><circle cx="12" cy="12" r="7"/><path d="M12 1v5M12 18v5M1 12h5M18 12h5"/></svg>')
    c.append('<div class="abs" style="left:0;top:300px;width:16px;height:300px;background:linear-gradient(90deg,rgba(255,75,62,.75),transparent)"></div>')
    return pagina(CSS_A, "".join(c), "fundo_luta.png")


def estado_item(m):
    est = m[5]
    if est == "instalada":
        return "instalada"
    if est == "a caminho":
        return "a caminho"
    if est.startswith("fechado"):
        return "fechado"
    return "pode" if XP >= m[3] else "falta"


def menu_a():
    c = []
    c.append('<div class="abs" style="inset:0;background:linear-gradient(180deg,rgba(6,7,8,.55),rgba(6,7,8,.80))"></div>')
    c.append(f'''<div class="abs" style="left:60px;top:38px;right:60px;display:flex;justify-content:space-between;align-items:flex-end;
        border-bottom:1px solid var(--linha);padding-bottom:12px">
      <div><div class="rot" style="font-size:40px;letter-spacing:.08em">Conserto e melhorias</div>
        <div style="font-size:16px;color:var(--fr);margin-top:4px">a sonda parada · os drones da base trazem cada peça</div></div>
      <div style="text-align:right"><div class="rot" style="color:var(--fr)">Experiência</div>
        <div class="num" style="font-size:40px;line-height:1">{XP}</div></div></div>''')

    def cartao(m, x, y, w=360):
        e = estado_item(m)
        sel = m[1] == ESCOLHIDA
        cor_ico = {"instalada": "var(--fr)", "a caminho": "var(--cia)", "fechado": "rgba(233,237,240,.28)"}.get(e, "var(--br)")
        if m[0] == "projetos" and e in ("pode", "falta"):
            cor_ico = "var(--ouro)"
        lado = {
            "instalada": f'<span style="color:var(--fr);font-size:14px">{ico("check", 16, 2.2)} instalada</span>',
            "a caminho": '<span style="color:var(--cia);font-size:14px">a caminho</span>',
            "fechado": f'<span style="color:rgba(233,237,240,.35);font-size:14px">{ico("cadeado", 15, 1.8)}</span>',
            "pode": f'<span class="num" style="color:var(--lar);font-size:20px">{m[3]}</span>',
            "falta": f'<span class="num" style="color:var(--fr);font-size:18px">{m[3]}</span><span style="color:var(--ver);font-size:12px"> falta {m[3] - XP}</span>',
        }[e]
        nome_cor = "rgba(233,237,240,.38)" if e == "fechado" else ("var(--fr)" if e == "instalada" else "var(--br)")
        sub = ""
        if e == "fechado":
            sub = f'<div style="font-size:12px;color:rgba(233,237,240,.38)">abre com o 1º estudo de {m[5].split(":")[1]}</div>'
        return f'''<div class="abs ch2{' sel' if sel else ''}" style="left:{x}px;top:{y}px;width:{w}px;height:58px;background:{"rgba(242,140,40,.16)" if sel else "var(--g)"};
            display:flex;align-items:center;gap:12px;padding:0 14px">
          <span style="color:{cor_ico}">{ico(m[1], 30, 1.6)}</span>
          <div style="flex:1"><div style="font-size:18px;font-weight:600;color:{nome_cor}">{m[2]}</div>{sub}</div>{lado}</div>'''

    def secao(nome, x, y, cor="var(--fr)"):
        return f'<div class="abs rot" style="left:{x}px;top:{y}px;color:{cor}">{nome}</div>'

    colunas = {"armas": (60, 134), "corpo": (446, 134), "drone": (446, 368), "projetos": (832, 330)}
    for parte, (x, y) in colunas.items():
        c.append(secao(PARTES[parte], x, y, "var(--ouro)" if parte == "projetos" else "var(--fr)"))
        yy = y + 24
        for m in MELHORIAS:
            if m[0] == parte:
                c.append(cartao(m, x, yy))
                yy += 66
    # o conserto, em cima dos projetos
    c.append(secao("Conserto e reposição", 832, 134))
    c.append(f'''<div class="abs ch" style="left:832px;top:158px;width:360px;height:150px;padding:14px 16px 0 20px">
      <div class="faixa" style="background:var(--lar)"></div>
      <div style="display:flex;align-items:center;gap:12px">{ico("conserto", 30, 1.6)}
        <div style="flex:1;font-size:18px;font-weight:600">A sonda e as armas</div><span style="color:var(--fr);font-size:14px">sem custo</span></div>
      <div style="display:flex;justify-content:space-between;margin:10px 0 4px;font-size:15px"><span>corpo</span><span class="num">{CONSERTO["vida"]}</span></div>
      {regua_a(0.7, "var(--br)", 6)}
      <div style="display:flex;justify-content:space-between;margin-top:8px;font-size:15px"><span>falta repor</span><span>{CONSERTO["repor"]}</span></div>
      <div style="margin-top:10px;font-size:15px;color:var(--lar)">{bt("tri", 20)} pede o conserto</div></div>''')
    # o detalhe da escolhida (à direita)
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    c.append(f'''<div class="abs ch" style="left:1222px;top:134px;width:318px;height:640px;padding:24px 22px 0 26px;background:var(--g2)">
      <div class="faixa" style="background:var(--lar)"></div>
      <div class="rot" style="color:var(--fr)">{PARTES[m[0]]}</div>
      <div style="height:170px;display:flex;align-items:center;justify-content:center;margin:12px 0;
          background:repeating-linear-gradient(0deg,transparent 0 23px,rgba(233,237,240,.06) 23px 24px),repeating-linear-gradient(90deg,transparent 0 23px,rgba(233,237,240,.06) 23px 24px)">
        {ico(m[1], 110, 1.1)}</div>
      <div class="rot" style="font-size:30px;letter-spacing:.05em">{m[2]}</div>
      <div style="font-size:17px;margin:10px 0 18px;line-height:1.35">{m[4]}</div>
      <div style="display:flex;justify-content:space-between;font-size:15px;color:var(--fr);border-top:1px solid var(--linha);padding-top:10px">
        <span>custo</span><span class="num" style="color:var(--br)">{m[3]}</span></div>
      <div style="display:flex;justify-content:space-between;font-size:15px;color:var(--fr);padding-top:6px">
        <span>fica</span><span class="num" style="color:var(--br)">{XP - m[3]}</span></div>
      <div style="display:flex;justify-content:space-between;font-size:15px;color:var(--fr);padding-top:6px">
        <span>chega em</span><span class="num" style="color:var(--br)">~ 20 s</span></div>
      <div class="ch2" style="margin-top:26px;height:50px;background:var(--lar);color:#15100a;display:flex;align-items:center;justify-content:center;gap:10px">
        <img src="{BOT}x.png" width="26" height="26" style="filter:invert(1)"><span class="rot" style="font-size:20px">Pedir · {m[3]}</span></div></div>''')
    c.append(f'''<div class="abs" style="left:60px;right:60px;top:846px;display:flex;gap:28px;font-size:16px;color:var(--fr);border-top:1px solid var(--linha);padding-top:12px">
      <span>{bt("al", 22)} escolhe</span><span>{bt("x", 22)} pede</span><span>{bt("tri", 22)} conserto</span><span>{bt("create", 22)} fecha</span></div>''')
    return pagina(CSS_A, "".join(c), "fundo_calma.png", "filter:blur(7px) brightness(.6)")


def fim_a(vitoria=True):
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    titulo = "Planeta estudado" if vitoria else "Sinal perdido"
    c = ['<div class="abs" style="inset:0;background:rgba(6,7,8,.62)"></div>']
    x0, w = 220, 1160
    # o cabeçalho da transmissão
    c.append(f'''<div class="abs ch" style="left:{x0}px;top:60px;width:{w}px;height:780px;padding:0;background:var(--g2)">
      <div style="height:44px;display:flex;align-items:center;justify-content:space-between;padding:0 26px;border-bottom:1px solid var(--linha)">
        <span class="rot" style="color:var(--fr)">Relatório final · sonda RECON-02</span>
        <span class="rot" style="color:var(--fr)">transmitido à Terra · {FIM["hora"]}</span></div></div>''')
    c.append(f'''<div class="abs" style="left:{x0 + 26}px;top:130px;width:{w - 52}px;display:flex;align-items:flex-end;justify-content:space-between">
      <div><div class="rot" style="font-size:64px;color:{cor};letter-spacing:.06em">{titulo}</div>
        <div style="font-size:20px;margin-top:6px">A Terra recebeu o último estudo: o planeta está estudado.</div></div>
      <div style="text-align:right"><div class="rot" style="font-size:30px">{FIM["planeta"]}</div>
        <div class="rot" style="color:var(--fr);margin-top:4px">bioma {FIM["bioma"]}</div></div></div>''')
    # os números
    nums = [("Tempo", FIM["tempo"]), ("Estudos", FIM["estudos"]), ("Experiência", FIM["xp"]),
            ("Insetos mortos", FIM["insetos"]), ("Corpos perdidos", FIM["corpos"])]
    tw = (w - 52 - 4 * 12) / 5
    for i, (n, v) in enumerate(nums):
        c.append(f'''<div class="abs ch2" style="left:{x0 + 26 + i * (tw + 12):.0f}px;top:262px;width:{tw:.0f}px;height:96px;background:rgba(255,255,255,.05);padding:14px 16px">
          <div class="rot" style="color:var(--fr);font-size:13px">{n}</div>
          <div class="num" style="font-size:{30 if n == "Tempo" else 38}px;margin-top:{14 if n == "Tempo" else 10}px;white-space:nowrap;color:{"var(--ver)" if n.startswith("Corpos") else "var(--br)"}">{v}</div></div>''')
    # a linha do tempo da partida
    lx, ly, lw = x0 + 26, 410, w - 52
    c.append(f'<div class="abs rot" style="left:{lx}px;top:{ly - 26}px;color:var(--fr);font-size:13px">A partida, minuto a minuto</div>')
    c.append(f'<div class="abs" style="left:{lx}px;top:{ly + 24}px;width:{lw}px;height:1px;background:var(--fr)"></div>')
    for mn in range(0, 55, 5):
        x = lx + mn / 54 * lw
        c.append(f'<div class="abs" style="left:{x:.0f}px;top:{ly + 20}px;width:1px;height:9px;background:var(--fr)"></div>'
                 f'<div class="abs num" style="left:{x - 14:.0f}px;width:28px;text-align:center;top:{ly + 32}px;font-size:12px;color:var(--fr)">{mn}</div>')
    for mn, nv in FIM["linha"]:
        x = lx + mn / 54 * lw
        alto = 8 + nv * 6
        c.append(f'<div class="abs" style="left:{x - 5:.0f}px;top:{ly + 22 - alto}px;width:10px;height:{alto}px;background:var(--cia)"></div>')
    for mn in FIM["perdas"]:
        x = lx + mn / 54 * lw
        c.append(f'<div class="abs" style="left:{x - 8:.0f}px;top:{ly - 4}px;color:var(--ver);font-weight:bold;font-size:20px">✕</div>')
    c.append(f'''<div class="abs" style="left:{lx}px;top:{ly + 54}px;font-size:14px;color:var(--fr);display:flex;gap:22px">
      <span><span style="display:inline-block;width:10px;height:12px;background:var(--cia)"></span> estudo (a altura é o nível)</span>
      <span style="color:var(--ver)">✕ corpo perdido</span></div>''')
    # o que foi à Terra
    ty = 520
    c.append(f'<div class="abs rot" style="left:{lx}px;top:{ty}px;color:var(--ouro)">O que foi à Terra</div>')
    col = [("Espécies lidas", [(ico("inseto", 22, 1.6), e) for e in FIM["especies"]]),
           ("Projetos abertos", [(ico("caminho", 22, 1.6), p) for p in FIM["projetos"]]),
           ("Lugares estudados", [(ico(t, 22, 1.6), f"{n} ×{q}") for t, n, q in FIM["lugares"]])]
    cw = (lw - 40) / 3
    for i, (nome, itens) in enumerate(col):
        linhas = "".join(f'<div style="display:flex;align-items:center;gap:10px;height:30px;font-size:17px"><span style="color:var(--ouro)">{a}</span>{b}</div>' for a, b in itens)
        c.append(f'''<div class="abs" style="left:{lx + i * (cw + 20):.0f}px;top:{ty + 26}px;width:{cw:.0f}px;border-top:1px solid var(--linha);padding-top:10px">
          <div class="rot" style="color:var(--fr);font-size:13px;margin-bottom:6px">{nome}</div>{linhas}</div>''')
    # os botões
    c.append(f'''<div class="abs" style="left:{lx}px;top:774px;width:{lw}px;display:flex;gap:16px;justify-content:flex-end">
      <div class="ch2" style="height:48px;padding:0 22px;background:rgba(255,255,255,.07);display:flex;align-items:center;gap:10px;font-size:18px">{bt("tri", 24)} ficar neste planeta</div>
      <div class="ch2" style="height:48px;padding:0 22px;background:var(--lar);color:#15100a;display:flex;align-items:center;gap:10px;font-size:18px;font-weight:600">
        <img src="{BOT}x.png" width="24" height="24" style="filter:invert(1)"> próximo planeta</div></div>''')
    return pagina(CSS_A, "".join(c), "fundo_calma.png", "filter:blur(5px) brightness(.7)")


# ===============================================================================================================
# B. Relatório
# ===============================================================================================================

CSS_B = """
:root{--papel:#24211C;--papel2:#2C2822;--tinta:#ECE4D2;--fr:rgba(236,228,210,.58);--lar:#F08A2E;--cia:#7FD6E8;
--ver:#E0453A;--ouro:#D9B45A;--linha:rgba(236,228,210,.22)}
body{font-family:"American Typewriter";color:var(--tinta)}
.dat{font-family:"American Typewriter";}
.mono{font-family:"Courier New";font-weight:bold}
.rot{font-family:"Futura";font-weight:bold;letter-spacing:.16em;text-transform:uppercase;font-size:13px}
.fita{display:inline-block;background:#141311;color:#F2EEE6;font-family:"Futura";font-weight:bold;letter-spacing:.22em;
  text-transform:uppercase;font-size:13px;padding:4px 10px 3px;border-radius:2px;box-shadow:0 1px 0 rgba(255,255,255,.08) inset,0 2px 4px rgba(0,0,0,.6)}
.fita.lar{background:#C86A1A;color:#140c04}
.fita.ver{background:#8E231B}
.halo{text-shadow:0 0 4px rgba(0,0,0,.95),0 0 10px rgba(0,0,0,.8)}
.papel{background:var(--papel);box-shadow:0 18px 50px rgba(0,0,0,.7);
  background-image:radial-gradient(ellipse at 30% 20%,rgba(255,255,255,.035),transparent 60%),
  repeating-linear-gradient(0deg,rgba(255,255,255,.012) 0 1px,transparent 1px 3px)}
.carimbo{position:absolute;font-family:"Futura";font-weight:bold;text-transform:uppercase;letter-spacing:.12em;
  border:4px double currentColor;padding:6px 16px;border-radius:6px;opacity:.88;mix-blend-mode:screen}
.etiq{background:#E2D8C0;color:#2A241B;font-family:"American Typewriter";padding:6px 14px 6px 22px;position:relative;
  box-shadow:0 3px 8px rgba(0,0,0,.6)}
.etiq:before{content:"";position:absolute;left:8px;top:50%;width:7px;height:7px;margin-top:-3.5px;border-radius:50%;background:#3a352c}
.mira{position:absolute;left:788px;top:438px;width:24px;height:24px}
"""


def barra_b(frac, n=20, cor="var(--tinta)", vazio="rgba(236,228,210,.22)"):
    k = round(frac * n)
    return (f'<span class="mono" style="letter-spacing:-1px"><span style="color:{cor}">{"█" * k}</span>'
            f'<span style="color:{vazio}">{"█" * (n - k)}</span></span>')


def medidor_b(m):
    if m[0] == "pips":
        return f'<span class="mono">{"■" * m[1]}<span style="color:rgba(236,228,210,.25)">{"■" * (m[2] - m[1])}</span></span>'
    if m[0] == "calor":
        return barra_b(m[1], 10, "var(--lar)")
    return barra_b(m[1], 10)


def luta_b():
    c = []
    # os cantos escurecidos (o HUD não tem painel: o texto com halo e as fitas)
    c.append('<div class="abs" style="inset:0;background:radial-gradient(ellipse at 0% 100%,rgba(0,0,0,.6),transparent 38%),'
             'radial-gradient(ellipse at 100% 100%,rgba(0,0,0,.45),transparent 30%),radial-gradient(ellipse at 0% 0%,rgba(0,0,0,.5),transparent 30%),'
             'radial-gradient(ellipse at 100% 0%,rgba(0,0,0,.5),transparent 30%)"></div>')
    # o estudo: uma etiqueta de papel
    c.append(f'''<div class="abs" style="left:28px;top:26px;transform:rotate(-1.2deg)"><div class="etiq" style="width:330px">
      <div style="display:flex;justify-content:space-between;font-size:13px;letter-spacing:.08em"><span>ESTUDO Nº {ESTUDO["n"]:02d} · NÍVEL {ESTUDO["nivel"]}</span><span>{ESTUDO["resta"]}</span></div>
      <div style="font-size:21px;margin:2px 0 4px">{ESTUDO["lugar"].capitalize()}</div>
      <div class="mono" style="font-size:13px;color:#2A241B">{"█" * round(ESTUDO["frac"] * 24)}<span style="color:rgba(42,36,27,.25)">{"█" * (24 - round(ESTUDO["frac"] * 24))}</span></div></div></div>''')
    c.append(f'''<div class="abs halo" style="left:34px;top:132px;font-size:16px">
      <span class="fita ver">horda</span>&nbsp; onda {ONDA["n"]} de {ONDA["de"]} · {ONDA["vivos"]} vivos</div>''')
    # a bússola: só uma linha, as letras e os colchetes da horda
    x0, w, y0 = 520, 560, 28
    px = w / 180.0
    meio = x0 + w / 2
    h = [f'<div class="abs" style="left:{x0}px;top:{y0 + 22}px;width:{w}px;height:1px;background:rgba(236,228,210,.6);box-shadow:0 0 4px #000"></div>']
    for g in range(-90, 91, 10):
        x = meio + g * px
        h.append(f'<div class="abs" style="left:{x:.0f}px;top:{y0 + 18}px;width:1px;height:9px;background:rgba(236,228,210,.6)"></div>')
    for gr, nome in CARDEAIS:
        r = rel(gr)
        if abs(r) <= 86:
            h.append(f'<div class="abs halo dat" style="left:{meio + r * px - 20:.0f}px;width:40px;text-align:center;top:{y0 - 6}px;font-size:17px">{nome}</div>')
    for m in MARCAS:
        r = rel(m["rumo"])
        if abs(r) > 88:
            h.append(f'<div class="abs halo dat" style="left:{x0 - 92 if r < 0 else x0 + w + 12}px;top:{y0 + 12}px;font-size:14px;color:var(--fr)">{"◂ " if r < 0 else ""}base {m["dist"]}{" ▸" if r > 0 else ""}</div>')
            continue
        x = meio + r * px
        if m["tipo"] == "onda":
            lw = m["larg"] * px
            h.append(f'<div class="abs" style="left:{x - lw / 2:.0f}px;top:{y0 + 30}px;width:{lw:.0f}px;height:8px;border:2px solid var(--ver);border-top:none"></div>')
            h.append(f'<div class="abs halo mono" style="left:{x - 40:.0f}px;width:80px;text-align:center;top:{y0 + 40}px;font-size:13px;color:var(--ver)">{m["n"]} · {m["dist"]}</div>')
        else:
            sim = {"lugar": "◆", "ninho": "○"}[m["tipo"]]
            cor = "var(--cia)" if m["tipo"] == "lugar" else "var(--fr)"
            h.append(f'<div class="abs halo" style="left:{x - 6:.0f}px;top:{y0 + 26}px;font-size:13px;color:{cor}">{sim}</div>')
            h.append(f'<div class="abs halo mono" style="left:{x - 30:.0f}px;width:60px;text-align:center;top:{y0 + 40}px;font-size:12px;color:{cor}">{m["dist"]}</div>')
    h.append(f'<div class="abs" style="left:{meio - 1}px;top:{y0 + 12}px;width:2px;height:20px;background:var(--lar)"></div>')
    c.append("".join(h))
    # o aviso: uma tira de fita vermelha
    c.append(f'<div class="abs" style="left:640px;top:104px;width:320px;text-align:center;transform:rotate(-.8deg)"><span class="fita ver" style="font-size:14px;padding:6px 14px;white-space:nowrap">onda {ONDA["n"]} · {ONDA["chega"]} · {ONDA["rumo"]} {ONDA["dist"]}</span></div>')
    # o drone
    c.append(f'''<div class="abs halo" style="right:28px;top:26px;text-align:right">
      <span class="fita">drone</span><div style="margin-top:8px;font-size:16px">{barra_b(DRONE["vida"], 16, "var(--cia)")} <span class="mono">{DRONE["vida"] * 100:.0f}%</span></div>
      <div style="font-size:15px;color:var(--fr);margin-top:2px">{DRONE["estado"]}, a {DRONE["dist"]}</div></div>''')
    linhas = "".join(f'<div>{n or "<i style=color:var(--fr)>não lida</i>"} <span class="mono" style="color:var(--fr)">× {q}</span></div>' for n, q in NA_HORDA)
    c.append(f'<div class="abs halo" style="right:28px;top:112px;text-align:right;font-size:15px;line-height:1.45"><span class="fita ver">na horda</span><div style="margin-top:6px">{linhas}</div></div>')
    # a sonda: uma ficha datilografada, sem painel
    rows = "".join(
        f'<div style="display:flex;align-items:center;gap:8px;height:27px">{bt(b, 20)}<span style="width:150px">{nome}</span>'
        f'<span style="width:130px">{medidor_b(m)}</span><span class="mono" style="font-size:13px;color:var(--fr)">{nota}</span></div>'
        for icone, nome, b, m, nota in ARMAS)
    c.append(f'''<div class="abs halo" style="left:30px;top:660px;font-size:16px">
      <div style="display:flex;align-items:center;gap:10px;margin-bottom:6px"><span class="fita">sonda · c-{SONDA["corpo"]}</span>
        {barra_b(SONDA["vida"] / SONDA["max"], 20)} <span class="mono">{SONDA["vida"]}/{SONDA["max"]}</span></div>{rows}</div>''')
    # as ordens: quatro linhas, à direita
    rows = "".join(
        f'<div style="display:flex;align-items:center;justify-content:flex-end;gap:8px;height:27px;color:{"var(--cia)" if aceso else "var(--tinta)"}">'
        f'<span>{nome}</span><span class="mono" style="font-size:13px;color:{"var(--cia)" if aceso else "var(--fr)"}">{estado}</span>{bt(b, 20)}</div>'
        for b, icone, nome, estado, f, aceso in ORDENS)
    c.append(f'<div class="abs halo" style="right:30px;top:744px;font-size:16px;text-align:right"><span class="fita">ordens</span><div style="margin-top:6px">{rows}</div></div>')
    c.append('<svg class="mira" viewBox="0 0 24 24" fill="none" stroke="#ECE4D2" stroke-width="1.5"><path d="M12 2v6M12 16v6M2 12h6M16 12h6"/></svg>')
    c.append('<div class="abs" style="left:0;top:300px;width:6px;height:300px;background:var(--ver)"></div>')
    return pagina(CSS_B, "".join(c), "fundo_luta.png")


def menu_b():
    c = ['<div class="abs" style="inset:0;background:rgba(5,5,4,.55)"></div>']
    # a pasta aberta: as abas em cima, a folha da lista à esquerda e a ficha à direita
    abas = [("armas", True), ("corpo", False), ("drone", False), ("projetos", False)]
    x = 110
    for parte, ativa in abas:
        w = 150 if parte != "projetos" else 220
        c.append(f'''<div class="abs" style="left:{x}px;top:{78 if ativa else 84}px;width:{w}px;height:{46 if ativa else 40}px;
            background:{"var(--papel)" if ativa else "#1A1814"};border-radius:6px 6px 0 0;display:flex;align-items:center;justify-content:center;
            box-shadow:0 -2px 6px rgba(0,0,0,.4)"><span class="rot" style="color:{"var(--tinta)" if ativa else "var(--fr)"};{"color:var(--ouro);" if parte == "projetos" and not ativa else ""}">{PARTES[parte]}</span></div>''')
        x += w + 6
    c.append(f'<div class="abs" style="left:{x + 10}px;top:92px;font-size:14px;color:var(--fr)">{bt("l1", 22)} {bt("r1", 22)} troca a aba</div>')
    c.append('<div class="abs papel" style="left:90px;top:122px;width:1420px;height:730px;border-radius:4px"></div>')
    c.append('<div class="abs" style="left:800px;top:140px;width:1px;height:694px;background:var(--linha)"></div>')
    # o cabeçalho da folha
    c.append(f'''<div class="abs" style="left:130px;top:150px;width:640px;display:flex;justify-content:space-between;align-items:baseline;border-bottom:1px solid var(--linha);padding-bottom:10px">
      <div><div class="rot" style="color:var(--fr)">pedido de peças · sonda RECON-02</div><div style="font-size:30px;margin-top:4px">Conserto e melhorias</div></div>
      <div style="text-align:right"><div class="rot" style="color:var(--fr)">experiência</div><div class="mono" style="font-size:30px">{XP}</div></div></div>''')
    # a lista datilografada (a aba das armas)
    y = 236
    for m in [x for x in MELHORIAS if x[0] == "armas"]:
        e = estado_item(m)
        sel = m[1] == ESCOLHIDA
        caixa = "☒" if e == "instalada" else ("◪" if e == "a caminho" else "☐")
        cor = "var(--fr)" if e == "instalada" else "var(--tinta)"
        direita = {
            "instalada": '<span class="rot" style="color:var(--fr)">instalada</span>',
            "a caminho": '<span class="rot" style="color:var(--cia)">a caminho</span>',
            "pode": f'<span class="mono" style="font-size:20px;color:var(--lar)">{m[3]} XP</span>',
            "falta": f'<span class="mono" style="font-size:18px;color:var(--fr)">{m[3]} XP</span>',
        }[e]
        fundo = "background:rgba(240,138,46,.13);outline:1.5px solid var(--lar);" if sel else ""
        c.append(f'''<div class="abs" style="left:122px;top:{y}px;width:656px;height:52px;padding:0 10px;display:flex;align-items:center;gap:14px;{fundo}">
          <span style="font-size:24px;color:{cor}">{caixa}</span>
          <span style="color:{cor}">{ico(m[1], 26, 1.5)}</span>
          <span style="font-size:19px;color:{cor};flex:none">{m[2]}</span>
          <span style="flex:1;border-bottom:2px dotted rgba(236,228,210,.2);margin:0 6px;transform:translateY(6px)"></span>{direita}</div>''')
        y += 56
    # a ordem de conserto: um bilhete grampeado no pé da folha
    c.append(f'''<div class="abs" style="left:140px;top:702px;width:620px;height:118px;transform:rotate(-.6deg)">
      <div class="etiq" style="height:118px;padding:12px 18px 0 28px">
        <div style="display:flex;justify-content:space-between"><b style="font-family:Futura;letter-spacing:.14em;font-size:13px">ORDEM DE CONSERTO</b><span style="font-size:14px">sem custo</span></div>
        <div style="font-size:17px;margin-top:6px">corpo {CONSERTO["vida"]} · repor {CONSERTO["repor"]}</div>
        <div style="font-size:14px;margin-top:4px;color:#5a5244">os drones vêm da base e soldam com a sonda parada</div>
        <div style="font-size:15px;margin-top:8px"><img src="{BOT}tri.png" width="20" height="20" style="filter:invert(.85);vertical-align:middle"> pede o conserto</div></div>
      <div class="abs" style="left:300px;top:-10px;width:44px;height:14px;border:3px solid #9a978f;border-radius:3px"></div></div>''')
    # a ficha da escolhida (a página da direita)
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    c.append(f'''<div class="abs" style="left:840px;top:150px;width:630px">
      <div style="display:flex;justify-content:space-between"><span class="rot" style="color:var(--fr)">ficha da peça · {PARTES[m[0]].lower()}</span><span class="mono" style="color:var(--fr)">FL-06/20</span></div>
      <div style="font-size:40px;margin:10px 0 4px">{m[2]}</div>
      <div style="height:1px;background:var(--linha)"></div></div>''')
    c.append(f'''<div class="abs" style="left:840px;top:250px;width:300px;height:250px;border:1px solid var(--linha);
        background:repeating-linear-gradient(0deg,transparent 0 19px,rgba(127,214,232,.07) 19px 20px),repeating-linear-gradient(90deg,transparent 0 19px,rgba(127,214,232,.07) 19px 20px);
        display:flex;align-items:center;justify-content:center;color:var(--cia)">{ico(m[1], 150, .9)}
      <span class="abs mono" style="left:8px;bottom:6px;font-size:11px;color:var(--fr)">desenho técnico · fig. 6</span></div>''')
    c.append(f'''<div class="abs" style="left:1166px;top:250px;width:300px;font-size:17px;line-height:1.5">
      <div class="rot" style="color:var(--fr);margin-bottom:6px">uso</div>{m[4]}
      <div class="rot" style="color:var(--fr);margin:18px 0 6px">custo</div><span class="mono" style="font-size:26px">{m[3]} XP</span>
      <div style="color:var(--fr);font-size:15px">fica {XP - m[3]} · chega em ~20 s, pelos drones da base</div></div>''')
    c.append(f'''<div class="abs carimbo" style="left:1000px;top:560px;color:var(--lar);font-size:30px;transform:rotate(-6deg)">
      <img src="{BOT}x.png" width="30" height="30" style="vertical-align:middle;margin-right:8px"> aprovar o pedido</div>''')
    c.append(f'<div class="abs" style="left:840px;top:700px;width:630px;font-size:14px;color:var(--fr);border-top:1px solid var(--linha);padding-top:10px">'
             f'instaladas nesta sonda: 5 de 8 armas · 1 de 3 do corpo · 1 de 3 do drone · 1 de 6 projetos</div>')
    c.append(f'''<div class="abs" style="left:840px;top:790px;display:flex;gap:26px;font-size:15px;color:var(--fr)">
      <span>{bt("al", 22)} escolhe</span><span>{bt("x", 22)} pede</span><span>{bt("tri", 22)} conserto</span><span>{bt("create", 22)} fecha</span></div>''')
    return pagina(CSS_B, "".join(c), "fundo_calma.png", "filter:blur(6px) brightness(.55)")


def fim_b(vitoria=True):
    c = ['<div class="abs" style="inset:0;background:rgba(5,5,4,.6)"></div>']
    # a folha do relatório, um pouco torta, com a foto presa no canto
    c.append('<div class="abs papel" style="left:400px;top:34px;width:800px;height:834px;transform:rotate(-.5deg);border-radius:3px"></div>')
    c.append(f'''<div class="abs" style="left:440px;top:66px;width:720px;transform:rotate(-.5deg)">
      <div style="display:flex;justify-content:space-between;align-items:flex-end;border-bottom:2px solid var(--tinta);padding-bottom:8px">
        <div><div class="rot" style="color:var(--fr)">missão fagulha · arquivo da Terra</div>
          <div style="font-family:Futura;font-weight:bold;font-size:44px;letter-spacing:.06em;text-transform:uppercase;margin-top:4px">Relatório final</div></div>
        <div class="mono" style="text-align:right;font-size:14px;color:var(--fr)">nº 0001<br>{FIM["hora"]}</div></div>
      <div style="display:grid;grid-template-columns:150px 1fr;row-gap:6px;font-size:17px;margin-top:16px">
        <span class="rot" style="color:var(--fr);padding-top:4px">sonda</span><span>RECON-02, com o drone escaneador</span>
        <span class="rot" style="color:var(--fr);padding-top:4px">planeta</span><span>{FIM["planeta"]} · {FIM["bioma"]}</span>
        <span class="rot" style="color:var(--fr);padding-top:4px">resultado</span><span>A Terra recebeu o último estudo: o planeta está estudado.</span></div>
      <div class="rot" style="margin:26px 0 10px">1. os números</div><div style="width:470px">''' +
             "".join(f'<div style="display:flex;font-size:18px;height:30px"><span>{n}</span><span style="flex:1;border-bottom:2px dotted rgba(236,228,210,.22);margin:0 8px 9px"></span><span class="mono">{v}</span></div>'
                     for n, v in [("tempo no planeta", FIM["tempo"]), ("lugares estudados", FIM["estudos"]), ("experiência", FIM["xp"]),
                                  ("insetos mortos", FIM["insetos"]), ("corpos perdidos", FIM["corpos"])]) +
             '</div><div class="rot" style="margin:24px 0 10px">2. o que foi à Terra</div>' +
             "".join(f'<div style="font-size:17px;height:28px">☒ {t}</div>' for t in
                     [f"espécies lidas: {', '.join(FIM['especies'])}", f"projetos abertos: {', '.join(FIM['projetos'])}",
                      "lugares: " + ", ".join(f"{n} ×{q}" for _, n, q in FIM["lugares"][:3]) + "…"]) +
             f'''<div style="margin-top:30px;display:flex;gap:30px;font-size:17px">
               <span>{bt("x", 24)} próximo planeta</span><span>{bt("tri", 24)} ficar neste planeta</span></div>
      <div style="margin-top:26px;font-size:13px;color:var(--fr);border-top:1px solid var(--linha);padding-top:8px">assinado: a mente do drone · transmitido pela sonda, canal 2</div></div>''')
    # a foto do planeta, presa com um clipe
    c.append(f'''<div class="abs" style="left:950px;top:330px;width:220px;height:150px;background:#ddd5c3;padding:8px 8px 26px;transform:rotate(4deg);box-shadow:0 6px 16px rgba(0,0,0,.6)">
      <div style="width:100%;height:100%;background:url({FUNDO}fundo_calma.png) 40% 40%/700px auto"></div>
      <div style="position:absolute;left:10px;bottom:5px;font-size:12px;color:#3a332a">o planeta, dia 1</div>
      <div class="abs" style="left:96px;top:-14px;width:22px;height:46px;border:3px solid #a8a49a;border-radius:11px"></div></div>''')
    # o carimbo
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    texto = "planeta estudado" if vitoria else "sinal perdido"
    c.append(f'<div class="abs carimbo" style="left:600px;top:712px;color:{cor};font-size:46px;transform:rotate(-7deg);border-width:6px">{texto}</div>')
    return pagina(CSS_B, "".join(c), "fundo_calma.png", "filter:blur(6px) brightness(.55)")


# ===============================================================================================================
# C. A mente
# ===============================================================================================================

CSS_C = """
:root{--cia:#62E4FF;--cia2:rgba(98,228,255,.55);--cia3:rgba(98,228,255,.18);--br:#E8FBFF;--lar:#FF9A3C;--ver:#FF5248;--ouro:#F2CF73}
body{font-family:"Avenir Next";color:var(--br)}
.brilho{filter:drop-shadow(0 0 3px rgba(98,228,255,.75)) drop-shadow(0 0 10px rgba(98,228,255,.35))}
.brv{filter:drop-shadow(0 0 3px rgba(255,82,72,.8)) drop-shadow(0 0 10px rgba(255,82,72,.35))}
.fino{font-family:"Avenir Next";font-weight:300;letter-spacing:.14em;text-transform:uppercase}
.rot{font-family:"Avenir Next";font-weight:600;letter-spacing:.2em;text-transform:uppercase;font-size:12px;color:var(--cia)}
.num{font-family:"Avenir Next";font-weight:500;font-variant-numeric:tabular-nums}
.vidro{background:linear-gradient(180deg,rgba(98,228,255,.10),rgba(98,228,255,.04));border:1px solid var(--cia2);border-radius:14px;
  box-shadow:0 0 14px rgba(98,228,255,.18) inset,0 0 12px rgba(98,228,255,.15);
  background-image:repeating-linear-gradient(0deg,rgba(98,228,255,.05) 0 1px,transparent 1px 4px)}
.scan{position:absolute;inset:0;pointer-events:none;background:repeating-linear-gradient(0deg,rgba(98,228,255,.025) 0 1px,transparent 1px 3px)}
"""


def arco(cx, cy, r, a0, a1):
    """Um arco SVG (graus, 0 = direita, sentido horário na tela)."""
    p0 = (cx + r * math.cos(math.radians(a0)), cy + r * math.sin(math.radians(a0)))
    p1 = (cx + r * math.cos(math.radians(a1)), cy + r * math.sin(math.radians(a1)))
    grande = 1 if abs(a1 - a0) > 180 else 0
    varre = 1 if a1 > a0 else 0
    return f"M{p0[0]:.1f} {p0[1]:.1f} A{r} {r} 0 {grande} {varre} {p1[0]:.1f} {p1[1]:.1f}"


def anel(cx, cy, r, frac, cor, larg=3, fundo="rgba(98,228,255,.18)", a0=-90):
    s = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{fundo}" stroke-width="{larg}"/>'
    if frac >= 0.999:
        return s + f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{cor}" stroke-width="{larg}"/>'
    if frac > 0:
        s += f'<path d="{arco(cx, cy, r, a0, a0 + 360 * frac)}" fill="none" stroke="{cor}" stroke-width="{larg}" stroke-linecap="round"/>'
    return s


def txt(x, y, t, tam=14, cor="var(--br)", anc="start", peso=400, extra=""):
    return f'<text x="{x:.1f}" y="{y:.1f}" font-size="{tam}" fill="{cor}" text-anchor="{anc}" font-weight="{peso}" {extra}>{t}</text>'


def img(nome, x, y, tam=20):
    return f'<image href="{BOT}{nome}.png" x="{x - tam / 2:.1f}" y="{y - tam / 2:.1f}" width="{tam}" height="{tam}"/>'


def luta_c():
    s = [f'<svg class="abs brilho" width="{W}" height="{H}" viewBox="0 0 {W} {H}" style="left:0;top:0" font-family="Avenir Next">']
    # a bússola: um arco no alto
    cx, cy, R = 800, 1700, 1640
    k = 0.13  # graus de arco por grau de rumo
    s.append(f'<path d="{arco(cx, cy, R, -90 - 90 * k, -90 + 90 * k)}" fill="none" stroke="var(--cia2)" stroke-width="1.2"/>')
    for g in range(-90, 91, 5):
        a = math.radians(-90 + g * k)
        alto = 12 if g % 15 == 0 else 6
        x1, y1 = cx + R * math.cos(a), cy + R * math.sin(a)
        x2, y2 = cx + (R + alto) * math.cos(a), cy + (R + alto) * math.sin(a)
        s.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="var(--cia2)" stroke-width="1"/>')
    for gr, nome in CARDEAIS:
        r = rel(gr)
        if abs(r) <= 86:
            a = math.radians(-90 + r * k)
            s.append(txt(cx + (R + 22) * math.cos(a), cy + (R + 22) * math.sin(a) + 5, nome, 15, "var(--cia)", "middle", 300, 'letter-spacing="2"'))
    for m in MARCAS:
        r = rel(m["rumo"])
        if abs(r) > 88:
            continue
        a = math.radians(-90 + r * k)
        x, y = cx + (R - 14) * math.cos(a), cy + (R - 14) * math.sin(a)
        if m["tipo"] == "onda":
            s.append(f'<path d="{arco(cx, cy, R - 8, -90 + (r - m["larg"] / 2) * k, -90 + (r + m["larg"] / 2) * k)}" fill="none" stroke="var(--ver)" stroke-width="5" stroke-linecap="round"/>')
            s.append(txt(x, y + 16, f'{m["n"]} · {m["dist"]}', 12, "var(--ver)", "middle"))
        elif m["tipo"] == "lugar":
            s.append(ico_svg("lugar", x, y + 2, 16, "var(--cia)"))
        else:
            s.append(ico_svg(m["tipo"], x, y + 2, 16, "var(--cia2)"))
            s.append(txt(x, y + 22, m["dist"], 11, "var(--cia2)", "middle"))
    s.append(f'<path d="M{cx - 6} 52 L{cx} 44 L{cx + 6} 52" fill="none" stroke="var(--br)" stroke-width="1.5"/>')
    # o estudo: um anel em volta do lugar, no mundo
    lx, ly = 782, 250  # o marcador do lugar, que o jogo já desenha no mundo
    s.append(anel(lx, ly, 38, ESTUDO["frac"], "var(--cia)", 3))
    s.append(f'<line x1="{lx - 34}" y1="{ly - 16}" x2="{lx - 70}" y2="{ly - 40}" stroke="var(--cia2)"/><line x1="{lx - 70}" y1="{ly - 40}" x2="{lx - 250}" y2="{ly - 40}" stroke="var(--cia2)"/>')
    s.append(txt(lx - 74, ly - 48, f'{ESTUDO["lugar"]} · nível {ESTUDO["nivel"]}', 15, "var(--br)", "end", 500))
    s.append(txt(lx - 74, ly - 22, f'estudo {ESTUDO["frac"] * 100:.0f}% · {ESTUDO["resta"]}', 13, "var(--cia)", "end"))
    # o drone: um anel em cima à direita
    dx, dy = 1510, 92
    s.append(anel(dx, dy, 44, DRONE["vida"], "var(--cia)", 4))
    s.append(ico_svg("drone", dx, dy - 4, 34, "var(--cia)"))
    s.append(txt(dx, dy + 24, f'{DRONE["vida"] * 100:.0f}%', 13, "var(--br)", "middle", 500))
    s.append(txt(dx - 60, dy - 8, "drone", 13, "var(--cia)", "end", 600, 'letter-spacing="3"'))
    s.append(txt(dx - 60, dy + 12, f'{DRONE["estado"]} · {DRONE["dist"]}', 13, "var(--br)", "end"))
    # a horda: arcos vermelhos em volta da mira, do lado de onde ela vem
    for m in MARCAS:
        if m["tipo"] != "onda":
            continue
        r = rel(m["rumo"])
        a0, a1 = -90 + r - m["larg"], -90 + r + m["larg"]
        s.append(f'<path d="{arco(800, 450, 300, a0, a1)}" fill="none" stroke="var(--ver)" stroke-width="4" opacity=".85"/>')
        am = math.radians(-90 + r)
        s.append(txt(800 + 322 * math.cos(am), 450 + 322 * math.sin(am) + 4, f'{m["n"]}', 14, "var(--ver)", "middle", 600))
    # a mira
    s.append('<circle cx="800" cy="450" r="10" fill="none" stroke="var(--br)" stroke-width="1.2"/><circle cx="800" cy="450" r="1.6" fill="var(--br)"/>')
    # a sonda: o arco da vida embaixo à esquerda e as armas em nós num arco por dentro
    ox, oy = 26, 884
    vida = SONDA["vida"] / SONDA["max"]
    s.append(f'<path d="{arco(ox, oy, 300, -86, -4)}" fill="none" stroke="rgba(98,228,255,.16)" stroke-width="10"/>')
    s.append(f'<path d="{arco(ox, oy, 300, -86, -86 + 82 * vida)}" fill="none" stroke="var(--br)" stroke-width="10"/>')
    s.append(f'<path d="{arco(ox, oy, 300, -86 + 82 * vida, -86 + 82 * (vida + 0.05))}" fill="none" stroke="var(--ver)" stroke-width="10"/>')
    s.append(txt(ox + 14, oy - 342, f'sonda · {SONDA["vida"]}', 15, "var(--br)", "start", 500))
    s.append(txt(ox + 14, oy - 324, f'de {SONDA["max"]} · corpo {SONDA["corpo"]}', 12, "var(--cia)"))
    for i, (icone, nome, b, m, nota) in enumerate(ARMAS):
        a = math.radians(-80 + i * 14.5)
        x, y = ox + 222 * math.cos(a), oy + 222 * math.sin(a)
        f = m[1] / m[2] if m[0] == "pips" else m[1]
        cor = "var(--lar)" if m[0] == "calor" else "var(--cia)"
        s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="25" fill="rgba(4,20,26,.55)" stroke="none"/>')
        s.append(anel(round(x, 1), round(y, 1), 25, f, cor, 3))
        s.append(ico_svg(icone if icone != "metralhadora" else "metralhadora2", x, y, 24, "var(--br)"))
        xb, yb = ox + 268 * math.cos(a), oy + 268 * math.sin(a)
        s.append(img(b, xb, yb, 20))
        xi, yi = ox + 168 * math.cos(a), oy + 168 * math.sin(a)
        curto = {"metralhadora": "42%", "foguetes": "8+24", "canhao": "30", "morteiro": "4+12", "lanca_chamas": "24 s", "pancada": ""}[icone]
        s.append(txt(xi, yi + 4, curto, 11, "var(--cia)", "middle"))
    # as ordens: quatro nós em losango, embaixo à direita
    ox2, oy2 = 1440, 726
    pos = {"cima": (0, -78), "baixo": (0, 78), "esq": (-92, 0), "dir": (92, 0)}
    s.append(f'<path d="M{ox2} {oy2 - 50} L{ox2 + 62} {oy2} L{ox2} {oy2 + 50} L{ox2 - 62} {oy2} Z" fill="none" stroke="var(--cia3)"/>')
    for b, icone, nome, estado, f, aceso in ORDENS:
        dx2, dy2 = pos[b]
        x, y = ox2 + dx2, oy2 + dy2
        s.append(f'<circle cx="{x}" cy="{y}" r="28" fill="rgba(4,20,26,.55)"/>')
        s.append(anel(x, y, 28, f, "var(--cia)" if aceso else "var(--br)", 3 if aceso else 1.5))
        s.append(ico_svg(icone, x, y, 26, "var(--cia)" if aceso else "var(--br)"))
        s.append(img(b, x + 30, y + 22, 18))
        ty = y + 46 if b != "cima" else y - 52
        s.append(txt(x, ty, nome, 12, "var(--br)", "middle", 600, 'letter-spacing="1.5"'))
        s.append(txt(x, ty + 15, estado, 11, "var(--cia)" if aceso else "var(--cia2)", "middle"))
    # as espécies: uma lista fina embaixo do drone
    yy = 168
    s.append(txt(1576, yy, "na horda", 13, "var(--ver)", "end", 700, 'letter-spacing="3"'))
    for n, q in NA_HORDA:
        yy += 24
        s.append(txt(1546, yy, n or "não lida", 13, "var(--br)" if n else "var(--cia2)", "end"))
        s.append(ico_svg("inseto" if n else "desconhecido", 1566, yy - 5, 16, "var(--br)" if n else "var(--cia2)"))
        s.append(txt(1440, yy, str(q), 13, "var(--cia)", "end"))
    s.append("</svg>")
    # o lado da mordida
    s.append('<div class="abs brv" style="left:0;top:250px;width:60px;height:400px;background:radial-gradient(ellipse at 0% 50%,rgba(255,82,72,.55),transparent 70%)"></div>')
    s.append(f'''<div class="abs" style="left:560px;top:110px;width:480px;text-align:center" ><span class="fino brv" style="font-size:15px;color:var(--ver)">
      onda {ONDA["n"]} · {ONDA["chega"]} · {ONDA["rumo"]} {ONDA["dist"]}</span></div>''')
    return pagina(CSS_C, "".join(s), "fundo_luta.png")


def menu_c():
    c = ['<div class="abs" style="inset:0;background:linear-gradient(90deg,rgba(2,10,14,.82) 0%,rgba(2,10,14,.35) 32%,rgba(2,10,14,.25) 50%,rgba(2,10,14,.35) 68%,rgba(2,10,14,.82) 100%)"></div>',
         '<div class="scan"></div>']
    # o título e a experiência, no alto, no meio
    c.append(f'''<div class="abs brilho" style="left:500px;top:40px;width:600px;text-align:center">
      <div class="fino" style="font-size:34px;color:var(--br)">melhorias</div>
      <div class="rot" style="margin-top:6px">experiência <span class="num" style="font-size:18px;color:var(--br);letter-spacing:0">{XP}</span></div></div>''')

    def item(m, x, y, w=380, alinhar="left"):
        e = estado_item(m)
        sel = m[1] == ESCOLHIDA
        cor = {"instalada": "var(--cia2)", "fechado": "rgba(98,228,255,.28)"}.get(e, "var(--br)")
        if m[0] == "projetos" and e in ("pode", "falta"):
            cor = "var(--ouro)"
        onde = m[5].split(":", 1)[1].split(" ", 1)[1] if e == "fechado" else ""
        estado = {
            "instalada": f'<span style="color:var(--cia2);font-size:13px">{ico("check", 14, 2)} instalada</span>',
            "a caminho": '<span style="color:var(--cia);font-size:13px">a caminho</span>',
            "fechado": f'<span style="color:rgba(98,228,255,.3);font-size:12px">{ico("cadeado", 13, 1.8)} {onde}</span>',
            "pode": f'<span class="num" style="color:var(--lar);font-size:17px">{m[3]}</span>',
            "falta": f'<span class="num" style="color:var(--cia2);font-size:16px">{m[3]}</span>',
        }[e]
        borda = "border:1.5px solid var(--lar);box-shadow:0 0 16px rgba(255,154,60,.45);background:rgba(255,154,60,.12);" if sel else ""
        return f'''<div class="abs vidro" style="left:{x}px;top:{y}px;width:{w}px;height:46px;border-radius:23px;display:flex;align-items:center;gap:12px;padding:0 18px 0 8px;{borda}">
          <span style="width:34px;height:34px;border-radius:50%;border:1px solid var(--cia3);display:flex;align-items:center;justify-content:center;color:{cor}">{ico(m[1], 22, 1.6)}</span>
          <span style="flex:1;font-size:16px;color:{cor}">{m[2]}</span>{estado}</div>'''

    # as armas à esquerda; o corpo, o drone e os projetos à direita
    y = 130
    c.append('<div class="abs rot brilho" style="left:58px;top:106px">armas</div>')
    pos_sel = None
    for m in MELHORIAS:
        if m[0] == "armas":
            c.append(item(m, 40, y))
            if m[1] == ESCOLHIDA:
                pos_sel = (420, y + 23)
            y += 54
    y = 130
    for parte in ("corpo", "drone", "projetos"):
        c.append(f'<div class="abs rot brilho" style="left:1198px;top:{y - 24}px;{"color:var(--ouro)" if parte == "projetos" else ""}">{PARTES[parte].lower()}</div>')
        for m in MELHORIAS:
            if m[0] == parte:
                c.append(item(m, 1180, y))
                y += 52
        y += 30
    # as linhas do holograma: da escolhida e de cada parte até a sonda no mundo
    alvo = {"armas": (752, 612), "corpo": (590, 760), "drone": (722, 592)}
    linhas = [f'<svg class="abs brilho" width="{W}" height="{H}" style="left:0;top:0">']
    if pos_sel:
        x0, y0 = pos_sel
        ax, ay = alvo["armas"]
        linhas.append(f'<path d="M{x0} {y0} L{x0 + 60} {y0} L{ax - 40} {ay - 120} L{ax} {ay}" fill="none" stroke="var(--lar)" stroke-width="1.5"/>')
        linhas.append(f'<circle cx="{ax}" cy="{ay}" r="6" fill="none" stroke="var(--lar)" stroke-width="1.5"/><circle cx="{ax}" cy="{ay}" r="16" fill="none" stroke="var(--lar)" stroke-width=".8" stroke-dasharray="3 3"/>')
    for parte, (ax, ay) in alvo.items():
        if parte == "armas":
            continue
        linhas.append(f'<circle cx="{ax}" cy="{ay}" r="4" fill="var(--cia)"/>')
    linhas.append(f'<path d="M1180 156 L1100 156 L{alvo["corpo"][0] + 60} {alvo["corpo"][1] - 60} L{alvo["corpo"][0]} {alvo["corpo"][1]}" fill="none" stroke="var(--cia3)" stroke-width="1"/>')
    linhas.append(f'<path d="M1180 342 L1120 342 L{alvo["drone"][0] + 40} {alvo["drone"][1] - 60} L{alvo["drone"][0]} {alvo["drone"][1]}" fill="none" stroke="var(--cia3)" stroke-width="1"/>')
    # o conserto: um anel em cima da sonda
    kx, ky = 800, 470
    linhas.append(anel(kx, ky, 40, 0.7, "var(--br)", 4))
    linhas.append(ico_svg("conserto", kx, ky, 30, "var(--cia)"))
    linhas.append("</svg>")
    c.append("".join(linhas))
    c.append(f'''<div class="abs brilho" style="left:{kx + 52}px;top:{ky - 34}px;width:360px;white-space:nowrap">
      <div class="rot">conserto e reposição · sem custo</div>
      <div style="font-size:15px;margin-top:4px">corpo {CONSERTO["vida"]}</div>
      <div style="font-size:13px;color:var(--cia)">repor {CONSERTO["repor"]} · {bt("tri", 18)} pede</div></div>''')
    # a ficha da escolhida, perto dela
    m = next(x for x in MELHORIAS if x[1] == ESCOLHIDA)
    c.append(f'''<div class="abs vidro" style="left:452px;top:236px;width:300px;height:200px;padding:16px 20px;border-color:rgba(255,154,60,.7)">
      <div style="display:flex;gap:14px;align-items:center"><span style="color:var(--lar)">{ico(m[1], 54, 1.2)}</span>
        <div><div class="fino" style="font-size:20px;letter-spacing:.06em">{m[2]}</div><div class="rot" style="color:var(--lar)">{m[3]} · fica {XP - m[3]}</div></div></div>
      <div style="font-size:15px;margin:12px 0;line-height:1.35">{m[4]}</div>
      <div style="font-size:14px;color:var(--lar)">{bt("x", 20)} pede · chega em ~20 s</div></div>''')
    c.append(f'''<div class="abs brilho" style="left:0;right:0;top:860px;display:flex;justify-content:center;gap:30px;font-size:14px;color:var(--cia)">
      <span>{bt("al", 20)} escolhe</span><span>{bt("x", 20)} pede</span><span>{bt("tri", 20)} conserto</span><span>{bt("create", 20)} fecha</span></div>''')
    return pagina(CSS_C, "".join(c), "fundo_calma.png", "filter:brightness(.75) saturate(.8)")


def fim_c(vitoria=True):
    c = ['<div class="abs" style="inset:0;background:rgba(2,10,14,.78)"></div>', '<div class="scan"></div>']
    s = [f'<svg class="abs brilho" width="{W}" height="{H}" style="left:0;top:0" font-family="Avenir Next">']
    # o planeta em arame, com os lugares estudados
    px, py, R = 520, 470, 260
    s.append(f'<circle cx="{px}" cy="{py}" r="{R}" fill="rgba(98,228,255,.04)" stroke="var(--cia)" stroke-width="1.4"/>')
    for k in range(1, 6):
        ry = R * abs(math.cos(math.radians(k * 30)))
        yy = py - R * math.sin(math.radians(90 - k * 30))
        rr = R * math.sin(math.radians(k * 30))
        s.append(f'<ellipse cx="{px}" cy="{yy:.1f}" rx="{rr:.1f}" ry="{rr * 0.18:.1f}" fill="none" stroke="var(--cia3)"/>')
    for k in range(0, 6):
        rx = R * abs(math.cos(math.radians(k * 30 + 10)))
        s.append(f'<ellipse cx="{px}" cy="{py}" rx="{rx:.1f}" ry="{R}" fill="none" stroke="var(--cia3)"/>')
    pontos = [(-0.55, -0.25, "pedra"), (-0.3, 0.1, "ninho"), (-0.1, -0.45, "ossada"), (0.15, 0.25, "pedra"), (0.32, -0.12, "sonda"),
              (0.05, 0.5, "resina"), (-0.45, 0.42, "ninho"), (0.5, 0.3, "ossada"), (0.2, -0.6, "pedra")]
    for i, (u, v, t) in enumerate(pontos):
        x, y = px + u * R, py + v * R
        s.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="var(--cia)"/><circle cx="{x:.1f}" cy="{y:.1f}" r="11" fill="none" stroke="var(--cia2)"/>')
    s.append(f'<circle cx="{px - 0.12 * R:.1f}" cy="{py - 0.05 * R:.1f}" r="6" fill="var(--lar)"/>')
    s.append(txt(px - 0.12 * R + 12, py - 0.05 * R + 18, "base", 12, "var(--lar)"))
    # a transmissão: do planeta até a Terra, no canto
    s.append(f'<path d="M{px + 180} {py - 190} Q 1000 60 1460 70" fill="none" stroke="var(--ouro)" stroke-width="1.2" stroke-dasharray="6 6"/>')
    s.append(ico_svg("terra", 1490, 70, 34, "var(--ouro)"))
    s.append(txt(1460, 112, f'transmitido · {FIM["hora"]}', 12, "var(--ouro)", "end", 500, 'letter-spacing="2"'))
    s.append("</svg>")
    c.append("".join(s))
    cor = "var(--ouro)" if vitoria else "var(--ver)"
    titulo = "planeta estudado" if vitoria else "sinal perdido"
    nums = [("tempo", FIM["tempo"]), ("estudos", FIM["estudos"]), ("experiência", FIM["xp"]),
            ("insetos mortos", FIM["insetos"]), ("corpos perdidos", FIM["corpos"])]
    grade = "".join(f'<div style="border-top:1px solid var(--cia3);padding:8px 0 10px"><div class="rot" style="color:var(--cia2)">{n}</div>'
                    f'<div class="num" style="font-size:30px;font-weight:300;color:{"var(--ver)" if n.startswith("corpos") else "var(--br)"}">{v}</div></div>' for n, v in nums)
    esp = "".join(f'<div style="display:flex;align-items:center;gap:8px;font-size:16px;height:28px"><span style="color:var(--ouro)">{ico("inseto", 18, 1.6)}</span>{e}</div>' for e in FIM["especies"])
    proj = "".join(f'<div style="display:flex;align-items:center;gap:8px;font-size:16px;height:28px"><span style="color:var(--ouro)">{ico("caminho", 18, 1.6)}</span>{p}</div>' for p in FIM["projetos"])
    c.append(f'''<div class="abs brilho" style="left:880px;top:170px;width:640px">
      <div class="fino" style="font-size:20px;color:var(--cia)">relatório final</div>
      <div class="fino" style="font-size:58px;font-weight:200;color:{cor};letter-spacing:.08em;line-height:1.1;margin-top:2px">{titulo}</div>
      <div style="font-size:18px;margin-top:8px">{FIM["planeta"]} · {FIM["bioma"]} — a Terra recebeu o último estudo.</div>
      <div style="display:grid;grid-template-columns:repeat(3,1fr);column-gap:26px;margin-top:26px">{grade}</div>
      <div class="rot" style="color:var(--ouro);margin-top:18px">o que foi à Terra</div>
      <div style="display:grid;grid-template-columns:1fr 1fr;margin-top:8px"><div>{esp}</div><div>{proj}</div></div>
      <div style="display:flex;gap:16px;margin-top:34px">
        <div class="vidro" style="height:48px;border-radius:24px;padding:0 24px;display:flex;align-items:center;gap:10px;font-size:17px;border-color:var(--lar);box-shadow:0 0 16px rgba(255,154,60,.4);color:var(--br)">{bt("x", 22)} próximo planeta</div>
        <div class="vidro" style="height:48px;border-radius:24px;padding:0 24px;display:flex;align-items:center;gap:10px;font-size:17px">{bt("tri", 22)} ficar neste planeta</div></div></div>''')
    c.append(f'<div class="abs fino brilho" style="left:{px - 200}px;top:{py + R + 30}px;width:400px;text-align:center;font-size:13px;color:var(--cia)">9 lugares estudados · a base em laranja</div>')
    return pagina(CSS_C, "".join(c), "fundo_calma.png", "filter:blur(4px) brightness(.6)")


# ===============================================================================================================
# A saída
# ===============================================================================================================

CAMINHOS = [
    ("a", "A. Telemetria", "o instrumento da sonda: chapas chanfradas, réguas, números de largura fixa, pouco brilho",
     "no jogo: Barlow Condensed + Barlow (OFL)", [luta_a, menu_a, fim_a]),
    ("b", "B. Relatório", "o arquivo da missão: papel escuro, fitas de etiqueta, carimbos, texto datilografado; o HUD bem discreto",
     "no jogo: Courier Prime + Oswald (OFL)", [luta_b, menu_b, fim_b]),
    ("c", "C. A mente", "o que o drone vê: holograma ciano, linhas finas, cantos curvos, brilho; os anéis no mundo",
     "no jogo: Exo 2 (OFL)", [luta_c, menu_c, fim_c]),
]
TELAS = ["luta", "menu", "fim"]
NOMES_TELAS = {"luta": "a luta", "menu": "o conserto e as melhorias", "fim": "o fim (o relatório)"}


def foto(html, png, w=W, h=H):
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--virtual-time-budget=2000", "--screenshot=" + png,
                    f"--window-size={w},{h}", "file://" + html], check=True, capture_output=True)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    for letra, nome, _, _, funcs in CAMINHOS:
        for tela, f in zip(TELAS, funcs):
            base = os.path.join(SAIDA, f"{letra}_{tela}")
            with open(base + ".html", "w") as arq:
                arq.write(f())
            foto(base + ".html", base + ".png")
            print("RASCUNHO", base + ".png")
    # cada caminho numa folha alta (as três telas em tamanho real) e a folha das nove
    cab = """<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{margin:0;padding:0;box-sizing:border-box}
      body{background:#111;color:#eee;font-family:'Avenir Next';padding:30px}
      h1{font-size:34px;font-weight:600}h2{font-size:20px;font-weight:500;color:#aaa;margin:20px 0 10px}
      p{font-size:17px;color:#bbb;margin-top:4px}img{display:block}.l{display:flex;gap:16px}.l div{flex:1}</style></head><body>"""
    for letra, nome, desc, letra_jogo, _ in CAMINHOS:
        corpo = f"<h1>{nome}</h1><p>{desc}</p><p>{letra_jogo}; no rascunho, as letras do Mac</p>"
        for tela in TELAS:
            corpo += f'<h2>{NOMES_TELAS[tela]}</h2><img src="{letra}_{tela}.png" width="{W}" height="{H}">'
        caminho = os.path.join(SAIDA, f"caminho_{letra}.html")
        with open(caminho, "w") as arq:
            arq.write(cab + corpo + "</body></html>")
        foto(caminho, os.path.join(SAIDA, f"caminho_{letra}.png"), W + 60, 30 + 110 + 3 * (H + 52) + 20)
        print("CAMINHO", caminho.replace(".html", ".png"))
    tw, th = 760, 428
    corpo = '<h1>Os menus e o HUD: três caminhos</h1><p>a mesma luta, o mesmo menu e o mesmo fim em cada um (docs/VISUAL-HUD.md §5)</p>'
    corpo += '<div class="l" style="margin-top:16px;padding-left:180px">' + "".join(f'<div><h2 style="margin:0">{NOMES_TELAS[t]}</h2></div>' for t in TELAS) + "</div>"
    for letra, nome, desc, letra_jogo, _ in CAMINHOS:
        corpo += f'<div class="l" style="margin-top:14px;align-items:center"><div style="flex:none;width:164px"><h1 style="font-size:26px">{nome}</h1><p style="font-size:13px">{desc}</p></div>'
        corpo += "".join(f'<img src="{letra}_{t}.png" width="{tw}" height="{th}">' for t in TELAS) + "</div>"
    folha = os.path.join(SAIDA, "folha.html")
    with open(folha, "w") as arq:
        arq.write(cab + corpo + "</body></html>")
    foto(folha, os.path.join(SAIDA, "folha.png"), 60 + 180 + 3 * tw + 2 * 16, 150 + 3 * (th + 14) + 40)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
