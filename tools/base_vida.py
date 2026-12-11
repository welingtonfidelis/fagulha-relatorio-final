#!/usr/bin/env python3
"""As coisas da base viva (relatório §247): o que fica espalhado em volta dos prédios para a base ter cara de lugar
em uso. Feito pelo kit (tools/kit_blender.py, docs/PADRAO-MODELOS.md), com os materiais da base.

Um modelo só, assets/base/vida.glb, com um nó por coisa, cada um com o pivô no chão:

  Caixa      o módulo de carga branco (1,8 × 1,2 × 1,2 m), quinas de grafite, faixa laranja e a luz de estado
  CaixaL     o módulo longo laranja (2,6 × 1,0 × 1,0 m)
  Tambor     o tambor laranja com os aros
  Tanque     o tanque deitado nos patins, com a válvula e o cano
  Bobina     a bobina de cabo
  Pilha      a pilha de lingotes no estrado
  Estante    a estante de peças da fábrica
  Poste      o poste de luz da passarela (3,4 m), a cabeça acesa para a frente (-Z)
  Baliza     a estaca das trilhas (0,9 m), com a luz em cima (o jogo a faz piscar)
  Monte      o monte de minério da tremonha: pedras escuras com os cristais da carga

Uso:
  blender --background --factory-startup --python tools/base_vida.py
"""
import math
import os
import random
import sys

from mathutils import Matrix as _M


def _escala(x, y, z):
    return _M.Diagonal((x, y, z, 1.0))

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_blender import *  # noqa: E402,F403
from kit_blender import _prep, _xform  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "base")


def caixa(nos, nome, tam, corpo, faixa):
    no = NoBuilder(nome)
    nos.append(no)
    w, h, d = tam
    y = h * 0.5
    box(no, (0.0, y, 0.0), (w - 0.12, h - 0.1, d - 0.12), corpo, bevel=0.03, inset=0.035, inset_area=0.12, inset_depth=0.025)
    # as quinas e os aros de grafite (o quadro que o guindaste pega)
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(no, (sx * (w * 0.5 - 0.07), y, sz * (d * 0.5 - 0.07)), (0.15, h, 0.15), "grafite", bevel=0.02)
            box(no, (sx * (w * 0.5 - 0.07), h - 0.05, sz * (d * 0.5 - 0.07)), (0.19, 0.1, 0.19), "metal", bevel=0.015)
    for yy in (0.06, h - 0.06):
        for sz in (-1, 1):
            box(no, (0.0, yy, sz * (d * 0.5 - 0.07)), (w - 0.2, 0.1, 0.12), "grafite", bevel=0.015)
        for sx in (-1, 1):
            box(no, (sx * (w * 0.5 - 0.07), yy, 0.0), (0.12, 0.1, d - 0.2), "grafite", bevel=0.015)
    # a faixa e a luz de estado
    box(no, (0.0, h * 0.62, d * 0.5 - 0.05), (w * 0.55, 0.12, 0.03), faixa, bevel=0.008)
    box(no, (0.0, h * 0.62, -(d * 0.5 - 0.05)), (w * 0.55, 0.12, 0.03), faixa, bevel=0.008)
    box(no, (w * 0.5 - 0.3, h * 0.82, d * 0.5 - 0.04), (0.14, 0.06, 0.03), "luz_azul", bevel=0.0)
    # a alça de cima
    for sx in (-1, 1):
        strut(no, (sx * w * 0.18, h, -0.12), (sx * w * 0.18, h, 0.12), 0.05, 0.05, "metal")


def tambor(nos):
    no = NoBuilder("Tambor")
    nos.append(no)
    cyl(no, (0, 0.0, 0), (0, 0.9, 0), 0.3, "laranja", n=18, bevel=0.01)
    for y in (0.08, 0.45, 0.82):
        cyl(no, (0, y - 0.025, 0), (0, y + 0.025, 0), 0.315, "metal", n=18)
    cyl(no, (0, 0.9, 0), (0, 0.92, 0), 0.26, "escuro", n=18)
    cyl(no, (0.12, 0.9, 0.05), (0.12, 0.96, 0.05), 0.045, "metal", n=8)
    box(no, (0.0, 0.62, 0.3), (0.22, 0.1, 0.02), "casco", bevel=0.0)


def tanque(nos):
    no = NoBuilder("Tanque")
    nos.append(no)
    r, comp, y = 0.75, 3.4, 1.05
    cyl(no, (-comp * 0.5 + 0.35, y, 0), (comp * 0.5 - 0.35, y, 0), r, "casco", n=24, smooth=True)
    for s in (-1, 1):
        cyl(no, (s * (comp * 0.5 - 0.35), y, 0), (s * (comp * 0.5 - 0.02), y, 0), r, "casco", r1=r * 0.55, n=24, smooth=True)
        cyl(no, (s * (comp * 0.5 - 0.02), y, 0), (s * (comp * 0.5 + 0.03), y, 0), r * 0.35, "metal", n=16)
    for x in (-1.0, 0.0, 1.0):
        cyl(no, (x - 0.06, y, 0), (x + 0.06, y, 0), r + 0.025, "laranja", n=24)
    # os patins e os berços
    for sz in (-1, 1):
        strut(no, (-comp * 0.45, 0.09, sz * 0.5), (comp * 0.45, 0.09, sz * 0.5), 0.18, 0.18, "grafite")
    for x in (-1.0, 1.0):
        box(no, (x, 0.32, 0.0), (0.24, 0.42, 1.25), "grafite", bevel=0.02)
    # a válvula, o cano e a escada
    cyl(no, (0.6, y + r - 0.05, 0), (0.6, y + r + 0.3, 0), 0.08, "metal", n=10)
    cyl(no, (0.48, y + r + 0.3, 0), (0.72, y + r + 0.3, 0), 0.11, "laranja", n=10)
    cyl(no, (-0.8, y + r - 0.05, 0), (-0.8, y + r + 0.15, 0), 0.12, "metal", n=10)
    strut(no, (-0.8, y + r + 0.15, 0), (-0.8, y + r + 0.15, -1.2), 0.09, 0.09, "metal")
    strut(no, (-0.8, y + r + 0.15, -1.2), (-0.8, 0.05, -1.2), 0.09, 0.09, "metal")
    box(no, (1.25, y, r - 0.02), (0.5, 0.3, 0.04), "luz_fogo", bevel=0.0)


def bobina(nos):
    no = NoBuilder("Bobina")
    nos.append(no)
    r, larg = 0.62, 0.7
    for s in (-1, 1):
        cyl(no, (0, r, s * larg * 0.5 - 0.04), (0, r, s * larg * 0.5 + 0.04), r, "grafite", n=20)
    cyl(no, (0, r, -larg * 0.46), (0, r, larg * 0.46), r * 0.72, "escuro", n=20, smooth=True)
    cyl(no, (0, r, -larg * 0.6), (0, r, larg * 0.6), 0.09, "metal", n=10)
    # a ponta do cabo descendo ao chão
    strut(no, (r * 0.55, r * 1.35, 0.1), (r * 1.4, 0.06, 0.25), 0.07, 0.07, "escuro")
    strut(no, (r * 1.4, 0.06, 0.25), (r * 2.4, 0.04, 0.6), 0.07, 0.07, "escuro")


def pilha(nos):
    no = NoBuilder("Pilha")
    nos.append(no)
    # o estrado
    box(no, (0, 0.07, 0), (1.5, 0.14, 1.1), "grafite", bevel=0.02)
    for x in (-0.6, 0.0, 0.6):
        box(no, (x, 0.18, 0), (0.12, 0.08, 1.1), "escuro", bevel=0.01)
    # os lingotes em camadas cruzadas
    y = 0.22
    for camada in range(4):
        cruz = camada % 2 == 1
        n = 4 if cruz else 3
        for i in range(n):
            if cruz:
                c = (-0.54 + i * 0.36, y, 0.0)
                t = bmesh.new()
                bmesh.ops.create_cone(t, cap_ends=True, segments=4, radius1=0.19, radius2=0.13, depth=0.14)
                _prep(t, "metal", bevel=0.012)
                _xform(t, Matrix.Translation(Vector((c[0], c[1] + 0.07, c[2]))) @ Matrix.Rotation(math.pi / 4, 4, "Y")
                       @ Matrix.Rotation(R(-90.0), 4, "X") @ _escala(0.8, 3.6, 1.0))
                no.anexar(t)
            else:
                box(no, (0.0, y + 0.07, -0.36 + i * 0.36), (1.3, 0.13, 0.26), "metal" if (i + camada) % 3 else "ouro", bevel=0.02)
        y += 0.14
    # as cintas
    for x in (-0.45, 0.45):
        box(no, (x, y * 0.5 + 0.1, 0), (0.05, y - 0.05, 1.14), "laranja", bevel=0.0)


def estante(nos):
    no = NoBuilder("Estante")
    nos.append(no)
    w, d, h = 2.4, 0.8, 2.2
    for sx in (-1, 1):
        for sz in (-1, 1):
            box(no, (sx * (w * 0.5 - 0.05), h * 0.5, sz * (d * 0.5 - 0.05)), (0.1, h, 0.1), "laranja", bevel=0.015)
    for y in (0.25, 1.05, 1.85):
        box(no, (0, y, 0), (w, 0.07, d), "grafite", bevel=0.015)
    # as peças nas prateleiras: chapas, um motor, tubos, caixas pequenas
    rnd = random.Random(5)
    box(no, (-0.7, 0.42, 0), (0.7, 0.28, 0.55), "casco", bevel=0.02, inset=0.02, inset_area=0.05)
    cyl(no, (0.3, 0.45, -0.1), (0.3, 0.45, 0.25), 0.18, "metal", n=14)
    box(no, (0.75, 0.38, 0.05), (0.4, 0.2, 0.4), "escuro", bevel=0.02)
    for i in range(5):
        cyl(no, (-1.0, 1.15 + i * 0.07, -0.3 + i * 0.12), (0.9, 1.15 + i * 0.07, -0.3 + i * 0.12), 0.04, "metal", n=8)
    for i in range(4):
        x = -0.9 + i * 0.55
        box(no, (x, 2.02 + rnd.random() * 0.02, rnd.uniform(-0.1, 0.1)), (0.42, 0.28, 0.5), "casco" if i % 2 else "laranja", bevel=0.02)
    box(no, (0.0, 1.6, 0.36), (0.6, 0.18, 0.04), "luz_azul", bevel=0.0)


def poste(nos):
    no = NoBuilder("Poste")
    nos.append(no)
    prism(no, (0, 0.0, 0), 0.42, 0.36, 0.14, 6, "grafite", bevel=0.02)
    prism(no, (0, 0.14, 0), 0.22, 0.2, 0.3, 6, "escuro", bevel=0.02)
    cyl(no, (0, 0.4, 0), (0, 3.4, 0), 0.075, "grafite", n=10)
    cyl(no, (0, 1.2, 0), (0, 1.6, 0), 0.1, "laranja", n=10)
    strut(no, (0, 3.3, 0), (0, 3.45, -0.75), 0.08, 0.08, "grafite")
    box(no, (0, 3.42, -0.8), (0.34, 0.12, 0.5), "escuro", bevel=0.02)
    box(no, (0, 3.35, -0.8), (0.26, 0.03, 0.4), "luz_fogo", bevel=0.0)
    box(no, (0, 3.55, -0.05), (0.08, 0.06, 0.08), "luz_azul", bevel=0.0)


def baliza(nos):
    no = NoBuilder("Baliza")
    nos.append(no)
    prism(no, (0, -0.15, 0), 0.07, 0.05, 1.0, 6, "laranja", bevel=0.01)
    for y in (0.3, 0.55):
        prism(no, (0, y, 0), 0.075, 0.075, 0.06, 6, "escuro", bevel=0.0)
    prism(no, (0, 0.82, 0), 0.1, 0.07, 0.16, 6, "luz_azul", bevel=0.0)


def pedra(no, c, r, mat, rnd, esmaga=0.6):
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=1, radius=1.0)
    for v in t.verts:
        k = 1.0 + rnd.uniform(-0.22, 0.22)
        v.co = Vector((v.co.x * k, v.co.y * k * esmaga, v.co.z * k))
    _prep(t, mat, smooth=False)
    _xform(t, Matrix.Translation(Vector(c)) @ Matrix.Rotation(rnd.uniform(0, math.tau), 4, "Y") @ _escala(r, r, r))
    no.anexar(t)


def cristal(no, c, r, h, rnd):
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, segments=5, radius1=r, radius2=r * 0.25, depth=h)
    _prep(t, "cristal")
    eixo = Vector((rnd.uniform(-0.5, 0.5), 1.0, rnd.uniform(-0.5, 0.5))).normalized()
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(eixo).to_matrix().to_4x4()
    _xform(t, Matrix.Translation(Vector(c) + eixo * h * 0.5) @ rot)
    no.anexar(t)


def monte(nos):
    no = NoBuilder("Monte")
    nos.append(no)
    rnd = random.Random(11)
    # o monte: pedras grandes embaixo, pequenas por cima, em cone baixo
    for i in range(70):
        a = rnd.uniform(0, math.tau)
        d = math.sqrt(rnd.random()) * 2.5
        y = max(0.0, (1.0 - d / 2.6) * 1.5) + rnd.uniform(-0.12, 0.12)
        r = rnd.uniform(0.2, 0.48) * (1.25 - d / 4.0)
        pedra(no, (math.cos(a) * d, y, math.sin(a) * d), r, "escuro" if i % 3 else "grafite", rnd)
    for i in range(22):
        a = rnd.uniform(0, math.tau)
        d = math.sqrt(rnd.random()) * 2.0
        y = max(0.0, (1.0 - d / 2.6) * 1.5) - 0.05
        cristal(no, (math.cos(a) * d, y, math.sin(a) * d), rnd.uniform(0.07, 0.15), rnd.uniform(0.3, 0.65), rnd)


def construir():
    nos = []
    caixa(nos, "Caixa", (1.8, 1.2, 1.2), "casco", "laranja")
    caixa(nos, "CaixaL", (2.6, 1.0, 1.0), "laranja", "casco")
    tambor(nos)
    tanque(nos)
    bobina(nos)
    pilha(nos)
    estante(nos)
    poste(nos)
    baliza(nos)
    monte(nos)
    return nos


if __name__ == "__main__":
    exportar_modelo("vida", construir, SAIDA)
