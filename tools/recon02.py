#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md §7): a RECON-02 dele passada a limpo, em 2D, nas cinco vistas retas.

Ele mandou (2026-12-08) o rascunho "RECON-02": a torre como cabeça, o drone encaixado no peito como o olho, seis patas
grossas brancas e laranja. As vistas do rascunho não batiam entre si; aqui elas saem de um modelo só. As mudanças dele:
- as metralhadoras nas laterais da torre, e o centro da torre vazio até o canhão ser desbloqueado;
- (2ª volta) o corpo menor e mais alto, para a barriga não raspar no chão irregular; os destacáveis (os drones de
  apoio, a aranha e as minas) nas laterais; e o detalhe do rascunho nos pés, nas pernas, nas juntas, nas armas e no
  drone (frisos, parafusos, respiros, pistões, dedos).

Usa o desenhista de tools/proposta_sonda.py (peças convexas projetadas sem perspectiva, sombra chapada, contorno) e os
adesivos dele (`sobre`/`fora`): o detalhe é colado na peça e só aparece de onde a face aparece.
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
    "cinza": "#8d939b",     # o meio de baixo do drone
    "friso": "#5d5950",     # as linhas das chapas
    "parafuso": "#2a2c30",
    "vidro": "#2c3a46",     # as lentes que não são da mente
    "mente": "#62e4ff",     # só o drone e o que mostra que ele está em casa
    "pupila": "#14495a",
    "farol": "#fff1c9",
    "chama": "#ff8a3a",
}

# o que está instalado (as melhorias do jogo, `ModoSonda.MELHORIAS`)
TUDO = {"metralhadora2", "foguetes", "canhao", "morteiro", "minas", "lanca_chamas", "aranha", "apoio", "pulso"}
COMECO = set()

TORRE_Z = -0.05  # o eixo da torre
# a torre numa bola (relatório §201/§202, o rascunho dele): a torre subiu 20 cm e se apoia numa bola entre ela e o
# corpo, sem anéis (de 1 m; na §203, 10 cm a menos de raio: 80 cm); no jogo ela inclina para cima e para baixo em volta do meio da bola e o canhão vai junto. A folha
# dos caminhos (tools/recon02_junta.py) liga o pescoço de antes (`PESCOCO`) e desliga a bola.
PESCOCO = False
BOLA = True
TORRE_EXTRA = 0.20
BOLA_R = 0.40
UP = (0.0, 1.0, 0.0)
X = (1.0, 0.0, 0.0)
Z = (0.0, 0.0, 1.0)

# o retorno dele no jogo (2026-12-08): curta demais para seis patas (pareciam bater uma na outra), o chassi esticou
# 1 m (meio metro em cada ponta, as patas da frente e de trás junto); e a torre subiu acima dos joelhos (os canos
# passavam pelos rolamentos). No 2º retorno, o corpo cresceu para cima junto com ela, no lugar de um pescoço alto.
ESTICA = 0.50
TORRE_SOBE = 0.30
# o corpo: alto (1,24 m de altura) e com a barriga a 1,2 m do chão
Y_BARRIGA, Y_FLANCO0, Y_FLANCO1, Y_TETO = 1.20, 1.34, 2.00 + TORRE_SOBE, 2.14 + TORRE_SOBE
Y_QUADRIL = 1.62
BAIAS = 0.40 + ESTICA / 2  # o meio das baias dos destacáveis nos flancos, entre as patas
Y_BAIA = 1.87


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


# ---------------------------------------------------------------- o detalhe colado


def cola(P, peca, host, fora, contorno=None):
    """Cola `peca` em `host`: aparece logo depois dela quando `fora` olha para quem vê (sem `fora`, sempre)."""
    peca.sobre, peca.fora = host, fora
    if contorno is not None:
        peca.contorno = contorno
    P.append(peca)
    return peca


def subir(P, i0, nos0, marcas0, dv):
    """Leva as peças `P[i0:]`, e as juntas e marcas que nasceram depois de `nos0`/`marcas0`, de `dv` (a torre subiu)."""
    for p in P[i0:]:
        p.faces = [[soma(q, dv) for q in f] for f in p.faces]
        p.pts = [soma(q, dv) for q in p.pts]
        p.centro = soma(p.centro, dv)
        if p.ancora is not None:
            p.ancora = soma(p.ancora, dv)
    for n in set(ps.NOS) - nos0:
        info = ps.NOS[n]
        info["pivo"] = soma(info["pivo"], dv)
        if info["mira"] is not None:
            info["mira"] = soma(info["mira"], dv)
    for m in set(ps.MARCAS) - marcas0:
        ps.MARCAS[m]["em"] = soma(ps.MARCAS[m]["em"], dv)


def friso(P, host, p0, p1, nm, larg=0.014, cor=None):
    """Uma linha de chapa numa face de normal `nm`."""
    return cola(P, viga(p0, p1, nm, 0.003, larg / 2, cor=cor or COR["friso"]), host, nm, False)


def parafuso(P, host, c, nm, r=0.016, cor=None):
    return cola(P, cilindro(c, soma(c, vez(nm, 0.006)), r, n=8, cor=cor or COR["parafuso"]), host, nm, False)


def fendas(P, host, c, nm, ao_longo, k=4, comp=0.16, passo=0.035, larg=0.016, cor=None):
    """k fendas de respiro paralelas, cada uma com `comp` na direção `ao_longo`."""
    lado = norm(cruz(nm, ao_longo))
    for i in range(k):
        o = soma(c, vez(lado, (i - (k - 1) / 2) * passo))
        cola(P, viga(soma(o, vez(ao_longo, -comp / 2)), soma(o, vez(ao_longo, comp / 2)), nm, 0.004, larg / 2,
                     cor=cor or COR["furo"]), host, nm, False)


def disco_junta(P, c, eixo, r_cap, host_cor="laranja", host=None):
    """O disco laranja de uma junta, com o cubo grafite e seis parafusos (colados no disco)."""
    e = norm(eixo)
    cap = cilindro(c, soma(c, vez(e, 0.015)), r_cap, n=20, cor=COR[host_cor])
    if host is not None:
        cola(P, cap, host, e)
    else:
        P.append(cap)
    f = soma(c, vez(e, 0.015))
    cola(P, cilindro(f, soma(f, vez(e, 0.01)), r_cap * 0.38, n=14, cor=COR["grafite"]), cap, e, False)
    _, u, v = ps.base_de(e)
    for k in range(6):
        a = 2 * math.pi * k / 6
        q = soma(f, soma(vez(u, r_cap * 0.68 * math.cos(a)), vez(v, r_cap * 0.68 * math.sin(a))))
        parafuso(P, cap, q, e, r=r_cap * 0.11)
    return cap


def bloco(c0, c1, e, ref, a0, b0, a1=None, b1=None, ch=0.0, **kw):
    """Como a viga, mas as duas seções ficam de frente para o eixo `e` dado (os centros c0 e c1 podem sair dele): serve
    para os degraus, em que a peça muda de grossura e de lugar sem entortar."""
    e = norm(e)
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
    return Peca(loft([sec(c0, a0, b0), sec(c1, a1, b1)]), **kw)


def chapa(c, nm, eu, w, h, esp=0.004, **kw):
    """Uma placa fina de w × h deitada numa face de normal `nm`; h corre ao longo de `eu` (o "cima" da face)."""
    nm = norm(nm)
    eu = norm(menos(eu, vez(nm, ponto(eu, nm))))
    return bloco(soma(c, vez(nm, -esp / 2)), soma(c, vez(nm, esp / 2)), nm, eu, h / 2, w / 2, **kw)


def painel(P, host, cor_host, c, nm, eu, w, h, nivel=-1, borda=None):
    """Um painel numa face: `nivel` -1 é rebaixado (mais escuro, a sombra na borda de cima e o brilho na de baixo, como
    a parede funda), +1 é em relevo (o brilho em cima e a sombra caindo embaixo). O contorno escuro é o sulco em volta."""
    nm = norm(nm)
    eu = norm(menos(eu, vez(nm, ponto(eu, nm))))
    bh = borda or min(0.028, h * 0.14)
    if ps.EXPORTANDO:
        # no 3D: o relevo sai mesmo da chapa (6 mm, e o que vai colado nele fica acima); o rebaixo fica escuro com a
        # moldura funda em volta
        if nivel > 0:
            return cola(P, chapa(soma(c, vez(nm, 0.002)), nm, eu, w, h, esp=0.008, cor=cor_host), host, nm)
        base = cola(P, chapa(c, nm, eu, w, h, cor=ps.tom(cor_host, 0.78)), host, nm)
        lado = norm(cruz(nm, eu))
        fundo = ps.tom(cor_host, 0.45)
        for k in (-1, 1):
            cola(P, chapa(soma(c, vez(eu, k * (h / 2 - 0.004))), nm, eu, w, 0.008, esp=0.006, cor=fundo), base, nm, False)
            cola(P, chapa(soma(c, vez(lado, k * (w / 2 - 0.004))), nm, eu, 0.008, h, esp=0.006, cor=fundo), base, nm, False)
        return base
    base = cola(P, chapa(c, nm, eu, w, h, cor=ps.tom(cor_host, 0.80 if nivel < 0 else 1.0)), host, nm)
    if nivel < 0:
        cola(P, chapa(soma(c, vez(eu, h / 2 - bh / 2)), nm, eu, w, bh, cor=ps.tom(cor_host, 0.50)), base, nm, False)
        cola(P, chapa(soma(c, vez(eu, -h / 2 + bh * 0.3)), nm, eu, w, bh * 0.6, cor=ps.tom(cor_host, 1.12)), base, nm, False)
    else:
        cola(P, chapa(soma(c, vez(eu, h / 2 - bh * 0.3)), nm, eu, w, bh * 0.6, cor=ps.tom(cor_host, 1.14)), base, nm, False)
        cola(P, chapa(soma(c, vez(eu, -h / 2 - bh / 2)), nm, eu, w, bh, cor=ps.tom(cor_host, 0.55)), host, nm, False)
    return base


def sulco(P, host, cor_host, p0, p1, nm, lado, larg=0.016):
    """Um sulco numa face: o risco fundo e, ao lado (`lado`), o lábio que pega a luz."""
    nm = norm(nm)
    lado = norm(lado)
    cola(P, viga(p0, p1, nm, 0.002, larg / 2, cor=ps.tom(cor_host, 0.42)), host, nm, False)
    if ps.EXPORTANDO:
        return  # (o lábio claro é luz pintada)
    q0, q1 = soma(p0, vez(lado, larg * 0.85)), soma(p1, vez(lado, larg * 0.85))
    cola(P, viga(q0, q1, nm, 0.002, larg * 0.35, cor=ps.tom(cor_host, 1.14)), host, nm, False)


# ---------------------------------------------------------------- o drone (a mente)

R_DRONE = 0.26


def drone(c, doca=False, pulso=True):
    """A mente, como no rascunho dele: uma esfera de chapas com um olho só na frente, os sensores dos lados, a grade de
    respiro atrás e dois jatos embaixo, atrás. A faixa do pulso corre na cintura (acesa só com a melhoria)."""
    g = "drone"
    P = []
    R = R_DRONE

    def em(p):
        return soma(c, p)
    casca = esfera(c, R, 0.0, 90.0, cor=COR["casco"], grupo=g, tag=None if doca else 1, ancora=em((-0.10, 0.20, -0.05)))
    baixo = esfera(c, R, -90.0, 0.0, cor=COR["cinza"], grupo=g)
    P += [casca, baixo]
    # as chapas: dois anéis e os meridianos dos lados
    for lat, host in ((35.0, casca), (-30.0, baixo)):
        a = math.radians(lat)
        rr, y = R * math.cos(a), R * math.sin(a)
        for k in range(28):
            t0, t1, tm = (2 * math.pi * k / 28, 2 * math.pi * (k + 1) / 28, 2 * math.pi * (k + 0.5) / 28)
            nm = (math.cos(a) * math.cos(tm), math.sin(a), math.cos(a) * math.sin(tm))
            friso(P, host, em((rr * math.cos(t0), y, rr * math.sin(t0))), em((rr * math.cos(t1), y, rr * math.sin(t1))), nm,
                  larg=0.007).grupo = g
    for az in (50.0, 130.0, 230.0, 310.0):
        t = math.radians(az)
        for k in range(6):
            l0, l1 = math.radians(-30 + 65 * k / 6), math.radians(-30 + 65 * (k + 1) / 6)
            lm = (l0 + l1) / 2
            nm = (math.cos(lm) * math.cos(t), math.sin(lm), math.cos(lm) * math.sin(t))
            p0 = em((R * math.cos(l0) * math.cos(t), R * math.sin(l0), R * math.cos(l0) * math.sin(t)))
            p1 = em((R * math.cos(l1) * math.cos(t), R * math.sin(l1), R * math.cos(l1) * math.sin(t)))
            friso(P, casca if lm > 0 else baixo, p0, p1, nm, larg=0.007).grupo = g
    # a faixa do pulso na cintura
    luz = pulso and not doca
    for k, sg in enumerate(ps.anel_deitado(em((0, 0, 0)), R - 0.004, R + 0.010, -0.014, 0.014, 28,
                                            cor=COR["mente"] if luz else COR["escuro"], emite=luz, grupo=g)):
        if k == 21 and not doca:
            sg.tag, sg.ancora = 6, em((-0.19, 0.0, -0.20))
        a = 2 * math.pi * (k + 0.5) / 28
        sg.sobre, sg.fora = casca, (math.cos(a), 0.0, math.sin(a))
        P.append(sg)
    # a placa laranja do alto (a cor da missão)
    cola(P, viga(em((0, R + 0.001, -0.045)), em((0, R + 0.001, 0.045)), UP, 0.005, 0.016, cor=COR["laranja"], grupo=g),
         casca, UP, False)
    # os sensores dos lados
    for s in (-1, 1):
        x0, x1 = s * (R - 0.035), s * (R + 0.03)
        P.append(cilindro(em((x0, 0.0, -0.02)), em((x1, 0.0, -0.02)), 0.068, n=18, cor=COR["grafite"], grupo=g,
                          tag=7 if (s > 0 and not doca) else None, ancora=em((x1 + s * 0.01, 0.07, -0.02))))
        P.append(cilindro(em((x1, 0.0, -0.02)), em((x1 + s * 0.006, 0.0, -0.02)), 0.07, n=18, cor=COR["laranja"], grupo=g))
        P.append(cilindro(em((x1 + s * 0.006, 0.0, -0.02)), em((x1 + s * 0.01, 0.0, -0.02)), 0.028, n=12, cor=COR["vidro"],
                          grupo=g))
    # o olho: o aro, o anel, a lente da mente e a pupila
    ye = 0.05
    zs = math.sqrt(R * R - ye * ye)
    P.append(cilindro(em((0, ye, zs - 0.06)), em((0, ye, zs + 0.016)), 0.115, n=24, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 2, ancora=em((0, ye, zs + 0.03))))
    P.append(cilindro(em((0, ye, zs + 0.016)), em((0, ye, zs + 0.022)), 0.094, n=24, cor=COR["grafite"], grupo=g))
    P.append(cilindro(em((0, ye, zs + 0.022)), em((0, ye, zs + 0.028)), 0.078, n=24, cor=COR["mente"], emite=True, grupo=g))
    P.append(cilindro(em((0, ye, zs + 0.028)), em((0, ye, zs + 0.031)), 0.032, n=16, cor=COR["pupila"], emite=True, grupo=g))
    P.append(cilindro(em((0.026, ye + 0.026, zs + 0.031)), em((0.026, ye + 0.026, zs + 0.034)), 0.015, n=10, cor="#ecfcff",
                      emite=True, grupo=g))
    # as duas luzinhas laranja embaixo do olho
    for s in (-1, 1):
        nm = norm((s * 0.40, -0.38, 0.83))
        cola(P, esfera(em(vez(nm, R)), 0.011, n=8, m=4, cor=COR["laranja"], emite=True, grupo=g), baixo, nm, False)
    # a grade de respiro atrás
    grade = viga(em((0, 0.02, -(R - 0.045))), em((0, 0.02, -(R + 0.01))), UP, 0.065, 0.10, ch=0.02, cor=COR["escuro"], grupo=g)
    P.append(grade)
    for k in range(4):
        y = 0.02 + (k - 1.5) * 0.028
        cola(P, caixa(em((0, y, -(R + 0.012))), (0.16, 0.01, 0.004), cor=COR["grafite"], grupo=g), grade, (0, 0, -1), False)
    # os dois jatos, embaixo e atrás, apontados para baixo
    for s in (-1, 1):
        base = em((s * 0.16, -0.12, -0.13))
        bico = soma(base, (s * 0.035, -0.11, -0.045))
        P.append(cilindro(base, bico, 0.05, 0.042, n=14, cor=COR["grafite"], grupo=g,
                          tag=3 if (s > 0 and not doca) else None, ancora=soma(bico, (s * 0.03, -0.02, 0))))
        P.append(cilindro(soma(base, (s * 0.012, -0.04, -0.016)), soma(base, (s * 0.016, -0.055, -0.022)), 0.053, n=14,
                          cor=COR["prata"], grupo=g))
        P.append(cilindro(bico, soma(bico, (s * 0.004, -0.012, -0.002)), 0.036, n=14, cor=COR["furo"], grupo=g))
        if not doca:
            P.append(cilindro(soma(bico, (0, -0.012, 0)), soma(bico, (s * 0.014, -0.07, -0.03)), 0.032, 0.01, n=12,
                              cor=COR["mente"], emite=True, grupo=g))
    # o escâner embaixo
    P.append(cilindro(em((0, -(R - 0.03), 0.02)), em((0, -(R + 0.035), 0.02)), 0.074, n=20, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 4, ancora=em((0, -(R + 0.035), 0.02))))
    P.append(cilindro(em((0, -(R + 0.035), 0.02)), em((0, -(R + 0.04), 0.02)), 0.078, n=20, cor=COR["prata"], grupo=g))
    P.append(cilindro(em((0, -(R + 0.04), 0.02)), em((0, -(R + 0.045), 0.02)), 0.05, n=20, cor=COR["mente"], emite=True,
                      grupo=g))
    # a antena atrás, com a luz laranja na ponta
    P.append(caixa(em((0, R + 0.03, -0.11)), (0.018, 0.09, 0.05), cor=COR["grafite"], grupo=g, tag=None if doca else 5,
                   ancora=em((0, R + 0.09, -0.12))))
    P.append(esfera(em((0, R + 0.085, -0.125)), 0.016, n=10, m=5, cor=COR["laranja"], emite=True, grupo=g))
    return P


# ---------------------------------------------------------------- as patas


def pistao(P, ida, n, a, pai_a, b, pai_b, cima, seg, r0, r1, r2, colar=False):
    """Um pistão de três estágios entre duas peças que se mexem (a coxa e a canela, a canela e o pé): o corpo grafite
    preso em `a`, a haste prata presa em `b` e a luva no meio, cada um com `seg` do comprimento parado. No jogo o corpo
    e a haste olham um para o outro e a luva fica no meio (`Andador._pistoes`): andando, ele estica e encolhe sem
    abrir um vão nem furar as pontas (`seg` cobre de `seg` a 3 × `seg` do comprimento parado)."""
    eixo = menos(b, a)
    L = math.sqrt(ponto(eixo, eixo))
    e = vez(eixo, 1.0 / L)
    m = soma(a, vez(eixo, 0.5))
    nome = "Pistao_%s_%d_" % (ida, n)
    ant = ps.no(nome + "A", pai_a, a, mira=b, cima=cima)
    P.append(cilindro(a, soma(a, vez(e, seg * L)), r0, n=12, cor=COR["grafite"]))
    if colar:
        P.append(cilindro(soma(a, vez(e, (seg - 0.06) * L)), soma(a, vez(e, seg * L)), r0 + 0.004, n=12, cor=COR["laranja"]))
    ps.no(nome + "M", pai_a, m, mira=b, cima=cima)
    P.append(cilindro(soma(m, vez(e, -seg * L / 2)), soma(m, vez(e, seg * L / 2)), r1, n=10, cor=COR["cinza"]))
    ps.no(nome + "B", pai_b, b, mira=a, cima=cima)
    P.append(cilindro(soma(b, vez(e, -seg * L)), b, r2, n=10, cor=COR["prata"]))
    ps.volta(ant)


# as patas do meio mais para fora que as outras (o retorno dele com o corpo B, §205): andando, a coxa delas dobra até
# passar da vertical (a canela é longa e o pé sobe 32 cm no meio do passo) e o atuador do joelho, por dentro dela,
# chegava 44 cm para dentro do quadril, nos ombros; o tambor do meio saiu para a face do ombro
MEIO_FORA = 0.30
QUADRIL_TAMBOR = True  # o rolamento do quadril no lugar do braço com dois tubos (a proposta do corpo, VISUAL-SONDA §10)
R_TAMBOR = 0.21
Y_TAMBOR = (1.36, 1.88)


def tambor_quadril(P, B, H, d, perp):
    """O rolamento do quadril (o tambor das casas dos quadris da sonda antiga, pedido dele): um cilindro grafite de pé
    no flanco, em volta do eixo onde a pata gira, com a tampa laranja de cubo e parafusos, as cintas e a luz âmbar de
    fora; dele sai o garfo curto e grosso até o quadril da coxa."""
    x, z = B[0], B[2]
    y0, y1 = Y_TAMBOR
    r = R_TAMBOR
    tambor = cilindro((x, y0, z), (x, y1, z), r, n=28, cor=COR["grafite"])
    P.append(tambor)
    for ya, yb, cor in ((y0 + 0.03, y0 + 0.06, "laranja"), (y1 - 0.13, y1 - 0.115, "escuro"), (y0 + 0.17, y0 + 0.185, "escuro")):
        P.append(cilindro((x, ya, z), (x, yb, z), r + 0.004, n=28, cor=COR[cor]))
    tampa = cilindro((x, y1, z), (x, y1 + 0.035, z), r * 0.80, n=28, cor=COR["laranja"])
    P.append(tampa)
    cola(P, cilindro((x, y1 + 0.035, z), (x, y1 + 0.05, z), r * 0.34, n=16, cor=COR["grafite"]), tampa, UP, False)
    for k in range(8):
        a = 2 * math.pi * (k + 0.5) / 8
        parafuso(P, tampa, (x + r * 0.58 * math.cos(a), y1 + 0.035, z + r * 0.58 * math.sin(a)), UP, r=0.012,
                 cor=COR["prata"])
    # a luz âmbar e a plaqueta na face de fora (virada para a pata)
    q = soma((x, y1 - 0.06, z), vez(d, r + 0.003))
    cola(P, chapa(q, d, UP, 0.09, 0.024, esp=0.006, cor=COR["farol"], emite=True), tambor, d, False)
    cola(P, chapa(soma(q, (0, -0.07, 0)), d, UP, 0.12, 0.05, esp=0.004, cor=COR["escuro"]), tambor, d, False)
    # o garfo: do tambor ao quadril da coxa, grosso, com os painéis rebaixados e os parafusos dos lados
    g0 = soma(B, vez(d, r * 0.55))
    garfo = viga(g0, H, UP, 0.12, 0.125, ch=0.03, cor=COR["grafite"])
    P.append(garfo)
    cola(P, viga(soma(g0, (0, 0.121, 0)), soma(H, (0, 0.121, 0)), UP, 0.004, 0.06, cor=COR["laranja"]), garfo, UP, False)
    for k in (-1, 1):
        lado = vez(perp, k)
        meio = soma(soma(B, vez(d, (r * 0.55 + 0.44) / 2)), vez(perp, k * 0.126))
        painel(P, garfo, COR["grafite"], meio, lado, UP, 0.16, 0.14)
        parafuso(P, garfo, soma(meio, vez(d, -0.10)), lado, r=0.014, cor=COR["prata"])


def pata(s, zq, ang, tag=None):
    """Uma pata do rascunho: o braço grafite sai do flanco com o pistão laranja em cima, o quadril redondo, a coxa sobe
    até o joelho grande (na altura da base da torre) e a canela desce até o tornozelo. A canela é uma armadura branca
    em dois níveis (a de cima mais grossa, um degrau, a de baixo recuada e a biqueira por cima do tornozelo), com
    painéis em relevo e rebaixados e sulcos, sobre o osso grafite que corre por dentro. O pé é a sapata de pouso do
    rascunho: uma base escura um pouco curvada nas pontas, presa no tornozelo por uma dobradiça e por dois
    amortecedores, como o trem de pouso de uma nave."""
    P = []
    casco = COR["casco"]
    d = norm((s * math.cos(math.radians(ang)), 0.0, math.sin(math.radians(ang))))
    perp = norm(cruz(d, UP))
    B = (s * (0.50 + (MEIO_FORA if abs(zq) < 0.4 else 0.0)), Y_QUADRIL, zq)
    H = soma(B, vez(d, 0.44))
    K = soma(soma(H, vez(d, 0.40)), (0, 0.80, 0))
    A = soma(K, vez(d, 0.54))
    A = (A[0], 0.40, A[2])
    # as juntas do jogo (tools/recon02_glb.py): o quadril gira no flanco, a coxa e a canela dobram, o pé fica reto
    ida = ("F" if zq > 0.4 else "T" if zq < -0.4 else "M") + ("D" if s > 0 else "E")
    ant = ps.no("Quadril_" + ida, "Casco", B)
    if QUADRIL_TAMBOR:
        tambor_quadril(P, B, H, d, perp)
    else:
        # o braço, o pistão laranja em cima e o tirante escuro embaixo
        braco = viga(B, H, UP, 0.085, 0.11, ch=0.02, cor=COR["grafite"])
        P.append(braco)
        p0, p1 = soma(B, (0, 0.17, 0)), soma(soma(H, (0, 0.15, 0)), vez(d, -0.12))
        P.append(cilindro(p0, p1, 0.052, n=14, cor=COR["laranja"]))
        P.append(cilindro(p1, soma(p1, vez(d, 0.10)), 0.024, n=10, cor=COR["prata"]))
        P.append(cilindro(soma(B, (0, -0.13, 0)), soma(soma(H, (0, -0.10, 0)), vez(d, -0.10)), 0.026, n=10,
                          cor=COR["escuro"]))
        for k in (-1, 1):
            lado = vez(perp, k)
            painel(P, braco, COR["grafite"], soma(soma(B, vez(d, 0.22)), vez(perp, k * 0.111)), lado, UP, 0.26, 0.10)
            for t in (0.12, 0.85):
                parafuso(P, braco, soma(soma(B, vez(d, 0.44 * t)), vez(perp, k * 0.111)), lado, r=0.014, cor=COR["prata"])
    # o quadril
    quadril = cilindro(soma(H, vez(perp, -0.15)), soma(H, vez(perp, 0.15)), 0.15, n=20, cor=COR["grafite"], vies=0.5)
    P.append(quadril)
    for k in (-1, 1):
        disco_junta(P, soma(H, vez(perp, k * 0.15)), vez(perp, k), 0.10, host=quadril)
    # a coxa: a chapa branca, a faixa laranja, o painel em relevo por fora, os rebaixos dos lados e o atuador do joelho
    ps.no("Coxa_" + ida, "Quadril_" + ida, H)
    e1 = norm(menos(K, H))
    L1 = math.sqrt(ponto(menos(K, H), menos(K, H)))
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
    a1 = soma(soma(K, vez(u1, -0.19)), vez(e1, -0.22))
    P.append(cilindro(a0, a1, 0.04, n=12, cor=COR["grafite"]))
    P.append(cilindro(soma(a0, vez(menos(a1, a0), 0.55)), a1, 0.022, n=10, cor=COR["prata"]))
    # ---- a canela
    e2 = norm(menos(A, K))
    L2 = math.sqrt(ponto(menos(A, K), menos(A, K)))
    u = norm(menos(d, vez(e2, ponto(d, e2))))
    cima = vez(e2, -1.0)

    def em(t, fora=0.0, lado=0.0):
        return soma(soma(soma(K, vez(e2, L2 * t)), vez(u, fora)), vez(perp, lado))

    def bl(t0, o0, a0, b0, t1, o1, a1, b1, ch, cor, **kw):
        return bloco(em(t0, o0), em(t1, o1), e2, u, a0, b0, a1, b1, ch=ch, cor=cor, **kw)
    # o osso grafite por dentro, com as costelas, o pistão e a mangueira
    ps.no("Canela_" + ida, "Coxa_" + ida, K)
    osso = bl(0.04, -0.215, 0.075, 0.12, 0.93, -0.19, 0.07, 0.11, 0.025, COR["grafite"], vies=0.2)
    P.append(osso)
    for t in (0.22, 0.38, 0.54, 0.70):
        for k in (-1, 1):
            cola(P, chapa(em(t, -0.21, k * 0.121), vez(perp, k), cima, 0.13, 0.035, cor=COR["escuro"]), osso, vez(perp, k), False)
    # (o pistão vai da coxa à canela: andando, ele estica de 0,83 a 1,8 vez o parado)
    pistao(P, ida, 0, soma(soma(H, vez(d, 0.10)), (0, -0.14, 0)), "Coxa_" + ida, em(0.86, -0.27), "Canela_" + ida,
           perp, 0.80, 0.046, 0.036, 0.026)
    P.append(cilindro(em(0.06, -0.29, 0.10), em(0.88, -0.27, 0.10), 0.016, n=8, cor=COR["escuro"]))
    # a armadura de cima (mais grossa), o degrau e a de baixo (recuada)
    canela = bl(0.02, 0.03, 0.20, 0.17, 0.50, 0.03, 0.215, 0.18, 0.05, casco, vies=0.6, tag=tag, ancora=em(0.30, 0.27))
    degrau = bl(0.50, 0.03, 0.215, 0.18, 0.545, -0.005, 0.19, 0.165, 0.045, casco, vies=0.6)
    bota = bl(0.545, -0.005, 0.19, 0.165, 0.87, -0.005, 0.20, 0.17, 0.045, casco, vies=0.6)
    P += [canela, degrau, bota]
    # a armadura de cima: o painel em relevo na frente com a placa laranja, os rebaixos dos lados, o sulco, parafusos
    rel = painel(P, canela, casco, em(0.27, 0.25), u, cima, 0.25, 0.34, nivel=1)
    pl = cola(P, chapa(em(0.20, 0.256), u, cima, 0.12, 0.09, esp=0.008, cor=COR["laranja"]), rel, u)
    for tt in (0.175, 0.225):
        for k in (-1, 1):
            parafuso(P, pl, soma(em(tt, 0.261), vez(perp, k * 0.045)), u, r=0.010)
    for tt, k in ((0.05, -1), (0.05, 1), (0.46, -1), (0.46, 1)):
        parafuso(P, canela, soma(em(tt, 0.236 + 0.03 * tt), vez(perp, k * 0.14)), u, r=0.012, cor=COR["prata"])
    for k in (-1, 1):
        lado = vez(perp, k)
        painel(P, canela, casco, em(0.29, 0.02, k * 0.177), lado, cima, 0.24, 0.32, nivel=-1)
        sulco(P, canela, casco, em(0.06, 0.17, k * 0.175), em(0.47, 0.17, k * 0.179), lado, vez(u, -1))
        pl = cola(P, chapa(em(0.30, 0.02, k * 0.179), lado, cima, 0.11, 0.10, esp=0.008, cor=COR["laranja"]), canela, lado)
        for tt in (0.275, 0.325):
            parafuso(P, pl, soma(em(tt, 0.02, k * 0.184), vez(u, 0.04)), lado, r=0.010)
    # a armadura de baixo: o sulco que desce na frente, a placa laranja, os rebaixos com respiros dos lados
    sulco(P, bota, casco, em(0.56, 0.192, -0.06), em(0.85, 0.198, -0.06), u, perp)
    pl = cola(P, chapa(em(0.66, 0.196, 0.06), u, cima, 0.08, 0.10, esp=0.008, cor=COR["laranja"]), bota, u)
    for tt in (0.64, 0.68):
        parafuso(P, pl, em(tt, 0.201, 0.06), u, r=0.010)
    for k in (-1, 1):
        lado = vez(perp, k)
        reb = painel(P, bota, casco, em(0.70, 0.0, k * 0.170), lado, cima, 0.24, 0.30, nivel=-1)
        fendas(P, reb, em(0.72, 0.0, k * 0.173), lado, vez(u, 1), k=4, comp=0.16, passo=0.045, larg=0.016)
        for tt in (0.58, 0.84):
            parafuso(P, bota, em(tt, -0.15, k * 0.170), lado, r=0.012)
    # o joelho em cima da canela, com os discos laranja dos dois lados
    joelho = cola(P, cilindro(soma(K, vez(perp, -0.19)), soma(K, vez(perp, 0.19)), 0.18, n=22, cor=COR["grafite"]), canela, None)
    for k in (-1, 1):
        disco_junta(P, soma(K, vez(perp, k * 0.19)), vez(perp, k), 0.125, host=joelho)
    # a biqueira por cima do tornozelo, aberta para fora embaixo, com a faixa laranja
    biq = bloco(em(0.79, 0.15), em(0.985, 0.215), e2, u, 0.065, 0.155, 0.065, 0.155, ch=0.025, cor=casco, vies=0.62)
    P.append(biq)
    cola(P, chapa(em(0.935, 0.281), u, cima, 0.31, 0.035, esp=0.006, cor=COR["laranja"]), biq, u)
    sulco(P, biq, casco, em(0.82, 0.217, -0.155), em(0.82, 0.217, 0.155), u, vez(cima, -1))
    # o tornozelo: o cubo escuro com o aro prata, como no rascunho
    tz = em(1.0, 0.0)
    tornozelo = cilindro(soma(tz, vez(perp, -0.175)), soma(tz, vez(perp, 0.175)), 0.115, n=20, cor=COR["grafite"], vies=0.4)
    P.append(tornozelo)
    for k in (-1, 1):
        lado = vez(perp, k)
        f = soma(tz, vez(perp, k * 0.175))
        aro = cola(P, cilindro(f, soma(f, vez(lado, 0.008)), 0.105, n=20, cor=COR["prata"]), tornozelo, lado, False)
        f2 = soma(f, vez(lado, 0.008))
        cola(P, cilindro(f2, soma(f2, vez(lado, 0.004)), 0.078, n=20, cor=COR["escuro"]), aro, lado, False)
        f3 = soma(f2, vez(lado, 0.004))
        cola(P, cilindro(f3, soma(f3, vez(lado, 0.006)), 0.034, n=14, cor=COR["laranja"]), aro, lado, False)
    # ---- o pé: a sapata de pouso
    F = (A[0], 0.0, A[2])
    yh = 0.17  # a dobradiça em cima da sapata

    def chao(x, y=0.0, z=0.0):
        return soma(soma(soma(F, vez(d, x)), (0, y, 0)), vez(perp, z))
    # a perna curta do tornozelo à dobradiça
    ps.no("Pe_" + ida, "Canela_" + ida, A)
    P.append(viga(tz, chao(0.0, yh + 0.02), d, 0.06, 0.085, ch=0.02, cor=COR["grafite"], vies=0.3))
    # a sola escura em três gomos: o meio reto e as duas pontas subindo
    sola = bloco(chao(-0.20, 0.04), chao(0.20, 0.04), d, UP, 0.035, 0.23, ch=0.015, cor=COR["escuro"])
    P.append(sola)
    for k in (-1, 1):
        ponta = bloco(chao(k * 0.20, 0.04), chao(k * 0.37, 0.095), vez(d, k), UP, 0.035, 0.23, 0.026, 0.20, ch=0.012,
                      cor=COR["escuro"])
        P.append(ponta)
        cola(P, bloco(chao(k * 0.355, 0.090), chao(k * 0.385, 0.100), vez(d, k), UP, 0.027, 0.20, ch=0.01,
                      cor=COR["laranja"]), ponta, None)
    # a chapa grafite de cima, também curvada, e os cravos dos lados da sola
    topo = bloco(chao(-0.15, 0.105), chao(0.15, 0.105), d, UP, 0.032, 0.18, ch=0.014, cor=COR["grafite"])
    P.append(topo)
    for k in (-1, 1):
        P.append(bloco(chao(k * 0.15, 0.105), chao(k * 0.29, 0.145), vez(d, k), UP, 0.032, 0.18, 0.024, 0.16, ch=0.012,
                       cor=COR["grafite"]))
        lado = vez(perp, k)
        fendas(P, sola, chao(0.0, 0.04, k * 0.231), lado, UP, k=7, comp=0.03, passo=0.055, larg=0.022)
        sulco(P, topo, COR["grafite"], chao(-0.14, 0.105, k * 0.181), chao(0.14, 0.105, k * 0.181), lado, UP)
        for x in (-0.11, 0.11):
            parafuso(P, topo, chao(x, 0.09, k * 0.181), lado, r=0.011, cor=COR["prata"])
    # a dobradiça: o bloco, o pino com as tampas laranja
    dob = bloco(chao(0.0, 0.13), chao(0.0, yh + 0.03), UP, d, 0.09, 0.075, 0.07, 0.065, ch=0.02, cor=COR["grafite"])
    P.append(dob)
    pino = cilindro(chao(0.0, yh, -0.10), chao(0.0, yh, 0.10), 0.042, n=14, cor=COR["escuro"])
    P.append(pino)
    for k in (-1, 1):
        f = chao(0.0, yh, k * 0.10)
        cola(P, cilindro(f, soma(f, vez(perp, k * 0.01)), 0.046, n=14, cor=COR["laranja"]), pino, vez(perp, k), False)
    # os dois amortecedores: da biqueira até a ponta de fora e do osso até a ponta de dentro
    # (cada amortecedor vai da canela ao pé: andando, de 0,63 a 1,16 vez o parado)
    for i, (q0, q1) in enumerate(((em(0.84, 0.25), chao(0.28, 0.16)), (em(0.86, -0.22), chao(-0.28, 0.16)))):
        pistao(P, ida, i + 1, q0, "Canela_" + ida, q1, "Pe_" + ida, perp, 0.60, 0.032, 0.024, 0.017, colar=True)
        for q, nome in ((q0, "Canela_"), (q1, "Pe_")):
            ps.no(nome + ida)
            P.append(cilindro(soma(q, vez(perp, -0.035)), soma(q, vez(perp, 0.035)), 0.026, n=10, cor=COR["laranja"]))
    ps.volta(ant)
    return P


# ---------------------------------------------------------------- os destacáveis dos flancos


def presilhas(P, s, zc, cor="grafite"):
    for dy in (-0.075, 0.075):
        P.append(caixa((s * 0.575, Y_BAIA + dy, zc), (0.06, 0.045, 0.10), cor=COR[cor]))


def apoio(P, s, zc, tag=None):
    """Um drone de apoio guardado na baia da frente do flanco: o drone padrão B (tools/destacavel.py) com os braços
    dobrados, deitado de lado, a barriga com a arma para o casco e o dorso para fora."""
    import destacavel as dv
    c = (s * 0.75, 1.86, zc)  # o meio do drone: onde o drone do jogo pousa e decola
    ant = ps.no("Apoio_" + ("D" if s > 0 else "E"), "Casco", c)
    F = dv.Ref(c, 1.0, ey=(s, 0, 0), ez=Z)
    e0 = dv.drone_b(P, F, voa=False)
    dv.arma(P, F, e0)
    ps.volta(ant)


def aranha(P, zc, tag=None):
    """A aranha de guarda A (tools/destacavel.py), dobrada na baia de trás do flanco direito, virada para trás: as seis
    patas recolhidas contra o casco."""
    import destacavel as dv
    c = (0.80, 1.70, zc)  # o meio do corpo: onde a aranha do jogo desce e sobe
    ant = ps.no("Aranha", "Casco", c)
    F = dv.Ref(c, 1.0, ey=X, ez=(0, 0, -1))
    dv.aranha_a(P, F, pose="guarda")
    ps.volta(ant)


def minas(P, zc, tag=None):
    """O tambor das minas no flanco esquerdo: seis bolsos na face, as faixas de perigo e a calha que desce."""
    presilhas(P, -1, zc)
    yc = Y_BAIA
    ant = ps.no("Tambor", "Casco", (-0.67, yc, zc))
    ps.marca("Minas_Saida", "Tambor", (-0.63, 1.26, zc))
    P.append(viga((-0.63, yc - 0.12, zc), (-0.63, 1.30, zc), X, 0.04, 0.065, cor=COR["grafite"]))
    P.append(caixa((-0.63, 1.29, zc), (0.10, 0.02, 0.15), cor=COR["laranja"]))
    tambor = cilindro((-0.60, yc, zc), (-0.74, yc, zc), 0.17, n=22, cor=COR["grafite"], tag=tag,
                      ancora=(-0.78, yc + 0.20, zc + 0.10))
    P.append(tambor)
    for x0 in (-0.615, -0.70):
        P.append(cilindro((x0, yc, zc), (x0 - 0.025, yc, zc), 0.174, n=22, cor=COR["laranja"]))
    face = cilindro((-0.74, yc, zc), (-0.745, yc, zc), 0.15, n=22, cor=COR["grafite"])
    P.append(face)
    for k in range(6):
        a = 2 * math.pi * k / 6
        q = (-0.745, yc + 0.092 * math.sin(a), zc + 0.092 * math.cos(a))
        cola(P, cilindro(q, soma(q, (-0.004, 0, 0)), 0.036, n=14, cor=COR["furo"]), face, (-1, 0, 0), False)
        cola(P, cilindro(soma(q, (-0.004, 0, 0)), soma(q, (-0.008, 0, 0)), 0.018, n=10, cor=COR["laranja"]), face, (-1, 0, 0), False)
    cola(P, cilindro((-0.745, yc, zc), (-0.752, yc, zc), 0.035, n=14, cor=COR["prata"]), face, (-1, 0, 0), False)
    ps.volta(ant)


# ---------------------------------------------------------------- a sonda


def corpo_w(y):
    return 0.52 + (y - Y_FLANCO0) / (Y_FLANCO1 - Y_FLANCO0) * 0.03


def corpo_zf(y):
    return 0.98 + ESTICA + (y - Y_FLANCO0) / (Y_FLANCO1 - Y_FLANCO0) * 0.04


def corpo_zb(y):
    return -0.98 - ESTICA - (y - Y_FLANCO0) / (Y_FLANCO1 - Y_FLANCO0) * 0.06


def encaixe(P, em_casa, mente, zm, yc=1.67):
    """O encaixe octogonal da mente no peito (a moldura com oito parafusos, o fundo que acende com o drone fora) e o
    drone em casa; `zm` é onde o drone encosta, a face do peito."""
    moldura = cilindro((0, yc, zm + 0.01), (0, yc, zm + 0.07), 0.335, n=8, fase=math.pi / 8, cor=COR["grafite"])
    P.append(moldura)
    for k in range(8):
        a = math.pi / 8 + 2 * math.pi * k / 8
        parafuso(P, moldura, (0.305 * math.cos(a), yc + 0.305 * math.sin(a), zm + 0.07), Z, r=0.014, cor=COR["prata"])
    ps.marca("Doca_Mente", "Casco", (0.0, yc, zm))
    ps.no("Encaixe_Luz", "Casco", (0.0, yc, zm + 0.07))
    P.append(cilindro((0, yc, zm + 0.07), (0, yc, zm + 0.075), 0.285, n=8, fase=math.pi / 8,
                      cor=COR["escuro"] if em_casa else COR["mente"], emite=not em_casa, tag=None if em_casa else 1,
                      ancora=(0.0, yc, zm + 0.08)))
    P[-1].mat = "encaixe"  # o jogo acende o fundo do encaixe com o drone fora
    ps.no("Casco")
    if em_casa and not ps.EXPORTANDO:
        dr = (mente or drone)((0, yc, zm), doca=True)
        dr[0].tag, dr[0].ancora = 1, (0.0, yc + 0.22, zm + 0.12)
        P += dr


def corpo_atual(P, tem, em_casa, mente):
    """O corpo de hoje: a caixa de quinas chanfradas, mais estreita embaixo, com a faixa grafite das juntas nos flancos,
    as baias marcadas, o encaixe da mente e os faróis no peito, os respiros e as chapas laranja nas costas."""
    E = ESTICA
    # o corpo: baixo e alto, de quinas chanfradas, mais estreito embaixo
    aneis = [anel_ret(Y_BARRIGA, 0.40, -0.80 - E, 0.80 + E, 0.10), anel_ret(Y_FLANCO0, 0.52, -0.98 - E, 0.98 + E, 0.13),
             anel_ret(Y_FLANCO1, 0.55, -1.04 - E, 1.02 + E, 0.14), anel_ret(Y_TETO, 0.48, -0.88 - E, 0.86 + E, 0.12)]
    corpo = Peca(loft(aneis), COR["casco"])
    P.append(corpo)
    P.append(caixa((0, Y_BARRIGA - 0.015, 0.0), (0.66, 0.03, 1.40 + 2 * E), cor=COR["grafite"]))  # a chapa da barriga
    # os flancos: a faixa grafite das juntas, as baias marcadas e os respiros de baixo
    for s in (-1, 1):
        lado = (s, 0, 0)
        faixa = caixa((s * 0.54, Y_QUADRIL, -0.01), (0.03, 0.18, 1.84 + 2 * E), cor=COR["grafite"])
        P.append(faixa)
        for zq in (-BAIAS, BAIAS):
            fendas(P, faixa, (s * 0.556, Y_QUADRIL, zq), lado, Z, k=3, comp=0.22, passo=0.05, larg=0.014)
        for zc in (-BAIAS, BAIAS):
            if s > 0 and zc < 0:  # a da aranha: o vão entre os tambores
                y0, y1, h = 1.40, 2.02, 0.33
            else:
                y0, y1, h = 1.73, 2.01, 0.235
            z0, z1 = zc - h, zc + h
            for y in (y0, y1):
                friso(P, corpo, (s * (corpo_w(y) + 0.002), y, z0), (s * (corpo_w(y) + 0.002), y, z1), lado, larg=0.016,
                      cor=COR["laranja"])
            for z in (z0, z1):
                friso(P, corpo, (s * (corpo_w(y0) + 0.002), y0, z), (s * (corpo_w(y1) + 0.002), y1, z), lado, larg=0.016,
                      cor=COR["laranja"])
        for z in (-0.86 - E, -0.43 - E / 2, 0.0, 0.43 + E / 2, 0.86 + E):
            friso(P, corpo, (s * (corpo_w(1.36) + 0.002), 1.36, z), (s * (corpo_w(1.52) + 0.002), 1.52, z), lado)
        for zq in (-BAIAS, BAIAS):
            fendas(P, corpo, (s * (corpo_w(1.43) + 0.002), 1.43, zq), lado, Z, k=3, comp=0.30, passo=0.04, larg=0.016)
        for z in (-0.86 - E, 0.86 + E):
            parafuso(P, corpo, (s * (corpo_w(1.86) + 0.002), 1.86, z), lado)
    # o peito: o encaixe octogonal da mente, com os parafusos
    encaixe(P, em_casa, mente, 0.98 + E)
    # os faróis do peito e os parafusos dos cantos
    for s in (-1, 1):
        y = 1.92
        P.append(caixa((s * 0.36, y, corpo_zf(y) + 0.012), (0.11, 0.055, 0.025), cor=COR["escuro"]))
        P.append(caixa((s * 0.36, y, corpo_zf(y) + 0.026), (0.085, 0.032, 0.006), cor=COR["farol"], emite=True))
        ps.marca("Farol_" + ("D" if s > 0 else "E"), "Casco", (s * 0.36, y, corpo_zf(y) + 0.035))
        for y in (1.40, 1.80):
            parafuso(P, corpo, (s * 0.38, y, corpo_zf(y) + 0.002), Z)
        friso(P, corpo, (s * 0.24, 1.36, corpo_zf(1.36) + 0.002), (s * 0.24, 1.40, corpo_zf(1.40) + 0.002), Z)
    # as costas: os respiros do rascunho embaixo; em cima, as chapas laranja ou os morteiros
    for s in (-1, 1):
        y = 1.48
        grade = caixa((s * 0.20, y, corpo_zb(y) - 0.02), (0.32, 0.22, 0.04), cor=COR["escuro"])
        P.append(grade)
        for k in range(4):
            cola(P, caixa((s * 0.20, y - 0.075 + 0.05 * k, corpo_zb(y) - 0.042), (0.27, 0.018, 0.004), cor=COR["grafite"]),
                 grade, (0, 0, -1), False)
        if not tem("morteiro"):
            y = 1.84 + TORRE_SOBE
            ps.no("Costas_Chapas", "Casco", (0.0, y, corpo_zb(y)))
            chapa = caixa((s * 0.21, y, corpo_zb(y) - 0.012), (0.34, 0.24, 0.025), cor=COR["prata"])
            P.append(chapa)
            for k in range(3):
                cola(P, caixa((s * (0.21 + 0.09 * (k - 1)), y, corpo_zb(y) - 0.026), (0.03, 0.13, 0.004), cor=COR["laranja"]),
                     chapa, (0, 0, -1), False)
            ps.no("Casco")
        parafuso(P, corpo, (s * 0.42, 1.66, corpo_zb(1.66) - 0.002), (0, 0, -1))


# ---------------------------------------------------------------- o corpo A (escolhido) e as peças dele


QUADRIS = (1.30, 0.0, -1.30)  # z dos quadris (frente, meio, trás)


def baias(P, host, w_de):
    """As molduras laranja das baias dos destacáveis nos flancos (como hoje)."""
    for s in (-1, 1):
        lado = (s, 0, 0)
        for zc in (-BAIAS, BAIAS):
            if s > 0 and zc < 0:  # a da aranha: o vão entre os tambores
                y0, y1, h = 1.40, 2.02, 0.33
            else:
                y0, y1, h = 1.73, 2.01, 0.235
            z0, z1 = zc - h, zc + h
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
    y = 1.84 + TORRE_SOBE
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


def corpo_a(P, tem, em_casa, mente):
    """O corpo A, a armadura em níveis (escolha dele, VISUAL-SONDA §10): a caixa vestida como as pernas, com o cinto
    de armadura em cima, as casas rebaixadas dos tambores dos quadris, a testa inclinada com os faróis, o convés e o
    colar no teto e a escotilha listrada da sonda antiga nas costas."""
    E = ESTICA
    aneis = [anel_ret(Y_BARRIGA, 0.40, -0.80 - E, 0.80 + E, 0.10), anel_ret(Y_FLANCO0, 0.52, -0.98 - E, 0.98 + E, 0.13),
             anel_ret(Y_FLANCO1, 0.55, -1.04 - E, 1.02 + E, 0.14), anel_ret(Y_TETO, 0.48, -0.88 - E, 0.86 + E, 0.12)]
    corpo = Peca(loft(aneis), COR["casco"])
    P.append(corpo)
    P.append(caixa((0, Y_BARRIGA - 0.015, 0.0), (0.66, 0.03, 1.40 + 2 * E), cor=COR["grafite"]))
    w, zf, zb = corpo_w, corpo_zf, corpo_zb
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
    if not BOLA:  # o assento da torre de antes (na bola, nada de anel embaixo, o rascunho dele)
        P.append(cilindro((0, Y_TETO, TORRE_Z), (0, Y_TETO + 0.012, TORRE_Z), 0.58, n=32, cor=COR["grafite"]))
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


# ---------------------------------------------------------------- o corpo B, ombros blindados (VISUAL-SONDA §13)
# a escolha dele na folha tools/recon02_corpo2.py (relatório §204/§205): a linguagem da imagem que ele mandou, a casca
# clara chanfrada sobre a saia grafite, e os ombros blindados em volta dos tambores do meio




def engrenagem(P, c, eixo, r_, dentes=14, esp=0.035, cor="laranja"):
    """Uma engrenagem de pé no flanco: o disco com os dentes, o cubo grafite e os parafusos."""
    e = norm(eixo)
    disco = cilindro(c, soma(c, vez(e, esp)), r_, n=28, cor=COR[cor])
    P.append(disco)
    _, u, v = ps.base_de(e)
    meio = soma(c, vez(e, esp / 2))
    for k in range(dentes):
        a = 2 * math.pi * (k + 0.5) / dentes
        d = soma(vez(u, math.cos(a)), vez(v, math.sin(a)))
        P.append(viga(soma(meio, vez(d, r_ - 0.01)), soma(meio, vez(d, r_ + 0.045)), e, esp / 2, 0.026, cor=COR[cor]))
    face = soma(c, vez(e, esp))
    cola(P, cilindro(face, soma(face, vez(e, 0.02)), r_ * 0.36, n=16, cor=COR["grafite"]), disco, e, False)
    for k in range(6):
        a = 2 * math.pi * k / 6
        q = soma(face, soma(vez(u, r_ * 0.62 * math.cos(a)), vez(v, r_ * 0.62 * math.sin(a))))
        cola(P, cilindro(q, soma(q, vez(e, 0.004)), r_ * 0.12, n=10, cor=COR["escuro"]), disco, e, False)
    return disco


def moldura_redonda(P, c, eixo, r_):
    """A moldura redonda de um encaixe de pata: o aro laranja atrás e o aro grafite com os parafusos na frente."""
    e = norm(eixo)
    P.append(cilindro(c, soma(c, vez(e, 0.02)), r_ + 0.035, n=32, cor=COR["laranja"]))
    aro = cilindro(soma(c, vez(e, 0.02)), soma(c, vez(e, 0.05)), r_, n=32, cor=COR["grafite"])
    P.append(aro)
    _, u, v = ps.base_de(e)
    f = soma(c, vez(e, 0.05))
    for k in range(10):
        a = 2 * math.pi * (k + 0.5) / 10
        parafuso(P, aro, soma(f, soma(vez(u, r_ * 0.86 * math.cos(a)), vez(v, r_ * 0.86 * math.sin(a)))), e, r=0.013,
                 cor=COR["prata"])
    return aro


def mangueira(P, pts, r_=0.026, cor="laranja"):
    """Uma mangueira pelos pontos `pts`, com as curvas redondas e as pontas grafite."""
    for a, b in zip(pts, pts[1:]):
        P.append(cilindro(a, b, r_, n=10, cor=COR[cor]))
    for q in pts[1:-1]:
        P.append(esfera(q, r_ * 1.02, n=10, m=5, cor=COR[cor]))
    for q, d in ((pts[0], norm(ps.menos(pts[1], pts[0]))), (pts[-1], norm(ps.menos(pts[-2], pts[-1])))):
        P.append(cilindro(q, soma(q, vez(d, 0.05)), r_ * 1.45, n=10, cor=COR["grafite"]))


def alca(P, p0, p1, nm, alto=0.05, cor="laranja"):
    """Uma alça de içar: dois pés e a barra, saindo da face de normal `nm`."""
    nm = norm(nm)
    q0, q1 = soma(p0, vez(nm, alto)), soma(p1, vez(nm, alto))
    for a, b in ((p0, q0), (q0, q1), (q1, p1)):
        P.append(cilindro(a, b, 0.011, n=8, cor=COR[cor]))


def grade(P, host, c, nm, eu, w, h, malha="laranja", k=(4, 5)):
    """Uma grade de ventilação: o fundo escuro, a moldura grafite e a malha (`k`: linhas e colunas)."""
    nm, eu = norm(nm), norm(eu)
    lado = norm(cruz(eu, nm))
    fundo = chapa(c, nm, eu, w, h, esp=0.012, cor=COR["escuro"])
    if host is not None:
        cola(P, fundo, host, nm)
    else:
        P.append(fundo)
    f = soma(c, vez(nm, 0.008))
    for i in range(k[0]):
        y = -h / 2 + (i + 1) * h / (k[0] + 1)
        a = soma(soma(f, vez(eu, y)), vez(lado, -w / 2))
        cola(P, viga(a, soma(a, vez(lado, w)), nm, 0.004, 0.006, cor=COR[malha]), fundo, nm, False)
    for i in range(k[1]):
        x = -w / 2 + (i + 1) * w / (k[1] + 1)
        a = soma(soma(f, vez(lado, x)), vez(eu, -h / 2))
        cola(P, viga(a, soma(a, vez(eu, h)), nm, 0.004, 0.006, cor=COR[malha]), fundo, nm, False)
    for s in (-1, 1):
        cola(P, chapa(soma(f, vez(eu, s * h / 2)), nm, eu, w + 0.03, 0.025, esp=0.012, cor=COR["grafite"]), fundo, nm,
             False)
        cola(P, chapa(soma(f, vez(lado, s * w / 2)), nm, eu, 0.025, h, esp=0.012, cor=COR["grafite"]), fundo, nm, False)
    return fundo


def respiro(P, host, c, nm, eu, w, h, k=4):
    """Um respiro escuro: o rebaixo preto com as lâminas grafite deitadas."""
    nm, eu = norm(nm), norm(eu)
    lado = norm(cruz(eu, nm))
    fundo = cola(P, chapa(c, nm, eu, w, h, esp=0.01, cor=COR["furo"]), host, nm)
    for i in range(k):
        y = -h / 2 + (i + 0.5) * h / k
        q = soma(soma(c, vez(eu, y)), vez(nm, 0.006))
        cola(P, viga(soma(q, vez(lado, -w * 0.45)), soma(q, vez(lado, w * 0.45)), nm, 0.004, h / k * 0.28,
                     cor=COR["grafite"]), fundo, nm, False)
    return fundo


def placa(P, host, c, nm, eu, w, h, cantos=True, rebites=True):
    """Uma placa de armadura em relevo com as cantoneiras laranja e os rebites (as placas do teto da imagem)."""
    nm, eu = norm(nm), norm(eu)
    lado = norm(cruz(eu, nm))
    base = painel(P, host, COR["casco"], c, nm, eu, w, h, nivel=1)
    f = soma(c, vez(nm, 0.005))
    for sx in (-1, 1):
        for sy in (-1, 1):
            q = soma(soma(f, vez(lado, sx * (w / 2 - 0.035))), vez(eu, sy * (h / 2 - 0.035)))
            if cantos:
                cola(P, chapa(soma(q, vez(lado, -sx * 0.0)), nm, eu, 0.07, 0.016, esp=0.005, cor=COR["laranja"]), base,
                     nm, False)
                cola(P, chapa(soma(q, vez(eu, -sy * 0.027)), nm, eu, 0.016, 0.07, esp=0.005, cor=COR["laranja"]), base,
                     nm, False)
            if rebites:
                parafuso(P, base, soma(soma(q, vez(lado, -sx * 0.035)), vez(eu, -sy * 0.035)), nm, r=0.011)
    return base


def trapezio(ys, xi, xo, zi, zo, s):
    """Os anéis de um ombro: na planta, a base de `xi` (de -zi a +zi) e a face de fora em `xo` (de -zo a +zo); `ys`
    são (y, recuo da face de fora) de baixo para cima."""
    aneis = []
    for y, rec in ys:
        x1 = xo - rec
        aneis.append([(s * xi, y, -zi), (s * x1, y, -zo), (s * x1, y, zo), (s * xi, y, zi)])
    return aneis


# (as partes comuns, também do caminho A da folha)


def flancos_mecanicos(P, s, x_casca, saia_w, engrenagem_meio=True, molduras=True):
    """Os encaixes das patas no flanco `s`: as molduras redondas atrás dos tambores da frente e de trás, a engrenagem
    atrás do tambor do meio e, rentes à saia (`saia_w(y)`), as mangueiras laranja entre eles e o conduíte blindado."""
    lado = (s, 0, 0)
    for zq in (QUADRIS[0], QUADRIS[2]) if molduras else ():
        moldura_redonda(P, (s * (x_casca - 0.03), 1.60, zq), lado, 0.30)
    if engrenagem_meio:
        engrenagem(P, (s * (x_casca - 0.02), 1.60, 0.0), lado, 0.27)
    for zs in (1, -1):
        mangueira(P, [(s * (saia_w(1.38) + 0.03), 1.38, zs * 1.02), (s * (saia_w(1.31) + 0.03), 1.31, zs * 0.86),
                      (s * (saia_w(1.31) + 0.03), 1.31, zs * 0.42), (s * (saia_w(1.38) + 0.03), 1.38, zs * 0.30)])
    # o conduíte blindado: o tubo grafite com as braçadeiras
    y = 1.25
    x = s * (saia_w(y) + 0.036)
    P.append(cilindro((x, y, -1.0), (x, y, 1.0), 0.035, n=12, cor=COR["grafite"]))
    for z in (-0.8, -0.45, 0.45, 0.8):
        P.append(caixa((x, y, z), (0.09, 0.09, 0.04), cor=COR["escuro"]))


def frente_imagem(P, em_casa, mente, zf_de, r_oct=0.43, x_farol=0.30, w_testa=0.56, yt=2.33):
    """A frente da imagem: o encaixe da mente numa caixa octogonal grafite embaixo, os dois faróis em cima dele com a
    fenda no meio e, na testa chanfrada, a chapa com as lâminas."""
    zf = zf_de(1.9)
    caixa_oct = cilindro((0, 1.64, zf - 0.02), (0, 1.64, zf + 0.03), r_oct, n=8, fase=math.pi / 8, cor=COR["grafite"])
    P.append(caixa_oct)
    encaixe(P, em_casa, mente, zf + 0.02, yc=1.64)
    for s in (-1, 1):
        farol(P, s, (s * x_farol, 2.13, zf_de(2.13) + 0.03), Z, UP)
    P.append(caixa((0, 2.13, zf_de(2.13) + 0.012), (0.20, 0.035, 0.02), cor=COR["escuro"]))
    nt = norm((0.0, 1.0, 1.0))
    c = soma((0, yt, zf_de(yt)), vez(nt, 0.012))
    testa = chapa(c, nt, UP, w_testa, 0.18, esp=0.02, cor=COR["casco"])
    P.append(testa)
    fendas(P, testa, soma(c, vez(nt, 0.011)), nt, X, k=4, comp=w_testa * 0.6, passo=0.035, larg=0.014)


def costas_imagem(P, casca, tem, zb, zb_de):
    """As costas da imagem: as duas grades laranja em cima (onde encaixam os morteiros), o bloco grafite
    das mangueiras no meio, o respiro preto de baixo à esquerda e a caixa de serviço à direita (a assimetria)."""
    nb = (0, 0, -1)
    if not tem("morteiro"):  # as grades no lugar das chapas de hoje: o jogo as troca pelos morteiros
        ps.no("Costas_Chapas", "Casco", (0.0, 2.12, zb_de(2.12)))
        for s in (-1, 1):
            grade(P, casca, (s * 0.22, 2.12, zb_de(2.12) - 0.008), nb, UP, 0.30, 0.17)
        ps.no("Casco")
    bloco = caixa((0, 1.78, zb - 0.04), (0.44, 0.30, 0.08), cor=COR["grafite"])
    P.append(bloco)
    for k in range(3):
        cola(P, caixa((-0.12 + 0.12 * k, 1.78, zb - 0.082), (0.07, 0.16, 0.006), cor=COR["escuro"]), bloco, nb, False)
    for s in (-1, 1):
        # (abaixo da mochila dos morteiros, que desce até 1,96)
        mangueira(P, [(s * 0.16, 1.91, zb - 0.06), (s * 0.27, 1.91, zb - 0.07), (s * 0.31, 1.82, zb - 0.02)], r_=0.022)
    respiro(P, casca, (-0.24, 1.42, zb_de(1.42) - 0.006), nb, UP, 0.32, 0.16)
    # a caixa de serviço reforçada, atrás à direita: grafite, com a tampa clara, a alça e as presilhas
    serv = caixa((0.25, 1.46, zb - 0.07), (0.38, 0.28, 0.16), cor=COR["grafite"])
    P.append(serv)
    tampa = caixa((0.25, 1.46, zb - 0.153), (0.30, 0.20, 0.012), cor=COR["casco"])
    cola(P, tampa, serv, nb, False)
    for x in (0.12, 0.38):
        cola(P, caixa((x, 1.46, zb - 0.16), (0.03, 0.08, 0.008), cor=COR["laranja"]), tampa, nb, False)
    alca(P, (0.17, 1.62, zb - 0.10), (0.33, 1.62, zb - 0.10), UP, alto=0.04)
    lanternas(P, 2.30, zb_de(2.30))


def _interp(aneis, y, i):
    for k in range(len(aneis) - 1):
        if aneis[k][0] <= y <= aneis[k + 1][0]:
            t = (y - aneis[k][0]) / (aneis[k + 1][0] - aneis[k][0])
            return aneis[k][i] + (aneis[k + 1][i] - aneis[k][i]) * t
    return aneis[-1][i] if y > aneis[-1][0] else aneis[0][i]


def corpo_imagem(P, tem, em_casa, mente, casca_aneis, saia_aneis, ombro, frente=None, engrenagem_meio=True,
                 molduras=True):
    """A casca clara chanfrada sobre a saia grafite, os ombros do meio, os flancos mecânicos, a frente e as costas da
    imagem, as placas do teto com as cantoneiras e as alças nas quinas chanfradas."""
    global ZB_COSTAS
    casca = Peca(loft([anel_ret(*a) for a in casca_aneis]), COR["casco"])
    P.append(casca)
    P.append(Peca(loft([anel_ret(*a) for a in saia_aneis]), COR["grafite"]))
    w = lambda y: _interp(casca_aneis, y, 1)  # noqa: E731
    zf = lambda y: _interp(casca_aneis, y, 3)  # noqa: E731  (anel_ret: y, w, zb, zf, chanfro)
    zb = lambda y: _interp(casca_aneis, y, 2)  # noqa: E731
    saia_w = lambda y: _interp(saia_aneis, y, 1)  # noqa: E731
    for s in (-1, 1):
        lado = (s, 0, 0)
        # as emendas e os rebites do flanco claro, a faixa laranja em cima
        for z in (-0.98, 0.98):
            sulco(P, casca, COR["casco"], (s * (w(1.7) + 0.002), 1.60, z), (s * (w(1.7) + 0.002), 2.16, z), lado, Z)
        friso(P, casca, (s * (w(2.1) + 0.002), 2.12, -1.40), (s * (w(2.1) + 0.002), 2.12, 1.40), lado, larg=0.024,
              cor=COR["laranja"])
        for z in (-1.40, -1.06, 1.06, 1.40):
            for y in (1.62, 2.04):
                parafuso(P, casca, (s * (w(y) + 0.002), y, z), lado)
        # a grade de ventilação de cima, atrás, nos dois flancos (como na imagem), acima do tambor de trás
        grade(P, casca, (s * (w(2.06) + 0.006), 2.06, -1.24), lado, UP, 0.30, 0.17)
        # as baias dos destacáveis (as molduras laranja, só na parte clara)
        for zc in (-BAIAS, BAIAS):
            for y in (1.66, 2.02):
                friso(P, casca, (s * (w(y) + 0.003), y, zc - 0.22), (s * (w(y) + 0.003), y, zc + 0.22), lado,
                      larg=0.016, cor=COR["laranja"])
        ombro(P, s, casca)
        flancos_mecanicos(P, s, w(1.6), saia_w, engrenagem_meio, molduras)
        # as alças nas quinas chanfradas do teto, longe do giro da torre
        nq = norm((s * 1.0, 1.0, 0.0))
        for z in (-1.18, 1.10):
            alca(P, (s * (w(2.33) - 0.02), 2.33, z - 0.08), (s * (w(2.33) - 0.02), 2.33, z + 0.08), nq, alto=0.045)
    # o teto: as placas da frente e de trás, baixas (a torre inclina por cima)
    placa(P, casca, (0, Y_TETO + 0.002, 1.02), UP, Z, 0.50, 0.34)
    placa(P, casca, (0, Y_TETO + 0.002, -1.06), UP, Z, 0.50, 0.34)
    frente_imagem(P, em_casa, mente, zf, **(frente or {}))
    costas_imagem(P, casca, tem, zb(1.8), zb)
    ZB_COSTAS = zb
    return casca




B_CASCA = ((1.56, 0.53, -1.42, 1.42, 0.18), (2.12, 0.55, -1.52, 1.50, 0.20), (Y_TETO, 0.38, -1.30, 1.24, 0.16))
B_SAIA = ((Y_BARRIGA, 0.36, -1.20, 1.20, 0.14), (1.58, 0.47, -1.38, 1.38, 0.20))


def ombro_b(P, s, casca):
    """O ombro blindado: alto e largo, em duas camadas (o miolo grafite e a armadura clara por cima), engolindo o tambor
    do meio; a pata sai pela face de fora, onde fica a engrenagem, e dois pistões ligam o ombro ao casco.

    No jogo (§205) as faces ficam mais para dentro que na folha (o miolo 6 cm, a armadura 10 cm) e o tambor do meio
    sai para a face do ombro (`MEIO_FORA`): a coxa dobrada da pata do meio passa por fora."""
    miolo = Peca(loft(trapezio(((1.42, 0.04), (2.28, 0.0)), 0.50, 0.80, 0.42, 0.30, s)), COR["grafite"])
    P.append(miolo)
    arm = Peca(loft(trapezio(((1.86, 0.02), (2.20, 0.0), (2.32, 0.09)), 0.52, 0.82, 0.40, 0.26, s)), COR["casco"])
    P.append(arm)
    lado = (s, 0, 0)
    painel(P, arm, COR["casco"], (s * 0.813, 2.06, 0.0), lado, UP, 0.38, 0.16, nivel=1)
    for z in (-0.15, 0.15):
        for y in (1.99, 2.13):
            parafuso(P, arm, (s * 0.816, y, z), lado)
    friso(P, arm, (s * 0.803, 1.89, -0.24), (s * 0.803, 1.89, 0.24), lado, larg=0.024, cor=COR["laranja"])
    # (a engrenagem da folha, na face de fora, saiu: o tambor do meio a atravessava, §206)
    # os pistões da saia ao ombro, na frente e atrás (por fora do miolo)
    for zs in (-1, 1):
        a = (s * 0.42, 1.40, zs * 0.47)
        b = (s * 0.70, 1.90, zs * 0.36)
        m = soma(a, vez(ps.menos(b, a), 0.55))
        P.append(cilindro(a, m, 0.032, n=12, cor=COR["grafite"]))
        P.append(cilindro(m, b, 0.016, n=10, cor=COR["prata"]))
        P.append(cilindro(soma(m, vez(norm(ps.menos(b, a)), -0.03)), m, 0.037, n=12, cor=COR["laranja"]))
    nf = norm((s * 0.14, 0.0, 0.30))
    c = (s * 0.68, 2.05, 0.325)
    P.append(cilindro(c, soma(c, vez(nf, 0.035)), 0.06, n=16, cor=COR["grafite"]))
    P.append(cilindro(soma(c, vez(nf, 0.035)), soma(c, vez(nf, 0.04)), 0.045, n=16, cor=COR["farol"], emite=True))
    alca(P, (s * 0.64, 2.325, -0.12), (s * 0.64, 2.325, 0.12), UP, alto=0.04)


def corpo_b(P, tem, em_casa, mente):
    """O corpo B, ombros blindados (a escolha dele, VISUAL-SONDA §13): a casca de quinas a 45° na planta sobre a saia,
    os encaixes redondos das patas da frente e de trás, os ombros do meio, a frente e as costas da imagem."""
    # sem os discos atrás dos tambores (as molduras redondas e a engrenagem): pareciam enfiados neles (ele, §206)
    corpo_imagem(P, tem, em_casa, mente, B_CASCA, B_SAIA, ombro_b, engrenagem_meio=False, molduras=False,
                 frente=dict(r_oct=0.38, x_farol=0.24, w_testa=0.40))


VEDACOES = True  # os anéis de vedação onde a bola nasce, no teto e embaixo da torre (o pedido dele, §206/§207)


def vedacao_bola(P, tz, lado):
    """O anel de vedação onde a bola nasce, como uma borracha por fora (o desenho dele, §207): no teto (`lado` -1, preso
    no casco) ou embaixo da torre (+1, gira e inclina com ela). Uma rosca baixa na cor dos detalhes (o laranja), justa
    na bola: a base larga (43 cm de raio, 7 cm além da bola na altura do teto, §208) sobe arredondada até a beira, que
    encosta na bola. O pé entra no teto (o teto tem 76 cm: a base sobra 5 cm de cada lado e desce por dentro das quinas
    chanfradas) ou na torre. Com a torre inclinada 20°, as duas ficam a mais de 10 cm uma da outra."""
    yc = Y_TETO + TORRE_EXTRA / 2 + 0.07  # o meio da bola
    k = lado
    # (do meio da bola, raio), de dentro para a beira: a base larga (§208), o ombro arredondado e a beira na bola
    perfil = ((0.25, 0.43), (0.155, 0.43), (0.145, 0.418), (0.138, 0.398), (0.132, 0.378))
    aneis = [ps.anel((0.0, yc + k * dy, tz), UP, r, 40) for dy, r in perfil]
    P.append(Peca(loft(aneis[::-1] if k > 0 else aneis), COR["laranja"]))  # (de baixo para cima, como os outros)


CORPO = corpo_b  # o escolhido (VISUAL-SONDA §13; antes o corpo_a, §10); as folhas das propostas trocam este
ZB_COSTAS = None  # o fundo das costas na altura y (para os morteiros); o corpo que monta põe o dele


def sonda(kit, com_drone=True, mente=None):
    P = []
    tem = kit.__contains__
    em_casa = com_drone
    global ZB_COSTAS
    ant_no = ps.no("Casco", None, (0.0, Y_QUADRIL, 0.0))
    ZB_COSTAS = corpo_zb
    CORPO(P, tem, em_casa, mente)
    # ---- a torre: a cabeça
    tz = TORRE_Z
    # a junta da torre fica no meio da bola (o vão entre o teto e a torre); sem a bola, no teto
    ps.no("Torre", "Casco", (0.0, Y_TETO + (TORRE_EXTRA / 2 + 0.07 if BOLA else 0.0), tz))
    # o pescoço curto e o anel: o corpo subiu junto com a torre, então o vão entre eles é o de antes
    if PESCOCO:
        P.append(cilindro((0, Y_TETO - 0.04, tz), (0, 2.30 + TORRE_SOBE, tz), 0.46, n=28, cor=COR["escuro"]))
        P.append(cilindro((0, Y_TETO - 0.01, tz), (0, Y_TETO + 0.04, tz), 0.49, n=28, cor=COR["grafite"]))
    if BOLA:
        # só a faixa do meio: o resto fica dentro do corpo e da torre, mesmo com ela inclinada 20° (o teto e o fundo
        # da torre cortam a bola a 17 cm do meio: asin(0,17 / 0,40) = 25°, mais os 20°)
        ps.no("Casco")
        P.append(esfera((0.0, Y_TETO + TORRE_EXTRA / 2 + 0.07, tz), BOLA_R, lat0=-52.0, lat1=52.0, n=36, m=13,
                        cor=COR["grafite"]))
        if VEDACOES:
            vedacao_bola(P, tz, -1)
            ps.no("Torre")
            vedacao_bola(P, tz, 1)
        ps.no("Torre")
    # daqui até as armas do corpo, tudo é desenhado na altura de antes e sobe TORRE_SOBE no fim (`subir`)
    i_torre, nos_torre, marcas_torre = len(P), set(ps.NOS), set(ps.MARCAS)
    torre = [anel_ret(2.28, 0.66, tz - 0.72, tz + 0.74, 0.10), anel_ret(2.62, 0.70, tz - 0.76, tz + 0.70, 0.12),
             anel_ret(2.88, 0.66, tz - 0.72, tz + 0.34, 0.12), anel_ret(2.98, 0.58, tz - 0.64, tz + 0.20, 0.10)]
    cabeca = Peca(loft(torre), COR["casco"], tag=2, ancora=(0.30, 2.95, tz - 0.30))
    P.append(cabeca)

    def zfrente(y):  # a face da frente da torre (de 2,28 a 2,62)
        return tz + 0.74 - (y - 2.28) / 0.34 * 0.04
    zf = tz + 0.745  # a face da frente na altura do vão
    # os frisos da cabeça: a frente, os lados, o teto
    for s in (-1, 1):
        friso(P, cabeca, (s * 0.29, 2.30, zfrente(2.30) + 0.003), (s * 0.29, 2.60, zfrente(2.60) + 0.003), Z)
        P.append(caixa((s * 0.56, 2.56, zfrente(2.56) + 0.01), (0.06, 0.035, 0.02), cor=COR["laranja"], emite=True))
        friso(P, cabeca, (s * 0.703, 2.64, tz - 0.74), (s * 0.703, 2.64, tz + 0.66), (s, 0, 0))
        fendas(P, cabeca, (s * 0.693, 2.45, tz - 0.62), (s, 0, 0), UP, k=4, comp=0.18, passo=0.035, larg=0.014)
        parafuso(P, cabeca, (s * 0.693, 2.34, tz - 0.70), (s, 0, 0))
        parafuso(P, cabeca, (s * 0.693, 2.56, tz - 0.70), (s, 0, 0))
    friso(P, cabeca, (-0.50, 2.981, tz - 0.22), (0.50, 2.981, tz - 0.22), UP)
    for x in (-0.46, 0.46):
        parafuso(P, cabeca, (x, 2.981, tz - 0.56), UP)
        parafuso(P, cabeca, (x, 2.981, tz + 0.10), UP)
    # a frente da torre: o vão do canhão no meio, a câmera à esquerda, o sensor à direita
    if tem("canhao"):
        ps.no("Canhao", "Torre", (0.0, 2.46, zf + 0.08))
        ps.marca("Canhao_Boca", "Canhao", (0.0, 2.46, zf + 1.66))
        manto = caixa((0, 2.46, zf + 0.08), (0.36, 0.24, 0.22), cor=COR["grafite"], tag=5, ancora=(0.0, 2.46, zf + 1.20))
        P.append(manto)
        for sx in (-1, 1):
            for sy in (-1, 1):
                parafuso(P, manto, (sx * 0.14, 2.46 + sy * 0.085, zf + 0.19), Z, r=0.015, cor=COR["prata"])
        P.append(cilindro((0, 2.46, zf + 0.19), (0, 2.46, zf + 0.72), 0.088, n=16, cor=COR["escuro"]))
        for k in range(5):
            for dx in (-0.035, 0.035):
                P.append(cilindro((dx, 2.546, zf + 0.25 + 0.10 * k), (dx, 2.551, zf + 0.25 + 0.10 * k), 0.017, n=10,
                                  cor=COR["furo"]))
        P.append(cilindro((0, 2.46, zf + 0.70), (0, 2.46, zf + 0.76), 0.096, n=16, cor=COR["prata"]))
        P.append(cilindro((0, 2.46, zf + 0.76), (0, 2.46, zf + 1.52), 0.05, n=14, cor=COR["escuro"]))
        freio = cilindro((0, 2.46, zf + 1.46), (0, 2.46, zf + 1.66), 0.085, n=8, fase=math.pi / 8, cor=COR["escuro"])
        P.append(freio)
        for sx in (-1, 1):
            for zz in (1.52, 1.60):
                cola(P, caixa((sx * 0.082, 2.46, zf + zz), (0.006, 0.05, 0.035), cor=COR["furo"]), freio, (sx, 0, 0), False)
        ps.no("Torre")
    else:
        # o vão vazio, com a borda laranja: o lugar do canhão
        ps.no("Vao", "Torre", (0.0, 2.46, zf))
        borda = caixa((0, 2.46, zf + 0.006), (0.47, 0.33, 0.012), cor=COR["laranja"], tag=5, ancora=(0.0, 2.46, zf + 0.03))
        P.append(borda)
        P.append(caixa((0, 2.46, zf + 0.016), (0.39, 0.25, 0.012), cor=COR["furo"]))
        for k in (-1, 1):
            P.append(cilindro((k * 0.10, 2.46, zf + 0.022), (k * 0.10, 2.46, zf + 0.03), 0.035, n=12, cor=COR["grafite"]))
        for sx in (-1, 1):
            for sy in (-1, 1):
                parafuso(P, borda, (sx * 0.215, 2.46 + sy * 0.145, zf + 0.012), Z, r=0.011)
        ps.no("Torre")
    P.append(cilindro((-0.44, 2.46, zf - 0.01), (-0.44, 2.46, zf + 0.06), 0.085, n=20, cor=COR["escuro"]))
    P.append(cilindro((-0.44, 2.46, zf + 0.06), (-0.44, 2.46, zf + 0.066), 0.066, n=20, cor=COR["grafite"]))
    P.append(cilindro((-0.44, 2.46, zf + 0.066), (-0.44, 2.46, zf + 0.072), 0.048, n=20, cor=COR["vidro"]))
    P.append(cilindro((-0.425, 2.475, zf + 0.072), (-0.425, 2.475, zf + 0.075), 0.012, n=8, cor="#c9d6df", emite=True))
    P.append(caixa((0.44, 2.46, zf + 0.02), (0.15, 0.12, 0.04), cor=COR["escuro"]))
    P.append(caixa((0.44, 2.46, zf + 0.042), (0.06, 0.04, 0.005), cor=COR["farol"], emite=True))
    ps.marca("Holofote", "Torre", (0.44, 2.46, zf + 0.05))
    # a faixa da mente: acesa na frente e nas costas da torre enquanto o drone está em casa
    n_ = norm((0.0, 0.36, 0.26))
    mf = soma((0, 2.75, tz + 0.52), vez(n_, 0.008))
    ps.no("Faixa_Mente", "Torre", mf)
    P.append(viga(soma(mf, (-0.30, 0, 0)), soma(mf, (0.30, 0, 0)), n_, 0.006, 0.022,
                  cor=COR["mente"] if em_casa else COR["escuro"], emite=em_casa, tag=13, ancora=soma(mf, (0.0, 0.03, 0.0))))
    P[-1].sobre, P[-1].fora = cabeca, n_
    P[-1].mat = "faixa_mente"
    ps.no("Torre")
    for s in (-1, 1):
        friso(P, cabeca, soma(mf, (s * 0.36, -0.02, 0.03)), soma(mf, (s * 0.52, -0.02, 0.03)), n_)
    ps.no("Faixa_Mente")
    P.append(caixa((0, 2.82, tz - 0.765), (0.50, 0.04, 0.02), cor=COR["mente"] if em_casa else COR["escuro"], emite=em_casa))
    P[-1].sobre, P[-1].fora = cabeca, (0.0, 0.0, -1.0)
    P[-1].mat = "faixa_mente"
    ps.no("Torre")
    # as costas da torre: a escotilha com a alça, os respiros dos lados e as luzes de trás
    escotilha = caixa((0, 2.52, tz - 0.765), (0.36, 0.32, 0.03), cor=COR["escuro"])
    P.append(escotilha)
    tras = (0, 0, -1)
    P.append(viga((-0.08, 2.42, tz - 0.79), (0.08, 2.42, tz - 0.79), tras, 0.012, 0.012, cor=COR["prata"]))
    for sx in (-1, 1):
        for sy in (-1, 1):
            parafuso(P, escotilha, (sx * 0.15, 2.52 + sy * 0.13, tz - 0.781), tras, r=0.013, cor=COR["prata"])
        fendas(P, cabeca, (sx * 0.42, 2.52, tz - 0.763), tras, UP, k=4, comp=0.20, passo=0.04, larg=0.016)
        P.append(caixa((sx * 0.57, 2.36, tz - 0.765), (0.06, 0.035, 0.02), cor=COR["laranja"], emite=True))
    # as laterais da torre: um berço em cada, preso num munhão que sai da parede com um vão (pedido dele: a metralhadora
    # fica fixa no berço e o berço sobe e desce); no berço, a metralhadora (a da direita no começo), a caixa de
    # munição embaixo e os foguetes em cima
    for s in (-1, 1):
        x = s * 0.92
        lado = (s, 0, 0)
        L = "D" if s > 0 else "E"
        # o munhão: a base grafite na parede, o disco laranja e o eixo prata atravessando o vão até o berço
        base = cilindro((s * 0.66, 2.47, tz), (s * 0.715, 2.47, tz), 0.135, n=20, cor=COR["grafite"])
        P.append(base)
        disco_junta(P, (s * 0.715, 2.47, tz), lado, 0.11, host=base)
        P.append(cilindro((s * 0.74, 2.47, tz), (s * 0.815, 2.47, tz), 0.05, n=14, cor=COR["prata"]))
        ps.no("Berco_" + L, "Torre", (x, 2.47, tz))
        P.append(cilindro((s * 0.795, 2.47, tz), (s * 0.812, 2.47, tz), 0.085, n=18, cor=COR["grafite"]))
        capsula = viga((x, 2.47, tz - 0.42), (x, 2.47, tz + 0.40), UP, 0.15, 0.11, ch=0.03, cor=COR["casco"])
        P.append(capsula)
        cola(P, caixa((x, 2.622, tz - 0.05), (0.16, 0.004, 0.50), cor=COR["laranja"]), capsula, UP, False)
        xo = x + s * 0.111
        fendas(P, capsula, (xo, 2.50, tz - 0.16), lado, Z, k=3, comp=0.24, passo=0.04, larg=0.016)
        for zz in (tz - 0.36, tz + 0.32):
            for yy in (2.37, 2.57):
                parafuso(P, capsula, (xo, yy, zz), lado)
        friso(P, capsula, (xo, 2.34, tz + 0.10), (xo, 2.60, tz + 0.10), lado)
        xi = x - s * 0.111  # a face de dentro do berço, que agora aparece pelo vão
        friso(P, capsula, (xi, 2.36, tz - 0.30), (xi, 2.36, tz + 0.30), (-s, 0, 0))
        friso(P, capsula, (xi, 2.58, tz - 0.30), (xi, 2.58, tz + 0.30), (-s, 0, 0))
        tem_mg = s > 0 or tem("metralhadora2")
        g0 = (x, 2.46, tz + 0.40)
        if tem_mg:
            ps.no("Municao_" + L, "Berco_" + L, (x, 2.29, tz - 0.06))
            municao = caixa((x, 2.29, tz - 0.06), (0.17, 0.07, 0.40), cor=COR["escuro"])
            P.append(municao)
            cola(P, caixa((x + s * 0.086, 2.29, tz - 0.06), (0.004, 0.03, 0.14), cor=COR["laranja"]), municao, lado, False)
            P.append(viga((x, 2.30, tz + 0.12), (x, 2.40, tz + 0.43), lado, 0.03, 0.045, cor=COR["grafite"]))
            ps.no("Arma_" + L, "Berco_" + L, g0)
            P.append(cilindro(g0, soma(g0, (0, 0, 0.22)), 0.10, n=18, cor=COR["grafite"], tag=3 if s > 0 else None,
                              ancora=soma(g0, (0, 0, 0.55))))
            P.append(cilindro(soma(g0, (0, 0, 0.07)), soma(g0, (0, 0, 0.10)), 0.104, n=18, cor=COR["prata"]))
            ps.no("Canos_" + L, "Arma_" + L, soma(g0, (0, 0, 0.23)))
            cano = cilindro(soma(g0, (0, 0, 0.22)), soma(g0, (0, 0, 0.80)), 0.072, n=6, fase=0.0, cor=COR["escuro"])
            P.append(cano)
            for zz in (0.28, 0.34, 0.40):
                cola(P, cilindro(soma(g0, (0, 0.0625, zz)), soma(g0, (0, 0.066, zz)), 0.014, n=8, cor=COR["furo"]), cano, UP,
                     False)
            for z0, z1 in ((0.46, 0.50), (0.66, 0.71)):
                P.append(cilindro(soma(g0, (0, 0, z0)), soma(g0, (0, 0, z1)), 0.084, n=16, cor=COR["grafite"]))
            P.append(cilindro(soma(g0, (0, 0, 0.80)), soma(g0, (0, 0, 0.81)), 0.058, n=16, cor=COR["grafite"]))
            for k in range(6):
                a = 2 * math.pi * k / 6
                q = soma(g0, (0.04 * math.cos(a), 0.04 * math.sin(a), 0.81))
                P.append(cilindro(q, soma(q, (0, 0, 0.004)), 0.013, n=8, cor=COR["furo"]))
        else:
            ps.no("Tampa_" + L, "Berco_" + L, g0)
            tampa = cilindro(g0, soma(g0, (0, 0, 0.03)), 0.10, n=18, cor=COR["grafite"])
            P.append(tampa)
            P.append(cilindro(soma(g0, (0, 0, 0.03)), soma(g0, (0, 0, 0.034)), 0.05, n=14, cor=COR["laranja"]))
            for k in range(4):
                a = math.pi / 4 + math.pi / 2 * k
                parafuso(P, tampa, soma(g0, (0.075 * math.cos(a), 0.075 * math.sin(a), 0.03)), Z, r=0.011, cor=COR["prata"])
        ps.no("Berco_" + L)
        if tem("foguetes"):
            c = (x, 2.77, tz - 0.02)
            ps.no("Foguetes_" + L, "Berco_" + L, c)
            caixa_f = viga(soma(c, (0, 0, -0.31)), soma(c, (0, 0, 0.31)), UP, 0.12, 0.15, ch=0.02, cor=COR["grafite"],
                           tag=4 if s > 0 else None, ancora=soma(c, (0, 0.14, 0.0)))
            P.append(caixa_f)
            P.append(caixa((x, 2.77, tz - 0.12), (0.302, 0.05, 0.20), cor=COR["laranja"]))
            for zz in (tz - 0.26, tz + 0.18):
                cola(P, caixa((x + s * 0.152, 2.77, zz), (0.008, 0.10, 0.05), cor=COR["escuro"]), caixa_f, lado, False)
            friso(P, caixa_f, (x - 0.13, 2.891, tz + 0.08), (x + 0.13, 2.891, tz + 0.08), UP, cor=COR["escuro"])
            for dx in (-0.09, 0.0, 0.09):
                for dy in (-0.055, 0.055):
                    q = (x + dx, 2.77 + dy, tz + 0.29)
                    P.append(cilindro(q, soma(q, (0, 0, 0.006)), 0.038, n=12, cor=COR["furo"]))
                    P.append(cilindro(soma(q, (0, 0, -0.01)), soma(q, (0, 0, 0.0)), 0.02, n=8, cor=COR["laranja"]))
        ps.no("Torre")
    # o teto: o prato do relatório à Terra, o mastro do clima e o sensor do rascunho
    P.append(caixa((-0.28, 3.00, tz - 0.42), (0.12, 0.04, 0.12), cor=COR["grafite"]))
    P.append(cilindro((-0.28, 2.97, tz - 0.42), (-0.28, 3.10, tz - 0.42), 0.035, n=10, cor=COR["grafite"]))
    eixo = norm((0.0, 0.75, -0.66))
    cd = (-0.28, 3.12, tz - 0.42)
    P.append(cilindro(cd, soma(cd, vez(eixo, 0.04)), 0.19, 0.20, n=24, cor=COR["casco"], tag=11, ancora=soma(cd, (0, 0.10, 0))))
    P.append(cilindro(soma(cd, vez(eixo, 0.04)), soma(cd, vez(eixo, 0.045)), 0.17, n=24, cor=COR["prata"]))
    P.append(cilindro(soma(cd, vez(eixo, 0.04)), soma(cd, vez(eixo, 0.16)), 0.012, n=8, cor=COR["prata"]))
    P.append(esfera(soma(cd, vez(eixo, 0.165)), 0.02, n=10, m=5, cor=COR["grafite"]))
    P.append(cilindro((0.34, 2.97, tz - 0.50), (0.34, 3.64, tz - 0.50), 0.018, n=10, cor=COR["prata"], tag=12,
                      ancora=(0.34, 3.62, tz - 0.50)))
    P.append(caixa((0.34, 3.02, tz - 0.50), (0.09, 0.08, 0.09), cor=COR["grafite"]))
    for yy in (3.25, 3.45):
        P.append(cilindro((0.34, yy, tz - 0.50), (0.34, yy + 0.02, tz - 0.50), 0.03, n=10, cor=COR["grafite"]))
    P.append(esfera((0.34, 3.67, tz - 0.50), 0.035, n=10, m=5, cor=COR["laranja"], emite=True))
    sensor = caixa((0.24, 3.03, tz + 0.02), (0.18, 0.10, 0.16), cor=COR["casco"])
    P.append(sensor)
    P.append(caixa((0.24, 3.03, tz + 0.105), (0.10, 0.05, 0.01), cor=COR["vidro"]))
    friso(P, sensor, (0.15, 3.081, tz - 0.02), (0.33, 3.081, tz - 0.02), UP)
    subir(P, i_torre, nos_torre, marcas_torre, (0.0, TORRE_SOBE + TORRE_EXTRA, 0.0))
    # ---- as armas do corpo
    ps.no("Casco")
    if tem("morteiro"):
        y = 1.84 + TORRE_SOBE  # subiu com o teto
        zb = ZB_COSTAS(y)
        ps.no("Morteiros", "Casco", (0.0, y, zb - 0.15))
        mochila = caixa((0, y, zb - 0.15), (0.70, 0.36, 0.30), cor=COR["grafite"], tag=6, ancora=(-0.40, y + 0.28, zb - 0.16))
        P.append(mochila)
        cola(P, caixa((0, y - 0.10, zb - 0.302), (0.66, 0.05, 0.004), cor=COR["laranja"]), mochila, (0, 0, -1), False)
        for sx in (-1, 1):
            P.append(viga((sx * 0.355, y - 0.05, zb - 0.06), (sx * 0.355, y - 0.05, zb - 0.24), (sx, 0, 0), 0.012, 0.014,
                          cor=COR["prata"]))
            for sy in (-1, 1):
                parafuso(P, mochila, (sx * 0.31, y + sy * 0.13, zb - 0.301), (0, 0, -1), cor=COR["prata"])
        for i, x in enumerate((-0.22, 0.0, 0.22)):
            for j, z in enumerate((zb - 0.07, zb - 0.22)):
                ps.marca("Tubo_%d" % (i * 2 + j), "Morteiros",
                         (x, y + 0.425, z - 0.041), eixo_y=menos((x, y + 0.42, z - 0.04), (x, y + 0.18, z)))
                P.append(cilindro((x, y + 0.18, z), (x, y + 0.42, z - 0.04), 0.066, n=14, cor=COR["grafite"]))
                P.append(cilindro((x, y + 0.36, z - 0.03), (x, y + 0.375, z - 0.033), 0.071, n=14, cor=COR["prata"]))
                P.append(cilindro((x, y + 0.42, z - 0.04), (x, y + 0.425, z - 0.041), 0.048, n=14, cor=COR["furo"]))
        ps.no("Casco")
    if tem("lanca_chamas"):
        zq = ESTICA  # o queixo foi junto com o peito
        ps.no("Bico", "Casco", (0.0, 1.27, 0.86 + zq))
        ps.marca("Bico_Boca", "Bico", (0.0, 1.27, 1.27 + zq))
        bico = caixa((0, 1.27, 0.86 + zq), (0.24, 0.12, 0.30), cor=COR["grafite"], tag=7, ancora=(0.0, 1.27, 1.30 + zq))
        P.append(bico)
        for sx in (-1, 1):
            cola(P, caixa((sx * 0.122, 1.27, 0.86 + zq), (0.004, 0.03, 0.18), cor=COR["laranja"]), bico, (sx, 0, 0), False)
        P.append(cilindro((0, 1.27, 1.01 + zq), (0, 1.27, 1.22 + zq), 0.04, n=12, cor=COR["escuro"]))
        P.append(cilindro((0, 1.27, 1.10 + zq), (0, 1.27, 1.13 + zq), 0.05, n=12, cor=COR["prata"]))
        P.append(cilindro((0, 1.27, 1.18 + zq), (0, 1.27, 1.27 + zq), 0.055, n=12, cor=COR["escuro"]))
        P.append(esfera((0.04, 1.235, 1.27 + zq), 0.02, n=10, m=5, cor=COR["chama"], emite=True))
        ps.no("Casco")
    # ---- os destacáveis nos flancos: um drone de apoio de cada lado (na frente), a aranha (direita) e as minas
    # (esquerda) atrás
    for s in (-1, 1):
        if tem("apoio"):
            apoio(P, s, BAIAS, tag=10 if s > 0 else None)
        else:
            presilhas(P, s, BAIAS)
    if tem("aranha"):
        aranha(P, -BAIAS, tag=9)
    else:
        presilhas(P, 1, -BAIAS, "prata")
    if tem("minas"):
        minas(P, -BAIAS, tag=8)
    else:
        presilhas(P, -1, -BAIAS)
    # ---- as seis patas: as da frente para a frente, as do meio para o lado, as de trás para trás
    for s in (-1, 1):
        for zq, ang in ((0.80 + ESTICA, 35.0), (0.0, 0.0), (-0.80 - ESTICA, -35.0)):
            P += pata(s, zq, ang, tag=14 if (s > 0 and zq == 0.0) else None)
    ps.volta(ant_no)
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
    for f in os.listdir(SAIDA):
        if f.endswith(".svg"):
            os.remove(os.path.join(SAIDA, f))
    tam = {}
    S = 100.0  # px por metro
    tudo = sonda(TUDO)
    ps.TAGS_EM.clear()
    ps.DESLOCA.clear()
    ps.TAGS_EM.update({"frente": {1, 7, 13}, "costas": {6}, "direita": {2, 3, 4, 5, 9, 10, 11, 12, 14}, "esquerda": {8}})
    ps.DESLOCA.update(DESLOCA_SONDA)
    for v in ps.VISTAS:
        svg, t = ps.desenhar(tudo, v, S)
        gravar("sonda_" + v, svg)
        tam["sonda_" + v] = t
    ps.TAGS_EM.clear()
    pequena = S * 0.56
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
    D = 340.0
    dp = drone((0, 0, 0), doca=False)
    ps.TAGS_EM.update({"frente": {2, 3, 4, 7}, "direita": {1, 3, 4, 5, 6}, "topo": {1, 5}})
    ps.DESLOCA.clear()
    ps.DESLOCA.update(DESLOCA_DRONE)
    for v in ps.VISTAS:
        svg, t = ps.desenhar(dp, v, D, margem=0.16, chao=False)
        gravar("drone_" + v, svg)
        tam["drone_" + v] = t
    # a pata de perto: a do meio da direita, de perfil (a vista de frente) e de cara (a vista da direita); o pé mais perto
    ps.TAGS_EM.clear()
    pt = pata(1, 0.0, 0.0)
    for v, nome in (("frente", "pata_perfil"), ("direita", "pata_cara")):
        svg, t = ps.desenhar(pt, v, 250.0, margem=0.08, tags=False)
        gravar(nome, svg)
        tam[nome] = t
    def com_base(lista):
        # tira o detalhe colado numa peça que ficou de fora do recorte
        ids = set(map(id, lista))
        while True:
            fica = [p for p in lista if getattr(p, "sobre", None) is None or id(p.sobre) in ids]
            if len(fica) == len(lista):
                return fica
            lista, ids = fica, set(map(id, fica))
    pe = com_base([p for p in pt if max(q[1] for q in p.pts) < 1.0])
    svg, t = ps.desenhar(pe, "frente", 420.0, margem=0.06, tags=False)
    gravar("pe_perfil", svg)
    tam["pe_perfil"] = t
    sola = com_base([p for p in pt if max(q[1] for q in p.pts) < 0.22])
    svg, t = ps.desenhar(sola, "topo", 420.0, margem=0.06, tags=False)
    gravar("pe_topo", svg)
    tam["pe_topo"] = t
    larg, comp, alto, zz = medidas(tudo)
    larg0, comp0, alto0, _ = medidas(comeco)
    dl, dc, _, _ = medidas(dp)
    with open(os.path.join(SAIDA, "medidas.txt"), "w") as arq:
        for k, (l, a) in tam.items():
            arq.write("%s %.0f %.0f\n" % (k, l, a))
        arq.write("sonda com tudo: largura %.2f, comprimento %.2f (z %.2f a %.2f), altura %.2f, barriga %.2f\n" % (
            larg, comp, zz[0], zz[1], alto, Y_BARRIGA))
        arq.write("sonda no começo: largura %.2f, comprimento %.2f, altura %.2f\n" % (larg0, comp0, alto0))
        arq.write("drone: largura %.2f, comprimento %.2f, peças da sonda %d\n" % (dl, dc, len(tudo)))
    nomes = ["sonda_frente", "sonda_costas", "sonda_direita", "sonda_esquerda", "sonda_topo", "comeco_frente",
             "comeco_costas", "sem_drone_frente", "sem_drone_costas", "drone_frente", "drone_costas", "drone_direita",
             "drone_esquerda", "drone_topo"]
    imgs = "".join('<div style="display:inline-block;margin:8px;vertical-align:top;background:#262a31">'
                   '<img src="%s.svg"><div style="color:#ccc;font:13px sans-serif">%s</div></div>' % (n, n) for n in nomes)
    html = os.path.join(SAIDA, "previa.html")
    with open(html, "w") as arq:
        arq.write('<html><body style="margin:0;background:#1b1e23;width:2500px">%s</body></html>' % imgs)
    png = os.path.join(SAIDA, "previa.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2500,1800", "file://" + html],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("RECON02", SAIDA)


DESLOCA_SONDA = {("frente", 7): (26, 4), ("frente", 1): (0, -4), ("frente", 13): (0, -16),
                 ("costas", 6): (0, 0),
                 ("direita", 2): (-34, 28), ("direita", 3): (0, -16), ("direita", 4): (16, -16), ("direita", 5): (0, -16),
                 ("direita", 9): (0, 0), ("direita", 10): (0, 0), ("direita", 11): (-20, 0), ("direita", 12): (0, -4),
                 ("direita", 14): (0, 0), ("esquerda", 8): (0, 0)}
DESLOCA_DRONE = {("topo", 1): (-60, -40), ("frente", 3): (-14, 0), ("direita", 6): (-10, 0), ("frente", 7): (16, -18)}

if __name__ == "__main__":
    main()
