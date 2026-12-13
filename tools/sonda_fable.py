#!/usr/bin/env python3
"""A sonda da folha de conceito dele (relatório §298): "A SONDA (CONCEITO DE REVISÃO) • ROBÔ EXPLORADOR"
(tools/capturas/conceito/sonda_conceito.jpg, 348 px por metro, a mesma régua dos insetos novos).

É o modelo do jogo: `tools/recon02_glb.py` chama `sonda()` daqui no lugar da RECON-02 de `tools/recon02.py` e grava o
mesmo `assets/armaduras/recon02.glb`, com os mesmos nomes de juntas e de marcas que o `Andador` procura. Fica no
gerador em Python puro (as peças convexas de `tools/proposta_sonda.py`, com a cor e a aspereza nos vértices), e não no
kit do Blender, porque a pele (§248: as quinas gastas pelo UV), a pintura da oficina (§269: as três cores de fábrica
nos vértices), o estrago e os destacáveis guardados (`tools/destacavel.py`) saem desse exportador.

O que a folha mostra, pela régua:
- o casco hexagonal compacto (1,06 m de largura, 1,66 m de comprimento, do 1,08 ao 1,64 m), sobre um chassi escuro
  onde as patas se encaixam (os quadris a 0,88 m; a folha tem seis, ele pediu quatro: saíram as do meio);
- o drone na doca octogonal embaixo da frente (o meio a 1,07 m; o drone a 56 % do desenho de antes, 29 cm);
- a torre facetada num anel (do 1,70 ao 2,12 m), com o canhão na frente (o eixo a 1,88 m), as luzes ciano, a
  parabólica, a lâmpada e as duas antenas (a mais alta a 2,62 m);
- as patas: o quadril baixo no chassi, a coxa curta que sobe até o joelho (1,17 m), a canela comprida de duas chapas
  claras com a barra laranja embaixo de cada uma, o tornozelo escuro e o pé em bloco com três dedos.

O que a folha não tem e o jogo tem (a correção dele): os dois berços dos lados da torre, cada um com a metralhadora e
a caixa de foguetes em cima, no lugar dos casulos desenhados; e os encaixáveis, em lugares novos no corpo menor (o
relatório diz por quê): a aranha no teto da torre e os dois drones de apoio na nuca dela (os dois a 70 %),
as minas embaixo do chassi atrás, os morteiros nas costas do casco e o lança-chamas embaixo da doca.

A torre só gira (o anel é chato, sem a bola de antes): quem sobe e desce é o canhão, no munhão dele.

Rodar: python3 tools/sonda_fable.py -> tools/capturas/sonda_fable/previa.png (as vistas retas, para conferir com a
folha). O modelo do jogo: python3 tools/recon02_glb.py.
Metros; x para a direita da sonda, y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import subprocess
import sys

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, caixa, cilindro, cruz, esfera, loft, menos, norm, ponto, soma, vez
from recon02 import COR, UP, X, Z, anel_ret, bloco, chapa, cola, fendas, friso, painel, parafuso, pistao, respiro, sulco, viga

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "sonda_fable")

Y_Q = 0.88  # os quadris: o pivô do casco
Y_ANEL = 1.67  # o anel: a torre gira aqui
Y_ARMA = 1.90  # o eixo dos berços
Y_CANO = 1.88  # o eixo do canhão
Z_MUNHAO = 0.50  # o munhão do canhão, na frente da torre
Y_DOCA = 1.07  # o meio do drone na doca
Z_DOCA = 0.82
K_MENTE = 0.56  # o drone cérebro: 29 cm de casco (eram 52 cm; a folha dele mostra uns 28 cm), relatório §299
K_ARANHA = 0.7  # a aranha e os drones de apoio guardados: 70 % (o jogo usa a mesma escala nos de verdade)
K_APOIO = 0.7
Y_APOIO = 1.87  # os drones de apoio na nuca da torre: a altura do meio e o quanto cada um fica do meio dela
X_APOIO = 0.195
# os anéis do casco e da torre: (y, meia largura, z de trás, z da frente, chanfro dos cantos na planta)
# (os cantos bem chanfrados: é neles que os joelhos passam quando as patas giram)
CASCO = ((1.08, 0.34, -0.60, 0.74, 0.14), (1.22, 0.50, -0.70, 0.84, 0.35), (1.42, 0.53, -0.74, 0.92, 0.40),
         (1.64, 0.32, -0.57, 0.58, 0.12))
TORRE = ((1.70, 0.36, -0.50, 0.38, 0.14), (1.80, 0.435, -0.60, 0.50, 0.18), (1.98, 0.435, -0.60, 0.54, 0.18),
         (2.12, 0.33, -0.52, 0.14, 0.12))
# as seis patas (as da frente e as de trás a 45°, as do meio retas): o eixo em que cada uma gira fica na torre do
# chassi, debaixo do canto (ou do flanco) do casco
X_Q = 0.46
Z_Q = 0.46
X_QM = 0.44  # as do meio, retas para o lado, debaixo do flanco
Y_SOQUETE = 1.0  # o tambor do quadril gira até aqui; daí para cima é a torre fixa do chassi
Q_BRACO = 0.14  # do eixo do giro até o disco do quadril
Y_JOELHO = 0.30  # o joelho acima do quadril
COXA_FORA = 0.33  # e para fora dele
ABRE = 0.16  # o quanto a canela abre para fora, do joelho ao tornozelo
Y_TORNOZELO = 0.24


def dist(a, b):
    d = menos(b, a)
    return math.sqrt(ponto(d, d))


class Casca:
    """Uma casca de anéis octogonais empilhados (o casco e a torre): os pontos e as normais das faces dela."""

    def __init__(self, aneis):
        self.a = aneis

    def v(self, y, i):
        return r._interp(self.a, y, i)

    def banda(self, y):
        for a, b in zip(self.a, self.a[1:]):
            if a[0] - 1e-9 <= y <= b[0] + 1e-9:
                return a, b
        return (self.a[-2], self.a[-1]) if y > self.a[-1][0] else (self.a[0], self.a[1])

    def lado(self, s, y, z, fora=0.0):
        a, b = self.banda(y)
        n = norm((s * (b[0] - a[0]), -(b[1] - a[1]), 0.0))
        return soma((s * self.v(y, 1), y, z), vez(n, fora)), n

    def frente(self, y, x, fora=0.0):
        a, b = self.banda(y)
        n = norm((0.0, -(b[3] - a[3]), b[0] - a[0]))
        return soma((x, y, self.v(y, 3)), vez(n, fora)), n

    def costas(self, y, x, fora=0.0):
        a, b = self.banda(y)
        n = norm((0.0, b[2] - a[2], -(b[0] - a[0])))
        return soma((x, y, self.v(y, 2)), vez(n, fora)), n

    def canto(self, s, sz, y, fora=0.0, ao_longo=0.0):
        """O meio do chanfro de um canto (`s`: o lado; `sz`: +1 na frente, -1 atrás) na altura `y`: o ponto, a normal
        e a tangente deitada (para fora)."""
        def meio(an):
            w, c = an[1], an[4]
            zz = an[3] if sz > 0 else an[2]
            return (s * (w - c / 2), an[0], zz - sz * c / 2)
        a, b = self.banda(y)
        t = (y - a[0]) / (b[0] - a[0])
        pa, pb = meio(a), meio(b)
        p = soma(pa, vez(menos(pb, pa), t))
        tg = norm((s * 1.0, 0.0, -sz * 1.0))
        n = norm(cruz(tg, menos(pb, pa)))
        if n[0] * s < 0:
            n = vez(n, -1.0)
        return soma(soma(p, vez(n, fora)), vez(tg, ao_longo)), n, tg

    def peca(self, cor, **kw):
        return Peca(loft([anel_ret(*a) for a in self.a]), cor, **kw)


C = Casca(CASCO)
T = Casca(TORRE)


def encolher(pecas, k, c=(0.0, 0.0, 0.0)):
    """As peças `k` vezes o tamanho, em volta de `c` (na própria peça; as normais não mudam)."""
    def em(p):
        return soma(c, vez(menos(p, c), k))
    for p in pecas:
        p.faces = [[em(q) for q in f] for f in p.faces]
        p.pts = [q for f in p.faces for q in f]
        p.centro = em(p.centro)
        if p.ancora is not None:
            p.ancora = em(p.ancora)
    return pecas


def oct_z(c, rr, z0, z1, **kw):
    """Um prisma octogonal deitado no eixo z, com as faces retas em cima, embaixo e dos lados."""
    return cilindro((c[0], c[1], z0), (c[0], c[1], z1), rr, n=8, fase=math.pi / 8, **kw)


def anel_junta(P, c, eixo, rr, host=None):
    """O disco de uma junta, como na folha: o anel laranja, o miolo escuro e o pino."""
    e = norm(eixo)
    aro = cilindro(c, soma(c, vez(e, 0.012)), rr, n=18, cor=COR["laranja"])
    if host is not None:
        cola(P, aro, host, e)
    else:
        P.append(aro)
    f = soma(c, vez(e, 0.012))
    cola(P, cilindro(f, soma(f, vez(e, 0.012)), rr * 0.66, n=16, cor=COR["grafite"]), aro, e, False)
    f2 = soma(f, vez(e, 0.012))
    cola(P, cilindro(f2, soma(f2, vez(e, 0.005)), rr * 0.24, n=8, cor=COR["escuro"]), aro, e, False)
    return aro


def alca(P, p0, p1, nm, alto=0.05, rr=0.014, cor="grafite", pes=True):
    """Uma alça: os dois pés e a barra, saindo da face de normal `nm` (as da folha são escuras e grossas)."""
    nm = norm(nm)
    q0, q1 = soma(p0, vez(nm, alto)), soma(p1, vez(nm, alto))
    for a, b in ((p0, q0), (q0, q1), (q1, p1)):
        P.append(cilindro(a, b, rr, n=8, cor=COR[cor]))
    if pes:
        for q in (p0, p1):
            P.append(cilindro(soma(q, vez(nm, -0.004)), soma(q, vez(nm, 0.008)), rr * 1.9, n=8, cor=COR["escuro"]))


def gira_y(v, graus):
    a = math.radians(graus)
    return (v[0] * math.cos(a) - v[2] * math.sin(a), v[1], v[0] * math.sin(a) + v[2] * math.cos(a))


# ---------------------------------------------------------------- as patas


def placa(c, nm, eu, pontos, esp, bisel=0.01, **kw):
    """Uma placa de blindagem de contorno convexo: `pontos` em (ao longo de `eu`, de lado), a face de dentro em `c`
    e a de fora `esp` adiante pela normal `nm`, encolhida de `bisel` (a borda em bisel, que se lê de longe)."""
    nm, eu = norm(nm), norm(eu)
    lado = norm(cruz(nm, eu))
    cx = sum(p[0] for p in pontos) / len(pontos)
    cy = sum(p[1] for p in pontos) / len(pontos)

    def anel(k, fora):
        out = []
        for x, y in pontos:
            dx, dy = x - cx, y - cy
            m = math.hypot(dx, dy) or 1.0
            out.append(soma(soma(soma(c, vez(nm, fora)), vez(eu, x - dx / m * k)), vez(lado, y - dy / m * k)))
        return out
    return Peca(loft([anel(0.0, 0.0), anel(bisel, esp)]), **kw)


def trapezio(x0, x1, w0, w1, c):
    """O contorno de um trapézio de cantos chanfrados: de x0 (meia largura w0) a x1 (w1)."""
    return [(x0 + c, -w0), (x1 - c, -w1), (x1, -w1 + c), (x1, w1 - c), (x1 - c, w1), (x0 + c, w0), (x0, w0 - c),
            (x0, -w0 + c)]


def pata(s, fila):
    """Uma pata, pela descrição dele (relatório §300; `s`: o lado; `fila`: +1 na frente, 0 no meio, -1 atrás), uma
    pata de aranha de máquina pesada:
    - o quadril: o tambor de servo grosso, de pé, que gira na torre do chassi (o rolamento de aro laranja à mostra
      embaixo), preso entre dois suportes blindados claros que levam o tambor deitado onde a coxa sobe e desce (um
      rolamento de aro laranja de cada lado);
    - a coxa: a viga escura que sobe e abre para fora, com a placa de cima e as duas saias inclinadas, claras e
      chanfradas, as faixas laranja, e por baixo o pistão hidráulico (do quadril à coxa) e as hastes à mostra;
    - o joelho: a dobradiça pesada, o tambor escuro num garfo de duas guardas claras com os parafusos laranja, e
      embaixo dele o colar do segundo eixo;
    - a canela: o quadro escuro com a carcaça clara facetada que afina para baixo, as marcas laranja, e do lado de
      dentro o amortecedor em pé, à mostra;
    - o tornozelo: a rótula (a bola no copo) com os dois estabilizadores hidráulicos;
    - o pé: o cubo com três dedos articulados, cada um com a sola grossa de borracha escura e a biqueira clara
      chanfrada, e o calcanhar de borracha."""
    P = []
    casco_, graf, esc, lar = COR["casco"], COR["grafite"], COR["escuro"], COR["laranja"]
    rumo = math.radians(45.0 * fila)
    d = norm((s * math.cos(rumo), 0.0, math.sin(rumo)))
    perp = norm(cruz(d, UP))
    B = (s * X_Q, Y_Q, fila * Z_Q) if fila else (s * X_QM, Y_Q, 0.0)
    H = soma(B, vez(d, Q_BRACO))
    K = soma(soma(H, vez(d, COXA_FORA)), (0, Y_JOELHO, 0))
    A = soma(K, vez(d, ABRE))
    A = (A[0], Y_TORNOZELO, A[2])
    ida = "TMF"[fila + 1] + ("D" if s > 0 else "E")
    ant = ps.no("Quadril_" + ida, "Casco", B)

    def bq(x, y=0.0, z=0.0):
        return soma(soma(soma(B, vez(d, x)), (0, y, 0)), vez(perp, z))
    # ---- o quadril: o tambor de servo, o rolamento de baixo, os dois suportes blindados e o tambor deitado
    tambor = cilindro(bq(0, -0.105), (B[0], Y_SOQUETE, B[2]), 0.108, n=16, cor=graf)
    P.append(tambor)
    for y0, y1 in ((-0.075, -0.045), (0.05, 0.08)):
        P.append(cilindro(bq(0, y0), bq(0, y1), 0.117, n=16, cor=esc))
    P.append(cilindro(bq(0, -0.118), bq(0, -0.105), 0.092, n=14, cor=lar))
    P.append(cilindro(bq(0, -0.128), bq(0, -0.118), 0.064, n=12, cor=graf))
    P.append(cilindro(bq(0, -0.135), bq(0, -0.128), 0.024, n=8, cor=esc))
    # (a caixa do motor do servo, nas costas do tambor, com a tampa prata)
    P.append(viga(bq(-0.085, 0.0), bq(-0.145, 0.0), UP, 0.05, 0.05, ch=0.012, cor=esc))
    P.append(cilindro(bq(-0.145, 0.0), bq(-0.155, 0.0), 0.03, n=10, cor=COR["prata"]))
    P.append(viga(bq(0.03), bq(Q_BRACO), UP, 0.068, 0.07, ch=0.02, cor=esc))
    servo = cilindro(soma(H, vez(perp, -0.107)), soma(H, vez(perp, 0.107)), 0.10, n=18, cor=graf, vies=0.5)
    P.append(servo)
    for k in (-1, 1):
        c = bq(0.0, 0.0, k * 0.108)
        sup = placa(c, vez(perp, k), d, [(-0.06, -0.05), (0.02, -0.088), (0.17, -0.088), (0.215, -0.045), (0.215, 0.04),
                                        (0.16, 0.088), (-0.02, 0.088), (-0.06, 0.05)], 0.024, bisel=0.012, cor=casco_)
        P.append(sup)
        fora = bq(0.0, 0.0, k * 0.132)
        for x, y in ((-0.02, 0.055), (-0.02, -0.055), (0.07, 0.066)):
            parafuso(P, sup, soma(fora, soma(vez(d, x), (0, y, 0))), vez(perp, k), r=0.011)
        sulco(P, sup, casco_, soma(fora, soma(vez(d, 0.035), (0, -0.07, 0))), soma(fora, soma(vez(d, 0.035), (0, 0.07, 0))),
              vez(perp, k), d, larg=0.01)
        anel_junta(P, soma(H, vez(perp, k * 0.132)), vez(perp, k), 0.072, host=sup)
    # ---- a coxa
    ps.no("Coxa_" + ida, "Quadril_" + ida, H)
    e1 = norm(menos(K, H))
    L1 = dist(H, K)
    u1 = norm(menos(d, vez(e1, ponto(d, e1))))  # a face de baixo (e de fora) da coxa
    n1 = vez(u1, -1.0)  # a de cima

    def na(t, fora=0.0, lado=0.0):
        return soma(soma(soma(H, vez(e1, L1 * t)), vez(u1, fora)), vez(perp, lado))
    viga1 = viga(na(0.0), na(1.0), u1, 0.04, 0.052, ch=0.012, cor=esc, vies=0.2)
    P.append(viga1)
    # a placa de cima (mais larga no joelho) e a placa cinza do ombro, por cima dela
    cima1 = placa(na(0.0, -0.042), n1, e1, trapezio(0.27 * L1, 0.93 * L1, 0.068, 0.096, 0.03), 0.032, bisel=0.012,
                  cor=casco_, vies=0.4)
    P.append(cima1)
    cola(P, placa(na(0.0, -0.074), n1, e1, trapezio(0.31 * L1, 0.50 * L1, 0.045, 0.055, 0.016), 0.012, bisel=0.006,
                  cor=COR["prata"]), cima1, n1, False)
    cola(P, chapa(na(0.66, -0.0745), n1, e1, 0.168, 0.036, esp=0.004, cor=lar), cima1, n1, False)
    for k in (-1, 1):
        parafuso(P, cima1, na(0.84, -0.074, k * 0.066), n1, r=0.011)
        # a saia do lado, inclinada, com a faixa laranja de perigo e os parafusos
        nk = norm(soma(vez(perp, k * 0.82), vez(n1, 0.57)))
        desce = norm(cruz(nk, e1))  # (o lado da `placa`)
        sinal = 1.0 if ponto(desce, u1) > 0 else -1.0
        desce = vez(desce, sinal)
        cs = soma(na(0.60, -0.045, k * 0.078), vez(nk, 0.006))
        pts = [(x, y * sinal) for x, y in ((-0.14, -0.035), (0.13, -0.035), (0.155, -0.01), (0.155, 0.04), (0.10, 0.078),
                                           (-0.07, 0.078), (-0.14, 0.03))]
        saia = placa(cs, nk, e1, pts, 0.02, bisel=0.01, cor=casco_, vies=0.35)
        P.append(saia)
        f = soma(cs, vez(nk, 0.02))
        cola(P, viga(soma(f, soma(vez(e1, -0.075), vez(desce, 0.058))), soma(f, soma(vez(e1, -0.025), vez(desce, -0.02))),
                     nk, 0.003, 0.013, cor=lar), saia, nk, False)
        parafuso(P, saia, soma(f, soma(vez(e1, 0.11), vez(desce, 0.0))), nk, r=0.01)
        parafuso(P, saia, soma(f, soma(vez(e1, 0.05), vez(desce, 0.05))), nk, r=0.01)
        # por baixo, as duas hastes do comando à mostra, nas braçadeiras
        P.append(cilindro(na(0.14, 0.05, k * 0.03), na(0.86, 0.05, k * 0.03), 0.009, n=6, cor=COR["prata"]))
    for t in (0.26, 0.80):
        P.append(viga(na(t - 0.03, 0.05), na(t + 0.03, 0.05), u1, 0.014, 0.048, ch=0.004, cor=graf))
    # o pistão hidráulico da coxa, por baixo: do quadril (debaixo do braço) ao meio da coxa
    q0, q1 = bq(0.035, -0.082), na(0.66, 0.085)
    ps.no("Quadril_" + ida)
    P.append(viga(bq(0.035, -0.05), bq(0.035, -0.095), d, 0.022, 0.032, ch=0.006, cor=graf))
    P.append(cilindro(soma(q0, vez(perp, -0.04)), soma(q0, vez(perp, 0.04)), 0.014, n=8, cor=lar))
    ps.no("Coxa_" + ida)
    P.append(viga(na(0.66, 0.04), na(0.66, 0.098), e1, 0.026, 0.032, ch=0.006, cor=graf))
    P.append(cilindro(soma(q1, vez(perp, -0.04)), soma(q1, vez(perp, 0.04)), 0.014, n=8, cor=lar))
    pistao(P, ida, 0, q0, "Quadril_" + ida, q1, "Coxa_" + ida, perp, 0.60, 0.03, 0.023, 0.016)
    # o garfo do joelho: as duas guardas claras, com o pino de aro laranja e os quatro parafusos laranja
    for k in (-1, 1):
        g = placa(na(0.0, 0.0, k * 0.108), vez(perp, k), e1,
                  [(0.62 * L1, -0.05), (L1 + 0.035, -0.082), (L1 + 0.09, -0.04), (L1 + 0.09, 0.04), (L1 + 0.035, 0.082),
                   (0.62 * L1, 0.05)], 0.024, bisel=0.012, cor=casco_, vies=0.45)
        P.append(g)
        anel_junta(P, soma(K, vez(perp, k * 0.132)), vez(perp, k), 0.05, host=g)
        for x, y in ((-0.075, 0.03), (-0.075, -0.03), (0.045, 0.048), (0.045, -0.048)):
            parafuso(P, g, soma(soma(K, vez(perp, k * 0.132)), soma(vez(e1, x), vez(u1, y))), vez(perp, k), r=0.012, cor=lar)
    # ---- a canela
    e2 = norm(menos(A, K))
    L2 = dist(K, A)
    u = norm(menos(d, vez(e2, ponto(d, e2))))  # a face de fora da canela
    cima = vez(e2, -1.0)

    def em(t, fora=0.0, lado=0.0):
        return soma(soma(soma(K, vez(e2, L2 * t)), vez(u, fora)), vez(perp, lado))

    def bl(t0, o0, a0, b0, t1, o1, a1, b1, ch, cor, **kw):
        return bloco(em(t0, o0), em(t1, o1), e2, u, a0, b0, a1, b1, ch=ch, cor=cor, **kw)
    ps.no("Canela_" + ida, "Coxa_" + ida, K)
    # o joelho: o tambor da dobradiça, a carcaça escura e o colar do segundo eixo, embaixo
    joelho = cilindro(soma(K, vez(perp, -0.105)), soma(K, vez(perp, 0.105)), 0.098, n=18, cor=graf, vies=0.5)
    P.append(joelho)
    P.append(bl(0.0, 0.0, 0.07, 0.092, 0.125, 0.0, 0.066, 0.086, 0.02, graf, vies=0.3))
    P.append(cilindro(em(0.118), em(0.158), 0.086, n=14, cor=esc))
    P.append(cilindro(em(0.158), em(0.166), 0.09, n=14, cor=COR["prata"]))
    for a in (40.0, 140.0, 220.0, 320.0):
        rad = soma(vez(u, math.cos(math.radians(a))), vez(perp, math.sin(math.radians(a))))
        q = soma(em(0.138), vez(rad, 0.085))
        P.append(cilindro(q, soma(q, vez(rad, 0.007)), 0.009, n=6, cor=lar))
    # a joelheira, a placa clara por fora do tambor
    jo = placa(em(0.0, 0.103), u, cima, trapezio(-0.085, 0.05, 0.085, 0.066, 0.022), 0.022, bisel=0.01, cor=casco_,
               vies=0.6)
    P.append(jo)
    for k in (-1, 1):
        parafuso(P, jo, em(0.055, 0.125, k * 0.058), u, r=0.011, cor=lar)
    # o quadro escuro, do lado de dentro, e a carcaça clara facetada, que afina para baixo
    quadro = bl(0.15, -0.03, 0.046, 0.064, 0.93, -0.012, 0.034, 0.046, 0.012, esc, vies=0.2)
    P.append(quadro)
    for t in (0.25, 0.86):
        P.append(bl(t - 0.022, -0.045, 0.04, 0.072, t + 0.022, -0.042, 0.04, 0.07, 0.008, graf))
    carc = bl(0.175, 0.034, 0.07, 0.108, 0.80, 0.022, 0.05, 0.072, 0.03, casco_, vies=0.6)
    P.append(carc)
    # a faceta de cima da carcaça (a chapa do meio, mais alta) e o painel cinza de baixo
    fa = placa(em(0.0, 0.104), u, e2, trapezio(0.20 * L2, 0.60 * L2, 0.07, 0.05, 0.022), 0.014, bisel=0.008, cor=casco_,
               vies=0.65)
    # (a face de fora da carcaça afina: a faceta acompanha, deitada sobre ela)
    P.append(fa)
    f1 = 0.118
    for k in (-1, 1):
        cola(P, viga(em(0.27, f1, k * 0.018), em(0.31, f1, k * 0.05), u, 0.003, 0.008, cor=lar), fa, u, False)
        parafuso(P, fa, em(0.235, f1, k * 0.05), u, r=0.01)
        parafuso(P, fa, em(0.575, f1 - 0.006, k * 0.035), u, r=0.01)
        # os lados: a emenda, os parafusos e o risco laranja inclinado
        lk = vez(perp, k)
        parafuso(P, carc, em(0.24, 0.045, k * 0.106), lk, r=0.011)
        parafuso(P, carc, em(0.66, 0.035, k * 0.08), lk, r=0.011)
        sulco(P, carc, casco_, em(0.46, -0.01, k * 0.091), em(0.46, 0.07, k * 0.091), lk, cima, larg=0.011)
        cola(P, viga(em(0.34, 0.0, k * 0.099), em(0.39, 0.06, k * 0.096), lk, 0.003, 0.012, cor=lar), carc, lk, False)
    cola(P, chapa(em(0.41, f1 - 0.002), u, cima, 0.075, 0.022, esp=0.004, cor=lar), fa, u, False)
    cola(P, chapa(em(0.50, f1 - 0.004), u, cima, 0.03, 0.03, esp=0.004, cor=lar), fa, u, False)
    cola(P, placa(em(0.0, 0.082), u, e2, trapezio(0.635 * L2, 0.72 * L2, 0.05, 0.044, 0.012), 0.008, bisel=0.004,
                  cor=COR["prata"]), carc, u, False)
    # a barra laranja na beira de baixo da carcaça, como na folha
    cola(P, bl(0.745, 0.025, 0.054, 0.079, 0.806, 0.023, 0.052, 0.074, 0.03, lar, vies=0.61), carc, None)
    # o amortecedor em pé, à mostra do lado de dentro: o corpo, a haste, a mola e as duas orelhas com o pino laranja
    xa = -0.108
    for t in (0.33, 0.80):
        P.append(bl(t - 0.02, -0.088, 0.03, 0.026, t + 0.02, -0.088, 0.03, 0.026, 0.006, graf))
        q = em(t, xa)
        P.append(cilindro(soma(q, vez(perp, -0.034)), soma(q, vez(perp, 0.034)), 0.013, n=8, cor=lar))
    P.append(cilindro(em(0.335, xa), em(0.52, xa), 0.03, n=12, cor=graf))
    P.append(cilindro(em(0.52, xa), em(0.535, xa), 0.034, n=12, cor=COR["prata"]))
    P.append(cilindro(em(0.535, xa), em(0.795, xa), 0.013, n=8, cor=COR["prata"]))
    for i in range(5):
        t = 0.565 + 0.042 * i
        P.append(cilindro(em(t, xa), em(t + 0.017, xa), 0.027, n=10, cor=COR["cinza"]))
    P.append(cilindro(em(0.765, xa), em(0.78, xa), 0.033, n=12, cor=graf))
    # o copo da rótula, com o aro laranja
    P.append(cilindro(em(0.895), em(0.975), 0.074, 0.064, n=14, cor=graf))
    P.append(cilindro(em(0.883), em(0.895), 0.078, n=14, cor=lar))
    # ---- o tornozelo e o pé
    F = (A[0], 0.0, A[2])

    def chao(x, y=0.0, z=0.0):
        return soma(soma(soma(F, vez(d, x)), (0, y, 0)), vez(perp, z))
    ps.no("Pe_" + ida, "Canela_" + ida, A)
    P.append(esfera(A, 0.06, n=14, m=7, cor=COR["prata"]))
    P.append(cilindro(chao(0, 0.132), chao(0, 0.205), 0.05, 0.036, n=10, cor=graf))
    cubo = cilindro(chao(0, 0.045), chao(0, 0.125), 0.128, 0.10, n=8, fase=math.pi / 8, cor=graf)
    P.append(cubo)
    P.append(cilindro(chao(0, 0.0), chao(0, 0.045), 0.112, 0.128, n=8, fase=math.pi / 8, cor=esc))
    P.append(cilindro(chao(0, 0.125), chao(0, 0.136), 0.088, n=8, fase=math.pi / 8, cor=casco_))
    P.append(cilindro(chao(0, 0.136), chao(0, 0.143), 0.06, n=12, cor=lar))
    # os três dedos articulados, abertos em leque: a junta com os pinos laranja, a sola grossa de borracha com os
    # sulcos e a biqueira clara chanfrada
    for k, graus in ((-1, -36.0), (0, 0.0), (1, 36.0)):
        g = math.radians(graus)
        dt = norm(soma(vez(d, math.cos(g)), vez(perp, math.sin(g))))
        pt = norm(cruz(dt, UP))

        def nd(x, y=0.0, z=0.0):
            return soma(soma(soma(F, vez(dt, x)), (0, y, 0)), vez(pt, z))
        P.append(cilindro(nd(0.128, 0.08, -0.064), nd(0.128, 0.08, 0.064), 0.037, n=10, cor=graf))
        for kk in (-1, 1):
            P.append(cilindro(nd(0.128, 0.08, kk * 0.064), nd(0.128, 0.08, kk * 0.073), 0.024, n=8, cor=lar))
        sola = bloco(nd(0.11, 0.033), nd(0.345, 0.027), dt, UP, 0.033, 0.068, 0.027, 0.052, ch=0.011, cor=esc)
        P.append(sola)
        for kk in (-1, 1):
            fendas(P, sola, nd(0.235, 0.03, kk * 0.0595), vez(pt, kk), UP, k=3, comp=0.036, passo=0.05, larg=0.014)
        bico = bloco(nd(0.155, 0.094), nd(0.33, 0.071), dt, UP, 0.031, 0.064, 0.02, 0.046, ch=0.018, cor=casco_)
        P.append(bico)
        sulco(P, bico, casco_, nd(0.225, 0.1115, -0.04), nd(0.225, 0.1115, 0.04), UP, dt, larg=0.009)
        if k == 0:
            cola(P, chapa(nd(0.28, 0.0985), norm((dt[0] * 0.13, 1.0, dt[2] * 0.13)), dt, 0.045, 0.024, esp=0.004, cor=lar),
                 bico, UP, False)
    # o calcanhar: a sola de borracha e a tampa escura
    P.append(bloco(chao(-0.09, 0.033), chao(-0.24, 0.027), vez(d, -1.0), UP, 0.033, 0.07, 0.027, 0.05, ch=0.011,
                   cor=esc))
    P.append(bloco(chao(-0.10, 0.082), chao(-0.21, 0.066), vez(d, -1.0), UP, 0.018, 0.054, 0.012, 0.04, ch=0.01, cor=graf))
    # os dois estabilizadores hidráulicos do tornozelo: da canela ao dedo do meio e ao calcanhar
    for i, (q0, q1) in enumerate(((em(0.845, 0.062), chao(0.108, 0.122)), (em(0.87, -0.062), chao(-0.105, 0.108)))):
        pistao(P, ida, i + 1, q0, "Canela_" + ida, q1, "Pe_" + ida, perp, 0.60, 0.022, 0.017, 0.012)
        for q, nome in ((q0, "Canela_"), (q1, "Pe_")):
            ps.no(nome + ida)
            P.append(cilindro(soma(q, vez(perp, -0.026)), soma(q, vez(perp, 0.026)), 0.017, n=8, cor=lar))
    ps.volta(ant)
    return P


# ---------------------------------------------------------------- o casco


def doca(P, em_casa, mente):
    """A doca do drone, embaixo da frente: a caixa octogonal escura que sai do chassi debaixo do nariz, a moldura com
    os parafusos, o fundo que acende com o drone fora e a marca de onde ele se guarda. Com o drone de 29 cm
    (`K_MENTE`) a doca tem 41 cm (eram 66 cm) e sai 10 cm do casco (eram 17 cm)."""
    rr, zf = 0.205, 0.845
    soquete = oct_z((0.0, Y_DOCA), rr, 0.56, zf - 0.015, cor=COR["grafite"])
    P.append(soquete)
    moldura = oct_z((0.0, Y_DOCA), rr, zf - 0.015, zf, cor=COR["escuro"])
    P.append(moldura)
    for k in range(8):
        a = math.pi / 8 + 2 * math.pi * k / 8
        parafuso(P, moldura, (0.184 * math.cos(a), Y_DOCA + 0.184 * math.sin(a), zf), Z, r=0.009, cor=COR["prata"])
    # as duas garras de baixo, onde o drone apoia
    for s in (-1, 1):
        P.append(viga((s * 0.085, Y_DOCA - 0.186, zf - 0.08), (s * 0.085, Y_DOCA - 0.176, zf + 0.07), UP, 0.009, 0.016,
                      cor=COR["escuro"]))
    ps.marca("Doca_Mente", "Casco", (0.0, Y_DOCA, Z_DOCA))
    ps.no("Encaixe_Luz", "Casco", (0.0, Y_DOCA, zf))
    P.append(oct_z((0.0, Y_DOCA), 0.165, zf, zf + 0.005, cor=COR["escuro"] if em_casa else COR["mente"], emite=not em_casa))
    P[-1].mat = "encaixe"  # o jogo acende o fundo do encaixe com o drone fora
    ps.no("Casco")
    if em_casa and not ps.EXPORTANDO:
        c = (0.0, Y_DOCA, Z_DOCA)
        P += encolher((mente or r.drone)(c, doca=True), K_MENTE, c)


def farol(P, s):
    """Um farol do casco: a caixa escura em cada chapa de canto da rampa da frente (como na folha), olhando para a
    frente, com a lente e a marca do jogo."""
    p, n, _ = C.canto(s, 1, 1.50)
    c = soma(p, (-s * 0.02, 0.012, 0.035))
    P.append(bloco(soma(c, (0, 0, -0.07)), soma(c, (0, -0.012, 0.05)), Z, UP, 0.036, 0.055, 0.03, 0.05, ch=0.01,
                   cor=COR["escuro"]))
    f = soma(c, (0, -0.012, 0.05))
    P.append(chapa(soma(f, (0, 0, 0.003)), Z, UP, 0.075, 0.036, esp=0.006, cor=COR["farol"], emite=True))
    ps.marca("Farol_" + ("D" if s > 0 else "E"), "Casco", soma(f, (0, 0, 0.012)))


def costas_chapas(P, corpo, tem):
    """Sem os morteiros: a alça larga, os dois riscos laranja e a plaqueta das costas da folha (o jogo troca)."""
    if tem("morteiro"):
        return
    p, n = C.costas(1.33, 0.0)
    ps.no("Costas_Chapas", "Casco", p)
    q0, _ = C.costas(1.375, -0.12, 0.004)
    q1, _ = C.costas(1.375, 0.12, 0.004)
    alca(P, q0, q1, n, alto=0.06, rr=0.017)
    for k in (0, 1):
        a, _ = C.costas(1.30, 0.01 + 0.05 * k, 0.003)
        b, _ = C.costas(1.315, 0.045 + 0.05 * k, 0.003)
        P.append(viga(a, b, n, 0.003, 0.008, cor=COR["laranja"]))
    c, _ = C.costas(1.27, 0.09, 0.004)
    P.append(chapa(c, n, UP, 0.11, 0.075, esp=0.008, cor=COR["cinza"]))
    for sx in (-1, 1):
        for sy in (-1, 1):
            q, _ = C.costas(1.27 + sy * 0.028, 0.09 + sx * 0.045, 0.008)
            P.append(cilindro(q, soma(q, vez(n, 0.004)), 0.007, n=6, cor=COR["parafuso"]))
    ps.no("Casco")


def casco(P, tem, em_casa, mente):
    """O casco hexagonal da folha sobre o chassi escuro: a rampa da frente com a alça e os dois faróis, a doca, os
    flancos com a faixa laranja em Z, as alças e os painéis, as grelhas nos cantos de trás, as costas com a alça, e
    as alças de içar nos quatro cantos do teto."""
    cor = COR["casco"]
    corpo = C.peca(cor)
    P.append(corpo)
    # ---- o chassi: a quilha, as torres dos quadris, o bloco de trás com os dois ganchos
    quilha = Peca(loft([anel_ret(0.90, 0.25, -0.56, 0.56, 0.09), anel_ret(1.10, 0.33, -0.60, 0.62, 0.11)]), COR["grafite"])
    P.append(quilha)
    for s in (-1, 1):
        for sz in (-1, 0, 1):
            # a ligação de cada pata: o braço do chassi, da quilha até a torre onde o quadril gira, a torre, que
            # sobe até o canto (ou o flanco) do casco, e a chapa clara do suporte na face de fora dela
            b = (s * X_Q, 0.0, sz * Z_Q) if sz else (s * X_QM, 0.0, 0.0)
            fora = norm((s * 1.0, 0.0, sz * 1.0))
            P.append(viga((s * 0.22, 1.03, sz * 0.26), (b[0], 1.03, b[2]), UP, 0.06, 0.12, ch=0.02, cor=COR["grafite"]))
            torre_q = cilindro((b[0], Y_SOQUETE, b[2]), (b[0], 1.115, b[2]), 0.14, n=8, fase=math.pi / 8, cor=COR["grafite"])
            P.append(torre_q)
            P.append(cilindro((b[0], Y_SOQUETE - 0.012, b[2]), (b[0], Y_SOQUETE, b[2]), 0.122, n=14, cor=COR["escuro"]))
            c = soma((b[0], 1.058, b[2]), vez(fora, 0.1295))
            sup = chapa(c, fora, UP, 0.092, 0.085, esp=0.012, cor=cor)
            cola(P, sup, torre_q, fora)
            for k in (-1, 1):
                parafuso(P, sup, soma(soma(c, vez(fora, 0.012)), vez(cruz(fora, UP), k * 0.03)), fora, r=0.01)
        # as longarinas entre as torres
        P.append(caixa((s * 0.215, 0.93, 0.0), (0.09, 0.07, 0.56), cor=COR["escuro"]))
    tras = caixa((0.0, 1.0, -0.63), (0.38, 0.20, 0.10), cor=COR["grafite"])
    P.append(tras)
    P.append(caixa((0.0, 1.0, -0.685), (0.20, 0.10, 0.02), cor=COR["escuro"]))
    for s in (-1, 1):
        alca(P, (s * 0.10, 0.90, -0.675), (s * 0.10, 0.90, -0.635), (0, -1, 0), alto=0.055, rr=0.012, pes=False)
        parafuso(P, tras, (s * 0.15, 1.05, -0.68), (0, 0, -1), r=0.012, cor=COR["prata"])
    # ---- os flancos
    for s in (-1, 1):
        lado = (s, 0, 0)
        # o painel escuro do meio do flanco, na saia de baixo (onde a folha tinha a pata do meio)
        p, n = C.lado(s, 1.15, 0.04, 0.003)
        cola(P, chapa(p, n, Z, 0.26, 0.11, esp=0.008, cor=COR["grafite"]), corpo, n)
        # as emendas das chapas e os parafusos
        for z in (-0.20, 0.22):
            a, n = C.lado(s, 1.44, z, 0.002)
            b, _ = C.lado(s, 1.62, z, 0.002)
            sulco(P, corpo, cor, a, b, n, Z, larg=0.012)
        for z in (-0.44, -0.24, 0.26, 0.56):
            for y in (1.35,):
                q, n = C.lado(s, y, z, 0.002)
                parafuso(P, corpo, q, n, r=0.012)
        for z in (-0.40, 0.42):
            q, n = C.lado(s, 1.60, z, 0.002)
            parafuso(P, corpo, q, n, r=0.012)
        # a faixa laranja em Z, na chapa inclinada de cima, atrás do meio (a folha, de lado)
        zz = ((-0.02, 1.455), (-0.12, 1.575), (-0.34, 1.575))
        for (z0, y0), (z1, y1) in zip(zz, zz[1:]):
            a, n = C.lado(s, y0, z0, 0.003)
            b, _ = C.lado(s, y1, z1, 0.003)
            cola(P, viga(a, b, n, 0.003, 0.018, cor=COR["laranja"]), corpo, n, False)
        # a alça comprida do flanco (na frente do meio) e a curta (atrás)
        a, n = C.lado(s, 1.54, 0.02, 0.0)
        b, _ = C.lado(s, 1.54, 0.30, 0.0)
        alca(P, a, b, n, alto=0.045, rr=0.014)
        a, n = C.lado(s, 1.50, -0.36, 0.0)
        b, _ = C.lado(s, 1.50, -0.20, 0.0)
        alca(P, a, b, n, alto=0.03, rr=0.011)
        # o painel de serviço com a alça, embaixo, atrás do meio; e a caixinha escura do flanco da frente
        p, n = C.lado(s, 1.32, -0.24, 0.002)
        pn = painel(P, corpo, cor, p, n, UP, 0.20, 0.15, nivel=1)
        a, _ = C.lado(s, 1.305, -0.30, 0.008)
        b, _ = C.lado(s, 1.305, -0.18, 0.008)
        alca(P, a, b, n, alto=0.025, rr=0.009, pes=False)
        for dz in (-0.085, 0.085):
            q, _ = C.lado(s, 1.375, -0.24 + dz, 0.008)
            parafuso(P, pn, q, n, r=0.008)
        p, n = C.lado(s, 1.50, 0.46, 0.0)
        P.append(bloco(soma(p, vez(n, -0.01)), soma(p, vez(n, 0.035)), n, Z, 0.055, 0.038, 0.04, 0.03, ch=0.008,
                       cor=COR["escuro"]))
        # a alça de içar em cada canto do teto (as da folha, escuras, com o pé laranja)
        for sz in (-1, 1):
            p, n, tg = C.canto(s, sz, 1.56)
            for k in (-1, 1):
                q = soma(p, vez(tg, k * 0.035))
                P.append(cilindro(soma(q, vez(n, -0.005)), soma(q, vez(n, 0.012)), 0.022, n=8, cor=COR["laranja"]))
            alca(P, soma(p, vez(tg, -0.035)), soma(p, vez(tg, 0.035)), norm(soma(n, (0, 0.6, 0))), alto=0.085, rr=0.016,
                 pes=False)
        # as grelhas dos cantos de trás
        p, n, tg = C.canto(s, -1, 1.325, 0.003)
        respiro(P, corpo, p, n, UP, 0.25, 0.16, k=5)
        for k in (-1, 1):
            cola(P, chapa(soma(p, vez(tg, k * 0.135)), n, UP, 0.02, 0.19, esp=0.012, cor=COR["grafite"]), corpo, n, False)
            cola(P, chapa(soma(p, (0, k * 0.09, 0)), n, UP, 0.29, 0.02, esp=0.012, cor=COR["grafite"]), corpo, n, False)
        # os ganchos de reboque nos cantos da frente
        p, n, tg = C.canto(s, 1, 1.30, 0.0)
        alca(P, soma(p, (0, 0.05, 0)), soma(p, (0, -0.03, 0)), n, alto=0.045, rr=0.013)
        q, n2, _ = C.canto(s, 1, 1.395, 0.002)
        parafuso(P, corpo, q, n2, r=0.012)
        # a faixa laranja do canto da rampa da frente
        a, n = C.frente(1.445, s * 0.115, 0.003)
        b, _ = C.frente(1.50, s * 0.10, 0.003)
        cola(P, viga(a, b, n, 0.003, 0.02, cor=COR["laranja"]), corpo, n, False)
    # ---- a rampa da frente: a alça no meio, os dois faróis, os parafusos
    a, n = C.frente(1.535, -0.10, 0.0)
    b, _ = C.frente(1.535, 0.10, 0.0)
    alca(P, a, b, n, alto=0.045, rr=0.015)
    for s in (-1, 1):
        farol(P, s)
        for y, x in ((1.46, 0.085), (1.61, 0.13)):
            q, _ = C.frente(y, s * x, 0.002)
            parafuso(P, corpo, q, n, r=0.011)
    a, _ = C.frente(1.59, -0.15, 0.002)
    b, _ = C.frente(1.59, 0.15, 0.002)
    sulco(P, corpo, cor, a, b, n, UP, larg=0.012)
    doca(P, em_casa, mente)
    # ---- as costas
    costas_chapas(P, corpo, tem)
    for s in (-1, 1):
        for y in (1.25, 1.39):
            q, n = C.costas(y, s * 0.12, 0.002)
            parafuso(P, corpo, q, n, r=0.011)
    a, n = C.costas(1.53, -0.15, 0.002)
    b, _ = C.costas(1.53, 0.15, 0.002)
    sulco(P, corpo, cor, a, b, n, UP, larg=0.012)
    # ---- o teto: as emendas e o anel onde a torre gira
    for z in (-0.44, 0.44):
        friso(P, corpo, (-0.20, 1.641, z), (0.20, 1.641, z), UP, larg=0.012)
    for s in (-1, 1):
        for z in (-0.50, 0.50):
            parafuso(P, corpo, (s * 0.17, 1.641, z), UP, r=0.011)
    P.append(cilindro((0, 1.635, 0.0), (0, 1.668, 0.0), 0.37, n=32, cor=COR["grafite"]))
    P.append(cilindro((0, 1.668, 0.0), (0, 1.676, 0.0), 0.345, n=32, cor=COR["escuro"]))
    return corpo


# ---------------------------------------------------------------- a torre


def berco(P, s, tem):
    """Um berço do lado da torre, no estilo dos casulos da folha: preso no munhão, sobe e desce com a metralhadora
    rotativa na frente (a da direita desde o começo), a caixa de munição embaixo e a caixa de foguetes em cima."""
    x = s * 0.57
    lado = (s, 0, 0)
    L = "D" if s > 0 else "E"
    # o munhão: a base escura na parede da torre, com o anel
    base = cilindro((s * 0.42, Y_ARMA, 0.0), (s * 0.456, Y_ARMA, 0.0), 0.095, n=18, cor=COR["grafite"])
    P.append(base)
    P.append(cilindro((s * 0.456, Y_ARMA, 0.0), (s * 0.468, Y_ARMA, 0.0), 0.075, n=18, cor=COR["laranja"]))
    P.append(cilindro((s * 0.468, Y_ARMA, 0.0), (s * 0.49, Y_ARMA, 0.0), 0.04, n=12, cor=COR["prata"]))
    ps.no("Berco_" + L, "Torre", (x, Y_ARMA, 0.0))
    capsula = viga((x, Y_ARMA, -0.205), (x, Y_ARMA, 0.20), UP, 0.115, 0.093, ch=0.03, cor=COR["casco"])
    P.append(capsula)
    xo = x + s * 0.094
    # as tampas escuras das pontas, as duas divisas laranja da folha, os parafusos e o respiro
    for z0, z1 in ((-0.225, -0.205), (0.20, 0.215)):
        P.append(viga((x, Y_ARMA, z0), (x, Y_ARMA, z1), UP, 0.10, 0.08, ch=0.028, cor=COR["grafite"]))
    for k in (0, 1):
        for sy in (-1, 1):
            a = (xo, Y_ARMA + sy * (0.012 + 0.0), -0.02 + 0.07 * k)
            b = (xo, Y_ARMA + sy * 0.062, -0.065 + 0.07 * k)
            cola(P, viga(a, b, lado, 0.003, 0.011, cor=COR["laranja"]), capsula, lado, False)
    for zz in (-0.17, 0.165):
        for yy in (-0.075, 0.075):
            parafuso(P, capsula, (xo, Y_ARMA + yy, zz), lado, r=0.010)
    fendas(P, capsula, (xo, Y_ARMA, -0.125), lado, UP, k=3, comp=0.09, passo=0.026, larg=0.011)
    cola(P, caixa((x, Y_ARMA + 0.1165, -0.01), (0.10, 0.004, 0.30), cor=COR["laranja"]), capsula, UP, False)
    tem_mg = s > 0 or tem("metralhadora2")
    g0 = (x, Y_ARMA - 0.012, 0.215)
    if tem_mg:
        ps.no("Municao_" + L, "Berco_" + L, (x, Y_ARMA - 0.15, -0.03))
        municao = caixa((x, Y_ARMA - 0.148, -0.03), (0.125, 0.066, 0.24), cor=COR["escuro"])
        P.append(municao)
        cola(P, caixa((x + s * 0.0635, Y_ARMA - 0.148, -0.03), (0.004, 0.026, 0.10), cor=COR["laranja"]), municao, lado,
             False)
        P.append(viga((x, Y_ARMA - 0.14, 0.08), (x, Y_ARMA - 0.06, 0.24), lado, 0.02, 0.03, cor=COR["grafite"]))
        ps.no("Arma_" + L, "Berco_" + L, g0)
        P.append(cilindro(g0, soma(g0, (0, 0, 0.085)), 0.066, n=16, cor=COR["grafite"]))
        P.append(cilindro(soma(g0, (0, 0, 0.03)), soma(g0, (0, 0, 0.05)), 0.07, n=16, cor=COR["prata"]))
        ps.no("Canos_" + L, "Arma_" + L, soma(g0, (0, 0, 0.09)))
        cano = cilindro(soma(g0, (0, 0, 0.085)), soma(g0, (0, 0, 0.385)), 0.046, n=6, fase=0.0, cor=COR["escuro"])
        P.append(cano)
        for z0, z1 in ((0.17, 0.195), (0.30, 0.33)):
            P.append(cilindro(soma(g0, (0, 0, z0)), soma(g0, (0, 0, z1)), 0.054, n=14, cor=COR["grafite"]))
        P.append(cilindro(soma(g0, (0, 0, 0.385)), soma(g0, (0, 0, 0.392)), 0.038, n=14, cor=COR["grafite"]))
        for k in range(6):
            a = 2 * math.pi * k / 6
            q = soma(g0, (0.026 * math.cos(a), 0.026 * math.sin(a), 0.392))
            P.append(cilindro(q, soma(q, (0, 0, 0.003)), 0.0085, n=6, cor=COR["furo"]))
    else:
        ps.no("Tampa_" + L, "Berco_" + L, g0)
        tampa = cilindro(g0, soma(g0, (0, 0, 0.02)), 0.066, n=16, cor=COR["grafite"])
        P.append(tampa)
        P.append(cilindro(soma(g0, (0, 0, 0.02)), soma(g0, (0, 0, 0.024)), 0.034, n=12, cor=COR["laranja"]))
        for k in range(4):
            a = math.pi / 4 + math.pi / 2 * k
            parafuso(P, tampa, soma(g0, (0.05 * math.cos(a), 0.05 * math.sin(a), 0.02)), Z, r=0.008, cor=COR["prata"])
    ps.no("Berco_" + L)
    if tem("foguetes"):
        c = (x, Y_ARMA + 0.195, -0.02)
        ps.no("Foguetes_" + L, "Berco_" + L, c)
        cx = viga(soma(c, (0, 0, -0.18)), soma(c, (0, 0, 0.18)), UP, 0.075, 0.105, ch=0.015, cor=COR["grafite"])
        P.append(cx)
        P.append(caixa((x, c[1], -0.09), (0.213, 0.036, 0.12), cor=COR["laranja"]))
        for zz in (-0.15, 0.10):
            cola(P, caixa((x + s * 0.106, c[1], zz), (0.006, 0.07, 0.035), cor=COR["escuro"]), cx, lado, False)
        friso(P, cx, (x - 0.09, c[1] + 0.076, 0.05), (x + 0.09, c[1] + 0.076, 0.05), UP, cor=COR["escuro"])
        for dx in (-0.062, 0.0, 0.062):
            for dy in (-0.034, 0.034):
                q = (x + dx, c[1] + dy, 0.16)
                P.append(cilindro(q, soma(q, (0, 0, 0.005)), 0.025, n=10, cor=COR["furo"]))
                P.append(cilindro(soma(q, (0, 0, -0.008)), soma(q, (0, 0, 0.0)), 0.013, n=6, cor=COR["laranja"]))
    ps.no("Torre")


def canhao(P, tem):
    """O canhão da folha, no munhão da frente da torre: o escudo escuro octogonal com as divisas laranja, a luva
    grossa, o cano comprido e o freio de boca com as três fendas. Sem ele, o tampão de borda laranja."""
    zc = 0.57  # a face do escudo claro da torre
    if tem("canhao"):
        ps.no("Canhao", "Torre", (0.0, Y_CANO, Z_MUNHAO))
        ps.marca("Canhao_Boca", "Canhao", (0.0, Y_CANO, 1.38))
        manto = oct_z((0.0, Y_CANO), 0.135, zc, 0.70, cor=COR["grafite"])
        P.append(manto)
        for k in range(4):
            a = math.pi / 4 + math.pi / 2 * k
            parafuso(P, manto, (0.10 * math.cos(a), Y_CANO + 0.10 * math.sin(a), 0.70), Z, r=0.011, cor=COR["prata"])
        luva = cilindro((0, Y_CANO, 0.70), (0, Y_CANO, 0.90), 0.078, n=16, cor=COR["escuro"])
        P.append(luva)
        # as divisas laranja da luva, dos dois lados e em cima
        for sx in (-1, 0, 1):
            nm = (sx, 0, 0) if sx else UP
            for k in range(4):
                z0 = 0.735 + 0.036 * k
                q0 = (sx * 0.0785, Y_CANO - 0.03, z0) if sx else (-0.03, Y_CANO + 0.0785, z0)
                q1 = (sx * 0.0785, Y_CANO + 0.03, z0 + 0.03) if sx else (0.03, Y_CANO + 0.0785, z0 + 0.03)
                cola(P, viga(q0, q1, nm, 0.003, 0.007, cor=COR["laranja"]), luva, nm, False)
        P.append(cilindro((0, Y_CANO, 0.895), (0, Y_CANO, 0.93), 0.084, n=16, cor=COR["grafite"]))
        P.append(cilindro((0, Y_CANO, 0.93), (0, Y_CANO, 1.16), 0.052, n=14, cor=COR["escuro"]))
        freio = cilindro((0, Y_CANO, 1.14), (0, Y_CANO, 1.38), 0.076, n=12, cor=COR["escuro"])
        P.append(freio)
        P.append(cilindro((0, Y_CANO, 1.38), (0, Y_CANO, 1.383), 0.045, n=12, cor=COR["furo"]))
        for sx in (-1, 1):
            for k in range(3):
                cola(P, caixa((sx * 0.074, Y_CANO, 1.215 + 0.05 * k), (0.008, 0.075, 0.024), cor=COR["furo"]), freio,
                     (sx, 0, 0), False)
        ps.no("Torre")
    else:
        ps.no("Vao", "Torre", (0.0, Y_CANO, zc))
        borda = oct_z((0.0, Y_CANO), 0.156, zc, zc + 0.012, cor=COR["laranja"])
        P.append(borda)
        P.append(oct_z((0.0, Y_CANO), 0.125, zc + 0.012, zc + 0.02, cor=COR["furo"]))
        for k in (-1, 1):
            P.append(cilindro((k * 0.045, Y_CANO, zc + 0.02), (k * 0.045, Y_CANO, zc + 0.03), 0.022, n=10, cor=COR["grafite"]))
        for k in range(4):
            a = math.pi / 4 + math.pi / 2 * k
            parafuso(P, borda, (0.137 * math.cos(a), Y_CANO + 0.137 * math.sin(a), zc + 0.012), Z, r=0.009)
        ps.no("Torre")


def aranha(P):
    """A aranha de guarda A (tools/destacavel.py), dobrada no teto da torre, de frente (a ideia dele): gira com a
    torre."""
    import destacavel as dv
    c = (0.0, 2.128 + 0.20 * K_ARANHA + 0.006, -0.10)  # o meio do corpo: onde a aranha do jogo desce e sobe
    ant = ps.no("Aranha", "Torre", c)
    F = dv.Ref(c, K_ARANHA, ey=UP, ez=Z)
    dv.aranha_a(P, F, pose="guarda")
    ps.volta(ant)


def apoio(P, s):
    """Um drone de apoio guardado na nuca da torre (o pedido dele, relatório §299): os dois lado a lado nas costas
    dela, cada um o drone padrão B com os braços dobrados, de pé (o nariz para cima), a barriga com a arma para a
    parede e o dorso para fora, em dois braços do encaixe (um de cada lado da arma)."""
    import destacavel as dv
    p, n = T.costas(Y_APOIO, s * X_APOIO)
    c = soma(p, vez(n, 0.185))  # o meio do drone: onde o drone do jogo pousa e decola
    ant = ps.no("Apoio_" + ("D" if s > 0 else "E"), "Torre", c)
    for k in (-1, 1):
        q = soma(p, (k * 0.046, 0, 0))
        P.append(viga(q, soma(q, vez(n, 0.135)), UP, 0.02, 0.012, cor=COR["grafite"]))
        P.append(caixa(soma(q, vez(n, 0.135)), (0.028, 0.06, 0.05), cor=COR["laranja"]))
    F = dv.Ref(c, K_APOIO, ey=n, ez=UP)
    e0 = dv.drone_b(P, F, voa=False)
    dv.arma(P, F, e0)
    ps.volta(ant)


def torre(P, tem, em_casa, encaixes_nuca=True):
    """A torre da folha: a caixa facetada clara no anel, o escudo octogonal do canhão na frente, a barra e a luz
    redonda ciano dos lados dele (acesas com o drone em casa), a grelha atrás com as quatro divisas laranja, e no
    teto a lâmpada, a parabólica e as duas antenas. Dos lados, os berços. `encaixes_nuca` falso tira os pontos de
    encaixe dos drones de apoio da nuca (a sonda do refino os leva para os cantos, tools/sonda_refino.py)."""
    cor = COR["casco"]
    ps.no("Torre", "Casco", (0.0, Y_ANEL, 0.0))
    P.append(cilindro((0, 1.676, 0.0), (0, 1.705, 0.0), 0.335, n=32, cor=COR["grafite"]))
    cabeca = T.peca(cor)
    P.append(cabeca)
    # as emendas e os parafusos da caixa
    for s in (-1, 1):
        lado = (s, 0, 0)
        for z in (-0.38, 0.30):
            for y in (1.83, 1.95):
                q, n = T.lado(s, y, z, 0.002)
                parafuso(P, cabeca, q, n, r=0.011)
        a, n = T.lado(s, 1.99, -0.40, 0.002)
        b, _ = T.lado(s, 1.99, 0.34, 0.002)
        friso(P, cabeca, a, b, lado, larg=0.012)
        # os parafusos dos cantos de trás
        for y in (1.83, 1.95):
            q, n, _ = T.canto(s, -1, y, 0.002)
            parafuso(P, cabeca, q, n, r=0.010)
        # os pontos de encaixe da nuca (onde vão os drones de apoio): a chapa escura e as duas sapatas laranja
        if encaixes_nuca:
            p, n = T.costas(Y_APOIO, s * X_APOIO, 0.002)
            cola(P, chapa(p, n, UP, 0.118, 0.15, esp=0.008, cor=COR["grafite"]), cabeca, n)
            for k in (-1, 1):
                cola(P, chapa(soma(p, (k * 0.046, 0, 0)), n, UP, 0.036, 0.05, esp=0.012, cor=COR["laranja"]), cabeca, n,
                     False)
        # os parafusos dos cantos da frente
        for y in (1.83, 1.95):
            q, n, _ = T.canto(s, 1, y, 0.002, 0.085)
            parafuso(P, cabeca, q, n, r=0.010)
    # o teto: a emenda e o estrado do meio (onde a aranha fica)
    friso(P, cabeca, (-0.29, 2.121, -0.36), (0.29, 2.121, -0.36), UP, larg=0.012)
    estrado = cilindro((0, 2.12, -0.10), (0, 2.128, -0.10), 0.19, n=8, fase=math.pi / 8, cor=cor)
    P.append(estrado)
    for k in range(4):
        a = math.pi / 4 + math.pi / 2 * k
        parafuso(P, estrado, (0.14 * math.cos(a), 2.128, -0.10 + 0.14 * math.sin(a)), UP, r=0.012)
    # a frente: o escudo claro octogonal em volta do canhão
    escudo = oct_z((0.0, Y_CANO), 0.195, 0.44, 0.57, cor=cor)
    P.append(escudo)
    for k in range(8):
        a = 2 * math.pi * k / 8
        parafuso(P, escudo, (0.172 * math.cos(a), Y_CANO + 0.172 * math.sin(a), 0.57), Z, r=0.009)
    # o poço escuro do munhão: o escudo do canhão entra nele quando sobe e desce
    P.append(oct_z((0.0, Y_CANO), 0.152, 0.57, 0.573, cor=COR["furo"]))
    canhao(P, tem)
    # a barra ciano à direita do escudo e a luz redonda à esquerda, nos cantos da frente; a lente da lâmpada do teto
    pb, nb, tb = T.canto(1, 1, 1.89)
    pr, nr, tr = T.canto(-1, 1, 1.89)
    P.append(chapa(soma(pb, vez(nb, 0.006)), nb, UP, 0.20, 0.085, esp=0.016, cor=COR["grafite"]))
    P.append(cilindro(soma(pr, vez(nr, -0.004)), soma(pr, vez(nr, 0.022)), 0.068, n=16, cor=COR["grafite"]))
    ps.no("Faixa_Mente", "Torre", soma(pb, vez(nb, 0.014)))
    acesa = COR["mente"] if em_casa else COR["escuro"]
    luzes = [chapa(soma(pb, vez(nb, 0.016)), nb, UP, 0.16, 0.05, esp=0.006, cor=acesa, emite=em_casa),
             cilindro(soma(pr, vez(nr, 0.022)), soma(pr, vez(nr, 0.027)), 0.046, n=16, cor=acesa, emite=em_casa)]
    for p in luzes:
        p.mat = "faixa_mente"
        P.append(p)
    ps.no("Torre")
    # as costas: a grelha grande e as quatro divisas laranja em cima, à esquerda
    p, n = T.costas(1.89, 0.0, 0.003)
    gr = respiro(P, cabeca, p, n, UP, 0.19, 0.115, k=4)  # (mais estreita: os drones de apoio ficam dos lados dela)
    for k in (-1, 1):
        cola(P, chapa(soma(p, (k * 0.105, 0, 0)), n, UP, 0.02, 0.155, esp=0.014, cor=COR["grafite"]), cabeca, n, False)
        cola(P, chapa(soma(p, (0, k * 0.068, 0)), n, UP, 0.23, 0.022, esp=0.014, cor=COR["grafite"]), cabeca, n, False)
    for k in range(4):
        a, n2 = T.costas(2.035, -0.20 + 0.035 * k, 0.003)
        b, _ = T.costas(2.07, -0.18 + 0.035 * k, 0.003)
        cola(P, viga(a, b, n2, 0.003, 0.009, cor=COR["laranja"]), cabeca, n2, False)
    # o teto: a lâmpada na rampa da frente (à direita), a parabólica (à esquerda, atrás) e as duas antenas (à direita)
    lz = (0.16, 2.105, 0.20)
    P.append(bloco(soma(lz, (0, 0, -0.07)), soma(lz, (0, 0, 0.05)), Z, UP, 0.045, 0.06, 0.04, 0.052, ch=0.012,
                   cor=COR["casco"]))
    P.append(caixa((0.16, 2.10, 0.252), (0.085, 0.055, 0.006), cor=COR["grafite"]))
    P.append(chapa((0.16, 2.10, 0.257), Z, UP, 0.066, 0.038, esp=0.006, cor=COR["mente"], emite=True))
    ps.marca("Holofote", "Torre", (0.16, 2.10, 0.265))
    cd = (-0.245, 2.30, -0.435)
    P.append(caixa((-0.245, 2.135, -0.435), (0.09, 0.03, 0.09), cor=COR["grafite"]))
    P.append(cilindro((-0.245, 2.13, -0.435), (-0.245, 2.25, -0.435), 0.022, n=8, cor=COR["grafite"]))
    P.append(caixa((-0.245, 2.25, -0.435), (0.05, 0.05, 0.06), cor=COR["grafite"]))
    eixo = norm((-0.30, 0.62, 0.72))
    P.append(cilindro(soma(cd, vez(eixo, -0.035)), cd, 0.035, 0.118, n=20, cor=COR["cinza"]))
    P.append(cilindro(cd, soma(cd, vez(eixo, 0.006)), 0.118, n=20, cor=COR["prata"]))
    P.append(cilindro(cd, soma(cd, vez(eixo, 0.085)), 0.008, n=6, cor=COR["grafite"]))
    P.append(esfera(soma(cd, vez(eixo, 0.09)), 0.016, n=8, m=4, cor=COR["grafite"]))
    for x, z, alto, luz in ((0.21, -0.43, 2.585, True), (0.29, -0.49, 2.37, False)):
        P.append(cilindro((x, 2.12, z), (x, 2.20, z), 0.02, 0.013, n=8, cor=COR["grafite"]))
        P.append(cilindro((x, 2.20, z), (x, alto, z), 0.007, n=6, cor=COR["grafite"]))
        if luz:
            P.append(cilindro((x, alto, z), (x, alto + 0.035, z), 0.011, n=8, cor=COR["chama"], emite=True))
    # os berços
    for s in (-1, 1):
        berco(P, s, tem)


# ---------------------------------------------------------------- as armas do corpo


def morteiros(P):
    """Os seis tubos numa mochila nas costas do casco, abaixo do giro da torre (ela e os drones de apoio passam por
    cima, a partir de 1,70 m)."""
    y = 1.335
    p, n = C.costas(y, 0.0)
    zb = p[2]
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
            pe, topo = (x, y + 0.07, z), (x, y + 0.256, z - 0.091)  # 26° para trás: o obus sobe por trás dos drones da nuca
            ps.marca("Tubo_%d" % (i * 2 + j), "Morteiros", soma(topo, (0, 0.004, -0.001)), eixo_y=menos(topo, pe))
            P.append(cilindro(pe, topo, 0.047, n=12, cor=COR["grafite"]))
            P.append(cilindro(soma(pe, vez(menos(topo, pe), 0.74)), soma(pe, vez(menos(topo, pe), 0.80)), 0.051, n=12,
                              cor=COR["prata"]))
            P.append(cilindro(topo, soma(topo, (0, 0.004, -0.001)), 0.034, n=12, cor=COR["furo"]))
    ps.no("Casco")


def lanca_chamas(P):
    """O bico do lança-chamas embaixo da doca do drone, no queixo do chassi: vira para os dois lados atrás da mira."""
    y = 0.79  # (subiu com a doca menor: eram 0,735 m)
    z = 0.59
    ps.no("Bico", "Casco", (0.0, y, z))
    ps.marca("Bico_Boca", "Bico", (0.0, y, z + 0.29))
    P.append(viga((0, 0.90, z - 0.02), (0, y + 0.03, z - 0.02), Z, 0.03, 0.04, cor=COR["escuro"]))
    bico = caixa((0, y, z + 0.005), (0.15, 0.085, 0.19), cor=COR["grafite"])
    P.append(bico)
    for sx in (-1, 1):
        cola(P, caixa((sx * 0.076, y, z + 0.005), (0.004, 0.026, 0.12), cor=COR["laranja"]), bico, (sx, 0, 0), False)
    P.append(cilindro((0, y, z + 0.10), (0, y, z + 0.245), 0.026, n=10, cor=COR["escuro"]))
    P.append(cilindro((0, y, z + 0.16), (0, y, z + 0.18), 0.033, n=10, cor=COR["prata"]))
    P.append(cilindro((0, y, z + 0.23), (0, y, z + 0.29), 0.036, n=10, cor=COR["escuro"]))
    P.append(esfera((0.028, y - 0.022, z + 0.29), 0.013, n=8, m=4, cor=COR["chama"], emite=True))
    ps.no("Casco")


def minas(P):
    """O tambor das minas pendurado embaixo do chassi, atrás (a ideia dele): as faixas de perigo e a calha por onde
    a mina cai, entre as patas de trás."""
    yc, zc = 0.76, -0.44
    ps.no("Tambor", "Casco", (0.0, yc, zc))
    ps.marca("Minas_Saida", "Tambor", (0.0, 0.58, zc))
    for sx in (-1, 1):
        P.append(viga((sx * 0.125, 0.91, zc), (sx * 0.125, yc, zc), Z, 0.03, 0.012, cor=COR["grafite"]))
    tambor = cilindro((-0.175, yc, zc), (0.175, yc, zc), 0.155, n=18, cor=COR["grafite"])
    P.append(tambor)
    for x0 in (-0.15, 0.115):
        P.append(cilindro((x0, yc, zc), (x0 + 0.035, yc, zc), 0.159, n=18, cor=COR["laranja"]))
    for sx in (-1, 1):
        face = cilindro((sx * 0.175, yc, zc), (sx * 0.181, yc, zc), 0.135, n=18, cor=COR["escuro"])
        P.append(face)
        cola(P, cilindro((sx * 0.181, yc, zc), (sx * 0.187, yc, zc), 0.03, n=10, cor=COR["prata"]), face, (sx, 0, 0), False)
    P.append(caixa((0.0, 0.60, zc), (0.32, 0.03, 0.12), cor=COR["laranja"]))
    P.append(caixa((0.0, 0.583, zc), (0.29, 0.006, 0.08), cor=COR["furo"]))
    ps.volta("Casco")


# ---------------------------------------------------------------- a sonda


def sonda(kit, com_drone=True, mente=None):
    """As peças da sonda com o que está instalado em `kit` (as melhorias do jogo, `r.TUDO` ou `r.COMECO`)."""
    P = []
    tem = kit.__contains__
    ant = ps.no("Casco", None, (0.0, Y_Q, 0.0))
    casco(P, tem, com_drone, mente)
    torre(P, tem, com_drone)
    if tem("aranha"):
        aranha(P)
    if tem("apoio"):
        for s in (-1, 1):
            apoio(P, s)
    ps.no("Casco")
    if tem("morteiro"):
        morteiros(P)
    if tem("lanca_chamas"):
        lanca_chamas(P)
    if tem("minas"):
        minas(P)
    for s in (-1, 1):
        for fila in (1, 0, -1):
            P += pata(s, fila)
    ps.volta(ant)
    return P


def medidas(pecas):
    pts = [q for p in pecas for q in p.pts]
    return [(min(q[i] for q in pts), max(q[i] for q in pts)) for i in range(3)]


def previa_pata():
    """A pata do meio da direita sozinha, de pé, em fundo escuro: de lado, de frente e em três quartos (o desenho 2D,
    para acertar a forma antes do jogo). Rodar: python3 tools/sonda_fable.py --pata"""
    os.makedirs(SAIDA, exist_ok=True)
    ps.NOS.clear()
    ps.MARCAS.clear()
    ps.no("Casco", None, (0.0, Y_Q, 0.0))
    P = pata(1, 0)
    c, sn = math.cos(math.radians(38.0)), math.sin(math.radians(38.0))
    ci, si = math.cos(math.radians(16.0)), math.sin(math.radians(16.0))

    def quartos(p):
        x, z = p[0] * c + p[2] * sn, -p[0] * sn + p[2] * c  # gira em y: a frente da pata (o +x) vem para quem vê
        return (z, p[1] * ci - x * si * 0.0 + x * si * 0.35, x)
    ps.VISTAS["pata_lado"] = lambda p: (p[0], p[1], p[2])
    ps.VISTAS["pata_dentro"] = lambda p: (-p[0], p[1], -p[2])
    ps.VISTAS["pata_frente"] = lambda p: (p[2], p[1], p[0])
    ps.VISTAS["pata_quartos"] = quartos
    nomes = []
    for v in ("pata_lado", "pata_frente", "pata_quartos", "pata_dentro"):
        svg, _ = ps.desenhar(P, v, 760.0, margem=0.12, tags=False, ordem="centro")
        with open(os.path.join(SAIDA, v + ".svg"), "w") as arq:
            arq.write(svg)
        nomes.append(v)
    imgs = "".join('<div style="display:inline-block;margin:6px;vertical-align:bottom;background:#1b1e26">'
                   '<img src="%s.svg"><div style="color:#ccc;font:13px sans-serif">%s</div></div>' % (n, n) for n in nomes)
    html = os.path.join(SAIDA, "previa_pata.html")
    with open(html, "w") as arq:
        arq.write('<html><body style="margin:0;background:#1b1e26;width:2600px">%s</body></html>' % imgs)
    png = os.path.join(SAIDA, "previa_pata.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2600,1150", "file://" + html],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("PRÉVIA", png, len(P), "peças")


def main():
    """A prévia: as vistas retas na escala da folha dele (348 px por metro), a sonda crua e com tudo."""
    if "--pata" in sys.argv:
        return previa_pata()
    import recon02_mente as rm
    os.makedirs(SAIDA, exist_ok=True)
    S = 348.0
    nomes = []
    for nome, kit in (("crua", r.COMECO), ("tudo", r.TUDO)):
        ps.NOS.clear()
        ps.MARCAS.clear()
        P = sonda(kit, com_drone=True, mente=rm.mente_a)
        m = medidas(P)
        print("%s: %d peças; x %.2f a %.2f, y %.2f a %.2f, z %.2f a %.2f" % (nome, len(P), m[0][0], m[0][1], m[1][0],
                                                                         m[1][1], m[2][0], m[2][1]))
        for v in ("frente", "costas", "esquerda", "topo"):
            svg, _ = ps.desenhar(P, v, S, margem=0.2, tags=False)
            with open(os.path.join(SAIDA, "%s_%s.svg" % (nome, v)), "w") as arq:
                arq.write(svg)
            nomes.append("%s_%s" % (nome, v))
    imgs = "".join('<div style="display:inline-block;margin:6px;vertical-align:bottom;background:#1b1e26">'
                   '<img src="%s.svg"><div style="color:#ccc;font:13px sans-serif">%s</div></div>' % (n, n) for n in nomes)
    html = os.path.join(SAIDA, "previa.html")
    with open(html, "w") as arq:
        arq.write('<html><body style="margin:0;background:#1b1e26;width:3900px">%s</body></html>' % imgs)
    png = os.path.join(SAIDA, "previa.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=3900,2200", "file://" + html],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("PRÉVIA", png)


if __name__ == "__main__":
    sys.exit(main())
