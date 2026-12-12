#!/usr/bin/env python3
"""A Arca, a nave-colônia (docs/HISTORIA.md; folha tools/rascunhos_arca.py, forma C, o escudo e o trem; relatório
§280), no kit (tools/kit_blender.py).

Um bloco de gelo na frente, contra a poeira da viagem; a ponte da vigia logo atrás, com a luz âmbar do corredor
sempre acesa; o trem de 16 vagões de sono em volta da espinha, com as janelas acesas (um nó `janelas_NN` por vagão: o
14 apaga depois do 3º planeta); três pares de radiadores; o tanque com a folha dourada, o motor e a doca onde o módulo
de pouso viaja preso.

Escala: 1 unidade = 10 m, a mesma do módulo da órbita (`Nave`, scripts/inicio/nave.gd). A Arca tem uns 2,1 km.
Frente para -Z. Os nós que o jogo usa:
- `escudo` (o pivô na face de trás: o jogo gasta o gelo encolhendo o Z);
- `corredor` (âmbar, `luz_fogo`);
- `janelas_01`..`janelas_16` (`vidro`; o 1 é o da frente);
- `chama` (o brilho do motor, `luz_azul`);
- `doca_ponto` (vazio: onde o módulo fica preso).

    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/arca_blender.py
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_blender import *  # noqa: E402,F403

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "arca")

VAGOES = 16
VAGAO = 7.2  # comprimento de um vagão
FOLGA = 1.6  # entre dois vagões
LARGURA = 10.0
RADIADOR_DEPOIS = (5, 11)  # o vão maior, dos radiadores, depois destes vagões
VAO = 6.0
Z0 = -84.0  # a frente do primeiro vagão


def _vagoes():
    """[(numero, z_centro)] e os z dos vãos dos radiadores."""
    out = []
    vaos = []
    z = Z0
    for k in range(1, VAGOES + 1):
        out.append((k, z + VAGAO * 0.5))
        z += VAGAO
        if k in RADIADOR_DEPOIS:
            vaos.append(z + VAO * 0.5)
            z += VAO
        else:
            z += FOLGA
    return out, vaos, z


def _escudo(no):
    """O bloco de gelo: uma lente grossa e lascada, de facetas (não liso), com a placa de trás."""
    rnd = random.Random(14)
    perfil = [(-104.0, 18.6), (-105.6, 19.4), (-107.8, 18.2), (-110.2, 14.6), (-112.2, 9.0), (-113.4, 3.6),
              (-113.8, 0.6)]
    n = 14
    aneis = []
    for i, (z, r) in enumerate(perfil):
        anel = []
        for k in range(n):
            a = math.tau * (k + 0.5 * (i % 2)) / n
            rr = r * (1.0 + rnd.uniform(-0.05, 0.04))
            anel.append((math.cos(a) * rr, math.sin(a) * rr, z + rnd.uniform(-0.25, 0.25)))
        aneis.append(anel)
    loft_rings(no, aneis, "cristal", smooth=False)
    cyl(no, (0, 0, -103.3), (0, 0, -104.1), 18.9, "grafite", n=28, smooth=False)


def _armacao(no):
    """As vigas da espinha até a placa do escudo."""
    for k in range(6):
        a = math.tau * k / 6 + 0.3
        strut(no, (math.cos(a) * 2.4, math.sin(a) * 2.4, -95.0), (math.cos(a) * 13.0, math.sin(a) * 13.0, -103.3),
              0.7, 0.7, "metal", bevel=0.12)


def _espinha(no, z_fim):
    cyl(no, (0, 0, -103.3), (0, 0, z_fim), 2.0, "grafite", n=12, smooth=False)
    z = -100.0
    while z < z_fim - 1.0:
        cyl(no, (0, 0, z), (0, 0, z + 0.9), 2.6, "metal", n=12, smooth=False)
        z += 9.0


def _ponte(no):
    """A ponte da vigia, entre o escudo e o trem: onde ela vive."""
    cyl(no, (0, 0, -97.0), (0, 0, -86.0), 5.6, "casco", n=20, bevel=0.35, smooth=True)
    cyl(no, (0, 0, -98.4), (0, 0, -97.0), 3.4, "grafite", r1=5.6, n=20, smooth=True)
    cyl(no, (0, 0, -86.0), (0, 0, -85.2), 5.0, "laranja", n=20, smooth=True)
    prato_parabolico(no, (0.0, 7.6, -90.0), (0.0, 0.6, 1.0), 2.4, 0.8, "casco", "grafite")
    strut(no, (0.0, 5.4, -90.0), (0.0, 7.4, -90.0), 0.5, 0.5, "grafite", bevel=0.1)


def _corredor(no, vagoes):
    """A luz âmbar do corredor da vigia: a fileira de janelas da ponte e as luzes nos vãos do trem, até o fim."""
    for k in range(10):
        a = math.tau * k / 10
        c = (math.cos(a) * 5.62, math.sin(a) * 5.62, -91.5)
        box(no, c, (1.0, 1.0, 2.2), "luz_fogo", bevel=0.15, rot=(0.0, 0.0, a))
    for (_, zc) in vagoes[:-1]:
        z = zc + VAGAO * 0.5 + 0.8
        for s in (-1.0, 1.0):
            box(no, (s * 2.05, 0.0, z), (0.3, 0.6, 0.6), "luz_fogo", bevel=0.08)


def _vagao(no, zc):
    box(no, (0.0, 0.0, zc), (LARGURA, LARGURA, VAGAO), "casco", bevel=1.7, inset=0.45, inset_area=20.0,
        inset_depth=0.12)
    box(no, (0.0, 0.0, zc - VAGAO * 0.5 + 0.35), (LARGURA - 0.6, LARGURA - 0.6, 0.7), "grafite", bevel=1.4)


def _janelas(no, zc):
    """Três janelas em cada face do vagão: as pessoas dormindo lá dentro."""
    h = LARGURA * 0.5 + 0.06
    for dz in (-2.1, 0.0, 2.1):
        z = zc + dz
        box(no, (h, 0.0, z), (0.24, 1.1, 1.5), "vidro", bevel=0.08)
        box(no, (-h, 0.0, z), (0.24, 1.1, 1.5), "vidro", bevel=0.08)
        box(no, (0.0, h, z), (1.1, 0.24, 1.5), "vidro", bevel=0.08)
        box(no, (0.0, -h, z), (1.1, 0.24, 1.5), "vidro", bevel=0.08)


def _radiador(no, z, comprido=26.0):
    """Um par de radiadores, para cima e para baixo, inclinados para trás."""
    incl = R(16.0)
    for s in (1.0, -1.0):
        strut(no, (0.0, s * 2.0, z), (0.0, s * 7.0, z), 1.0, 1.4, "grafite", bevel=0.15)
        base = 7.0
        cy = s * (base + comprido * 0.5 * math.cos(incl))
        cz = z + comprido * 0.5 * math.sin(incl)
        rot = (s * incl, 0.0, 0.0)
        box(no, (0.0, cy, cz), (0.32, comprido, 8.0), "escuro", bevel=0.1, rot=rot)
        for dz in (-3.4, -1.1, 1.1, 3.4):
            # as nervuras, ao longo do painel
            ca, sa = math.cos(incl), math.sin(incl)
            p0 = (0.0, s * base, z + dz)
            p1 = (0.0, s * (base + comprido * ca), z + dz + comprido * sa)
            strut(no, (0.22, p0[1], p0[2]), (0.22, p1[1], p1[2]), 0.18, 0.18, "metal", bevel=0.04)
            strut(no, (-0.22, p0[1], p0[2]), (-0.22, p1[1], p1[2]), 0.18, 0.18, "metal", bevel=0.04)


def _motor(no, z0):
    cyl(no, (0, 0, z0), (0, 0, z0 + 18.0), 7.0, "casco", n=24, bevel=0.3, smooth=True)
    cyl(no, (0, 0, z0 + 4.0), (0, 0, z0 + 14.0), 7.18, "ouro", n=24, smooth=True)
    cyl(no, (0, 0, z0 + 18.0), (0, 0, z0 + 22.0), 7.0, "grafite", r1=4.0, n=24, smooth=True)
    cyl(no, (0, 0, z0 + 22.0), (0, 0, z0 + 33.0), 3.0, "metal", r1=8.0, n=28, smooth=True)
    cyl(no, (0, 0, z0 + 33.0), (0, 0, z0 + 33.6), 8.3, "escuro", n=28, smooth=True)
    # os foguetinhos de manobra, em quatro cantos
    for k in range(4):
        a = math.tau * k / 4 + math.pi * 0.25
        c = (math.cos(a) * 7.2, math.sin(a) * 7.2, z0 + 2.0)
        box(no, c, (1.4, 1.4, 1.8), "grafite", bevel=0.2)


def _chama(no, z0):
    cyl(no, (0, 0, z0 + 32.4), (0, 0, z0 + 32.9), 7.4, "luz_azul", n=28, smooth=True)


def _doca(no, z0):
    """A doca do módulo de pouso, no flanco do tanque: dois braços laranja e a plataforma."""
    for dz in (3.0, 9.0):
        strut(no, (6.6, 0.0, z0 + dz), (10.2, 0.0, z0 + dz), 0.8, 0.8, "laranja", bevel=0.15)
        box(no, (10.4, 0.0, z0 + dz), (0.6, 2.4, 0.9), "grafite", bevel=0.1)
    box(no, (7.4, 0.0, z0 + 6.0), (1.6, 3.2, 8.0), "grafite", bevel=0.3)


def construir():
    vagoes, vaos, z_trem = _vagoes()
    z_motor = z_trem + 2.0
    raiz = NoBuilder("Arca", (0.0, 0.0, 0.0), vazio=True)
    espinha = NoBuilder("espinha", (0.0, 0.0, 0.0), pai=raiz)
    _espinha(espinha, z_motor + 1.0)
    _armacao(espinha)
    for z in vaos:
        _radiador(espinha, z)
    _radiador(espinha, z_motor + 9.0, comprido=20.0)
    escudo = NoBuilder("escudo", (0.0, 0.0, -103.3), pai=raiz)
    _escudo(escudo)
    ponte = NoBuilder("ponte", (0.0, 0.0, -91.0), pai=raiz)
    _ponte(ponte)
    corredor = NoBuilder("corredor", (0.0, 0.0, -91.0), pai=raiz)
    _corredor(corredor, vagoes)
    nos = [raiz, espinha, escudo, ponte, corredor]
    for k, zc in vagoes:
        v = NoBuilder("vagao_%02d" % k, (0.0, 0.0, zc), pai=raiz)
        _vagao(v, zc)
        j = NoBuilder("janelas_%02d" % k, (0.0, 0.0, zc), pai=v)
        _janelas(j, zc)
        nos += [v, j]
    motor = NoBuilder("motor", (0.0, 0.0, z_motor), pai=raiz)
    _motor(motor, z_motor)
    _doca(motor, z_motor)
    chama = NoBuilder("chama", (0.0, 0.0, z_motor + 32.6), pai=raiz)
    _chama(chama, z_motor)
    doca = NoBuilder("doca_ponto", (12.2, 0.0, z_motor + 6.0), pai=raiz, vazio=True)
    nos += [motor, chama, doca]
    print("ARCA: de %.0f a %.0f (%.1f km); o trem acaba em %.0f; os vãos dos radiadores em %s" % (
        -113.8, z_motor + 33.6, (z_motor + 33.6 + 113.8) / 100.0, z_trem, [round(z, 1) for z in vaos]))
    return nos


exportar_modelo("arca", construir, SAIDA)
