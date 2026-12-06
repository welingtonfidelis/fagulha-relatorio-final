#!/usr/bin/env python3
"""Rascunho 2D da G6 (doc §132): a tela de construção do drone em três caminhos, antes de mexer.

Hoje são 21 cartas numa fileira embaixo, com teclas espalhadas; ele achou ruim ("apenas itens em baixo nao está
intuitivo"). Cada caminho é a tela inteira do drone (1920 × 1080, desenhada à metade), com as miniaturas de verdade
dos prédios: rode antes `godot --path . -s tools/miniaturas_png.gd`, que as salva em tools/capturas/minis/.

Sai em tools/capturas/rascunho2d_menu.svg/.png. Rodar: python3 tools/rascunhos_menu.py
"""
import base64
import math
import os
import sys
from xml.sax.saxutils import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import FONTE, Folha, salvar  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
MINIS = os.path.join(AQUI, "capturas", "minis")
LARANJA, AZUL, TEXTO, APAGADO = "#ee7c2c", "#8be0ff", "#e6e8ec", "#8a8f99"
PAINEL = "rgba(18,20,24,0.86)"

GRUPOS = [
    ("DEFESA", [("muro", "Muro", "4"), ("portao", "Portão", "15"), ("torre", "Torre leve", "75 · -2"),
                ("antiaerea", "Antiaérea", "110 · -3"), ("sensor", "Sensor sísmico", "60 · -1"),
                ("torre_pesada", "Torre pesada", "160 · -4")]),
    ("ENERGIA", [("painel", "Painel", "35 · +6"), ("poste", "Poste", "10"), ("geotermico", "Geotérmico", "120 · +30")]),
    ("ECONOMIA", [("extrator", "Extrator", "70 · -3"), ("coletor", "Coletor", "40"), ("digestor", "Digestor", "90 · -4"),
                  ("posto", "Posto avançado", "180 · +4")]),
    ("PRODUÇÃO", [("antena", "Antena", "120 · -4"), ("cilindro", "Cilindro", "150 · -5"), ("forja", "Forja", "120 · -6"),
                  ("fabrica", "Fábrica", "140 · -5"), ("maq_leve", "Máquina", "150 · 20")]),
    ("ORDENS", [("tropa", "Tropa", "0/8"), ("consertar", "Consertar", "sem estrago"), ("reciclar", "Reciclar", "volta ½"),
                ("horda", "Horda agora", "na calma"), ("recolher", "Coletores", "voltam na sirene")]),
]
TRANCADOS = {"geotermico", "posto", "forja"}
DESC = ("Torre pesada", "O canhão de área: estoura no meio do bando e não olha a couraça. Gira devagar.",
        "160 de metal · energia -4 · vida 700 · 2×2 · obra 14 s")


def _img64(nome):
    p = os.path.join(MINIS, nome + ".png")
    if not os.path.exists(p):
        return None
    with open(p, "rb") as f:
        return "data:image/png;base64," + base64.b64encode(f.read()).decode()


class Tela:
    """Uma tela de 1920 × 1080, desenhada em (x, y) com a escala `k`, nos pixels de verdade do jogo."""

    def __init__(self, folha, x, y, k=0.5):
        self.f, self.el = folha, []
        self.x, self.y, self.k = x, y, k

    def add(self, s):
        self.el.append(s)

    def ret(self, x, y, w, h, fill, rx=8, stroke=None, sw=2, op=1.0):
        st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke else ""
        self.add(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{rx}" fill="{fill}"{st} '
                 f'opacity="{op}"/>')

    def txt(self, x, y, t, tam=22, c=TEXTO, peso="normal", ancora="start", op=1.0):
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONTE}" font-size="{tam}" font-weight="{peso}" '
                 f'fill="{c}" text-anchor="{ancora}" opacity="{op}">{escape(t)}</text>')

    def img(self, nome, x, y, w, h, op=1.0):
        d = _img64(nome)
        if d:
            self.add(f'<image href="{d}" x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" opacity="{op}" '
                     f'preserveAspectRatio="xMidYMid meet"/>')
        else:
            glifo(self, nome, x + w / 2, y + h / 2, min(w, h) * 0.42, op)

    def fechar(self):
        cid = "tela%d" % len(self.f.el)
        self.f.add(f'<clipPath id="{cid}"><rect width="1920" height="1080"/></clipPath>')
        self.f.add(f'<g transform="translate({self.x},{self.y}) scale({self.k})"><g clip-path="url(#{cid})">'
                   + "".join(self.el) + "</g></g>")
        self.f.add(f'<rect x="{self.x}" y="{self.y}" width="{1920 * self.k}" height="{1080 * self.k}" fill="none" '
                   f'stroke="#454951" stroke-width="2"/>')


def glifo(t, nome, cx, cy, r, op=1.0):
    """As cartas que não são prédio: a chave, as setas, a sirene e o coletor voltando."""
    c = "#d6d8dd"
    if nome == "consertar":
        t.add(f'<g opacity="{op}" transform="translate({cx},{cy}) rotate(-45)"><rect x="{-r * 0.14}" y="{-r * 0.6}" '
              f'width="{r * 0.28}" height="{r * 1.3}" rx="4" fill="{c}"/><circle cx="0" cy="{-r * 0.65}" r="{r * 0.38}" '
              f'fill="none" stroke="{c}" stroke-width="{r * 0.22}"/></g>')
    elif nome == "reciclar":
        t.add(f'<path d="M {cx - r * 0.8} {cy} A {r * 0.8} {r * 0.8} 0 1 1 {cx} {cy + r * 0.8}" fill="none" '
              f'stroke="{LARANJA}" stroke-width="{r * 0.2}" opacity="{op}"/>')
        t.add(f'<polygon points="{cx - r * 0.25},{cy + r * 0.55} {cx + r * 0.1},{cy + r * 0.8} {cx - r * 0.25},'
              f'{cy + r * 1.05}" fill="{LARANJA}" opacity="{op}"/>')
    elif nome == "horda":
        t.add(f'<path d="M {cx - r * 0.6} {cy + r * 0.5} L {cx - r * 0.6} {cy} A {r * 0.6} {r * 0.6} 0 0 1 '
              f'{cx + r * 0.6} {cy} L {cx + r * 0.6} {cy + r * 0.5} Z" fill="#d9534a" opacity="{op}"/>')
        t.ret(cx - r * 0.8, cy + r * 0.5, r * 1.6, r * 0.25, c, 3, op=op)
        for a in (-50, 0, 50):
            x0 = cx + math.sin(math.radians(a)) * r * 0.85
            y0 = cy - math.cos(math.radians(a)) * r * 0.85
            x1 = cx + math.sin(math.radians(a)) * r * 1.1
            y1 = cy - math.cos(math.radians(a)) * r * 1.1
            t.add(f'<line x1="{x0}" y1="{y0}" x2="{x1}" y2="{y1}" stroke="#d9534a" stroke-width="{r * 0.12}" '
                  f'opacity="{op}"/>')
    elif nome == "recolher":
        t.img("coletor", cx - r * 1.1, cy - r * 0.9, r * 2.2, r * 1.6, op)
        t.add(f'<path d="M {cx + r * 0.9} {cy + r * 0.8} L {cx - r * 0.7} {cy + r * 0.8}" stroke="{AZUL}" '
              f'stroke-width="{r * 0.14}"/><polygon points="{cx - r * 0.95},{cy + r * 0.8} {cx - r * 0.6},'
              f'{cy + r * 0.6} {cx - r * 0.6},{cy + r}" fill="{AZUL}"/>')


def cadeado(t, cx, cy, r):
    t.add(f'<rect x="{cx - r}" y="{cy - r * 0.2}" width="{r * 2}" height="{r * 1.5}" rx="3" fill="{LARANJA}"/>')
    t.add(f'<path d="M {cx - r * 0.6} {cy - r * 0.2} L {cx - r * 0.6} {cy - r * 0.7} A {r * 0.6} {r * 0.6} 0 0 1 '
          f'{cx + r * 0.6} {cy - r * 0.7} L {cx + r * 0.6} {cy - r * 0.2}" fill="none" stroke="{LARANJA}" '
          f'stroke-width="{r * 0.3}"/>')


def fundo(t):
    """A vista do drone de cima: o chão, o módulo, uns prédios, o anel da rede, o fantasma do prédio escolhido e o
    topo da tela."""
    t.add('<defs><radialGradient id="chao" cx="50%" cy="45%" r="70%"><stop offset="0" stop-color="#8a4a2b"/>'
          '<stop offset="1" stop-color="#5e2c18"/></radialGradient></defs>')
    t.ret(0, 0, 1920, 1080, "url(#chao)", 0)
    for k in range(60):
        x = (k * 397) % 1920
        y = (k * 613) % 1080
        t.add(f'<ellipse cx="{x}" cy="{y}" rx="9" ry="5" fill="#4f2414" opacity="0.5"/>')
    t.add('<circle cx="960" cy="560" r="560" fill="none" stroke="#7fb6c8" stroke-width="4" opacity="0.55"/>')
    for x, y, w, h in ((640, 420, 120, 120), (1260, 470, 110, 90), (700, 680, 90, 90), (1180, 640, 120, 60),
                       (1190, 705, 120, 60), (860, 330, 60, 60)):
        t.ret(x, y, w, h, "#6d6b66", 4, stroke="#2b2c30", sw=3)
        t.ret(x + 6, y + 6, w - 12, 8, LARANJA, 0, op=0.7)
    for k in range(18):  # o muro
        t.ret(560 + k * 46, 250, 44, 18, "#9b9891", 2, stroke="#2b2c30", sw=2)
    t.add('<circle cx="960" cy="560" r="78" fill="#cfd0cc" stroke="#2b2c30" stroke-width="4"/>')
    t.add('<circle cx="960" cy="560" r="86" fill="none" stroke="#ee7c2c" stroke-width="6"/>')
    t.add('<circle cx="960" cy="560" r="30" fill="#9fa19c" stroke="#2b2c30" stroke-width="3"/>')
    # o fantasma da torre pesada no cursor
    t.ret(1080, 300, 110, 110, "#58d27a", 4, stroke="#58d27a", sw=3, op=0.35)
    t.img("torre_pesada", 1065, 270, 140, 105, 0.85)
    t.txt(1060, 446, "torre pesada · 160 de metal", 22, "#ffffff")
    t.txt(1060, 472, "cabe aqui", 20, "#8fe3a4")
    # o topo
    t.txt(36, 54, "⬢ 1.240", 34, AZUL, "bold")
    t.txt(36, 92, "● 85    ⚡ usa 18 de 30", 26, "#9fe39a")
    t.txt(960, 52, "CALMA · 2:40", 36, "#ffffff", "bold", "middle")
    t.txt(960, 86, "estágio 2 · a próxima horda tem uns 140 insetos", 22, "#d6d8dd", ancora="middle")
    t.ret(1600, 30, 290, 16, "#5fd36a", 4)
    t.txt(1890, 74, "MÓDULO 100%", 24, "#ffffff", ancora="end")


def carta(t, x, y, w, h, nome, rot, preco, tecla, escolhida=False, op=1.0):
    t.ret(x, y, w, h, "#2a2d33" if not escolhida else "#33373f", 10, stroke=AZUL if escolhida else "#4a4e57",
          sw=4 if escolhida else 2, op=op)
    trancado = nome in TRANCADOS
    t.img(nome, x + 8, y + 8, w - 16, h * 0.62, 0.45 if trancado else op)
    if trancado:
        cadeado(t, x + w / 2, y + h * 0.36, 14)
        t.txt(x + w / 2, y + h * 0.36 + 42, "pesquisa", 18, LARANJA, ancora="middle")
    t.ret(x + 8, y + 8, 30, 30, "#1b1d21", 6)
    t.txt(x + 23, y + 31, tecla, 20, "#ffffff", "bold", "middle")
    t.txt(x + 12, y + h - 38, rot, 22, TEXTO if not trancado else APAGADO, "bold")
    t.txt(x + 12, y + h - 12, preco, 20, AZUL if not trancado else APAGADO)


def detalhe(t, x, y, w, h):
    t.ret(x, y, w, h, PAINEL, 10, stroke="#4a4e57")
    t.img("torre_pesada", x + 14, y + 14, 150, 112)
    t.txt(x + 180, y + 48, DESC[0], 30, "#ffffff", "bold")
    palavras, linha, ly = DESC[1].split(), "", y + 86
    for p in palavras:
        if len(linha) + len(p) > (w - 200) // 10.5:
            t.txt(x + 180, ly, linha, 21, TEXTO)
            linha, ly = "", ly + 28
        linha += p + " "
    t.txt(x + 180, ly, linha, 21, TEXTO)
    t.txt(x + 18, y + h - 20, DESC[2], 21, AZUL)


# ---------------------------------------------------------------- A: as abas embaixo

def tela_abas(t):
    fundo(t)
    t.ret(0, 800, 1920, 280, PAINEL, 0)
    x = 30
    for g, (nome, _) in enumerate(GRUPOS):
        w = 200
        ativo = g == 0
        t.ret(x, 812, w, 50, LARANJA if ativo else "#2a2d33", 8, stroke=None if ativo else "#4a4e57")
        t.txt(x + w / 2, 846, nome, 24, "#1b1d21" if ativo else TEXTO, "bold", "middle")
        x += w + 10
    t.txt(30 + 5 * 210 + 10, 846, "L1 ‹ › R1   ·   Q ‹ › E", 22, APAGADO)
    for k, (nome, rot, preco) in enumerate(GRUPOS[0][1]):
        carta(t, 30 + k * 196, 876, 184, 192, nome, rot, preco, str(k + 1), escolhida=(k == 5))
    detalhe(t, 1220, 876, 680, 192)
    t.txt(1220, 790, "← → escolhe a carta · ✕ põe · △ gira · ○ cancela", 22, "#ffffff", ancora="start", op=0.85)


# ---------------------------------------------------------------- B: a roda

def tela_roda(t):
    fundo(t)
    t.ret(0, 0, 1920, 1080, "#000000", 0, op=0.45)
    cx, cy = 960, 560
    n = len(GRUPOS)
    r0, r1 = 120, 250
    for g, (nome, itens) in enumerate(GRUPOS):
        a0 = math.radians(-90 - 36 + g * 72)
        a1 = a0 + math.radians(72)
        ativo = g == 0
        p = []
        for a in (a0, a1):
            p.append((cx + math.cos(a) * r1, cy + math.sin(a) * r1))
        d = (f"M {cx + math.cos(a0) * r0} {cy + math.sin(a0) * r0} L {p[0][0]} {p[0][1]} "
             f"A {r1} {r1} 0 0 1 {p[1][0]} {p[1][1]} L {cx + math.cos(a1) * r0} {cy + math.sin(a1) * r0} "
             f"A {r0} {r0} 0 0 0 {cx + math.cos(a0) * r0} {cy + math.sin(a0) * r0} Z")
        t.add(f'<path d="{d}" fill="{"#3a2a1e" if ativo else "#24272d"}" stroke="{LARANJA if ativo else "#4a4e57"}" '
              f'stroke-width="{5 if ativo else 2}" opacity="0.95"/>')
        am = (a0 + a1) / 2
        mx, my = cx + math.cos(am) * (r0 + r1) / 2, cy + math.sin(am) * (r0 + r1) / 2
        t.img(itens[0][0], mx - 55, my - 62, 110, 80)
        t.txt(mx, my + 42, nome, 22, LARANJA if ativo else TEXTO, "bold", "middle")
    # o anel de fora: os prédios do grupo escolhido, em volta da fatia dele
    itens = GRUPOS[0][1]
    for k, (nome, rot, preco) in enumerate(itens):
        a = math.radians(-90 + (k - (len(itens) - 1) / 2) * 26)
        x, y = cx + math.cos(a) * 345, cy + math.sin(a) * 345
        esc = k == 5
        t.add(f'<circle cx="{x}" cy="{y}" r="78" fill="#2a2d33" stroke="{AZUL if esc else "#4a4e57"}" '
              f'stroke-width="{5 if esc else 2}"/>')
        t.img(nome, x - 62, y - 58, 124, 92)
        t.txt(x, y + 50, rot, 20, TEXTO, "bold", "middle")
    t.add(f'<circle cx="{cx}" cy="{cy}" r="{r0 - 8}" fill="#16181c" stroke="#4a4e57" stroke-width="2"/>')
    t.txt(cx, cy - 10, "Torre pesada", 26, "#ffffff", "bold", "middle")
    t.txt(cx, cy + 22, "160 · energia -4", 22, AZUL, ancora="middle")
    t.txt(cx, cy + 52, "2×2 · 14 s", 20, APAGADO, ancora="middle")
    t.ret(60, 900, 760, 130, PAINEL, 10, stroke="#4a4e57")
    t.txt(84, 944, "Segure R2 (ou Tab): a roda abre e o tempo para.", 24, "#ffffff")
    t.txt(84, 978, "O analógico escolhe o grupo, depois o prédio;", 22, TEXTO)
    t.txt(84, 1008, "solte e ele fica no cursor. Teclado: 1 a 5 e 1 a 6.", 22, TEXTO)
    detalhe(t, 1220, 868, 680, 192)


# ---------------------------------------------------------------- C: o painel de comando

def tela_painel(t):
    fundo(t)
    x0, y0, w = 1440, 130, 460
    t.ret(x0, y0, w, 930, PAINEL, 12, stroke="#4a4e57")
    t.txt(x0 + 20, y0 + 44, "CONSTRUIR", 26, "#ffffff", "bold")
    t.txt(x0 + w - 20, y0 + 44, "Q ‹ › E · L1 ‹ › R1", 20, APAGADO, ancora="end")
    for g, (nome, itens) in enumerate(GRUPOS[:4]):
        bx = x0 + 16 + g * 108
        ativo = g == 0
        t.ret(bx, y0 + 62, 100, 96, "#3a2a1e" if ativo else "#24272d", 8, stroke=LARANJA if ativo else "#4a4e57",
              sw=4 if ativo else 2)
        t.img(itens[0][0] if g != 3 else "fabrica", bx + 6, y0 + 64, 88, 62)
        t.txt(bx + 50, y0 + 148, nome[:8].capitalize() if nome != "PRODUÇÃO" else "Produção", 18,
              LARANJA if ativo else TEXTO, "bold", "middle")
    for k, (nome, rot, preco) in enumerate(GRUPOS[0][1]):
        cx = x0 + 16 + (k % 2) * 218
        cy = y0 + 176 + (k // 2) * 214
        carta(t, cx, cy, 210, 204, nome, rot, preco, str(k + 1), escolhida=(k == 5))
    t.ret(x0 + 16, y0 + 822, w - 32, 92, "#16181c", 8)
    t.txt(x0 + 30, y0 + 856, "Torre pesada · 160 · energia -4", 22, "#ffffff", "bold")
    t.txt(x0 + 30, y0 + 886, "O canhão de área: estoura no meio do bando.", 20, TEXTO)
    # as ordens: uma barra à parte, embaixo à esquerda, sempre à mão
    t.ret(30, 930, 1000, 130, PAINEL, 12, stroke="#4a4e57")
    t.txt(50, 962, "ORDENS", 22, "#ffffff", "bold")
    for k, (nome, rot, preco) in enumerate(GRUPOS[4][1]):
        bx = 50 + k * 194
        t.ret(bx, 972, 180, 76, "#2a2d33", 8, stroke="#4a4e57")
        t.img(nome, bx + 4, 976, 68, 68)
        t.txt(bx + 78, 1002, rot, 20, TEXTO, "bold")
        t.txt(bx + 78, 1030, ["T", "F", "X", "H", "C"][k], 20, AZUL, "bold")


CAMINHOS = [
    ("M1 · Abas embaixo", "o de hoje, em grupos e maior", tela_abas, [
        "• Cinco abas na faixa de baixo (defesa, energia, economia,",
        "  produção e ordens); L1/R1 ou Q/E trocam, 1 a 6 escolhem.",
        "• Só as cartas da aba: no máximo seis, com a miniatura",
        "  grande. A explicação fica fixa ao lado, não flutua.",
        "• O que muda menos: a mão já sabe onde fica o menu.",
        "• Contra: a faixa come um quarto da tela de baixo, onde",
        "  a base costuma estar.",
    ]),
    ("M2 · A roda", "a mesma roda das armas", tela_roda, [
        "• Fechada, a tela fica limpa: só o prédio no cursor.",
        "• Segurar R2 (ou Tab) abre a roda e para o tempo: o",
        "  analógico escolhe o grupo e, no anel de fora, o prédio.",
        "• É o gesto da roda de armas do robô (C8): um jeito só",
        "  de escolher no jogo inteiro. Bom no controle.",
        "• Contra: no mouse é mais lento que uma tecla, e as",
        "  ordens (tropa, consertar) ficam a dois passos.",
    ]),
    ("M3 · O painel de comando", "construir à direita, ordens à parte", tela_painel, [
        "• Um painel à direita, como nos jogos de estratégia:",
        "  quatro grupos de construir em cima, as cartas em 2 × 3",
        "  e a explicação embaixo.",
        "• As ordens saem do menu: uma barra à esquerda, sempre",
        "  à mão (tropa, consertar, reciclar, horda, coletores).",
        "• Contra: o mapa perde a faixa da direita; a câmera",
        "  centra a base um pouco à esquerda.",
    ]),
]


def folha_menu():
    f = Folha(1920, 1940)
    f.texto(40, 52, "A tela de construção do drone · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "G6: hoje são 21 cartas numa fileira embaixo, com teclas espalhadas. Ele achou ruim: \"apenas itens "
            "em baixo nao está intuitivo\". As miniaturas ficam. Rascunho 2D antes de mexer.", 17, "#a9adb6")
    for i, (nome, frase, fazer, linhas) in enumerate(CAMINHOS):
        y0 = 110 + i * 600
        if i > 0:
            f.add(f'<line x1="30" y1="{y0}" x2="1890" y2="{y0}" stroke="#30333a" stroke-width="2"/>')
        t = Tela(f, 40, y0 + 25, 0.5)
        fazer(t)
        t.fechar()
        nx = 1040
        f.texto(nx, y0 + 62, nome, 26, LARANJA, "bold")
        f.texto(nx, y0 + 90, frase, 17, "#c9ccd3")
        for k, linha in enumerate(linhas):
            f.texto(nx, y0 + 130 + k * 27, linha, 17)
    f.texto(40, 1925, "Cada tela é a do drone inteira, à metade (1920 × 1080). Os grupos: defesa 6, energia 3, economia 4, "
            "produção 5 (a Máquina vai para o prédio da K6 quando ele vier), ordens 5.", 14, "#80858f")
    return f


if __name__ == "__main__":
    if not os.path.isdir(MINIS):
        print("faltam as miniaturas: godot --path . -s tools/miniaturas_png.gd")
    salvar(folha_menu(), "rascunho2d_menu")
