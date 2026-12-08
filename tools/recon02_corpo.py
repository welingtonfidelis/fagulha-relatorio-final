"""A proposta do corpo da RECON-02 em 2D (VISUAL-SONDA §10): três caminhos para o corpo depois de ele crescer (1 m
mais comprido e 30 cm mais alto, VISUAL-SONDA §9.1), todos com o rolamento do quadril (o tambor de pé das casas dos
quadris da sonda antiga) no lugar do braço com dois tubos.

  A. Armadura em níveis: a caixa de hoje vestida como as pernas, chapas em relevo e rebaixadas, sulcos, o cinto de
     armadura em cima, a testa inclinada com os faróis, as casas dos tambores rebaixadas.
  B. Casco de nave: a silhueta muda, a barriga estreita, a cintura larga com a faixa laranja, o peito e as costas em
     rampa, a espinha no teto.
  C. Chassi aparente: o miolo grafite à mostra entre placas brancas aparafusadas, o trilho que segura os tambores,
     a mangueira laranja no vão, os tanques nas costas e o corrimão no teto.

Os desenhos saem do mesmo modelo do jogo (`tools/recon02.py`): o caminho escolhido vira o 3D trocando `CORPO` e
ligando `QUADRIL_TAMBOR`.

Rodar: python3 tools/recon02_corpo.py  ->  tools/capturas/corpo/folha_corpo.png
"""
import math
import os
import subprocess

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, caixa, cilindro, loft, norm, soma, vez
from recon02 import (COR, UP, X, Z, Y_BARRIGA, Y_FLANCO0, Y_FLANCO1, Y_TETO, Y_QUADRIL, BAIAS, ESTICA, anel_ret,
                     chapa, cola, encaixe, fendas, friso, painel, parafuso, viga)

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "corpo")
QUADRIS = (1.30, 0.0, -1.30)  # z dos quadris (frente, meio, trás)


def baias(P, host, w_de):
    """As molduras laranja das baias dos destacáveis nos flancos (como hoje)."""
    for s in (-1, 1):
        lado = (s, 0, 0)
        for zc in (-BAIAS, BAIAS):
            y0, y1 = 1.73, 2.01
            z0, z1 = zc - 0.235, zc + 0.235
            for y in (y0, y1):
                friso(P, host, (s * (w_de(y) + 0.002), y, z0), (s * (w_de(y) + 0.002), y, z1), lado, larg=0.016,
                      cor=COR["laranja"])
            for z in (z0, z1):
                friso(P, host, (s * (w_de(y0) + 0.002), y0, z), (s * (w_de(y1) + 0.002), y1, z), lado, larg=0.016,
                      cor=COR["laranja"])


def costas_chapas(P, tem, zb_de):
    """Sem os morteiros, as duas chapas prata com as faixas laranja onde eles encaixam (o jogo troca uma pela outra)."""
    if tem("morteiro"):
        return
    y = 1.84 + r.TORRE_SOBE
    ps.no("Costas_Chapas", "Casco", (0.0, y, zb_de(y)))
    for s in (-1, 1):
        ch = caixa((s * 0.21, y, zb_de(y) - 0.012), (0.34, 0.24, 0.025), cor=COR["prata"])
        P.append(ch)
        for k in range(3):
            cola(P, caixa((s * (0.21 + 0.09 * (k - 1)), y, zb_de(y) - 0.026), (0.03, 0.13, 0.004), cor=COR["laranja"]),
                 ch, (0, 0, -1), False)
    ps.no("Casco")


def farol(P, s, c, nm, eu):
    """Um farol do peito: a caixa escura, a lente âmbar e a marca do jogo (a luz da noite sai dela)."""
    P.append(chapa(c, nm, eu, 0.22, 0.11, esp=0.05, cor=COR["escuro"]))
    P.append(chapa(soma(c, vez(nm, 0.027)), nm, eu, 0.17, 0.064, esp=0.006, cor=COR["farol"], emite=True))
    ps.marca("Farol_" + ("D" if s > 0 else "E"), "Casco", soma(c, vez(nm, 0.035)))


def escotilha(P, host, c, w, h, nm=(0, 0, -1)):
    """A escotilha de trás da sonda antiga: o fundo escuro, a moldura em listras laranja e escuras e a alça."""
    nm = norm(nm)
    cola(P, chapa(c, nm, UP, w, h, esp=0.01, cor=COR["escuro"]), host, nm)
    lado = norm(ps.cruz(UP, nm))
    n = 7
    for i in range(n):
        for borda in (-1, 1):
            q = soma(soma(c, vez(lado, -w / 2 + (i + 0.5) * w / n)), vez(UP, borda * (h / 2 + 0.03)))
            cola(P, chapa(q, nm, UP, w / n, 0.05, esp=0.014, cor=COR["laranja" if i % 2 == 0 else "escuro"]), host, nm, False)
    for borda in (-1, 1):
        q = soma(c, vez(lado, borda * (w / 2 + 0.03)))
        cola(P, chapa(q, nm, UP, 0.05, h + 0.11, esp=0.014, cor=COR["grafite"]), host, nm, False)
    P.append(viga(soma(soma(c, vez(lado, -0.08)), vez(nm, 0.03)), soma(soma(c, vez(lado, 0.08)), vez(nm, 0.03)), nm,
                  0.011, 0.011, cor=COR["prata"]))


def lanternas(P, y, zb, x=0.44):
    for s in (-1, 1):
        P.append(caixa((s * x, y, zb - 0.012), (0.10, 0.05, 0.025), cor=COR["escuro"]))
        P.append(caixa((s * x, y, zb - 0.026), (0.08, 0.03, 0.006), cor="#e0463a", emite=True))


# ---------------------------------------------------------------- A. armadura em níveis


def corpo_a(P, tem, em_casa, mente):
    E = ESTICA
    aneis = [anel_ret(Y_BARRIGA, 0.40, -0.80 - E, 0.80 + E, 0.10), anel_ret(Y_FLANCO0, 0.52, -0.98 - E, 0.98 + E, 0.13),
             anel_ret(Y_FLANCO1, 0.55, -1.04 - E, 1.02 + E, 0.14), anel_ret(Y_TETO, 0.48, -0.88 - E, 0.86 + E, 0.12)]
    corpo = Peca(loft(aneis), COR["casco"])
    P.append(corpo)
    P.append(caixa((0, Y_BARRIGA - 0.015, 0.0), (0.66, 0.03, 1.40 + 2 * E), cor=COR["grafite"]))
    w, zf, zb = r.corpo_w, r.corpo_zf, r.corpo_zb
    for s in (-1, 1):
        lado = (s, 0, 0)
        # o cinto de armadura em cima: uma chapa em relevo, quatro placas separadas por sulcos, a borda laranja
        xb = s * (w(2.14) + 0.02)
        cinto = viga((xb, 2.14, -1.22), (xb, 2.14, 1.22), UP, 0.125, 0.02, ch=0.014, cor=COR["casco"])
        P.append(cinto)
        xo = s * (w(2.14) + 0.041)
        friso(P, cinto, (xo, 2.245, -1.18), (xo, 2.245, 1.18), lado, larg=0.03, cor=COR["laranja"])
        for z in (-0.61, 0.0, 0.61):
            friso(P, cinto, (xo, 2.03, z), (xo, 2.225, z), lado, larg=0.012, cor=COR["escuro"])
        for z in (-1.14, -0.68, -0.54, -0.07, 0.07, 0.54, 0.68, 1.14):
            parafuso(P, cinto, (xo, 2.07, z), lado, cor=COR["prata"])
        friso(P, corpo, (s * (w(2.0) + 0.002), 2.0, -1.40), (s * (w(2.0) + 0.002), 2.0, 1.40), lado, larg=0.02,
              cor=COR["escuro"])
        # as casas dos tambores: o fundo rebaixado atrás de cada um e a prateleira grafite embaixo
        for zq in QUADRIS:
            painel(P, corpo, COR["casco"], (s * (w(1.64) + 0.002), 1.64, zq), lado, UP, 0.58, 0.60, nivel=-1)
            P.append(viga((s * 0.52, 1.335, zq), (s * 0.75, 1.335, zq), UP, 0.02, 0.23, ch=0.015, cor=COR["grafite"]))
        # embaixo, entre os tambores: os rebaixos com os respiros
        for zq in (-BAIAS, BAIAS):
            painel(P, corpo, COR["casco"], (s * (w(1.47) + 0.002), 1.47, zq), lado, UP, 0.66, 0.17, nivel=-1)
            fendas(P, corpo, (s * (w(1.47) + 0.004), 1.47, zq), lado, Z, k=3, comp=0.40, passo=0.04, larg=0.014)
        for z in (-1.50, 1.48):
            friso(P, corpo, (s * (w(1.40) + 0.002), 1.40, z), (s * (w(1.95) + 0.002), 1.95, z), lado, larg=0.012)
    baias(P, corpo, w)
    # o peito: a placa em relevo em volta do encaixe, a testa inclinada com os faróis, o queixo com a grade
    painel(P, corpo, COR["casco"], (0, 1.70, zf(1.70) + 0.002), Z, UP, 0.94, 0.74, nivel=1)
    encaixe(P, em_casa, mente, zf(1.67) + 0.01)
    nt = norm((0.0, 0.62, 1.0))
    testa = chapa((0, 2.17, zf(2.17) + 0.045), nt, UP, 1.02, 0.34, esp=0.05, cor=COR["casco"])
    P.append(testa)
    cola(P, chapa((0, 2.315, zf(2.17) - 0.04), nt, UP, 0.98, 0.03, esp=0.004, cor=COR["laranja"]), testa, nt, False)
    cola(P, chapa(soma((0, 2.17, zf(2.17) + 0.045), vez(nt, 0.026)), nt, UP, 0.30, 0.05, esp=0.004, cor=COR["escuro"]),
         testa, nt, False)
    for s in (-1, 1):
        farol(P, s, soma((s * 0.33, 2.12, zf(2.12) + 0.065), vez(nt, 0.02)), nt, UP)
        for y in (1.40, 1.98):
            parafuso(P, corpo, (s * 0.45, y, zf(y) + 0.002), Z)
    fendas(P, corpo, (0, 1.39, zf(1.39) + 0.003), Z, X, k=2, comp=0.36, passo=0.04, larg=0.016)
    # o teto: as chapas do convés na frente e atrás da torre, o colar em volta do anel
    for z0, z1 in ((0.50, 1.22), (-1.30, -0.62)):
        conv = caixa((0, Y_TETO + 0.008, (z0 + z1) / 2), (0.80, 0.016, z1 - z0), cor=COR["casco"])
        P.append(conv)
        for x in (-0.36, 0.36):
            for z in (z0 + 0.05, z1 - 0.05):
                parafuso(P, conv, (x, Y_TETO + 0.017, z), UP)
        friso(P, conv, (-0.38, Y_TETO + 0.017, (z0 + z1) / 2), (0.38, Y_TETO + 0.017, (z0 + z1) / 2), UP)
    P.append(cilindro((0, Y_TETO, r.TORRE_Z), (0, Y_TETO + 0.012, r.TORRE_Z), 0.58, n=32, cor=COR["grafite"]))
    # as costas: o relevo de cima (onde vão as chapas ou os morteiros), a escotilha listrada, os respiros e as lanternas
    painel(P, corpo, COR["casco"], (0, 2.14, zb(2.14) - 0.002), (0, 0, -1), UP, 0.96, 0.30, nivel=1)
    costas_chapas(P, tem, zb)
    escotilha(P, corpo, (0, 1.80, zb(1.80) - 0.006), 0.46, 0.18)
    for s in (-1, 1):
        grade = caixa((s * 0.20, 1.48, zb(1.48) - 0.02), (0.32, 0.22, 0.04), cor=COR["escuro"])
        P.append(grade)
        for k in range(4):
            cola(P, caixa((s * 0.20, 1.405 + 0.05 * k, zb(1.48) - 0.042), (0.27, 0.018, 0.004), cor=COR["grafite"]),
                 grade, (0, 0, -1), False)
    lanternas(P, 2.27, zb(2.27))


# ---------------------------------------------------------------- B. casco de nave


B_ANEIS = ((1.20, 0.38, -1.20, 1.20, 0.12), (1.34, 0.50, -1.48, 1.48, 0.15), (1.72, 0.57, -1.56, 1.56, 0.17),
           (2.30, 0.51, -1.34, 1.27, 0.15), (2.44, 0.50, -1.16, 1.06, 0.13))


def _b_interp(y, i):
    a = B_ANEIS
    for k in range(len(a) - 1):
        if a[k][0] <= y <= a[k + 1][0]:
            t = (y - a[k][0]) / (a[k + 1][0] - a[k][0])
            return a[k][i] + (a[k + 1][i] - a[k][i]) * t
    return a[-1][i] if y > a[-1][0] else a[0][i]


def b_w(y):
    return _b_interp(y, 1)


def b_zf(y):
    return _b_interp(y, 3)


def b_zb(y):
    return _b_interp(y, 2)


def corpo_b(P, tem, em_casa, mente):
    corpo = Peca(loft([anel_ret(*a) for a in B_ANEIS]), COR["casco"])
    P.append(corpo)
    P.append(caixa((0, 1.185, 0.0), (0.62, 0.03, 2.20), cor=COR["grafite"]))
    # a saia grafite de baixo, com os respiros, e a cintura laranja na parte mais larga
    for s in (-1, 1):
        lado = (s, 0, 0)
        friso(P, corpo, (s * (b_w(1.72) + 0.003), 1.72, -1.40), (s * (b_w(1.72) + 0.003), 1.72, 1.40), lado, larg=0.05,
              cor=COR["laranja"])
        for zq in (-BAIAS, BAIAS):
            q = (s * (b_w(1.50) + 0.006), 1.50, zq)
            gr = chapa(q, norm((s, -0.2, 0)), UP, 0.70, 0.16, esp=0.012, cor=COR["grafite"])
            P.append(gr)
            fendas(P, gr, soma(q, (s * 0.008, 0, 0)), norm((s, -0.2, 0)), Z, k=3, comp=0.46, passo=0.045, larg=0.016)
        # as casas dos tambores: um rebaixo grafite no flanco e a sobrancelha de chapa por cima
        for zq in QUADRIS:
            painel(P, corpo, COR["casco"], (s * (b_w(1.62) + 0.002), 1.62, zq), lado, UP, 0.56, 0.62, nivel=-1)
            sob = viga((s * 0.60, 2.005, zq - 0.30), (s * 0.60, 2.005, zq + 0.30), UP, 0.028, 0.13, ch=0.02,
                       cor=COR["casco"])
            P.append(sob)
            cola(P, viga((s * 0.731, 2.005, zq - 0.28), (s * 0.731, 2.005, zq + 0.28), lado, 0.004, 0.012,
                         cor=COR["laranja"]), sob, lado, False)
        # as linhas de chapa de cima, inclinadas
        for z in (-1.05, -0.30, 0.30, 1.05):
            friso(P, corpo, (s * (b_w(1.76) + 0.003), 1.76, z), (s * (b_w(2.28) + 0.003), 2.28, z), norm((s, 0.12, 0)),
                  larg=0.012, cor=COR["escuro"])
    baias(P, corpo, b_w)
    # o peito: o encaixe na parte de pé, a rampa com os faróis e as setas laranja, a entrada de ar no queixo
    encaixe(P, em_casa, mente, b_zf(1.67) + 0.005)
    nr = norm((0.0, 0.30, 0.58))
    for s in (-1, 1):
        y = 2.02
        farol(P, s, (s * 0.31, y, b_zf(y) + 0.03), nr, UP)
        for k in range(3):
            q = (s * (0.10 + 0.05 * k), 2.24, b_zf(2.24) + 0.004)
            cola(P, chapa(q, nr, UP, 0.03, 0.08, esp=0.004, cor=COR["laranja"]), corpo, nr, False)
    P.append(chapa((0, 2.02, b_zf(2.02) + 0.005), nr, UP, 0.26, 0.04, esp=0.008, cor=COR["escuro"]))
    tomada = caixa((0, 1.30, b_zf(1.30) + 0.0), (0.50, 0.08, 0.06), cor=COR["grafite"])
    P.append(tomada)
    # o teto: a espinha na frente e atrás da torre, com os respiros, e as alças
    for z0, z1 in ((0.50, 1.00), (-1.10, -0.62)):
        esp = viga((0, Y_TETO + 0.045, z0), (0, Y_TETO + 0.045, z1), UP, 0.045, 0.13, ch=0.03, cor=COR["casco"])
        P.append(esp)
        fendas(P, esp, (0, Y_TETO + 0.091, (z0 + z1) / 2), UP, Z, k=3, comp=0.16, passo=0.04, larg=0.014)
    for x in (-0.40, 0.40):
        P.append(viga((x, Y_TETO + 0.03, 0.62), (x, Y_TETO + 0.03, 0.92), X, 0.008, 0.012, cor=COR["prata"]))
    # as costas: a rampa de trás com as chapas ou os morteiros, a escotilha listrada, as lanternas e os respiros
    costas_chapas(P, tem, b_zb)
    escotilha(P, corpo, (0, 1.68, b_zb(1.68) - 0.006), 0.50, 0.20)
    for s in (-1, 1):
        grade = caixa((s * 0.22, 1.42, b_zb(1.42) - 0.02), (0.30, 0.12, 0.04), cor=COR["escuro"])
        P.append(grade)
    lanternas(P, 1.95, b_zb(1.95), x=0.40)


# ---------------------------------------------------------------- C. chassi aparente


def c_w(y):
    return 0.47 + (y - 1.34) / 0.96 * 0.02


def corpo_c(P, tem, em_casa, mente):
    E = ESTICA
    # o miolo grafite: um pouco menor que o corpo de hoje, as placas brancas vestem por fora
    aneis = [anel_ret(Y_BARRIGA, 0.36, -0.78 - E, 0.78 + E, 0.10), anel_ret(Y_FLANCO0, 0.47, -0.95 - E, 0.95 + E, 0.12),
             anel_ret(Y_FLANCO1, 0.49, -1.00 - E, 0.98 + E, 0.12), anel_ret(Y_TETO, 0.46, -0.86 - E, 0.84 + E, 0.10)]
    miolo = Peca(loft(aneis), COR["grafite"])
    P.append(miolo)
    zf_m = 0.98 + E
    zb_m = -1.00 - E
    for s in (-1, 1):
        lado = (s, 0, 0)
        x = s * (c_w(1.8) + 0.03)
        # as placas brancas dos flancos: três fileiras, com vãos onde o miolo aparece; no meio, os tambores ficam nos vãos
        fileiras = ((2.08, 2.32, ((-1.48, -0.03), (0.03, 1.48))),
                    (1.73, 2.03, ((-1.06, -0.27), (0.27, 1.06))),
                    (1.38, 1.68, ((-1.06, -0.27), (0.27, 1.06))))
        for y0, y1, trechos in fileiras:
            for z0, z1 in trechos:
                pl = viga((x, (y0 + y1) / 2, z0), (x, (y0 + y1) / 2, z1), UP, (y1 - y0) / 2, 0.03, ch=0.02,
                          cor=COR["casco"])
                P.append(pl)
                xo = s * (c_w(1.8) + 0.061)
                for z in (z0 + 0.05, z1 - 0.05):
                    for y in (y0 + 0.04, y1 - 0.04):
                        parafuso(P, pl, (xo, y, z), lado, r=0.013, cor=COR["prata"])
                if y0 < 1.5:
                    fendas(P, pl, (xo, (y0 + y1) / 2, (z0 + z1) / 2), lado, Z, k=3, comp=0.36, passo=0.045, larg=0.016)
        # a ponta da frente e a de trás, inteiras, com a quina laranja
        for z0, z1 in ((1.10, 1.48), (-1.48, -1.10)):
            pl = viga((x, 1.53, z0), (x, 1.53, z1), UP, 0.15, 0.03, ch=0.02, cor=COR["casco"])
            P.append(pl)
            cola(P, viga((s * (c_w(1.5) + 0.061), 1.66, z0 + 0.02), (s * (c_w(1.5) + 0.061), 1.66, z1 - 0.02), lado, 0.004,
                         0.012, cor=COR["laranja"]), pl, lado, False)
        # o trilho grafite que segura os tambores, com as mãos-francesas, e a mangueira laranja no vão de cima
        P.append(viga((s * 0.56, 1.33, -1.56), (s * 0.56, 1.33, 1.56), UP, 0.035, 0.09, ch=0.015, cor=COR["grafite"]))
        for z in (-1.56, -0.65, 0.65, 1.56):
            P.append(viga((s * 0.50, 1.24, z), (s * 0.62, 1.31, z), Z, 0.02, 0.03, cor=COR["grafite"]))
        P.append(cilindro((s * (c_w(2.05) + 0.012), 2.055, -1.46), (s * (c_w(2.05) + 0.012), 2.055, 1.46), 0.018, n=10,
                          cor=COR["laranja"]))
        for z in (-1.0, -0.3, 0.3, 1.0):
            P.append(cilindro((s * (c_w(2.05) + 0.004), 2.055, z - 0.02), (s * (c_w(2.05) + 0.004), 2.055, z + 0.02),
                              0.026, n=10, cor=COR["prata"]))
    baias(P, miolo, lambda y: c_w(y) + 0.061)
    # o peito: duas placas brancas dos lados do encaixe, a de cima com os faróis, o miolo aparecendo no meio
    for s in (-1, 1):
        P.append(caixa((s * 0.39, 1.68, zf_m + 0.03), (0.16, 0.62, 0.06), cor=COR["casco"]))
        for y in (1.42, 1.94):
            parafuso(P, P[-1], (s * 0.39, y, zf_m + 0.061), Z, r=0.013, cor=COR["prata"])
    topo = caixa((0, 2.16, zf_m + 0.03), (0.96, 0.30, 0.06), cor=COR["casco"])
    P.append(topo)
    cola(P, caixa((0, 2.30, zf_m + 0.061), (0.90, 0.025, 0.004), cor=COR["laranja"]), topo, Z, False)
    for s in (-1, 1):
        farol(P, s, (s * 0.30, 2.14, zf_m + 0.09), Z, UP)
    encaixe(P, em_casa, mente, zf_m + 0.005)
    P.append(caixa((0, 1.32, zf_m + 0.03), (0.70, 0.12, 0.06), cor=COR["casco"]))
    # o teto: duas chapas do convés, o corrimão prata nas bordas
    for z0, z1 in ((0.52, 1.40), (-1.48, -0.64)):
        conv = caixa((0, Y_TETO + 0.015, (z0 + z1) / 2), (0.84, 0.03, z1 - z0), cor=COR["casco"])
        P.append(conv)
        friso(P, conv, (-0.40, Y_TETO + 0.031, (z0 + z1) / 2), (0.40, Y_TETO + 0.031, (z0 + z1) / 2), UP,
              cor=COR["escuro"])
    for s in (-1, 1):
        for z in (-1.40, -0.70, 0.62, 1.32):
            P.append(cilindro((s * 0.43, Y_TETO, z), (s * 0.43, Y_TETO + 0.14, z), 0.012, n=8, cor=COR["prata"]))
        for z0, z1 in ((-1.40, -0.70), (0.62, 1.32)):
            P.append(cilindro((s * 0.43, Y_TETO + 0.14, z0), (s * 0.43, Y_TETO + 0.14, z1), 0.012, n=8, cor=COR["prata"]))
    # as costas: os dois tanques de pé, as chapas ou os morteiros, a escotilha listrada e as lanternas
    costas_chapas(P, tem, lambda y: zb_m)
    for s in (-1, 1):
        q0, q1 = (s * 0.36, 1.30, zb_m - 0.11), (s * 0.36, 1.86, zb_m - 0.11)
        P.append(cilindro(q0, q1, 0.10, n=20, cor=COR["grafite"]))
        for y in (1.40, 1.76):
            P.append(cilindro((q0[0], y, q0[2]), (q0[0], y + 0.03, q0[2]), 0.103, n=20, cor=COR["laranja"]))
        P.append(cilindro(q1, soma(q1, (0, 0.04, 0)), 0.05, n=12, cor=COR["prata"]))
    escotilha(P, miolo, (0, 1.62, zb_m - 0.006), 0.36, 0.26)
    lanternas(P, 2.27, zb_m, x=0.40)


# ---------------------------------------------------------------- a folha

CAMINHOS = (
    ("atual", "Hoje", r.corpo_atual, False,
     "O corpo depois do retorno: 1 m mais comprido, 30 cm mais alto, quase uma caixa lisa; as patas saem do braço "
     "com os dois tubos."),
    ("a", "A · Armadura em níveis", corpo_a, True,
     "A caixa de hoje vestida como as pernas: o cinto de armadura em relevo em cima, com a borda laranja e as placas "
     "separadas por sulcos; as casas rebaixadas dos tambores com a prateleira grafite; a testa inclinada com os "
     "faróis; o colar e as chapas do convés no teto; atrás, a escotilha listrada da sonda antiga."),
    ("b", "B · Casco de nave", corpo_b, True,
     "A silhueta muda: a barriga estreita, a cintura larga com a faixa laranja, o peito e as costas em rampa (os "
     "faróis e as setas na rampa da frente). Os tambores ficam sob sobrancelhas de chapa, a saia grafite tem os "
     "respiros, e uma espinha com respiros corre no teto."),
    ("c", "C · Chassi aparente", corpo_c, True,
     "O miolo grafite aparece entre placas brancas aparafusadas. Um trilho com mãos-francesas segura os tambores, e a "
     "mangueira laranja corre no vão de cima. No teto, o corrimão prata; atrás, dois tanques de pé e a escotilha "
     "listrada."),
)


def tres_quartos(p, yaw=34.0, tilt=20.0):
    a, b = math.radians(yaw), math.radians(tilt)
    x1 = p[0] * math.cos(a) - p[2] * math.sin(a)
    z1 = p[0] * math.sin(a) + p[2] * math.cos(a)
    v = p[1] * math.cos(b) - z1 * math.sin(b)
    dz = z1 * math.cos(b) + p[1] * math.sin(b)
    return (-x1, v, dz)


def da_perna(no):
    """A peça é da pata (da coxa para baixo, com os pistões)? O quadril (o tambor ou o braço) fica no corpo."""
    while no is not None:
        if no.startswith("Coxa_"):
            return True
        no = ps.NOS.get(no, {}).get("pai")
    return False


def main():
    ps.VISTAS["tres_quartos"] = tres_quartos
    ps.VISTAS["tres_quartos_tras"] = lambda p: tres_quartos(p, yaw=180.0 + 34.0)
    os.makedirs(SAIDA, exist_ok=True)
    blocos = []
    for chave, titulo, fn, tambor, texto in CAMINHOS:
        r.CORPO = fn
        r.QUADRIL_TAMBOR = tambor
        ps.NOS.clear()
        ps.MARCAS.clear()
        pecas = r.sonda(r.COMECO)
        ps.TAGS_EM.clear()
        so_corpo = [p for p in pecas if not da_perna(p.no)]
        imgs = []
        for vista, esc, chao, pp, rotulo in (
                ("tres_quartos", 100.0, False, pecas, "três quartos, de frente"),
                ("tres_quartos", 128.0, False, so_corpo, "o corpo sem as patas, de frente"),
                ("tres_quartos_tras", 128.0, False, so_corpo, "o corpo sem as patas, de trás"),
                ("direita", 92.0, False, so_corpo, "o corpo sem as patas, direita")):
            svg, (L, A) = ps.desenhar(pp, vista, esc, margem=0.12, chao=chao, tags=False,
                                      ordem="centro" if vista.startswith("tres") else "max")
            nome = "%s_%d.svg" % (chave, len(imgs))
            with open(os.path.join(SAIDA, nome), "w") as f:
                f.write(svg)
            imgs.append((nome, L, A, rotulo))
        blocos.append((titulo, texto, imgs))
    r.CORPO = r.corpo_atual
    r.QUADRIL_TAMBOR = False
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2400px}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px}.linha{display:flex;align-items:flex-end;gap:14px;'
            'margin:10px 32px 26px;padding:16px;background:#22262d;border-radius:10px}.txt{width:330px;flex:none;'
            'align-self:flex-start}.txt h2{font-size:24px;margin:2px 0 10px;color:#f0a060}.txt p{font-size:16px;'
            'line-height:1.45;color:#c9ccd2;margin:0}.q{display:flex;flex-direction:column;align-items:center}'
            '.q span{font-size:13px;color:#8f949c;margin-top:4px}</style></head><body>'
            '<h1>O corpo da sonda: três caminhos</h1><div class="sub">Os três com o rolamento do quadril (o tambor de pé '
            'das casas dos quadris da sonda antiga) no lugar do braço com os dois tubos. Mesmas medidas do corpo de '
            'hoje; a sonda como começa (uma metralhadora). Desenhos do mesmo modelo do jogo.</div>']
    for titulo, texto, imgs in blocos:
        html.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p></div>' % (titulo, texto))
        for nome, L, A, rotulo in imgs:
            html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                nome, L, A, rotulo))
        html.append("</div>")
    html.append("</body></html>")
    caminho = os.path.join(SAIDA, "folha_corpo.html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, "folha_corpo.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,2450",
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


if __name__ == "__main__":
    main()
