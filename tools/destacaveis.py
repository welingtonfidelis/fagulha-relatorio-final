#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md §11): os destacáveis da RECON-02 em 2D, três caminhos para cada um.

O pedido dele (2026-12-08): "vamos trabalhar agora nos destacaveis como drones e aranhas de suporte. Pros drones podemos
criar um que vai ser o padrao pra todo drone voador, mudando apenas a ferramenta que ele carrega e tamanho dele, por
exemplo arma ou equipamento de conserto ou carregar caixa de muniçao em um drone 1.5x maior".

O drone padrão é um corpo só com o engate embaixo; a ferramenta encaixa nele:
- a arma (o drone de apoio, guardado na baia da frente do flanco);
- a solda (o drone de manutenção, que vem da base);
- a caixa de munição pendurada nos cabos (o drone de carga, 1,5 vez maior).
Os três caminhos do drone:
- A. Quatro dutos: a caixa chanfrada com um duto em cada canto; guardado de pé no flanco, com os dutos para fora.
- B. Braços dobráveis: o casco comprido com quatro braços e hélices abertas; os braços dobram e ele deita na baia.
- C. Um duto só: um barril com um ventilador grande e duas cápsulas dos lados; guardado de pé numa prateleira.
A aranha de guarda tem os seus três caminhos (`aranha_*`).

Usa o desenhista de tools/proposta_sonda.py e o detalhe colado de tools/recon02.py. As peças são montadas num
referencial (`Ref`: centro, escala e para onde olham), para o mesmo desenho servir voando, guardado de lado no
flanco e 1,5 vez maior.
Saída: tools/capturas/destacaveis/folha_drones.png e folha_aranha.png. Rodar: python3 tools/destacaveis.py
Metros; x para a direita, y para cima, z para a frente.
"""
import math
import os
import subprocess

import proposta_sonda as ps
import recon02 as r
import recon02_mente as rm
from proposta_sonda import Peca, cilindro, cruz, esfera, loft, norm, soma, vez
from recon02 import COR, UP, X, Z, BAIAS, bloco, cola, disco_junta, painel, parafuso, sulco, viga
from recon02_corpo import da_perna, tres_quartos
from destacavel import (ALTO, PATAS, TRIPE, Ref, arma, aranha_a, bx, caixa, casco_loft, ch_, cl, dj, drone_b, engate, es,
                        fe, fr, helice, joelho, pes, pf, pn, solda, su, to, torreta, vg)

SAIDA = os.path.join(r.AQUI, "capturas", "destacaveis")


# ---------------------------------------------------------------- A. quatro dutos

A_DUTO = (0.21, 0.195)  # x e z do centro dos dutos
A_R = 0.095


def drone_a(P, F, voa=True):
    """A caixa chanfrada (branca em cima, grafite na barriga) com um duto em cada canto num braço curto; a lente e
    os faróis na frente, as luzes de navegação atrás, a placa laranja e os sulcos em cima. Devolve o engate."""
    baixo = casco_loft(F, [(-0.075, 0.10, -0.15, 0.16, 0.035), (-0.03, 0.14, -0.19, 0.20, 0.05)], COR["grafite"])
    cima = casco_loft(F, [(-0.03, 0.14, -0.19, 0.20, 0.05), (0.045, 0.14, -0.19, 0.19, 0.05),
                          (0.075, 0.11, -0.145, 0.15, 0.04)], COR["casco"])
    P += [baixo, cima]
    # em cima: a placa em relevo com a faixa laranja, os sulcos e os parafusos
    pn(P, F, cima, COR["casco"], (0, 0.076, 0.0), (0, 1, 0), (0, 0, 1), 0.12, 0.17, nivel=1)
    fr(P, F, cima, (0, 0.083, -0.07), (0, 0.083, 0.07), (0, 1, 0), larg=0.022, cor=COR["laranja"])
    for s in (-1, 1):
        su(P, F, cima, COR["casco"], (s * 0.085, 0.076, -0.13), (s * 0.085, 0.076, 0.13), (0, 1, 0), (s, 0, 0))
        for zz in (-0.11, 0.11):
            pf(P, F, cima, (s * 0.075, 0.077, zz), (0, 1, 0))
    # a frente: a lente no aro e os dois faróis
    lente = cl(F, (0, 0.012, 0.195), (0, 0.012, 0.215), 0.034, n=20, cor=COR["grafite"])
    P.append(lente)
    cola(P, cl(F, (0, 0.012, 0.215), (0, 0.012, 0.219), 0.024, n=20, cor=COR["vidro"]), lente, F.d(0, 0, 1), False)
    cola(P, cl(F, (0.008, 0.02, 0.219), (0.008, 0.02, 0.221), 0.006, n=8, cor="#f2fdff", emite=True), lente,
         F.d(0, 0, 1), False)
    for s in (-1, 1):
        cola(P, ch_(F, (s * 0.085, 0.015, 0.2), (0, 0, 1), (0, 1, 0), 0.05, 0.022, esp=0.004, cor=COR["farol"],
                    emite=voa), cima, F.d(0, 0, 1), False)
        P.append(es(F, (s * 0.10, 0.0, -0.19), 0.012, n=8, m=4, cor=COR["laranja"], emite=voa))
    fe(P, F, baixo, (0, -0.03, -0.192), (0, 0, -1), (1, 0, 0), k=2, comp=0.1, passo=0.02)
    # os braços e os dutos
    for sx in (-1, 1):
        for sz in (-1, 1):
            dc = (sx * A_DUTO[0], 0.0, sz * A_DUTO[1])
            P.append(vg(F, (sx * 0.10, 0.0, sz * 0.12), dc, (0, 1, 0), 0.022, 0.026, ch=0.006, cor=COR["grafite"]))
            P += to(F, dc, (0, 1, 0), A_R, 0.013, 0.033, gomos=24, ch=0.005, cor=COR["casco"])
            P += to(F, (dc[0], 0.035, dc[2]), (0, 1, 0), A_R, 0.015, 0.004, gomos=24, cor=COR["laranja"])
            P.append(cl(F, (dc[0], -0.004, dc[2]), (dc[0], -0.04, dc[2]), 0.022, n=12, cor=COR["grafite"]))
            for i in range(3):
                a = math.radians(90 + 120 * i)
                P.append(vg(F, (dc[0], -0.03, dc[2]),
                            (dc[0] + (A_R - 0.01) * math.cos(a), -0.03, dc[2] + (A_R - 0.01) * math.sin(a)),
                            (0, 1, 0), 0.004, 0.005, cor=COR["grafite"]))
            helice(P, F, (dc[0], 0.008, dc[2]), (0, 1, 0), A_R - 0.012, gira=voa, fase=0.4 if sz > 0 else 1.2)
    return engate(P, F, baixo, -0.075)


def guardado_a(P, F):
    """Guardado de pé no flanco: o mesmo drone, com o cima para fora e as hélices paradas."""
    drone_a(P, F, voa=False)


# ---------------------------------------------------------------- C. um duto só

C_R = 0.21
C_POD = 0.285


def drone_c(P, F, voa=True):
    """O barril: um duto grande (branco, o lábio laranja em cima, a cinta grafite embaixo) com o rotor e o cubo do
    motor preso por quatro raios, as palhetas de direção embaixo, as duas cápsulas dos lados (a bateria e o sensor)
    com as faixas laranja, a câmera na frente e os quatro pés curtos."""
    P += to(F, (0, 0.03, 0), (0, 1, 0), C_R, 0.026, 0.085, gomos=32, ch=0.008, cor=COR["casco"])
    P += to(F, (0, 0.118, 0), (0, 1, 0), C_R + 0.004, 0.03, 0.006, gomos=32, cor=COR["laranja"])
    P += to(F, (0, -0.07, 0), (0, 1, 0), C_R + 0.002, 0.028, 0.018, gomos=32, ch=0.004, cor=COR["grafite"])
    cubo = cl(F, (0, -0.09, 0), (0, 0.09, 0), 0.055, n=18, cor=COR["grafite"])
    P.append(cubo)
    P.append(cl(F, (0, 0.09, 0), (0, 0.10, 0), 0.04, n=18, cor=COR["laranja"]))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        P.append(vg(F, (0.05 * math.cos(a), 0.0, 0.05 * math.sin(a)),
                    ((C_R - 0.02) * math.cos(a), 0.0, (C_R - 0.02) * math.sin(a)), (0, 1, 0), 0.03, 0.007,
                    cor=COR["grafite"]))
    helice(P, F, (0, 0.06, 0), (0, 1, 0), C_R - 0.025, gira=voa, pas=3)
    for i in range(3):
        zz = (i - 1) * 0.09
        P.append(vg(F, (-C_R + 0.03, -0.075, zz), (C_R - 0.03, -0.075, zz), (0, 1, 0), 0.018, 0.005,
                    cor=COR["escuro"]))
    # as cápsulas dos lados
    for s in (-1, 1):
        xc = s * C_POD
        for zz in (-0.06, 0.06):
            P.append(vg(F, (s * (C_R + 0.02), 0.0, zz), (xc, 0.0, zz), (0, 1, 0), 0.02, 0.014, cor=COR["grafite"]))
        cap = cl(F, (xc, 0.0, -0.17), (xc, 0.0, 0.15), 0.06, n=16, cor=COR["casco"])
        P.append(cap)
        P.append(cl(F, (xc, 0.0, 0.15), (xc, 0.0, 0.19), 0.06, 0.035, n=16, cor=COR["casco"]))
        P.append(cl(F, (xc, 0.0, -0.17), (xc, 0.0, -0.2), 0.06, 0.04, n=16, cor=COR["grafite"]))
        for z0 in (-0.08, 0.08):
            P.append(cl(F, (xc, 0.0, z0), (xc, 0.0, z0 + 0.02), 0.0615, n=16, cor=COR["laranja"]))
        P.append(cl(F, (xc, 0.0, 0.19), (xc, 0.0, 0.196), 0.03, n=14, cor=COR["farol"], emite=voa))
        P.append(es(F, (xc, 0.0, -0.205), 0.012, n=8, m=4, cor=COR["laranja"], emite=voa))
        fe(P, F, cap, (s * (C_POD + 0.06), 0.0, -0.1), (s, 0, 0), (0, 0, 1), k=2, comp=0.07, passo=0.02)
    # a câmera na frente do duto
    cam = bx(F, (0, 0.02, C_R + 0.045), 0.07, 0.06, 0.05, ch=0.01, cor=COR["grafite"])
    P.append(cam)
    cola(P, cl(F, (0, 0.02, C_R + 0.07), (0, 0.02, C_R + 0.076), 0.02, n=16, cor=COR["vidro"]), cam, F.d(0, 0, 1),
         False)
    # os quatro pés e a cruz do engate
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        q0 = (C_R * math.cos(a), -0.08, C_R * math.sin(a))
        q1 = ((C_R + 0.04) * math.cos(a), -0.15, (C_R + 0.04) * math.sin(a))
        P.append(vg(F, q0, q1, (0, 1, 0), 0.01, 0.012, cor=COR["grafite"]))
        P.append(es(F, q1, 0.016, n=8, m=4, cor=COR["laranja"]))
    for i in range(2):
        a = math.pi / 4 + i * math.pi / 2
        P.append(vg(F, (-(C_R - 0.02) * math.cos(a), -0.1, -(C_R - 0.02) * math.sin(a)),
                    ((C_R - 0.02) * math.cos(a), -0.1, (C_R - 0.02) * math.sin(a)), (0, 1, 0), 0.008, 0.012,
                    cor=COR["grafite"]))
    base = cl(F, (0, -0.09, 0), (0, -0.11, 0), 0.05, n=16, cor=COR["grafite"])
    P.append(base)
    return engate(P, F, base, -0.11)


DRONES = (
    ("a", "A · Quatro dutos", drone_a,
     "A caixa chanfrada, branca em cima e grafite embaixo, com um duto em cada canto: as hélices ficam protegidas das "
     "pernas dos insetos. A lente e os faróis na frente, as luzes laranja atrás. Guardado, fica de pé no flanco com os "
     "dutos para fora e ocupa o vão entre dois tambores (a baia cresce)."),
    ("b", "B · Braços dobráveis", drone_b,
     "O casco comprido com a espinha laranja e a bola da câmera no nariz; quatro braços com hélices abertas, presos "
     "por juntas de dobradiça. É o mais leve e o maior voando. Guardado, os braços dobram junto do casco e ele deita "
     "na baia de hoje, sem mudar o corpo."),
    ("c", "C · Um duto só", drone_c,
     "Um barril que voa: o ventilador grande dentro de um duto, as palhetas de direção embaixo, duas cápsulas dos "
     "lados (a bateria e o sensor) e quatro pés curtos. É o mais diferente da mente. Guardado, fica de pé numa "
     "prateleira que sai do flanco, e é o que mais sobra para fora."),
)


# ---------------------------------------------------------------- a aranha de guarda (a A está em destacavel.py)

# ---- B. o disco cravador


B_ANG = {(-1, -1): 220.0, (1, -1): -40.0, (-1, 0): 180.0, (1, 0): 0.0, (-1, 1): 140.0, (1, 1): 40.0}


def aranha_b(P, F, pose="anda"):
    """Um disco baixo (branco em cima, grafite embaixo, a borda laranja) com o domo da torre no meio e seis patas finas
    em volta, de joelho alto acima do corpo e pontas compridas de prata para cravar. Guardada, as patas fecham por
    cima como pétalas."""
    alt = ALTO.get(pose, 0.55) - 0.05
    R = 0.30
    fundo = cl(F, (0, -0.075, 0), (0, -0.01, 0), R - 0.02, R, n=24, cor=COR["grafite"])
    P.append(fundo)
    P.append(cl(F, (0, -0.012, 0), (0, 0.002, 0), R + 0.008, n=24, cor=COR["laranja"]))
    tampo = cl(F, (0, 0.002, 0), (0, 0.055, 0), R, R - 0.05, n=24, cor=COR["casco"])
    P.append(tampo)
    for i in range(6):
        a = math.radians(i * 60 + 30)
        su(P, F, tampo, COR["casco"], (0.15 * math.cos(a), 0.044, 0.15 * math.sin(a)),
           ((R - 0.03) * math.cos(a), 0.016, (R - 0.03) * math.sin(a)), (math.cos(a) * 0.4, 0.9, math.sin(a) * 0.4),
           (0, 1, 0))
    for s in (-1, 1):
        cola(P, ch_(F, (s * 0.10, 0.03, R - 0.03), (0, 0.4, 1), (0, 1, 0), 0.07, 0.025, esp=0.004, cor=COR["farol"],
                    emite=True), tampo, F.d(0, 0.4, 1), False)
    torreta(P, F, 0.055, z=0.0, larg=0.17, alto=0.10, comp=0.22)
    for k, (sx, fila) in enumerate(PATAS):
        a = math.radians(B_ANG[(sx, fila)])
        dr = (math.cos(a), 0.0, math.sin(a))
        H = vez(dr, R - 0.02)
        H = (H[0], -0.03, H[2])
        mont = cl(F, soma(H, (0, -0.03, 0)), soma(H, (0, 0.03, 0)), 0.035, n=14, cor=COR["grafite"])
        P.append(mont)
        P.append(es(F, soma(H, (0, 0.035, 0)), 0.025, n=10, m=5, cor=COR["laranja"]))
        if pose == "guarda":
            Kn = soma(vez(dr, R + 0.04), (0, 0.16, 0))
            Pe = soma(vez(dr, 0.10), (0, 0.27, 0))
        else:
            reach = 0.92 if pose == "anda" else 1.05
            Pe = vez(dr, reach)
            if pose == "crava":
                Pe = (Pe[0], -alt - 0.05, Pe[2])
            elif k in TRIPE:
                Pe = (Pe[0], -alt + 0.10, Pe[2] + 0.08)
            else:
                Pe = (Pe[0], -alt, Pe[2] - 0.05)
            Kn = soma(vez(dr, 0.52), (0, 0.30 if pose == "anda" else 0.22, 0))
        P.append(vg(F, H, Kn, (0, 1, 0), 0.02, 0.02, 0.016, 0.016, ch=0.004, cor=COR["grafite"]))
        P.append(es(F, Kn, 0.034, n=12, m=6, cor=COR["grafite"]))
        P.append(cl(F, soma(Kn, (0, -0.012, 0)), soma(Kn, (0, 0.012, 0)), 0.037, n=14, cor=COR["laranja"]))
        d2 = norm(soma(Pe, vez(Kn, -1)))
        P.append(vg(F, Kn, soma(Pe, vez(d2, -0.16)), (0, 1, 0), 0.016, 0.016, 0.011, 0.011, cor=COR["casco"]))
        P.append(cl(F, soma(Pe, vez(d2, -0.17)), Pe, 0.012, 0.002, n=10, cor=COR["prata"]))


# ---- C. a torre com estabilizadores


def aranha_c(P, F, pose="anda"):
    """Uma torre de vigia sobre uma base sextavada: a coluna grafite sobe até a cabeça com a metralhadora, e seis
    estabilizadores saem da base (a viga branca, o pistão laranja, a perna prata e a sapata redonda). Andando, as
    sapatas se revezam; cravada, as vigas abrem e as sapatas descem; guardada, as vigas entram na base e a coluna
    encolhe."""
    alt = ALTO.get(pose, 0.55)
    base = cl(F, (0, -0.09, 0), (0, -0.04, 0), 0.30, n=6, fase=math.pi / 6, cor=COR["grafite"])
    P.append(base)
    tampo = cl(F, (0, -0.04, 0), (0, 0.04, 0), 0.30, 0.26, n=6, fase=math.pi / 6, cor=COR["casco"])
    P.append(tampo)
    P.append(cl(F, (0, -0.045, 0), (0, -0.032, 0), 0.305, n=6, fase=math.pi / 6, cor=COR["laranja"]))
    for i in range(6):
        a = math.pi / 6 + i * math.pi / 3
        pf(P, F, tampo, (0.2 * math.cos(a), 0.041, 0.2 * math.sin(a)), (0, 1, 0))
    alto_col = 0.10 if pose == "guarda" else 0.24
    col = cl(F, (0, 0.04, 0), (0, 0.04 + alto_col, 0), 0.07, n=16, cor=COR["grafite"])
    P.append(col)
    for y in (0.08, 0.04 + alto_col - 0.03):
        P.append(cl(F, (0, y, 0), (0, y + 0.012, 0), 0.075, n=16, cor=COR["prata"]))
    torreta(P, F, 0.04 + alto_col, z=0.0, larg=0.22, alto=0.13, comp=0.28)
    for k, (sx, fila) in enumerate(PATAS):
        a = math.radians(B_ANG[(sx, fila)])
        dr = (math.cos(a), 0.0, math.sin(a))
        H = soma(vez(dr, 0.24), (0, -0.01, 0))
        if pose == "guarda":
            ponta = soma(vez(dr, 0.34), (0, -0.01, 0))
            Pe = soma(ponta, (0, -0.05, 0))
        else:
            ponta = soma(vez(dr, 0.62 if pose == "anda" else 0.76), (0, -0.20 if pose == "anda" else -0.10, 0))
            if pose == "crava":
                Pe = (ponta[0], -alt - 0.03, ponta[2])
            elif k in TRIPE:
                Pe = (ponta[0], -alt + 0.10, ponta[2])
            else:
                Pe = (ponta[0], -alt, ponta[2])
        viga_ = vg(F, H, ponta, (0, 1, 0), 0.03, 0.028, 0.026, 0.024, ch=0.008, cor=COR["casco"])
        P.append(viga_)
        fr(P, F, viga_, soma(H, vez(dr, 0.05)), soma(ponta, vez(dr, -0.05)), (0, 1, 0), larg=0.012,
           cor=COR["laranja"])
        P.append(cl(F, soma(ponta, (0, -0.04, 0)), soma(ponta, (0, 0.04, 0)), 0.035, n=14, cor=COR["grafite"]))
        if pose != "guarda":
            p0 = soma(vez(dr, 0.20), (0, 0.04, 0))
            p1 = soma(soma(vez(H, 0.45), vez(ponta, 0.55)), (0, 0.035, 0))
            P.append(cl(F, p0, soma(p0, vez(norm(soma(p1, vez(p0, -1))), 0.15)), 0.018, n=10, cor=COR["laranja"]))
            P.append(cl(F, p0, p1, 0.010, n=8, cor=COR["prata"]))
        P.append(cl(F, soma(ponta, (0, -0.04, 0)), soma(Pe, (0, 0.03, 0)), 0.014, n=10, cor=COR["prata"]))
        sap = cl(F, soma(Pe, (0, 0.03, 0)), soma(Pe, (0, 0.0, 0)), 0.055, 0.065, n=16, cor=COR["grafite"])
        P.append(sap)
        P.append(cl(F, soma(Pe, (0, 0.03, 0)), soma(Pe, (0, 0.036, 0)), 0.05, n=16, cor=COR["laranja"]))


ARANHAS = (
    ("a", "A · A RECON pequena", aranha_a,
     "A sonda em miniatura: o corpo chanfrado com a cinta laranja, os tamborzinhos dos quadris, as coxas brancas em "
     "armadura, os joelhos com o disco laranja e as canelas grafite com a luva branca. As pontas prata cravam no chão. "
     "Guardada, dobra as patas embaixo e encosta a barriga no casco."),
    ("b", "B · O disco cravador", aranha_b,
     "Um disco baixo com o domo da torre no meio e seis patas finas em volta, de joelho alto acima do corpo, como uma "
     "aranha de verdade feita de máquina. As pontas compridas cravam fundo. Guardada, as patas fecham por cima como "
     "pétalas e ela vira um escudo redondo no flanco."),
    ("c", "C · A torre com estabilizadores", aranha_c,
     "Uma torre de vigia que anda: a base sextavada, a coluna e a cabeça alta com a metralhadora (enxerga por cima "
     "da grama). Os seis estabilizadores (a viga, o pistão laranja e a sapata redonda) se revezam andando e abrem ao "
     "cravar. Guardada, as vigas entram na base e a coluna encolhe."),
)


def na_baia_aranha(fn):
    def aranha(P, zc, tag=None):
        ant = ps.no("Aranha", "Casco", (0.66, r.Y_BAIA, zc))
        x = {aranha_a: 0.80, aranha_b: 0.62, aranha_c: 0.66}[fn]
        F = Ref((x, 1.70, zc), 1.0, ey=(1, 0, 0), ez=(0, 0, -1))
        fn(P, F, pose="guarda")
        ps.volta(ant)
    return aranha


def baias_aranha(P, host, w_de):
    """As molduras: a de trás da direita do tamanho da aranha (o vão entre os tambores), as outras de hoje."""
    for s in (-1, 1):
        lado = (s, 0, 0)
        for zc in (BAIAS, -BAIAS):
            if s > 0 and zc < 0:
                y0, y1, h = 1.40, 2.02, 0.33
            else:
                y0, y1, h = 1.73, 2.01, 0.235
            z0, z1 = zc - h, zc + h
            for y in (y0, y1):
                r.friso(P, host, (s * (w_de(y) + 0.002), y, z0), (s * (w_de(y) + 0.002), y, z1), lado, larg=0.016,
                        cor=COR["laranja"])
            for z in (z0, z1):
                r.friso(P, host, (s * (w_de(y0) + 0.002), y0, z), (s * (w_de(y1) + 0.002), y1, z), lado, larg=0.016,
                        cor=COR["laranja"])


def folha_aranha():
    E = 230.0
    blocos = []
    for chave, titulo, fn, texto in ARANHAS:
        lin1, lin2 = [], []
        limpa()
        P = []
        fn(P, Ref(), "anda")
        lin1.append(desenha(P, "tres_quartos", E, "ar_%s_anda.svg" % chave) + ("andando (um tripé no ar)",))
        lin1.append(desenha(P, "topo", E, "ar_%s_topo.svg" % chave) + ("de cima",))
        lin1.append(desenha(P, "frente", E, "ar_%s_frente.svg" % chave) + ("de frente",))
        P = []
        fn(P, Ref(), "crava")
        lin1.append(desenha(P, "tres_quartos", E, "ar_%s_crava.svg" % chave) + ("cravada, atirando",))
        P = []
        fn(P, Ref(), "guarda")
        lin2.append(desenha(P, "tres_quartos", E, "ar_%s_guarda.svg" % chave) + ("guardada (dobrada)",))
        aranha0, baias0 = r.aranha, r.baias
        r.aranha, r.baias = na_baia_aranha(fn), baias_aranha
        limpa()
        pecas = r.sonda({"aranha"})
        r.aranha, r.baias = aranha0, baias0
        so_corpo = [p for p in pecas if not da_perna(p.no)]
        lin2.append(desenha(so_corpo, "tres_quartos_tras_d", 105.0, "ar_%s_na_sonda.svg" % chave) +
                    ("guardada na baia de trás da direita",))
        regiao = (0.35, 1.20, 1.25, 2.35, -1.25, -0.05)
        lin2.append(de_perto(so_corpo, "tres_quartos_tras_d", 240.0, "ar_%s_perto.svg" % chave, regiao) +
                    ("a baia de perto",))
        lin2.append(de_perto(so_corpo, "direita", 240.0, "ar_%s_perto_lado.svg" % chave, regiao) +
                    ("de lado, de perto",))
        blocos.append((titulo, texto, lin1, lin2))
    html_folha("folha_aranha", "A aranha de guarda: três caminhos",
               "A torre de guarda que desce da sonda, anda até a mira, crava as seis patas e atira sozinha no inseto "
               "mais perto; depois volta e sobe. Guardada na baia de trás do flanco direito, virada para trás. "
               "Mesma escala em todos os desenhos da linha de cima.", blocos)



# ---------------------------------------------------------------- guardado no flanco


def na_baia(fn):
    """O `apoio` da RECON-02 trocado pelo drone do caminho, guardado na baia da frente de cada flanco."""
    def apoio(P, s, zc, tag=None):
        ant = ps.no("Apoio_" + ("D" if s > 0 else "E"), "Casco", (s * 0.6, r.Y_BAIA, zc))
        if fn is drone_c:
            # de pé, as cápsulas no garfo que sai do flanco; a arma fica solta embaixo
            yc = 1.80
            for zz in (-C_POD, C_POD):
                P.append(viga((s * 0.53, yc - 0.075, zc + zz), (s * 0.82, yc - 0.075, zc + zz), UP, 0.016, 0.022,
                              ch=0.005, cor=COR["grafite"]))
                P.append(ps.caixa((s * 0.80, yc - 0.062, zc + zz), (0.09, 0.012, 0.05), cor=COR["laranja"]))
            F = Ref((s * 0.80, yc, zc), 1.0, ey=UP, ez=(s, 0, 0))
        else:
            # A de pé e B deitado de lado: a barriga (com a arma) para o casco, o cima para fora
            F = Ref((s * (0.75 if fn is drone_b else 0.77), 1.86 if fn is drone_b else 1.70, zc), 1.0, ey=(s, 0, 0),
                    ez=Z)
        e0 = fn(P, F, voa=False)
        arma(P, F, e0)
        ps.volta(ant)
    return apoio


def baias_largas(P, host, w_de):
    """As molduras laranja das baias: a da frente do tamanho do drone A (o vão entre os tambores), a de trás de hoje."""
    for s in (-1, 1):
        lado = (s, 0, 0)
        for zc, y0, y1, h in ((BAIAS, 1.40, 2.02, 0.33), (-BAIAS, 1.73, 2.01, 0.235)):
            z0, z1 = zc - h, zc + h
            for y in (y0, y1):
                r.friso(P, host, (s * (w_de(y) + 0.002), y, z0), (s * (w_de(y) + 0.002), y, z1), lado, larg=0.016,
                        cor=COR["laranja"])
            for z in (z0, z1):
                r.friso(P, host, (s * (w_de(y0) + 0.002), y0, z), (s * (w_de(y1) + 0.002), y1, z), lado, larg=0.016,
                        cor=COR["laranja"])


# ---------------------------------------------------------------- a folha


def desenha(pecas, vista, esc, nome, chao=False):
    svg, (L, A) = ps.desenhar(pecas, vista, esc, margem=0.06, chao=chao, tags=False,
                              ordem="centro" if vista.startswith("tres") else "max")
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(svg)
    return (nome, L, A)


def de_perto(pecas, vista, esc, nome, caixa_mundo):
    """Um recorte do desenho: só a região do mundo dada (x0, x1, y0, y1, z0, z1), na escala `esc`."""
    pj = ps.VISTAS[vista]
    us = [pj(q)[0] for p in pecas for q in p.pts]
    vs = [pj(q)[1] for p in pecas for q in p.pts]
    u0, v1 = min(us) - 0.06, max(vs) + 0.06
    x0, x1, y0, y1, z0, z1 = caixa_mundo
    cantos = [pj((x, y, z)) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    a0, a1 = (min(c[0] for c in cantos) - u0) * esc, (max(c[0] for c in cantos) - u0) * esc
    b0, b1 = (v1 - max(c[1] for c in cantos)) * esc, (v1 - min(c[1] for c in cantos)) * esc
    svg, _ = ps.desenhar(pecas, vista, esc, margem=0.06, chao=False, tags=False,
                         ordem="centro" if vista.startswith("tres") else "max")
    i = svg.index(">")
    L, A = a1 - a0, b1 - b0
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="%.1f %.1f %.1f %.1f" width="%.0f" height="%.0f">'
           % (a0, b0, L, A, L, A)) + svg[i + 1:]
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(svg)
    return (nome, L, A)


def limpa():
    ps.NOS.clear()
    ps.MARCAS.clear()
    ps.no(None)


def folha_drones():
    E = 250.0
    blocos = []
    for chave, titulo, fn, texto in DRONES:
        lin1, lin2 = [], []
        limpa()
        P = []
        fn(P, Ref())
        lin1.append(desenha(P, "tres_quartos", E, chave + "_padrao.svg") + ("o drone padrão (o engate embaixo)",))
        lin1.append(desenha(P, "topo", E, chave + "_topo.svg") + ("de cima",))
        for ferr, rot in ((arma, "com a arma: apoio"), (solda, "com a solda: manutenção")):
            P = []
            e0 = fn(P, Ref())
            ferr(P, Ref(), e0)
            lin1.append(desenha(P, "tres_quartos", E, "%s_%s.svg" % (chave, ferr.__name__)) + (rot,))
        P = []
        F = Ref(k=1.5)
        e0 = fn(P, F)
        caixa(P, F, e0)
        lin1.append(desenha(P, "tres_quartos", E, chave + "_carga.svg") + ("com a caixa, 1,5 vez maior: carga",))
        # guardado: sozinho e na sonda
        P = []
        e0 = fn(P, Ref(), voa=False)
        arma(P, Ref(), e0)
        lin2.append(desenha(P, "tres_quartos", E, chave + "_parado.svg") + ("parado, com a arma (como fica guardado)",))
        apoio0, baias0 = r.apoio, r.baias
        r.apoio = na_baia(fn)
        if fn is drone_a:
            r.baias = baias_largas
        limpa()
        pecas = r.sonda({"apoio"})
        r.apoio, r.baias = apoio0, baias0
        so_corpo = [p for p in pecas if not da_perna(p.no)]
        lin2.append(desenha(so_corpo, "tres_quartos", 105.0, chave + "_na_sonda.svg") +
                    ("guardados nas baias da frente",))
        regiao = (0.35, 1.15, 1.25, 2.35, 0.05, 1.25)
        lin2.append(de_perto(so_corpo, "tres_quartos", 260.0, chave + "_perto.svg", regiao) +
                    ("a baia da frente, de perto",))
        lin2.append(de_perto(so_corpo, "direita", 260.0, chave + "_perto_lado.svg", regiao) +
                    ("de lado, de perto",))
        blocos.append((titulo, texto, lin1, lin2))
    html_folha("folha_drones", "Os drones: um padrão, três caminhos",
               "Um drone só para todo drone que voa. A ferramenta encaixa no engate da barriga: a arma (o drone de "
               "apoio, guardado na sonda), a solda (o drone de manutenção, que vem da base) e a caixa de munição "
               "nos cabos, num drone 1,5 vez maior (o drone de carga). Mesma escala em todos os desenhos da linha de "
               "cima. A mente, o drone do estudo, segue a A escolhida.", blocos)


def html_folha(nome, titulo, sub, blocos):
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2400px}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:2200px;line-height:1.4}'
            '.bloco{display:flex;gap:14px;margin:10px 32px 26px;padding:16px;background:#22262d;border-radius:10px}'
            '.txt{width:320px;flex:none}.txt h2{font-size:24px;margin:2px 0 10px;color:#f0a060}.txt p{font-size:16px;'
            'line-height:1.45;color:#c9ccd2;margin:0}.linhas{display:flex;flex-direction:column;gap:12px}'
            '.linha{display:flex;align-items:flex-end;gap:18px}.q{display:flex;flex-direction:column;align-items:center}'
            '.q span{font-size:13px;color:#8f949c;margin-top:4px;max-width:260px;text-align:center}</style></head><body>',
            '<h1>%s</h1><div class="sub">%s</div>' % (titulo, sub)]
    for titulo_b, texto, lin1, lin2 in blocos:
        html.append('<div class="bloco"><div class="txt"><h2>%s</h2><p>%s</p></div><div class="linhas">' % (
            titulo_b, texto))
        for lin in (lin1, lin2):
            html.append('<div class="linha">')
            for arq, L, A, rot in lin:
                html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                    arq, L, A, rot))
            html.append("</div>")
        html.append("</div></div>")
    html.append("</body></html>")
    alto = 150 + sum(max(a for _, _, a, _ in l1) + max(a for _, _, a, _ in l2) + 44 + 12 + 32 + 36
                     for _, _, l1, l2 in blocos)
    caminho = os.path.join(SAIDA, nome + ".html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, nome + ".png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,%d" % alto,
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def main():
    ps.VISTAS["tres_quartos"] = tres_quartos
    ps.VISTAS["tres_quartos_tras"] = lambda p: tres_quartos(p, yaw=180.0 + 34.0)
    ps.VISTAS["tres_quartos_tras_d"] = lambda p: tres_quartos(p, yaw=180.0 - 34.0)
    os.makedirs(SAIDA, exist_ok=True)
    folha_drones()
    folha_aranha()


if __name__ == "__main__":
    main()
