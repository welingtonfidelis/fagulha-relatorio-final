#!/usr/bin/env python3
"""A base na fase visual (docs/VISUAL-BASE.md §6): três caminhos em 2D, com a sonda RECON-02 do jogo ao lado para a
escala.

  A. A nave que se abre: o casco da descida em seis pernas, quatro pétalas no chão (o berço do corpo novo, o pouso
     dos drones, a vaga da sonda, a doca dos extratores), a torre com o mastro e o farol.
  B. O acampamento: a cúpula da mente no meio e os módulos em volta (o hangar do corpo, as plataformas dos drones, o
     silo dos extratores, os painéis, a torre de treliça); cresce com cápsulas que caem da órbita.
  C. A fábrica-mãe: um corpo pesado em quatro pernas de plataforma, o guindaste longo com o corpo novo pendurado, a
     chaminé, a esteira, as baias dos drones; extratores de seis patas.

Cada caminho: a base pronta de três quartos (estágio 3), a planta com as trilhas, a silhueta de noite de longe e o
pouso (estágio 0). Tudo do mesmo motor das folhas da sonda (`proposta_sonda.py`): peças convexas projetadas sem
perspectiva, sombreado chapado, contorno escuro.

Rodar: python3 tools/rascunhos_base.py  ->  tools/capturas/base/folha_base.png
Metros; x para a direita, y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import random
import re
import subprocess

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, caixa, cilindro, esfera, loft, prisma_y

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "base")

C = dict(r.COR)
C.update({
    "deck": "#4b4e54",       # o piso das plataformas
    "chao": "#5a524a",       # o chão do planeta em volta
    "batido": "#4a433c",     # o chão pisoteado da base
    "trilha": "#3d3732",
    "queimado": "#2d2926",
    "pedra": "#625c55",
    "cristal": "#86dcff",
    "painel": "#26406a",
    "vapor": "#d8d5ce",
    "vermelho": "#ff5a48",
    "poca": "#5a3e22",       # a poça de luz no chão, de noite
    "calcada": "#6f6a63",
})
EMITE = {C["mente"], C["farol"], C["chama"], C["cristal"], C["vermelho"], C["poca"]}
NOITE = "#0c1018"

# ---------------------------------------------------------------- peças e transformações


def P(faces, cor, **kw):
    return Peca(faces, cor, **kw)


def mover(pecas, em=(0.0, 0.0, 0.0), yaw=0.0, esc=1.0):
    """Pecas giradas em volta de y (graus), escaladas e postas em `em` (os adesivos e os lisos seguem)."""
    a = math.radians(yaw)
    c, s = math.cos(a), math.sin(a)

    def t(q):
        x, y, z = q[0] * esc, q[1] * esc, q[2] * esc
        return (x * c + z * s + em[0], y + em[1], -x * s + z * c + em[2])

    def g(v):
        return (v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c)
    novas, mapa = [], {}
    for p in pecas:
        n = Peca([[t(q) for q in f] for f in p.faces], p.cor, emite=p.emite, grupo=p.grupo, vies=p.vies,
                 contorno=p.contorno)
        for k in ("liso",):
            if hasattr(p, k):
                setattr(n, k, getattr(p, k))
        if hasattr(p, "fora"):
            n.fora = g(p.fora) if p.fora is not None else None
        mapa[id(p)] = n
        novas.append(n)
    for p in pecas:
        h = getattr(p, "sobre", None)
        if h is not None:
            mapa[id(p)].sobre = mapa.get(id(h))
            if not hasattr(mapa[id(p)], "fora"):
                mapa[id(p)].fora = None
    return novas


def plano(pts, y0, y1, cor, **kw):
    """Uma chapa deitada: o polígono convexo `pts` [(x, z)] de y0 a y1."""
    return P(loft([[(x, y0, z) for x, z in pts], [(x, y1, z) for x, z in pts]]), cor, **kw)


def disco(c, r_, cor, y=0.0, alto=0.03, n=40, vies=-9000.0, **kw):
    return cilindro((c[0], y, c[2]), (c[0], y + alto, c[2]), r_, n=n, cor=cor, vies=vies, contorno=False, **kw)


def faixa(a, b, w, cor, vies=-8500.0, y=0.04):
    dx, dz = b[0] - a[0], b[2] - a[2]
    L = math.hypot(dx, dz) or 1.0
    nx, nz = -dz / L * w / 2, dx / L * w / 2
    pts = [(a[0] + nx, a[2] + nz), (b[0] + nx, b[2] + nz), (b[0] - nx, b[2] - nz), (a[0] - nx, a[2] - nz)]
    return plano(pts, y, y + 0.01, cor, vies=vies, contorno=False)


def trilha(pts, w=1.6, cor=None, marcas=True, semente=1):
    """A trilha batida dos extratores, com as marcas das patas."""
    cor = cor or C["trilha"]
    out = [faixa(pts[i], pts[i + 1], w, cor) for i in range(len(pts) - 1)]
    for q in pts[1:-1]:
        out.append(disco(q, w / 2, cor, alto=0.012, n=12, vies=-8500.0))
    if marcas:
        rng = random.Random(semente)
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            L = math.hypot(b[0] - a[0], b[2] - a[2])
            for k in range(int(L / 1.6)):
                f = (k + rng.random() * 0.5) / max(1.0, L / 1.6)
                x = a[0] + (b[0] - a[0]) * f + rng.uniform(-0.5, 0.5)
                z = a[2] + (b[2] - a[2]) * f + rng.uniform(-0.5, 0.5)
                out.append(disco((x, 0, z), 0.16, C["queimado"], y=0.05, alto=0.01, n=6, vies=-8000.0))
    return out


def viga(a, b, r_, cor, **kw):
    return cilindro(a, b, r_, n=8, cor=cor, **kw)


def luz(c, r_=0.18, cor=None):
    return esfera(c, r_, n=10, m=5, cor=cor or C["farol"], emite=True)


def poca(c, r_, cor=None):
    """A poça de luz no chão (só de noite)."""
    return disco(c, r_, cor or C["poca"], y=0.06, alto=0.01, n=28, vies=-7000.0, emite=True, grupo="noite")


# ---------------------------------------------------------------- o que se repete nas três


def sonda_rc(em, yaw):
    ps.NOS.clear()
    ps.MARCAS.clear()
    return mover(r.sonda(r.COMECO), em, yaw)


def extrator(em, yaw, carregado=True, patas=4):
    """O robô extrator (1,7 m): o corpo branco, o sensor com o olho, o cesto com o minério, as patas."""
    out = [caixa((0, 1.0, 0), (0.95, 0.55, 1.5), cor=C["casco"]),
           caixa((0, 0.68, 0), (0.75, 0.12, 1.3), cor=C["grafite"]),
           caixa((0.49, 1.0, 0.1), (0.04, 0.16, 1.1), cor=C["laranja"]),
           caixa((-0.49, 1.0, 0.1), (0.04, 0.16, 1.1), cor=C["laranja"]),
           caixa((0, 1.18, 0.82), (0.55, 0.32, 0.26), cor=C["grafite"]),
           caixa((0, 1.2, 0.96), (0.34, 0.08, 0.03), cor=C["mente"], emite=True),
           caixa((0, 1.52, -0.25), (1.05, 0.5, 0.95), cor=C["escuro"])]
    if carregado:
        out.append(caixa((0, 1.82, -0.25), (0.85, 0.22, 0.75), cor=C["cristal"], emite=True))
    zs = (-0.6, 0.6) if patas == 4 else (-0.65, 0.0, 0.65)
    for z in zs:
        for s in (-1, 1):
            joelho = (s * 0.85, 1.15, z * 1.15)
            out.append(viga((s * 0.42, 0.95, z), joelho, 0.08, C["grafite"]))
            out.append(viga(joelho, (s * 0.95, 0.04, z * 1.3), 0.07, C["prata"]))
            out.append(cilindro((s * 0.95, 0.0, z * 1.3), (s * 0.95, 0.08, z * 1.3), 0.14, n=8, cor=C["escuro"]))
    return mover(out, em, yaw)


def drone_m(em, yaw=0.0, carga=False):
    """O drone de manutenção (1 m): o corpo chato, os quatro rotores, o olho e a ferramenta (ou a caixa)."""
    out = [caixa((0, 0, 0), (0.9, 0.22, 0.9), cor=C["casco"]),
           caixa((0, -0.16, 0), (0.5, 0.12, 0.5), cor=C["grafite"]),
           caixa((0, 0.0, 0.46), (0.3, 0.07, 0.03), cor=C["mente"], emite=True)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(viga((sx * 0.3, 0.02, sz * 0.3), (sx * 0.62, 0.06, sz * 0.62), 0.05, C["grafite"]))
            out.append(cilindro((sx * 0.62, 0.06, sz * 0.62), (sx * 0.62, 0.1, sz * 0.62), 0.3, n=14, cor=C["escuro"]))
    if carga:
        out.append(caixa((0, -0.55, 0), (0.75, 0.55, 0.75), cor=C["laranja"]))
    else:
        out.append(viga((0, -0.2, 0), (0.15, -0.6, 0.2), 0.05, C["laranja"]))
    return mover(out, em, yaw)


def jazida(em, semente=1, tam=1.0):
    """O monte de cristal: as pedras em volta e as pontas acesas."""
    rng = random.Random(semente)
    out = [disco((0, 0, 0), 2.6 * tam, C["batido"], vies=-8800.0)]
    for k in range(6):
        a = k * math.pi / 3 + rng.uniform(-0.3, 0.3)
        d = 1.7 * tam
        out.append(prisma_y((math.cos(a) * d, 0, math.sin(a) * d), 0.55 * tam, 5, 0.0, rng.uniform(0.4, 0.9) * tam,
                            fase=rng.random(), cor=C["pedra"]))
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.0, 0.9) * tam
        b = (math.cos(a) * d, 0.0, math.sin(a) * d)
        h = rng.uniform(1.0, 2.4) * tam
        topo = (b[0] + rng.uniform(-0.5, 0.5), h, b[2] + rng.uniform(-0.5, 0.5))
        out.append(cilindro(b, topo, 0.32 * tam, 0.03, n=5, cor=C["cristal"], emite=True))
    out.append(poca((0, 0, 0), 3.4 * tam, "#1f4a5c"))
    return mover(out, em, 0.0)


def farol(c, r_=0.6):
    return [luz(c, r_, C["chama"]), luz((c[0], c[1] - 0.55, c[2]), 0.22, C["vermelho"])]


def corpo_em_obra(em, yaw=0.0, pronto=0.6):
    """O corpo novo da sonda saindo do berço: o chassi e a torre, as patas ainda dobradas, as costuras acesas."""
    out = [caixa((0, 1.55, 0), (2.3, 1.2, 3.4), cor=C["casco"]),
           caixa((0, 0.92, 0), (2.0, 0.2, 3.0), cor=C["grafite"]),
           caixa((0, 2.4, -0.3), (1.6, 0.55, 1.6), cor=C["casco"]),
           caixa((0, 1.55, 1.72), (1.6, 0.25, 0.05), cor=C["laranja"]),
           caixa((0, 2.2, 0.0), (2.35, 0.05, 3.45), cor=C["mente"], emite=True)]
    for z in (-1.1, 0.0, 1.1):
        for s in (-1, 1):
            out.append(caixa((s * 1.35, 1.5, z), (0.4, 0.9, 0.55), cor=C["grafite"]))
    return mover(out, em, yaw)


def berco(em, yaw=0.0, larg=5.0, comp=6.5):
    """O berço onde o corpo novo nasce: a grade baixa com as linhas acesas."""
    out = [caixa((0, 0.3, 0), (larg, 0.6, comp), cor=C["escuro"]),
           caixa((0, 0.62, 0), (larg - 0.6, 0.05, comp - 0.6), cor=C["deck"])]
    for k in range(4):
        z = -comp / 2 + 0.9 + k * (comp - 1.8) / 3
        out.append(caixa((0, 0.66, z), (larg - 1.0, 0.03, 0.08), cor=C["mente"], emite=True))
    for s in (-1, 1):
        out.append(caixa((s * (larg / 2 + 0.05), 0.4, 0), (0.12, 0.25, comp), cor=C["laranja"]))
    return mover(out, em, yaw)


def portico(em, yaw, vao, alto, cor_viga=None):
    """O pórtico em cima do berço: as duas colunas, a viga, o carro e o gancho."""
    cor_viga = cor_viga or C["laranja"]
    out = []
    for s in (-1, 1):
        out.append(caixa((s * vao / 2, alto / 2, 0), (0.55, alto, 0.55), cor=C["grafite"]))
        out.append(caixa((s * vao / 2, 0.25, 0), (1.1, 0.5, 1.1), cor=C["escuro"]))
    out.append(caixa((0, alto + 0.35, 0), (vao + 0.8, 0.7, 0.7), cor=cor_viga))
    out.append(caixa((0.6, alto - 0.15, 0), (1.0, 0.4, 0.9), cor=C["grafite"]))
    out.append(luz((0.6, alto - 0.4, 0.46), 0.12, C["chama"]))
    return mover(out, em, yaw)


def pouso_drone(em, r_=2.4, alto=0.4):
    out = [prisma_y((0, 0, 0), r_, 6, 0.0, alto, cor=C["escuro"]),
           prisma_y((0, 0, 0), r_ * 0.86, 6, alto, alto + 0.04, cor=C["deck"])]
    for k in range(6):
        a = k * math.pi / 3
        out.append(luz((math.cos(a) * r_ * 0.78, alto + 0.08, math.sin(a) * r_ * 0.78), 0.1, C["mente"]))
    out.append(cilindro((0, alto + 0.04, 0), (0, alto + 0.06, 0), r_ * 0.55, n=6, cor=C["laranja"]))
    out.append(cilindro((0, alto + 0.06, 0), (0, alto + 0.08, 0), r_ * 0.45, n=6, cor=C["deck"]))
    return mover(out, em, 0.0)


def tremonha(em, yaw=0.0):
    out = [cilindro((0, 1.6, 0), (0, 3.6, 0), 0.7, 2.0, n=8, cor=C["grafite"]),
           cilindro((0, 3.6, 0), (0, 3.85, 0), 2.05, n=8, cor=C["laranja"])]
    for sx in (-1, 1):
        for sz in (-1, 1):
            out.append(viga((sx * 1.4, 0, sz * 1.4), (sx * 1.2, 3.0, sz * 1.2), 0.13, C["escuro"]))
    out.append(cilindro((0, 0.9, 0), (0, 1.6, 0), 0.45, n=8, cor=C["escuro"]))
    return mover(out, em, yaw)


def esteira(a, b, larg=1.0):
    """A esteira de `a` (embaixo) a `b`: a calha e os pés."""
    dx, dz = b[0] - a[0], b[2] - a[2]
    L = math.hypot(dx, dz) or 1.0
    nx, nz = -dz / L * larg / 2, dx / L * larg / 2
    def q(p, s, dy):
        return (p[0] + nx * s, p[1] + dy, p[2] + nz * s)
    faces = loft([[q(a, -1, 0), q(a, 1, 0), q(b, 1, 0), q(b, -1, 0)],
                  [q(a, -1, 0.35), q(a, 1, 0.35), q(b, 1, 0.35), q(b, -1, 0.35)]])
    out = [P(faces, C["grafite"])]
    n = max(2, int(L / 4))
    for k in range(1, n):
        f = k / n
        p = (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f)
        out.append(viga((p[0], 0, p[2]), (p[0], p[1], p[2]), 0.12, C["escuro"]))
        out.append(caixa((p[0], p[1] + 0.42, p[2]), (0.5, 0.14, 0.5), cor=C["cristal"], emite=True))
    return out


def chao_base(r_chao, r_batido, queimado=0.0):
    out = [disco((0, 0, 0), r_chao, C["chao"], vies=-10000.0, n=48),
           disco((0, 0, 0), r_batido, C["batido"], vies=-9800.0, n=40, y=0.01)]
    if queimado > 0:
        out.append(disco((0, 0, 0), queimado, C["queimado"], vies=-9600.0, n=36, y=0.02))
    return out


# ---------------------------------------------------------------- A. a nave que se abre


def _petala(ang, r0, r1, w0, w1, y0, y1, aberta=True):
    """A pétala do casco: um trapézio de r0 a r1 (de y0 a y1) no ângulo `ang`; fechada, ela fica de pé no casco."""
    a = math.radians(ang)
    f = (math.sin(a), 0.0, math.cos(a))
    lado = (math.cos(a), 0.0, -math.sin(a))
    if aberta:
        def p(rr, ww, yy):
            return (f[0] * rr + lado[0] * ww, yy, f[2] * rr + lado[2] * ww)
        cima = [p(r0, -w0 / 2, y0), p(r0, w0 / 2, y0), p(r1, w1 / 2, y1), p(r1, -w1 / 2, y1)]
        baixo = [(q[0], q[1] - 0.35, q[2]) for q in cima]
    else:
        def p(rr, ww, yy):
            return (f[0] * rr + lado[0] * ww, yy, f[2] * rr + lado[2] * ww)
        cima = [p(r0 + 0.4, -w0 / 2, y0), p(r0 + 0.4, w0 / 2, y0), p(r0 - 0.2, w1 / 2 * 0.7, y0 + (r1 - r0) * 0.95),
                p(r0 - 0.2, -w1 / 2 * 0.7, y0 + (r1 - r0) * 0.95)]
        baixo = [(q[0] - f[0] * 0.35, q[1], q[2] - f[2] * 0.35) for q in cima]
    out = [P(loft([baixo, cima]), C["deck"] if aberta else C["casco"], vies=-1000.0 if aberta else 0.0)]
    if aberta:
        # a borda laranja de fora e as dobradiças
        ext = [p(r1 - 0.5, -w1 / 2, y1 + 0.02), p(r1 - 0.5, w1 / 2, y1 + 0.02), p(r1, w1 / 2, y1 + 0.02), p(r1, -w1 / 2, y1 + 0.02)]
        out.append(P(loft([ext, [(q[0], q[1] + 0.05, q[2]) for q in ext]]), C["laranja"], vies=-900.0, contorno=False))
        for s in (-1, 1):
            borda = [p(r0, s * w0 / 2, y0 + 0.02), p(r1, s * w1 / 2, y1 + 0.02)]
            out.append(viga(borda[0], borda[1], 0.12, C["casco"], vies=-900.0))
    return out, f, lado


def base_a(estagio):
    out = chao_base(30.0, 17.0, 9.0)
    # as seis pernas, como as da sonda
    for k in range(6):
        a = math.radians(30 + k * 60)
        f = (math.sin(a), 0.0, math.cos(a))
        quadril = (f[0] * 4.3, 5.4, f[2] * 4.3)
        joelho = (f[0] * 6.6, 5.9, f[2] * 6.6)
        pe = (f[0] * 7.6, 0.25, f[2] * 7.6)
        out.append(viga(quadril, joelho, 0.5, C["grafite"]))
        out.append(viga(joelho, pe, 0.42, C["casco"]))
        out.append(viga((f[0] * 4.6, 3.4, f[2] * 4.6), (f[0] * 7.2, 1.6, f[2] * 7.2), 0.16, C["laranja"]))
        out.append(cilindro(pe, (pe[0], 0.0, pe[2]), 0.95, n=10, cor=C["escuro"]))
        out.append(cilindro(joelho, (joelho[0] + 0.01, joelho[1] + 0.01, joelho[2]), 0.62, n=10, cor=C["escuro"]))
    # a torre: a saia, o corpo de oito lados, as faixas, o ombro e a tampa
    out.append(prisma_y((0, 0, 0), 4.0, 8, 2.2, 3.4, cor=C["grafite"], fase=math.pi / 8))
    out.append(prisma_y((0, 0, 0), 4.6, 8, 3.4, 11.0, cor=C["casco"], fase=math.pi / 8))
    out.append(prisma_y((0, 0, 0), 4.67, 8, 6.1, 6.6, cor=C["laranja"], fase=math.pi / 8))
    out.append(prisma_y((0, 0, 0), 4.66, 8, 9.0, 9.3, cor=C["mente"], fase=math.pi / 8, emite=True))
    out.append(cilindro((0, 11.0, 0), (0, 13.0, 0), 4.6 / math.cos(math.pi / 8) * 0.98, 2.7, n=8, fase=math.pi / 8,
                        cor=C["casco"]))
    out.append(prisma_y((0, 0, 0), 2.7, 8, 13.0, 13.7, cor=C["grafite"], fase=math.pi / 8))
    # as janelas da mente, de frente
    out.append(caixa((0, 9.95, 4.42), (3.0, 0.5, 0.1), cor=C["mente"], emite=True))
    for s in (-1, 1):
        out.append(caixa((s * 2.6, 4.6, 3.55), (0.5, 0.5, 0.1), cor=C["farol"], emite=True))
    # o mastro, o prato e o farol
    alto_mastro = 22.0 if estagio >= 1 else 16.0
    out.append(viga((0, 13.7, 0), (0, alto_mastro, 0), 0.28, C["grafite"]))
    for y in (16.0, 19.0):
        if y < alto_mastro:
            out.append(cilindro((0, y, 0), (0, y + 0.3, 0), 0.6, n=8, cor=C["laranja"]))
    out += farol((0, alto_mastro + 0.5, 0))
    out.append(cilindro((1.4, 14.6, 0.6), (1.8, 15.6, 1.2), 1.3, n=16, cor=C["casco"]))
    if estagio < 1:
        # fechada: as pétalas de pé em volta da torre, o chão só queimado
        for ang in (0, 90, 180, 270):
            pecas, _, _ = _petala(ang, 4.6, 12.0, 6.0, 7.6, 2.2, 0.3, aberta=False)
            out += pecas
        return out
    pet = {}
    for ang in (0, 90, 180, 270):
        pecas, f, lado = _petala(ang, 4.4, 13.5, 6.0, 9.0, 2.0, 0.3)
        out += pecas
        pet[ang] = (f, lado)

    def em(ang, rr, ww=0.0, dy=0.0):
        f, lado = pet[ang]
        y = 2.0 + (0.3 - 2.0) * (rr - 4.4) / (13.5 - 4.4)
        return (f[0] * rr + lado[0] * ww, y + dy, f[2] * rr + lado[2] * ww)
    # 0°, de frente: o berço do corpo novo, sob o pórtico
    out += berco(em(0, 10.0), 0.0, 4.6, 5.4)
    out += corpo_em_obra(em(0, 10.0, 0, 0.6), 0.0)
    if estagio >= 2:
        out += portico(em(0, 10.0), 0.0, 7.4, 7.0)
        out.append(viga(em(0, 10.0, 0.6, 7.0), em(0, 10.0, 0.6, 4.0), 0.05, C["escuro"]))
    out.append(poca(em(0, 10.0), 4.5, "#174456"))
    # 90°: a vaga da sonda, com a rampa listrada
    for k in range(5):
        out.append(caixa(em(90, 12.6, -3.2 + k * 1.6, 0.05), (0.45, 0.04, 0.7), cor=C["laranja"]))
    out += sonda_rc(em(90, 9.5, 0, 0.05), 90.0)
    # 180°: o pouso dos drones
    out += pouso_drone(em(180, 9.6))
    out += drone_m(em(180, 9.6, 0, 0.75), 20.0)
    if estagio >= 2:
        out += pouso_drone(em(180, 9.6, 3.6))
    out += drone_m((2.0, 12.5, -10.5), 60.0)
    out += drone_m((-6.5, 9.0, 4.5), -30.0, carga=True)
    # 270°: a doca dos extratores, com a tremonha e a esteira até a torre
    out += tremonha(em(270, 10.5, 1.5))
    out += esteira(em(270, 10.0, 1.5, 3.7), (-4.8, 7.2, 1.0))
    out += extrator(em(270, 11.0, -2.4, 0.0), -90.0, True)
    out.append(poca(em(270, 10.0), 4.0))
    # as trilhas até as jazidas e os extratores nelas
    jz = [(-27.0, 0, -9.0), (-21.0, 0, 16.0), (-9.0, 0, -26.0)]
    sai = (-13.5, 0, 0.0)
    for k, j in enumerate(jz):
        meio = ((sai[0] + j[0]) / 2 + (2 if k == 0 else -2), 0, (sai[2] + j[2]) / 2)
        out += trilha([sai, meio, j], semente=k + 1)
        out += jazida(j, k + 3, 0.9)
    out += extrator((-19.0, 0, -4.2), -110.0, True)
    out += extrator((-16.5, 0, 9.0), 60.0, False)
    out += extrator((-11.0, 0, -18.0), 160.0, False)
    out.append(poca((0, 0, 0), 11.0, "#3a2817"))
    if estagio >= 3:
        # o guindaste no alto, as aletas e a segunda antena
        out.append(cilindro((0, 13.7, 0), (0, 14.5, 0), 1.2, n=10, cor=C["escuro"]))
        out.append(caixa((0, 14.9, 4.2), (0.7, 0.7, 9.0), cor=C["laranja"]))
        out.append(viga((0, 17.0, 0), (0, 15.2, 8.4), 0.08, C["escuro"]))
        out.append(viga((0, 14.6, 8.5), (0, 11.0, 8.5), 0.05, C["escuro"]))
        out.append(caixa((0, 10.8, 8.5), (0.5, 0.4, 0.5), cor=C["grafite"]))
        for k in range(8):
            a = math.radians(k * 45 + 22.5)
            if k in (0, 7):
                continue
            c = (math.sin(a) * 4.85, 7.6, math.cos(a) * 4.85)
            fin = caixa((0, 0, 0), (0.08, 2.6, 1.6), cor=C["prata"])
            out += mover([fin], c, math.degrees(a))
        out.append(cilindro((-1.2, 18.2, 0), (-1.8, 18.8, -0.6), 0.9, n=14, cor=C["casco"]))
    return out


# ---------------------------------------------------------------- B. o acampamento


def capsula(em, aberta=False, tomba=0.0):
    """A cápsula que cai da órbita: o cilindro, o nariz, a faixa e as aletas; aberta, as quatro abas no chão."""
    out = [disco((0, 0, 0), 3.4, C["queimado"], vies=-8700.0, n=24)]
    if aberta:
        out.append(prisma_y((0, 0, 0), 1.5, 10, 0.0, 2.0, cor=C["casco"]))
        out.append(prisma_y((0, 0, 0), 1.55, 10, 1.2, 1.45, cor=C["laranja"]))
        out.append(caixa((0, 1.0, 1.45), (0.9, 1.4, 0.1), cor=C["farol"], emite=True))
        for k in range(4):
            a = math.radians(45 + k * 90)
            f = (math.sin(a), 0, math.cos(a))
            l = (math.cos(a), 0, -math.sin(a))
            q = lambda rr, ww, yy: (f[0] * rr + l[0] * ww, yy, f[2] * rr + l[2] * ww)
            pts = [q(1.5, -0.8, 0.25), q(1.5, 0.8, 0.25), q(3.0, 0.6, 0.05), q(3.0, -0.6, 0.05)]
            out.append(P(loft([pts, [(p[0], p[1] + 0.12, p[2]) for p in pts]]), C["casco"], vies=-700.0))
    else:
        corpo = [prisma_y((0, 0, 0), 1.4, 10, 0.0, 3.6, cor=C["casco"]),
                 prisma_y((0, 0, 0), 1.45, 10, 2.4, 2.75, cor=C["laranja"]),
                 cilindro((0, 3.6, 0), (0, 4.9, 0), 1.38, 0.35, n=10, cor=C["casco"]),
                 caixa((0, 1.4, 1.38), (0.7, 0.9, 0.08), cor=C["grafite"])]
        for k in range(4):
            a = math.radians(k * 90)
            corpo.append(caixa((math.sin(a) * 1.55, 0.7, math.cos(a) * 1.55), (0.08 if k % 2 == 0 else 0.6, 1.4,
                                                                                0.6 if k % 2 == 0 else 0.08), cor=C["grafite"]))
        if tomba:
            # (inclinada para um lado: a cápsula caiu torta)
            a = math.radians(tomba)
            corpo = [P([[(q[0] * math.cos(a) + q[1] * math.sin(a), -q[0] * math.sin(a) + q[1] * math.cos(a) + 0.3, q[2])
                         for q in f] for f in p.faces], p.cor, emite=p.emite) for p in corpo]
        out += corpo
    return mover(out, em, 0.0)


def torre_trelica(em, alto):
    out = []
    b, t = 1.6, 0.45
    cantos = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sz in cantos:
        out.append(viga((sx * b, 0, sz * b), (sx * t, alto, sz * t), 0.13, C["grafite"]))
    n = int(alto / 3)
    for k in range(1, n):
        y = k * alto / n
        w = b + (t - b) * y / alto
        for i in range(4):
            a, c = cantos[i], cantos[(i + 1) % 4]
            out.append(viga((a[0] * w, y, a[1] * w), (c[0] * w, y, c[1] * w), 0.06, C["laranja"] if k % 2 else C["grafite"]))
    out.append(cilindro((0, alto, 0), (0, alto + 0.5, 0), 0.8, n=8, cor=C["escuro"]))
    out += farol((0, alto + 1.1, 0))
    out.append(cilindro((0.8, alto - 2.5, 0.3), (1.4, alto - 1.8, 1.0), 1.1, n=14, cor=C["casco"]))
    return mover(out, em, 0.0)


def base_b(estagio):
    out = chao_base(30.0, 22.0, 0.0)
    # a cúpula da mente
    out.append(prisma_y((0, 0, 0), 5.2, 14, 0.0, 1.3, cor=C["grafite"]))
    out.append(esfera((0, 1.0, 0), 4.8, 0.0, 90.0, n=20, m=8, cor=C["casco"]))
    out.append(prisma_y((0, 0, 0), 4.85, 20, 2.1, 2.35, cor=C["mente"], emite=True))
    out.append(prisma_y((0, 0, 0), 5.25, 14, 1.0, 1.3, cor=C["laranja"]))
    out.append(cilindro((0, 5.7, 0), (0, 6.1, 0), 1.3, n=12, cor=C["laranja"]))
    out.append(cilindro((0, 6.1, 0), (0, 6.2, 0), 1.0, n=12, cor=C["mente"], emite=True))
    out.append(caixa((0, 1.4, 5.0), (2.2, 2.6, 1.0), cor=C["grafite"]))
    out.append(caixa((0, 1.3, 5.52), (1.5, 2.0, 0.05), cor=C["farol"], emite=True))
    out.append(poca((0, 0, 7.0), 3.5))
    if estagio < 1:
        out += capsula((9.0, 0, 6.0), False, 8.0)
        out += capsula((-8.0, 0, -7.0), False, -5.0)
        out += capsula((7.0, 0, -9.0), False, 0.0)
        out += torre_trelica((-3.5, 0, -5.5), 9.0)
        return out
    # as calçadas e os cabos
    for a, b, w in (((0, 0, 5.5), (0, 0, 13.0), 2.2), ((4.5, 0, 2.0), (11.0, 0, 5.5), 2.0), ((-4.5, 0, -2.5), (-10.0, 0, -8.5), 2.0),
                    ((-4.0, 0, 3.0), (-10.5, 0, 8.0), 2.0), ((3.0, 0, -4.0), (9.0, 0, -11.0), 1.4)):
        out.append(faixa(a, b, w, C["calcada"], vies=-8600.0))
    # o hangar do corpo (a fábrica), aberto para a frente
    hx, hz = 14.0, 6.0
    out.append(caixa((hx, 3.0, hz - 1.0), (9.0, 6.0, 10.0), cor=C["casco"]))
    out.append(caixa((hx, 6.25, hz - 1.0), (9.4, 0.5, 10.4), cor=C["grafite"]))
    out.append(caixa((hx, 2.6, hz + 4.05), (6.4, 5.2, 0.1), cor=C["furo"]))
    out.append(caixa((hx, 5.55, hz + 4.1), (9.0, 0.4, 0.12), cor=C["laranja"]))
    for s in (-1, 1):
        out.append(caixa((hx + s * 4.6, 2.0, hz - 1.0), (0.2, 4.0, 10.0), cor=C["grafite"]))
    out += berco((hx, 0, hz + 7.5), 0.0, 4.6, 5.0)
    out += corpo_em_obra((hx, 0.6, hz + 7.5), 0.0)
    if estagio >= 2:
        out += portico((hx, 0, hz + 7.5), 0.0, 7.0, 6.4)
    out.append(poca((hx, 0, hz + 7.0), 5.0, "#174456"))
    # a sonda parada na frente da cúpula
    out += sonda_rc((2.0, 0, 15.5), 20.0)
    # as plataformas dos drones, em pés
    for c in ((-11.0, 0, 9.0), (-15.5, 0, 2.5)):
        for sx in (-1, 1):
            for sz in (-1, 1):
                out.append(viga((c[0] + sx * 1.6, 0, c[2] + sz * 1.6), (c[0] + sx * 1.6, 1.2, c[2] + sz * 1.6), 0.14, C["grafite"]))
        out += pouso_drone((c[0], 1.2, c[2]), 2.4, 0.35)
    out += drone_m((-11.0, 2.0, 9.0), 30.0)
    out += drone_m((-13.0, 7.0, 4.5), -20.0, carga=True)
    out += drone_m((6.0, 9.5, 7.0), 70.0)
    # o silo dos extratores, com a esteira
    sx_, sz_ = -11.0, -10.0
    out.append(prisma_y((sx_, 0, sz_), 2.6, 12, 0.0, 7.5, cor=C["casco"]))
    out.append(prisma_y((sx_, 0, sz_), 2.65, 12, 2.0, 2.4, cor=C["laranja"]))
    out.append(prisma_y((sx_, 0, sz_), 2.65, 12, 5.5, 5.9, cor=C["laranja"]))
    out.append(cilindro((sx_, 7.5, sz_), (sx_, 9.0, sz_), 2.6, 0.6, n=12, cor=C["grafite"]))
    out += tremonha((-17.0, 0, -5.0))
    out += esteira((-17.0, 3.7, -5.0), (sx_ - 1.0, 8.2, sz_ + 0.6))
    out += extrator((-18.0, 0, -1.5), 0.0, True)
    out.append(poca((-15.0, 0, -6.0), 4.0))
    jz = [(-27.0, 0, -14.0), (-22.0, 0, -25.0), (-4.0, 0, -27.0)]
    for k, j in enumerate(jz):
        out += trilha([(-18.0, 0, -6.5), ((-18.0 + j[0]) / 2, 0, (-6.5 + j[2]) / 2 + 2.0), j], semente=k + 7)
        out += jazida(j, k + 11, 0.9)
    out += extrator((-22.5, 0, -10.0), -120.0, False)
    out += extrator((-19.5, 0, -17.0), 30.0, True)
    out += extrator((-9.0, 0, -20.0), 150.0, False)
    # a torre de treliça com o farol
    out += torre_trelica((-3.5, 0, -6.0), 20.0)
    # os painéis
    if estagio >= 2:
        for fila in range(3):
            for k in range(4):
                c = (5.0 + k * 3.0, 0, -12.0 - fila * 2.8)
                out.append(viga((c[0], 0, c[2]), (c[0], 1.0, c[2]), 0.08, C["grafite"]))
                pn = caixa((0, 0, 0), (2.6, 0.08, 1.6), cor=C["painel"])
                a = math.radians(25)
                pn = P([[(q[0], q[1] * math.cos(a) - q[2] * math.sin(a) + 1.2, q[1] * math.sin(a) + q[2] * math.cos(a))
                         for q in f] for f in pn.faces], C["painel"])
                out += mover([pn], c, 0.0)
        # os radiadores
        for k in range(4):
            out.append(caixa((17.0, 1.8, -5.0 - k * 1.2), (2.6, 3.0, 0.1), cor=C["prata"]))
        out.append(caixa((17.0, 0.2, -6.8), (3.0, 0.4, 5.0), cor=C["grafite"]))
    # as cápsulas que chegaram
    out += capsula((21.0, 0, 15.0), False, 10.0)
    out += capsula((-20.0, 0, 18.0), True)
    if estagio >= 3:
        out += capsula((22.0, 0, -18.0), True)
        out.append(caixa((22.0, 1.4, -18.0), (2.4, 2.0, 2.4), cor=C["casco"]))
    return out


# ---------------------------------------------------------------- C. a fábrica-mãe


def prisma_x(sec, x0, x1, cor, **kw):
    """Um corpo deitado ao longo de x: a seção `sec` [(y, z)] convexa, de x0 a x1."""
    return P(loft([[(x0, y, z) for y, z in sec], [(x1, y, z) for y, z in sec]]), cor, **kw)


def secao(y0, y1, z0, z1, ch_cima, ch_baixo):
    return [(y0 + ch_baixo, z0), (y0, z0 + ch_baixo), (y0, z1 - ch_baixo), (y0 + ch_baixo, z1),
            (y1 - ch_cima, z1), (y1, z1 - ch_cima), (y1, z0 + ch_cima), (y1 - ch_cima, z0)]


def base_c(estagio):
    out = chao_base(30.0, 20.0, 0.0)
    y0 = 9.0 if estagio >= 1 else 2.6
    y1 = y0 + 6.0
    # as quatro pernas de plataforma
    for sx in (-1, 1):
        for sz in (-1, 1):
            topo = (sx * 7.6, y0 + 1.0, sz * 4.2)
            if estagio >= 1:
                joelho = (sx * 10.8, y0 - 1.5, sz * 6.6)
                pe = (sx * 11.6, 0.4, sz * 7.4)
            else:
                joelho = (sx * 10.2, y0 + 0.6, sz * 6.2)
                pe = (sx * 11.8, 0.4, sz * 7.4)
            out.append(viga(topo, joelho, 0.85, C["grafite"]))
            out.append(viga(joelho, pe, 0.7, C["casco"]))
            out.append(viga((sx * 8.4, y0 - 0.2, sz * 4.8), ((joelho[0] + pe[0]) / 2, (joelho[1] + pe[1]) / 2, (joelho[2] + pe[2]) / 2),
                            0.22, C["laranja"]))
            out.append(cilindro(joelho, (joelho[0] + 0.01, joelho[1], joelho[2] + 0.01), 1.05, n=10, cor=C["escuro"]))
            out.append(prisma_y((pe[0], 0, pe[2]), 1.7, 8, 0.0, 0.5, cor=C["escuro"]))
    # o corpo pesado, em níveis
    out.append(prisma_x(secao(y0, y1, -5.6, 5.6, 1.3, 0.8), -9.0, 9.0, C["casco"]))
    out.append(prisma_x(secao(y0 - 0.6, y0 + 0.4, -4.8, 4.8, 0.2, 0.2), -8.2, 8.2, C["grafite"]))
    out.append(caixa((0, y0 + 3.2, 5.62), (17.6, 0.35, 0.06), cor=C["laranja"]))
    out.append(caixa((0, y0 + 4.5, 5.0), (7.0, 0.5, 0.06), cor=C["mente"], emite=True))
    for k in range(-3, 4):
        out.append(caixa((k * 2.4, y0 + 1.7, 5.63), (1.6, 1.4, 0.05), cor=C["grafite"]))
    # as baias dos drones no flanco
    for k in (-1, 1):
        out.append(caixa((9.02, y0 + 2.6, k * 2.4), (0.1, 2.0, 2.6), cor=C["furo"]))
        out.append(caixa((9.06, y0 + 3.7, k * 2.4), (0.1, 0.12, 2.6), cor=C["mente"], emite=True))
    if estagio < 1:
        out.append(viga((5.0, y1, -2.5), (5.0, y1 + 2.0, -2.5), 0.8, C["grafite"]))
        out += farol((-3.0, y1 + 3.6, 0.0))
        out.append(viga((-3.0, y1, 0.0), (-3.0, y1 + 3.0, 0.0), 0.2, C["grafite"]))
        out.append(poca((0, 0, 0), 9.0, "#3a2817"))
        return out
    # a barriga: a boca de onde os drones saem e a esteira que sobe da tremonha
    out.append(caixa((3.0, y0 - 0.65, 1.0), (4.0, 0.1, 3.0), cor=C["mente"], emite=True))
    out += tremonha((15.0, 0, 6.0))
    out += esteira((15.0, 3.7, 6.0), (7.0, y0 - 0.3, 3.0), 1.2)
    out += extrator((17.5, 0, 9.0), -60.0, True, patas=6)
    out.append(poca((14.0, 0, 6.0), 4.0))
    out.append(poca((0, 0, 0), 12.0, "#3a2817"))
    # a chaminé e o vapor
    out.append(viga((5.5, y1 - 0.5, -2.6), (5.5, y1 + 6.0, -2.6), 0.95, C["grafite"]))
    out.append(cilindro((5.5, y1 + 6.0, -2.6), (5.5, y1 + 6.4, -2.6), 1.15, n=10, cor=C["laranja"]))
    for k, (dy, rr, dx) in enumerate(((7.6, 1.0, 0.3), (9.0, 1.5, 1.0), (10.9, 2.0, 2.2))):
        out.append(esfera((5.5 + dx, y1 + dy, -2.6 - dx * 0.4), rr, n=12, m=6, cor=C["vapor"], vies=50.0))
    # o guindaste: a coluna, o braço longo para a frente, o carro, o cabo e o corpo novo pendurado
    if estagio >= 2:
        out.append(prisma_y((-4.5, 0, 0.0), 1.2, 8, y1, y1 + 1.6, cor=C["grafite"]))
        out.append(caixa((-4.5, y1 + 2.1, 6.0), (1.0, 1.0, 17.0), cor=C["laranja"]))
        out.append(caixa((-4.5, y1 + 2.1, -3.6), (1.6, 1.6, 2.6), cor=C["escuro"]))
        out.append(viga((-4.5, y1 + 5.5, 0.0), (-4.5, y1 + 2.6, 13.8), 0.09, C["escuro"]))
        out.append(viga((-4.5, y1 + 5.5, 0.0), (-4.5, y1 + 1.6, 0.0), 0.3, C["grafite"]))
        out.append(caixa((-4.5, y1 + 1.4, 12.5), (1.3, 0.6, 1.3), cor=C["grafite"]))
        out.append(viga((-4.5, y1 + 1.1, 12.5), (-4.5, 5.6, 12.5), 0.06, C["escuro"]))
        out += corpo_em_obra((-4.5, 2.4, 12.5), 0.0)
    out += berco((-4.5, 0, 12.5), 0.0, 5.0, 6.0)
    out.append(poca((-4.5, 0, 12.5), 5.0, "#174456"))
    # a sonda parada ao lado e os drones no ar
    out += sonda_rc((-15.0, 0, 9.0), 40.0)
    out += drone_m((11.0, y0 + 1.0, 4.0), 30.0)
    out += drone_m((13.5, y0 + 4.5, -3.0), -50.0, carga=True)
    # as trilhas e os extratores de seis patas
    jz = [(27.0, 0, 12.0), (20.0, 0, 26.0), (25.0, 0, -15.0)]
    for k, j in enumerate(jz):
        out += trilha([(17.0, 0, 6.5), ((17.0 + j[0]) / 2, 0, (6.5 + j[2]) / 2 - 1.5), j], semente=k + 13)
        out += jazida(j, k + 21, 0.9)
    out += extrator((21.0, 0, 13.0), 60.0, False, patas=6)
    out += extrator((19.5, 0, -4.0), -150.0, True, patas=6)
    # o segundo módulo, o radar e o mastro do farol
    if estagio >= 3:
        out.append(prisma_x(secao(y1, y1 + 3.0, -3.4, 3.4, 0.8, 0.0), -8.0, 1.0, C["casco"]))
        out.append(caixa((-3.5, y1 + 1.5, 3.42), (8.0, 0.3, 0.05), cor=C["laranja"]))
        out.append(cilindro((-1.0, y1 + 3.0, -1.0), (-0.4, y1 + 4.4, 0.2), 1.6, n=16, cor=C["casco"]))
        mastro = y1 + 11.0
        out.append(viga((-7.0, y1 + 3.0, -1.5), (-7.0, mastro, -1.5), 0.25, C["grafite"]))
        out += farol((-7.0, mastro + 0.5, -1.5))
    else:
        out.append(viga((-7.0, y1, -1.5), (-7.0, y1 + 6.0, -1.5), 0.25, C["grafite"]))
        out += farol((-7.0, y1 + 6.5, -1.5))
    return out


# ---------------------------------------------------------------- a noite e o desenho


def de_noite(pecas):
    """A mesma base de noite: tudo que não brilha vai para o escuro azulado; o que brilha fica."""
    def escuro(h):
        a, b = ps.rgb(h), ps.rgb(NOITE)
        return "#%02x%02x%02x" % tuple(int(b[i] + (a[i] - b[i]) * 0.2) for i in range(3))
    out = []
    for p in pecas:
        n = Peca(p.faces, p.cor if p.emite else escuro(p.cor), emite=p.emite, grupo=p.grupo, vies=p.vies,
                 contorno=p.contorno)
        for k in ("liso",):
            if hasattr(p, k):
                setattr(n, k, getattr(p, k))
        out.append(n)
    return out


def brilho(svg):
    """O brilho em volta do que acende: uma cópia borrada de cada polígono aceso, por baixo dele."""
    i = svg.index(">") + 1
    svg = svg[:i] + '<defs><filter id="b" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="5"/>' \
                    '</filter></defs>' + svg[i:]
    linhas = []
    for l in svg.split("\n"):
        m = re.search(r'fill="(#[0-9a-f]{6})"', l)
        if m and m.group(1) in EMITE and l.startswith("<polygon"):
            linhas.append(l.replace("<polygon", '<polygon filter="url(#b)" opacity="0.85"').replace(
                'stroke-width="0.7"', 'stroke-width="8"'))
        linhas.append(l)
    return "\n".join(linhas)


VISTA_BASE = "base34"


def desenha(pecas, vista, esc, nome, chao=False, noite=False, sem=("noite",)):
    svg, (L, A) = ps.desenhar(pecas, vista, esc, margem=0.4, chao=chao, tags=False, sem=sem,
                              ordem="centro" if vista.startswith(("base", "tres")) else "max")
    if noite:
        svg = brilho(svg)
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(svg)
    return nome, L, A


CAMINHOS = [
    ("a", "A. A nave que se abre", base_a,
     "O casco da descida pousa em seis pernas, como a sonda, e abre quatro pétalas até o chão: o berço do corpo novo "
     "sob o pórtico, o pouso dos drones, a vaga da sonda com a rampa e a doca dos extratores com a tremonha. A torre "
     "guarda a mente (a faixa ciano) e sobe o mastro com o farol.",
     "Cresce: as pétalas descem, o mastro sobe, vêm o pórtico, o segundo pouso, o guindaste no alto e as aletas.",
     "Dá: uma silhueta só, lida de longe, e o vídeo do pouso pronto. Custa: pouco espaço para o vai e vem."),
    ("b", "B. O acampamento", base_b,
     "Módulos pequenos ligados por calçadas: a cúpula da mente no meio (o anel onde o drone encaixa), o hangar onde "
     "nasce o corpo, as plataformas dos drones em pés, o silo dos extratores com a esteira, os painéis, os "
     "radiadores e a torre de treliça com o farol.",
     "Cresce: cápsulas caem da órbita, deixam a cratera queimada e se abrem em prédios.",
     "Dá: um lugar de verdade, uma estação para cada coisa. Custa: mais peças; de longe, só a torre."),
    ("c", "C. A fábrica-mãe", base_c,
     "Uma máquina grande que trabalha: o corpo pesado em quatro pernas de plataforma, o guindaste longo com o corpo "
     "novo pendurado sobre o berço, a chaminé com vapor, a esteira que sobe da tremonha até a barriga e as baias dos "
     "drones no flanco. Os extratores são primos da sonda, de seis patas.",
     "Cresce: ela pousa dobrada e se levanta; vêm o guindaste, o segundo módulo, o radar e o mastro.",
     "Dá: uma identidade forte, \"o lugar que faz as sondas\". Custa: o modelo mais pesado."),
]


def main():
    ps.VISTAS[VISTA_BASE] = lambda p: _tres_quartos(p, 34.0, 30.0)
    ps.VISTAS["base34_longe"] = lambda p: _tres_quartos(p, 34.0, 4.0)
    os.makedirs(SAIDA, exist_ok=True)
    blocos = []
    for chave, titulo, fn, texto, cresce, custo in CAMINHOS:
        pronta = fn(3)
        pouso = fn(0)
        imgs = [desenha(pronta, VISTA_BASE, 21.0, "folha_%s_pronta.svg" % chave) + ("pronta (estágio 3), com a sonda ao lado",),
                desenha(pronta, "topo", 7.6, "folha_%s_planta.svg" % chave) + ("a planta, com as trilhas",),
                desenha(de_noite(pronta), "base34_longe", 8.2, "folha_%s_noite.svg" % chave, noite=True, sem=()) +
                ("de noite, chegando de longe",),
                desenha(pouso, VISTA_BASE, 7.6, "folha_%s_pouso.svg" % chave) + ("o pouso (estágio 0)",)]
        blocos.append((titulo, texto, cresce, custo, imgs))
        print("CAMINHO", chave, len(pronta), "peças")
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2400px}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:2200px;line-height:1.4}'
            '.linha{display:flex;align-items:flex-start;gap:18px;margin:10px 32px 26px;padding:18px;background:#22262d;'
            'border-radius:10px}.txt{width:330px;flex:none}.txt h2{font-size:26px;margin:2px 0 12px;color:#f0a060}'
            '.txt p{font-size:16px;line-height:1.45;color:#c9ccd2;margin:0 0 12px}.txt .c{color:#9ad8ea}'
            '.q{display:flex;flex-direction:column;align-items:center}.q span{font-size:13px;color:#8f949c;margin-top:4px}'
            '.col{display:flex;flex-direction:column;gap:14px}.noite{background:#0c1018;border-radius:6px}'
            '</style></head><body><h1>A base: três caminhos</h1><div class="sub">O que ela tem de dizer: casa, de longe '
            '(silhueta alta e o farol); um lugar, não uma peça; viva (extratores indo e voltando das jazidas, drones, '
            'guindaste, vapor; tudo só visual); o chão pisoteado com as trilhas; onde nasce o corpo novo (o berço, '
            'com as linhas ciano); cresce com a experiência. A sonda RECON-02 do jogo está em cada desenho para a '
            'escala (4,5 m de largura).</div>']
    for titulo, texto, cresce, custo, imgs in blocos:
        html.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p><p class="c">%s</p><p>%s</p></div>' % (
            titulo, texto, cresce, custo))
        nome, L, A, rot = imgs[0]
        html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (nome, L, A, rot))
        html.append('<div class="col">')
        for nome, L, A, rot in imgs[1:]:
            cls = ' class="noite"' if "noite" in nome else ""
            html.append('<div class="q"><img%s src="%s" width="%d" height="%d"><span>%s</span></div>' % (cls, nome, L, A, rot))
        html.append("</div></div>")
    html.append("</body></html>")
    altura = 150 + sum(max(b[4][0][2], sum(i[2] + 40 for i in b[4][1:])) + 70 for b in blocos)
    caminho = os.path.join(SAIDA, "folha_base.html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, "folha_base.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,%d" % altura,
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def _tres_quartos(p, yaw, tilt):
    a, b = math.radians(yaw), math.radians(tilt)
    x1 = p[0] * math.cos(a) - p[2] * math.sin(a)
    z1 = p[0] * math.sin(a) + p[2] * math.cos(a)
    v = p[1] * math.cos(b) - z1 * math.sin(b)
    dz = z1 * math.cos(b) + p[1] * math.sin(b)
    return (-x1, v, dz)


if __name__ == "__main__":
    main()
