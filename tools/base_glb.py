#!/usr/bin/env python3
"""A base A3 (docs/VISUAL-BASE.md §8–§9): os modelos do jogo, das mesmas peças da folha (tools/rascunhos_base2.py),
pelo exportador da sonda (tools/recon02_glb.py), sem passar pelo Blender.

- a nave: o corpo nas seis pernas (junta `Corpo`), as quatro pétalas que viram os painéis (`Petala_0..3`, cada uma
  com o pivô na dobradiça, desenhadas abertas), a rampa que é também a porta (`Rampa`, pivô no pé da porta,
  desenhada no chão) e o mastro com o farol e a antena (`Mastro`, que o jogo recolhe para dentro);
- os prédios impressos: cada casca numa junta `Casca_*` com o pivô no chão do prédio (o shader da impressão corta
  pela altura local), no material `impresso`; as peças brancas e laranja que entram com a casca pronta em `Pecas`;
- o extrator: o corpo, a carga (`Carga`) e as quatro patas (`Pata_0..3`, pivô no quadril).

Os pontos que o jogo usa são marcas (nós vazios): o farol, os jatos, a saída da rampa, os pousos dos drones, a vaga
do corpo novo, a boca da tremonha e o vapor.

O desenho tem a frente em +z; o jogo, em -Z (o exportador espelha).
Saída: assets/base/*.glb. Rodar: python3 tools/base_glb.py
"""
import math
import os

import proposta_sonda as ps
import rascunhos_base as rb
import rascunhos_base2 as rb2
import recon02_glb as g
from proposta_sonda import Peca, caixa, cilindro, loft, prisma_y
from rascunhos_base import C, P, mover, viga

SAIDA = os.path.join(g.RAIZ, "assets", "base")

# a nave
DOBRA_R, DOBRA_Y = 4.4, 11.2  # a dobradiça das pétalas
PORTA = (0.0, 3.4, 4.3)  # o pé da porta (a dobradiça da rampa)


def junta(nome, pai=None, pivo=(0.0, 0.0, 0.0)):
    ps.no(nome, pai, pivo)


def impresso(p):
    p.mat = "impresso"
    return p


def casca(r0, r1, h, ch, c=(0.0, 0.0), n=6, fase=math.pi / 6, topo=0.62):
    """A casca impressa de um prédio: um prisma afinando, com a tampa chanfrada; as camadas vêm do shader."""
    def anel(y, r):
        return [(c[0] + r * math.cos(fase + k * math.tau / n), y, c[1] + r * math.sin(fase + k * math.tau / n))
                for k in range(n)]
    rr = lambda y: r0 + (r1 - r0) * y / h
    return impresso(Peca(loft([anel(0.0, r0), anel(h - ch, rr(h - ch)), anel(h, rr(h) * topo)]), C["impresso"]))


def bloco(x0, x1, z0, z1, h, ch=0.4):
    """Uma casca reta (o vestíbulo): a caixa com a borda de cima chanfrada."""
    def anel(y, d):
        return [(x0 + d, y, z0 + d), (x1 - d, y, z0 + d), (x1 - d, y, z1 - d), (x0 + d, y, z1 - d)]
    return impresso(Peca(loft([anel(0.0, 0.0), anel(h - ch, 0.0), anel(h, ch)]), C["impresso"]))


# ---------------------------------------------------------------- a nave


def petala(ang):
    """Uma pétala aberta, com o pivô na dobradiça: a chapa branca embaixo, o painel solar com a grade, a borda
    laranja e a escora. Larga quase igual de ponta a ponta: fechada (de pé), as quatro fazem a coroa da nave."""
    r0, y0, w0 = DOBRA_R, DOBRA_Y, 7.4
    r1, y1, w1 = 14.0, 9.6, 8.4

    def q(t, s, dy=0.0):
        return (s * (w0 + (w1 - w0) * t) / 2, y0 + (y1 - y0) * t + dy, r0 + (r1 - r0) * t)
    out = [P(loft([[q(0, -1, -0.35), q(0, 1, -0.35), q(1, 1, -0.35), q(1, -1, -0.35)],
                   [q(0, -1), q(0, 1), q(1, 1), q(1, -1)]]), C["casco"])]
    sol = [q(0.03, -0.94, 0.02), q(0.03, 0.94, 0.02), q(0.93, 0.94, 0.02), q(0.93, -0.94, 0.02)]
    out.append(P(loft([sol, [(a, b + 0.06, c) for a, b, c in sol]]), C["solar"]))
    for t in (0.25, 0.48, 0.71):
        tira = [q(t - 0.006, -0.94, 0.085), q(t - 0.006, 0.94, 0.085), q(t + 0.006, 0.94, 0.085), q(t + 0.006, -0.94, 0.085)]
        out.append(P(loft([tira, [(a, b + 0.02, c) for a, b, c in tira]]), C["grade"]))
    for s in (-0.33, 0.33):
        tira = [q(0.03, s - 0.012, 0.085), q(0.03, s + 0.012, 0.085), q(0.93, s + 0.012, 0.085), q(0.93, s - 0.012, 0.085)]
        out.append(P(loft([tira, [(a, b + 0.02, c) for a, b, c in tira]]), C["grade"]))
    borda = [q(0.95, -1, 0.02), q(0.95, 1, 0.02), q(1, 1, 0.02), q(1, -1, 0.02)]
    out.append(P(loft([borda, [(a, b + 0.08, c) for a, b, c in borda]]), C["laranja"]))
    for s in (-1, 1):
        out.append(viga(q(0.0, s * 0.95, -0.2), q(0.98, s * 0.95, -0.2), 0.12, C["casco"]))
    out.append(viga(q(0.05, 0, -0.4), q(0.45, 0, -0.4), 0.16, C["grafite"]))
    return mover(out, (0, 0, 0), ang)


def nave():
    pecas = []
    junta("Corpo")
    for k in range(6):
        a = math.radians(30 + k * 60)
        f = (math.sin(a), 0.0, math.cos(a))
        quadril = (f[0] * 4.3, 5.4, f[2] * 4.3)
        joelho = (f[0] * 6.6, 5.9, f[2] * 6.6)
        pe = (f[0] * 7.6, 0.25, f[2] * 7.6)
        pecas += [viga(quadril, joelho, 0.5, C["grafite"]), viga(joelho, pe, 0.42, C["casco"]),
                  viga((f[0] * 4.6, 3.4, f[2] * 4.6), (f[0] * 7.2, 1.6, f[2] * 7.2), 0.16, C["laranja"]),
                  cilindro(pe, (pe[0], 0.0, pe[2]), 0.95, n=10, cor=C["escuro"]),
                  cilindro(joelho, (joelho[0] + 0.01, joelho[1] + 0.01, joelho[2]), 0.62, n=10, cor=C["escuro"])]
    o = math.pi / 8
    pecas += [prisma_y((0, 0, 0), 4.0, 8, 2.2, 3.4, cor=C["grafite"], fase=o),
              prisma_y((0, 0, 0), 4.6, 8, 3.4, 11.0, cor=C["casco"], fase=o),
              prisma_y((0, 0, 0), 4.67, 8, 6.1, 6.6, cor=C["laranja"], fase=o),
              prisma_y((0, 0, 0), 4.66, 8, 9.0, 9.3, cor=C["mente"], fase=o, emite=True),
              prisma_y((0, 0, 0), 3.6, 8, 11.0, 11.9, cor=C["grafite"], fase=o),
              prisma_y((0, 0, 0), 4.5, 8, 10.9, 11.1, cor=C["laranja"], fase=o)]
    # os bocais dos jatos, embaixo da saia
    for k in range(4):
        a = math.radians(45 + k * 90)
        b = (math.sin(a) * 2.3, 2.2, math.cos(a) * 2.3)
        pecas.append(cilindro(b, (b[0], b[1] - 0.8, b[2]), 0.45, 0.7, n=10, cor=C["escuro"]))
        ps.marca("Jato_%d" % k, "Corpo", (b[0], b[1] - 0.85, b[2]))
    # a porta (frente, +z): o vão escuro, o batente, a luz em cima
    frente = [caixa((0, 5.1, 4.22), (2.9, 3.4, 0.12), cor=C["furo"]),
              caixa((-1.65, 5.1, 4.28), (0.4, 3.6, 0.2), cor=C["grafite"]),
              caixa((1.65, 5.1, 4.28), (0.4, 3.6, 0.2), cor=C["grafite"]),
              caixa((0, 7.0, 4.3), (3.7, 0.4, 0.25), cor=C["laranja"]),
              caixa((0, 6.65, 4.3), (2.4, 0.12, 0.05), cor=C["farol"], emite=True)]
    pecas += frente
    ps.marca("Luz_Porta", "Corpo", (0.0, 4.6, 7.0))
    ps.marca("Saida", "Corpo", (0.0, 0.0, 10.5))
    # as janelas da mente, nos lados
    for a in (90, 270):
        pecas += mover([caixa((0, 9.95, 4.28), (2.4, 0.45, 0.1), cor=C["mente"], emite=True)], (0, 0, 0), a)
    for k, ang in enumerate((0, 90, 180, 270)):
        a = math.radians(ang)
        junta("Petala_%d" % k, "Corpo", (math.sin(a) * DOBRA_R, DOBRA_Y, math.cos(a) * DOBRA_R))
        pecas += petala(ang)
    # a rampa (a porta que desce), desenhada no chão
    junta("Rampa", "Corpo", PORTA)
    topo = [(-1.5, 3.4, 4.3), (1.5, 3.4, 4.3), (1.5, 0.05, 9.2), (-1.5, 0.05, 9.2)]
    pecas.append(P(loft([[(x, y - 0.3, z) for x, y, z in topo], topo]), C["deck"]))
    for t in (0.18, 0.42, 0.66):
        def r_(s, tt):
            return (s, 3.4 + (0.05 - 3.4) * tt + 0.02, 4.3 + 4.9 * tt)
        tira = [r_(-1.3, t), r_(1.3, t), r_(1.3, t + 0.06), r_(-1.3, t + 0.06)]
        pecas.append(P(loft([tira, [(a, b + 0.03, c) for a, b, c in tira]]), C["laranja"]))
    for s in (-1.55, 1.55):
        pecas.append(viga((s, 3.55, 4.3), (s, 0.2, 9.2), 0.09, C["laranja"]))
    # o mastro, que sobe da tampa
    junta("Mastro", "Corpo", (0.0, 11.9, 0.0))
    pecas.append(viga((0, 10.5, 0), (0, 21.0, 0), 0.28, C["grafite"]))
    for y in (14.5, 17.5):
        pecas.append(cilindro((0, y, 0), (0, y + 0.3, 0), 0.6, n=10, cor=C["laranja"]))
    pecas += rb.farol((0, 21.5, 0))
    pecas.append(cilindro((1.3, 13.6, 0.5), (1.7, 14.6, 1.1), 1.3, n=16, cor=C["casco"]))
    pecas.append(viga((0, 13.2, 0), (1.4, 13.9, 0.7), 0.08, C["grafite"]))
    ps.marca("Farol", "Mastro", (0.0, 21.5, 0.0))
    return pecas


# ---------------------------------------------------------------- os prédios


def pecas_portal(z, larg, alto):
    return rb2.portal(z, larg, alto)


def fabrica():
    """O salão de seis lados com as duas torres e o vestíbulo; o berço na porta, com o pórtico."""
    R, h = 7.0, 6.5
    pecas = []
    junta("Fabrica")
    junta("Casca_Salao", "Fabrica")
    pecas.append(casca(R, R * 0.9, h, 1.4))
    torres = ((-4.6, -3.6, 11.0), (4.6, -3.6, 9.0))
    for k, (x, z, ht) in enumerate(torres):
        junta("Casca_Torre%d" % (k + 1), "Fabrica")
        pecas.append(casca(1.5, 1.2, ht, 0.6, (x, z)))
    junta("Casca_Vestibulo", "Fabrica")
    zf = R * 0.87 + 1.8
    pecas.append(bloco(-2.6, 2.6, R * 0.8 - 1.6, zf, 5.0))
    junta("Pecas", "Fabrica")
    pecas += pecas_portal(zf, 3.6, 3.9)
    pecas.append(prisma_y((0, 0, 0), 2.2, 6, h - 0.05, h + 0.25, cor=C["mente"], emite=True, fase=math.pi / 6))
    pecas.append(prisma_y((0, 0, 0), 2.5, 6, h - 0.1, h + 0.1, cor=C["grafite"], fase=math.pi / 6))
    for x, z, ht in torres:
        pecas.append(cilindro((x, ht * 0.62 + 0.0, z), (x, ht + 0.1, z), 0.25, n=8, cor=C["grafite"]))
        pecas.append(rb.luz((x, ht + 0.35, z), 0.3, C["farol"]))
        ps.marca("Luz_Torre%d" % (len([m for m in ps.MARCAS if m.startswith("Luz_Torre")]) + 1), "Pecas",
                 (x, ht + 0.6, z))
    ps.marca("Luz_Porta", "Pecas", (0.0, 3.4, zf + 2.0))
    zb = zf + 3.8
    junta("Berco", "Fabrica", (0.0, 0.0, zb))
    pecas += rb.berco((0, 0, zb), 0.0, 4.6, 5.0)
    pecas += rb.portico((0, 0, zb), 0.0, 7.0, 6.2)
    ps.marca("Vaga", "Berco", (0.0, 0.0, zb))
    return pecas


HANGAR = ((0.0, 0.0, 2.6, 12.0), (4.3, 2.7, 2.2, 9.0), (4.0, -3.1, 2.0, 6.5))


def hangar():
    """As três torres com os pousos no alto."""
    pecas = []
    junta("Hangar")
    for k, (x, z, r, h) in enumerate(HANGAR):
        junta("Casca_%d" % (k + 1), "Hangar")
        pecas.append(casca(r, r * 0.92, h, 0.5, (x, z)))
    junta("Pecas", "Hangar")
    for k, (x, z, r, h) in enumerate(HANGAR):
        pecas += rb.pouso_drone((x, h, z), r * 0.95, 0.25)
        pecas.append(caixa((x + r * 0.78, h * 0.45, z), (0.1, h * 0.5, 0.7), cor=C["mente"], emite=True))
        ps.marca("Pouso_%d" % (k + 1), "Pecas", (x, h + 0.35, z))
    pecas += [caixa((0, 1.4, 2.42), (2.4, 2.8, 0.1), cor=C["furo"]),
              caixa((0, 2.95, 2.5), (3.2, 0.35, 0.3), cor=C["laranja"]),
              caixa((0, 2.6, 2.5), (1.9, 0.1, 0.05), cor=C["mente"], emite=True)]
    ps.marca("Luz_Porta", "Pecas", (0.0, 2.6, 4.0))
    return pecas


TREMONHA = (-6.0, 0.0, 4.6)


def refinaria():
    """A chaminé de seis lados com a boca no alto; a tremonha e a esteira, por onde entra o minério."""
    h = 14.0
    pecas = []
    junta("Refinaria")
    junta("Casca_Chamine", "Refinaria")
    pecas.append(casca(3.3, 2.0, h, 0.6))
    junta("Pecas", "Refinaria")
    pecas += [prisma_y((0, 0, 0), 2.5, 6, h - 0.25, h + 0.7, cor=C["grafite"], fase=math.pi / 6),
              prisma_y((0, 0, 0), 2.56, 6, h - 0.25, h + 0.05, cor=C["laranja"], fase=math.pi / 6),
              caixa((0, 4.0, 3.12), (1.2, 0.12, 0.05), cor=C["mente"], emite=True)]
    ps.marca("Vapor", "Pecas", (0.0, h + 0.8, 0.0))
    junta("Maquinas", "Refinaria")
    pecas += rb.tremonha(TREMONHA)
    d = math.hypot(TREMONHA[0], TREMONHA[2])
    fim = (TREMONHA[0] / d * 2.55, 9.0, TREMONHA[2] / d * 2.55)
    pecas += rb.esteira((TREMONHA[0], 3.7, TREMONHA[2]), fim)
    ps.marca("Tremonha", "Maquinas", (TREMONHA[0], 0.0, TREMONHA[2]))
    return pecas


def extra():
    """A torre que sobra sempre em obra (o lugar dos prédios de personalização)."""
    pecas = []
    junta("Extra")
    junta("Casca_Torre", "Extra")
    pecas.append(casca(2.6, 2.3, 10.0, 0.6))
    junta("Pecas", "Extra")
    pecas += rb.pouso_drone((0, 10.0, 0), 2.4, 0.25)
    pecas.append(caixa((2.2, 5.0, 0), (0.1, 5.0, 0.7), cor=C["mente"], emite=True))
    return pecas


# ---------------------------------------------------------------- o extrator


def extrator():
    """O robô extrator (1,7 m): o corpo, o olho, o cesto; a carga à parte; as patas com o pivô no quadril."""
    pecas = []
    junta("Extrator")
    pecas += [caixa((0, 1.0, 0), (0.95, 0.55, 1.5), cor=C["casco"]),
              caixa((0, 0.68, 0), (0.75, 0.12, 1.3), cor=C["grafite"]),
              caixa((0.49, 1.0, 0.1), (0.04, 0.16, 1.1), cor=C["laranja"]),
              caixa((-0.49, 1.0, 0.1), (0.04, 0.16, 1.1), cor=C["laranja"]),
              caixa((0, 1.18, 0.82), (0.55, 0.32, 0.26), cor=C["grafite"]),
              caixa((0, 1.2, 0.96), (0.34, 0.08, 0.03), cor=C["mente"], emite=True),
              caixa((0, 1.52, -0.25), (1.05, 0.5, 0.95), cor=C["escuro"]),
              caixa((0, 1.29, -0.25), (1.12, 0.06, 1.02), cor=C["laranja"])]
    ps.marca("Olho", "Extrator", (0.0, 1.2, 1.0))
    junta("Carga", "Extrator", (0.0, 1.8, -0.25))
    pecas.append(caixa((0, 1.82, -0.25), (0.85, 0.22, 0.75), cor=C["cristal"], emite=True))
    for k, (z, s) in enumerate(((0.6, -1), (0.6, 1), (-0.6, -1), (-0.6, 1))):
        quadril = (s * 0.42, 0.95, z)
        junta("Pata_%d" % k, "Extrator", quadril)
        joelho = (s * 0.85, 1.15, z * 1.15)
        pecas += [cilindro(quadril, (quadril[0] + s * 0.02, quadril[1], quadril[2]), 0.12, n=8, cor=C["escuro"]),
                  viga(quadril, joelho, 0.08, C["grafite"]),
                  viga(joelho, (s * 0.95, 0.04, z * 1.3), 0.07, C["prata"]),
                  cilindro((s * 0.95, 0.0, z * 1.3), (s * 0.95, 0.08, z * 1.3), 0.14, n=8, cor=C["escuro"])]
    return pecas


MODELOS = (("nave", nave), ("fabrica", fabrica), ("hangar", hangar), ("refinaria", refinaria), ("extra", extra),
           ("extrator", extrator))


def main():
    ps.EXPORTANDO = True
    os.makedirs(SAIDA, exist_ok=True)
    for nome, fn in MODELOS:
        ps.NOS.clear()
        ps.MARCAS.clear()
        ps.no(None)
        pecas = fn()
        raizes, nos = g.montar(pecas)
        glb = g.Glb()
        tam = glb.gravar(raizes, os.path.join(SAIDA, nome + ".glb"))
        print("%s.glb: %d peças, %d juntas, %d triângulos, %.0f KB" % (nome, len(pecas), len(nos), glb.tris,
                                                                       tam / 1024.0))


if __name__ == "__main__":
    main()
