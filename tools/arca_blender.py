#!/usr/bin/env python3
"""A Arca, a nave-colônia (docs/HISTORIA.md; folha tools/rascunhos_arca.py, forma C, o escudo e o trem; relatório
§280; o acabamento, §286), no kit (tools/kit_blender.py).

Um bloco de gelo na frente, contra a poeira da viagem, preso por grampos numa placa; a ponte da vigia logo atrás, com
a luz âmbar do corredor sempre acesa, antenas e foguetinhos; o trem de 16 vagões de sono em volta da espinha (o
casco octogonal, o friso nas pontas, a faixa de janelas em cada face, os canos e as caixas nas quinas), ligados por
túneis; três pares de radiadores em painéis; o tanque com a folha dourada e as cintas, a estrutura de empuxo com as
bobinas, o bocal aberto (o brilho do cruzeiro mora dentro dele) e a doca onde o módulo de pouso viaja preso.

Escala: 1 unidade = 10 m, a mesma do módulo da órbita (`Nave`, scripts/inicio/nave.gd). A Arca tem uns 2,1 km.
Frente para -Z. Os nós que o jogo usa:
- `escudo` (o pivô na face de trás: o jogo gasta o gelo encolhendo o Z);
- `corredor` (âmbar, `luz_fogo`);
- `vagao_01`..`vagao_16`, cada um com `janelas_NN` (`vidro`, acesas) e `janelas_NN_fraca` (as de luz baixa), filho
  da outra: o 14 apaga depois do 3º planeta;
- `chama` (o brilho do motor em cruzeiro: o cone de dentro do bocal e o disco da garganta, `luz_azul`);
- `nav_vermelha`, `nav_verde` e `estrobos` (as luzes de navegação);
- `doca_ponto` (vazio: onde o módulo fica preso).

    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/arca_blender.py
"""
import math
import os
import random
import sys

import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_blender import *  # noqa: E402,F403
from kit_blender import _prep  # noqa: E402

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "arca")

VAGOES = 16
VAGAO = 7.2  # comprimento de um vagão
FOLGA = 1.6  # entre dois vagões
LARGURA = 10.0
QUINA = 1.7  # o corte das quinas do casco octogonal
PONTA = 0.6  # o chanfro das pontas
RADIADOR_DEPOIS = (5, 11)  # o vão maior, dos radiadores, depois destes vagões
VAO = 6.0
Z0 = -84.0  # a frente do primeiro vagão
TUNEL = 2.1
ESPINHA = 1.5


def _vagoes():
    """[(numero, z_centro)], os z dos vãos dos radiadores e as folgas [(z_a, z_b)]."""
    out = []
    vaos = []
    folgas = []
    z = Z0
    for k in range(1, VAGOES + 1):
        out.append((k, z + VAGAO * 0.5))
        z += VAGAO
        if k in RADIADOR_DEPOIS:
            vaos.append((z, z + VAO))
            z += VAO
        elif k < VAGOES:
            folgas.append((z, z + FOLGA))
            z += FOLGA
        else:
            z += FOLGA
    return out, vaos, folgas, z


# ------------------------------------------------------------------------------------------------ as formas

def _octogono(meia, corte, z, escala=1.0):
    m = meia * escala
    c = (meia - corte) * escala
    return [(m, -c, z), (m, c, z), (c, m, z), (-c, m, z), (-m, c, z), (-m, -c, z), (-c, -m, z), (c, -m, z)]


def tubo(no, perfil, esp, mat, n=32, smooth=True, x=0.0, y=0.0):
    """Uma casca oca em volta do eixo Z: o `perfil` [(z, r)] por fora e a mesma linha `esp` para dentro (o bocal, os
    aros): fechada, sem tampa nas bocas."""
    t = bmesh.new()
    angs = [math.tau * k / n for k in range(n)]
    linha = [(z, r) for z, r in perfil] + [(z, max(r - esp, 0.05)) for z, r in reversed(perfil)]
    aneis = [[t.verts.new(Vector((x + math.cos(a) * r, y + math.sin(a) * r, z))) for a in angs] for z, r in linha]
    for i in range(len(aneis)):
        ra = aneis[i]
        rb = aneis[(i + 1) % len(aneis)]
        for k in range(n):
            k2 = (k + 1) % n
            t.faces.new([ra[k], ra[k2], rb[k2], rb[k]])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    _prep(t, mat, smooth=smooth)
    if smooth:
        t.normal_update()
        for f in t.faces:
            if abs(f.normal.z) > 0.92:
                f.smooth = False
    no.anexar(t)


def aro(no, z, r_fora, r_dentro, largura, mat, n=32):
    tubo(no, [(z - largura * 0.5, r_fora), (z + largura * 0.5, r_fora)], r_fora - r_dentro, mat, n=n)


def bocal_rcs(no, c, direcao, mat="grafite"):
    """Um foguetinho de manobra: o bocal curto apontando para `direcao`."""
    d = Vector(direcao).normalized()
    a = Vector(c)
    cyl(no, a, a + d * 0.45, 0.12, mat, r1=0.24, n=10, smooth=True)


# ------------------------------------------------------------------------------------------------ o escudo

def _escudo(no):
    """O bloco de gelo: uma lente grossa e lascada, de facetas, com a placa de trás e os grampos em volta."""
    rnd = random.Random(14)
    perfil = [(-104.0, 18.6), (-105.0, 19.3), (-106.2, 19.1), (-107.8, 18.0), (-109.6, 15.4), (-111.4, 11.6),
              (-112.8, 7.0), (-113.6, 3.2), (-113.9, 0.6)]
    n = 22
    aneis = []
    for i, (z, r) in enumerate(perfil):
        anel = []
        for k in range(n):
            a = math.tau * (k + 0.5 * (i % 2)) / n
            rr = r * (1.0 + rnd.uniform(-0.045, 0.035))
            anel.append((math.cos(a) * rr, math.sin(a) * rr, z + rnd.uniform(-0.3, 0.3)))
        aneis.append(anel)
    loft_rings(no, aneis, "cristal", smooth=False)
    # lascas soltas presas na frente: o gelo não é uma bola lisa
    for k in range(9):
        a = rnd.uniform(0.0, math.tau)
        r = rnd.uniform(4.0, 15.0)
        z = -113.6 + (r / 19.0) ** 2 * 7.0
        box(no, (math.cos(a) * r, math.sin(a) * r, z), (rnd.uniform(1.0, 2.4), rnd.uniform(0.8, 1.8), 1.2), "cristal",
            bevel=0.0, rot=(rnd.uniform(-0.5, 0.5), rnd.uniform(-0.5, 0.5), rnd.uniform(0.0, 3.0)))
    # a placa de trás, com o friso e os grampos
    cyl(no, (0, 0, -103.2), (0, 0, -104.1), 18.9, "grafite", n=44, smooth=False)
    aro(no, -103.4, 19.35, 18.4, 0.5, "metal", n=44)
    for k in range(12):
        a = math.tau * k / 12 + 0.13
        ca, sa = math.cos(a), math.sin(a)
        box(no, (ca * 19.15, sa * 19.15, -104.2), (1.1, 1.8, 2.6), "grafite", bevel=0.18, rot=(0.0, 0.0, a))
        box(no, (ca * 19.45, sa * 19.45, -104.9), (0.5, 1.2, 1.4), "laranja", bevel=0.1, rot=(0.0, 0.0, a))
    # os painéis de trás da placa: caixas de serviço e o anel de vigas
    for k in range(6):
        a = math.tau * k / 6
        box(no, (math.cos(a) * 9.5, math.sin(a) * 9.5, -102.7), (3.2, 2.0, 1.0), "escuro", bevel=0.2,
            rot=(0.0, 0.0, a))


def _armacao(no):
    """As vigas da espinha até a placa do escudo, com o anel de vigas no meio."""
    for k in range(6):
        a = math.tau * k / 6 + 0.3
        strut(no, (math.cos(a) * 2.2, math.sin(a) * 2.2, -97.5), (math.cos(a) * 13.5, math.sin(a) * 13.5, -103.2),
              0.6, 0.6, "metal", bevel=0.1)
    pts = []
    for k in range(12):
        a = math.tau * k / 12
        pts.append((math.cos(a) * 7.6, math.sin(a) * 7.6, -100.6))
    for k in range(12):
        strut(no, pts[k], pts[(k + 1) % 12], 0.4, 0.4, "grafite", bevel=0.06)
    torre_trelica(no, (0, 0, -103.2), (0, 0, -98.0), 2.0, 2, 0.16, "metal", "grafite")


# ------------------------------------------------------------------------------------------------ a espinha e os vãos

def _espinha(no, z_fim):
    cyl(no, (0, 0, -103.2), (0, 0, z_fim), ESPINHA, "grafite", n=12, smooth=False)


def _tunel(no, za, zb, rnd):
    """A folga entre dois vagões: o túnel, os anéis de vedação e os canos que passam."""
    cyl(no, (0, 0, za - 0.3), (0, 0, zb + 0.3), TUNEL, "grafite", n=20, smooth=True)
    zm = (za + zb) * 0.5
    aro(no, zm, TUNEL + 0.35, TUNEL - 0.1, 0.3, "metal", n=24)
    for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        cyl(no, (sx * 2.7, sy * 2.7, za - 0.4), (sx * 2.7, sy * 2.7, zb + 0.4), 0.24, "metal", n=8, smooth=True)
    if rnd.random() < 0.5:
        cyl(no, (3.4, 0.0, za - 0.3), (3.4, 0.0, zb + 0.3), 0.16, "laranja", n=8, smooth=True)


def _vao_radiador(no, za, zb):
    """O vão dos radiadores: o túnel corre por dentro de uma treliça."""
    cyl(no, (0, 0, za - 0.3), (0, 0, zb + 0.3), TUNEL, "grafite", n=20, smooth=True)
    for dz in (0.25, 0.5, 0.75):
        aro(no, za + (zb - za) * dz, TUNEL + 0.3, TUNEL - 0.1, 0.25, "metal", n=24)
    torre_trelica(no, (0, 0, za - 0.2), (0, 0, zb + 0.2), 3.0, 3, 0.17, "metal", "grafite")


def _radiador(no, z, comprido=26.0):
    """Um par de radiadores, para cima e para baixo, inclinados para trás: a junta que gira, o braço, a coletora e
    os painéis em quatro trechos com as nervuras."""
    incl = R(16.0)
    ca, sa = math.cos(incl), math.sin(incl)
    for s in (1.0, -1.0):
        strut(no, (0.0, s * 2.0, z), (0.0, s * 7.0, z), 1.0, 1.4, "grafite", bevel=0.15)
        cyl(no, (-1.2, s * 6.8, z), (1.2, s * 6.8, z), 0.9, "grafite", n=16, smooth=True)
        base = 7.0
        trechos = 4
        vao = 0.5
        L = (comprido - vao * (trechos - 1)) / trechos
        for i in range(trechos):
            d0 = i * (L + vao)
            d1 = d0 + L
            p0 = (s * (base + d0 * ca), z + d0 * sa)
            p1 = (s * (base + d1 * ca), z + d1 * sa)
            cy = (p0[0] + p1[0]) * 0.5
            cz = (p0[1] + p1[1]) * 0.5
            box(no, (0.0, cy, cz), (0.28, L, 8.0), "escuro", bevel=0.08, rot=(s * incl, 0.0, 0.0))
            # a moldura de cada trecho
            for dz in (-4.0, 4.0):
                strut(no, (0.0, p0[0], p0[1] + dz), (0.0, p1[0], p1[1] + dz), 0.36, 0.36, "metal", bevel=0.05)
        p_fim = (s * (base + comprido * ca), z + comprido * sa)
        for dz in (-2.0, 0.0, 2.0):
            strut(no, (0.2, s * base, z + dz), (0.2, p_fim[0], p_fim[1] + dz), 0.14, 0.14, "metal", bevel=0.03)
            strut(no, (-0.2, s * base, z + dz), (-0.2, p_fim[0], p_fim[1] + dz), 0.14, 0.14, "metal", bevel=0.03)
        # a coletora: o cano grosso na raiz do painel
        cyl(no, (0.0, s * base, z - 4.2), (0.0, s * base, z + 4.2), 0.42, "laranja", n=12, smooth=True)
    return (0.0, base + comprido * ca, z + comprido * sa)


# ------------------------------------------------------------------------------------------------ a ponte

def _ponte(no):
    """A ponte da vigia, entre o escudo e o trem: onde ela vive."""
    cyl(no, (0, 0, -97.0), (0, 0, -86.0), 5.6, "casco", n=32, bevel=0.35, smooth=True)
    cyl(no, (0, 0, -98.4), (0, 0, -97.0), 3.4, "grafite", r1=5.6, n=32, smooth=True)
    cyl(no, (0, 0, -86.0), (0, 0, -85.2), 5.0, "laranja", n=32, smooth=True)
    for z in (-96.2, -93.4, -88.6, -86.8):
        aro(no, z, 5.78, 5.4, 0.35, "metal", n=36)
    # a segunda fileira de janelas, menores (os quartos da vigia)
    for k in range(16):
        a = math.tau * k / 16 + 0.1
        box(no, (math.cos(a) * 5.62, math.sin(a) * 5.62, -89.6), (0.5, 0.5, 0.9), "vidro", bevel=0.0, rot=(0.0, 0.0, a))
    # a antena grande, o mastro com as pequenas e o chicote
    prato_parabolico(no, (0.0, 7.6, -90.0), (0.0, 0.6, 1.0), 2.4, 0.8, "casco", "grafite")
    strut(no, (0.0, 5.4, -90.0), (0.0, 7.4, -90.0), 0.5, 0.5, "grafite", bevel=0.1)
    strut(no, (2.2, 5.2, -94.6), (3.4, 9.6, -94.6), 0.3, 0.3, "metal", bevel=0.05)
    prato_parabolico(no, (3.5, 9.9, -94.6), (0.3, 1.0, -0.4), 0.9, 0.3, "casco", "grafite")
    prato_parabolico(no, (2.8, 8.0, -94.6), (1.0, 0.2, 0.3), 0.7, 0.25, "casco", "grafite")
    cyl(no, (-2.0, 5.3, -95.6), (-2.6, 12.5, -95.6), 0.07, "metal", n=6, smooth=False)
    # os sensores de baixo
    for k, dz in enumerate((-95.0, -92.4, -89.8)):
        box(no, (0.0, -6.0, dz), (2.2, 1.0, 1.6), "escuro", bevel=0.2)
        box(no, (0.0, -6.55, dz), (1.2, 0.2, 0.9), "vidro", bevel=0.0)
    # os foguetinhos de manobra, em quatro quinas
    for k in range(4):
        a = math.tau * k / 4 + math.pi * 0.25
        ca, sa = math.cos(a), math.sin(a)
        c = (ca * 5.9, sa * 5.9, -96.0)
        box(no, c, (1.0, 1.0, 1.4), "grafite", bevel=0.15, rot=(0.0, 0.0, a))
        bocal_rcs(no, (ca * 6.4, sa * 6.4, -96.0), (ca, sa, 0.0))
        bocal_rcs(no, (ca * 5.9, sa * 5.9, -96.7), (0.0, 0.0, -1.0))
        bocal_rcs(no, (ca * 5.9 - sa * 0.5, sa * 5.9 + ca * 0.5, -96.0), (-sa, ca, 0.0))
    # a porta lateral (a escotilha de acoplar)
    cyl(no, (-5.5, 0.0, -92.0), (-6.4, 0.0, -92.0), 1.5, "grafite", n=20, smooth=True)
    cyl(no, (-6.4, 0.0, -92.0), (-6.6, 0.0, -92.0), 1.2, "laranja", n=20, smooth=True)


def _corredor(no, vagoes):
    """A luz âmbar do corredor da vigia: a fileira de janelas da ponte e as luzes nos túneis do trem, até o fim."""
    for k in range(12):
        a = math.tau * k / 12
        c = (math.cos(a) * 5.62, math.sin(a) * 5.62, -91.8)
        box(no, c, (0.9, 0.9, 1.9), "luz_fogo", bevel=0.12, rot=(0.0, 0.0, a))
    for (_, zc) in vagoes[:-1]:
        z = zc + VAGAO * 0.5 + 0.8
        for s in (-1.0, 1.0):
            box(no, (s * (TUNEL + 0.02), 0.0, z), (0.18, 0.5, 0.5), "luz_fogo", bevel=0.05)


# ------------------------------------------------------------------------------------------------ os vagões

def _vagao(no, zc, k, rnd):
    """O casco octogonal com as pontas chanfradas, o friso das pontas, os canos e as caixas nas quinas, as faixas
    das janelas e a marca laranja."""
    m = LARGURA * 0.5
    h = VAGAO * 0.5
    aneis = [_octogono(m, QUINA, zc - h, 0.86), _octogono(m, QUINA, zc - h + PONTA),
             _octogono(m, QUINA, zc + h - PONTA), _octogono(m, QUINA, zc + h, 0.86)]
    loft_rings(no, aneis, "casco", smooth=False, bevel=0.08)
    # o friso das pontas (a estrutura que segura o casco)
    for zf in (zc - h + PONTA, zc + h - PONTA):
        aneis_f = [_octogono(m, QUINA, zf - 0.18, 1.025), _octogono(m, QUINA, zf + 0.18, 1.025)]
        loft_rings(no, aneis_f, "grafite", smooth=False)
    # as faixas escuras onde ficam as janelas, nas quatro faces
    for eixo, s in (("x", 1), ("x", -1), ("y", 1), ("y", -1)):
        if eixo == "x":
            box(no, (s * (m - 0.06), 0.0, zc), (0.3, 3.5, VAGAO - 2.0 * PONTA - 0.5), "escuro", bevel=0.08)
            box(no, (s * (m + 0.02), 2.65, zc - h + PONTA + 0.9), (0.1, 1.6, 0.36), "laranja", bevel=0.0)
        else:
            box(no, (0.0, s * (m - 0.06), zc), (3.5, 0.3, VAGAO - 2.0 * PONTA - 0.5), "escuro", bevel=0.08)
            box(no, (-2.65, s * (m + 0.02), zc - h + PONTA + 0.9), (1.6, 0.1, 0.36), "laranja", bevel=0.0)
    # as quinas: dois canos corridos e umas caixas de equipamento
    meio = m - QUINA * 0.5
    for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1)):
        nx, ny = sx * 0.7071, sy * 0.7071
        tx, ty = -ny, nx
        cx, cy = sx * meio + nx * 0.12, sy * meio + ny * 0.12
        for o in (-0.5, 0.5):
            cyl(no, (cx + tx * o + nx * 0.14, cy + ty * o + ny * 0.14, zc - h + PONTA - 0.2),
                (cx + tx * o + nx * 0.14, cy + ty * o + ny * 0.14, zc + h - PONTA + 0.2), 0.14, "metal", n=8,
                smooth=True)
        for _ in range(rnd.randint(1, 2)):
            dz = rnd.uniform(-2.0, 2.0)
            box(no, (cx + nx * 0.4, cy + ny * 0.4, zc + dz), (0.9, 0.55, rnd.uniform(0.8, 1.6)),
                rnd.choice(["grafite", "escuro", "casco"]), bevel=0.1, rot=(0.0, 0.0, math.atan2(ny, nx)))
    # uma antena pequena em cima de alguns vagões
    if k in (3, 8, 12):
        strut(no, (1.8, m, zc + 1.5), (1.8, m + 1.4, zc + 1.5), 0.2, 0.2, "metal", bevel=0.03)
        prato_parabolico(no, (1.8, m + 1.6, zc + 1.5), (0.2, 1.0, 0.5), 0.8, 0.28, "casco", "grafite")


def _janelas(acesas, fracas, zc, rnd):
    """Duas fileiras de seis janelas em cada face: as pessoas dormindo lá dentro. Umas com a luz baixa."""
    m = LARGURA * 0.5 + 0.12
    for dz in (-2.5, -1.5, -0.5, 0.5, 1.5, 2.5):
        z = zc + dz
        for o in (-0.95, 0.95):
            for eixo, s in (("x", 1), ("x", -1), ("y", 1), ("y", -1)):
                no = fracas if rnd.random() < 0.3 else acesas
                if eixo == "x":
                    box(no, (s * m, o, z), (0.16, 0.4, 0.5), "vidro", bevel=0.0)
                else:
                    box(no, (o, s * m, z), (0.4, 0.16, 0.5), "vidro", bevel=0.0)


# ------------------------------------------------------------------------------------------------ o motor

def _motor(no, z0):
    """O tanque com a folha dourada e as cintas, a estrutura de empuxo, as bobinas e o bocal aberto."""
    cyl(no, (0, 0, z0 - 0.4), (0, 0, z0 + 0.6), 7.3, "grafite", n=40, smooth=True)
    cyl(no, (0, 0, z0), (0, 0, z0 + 18.0), 7.0, "casco", n=40, bevel=0.3, smooth=True)
    cyl(no, (0, 0, z0 + 3.0), (0, 0, z0 + 15.0), 7.18, "ouro", n=40, smooth=True)
    for dz in (3.2, 6.2, 9.2, 12.2, 14.8):
        aro(no, z0 + dz, 7.34, 7.0, 0.32, "metal", n=40)
    for k in range(12):
        a = math.tau * k / 12 + math.pi / 12
        if abs(math.atan2(math.sin(a), math.cos(a))) < R(28.0):
            continue  # (a doca)
        strut(no, (math.cos(a) * 7.36, math.sin(a) * 7.36, z0 + 1.0), (math.cos(a) * 7.36, math.sin(a) * 7.36, z0 + 17.0),
              0.24, 0.24, "metal", bevel=0.04, rot_roll=a)
    # a parede de trás e a estrutura de empuxo
    cyl(no, (0, 0, z0 + 18.0), (0, 0, z0 + 20.0), 7.0, "grafite", r1=5.2, n=40, smooth=True)
    for k in range(8):
        a = math.tau * k / 8
        b = a + math.tau / 16
        strut(no, (math.cos(a) * 4.8, math.sin(a) * 4.8, z0 + 20.0), (math.cos(b) * 3.3, math.sin(b) * 3.3, z0 + 24.2),
              0.4, 0.4, "metal", bevel=0.06)
    cyl(no, (0, 0, z0 + 19.8), (0, 0, z0 + 24.4), 2.8, "escuro", r1=3.2, n=32, smooth=True)
    # as bobinas em volta da garganta
    for dz in (20.9, 22.1, 23.3):
        aro(no, z0 + dz, 4.1, 2.9, 0.55, "ouro", n=36)
    # o bocal aberto, com as nervuras e o lábio
    perfil = []
    for i in range(9):
        f = i / 8.0
        perfil.append((z0 + 24.2 + f * 9.4, 3.2 + 4.8 * (f ** 0.75)))
    tubo(no, perfil, 0.22, "metal", n=40)
    for f in (0.3, 0.6, 0.85):
        z = z0 + 24.2 + f * 9.4
        r = 3.2 + 4.8 * (f ** 0.75)
        aro(no, z, r + 0.22, r - 0.05, 0.35, "grafite", n=40)
    aro(no, z0 + 33.5, 8.35, 7.7, 0.5, "escuro", n=40)
    # os foguetinhos de manobra, em quatro quinas
    for k in range(4):
        a = math.tau * k / 4 + math.pi * 0.25
        ca, sa = math.cos(a), math.sin(a)
        box(no, (ca * 7.4, sa * 7.4, z0 + 2.0), (1.4, 1.4, 1.8), "grafite", bevel=0.2, rot=(0.0, 0.0, a))
        bocal_rcs(no, (ca * 8.1, sa * 8.1, z0 + 2.0), (ca, sa, 0.0))
        bocal_rcs(no, (ca * 7.4, sa * 7.4, z0 + 2.9), (0.0, 0.0, 1.0))
        bocal_rcs(no, (ca * 7.4 - sa * 0.7, sa * 7.4 + ca * 0.7, z0 + 2.0), (-sa, ca, 0.0))
        bocal_rcs(no, (ca * 7.4 + sa * 0.7, sa * 7.4 - ca * 0.7, z0 + 2.0), (sa, -ca, 0.0))


def _chama(no, z0):
    """O brilho do cruzeiro: a casca de dentro do bocal e o disco da garganta (o jogo os acende devagar)."""
    perfil = []
    for i in range(9):
        f = i / 8.0
        perfil.append((z0 + 24.35 + f * 9.0, 3.0 + 4.65 * (f ** 0.75)))
    tubo(no, perfil, 0.05, "luz_azul", n=40)
    cyl(no, (0, 0, z0 + 24.25), (0, 0, z0 + 24.4), 3.0, "luz_azul", n=32, smooth=True)


def _doca(no, z0):
    """A doca do módulo de pouso, no flanco do tanque: os braços laranja com os grampos, a plataforma e as luzes."""
    for dz in (3.0, 9.0):
        strut(no, (6.9, 0.0, z0 + dz), (10.2, 0.0, z0 + dz), 0.8, 0.8, "laranja", bevel=0.15)
        box(no, (10.4, 0.0, z0 + dz), (0.6, 2.4, 0.9), "grafite", bevel=0.1)
        for s in (-1.0, 1.0):
            box(no, (10.75, s * 1.0, z0 + dz), (0.5, 0.35, 0.6), "metal", bevel=0.06)
    box(no, (7.6, 0.0, z0 + 6.0), (1.6, 3.4, 8.4), "grafite", bevel=0.3)
    box(no, (8.45, 0.0, z0 + 6.0), (0.2, 2.6, 7.2), "escuro", bevel=0.05)
    torre_trelica(no, (8.2, 2.1, z0 + 1.6), (8.2, 2.1, z0 + 10.4), 0.35, 4, 0.08, "metal", "grafite")
    for dz in (1.8, 10.2):
        esfera(no, (8.5, -1.7, z0 + dz), 0.22, "luz_fogo", n=10)


def _luzes(vermelha, verde, estrobos, z_motor, ponta_rad):
    esfera(vermelha, (-19.55, 0.0, -103.8), 0.32, "luz_fogo", n=10)
    esfera(verde, (19.55, 0.0, -103.8), 0.32, "luz_fogo", n=10)
    esfera(estrobos, (0.0, 19.55, -103.8), 0.3, "luz_fogo", n=10)
    esfera(estrobos, (0.0, -19.55, -103.8), 0.3, "luz_fogo", n=10)
    for s in (1.0, -1.0):
        esfera(estrobos, (0.0, s * (ponta_rad[1] + 0.4), ponta_rad[2]), 0.3, "luz_fogo", n=10)
    esfera(vermelha, (-8.4, 0.0, z_motor + 33.6), 0.3, "luz_fogo", n=10)
    esfera(verde, (8.4, 0.0, z_motor + 33.6), 0.3, "luz_fogo", n=10)


def construir():
    vagoes, vaos, folgas, z_trem = _vagoes()
    z_motor = z_trem + 2.0
    rnd = random.Random(2026)
    raiz = NoBuilder("Arca", (0.0, 0.0, 0.0), vazio=True)
    espinha = NoBuilder("espinha", (0.0, 0.0, 0.0), pai=raiz)
    _espinha(espinha, z_motor + 1.0)
    _armacao(espinha)
    _tunel(espinha, -85.2, Z0, rnd)
    for za, zb in folgas:
        _tunel(espinha, za, zb, rnd)
    for za, zb in vaos:
        _vao_radiador(espinha, za, zb)
        _radiador(espinha, (za + zb) * 0.5)
    _tunel(espinha, z_trem - FOLGA, z_motor, rnd)
    ponta_rad = _radiador(espinha, z_motor + 9.0, comprido=20.0)
    escudo = NoBuilder("escudo", (0.0, 0.0, -103.2), pai=raiz)
    _escudo(escudo)
    ponte = NoBuilder("ponte", (0.0, 0.0, -91.0), pai=raiz)
    _ponte(ponte)
    corredor = NoBuilder("corredor", (0.0, 0.0, -91.0), pai=raiz)
    _corredor(corredor, vagoes)
    nos = [raiz, espinha, escudo, ponte, corredor]
    for k, zc in vagoes:
        v = NoBuilder("vagao_%02d" % k, (0.0, 0.0, zc), pai=raiz)
        _vagao(v, zc, k, rnd)
        j = NoBuilder("janelas_%02d" % k, (0.0, 0.0, zc), pai=v)
        jf = NoBuilder("janelas_%02d_fraca" % k, (0.0, 0.0, zc), pai=j)
        _janelas(j, jf, zc, rnd)
        nos += [v, j, jf]
    motor = NoBuilder("motor", (0.0, 0.0, z_motor), pai=raiz)
    _motor(motor, z_motor)
    _doca(motor, z_motor)
    chama = NoBuilder("chama", (0.0, 0.0, z_motor + 28.0), pai=raiz)
    _chama(chama, z_motor)
    vermelha = NoBuilder("nav_vermelha", (0.0, 0.0, 0.0), pai=raiz)
    verde = NoBuilder("nav_verde", (0.0, 0.0, 0.0), pai=raiz)
    estrobos = NoBuilder("estrobos", (0.0, 0.0, 0.0), pai=raiz)
    _luzes(vermelha, verde, estrobos, z_motor, ponta_rad)
    doca = NoBuilder("doca_ponto", (12.2, 0.0, z_motor + 6.0), pai=raiz, vazio=True)
    nos += [motor, chama, vermelha, verde, estrobos, doca]
    faces = sum(len(n.bm.faces) for n in nos if not n.vazio)
    tris = sum(len(f.verts) - 2 for n in nos if not n.vazio for f in n.bm.faces)
    print("ARCA: de %.0f a %.0f (%.1f km); o trem acaba em %.0f; %d faces, %d triângulos" % (
        -113.9, z_motor + 33.8, (z_motor + 33.8 + 113.9) / 100.0, z_trem, faces, tris))
    return nos


exportar_modelo("arca", construir, SAIDA)
