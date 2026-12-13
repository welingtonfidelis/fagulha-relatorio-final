#!/usr/bin/env python3
"""A sonda do refino (relatório §300): a folha nova dele, tools/capturas/conceito/sonda_refino.jpg ("A SONDA
(REFINAMENTO DE MODELO)"), feita a partir da sonda do jogo, a RECON-02 (tools/recon02.py), e não da folha anterior.

O que ele pediu: um rascunho mais perto da sonda que já tínhamos. Fica como na RECON-02 o "casco" dos pés (a sapata
de pouso) e a ligação das patas com o corpo (o tambor de pé no flanco, o garfo, o tambor do quadril, os ombros do
meio). Muda:
- o corpo, menos comprido: a casca e a saia do corpo B com 1,9 m no lugar de 2,9 m (nas medidas da RECON-02), e os
  quadris da frente e de trás a 0,61 m do meio (eram 1,30 m), abertos a 45° (eram 35°);
- a parte longa da pata (a canela) em duas, ligadas por um tambor de junta igual aos outros (`T_MEIO`): a de cima
  (`Canela_XX`, no joelho) e a de baixo (`Tarso_XX`, na junta do meio), cada uma com a armadura clara dela; o
  tornozelo ganhou o disco laranja das outras juntas.

O tamanho: pela régua da folha (258 px por metro) a base era a RECON-02 a 0,56 (o 1º rascunho, §300). No 2º (§301)
ele pediu 3 m de altura e as patas um pouco curvas para fora: a base sai a `K` = 0,70 do tamanho da RECON-02 (o
quadril a 1,13 m, o joelho a 1,69 m, 2,9 m de pé a pé) e a canela faz um arco de `CURVA` = 10° na junta do meio. O
drone cérebro da RECON-02 nessa escala tem 36 cm e a doca dele 53 cm.

A folha não mostra a torre: fica a da folha anterior (tools/sonda_fable.py, §298/§299: os berços, o canhão, a
aranha, os dois drones de defesa na nuca), a `KT` = 1,10 do tamanho dela (12 % menor em relação ao corpo), no teto
novo sobre um pescoço como o anel da folha. No 3º rascunho (§302) os drones de defesa foram para os cantos de trás da
torre, a aranha desceu do teto para a nuca e o tambor das minas virou a camada da barriga (`camada`). Os equipamentos do corpo (os morteiros nas costas, o lança-chamas no queixo, o tambor das minas embaixo)
ficam nos lugares da §299, ajustados ao corpo novo.

O pé (relatório §308): a sapata de pouso da RECON-02 deu lugar ao pé estabilizador da folha dele, um tripé
(`pe_tripe`, `PE`); a folha dele: tools/folha_sonda_pe.py.

Rodar: python3 tools/sonda_refino.py  ->  tools/capturas/sonda_refino/previa.png (as vistas) e
tools/capturas/folhas/folha_sonda_refino.png (a folha dele em cima e o modelo embaixo, na mesma escala, e a pata de
perto). Só o modelo: o jogo (o .glb, o andar, a câmera, a colisão, os bots) ainda não usa esta sonda.
"""
import math
import os
import subprocess
import sys

import proposta_sonda as ps
import recon02 as r
import sonda_fable as sf
from proposta_sonda import Peca, caixa, cilindro, cruz, loft, menos, norm, ponto, soma, vez
from recon02 import (COR, UP, Z, anel_ret, bloco, chapa, cola, disco_junta, fendas, friso, painel, parafuso, pistao,
                     sulco, viga)

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "sonda_refino")
FOLHAS = os.path.join(AQUI, "capturas", "folhas")
CONCEITO = os.path.join(AQUI, "capturas", "conceito", "sonda_refino.jpg")

# O tamanho (o 2º rascunho, relatório §301): ele pediu a sonda com 3 m de altura. A régua da folha dava 0,56 da
# RECON-02 de hoje (2,45 m até a ponta da antena, o número que ele viu na folha); agora a base sai a `K` = 0,70 e a
# torre da folha anterior a `KT` = 1,10 do tamanho dela, com 3,0 m até a ponta da antena (o teto da torre a 2,45 m).
# A torre cresceu menos que o corpo (seria 1,25 para acompanhar): ficou 12 % menor em relação a ele.
K = 0.70
KT = 1.10

# ---- o corpo, nas medidas da RECON-02 (antes de `K`): [y, meia largura, z atrás, z na frente, chanfro]
CASCA = ((1.62, 0.53, -0.94, 0.94, 0.18), (2.27, 0.55, -0.97, 0.97, 0.20), (2.57, 0.38, -0.82, 0.72, 0.16))
SAIA = ((1.35, 0.36, -0.64, 0.64, 0.14), (1.64, 0.47, -0.92, 0.92, 0.20))
Y_TETO = 2.57
Z_QUADRIL = 0.61  # os quadris da frente e de trás (eram 1,30 m)
ANG = 45.0  # e o quanto essas patas abrem (eram 35°)
T_MEIO = 0.515  # a junta do meio da canela, do joelho (0) ao tornozelo (1)
L_CANELA = math.sqrt(0.54 ** 2 + 2.02 ** 2)  # o comprimento da canela da RECON-02, as duas partes juntas
L_COXA = math.sqrt(0.40 ** 2 + 0.80 ** 2)  # o comprimento da coxa da RECON-02
# as patas um pouco curvas para fora, como as de uma aranha (o pedido dele, §301; 15° desde a §303): de pé, a junta
# do meio fica na ponta de um arco leve, a parte de baixo fechando `CURVA` graus em relação à de cima (da coxa ao
# pé, a pata vira sempre para o mesmo lado). Com o sinal trocado a parte de baixo abriria para fora, em S.
CURVA = 15.0
# a pose de pé de cada pata: o quanto o tornozelo fica para fora do quadril, na direção da pata (nas medidas da
# RECON-02). O joelho sai da conta (`de_pe`): a coxa e a canela têm o comprimento de sempre. As da frente e de trás,
# a pose da RECON-02; as do meio, mais recolhidas ("encostadas no flanco" como na folha). Na §303 ele pediu os pés
# 10 cm mais para fora do que estavam no 2º rascunho (0,908 e 0,442).
PE_FORA = 0.10  # metros, no tamanho final
POSE = 0.908 + PE_FORA / K
POSE_MEIO = 0.442 + PE_FORA / K


def de_pe(fora, desce):
    """A pata de pé, no plano dela: o tornozelo `fora` do quadril e `desce` abaixo dele. Devolve (o joelho para fora
    do quadril, o joelho acima dele, o quanto a parte de cima da canela abre da vertical, em radianos). A canela em
    arco vale como uma barra reta do joelho ao tornozelo (a corda do arco)."""
    a, b, c = T_MEIO * L_CANELA, (1.0 - T_MEIO) * L_CANELA, math.radians(CURVA)
    corda = math.sqrt(a * a + b * b + 2.0 * a * b * math.cos(c))
    vira = math.atan2(b * math.sin(c), a + b * math.cos(c))  # da corda à parte de cima
    dist = math.hypot(fora, desce)
    if dist >= L_COXA + corda:
        raise ValueError("a pata não alcança o pé: %.3f m" % dist)
    alfa = math.acos((L_COXA ** 2 + dist ** 2 - corda ** 2) / (2.0 * L_COXA * dist))
    rumo = math.atan2(-desce, fora) + alfa  # a coxa, do quadril ao joelho (o joelho para cima e para fora)
    jx, jy = L_COXA * math.cos(rumo), L_COXA * math.sin(rumo)
    return jx, jy, math.atan2(fora - jx, jy + desce) + vira


PESCOCO = 0.16  # o anel da folha, entre o teto e o disco da torre: mais alto, para as armas passarem dos joelhos
DY_TORRE = Y_TETO * K + PESCOCO - 1.676 * KT  # (o disco da torre da folha anterior nasce a 1,676 m)
Z_TORRE = r.TORRE_Z * K
Y_MORTEIRO = 2.0 * K  # o meio da mochila dos morteiros
ANG_MORTEIRO = 45.0  # os tubos deitados para trás (eram 26°): o obus sobe por trás da aranha guardada na nuca


# ---------------------------------------------------------------- a pata


# O pé (relatório §308): "tripe" é o pé estabilizador da folha dele (`pe_tripe`); "sapata" é o de antes, a sapata de
# pouso da RECON-02 com os dois amortecedores (fica para a folha comparar).
PE = "tripe"
PE_CUBO = 0.10  # o meio do cubo do pé, para fora do eixo do tornozelo (nas medidas da RECON-02, como tudo na pata)
PE_TRAS = 130.0  # graus: o quanto os dois dedos de trás abrem do dedo grande


def pe_tripe(P, d, perp, A, chao):
    """O pé estabilizador da folha dele ("PÉ ESTABILIZADOR (CONCEITO DE REVISÃO)", só a sapata): um tripé. O cubo
    redondo no chão, um pouco para fora do tornozelo; dele sai para fora o dedo grande, uma cunha clara em U sobre a
    sola escura, com a escora grafite por cima; para trás, abertos `PE_TRAS` graus, os dois dedos menores, cada um
    com a sola de borracha dele. Do cubo sobe o braço com a janela até o olho, o gomo do meio do tambor do tornozelo.
    As medidas são as da régua da folha (20 cm) nas medidas da RECON-02, e saem a `K` como o resto da pata; só a
    altura do braço encolheu, porque o tornozelo da sonda fica a 28 cm do chão (na folha, a 57 cm × `K` = 40 cm).
    `chao(x, y, z)`: x para fora (o rumo do dedo grande), y para cima, z de lado, a partir do chão embaixo do
    tornozelo `A`."""
    casco, graf, esc = COR["casco"], COR["grafite"], COR["escuro"]
    xh = PE_CUBO

    def hb(rr, y, t, lado=0.0):  # do meio do cubo, `rr` no rumo `t` (e `lado` para o lado dele)
        v = cruz(UP, t)
        return soma(soma(chao(xh, y), vez(t, rr)), vez(v, lado))
    # ---- o cubo: o disco de baixo, o colar, o anel e os parafusos por baixo
    cubo = cilindro(chao(xh, 0.012), chao(xh, 0.15), 0.15, n=16, cor=graf, vies=0.2)
    P.append(cubo)
    P.append(cilindro(chao(xh, 0.15), chao(xh, 0.185), 0.125, 0.108, n=16, cor=graf, vies=0.25))
    cola(P, cilindro(chao(xh, 0.004), chao(xh, 0.012), 0.092, n=16, cor=esc), cubo, (0.0, -1.0, 0.0), False)
    for i in range(6):
        a = math.radians(30 + 60 * i)
        q = soma(chao(xh, 0.012), soma(vez(d, 0.122 * math.cos(a)), vez(perp, 0.122 * math.sin(a))))
        parafuso(P, cubo, q, (0.0, -1.0, 0.0), r=0.012, cor=COR["prata"])
    # ---- o braço: a forquilha no cubo com o pino, o braço com a janela e o olho no tambor do tornozelo
    xp, yp = xh - 0.03, 0.215
    P.append(bloco(chao(xp, 0.175), chao(xp, 0.245), UP, d, 0.05, 0.078, 0.042, 0.078, ch=0.012, cor=graf, vies=0.3))
    pino = cilindro(chao(xp, yp, -0.09), chao(xp, yp, 0.09), 0.032, n=12, cor=esc)
    P.append(pino)
    for k in (-1, 1):
        f = chao(xp, yp, k * 0.09)
        cola(P, cilindro(f, soma(f, vez(perp, k * 0.006)), 0.022, n=10, cor=COR["prata"]), pino, vez(perp, k), False)
    p1 = chao(xp, yp)
    eb = norm(menos(A, p1))
    braco = viga(p1, A, d, 0.052, 0.042, 0.066, 0.042, ch=0.012, cor=graf, vies=0.35)
    P.append(braco)
    meio = soma(p1, vez(menos(A, p1), 0.42))
    for k in (-1, 1):
        cola(P, chapa(soma(meio, vez(perp, k * 0.043)), vez(perp, k), eb, 0.052, 0.075, cor=COR["furo"]), braco,
             vez(perp, k), False)
    P.append(cilindro(soma(A, vez(perp, -0.048)), soma(A, vez(perp, 0.048)), 0.127, n=20, cor=graf, vies=0.45))
    # ---- o dedo grande: a sola escura com as travas, a cunha clara e a escora grafite por cima
    sola = bloco(chao(xh + 0.135, 0.0275), chao(xh + 0.365, 0.0275), d, UP, 0.0175, 0.168, 0.0175, 0.158, ch=0.01, cor=esc)
    P.append(sola)
    bico = bloco(chao(xh + 0.365, 0.0275), chao(xh + 0.452, 0.0275), d, UP, 0.0175, 0.158, 0.0175, 0.118, ch=0.01, cor=esc)
    P.append(bico)
    fendas(P, bico, chao(xh + 0.4525, 0.02), d, UP, k=2, comp=0.024, passo=0.085, larg=0.034)
    for k in (-1, 1):
        fendas(P, sola, chao(xh + 0.25, 0.02, k * 0.1645), vez(perp, k), UP, k=2, comp=0.024, passo=0.11, larg=0.034)
    for i in range(6):  # as travas por baixo, atravessadas
        x = xh + 0.165 + 0.05 * i
        w = 0.135 if i < 4 else 0.135 - 0.02 * (i - 3)
        P.append(bloco(chao(x, 0.006, -w), chao(x, 0.006, w), perp, UP, 0.006, 0.015, cor=graf))
    dedo = bloco(chao(xh + 0.14, 0.1125), chao(xh + 0.365, 0.085), d, UP, 0.0675, 0.158, 0.04, 0.148, ch=0.022, cor=casco,
                 vies=0.3)
    P.append(dedo)
    P.append(bloco(chao(xh + 0.365, 0.085), chao(xh + 0.445, 0.07), d, UP, 0.04, 0.148, 0.025, 0.108, ch=0.016,
                   cor=casco, vies=0.3))
    for k in (-1, 1):
        sulco(P, dedo, casco, chao(xh + 0.16, 0.078, k * 0.1585), chao(xh + 0.35, 0.068, k * 0.1495), vez(perp, k), UP)
    P.append(bloco(chao(xh + 0.06, 0.175), chao(xh + 0.285, 0.13), d, UP, 0.06, 0.055, 0.025, 0.048, ch=0.012, cor=graf,
                   vies=0.5))
    # ---- os dois dedos de trás: o pescoço grafite, a sola com as travas ao comprido e a cunha clara
    for k in (-1, 1):
        a = math.radians(PE_TRAS)
        t = soma(vez(d, math.cos(a)), vez(perp, k * math.sin(a)))
        P.append(bloco(hb(0.10, 0.09, t), hb(0.20, 0.085, t), t, UP, 0.045, 0.042, 0.035, 0.042, ch=0.01, cor=graf))
        pad = bloco(hb(0.165, 0.026, t), hb(0.355, 0.026, t), t, UP, 0.016, 0.075, 0.016, 0.060, ch=0.01, cor=esc)
        P.append(pad)
        fendas(P, pad, hb(0.3555, 0.02, t), t, UP, k=2, comp=0.022, passo=0.055, larg=0.024)
        for i in (-1, 0, 1):
            P.append(bloco(hb(0.185, 0.005, t, i * 0.036), hb(0.335, 0.005, t, i * 0.03), t, UP, 0.005, 0.011, cor=graf))
        P.append(bloco(hb(0.17, 0.0985, t), hb(0.347, 0.061, t), t, UP, 0.0565, 0.066, 0.019, 0.052, ch=0.018, cor=casco,
                       vies=0.3))


def pata(s, zq, ang, pose=POSE):
    """Uma pata: a da RECON-02 (`r.pata`) com a canela em duas. Do corpo ao joelho e do tornozelo ao chão, igual: o
    tambor de pé no flanco, o garfo, o tambor do quadril, a coxa clara com a faixa laranja, o joelho grande; e a
    sapata de pouso presa pela dobradiça e pelos dois amortecedores. Do joelho ao tornozelo, duas partes: a de cima
    (a armadura grossa, com o painel em relevo e a placa laranja) acaba numa língua grafite com o olho da junta do
    meio; a de baixo começa nos dois barris dessa junta (com os discos laranja, como o joelho), desce pela armadura
    recuada e pela biqueira com a fenda e a faixa laranja até o tambor do tornozelo. Por trás, o osso grafite também
    em dois, com um pistão da coxa à parte de cima e outro de uma parte à outra."""
    P = []
    casco = COR["casco"]
    graf = COR["grafite"]
    d = norm((s * math.cos(math.radians(ang)), 0.0, math.sin(math.radians(ang))))
    perp = norm(cruz(d, UP))
    B = (s * (0.50 + (r.MEIO_FORA if abs(zq) < 0.3 else 0.0)), r.Y_QUADRIL, zq)
    H = soma(B, vez(d, 0.44))
    # a canela em arco: a parte de cima abre `th1` da vertical e a de baixo `CURVA` graus a menos
    jx, jy, th1 = de_pe(pose, H[1] - 0.40)
    K_ = soma(soma(H, vez(d, jx)), (0, jy, 0))
    th2 = th1 - math.radians(CURVA)
    eA = soma(vez(d, math.sin(th1)), (0.0, -math.cos(th1), 0.0))
    eB = soma(vez(d, math.sin(th2)), (0.0, -math.cos(th2), 0.0))
    M = soma(K_, vez(eA, T_MEIO * L_CANELA))
    A = soma(M, vez(eB, (1.0 - T_MEIO) * L_CANELA))
    ida = ("F" if zq > 0.3 else "T" if zq < -0.3 else "M") + ("D" if s > 0 else "E")
    ant = ps.no("Quadril_" + ida, "Casco", B)
    r.tambor_quadril(P, B, H, d, perp)
    # ---- o quadril e a coxa: os da RECON-02
    quadril = cilindro(soma(H, vez(perp, -0.15)), soma(H, vez(perp, 0.15)), 0.15, n=20, cor=graf, vies=0.5)
    P.append(quadril)
    for k in (-1, 1):
        disco_junta(P, soma(H, vez(perp, k * 0.15)), vez(perp, k), 0.10, host=quadril)
    ps.no("Coxa_" + ida, "Quadril_" + ida, H)
    e1 = norm(menos(K_, H))
    L1 = math.sqrt(ponto(menos(K_, H), menos(K_, H)))
    u1 = norm(menos(d, vez(e1, ponto(d, e1))))

    def na_coxa(t, fora=0.0, lado=0.0):
        return soma(soma(soma(H, vez(e1, L1 * t)), vez(u1, fora)), vez(perp, lado))
    coxa = viga(na_coxa(0.06), na_coxa(0.94), d, 0.14, 0.15, 0.13, 0.15, ch=0.035, cor=casco, vies=0.3)
    P.append(coxa)
    cola(P, viga(na_coxa(0.40), na_coxa(0.56), d, 0.146, 0.157, ch=0.035, cor=COR["laranja"]), coxa, None)
    painel(P, coxa, casco, na_coxa(0.75, 0.136), u1, e1, 0.19, 0.24, nivel=1)
    painel(P, coxa, casco, na_coxa(0.20, 0.140), u1, e1, 0.19, 0.12, nivel=-1)
    for k in (-1, 1):
        lado = vez(perp, k)
        painel(P, coxa, casco, na_coxa(0.74, 0.0, k * 0.151), lado, e1, 0.17, 0.26, nivel=-1)
        sulco(P, coxa, casco, na_coxa(0.08, 0.09, k * 0.151), na_coxa(0.36, 0.09, k * 0.151), lado, vez(u1, -1))
        for t in (0.16, 0.30):
            parafuso(P, coxa, na_coxa(t, -0.08, k * 0.151), lado)
    a0 = soma(soma(H, vez(u1, -0.17)), vez(e1, 0.10))
    a1 = soma(soma(K_, vez(u1, -0.19)), vez(e1, -0.22))
    P.append(cilindro(a0, a1, 0.04, n=12, cor=graf))
    P.append(cilindro(soma(a0, vez(menos(a1, a0), 0.55)), a1, 0.022, n=10, cor=COR["prata"]))
    # ---- a canela, em duas
    # (cada parte no eixo dela: `t` conta o caminho do joelho, 0, ao tornozelo, 1, passando pela junta do meio)
    L2 = L_CANELA
    uA = norm(menos(d, vez(eA, ponto(d, eA))))
    uB = norm(menos(d, vez(eB, ponto(d, eB))))

    def quadro_de(t):
        return (K_, eA, uA, 0.0) if t <= T_MEIO + 1e-9 else (M, eB, uB, T_MEIO)

    def em(t, fora=0.0, lado=0.0, de=None):
        o, e, uu, t0 = quadro_de(t if de is None else de)
        return soma(soma(soma(o, vez(e, L2 * (t - t0))), vez(uu, fora)), vez(perp, lado))

    def bl(t0, o0, a0, b0, t1, o1, a1, b1, ch, cor, **kw):
        tm = (t0 + t1) / 2
        _, e, uu, _ = quadro_de(tm)
        return bloco(em(t0, o0, de=tm), em(t1, o1, de=tm), e, uu, a0, b0, a1, b1, ch=ch, cor=cor, **kw)
    e2, u, cima = eA, uA, vez(eA, -1.0)
    # ---- a parte de cima (no joelho): o osso, o pistão da coxa, a armadura grossa, o joelho e a língua da junta
    ps.no("Canela_" + ida, "Coxa_" + ida, K_)
    osso = bl(0.04, -0.215, 0.075, 0.12, T_MEIO - 0.035, -0.205, 0.072, 0.115, 0.025, graf, vies=0.2)
    P.append(osso)
    for t in (0.16, 0.30):
        for k in (-1, 1):
            cola(P, chapa(em(t, -0.21, k * 0.121), vez(perp, k), cima, 0.13, 0.035, cor=COR["escuro"]), osso, vez(perp, k), False)
    pistao(P, ida, 0, soma(soma(H, vez(d, 0.10)), (0, -0.14, 0)), "Coxa_" + ida, em(0.36, -0.27), "Canela_" + ida,
           perp, 0.80, 0.046, 0.036, 0.026)
    P.append(cilindro(em(0.06, -0.29, 0.10), em(0.45, -0.28, 0.10), 0.016, n=8, cor=COR["escuro"]))
    canela = bl(0.02, 0.03, 0.20, 0.17, 0.43, 0.03, 0.213, 0.18, 0.05, casco, vies=0.6)
    P.append(canela)
    rel = painel(P, canela, casco, em(0.235, 0.25), u, cima, 0.25, 0.30, nivel=1)
    pl = cola(P, chapa(em(0.17, 0.256), u, cima, 0.12, 0.09, esp=0.008, cor=COR["laranja"]), rel, u)
    for tt in (0.148, 0.192):
        for k in (-1, 1):
            parafuso(P, pl, soma(em(tt, 0.261), vez(perp, k * 0.045)), u, r=0.010)
    for tt, k in ((0.05, -1), (0.05, 1), (0.40, -1), (0.40, 1)):
        parafuso(P, canela, soma(em(tt, 0.236 + 0.03 * tt), vez(perp, k * 0.14)), u, r=0.012, cor=COR["prata"])
    for k in (-1, 1):
        lado = vez(perp, k)
        painel(P, canela, casco, em(0.25, 0.02, k * 0.177), lado, cima, 0.24, 0.28, nivel=-1)
        sulco(P, canela, casco, em(0.06, 0.17, k * 0.175), em(0.40, 0.17, k * 0.179), lado, vez(u, -1))
        pl = cola(P, chapa(em(0.26, 0.02, k * 0.179), lado, cima, 0.11, 0.10, esp=0.008, cor=COR["laranja"]), canela, lado)
        for tt in (0.238, 0.282):
            parafuso(P, pl, soma(em(tt, 0.02, k * 0.184), vez(u, 0.04)), lado, r=0.010)
    joelho = cola(P, cilindro(soma(K_, vez(perp, -0.19)), soma(K_, vez(perp, 0.19)), 0.18, n=22, cor=graf), canela, None)
    for k in (-1, 1):
        disco_junta(P, soma(K_, vez(perp, k * 0.19)), vez(perp, k), 0.125, host=joelho)
    # a língua grafite, do pé da armadura até a junta do meio, e o olho dela (o miolo do tambor)
    P.append(bl(0.39, 0.0, 0.17, 0.068, T_MEIO, 0.0, 0.12, 0.068, 0.03, graf, vies=0.45))
    olho = cilindro(soma(M, vez(perp, -0.072)), soma(M, vez(perp, 0.072)), 0.178, n=22, cor=graf, vies=0.5)
    P.append(olho)
    for k in (-1, 1):
        P.append(cilindro(soma(M, vez(perp, k * 0.072)), soma(M, vez(perp, k * 0.08)), 0.15, n=22, cor=COR["escuro"]))
    # ---- a parte de baixo (na junta do meio): os dois barris com os discos laranja, o osso, a armadura recuada, a
    # biqueira e o tornozelo
    ps.no("Tarso_" + ida, "Canela_" + ida, M)
    e2, u, cima = eB, uB, vez(eB, -1.0)
    for k in (-1, 1):
        barril = cilindro(soma(M, vez(perp, k * 0.08)), soma(M, vez(perp, k * 0.19)), 0.168, n=22, cor=graf, vies=0.5)
        P.append(barril)
        disco_junta(P, soma(M, vez(perp, k * 0.19)), vez(perp, k), 0.118, host=barril)
        P.append(bloco(em(T_MEIO + 0.01, 0.0, k * 0.135), em(0.63, 0.0, k * 0.135), e2, u, 0.12, 0.05, 0.16, 0.04,
                       ch=0.02, cor=graf, vies=0.45))
    osso2 = bl(T_MEIO + 0.04, -0.205, 0.072, 0.115, 0.93, -0.19, 0.07, 0.11, 0.025, graf, vies=0.2)
    P.append(osso2)
    for t in (0.66, 0.78):
        for k in (-1, 1):
            cola(P, chapa(em(t, -0.20, k * 0.116), vez(perp, k), cima, 0.13, 0.035, cor=COR["escuro"]), osso2, vez(perp, k), False)
    P.append(cilindro(em(0.58, -0.28, 0.10), em(0.88, -0.27, 0.10), 0.016, n=8, cor=COR["escuro"]))
    # (o pistão de uma parte à outra, por trás do osso: dobrando a junta do meio, ele encolhe)
    q0, q1 = em(0.27, -0.345), em(0.745, -0.325)
    pistao(P, ida, 3, q0, "Canela_" + ida, q1, "Tarso_" + ida, perp, 0.60, 0.036, 0.028, 0.02)
    for q, nome, t, o in ((q0, "Canela_", 0.27, -0.30), (q1, "Tarso_", 0.745, -0.28)):
        ps.no(nome + ida)
        P.append(bl(t - 0.02, o, 0.05, 0.03, t + 0.02, o, 0.05, 0.03, 0.008, graf))
        P.append(cilindro(soma(q, vez(perp, -0.045)), soma(q, vez(perp, 0.045)), 0.026, n=10, cor=COR["laranja"]))
    ps.no("Tarso_" + ida)
    bota = bl(0.60, 0.005, 0.195, 0.172, 0.87, 0.0, 0.20, 0.172, 0.045, casco, vies=0.6)
    P.append(bota)
    sulco(P, bota, casco, em(0.62, 0.202, -0.06), em(0.78, 0.202, -0.06), u, perp)
    pl = cola(P, chapa(em(0.69, 0.206, 0.06), u, cima, 0.08, 0.10, esp=0.008, cor=COR["laranja"]), bota, u)
    for tt in (0.668, 0.712):
        parafuso(P, pl, em(tt, 0.211, 0.06), u, r=0.010)
    for k in (-1, 1):
        lado = vez(perp, k)
        reb = painel(P, bota, casco, em(0.74, 0.0, k * 0.174), lado, cima, 0.24, 0.24, nivel=-1)
        fendas(P, reb, em(0.75, 0.0, k * 0.177), lado, vez(u, 1), k=3, comp=0.16, passo=0.045, larg=0.016)
        for tt in (0.625, 0.845):
            parafuso(P, bota, em(tt, -0.15, k * 0.174), lado, r=0.012)
        for tt in (0.625,):
            parafuso(P, bota, em(tt, 0.203, k * 0.13), u, r=0.012, cor=COR["prata"])
    biq = bloco(em(0.79, 0.15), em(0.985, 0.215), e2, u, 0.065, 0.155, 0.065, 0.155, ch=0.025, cor=casco, vies=0.62)
    P.append(biq)
    cola(P, chapa(em(0.935, 0.281), u, cima, 0.31, 0.035, esp=0.006, cor=COR["laranja"]), biq, u)
    sulco(P, biq, casco, em(0.82, 0.217, -0.155), em(0.82, 0.217, 0.155), u, vez(cima, -1))
    cola(P, viga(em(0.835, 0.232), em(0.90, 0.2535), u, 0.004, 0.017, cor=COR["furo"]), biq, u, False)  # a fenda da folha
    tz = em(1.0, 0.0)
    F = (A[0], 0.0, A[2])
    yh = 0.17

    def chao(x, y=0.0, z=0.0):
        return soma(soma(soma(F, vez(d, x)), (0, y, 0)), vez(perp, z))
    if PE == "tripe":
        # ---- o pé estabilizador da folha dele (`pe_tripe`): o tambor do tornozelo em dois gomos, com o anel laranja
        # e a tampa escura em cada ponta; o gomo do meio é o olho do braço do pé
        for k in (-1, 1):
            gomo = cilindro(soma(tz, vez(perp, k * 0.052)), soma(tz, vez(perp, k * 0.175)), 0.115, n=20, cor=graf, vies=0.4)
            P.append(gomo)
            f = soma(tz, vez(perp, k * 0.175))
            aro = cola(P, cilindro(f, soma(f, vez(perp, k * 0.012)), 0.098, n=20, cor=COR["laranja"]), gomo, vez(perp, k))
            f = soma(f, vez(perp, k * 0.012))
            cola(P, cilindro(f, soma(f, vez(perp, k * 0.012)), 0.080, n=20, cor=graf), aro, vez(perp, k), False)
        ps.no("Pe_" + ida, "Tarso_" + ida, A)
        pe_tripe(P, d, perp, A, chao)
        ps.volta(ant)
        return P
    tornozelo = cilindro(soma(tz, vez(perp, -0.175)), soma(tz, vez(perp, 0.175)), 0.115, n=20, cor=graf, vies=0.4)
    P.append(tornozelo)
    for k in (-1, 1):
        disco_junta(P, soma(tz, vez(perp, k * 0.175)), vez(perp, k), 0.085, host=tornozelo)
    # ---- o pé de antes (`PE` = "sapata"): a sapata de pouso da RECON-02
    ps.no("Pe_" + ida, "Tarso_" + ida, A)
    P.append(viga(tz, chao(0.0, yh + 0.02), d, 0.06, 0.085, ch=0.02, cor=graf, vies=0.3))
    sola = bloco(chao(-0.20, 0.04), chao(0.20, 0.04), d, UP, 0.035, 0.23, ch=0.015, cor=COR["escuro"])
    P.append(sola)
    for k in (-1, 1):
        ponta = bloco(chao(k * 0.20, 0.04), chao(k * 0.37, 0.095), vez(d, k), UP, 0.035, 0.23, 0.026, 0.20, ch=0.012,
                      cor=COR["escuro"])
        P.append(ponta)
        cola(P, bloco(chao(k * 0.355, 0.090), chao(k * 0.385, 0.100), vez(d, k), UP, 0.027, 0.20, ch=0.01,
                      cor=COR["laranja"]), ponta, None)
    topo = bloco(chao(-0.15, 0.105), chao(0.15, 0.105), d, UP, 0.032, 0.18, ch=0.014, cor=graf)
    P.append(topo)
    for k in (-1, 1):
        P.append(bloco(chao(k * 0.15, 0.105), chao(k * 0.29, 0.145), vez(d, k), UP, 0.032, 0.18, 0.024, 0.16, ch=0.012,
                       cor=graf))
        lado = vez(perp, k)
        fendas(P, sola, chao(0.0, 0.04, k * 0.231), lado, UP, k=7, comp=0.03, passo=0.055, larg=0.022)
        sulco(P, topo, graf, chao(-0.14, 0.105, k * 0.181), chao(0.14, 0.105, k * 0.181), lado, UP)
        for x in (-0.11, 0.11):
            parafuso(P, topo, chao(x, 0.09, k * 0.181), lado, r=0.011, cor=COR["prata"])
    dob = bloco(chao(0.0, 0.13), chao(0.0, yh + 0.03), UP, d, 0.09, 0.075, 0.07, 0.065, ch=0.02, cor=graf)
    P.append(dob)
    pino = cilindro(chao(0.0, yh, -0.10), chao(0.0, yh, 0.10), 0.042, n=14, cor=COR["escuro"])
    P.append(pino)
    for k in (-1, 1):
        f = chao(0.0, yh, k * 0.10)
        cola(P, cilindro(f, soma(f, vez(perp, k * 0.01)), 0.046, n=14, cor=COR["laranja"]), pino, vez(perp, k), False)
    for i, (q0, q1) in enumerate(((em(0.84, 0.25), chao(0.28, 0.16)), (em(0.86, -0.22), chao(-0.28, 0.16)))):
        pistao(P, ida, i + 1, q0, "Tarso_" + ida, q1, "Pe_" + ida, perp, 0.60, 0.032, 0.024, 0.017, colar=True)
        for q, nome in ((q0, "Tarso_"), (q1, "Pe_")):
            ps.no(nome + ida)
            P.append(cilindro(soma(q, vez(perp, -0.035)), soma(q, vez(perp, 0.035)), 0.026, n=10, cor=COR["laranja"]))
    ps.volta(ant)
    return P


# ---------------------------------------------------------------- o corpo


def corpo(P, tem, em_casa, mente):
    """O corpo B da RECON-02 (a casca clara de quinas chanfradas sobre a saia grafite, os ombros do meio, a frente
    com a doca octogonal, os dois faróis e a testa, as costas com as grades, o bloco das fendas e a caixa de
    serviço), menos comprido: os tambores da frente e de trás encostam nos ombros do meio."""
    casca = Peca(loft([anel_ret(*a) for a in CASCA]), COR["casco"])
    P.append(casca)
    P.append(Peca(loft([anel_ret(*a) for a in SAIA]), COR["grafite"]))
    w = lambda y: r._interp(CASCA, y, 1)  # noqa: E731
    zf = lambda y: r._interp(CASCA, y, 3)  # noqa: E731
    zb = lambda y: r._interp(CASCA, y, 2)  # noqa: E731
    saia_w = lambda y: r._interp(SAIA, y, 1)  # noqa: E731
    for s in (-1, 1):
        lado = (s, 0, 0)
        friso(P, casca, (s * (w(2.20) + 0.002), 2.20, -0.92), (s * (w(2.20) + 0.002), 2.20, 0.92), lado, larg=0.024,
              cor=COR["laranja"])
        for z in (-0.90, 0.90):
            for y in (1.70, 2.12):
                parafuso(P, casca, (s * (w(y) + 0.002), y, z), lado)
        # por cima dos tambores: atrás, a chapa aparafusada; na frente, a tampa de moldura laranja (a folha, de lado)
        r.placa(P, casca, (s * (w(2.05) + 0.002), 2.05, -0.66), lado, UP, 0.34, 0.19, cantos=False)
        tampa = cola(P, chapa((s * (w(2.05) + 0.002), 2.05, 0.66), lado, UP, 0.32, 0.16, esp=0.012, cor=COR["laranja"]),
                     casca, lado)
        cola(P, chapa((s * (w(2.05) + 0.014), 2.05, 0.66), lado, UP, 0.27, 0.11, esp=0.006, cor=casco_cor()), tampa,
             lado)
        for z in (0.57, 0.75):
            parafuso(P, tampa, (s * (w(2.05) + 0.02), 2.05, z), lado, r=0.011)
        r.ombro_b(P, s, casca)
        # o conduíte blindado rente à saia, debaixo do ombro
        y = 1.40
        x = s * (saia_w(y) + 0.036)
        P.append(cilindro((x, y, -0.36), (x, y, 0.36), 0.035, n=12, cor=COR["grafite"]))
        for z in (-0.22, 0.22):
            P.append(caixa((x, y, z), (0.09, 0.09, 0.04), cor=COR["escuro"]))
        # as alças nas quinas chanfradas do teto
        nq = norm((s * 1.0, 1.0, 0.0))
        for z in (-0.62, 0.52):
            r.alca(P, (s * (w(2.44) - 0.02), 2.44, z - 0.08), (s * (w(2.44) - 0.02), 2.44, z + 0.08), nq, alto=0.045)
    # o teto: as placas da frente e de trás e o toco de antena da folha, atrás
    r.placa(P, casca, (0, Y_TETO + 0.002, 0.52), UP, Z, 0.50, 0.26)
    r.placa(P, casca, (0, Y_TETO + 0.002, -0.66), UP, Z, 0.50, 0.20)
    pe = (0.24, 2.46, zb(2.46) + 0.02)
    P.append(cilindro(pe, soma(pe, (0, 0.05, -0.03)), 0.03, n=10, cor=COR["grafite"]))
    P.append(cilindro(soma(pe, (0, 0.05, -0.03)), soma(pe, (0, 0.17, -0.10)), 0.014, n=8, cor=COR["escuro"]))
    r.frente_imagem(P, em_casa, mente, zf, r_oct=0.38, x_farol=0.24, w_testa=0.40, yt=2.42)
    r.costas_imagem(P, casca, tem, zb(1.8), zb)
    r.ZB_COSTAS = zb


def casco_cor():
    return COR["casco"]


def escalar(P, k):
    """As peças, as juntas e as marcas feitas até aqui, `k` vezes o tamanho (em volta do chão, no meio)."""
    sf.encolher(P, k)
    for info in ps.NOS.values():
        info["pivo"] = vez(info["pivo"], k)
        if info["mira"] is not None:
            info["mira"] = vez(info["mira"], k)
    for m in ps.MARCAS.values():
        m["em"] = vez(m["em"], k)


# ---------------------------------------------------------------- a torre e os equipamentos (em metros de verdade)


def levar(P, faz, dv, k=None):
    """Monta uma parte da folha anterior (`faz`, que põe as peças em P), `k` vezes o tamanho (`KT`), e a leva de
    `dv` para o lugar novo."""
    k = KT if k is None else k
    i0, nos0, marcas0 = len(P), set(ps.NOS), set(ps.MARCAS)
    faz()
    sf.encolher(P[i0:], k)
    for n in set(ps.NOS) - nos0:
        info = ps.NOS[n]
        info["pivo"] = vez(info["pivo"], k)
        if info["mira"] is not None:
            info["mira"] = vez(info["mira"], k)
    for m in set(ps.MARCAS) - marcas0:
        ps.MARCAS[m]["em"] = vez(ps.MARCAS[m]["em"], k)
    r.subir(P, i0, nos0, marcas0, dv)


APOIO_LADO = 0.07  # o quanto cada drone de defesa vai do meio do canto de trás da torre para o lado do berço
Y_ARANHA = 1.905  # o meio da aranha guardada na nuca (nas medidas da folha anterior): o corpo dela cobre a parede


def apoio_lado(P, s):
    """Um drone de defesa guardado num canto de trás da torre (o pedido dele, §302: "mais pro lado em direção a base
    das metralhadoras"): o drone padrão B de pé, a 45°, a barriga com a arma para o chanfro do canto, logo atrás do
    berço desse lado, em dois braços do encaixe. Gira com a torre. (Nas medidas da folha anterior.)"""
    import destacavel as dv
    p, n, tg = sf.T.canto(s, -1, sf.Y_APOIO, 0.0, APOIO_LADO)
    c = soma(p, vez(n, 0.185))  # o meio do drone: onde o drone do jogo pousa e decola
    ps.no("Torre")
    P.append(chapa(soma(p, vez(n, 0.002)), n, UP, 0.118, 0.15, esp=0.008, cor=COR["grafite"]))
    for k in (-1, 1):
        P.append(chapa(soma(soma(p, vez(tg, k * 0.046)), vez(n, 0.004)), n, UP, 0.036, 0.05, esp=0.012,
                       cor=COR["laranja"]))
    ant = ps.no("Apoio_" + ("D" if s > 0 else "E"), "Torre", c)
    for k in (-1, 1):
        q = soma(p, vez(tg, k * 0.046))
        P.append(viga(q, soma(q, vez(n, 0.135)), UP, 0.02, 0.012, cor=COR["grafite"]))
        P.append(viga(soma(q, vez(n, 0.11)), soma(q, vez(n, 0.16)), UP, 0.03, 0.014, cor=COR["laranja"]))
    F = dv.Ref(c, sf.K_APOIO, ey=n, ez=UP)
    e0 = dv.drone_b(P, F, voa=False)
    dv.arma(P, F, e0)
    ps.volta(ant)


def aranha_nuca(P):
    """A aranha de guarda guardada na nuca da torre (o pedido dele, §302: "desce da cabeça e fica atrás da torre"),
    no lugar que os drones deixaram: de pé, a cabeça para cima, a barriga para a parede e os pés nos dois trilhos
    laranja, presa por um braço. Gira com a torre e sai e volta para essa vaga. (Nas medidas da folha anterior.)"""
    import destacavel as dv
    p, n = sf.T.costas(Y_ARANHA, 0.0)
    c = soma(p, vez(n, 0.175))  # o meio do corpo: onde a aranha do jogo desce e sobe
    ps.no("Torre")
    P.append(chapa(soma(p, vez(n, 0.002)), n, UP, 0.34, 0.20, esp=0.008, cor=COR["grafite"]))
    for sx in (-1, 1):
        # os trilhos em que os três pés de cada lado encostam
        P.append(chapa(soma(p, (sx * 0.112, 0.0, 0.0)), n, UP, 0.04, 0.44, esp=0.03, cor=COR["laranja"]))
    ant = ps.no("Aranha", "Torre", c)
    P.append(viga(p, soma(p, vez(n, 0.105)), UP, 0.03, 0.035, cor=COR["grafite"]))
    P.append(viga(soma(p, vez(n, 0.095)), soma(p, vez(n, 0.112)), UP, 0.05, 0.06, cor=COR["laranja"]))
    F = dv.Ref(c, sf.K_ARANHA, ey=n, ez=UP)
    dv.aranha_a(P, F, pose="guarda")
    ps.volta(ant)


def torre(P, tem, em_casa):
    """A torre da folha anterior (§298/§299) no teto novo: o pescoço escuro (o anel da folha) e, em cima dele, o
    disco e a caixa da torre com os berços e o canhão; os dois drones de defesa nos cantos de trás, um atrás de cada
    berço, e a aranha de guarda na nuca, entre eles (§302)."""
    yt = Y_TETO * K
    ps.no("Casco")
    P.append(cilindro((0, yt, Z_TORRE), (0, yt + 0.035, Z_TORRE), 0.42 * K, n=28, cor=COR["grafite"]))
    P.append(cilindro((0, yt + 0.035, Z_TORRE), (0, yt + PESCOCO - 0.03, Z_TORRE), 0.36 * K, n=28, cor=COR["escuro"]))
    P.append(cilindro((0, yt + PESCOCO - 0.03, Z_TORRE), (0, yt + PESCOCO, Z_TORRE), 0.39 * K, n=28, cor=COR["grafite"]))

    def faz():
        sf.torre(P, tem, em_casa, encaixes_nuca=False)
        if tem("aranha"):
            aranha_nuca(P)
        if tem("apoio"):
            for s in (-1, 1):
                apoio_lado(P, s)
    levar(P, faz, (0.0, DY_TORRE, Z_TORRE))
    ps.no("Casco")


CAMADA = 0.14  # a espessura da camada da barriga
TIRO = []  # as bocas dos morteiros e o rumo dos tubos da última sonda montada (para medir a folga do obus)


def camada(P, tem):
    """A camada da barriga (o pedido dele, §302: "o tanque de combustível da arma de fogo pode virar uma camada extra
    na barriga da sonda ao invés desse cilindro"). O cilindro era o tambor das minas; no lugar dele, um bloco
    blindado chato colado debaixo da saia, em dois módulos que se encostam: atrás o paiol das minas (a junta
    `Tambor`, o nome que o jogo já usa), com a escotilha embaixo por onde a mina cai; na frente o tanque do
    lança-chamas (`Tanque`), com o bocal de encher e o nível de cada lado e as duas mangueiras até o bico, que segue
    no queixo. Cada módulo vem com a arma dele. (Em metros, já no tamanho final.)"""
    y1 = SAIA[0][0] * K
    y0 = y1 - CAMADA
    w = SAIA[0][1] * K - 0.006
    zb, zf = SAIA[0][2] * K + 0.015, 0.315
    partes = []
    if tem("minas"):
        partes.append(("Tambor", zb, -0.004))
    if tem("lanca_chamas"):
        partes.append(("Tanque", 0.004, zf))
    for nome, z0, z1 in partes:
        zc = (z0 + z1) / 2
        ps.no(nome, "Casco", (0.0, (y0 + y1) / 2, zc))
        P.append(Peca(loft([anel_ret(y1 - 0.03, w - 0.03, z0 + 0.025, z1 - 0.025, 0.05),
                            anel_ret(y1, w - 0.03, z0 + 0.025, z1 - 0.025, 0.05)]), COR["grafite"]))
        bloco_ = Peca(loft([anel_ret(y0, w - 0.035, z0 + 0.012, z1 - 0.012, 0.045),
                            anel_ret(y0 + 0.04, w, z0, z1, 0.06), anel_ret(y1 - 0.025, w, z0, z1, 0.06)]), COR["casco"])
        P.append(bloco_)
        for s in (-1, 1):
            lado = (s, 0, 0)
            x = s * (w + 0.002)
            friso(P, bloco_, (x, y0 + 0.052, z0 + 0.07), (x, y0 + 0.052, z1 - 0.07), lado, larg=0.014, cor=COR["laranja"])
            for z in (z0 + 0.08, z1 - 0.08):
                parafuso(P, bloco_, (x, y1 - 0.045, z), lado, r=0.009)
            if nome == "Tambor":
                # as três marcas de perigo
                r.fendas(P, bloco_, (x, y0 + 0.088, zc), lado, Z, k=3, comp=0.034, passo=0.05, larg=0.022, cor=COR["laranja"])
            else:
                # o bocal de encher e o nível do combustível
                zt = zc + 0.06
                P.append(cilindro((s * w, y0 + 0.09, zt), (s * (w + 0.014), y0 + 0.09, zt), 0.034, n=14, cor=COR["grafite"]))
                P.append(cilindro((s * (w + 0.014), y0 + 0.09, zt), (s * (w + 0.019), y0 + 0.09, zt), 0.024, n=14,
                                  cor=COR["laranja"]))
                P.append(cilindro((s * (w + 0.019), y0 + 0.09, zt), (s * (w + 0.026), y0 + 0.09, zt), 0.011, n=8,
                                  cor=COR["prata"]))
                P.append(chapa((x, y0 + 0.09, zc - 0.07), lado, UP, 0.085, 0.04, esp=0.005, cor=COR["grafite"]))
                P.append(chapa((x + s * 0.004, y0 + 0.09, zc - 0.07), lado, UP, 0.065, 0.02, esp=0.004, cor=COR["chama"],
                               emite=True))
        baixo = (0.0, -1.0, 0.0)
        if nome == "Tambor":
            # a escotilha das minas, embaixo: a moldura laranja, as duas folhas escuras e as faixas de trás
            # (30 cm por 30 cm de vão, para a mina de 28 cm do jogo passar, relatório §304; no rascunho eram 24 por 20)
            P.append(chapa((0.0, y0 - 0.001, zc), baixo, Z, 0.36, 0.34, esp=0.008, cor=COR["laranja"]))
            for k in (-1, 1):
                P.append(chapa((k * 0.077, y0 - 0.008, zc), baixo, Z, 0.146, 0.30, esp=0.004, cor=COR["furo"]))
            ps.marca("Minas_Saida", "Tambor", (0.0, y0 - 0.012, zc))
            fundo = chapa((0.0, y0 + 0.085, z0 - 0.002), (0, 0, -1), UP, 0.30, 0.06, esp=0.006, cor=COR["grafite"])
            P.append(fundo)
            r.fendas(P, fundo, (0.0, y0 + 0.085, z0 - 0.008), (0, 0, -1), (1, 0, 0), k=5, comp=0.036, passo=0.05, larg=0.02,
                     cor=COR["laranja"])
        else:
            # as mangueiras da frente do tanque até o bico
            for k in (-1, 1):
                a, b = (k * 0.05, y0 + 0.065, z1 - 0.012), (k * 0.05, y0 + 0.03, z1 + 0.03)
                P.append(cilindro(a, b, 0.017, n=8, cor=COR["escuro"]))
                P.append(cilindro(a, soma(a, vez(menos(b, a), 0.35)), 0.022, n=8, cor=COR["laranja"]))
    ps.no("Casco")


def morteiros(P):
    """Os seis tubos numa mochila nas costas do casco (a da §299, no tamanho `KT`), com os tubos mais deitados: o
    obus tem de subir por trás dos drones de defesa da nuca. Devolve as bocas e o rumo dos tubos."""
    bocas = []
    a = math.radians(ANG_MORTEIRO)
    sobe = (0.0, 0.207 * math.cos(a), -0.207 * math.sin(a))

    def faz():
        # (nas medidas da folha anterior; `levar` multiplica por `KT`)
        y = Y_MORTEIRO / KT
        zb = r._interp(CASCA, Y_MORTEIRO / K, 2) * K / KT
        ps.no("Morteiros", "Casco", (0.0, y, zb - 0.10))
        mochila = caixa((0, y, zb - 0.095), (0.36, 0.22, 0.20), cor=COR["grafite"])
        P.append(mochila)
        cola(P, caixa((0, y - 0.06, zb - 0.196), (0.33, 0.035, 0.004), cor=COR["laranja"]), mochila, (0, 0, -1), False)
        for sx in (-1, 1):
            P.append(viga((sx * 0.185, y - 0.03, zb - 0.03), (sx * 0.185, y - 0.03, zb - 0.16), (sx, 0, 0), 0.009, 0.011,
                          cor=COR["prata"]))
            for sy in (-1, 1):
                parafuso(P, mochila, (sx * 0.155, y + sy * 0.08, zb - 0.195), (0, 0, -1), r=0.011, cor=COR["prata"])
        for i, x in enumerate((-0.115, 0.0, 0.115)):
            for j, z in enumerate((zb - 0.045, zb - 0.145)):
                pe = (x, y + 0.07, z)
                topo = soma(pe, sobe)
                boca = soma(topo, vez(norm(sobe), 0.004))
                ps.marca("Tubo_%d" % (i * 2 + j), "Morteiros", boca, eixo_y=sobe)
                bocas.append(vez(boca, KT))
                P.append(cilindro(pe, topo, 0.047, n=12, cor=COR["grafite"]))
                P.append(cilindro(soma(pe, vez(sobe, 0.74)), soma(pe, vez(sobe, 0.80)), 0.051, n=12, cor=COR["prata"]))
                P.append(cilindro(topo, boca, 0.034, n=12, cor=COR["furo"]))
        ps.no("Casco")
    levar(P, faz, (0.0, 0.0, 0.0))
    return bocas, norm(sobe)


def sonda(kit, com_drone=True, mente=None, com_torre=True):
    """As peças da sonda com o que está instalado em `kit` (`r.TUDO` ou `r.COMECO`); `com_torre` falso dá só a base,
    como na folha dele."""
    P = []
    tem = kit.__contains__
    ant = ps.no("Casco", None, (0.0, r.Y_QUADRIL, 0.0))
    corpo(P, tem, com_drone, mente)
    for s in (-1, 1):
        for zq, ang, pose in ((Z_QUADRIL, ANG, POSE), (0.0, 0.0, POSE_MEIO), (-Z_QUADRIL, -ANG, POSE)):
            P += pata(s, zq, ang, pose)
    escalar(P, K)
    ps.no("Casco")
    if com_torre:
        torre(P, tem, com_drone)
        if tem("morteiro"):
            TIRO[:] = morteiros(P)
        barriga = SAIA[0][0] * K
        if tem("lanca_chamas") or tem("minas"):
            camada(P, tem)
        if tem("lanca_chamas"):
            # debaixo da doca, no queixo da saia (na folha anterior: o suporte a 0,90 m, o bico a 0,59 m do meio)
            levar(P, lambda: sf.lanca_chamas(P), (0.0, barriga - 0.90 * KT, SAIA[0][3] * K - 0.02 - 0.59 * KT))
    ps.volta(ant)
    return P


# ---------------------------------------------------------------- as vistas e a folha

S = 240.0  # px por metro nos quadros da folha (a folha dele tem 258, e vai ampliada de 0,56 para `K`)
C_PX = 258.0
C_CHAO = 891.0
C_VISTAS = {"frente": (358.0, 30.0, 690.0), "costas": (1000.0, 690.0, 1318.0), "esquerda": (1638.0, 1318.0, 1970.0)}
QW = 780


def canto(P, vista, margem):
    """Onde o desenho de `ps.desenhar` põe a origem: (u0, v1) do quadro dele."""
    pj = ps.VISTAS[vista]
    us = [pj(q)[0] for p in P for q in p.pts]
    vs = [pj(q)[1] for p in P for q in p.pts]
    return min(us) - margem, max(vs) + margem


def gravar(nome, P, vista, escala, margem=0.1, ordem="max"):
    svg, _ = ps.desenhar(P, vista, escala, margem=margem, tags=False, chao=False, ordem=ordem)
    cam = os.path.join(SAIDA, nome + ".svg")
    with open(cam, "w") as arq:
        arq.write(svg)
    return cam, canto(P, vista, margem)


def quadro(dentro, alto, chao, regua=True, largo=QW, escala=S):
    rg = ('<div class="chao" style="top:%dpx"></div><div class="regua"><div style="width:%dpx"></div>1 m</div>'
          % (chao, round(escala))) if regua else ""
    return '<div class="q" style="width:%dpx;height:%dpx">%s%s</div>' % (largo, alto, dentro, rg)


def do_modelo(nome, P, vista, alto, chao, largo=QW, escala=S, cx=None, ordem="max", regua=True):
    cam, (u0, v1) = gravar(nome, P, vista, escala, ordem=ordem)
    cx = largo / 2 if cx is None else cx
    return quadro('<img src="%s" style="left:%.1fpx;top:%.1fpx">' % (cam, cx + u0 * escala, chao - v1 * escala), alto,
                  chao, regua=regua, largo=largo, escala=escala)


def vista_livre(nome, az, el):
    """Uma vista de onde se quiser: `az` graus em volta (0 de frente, 90 da direita da sonda, 180 de costas) e `el`
    graus acima do horizonte (negativo: de baixo)."""
    a, e = math.radians(az), math.radians(el)
    u = (math.cos(a), 0.0, -math.sin(a))
    w = (math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e))
    v = (-math.sin(a) * math.sin(e), math.cos(e), -math.cos(a) * math.sin(e))
    ps.VISTAS[nome] = lambda p: (ponto(p, u), ponto(p, v), ponto(p, w))
    return nome


def de_perto(nome, P, vistas, escala, largo, alto, legenda, ordem="centro"):
    """Um quadro com as peças de P centradas, sem chão nem régua, e a legenda no canto; com mais de uma vista, uma
    embaixo da outra."""
    vistas = (vistas,) if isinstance(vistas, str) else vistas
    imgs, altos = [], []
    for k, vista in enumerate(vistas):
        cam, (u0, v1) = gravar("%s_%d" % (nome, k), P, vista, escala, ordem=ordem)
        pj = ps.VISTAS[vista]
        us = [pj(q)[0] for p in P for q in p.pts]
        vs = [pj(q)[1] for p in P for q in p.pts]
        imgs.append((cam, u0, v1, min(us), max(us), min(vs), max(vs)))
        altos.append((max(vs) - min(vs)) * escala)
    vao = 30.0
    y = 28 + (alto - 28 - sum(altos) - vao * (len(vistas) - 1)) / 2
    dentro = ""
    for (cam, u0, v1, ua, ub, va, vb), h in zip(imgs, altos):
        cx = largo / 2 - (ua + ub) / 2 * escala
        dentro += '<img src="%s" style="left:%.1fpx;top:%.1fpx">' % (cam, cx + u0 * escala, y + (vb - v1) * escala)
        y += h + vao
    return quadro(dentro + '<div class="leg">%s</div>' % legenda, alto, 0, regua=False, largo=largo)


def do_conceito(vista, alto, chao):
    cx, x0, x1 = C_VISTAS[vista]
    k = S * (K / 0.56) / C_PX
    return quadro('<img src="%s" style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;'
                  'clip-path:inset(%.1fpx %.1fpx %.1fpx %.1fpx)">'
                  % (CONCEITO, QW / 2 - cx * k, chao - C_CHAO * k, 2000 * k, 1125 * k, 470 * k, (2000 - x1) * k,
                     (1125 - 905) * k, x0 * k), alto, chao)


CSS = """
body { margin: 0; background: #1b1e23; color: #d9dde3; font-family: -apple-system, 'Helvetica Neue', sans-serif; }
.folha { padding: 28px; }
h1 { font-size: 30px; margin: 0 0 4px 0; font-weight: 700; }
.sub { font-size: 16px; color: #9aa3ad; margin-bottom: 16px; line-height: 1.45; max-width: 2300px; }
.linha { display: flex; gap: 12px; margin-bottom: 12px; }
.rot { width: 200px; font-size: 18px; font-weight: 600; padding-top: 10px; }
.rot span b { color: #e8a33c; font-weight: 600; }
.rot span { display: block; font-size: 14px; font-weight: 400; color: #9aa3ad; margin-top: 6px; line-height: 1.4; }
.q { position: relative; overflow: hidden; border-radius: 6px; background: #1b1e26; flex: none; }
.q img { position: absolute; max-width: none; }
.chao { position: absolute; left: 0; right: 0; height: 1px; background: rgba(255,255,255,0.16); }
.regua { position: absolute; left: 14px; bottom: 12px; font-size: 13px; color: #c8ced6; }
.regua div { height: 5px; background: #e8a33c; margin-bottom: 4px; border-radius: 1px; }
.cab { display: flex; gap: 12px; margin-bottom: 6px; font-size: 15px; color: #9aa3ad; }
.leg { position: absolute; left: 14px; top: 10px; font-size: 14px; color: #c8ced6; background: rgba(27,30,38,0.85);
       padding: 2px 6px; border-radius: 3px; }
.txt { font-size: 15px; color: #b9c0c9; line-height: 1.5; }
.txt b { color: #e3e7ec; }
"""


def br(v, casas=2):
    return ("%%.%df" % casas % v).replace(".", ",")


def linha(rotulo, sub, quadros):
    return '<div class="linha"><div class="rot">%s<span>%s</span></div>%s</div>' % (rotulo, sub, "".join(quadros))


def nova(kit, **kw):
    import recon02_mente as rm
    ps.NOS.clear()
    ps.MARCAS.clear()
    return sonda(kit, com_drone=True, mente=rm.mente_a, **kw)


def uma_pata():
    ps.NOS.clear()
    ps.MARCAS.clear()
    ps.no("Casco", None, (0.0, r.Y_QUADRIL, 0.0))
    P = pata(1, Z_QUADRIL, 0.0)  # (uma da frente, virada de lado: a pose da RECON-02)
    escalar(P, K)
    return P


def medidas(P):
    pts = [q for p in P for q in p.pts]
    return [(min(q[i] for q in pts), max(q[i] for q in pts)) for i in range(3)]


def folga_morteiros(P):
    """O quanto o obus passa do que vai na torre (os drones de defesa, a aranha), em metros, com a torre reta: ao
    longo da linha de cada tubo, a menor distância a cada peça (pelas faces dela: o número é "ao menos isto"), com o
    raio do obus já descontado. Devolve (a folga, a junta da peça mais perto)."""
    bocas, rumo = TIRO
    da_torre = [(casca_de(p), p.no) for p in P if sob(p.no, "Torre")]
    pior = (9.0, None)
    for b in bocas:
        for k in range(0, 260):
            q = soma(b, vez(rumo, k * 0.01))
            for (pts, planos, lo, hi), no in da_torre:
                if any(q[i] < lo[i] - 0.3 or q[i] > hi[i] + 0.3 for i in range(3)):
                    continue
                d = max(ponto(n, q) - d0 for n, d0 in planos) - 0.034 * KT
                if d < pior[0]:
                    pior = (d, no)
    return pior


def casca_de(p, gira=None):
    """Uma peça convexa pronta para medir: (os pontos, os planos das faces, a caixa mínima, a máxima); `gira` leva
    um ponto ao lugar novo (uma rotação em volta de um pivô)."""
    pts = list(set(p.pts))
    faces = [(n, f[0]) for n, f in zip(p.normais, p.faces)]
    if gira is not None:
        o = gira((0.0, 0.0, 0.0))
        pts = [gira(q) for q in pts]
        faces = [(menos(gira(n), o), gira(q)) for n, q in faces]
    planos = [(n, ponto(n, q)) for n, q in faces]
    lo = tuple(min(q[i] for q in pts) for i in range(3))
    hi = tuple(max(q[i] for q in pts) for i in range(3))
    return pts, planos, lo, hi


def folga(A, B, teto=0.8):
    """A menor distância entre as peças de A e as de B (cascas de `casca_de`), pelos eixos das faces e das caixas:
    a distância de verdade é ao menos esta."""
    pior = teto
    for a in A:
        for b in B:
            g = max(max(a[2][i] - b[3][i], b[2][i] - a[3][i]) for i in range(3))
            if g >= pior:
                continue
            for X, Y in ((a, b), (b, a)):
                for n, d0 in X[1]:
                    sep = min(n[0] * q[0] + n[1] * q[1] + n[2] * q[2] for q in Y[0]) - d0
                    if sep > g:
                        g = sep
            if g < pior:
                pior = g
    return pior


def folgas_torre(P):
    """As folgas do que mudou de lugar na torre (§302), em metros: o drone de defesa da direita com o berço desse
    lado subindo e descendo (de -35° a +60°, de 5 em 5), com a caixa de foguetes dele e com a aranha; a aranha com
    o teto do corpo e os morteiros."""
    def de(raiz, menos_de=()):
        return [p for p in P if sob(p.no, raiz) and not any(sob(p.no, m) for m in menos_de)]
    drone = [casca_de(p) for p in de("Apoio_D")]
    piv = ps.NOS["Berco_D"]["pivo"]
    out = {"berco": (9.0, 0), "foguetes": (9.0, 0)}
    for graus in range(-35, 61, 5):
        a = math.radians(graus)
        ca, sa = math.cos(a), math.sin(a)

        def gira(q, origem=False):
            y, z = q[1] - piv[1], q[2] - piv[2]
            return (q[0], piv[1] + y * ca + z * sa, piv[2] + z * ca - y * sa)

        def gira_pt(q):
            return gira(q)
        # (a normal gira como um ponto em volta da origem: `casca_de` desconta a origem girada)
        for chave, pecas in (("berco", de("Berco_D", ("Foguetes_D",))), ("foguetes", de("Foguetes_D"))):
            g = folga(drone, [casca_de(p, gira_pt) for p in pecas])
            if g < out[chave][0]:
                out[chave] = (g, graus)
    aranha = [casca_de(p) for p in de("Aranha")]
    out["aranha"] = folga(drone, aranha)
    out["aranha_corpo"] = folga(aranha, [casca_de(p) for p in P if p.no in ("Casco", "Morteiros")])
    out["drone_corpo"] = folga(drone, [casca_de(p) for p in P if p.no in ("Casco", "Morteiros")])
    return out


def sob(no, raiz):
    while no is not None:
        if no == raiz:
            return True
        no = ps.NOS[no]["pai"]
    return False


def folga_joelhos(P):
    """Com a sonda parada e a mira reta: a folga entre o alto de cada joelho e o que gira com a torre por cima dele.
    Cada peça da torre varre um anel em volta do eixo dela; conta a que passa pela faixa de raios do joelho. Devolve
    {pata: (o alto do joelho, a folga, a junta da peça mais baixa que passa por cima)}."""
    def raio(q):
        return math.hypot(q[0], q[2] - Z_TORRE)
    da_torre = []
    for p in P:
        if sob(p.no, "Torre"):
            rs = [raio(q) for q in p.pts]
            da_torre.append((min(rs), max(rs), min(q[1] for q in p.pts), p.no))
    out = {}
    for ida in ("FD", "MD", "TD"):
        pts = [q for p in P if p.no == "Canela_" + ida for q in p.pts]
        alto = max(q[1] for q in pts)
        topo = [raio(q) for q in pts if q[1] > alto - 0.12 * K]
        r0, r1 = min(topo), max(topo)
        por_cima = [(y - alto, no) for a, b, y, no in da_torre if b > r0 and a < r1 and y > alto - 0.30]
        out[ida] = (alto, r0, r1) + min(por_cima)
    return out


def main():
    import recon02_mente as rm
    os.makedirs(SAIDA, exist_ok=True)
    os.makedirs(FOLHAS, exist_ok=True)
    base = nova(r.COMECO, com_torre=False)
    mb = medidas(base)
    tudo = nova(r.TUDO)
    mt = medidas(tudo)
    jo = folga_joelhos(tudo)
    for ida, (alto, r0, r1, gap, no) in sorted(jo.items()):
        print("o joelho %s: o alto a %.2f m, de %.2f a %.2f m do eixo da torre; por cima dele passa %s, %.1f cm acima"
              % (ida, alto, r0, r1, no, gap * 100.0))
    da_torre = [p for p in tudo if sob(p.no, "Torre")]
    sem_cano = [p for p in da_torre if not sob(p.no, "Canhao")]
    do_corpo = [p for p in tudo if p.no in ("Casco", "Tambor", "Tanque", "Bico", "Morteiros")]
    fm, fm_no = folga_morteiros(tudo)
    print("os morteiros: o obus passa a ao menos %.1f cm do que vai na torre (o mais perto: %s)" % (fm * 100.0, fm_no))
    ft = folgas_torre(tudo)
    print("o drone de defesa: ao menos %.1f cm do berço (a %d°), %.1f cm da caixa de foguetes (a %d°), %.1f cm da "
          "aranha, %.1f cm do corpo; a aranha, %.1f cm do corpo e dos morteiros"
          % (ft["berco"][0] * 100, ft["berco"][1], ft["foguetes"][0] * 100, ft["foguetes"][1], ft["aranha"] * 100,
             ft["drone_corpo"] * 100, ft["aranha_corpo"] * 100))
    y_camada = SAIA[0][0] * K - CAMADA
    print("a camada da barriga: de %.2f a %.2f m do chão" % (y_camada, SAIA[0][0] * K))
    print("a torre: o disco a %.2f m, o teto da caixa a %.2f m" % (Y_TETO * K + PESCOCO, Y_TETO * K + PESCOCO + 0.444 * KT))
    crua = nova(r.COMECO)
    mc = medidas(crua)
    perna = uma_pata()
    y_joelho, y_meio, y_torn = (ps.NOS[n + "_FD"]["pivo"][1] for n in ("Canela", "Tarso", "Pe"))
    print("a base: %d peças; x %.2f a %.2f, y %.2f a %.2f, z %.2f a %.2f" % (len(base), mb[0][0], mb[0][1], mb[1][0],
                                                                         mb[1][1], mb[2][0], mb[2][1]))
    print("como começa: %d peças; y até %.2f" % (len(crua), mc[1][1]))
    print("com tudo: %d peças; x %.2f a %.2f, y até %.2f, z %.2f a %.2f" % (len(tudo), mt[0][0], mt[0][1], mt[1][1],
                                                                        mt[2][0], mt[2][1]))
    print("a pata: %d peças" % len(perna))
    ps.NOS.clear()
    ps.MARCAS.clear()
    velha = r.sonda(r.COMECO, mente=rm.mente_a)
    mv = medidas(velha)
    print("a RECON-02 de hoje: x %.2f a %.2f, y até %.2f, z %.2f a %.2f" % (mv[0][0], mv[0][1], mv[1][1], mv[2][0], mv[2][1]))
    vistas = ("frente", "costas", "esquerda")
    nomes = {"frente": "frente", "costas": "costas", "esquerda": "lado"}
    cab = '<div class="cab"><div style="width:200px"></div>%s</div>' % "".join(
        '<div style="width:%dpx">%s</div>' % (QW, nomes[v]) for v in vistas)
    a1, c1 = 520, 475  # a base: 1,9 m acima do chão
    a2, c2 = 800, 755  # com a torre: 3 m
    fm_cano = min(jo["FD"][3], jo["TD"][3])
    corpo_html = [
        '<h1>A sonda do refino, 3º rascunho: os drones nos lados, a aranha atrás da torre e a camada da barriga</h1>',
        '<div class="sub">Em cima, a folha dele; embaixo, o modelo. A folha dele vai ampliada %s vez, para ficar do '
        'tamanho do modelo (a régua de 1 m de cada quadro é a do modelo). Só o modelo, desenhado das peças: ainda não '
        'está no jogo. Do 2º rascunho ficam os %s m de altura até a ponta da antena (%s m até o teto da torre, %s m '
        'até o teto do corpo), e mudam as patas: o arco da junta do meio passou de 10° para %d° e cada pé foi %d cm mais para fora, o '
        'que dá %s m de pé a pé (eram 2,89) e %s m de comprido nos pés (eram 2,77).</div>'
        % (br(K / 0.56), br(mc[1][1], 1), br(Y_TETO * K + PESCOCO + 0.444 * KT), br(Y_TETO * K), round(CURVA),
           round(PE_FORA * 100), br(mb[0][1] - mb[0][0]), br(mb[2][1] - mb[2][0])),
        cab,
        linha("A folha dele", "o refinamento de modelo, ampliado", [do_conceito(v, a1, c1) for v in vistas]),
        linha("O modelo: a base", "o corpo e as seis patas, sem a torre, como na folha. <b>Novo:</b> o arco de %d° na "
              "junta do meio e os pés %d cm mais para fora" % (round(CURVA), round(PE_FORA * 100)),
              [do_modelo("base_" + v, base, v, a1, c1) for v in vistas]),
        linha("Com a torre", "tudo instalado. <b>Novo:</b> os dois drones de defesa nos cantos de trás da torre, um "
              "atrás de cada berço; a aranha de guarda na nuca, entre eles; a camada da barriga no lugar do cilindro",
              [do_modelo("tudo_" + v, tudo, v, a2, c2) for v in vistas]),
    ]
    # o que mudou, de perto
    a3 = 720
    ps.VISTAS["de_baixo"] = lambda p: (-p[2], -p[0], -p[1])
    corpo_html.append(linha(
        "De perto", "o que mudou neste rascunho", [
            de_perto("perto_tras", sem_cano, vista_livre("perto_tras", 180.0 - 30.0, 22.0), 400.0, QW, a3,
                     "a torre por trás: os drones de defesa nos cantos, a aranha na nuca"),
            de_perto("perto_cima", sem_cano, "topo", 330.0, QW, a3,
                     "a torre de cima (a frente para cima): cada drone a 45°, atrás do berço do lado dele"),
            de_perto("perto_barriga", do_corpo, ("esquerda", "de_baixo"), 300.0, QW, a3,
                     "o corpo sem as patas, de lado e por baixo (a frente à esquerda): a camada da barriga, a "
                     "escotilha das minas e o bico", ordem="max"),
        ]))
    l3 = 28 * 2 + 200 + 12 + (QW + 12) * 3 - 56 - 212
    corpo_html.append(
        '<div class="linha"><div class="rot"></div><div class="txt" style="width:%dpx;columns:3;column-gap:36px">'
        '<b>Os drones de defesa</b> saíram do meio da nuca e foram para os cantos de trás da torre, um de cada lado, '
        'virados a 45°, logo atrás da base da metralhadora desse lado. Continuam presos à torre e giram com ela. '
        'Folgas, ao menos: %d cm do berço e %d cm da caixa de foguetes, com o berço subindo e descendo de -35° a '
        '+55°; %d cm da aranha; %d cm do corpo.<br><br>'
        '<b>A aranha</b> desceu do teto da torre e ficou atrás dela, na nuca, no lugar que os drones deixaram: de pé, '
        'a cabeça para cima, a barriga para a parede e os pés em dois trilhos laranja. Gira com a torre e sai e volta '
        'para essa vaga. Nas costas do corpo não cabe: atrás do anel sobram 24 cm de teto, debaixo da torre, e os '
        'morteiros ficam ali. O obus dos morteiros (tubos a %d° para trás) passa a ao menos %d cm dela, com a torre '
        'reta. Nada disso passa perto dos joelhos: o mais baixo por cima deles é o cano do canhão, a %d cm.<br><br>'
        '<b>A camada da barriga</b>: o cilindro era o tambor das minas, não um tanque. No lugar dele há um bloco '
        'blindado chato de %d cm colado debaixo do corpo, em dois módulos que se encostam. O de trás é o paiol das '
        'minas: a mina cai pela escotilha de baixo. O da frente é o tanque do lança-chamas, com o bocal e o nível de '
        'cada lado e duas mangueiras até o bico, que segue no queixo. Cada módulo vem com a arma dele. O vão livre '
        'debaixo da sonda subiu de 0,57 m para %s m.</div></div>'
        % (l3, int(ft["berco"][0] * 100), int(ft["foguetes"][0] * 100), int(ft["aranha"] * 100),
           int(ft["drone_corpo"] * 100), round(ANG_MORTEIRO), int(fm * 100),
           int(min(v[3] for v in jo.values()) * 100), round(CAMADA * 100), br(y_camada)))
    # a pata de perto (uma da frente, virada de lado) e os tamanhos
    ps.VISTAS["pata_lado"] = lambda p: (p[0], p[1], p[2])
    ps.VISTAS["pata_cara"] = lambda p: (p[2], p[1], p[0])
    ca, sa = math.cos(math.radians(40.0)), math.sin(math.radians(40.0))
    cb, sb = math.cos(math.radians(14.0)), math.sin(math.radians(14.0))

    def quartos(p):
        u, f = p[0] * ca - p[2] * sa, p[2] * ca + p[0] * sa
        return (u, p[1] * cb - f * sb, f * cb + p[1] * sb)
    ps.VISTAS["pata_quartos"] = quartos
    sp = 440.0
    abre = math.degrees(de_pe(POSE, r.Y_QUADRIL - 0.40)[2])
    abre_m = math.degrees(de_pe(POSE_MEIO, r.Y_QUADRIL - 0.40)[2])
    ap, cp = 900, 862
    mp = medidas(perna)
    l_lado = int((mp[0][1] - mp[0][0]) * sp) + 80
    l_cara = int((mp[2][1] - mp[2][0]) * sp) + 80
    l_qua = 660
    perto = [
        do_modelo("pata_lado", perna, "pata_lado", ap, cp, largo=l_lado, escala=sp, cx=40 - mp[0][0] * sp),
        do_modelo("pata_cara", perna, "pata_cara", ap, cp, largo=l_cara, escala=sp, cx=40 - mp[2][0] * sp),
        do_modelo("pata_quartos", perna, "pata_quartos", ap, cp - 125, largo=l_qua, escala=sp,
                  cx=40 - (mp[0][0] * ca - mp[2][1] * sa) * sp, ordem="centro", regua=False),
    ]
    l_txt = 28 * 2 + 200 + 12 + (QW + 12) * 3 - 56 - 200 - 12 - (l_lado + l_cara + l_qua + 24) - 24
    texto = (
        '<div class="txt" style="width:%dpx;padding-top:6px"><b>A pata, de cima para baixo</b><br>'
        '1. O tambor de pé no flanco, com a tampa laranja, e o garfo até o tambor do quadril: a ligação da RECON-02, '
        'sem mudar.<br>'
        '2. A coxa curta, clara, com a faixa laranja, sobe e abre até o joelho, o tambor grande com os discos laranja, '
        'a %s m.<br>'
        '3. Do joelho desce a parte longa, em duas: a de cima, a armadura grossa com a placa laranja, acaba numa '
        'língua escura com o olho da junta; a de baixo começa nos dois barris da junta do meio, a %s m, com os '
        'mesmos discos laranja.<br>'
        '4. A parte de baixo desce pela armadura recuada e pela biqueira com a fenda até o tambor do tornozelo, a '
        '%s m, também de disco laranja.<br>'
        '5. O pé é a sapata de pouso da RECON-02, sem mudar.<br><br>'
        '<b>O arco</b>: de pé, a parte de cima da canela abre %d° da vertical e a de baixo %d°; a junta do meio fica '
        'na ponta do arco, %d° dobrada. Da coxa ao pé a pata vira sempre para o mesmo lado, como a de uma aranha. '
        'Andando, a junta do meio dobra mais e menos em volta disso. '
        'Neste rascunho o arco passou de 10° para %d° e cada pé foi %d cm mais para fora, na direção da pata.<br><br>'
        '<b>As patas do meio</b> usam as mesmas peças, mais recolhidas: a parte de cima a %d° e a de baixo a %d° '
        'da vertical.<br><br>'
        '<b>O tamanho</b>: abaixo, de lado, a sonda nova e a RECON-02 de hoje na mesma escala.</div>'
        % (l_txt, br(y_joelho), br(y_meio), br(y_torn), round(abre), round(abre - CURVA), round(CURVA), round(CURVA),
           round(PE_FORA * 100), round(abre_m), round(abre_m - CURVA)))
    st = 84.0
    at, ct = 420, 385
    cam_n, (un, vn) = gravar("tam_nova", crua, "esquerda", st)
    cam_v, (uv, vv) = gravar("tam_velha", velha, "esquerda", st)
    tam = quadro('<img src="%s" style="left:%.1fpx;top:%.1fpx"><img src="%s" style="left:%.1fpx;top:%.1fpx">'
                 '<div class="leg">a sonda nova (%s m de comprido nos pés, %s m de alto até a antena) e a RECON-02 '
                 'de hoje (%s m e %s m)</div>'
                 % (cam_n, 30 + mc[2][1] * st + un * st, ct - vn * st, cam_v,
                    80 + (mc[2][1] - mc[2][0]) * st + mv[2][1] * st + uv * st, ct - vv * st, br(mb[2][1] - mb[2][0], 1),
                    br(mc[1][1], 1), br(mv[2][1] - mv[2][0], 1), br(mv[1][1], 1)), at, ct, largo=l_txt, escala=st)
    corpo_html.append('<div class="linha"><div class="rot">A pata de perto<span>uma da frente, virada de lado: de '
                      'lado, de frente e em três quartos</span></div>%s<div>%s<div style="height:14px"></div>%s</div></div>'
                      % ("".join(perto), texto, tam))
    html = os.path.join(SAIDA, "folha.html")
    with open(html, "w") as arq:
        arq.write('<!doctype html><html><head><meta charset="utf-8"><style>%s</style></head><body>'
                  '<div class="folha">%s</div></body></html>' % (CSS, "\n".join(corpo_html)))
    png = os.path.join(FOLHAS, "folha_sonda_refino.png")
    largura = 28 * 2 + 200 + 12 + (QW + 12) * 3
    altura = 28 * 2 + 150 + (a1 + 12) * 2 + (a2 + 12) + (a3 + 12) + 190 + (ap + 12)
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=%d,%d" % (largura, altura),
                    "file://" + html], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


if __name__ == "__main__":
    sys.exit(main())
