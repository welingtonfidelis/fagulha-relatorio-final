#!/usr/bin/env python3
"""Rascunhos 2D dos insetos do estágio 3 (doc §74): três caminhos para o escavador, o bombardeiro e a matriz, antes
do 3D (a regra da §55). Usa a folha, as vistas e o PNG pelo Chrome de `rascunhos_2d.py`, com as cores da família
dos insetos (`insetos.py`): a casca ocre de placas, as juntas escuras, as pontas claras, as frestas e os olhos em
brasa, o ácido verde.

- tools/capturas/rascunho2d_escavador.png: de lado, andando, e cavando, com o aviso que o chão dá antes da saída;
- tools/capturas/rascunho2d_bombardeiro.png: de lado, voando, e no mergulho num prédio;
- tools/capturas/rascunho2d_matriz.png: de lado, e soltando as crias.

Rodar: python3 tools/rascunhos_insetos.py [escavador] [bombardeiro] [matriz] (sem nome, as três).
Medidas em metros, y para cima, o chão em 0. De lado, a frente fica à esquerda (-x).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import Folha, Vista, VistaGirada, elipse, salvar  # noqa: E402

C = {
    "ocre": "#754a21", "ocre_claro": "#ad8045", "escura": "#2b1a0f", "junta": "#120b09",
    "barriga": "#8f7554", "ponta": "#d6c299", "osso": "#ccbd9e", "ferrugem": "#803817",
    "brasa": "#ff8a2a", "acido": "#a6ff70", "membrana": "#d8c59a", "terra": "#4a3424", "predio": "#dedcd5",
}


def _esc(h, f):
    h = h.lstrip("#")
    r, g, b = (int(h[k:k + 2], 16) for k in (0, 2, 4))
    return "#%02x%02x%02x" % (int(r * f), int(g * f), int(b * f))


def c(nome, longe=False):
    return _esc(C[nome], 0.62) if longe else C[nome]


# ---------------------------------------------------------------- peças

def tapa(v, a, b, wa, wb, cor, contorno=True):
    """Um segmento que afina de `wa` (em a) a `wb` (em b)."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy) or 1e-6
    nx, ny = -dy / l, dx / l
    v.poli([(a[0] + nx * wa / 2, a[1] + ny * wa / 2), (b[0] + nx * wb / 2, b[1] + ny * wb / 2),
            (b[0] - nx * wb / 2, b[1] - ny * wb / 2), (a[0] - nx * wa / 2, a[1] - ny * wa / 2)], cor, contorno)


def lamina(v, a, b, w, cor, dentes=4, lado=1, curva=0.06, contorno=True):
    """A canela em lâmina (doc §29): larga em `a`, agulha em `b`, curva para `lado`, com dentes no fio de dentro."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy) or 1e-6
    ux, uy = dx / l, dy / l
    nx, ny = -uy * lado, ux * lado

    def ponto(t):
        off = curva * math.sin(math.pi * t) * l
        return a[0] + dx * t + nx * off, a[1] + dy * t + ny * off, w * (1 - t) ** 0.8 / 2

    um, outro = [], []
    for i in range(11):
        x, y, wt = ponto(i / 10)
        um.append((x + nx * wt, y + ny * wt))
        outro.append((x - nx * wt, y - ny * wt))
    v.poli(um + outro[::-1], cor, contorno)
    for k in range(dentes):
        t = 0.18 + 0.62 * (k + 0.5) / dentes
        x, y, wt = ponto(t)
        b1 = (x - nx * wt - ux * 0.03, y - ny * wt - uy * 0.03)
        b2 = (x - nx * wt + ux * 0.03, y - ny * wt + uy * 0.03)
        p = (x - nx * (wt + 0.06) + ux * 0.06, y - ny * (wt + 0.06) + uy * 0.06)
        v.poli([b1, p, b2], C["ponta"], False)


def espinho(v, base, ang, comp, larg=0.05, cor=None):
    a = math.radians(ang)
    ux, uy = math.cos(a), math.sin(a)
    nx, ny = -uy, ux
    v.poli([(base[0] + nx * larg / 2, base[1] + ny * larg / 2), (base[0] + ux * comp, base[1] + uy * comp),
            (base[0] - nx * larg / 2, base[1] - ny * larg / 2)], cor or C["ponta"], True)


def pata(v, quadril, joelho, pe, w=0.08, longe=False, espigao=True, dentes=3, curva=0.06, lado=1):
    """O fêmur, o joelho com espigão e a canela em lâmina."""
    tapa(v, quadril, joelho, w, w * 0.85, c("ocre", longe))
    if espigao:
        dx, dy = joelho[0] - quadril[0], joelho[1] - quadril[1]
        espinho(v, joelho, math.degrees(math.atan2(dy, dx)), 0.2, w * 0.6, _esc(C["ponta"], 0.7) if longe else None)
    lamina(v, joelho, pe, w * 1.05, c("escura", longe), dentes, lado, curva)
    v.circ(joelho, w * 0.42, c("junta", longe))


def olhos(v, pts, r=0.035):
    for p in pts:
        v.circ(p, r, C["brasa"], brilho=True)


def fresta(v, pts, cor=None, larg=3):
    v.traco(pts, cor or C["brasa"], larg, brilho=True)


def segmentos(v, c0, rx, ry, rot, n, cor=None):
    """As placas do abdome: a elipse e as juntas entre as placas."""
    elipse(v, c0, rx, ry, cor or C["ocre"], rot)
    r = math.radians(rot)
    for k in range(1, n):
        t = -1 + 2 * k / n
        x = t * rx
        h = ry * math.sqrt(max(0.0, 1 - t * t)) * 0.96
        a = (c0[0] + x * math.cos(r) - h * math.sin(r), c0[1] + x * math.sin(r) + h * math.cos(r))
        b = (c0[0] + x * math.cos(r) + h * math.sin(r), c0[1] + x * math.sin(r) - h * math.cos(r))
        v.linha(a, b, C["junta"], 2)


def asa(v, pts, opac=0.42, nervuras=()):
    v.f.add(f'<polygon points="{v._pts(pts)}" fill="{C["membrana"]}" fill-opacity="{opac}" stroke="#5b4a33" '
            f'stroke-width="1.5" stroke-linejoin="round"/>')
    for a, b in nervuras:
        v.linha(a, b, "#6d5a3e", 1.4)


def translucido(v, c0, rx, ry, rot, cor, opac=0.55):
    r = math.radians(rot)
    pts = []
    for i in range(28):
        t = i * math.tau / 28
        x, y = math.cos(t) * rx, math.sin(t) * ry
        pts.append((c0[0] + x * math.cos(r) - y * math.sin(r), c0[1] + x * math.sin(r) + y * math.cos(r)))
    v.f.add(f'<polygon points="{v._pts(pts)}" fill="{cor}" fill-opacity="{opac}" stroke="{C["junta"]}" '
            f'stroke-width="2" stroke-linejoin="round"/>')


def terra(v, x0, x1, fundo, opac=0.86):
    """O chão por cima do que está enterrado."""
    v.f.add(f'<polygon points="{v._pts([(x0, 0), (x1, 0), (x1, fundo), (x0, fundo)])}" fill="{C["terra"]}" '
            f'fill-opacity="{opac}"/>')
    v.linha((x0, 0), (x1, 0), "#6b5a4c", 2)


def torroes(v, pts, r=0.05):
    for x, y in pts:
        v.poli([(x - r, y), (x - r * 0.3, y + r), (x + r, y + r * 0.4), (x + r * 0.5, y - r * 0.8)], "#6e5039", True)


def cria(v, x, y=0.0, esc=1.0, ang=0.0):
    """Uma cria: um rastejador pequeno, de patas abertas e olhos acesos."""
    r = math.radians(ang)

    def q(dx, dy):
        return x + (dx * math.cos(r) - dy * math.sin(r)) * esc, y + (dx * math.sin(r) + dy * math.cos(r)) * esc
    for s in (-1, 0, 1):
        v.linha(q(s * 0.06, 0.08), q(s * 0.16 - 0.02, 0.0), C["escura"], 2)
    elipse(v, q(0, 0.1), 0.13 * esc, 0.06 * esc, C["ocre"], ang)
    olhos(v, [q(-0.12, 0.11)], 0.018 * esc)


def ovo(v, c0, rx=0.13, ry=0.09, rot=0.0):
    elipse(v, c0, rx, ry, "#c96a1c", rot)
    elipse(v, (c0[0] - rx * 0.2, c0[1] + ry * 0.2), rx * 0.55, ry * 0.5, C["brasa"], rot, contorno=False, brilho=True)


def predio(v, x0, x1, alto):
    """Um prédio da base, para o mergulho."""
    v.poli([(x0, 0), (x1, 0), (x1, alto), (x0, alto)], C["predio"], True)
    v.poli([(x0, alto * 0.55), (x1, alto * 0.55), (x1, alto * 0.62), (x0, alto * 0.62)], "#ee7c2c", False)
    v.linha((x0 + (x1 - x0) * 0.33, 0), (x0 + (x1 - x0) * 0.33, alto * 0.55), "#aeaca5", 1.5)
    v.linha((x0 + (x1 - x0) * 0.66, 0), (x0 + (x1 - x0) * 0.66, alto * 0.55), "#aeaca5", 1.5)


def rastro(v, a, b, n=4, sep=0.14):
    dx, dy = b[0] - a[0], b[1] - a[1]
    l = math.hypot(dx, dy) or 1e-6
    nx, ny = -dy / l, dx / l
    for k in range(n):
        o = (k - (n - 1) / 2) * sep
        v.traco([(a[0] + nx * o, a[1] + ny * o), (b[0] + nx * o * 0.6, b[1] + ny * o * 0.6)], "#8a7f73", 2,
                tracejado=True, opac=0.7)


def estouro(v, c0, r, cor):
    pts = []
    for k in range(16):
        a = k * math.tau / 16
        rr = r if k % 2 == 0 else r * 0.45
        pts.append((c0[0] + math.cos(a) * rr, c0[1] + math.sin(a) * rr))
    v.poli(pts, cor, False, brilho=True)


# ---------------------------------------------------------------- o escavador

def g1(v, pose):
    """G1 · A toupeira: pás largas nas patas da frente, o escudo em cúpula, baixo e largo."""
    if pose == "aviso":
        # o chão estufa num monte que racha aceso
        v.caminho([("M", -0.7, 0), ("Q", 0.0, 0.55, 0.7, 0)], "#6e5039")
        fresta(v, [(-0.3, 0.2), (-0.1, 0.33), (0.05, 0.28)])
        fresta(v, [(0.1, 0.36), (0.25, 0.25), (0.4, 0.2)])
        torroes(v, [(-0.55, 0.12), (0.6, 0.1), (0.2, 0.47)])
        return
    for lo in (True, False):
        dx = 0.08 if lo else 0.0
        pata(v, (0.02 + dx, 0.4), (0.18 + dx, 1.0), (-0.14 + dx, 0.0), 0.07, lo, dentes=2)
        pata(v, (0.3 + dx, 0.4), (0.64 + dx, 0.98), (0.98 + dx, 0.0), 0.08, lo, dentes=3)
    segmentos(v, (0.5, 0.45), 0.52, 0.25, -6, 5)
    for k, x in enumerate((0.2, 0.45, 0.7)):
        espinho(v, (x, 0.68 - k * 0.03), 100, 0.12, 0.05)
    espinho(v, (1.0, 0.43), -10, 0.22, 0.05)
    espinho(v, (0.98, 0.38), -35, 0.2, 0.05)
    # o escudo
    elipse(v, (-0.32, 0.5), 0.44, 0.31, C["ocre_claro"], 4)
    v.traco([(-0.66, 0.6), (-0.35, 0.78), (-0.02, 0.66)], C["junta"], 2)
    for x in (-0.5, -0.3, -0.1):
        espinho(v, (x, 0.76 if x == -0.3 else 0.72), 95, 0.14, 0.06)
    # a cabeça em cunha e as pás
    v.poli([(-0.7, 0.62), (-1.02, 0.42), (-0.72, 0.3)], C["ocre"], True)
    olhos(v, [(-0.79, 0.5), (-0.86, 0.46)])
    tapa(v, (-0.5, 0.36), (-0.78, 0.2), 0.17, 0.14, C["ocre"])
    pa = [(-0.72, 0.3), (-1.12, 0.22), (-1.24, 0.06), (-1.0, 0.0), (-0.76, 0.1)]
    v.poli(pa, C["escura"], True)
    for k in range(4):
        x0 = -0.82 - k * 0.11
        espinho(v, (x0, 0.04 + k * 0.015), 200, 0.14, 0.06)
    v.circ((-0.76, 0.2), 0.06, C["junta"])


def g2(v, pose):
    """G2 · A broca: a cabeça é um cone de placas em espiral que gira; corpo comprido de gomos, patas curtas."""
    if pose == "aviso":
        # o chão afunda em funil, com anéis acesos
        v.poli([(-0.8, 0), (-0.25, -0.28), (0.25, -0.28), (0.8, 0)], "#3a2a1d", True)
        for k, w in enumerate((0.62, 0.42, 0.22)):
            fresta(v, [(-w, -0.04 - k * 0.09), (w, -0.04 - k * 0.09)], larg=2.5)
        torroes(v, [(-0.82, 0.05), (0.84, 0.06)])
        return
    xs = [-0.62, -0.36, -0.1, 0.16, 0.42, 0.68, 0.92]

    def patinhas(lo):
        for x in xs[:6]:
            dx = 0.07 if lo else 0.0
            pata(v, (x + dx, 0.24), (x - 0.04 + dx, 0.16), (x - 0.2 + dx, 0.0), 0.05, lo, espigao=False, dentes=1,
                 curva=0.03)
    patinhas(True)
    for k, x in enumerate(reversed(xs)):
        i = len(xs) - 1 - k
        ry = 0.22 - max(0, i - 3) * 0.03
        elipse(v, (x, 0.36), 0.17, ry, C["ocre_claro"] if i % 2 else C["ocre"])
        espinho(v, (x, 0.36 + ry * 0.95), 100, 0.1, 0.05)
    espinho(v, (1.06, 0.36), 0, 0.2, 0.06)
    patinhas(False)
    # a broca
    v.poli([(-0.78, 0.6), (-0.78, 0.12), (-1.45, 0.36)], C["escura"], True)
    for k in range(4):
        x0 = -0.82 - k * 0.15
        t = (x0 + 0.78) / -0.67
        h = 0.24 * (1 - t)
        v.linha((x0, 0.36 + h), (x0 - 0.1, 0.36 - h * 0.8), C["ponta"], 2.2)
    v.caixa(-0.74, 0.36, 0.08, 0.5, C["junta"], 0.02)
    olhos(v, [(-0.66, 0.5), (-0.66, 0.42)], 0.03)


def g3(v, pose):
    """G3 · O cavador de ácido: da família alta, desmancha o chão com o ácido da glândula e afunda na lama."""
    if pose == "aviso":
        # uma poça que borbulha e acende antes da saída
        v.f.add(f'<ellipse cx="{v.p(0, 0)[0]:.1f}" cy="{v.p(0, 0)[1]:.1f}" rx="{0.75 * v.S:.1f}" '
                f'ry="{0.08 * v.S:.1f}" fill="{C["acido"]}" fill-opacity="0.75" filter="url(#brilho)"/>')
        for x, r in ((-0.3, 0.06), (0.1, 0.08), (0.4, 0.05)):
            v.circ((x, 0.08 + r), r, C["acido"], brilho=True)
        fresta(v, [(-0.9, 0.0), (-0.75, 0.0)], C["acido"])
        return
    alto = pose != "cavando"
    for lo in (True, False):
        dx = 0.08 if lo else 0.0
        pata(v, (0.0 + dx, 0.78), (0.25 + dx, 1.3), (0.55 + dx, 0.0), 0.07, lo, dentes=3)
        pata(v, (0.3 + dx, 0.75), (0.75 + dx, 1.25), (1.15 + dx, 0.0), 0.07, lo, dentes=3)
    # a glândula de ácido (o abdome)
    translucido(v, (0.72, 0.72), 0.55, 0.36, -18, C["acido"], 0.6)
    for k in range(4):
        x = 0.42 + k * 0.17
        v.linha((x, 0.98 - k * 0.07), (x + 0.12, 0.48 - k * 0.05), C["junta"], 2.5)
    fresta(v, [(0.5, 0.62), (0.9, 0.55)], C["acido"])
    # o tórax e a cabeça baixa com a tromba que pinga
    segmentos(v, (-0.15, 0.85), 0.34, 0.2, 8, 3)
    espinho(v, (-0.25, 1.03), 105, 0.16, 0.06)
    espinho(v, (0.0, 1.02), 100, 0.14, 0.06)
    elipse(v, (-0.55, 0.72), 0.2, 0.15, C["ocre"], -25)
    olhos(v, [(-0.62, 0.78), (-0.68, 0.74)])
    tapa(v, (-0.66, 0.64), (-0.82, 0.38), 0.07, 0.03, C["escura"])
    v.circ((-0.83, 0.32), 0.035, C["acido"], brilho=True)
    v.circ((-0.84, 0.18), 0.025, C["acido"], brilho=True)
    # as pás da frente (foices largas)
    tapa(v, (-0.3, 0.72), (-0.58, 1.1), 0.08, 0.07, C["ocre"])
    v.poli([(-0.6, 1.12), (-0.95, 0.55), (-1.02, 0.2), (-0.86, 0.3), (-0.72, 0.62)], C["escura"], True)
    for k in range(4):
        espinho(v, (-0.95 + k * 0.05, 0.3 + k * 0.17), 200, 0.12, 0.05)
    v.circ((-0.58, 1.1), 0.05, C["junta"])
    del alto


def lama(v, x0, x1):
    v.f.add(f'<ellipse cx="{v.p((x0 + x1) / 2, 0)[0]:.1f}" cy="{v.p(0, 0)[1]:.1f}" rx="{(x1 - x0) / 2 * v.S:.1f}" '
            f'ry="{0.12 * v.S:.1f}" fill="{C["acido"]}" fill-opacity="0.55" filter="url(#brilho)"/>')


def escala(f, v, k, dx=0.0, dy=0.0):
    """Uma vista do bicho desenhado `k` vezes menor, com a origem dele em (dx, dy) da vista `v`."""
    return Vista(f, v.ox + dx * v.S, v.oy - dy * v.S, v.S * k)


def cavando(v, f, desenho, k, ang, desloc, fundo=-1.1, antes=None, depois=None):
    """O bicho inclinado `ang` e enterrado até o chão (a terra por cima dele)."""
    if antes:
        antes(escala(f, v, k))
    g = VistaGirada(f, v.ox, v.oy, v.S * k, (0.0, 0.4), ang, desloc)
    desenho(g, "cavando")
    terra(v, -1.45, 1.05, fundo)
    if depois:
        depois(v)


ESCAVADOR = [
    ("G1 · Toupeira", "pás largas nas patas da frente, escudo em cúpula", g1, 0.7, 24, (0.0, -0.42),
     ["Baixo e largo (0,7 m de alto), as patas da frente viram pás.",
      "Cava de cabeça, jogando a terra para trás; deixa um sulco por cima.",
      "O aviso: o chão estufa num monte que racha aceso."]),
    ("G2 · Broca", "a cabeça é um cone em espiral que gira", g2, 0.6, 32, (0.0, -0.55),
     ["Comprido (1,6 m) e baixo, de gomos, seis pares de patas curtas.",
      "Fura o chão girando a cabeça, como uma broca, e some de vez.",
      "O aviso: o chão afunda num funil, com anéis acesos."]),
    ("G3 · Ácido", "desmancha o chão com o ácido e afunda", g3, 0.55, 8, (0.0, -0.75),
     ["Da família de patas altas, com uma glândula de ácido nas costas.",
      "Baba o ácido, o chão vira lama verde, e ele afunda devagar.",
      "O aviso: uma poça verde que borbulha e acende."]),
]


def folha_escavador():
    f = Folha(1920, 1090)
    f.texto(40, 52, "O escavador (estágio 3) · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Cava e abre um túnel que sai dentro da base, com aviso (§12.1). A resposta: o sensor sísmico e minas "
            "na saída. O robô de 1,2 m e a régua dão a escala.", 17, "#a9adb6")
    S = 175
    for i, (nome, frase, desenho, k_, ang, desloc, linhas) in enumerate(ESCAVADOR):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1040" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 320
        Vista(f, x0 + 30, 440, S).regua(0, 1.2)
        v = Vista(f, meio - 20, 440, S)
        v.chao(-1.45, 1.3, "de lado, andando")
        desenho(escala(f, v, k_), "lado")
        Vista(f, x0 + 580, 440, S).robo(0)
        v2 = Vista(f, meio - 60, 700, S)
        g = desenho

        def antes(vv, g=g):
            if g is g3:
                lama(vv, -1.1, 0.7)
        cavando(v2, f, desenho, k_, ang, desloc, -0.85, antes)
        f.texto(meio - 60, 700 + 0.85 * S + 22, "cavando", 15, "#9a9ea8", ancora="middle")
        v3 = Vista(f, x0 + 560, 700, S * k_ * 0.8)
        desenho(v3, "aviso")
        f.texto(x0 + 560, 700 + 0.85 * S + 22, "o aviso no chão", 15, "#9a9ea8", ancora="middle")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 905 + k * 28, "• " + t, 16)
    f.texto(40, 1072, "Na escala da §12.1 (uns 0,7 m). O túnel: o escavador some fora do muro e sai dentro da base uns segundos "
            "depois do aviso. A vida, a velocidade e o tempo do túnel ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- o bombardeiro

def b1(v, pose):
    """B1 · A vespa-bomba: o abdome é um saco de fogo; no mergulho ela dobra o saco para a frente."""
    mergulho = pose == "mergulho"
    for k, x in enumerate((-0.12, 0.05, 0.2)):
        v.linha((x, 0.92), (x - 0.12 + k * 0.08, 0.6), C["escura"], 2.5)
        v.linha((x - 0.12 + k * 0.08, 0.6), (x - 0.2 + k * 0.1, 0.45), C["escura"], 2)
    if mergulho:
        asa(v, [(0.05, 1.15), (0.9, 1.3), (1.05, 1.22), (0.2, 1.08)], 0.5)
        # o saco dobrado por baixo, para a frente
        segmentos(v, (-0.55, 0.62), 0.42, 0.3, 35, 4, C["ocre_claro"])
        for a, b in (((-0.82, 0.6), (-0.58, 0.85)), ((-0.62, 0.42), (-0.38, 0.72))):
            fresta(v, [a, b])
        espinho(v, (-0.9, 0.38), 215, 0.2, 0.06)
        tapa(v, (0.15, 0.9), (-0.25, 0.75), 0.12, 0.1, C["escura"])
    else:
        asa(v, [(0.0, 1.16), (0.75, 1.62), (1.35, 1.66), (1.2, 1.48), (0.25, 1.1)], 0.45,
            [((0.05, 1.15), (1.25, 1.6)), ((0.4, 1.3), (1.0, 1.42))])
        asa(v, [(0.1, 1.1), (0.7, 1.32), (1.0, 1.3), (0.3, 1.04)], 0.4)
        tapa(v, (0.25, 0.95), (0.42, 0.9), 0.08, 0.07, C["escura"])
        segmentos(v, (0.95, 0.82), 0.6, 0.38, -16, 5, C["ocre_claro"])
        for a, b in (((0.62, 1.05), (0.72, 0.6)), ((0.86, 1.0), (0.95, 0.52)), ((1.1, 0.93), (1.18, 0.5))):
            fresta(v, [a, b])
        espinho(v, (1.52, 0.66), -25, 0.24, 0.06)
    segmentos(v, (0.02, 0.98), 0.28, 0.21, 0, 2)
    espinho(v, (0.0, 1.17), 95, 0.12, 0.05)
    elipse(v, (-0.38, 1.02), 0.17, 0.15, C["ocre"])
    olhos(v, [(-0.45, 1.06)], 0.07)
    v.linha((-0.5, 1.13), (-0.68, 1.32), C["escura"], 2)
    tapa(v, (-0.5, 0.94), (-0.62, 0.86), 0.05, 0.02, C["junta"])


def b2(v, pose):
    """B2 · O besouro-telha: casca grossa, élitros abertos; no mergulho fecha tudo e cai como pedra."""
    mergulho = pose == "mergulho"
    for k, x in enumerate((-0.35, -0.05, 0.25)):
        v.linha((x, 0.78), (x - 0.08, 0.6), C["escura"], 3)
        v.linha((x - 0.08, 0.6), (x + 0.06, 0.52), C["escura"], 2.5)
    if not mergulho:
        asa(v, [(-0.1, 1.15), (0.55, 1.75), (1.25, 1.6), (0.4, 1.12)], 0.42, [((-0.05, 1.15), (1.1, 1.6))])
    # o corpo, a casca e as costuras acesas
    elipse(v, (0.05, 0.9), 0.72, 0.22, C["barriga"])
    if mergulho:
        segmentos(v, (0.08, 1.02), 0.76, 0.3, 0, 3, C["ocre"])
        fresta(v, [(-0.6, 1.02), (0.0, 1.3), (0.75, 1.05)], larg=4)
        fresta(v, [(-0.2, 0.82), (0.5, 0.8)], larg=3)
    else:
        for s, ang in ((1, 32), (-1, 22)):
            g = VistaGirada(v.f, v.ox, v.oy, v.S, (-0.55, 1.05), ang)
            g.d = (0.0, 0.0)
            segmentos(g, (0.12, 1.12), 0.7, 0.17, 0, 3, C["ocre"] if s > 0 else _esc(C["ocre"], 0.7))
            espinho(g, (0.8, 1.12), 0, 0.14, 0.06)
        fresta(v, [(-0.55, 0.98), (0.6, 0.95)], larg=3)
    for x in (-0.3, 0.1, 0.45):
        espinho(v, (x, 0.72), -95, 0.12, 0.05)
    # a cabeça de aríete
    v.poli([(-0.62, 1.08), (-1.05, 0.98), (-1.12, 0.88), (-0.62, 0.78)], C["ocre_claro"], True)
    espinho(v, (-1.05, 0.98), 160, 0.22, 0.07)
    olhos(v, [(-0.7, 0.94)], 0.045)


def b3(v, pose):
    """B3 · A libélula de ácido: corpo comprido e quatro asas; o fim da cauda é ácido que estoura no telhado."""
    rasante = pose == "mergulho"
    asa(v, [(-0.05, 1.18), (0.4, 1.36), (1.25, 1.42), (1.3, 1.34), (0.2, 1.16)], 0.4,
        [((0.0, 1.18), (1.25, 1.39))])
    asa(v, [(0.05, 1.16), (0.6, 1.5), (1.05, 1.62), (1.1, 1.55), (0.25, 1.13)], 0.35)
    for k, x in enumerate((-0.15, 0.0, 0.12)):
        v.linha((x, 1.05), (x - 0.18, 0.86), C["escura"], 2)
    segmentos(v, (0.0, 1.12), 0.22, 0.13, 0, 2)
    elipse(v, (-0.3, 1.14), 0.14, 0.13, C["ocre"])
    olhos(v, [(-0.33, 1.18), (-0.4, 1.12)], 0.06)
    # a cauda: gomos finos e, no fim, o ácido
    if rasante:
        pts = [(0.25, 1.08), (0.55, 1.0), (0.82, 0.86), (1.02, 0.66), (1.12, 0.44)]
    else:
        pts = [(0.25, 1.1), (0.55, 1.07), (0.85, 1.03), (1.15, 0.98), (1.45, 0.92)]
    for a, b in zip(pts, pts[1:]):
        tapa(v, a, b, 0.09, 0.08, C["ocre"])
        v.circ(b, 0.045, C["junta"])
    fim = pts[-1]
    d = (fim[0] - pts[-2][0], fim[1] - pts[-2][1])
    l = math.hypot(*d)
    cc = (fim[0] + d[0] / l * 0.28, fim[1] + d[1] / l * 0.28)
    translucido(v, cc, 0.3, 0.13, math.degrees(math.atan2(d[1], d[0])), C["acido"], 0.75)
    v.circ(cc, 0.06, C["acido"], brilho=True)


def mergulho(f, v, desenho, k, ang, alvo_x, rotulo):
    """O bicho (`k` vezes menor) girado para o mergulho, o prédio embaixo e o rastro."""
    predio(v, alvo_x - 0.7, alvo_x + 0.7, 1.6)
    t = (alvo_x + 0.15, 2.05)
    rastro(v, (t[0] + 1.05, t[1] + 0.8), (t[0] + 0.3, t[1] + 0.22), sep=0.1)
    g = VistaGirada(f, v.ox + t[0] * v.S, v.oy - t[1] * v.S + 1.0 * v.S * k, v.S * k, (0.0, 1.0), ang)
    desenho(g, "mergulho")
    f.texto(v.ox, v.oy + 30, rotulo, 15, "#9a9ea8", ancora="middle")


BOMBARDEIRO = [
    ("B1 · Vespa-bomba", "o abdome é um saco de fogo", b1, 55,
     ["Cintura fina e um abdome grande, de faixas acesas em brasa.",
      "Mergulha dobrando o saco para a frente, por baixo do corpo.",
      "Estoura em fogo: o mais rápido e o de menos vida."]),
    ("B2 · Besouro-telha", "casca grossa, cai como pedra", b2, 70,
     ["Voa pesado, de élitros abertos; as costuras da casca acesas.",
      "No mergulho fecha a casca e cai reto, como uma telha.",
      "Estoura na batida: o mais lento e o de mais vida."]),
    ("B3 · Libélula de ácido", "quatro asas e a cauda de ácido", b3, 18,
     ["Comprida e rápida, quatro asas, olhos enormes.",
      "Não mergulha: dá um rasante e arrasta a cauda no telhado.",
      "Estoura em ácido, que corrói o prédio por uns segundos."]),
]


def folha_bombardeiro():
    f = Folha(1920, 1090)
    f.texto(40, 52, "O bombardeiro (estágio 3) · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Voa, mergulha nos prédios e estoura (§12.1). A resposta: a torre antiaérea e os mísseis. O robô de "
            "1,2 m e a régua dão a escala.", 17, "#a9adb6")
    S, K = 180, 0.4
    for i, (nome, frase, desenho, ang, linhas) in enumerate(BOMBARDEIRO):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1040" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 300
        Vista(f, x0 + 30, 470, S).regua(0, 1.2)
        v = Vista(f, meio, 470, S)
        v.chao(-1.45, 1.25, "de lado, voando")
        desenho(escala(f, v, K, -0.25, 0.85 - 1.0 * K), "lado")
        Vista(f, x0 + 585, 470, S).robo(0)
        v2 = Vista(f, meio - 20, 860, 120)
        v2.chao(-2.2, 2.2, "")
        mergulho(f, v2, desenho, K, ang, -0.5, "o mergulho num prédio" if desenho is not b3 else "o rasante num prédio")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 935 + k * 28, "• " + t, 16)
    f.texto(40, 1072, "Na escala da §12.1 (1 m de asa). O estouro fere o prédio e quem estiver perto; o robô e a torre derrubam o bombardeiro no ar. "
            "A vida, a velocidade e o dano ficam para acertar jogando.", 14, "#80858f")
    return f


# ---------------------------------------------------------------- a matriz

def m1(v, pose):
    """M1 · A rainha-sacola: um saco de ovos enorme nas costas, aceso por dentro; as crias caem por baixo."""
    for lo in (True, False):
        dx = 0.25 if lo else 0.0
        pata(v, (-0.9 + dx, 1.6), (-1.5 + dx, 3.0), (-2.2 + dx, 0.0), 0.14, lo, dentes=5)
        pata(v, (-0.6 + dx, 1.55), (-0.3 + dx, 3.1), (0.1 + dx, 0.0), 0.14, lo, dentes=5)
        pata(v, (-0.3 + dx, 1.55), (0.7 + dx, 2.9), (1.6 + dx, 0.0), 0.14, lo, dentes=5)
    # o saco
    translucido(v, (0.85, 1.95), 1.35, 0.95, -8, "#e0a060", 0.55)
    for x, y in ((0.3, 2.2), (0.7, 2.5), (1.1, 2.3), (1.5, 2.0), (0.5, 1.7), (0.95, 1.85), (1.35, 1.55),
                 (0.2, 1.75), (0.75, 1.3), (1.75, 2.3)):
        ovo(v, (x, y), 0.15, 0.11)
    for k in range(5):
        x = 0.05 + k * 0.38
        v.traco([(x, 2.75 - abs(k - 2) * 0.1), (x + 0.12, 1.95), (x + 0.02, 1.08 + abs(k - 2) * 0.06)],
                C["ocre"], 6)
    if pose == "crias":
        for x in (0.4, 0.85, 1.3):
            fresta(v, [(x - 0.1, 1.07), (x + 0.1, 1.05)], larg=5)
        for x, y, a in ((0.45, 0.6, -60), (0.9, 0.3, -80), (1.35, 0.75, -50)):
            cria(v, x, y, 1.6, a)
        for x in (-0.5, 0.2, 1.9, 2.4):
            cria(v, x, 0.0, 1.6)
    # o tórax e a cabeça
    segmentos(v, (-0.75, 1.75), 0.48, 0.35, 10, 3)
    for x in (-1.0, -0.75, -0.5):
        espinho(v, (x, 2.08 + (0.04 if x == -0.75 else 0)), 100, 0.25, 0.08)
    elipse(v, (-1.35, 1.6), 0.28, 0.22, C["ocre_claro"], -15)
    olhos(v, [(-1.45, 1.68), (-1.52, 1.62), (-1.38, 1.62)], 0.045)
    for s in (0.0, 0.08):
        tapa(v, (-1.55, 1.48 - s), (-1.82, 1.28 - s), 0.08, 0.02, C["osso"])


def m2(v, pose):
    """M2 · A mãe-carregadora: as crias vão agarradas nas costas, num cesto de espinhos, e pulam quando ela para."""
    for lo in (True, False):
        dx = 0.25 if lo else 0.0
        pata(v, (-0.8 + dx, 1.35), (-1.3 + dx, 2.7), (-2.1 + dx, 0.0), 0.16, lo, dentes=5)
        pata(v, (-0.4 + dx, 1.3), (-0.2 + dx, 2.75), (0.3 + dx, 0.0), 0.16, lo, dentes=5)
        pata(v, (0.0 + dx, 1.3), (0.9 + dx, 2.6), (1.8 + dx, 0.0), 0.16, lo, dentes=5)
    # o abdome largo e o cesto
    segmentos(v, (0.75, 1.45), 1.05, 0.62, -5, 5, C["ocre"])
    for k in range(7):
        x = -0.15 + k * 0.3
        y = 1.45 + 0.6 * math.sqrt(max(0.0, 1 - ((x - 0.75) / 1.05) ** 2))
        espinho(v, (x, y - 0.05), 95 - (x - 0.75) * 14, 0.45, 0.09)
    if pose == "crias":
        for x, y, a in ((0.2, 2.25, 10), (1.2, 2.2, -10)):
            cria(v, x, y, 1.5, a)
        for (a, b, k) in (((0.6, 2.2), (2.3, 0.0), 1), ((0.9, 2.2), (2.9, 0.4), 2), ((0.4, 2.2), (-0.6, 0.6), 3)):
            meio = ((a[0] + b[0]) / 2, max(a[1], b[1]) + 0.9)
            v.traco([a, meio, b], "#8a7f73", 2, tracejado=True, opac=0.7)
            cria(v, b[0], b[1], 1.5, -20 * k)
        for x in (-0.9, 2.6):
            cria(v, x, 0.0, 1.5)
    else:
        for k, x in enumerate((0.0, 0.3, 0.6, 0.9, 1.2, 1.5)):
            y = 1.45 + 0.62 * math.sqrt(max(0.0, 1 - ((x - 0.75) / 1.05) ** 2))
            cria(v, x, y - 0.06, 1.5, (k % 3 - 1) * 15)
    # o tórax, a cabeça e as foices
    segmentos(v, (-0.65, 1.45), 0.45, 0.33, 0, 3)
    elipse(v, (-1.15, 1.35), 0.3, 0.25, C["ocre_claro"], -10)
    olhos(v, [(-1.28, 1.45), (-1.36, 1.38), (-1.2, 1.4), (-1.3, 1.3)], 0.045)
    tapa(v, (-1.1, 1.5), (-1.55, 2.05), 0.12, 0.1, C["ocre"])
    lamina(v, (-1.55, 2.05), (-1.95, 1.05), 0.16, C["escura"], 5, -1, 0.1)
    v.circ((-1.55, 2.05), 0.07, C["junta"])


def m3(v, pose):
    """M3 · A matriz de ovipositor: uma cauda comprida que planta os ovos no chão; os ovos chocam crias."""
    for lo in (True, False):
        dx = 0.25 if lo else 0.0
        pata(v, (-1.1 + dx, 1.5), (-1.6 + dx, 2.8), (-2.3 + dx, 0.0), 0.13, lo, dentes=5)
        pata(v, (-0.8 + dx, 1.45), (-0.55 + dx, 2.9), (-0.15 + dx, 0.0), 0.13, lo, dentes=5)
        pata(v, (-0.5 + dx, 1.45), (0.3 + dx, 2.7), (1.0 + dx, 0.0), 0.13, lo, dentes=5)
    # o abdome comprido e o ovipositor
    segmentos(v, (0.35, 1.5), 0.85, 0.38, -6, 5, C["ferrugem"])
    if pose == "crias":
        pts = [(1.15, 1.35), (1.6, 1.0), (1.95, 0.55), (2.15, 0.05), (2.2, -0.25)]
    else:
        pts = [(1.15, 1.4), (1.65, 1.3), (2.1, 1.05), (2.45, 0.7), (2.6, 0.35)]
    for a, b in zip(pts, pts[1:]):
        tapa(v, a, b, 0.13, 0.1, C["ferrugem"])
        v.circ(b, 0.06, C["junta"])
    fresta(v, [pts[-2], pts[-1]], larg=4)
    for x in (0.0, 0.35, 0.7):
        espinho(v, (x, 1.86 - abs(x - 0.35) * 0.1), 95, 0.2, 0.07)
    if pose == "crias":
        for x in (2.5, 2.75, 3.0):
            ovo(v, (x, 0.06), 0.13, 0.08)
        for k, (x, y) in enumerate(((3.25, 0.05), (3.45, 0.1), (3.35, 0.24))):
            ovo(v, (x, y), 0.13, 0.08, 20 * k)
        v.poli([(3.15, 0.0), (3.2, 0.12), (3.3, 0.05)], C["ponta"], True)
        cria(v, 3.7, 0.0, 1.5)
        cria(v, 3.95, 0.0, 1.5, 10)
    # o tórax e a cabeça
    segmentos(v, (-0.85, 1.6), 0.42, 0.3, 8, 3)
    elipse(v, (-1.4, 1.55), 0.24, 0.19, C["ocre_claro"], -20)
    olhos(v, [(-1.5, 1.62), (-1.56, 1.56)], 0.045)
    v.linha((-1.55, 1.7), (-1.9, 2.15), C["escura"], 2.5)
    v.linha((-1.5, 1.72), (-1.75, 2.25), C["escura"], 2.5)


MATRIZ = [
    ("M1 · Rainha-sacola", "um saco de ovos aceso nas costas", m1,
     ["O saco translúcido, com os ovos acesos e cintas de casca.",
      "As crias caem por fendas embaixo do saco, enquanto ela anda.",
      "O ponto fraco: o saco (o tiro nele mata as crias de dentro)."]),
    ("M2 · Mãe-carregadora", "as crias vão nas costas", m2,
     ["Larga e baixa, um cesto de espinhos nas costas, cheio de crias.",
      "Quando ela para ou apanha, as crias pulam em leque.",
      "O ponto fraco: derrubar a mãe antes de ela parar."]),
    ("M3 · Ovipositor", "planta os ovos no chão", m3,
     ["Comprida, com uma cauda de gomos que termina numa agulha acesa.",
      "Para, crava a cauda e deixa um grupo de ovos acesos no chão.",
      "Os ovos chocam uns segundos depois: dá para estourar antes."]),
]


def folha_matriz():
    f = Folha(1920, 1090)
    f.texto(40, 52, "A matriz (estágio 3, elite) · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "Lenta e grande (uns 3 m), solta crias enquanto vive (§12.1). A resposta: o foco do robô e a armadura. "
            "As crias são rastejadores pequenos.", 17, "#a9adb6")
    S = 74
    for i, (nome, frase, desenho, linhas) in enumerate(MATRIZ):
        x0 = i * 640
        if i > 0:
            f.add(f'<line x1="{x0}" y1="110" x2="{x0}" y2="1040" stroke="#30333a" stroke-width="2"/>')
        f.texto(x0 + 40, 140, nome, 25, "#ee7c2c", "bold")
        f.texto(x0 + 40, 166, frase, 16, "#c9ccd3")
        meio = x0 + 300
        Vista(f, x0 + 30, 470, S).regua(0, 3.5)
        v = Vista(f, meio, 470, S)
        v.chao(-2.6, 2.9 if desenho is not m3 else 3.3, "de lado")
        desenho(v, "lado")
        Vista(f, x0 + 605, 470, S).robo(0)
        v2 = Vista(f, meio - 20, 860, S)
        v2.chao(-2.6, 3.4 if desenho is m3 else 2.9, "soltando as crias")
        desenho(v2, "crias")
        for k, t in enumerate(linhas):
            f.texto(x0 + 40, 935 + k * 28, "• " + t, 16)
    f.texto(40, 1072, "A matriz é rara no estágio 3 e mais comum no 4. A vida (25 corredores), o ritmo das crias e quantas "
            "saem ficam para acertar jogando.", 14, "#80858f")
    return f


if __name__ == "__main__":
    FOLHAS = {"escavador": (folha_escavador, "rascunho2d_escavador"),
              "bombardeiro": (folha_bombardeiro, "rascunho2d_bombardeiro"),
              "matriz": (folha_matriz, "rascunho2d_matriz")}
    for nome in sys.argv[1:] or list(FOLHAS):
        fazer, arquivo = FOLHAS[nome]
        salvar(fazer(), arquivo)
