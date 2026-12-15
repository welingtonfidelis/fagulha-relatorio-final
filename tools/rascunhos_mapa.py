#!/usr/bin/env python3
"""Folha 2D do mapa do planeta (relatório §326): três telas antes de fazer no jogo.

O pedido (ele, 2026-12-15): "acho que vamos precisar de um mapa que preenche com a exploração do jogar, marca pontos
com seu nivel e nome, estudados ou nao. tem muitos pontos que vemos e nao podemos enfrentar naquele momento e vai ser
preciso voltar depois, como esse novo ponto que vai fazer" (o cofre do povo antigo, §325).

O planeta é de verdade: o deserto da semente 914154241, tirado pelo bot `--foto-sonda --mapa-dados` (o chão de cima
com a sombra, as curvas de nível e os lugares, em tools/capturas/rascunhos_mapa/deserto/). A partida é inventada: a
sonda estudou os quatro lugares perto da base e a ossada do verme, andou para o leste, viu o ninho ativo (só de dia) e
o colosso sem poder enfrentar, subiu um morro e prendeu com o zoom o cofre e o poço; uma caixa-preta apontou a nave.

- A. A carta, na pausa: o chão com as cores do planeta, os nomes no mapa e o cartão do ponto escolhido.
- B. O holograma do drone, no menu do drone: o relevo em ciano, inclinado sobre o mundo; o nome só do ponto escolhido.
- C. O levantamento, segurando o botão do drone: as curvas de nível, o rastro da sonda e a lista dos pontos ao lado.

    python3 tools/rascunhos_mapa.py

Saída: tools/capturas/rascunhos_mapa/folha_mapa.png (+ .html).
"""
import json
import math
import os

from rascunhos_hud import ICONES, foto

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_mapa")
DADOS = os.path.join(SAIDA, "deserto")
FUNDO_JOGO = os.path.join(AQUI, "capturas", "lugares", "01_deserto_ar_dia.png")

W, H = 1660, 3395
SW, SH = 1600, 900  # cada tela
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#e8792e"
CIANO = "#62e4ff"
OURO = "#ffcf5a"
BRANCO = "#f4f1ea"
FERRUGEM = "#c0703c"
VERMELHO = "#ff5a48"
NIVEIS = ["#b3ffb3", "#f2e68c", "#ff9e40", "#ff4d38"]  # TelaSonda.NIVEIS

ICONES = dict(ICONES)
ICONES.update({
    "lua": '<path d="M15.5 3.2a8.8 8.8 0 1 0 5.3 14.6A7 7 0 0 1 15.5 3.2z"/>',
    "sol": '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>',
    "olho": '<path d="M2 12s3.8-6.5 10-6.5S22 12 22 12s-3.8 6.5-10 6.5S2 12 2 12z"/><circle cx="12" cy="12" r="2.8"/>',
    "marca": '<path d="M6.5 21.5v-19"/><path d="M6.5 3.5h11l-3 4 3 4h-11"/>',
    "cofre": '<ellipse cx="12" cy="12.5" rx="9.5" ry="5.5"/><path d="M2.5 12.5h19"/><path d="M8 8.2c1.5-.6 3-.9 4-.9"/>',
    "caixa": '<rect x="5" y="7" width="14" height="11" rx="1.5"/><path d="M5 11h14M10 14h4"/>',
})

# ---------------------------------------------------------------- a partida inventada

ESTUDADOS = {0, 1, 2, 3, 6}
REVELADOS = {4: "caixa", 9: "olho", 99: "olho"}  # fora do que a sonda andou: a caixa-preta e o zoom
COFRE = {"id": 99, "x": -430.0, "z": -300.0, "tipo": "cofre", "familia": "cofre", "nome": "um cofre lacrado",
         "nivel": 4, "horda": 4, "quando": "sempre"}
NOITE = True  # é noite na partida: os lugares só de dia estão fechados
SONDA = (176.0, 36.0, math.radians(-40))  # x, z, rumo (0 = norte, para a direita)
CAMINHO = [(0, 0), (-60, -40), (-83, -126), (10, -150), (89, -122), (150, -80), (124, 30), (124, 111), (40, 90),
           (-92, 29), (-30, 0), (90, -30), (200, -90), (276, -132), (320, -140), (284, 50), (365, 52), (330, 150),
           (318, 181), (424, 173), (380, 120), (260, 70), (SONDA[0], SONDA[1])]
MORRO = (424, 173)  # do alto, a sonda vê mais longe
RAIO = 120.0
RAIO_MORRO = 210.0
ESCOLHIDO = {"A": 99, "B": 8, "C": 99}
MARCADO = 99  # o cofre está marcado: aparece na bússola a qualquer distância


def carregar():
    d = json.load(open(os.path.join(DADOS, "mapa.json")))
    d["lugares"].append(COFRE)
    return d


def amostras():
    """Os pontos do caminho, a cada 15 m, com o raio que a sonda revela em cada um."""
    out = []
    for (a, b) in zip(CAMINHO, CAMINHO[1:]):
        n = max(1, int(math.dist(a, b) / 15))
        for i in range(n):
            t = i / n
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, RAIO))
    out.append((CAMINHO[-1][0], CAMINHO[-1][1], RAIO))
    out.append((MORRO[0], MORRO[1], RAIO_MORRO))
    return out


def conhecido(l, am):
    if l["id"] in REVELADOS:
        return True
    return any(math.hypot(l["x"] - x, l["z"] - z) <= r for x, z, r in am)


def visto(p, am):
    return any(math.hypot(p[0] - x, p[1] - z) <= r for x, z, r in am)


def dist(l):
    return math.hypot(l["x"] - SONDA[0], l["z"] - SONDA[1])


def rumo_nome(l):
    a = math.degrees(math.atan2(l["x"] - SONDA[0], -(l["z"] - SONDA[1]))) % 360
    return ["norte", "nordeste", "leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste"][int((a + 22.5) // 45) % 8]


def fechado(l):
    return NOITE and l["quando"] == "dia"


# ---------------------------------------------------------------- o que se repete

def ico(nome, x, y, tam, cor, sw=1.6):
    s = tam / 24.0
    return (f'<g transform="translate({x - tam / 2:.1f},{y - tam / 2:.1f}) scale({s:.3f})" fill="none" stroke="{cor}" '
            f'stroke-width="{sw / s:.2f}" stroke-linecap="round" stroke-linejoin="round">{ICONES[nome]}</g>')


def losango(x, y, r, cor, vazio=False, borda="#000", op=1.0):
    pts = f"{x},{y - r * 1.35} {x + r},{y} {x},{y + r * 1.35} {x - r},{y}"
    if vazio:
        return f"<polygon points='{pts}' fill='none' stroke='{cor}' stroke-width='2' opacity='{op}'/>"
    return (f"<polygon points='{pts}' fill='{cor}' stroke='{borda}' stroke-opacity='0.5' stroke-width='1.2' "
            f"opacity='{op}'/>")


def pips(x, y, nv, r=2.8, passo=8.0, op=1.0):
    return "".join(f"<circle cx='{x + (i - (nv - 1) / 2) * passo:.1f}' cy='{y:.1f}' r='{r}' fill='{NIVEIS[nv - 1]}' "
                   f"opacity='{op}'/>" for i in range(nv))


def texto(x, y, t, tam=14, cor=BRANCO, anc="start", peso=400, op=1.0, extra=""):
    return (f"<text x='{x:.1f}' y='{y:.1f}' font-size='{tam}' fill='{cor}' text-anchor='{anc}' font-weight='{peso}' "
            f"opacity='{op}' {extra}>{t}</text>")


def ponto(l, x, y, escala=1.0, nomes=False, escolhido=False, op_estudado=0.55):
    """Um lugar no mapa: o losango (o cofre com o ícone dele), o nível embaixo, o estudado com o ✓, o fechado com o
    sol, o visto de longe com o olho; o escolhido com o anel; o marcado com a bandeira."""
    out = ""
    r = 7.0 * escala
    est = l["id"] in ESTUDADOS
    if escolhido:
        out += f"<circle cx='{x}' cy='{y}' r='{22 * escala}' fill='none' stroke='{BRANCO}' stroke-width='2'/>"
    if l["tipo"] == "cofre":
        out += f"<circle cx='{x}' cy='{y}' r='{12 * escala}' fill='#0b0d10' opacity='0.75'/>"
        out += ico("cofre", x, y, 22 * escala, CIANO, 1.8)
    elif est:
        out += losango(x, y, r, "#9aa3ad", op=op_estudado)
        out += ico("check", x, y, 13 * escala, "#0b0d10", 3.0)
    elif fechado(l):
        out += losango(x, y, r, "#ffd98c", vazio=True)
    else:
        out += losango(x, y, r, CIANO)
    if not est:
        out += pips(x, y + 17 * escala, l["nivel"], 2.6 * escala, 7.5 * escala)
    if fechado(l) and not est:
        out += ico("sol", x + 15 * escala, y - 13 * escala, 14 * escala, "#ffd98c", 1.8)
    if l["id"] in REVELADOS and l["id"] not in ESTUDADOS:
        out += ico(REVELADOS[l["id"]], x - 16 * escala, y - 13 * escala, 14 * escala, CINZA, 1.8)
    if l["id"] == MARCADO:
        out += ico("marca", x + 15 * escala, y - 15 * escala, 15 * escala, LARANJA, 2.0)
    if nomes:
        op = 0.55 if est else 0.95
        out += texto(x + 13 * escala, y + 5 * escala, l["nome"], 12.5 * escala, BRANCO, op=op,
                     extra="paint-order='stroke' stroke='#000' stroke-width='3' stroke-opacity='0.55'")
    return out


def sonda_seta(x, y, rumo, tam=13):
    c, s = math.cos(rumo), math.sin(rumo)

    def p(a, b):  # a para a frente, b para a direita
        return f"{x + a * s + b * c:.1f},{y - a * c + b * s:.1f}"
    return (f"<circle cx='{x}' cy='{y}' r='{tam * 1.55}' fill='{BRANCO}' opacity='0.12'/>"
            f"<polygon points='{p(tam, 0)} {p(-tam * 0.7, tam * 0.75)} {p(-tam * 0.35, 0)} {p(-tam * 0.7, -tam * 0.75)}' "
            f"fill='{BRANCO}' stroke='#000' stroke-opacity='0.5'/>")


def mascara(id_, am, M, esc, borra=10, cor_fora="white", cor_dentro="black"):
    """A máscara do que ainda não foi visto (cor_fora) com os círculos do caminho (cor_dentro), borrada na beira."""
    circ = "".join(f"<circle cx='{M(x, z)[0]:.1f}' cy='{M(x, z)[1]:.1f}' r='{r * esc:.1f}' fill='{cor_dentro}'/>"
                   for x, z, r in am)
    return (f"<filter id='b_{id_}'><feGaussianBlur stdDeviation='{borra}'/></filter>"
            f"<mask id='{id_}'><rect x='-2000' y='-2000' width='6000' height='6000' fill='{cor_fora}'/>"
            f"<g filter='url(#b_{id_})'>{circ}</g></mask>")


def card(titulo, linhas, x, y, w, cor=LARANJA):
    """O cartão do ponto escolhido, como o da pausa: a borda da cor à esquerda."""
    alto = 58 + 34 * len(linhas)
    out = (f"<rect x='{x}' y='{y}' width='{w}' height='{alto}' fill='#0e1012' opacity='0.88'/>"
           f"<rect x='{x}' y='{y}' width='3' height='{alto}' fill='{cor}'/>")
    out += texto(x + 26, y + 38, titulo, 21, BRANCO, peso=600)
    yy = y + 76
    for ic, cor_i, t, extra in linhas:
        out += ico(ic, x + 38, yy - 6, 20, cor_i, 1.7) if ic else ""
        out += texto(x + 60, yy, t, 16, TEXTO)
        out += extra(x + 60, yy) if extra else ""
        yy += 34
    return out


def linhas_do(l):
    nv = l["nivel"]
    out = [("lugar", NIVEIS[nv - 1], f"nível {nv}", lambda x, y: pips(x + 78, y - 5, nv, 3.4, 10))]
    if l["tipo"] == "cofre":
        out.append(("inseto", VERMELHO, "horda do nível 4", None))
    if fechado(l):
        out.append(("sol", "#ffd98c", "só de dia", None))
    if l["id"] in REVELADOS:
        out.append(("olho" if REVELADOS[l["id"]] == "olho" else "caixa", CINZA,
                    "visto de longe" if REVELADOS[l["id"]] == "olho" else "a caixa-preta apontou", None))
    out.append(("caminho", TEXTO, f"{round(dist(l), -1):.0f} m · {rumo_nome(l)}", None))
    if l["id"] == MARCADO:
        out.append(("marca", LARANJA, "na bússola", None))
    return out


def nome_maiusculo(l):
    n = l["nome"]
    return n[0].upper() + n[1:]


# ---------------------------------------------------------------- A. a carta, na pausa

def tela_a(d, am):
    esc = 840 / 1440

    def M(x, z):
        return (70 + (x + 720) * esc, 30 + (z + 720) * esc)
    mapa = os.path.join(DADOS, "mapa.png")
    corpo = f"<defs>{mascara('nevoa_a', am, M, esc)}</defs>"
    corpo += f"<rect width='{SW}' height='{SH}' fill='#0b0d11'/>"
    corpo += f"<image href='file://{mapa}' x='70' y='30' width='840' height='840'/>"
    corpo += f"<rect x='70' y='30' width='840' height='840' fill='#0c0f14' opacity='0.93' mask='url(#nevoa_a)'/>"
    cx, cy = M(0, 0)
    corpo += (f"<circle cx='{cx}' cy='{cy}' r='{660 * esc}' fill='none' stroke='{BRANCO}' stroke-opacity='0.22' "
              f"stroke-dasharray='4 7'/>")
    corpo += f"<rect x='70' y='30' width='840' height='840' fill='none' stroke='#2a2f37'/>"
    # o norte
    corpo += texto(890, 62, "N", 16, LARANJA, "middle", 700)
    corpo += ico("base", cx, cy, 20, "#9fe0a0", 2.0)
    for n in d["ninhos"]:
        if visto(n, am):
            x, y = M(*n)
            corpo += ico("ninho", x, y, 18, VERMELHO, 1.8)
    for k, p in enumerate(d["destrocos"]):
        if visto(p, am) and k != 0:
            x, y = M(*p)
            corpo += ico("sonda", x, y, 16, FERRUGEM, 1.7)
    for l in d["lugares"]:
        if conhecido(l, am):
            x, y = M(l["x"], l["z"])
            corpo += ponto(l, x, y, 1.0, nomes=True, escolhido=l["id"] == ESCOLHIDO["A"])
    x, y = M(SONDA[0], SONDA[1])
    corpo += sonda_seta(x, y, SONDA[2])
    # à direita: o título, o planeta, o cartão do escolhido e as contas
    corpo += texto(980, 92, "MAPA", 44, LARANJA, peso=600)
    corpo += texto(982, 128, "Deserto · planeta 2 de 4", 18, CINZA)
    esc_l = next(l for l in d["lugares"] if l["id"] == ESCOLHIDO["A"])
    corpo += card(nome_maiusculo(esc_l), linhas_do(esc_l), 980, 170, 520)
    yy = 170 + 58 + 34 * len(linhas_do(esc_l)) + 52
    conh = [l for l in d["lugares"] if conhecido(l, am)]
    est = sum(1 for l in conh if l["id"] in ESTUDADOS)
    corpo += ico("check", 1000, yy - 6, 20, "#9aa3ad", 2.4) + texto(1020, yy, f"{est}", 18, TEXTO)
    corpo += losango(1080, yy - 6, 6, CIANO) + texto(1094, yy, f"{len(conh) - est}", 18, TEXTO)
    corpo += texto(1132, yy, f"de {len(d['lugares'])} no planeta", 16, CINZA)
    return corpo


# ---------------------------------------------------------------- B. o holograma do drone

def tela_b(d, am):
    esc = 0.64
    ang = math.radians(-32)
    achata = 0.5
    cx0, cy0 = 800, 500

    def M(x, z):
        xr = x * math.cos(ang) - z * math.sin(ang)
        zr = x * math.sin(ang) + z * math.cos(ang)
        return (cx0 + xr * esc, cy0 + zr * esc * achata)
    a, b, c_, d_ = (esc * math.cos(ang), esc * math.sin(ang) * achata, -esc * math.sin(ang), esc * math.cos(ang) * achata)
    mat = f"matrix({a:.4f},{b:.4f},{c_:.4f},{d_:.4f},{cx0},{cy0})"
    mapa = os.path.join(DADOS, "mapa.png")
    curvas = os.path.join(DADOS, "curvas.png")
    defs = (mascara("visto_b", am, lambda x, z: (x, z), 1.0, 14, "black", "white") +
            "<filter id='ciano'><feColorMatrix type='matrix' values='0 0 0 0 0.25  0.3 0.5 0.1 0 0.5  0.35 0.6 0.15 0 "
            "0.62  0 0 0 1 0'/></filter>"
            "<filter id='brilho_b'><feGaussianBlur stdDeviation='2.5' result='g'/><feMerge><feMergeNode in='g'/>"
            "<feMergeNode in='SourceGraphic'/></feMerge></filter>"
            "<pattern id='linhas_b' width='4' height='4' patternUnits='userSpaceOnUse'><rect width='4' height='1.3' "
            "fill='#000' opacity='0.35'/></pattern>")
    corpo = f"<defs>{defs}</defs>"
    corpo += f"<image href='file://{FUNDO_JOGO}' width='{SW}' height='{SH}' preserveAspectRatio='xMidYMid slice'/>"
    corpo += f"<rect width='{SW}' height='{SH}' fill='#03070b' opacity='0.72'/>"
    # o plano do holograma (em metros, com a matriz da inclinação)
    plano = f"<g transform='{mat}'>"
    plano += f"<circle cx='0' cy='0' r='690' fill='{CIANO}' opacity='0.035'/>"
    for k in range(-7, 8):
        plano += (f"<line x1='{k * 100}' y1='-700' x2='{k * 100}' y2='700' stroke='{CIANO}' stroke-opacity='0.08' "
                  f"stroke-width='1.6'/><line x1='-700' y1='{k * 100}' x2='700' y2='{k * 100}' stroke='{CIANO}' "
                  f"stroke-opacity='0.08' stroke-width='1.6'/>")
    plano += (f"<g mask='url(#visto_b)'><image href='file://{mapa}' x='-720' y='-720' width='1440' height='1440' "
              f"filter='url(#ciano)' opacity='0.85'/><image href='file://{curvas}' x='-720' y='-720' width='1440' "
              f"height='1440' opacity='0.55' filter='url(#ciano)'/></g>")
    plano += (f"<circle cx='0' cy='0' r='660' fill='none' stroke='{CIANO}' stroke-opacity='0.5' stroke-width='3' "
              f"stroke-dasharray='10 14'/>")
    plano += "</g>"
    corpo += f"<g filter='url(#brilho_b)'>{plano}</g>"
    corpo += f"<rect width='{SW}' height='{SH}' fill='url(#linhas_b)' opacity='0.5'/>"
    # os pinos de pé no plano: a altura pelo nível
    pinos = []
    bx, by = M(0, 0)
    pinos.append((by, ico("base", bx, by - 26, 22, "#9fe0a0", 2.0) +
                  f"<line x1='{bx}' y1='{by}' x2='{bx}' y2='{by - 14}' stroke='#9fe0a0' stroke-width='2'/>"))
    for n in d["ninhos"]:
        if visto(n, am):
            x, y = M(*n)
            pinos.append((y, ico("ninho", x, y - 8, 18, VERMELHO, 1.8)))
    for l in d["lugares"]:
        if not conhecido(l, am):
            continue
        x, y = M(l["x"], l["z"])
        est = l["id"] in ESTUDADOS
        alto = 18 if est else 22 + 16 * l["nivel"]
        cor = "#9aa3ad" if est else (NIVEIS[l["nivel"] - 1])
        s = (f"<ellipse cx='{x}' cy='{y}' rx='7' ry='3.5' fill='{cor}' opacity='0.5'/>"
             f"<line x1='{x}' y1='{y}' x2='{x}' y2='{y - alto}' stroke='{cor}' stroke-width='2.2' opacity='0.85'/>")
        s += ponto(l, x, y - alto - 8, 0.95, escolhido=l["id"] == ESCOLHIDO["B"])
        pinos.append((y, s))
    x, y = M(SONDA[0], SONDA[1])
    pinos.append((y, sonda_seta(x, y, SONDA[2] + ang, 12)))
    corpo += "".join(s for _, s in sorted(pinos, key=lambda p: p[0]))
    # o rótulo do escolhido, flutuando ao lado do pino
    l = next(l for l in d["lugares"] if l["id"] == ESCOLHIDO["B"])
    x, y = M(l["x"], l["z"])
    topo = y - (22 + 16 * l["nivel"]) - 8
    rx, ry = x + 70, topo - 120
    corpo += (f"<line x1='{x + 22}' y1='{topo - 6}' x2='{rx}' y2='{ry + 70}' stroke='{BRANCO}' stroke-opacity='0.6'/>")
    corpo += f"<rect x='{rx}' y='{ry}' width='300' height='118' fill='#071016' opacity='0.85' stroke='{CIANO}' stroke-opacity='0.4'/>"
    corpo += texto(rx + 16, ry + 30, nome_maiusculo(l), 19, BRANCO, peso=600)
    corpo += pips(rx + 32, ry + 56, l["nivel"], 3.6, 11)
    corpo += ico("sol", rx + 92, ry + 56, 18, "#ffd98c", 1.8) + texto(rx + 108, ry + 62, "só de dia", 15, TEXTO)
    corpo += ico("caminho", rx + 26, ry + 92, 18, TEXTO, 1.6)
    corpo += texto(rx + 44, ry + 98, f"{round(dist(l), -1):.0f} m · {rumo_nome(l)}", 15, TEXTO)
    corpo += texto(60, 80, "MAPA", 38, CIANO, peso=600, op=0.9)
    return corpo


# ---------------------------------------------------------------- C. o levantamento

def tela_c(d, am):
    esc = 840 / 1440
    x0 = 700

    def M(x, z):
        return (x0 + (x + 720) * esc, 30 + (z + 720) * esc)
    curvas = os.path.join(DADOS, "curvas.png")
    mapa = os.path.join(DADOS, "mapa.png")
    defs = (mascara("visto_c", am, M, esc, 6, "black", "white") +
            "<filter id='cinza'><feColorMatrix type='saturate' values='0'/></filter>"
            "<pattern id='pontos_c' width='14' height='14' patternUnits='userSpaceOnUse'><circle cx='7' cy='7' r='0.9' "
            "fill='#8fb4c8' opacity='0.35'/></pattern>")
    corpo = f"<defs>{defs}</defs><rect width='{SW}' height='{SH}' fill='#0d151c'/>"
    corpo += f"<rect x='{x0}' y='30' width='840' height='840' fill='url(#pontos_c)'/>"
    for k in range(-7, 8):
        xa, _ = M(k * 100, 0)
        _, ya = M(0, k * 100)
        corpo += (f"<line x1='{xa}' y1='30' x2='{xa}' y2='870' stroke='#8fb4c8' stroke-opacity='0.08'/>"
                  f"<line x1='{x0}' y1='{ya}' x2='{x0 + 840}' y2='{ya}' stroke='#8fb4c8' stroke-opacity='0.08'/>")
    corpo += (f"<g mask='url(#visto_c)'><rect x='{x0}' y='30' width='840' height='840' fill='#0d151c'/>"
              f"<image href='file://{mapa}' x='{x0}' y='30' width='840' height='840' filter='url(#cinza)' "
              f"opacity='0.22'/><image href='file://{curvas}' x='{x0}' y='30' width='840' height='840' "
              f"opacity='0.75'/></g>")
    cx, cy = M(0, 0)
    corpo += (f"<circle cx='{cx}' cy='{cy}' r='{660 * esc}' fill='none' stroke='#8fb4c8' stroke-opacity='0.3' "
              f"stroke-dasharray='4 7'/>")
    corpo += f"<rect x='{x0}' y='30' width='840' height='840' fill='none' stroke='#2a3640'/>"
    corpo += texto(x0 + 820, 62, "N", 16, LARANJA, "middle", 700)
    # o rastro da sonda
    pts = " ".join(f"{M(x, z)[0]:.1f},{M(x, z)[1]:.1f}" for x, z in CAMINHO)
    corpo += (f"<polyline points='{pts}' fill='none' stroke='{LARANJA}' stroke-width='2.2' stroke-dasharray='2 6' "
              f"stroke-linecap='round' opacity='0.85'/>")
    corpo += ico("base", cx, cy, 20, "#9fe0a0", 2.0)
    for n in d["ninhos"]:
        if visto(n, am):
            x, y = M(*n)
            corpo += ico("ninho", x, y, 17, VERMELHO, 1.8)
    # a lista: os não estudados pela distância, depois os estudados
    conh = [l for l in d["lugares"] if conhecido(l, am)]
    fila = sorted([l for l in conh if l["id"] not in ESTUDADOS], key=dist) + \
        sorted([l for l in conh if l["id"] in ESTUDADOS], key=dist)
    corpo += texto(60, 84, "MAPA", 38, LARANJA, peso=600)
    corpo += texto(62, 116, "Deserto · planeta 2 de 4", 16, CINZA)
    yy = 168
    for k, l in enumerate(fila):
        est = l["id"] in ESTUDADOS
        op = 0.5 if est else 1.0
        if l["id"] == ESCOLHIDO["C"]:
            corpo += (f"<rect x='48' y='{yy - 26}' width='580' height='40' fill='#18232c'/>"
                      f"<rect x='48' y='{yy - 26}' width='3' height='40' fill='{LARANJA}'/>")
        corpo += texto(76, yy, f"{k + 1}", 15, CINZA, "middle", op=op)
        if l["tipo"] == "cofre":
            corpo += ico("cofre", 104, yy - 5, 20, CIANO, 1.8)
        elif est:
            corpo += losango(104, yy - 5, 6, "#9aa3ad", op=0.6)
        elif fechado(l):
            corpo += losango(104, yy - 5, 6, "#ffd98c", vazio=True)
        else:
            corpo += losango(104, yy - 5, 6, CIANO)
        corpo += texto(124, yy, l["nome"], 16, BRANCO, op=0.55 if est else 0.95)
        if est:
            corpo += ico("check", 452, yy - 5, 18, "#9aa3ad", 2.4)
        else:
            corpo += pips(452, yy - 5, l["nivel"], 3.0, 9)
            if fechado(l):
                corpo += ico("sol", 502, yy - 5, 16, "#ffd98c", 1.8)
            if l["id"] == MARCADO:
                corpo += ico("marca", 502, yy - 5, 16, LARANJA, 2.0)
        corpo += texto(612, yy, f"{round(dist(l), -1):.0f} m", 14, CINZA, "end", op=op)
        # no mapa: o número ao lado do ponto
        x, y = M(l["x"], l["z"])
        corpo += ponto(l, x, y, 0.85, escolhido=l["id"] == ESCOLHIDO["C"])
        corpo += texto(x + 12, y + 18, f"{k + 1}", 12, BRANCO, op=0.85 if not est else 0.5,
                       extra="paint-order='stroke' stroke='#000' stroke-width='3' stroke-opacity='0.6'")
        yy += 44
    x, y = M(SONDA[0], SONDA[1])
    corpo += sonda_seta(x, y, SONDA[2])
    return corpo


# ---------------------------------------------------------------- a folha

CAMINHOS = [
    ("A", "A carta, na pausa", tela_a,
     "O chão com as cores do planeta e a sombra do relevo; o que a sonda não viu fica escuro. Os nomes ficam no mapa, "
     "e o ponto escolhido ganha o cartão da pausa ao lado.",
     "Abre pelo botão Mapa da pausa. É a mais fácil de ler e a mais parecida com as telas de hoje."),
    ("B", "O holograma do drone", tela_b,
     "O drone projeta o relevo em ciano, inclinado sobre o mundo. Só aparece o que ele já mapeou, e cada lugar é um "
     "pino, mais alto quanto maior o nível. Só o ponto escolhido mostra o nome.",
     "Abre no menu do drone, como a primeira página antes da oficina. É a mais bonita e a que mais conta que o drone é o "
     "cérebro, mas lê pior de longe."),
    ("C", "O levantamento", tela_c,
     "As curvas de nível do que já foi visto e o rastro da sonda por onde ela andou. Ao lado, a lista dos pontos: os "
     "que faltam primeiro, pela distância, e os estudados apagados no fim.",
     "Abre segurando o botão do drone (tocar continua abrindo a oficina). É a que mais ajuda a planejar a volta, com "
     "mais texto."),
]


def tela(fn, d, am):
    return (f"<svg width='1590' height='{1590 * SH / SW:.0f}' viewBox='0 0 {SW} {SH}' "
            f"font-family='Exo 2, -apple-system, Helvetica Neue, sans-serif' style='display:block;border-radius:8px'>"
            f"{fn(d, am)}</svg>")


def html():
    d = carregar()
    am = amostras()
    cartoes = []
    for letra, nome, fn, txt, abre in CAMINHOS:
        cartoes.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  {tela(fn, d, am)}
  <div class='texto'>{txt}</div>
  <div class='custo'>{abre}</div>
</div>""")
    letra = os.path.join(AQUI, "..", "assets", "ui", "letras", "exo2", "Exo2-SemiBold.ttf")
    return f"""<html><head><meta charset='utf-8'><style>
@font-face {{ font-family:'Exo 2'; src:url('file://{os.path.abspath(letra)}'); }}
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1560px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:16px 18px; margin:16px 17px; }}
.titulo {{ font-size:19px; margin-bottom:10px; }}
.titulo b {{ color:{LARANJA}; }}
.texto {{ line-height:1.45; margin-top:10px; font-size:14.5px; }}
.custo {{ color:{CINZA}; margin-top:5px; font-size:13.5px; }}
ul {{ margin:6px 0 0; padding-left:20px; line-height:1.6; font-size:14.5px; }}
li b {{ color:{CIANO}; font-weight:500; }}
</style></head><body>
<div class='topo'><h1>O mapa do planeta: três telas</h1>
<p>O planeta é de verdade (o deserto da semente 914154241, tirado do jogo); a partida é inventada: cinco estudos perto
da base, o ninho ativo e o colosso vistos sem poder enfrentar, o cofre e o poço presos pelo zoom do alto de um morro.
É noite.</p></div>
<div class='cartao'>
  <div class='titulo'>Como o mapa se preenche (igual nas três)</div>
  <ul>
    <li>Começa escuro. A sonda revela <b>120 m</b> em volta por onde anda, e até <b>210 m</b> do alto de um morro.</li>
    <li>O que o visor do zoom prender fica marcado mesmo longe, com nome e nível. As caixas-pretas que apontam um lugar
      também marcam.</li>
    <li>Cada ponto tem o nível embaixo. O estudado fica apagado com o ✓, o fechado agora ganha o sol ou a lua, e o
      último estudo fica em ouro.</li>
    <li>Ninhos vistos, a base e a sonda também aparecem. Marcar um ponto o põe na bússola a qualquer distância, até ser
      estudado.</li>
  </ul>
</div>
{''.join(cartoes)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_mapa")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
