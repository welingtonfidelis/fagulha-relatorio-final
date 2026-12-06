#!/usr/bin/env python3
"""Rascunho 2D da H9 (doc §130): a tropa e o robô do jogador com o tom do jogo, em três caminhos.

Cada fileira é um caminho: os cinco da tropa (atirador, chama, antiaéreo, pesado e reparador) e o robô do jogador,
na mesma escala, com as notas à direita. Sai em tools/capturas/rascunho2d_tropa.svg/.png.
Rodar: python3 tools/rascunhos_tropa.py. Usa a folha, a vista e a pintura de rascunhos_2d.py.
Medidas em metros, y para cima, o chão em 0.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import COR, Folha, Vista, salvar  # noqa: E402

VIDRO = "#16233b"


def mancha(v, pts, c, opac):
    v.f.add(f'<polygon points="{v._pts(pts)}" fill="{c}" opacity="{opac}"/>')


def risco(v, a, b, c="#e6e4dc", larg=1.2, opac=0.7):
    x0, y0 = v.p(*a)
    x1, y1 = v.p(*b)
    v.f.add(f'<line x1="{x0:.1f}" y1="{y0:.1f}" x2="{x1:.1f}" y2="{y1:.1f}" stroke="{c}" stroke-width="{larg}" '
            f'opacity="{opac}" stroke-linecap="round"/>')


def estencil(v, x, y, t, tam, c="#e9e7e0"):
    X, Y = v.p(x, y)
    v.f.texto(X, Y, t, tam, c, "bold", "middle")


def desgaste(v, cx, cy, w, h, semente):
    """Riscos claros, uma lasca escura e a ferrugem escorrida, numa chapa de w × h em volta de (cx, cy)."""
    k = semente * 7.13
    for i in range(3):
        fx = math.sin(k + i * 2.1) * 0.35 * w
        fy = math.cos(k * 1.7 + i) * 0.3 * h
        a = (cx + fx, cy + fy)
        risco(v, a, (a[0] + w * 0.18, a[1] - h * 0.07))
    canto = (cx + w * 0.5, cy + h * 0.5)
    v.poli([canto, (canto[0] - w * 0.16, canto[1]), (canto[0], canto[1] - h * 0.14)], "#2b2c30", contorno=False)
    fx = math.sin(k * 3.1) * 0.25 * w
    mancha(v, [(cx + fx - 0.012, cy - h * 0.1), (cx + fx + 0.012, cy - h * 0.1), (cx + fx + 0.006, cy - h * 0.5),
               (cx + fx - 0.004, cy - h * 0.5)], "#8a4b25", 0.75)


# ---------------------------------------------------------------- o humanoide de frente (T1 e T3, e o robô)

def humano(v, x, s, pal, cab=(0.26, 0.22), cab_k=0.05, visor="fenda", tronco=0.34, perna=1.0, ombreira=False,
           gasto=False, numero=None, atras=None, frente=None, semente=1, trapezio=False, fino=1.0, joelheira=None):
    """Um robô humanoide de frente. `pal`: chapa, chapa2, junta, marca, olho. `perna` alonga as pernas; `trapezio`
    afina a cintura; `fino` afina braços e pernas; `joelheira` pinta uma placa no joelho."""
    L = 0.42 * perna  # o alto das pernas (do chão à pelve)
    tw = tronco * s
    yp = L * s + 0.05 * s  # a pelve
    yt0, yt1 = yp + 0.03 * s, yp + 0.36 * s  # o tronco
    cw, ch = cab[0] * s, cab[1] * s
    yc = yt1 + 0.05 * s + ch / 2
    a = {"mao_d": (x + tw / 2 + 0.08 * s, yt0 - 0.12 * s), "mao_e": (x - tw / 2 - 0.08 * s, yt0 - 0.12 * s),
         "ombro_d": (x + tw / 2 + 0.05 * s, yt1 - 0.03 * s), "ombro_e": (x - tw / 2 - 0.05 * s, yt1 - 0.03 * s),
         "cab": (x, yc), "topo": yc + ch / 2, "tronco": (x, (yt0 + yt1) / 2), "tw": tw}
    if atras:
        atras(v, x, s, a)
    for sd in (-1, 1):  # as pernas
        px = x + sd * 0.1 * s
        v.caixa(px, 0.05 * s, 0.17 * s, 0.1 * s, pal["junta"], 0.02 * s)
        v.caixa(px, (0.1 + L * 0.27) * s, 0.13 * s * fino, L * 0.5 * s, pal["chapa"], 0.025 * s)
        v.circ((px, (0.1 + L * 0.55) * s), 0.045 * s, pal["junta"])
        v.caixa(px, (0.1 + L * 0.8) * s, 0.14 * s * fino, L * 0.42 * s, pal["chapa2"], 0.025 * s)
        if joelheira:
            v.caixa(px, (0.1 + L * 0.53) * s, 0.12 * s, 0.08 * s, joelheira, 0.025 * s)
        if gasto:
            desgaste(v, px, (0.1 + L * 0.27) * s, 0.13 * s, L * 0.5 * s, semente + sd)
    v.caixa(x, yp, 0.3 * s, 0.1 * s, pal["junta"], 0.02 * s)
    for sd in (-1, 1):  # os braços
        bx = x + sd * (tw / 2 + 0.075 * s)
        v.caixa(bx, yt1 - 0.13 * s, 0.1 * s * fino, 0.2 * s, pal["chapa2"], 0.02 * s)
        v.circ((bx, yt1 - 0.25 * s), 0.04 * s, pal["junta"])
        v.caixa(bx, yt1 - 0.36 * s, 0.11 * s * fino, 0.2 * s, pal["chapa"], 0.025 * s)
        v.caixa(bx, yt0 - 0.12 * s, 0.09 * s, 0.07 * s, pal["junta"], 0.02 * s)
    if trapezio:
        v.poli([(x - tw * 0.36, yt0), (x + tw * 0.36, yt0), (x + tw * 0.56, yt1 - 0.05 * s), (x + tw * 0.46, yt1),
                (x - tw * 0.46, yt1), (x - tw * 0.56, yt1 - 0.05 * s)], pal["chapa"])
        v.poli([(x - tw * 0.3, yt1 - 0.2 * s), (x + tw * 0.3, yt1 - 0.2 * s), (x + tw * 0.4, yt1 - 0.05 * s),
                (x - tw * 0.4, yt1 - 0.05 * s)], pal["chapa2"])
    else:
        v.caixa(x, (yt0 + yt1) / 2, tw, yt1 - yt0, pal["chapa"], 0.04 * s)
        v.caixa(x, yt1 - 0.11 * s, tw * 0.66, 0.13 * s, pal["chapa2"], 0.03 * s)
    v.caixa(x, yt0 + 0.07 * s, tw * 0.8, 0.035 * s, pal["marca"], 0.0, contorno=False)
    if gasto:
        desgaste(v, x, (yt0 + yt1) / 2, tw, yt1 - yt0, semente)
    if numero:
        estencil(v, x, yt1 - 0.15 * s, numero, 0.075 * s * v.S, "#d9d7cf")
    for sd in (-1, 1):
        if ombreira:
            ox = x + sd * (tw / 2 + 0.06 * s)
            v.caixa(ox, yt1 - 0.01 * s, 0.19 * s, 0.11 * s, pal["chapa"], 0.035 * s)
            v.caixa(ox, yt1 - 0.04 * s, 0.17 * s, 0.025 * s, pal["marca"], 0.0, contorno=False)
        else:
            v.circ((x + sd * (tw / 2 + 0.05 * s), yt1 - 0.03 * s), 0.055 * s, pal["junta"])
    v.caixa(x, yt1 + 0.03 * s, 0.08 * s, 0.06 * s, pal["junta"], 0.01 * s)
    v.caixa(x, yc, cw, ch, pal["chapa"], cab_k * s)
    if visor == "fenda":
        v.caixa(x, yc + ch * 0.05, cw * 0.78, ch * 0.2, VIDRO, 0.01 * s)
        v.luz(x, yc + ch * 0.05, cw * 0.62, ch * 0.06, c=pal["olho"])
    elif visor == "t":
        v.caixa(x, yc + ch * 0.12, cw * 0.8, ch * 0.16, VIDRO, 0.01 * s)
        v.caixa(x, yc - ch * 0.12, cw * 0.14, ch * 0.4, VIDRO, 0.01 * s)
        v.luz(x, yc + ch * 0.12, cw * 0.64, ch * 0.05, c=pal["olho"])
    elif visor == "olho":
        v.caixa(x, yc, cw * 0.7, ch * 0.42, VIDRO, 0.03 * s)
        v.circ((x + cw * 0.12, yc), ch * 0.1, pal["olho"], brilho=True)
    if gasto:
        risco(v, (x - cw * 0.35, yc + ch * 0.32), (x - cw * 0.1, yc + ch * 0.22))
    if frente:
        frente(v, x, s, a)
    return a


def fuzil(v, x, s, a, c=None):
    c = c or COR["escuro"]
    m = a["mao_d"]
    v.barra((m[0] - 0.02 * s, m[1] + 0.02 * s), (a["ombro_e"][0] - 0.02 * s, a["ombro_e"][1] - 0.02 * s), 0.06 * s,
            c, 0.01 * s)
    v.caixa(m[0] - 0.12 * s, m[1] + 0.1 * s, 0.05 * s, 0.1 * s, c, 0.01 * s, rot=35)
    v.circ((a["ombro_e"][0] - 0.02 * s, a["ombro_e"][1] - 0.02 * s), 0.03 * s, COR["laranja"])


def tanques_atras(v, x, s, a, c=None):
    for sd in (-1, 1):
        v.caixa(x + sd * 0.09 * s, a["ombro_d"][1] + 0.08 * s, 0.11 * s, 0.24 * s, c or COR["laranja"], 0.05 * s)


def bocal(v, x, s, a):
    m = a["mao_d"]
    v.barra(m, (m[0] + 0.06 * s, m[1] - 0.2 * s), 0.05 * s, COR["escuro"], 0.01 * s)
    v.linha((m[0] - 0.02 * s, m[1] - 0.05 * s), (a["tronco"][0] + 0.08 * s, a["tronco"][1] - 0.04 * s), "#2b2c30", 2)
    v.circ((m[0] + 0.06 * s, m[1] - 0.22 * s), 0.025 * s, COR["fogo"], brilho=True)


def casulo(v, x, s, a, c=None):
    o = a["ombro_d"]
    cx, cy = o[0] + 0.03 * s, o[1] + 0.13 * s
    v.caixa(cx, cy, 0.25 * s, 0.2 * s, c or COR["metal"], 0.03 * s)
    for i in (-1, 1):
        for j in (-1, 1):
            v.circ((cx + i * 0.055 * s, cy + j * 0.045 * s), 0.032 * s, "#1e1f22")


def canhao_braco(v, x, s, a):
    m = a["mao_d"]
    v.caixa(m[0] + 0.02 * s, m[1] + 0.05 * s, 0.15 * s, 0.3 * s, COR["escuro"], 0.03 * s)
    v.circ((m[0] + 0.02 * s, m[1] - 0.02 * s), 0.06 * s, "#1e1f22")
    v.circ((m[0] + 0.02 * s, m[1] - 0.02 * s), 0.035 * s, COR["laranja2"])


def solda_mao(v, x, s, a):
    m = a["mao_d"]
    v.barra(m, (m[0] + 0.05 * s, m[1] - 0.15 * s), 0.04 * s, COR["escuro"], 0.01 * s)
    v.circ((m[0] + 0.05 * s, m[1] - 0.17 * s), 0.025 * s, COR["azul"], brilho=True)


def braco_costas(v, x, s, a, c=None):
    """O braço de ferramenta nas costas, por cima do ombro esquerdo."""
    o = a["ombro_e"]
    base = (x - 0.08 * s, o[1] + 0.02 * s)
    cot = (o[0] - 0.08 * s, o[1] + 0.22 * s)
    ponta = (o[0] - 0.16 * s, o[1] + 0.06 * s)
    v.barra(base, cot, 0.05 * s, c or COR["laranja"], 0.01 * s)
    v.barra(cot, ponta, 0.04 * s, c or COR["laranja"], 0.01 * s)
    v.circ(cot, 0.025 * s, COR["escuro"])
    v.circ(ponta, 0.022 * s, COR["azul"], brilho=True)


def mochila_pulo(v, x, s, a):
    for sd in (-1, 1):
        v.caixa(x + sd * 0.1 * s, a["ombro_d"][1] - 0.02 * s, 0.1 * s, 0.2 * s, COR["metal"], 0.03 * s)
    v.caixa(x, a["ombro_d"][1] + 0.02 * s, 0.24 * s, 0.1 * s, COR["metal2"], 0.03 * s)


def antena(v, x, s, a, dx=0.08):
    t = a["topo"]
    v.linha((x + dx * s, t - 0.02 * s), (x + (dx + 0.03) * s, t + 0.14 * s), "#8a8d94", 2)
    v.circ((x + (dx + 0.03) * s, t + 0.14 * s), 0.014 * s, COR["fogo"], brilho=True)


def junta(*fs):
    def f(v, x, s, a):
        for g in fs:
            g(v, x, s, a)
    return f


# ---------------------------------------------------------------- T1: endurecer o que existe

T1_BASE = {"chapa": "#a19f97", "chapa2": "#83817a", "junta": "#3a3b40", "olho": "#ff9a52"}


def t1_pal(marca):
    return dict(T1_BASE, marca=marca)


def t1(v, x, tipo):
    s = 1.0
    if tipo == "atirador":
        humano(v, x, s, t1_pal("#a8473a"), gasto=True, numero="07", frente=fuzil, semente=1)
    elif tipo == "chama":
        humano(v, x, s, t1_pal("#c8692a"), gasto=True, numero="12", atras=tanques_atras, frente=bocal, semente=2)
    elif tipo == "antiaereo":
        humano(v, x, s, t1_pal("#4f7c86"), gasto=True, numero="21", frente=casulo, semente=3)
    elif tipo == "pesado":
        humano(v, x, 1.18, t1_pal("#7a7d55"), cab=(0.24, 0.2), tronco=0.4, ombreira=True, gasto=True, numero="30",
               frente=canhao_braco, semente=4)
    elif tipo == "reparador":
        humano(v, x, s, t1_pal("#d8c25a"), gasto=True, numero="44", atras=braco_costas, frente=solda_mao, semente=5)
    else:
        pal = {"chapa": "#c7c5bd", "chapa2": "#9e9c95", "junta": "#33363d", "marca": "#2f6fd6", "olho": COR["azul"]}
        humano(v, x, 1.0, pal, cab=(0.28, 0.23), gasto=True, atras=mochila_pulo, frente=antena, semente=6)


# ---------------------------------------------------------------- T2: o serviço industrial, de duas patas

T2_PAL = {"chapa": "#d0a23c", "chapa2": "#a77f2a", "junta": "#2e2f33", "faixa": "#1e1f22"}


def listras(v, cx, cy, w, h, c1="#1e1f22", c2="#d0a23c"):
    v.caixa(cx, cy, w, h, c2, 0.0)
    n = max(2, int(w / (h * 1.2)))
    for k in range(n):
        a = cx - w / 2 + k * w / n
        v.poli([(a, cy - h / 2), (a + w / n * 0.5, cy - h / 2), (a + w / n, cy + h / 2), (a + w / n * 0.5, cy + h / 2)],
               c1, contorno=False)


def pata_ave(v, quad, s, c, longe=False, passo=0.0):
    joelho = (quad[0] + 0.2 * s, quad[1] - 0.28 * s)
    tornoz = (quad[0] - 0.02 * s + passo * s, 0.14 * s)
    v.barra(quad, joelho, 0.11 * s, c, 0.02 * s)
    v.barra(joelho, tornoz, 0.08 * s, c, 0.02 * s)
    v.circ(joelho, 0.05 * s, T2_PAL["junta"])
    v.poli([(tornoz[0] - 0.17 * s, 0.0), (tornoz[0] + 0.1 * s, 0.0), (tornoz[0] + 0.06 * s, 0.06 * s),
            (tornoz[0] - 0.02 * s, 0.14 * s), (tornoz[0] - 0.12 * s, 0.06 * s)], T2_PAL["junta"])


def andarilho(v, x, s, pal, topo=None, corpo=(0.62, 0.36), alto=0.78, frente_fn=None):
    """O andarilho de duas patas, de lado, olhando para a esquerda: uma caixa de carga em pernas de ave."""
    quad = (x + 0.05 * s, alto * s)
    pata_ave(v, (quad[0] + 0.04 * s, quad[1]), s, pal["chapa2"], passo=0.1)
    cw, ch = corpo[0] * s, corpo[1] * s
    cy = alto * s + ch * 0.35
    v.caixa(x, cy, cw, ch, pal["chapa"], 0.05 * s)
    listras(v, x + 0.02 * s, cy - ch * 0.32, cw * 0.86, ch * 0.16)
    v.caixa(x - cw * 0.5 + 0.03 * s, cy + ch * 0.12, 0.08 * s, ch * 0.34, VIDRO, 0.01 * s)
    v.luz(x - cw * 0.5 + 0.02 * s, cy + ch * 0.12, 0.03 * s, ch * 0.24, c=COR["fogo"])
    estencil(v, x + 0.08 * s, cy + ch * 0.02, pal.get("numero", "T-4"), 0.09 * s * v.S, "#2b2c30")
    pata_ave(v, quad, s, pal["chapa"], passo=-0.08)
    v.circ(quad, 0.06 * s, pal["junta"])
    if topo:
        topo(v, x, s, cy + ch / 2)
    if frente_fn:
        frente_fn(v, x, s, cy, cw, ch)


def t2_atirador_topo(v, x, s, y):
    v.caixa(x + 0.02 * s, y + 0.07 * s, 0.26 * s, 0.14 * s, T2_PAL["chapa2"], 0.03 * s)
    for dy in (0.04, 0.1):
        v.barra((x - 0.08 * s, y + dy * s), (x - 0.42 * s, y + dy * s), 0.03 * s, COR["escuro"], 0.005 * s)


def t2_chama_topo(v, x, s, y):
    v.caixa(x + 0.05 * s, y + 0.09 * s, 0.46 * s, 0.17 * s, COR["laranja"], 0.08 * s)
    v.caixa(x + 0.05 * s, y + 0.09 * s, 0.05 * s, 0.17 * s, COR["laranja2"], 0.0)


def t2_chama_frente(v, x, s, cy, cw, ch):
    a = (x - cw * 0.5, cy - ch * 0.25)
    v.barra(a, (a[0] - 0.2 * s, a[1] - 0.06 * s), 0.05 * s, COR["escuro"], 0.01 * s)
    v.circ((a[0] - 0.22 * s, a[1] - 0.065 * s), 0.025 * s, COR["fogo"], brilho=True)


def t2_aa_topo(v, x, s, y):
    v.caixa(x + 0.05 * s, y + 0.04 * s, 0.14 * s, 0.08 * s, COR["escuro"], 0.02 * s)
    c = (x + 0.0 * s, y + 0.2 * s)
    v.caixa(c[0], c[1], 0.34 * s, 0.18 * s, COR["metal"], 0.03 * s, rot=-28)
    for k in (-1, 1):
        cc = (c[0] - 0.16 * s * math.cos(math.radians(28)) + k * 0.04 * s * math.sin(math.radians(28)),
              c[1] + 0.16 * s * math.sin(math.radians(28)) + k * 0.04 * s * math.cos(math.radians(28)))
        v.circ(cc, 0.03 * s, "#1e1f22")


def t2_pesado_topo(v, x, s, y):
    v.caixa(x + 0.05 * s, y + 0.1 * s, 0.4 * s, 0.2 * s, COR["escuro"], 0.04 * s)
    v.barra((x - 0.1 * s, y + 0.12 * s), (x - 0.62 * s, y + 0.12 * s), 0.07 * s, COR["escuro"], 0.01 * s)
    v.caixa(x - 0.62 * s, y + 0.12 * s, 0.07 * s, 0.1 * s, COR["escuro"], 0.01 * s)


def t2_pesado_frente(v, x, s, cy, cw, ch):
    v.caixa(x - cw * 0.5 - 0.03 * s, cy - ch * 0.05, 0.06 * s, ch * 1.05, COR["metal"], 0.02 * s)
    for k in (-1, 1):
        v.circ((x - cw * 0.5 - 0.03 * s, cy + k * ch * 0.3), 0.015 * s, "#1e1f22")


def t2_rep_topo(v, x, s, y):
    base = (x + 0.12 * s, y + 0.04 * s)
    cot = (x - 0.05 * s, y + 0.3 * s)
    ponta = (x - 0.34 * s, y + 0.12 * s)
    v.caixa(base[0], base[1], 0.14 * s, 0.08 * s, COR["escuro"], 0.02 * s)
    v.barra(base, cot, 0.06 * s, "#e6e4dc", 0.01 * s)
    v.barra(cot, ponta, 0.05 * s, "#e6e4dc", 0.01 * s)
    v.circ(cot, 0.03 * s, COR["escuro"])
    v.caixa(ponta[0], ponta[1] - 0.03 * s, 0.05 * s, 0.07 * s, COR["escuro"], 0.01 * s)
    v.circ((ponta[0], ponta[1] - 0.08 * s), 0.025 * s, COR["azul"], brilho=True)


def t2_robo(v, x):
    """O robô do jogador no T2: o mesmo humanoide, de macacão de obra: capacete de aba, visor estreito, as listras."""
    pal = {"chapa": "#cfcdc5", "chapa2": "#9e9c95", "junta": "#2e2f33", "marca": "#d0a23c", "olho": COR["azul"]}

    def atras(v, x, s, a):
        mochila_pulo(v, x, s, a)

    def frente(v, x, s, a):
        t = a["tronco"]
        listras(v, t[0], t[1] - 0.02 * s, a["tw"] * 0.8, 0.05 * s)
        c = a["cab"]
        v.caixa(c[0], a["topo"] - 0.01 * s, 0.34 * s, 0.04 * s, "#d0a23c", 0.01 * s)  # a aba do capacete
        v.caixa(c[0], a["topo"] + 0.04 * s, 0.24 * s, 0.08 * s, "#d0a23c", 0.04 * s)
        v.luz(c[0] + 0.08 * s, a["topo"] + 0.05 * s, 0.04 * s, 0.025 * s, c=COR["fogo"])

    humano(v, x, 1.0, pal, cab=(0.25, 0.2), atras=atras, frente=frente, gasto=True, semente=8)


def t2(v, x, tipo):
    s = 1.0
    p = dict(T2_PAL)
    if tipo == "atirador":
        andarilho(v, x, s, dict(p, numero="A-07"), t2_atirador_topo)
    elif tipo == "chama":
        andarilho(v, x, s, dict(p, numero="C-12"), t2_chama_topo, frente_fn=t2_chama_frente)
    elif tipo == "antiaereo":
        andarilho(v, x, s, dict(p, numero="V-21"), t2_aa_topo)
    elif tipo == "pesado":
        andarilho(v, x, 1.2, dict(p, numero="P-30"), t2_pesado_topo, corpo=(0.66, 0.4), frente_fn=t2_pesado_frente)
    elif tipo == "reparador":
        andarilho(v, x, s, dict(p, chapa="#e2dfd5", chapa2="#b7b4aa", numero="R-44"), t2_rep_topo)
    else:
        t2_robo(v, x)


# ---------------------------------------------------------------- T3: o militar da colônia

T3_BASE = {"chapa": "#59636f", "chapa2": "#444c57", "junta": "#26272b", "marca": "#ee7c2c", "olho": "#ffb35c"}


def remendo(cor):
    """O remendo da função na ombreira direita."""
    def f(v, x, s, a):
        o = a["ombro_d"]
        v.caixa(o[0] + 0.01 * s, o[1] + 0.035 * s, 0.1 * s, 0.05 * s, cor, 0.01 * s)
    return f


def cupula(v, x, s, a):
    """A cúpula do capacete, atrás da cabeça: só o alto aparece."""
    c = a["cab"]
    v.circ((c[0], c[1] + 0.02 * s), 0.15 * s, T3_BASE["chapa2"])


def capacete(v, x, s, a):
    c = a["cab"]
    for sd in (-1, 1):
        v.caixa(c[0] + sd * 0.14 * s, c[1] - 0.03 * s, 0.045 * s, 0.15 * s, T3_BASE["chapa2"], 0.012 * s)


def t3(v, x, tipo):
    s = 1.0
    kw = dict(cab=(0.24, 0.22), cab_k=0.06, visor="t", tronco=0.36, perna=1.14, ombreira=True, trapezio=True,
              fino=0.82, joelheira="#ee7c2c")
    if tipo == "atirador":
        humano(v, x, s, T3_BASE, numero="07", atras=cupula, frente=junta(fuzil, capacete, remendo("#a8473a")), **kw)
    elif tipo == "chama":
        humano(v, x, s, T3_BASE, numero="12", atras=junta(tanques_atras, cupula),
               frente=junta(bocal, capacete, remendo("#c8692a")), **kw)
    elif tipo == "antiaereo":
        humano(v, x, s, T3_BASE, numero="21", atras=cupula, frente=junta(casulo, capacete, remendo("#4f9fb0")), **kw)
    elif tipo == "pesado":
        humano(v, x, 1.15, T3_BASE, numero="30", atras=cupula, frente=junta(canhao_braco, capacete, remendo("#8f9460")),
               **dict(kw, tronco=0.44, fino=1.0))
    elif tipo == "reparador":
        humano(v, x, s, dict(T3_BASE, chapa="#b9bcbf", chapa2="#8d9095"), numero="44", atras=junta(braco_costas, cupula),
               frente=junta(solda_mao, capacete, remendo("#e9e7e0")), **kw)
    else:
        pal = dict(T3_BASE, chapa="#c3c6ca", chapa2="#9a9ea4", marca="#2f6fd6", olho=COR["azul"])
        humano(v, x, s, pal, atras=junta(mochila_pulo, cupula), frente=junta(capacete, antena),
               **dict(kw, joelheira="#2f6fd6"))


# ---------------------------------------------------------------- a folha

TIPOS = [("atirador", "Atirador"), ("chama", "Chama"), ("antiaereo", "Antiaéreo"), ("pesado", "Pesado"),
         ("reparador", "Reparador"), ("robo", "o robô (você)")]

CAMINHOS = [
    ("T1 · Endurecer o que existe", "os mesmos robôs, sem cara de brinquedo", t1, "de frente", [
        "• Cabeça menor (de um terço para um sexto do corpo),",
        "  visor numa fenda, chapa riscada e ferrugem nas juntas.",
        "• Uma cor só, a da colônia; a função numa faixa e no",
        "  número. O reparador perde o rosa (fica amarelo).",
        "• Peças: as de hoje (53 a 60), ou umas 12 juntadas por",
        "  junta. Animação: a de hoje. O menos trabalho.",
        "• O robô: o mesmo, gasto, com a cabeça menor.",
    ]),
    ("T2 · Serviço industrial", "andarilhos de carga de duas patas", t2, "de lado (o robô de frente)", [
        "• Não é humanoide: uma caixa de carga em pernas de ave,",
        "  com o módulo da função em cima. Lê bem de cima, a 40 m.",
        "• Amarelo de obra, listras e a placa pintada (A-07).",
        "• Peças: umas 8 por robô (corpo, 2 × 3 da pata, módulo):",
        "  a tropa custa um sexto do que custa hoje.",
        "• Animação nova, simples (duas patas, como as máquinas).",
        "• O robô segue humanoide, de capacete de obra e listras.",
    ]),
    ("T3 · Militar da colônia", "um chassi de infantaria em série", t3, "de frente", [
        "• Mais alto, de cintura fina e pernas longas; capacete com",
        "  visor em T, ombreiras e joelheiras laranja da unidade.",
        "• O mesmo chassi para os cinco: muda a arma, a mochila e",
        "  o remendo da ombreira. O reparador, em cinza claro.",
        "• Peças: umas 12 (uma por junta, uma ou duas cores);",
        "  a animação de hoje serve (o esqueleto é o mesmo).",
        "• O robô: o mesmo chassi, claro, com a faixa azul.",
    ]),
]


def folha_tropa():
    f = Folha(1920, 1290)
    f.texto(40, 52, "A tropa e o robô · três caminhos", 32, "#f2f0ea", "bold")
    f.texto(40, 84, "H9: sem robôs fofos, no tom do jogo. A tropa troca de modelo aqui, com menos peças (hoje 53 a 60 por "
            "robô, a maior conta da vista do drone). O robô do jogador entra na folha. Rascunho 2D antes do 3D.", 17,
            "#a9adb6")
    S = 175
    for i, (nome, frase, desenho, vista, linhas) in enumerate(CAMINHOS):
        y0 = 110 + i * 390
        if i > 0:
            f.add(f'<line x1="30" y1="{y0}" x2="1890" y2="{y0}" stroke="#30333a" stroke-width="2"/>')
        chao = y0 + 330
        Vista(f, 40, chao, S).regua(0, 1.5)
        for k, (tipo, rot) in enumerate(TIPOS):
            x = 175 + k * 222
            v = Vista(f, x, chao, S)
            if k == len(TIPOS) - 1:
                f.add(f'<line x1="{x - 108}" y1="{y0 + 40}" x2="{x - 108}" y2="{chao + 30}" stroke="#30333a" '
                      f'stroke-width="1.5" stroke-dasharray="5 5"/>')
            v.chao(-0.55, 0.55, rot)
            desenho(v, 0.0, tipo)
        nx = 1440
        f.texto(nx, y0 + 40, nome, 25, "#ee7c2c", "bold")
        f.texto(nx, y0 + 66, frase, 16, "#c9ccd3")
        f.texto(nx, y0 + 88, vista, 14, "#80858f")
        for k, t in enumerate(linhas):
            f.texto(nx, y0 + 122 + k * 25, t, 16)
    f.texto(40, 1280, "Escala: a régua marca de meio em meio metro; os robôs têm de 1,1 a 1,5 m. O voo do robô (o pulo e "
            "um planar curto) e as armas na mão (H4) seguem o caminho escolhido.", 14, "#80858f")
    return f


if __name__ == "__main__":
    salvar(folha_tropa(), "rascunho2d_tropa")
