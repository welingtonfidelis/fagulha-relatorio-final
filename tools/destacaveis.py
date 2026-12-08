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

SAIDA = os.path.join(r.AQUI, "capturas", "destacaveis")
DISCO = "#4a5058"  # o borrão da hélice girando


class Ref:
    """Um referencial: `c` é o centro, `k` a escala, `ey` e `ez` para onde vão o cima e a frente do desenho."""

    def __init__(self, c=(0.0, 0.0, 0.0), k=1.0, ey=UP, ez=Z):
        self.c, self.k = c, k
        self.ey, self.ez = norm(ey), norm(ez)
        self.ex = cruz(self.ey, self.ez)

    def d(self, x, y=None, z=None):
        if y is None:
            x, y, z = x
        return soma(soma(vez(self.ex, x), vez(self.ey, y)), vez(self.ez, z))

    def p(self, x, y=None, z=None):
        if y is None:
            x, y, z = x
        return soma(self.c, vez(self.d(x, y, z), self.k))

    def L(self, v):
        return v * self.k


# ---- as peças num referencial

def bx(F, c, sx, sy, sz, ch=0.0, **kw):
    return bloco(F.p(c[0], c[1], c[2] - sz / 2), F.p(c[0], c[1], c[2] + sz / 2), F.d(0, 0, 1), F.d(0, 1, 0),
                 F.L(sy / 2), F.L(sx / 2), ch=F.L(ch), **kw)


def cl(F, a, b, r0, r1=None, n=18, **kw):
    return cilindro(F.p(a), F.p(b), F.L(r0), None if r1 is None else F.L(r1), n=n, **kw)


def es(F, c, r0, **kw):
    return esfera(F.p(c), F.L(r0), **kw)


def vg(F, a, b, ref, a0, b0, a1=None, b1=None, ch=0.0, **kw):
    return viga(F.p(a), F.p(b), F.d(ref), F.L(a0), F.L(b0), None if a1 is None else F.L(a1),
                None if b1 is None else F.L(b1), ch=F.L(ch), **kw)


def ch_(F, c, nm, eu, w, h, esp=0.004, **kw):
    return r.chapa(F.p(c), F.d(nm), F.d(eu), F.L(w), F.L(h), esp=F.L(esp), **kw)


def pn(P, F, host, cor, c, nm, eu, w, h, nivel=-1):
    return painel(P, host, cor, F.p(c), F.d(nm), F.d(eu), F.L(w), F.L(h), nivel=nivel)


def pf(P, F, host, c, nm, r0=0.008, cor=None):
    return parafuso(P, host, F.p(c), F.d(nm), r=F.L(r0), cor=cor or COR["prata"])


def su(P, F, host, cor, a, b, nm, lado, larg=0.008):
    sulco(P, host, cor, F.p(a), F.p(b), F.d(nm), F.d(lado), larg=F.L(larg))


def fr(P, F, host, a, b, nm, larg=0.01, cor=None):
    return cola(P, viga(F.p(a), F.p(b), F.d(nm), F.L(0.003), F.L(larg / 2), cor=cor or COR["friso"]), host, F.d(nm),
                False)


def fe(P, F, host, c, nm, ao_longo, k=3, comp=0.06, passo=0.016, larg=0.007):
    r.fendas(P, host, F.p(c), F.d(nm), F.d(ao_longo), k=k, comp=F.L(comp), passo=F.L(passo), larg=F.L(larg))


def to(F, c, eixo, R, a, b, gomos=24, ch=0.0, **kw):
    return rm.toro(F.p(c), F.d(eixo), F.L(R), F.L(a), F.L(b), gomos=gomos, ch=F.L(ch), **kw)


def dj(P, F, c, eixo, rc, host=None):
    return disco_junta(P, F.p(c), F.d(eixo), F.L(rc), host=host)


def casco_loft(F, aneis, cor):
    return Peca(loft([[F.p(q) for q in r.anel_ret(*a)] for a in aneis]), cor)


def helice(P, F, c, eixo, R, gira=True, pas=2, fase=0.0):
    """O rotor: o borrão do giro (voando) ou as pás paradas, o cubo prata."""
    e = norm(F.d(eixo))
    _, u, v = ps.base_de(e)
    if gira:
        disco = cilindro(soma(F.p(c), vez(e, -F.L(0.003))), soma(F.p(c), vez(e, F.L(0.003))), F.L(R), n=28, cor=DISCO)
        P.append(disco)
        base = disco
    else:
        base = None
    for i in range(pas):
        a = fase + 2 * math.pi * i / pas
        dirp = soma(vez(u, math.cos(a)), vez(v, math.sin(a)))
        q0 = soma(F.p(c), vez(e, F.L(0.006)))
        pa = viga(q0, soma(q0, vez(dirp, F.L(R * 0.96))), e, F.L(0.003), F.L(0.011 + R * 0.04), cor=COR["escuro"])
        if base:
            cola(P, pa, base, e, False)
        else:
            P.append(pa)
    cubo = cilindro(soma(F.p(c), vez(e, F.L(0.004))), soma(F.p(c), vez(e, F.L(0.018))), F.L(0.016), n=12,
                    cor=COR["prata"])
    if base:
        cola(P, cubo, base, e, False)
    else:
        P.append(cubo)


def engate(P, F, host, y):
    """O engate padrão embaixo da barriga: o disco grafite com o anel laranja e quatro parafusos. Devolve o ponto
    onde a ferramenta encosta."""
    disco = cl(F, (0, y, 0), (0, y - 0.016, 0), 0.052, n=20, cor=COR["grafite"])
    cola(P, disco, host, F.d(0, -1, 0), False)
    cola(P, cl(F, (0, y - 0.016, 0), (0, y - 0.022, 0), 0.056, 0.05, n=20, cor=COR["laranja"]), disco, F.d(0, -1, 0),
         False)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        pf(P, F, disco, (0.036 * math.cos(a), y - 0.022, 0.036 * math.sin(a)), (0, -1, 0), r0=0.006)
    return (0.0, y - 0.022, 0.0)


# ---------------------------------------------------------------- as ferramentas


def arma(P, F, e0):
    """A metralhadora leve num garfo que mira para cima e para baixo: a caixa grafite, a tampa branca, o cano com a
    camisa, a boca prata, a caixa de munição do lado e a lente da mira."""
    x, y, z = e0
    for s in (-1, 1):
        P.append(vg(F, (s * 0.045, y, z), (s * 0.045, y - 0.07, z), (0, 0, 1), 0.035, 0.007, ch=0.004,
                    cor=COR["grafite"]))
        P.append(cl(F, (s * 0.052, y - 0.065, z), (s * 0.06, y - 0.065, z), 0.022, n=14, cor=COR["laranja"]))
    yc = y - 0.075
    rec = bx(F, (0, yc, z + 0.01), 0.07, 0.065, 0.19, ch=0.012, cor=COR["grafite"])
    P.append(rec)
    tampa = cola(P, bx(F, (0, yc + 0.037, z + 0.0), 0.06, 0.01, 0.13, ch=0.003, cor=COR["casco"]), rec, F.d(0, 1, 0))
    fr(P, F, tampa, (0, yc + 0.043, z - 0.05), (0, yc + 0.043, z + 0.05), (0, 1, 0), larg=0.012, cor=COR["laranja"])
    fe(P, F, rec, (0.036, yc, z + 0.02), (1, 0, 0), (0, 0, 1), k=2, comp=0.08, passo=0.02)
    P.append(cl(F, (0, yc + 0.005, z + 0.10), (0, yc + 0.005, z + 0.22), 0.022, n=14, cor=COR["escuro"]))
    P.append(cl(F, (0, yc + 0.005, z + 0.16), (0, yc + 0.005, z + 0.175), 0.025, n=14, cor=COR["laranja"]))
    P.append(cl(F, (0, yc + 0.005, z + 0.22), (0, yc + 0.005, z + 0.33), 0.012, n=12, cor=COR["escuro"]))
    P.append(cl(F, (0, yc + 0.005, z + 0.31), (0, yc + 0.005, z + 0.345), 0.017, n=12, cor=COR["prata"]))
    mun = bx(F, (-0.065, yc - 0.01, z - 0.01), 0.05, 0.07, 0.10, ch=0.008, cor=COR["laranja"])
    P.append(mun)
    fr(P, F, mun, (-0.091, yc + 0.012, z - 0.05), (-0.091, yc + 0.012, z + 0.03), (-1, 0, 0), larg=0.008,
       cor=COR["escuro"])
    mira = cl(F, (0.045, yc + 0.02, z + 0.08), (0.045, yc + 0.02, z + 0.10), 0.016, n=12, cor=COR["grafite"])
    P.append(mira)
    cola(P, cl(F, (0.045, yc + 0.02, z + 0.10), (0.045, yc + 0.02, z + 0.104), 0.011, n=12, cor="#e0463a", emite=True),
         mira, F.d(0, 0, 1), False)


def solda(P, F, e0):
    """A solda: o braço de dois pedaços dobrado para a frente, a tocha na ponta com a chama acesa, os dois tanques de
    gás dos lados com as faixas laranja, a mangueira e o farol de trabalho."""
    x, y, z = e0
    ombro = bx(F, (0, y - 0.025, z), 0.07, 0.05, 0.07, ch=0.01, cor=COR["grafite"])
    P.append(ombro)
    dj(P, F, (0.036, y - 0.03, z), (1, 0, 0), 0.026, host=ombro)
    cot = (0.0, y - 0.11, z + 0.13)
    P.append(vg(F, (0, y - 0.03, z), cot, (1, 0, 0), 0.024, 0.03, ch=0.008, cor=COR["casco"]))
    P.append(cl(F, (-0.035, cot[1], cot[2]), (0.035, cot[1], cot[2]), 0.034, n=16, cor=COR["grafite"]))
    dj(P, F, (0.035, cot[1], cot[2]), (1, 0, 0), 0.024)
    pulso = (0.0, y - 0.19, z + 0.20)
    P.append(vg(F, cot, pulso, (1, 0, 0), 0.016, 0.02, ch=0.005, cor=COR["grafite"]))
    P.append(es(F, pulso, 0.024, n=12, m=6, cor=COR["laranja"]))
    bico0 = soma(pulso, (0, -0.02, 0.02))
    bico1 = soma(pulso, (0, -0.075, 0.07))
    P.append(cl(F, bico0, bico1, 0.02, 0.009, n=12, cor=COR["prata"]))
    P.append(es(F, soma(bico1, (0, -0.012, 0.012)), 0.017, n=10, m=5, cor=COR["chama"], emite=True))
    for s in (-1, 1):
        tanque = cl(F, (s * 0.082, y - 0.04, z - 0.11), (s * 0.082, y - 0.04, z + 0.07), 0.034, n=16, cor=COR["casco"])
        P.append(tanque)
        P.append(cl(F, (s * 0.082, y - 0.04, z - 0.02), (s * 0.082, y - 0.04, z + 0.005), 0.0355, n=16,
                    cor=COR["laranja"]))
        P.append(cl(F, (s * 0.082, y - 0.04, z + 0.07), (s * 0.082, y - 0.04, z + 0.09), 0.012, n=10, cor=COR["prata"]))
    P.append(vg(F, (0.082, y - 0.04, z + 0.09), (0.02, y - 0.10, z + 0.13), (0, 1, 0), 0.006, 0.006,
                cor=COR["escuro"]))
    luz = bx(F, (0, y - 0.05, z - 0.06), 0.06, 0.03, 0.03, ch=0.005, cor=COR["escuro"])
    P.append(luz)
    cola(P, ch_(F, (0, y - 0.066, z - 0.06), (0, -1, 0), (0, 0, 1), 0.045, 0.02, esp=0.003, cor=COR["farol"],
                emite=True), luz, F.d(0, -1, 0), False)


def caixa(P, F, e0, cabo=0.22):
    """A caixa de munição pendurada nos quatro cabos: o corpo grafite, a tampa branca, as cantoneiras laranja, a
    faixa de perigo nos lados compridos, o desenho das balas e as alças prata."""
    x, y, z = e0
    W, H, D = 0.50, 0.26, 0.34
    yt = y - cabo
    yc = yt - H / 2
    corpo = bx(F, (0, yc, z), W, H, D, ch=0.02, cor=COR["grafite"])
    P.append(corpo)
    tampa = bx(F, (0, yt + 0.012, z), W + 0.02, 0.03, D + 0.02, ch=0.01, cor=COR["casco"])
    P.append(tampa)
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.append(bx(F, (sx * (W / 2 - 0.01), yc, z + sz * (D / 2 - 0.01)), 0.045, H + 0.01, 0.045, ch=0.006,
                        cor=COR["laranja"]))
            pf(P, F, tampa, (sx * (W / 2 - 0.05), yt + 0.027, z + sz * (D / 2 - 0.05)), (0, 1, 0), r0=0.01)
            # os cabos: do engate aberto em cruz até os cantos da tampa
            a = (sx * 0.05, y + 0.005, z + sz * 0.04)
            b = (sx * (W / 2 - 0.06), yt + 0.03, z + sz * (D / 2 - 0.06))
            P.append(cl(F, a, b, 0.0055, n=6, cor=COR["escuro"]))
            P.append(cl(F, soma(b, (0, -0.004, 0)), soma(b, (0, 0.02, 0)), 0.014, n=10, cor=COR["prata"]))
    for sz in (-1, 1):
        nm = (0, 0, sz)
        zf = z + sz * (D / 2 + 0.001)
        n = 9
        for i in range(n):
            xi = -W / 2 + 0.05 + (i + 0.5) * (W - 0.10) / n
            cola(P, ch_(F, (xi, yt - 0.045, zf), nm, (0, 1, 0), (W - 0.10) / n, 0.04, esp=0.003,
                        cor=COR["laranja"] if i % 2 == 0 else COR["escuro"]), corpo, F.d(nm), False)
        placa = cola(P, ch_(F, (0, yc - 0.035, zf), nm, (0, 1, 0), 0.24, 0.13, esp=0.004, cor=COR["casco"]), corpo,
                     F.d(nm), False)
        for i in range(3):
            xb = (i - 1) * 0.055
            cola(P, ch_(F, (xb, yc - 0.045, zf + sz * 0.003), nm, (0, 1, 0), 0.026, 0.07, esp=0.003,
                        cor=COR["laranja"]), placa, F.d(nm), False)
            cola(P, ch_(F, (xb, yc + 0.0, zf + sz * 0.003), nm, (0, 1, 0), 0.018, 0.02, esp=0.003,
                        cor=COR["escuro"]), placa, F.d(nm), False)
    for sx in (-1, 1):
        nm = (sx, 0, 0)
        P.append(vg(F, (sx * (W / 2 + 0.03), yc + 0.04, z - 0.09), (sx * (W / 2 + 0.03), yc + 0.04, z + 0.09),
                    (0, 1, 0), 0.009, 0.009, cor=COR["prata"]))
        for zz in (-0.09, 0.09):
            P.append(vg(F, (sx * W / 2, yc + 0.04, z + zz), (sx * (W / 2 + 0.035), yc + 0.04, z + zz), (0, 1, 0),
                        0.01, 0.01, cor=COR["grafite"]))
        fe(P, F, corpo, (sx * (W / 2 + 0.001), yc - 0.06, z), nm, (0, 0, 1), k=3, comp=0.2, passo=0.03, larg=0.012)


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


# ---------------------------------------------------------------- B. braços dobráveis

B_SEC = ((-0.22, 0.055, 0.035, 0.03), (-0.16, 0.095, 0.062, 0.05), (-0.05, 0.11, 0.075, 0.058),
         (0.07, 0.105, 0.072, 0.055), (0.17, 0.085, 0.056, 0.044), (0.23, 0.05, 0.032, 0.026))
B_RAIZ = ((0.075, 0.03, 0.11), (0.075, -0.012, -0.11))  # a junta do braço da frente (mais alta) e a de trás
B_BRACO = 0.27
B_R = 0.15


def _b_sec(F, z, w, ht, hb, de, ate, n=10):
    pts = []
    for j in range(n + 1):
        a = math.radians(de + (ate - de) * j / n)
        ca, sa = math.cos(a), math.sin(a)
        x = w * (abs(ca) ** 0.6) * (1 if ca >= 0 else -1)
        h = ht if sa >= 0 else hb
        y = h * (abs(sa) ** 0.6) * (1 if sa >= 0 else -1)
        pts.append(F.p(x, y, z))
    return pts


def drone_b(P, F, voa=True):
    """O casco comprido (branco em cima, grafite embaixo) com a espinha laranja, a bola da câmera no nariz e quatro
    braços em junta de dobradiça; voando, abrem em X com as hélices abertas; guardado, dobram junto do casco (os da
    frente para trás, por cima, e os de trás para a frente)."""
    cima = Peca(loft([_b_sec(F, z, w, ht, hb, 0, 180) for z, w, ht, hb in B_SEC]), COR["casco"])
    baixo = Peca(loft([_b_sec(F, z, w, ht, hb, 180, 360) for z, w, ht, hb in B_SEC]), COR["grafite"])
    P += [cima, baixo]
    esp = cola(P, bx(F, (0, 0.074, -0.02), 0.035, 0.012, 0.24, ch=0.004, cor=COR["grafite"]), cima, F.d(0, 1, 0))
    fr(P, F, esp, (0, 0.081, -0.12), (0, 0.081, 0.08), (0, 1, 0), larg=0.014, cor=COR["laranja"])
    for s in (-1, 1):
        for z0, z1 in ((-0.15, -0.06), (0.02, 0.15)):
            su(P, F, cima, COR["casco"], (s * 0.07, 0.056, z0), (s * 0.07, 0.056, z1), (s * 0.5, 0.86, 0), (0, 1, 0))
        pf(P, F, cima, (s * 0.05, 0.068, 0.12), (s * 0.3, 0.95, 0.1))
        P.append(es(F, (s * 0.045, 0.012, -0.215), 0.01, n=8, m=4, cor=COR["laranja"], emite=voa))
    # a bola da câmera debaixo do nariz
    oc = (0, -0.035, 0.19)
    for s in (-1, 1):
        P.append(bx(F, (s * 0.05, -0.02, 0.185), 0.012, 0.04, 0.03, ch=0.003, cor=COR["grafite"]))
    bola = es(F, oc, 0.042, n=18, m=9, cor=COR["casco"])
    P.append(bola)
    aro = cl(F, (oc[0], oc[1], oc[2] + 0.028), (oc[0], oc[1], oc[2] + 0.046), 0.03, n=18, cor=COR["grafite"])
    P.append(aro)
    cola(P, cl(F, (oc[0], oc[1], oc[2] + 0.046), (oc[0], oc[1], oc[2] + 0.05), 0.021, n=18, cor=COR["vidro"]), aro,
         F.d(0, 0, 1), False)
    # os braços
    for sx in (-1, 1):
        for i, raiz in enumerate(B_RAIZ):
            sz = 1 if i == 0 else -1
            rz = (sx * raiz[0], raiz[1], raiz[2])
            if voa:
                d = norm((sx * 0.72, 0.0, sz * 0.69))
            else:
                d = norm((sx * 0.25, 0.0, -sz * 0.97))
            ponta = soma(rz, vez(d, B_BRACO))
            dobr = cl(F, (rz[0], rz[1] - 0.022, rz[2]), (rz[0], rz[1] + 0.022, rz[2]), 0.026, n=16, cor=COR["grafite"])
            P.append(dobr)
            dj(P, F, (rz[0], rz[1] + 0.022, rz[2]), (0, 1, 0), 0.022, host=dobr)
            braco = vg(F, rz, ponta, (0, 1, 0), 0.016, 0.019, 0.013, 0.016, ch=0.005, cor=COR["casco"])
            P.append(braco)
            fr(P, F, braco, soma(rz, vez(d, 0.05)), soma(rz, vez(d, 0.2)), (0, 1, 0), larg=0.01, cor=COR["laranja"])
            motor = cl(F, soma(ponta, (0, -0.03, 0)), soma(ponta, (0, 0.02, 0)), 0.028, n=14, cor=COR["grafite"])
            P.append(motor)
            P.append(cl(F, soma(ponta, (0, 0.02, 0)), soma(ponta, (0, 0.028, 0)), 0.024, n=14, cor=COR["laranja"]))
            P.append(cl(F, soma(ponta, (0, -0.03, 0)), soma(ponta, (0, -0.045, 0)), 0.012, n=10, cor=COR["laranja"],
                        emite=voa))
            ang = math.atan2(d[2], d[0])
            helice(P, F, soma(ponta, (0, 0.032, 0)), (0, 1, 0), B_R if voa else 0.13, gira=voa,
                   fase=(0.6 if voa else -ang))
    return engate(P, F, baixo, -0.05)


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


# ---------------------------------------------------------------- a aranha de guarda

# as seis patas: (lado, fila) com a fila +1 na frente; o grupo 0 do tripé é o do jogo (0, 3 e 4)
PATAS = ((-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1))
TRIPE = (0, 3, 4)
ALTO = {"anda": 0.55, "crava": 0.34}


def pes(pose, alt, sx, fila, k, alcance=0.80, frente=0.46):
    """Onde vai o pé (no referencial do corpo, o chão em -alt): andando, um tripé no ar e à frente; cravada, mais
    aberta e enfiada no chão."""
    if pose == "crava":
        return (sx * (alcance + 0.16), -alt - 0.04, fila * (frente + 0.12))
    if k in TRIPE:
        return (sx * alcance, -alt + 0.10, fila * frente + 0.09)
    return (sx * alcance, -alt, fila * frente - 0.06)


def joelho(q0, q1, alto, fora):
    m = vez(soma(q0, q1), 0.5)
    sx = 1 if q1[0] > q0[0] else -1
    return (m[0] + sx * fora, m[1] + alto, m[2])


def torreta(P, F, y, z=0.0, larg=0.20, alto=0.11, comp=0.26):
    """A torre da aranha: o anel grafite, a caixa branca chanfrada, a metralhadora com a camisa e a boca prata, a
    caixa de munição laranja e a faixa da mente (ciano: quem mira é a mente)."""
    anel = cl(F, (0, y, z), (0, y + 0.025, z), 0.12, n=20, cor=COR["grafite"])
    P.append(anel)
    yc = y + 0.025 + alto / 2
    cx = bx(F, (0, yc, z - 0.01), larg, alto, comp, ch=0.03, cor=COR["casco"])
    P.append(cx)
    fr(P, F, cx, (0, yc + alto / 2 + 0.003, z - 0.10), (0, yc + alto / 2 + 0.003, z + 0.06), (0, 1, 0), larg=0.03,
       cor=COR["laranja"])
    cola(P, ch_(F, (0, yc + 0.02, z - 0.01 + comp / 2 + 0.002), (0, 0, 1), (0, 1, 0), 0.10, 0.016, esp=0.003,
                cor=COR["mente"], emite=True), cx, F.d(0, 0, 1), False)
    for s in (-1, 1):
        su(P, F, cx, COR["casco"], (s * (larg / 2 + 0.001), yc + 0.01, z - 0.10), (s * (larg / 2 + 0.001), yc + 0.01,
           z + 0.08), (s, 0, 0), (0, 1, 0))
        pf(P, F, cx, (s * 0.06, yc + alto / 2 + 0.001, z - 0.09), (0, 1, 0))
    # a metralhadora no lado direito da caixa
    xm = larg / 2 + 0.03
    rec = bx(F, (xm, yc - 0.005, z + 0.06), 0.06, 0.06, 0.16, ch=0.01, cor=COR["grafite"])
    P.append(rec)
    P.append(cl(F, (xm, yc - 0.005, z + 0.14), (xm, yc - 0.005, z + 0.26), 0.024, n=14, cor=COR["escuro"]))
    P.append(cl(F, (xm, yc - 0.005, z + 0.20), (xm, yc - 0.005, z + 0.215), 0.027, n=14, cor=COR["laranja"]))
    P.append(cl(F, (xm, yc - 0.005, z + 0.26), (xm, yc - 0.005, z + 0.40), 0.013, n=12, cor=COR["escuro"]))
    P.append(cl(F, (xm, yc - 0.005, z + 0.385), (xm, yc - 0.005, z + 0.42), 0.019, n=12, cor=COR["prata"]))
    P.append(bx(F, (-(larg / 2 + 0.03), yc - 0.01, z - 0.02), 0.05, 0.07, 0.11, ch=0.008, cor=COR["laranja"]))
    sens = cl(F, (-0.05, yc + 0.01, z - 0.01 + comp / 2), (-0.05, yc + 0.01, z + comp / 2 + 0.01), 0.022, n=14,
              cor=COR["grafite"])
    P.append(sens)
    cola(P, cl(F, (-0.05, yc + 0.01, z + comp / 2 + 0.01), (-0.05, yc + 0.01, z + comp / 2 + 0.014), 0.015, n=14,
               cor=COR["vidro"]), sens, F.d(0, 0, 1), False)


# ---- A. a RECON pequena


def aranha_a(P, F, pose="anda"):
    """A RECON-02 pequena: o corpo chanfrado branco com a barriga grafite e a cinta laranja, os tamborzinhos dos
    quadris, as coxas brancas em armadura, os joelhos com o disco laranja, as canelas grafite com a luva branca e os
    pés de ponta prata (para cravar). A torre com a metralhadora em cima."""
    alt = ALTO.get(pose, 0.55)
    baixo = casco_loft(F, [(-0.09, 0.19, -0.25, 0.27, 0.05), (-0.03, 0.24, -0.30, 0.32, 0.06)], COR["grafite"])
    cima = casco_loft(F, [(-0.03, 0.24, -0.30, 0.32, 0.06), (0.05, 0.24, -0.30, 0.31, 0.06),
                          (0.09, 0.20, -0.25, 0.26, 0.05)], COR["casco"])
    P += [baixo, cima]
    for s in (-1, 1):
        fr(P, F, cima, (s * 0.241, 0.0, -0.27), (s * 0.241, 0.0, 0.29), (s, 0, 0), larg=0.024, cor=COR["laranja"])
        pn(P, F, cima, COR["casco"], (s * 0.241, 0.04, 0.0), (s, 0, 0), (0, 1, 0), 0.30, 0.05, nivel=-1)
        fe(P, F, cima, (s * 0.242, 0.04, 0.0), (s, 0, 0), (0, 0, 1), k=2, comp=0.2, passo=0.018)
    for s in (-1, 1):
        cola(P, ch_(F, (s * 0.12, 0.02, 0.322), (0, 0, 1), (0, 1, 0), 0.07, 0.03, esp=0.004, cor=COR["farol"],
                    emite=True), cima, F.d(0, 0, 1), False)
        P.append(es(F, (s * 0.15, 0.0, -0.30), 0.013, n=8, m=4, cor=COR["laranja"], emite=True))
    pn(P, F, cima, COR["casco"], (0, 0.091, -0.15), (0, 1, 0), (0, 0, 1), 0.24, 0.10, nivel=1)
    torreta(P, F, 0.09, z=0.04)
    for k, (sx, fila) in enumerate(PATAS):
        H = (sx * 0.25, -0.03, fila * 0.21)
        tam = cl(F, (H[0], -0.09, H[2]), (H[0], 0.03, H[2]), 0.05, n=16, cor=COR["grafite"])
        P.append(tam)
        P.append(cl(F, (H[0], 0.03, H[2]), (H[0], 0.04, H[2]), 0.04, n=16, cor=COR["laranja"]))
        if pose == "guarda":
            Kn = (sx * 0.36, -0.10, fila * 0.23)
            Pe = (sx * 0.16, -0.20, fila * 0.25)
        else:
            Pe = pes(pose, alt, sx, fila, k, alcance=0.66, frente=0.40)
            Kn = joelho(H, Pe, 0.22, 0.0)
            Kn = (sx * 0.43 if pose == "anda" else sx * 0.50, Kn[1], Kn[2])
        H1 = (sx * 0.29, H[1], H[2])
        coxa = vg(F, H1, Kn, (0, 1, 0), 0.04, 0.032, 0.03, 0.026, ch=0.01, cor=COR["casco"])
        P.append(coxa)
        P.append(cl(F, (Kn[0], Kn[1], Kn[2] - 0.035), (Kn[0], Kn[1], Kn[2] + 0.035), 0.036, n=16, cor=COR["grafite"]))
        for sz in (-1, 1):
            dj(P, F, (Kn[0], Kn[1], Kn[2] + sz * 0.035), (0, 0, sz), 0.03)
        dpe = norm(soma(Pe, vez(Kn, -1)))
        ponta0 = soma(Pe, vez(dpe, -0.08))
        P.append(vg(F, Kn, ponta0, (0, 0, 1), 0.019, 0.019, cor=COR["grafite"]))
        luva0 = soma(vez(Kn, 0.88), vez(ponta0, 0.12))
        luva1 = soma(vez(Kn, 0.30), vez(ponta0, 0.70))
        luva = vg(F, luva0, luva1, (0, 0, 1), 0.036, 0.034, 0.026, 0.026, ch=0.008, cor=COR["casco"])
        P.append(luva)
        meio = soma(vez(luva0, 0.6), vez(luva1, 0.4))
        P.append(vg(F, meio, soma(meio, vez(dpe, 0.03)), (0, 0, 1), 0.0375, 0.0355, cor=COR["laranja"]))
        P.append(cl(F, soma(ponta0, vez(dpe, -0.01)), soma(ponta0, vez(dpe, 0.02)), 0.03, n=12, cor=COR["grafite"]))
        P.append(cl(F, soma(ponta0, vez(dpe, 0.02)), soma(ponta0, vez(dpe, 0.03)), 0.031, n=12, cor=COR["laranja"]))
        P.append(cl(F, soma(ponta0, vez(dpe, 0.03)), soma(Pe, vez(dpe, 0.04)), 0.026, 0.003, n=12, cor=COR["prata"]))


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
