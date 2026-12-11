#!/usr/bin/env python3
"""Folha 2D dos inimigos alienígenas (relatório §256): três famílias, cada uma com as seis espécies.

O pedido dele (2026-12-11), depois da folha em alta dos insetos (§255): as texturas ficaram legais, mas "os nossos
modelos atuais parecem muito com insetos da terra, nada parece alienígena de verdade, eu tinha imaginado algo mais
agressivo adaptado pra lutar e sobreviver em outro planeta". As qualidades que ele quer, tiradas das referências
dele (só a leitura, nada da forma delas):
- o resistente, com placas protegendo o alto do corpo e patas cheias de partes de cortar;
- o esguio, de patas afiadas, braços em lâmina e a boca feita para cortar ou quebrar;
- o tanque de carne e couraça, que esmaga pelo tamanho;
- o que voa, pousa e luta, ou ataca do ar com braços de louva-a-deus;
- o canhão natural no corpo: vira, mira e dispara.

Cada espécie fica com a função dela no ninho (o GDD §8): o rastejador pequeno e comum; o corredor, o soldado; o
cuspidor, a artilharia; o zumbidor, o que voa; o couraçado, o alfa e aríete; a matriz, a mãe colossal. O que tira a
cara de inseto da Terra, nas três famílias: sem cabeça com antena nem pescoço; bocas que abrem para os lados; os
membros acabam em arma, não em pé; os órgãos acesos à mostra. Tudo cabe no esqueleto do jogo (peças rígidas, patas
e braços de dois segmentos, asas).

- A. A couraça: o escudo de cima esconde a cara; por baixo, a carne escura e as lâminas (a pele da quitina, §255 A).
- B. A carne aberta: o corpo de pé como um centauro, a boca em pétalas no peito, os ossos viram armas (a pele de
  carne e osso, §255 B).
- C. A crosta: as lajes lascadas, o núcleo em brasa pelas frestas, as armas de obsidiana, a viseira em fenda (a pele
  da crosta, §255 C).

A sonda RECON-02 do jogo está na fila de cada família, na mesma escala dos seis.

    python3 tools/rascunhos_aliens.py
    -> tools/capturas/aliens/folha.png (as três) e folha_a.png, folha_b.png, folha_c.png

Metros; y para cima, z para a frente (a cara do bicho em +z), x para o lado. O chão em y = 0.
"""
import math
import os
import subprocess

import proposta_sonda as ps
import rascunhos_base as rb
import rascunhos_lugares as rl
import recon02 as r
from proposta_sonda import Peca, caixa, esfera, loft
from rascunhos_base import mover

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "aliens")
soma, menos, vez, norm, cruz = ps.soma, ps.menos, ps.vez, ps.norm, ps.cruz


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def X(p, s):
    return (p[0] * s, p[1], p[2])


# ================================================================ as formas

def quadro(d, up=(0.0, 1.0, 0.0)):
    d = norm(d)
    l = cruz(d, up)
    if math.sqrt(sum(c * c for c in l)) < 1e-3:
        l = cruz(d, (1.0, 0.0, 0.0))
    l = norm(l)
    return l, cruz(l, d)


def anel_q(c, l, u, rl_, ru, n, fase=0.0):
    out = []
    for k in range(n):
        a = fase + 2.0 * math.pi * k / n
        out.append(soma(c, soma(vez(l, rl_ * math.cos(a)), vez(u, ru * math.sin(a)))))
    return out


def seg(a, b, ra, rb_, cor, fl=1.0, up=(0.0, 1.0, 0.0), n=8, fase=0.0, **kw):
    """O segmento de `a` a `b`, do raio `ra` ao `rb_`; `fl`: o achatado (o raio no plano vertical do segmento é `fl`
    vezes o do lado: com fl > 1, a lâmina larga que se vê de lado)."""
    l, u = quadro(menos(b, a), up)
    rb_ = max(rb_, 0.004)
    return Peca(loft([anel_q(a, l, u, ra, ra * fl, n, fase), anel_q(b, l, u, rb_, rb_ * fl, n, fase)]), cor, **kw)


def cadeia(pts, raios, cor, fl=1.0, up=(0.0, 1.0, 0.0), n=8, cores=None, **kw):
    out = []
    for i in range(len(pts) - 1):
        out.append(seg(pts[i], pts[i + 1], raios[i], raios[i + 1], cores[i] if cores else cor, fl, up, n, **kw))
    return out


def cone(base, ponta, r_, cor, n=6, **kw):
    return seg(base, ponta, r_, 0.004, cor, n=n, **kw)


def bola(c, r_, cor, **kw):
    return esfera(c, r_, n=12, m=6, cor=cor, **kw)


def elip(z, cy, rx, ry, cx=0.0, n=14, a0=-180.0, a1=180.0):
    cheio = a1 - a0 >= 359.0
    out = []
    for k in range(n):
        t = math.radians(a0 + (a1 - a0) * k / (n if cheio else n - 1))
        out.append((cx + rx * math.sin(t), cy + ry * math.cos(t), z))
    return out


def corpo(secs, cor, n=14, a0=-180.0, a1=180.0, **kw):
    """O corpo ao longo de z pelas seções (z, y do centro, raio de lado, raio de cima[, x do centro]). Com `a0`/`a1`
    (graus a partir do alto), só a casca de cima (o escudo)."""
    return Peca(loft([elip(s[0], s[1], s[2], s[3], s[4] if len(s) > 4 else 0.0, n, a0, a1) for s in secs]), cor, **kw)


def escudo(secs, cor, arco=125.0, n=12, **kw):
    return corpo(secs, cor, n, -arco, arco, **kw)


def chapa(pts, esp, cor, **kw):
    """A placa fina pelo contorno convexo `pts` (a asa, a membrana, a laje)."""
    nx = ny = nz = 0.0
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        nx += (a[1] - b[1]) * (a[2] + b[2])
        ny += (a[2] - b[2]) * (a[0] + b[0])
        nz += (a[0] - b[0]) * (a[1] + b[1])
    nn = norm((nx, ny, nz))
    return Peca(loft([[soma(p, vez(nn, esp / 2)) for p in pts], [soma(p, vez(nn, -esp / 2)) for p in pts]]), cor, **kw)


def bloco(c, s, cor, rx=0.0, ry=0.0, rz=0.0, **kw):
    """A caixa girada (graus) em volta do centro: as lajes da crosta."""
    p = caixa(c, s, cor=cor, **kw)
    return rl.rot([p], c, rx=rx, rz=rz, ry=ry)[0] if (rx or ry or rz) else p


def espelho(pecas):
    return rl.transformar(pecas, lambda q: (-q[0], q[1], q[2]))


def par(pecas):
    return pecas + espelho(pecas)


def pata(q, j, p, rc, rk, cor_c, cor_k, cor_p, fl=1.0, ponta=0.3, n=8, junta=None, espora=None, cor_e=None):
    """A pata de um lado: a coxa de `q` ao joelho `j`, a canela até o pé `p` (o último `ponta` dela na cor da ponta),
    a bola da junta e a espora do joelho (o vetor `espora`)."""
    m = lerp(j, p, 1.0 - ponta)
    out = [seg(q, j, rc, rc * 0.8, cor_c, n=n), seg(j, m, rk, rk * 0.6, cor_k, fl=fl, n=n),
           seg(m, p, rk * 0.6, 0.004, cor_p, fl=fl, n=n), bola(j, rc * 0.85, junta or cor_c)]
    if espora:
        out.append(cone(j, soma(j, espora), rc * 0.55, cor_e or cor_p))
    return out


def serrote(a, b, n, comp, r_, para, cor):
    """`n` dentes de `a` a `b`, apontando para `para`."""
    d = norm(para)
    return [cone(lerp(a, b, (k + 0.5) / n), soma(lerp(a, b, (k + 0.5) / n), vez(d, comp)), r_, cor, n=5)
            for k in range(n)]


def petalas(c, eixo, r_, n, comp, abre, cor, cor_dente, cor_goela, giro=0.0):
    """A boca em pétalas: `n` lâminas em volta do `eixo`, abertas `abre` (0 a 1) para fora, os dentes para dentro e
    a goela escura."""
    e = norm(eixo)
    l, u = quadro(e)
    out = [bola(soma(c, vez(e, -r_ * 0.2)), r_ * 0.85, cor_goela)]
    for k in range(n):
        a = giro + 2.0 * math.pi * k / n
        rad = soma(vez(l, math.cos(a)), vez(u, math.sin(a)))
        b = soma(c, vez(rad, r_))
        t = soma(b, soma(vez(e, comp * (1.0 - 0.6 * abre)), vez(rad, comp * 0.9 * abre)))
        out.append(seg(b, t, r_ * 0.35, 0.004, cor, fl=0.45, up=rad, n=6))
        dd = soma(c, vez(rad, r_ * 0.75))
        out.append(cone(dd, soma(dd, soma(vez(rad, -r_ * 0.45), vez(e, r_ * 0.25))), r_ * 0.09, cor_dente, n=4))
    return out


# ================================================================ A. A couraça

QA = {"casco": "#523226", "casco2": "#6e4431", "sob": "#2c1a17", "carne": "#5a2522", "osso": "#d9c7a2",
      "brasa": "#ff6a1e", "olho": "#ffb347"}


def a_rosto(z, y, larg, olhos=3, r_=0.045):
    """A fileira de olhos em brasa debaixo da aba do escudo."""
    out = []
    for k in range(olhos):
        x = larg * (0.25 + 0.75 * k / max(1, olhos - 1))
        out += par([bola((x, y - 0.03 * k, z - 0.04 * k), r_ * (1.0 - 0.15 * k), QA["olho"], emite=True)])
    return out


def a_mandibulas(base, comp, abre, r_=0.07):
    """As quatro garras da boca: duas de lado, que fecham para dentro, e duas de baixo, que sobem."""
    x, y, z = base
    lado = cadeia([(x, y, z), (x + comp * 0.35 * (0.6 + abre), y - comp * 0.08, z + comp * 0.55),
                   (x * 0.3, y - comp * 0.12, z + comp)], [r_, r_ * 0.7, 0.004], QA["osso"], fl=0.6,
                  cores=[QA["casco2"], QA["osso"]])
    baixo = cadeia([(x * 0.5, y - comp * 0.15, z), (x * 0.6, y - comp * 0.45 * (0.5 + abre), z + comp * 0.5),
                    (x * 0.2, y - comp * 0.2, z + comp * 0.85)], [r_ * 0.8, r_ * 0.55, 0.004], QA["osso"], fl=1.6,
                   cores=[QA["casco2"], QA["osso"]])
    return par(lado + baixo)


def a_pata(q, j, p, rc, rk, fl=2.0, ponta=0.3, dentes=3, espora=None):
    """A pata da couraça: a canela vestida de uma placa do escudo e a beira de serra para a frente (as patas cheias
    de partes de cortar, não a vara de aranha)."""
    o = pata(q, j, p, rc, rk, QA["carne"], QA["casco2"], QA["osso"], fl=fl, ponta=ponta, espora=espora)
    d = norm(menos(p, j))
    m = lerp(j, p, 0.55)
    o.append(seg(lerp(j, p, 0.04), m, rk * 1.45, rk * 1.05, QA["casco"], fl=fl * 1.1, n=6))
    zz = (0.0, 0.0, 1.0 if p[2] >= q[2] - 0.05 else -1.0)
    t = norm(menos(zz, vez(d, sum(zz[i] * d[i] for i in range(3)))))
    o += serrote(lerp(j, p, 0.12), lerp(j, p, 0.62), dentes, rk * 2.2, rk * 0.45, t, QA["osso"])
    return o


def a_quilha(pts, alto, cor=None):
    return [cone(p, (p[0], p[1] + alto, p[2] - alto * 0.8), alto * 0.22, cor or QA["osso"]) for p in pts]


def a_rastejador():
    o = [corpo([(0.62, 0.34, 0.18, 0.1), (0.1, 0.38, 0.42, 0.16), (-0.6, 0.34, 0.22, 0.1)], QA["sob"]),
         escudo([(0.78, 0.4, 0.26, 0.1), (0.4, 0.5, 0.55, 0.22), (-0.2, 0.53, 0.62, 0.26), (-0.72, 0.42, 0.34, 0.14)],
                QA["casco"], arco=118)]
    for k, z in enumerate((0.4, 0.05, -0.32)):
        o += par(a_pata((0.28, 0.32, z), (0.72, 0.62, z * 1.25 + 0.05), (1.02, 0.0, z * 1.45 + 0.1), 0.065, 0.05,
                        dentes=2))
    for z in (0.55, 0.15, -0.25, -0.6):  # os espinhos da beira do escudo
        o += par([cone((0.52 if abs(z) < 0.5 else 0.38, 0.38, z), (0.78 if abs(z) < 0.5 else 0.6, 0.3, z - 0.12),
                       0.045, QA["osso"])])
    o += a_quilha([(0, 0.76, 0.2), (0, 0.79, -0.15)], 0.18)
    o += a_mandibulas((0.12, 0.34, 0.66), 0.5, 0.7, 0.045)
    o += a_rosto(0.74, 0.36, 0.14, 2, 0.035)
    return o


def a_corredor():
    o = [corpo([(0.8, 1.3, 0.2, 0.15), (0.2, 1.35, 0.38, 0.28), (-0.6, 1.35, 0.36, 0.26), (-1.25, 1.15, 0.15, 0.12)],
               QA["sob"])]
    # o escudo em três placas que sobem para trás, a da frente vira a aba que esconde a cara
    o.append(escudo([(1.0, 1.36, 0.28, 0.14), (0.7, 1.5, 0.42, 0.3), (0.25, 1.56, 0.48, 0.38)], QA["casco"]))
    o.append(escudo([(0.38, 1.62, 0.5, 0.4), (-0.2, 1.68, 0.56, 0.46), (-0.58, 1.64, 0.52, 0.42)], QA["casco2"]))
    o.append(escudo([(-0.46, 1.68, 0.52, 0.44), (-0.95, 1.55, 0.42, 0.36), (-1.42, 1.22, 0.18, 0.14)], QA["casco"]))
    o += [corpo([(z + 0.03, 1.56 + d, 0.5, 0.06), (z - 0.06, 1.56 + d, 0.5, 0.06)], QA["brasa"], a0=-110, a1=110,
                emite=True) for z, d in ((0.3, 0.33), (-0.52, 0.41))]
    o += a_quilha([(0, 2.02, 0.45), (0, 2.12, 0.0), (0, 2.1, -0.45), (0, 1.88, -0.9)], 0.32)
    for z in (0.55, 0.05, -0.5, -0.95):  # as esporas da beira, para baixo
        o += par([cone((0.48, 1.3, z), (0.68, 1.0, z - 0.15), 0.06, QA["osso"])])
    o += a_rosto(0.98, 1.25, 0.2)
    o += a_mandibulas((0.13, 1.18, 0.95), 0.75, 0.8)
    for q, j, p in (((0.34, 1.22, 0.32), (1.05, 2.05, 0.72), (1.55, 0.0, 1.32)),
                    ((0.34, 1.22, -0.48), (1.05, 2.0, -0.98), (1.5, 0.0, -1.62))):
        o += par(a_pata(q, j, p, 0.12, 0.09, fl=2.4, espora=(0.15, 0.35, -0.12)))
    # os braços-espada: o braço curto e a lâmina longa para a frente
    o += par(cadeia([(0.28, 1.15, 0.62), (0.62, 1.45, 1.0)], [0.1, 0.08], QA["carne"]) + [bola((0.62, 1.45, 1.0), 0.09, QA["casco2"])] +
             cadeia([(0.62, 1.45, 1.0), (0.55, 1.25, 1.6), (0.42, 0.8, 2.15), (0.3, 0.35, 2.4)], [0.09, 0.075, 0.045, 0.004],
                    QA["osso"], fl=3.0, cores=[QA["casco2"], QA["osso"], QA["osso"]]) +
             serrote((0.6, 1.2, 1.12), (0.47, 0.78, 2.02), 4, 0.14, 0.03, (0, -0.4, -1), QA["osso"]))
    return o


def a_cuspidor():
    o = [corpo([(0.95, 1.02, 0.4, 0.25), (0.0, 1.1, 0.8, 0.42), (-1.1, 1.0, 0.45, 0.26)], QA["sob"]),
         escudo([(1.12, 1.22, 0.42, 0.22), (0.4, 1.42, 0.88, 0.5), (-0.6, 1.38, 0.88, 0.5), (-1.25, 1.12, 0.5, 0.3)],
                QA["casco"], arco=122),
         bola((0.0, 1.72, -0.95), 0.5, "#ff8c3a", emite=True)]  # a bolsa da carga, acesa por baixo do cano
    # o canhão: o abdome em cano que sobe por trás e aponta por cima do corpo, com os anéis acesos e a boca em funil
    pts = [(0.0, 1.5, -1.15), (0.0, 2.35, -1.35), (0.0, 3.0, -0.85), (0.0, 3.28, 0.0), (0.0, 3.32, 0.85)]
    o += cadeia(pts, [0.44, 0.4, 0.34, 0.31, 0.3], QA["casco2"], n=12)
    o += [seg(lerp(pts[i], pts[i + 1], 0.96), lerp(pts[i], pts[i + 1], 1.0), 0.38 - 0.03 * i, 0.38 - 0.03 * i,
              QA["brasa"], n=12, emite=True) for i in range(3)]
    o += [seg((0, 3.32, 0.85), (0, 3.34, 1.3), 0.3, 0.48, QA["casco"], n=12),
          bola((0, 3.34, 1.24), 0.3, QA["brasa"], emite=True)]
    o += a_quilha([(0.0, 2.75, -1.3), (0.0, 3.25, -0.6), (0.0, 3.55, 0.1)], 0.3)
    for q, j, p in (((0.6, 1.0, 0.6), (1.55, 1.65, 1.15), (2.05, 0.0, 1.7)),
                    ((0.6, 1.0, -0.7), (1.55, 1.55, -1.35), (2.05, 0.0, -1.95))):
        o += par(a_pata(q, j, p, 0.17, 0.13, fl=1.6, espora=(0.2, 0.4, 0.0)))
    o += a_rosto(1.12, 1.08, 0.24)
    o += a_mandibulas((0.16, 1.0, 1.08), 0.6, 0.4)
    return o


def a_zumbidor():
    y = 0.0
    o = [corpo([(1.05, y - 0.02, 0.12, 0.1), (0.5, y, 0.27, 0.22), (-0.3, y + 0.03, 0.3, 0.24), (-1.2, y, 0.14, 0.12),
                (-1.7, y - 0.06, 0.04, 0.04)], QA["sob"]),
         escudo([(1.12, y + 0.02, 0.15, 0.12), (0.5, y + 0.06, 0.32, 0.26), (-0.3, y + 0.08, 0.34, 0.28),
                 (-1.15, y + 0.03, 0.17, 0.15)], QA["casco"], arco=112)]
    # as duas asas de casca em V e as quatro de membrana
    o += par([chapa([(0.18, 0.25, 0.45), (1.35, 1.05, -0.2), (1.25, 1.1, -0.75), (0.2, 0.3, -0.35)], 0.04, QA["casco2"]),
              chapa([(0.2, 0.2, 0.25), (2.3, 0.75, 0.1), (2.2, 0.65, -0.45), (0.25, 0.2, -0.2)], 0.02, MEMB_A),
              chapa([(0.2, 0.15, -0.2), (1.9, 0.35, -0.7), (1.7, 0.3, -1.15), (0.2, 0.12, -0.6)], 0.02, MEMB_A)])
    # os braços de louva-a-deus dobrados embaixo da frente e o ferrão do rabo
    o += par(cadeia([(0.17, -0.12, 0.7), (0.32, -0.62, 1.25)], [0.07, 0.06], QA["carne"]) +
             cadeia([(0.32, -0.62, 1.25), (0.3, -0.25, 1.72), (0.2, 0.05, 2.02)], [0.07, 0.05, 0.004], QA["osso"],
                    fl=2.6, cores=[QA["casco2"], QA["osso"]]) +
             serrote((0.31, -0.55, 1.35), (0.25, -0.1, 1.85), 3, 0.1, 0.025, (0, 0.3, -1), QA["osso"]))
    o += par(cadeia([(0.2, -0.15, 0.15), (0.45, -0.45, 0.0), (0.3, -0.8, -0.25)], [0.05, 0.04, 0.004], QA["carne"]))
    o.append(cone((0, -0.03, -1.62), (0, -0.45, -2.35), 0.09, QA["osso"]))
    o += a_rosto(1.0, -0.05, 0.1, 2, 0.04)
    o += a_mandibulas((0.08, -0.1, 1.02), 0.45, 0.6, 0.04)
    return o


def a_couracado():
    o = [corpo([(2.4, 1.25, 0.8, 0.5), (0.5, 1.45, 1.2, 0.7), (-2.2, 1.25, 0.8, 0.5)], QA["sob"])]
    # o aríete: o escudo da frente, enorme, que bate primeiro; atrás, a corcova em três placas
    o.append(escudo([(3.05, 1.45, 0.62, 0.5), (2.65, 1.85, 1.3, 1.1), (2.1, 2.0, 1.48, 1.3), (1.55, 2.0, 1.42, 1.26)],
                    QA["casco"], arco=132, n=14))
    o.append(escudo([(1.75, 2.15, 1.32, 1.12), (0.6, 2.32, 1.42, 1.22), (-0.5, 2.24, 1.36, 1.12)], QA["casco2"]))
    o.append(escudo([(-0.35, 2.28, 1.32, 1.08), (-1.6, 1.95, 1.12, 0.92), (-2.85, 1.35, 0.5, 0.42)], QA["casco"]))
    o += [corpo([(z + 0.05, 2.25 + d, 1.36, 0.08), (z - 0.1, 2.25 + d, 1.36, 0.08)], QA["brasa"], a0=-112, a1=112,
                emite=True) for z, d in ((1.6, 1.12), (-0.42, 1.1))]
    o += par([cone((0.75, 0.95, 2.55), (1.08, 1.55, 3.95), 0.2, QA["osso"]),  # as presas
              cone((1.25, 2.2, 2.0), (1.85, 2.75, 1.45), 0.14, QA["osso"])])
    o += a_quilha([(0, 3.32, 1.9), (0, 3.55, 0.7), (0, 3.38, -0.5), (0, 2.9, -1.6)], 0.5)
    o += a_rosto(2.95, 1.05, 0.42, 3, 0.07)
    o += a_mandibulas((0.3, 0.95, 2.85), 0.9, 0.3, 0.1)
    for q, j, p, rc in (((0.95, 1.35, 1.5), (1.55, 1.25, 1.95), (1.55, 0.0, 1.88), 0.34),
                        ((0.95, 1.35, -1.4), (1.5, 1.85, -1.95), (1.55, 0.0, -2.45), 0.26)):
        o += par(a_pata(q, j, p, rc, rc * 0.75, fl=1.3, ponta=0.18, dentes=2, espora=(0.3, 0.45, -0.2)))
    return o


def a_matriz():
    o = [corpo([(3.2, 4.6, 1.0, 0.8), (1.0, 4.9, 2.1, 1.4), (-1.5, 4.8, 2.2, 1.5), (-3.8, 4.3, 1.2, 0.9)], QA["sob"]),
         corpo([(-0.6, 3.75, 1.1, 0.7), (-2.0, 3.45, 1.4, 0.9), (-3.4, 3.7, 0.9, 0.6)], "#ff8c3a", n=10,
               emite=True),  # a bolsa das crias, acesa por baixo
         escudo([(3.7, 4.7, 0.9, 0.6), (3.0, 5.3, 1.8, 1.35), (2.0, 5.6, 2.2, 1.7)], QA["casco"], arco=125)]
    for i, (z0, z1, y0) in enumerate(((2.4, 0.2, 5.75), (0.6, -1.6, 5.95), (-1.2, -3.2, 5.8), (-2.8, -4.6, 5.3))):
        o.append(escudo([(z0, y0, 2.3 - 0.25 * i, 1.75 - 0.15 * i), ((z0 + z1) / 2, y0 + 0.2, 2.45 - 0.28 * i,
                         1.85 - 0.18 * i), (z1, y0 - 0.1, 2.2 - 0.32 * i, 1.6 - 0.2 * i)],
                        QA["casco2"] if i % 2 else QA["casco"]))
        o += a_quilha([(0, y0 + 2.0 - 0.15 * i, (z0 + z1) / 2)], 1.0 - 0.1 * i)
        o += par([cone((2.2 - 0.3 * i, y0 - 0.2, (z0 + z1) / 2), (3.0 - 0.3 * i, y0 - 0.9, (z0 + z1) / 2 - 0.4), 0.2,
                       QA["osso"])])
    o += [corpo([(z + 0.08, 5.6 + d, 2.2, 0.1), (z - 0.12, 5.6 + d, 2.2, 0.1)], QA["brasa"], a0=-112, a1=112,
                emite=True) for z, d in ((0.45, 1.95), (-1.35, 1.95))]
    o += a_rosto(3.6, 4.35, 0.55, 4, 0.1)
    o += a_mandibulas((0.45, 4.2, 3.5), 1.8, 0.7, 0.16)
    for k, z in enumerate((2.0, 0.0, -2.1)):
        q, j, p = (1.5, 4.4, z), (3.7, 7.1, z * 1.25 + 0.2), (5.1, 0.0, z * 1.55 + 0.3)
        o += par(a_pata(q, j, p, 0.32, 0.25, fl=2.2, ponta=0.22, dentes=4, espora=(0.3, 0.9, -0.3)))
    return o


# ================================================================ B. A carne aberta

QB = {"carne": "#8e3029", "carne2": "#b35a4b", "escura": "#4a1820", "osso": "#e4d7bb", "osso2": "#c2af8b",
      "dente": "#f4ecda", "luz": "#ffd060", "goela": "#24080c", "bolsa": "#e8913c"}


def b_boca(c, eixo, r_, n=5, comp=None, abre=0.8, giro=0.3):
    return petalas(c, eixo, r_, n, comp or r_ * 1.8, abre, QB["osso"], QB["dente"], QB["goela"], giro)


def b_pustulas(pts, r_=0.05):
    return [bola(p, r_, QB["luz"], emite=True) for p in pts]


def b_costelas(c, rx, ry, zs, cor=None, arco=110.0, r_=0.035, y_esp=None):
    """As costelas em volta de um corpo ao longo de z: arcos de osso por cima, de um lado ao outro."""
    out = []
    for z in zs:
        pts = elip(z, c[1], rx, ry, c[0], 7, -arco, arco)
        out += cadeia(pts, [r_] * len(pts), cor or QB["osso"], n=6)
    return out


def b_rastejador():
    o = [corpo([(0.55, 0.45, 0.28, 0.28), (0.15, 0.5, 0.45, 0.42), (-0.4, 0.46, 0.38, 0.34), (-0.7, 0.4, 0.14, 0.14)],
               QB["carne"])]
    o += b_boca((0, 0.5, 0.58), (0, 0.1, 1), 0.24, 6, 0.32, 0.85)
    o += b_costelas((0, 0.48), 0.48, 0.44, (0.2, -0.05, -0.3), r_=0.03)
    o += [cone((0, 0.9, z), (0, 1.15, z - 0.15), 0.05, QB["osso"]) for z in (0.15, -0.15)]
    for z in (0.35, 0.12, -0.12, -0.36):
        o += par(pata((0.33, 0.4, z), (0.62, 0.62, z * 1.2 + 0.05), (0.82, 0.0, z * 1.35 + 0.1), 0.05, 0.035,
                      QB["carne2"], QB["osso"], QB["osso"], ponta=0.35))
    o += b_pustulas([(0.25, 0.82, -0.25), (-0.2, 0.85, -0.1), (0.1, 0.87, 0.1)], 0.045)
    return o


def b_corredor():
    # o corpo de baixo, deitado, nas quatro patas, e o tronco de pé na frente, como um centauro
    o = [corpo([(0.6, 1.22, 0.3, 0.27), (0.0, 1.28, 0.42, 0.36), (-0.8, 1.22, 0.36, 0.3), (-1.32, 1.06, 0.17, 0.15)],
               QB["carne"])]
    o += b_costelas((0, 1.28), 0.42, 0.38, (0.2, -0.2, -0.6, -0.95), r_=0.04)
    o += cadeia([(0, 1.2, 0.42), (0, 1.85, 0.68), (0, 2.42, 0.84)], [0.34, 0.37, 0.25], QB["carne2"], fl=0.9, n=12)
    for y in (1.6, 1.85, 2.1):  # a gaiola das costelas do tronco
        zc = 0.42 + (y - 1.2) * 0.4
        o += par(cadeia([(0.04, y, zc - 0.33), (0.36, y - 0.04, zc), (0.2, y - 0.1, zc + 0.3), (0.03, y - 0.12, zc + 0.36)],
                        [0.04, 0.04, 0.035, 0.03], QB["osso"], n=6))
    o += b_boca((0, 2.55, 0.94), (0, 0.45, 1), 0.2, 5, 0.42, 0.75)
    o += b_pustulas([(0.18, 2.42, 0.98), (-0.2, 2.38, 0.96), (0.26, 2.25, 0.9), (-0.25, 2.18, 0.92), (0.12, 2.62, 0.82),
                     (-0.1, 2.66, 0.8)], 0.045)
    # os braços: o antebraço é o osso afiado, erguido para descer
    o += par(cadeia([(0.32, 2.2, 0.72), (0.62, 1.8, 1.02)], [0.1, 0.085], QB["carne2"]) + [bola((0.62, 1.8, 1.02), 0.09, QB["osso2"])] +
             cadeia([(0.62, 1.8, 1.02), (0.58, 2.3, 1.58), (0.46, 2.78, 1.92), (0.32, 3.0, 2.08)], [0.08, 0.07, 0.04, 0.004],
                    QB["osso"], fl=2.8) + [cone((0.62, 1.8, 1.02), (0.7, 1.55, 0.55), 0.06, QB["osso"])])
    for q, j, p in (((0.34, 1.1, 0.38), (0.9, 1.55, 0.82), (1.2, 0.0, 1.22)),
                    ((0.34, 1.1, -0.82), (0.9, 1.5, -1.22), (1.15, 0.0, -1.66))):
        o += par(pata(q, j, p, 0.11, 0.055, QB["carne2"], QB["osso"], QB["osso"], ponta=0.4, junta=QB["osso2"],
                      espora=(0.05, 0.35, -0.2), cor_e=QB["osso"]))
    o += [cone((0, 1.62, z), (0, 1.95, z - 0.25), 0.06, QB["osso"]) for z in (-0.25, -0.65, -1.0)]
    return o


def b_cuspidor():
    o = [corpo([(0.75, 1.38, 0.5, 0.45), (0.0, 1.5, 0.72, 0.6), (-0.9, 1.5, 0.75, 0.62), (-1.5, 1.32, 0.4, 0.35)],
               QB["carne"]),
         corpo([(0.1, 1.95, 0.42, 0.38), (-0.6, 2.2, 0.62, 0.55), (-1.25, 2.0, 0.42, 0.38)], QB["bolsa"], emite=True)]
    o += b_costelas((0, 2.05), 0.68, 0.62, (0.0, -0.4, -0.8, -1.15), r_=0.05)
    # o pescoço-canhão: sobe para a frente e acaba numa boca de osso em anéis
    pts = [(0, 1.62, 0.58), (0, 2.3, 0.98), (0, 2.88, 1.22), (0, 3.28, 1.55)]
    o += cadeia(pts, [0.34, 0.28, 0.25, 0.27], QB["carne2"], n=12)
    o += [seg(lerp(pts[i], pts[i + 1], 0.2), lerp(pts[i], pts[i + 1], 0.32), 0.31 - 0.03 * i, 0.3 - 0.03 * i,
              QB["osso"], n=12) for i in range(3)]
    o += b_boca((0, 3.32, 1.6), (0, 0.6, 1), 0.26, 6, 0.4, 0.95, 0.0)
    o.append(bola((0, 3.33, 1.62), 0.17, QB["luz"], emite=True))
    for q, j, p in (((0.55, 1.2, 0.5), (1.3, 1.7, 0.95), (1.7, 0.0, 1.45)),
                    ((0.55, 1.2, -1.0), (1.3, 1.65, -1.45), (1.7, 0.0, -1.95))):
        o += par(pata(q, j, p, 0.16, 0.08, QB["carne2"], QB["osso"], QB["osso"], ponta=0.35, junta=QB["osso2"],
                      espora=(0.1, 0.4, -0.2), cor_e=QB["osso"]))
    o += b_pustulas([(0.6, 1.62, 0.25), (-0.62, 1.58, 0.0), (0.68, 1.55, -0.45), (-0.7, 1.5, -0.8)], 0.06)
    return o


def b_zumbidor():
    o = [corpo([(0.62, 0.0, 0.2, 0.2), (0.12, 0.02, 0.3, 0.28), (-0.6, 0.0, 0.22, 0.2), (-1.25, -0.06, 0.08, 0.08)],
               QB["carne"])]
    o += b_boca((0, 0.0, 0.66), (0, -0.2, 1), 0.17, 5, 0.3, 0.7)
    # as asas de couro: os dedos de osso e a membrana entre eles
    dedos = [(2.25, 0.95, 0.3), (2.45, 0.35, -0.35), (2.0, -0.15, -0.9), (1.05, -0.1, -0.95)]
    braco = (0.95, 0.62, 0.15)
    o += par(cadeia([(0.25, 0.15, 0.2), braco], [0.06, 0.05], QB["osso"]) +
             [seg(braco, d, 0.04, 0.004, QB["osso"], n=6) for d in dedos] +
             [chapa([(0.25, 0.12, 0.15), braco, dedos[0], dedos[1]], 0.02, MEMB_B),
              chapa([(0.22, 0.08, -0.15), braco, dedos[1], dedos[2]], 0.02, MEMB_B),
              chapa([(0.2, 0.05, -0.45), braco, dedos[2], dedos[3]], 0.02, MEMB_B)])
    o += par(cadeia([(0.15, -0.15, 0.4), (0.25, -0.7, 0.72)], [0.06, 0.05], QB["carne2"]) +
             cadeia([(0.25, -0.7, 0.72), (0.2, -1.05, 1.28), (0.12, -1.15, 1.72)], [0.05, 0.035, 0.004], QB["osso"],
                    fl=2.6))
    o += cadeia([(0, -0.06, -1.2), (0, -0.25, -1.8), (0, -0.55, -2.05)], [0.07, 0.05, 0.004], QB["carne2"],
                cores=[QB["carne2"], QB["osso"]])
    o += b_pustulas([(0.18, 0.2, 0.3), (-0.15, 0.22, 0.25), (0.1, 0.25, -0.2)], 0.04)
    return o


def b_couracado():
    o = [corpo([(1.8, 1.5, 0.9, 0.8), (0.6, 2.0, 1.42, 1.3), (-0.8, 1.92, 1.36, 1.22), (-2.2, 1.52, 0.92, 0.82),
                (-2.95, 1.2, 0.4, 0.4)], QB["carne"], n=16)]
    for i, (z0, z1) in enumerate(((1.4, 0.2), (0.4, -0.9), (-0.7, -2.0))):  # as placas de osso da corcova
        o.append(escudo([(z0, 2.05, 1.2 - 0.1 * i, 1.22 - 0.05 * i), ((z0 + z1) / 2, 2.1, 1.3 - 0.12 * i, 1.3 - 0.08 * i),
                         (z1, 2.0, 1.15 - 0.15 * i, 1.15 - 0.1 * i)], QB["osso2"] if i % 2 else QB["osso"], arco=70))
        o += [cone((0, 3.3 - 0.1 * i, (z0 + z1) / 2), (0, 3.85 - 0.15 * i, (z0 + z1) / 2 - 0.5), 0.14, QB["osso"])]
    # o crânio-aríete de osso, as órbitas fundas com o olho aceso, a queixada partida em duas e as presas
    o.append(corpo([(3.25, 1.2, 0.5, 0.45), (2.75, 1.5, 1.0, 0.9), (2.15, 1.7, 1.2, 1.05), (1.7, 1.75, 1.1, 1.0)],
                   QB["osso"], n=16))
    o += par([seg((0.25, 1.98, 3.02), (0.95, 2.1, 2.5), 0.09, 0.07, QB["goela"], fl=0.7, n=6)] +
             [bola((0.35 + 0.22 * k, 2.02 + 0.03 * k, 2.98 - 0.16 * k), 0.05 - 0.008 * k, QB["luz"], emite=True)
              for k in range(3)])
    o += par(cadeia([(0.55, 0.9, 2.2), (0.85, 0.7, 3.0), (0.42, 0.8, 3.65)], [0.2, 0.15, 0.004], QB["osso2"], fl=0.8) +
             serrote((0.8, 0.78, 2.7), (0.55, 0.8, 3.45), 4, 0.18, 0.04, (-1, 0.3, 0), QB["dente"]) +
             [cone((0.85, 1.05, 3.0), (1.3, 1.7, 3.9), 0.16, QB["osso"])])
    for q, j, p, rc in (((1.0, 1.4, 1.45), (1.55, 1.05, 1.85), (1.55, 0.0, 1.95), 0.32),
                        ((1.0, 1.4, -1.6), (1.5, 1.62, -2.1), (1.55, 0.0, -2.45), 0.28)):
        o += par(pata(q, j, p, rc, rc * 0.6, QB["carne2"], QB["osso"], QB["osso2"], ponta=0.2, junta=QB["osso2"]))
    o += b_pustulas([(1.35, 1.9, 0.6), (-1.4, 1.85, 0.3), (1.25, 1.6, -0.8), (-1.3, 1.55, -1.2), (1.3, 2.15, -0.2)],
                    0.09)
    return o


def b_matriz():
    o = [corpo([(3.0, 4.2, 1.5, 1.4), (1.0, 4.6, 2.6, 2.4), (-1.5, 4.4, 2.8, 2.6), (-4.0, 3.8, 1.8, 1.6),
                (-5.0, 3.4, 0.8, 0.8)], QB["carne"], n=18)]
    o += [bola((x, 2.15, z), 0.55, QB["bolsa"], emite=True) for x, z in ((0.9, 0.2), (-0.9, -0.6), (0.6, -1.8),
                                                                         (-0.7, -2.9), (0.2, -3.8))]
    o += b_costelas((0, 4.5), 2.75, 2.55, (2.0, 0.6, -0.8, -2.2, -3.5), r_=0.16, arco=115.0)
    o += [cone((math.sin(a) * 1.1, 5.4 + math.cos(a) * 0.5, 2.6), (math.sin(a) * 1.9, 6.6 + math.cos(a) * 0.6, 2.0),
               0.18, QB["osso"]) for a in (-1.0, -0.5, 0.0, 0.5, 1.0)]
    o += b_boca((0, 4.2, 3.45), (0, 0.0, 1), 0.85, 7, 1.4, 0.8, 0.2)
    o += b_pustulas([(1.4, 5.5, 2.1), (-1.5, 5.4, 2.0), (2.0, 4.9, 2.3), (-2.0, 4.8, 2.2), (1.2, 6.2, 1.2),
                     (-1.1, 6.3, 1.0)], 0.14)
    for z in (2.0, 0.0, -2.2):
        q, j, p = (1.6, 4.0, z), (3.6, 6.9, z * 1.25 + 0.2), (5.0, 0.0, z * 1.5 + 0.3)
        o += par(pata(q, j, p, 0.3, 0.16, QB["carne2"], QB["osso"], QB["osso"], fl=2.2, ponta=0.3, junta=QB["osso2"],
                      espora=(0.2, 0.9, -0.4), cor_e=QB["osso"]))
    return o


# ================================================================ C. A crosta

QC = {"rocha": "#76695d", "rocha2": "#5c5148", "escura": "#3a322d", "obsid": "#211e29", "obsid2": "#3d3854",
      "lava": "#ff7a1e", "lava2": "#ffb04a"}


def c_lava(secs, n=6):
    return corpo(secs, QC["lava"], n=n, emite=True)


def c_viseira(z, y, larg, alto=0.05):
    return [caixa((0.0, y, z), (larg, alto, 0.06), cor=QC["lava2"], emite=True)]


def c_cristais(base, alto, n, cor=None, abre=0.35):
    """O cacho de cristais de obsidiana para cima e para trás."""
    out = []
    for k in range(n):
        a = (k - (n - 1) / 2) * abre
        out.append(cone(base, (base[0] + math.sin(a) * alto * 0.6, base[1] + alto * (1.0 - 0.15 * abs(a)),
                               base[2] - alto * 0.45), alto * 0.16, cor or (QC["obsid"] if k % 2 else QC["obsid2"]), n=5))
    return out


def c_pata(q, j, p, rc, cor=None, ponta=0.45):
    """A coxa de rocha lascada, a junta acesa e a canela de cristal."""
    return [seg(q, j, rc, rc * 0.8, cor or QC["rocha2"], n=6, fase=0.3), bola(j, rc * 0.7, QC["lava"], emite=True),
            seg(j, lerp(j, p, 1.0 - ponta), rc * 0.85, rc * 0.6, QC["rocha"], n=6, fase=0.1),
            seg(lerp(j, p, 1.0 - ponta), p, rc * 0.55, 0.004, QC["obsid"], n=5)]


def c_rastejador():
    o = [c_lava([(0.5, 0.42, 0.2, 0.18), (0.0, 0.45, 0.35, 0.28), (-0.55, 0.4, 0.2, 0.16)])]
    for i, (z0, z1) in enumerate(((0.65, 0.25), (0.2, -0.22), (-0.27, -0.7))):  # três lascas com a brasa entre elas
        w = (0.4, 0.5, 0.36)[i]
        o.append(corpo([(z0, 0.45, w * 0.7, 0.24), ((z0 + z1) / 2, 0.5, w, 0.34), (z1, 0.45, w * 0.75, 0.25)],
                       QC["rocha"] if i % 2 == 0 else QC["rocha2"], n=6))
    o += c_cristais((0.0, 0.8, -0.05), 0.4, 3)
    for z in (0.35, 0.0, -0.35):
        o += par(c_pata((0.3, 0.38, z), (0.68, 0.6, z * 1.2 + 0.05), (0.95, 0.0, z * 1.35 + 0.1), 0.07))
    o += par([cone((0.1, 0.35, 0.65), (0.05, 0.25, 1.02), 0.06, QC["obsid"], n=4)])
    o += c_viseira(0.68, 0.5, 0.3)
    return o


def c_corredor():
    o = [c_lava([(0.75, 1.3, 0.18, 0.15), (0.0, 1.36, 0.3, 0.25), (-0.95, 1.3, 0.24, 0.2)])]
    # as lajes do dorso em degraus e as de lado, tortas
    for i, z in enumerate((0.55, 0.05, -0.45, -0.92)):
        o.append(bloco((0, 1.62 + 0.03 * i, z), (0.66 - 0.05 * i, 0.18, 0.5), QC["rocha"] if i % 2 == 0 else QC["rocha2"],
                       rx=-8.0 + 4 * i, rz=3.0 * (-1) ** i))
        o += par([bloco((0.34, 1.38, z), (0.14, 0.42, 0.46), QC["rocha2"], rz=-18.0, rx=4.0 * i)])
    o += c_cristais((0.0, 1.75, -0.2), 0.55, 4) + c_cristais((0.0, 1.72, -0.85), 0.4, 3)
    # a cabeça em cunha com a viseira acesa
    o.append(corpo([(0.72, 1.42, 0.24, 0.2), (1.2, 1.36, 0.16, 0.12), (1.5, 1.28, 0.03, 0.03)], QC["rocha"], n=4))
    o += c_viseira(1.08, 1.4, 0.3, 0.045)
    o += par([cone((0.1, 1.2, 1.15), (0.06, 1.05, 1.62), 0.07, QC["obsid"], n=4)])
    # as espadas de obsidiana que crescem do antebraço
    o += par([seg((0.3, 1.36, 0.55), (0.56, 1.1, 0.95), 0.1, 0.09, QC["rocha2"], n=6),
              bola((0.56, 1.1, 0.95), 0.08, QC["lava"], emite=True)] +
             cadeia([(0.56, 1.1, 0.95), (0.52, 1.42, 1.6), (0.42, 1.74, 2.2), (0.36, 1.85, 2.45)], [0.09, 0.07, 0.03, 0.004],
                    QC["obsid"], fl=3.2, n=4, cores=[QC["obsid2"], QC["obsid"], QC["obsid"]]))
    for q, j, p in (((0.34, 1.2, 0.36), (1.0, 1.88, 0.76), (1.45, 0.0, 1.26)),
                    ((0.34, 1.2, -0.5), (1.0, 1.82, -1.0), (1.42, 0.0, -1.62))):
        o += par(c_pata(q, j, p, 0.11))
    return o


def c_cuspidor():
    o = [c_lava([(0.85, 1.1, 0.3, 0.25), (0.0, 1.2, 0.6, 0.42), (-1.05, 1.1, 0.4, 0.3)])]
    for i, z in enumerate((0.75, 0.15, -0.5, -1.05)):
        o.append(bloco((0, 1.48 + 0.04 * i, z), (1.3 - 0.12 * abs(i - 1.5), 0.3, 0.6), QC["rocha"] if i % 2 else QC["rocha2"],
                       rx=-6.0 + 3 * i, rz=4.0 * (-1) ** i))
        o += par([bloco((0.66, 1.2, z), (0.2, 0.55, 0.55), QC["rocha2"], rz=-14.0)])
    # o canhão: a chaminé de lava nas costas, que aponta para a frente, com a cratera acesa
    pts = [(0, 1.6, -1.0), (0, 2.5, -0.45), (0, 3.05, 0.4)]
    o += cadeia(pts, [0.72, 0.52, 0.4], QC["rocha"], n=6, cores=[QC["rocha2"], QC["rocha"]])
    o += [seg((0, 3.05, 0.4), (0, 3.15, 0.75), 0.4, 0.55, QC["escura"], n=6), bola((0, 3.12, 0.66), 0.36, QC["lava"],
                                                                                    emite=True)]
    o += [cone((0.25, 3.0, 0.62), (0.3, 2.6, 0.78), 0.05, QC["lava2"], emite=True),
          cone((-0.2, 2.95, 0.6), (-0.25, 2.65, 0.72), 0.04, QC["lava2"], emite=True)]
    o += c_cristais((0.0, 2.2, -1.0), 0.7, 5, abre=0.45)
    o += c_viseira(1.08, 1.32, 0.5)
    for q, j, p in (((0.62, 1.0, 0.62), (1.4, 1.45, 1.05), (1.8, 0.0, 1.5)),
                    ((0.62, 1.0, -0.75), (1.4, 1.4, -1.25), (1.8, 0.0, -1.8))):
        o += par(c_pata(q, j, p, 0.2, ponta=0.3))
    return o


def c_zumbidor():
    o = [c_lava([(0.8, 0.0, 0.1, 0.08), (0.0, 0.02, 0.2, 0.16), (-1.0, 0.0, 0.12, 0.1)])]
    o.append(corpo([(1.1, 0.0, 0.04, 0.04), (0.55, 0.05, 0.24, 0.2), (0.05, 0.06, 0.26, 0.22)], QC["rocha"], n=4))
    o.append(corpo([(-0.02, 0.05, 0.25, 0.21), (-0.7, 0.03, 0.18, 0.15), (-1.7, -0.05, 0.03, 0.03)], QC["rocha2"], n=4))
    # as quatro asas de lâmina de cristal, de ver através
    o += par([chapa([(0.2, 0.12, 0.3), (2.0, 0.6, 0.55), (2.4, 0.62, 0.2), (0.25, 0.12, 0.05)], 0.03, VIDRO),
              chapa([(0.2, 0.08, -0.15), (1.8, 0.25, -0.55), (2.05, 0.22, -0.9), (0.2, 0.06, -0.4)], 0.03, VIDRO)])
    o += par(cadeia([(0.15, -0.12, 0.55), (0.3, -0.6, 0.95)], [0.07, 0.06], QC["rocha2"], n=6) +
             [bola((0.3, -0.6, 0.95), 0.06, QC["lava"], emite=True)] +
             cadeia([(0.3, -0.6, 0.95), (0.26, -0.3, 1.5), (0.18, -0.05, 1.85)], [0.07, 0.04, 0.004], QC["obsid"], fl=3.0,
                    n=4))
    o += c_cristais((0.0, 0.25, -0.3), 0.35, 3)
    o += c_viseira(0.75, 0.08, 0.22, 0.04)
    return o


def c_couracado():
    o = [c_lava([(2.3, 1.3, 0.7, 0.5), (0.4, 1.55, 1.1, 0.75), (-2.2, 1.35, 0.7, 0.5)], n=8)]
    # o aríete: a laje enorme da frente, deitada para trás, com as presas de cristal
    o.append(corpo([(3.35, 1.35, 0.25, 0.5), (2.75, 1.75, 1.45, 1.2), (2.0, 2.05, 1.55, 1.35), (1.4, 2.0, 1.3, 1.2)],
                   QC["rocha"], n=5, a0=-144.0, a1=216.0))
    o.append(bloco((0.55, 2.95, 2.0), (0.9, 0.45, 1.2), QC["rocha2"], rx=-30.0, rz=-14.0))
    o.append(bloco((-0.6, 2.85, 2.1), (0.8, 0.4, 1.0), QC["rocha2"], rx=-24.0, rz=18.0))
    for i, z in enumerate((1.3, 0.2, -0.9, -2.0)):  # as pedras da corcova, com a brasa entre elas
        o.append(corpo([(z + 0.5, 2.0 - 0.1 * i, 1.2 - 0.1 * i, 1.0 - 0.1 * i), (z, 2.3 - 0.12 * i, 1.4 - 0.12 * i,
                         1.15 - 0.12 * i), (z - 0.5, 2.0 - 0.15 * i, 1.15 - 0.15 * i, 0.95 - 0.12 * i)],
                       QC["rocha2"] if i % 2 else QC["rocha"], n=7))
    o += c_cristais((0.0, 3.3, 0.6), 1.0, 5, abre=0.4) + c_cristais((0.0, 3.0, -1.1), 0.8, 3)
    o += par([cone((0.9, 0.85, 2.7), (1.2, 1.25, 4.0), 0.22, QC["obsid"], n=5),
              cone((1.45, 2.4, 2.3), (2.0, 3.0, 1.8), 0.16, QC["obsid2"], n=5)])
    o += c_viseira(3.05, 1.5, 0.9, 0.08)
    for q, j, p, rc in (((1.0, 1.3, 1.5), (1.55, 1.2, 1.9), (1.6, 0.0, 1.95), 0.36),
                        ((1.0, 1.3, -1.5), (1.5, 1.75, -2.0), (1.6, 0.0, -2.45), 0.3)):
        o += par(c_pata(q, j, p, rc, ponta=0.22))
    return o


def c_matriz():
    o = [c_lava([(3.0, 4.5, 1.4, 0.8), (0.5, 4.7, 2.2, 1.0), (-2.5, 4.5, 2.0, 0.95), (-4.4, 4.1, 1.0, 0.6)], n=8),
         corpo([(0.8, 3.7, 0.9, 0.5), (-1.0, 3.45, 1.2, 0.7), (-2.8, 3.7, 0.8, 0.45)], QC["lava2"], n=8, emite=True)]
    # a montanha que anda: as lajes em degraus que sobem até a crista, as torres de cristal
    for i, z in enumerate((3.0, 1.6, 0.2, -1.2, -2.6, -3.9)):
        alto = 5.4 + 0.5 * math.sin(math.pi * (i + 0.5) / 6)
        larg = 4.2 - 0.3 * abs(i - 2.5)
        o.append(bloco((0, alto, z), (larg, 1.0, 1.4), QC["rocha"] if i % 2 else QC["rocha2"], rx=-10.0 + 4 * i,
                       rz=3.0 * (-1) ** i))
        o += par([bloco((larg / 2 - 0.1, alto - 0.9, z), (0.6, 1.6, 1.3), QC["rocha2"], rz=-20.0)])
        if 0 < i < 5:
            o += c_cristais((0.0, alto + 0.4, z), 1.8 - 0.15 * abs(i - 2.5), 3, abre=0.5)
    o.append(corpo([(3.4, 4.6, 1.3, 1.0), (4.4, 4.4, 0.9, 0.65), (5.0, 4.2, 0.1, 0.1)], QC["rocha"], n=4))
    o += c_viseira(4.3, 4.7, 1.2, 0.12)
    o += par([cone((0.6, 4.0, 4.3), (0.35, 3.4, 5.6), 0.22, QC["obsid"], n=4)])
    for z in (2.0, 0.0, -2.2):
        o += par(c_pata((1.7, 4.2, z), (3.8, 6.8, z * 1.25 + 0.2), (5.1, 0.0, z * 1.5 + 0.3), 0.42, ponta=0.35))
    return o


# ================================================================ as cores de ver através

MEMB_A = "#b0583e"
MEMB_B = "#d0786a"
VIDRO = "#9fd2dc"
rl.TRANSP.update({MEMB_A: 0.55, MEMB_B: 0.6, VIDRO: 0.4})


# ================================================================ a folha

ESPECIES = [("rastejador", "o pequeno, em bando: corta as patas"), ("corredor", "o soldado: lâminas e a boca"),
            ("cuspidor", "a artilharia: finca, mira, dispara"), ("zumbidor", "voa, mergulha, pousa e luta"),
            ("couracado", "o alfa: o aríete que derruba"), ("matriz", "a mãe: só na ameaça extrema")]
NOME_TELA = {"rastejador": "Rastejador", "corredor": "Corredor", "cuspidor": "Cuspidor", "zumbidor": "Zumbidor",
             "couracado": "Couraçado", "matriz": "Matriz"}
VOA = {"zumbidor": 3.3}  # a altura do voo na fila

FAMILIAS = [
    ("a", "A. A couraça", {
        "rastejador": a_rastejador, "corredor": a_corredor, "cuspidor": a_cuspidor, "zumbidor": a_zumbidor,
        "couracado": a_couracado, "matriz": a_matriz},
     "O escudo de cima é uma peça só e esconde a cara: debaixo da aba, a fileira de olhos em brasa e a boca de quatro "
     "garras, duas de lado e duas de baixo. Por baixo do escudo, a carne escura. Todo membro acaba em lâmina: o bicho "
     "anda na ponta delas. As placas sobem em degraus e soltam brasa pelas frestas. O cuspidor é um cano que sai de "
     "trás e aponta por cima do corpo. O couraçado é um escudo-aríete com presas.",
     "pele: a quitina (§255 A)"),
    ("b", "B. A carne aberta", {
        "rastejador": b_rastejador, "corredor": b_corredor, "cuspidor": b_cuspidor, "zumbidor": b_zumbidor,
        "couracado": b_couracado, "matriz": b_matriz},
     "Não há cabeça: a boca abre em pétalas de osso com dentes para dentro, no peito ou na ponta do pescoço. O corredor "
     "fica de pé como um centauro, e o antebraço é o próprio osso afiado. As costelas ficam por fora, e as pústulas "
     "acesas fazem as vezes de olhos. O cuspidor carrega a bolsa acesa nas costas e dispara pelo pescoço-canhão. O "
     "zumbidor tem asas de couro em dedos de osso. A matriz é um corpo inchado dentro de uma gaiola de ossos.",
     "pele: a carne e o osso (§255 B)"),
    ("c", "C. A crosta", {
        "rastejador": c_rastejador, "corredor": c_corredor, "cuspidor": c_cuspidor, "zumbidor": c_zumbidor,
        "couracado": c_couracado, "matriz": c_matriz},
     "Nada é redondo: são lajes lascadas, tortas, com o núcleo em brasa pelas frestas e pelas juntas. As armas são "
     "cristais de obsidiana que crescem do corpo: as espadas do corredor e os chifres do aríete. A cara é uma viseira "
     "em fenda. O cuspidor é um vulcão que anda: a chaminé nas costas aponta e cospe lava. O zumbidor voa em lâminas "
     "de cristal, e a matriz é uma montanha de lajes com torres de cristal e a ninhada acesa na barriga.",
     "pele: a crosta (§255 C)"),
]

ALTURA_FILA = 520
LARG = 2400
ESC_FILA = 50.0  # px por metro na fila (a mesma nas três)


def extensao(pecas, vista):
    pj = ps.VISTAS[vista]
    us = [pj(q)[0] for p in pecas for q in p.pts]
    vs = [pj(q)[1] for p in pecas for q in p.pts]
    return min(us), max(us), min(vs), max(vs)


def svg(pecas, vista, esc, nome, chao=True, ordem="centro", margem=0.35):
    s, (L, A) = ps.desenhar(pecas, vista, esc, margem=margem, chao=chao, tags=False, ordem=ordem)
    s = rl.transparente(s)
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(s)
    return nome, L, A


def medidas(pecas):
    xs = [q[0] for p in pecas for q in p.pts]
    ys = [q[1] for p in pecas for q in p.pts]
    zs = [q[2] for p in pecas for q in p.pts]
    return max(ys) - max(0.0, min(ys)), max(zs) - min(zs), max(xs) - min(xs)


def fila(chave, fns):
    """A fila de lado: a sonda à esquerda, de frente para eles; os seis vindo, do menor ao maior."""
    ps.NOS.clear()
    ps.MARCAS.clear()
    pecas = mover(r.sonda(r.COMECO, com_drone=True), (0.0, 0.0, 0.0), 0.0)
    z = 3.2
    for nome, _ in ESPECIES:
        b = fns[nome]()
        zs = [q[2] for p in b for q in p.pts]
        comp = max(zs) - min(zs)
        z += comp / 2 + 0.9
        y = VOA.get(nome, 0.0)
        pecas += mover(b, (0.0, y, z + (max(zs) + min(zs)) / 2), 180.0)
        z += comp / 2 + 0.9
    pecas.append(caixa((0.0, -0.06, (z - 6.0) / 2), (1.0, 0.1, z + 6.0), cor="#3b342e", vies=-9000.0, contorno=False))
    return svg(pecas, "direita", ESC_FILA, "fila_%s.svg" % chave, chao=False, ordem="max", margem=0.6)


def heroi(chave, nome, fn):
    b = fn()
    y = 1.2 if nome == "zumbidor" else 0.0
    b = mover(b, (0.0, y, 0.0), 0.0)
    vista = "h34v" if nome == "zumbidor" else "h34"  # o que voa, visto mais de cima, para as asas abrirem
    u0, u1, v0, v1 = extensao(b, vista)
    esc = min(360.0 / (u1 - u0 + 0.7), 330.0 / (v1 - min(v0, 0.0) + 0.7))
    return svg(b, vista, esc, "%s_%s.svg" % (chave, nome)) + (medidas(fn()),)


CSS = ("body{margin:0;background:#16191e;color:#e8e4da;font-family:-apple-system,Helvetica,Arial,sans-serif;"
       "width:%dpx}h1{font-size:32px;margin:24px 30px 4px}.sub{color:#a8acb3;font-size:16px;margin:0 30px 14px;"
       "max-width:2300px;line-height:1.45}.bloco{margin:8px 30px 26px;padding:16px 18px;background:#20242b;"
       "border-radius:10px}.bloco h2{font-size:28px;margin:0 0 6px;color:#f0a060}.bloco p{font-size:16px;"
       "line-height:1.45;color:#c9ccd2;margin:0 0 8px;max-width:2250px}.bloco .pele{color:#9ad8ea;font-size:14px}"
       ".fila{display:flex;justify-content:center;align-items:flex-end;height:%dpx;margin:6px 0 4px;"
       "border-bottom:1px solid #333840}.fila img{max-width:%dpx;max-height:%dpx}.reg{font-size:13px;color:#8f949c;"
       "text-align:right;margin-bottom:6px}.seis{display:flex;gap:10px;justify-content:space-between}"
       ".h{width:370px;display:flex;flex-direction:column;align-items:center}.h .q{height:340px;display:flex;"
       "align-items:flex-end;justify-content:center}.h b{font-size:19px;color:#f0a060;margin-top:6px}"
       ".h span{font-size:14px;color:#c9ccd2;text-align:center;line-height:1.35}.h i{font-size:12px;color:#8f949c;"
       "font-style:normal}") % (LARG, ALTURA_FILA, LARG - 100, ALTURA_FILA - 10)

SUB = ("O pedido: bichos que pareçam de outro planeta, mais agressivos, feitos para lutar e sobreviver; menos tipos "
       "e mais acabamento. As seis espécies ficam com a função delas no ninho. Nas três famílias: sem cabeça de "
       "inseto, antena nem pescoço; bocas que abrem para os lados; membros que acabam em arma; órgãos acesos à "
       "mostra. Tudo cabe no esqueleto do jogo (peças rígidas, patas e braços de dois segmentos, asas). Em cima, a "
       "fila de lado na escala do jogo, com a sonda RECON-02 de frente para eles (4,2 m); embaixo, cada um de três "
       "quartos. As peles da folha em alta (§255) valem para qualquer família.")


def bloco_familia(chave, titulo, fns, texto, pele):
    nome_f, L, A = fila(chave, fns)
    h = ['<div class="bloco"><h2>%s</h2><p>%s <span class="pele">%s</span></p>' % (titulo, texto, pele),
         '<div class="fila"><img src="%s"></div>' % nome_f,
         '<div class="reg">na mesma escala: a sonda RECON-02 tem 4,2 m de altura</div><div class="seis">']
    for nome, funcao in ESPECIES:
        arq, _, _, (alto, comp, larg) = heroi(chave, nome, fns[nome])
        h.append('<div class="h"><div class="q"><img src="%s"></div><b>%s</b><span>%s</span><i>%.1f m de alto · '
                 '%.1f m de comprimento</i></div>' % (arq, NOME_TELA[nome], funcao, alto, comp))
    h.append("</div></div>")
    return "".join(h), min(A, ALTURA_FILA) + 600


def foto(conteudo, nome, altura):
    caminho = os.path.join(SAIDA, nome + ".html")
    with open(caminho, "w") as f:
        f.write(conteudo)
    png = os.path.join(SAIDA, nome + ".png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=%d,%d" % (LARG, int(altura)),
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png, altura)


def html(blocos, titulo):
    return ('<html><head><meta charset="utf-8"><style>%s</style></head><body><h1>%s</h1><div class="sub">%s</div>%s'
            '</body></html>' % (CSS, titulo, SUB, "".join(blocos)))


def main():
    ps.VISTAS["h34"] = lambda p: rb._tres_quartos(p, 38.0, 12.0)
    ps.VISTAS["h34v"] = lambda p: rb._tres_quartos(p, 30.0, 34.0)
    os.makedirs(SAIDA, exist_ok=True)
    feitos = []
    for chave, titulo, fns, texto, pele in FAMILIAS:
        b, a = bloco_familia(chave, titulo, fns, texto, pele)
        feitos.append((chave, titulo, b, a))
        foto(html([b], "Os inimigos alienígenas: " + titulo), "folha_" + chave, 190 + a)
    foto(html([b for _, _, b, _ in feitos], "Os inimigos alienígenas: três famílias"), "folha",
         190 + sum(a for _, _, _, a in feitos))


if __name__ == "__main__":
    main()
