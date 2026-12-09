#!/usr/bin/env python3
"""Os destacáveis escolhidos (docs/VISUAL-SONDA.md §11 e §11.3): o drone padrão B (braços dobráveis) com as
ferramentas (a arma, a solda e a caixa de munição) e a aranha de guarda A (a RECON pequena).

A escolha dele (2026-12-08): "drone B, aranha A (coloca o cano da arma na torre da aranha ao centro). Se nao fugir
muito do design, coloca a arma do drone e da aranha um pouco maior e uma caixa de muniçao em algum lugar que
realistamente faria sentido". As armas cresceram 35 % (`ARMA_K`); a caixa de munição vai presa no lado da arma (no
drone, sobe e desce com ela) e no lado da torre (na aranha, gira com ela), com a calha de alimentação até a janela.

Usado pela folha (`tools/destacaveis.py`), pela sonda (os guardados na baia, `tools/recon02.py`) e pelos modelos do
jogo (`tools/recon02_glb.py`: drone.glb, as ferramentas e aranha.glb). Com `nos`, as peças vão nas juntas que o jogo
mexe (as hélices, a arma, a torre, as coxas e as canelas).
Metros; x para a direita, y para cima, z para a frente.
"""
import math

import proposta_sonda as ps
import recon02 as r
import recon02_mente as rm
from proposta_sonda import Peca, cilindro, cruz, esfera, loft, norm, soma, vez
from recon02 import COR, UP, Z, bloco, cola, disco_junta, painel, parafuso, sulco, viga

DISCO = "#4a5058"  # o borrão da hélice girando
ARMA_K = 1.35  # as armas do drone e da aranha, maiores que na folha das propostas (pedido dele)
LUZ = "luz_drone"  # a faixa que o jogo pinta (a carga do drone, a vida da aranha)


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


def junta(nos, nome, pai, F, pivo, mira=None, cima=None):
    """Uma junta do modelo do jogo (só com `nos`): daqui em diante as peças ficam nela. Devolve a anterior."""
    if not nos:
        return None
    return ps.no(nome, pai, F.p(pivo), None if mira is None else F.p(mira), None if cima is None else F.d(cima))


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


def helice(P, F, c, eixo, R, gira=True, pas=2, fase=0.0, nome=None, pai=None):
    """O rotor: o borrão do giro (voando) ou as pás paradas, o cubo prata. `nome`: a junta dele (gira no jogo)."""
    ant = ps.no(nome, pai, F.p(c)) if nome else None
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
    if nome:
        ps.volta(ant)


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


def arma(P, F, e0, k=ARMA_K, nos=False):
    """A metralhadora leve no garfo (o garfo fica no drone, a arma sobe e desce nele): a caixa grafite, a tampa
    branca, o cano com a camisa, a boca prata e a mira vermelha. A caixa de munição vai presa no lado esquerdo da
    arma (sobe e desce com ela) e entra pela calha na janela de alimentação, como numa metralhadora de verdade."""
    G = Ref(F.p(e0), F.k * k, ey=F.ey, ez=F.ez)
    ant = junta(nos, "Ferramenta", None, G, (0, 0, 0))
    for s in (-1, 1):
        P.append(vg(G, (s * 0.048, 0.0, 0.0), (s * 0.048, -0.07, 0.0), (0, 0, 1), 0.035, 0.007, ch=0.004,
                    cor=COR["grafite"]))
        P.append(cl(G, (s * 0.055, -0.065, 0.0), (s * 0.063, -0.065, 0.0), 0.022, n=14, cor=COR["laranja"]))
    junta(nos, "Arma", "Ferramenta", G, (0, -0.065, 0))
    yc = -0.075
    rec = bx(G, (0, yc, 0.01), 0.07, 0.065, 0.19, ch=0.012, cor=COR["grafite"])
    P.append(rec)
    tampa = cola(P, bx(G, (0, yc + 0.037, 0.0), 0.06, 0.01, 0.13, ch=0.003, cor=COR["casco"]), rec, G.d(0, 1, 0))
    fr(P, G, tampa, (0, yc + 0.043, -0.05), (0, yc + 0.043, 0.05), (0, 1, 0), larg=0.012, cor=COR["laranja"])
    fe(P, G, rec, (0.036, yc, 0.02), (1, 0, 0), (0, 0, 1), k=2, comp=0.08, passo=0.02)
    P.append(cl(G, (0, yc + 0.005, 0.10), (0, yc + 0.005, 0.22), 0.022, n=14, cor=COR["escuro"]))
    P.append(cl(G, (0, yc + 0.005, 0.16), (0, yc + 0.005, 0.175), 0.025, n=14, cor=COR["laranja"]))
    P.append(cl(G, (0, yc + 0.005, 0.22), (0, yc + 0.005, 0.33), 0.012, n=12, cor=COR["escuro"]))
    P.append(cl(G, (0, yc + 0.005, 0.31), (0, yc + 0.005, 0.345), 0.017, n=12, cor=COR["prata"]))
    # a caixa de munição do lado esquerdo e a calha que sobe até a janela de alimentação
    mun = bx(G, (-0.083, yc - 0.012, -0.025), 0.05, 0.085, 0.12, ch=0.008, cor=COR["laranja"])
    P.append(mun)
    fr(P, G, mun, (-0.109, yc + 0.012, -0.075), (-0.109, yc + 0.012, 0.025), (-1, 0, 0), larg=0.01, cor=COR["escuro"])
    P.append(bx(G, (-0.083, yc + 0.033, -0.025), 0.054, 0.008, 0.124, ch=0.002, cor=COR["grafite"]))
    P.append(bx(G, (-0.109, yc - 0.03, -0.025), 0.006, 0.02, 0.03, cor=COR["prata"]))
    q0, q1, q2 = (-0.083, yc + 0.035, 0.0), (-0.07, yc + 0.052, 0.022), (-0.038, yc + 0.022, 0.035)
    P.append(vg(G, q0, q1, (1, 0, 0), 0.008, 0.017, cor=COR["grafite"]))
    P.append(vg(G, q1, q2, (0, 1, 0), 0.008, 0.017, cor=COR["grafite"]))
    mira = cl(G, (0.045, yc + 0.02, 0.08), (0.045, yc + 0.02, 0.10), 0.016, n=12, cor=COR["grafite"])
    P.append(mira)
    cola(P, cl(G, (0.045, yc + 0.02, 0.10), (0.045, yc + 0.02, 0.104), 0.011, n=12, cor="#e0463a", emite=True),
         mira, G.d(0, 0, 1), False)
    if nos:
        ps.marca("Boca", "Arma", G.p(0, yc + 0.005, 0.345))
        ps.volta(ant)


def solda(P, F, e0, nos=False):
    """A solda: o braço de dois pedaços dobrado para a frente, a tocha na ponta com a chama acesa, os dois tanques de
    gás dos lados com as faixas laranja, a mangueira e o farol de trabalho."""
    G = Ref(F.p(e0), F.k, ey=F.ey, ez=F.ez)
    ant = junta(nos, "Ferramenta", None, G, (0, 0, 0))
    y, z = 0.0, 0.0
    ombro = bx(G, (0, y - 0.025, z), 0.07, 0.05, 0.07, ch=0.01, cor=COR["grafite"])
    P.append(ombro)
    dj(P, G, (0.036, y - 0.03, z), (1, 0, 0), 0.026, host=ombro)
    cot = (0.0, y - 0.11, z + 0.13)
    P.append(vg(G, (0, y - 0.03, z), cot, (1, 0, 0), 0.024, 0.03, ch=0.008, cor=COR["casco"]))
    P.append(cl(G, (-0.035, cot[1], cot[2]), (0.035, cot[1], cot[2]), 0.034, n=16, cor=COR["grafite"]))
    dj(P, G, (0.035, cot[1], cot[2]), (1, 0, 0), 0.024)
    pulso = (0.0, y - 0.19, z + 0.20)
    P.append(vg(G, cot, pulso, (1, 0, 0), 0.016, 0.02, ch=0.005, cor=COR["grafite"]))
    P.append(es(G, pulso, 0.024, n=12, m=6, cor=COR["laranja"]))
    bico0 = soma(pulso, (0, -0.02, 0.02))
    bico1 = soma(pulso, (0, -0.075, 0.07))
    P.append(cl(G, bico0, bico1, 0.02, 0.009, n=12, cor=COR["prata"]))
    P.append(es(G, soma(bico1, (0, -0.012, 0.012)), 0.017, n=10, m=5, cor=COR["chama"], emite=True))
    for s in (-1, 1):
        tanque = cl(G, (s * 0.082, y - 0.04, z - 0.11), (s * 0.082, y - 0.04, z + 0.07), 0.034, n=16, cor=COR["casco"])
        P.append(tanque)
        P.append(cl(G, (s * 0.082, y - 0.04, z - 0.02), (s * 0.082, y - 0.04, z + 0.005), 0.0355, n=16,
                    cor=COR["laranja"]))
        P.append(cl(G, (s * 0.082, y - 0.04, z + 0.07), (s * 0.082, y - 0.04, z + 0.09), 0.012, n=10, cor=COR["prata"]))
    P.append(vg(G, (0.082, y - 0.04, z + 0.09), (0.02, y - 0.10, z + 0.13), (0, 1, 0), 0.006, 0.006,
                cor=COR["escuro"]))
    luz = bx(G, (0, y - 0.05, z - 0.06), 0.06, 0.03, 0.03, ch=0.005, cor=COR["escuro"])
    P.append(luz)
    cola(P, ch_(G, (0, y - 0.066, z - 0.06), (0, -1, 0), (0, 0, 1), 0.045, 0.02, esp=0.003, cor=COR["farol"],
                emite=True), luz, G.d(0, -1, 0), False)
    if nos:
        ps.marca("Bico", "Ferramenta", G.p(soma(bico1, (0, -0.02, 0.02))))
        ps.volta(ant)


CAIXA = (0.50, 0.26, 0.34)  # a caixa de munição no drone 1×: largura, altura, fundo
CABO = 0.22  # do engate até a tampa


def caixote(P, F, c, nos=False):
    """A caixa de munição (centro em `c`): o corpo grafite, a tampa branca, as cantoneiras laranja, a faixa de perigo
    nos lados compridos, o desenho das balas e as alças prata."""
    W, H, D = CAIXA
    ant = junta(nos, "Caixa", None, F, c)
    x, yc, z = c
    yt = yc + H / 2
    corpo = bx(F, (0, yc, z), W, H, D, ch=0.02, cor=COR["grafite"])
    P.append(corpo)
    tampa = bx(F, (0, yt + 0.012, z), W + 0.02, 0.03, D + 0.02, ch=0.01, cor=COR["casco"])
    P.append(tampa)
    for sx in (-1, 1):
        for sz in (-1, 1):
            P.append(bx(F, (sx * (W / 2 - 0.01), yc, z + sz * (D / 2 - 0.01)), 0.045, H + 0.01, 0.045, ch=0.006,
                        cor=COR["laranja"]))
            pf(P, F, tampa, (sx * (W / 2 - 0.05), yt + 0.027, z + sz * (D / 2 - 0.05)), (0, 1, 0), r0=0.01)
            b = (sx * (W / 2 - 0.06), yt + 0.03, z + sz * (D / 2 - 0.06))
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
    if nos:
        ps.volta(ant)


def caixa(P, F, e0, cabo=CABO):
    """A caixa pendurada nos quatro cabos, do engate aberto em cruz até os cantos da tampa (a folha; no jogo os
    cabos são do `DroneCarga`)."""
    W, H, D = CAIXA
    x, y, z = e0
    yt = y - cabo
    for sx in (-1, 1):
        for sz in (-1, 1):
            a = (sx * 0.05, y + 0.005, z + sz * 0.04)
            b = (sx * (W / 2 - 0.06), yt + 0.03, z + sz * (D / 2 - 0.06))
            P.append(cl(F, a, b, 0.0055, n=6, cor=COR["escuro"]))
    caixote(P, F, (0.0, yt - H / 2, z))


# ---------------------------------------------------------------- o drone padrão (B, braços dobráveis)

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


def drone_b(P, F, voa=True, nos=False):
    """O casco comprido (branco em cima, grafite embaixo) com a espinha e a faixa de luz (a carga: ciano cheio,
    laranja no fim), a bola da câmera no nariz e quatro braços em junta de dobradiça; voando, abrem em X com as
    hélices abertas; guardado, dobram junto do casco (os da frente para trás, por cima, e os de trás para a frente).
    Devolve o engate. `nos`: as juntas do jogo (o drone, as quatro hélices e a marca do engate)."""
    ant = junta(nos, "Drone", None, F, (0, 0, 0))
    cima = Peca(loft([_b_sec(F, z, w, ht, hb, 0, 180) for z, w, ht, hb in B_SEC]), COR["casco"])
    baixo = Peca(loft([_b_sec(F, z, w, ht, hb, 180, 360) for z, w, ht, hb in B_SEC]), COR["grafite"])
    P += [cima, baixo]
    esp = cola(P, bx(F, (0, 0.074, -0.02), 0.035, 0.012, 0.24, ch=0.004, cor=COR["grafite"]), cima, F.d(0, 1, 0))
    faixa = fr(P, F, esp, (0, 0.081, -0.12), (0, 0.081, 0.08), (0, 1, 0), larg=0.014, cor=COR["mente"])
    faixa.emite = True
    if nos:
        faixa.mat = LUZ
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
            nome = "Helice_" + ("F" if sz > 0 else "T") + ("D" if sx > 0 else "E")
            helice(P, F, soma(ponta, (0, 0.032, 0)), (0, 1, 0), B_R if voa else 0.13, gira=voa and not nos,
                   fase=(0.6 if voa else -ang), nome=nome if nos else None, pai="Drone")
    e0 = engate(P, F, baixo, -0.05)
    if nos:
        ps.marca("Engate", "Drone", F.p(e0))
        ps.volta(ant)
    return e0


# ---------------------------------------------------------------- a aranha de guarda (A, a RECON pequena)

# as seis patas: (lado, fila) com a fila +1 na frente; o grupo 0 do tripé é o do jogo (0, 3 e 4)
PATAS = ((-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1))
TRIPE = (0, 3, 4)
ALTO = {"anda": 0.55, "parada": 0.55, "crava": 0.34}


def indice_jogo(sx, fila):
    """O número da pata no `AranhaGuarda.PATAS` (lá a frente é -Z: 0 e 1 na frente, 4 e 5 atrás)."""
    return {1: 0, 0: 2, -1: 4}[fila] + (1 if sx > 0 else 0)


def pes(pose, alt, sx, fila, k, alcance=0.80, frente=0.46):
    """Onde vai o pé (no referencial do corpo, o chão em -alt): andando, um tripé no ar e à frente; cravada, mais
    aberta e enfiada no chão; parada, todas no chão."""
    if pose == "crava":
        return (sx * (alcance + 0.16), -alt - 0.04, fila * (frente + 0.12))
    if pose == "parada":
        return (sx * alcance, -alt, fila * frente)
    if k in TRIPE:
        return (sx * alcance, -alt + 0.10, fila * frente + 0.09)
    return (sx * alcance, -alt, fila * frente - 0.06)


def joelho(q0, q1, alto, fora):
    m = vez(soma(q0, q1), 0.5)
    sx = 1 if q1[0] > q0[0] else -1
    return (m[0] + sx * fora, m[1] + alto, m[2])


def torreta(P, F, y, z=0.0, larg=0.22, alto=0.12, comp=0.28, nos=False, pai=None):
    """A torre da aranha: o anel grafite, a caixa branca chanfrada, a metralhadora saindo do meio da frente (o cano
    com a camisa e a boca prata), a faixa da mente em cima do cano (ciano: quem mira é a mente), a lente do sensor do
    lado e a caixa de munição laranja presa no lado esquerdo, com a calha que entra na torre."""
    K = ARMA_K
    ant = junta(nos, "Torre", pai, F, (0, y, z))
    anel = cl(F, (0, y, z), (0, y + 0.025, z), 0.125, n=20, cor=COR["grafite"])
    P.append(anel)
    yc = y + 0.025 + alto / 2
    zf = z - 0.01 + comp / 2
    cx = bx(F, (0, yc, z - 0.01), larg, alto, comp, ch=0.03, cor=COR["casco"])
    P.append(cx)
    fr(P, F, cx, (0, yc + alto / 2 + 0.003, z - 0.11), (0, yc + alto / 2 + 0.003, z + 0.05), (0, 1, 0), larg=0.03,
       cor=COR["laranja"])
    faixa = cola(P, ch_(F, (0, yc + 0.035, zf + 0.002), (0, 0, 1), (0, 1, 0), 0.12, 0.014, esp=0.003,
                        cor=COR["mente"], emite=True), cx, F.d(0, 0, 1), False)
    if nos:
        faixa.mat = LUZ
    for s in (-1, 1):
        su(P, F, cx, COR["casco"], (s * (larg / 2 + 0.001), yc + 0.012, z - 0.11), (s * (larg / 2 + 0.001), yc + 0.012,
           z + 0.09), (s, 0, 0), (0, 1, 0))
        pf(P, F, cx, (s * 0.07, yc + alto / 2 + 0.001, z - 0.10), (0, 1, 0))
    # a metralhadora no meio da frente: a máscara, a camisa com o anel laranja, o cano e a boca
    yb = yc - 0.01
    masc = bx(F, (0, yb, zf + 0.012), 0.09 * K * 0.8, 0.075, 0.03, ch=0.01, cor=COR["grafite"])
    P.append(masc)
    for s in (-1, 1):
        pf(P, F, masc, (s * 0.03, yb + 0.025, zf + 0.028), (0, 0, 1), r0=0.007)
    L = (0.12, 0.27)
    P.append(cl(F, (0, yb, zf + 0.02), (0, yb, zf + L[0] * K), 0.024 * K, n=14, cor=COR["escuro"]))
    P.append(cl(F, (0, yb, zf + 0.05 * K), (0, yb, zf + 0.065 * K), 0.027 * K, n=14, cor=COR["laranja"]))
    P.append(cl(F, (0, yb, zf + L[0] * K), (0, yb, zf + L[1] * K), 0.0125 * K, n=12, cor=COR["escuro"]))
    boca = (0, yb, zf + (L[1] + 0.035) * K)
    P.append(cl(F, (0, yb, zf + (L[1] - 0.01) * K), boca, 0.018 * K, n=12, cor=COR["prata"]))
    # o sensor à direita do cano
    sens = cl(F, (0.07, yc + 0.015, zf), (0.07, yc + 0.015, zf + 0.012), 0.022, n=14, cor=COR["grafite"])
    P.append(sens)
    cola(P, cl(F, (0.07, yc + 0.015, zf + 0.012), (0.07, yc + 0.015, zf + 0.016), 0.015, n=14, cor=COR["vidro"]), sens,
         F.d(0, 0, 1), False)
    # a caixa de munição no lado esquerdo, presa na torre (gira com ela), e a calha que entra pela parede
    xm = -(larg / 2 + 0.04)
    mun = bx(F, (xm, yc - 0.005, z - 0.02), 0.07, 0.1, 0.16, ch=0.01, cor=COR["laranja"])
    P.append(mun)
    fr(P, F, mun, (xm - 0.036, yc + 0.02, z - 0.09), (xm - 0.036, yc + 0.02, z + 0.05), (-1, 0, 0), larg=0.012,
       cor=COR["escuro"])
    P.append(bx(F, (xm, yc + 0.048, z - 0.02), 0.074, 0.01, 0.164, ch=0.003, cor=COR["grafite"]))
    P.append(bx(F, (xm - 0.036, yc - 0.03, z - 0.02), 0.006, 0.025, 0.035, cor=COR["prata"]))
    q0, q1, q2 = (xm + 0.01, yc + 0.05, z + 0.02), (xm + 0.035, yc + 0.065, z + 0.05), (-larg / 2, yc + 0.03, z + 0.07)
    P.append(vg(F, q0, q1, (0, 0, 1), 0.01, 0.022, cor=COR["grafite"]))
    P.append(vg(F, q1, q2, (0, 0, 1), 0.01, 0.022, cor=COR["grafite"]))
    if nos:
        ps.marca("Boca", "Torre", F.p(boca))
        ps.volta(ant)


def cacamba(P, F, y, z=0.0, nos=False, pai=None, cristal="#7fd3ea"):
    """A caçamba da aranha de obra (no lugar da torre; a base A3, VISUAL-BASE §10): a base grafite, as paredes brancas
    com a borda laranja, a frente mais baixa (por onde despeja) e a carga de cristais à parte (`Carga`, que o jogo
    mostra cheia)."""
    P.append(bx(F, (0, y + 0.01, z), 0.40, 0.02, 0.48, ch=0.006, cor=COR["grafite"]))
    h, y0 = 0.12, y + 0.02
    for s in (-1, 1):
        lado = bx(F, (s * 0.19, y0 + h / 2, z), 0.02, h, 0.48, ch=0.004, cor=COR["casco"])
        P.append(lado)
        P.append(bx(F, (s * 0.19, y0 + h + 0.006, z), 0.03, 0.012, 0.49, cor=COR["laranja"]))
        fe(P, F, lado, (s * 0.201, y0 + h * 0.45, z - 0.08), (s, 0, 0), (0, 0, 1), k=3, comp=0.16, passo=0.022)
        pf(P, F, lado, (s * 0.201, y0 + h * 0.7, z + 0.17), (s, 0, 0))
    P.append(bx(F, (0, y0 + h / 2, z - 0.23), 0.40, h, 0.02, ch=0.004, cor=COR["casco"]))
    P.append(bx(F, (0, y0 + h + 0.006, z - 0.23), 0.41, 0.012, 0.03, cor=COR["laranja"]))
    hf = h * 0.55
    P.append(bx(F, (0, y0 + hf / 2, z + 0.23), 0.40, hf, 0.02, ch=0.004, cor=COR["casco"]))
    P.append(bx(F, (0, y0 + hf + 0.006, z + 0.23), 0.41, 0.012, 0.03, cor=COR["laranja"]))
    ant = junta(nos, "Carga", pai, F, (0, y0, z))
    for (cx, cz, alto, inc, r0) in ((-0.08, -0.08, 0.13, (-0.4, 0.2), 0.045), (0.06, -0.1, 0.16, (0.3, -0.1), 0.05),
                                     (0.0, 0.05, 0.12, (0.1, 0.4), 0.04), (-0.1, 0.1, 0.09, (-0.3, 0.3), 0.035),
                                     (0.11, 0.09, 0.1, (0.4, 0.2), 0.035), (0.0, -0.17, 0.08, (0.0, -0.3), 0.03)):
        a = (cx, y0, cz)
        b = (cx + inc[0] * alto * 0.4, y0 + alto, cz + inc[1] * alto * 0.4)
        P.append(cl(F, a, b, r0, 0.006, n=6, cor=cristal, emite=True))
    if nos:
        ps.volta(ant)


def broca(P, F, y, z, nos=False, pai=None):
    """A broca da aranha de obra, embaixo dos faróis: o suporte grafite, o anel laranja e a ponta prata em espiral
    (`Broca`, que o jogo gira minerando)."""
    P.append(bx(F, (0, y + 0.01, z - 0.02), 0.12, 0.05, 0.06, ch=0.01, cor=COR["grafite"]))
    ant = junta(nos, "Broca", pai, F, (0, y, z))
    P.append(cl(F, (0, y, z), (0, y, z + 0.03), 0.045, n=14, cor=COR["grafite"]))
    P.append(cl(F, (0, y, z + 0.03), (0, y, z + 0.045), 0.048, n=14, cor=COR["laranja"]))
    P.append(cl(F, (0, y, z + 0.045), (0, y, z + 0.17), 0.038, 0.004, n=8, cor=COR["prata"]))
    for k in range(3):
        a = k * 2.0944
        q0 = (math.cos(a) * 0.03, y + math.sin(a) * 0.03, z + 0.05)
        q1 = (math.cos(a + 1.2) * 0.012, y + math.sin(a + 1.2) * 0.012, z + 0.14)
        P.append(cl(F, q0, q1, 0.008, 0.003, n=6, cor=COR["escuro"]))
    if nos:
        ps.volta(ant)


def aranha_a(P, F, pose="anda", nos=False, obra=False):
    """A RECON-02 pequena: o corpo chanfrado branco com a barriga grafite e a cinta laranja, os tamborzinhos dos
    quadris, as coxas brancas em armadura, os joelhos com o disco laranja, as canelas grafite com a luva branca e os
    pés de ponta prata (para cravar). A torre com a metralhadora em cima. `nos`: as juntas do jogo (o corpo, a torre,
    a coxa e a canela de cada pata, que olham para o joelho e para o pé, e a marca do pé). `obra`: a aranha de obra da
    base (VISUAL-BASE §10), com a caçamba no lugar da torre e a broca na frente."""
    alt = ALTO.get(pose, 0.55)
    ant = junta(nos, "Aranha", None, F, (0, 0, 0))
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
    if obra:
        cacamba(P, F, 0.09, z=-0.01, nos=nos, pai="Aranha")
        broca(P, F, -0.035, 0.31, nos=nos, pai="Aranha")
    else:
        torreta(P, F, 0.09, z=0.04, nos=nos, pai="Aranha")
    for k, (sx, fila) in enumerate(PATAS):
        kj = indice_jogo(sx, fila)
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
            Kn = (sx * 0.50 if pose == "crava" else sx * 0.43, Kn[1], Kn[2])
        H1 = (sx * 0.29, H[1], H[2])
        junta(nos, "Ar_Coxa_%d" % kj, "Aranha", F, H1, mira=Kn, cima=(0, 0, 1))
        coxa = vg(F, H1, Kn, (0, 1, 0), 0.04, 0.032, 0.03, 0.026, ch=0.01, cor=COR["casco"])
        P.append(coxa)
        P.append(cl(F, (Kn[0], Kn[1], Kn[2] - 0.035), (Kn[0], Kn[1], Kn[2] + 0.035), 0.036, n=16, cor=COR["grafite"]))
        for sz in (-1, 1):
            dj(P, F, (Kn[0], Kn[1], Kn[2] + sz * 0.035), (0, 0, sz), 0.03)
        junta(nos, "Ar_Canela_%d" % kj, "Aranha", F, Kn, mira=Pe, cima=(0, 0, 1))
        dpe = norm(soma(Pe, vez(Kn, -1)))
        ponta0 = soma(Pe, vez(dpe, -0.08))
        P.append(vg(F, Kn, ponta0, (0, 0, 1), 0.019, 0.019, cor=COR["grafite"]))
        luva0 = soma(vez(Kn, 0.88), vez(ponta0, 0.12))
        luva1 = soma(vez(Kn, 0.30), vez(ponta0, 0.70))
        # (a luva e a faixa por cima do osso, no desenho)
        P.append(vg(F, luva0, luva1, (0, 0, 1), 0.036, 0.034, 0.026, 0.026, ch=0.008, cor=COR["casco"], vies=0.05))
        meio = soma(vez(luva0, 0.6), vez(luva1, 0.4))
        P.append(vg(F, meio, soma(meio, vez(dpe, 0.03)), (0, 0, 1), 0.0375, 0.0355, cor=COR["laranja"], vies=0.06))
        P.append(cl(F, soma(ponta0, vez(dpe, -0.01)), soma(ponta0, vez(dpe, 0.02)), 0.03, n=12, cor=COR["grafite"]))
        P.append(cl(F, soma(ponta0, vez(dpe, 0.02)), soma(ponta0, vez(dpe, 0.03)), 0.031, n=12, cor=COR["laranja"]))
        P.append(cl(F, soma(ponta0, vez(dpe, 0.03)), soma(Pe, vez(dpe, 0.04)), 0.026, 0.003, n=12, cor=COR["prata"]))
        if nos:
            ps.marca("Ar_Pe_%d" % kj, "Ar_Canela_%d" % kj, F.p(Pe))
            ps.no("Aranha")
    if nos:
        ps.volta(ant)
