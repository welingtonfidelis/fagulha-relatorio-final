#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md §7): a RECON-02 dele passada a limpo, em 2D, nas cinco vistas retas.

Ele mandou (2026-12-08) o rascunho "RECON-02": a torre como cabeça, o drone encaixado no peito como o olho, seis patas
grossas brancas e laranja. As vistas do rascunho não batiam entre si; aqui elas saem de um modelo só, no tamanho da
sonda de hoje. A mudança dele que não estava no rascunho: as metralhadoras ficam nas laterais da torre, e o centro da
torre fica vazio até o canhão ser desbloqueado.

Usa o desenhista de tools/proposta_sonda.py (peças convexas projetadas sem perspectiva, sombra chapada, contorno).
Saída: tools/capturas/recon02/*.svg (+ previa.png). Rodar: python3 tools/recon02.py
Metros; x para a direita da sonda, y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import subprocess

import proposta_sonda as ps
from proposta_sonda import Peca, caixa, cilindro, cruz, esfera, loft, menos, norm, ponto, soma, vez

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "recon02")

COR = {
    "casco": "#ddd7c8",     # o branco quente do rascunho dele
    "laranja": "#dd7631",   # o laranja dele: juntas, placas, perigo
    "grafite": "#3e4146",
    "escuro": "#24262a",
    "furo": "#121417",
    "prata": "#a3a9b1",
    "cinza": "#8d939b",   # o meio de baixo do drone
    "vidro": "#2c3a46",     # as lentes que não são da mente
    "mente": "#62e4ff",     # só o drone e o que mostra que ele está em casa
    "farol": "#fff1c9",
    "chama": "#ff8a3a",
}

# o que está instalado (as melhorias do jogo, `ModoSonda.MELHORIAS`)
TUDO = {"metralhadora2", "foguetes", "canhao", "morteiro", "minas", "lanca_chamas", "aranha", "apoio", "pulso"}
COMECO = set()

TORRE_Z = -0.05  # o eixo da torre
UP = (0.0, 1.0, 0.0)


def viga(p0, p1, ref, a0, b0, a1=None, b1=None, ch=0.0, **kw):
    """Uma barra de seção retangular (chanfrada se `ch`) de p0 a p1: meia-profundidade `a` na direção de `ref` (tirada a
    parte ao longo da barra) e meia-largura `b` na outra."""
    e = norm(menos(p1, p0))
    u = norm(menos(ref, vez(e, ponto(ref, e))))
    v = cruz(e, u)
    a1 = a0 if a1 is None else a1
    b1 = b0 if b1 is None else b1

    def sec(p, a, b):
        c = min(ch, a * 0.45, b * 0.45)
        if c > 0:
            q = [(-a + c, -b), (a - c, -b), (a, -b + c), (a, b - c), (a - c, b), (-a + c, b), (-a, b - c), (-a, -b + c)]
        else:
            q = [(-a, -b), (a, -b), (a, b), (-a, b)]
        return [soma(p, soma(vez(u, x), vez(v, y))) for x, y in q]
    return Peca(loft([sec(p0, a0, b0), sec(p1, a1, b1)]), **kw)


def anel_ret(y, w, zb, zf, c):
    q = [(-w + c, zf), (w - c, zf), (w, zf - c), (w, zb + c), (w - c, zb), (-w + c, zb), (-w, zb + c), (-w, zf - c)]
    return [(x, y, z) for x, z in q]


# ---------------------------------------------------------------- o drone (a mente)


def drone(c, doca=False, pulso=True):
    """A mente, como no rascunho dele: uma esfera com um olho só na frente, a grade de respiro atrás e dois jatos
    embaixo, atrás. A faixa do pulso corre na cintura (acesa só com a melhoria)."""
    g = "drone"
    P = []

    def em(p):
        return soma(c, p)
    R = 0.30
    casca = esfera(c, R, 0.0, 90.0, cor=COR["casco"], grupo=g, tag=None if doca else 1, ancora=em((0, 0.27, -0.05)))
    P.append(casca)
    P.append(esfera(c, R, -90.0, 0.0, cor=COR["cinza"], grupo=g))
    # a faixa do pulso na cintura
    luz = pulso and not doca
    for k, sg in enumerate(ps.anel_deitado(em((0, 0, 0)), R - 0.004, R + 0.010, -0.016, 0.016, 28,
                                            cor=COR["mente"] if luz else COR["escuro"], emite=luz, grupo=g)):
        if k == 21 and not doca:
            sg.tag, sg.ancora = 6, em((-0.21, 0.0, -0.23))
        a = 2 * math.pi * (k + 0.5) / 28
        sg.sobre, sg.fora = casca, (math.cos(a), 0.0, math.sin(a))
        P.append(sg)
    # a placa laranja do alto (a cor da missão)
    P.append(viga(em((0, 0.29, -0.05)), em((0, 0.29, 0.05)), UP, 0.012, 0.018, cor=COR["laranja"], grupo=g))
    P[-1].sobre, P[-1].fora = casca, UP
    # o olho
    ye = 0.05
    P.append(cilindro(em((0, ye, 0.24)), em((0, ye, 0.315)), 0.13, n=24, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 2, ancora=em((0, ye, 0.32))))
    P.append(cilindro(em((0, ye, 0.315)), em((0, ye, 0.325)), 0.092, n=24, cor=COR["mente"], emite=True, grupo=g))
    P.append(cilindro(em((0.028, ye + 0.028, 0.325)), em((0.028, ye + 0.028, 0.329)), 0.024, n=12, cor="#ecfcff", emite=True,
                      grupo=g))
    # a grade de respiro atrás
    P.append(viga(em((0, 0.02, -0.25)), em((0, 0.02, -0.31)), UP, 0.075, 0.11, ch=0.02, cor=COR["escuro"], grupo=g))
    for k in range(3):
        y = -0.035 + 0.035 * k
        P.append(caixa(em((0, 0.02 + y, -0.312)), (0.18, 0.012, 0.006), cor=COR["grafite"], grupo=g))
    # os dois jatos, embaixo e atrás, apontados para baixo
    for s in (-1, 1):
        base = em((s * 0.19, -0.14, -0.15))
        bico = soma(base, (s * 0.04, -0.13, -0.05))
        P.append(cilindro(base, bico, 0.058, 0.048, n=14, cor=COR["grafite"], grupo=g,
                          tag=3 if (s > 0 and not doca) else None, ancora=soma(bico, (s * 0.02, -0.02, 0))))
        P.append(cilindro(bico, soma(bico, (s * 0.004, -0.012, -0.002)), 0.04, n=14, cor=COR["furo"], grupo=g))
        if not doca:
            P.append(cilindro(soma(bico, (0, -0.012, 0)), soma(bico, (s * 0.015, -0.075, -0.035)), 0.036, 0.012, n=12,
                              cor=COR["mente"], emite=True, grupo=g))
    # o emissor do escâner embaixo
    P.append(cilindro(em((0, -0.27, 0.03)), em((0, -0.335, 0.03)), 0.085, n=20, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 4, ancora=em((0, -0.335, 0.03))))
    P.append(cilindro(em((0, -0.335, 0.03)), em((0, -0.341, 0.03)), 0.06, n=20, cor=COR["mente"], emite=True, grupo=g))
    # a antena atrás, com a luz laranja na ponta
    P.append(caixa(em((0, 0.31, -0.13)), (0.02, 0.10, 0.06), cor=COR["grafite"], grupo=g, tag=None if doca else 5,
                   ancora=em((0, 0.37, -0.14))))
    P.append(esfera(em((0, 0.37, -0.145)), 0.018, n=10, m=5, cor=COR["laranja"], emite=True, grupo=g))
    return P


# ---------------------------------------------------------------- as patas


def pata(s, zq, ang, tag=None):
    """Uma pata do rascunho: o braço grafite sai do flanco com o pistão laranja em cima, o quadril redondo, a coxa sobe
    até o joelho grande (na altura da base da torre), e a canela branca larga desce até o pé chato de pouso."""
    P = []
    d = norm((s * math.cos(math.radians(ang)), 0.0, math.sin(math.radians(ang))))
    perp = norm(cruz(d, UP))
    B = (s * 0.52, 1.50, zq)
    H = soma(B, vez(d, 0.46))
    K = soma(soma(H, vez(d, 0.40)), (0, 0.86, 0))
    A = soma(K, vez(d, 0.54))
    A = (A[0], 0.40, A[2])
    # o braço e o pistão laranja em cima dele
    P.append(viga(B, H, UP, 0.085, 0.11, ch=0.02, cor=COR["grafite"]))
    p0, p1 = soma(B, (0, 0.17, 0)), soma(soma(H, (0, 0.15, 0)), vez(d, -0.12))
    P.append(cilindro(p0, p1, 0.052, n=14, cor=COR["laranja"]))
    P.append(cilindro(p1, soma(p1, vez(d, 0.10)), 0.024, n=10, cor=COR["prata"]))
    # o quadril
    P.append(cilindro(soma(H, vez(perp, -0.15)), soma(H, vez(perp, 0.15)), 0.15, n=20, cor=COR["grafite"], vies=0.5))
    for k in (-1, 1):
        P.append(cilindro(soma(H, vez(perp, k * 0.15)), soma(H, vez(perp, k * 0.165)), 0.10, n=18, cor=COR["laranja"], vies=0.52))
    # a coxa
    e1 = norm(menos(K, H))
    L1 = math.sqrt(ponto(menos(K, H), menos(K, H)))
    coxa = viga(soma(H, vez(e1, 0.05)), soma(K, vez(e1, -0.05)), d, 0.14, 0.15, 0.13, 0.15, ch=0.035, cor=COR["casco"], vies=0.3)
    P.append(coxa)
    P.append(viga(soma(H, vez(e1, L1 * 0.42)), soma(H, vez(e1, L1 * 0.60)), d, 0.145, 0.157, ch=0.035, cor=COR["laranja"]))
    P[-1].sobre, P[-1].fora = coxa, None
    # a canela: a placa branca larga, em duas partes
    e2 = norm(menos(A, K))
    L2 = math.sqrt(ponto(menos(A, K), menos(A, K)))
    u = norm(menos(d, vez(e2, ponto(d, e2))))

    def em(t, fora=0.0, lado=0.0):
        return soma(soma(soma(K, vez(e2, L2 * t)), vez(u, fora)), vez(perp, lado))

    def cola(peca, host, fora):
        peca.sobre, peca.fora = host, fora
        P.append(peca)
        return peca
    # o pistão grafite por dentro da canela
    P.append(cilindro(soma(soma(H, vez(d, 0.10)), (0, -0.14, 0)), em(0.72, -0.20), 0.046, n=12, cor=COR["grafite"]))
    P.append(cilindro(em(0.55, -0.20), em(0.86, -0.20), 0.026, n=10, cor=COR["prata"]))
    canela = viga(em(0.02, 0.02), em(0.60, 0.03), d, 0.20, 0.16, 0.22, 0.17, ch=0.05, cor=COR["casco"], vies=0.6,
                  tag=tag, ancora=em(0.35, 0.24))
    P.append(canela)
    bota = viga(em(0.62, 0.03), em(0.92, 0.04), d, 0.225, 0.175, 0.24, 0.18, ch=0.05, cor=COR["casco"], vies=0.6)
    P.append(bota)
    # as placas laranja: na face de fora e nos dois lados (coladas na placa, aparecem de onde a face aparece)
    cola(viga(em(0.16, 0.225), em(0.27, 0.225), d, 0.012, 0.10, cor=COR["laranja"]), canela, u)
    cola(viga(em(0.70, 0.26), em(0.78, 0.26), d, 0.012, 0.11, cor=COR["laranja"]), bota, u)
    for k in (-1, 1):
        lado = vez(perp, k)
        cola(viga(em(0.36, 0.06, k * 0.166), em(0.47, 0.06, k * 0.166), d, 0.09, 0.012, cor=COR["laranja"]), canela, lado)
        cola(viga(em(0.70, 0.08, k * 0.176), em(0.77, 0.08, k * 0.176), d, 0.08, 0.012, cor=COR["laranja"]), bota, lado)
    # o joelho em cima da canela, com os discos laranja dos dois lados
    joelho = cola(cilindro(soma(K, vez(perp, -0.19)), soma(K, vez(perp, 0.19)), 0.18, n=22, cor=COR["grafite"]), canela, None)
    for k in (-1, 1):
        cola(cilindro(soma(K, vez(perp, k * 0.19)), soma(K, vez(perp, k * 0.205)), 0.125, n=20, cor=COR["laranja"]), joelho,
             vez(perp, k))
    # o tornozelo e o pé chato, com as pontas laranja
    P.append(cilindro(soma(A, vez(perp, -0.15)), soma(A, vez(perp, 0.15)), 0.10, n=16, cor=COR["grafite"], vies=0.4))
    F = (A[0], 0.05, A[2])
    P.append(viga(A, (A[0], 0.10, A[2]), d, 0.10, 0.12, cor=COR["escuro"]))
    P.append(viga(soma(F, vez(d, -0.30)), soma(F, vez(d, 0.30)), UP, 0.05, 0.22, ch=0.02, cor=COR["escuro"]))
    for k in (-1, 1):
        P.append(viga(soma(F, vez(d, k * 0.24)), soma(F, vez(d, k * 0.33)), UP, 0.035, 0.19, 0.03, 0.17,
                      cor=COR["laranja"], vies=0.2))
    return P


# ---------------------------------------------------------------- a sonda


def sonda(kit, com_drone=True):
    P = []
    tem = kit.__contains__
    em_casa = com_drone
    # o corpo: uma caixa alta, de quinas chanfradas, mais estreita embaixo
    aneis = [anel_ret(0.86, 0.46, -0.92, 0.92, 0.12), anel_ret(1.04, 0.57, -1.14, 1.12, 0.15),
             anel_ret(1.96, 0.60, -1.22, 1.18, 0.16), anel_ret(2.14, 0.53, -1.04, 1.00, 0.14)]
    P.append(Peca(loft(aneis), COR["casco"], tag=None))
    P.append(caixa((0, 0.84, 0.0), (0.84, 0.05, 1.70), cor=COR["grafite"]))  # a chapa da barriga
    # os flancos: a faixa grafite das juntas e as placas laranja
    for s in (-1, 1):
        P.append(caixa((s * 0.595, 1.50, 0.0), (0.03, 0.30, 2.10), cor=COR["grafite"]))
        P.append(caixa((s * 0.612, 1.84, 0.42), (0.01, 0.08, 0.42), cor=COR["laranja"]))
        P.append(caixa((s * 0.612, 1.84, -0.48), (0.01, 0.08, 0.26), cor=COR["laranja"]))
    # o peito: o encaixe octogonal da mente
    P.append(cilindro((0, 1.56, 1.14), (0, 1.56, 1.21), 0.41, n=8, fase=math.pi / 8, cor=COR["grafite"]))
    P.append(cilindro((0, 1.56, 1.21), (0, 1.56, 1.215), 0.335, n=8, fase=math.pi / 8,
                      cor=COR["escuro"] if em_casa else COR["mente"], emite=not em_casa, tag=None if em_casa else 1,
                      ancora=(0.0, 1.56, 1.22)))
    if em_casa:
        dr = drone((0, 1.56, 1.06), doca=True)
        dr[0].tag, dr[0].ancora = 1, (0.0, 1.80, 1.20)
        P += dr
    # a grade de baixo do peito, com os faróis
    P.append(caixa((0, 1.17, 1.115), (0.72, 0.22, 0.05), cor=COR["escuro"], tag=None))
    P.append(caixa((-0.10, 1.215, 1.142), (0.34, 0.045, 0.01), cor=COR["laranja"]))
    for s in (-1, 1):
        P.append(caixa((s * 0.27, 1.11, 1.142), (0.10, 0.05, 0.01), cor=COR["farol"], emite=True))
    # as costas: os respiros do rascunho
    for s in (-1, 1):
        P.append(caixa((s * 0.22, 1.25, -1.17), (0.34, 0.30, 0.05), cor=COR["escuro"]))
        for k in range(4):
            P.append(caixa((s * 0.22, 1.15 + 0.065 * k, -1.198), (0.28, 0.022, 0.01), cor=COR["grafite"]))
        if not tem("morteiro"):
            P.append(caixa((s * 0.22, 1.76, -1.225), (0.36, 0.26, 0.03), cor=COR["prata"]))
            for k in range(3):
                P.append(caixa((s * (0.22 + 0.10 * (k - 1)), 1.76, -1.242), (0.035, 0.14, 0.008), cor=COR["laranja"]))
    # ---- a torre: a cabeça
    P.append(cilindro((0, 2.10, TORRE_Z), (0, 2.30, TORRE_Z), 0.50, n=28, cor=COR["escuro"]))
    tz = TORRE_Z
    torre = [anel_ret(2.28, 0.66, tz - 0.72, tz + 0.74, 0.10), anel_ret(2.62, 0.70, tz - 0.76, tz + 0.70, 0.12),
             anel_ret(2.88, 0.66, tz - 0.72, tz + 0.34, 0.12), anel_ret(2.98, 0.58, tz - 0.64, tz + 0.20, 0.10)]
    cabeca = Peca(loft(torre), COR["casco"], tag=2, ancora=(0.30, 2.95, tz - 0.30))
    P.append(cabeca)
    # a frente da torre: o vão do canhão no meio, a câmera à esquerda, o sensor à direita
    zf = tz + 0.745  # a face da frente na altura do vão
    if tem("canhao"):
        P.append(caixa((0, 2.46, zf + 0.08), (0.36, 0.24, 0.22), cor=COR["grafite"], tag=5, ancora=(0.0, 2.46, zf + 1.20)))
        P.append(cilindro((0, 2.46, zf + 0.19), (0, 2.46, zf + 0.72), 0.088, n=16, cor=COR["escuro"]))
        for k in range(4):
            P.append(cilindro((0, 2.548, zf + 0.27 + 0.11 * k), (0, 2.553, zf + 0.27 + 0.11 * k), 0.022, n=10, cor=COR["furo"]))
        P.append(cilindro((0, 2.46, zf + 0.72), (0, 2.46, zf + 1.52), 0.05, n=14, cor=COR["escuro"]))
        P.append(cilindro((0, 2.46, zf + 1.46), (0, 2.46, zf + 1.66), 0.085, n=8, fase=math.pi / 8, cor=COR["escuro"]))
    else:
        # o vão vazio, com as marcas laranja nos cantos: o lugar do canhão
        P.append(caixa((0, 2.46, zf + 0.006), (0.47, 0.33, 0.012), cor=COR["laranja"], tag=5, ancora=(0.0, 2.46, zf + 0.03)))
        P.append(caixa((0, 2.46, zf + 0.016), (0.39, 0.25, 0.012), cor=COR["furo"]))
        for k in (-1, 1):
            P.append(cilindro((k * 0.10, 2.46, zf + 0.022), (k * 0.10, 2.46, zf + 0.03), 0.035, n=12, cor=COR["grafite"]))
    P.append(cilindro((-0.44, 2.46, zf - 0.01), (-0.44, 2.46, zf + 0.06), 0.085, n=20, cor=COR["escuro"]))
    P.append(cilindro((-0.44, 2.46, zf + 0.06), (-0.44, 2.46, zf + 0.07), 0.05, n=20, cor=COR["vidro"]))
    P.append(caixa((0.44, 2.46, zf + 0.02), (0.15, 0.12, 0.04), cor=COR["escuro"]))
    P.append(caixa((0.44, 2.46, zf + 0.042), (0.06, 0.04, 0.005), cor=COR["farol"], emite=True))
    # a faixa da mente: acesa na frente e nas costas da torre enquanto o drone está em casa
    t = norm((0.0, 0.26, -0.36))
    n_ = norm((0.0, 0.36, 0.26))
    mf = soma((0, 2.75, tz + 0.52), vez(n_, 0.008))
    P.append(viga(soma(mf, (-0.30, 0, 0)), soma(mf, (0.30, 0, 0)), n_, 0.006, 0.022,
                  cor=COR["mente"] if em_casa else COR["escuro"], emite=em_casa, tag=13, ancora=soma(mf, (0.0, 0.03, 0.0))))
    P[-1].sobre, P[-1].fora = cabeca, n_
    P.append(caixa((0, 2.82, tz - 0.765), (0.50, 0.04, 0.02), cor=COR["mente"] if em_casa else COR["escuro"], emite=em_casa))
    P[-1].sobre, P[-1].fora = cabeca, (0.0, 0.0, -1.0)
    # as costas da torre: a escotilha e, com a melhoria, os dois drones de apoio presos de pé
    P.append(caixa((0, 2.52, tz - 0.765), (0.36, 0.32, 0.03), cor=COR["escuro"]))
    P.append(caixa((0, 2.52, tz - 0.785), (0.10, 0.03, 0.012), cor=COR["laranja"]))
    for s in (-1, 1):
        x = s * 0.40
        if tem("apoio"):
            P.append(caixa((x, 2.52, tz - 0.80), (0.24, 0.26, 0.06), cor=COR["casco"], tag=10 if s > 0 else None,
                           ancora=(x, 2.52, tz - 0.86)))
            P.append(caixa((x, 2.52, tz - 0.832), (0.06, 0.06, 0.006), cor=COR["laranja"]))
            for dx in (-0.075, 0.075):
                for dy in (-0.08, 0.08):
                    P.append(cilindro((x + dx, 2.52 + dy, tz - 0.83), (x + dx, 2.52 + dy, tz - 0.85), 0.062, n=16,
                                      cor=COR["grafite"]))
        else:
            P.append(caixa((x, 2.52, tz - 0.775), (0.05, 0.20, 0.02), cor=COR["grafite"]))
    # as laterais da torre: uma metralhadora em cada (a da direita no começo), os foguetes em cima
    for s in (-1, 1):
        x = s * 0.83
        P.append(caixa((s * 0.725, 2.47, tz), (0.07, 0.16, 0.34), cor=COR["grafite"]))
        P.append(viga((x, 2.47, tz - 0.42), (x, 2.47, tz + 0.40), UP, 0.15, 0.11, ch=0.03, cor=COR["casco"]))
        P.append(caixa((x, 2.622, tz - 0.05), (0.18, 0.006, 0.50), cor=COR["laranja"]))
        tem_mg = s > 0 or tem("metralhadora2")
        g0 = (x, 2.46, tz + 0.40)
        if tem_mg:
            P.append(cilindro(g0, soma(g0, (0, 0, 0.22)), 0.10, n=18, cor=COR["grafite"], tag=3 if s > 0 else None,
                              ancora=soma(g0, (0, 0, 0.55))))
            P.append(cilindro(soma(g0, (0, 0, 0.22)), soma(g0, (0, 0, 0.80)), 0.072, n=6, fase=math.pi / 6, cor=COR["escuro"]))
            P.append(cilindro(soma(g0, (0, 0, 0.66)), soma(g0, (0, 0, 0.71)), 0.084, n=16, cor=COR["grafite"]))
            P.append(cilindro(soma(g0, (0, 0, 0.80)), soma(g0, (0, 0, 0.81)), 0.058, n=16, cor=COR["grafite"]))
            for k in range(6):
                a = 2 * math.pi * k / 6
                q = soma(g0, (0.04 * math.cos(a), 0.04 * math.sin(a), 0.81))
                P.append(cilindro(q, soma(q, (0, 0, 0.004)), 0.013, n=8, cor=COR["furo"]))
        else:
            P.append(cilindro(g0, soma(g0, (0, 0, 0.03)), 0.10, n=18, cor=COR["grafite"]))
            P.append(cilindro(soma(g0, (0, 0, 0.03)), soma(g0, (0, 0, 0.034)), 0.05, n=14, cor=COR["laranja"]))
        if tem("foguetes"):
            c = (x, 2.77, tz - 0.02)
            P.append(viga(soma(c, (0, 0, -0.31)), soma(c, (0, 0, 0.31)), UP, 0.12, 0.15, ch=0.02, cor=COR["grafite"],
                          tag=4 if s > 0 else None, ancora=soma(c, (0, 0.14, 0.0))))
            P.append(caixa((x, 2.77, tz - 0.12), (0.302, 0.05, 0.20), cor=COR["laranja"]))
            for dx in (-0.09, 0.0, 0.09):
                for dy in (-0.055, 0.055):
                    q = (x + dx, 2.77 + dy, tz + 0.29)
                    P.append(cilindro(q, soma(q, (0, 0, 0.006)), 0.038, n=12, cor=COR["furo"]))
    # o teto: o prato do relatório à Terra, o mastro do clima e o sensor do rascunho
    P.append(cilindro((-0.28, 2.97, tz - 0.42), (-0.28, 3.10, tz - 0.42), 0.035, n=10, cor=COR["grafite"]))
    eixo = norm((0.0, 0.75, -0.66))
    cd = (-0.28, 3.12, tz - 0.42)
    P.append(cilindro(cd, soma(cd, vez(eixo, 0.04)), 0.19, 0.20, n=24, cor=COR["casco"], tag=11, ancora=soma(cd, (0, 0.10, 0))))
    P.append(cilindro(soma(cd, vez(eixo, 0.04)), soma(cd, vez(eixo, 0.16)), 0.012, n=8, cor=COR["prata"]))
    P.append(cilindro((0.34, 2.97, tz - 0.50), (0.34, 3.64, tz - 0.50), 0.018, n=10, cor=COR["prata"], tag=12,
                      ancora=(0.34, 3.62, tz - 0.50)))
    P.append(caixa((0.34, 3.02, tz - 0.50), (0.09, 0.08, 0.09), cor=COR["grafite"]))
    P.append(esfera((0.34, 3.67, tz - 0.50), 0.035, n=10, m=5, cor=COR["laranja"], emite=True))
    P.append(caixa((0.24, 3.03, tz + 0.02), (0.18, 0.10, 0.16), cor=COR["casco"]))
    P.append(caixa((0.24, 3.03, tz + 0.105), (0.10, 0.05, 0.01), cor=COR["vidro"]))
    # ---- as armas do corpo
    if tem("morteiro"):
        P.append(caixa((0, 1.70, -1.40), (0.74, 0.50, 0.36), cor=COR["grafite"], tag=6, ancora=(0.0, 2.24, -1.42)))
        P.append(caixa((0, 1.58, -1.585), (0.70, 0.06, 0.01), cor=COR["laranja"]))
        for x in (-0.22, 0.0, 0.22):
            for z in (-1.31, -1.49):
                P.append(cilindro((x, 1.94, z), (x, 2.18, z - 0.06), 0.066, n=14, cor=COR["grafite"]))
                P.append(cilindro((x, 2.18, z - 0.06), (x, 2.185, z - 0.0612), 0.048, n=14, cor=COR["furo"]))
    if tem("minas"):
        P.append(caixa((0, 0.83, -0.78), (0.42, 0.07, 0.16), cor=COR["grafite"]))
        P.append(cilindro((-0.34, 0.70, -0.78), (0.34, 0.70, -0.78), 0.16, n=18, cor=COR["grafite"], tag=8,
                          ancora=(0.0, 0.70, -0.98)))
        for s in (-1, 1):
            P.append(cilindro((s * 0.20, 0.70, -0.78), (s * 0.27, 0.70, -0.78), 0.165, n=18, cor=COR["laranja"]))
    if tem("lanca_chamas"):
        P.append(caixa((0, 0.94, 0.96), (0.26, 0.14, 0.36), cor=COR["grafite"], tag=7, ancora=(0.0, 0.94, 1.48)))
        P.append(cilindro((0, 0.94, 1.14), (0, 0.94, 1.40), 0.045, n=12, cor=COR["escuro"]))
        P.append(cilindro((0, 0.94, 1.36), (0, 0.94, 1.45), 0.062, n=12, cor=COR["escuro"]))
        P.append(esfera((0.045, 0.90, 1.45), 0.022, n=10, m=5, cor=COR["chama"], emite=True))
    if tem("aranha"):
        for s in (-1, 1):
            P.append(caixa((s * 0.20, 0.80, 0.25), (0.05, 0.10, 0.14), cor=COR["prata"]))
        P.append(ps.prisma_y((0, 0, 0.25), 0.28, 6, 0.58, 0.76, fase=math.pi / 6, cor=COR["grafite"], tag=9,
                             ancora=(0.0, 0.62, 0.53)))
        P.append(ps.prisma_y((0, 0, 0.25), 0.285, 6, 0.65, 0.69, fase=math.pi / 6, cor=COR["laranja"]))
        for k in range(6):
            a = math.radians(30 + 60 * k)
            P.append(cilindro((0.24 * math.cos(a), 0.62, 0.25 + 0.24 * math.sin(a)),
                              (0.40 * math.cos(a), 0.47, 0.25 + 0.40 * math.sin(a)), 0.024, n=8, cor=COR["escuro"]))
    # ---- as seis patas: as da frente para a frente, as do meio para o lado, as de trás para trás
    for s in (-1, 1):
        for zq, ang in ((0.85, 35.0), (0.0, 0.0), (-0.85, -35.0)):
            P += pata(s, zq, ang, tag=14 if (s > 0 and zq == 0.0) else None)
    return P


def medidas(pecas):
    pts = [q for p in pecas for q in p.pts]
    x = [q[0] for q in pts]
    y = [q[1] for q in pts]
    z = [q[2] for q in pts]
    return max(x) - min(x), max(z) - min(z), max(y), (min(z), max(z))


def gravar(nome, svg):
    with open(os.path.join(SAIDA, nome + ".svg"), "w") as arq:
        arq.write(svg)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    tam = {}
    S = 92.0  # px por metro, como a proposta anterior
    tudo = sonda(TUDO)
    ps.TAGS_EM.clear()
    ps.DESLOCA.clear()
    ps.TAGS_EM.update({"frente": {1, 7, 9, 13}, "costas": {6, 8, 10}, "direita": {2, 3, 4, 5, 11, 12, 14}})
    ps.DESLOCA.update(DESLOCA_SONDA)
    for v in ps.VISTAS:
        svg, t = ps.desenhar(tudo, v, S)
        gravar("sonda_" + v, svg)
        tam["sonda_" + v] = t
    ps.TAGS_EM.clear()
    pequena = S * 0.62
    comeco = sonda(COMECO)
    for v in ("frente", "costas"):
        svg, t = ps.desenhar(comeco, v, pequena, tags=False)
        gravar("comeco_" + v, svg)
        tam["comeco_" + v] = t
    sem = sonda(TUDO, com_drone=False)
    for v in ("frente", "costas"):
        svg, t = ps.desenhar(sem, v, pequena, tags=False)
        gravar("sem_drone_" + v, svg)
        tam["sem_drone_" + v] = t
    # o drone sozinho, voando, com o pulso
    D = 300.0
    dp = drone((0, 0, 0), doca=False)
    ps.TAGS_EM.update({"frente": {2, 3, 4}, "direita": {1, 3, 4, 5, 6}, "topo": {1, 5}})
    ps.DESLOCA.clear()
    ps.DESLOCA.update(DESLOCA_DRONE)
    for v in ps.VISTAS:
        svg, t = ps.desenhar(dp, v, D, margem=0.16, chao=False)
        gravar("drone_" + v, svg)
        tam["drone_" + v] = t
    larg, comp, alto, zz = medidas(tudo)
    larg0, comp0, alto0, _ = medidas(comeco)
    dl, dc, _, _ = medidas(dp)
    with open(os.path.join(SAIDA, "medidas.txt"), "w") as arq:
        for k, (l, a) in tam.items():
            arq.write("%s %.0f %.0f\n" % (k, l, a))
        arq.write("sonda com tudo: largura %.2f, comprimento %.2f (z %.2f a %.2f), altura %.2f\n" % (larg, comp, zz[0], zz[1], alto))
        arq.write("sonda no começo: largura %.2f, comprimento %.2f, altura %.2f\n" % (larg0, comp0, alto0))
        arq.write("drone: largura %.2f, comprimento %.2f\n" % (dl, dc))
    nomes = ["sonda_frente", "sonda_costas", "sonda_direita", "sonda_esquerda", "sonda_topo", "comeco_frente",
             "comeco_costas", "sem_drone_frente", "sem_drone_costas", "drone_frente", "drone_costas", "drone_direita",
             "drone_esquerda", "drone_topo"]
    imgs = "".join('<div style="display:inline-block;margin:8px;vertical-align:top;background:#262a31">'
                   '<img src="%s.svg"><div style="color:#ccc;font:13px sans-serif">%s</div></div>' % (n, n) for n in nomes)
    html = os.path.join(SAIDA, "previa.html")
    with open(html, "w") as arq:
        arq.write('<html><body style="margin:0;background:#1b1e23;width:2400px">%s</body></html>' % imgs)
    png = os.path.join(SAIDA, "previa.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,1700", "file://" + html],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("RECON02", SAIDA)


DESLOCA_SONDA = {("frente", 7): (26, 4), ("frente", 9): (0, 16), ("frente", 1): (0, -4), ("frente", 13): (0, -16),
                 ("direita", 3): (0, -16), ("direita", 4): (16, -16), ("direita", 5): (0, -16),
                 ("costas", 6): (-38, 14), ("costas", 8): (0, 4), ("costas", 10): (34, -4), ("costas", 13): (0, -14),
                 ("direita", 2): (-34, 28), ("direita", 11): (-20, 0), ("direita", 12): (0, -4), ("direita", 14): (0, 0)}
DESLOCA_DRONE = {("topo", 1): (-60, -40), ("frente", 3): (-14, 0), ("direita", 6): (-10, 0)}

if __name__ == "__main__":
    main()
