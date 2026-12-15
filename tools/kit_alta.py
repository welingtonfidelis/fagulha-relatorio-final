#!/usr/bin/env python3
"""O kit dos marcos em alta (relatório §239; PADRAO-MODELOS §7): o que a ossada do deserto (tools/ossada_alta.py,
§237–§238) fez, para todos os marcos.

- As peles (`PELES`): cada material de textura dos marcos, com as quatro texturas CC0 (tools/texturas/):
  - `a` e `b`, as duas do corpo, misturadas pelo R da cor dos vértices;
  - `c`, a das manchas (o musgo, o limo, a geada), pelo G;
  - `pe`, a do pé (a areia, a lama, a neve), pelo A.
  O B é a oclusão. Cada textura é tingida pela cor do jogo: o brilho dela dividido pela média vezes a cor. O jogo lê
  as peles de scripts/jogo/peles_alto.gd, que `gravar_peles` escreve com as médias medidas aqui, e o
  `marco_alto.gdshader` faz a mesma conta que o material do Cycles (`material_pele`).
- O `Marco`: as partes (nós do kit orgânico), cada uma com a subdivisão, o relevo do ruído, o desbaste do jogo e se
  entra no corpo sólido; as máscaras de cada pele (`mascara[pele](posição, normal) -> (r, g, a)`); a leitura, a sonda
  para a escala e o tamanho para as vistas.
- `fotografar`: a cena do Cycles do bioma (`AMBIENTES`: o céu, o sol, o chão, a água ou o gelo), as três vistas
  (de cima, de lado e no ponto de leitura) e a sonda RECON-02 do jogo.
- `exportar`: o `marco.glb` do jogo, com cada parte em `<nome>_alto` (desbastada; o jogo não a usa no corpo sólido) e
  o corpo sólido leve em `Colisao`.

Os nós são montados nas coordenadas da folha (a frente em +z), como no kit orgânico.
"""
import math
import os
import subprocess

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

import kit_blender as K
import kit_organico as O

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(RAIZ, "tools", "texturas")
PELES_GD = os.path.join(RAIZ, "scripts", "jogo", "peles_alto.gd")
V = Vector
R = math.radians


def gira(rx=0.0, ry=0.0, rz=0.0):
    return Matrix.Rotation(R(ry), 4, "Y") @ Matrix.Rotation(R(rx), 4, "X") @ Matrix.Rotation(R(rz), 4, "Z")


# ================================================================ as peles

# `cor_pe`: "chao" é a cor do chão do planeta no jogo (e a do chão do bioma na folha)
PELES = {
    "alto_osso": {"a": "rock_boulder_dry", "b": "rock_boulder_cracked", "c": "rock_boulder_dry", "pe": "gravelly_sand",
                  "escala_a": 0.22, "escala_b": 0.3, "escala_c": 0.22, "escala_pe": 0.5,
                  "cor_a": "#d9cbb0", "cor_b": "#c9b796", "cor_c": "#a68a66", "cor_pe": "chao",
                  "contraste_a": 1.3, "contraste_b": 1.5, "contraste_c": 1.2, "contraste_pe": 1.0,
                  "aspero_escala": 1.0, "aspero_pe": 0.95},
    # a colmeia: o barro seco das camadas, a casca dura dos beirais, o musgo e a lama do pé
    "alto_colmeia": {"a": "brown_mud_dry", "b": "rock_face", "c": "mossy_rock", "pe": "mud_forest",
                     "escala_a": 0.32, "escala_b": 0.2, "escala_c": 0.3, "escala_pe": 0.4,
                     "cor_a": "#76605a", "cor_b": "#644e55", "cor_c": "#3f7563", "cor_pe": "chao",
                     "contraste_a": 1.2, "contraste_b": 1.3, "contraste_c": 1.3, "contraste_pe": 1.0,
                     "aspero_escala": 1.0, "aspero_pe": 0.9},
    # os monólitos: a pedra escura em camadas, a com líquen, o limo e a lama
    "alto_pedra": {"a": "dark_rock_02", "b": "lichen_rock", "c": "mossy_rock", "pe": "brown_mud",
                   "escala_a": 0.18, "escala_b": 0.25, "escala_c": 0.35, "escala_pe": 0.4,
                   "cor_a": "#929d9b", "cor_b": "#8a988f", "cor_c": "#6f8447", "cor_pe": "chao",
                   "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
                   "aspero_escala": 0.85, "aspero_pe": 0.6},
    # a garra: a quitina lisa e a rachada, a geada e a neve
    "alto_quitina": {"a": "rock_face", "b": "dark_rock", "c": "snow_02", "pe": "snow_field_aerial",
                     "escala_a": 0.35, "escala_b": 0.3, "escala_c": 0.4, "escala_pe": 0.25,
                     "cor_a": "#4c5a7c", "cor_b": "#3a4462", "cor_c": "#dfe6f0", "cor_pe": "chao",
                     "contraste_a": 1.5, "contraste_b": 1.4, "contraste_c": 1.0, "contraste_pe": 1.0,
                     "aspero_escala": 0.7, "aspero_pe": 0.8},
    # o gelo levantado do lago: o mármore com as rachaduras, azulado e liso
    "alto_gelo": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "snow_02", "pe": "snow_field_aerial",
                  "escala_a": 0.2, "escala_b": 0.35, "escala_c": 0.4, "escala_pe": 0.25,
                  "cor_a": "#b6d2ec", "cor_b": "#8fb5dc", "cor_c": "#eef2f8", "cor_pe": "chao",
                  "contraste_a": 1.2, "contraste_b": 1.5, "contraste_c": 1.0, "contraste_pe": 1.0,
                  "aspero_escala": 0.35, "aspero_pe": 0.8},
    # os cristais da flora do gelo (relatório §244): o gelo de cima, mais azul, que o de antes era de um azul forte
    "alto_cristal": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "snow_02", "pe": "snow_field_aerial",
                     "escala_a": 0.2, "escala_b": 0.35, "escala_c": 0.4, "escala_pe": 0.25,
                     "cor_a": "#5d9be6", "cor_b": "#2f68c8", "cor_c": "#dce8f6", "cor_pe": "chao",
                     "contraste_a": 1.2, "contraste_b": 1.4, "contraste_c": 1.0, "contraste_pe": 1.0,
                     "aspero_escala": 0.3, "aspero_pe": 0.8},
    # os lugares do deserto (relatório §241, tools/achados_alta.py): o arenito das mesas e das fendas, em camadas
    # (as do penhasco) e gasto (a rocha 03), com a areia assentada nas saliências e no pé
    "alto_arenito": {"a": "cliff_side", "b": "rock_face_03", "c": "aerial_sand", "pe": "gravelly_sand",
                     "escala_a": 0.16, "escala_b": 0.25, "escala_c": 0.35, "escala_pe": 0.5,
                     "cor_a": "#99472a", "cor_b": "#c08f68", "cor_c": "#c08356", "cor_pe": "chao",
                     "contraste_a": 1.45, "contraste_b": 1.4, "contraste_c": 1.0, "contraste_pe": 1.0,
                     "aspero_escala": 1.0, "aspero_pe": 0.95},
    # o vidro de raio: o vidro esverdeado e liso (o mármore), a crosta de areia fundida, o chão queimado no pé
    "alto_vidro": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "worn_rock_natural_01", "pe": "burned_ground_01",
                   "escala_a": 0.45, "escala_b": 0.8, "escala_c": 0.5, "escala_pe": 0.35,
                   "cor_a": "#bfe6d4", "cor_b": "#86c2ad", "cor_c": "#b08560", "cor_pe": "#4a3020",
                   "contraste_a": 1.3, "contraste_b": 1.6, "contraste_c": 1.1, "contraste_pe": 1.0,
                   "aspero_escala": 0.22, "aspero_pe": 0.95},
    # os montes de areia que o vento juntou nos lugares: todo na cor do chão do planeta, para sumir nele
    "alto_duna": {"a": "aerial_sand", "b": "gravelly_sand", "c": "aerial_sand", "pe": "gravelly_sand",
                  "escala_a": 0.3, "escala_b": 0.5, "escala_c": 0.12, "escala_pe": 0.5,
                  "cor_a": "chao", "cor_b": "chao", "cor_c": "chao", "cor_pe": "chao",
                  "contraste_a": 1.1, "contraste_b": 1.0, "contraste_c": 1.0, "contraste_pe": 1.0,
                  "aspero_escala": 1.0, "aspero_pe": 0.95},
    # a carapaça trocada: a quitina cor de palha, a dobra mais escura, a areia nas dobras
    "alto_casca": {"a": "rock_face", "b": "dark_rock", "c": "aerial_sand", "pe": "gravelly_sand",
                   "escala_a": 0.4, "escala_b": 0.35, "escala_c": 0.4, "escala_pe": 0.5,
                   "cor_a": "#e6c896", "cor_b": "#bf9a68", "cor_c": "#c48a5c", "cor_pe": "chao",
                   "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.0, "contraste_pe": 1.0,
                   "aspero_escala": 0.55, "aspero_pe": 0.95},
    # os lugares de estudo dos outros biomas e os comuns (relatório §241, achados_comuns.py e achados_biomas.py)
    # a rocha de cada bioma: a escura com a neve em cima, a com o musgo verde-água, a com o limo do alagado
    "alto_rocha_gelo": {"a": "dark_rock_02", "b": "rock_face", "c": "snow_02", "pe": "snow_field_aerial",
        "escala_a": 0.18, "escala_b": 0.3, "escala_c": 0.4, "escala_pe": 0.25,
        "cor_a": "#7a8194", "cor_b": "#5e6479", "cor_c": "#eef2f8", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.35, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.8, "aspero_pe": 0.8},
    "alto_rocha_floresta": {"a": "dark_rock_02", "b": "lichen_rock", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.18, "escala_b": 0.25, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#6a6272", "cor_b": "#596660", "cor_c": "#2f6a5a", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.25, "contraste_pe": 1.0,
        "aspero_escala": 0.85, "aspero_pe": 0.9},
    "alto_rocha_alagado": {"a": "dark_rock_02", "b": "lichen_rock", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.18, "escala_b": 0.25, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#7a8276", "cor_b": "#7d8772", "cor_c": "#5e7a3a", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.85, "aspero_pe": 0.9},
    # o ar: a chaminé de rocha com a crosta de enxofre
    "alto_enxofre": {"a": "rock_face", "b": "worn_rock_natural_01", "c": "aerial_sand", "pe": "gravelly_sand",
        "escala_a": 0.3, "escala_b": 0.35, "escala_c": 0.4, "escala_pe": 0.5,
        "cor_a": "#7a6e5e", "cor_b": "#948662", "cor_c": "#e0c64a", "cor_pe": "chao",
        "contraste_a": 1.35, "contraste_b": 1.3, "contraste_c": 1.1, "contraste_pe": 1.0,
        "aspero_escala": 0.85, "aspero_pe": 0.9},
    # a energia: o basalto em colunas, a cinza por cima
    "alto_basalto": {"a": "dark_rock", "b": "dark_rock_02", "c": "burned_ground_01", "pe": "burned_ground_01",
        "escala_a": 0.25, "escala_b": 0.2, "escala_c": 0.35, "escala_pe": 0.35,
        "cor_a": "#857c74", "cor_b": "#6a635c", "cor_c": "#8a7e72", "cor_pe": "#2a2624",
        "contraste_a": 1.4, "contraste_b": 1.3, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.95},
    # o perigo: o barro endurecido do ninho, a quitina dos restos
    "alto_ninho": {"a": "brown_mud_dry", "b": "rock_face", "c": "brown_mud", "pe": "mud_forest",
        "escala_a": 0.3, "escala_b": 0.25, "escala_c": 0.35, "escala_pe": 0.4,
        "cor_a": "#94704e", "cor_b": "#6a5040", "cor_c": "#7c5c3c", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.1, "contraste_pe": 1.0,
        "aspero_escala": 0.85, "aspero_pe": 0.9},
    # o solo: os chapéus dos fungos (o roxo e o verde, as lamelas escuras por baixo) e o pé fibroso
    "alto_chapeu": {"a": "brown_mud_dry", "b": "rock_boulder_cracked", "c": "rock_face", "pe": "mud_forest",
        "escala_a": 0.35, "escala_b": 0.3, "escala_c": 0.6, "escala_pe": 0.4,
        "cor_a": "#9a68b8", "cor_b": "#74508e", "cor_c": "#3d3040", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.6, "aspero_pe": 0.9},
    "alto_chapeu2": {"a": "brown_mud_dry", "b": "rock_boulder_cracked", "c": "rock_face", "pe": "mud_forest",
        "escala_a": 0.35, "escala_b": 0.3, "escala_c": 0.6, "escala_pe": 0.4,
        "cor_a": "#7c9e58", "cor_b": "#5c7e44", "cor_c": "#3d3040", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.6, "aspero_pe": 0.9},
    "alto_pe_fungo": {"a": "rock_boulder_dry", "b": "pine_bark", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.35, "escala_b": 0.45, "escala_c": 0.35, "escala_pe": 0.4,
        "cor_a": "#d8cdb8", "cor_b": "#bfb29a", "cor_c": "#4e6541", "cor_pe": "chao",
        "contraste_a": 1.2, "contraste_b": 1.1, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.8, "aspero_pe": 0.9},
    # as árvores: a casca roxa da floresta e a escura do alagado, o musgo e o limo; as copas
    "alto_tronco_floresta": {"a": "bark_brown_02", "b": "pine_bark", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.3, "escala_b": 0.35, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#6a4658", "cor_b": "#4c3244", "cor_c": "#2f6a5a", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.25, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9},
    "alto_tronco_alagado": {"a": "bark_brown_02", "b": "pine_bark", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.3, "escala_b": 0.35, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#5a5042", "cor_b": "#41392e", "cor_c": "#5e7a3a", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9},
    "alto_copa": {"a": "mossy_rock", "b": "lichen_rock", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.4, "escala_b": 0.35, "escala_c": 0.25, "escala_pe": 0.4,
        "cor_a": "#3a6a62", "cor_b": "#2c5550", "cor_c": "#6a4478", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9},
    "alto_copa_alagado": {"a": "mossy_rock", "b": "lichen_rock", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.4, "escala_b": 0.35, "escala_c": 0.25, "escala_pe": 0.4,
        "cor_a": "#4c6a40", "cor_b": "#4f6a3a", "cor_c": "#6e7c55", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9},
    # a flor-armadilha: a pétala carnuda, a mais clara da beira e o visgo amarelo
    "alto_petala": {"a": "marble_rock_01", "b": "rock_boulder_dry", "c": "aerial_sand", "pe": "mud_forest",
        "escala_a": 0.5, "escala_b": 0.35, "escala_c": 0.4, "escala_pe": 0.4,
        "cor_a": "#a8406f", "cor_b": "#d87aa4", "cor_c": "#e6d06a", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.45, "aspero_pe": 0.9},
    # a neve dos montes; o osso com o musgo (a floresta) e com o limo (o alagado)
    "alto_neve": {"a": "snow_02", "b": "snow_field_aerial", "c": "snow_02", "pe": "snow_field_aerial",
        "escala_a": 0.3, "escala_b": 0.25, "escala_c": 0.6, "escala_pe": 0.25,
        "cor_a": "#eef2f8", "cor_b": "#dce4ef", "cor_c": "#c9d6e6", "cor_pe": "chao",
        "contraste_a": 1.0, "contraste_b": 1.0, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.8, "aspero_pe": 0.8},
    "alto_osso_musgo": {"a": "rock_boulder_dry", "b": "rock_boulder_cracked", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.22, "escala_b": 0.3, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#d4cab0", "cor_b": "#bdb196", "cor_c": "#2f6a5a", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.5, "contraste_c": 1.25, "contraste_pe": 1.0,
        "aspero_escala": 1.0, "aspero_pe": 0.9},
    "alto_osso_limo": {"a": "rock_boulder_dry", "b": "rock_boulder_cracked", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.22, "escala_b": 0.3, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#d0c8ae", "cor_b": "#b4aa8e", "cor_c": "#5e7a3a", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.5, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.6},
    # o ovo gigante: a casca creme, a lisa, e as veias roxas
    "alto_ovo": {"a": "rock_boulder_dry", "b": "marble_rock_01", "c": "rock_face", "pe": "brown_mud",
        "escala_a": 0.35, "escala_b": 0.5, "escala_c": 0.5, "escala_pe": 0.4,
        "cor_a": "#ddd4b6", "cor_b": "#c9bf9e", "cor_c": "#5e3f6e", "cor_pe": "chao",
        "contraste_a": 1.15, "contraste_b": 1.2, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.5, "aspero_pe": 0.9},
    # os ninhos da horda (relatório §243): a carne molhada, a quitina dos espinhos, o barro da colmeia, a casca e as
    # folhas da planta gigante. No jogo, o `Ninhos` tinge as cores `a` e `b` com as do bioma (`_cores`).
    "alto_ninho_carne": {"a": "brown_mud", "b": "mud_forest", "c": "marble_rock_01", "pe": "brown_mud_dry",
        "escala_a": 0.45, "escala_b": 0.4, "escala_c": 0.5, "escala_pe": 0.4,
        "cor_a": "#7a463a", "cor_b": "#5a302a", "cor_c": "#9a6428", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.1, "contraste_pe": 1.0,
        "aspero_escala": 0.45, "aspero_pe": 0.9},
    "alto_ninho_quitina": {"a": "rock_face", "b": "dark_rock", "c": "dark_rock_02", "pe": "brown_mud_dry",
        "escala_a": 0.4, "escala_b": 0.35, "escala_c": 0.5, "escala_pe": 0.4,
        "cor_a": "#c2ae8c", "cor_b": "#97836a", "cor_c": "#3a2e26", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.6, "aspero_pe": 0.9},
    "alto_ninho_barro": {"a": "brown_mud_dry", "b": "rock_face", "c": "brown_mud", "pe": "brown_mud_dry",
        "escala_a": 0.3, "escala_b": 0.22, "escala_c": 0.4, "escala_pe": 0.4,
        "cor_a": "#9a785e", "cor_b": "#76594a", "cor_c": "#7a4420", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.15, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9},
    "alto_ninho_casca": {"a": "bark_brown_02", "b": "pine_bark", "c": "brown_mud", "pe": "mud_forest",
        "escala_a": 0.25, "escala_b": 0.3, "escala_c": 0.4, "escala_pe": 0.4,
        "cor_a": "#6a4a3e", "cor_b": "#4c342c", "cor_c": "#7a4420", "cor_pe": "chao",
        "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.15, "contraste_pe": 1.0,
        "aspero_escala": 0.85, "aspero_pe": 0.9},
    "alto_ninho_folha": {"a": "mossy_rock", "b": "lichen_rock", "c": "brown_mud", "pe": "mud_forest",
        "escala_a": 0.5, "escala_b": 0.5, "escala_c": 0.5, "escala_pe": 0.4,
        "cor_a": "#5a4a36", "cor_b": "#463a2a", "cor_c": "#2e241a", "cor_pe": "chao",
        "contraste_a": 1.2, "contraste_b": 1.2, "contraste_c": 1.1, "contraste_pe": 1.0,
        "aspero_escala": 0.7, "aspero_pe": 0.9},
    # a queda (relatório §243): a terra revirada da floresta e a lama do alagado (na cor do chão, com o musgo e o limo
    # por cima), a sucata das sondas (a tinta branca gasta, a ferrugem, a fuligem) e o chão queimado
    # (`chao_luz`: a cor do chão vezes isto; o terreno do jogo sai mais claro que a poeira do planeta)
    "alto_areia": {"a": "aerial_sand", "b": "gravelly_sand", "c": "aerial_sand", "pe": "gravelly_sand",
        "escala_a": 0.3, "escala_b": 0.5, "escala_c": 0.12, "escala_pe": 0.5,
        "cor_a": "chao", "cor_b": "chao", "cor_c": "chao", "cor_pe": "chao",
        "contraste_a": 1.1, "contraste_b": 1.0, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 1.0, "aspero_pe": 0.95, "chao_luz": 1.4},
    "alto_terra": {"a": "mud_forest", "b": "brown_mud", "c": "mossy_rock", "pe": "mud_forest",
        "escala_a": 0.35, "escala_b": 0.4, "escala_c": 0.4, "escala_pe": 0.4,
        "cor_a": "chao", "cor_b": "chao", "cor_c": "#3a5e4a", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.2, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.9, "aspero_pe": 0.9, "chao_luz": 1.4},
    "alto_lama": {"a": "brown_mud", "b": "mud_forest", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.35, "escala_b": 0.4, "escala_c": 0.4, "escala_pe": 0.4,
        "cor_a": "chao", "cor_b": "chao", "cor_c": "#5e7a3a", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.2, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.45, "aspero_pe": 0.5, "chao_luz": 1.4},
    "alto_sucata": {"a": "rusty_metal_02", "b": "rust_coarse_01", "c": "burned_ground_01", "pe": "gravelly_sand",
        "escala_a": 0.7, "escala_b": 0.6, "escala_c": 0.5, "escala_pe": 0.5,
        "cor_a": "#c9c1b2", "cor_b": "#8a4626", "cor_c": "#26201c", "cor_pe": "chao",
        "contraste_a": 1.25, "contraste_b": 1.3, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.75, "aspero_pe": 0.9, "chao_luz": 1.4},
    "alto_queimado": {"a": "burned_ground_01", "b": "dark_rock", "c": "burned_ground_01", "pe": "gravelly_sand",
        "escala_a": 0.25, "escala_b": 0.3, "escala_c": 0.12, "escala_pe": 0.5,
        "cor_a": "#4a382c", "cor_b": "#2a221c", "cor_c": "#6a4630", "cor_pe": "chao",
        "contraste_a": 1.2, "contraste_b": 1.2, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 1.0, "aspero_pe": 0.95, "chao_luz": 1.4},
    # a fissura da base (relatório §251, tools/fissura_alta.py): a fenda, a rocha em camadas da parede, a escura do
    # fundo, o enxofre da boca e o pé no chão molhado; o degelo em volta, o cascalho molhado, a lama, as pedrinhas, e
    # a borda que volta para o chão do planeta
    "alto_fenda": {"a": "rock_face", "b": "dark_rock", "c": "aerial_sand", "pe": "gravelly_sand",
                   "escala_a": 0.3, "escala_b": 0.3, "escala_c": 0.45, "escala_pe": 0.5,
                   "cor_a": "#b3aaa0", "cor_b": "#7c746c", "cor_c": "#e2c65a", "cor_pe": "#6a6662",
                   "contraste_a": 1.35, "contraste_b": 1.3, "contraste_c": 1.1, "contraste_pe": 1.0,
                   "aspero_escala": 0.85, "aspero_pe": 0.6},
    # a crosta de lava (a costura da fissura, relatório §251; a língua de lava da boca de magma, §323): o basalto, a
    # queimada, a enferrujada perto da lava; o pé no chão queimado
    "alto_crosta": {"a": "dark_rock", "b": "burned_ground_01", "c": "rock_boulder_cracked", "pe": "burned_ground_01",
                    "escala_a": 0.3, "escala_b": 0.35, "escala_c": 0.35, "escala_pe": 0.5,
                    "cor_a": "#5c5856", "cor_b": "#463c36", "cor_c": "#9a5e40", "cor_pe": "#2e2926",
                    "contraste_a": 1.4, "contraste_b": 1.2, "contraste_c": 1.2, "contraste_pe": 1.0,
                    "aspero_escala": 0.9, "aspero_pe": 0.6},
    "alto_degelo": {"a": "gravelly_sand", "b": "brown_mud", "c": "river_small_rocks", "pe": "snow_02",
                    "escala_a": 0.5, "escala_b": 0.4, "escala_c": 0.5, "escala_pe": 0.25,
                    "cor_a": "#524e4a", "cor_b": "#3e3834", "cor_c": "#6a6660", "cor_pe": "chao",
                    "contraste_a": 1.2, "contraste_b": 1.1, "contraste_c": 1.2, "contraste_pe": 1.0,
                    "aspero_escala": 0.55, "aspero_pe": 0.8},
    # o cofre do povo antigo (relatório §327, tools/cofre_alta.py): o corpo liso, escuro e perolado (o mármore quase sem
    # o desenho e sem o relevo, bem liso); `b` é o claro da linha da beira do piso (o R sobe até ele: 0 o corpo, uns
    # 0,2 o brilho perolado, 1 a linha); `c` é o que o bioma deixou por cima (a geada, o limo) e `pe` o chão que subiu
    # (a areia, a neve, o musgo, a lama)
    "alto_cofre_deserto": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "aerial_sand", "pe": "gravelly_sand",
        "escala_a": 0.12, "escala_b": 0.3, "escala_c": 0.3, "escala_pe": 0.5,
        "cor_a": "#2c323e", "cor_b": "#b4c0d2", "cor_c": "chao", "cor_pe": "chao",
        "contraste_a": 0.15, "contraste_b": 0.2, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.3, "aspero_pe": 0.95, "relevo": 0.06, "clareia": 0.5, "chao_luz": 1.4},
    "alto_cofre_gelo": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "snow_02", "pe": "snow_field_aerial",
        "escala_a": 0.12, "escala_b": 0.3, "escala_c": 0.4, "escala_pe": 0.25,
        "cor_a": "#2c323e", "cor_b": "#b4c0d2", "cor_c": "#dfe8f4", "cor_pe": "chao",
        "contraste_a": 0.15, "contraste_b": 0.2, "contraste_c": 1.0, "contraste_pe": 1.0,
        "aspero_escala": 0.3, "aspero_pe": 0.8, "relevo": 0.06, "clareia": 0.5},
    "alto_cofre_floresta": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "mud_forest", "pe": "mossy_rock",
        "escala_a": 0.12, "escala_b": 0.3, "escala_c": 0.4, "escala_pe": 0.3,
        "cor_a": "#2c323e", "cor_b": "#b4c0d2", "cor_c": "chao", "cor_pe": "#2f6a5a",
        "contraste_a": 0.15, "contraste_b": 0.2, "contraste_c": 1.0, "contraste_pe": 1.25,
        "aspero_escala": 0.3, "aspero_pe": 0.9, "relevo": 0.06, "clareia": 0.5, "chao_luz": 1.4},
    "alto_cofre_alagado": {"a": "marble_rock_01", "b": "marble_rock_01", "c": "mossy_rock", "pe": "brown_mud",
        "escala_a": 0.12, "escala_b": 0.3, "escala_c": 0.3, "escala_pe": 0.4,
        "cor_a": "#2c323e", "cor_b": "#b4c0d2", "cor_c": "#5e7a3a", "cor_pe": "chao",
        "contraste_a": 0.15, "contraste_b": 0.2, "contraste_c": 1.2, "contraste_pe": 1.0,
        "aspero_escala": 0.3, "aspero_pe": 0.6, "relevo": 0.06, "clareia": 0.5, "chao_luz": 1.4},
}

# o relevo do modelo no chão da folha (a cratera dos ninhos, relatório §243): (x, z) do jogo -> y, até `RELEVO_RAIO`
# m do meio; lá o chão é uma malha fina à parte (a de longe tem um furo)
RELEVO_EXTRA = None
RELEVO_RAIO = 0.0


def _arquivo(nome, mapa):
    return os.path.join(TEX, nome, "%s_%s_1k.jpg" % (nome, mapa))


def _img(caminho, cor=True):
    im = bpy.data.images.load(caminho, check_existing=True)
    if not cor:
        im.colorspace_settings.name = "Non-Color"
    return im


_medias = {}


def media(nome):
    """A luminância média da foto da textura (os valores do arquivo, como o jogo os divide)."""
    if nome not in _medias:
        import numpy as np
        im = _img(_arquivo(nome, "diff"))
        px = np.empty(len(im.pixels), dtype=np.float32)
        im.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        _medias[nome] = float((px[:, 0] * 0.2126 + px[:, 1] * 0.7152 + px[:, 2] * 0.0722).mean())
    return _medias[nome]


def gravar_peles():
    """Escreve scripts/jogo/peles_alto.gd: as peles com as médias medidas, para o `LugaresVisual`."""
    ln = ["class_name PelesAlto",
          "## As peles dos marcos em alta (relatório §238–§239), geradas por tools/kit_alta.py (não editar à mão): as",
          "## texturas de cada uma (assets/lugares/texturas/<nome>_{diff,nor_gl,rough}_1k.jpg), quantas vezes cabem num",
          "## metro, o brilho médio delas (`media_*`, para tingir sem mudar o brilho), as cores e os contrastes. A cor do",
          "## pé `chao` é a do chão do planeta. O `marco_alto.gdshader` faz a conta.",
          "",
          "const D := {"]
    for nome, s in PELES.items():
        campos = ['"a": "%s", "b": "%s", "c": "%s", "pe": "%s"' % (s["a"], s["b"], s["c"], s["pe"])]
        for k in ("a", "b", "c", "pe"):
            campos.append('"escala_%s": %.3f, "media_%s": %.4f, "contraste_%s": %.2f' % (
                k, s["escala_" + k], k, media(s[k]), k, s["contraste_" + k]))
            cor = s["cor_" + k]
            campos.append('"cor_%s": %s' % (k, '"chao"' if cor == "chao" else 'Color("%s")' % cor.lstrip("#")))
        campos.append('"aspero_escala": %.2f, "aspero_pe": %.2f' % (s["aspero_escala"], s["aspero_pe"]))
        if "chao_luz" in s:  # (a cor do chão mais clara: a queda, relatório §243, casa com o terreno)
            campos.append('"chao_luz": %.2f' % s["chao_luz"])
        if "relevo" in s:  # (a força do relevo das texturas, o `relevo` do shader: o cofre, liso, relatório §327)
            campos.append('"relevo": %.2f' % s["relevo"])
        if "clareia" in s:  # (o brilho do corpo no jogo, o `clareia` do shader: o cofre escuro como no Cycles, §328)
            campos.append('"clareia": %.2f' % s["clareia"])
        ln.append('\t"%s": {%s},' % (nome, ", ".join(campos)))
    ln.append("}")
    with open(PELES_GD, "w") as f:
        f.write("\n".join(ln) + "\n")
    print("peles em %s" % os.path.relpath(PELES_GD, RAIZ))


JOGO_TEX = os.path.join(RAIZ, "assets", "lugares", "texturas")
_PARAMS = """compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=%d
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def copiar_texturas(peles=None):
    """Copia para assets/lugares/texturas os mapas que o jogo lê de cada pele (a cor das quatro; o relevo e a
    aspereza da `a`; o relevo do pé), com o .import da compressão de vídeo, dos mipmaps e do relevo como mapa de
    normal (o Godot completa o resto ao importar)."""
    import shutil
    os.makedirs(JOGO_TEX, exist_ok=True)
    quer = set()
    for nome in peles or PELES:
        s = PELES[nome]
        quer |= {(s["a"], "diff"), (s["a"], "nor_gl"), (s["a"], "rough"), (s["b"], "diff"), (s["c"], "diff"),
                 (s["pe"], "diff"), (s["pe"], "nor_gl")}
    for tex, mapa in sorted(quer):
        arq = "%s_%s_1k.jpg" % (tex, mapa)
        de, para = os.path.join(TEX, tex, arq), os.path.join(JOGO_TEX, arq)
        if not os.path.exists(para):
            shutil.copyfile(de, para)
            print("  textura %s" % arq)
        imp = para + ".import"
        if not os.path.exists(imp):
            with open(imp, "w") as f:
                f.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                        'source_file="res://assets/lugares/texturas/%s"\n\n[params]\n\n' % arq)
                f.write(_PARAMS % (1 if mapa == "nor_gl" else 2))


def _textura(nt, coord, nome, mapa, escala, cor=True):
    m = nt.nodes.new("ShaderNodeMapping")
    m.inputs["Scale"].default_value = (escala, escala, escala)
    nt.links.new(coord, m.inputs["Vector"])
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = _img(_arquivo(nome, mapa), cor)
    t.projection = "BOX"
    t.projection_blend = 0.35
    nt.links.new(m.outputs["Vector"], t.inputs["Vector"])
    return t


def _tingida(nt, tex, nome, cor, contraste):
    bw = nt.nodes.new("ShaderNodeRGBToBW")
    nt.links.new(tex.outputs["Color"], bw.inputs["Color"])
    div = nt.nodes.new("ShaderNodeMath")
    div.operation = "MULTIPLY"
    div.inputs[1].default_value = 1.0 / max(0.02, media(nome))
    nt.links.new(bw.outputs["Val"], div.inputs[0])
    pw = nt.nodes.new("ShaderNodeMath")
    pw.operation = "POWER"
    pw.inputs[1].default_value = contraste
    nt.links.new(div.outputs["Value"], pw.inputs[0])
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    mul.inputs[6].default_value = (*O.linear(O.rgb(cor)), 1.0)
    nt.links.new(pw.outputs["Value"], mul.inputs[7])
    return mul.outputs[2]


def _mix(nt, fator, a, b, tipo="RGBA"):
    m = nt.nodes.new("ShaderNodeMix")
    m.data_type = tipo
    nt.links.new(fator, m.inputs["Factor"])
    if tipo == "RGBA":
        nt.links.new(a, m.inputs[6])
        nt.links.new(b, m.inputs[7])
        return m.outputs[2]
    nt.links.new(a, m.inputs[2])
    nt.links.new(b, m.inputs[3])
    return m.outputs[0]


def material_pele(nome, cor_chao):
    """A pele no Cycles, com a mesma conta do jogo (marco_alto.gdshader), mais a oclusão do próprio Cycles."""
    s = PELES[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    co = nt.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = O.COL
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(vc.outputs["Color"], sep.inputs["Color"])
    cor = {}
    for k in ("a", "b", "c", "pe"):
        t = _textura(nt, co, s[k], "diff", s["escala_" + k])
        c = s["cor_" + k]
        cor[k] = _tingida(nt, t, s[k], cor_chao if c == "chao" else c, s["contraste_" + k])
    corpo = _mix(nt, sep.outputs["Red"], cor["a"], cor["b"])
    corpo = _mix(nt, sep.outputs["Green"], corpo, cor["c"])
    tudo = _mix(nt, vc.outputs["Alpha"], corpo, cor["pe"])
    # a oclusão dos vértices pela metade (o Cycles faz a dele) e a do Cycles nas juntas
    meia = nt.nodes.new("ShaderNodeMapRange")
    meia.inputs["To Min"].default_value = 0.5
    nt.links.new(sep.outputs["Blue"], meia.inputs["Value"])
    esc = nt.nodes.new("ShaderNodeMix")
    esc.data_type = "RGBA"
    esc.blend_type = "MULTIPLY"
    esc.inputs["Factor"].default_value = 1.0
    nt.links.new(tudo, esc.inputs[6])
    nt.links.new(meia.outputs["Result"], esc.inputs[7])
    nt.links.new(esc.outputs[2], p.inputs["Base Color"])
    rug = _textura(nt, co, s["a"], "rough", s["escala_a"], False)
    rm = nt.nodes.new("ShaderNodeMath")
    rm.operation = "MULTIPLY"
    rm.inputs[1].default_value = s["aspero_escala"]
    nt.links.new(rug.outputs["Color"], rm.inputs[0])
    rp = nt.nodes.new("ShaderNodeValue")
    rp.outputs[0].default_value = s["aspero_pe"]
    nt.links.new(_mix(nt, vc.outputs["Alpha"], rm.outputs["Value"], rp.outputs[0], "FLOAT"), p.inputs["Roughness"])
    alt = _textura(nt, co, s["a"], "disp", s["escala_a"], False)
    altp = _textura(nt, co, s["pe"], "disp", s["escala_pe"], False)
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.8 * s.get("relevo", 1.0)
    bump.inputs["Distance"].default_value = 0.05
    nt.links.new(_mix(nt, vc.outputs["Alpha"], alt.outputs["Color"], altp.outputs["Color"], "FLOAT"),
                 bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], p.inputs["Normal"])
    return m


def material_vertices(nome, brilho=0.0):
    """`pecas` (a cor dos vértices, em sRGB, com a aspereza no alfa) e os `noite_*`/`luz_*` (com o brilho)."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = O.COL
    g = nt.nodes.new("ShaderNodeGamma")
    g.inputs["Gamma"].default_value = 2.2
    nt.links.new(vc.outputs["Color"], g.inputs["Color"])
    nt.links.new(g.outputs["Color"], p.inputs["Base Color"])
    nt.links.new(vc.outputs["Alpha"], p.inputs["Roughness"])
    if nome in K.EMISSAO:
        p.inputs["Emission Color"].default_value = (*K.EMISSAO[nome], 1.0)
        p.inputs["Emission Strength"].default_value = brilho
    return m


# ================================================================ o marco


class Marco:
    """As partes de um marco em alta, nas coordenadas da folha."""

    def __init__(self):
        self.partes = []  # [no, subdiv, ruido, desbaste, solido]
        self.mascara = {}  # pele -> fn(co, nr) -> (r, g, a), nas coordenadas do jogo (y para cima)
        self.leitura = V((0.0, 0.0, 0.0))
        self.sonda = (V((0.0, 0.0, 0.0)), 0.0)
        self.tam = 20.0  # m: o raio do que importa (as vistas)
        self.alto = 10.0  # m: a altura (as vistas)
        self.fora = None  # (x, z) na folha: de que lado as vistas olham (sem ele, do lado da leitura)
        self.alvo = None  # triângulos das partes desbastadas no jogo (os lugares pequenos, §241); sem ele, `desbaste`
        self.col_alvo = 15000  # triângulos da `Colisao`
        self.ra = None  # m: o raio da área do lugar no jogo (os lugares pequenos, §241)

    def parte(self, nome, subdiv=1, ruido=0.05, desbaste=0.4, solido=True):
        n = O.no(nome)
        self.partes.append([n, subdiv, ruido, desbaste, solido])
        return n


def _objeto_temp(t, nome):
    me = bpy.data.meshes.new(nome)
    t.to_mesh(me)
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob, me


def _avaliado(ob, me):
    dg = bpy.context.evaluated_depsgraph_get()
    out = bmesh.new()
    out.from_object(ob, dg)
    bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.meshes.remove(me)
    bmesh.ops.triangulate(out, faces=out.faces)
    return out


def denso(t, subdiv, ruido, nome="_denso"):
    """O bmesh `t` (coordenadas do jogo) com a subdivisão e o relevo do ruído aplicados (novo bmesh, em triângulos)."""
    t = t.copy()
    bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
    ob, me = _objeto_temp(t, nome)
    t.free()
    if subdiv:
        ob.modifiers.new("sub", "SUBSURF").levels = subdiv
    if ruido > 0.0:
        tx = bpy.data.textures.get("_ruido_alto") or bpy.data.textures.new("_ruido_alto", "CLOUDS")
        tx.noise_scale = 0.9
        tx.noise_depth = 3
        d = ob.modifiers.new("relevo", "DISPLACE")
        d.texture = tx
        d.texture_coords = "GLOBAL"
        d.strength = ruido
    out = _avaliado(ob, me)
    bmesh.ops.transform(out, matrix=K.G2B.inverted().to_4x4(), verts=out.verts)
    return out


def leve(t, razao):
    """Uma cópia de `t` com `razao` dos triângulos (o Decimate do Blender)."""
    if razao >= 0.999:
        return t.copy()
    ob, me = _objeto_temp(t, "_leve")
    ob.modifiers.new("dec", "DECIMATE").ratio = razao
    return _avaliado(ob, me)


def _ehpele(nome):
    return nome.startswith("alto_")


SEM_OCLUSAO = {"alto_duna"}  # (o monte de areia é o chão: a sombra de contato desenhava a borda dele)


def mascaras(marco, malhas, chao_y=0.0, raios=16, dist=3.0, forca=0.85):
    """A cor dos vértices das peles (R, G, a oclusão, A) pelas máscaras do marco; nos `pecas`, a oclusão escurece a
    cor pintada. `malhas`: os bmesh densos de todas as partes (todos tapam o céu de todos)."""
    vs, ps = [], []
    for t in malhas:
        off = len(vs)
        t.verts.index_update()
        vs += [v.co.copy() for v in t.verts]
        ps += [[off + v.index for v in f.verts] for f in t.faces]
    arvore = BVHTree.FromPolygons(vs, ps, epsilon=0.0)
    dirs = O._hemisferio(raios)
    for t in malhas:
        lay = t.verts.layers.float_color.get(O.COL) or t.verts.layers.float_color.new(O.COL)
        t.normal_update()
        for v in t.verts:
            mat = K.MATS[v.link_faces[0].material_index] if v.link_faces else "pecas"
            if mat.startswith("noite_") or mat.startswith("luz_") or mat.startswith("transl_"):
                continue
            co, nr = v.co, v.normal
            tapa = 0.0
            if nr.length > 1e-6 and mat not in SEM_OCLUSAO:
                base = nr.to_track_quat("Z", "Y").to_matrix()
                o = co + nr * 0.04
                for d in dirs:
                    w = base @ d
                    hit = arvore.ray_cast(o, w, dist)
                    if hit[0] is not None:
                        tapa += 1.0 - 0.6 * hit[3] / dist
                    elif w.y < -1e-4:
                        s_ = (o.y - chao_y) / -w.y
                        if 0.0 <= s_ < dist:
                            tapa += 1.0 - 0.6 * s_ / dist
            ao = 1.0 - forca * tapa / len(dirs)
            if _ehpele(mat):
                r, g, a = marco.mascara[mat](co, nr)
                v[lay] = (r, g, ao, a)
            else:
                c = v[lay]
                v[lay] = (c[0] * ao, c[1] * ao, c[2] * ao, c[3])


def preparar(marco, jogo):
    """As partes densas (coordenadas do jogo) com as máscaras, e o corpo sólido (se `jogo`)."""
    for n, *_ in marco.partes:
        O.da_folha(n)
    col = None
    if jogo:
        col = bmesh.new()
        for n, sub, ru, des, sol in marco.partes:
            if sol:
                me = bpy.data.meshes.new("_c")
                n.bm.to_mesh(me)
                col.from_mesh(me)
                bpy.data.meshes.remove(me)
        bmesh.ops.triangulate(col, faces=col.faces)
        col2 = leve(col, min(1.0, float(marco.col_alvo) / max(1, len(col.faces))))
        col.free()
        col = col2
    densas = []
    for n, sub, ru, des, sol in marco.partes:
        # (a parte que ficou vazia: os montes de areia desligados; e a `SoColisao*`, que só entra no corpo sólido: a
        # tampa da fenda, relatório §251)
        if not n.bm.faces or n.nome.startswith("SoColisao"):
            n.bm.free()
            n.bm = None
            continue
        d = denso(n.bm, sub, ru, n.nome)
        print("  %s: %d triângulos densos" % (n.nome, len(d.faces)))
        densas.append((n.nome, d, des))
        n.bm.free()
        n.bm = None
    if jogo:
        # o desbaste: o da parte, ou (com o `alvo`) a mesma razão em todas as desbastáveis até caber no alvo
        fixos = sum(len(d.faces) for _, d, des in densas if des >= 0.999)
        soltos = sum(len(d.faces) for _, d, des in densas if des < 0.999)
        razao = min(1.0, max(0.05, (marco.alvo - fixos) / max(1, soltos))) if marco.alvo else None
        for i, (nome, d, des) in enumerate(densas):
            if des < 0.999:
                d2 = leve(d, razao if razao is not None else des)
                d.free()
                densas[i] = (nome, d2, des)
    densas = [(nome, d) for nome, d, _ in densas]
    mascaras(marco, [d for _, d in densas])
    return densas, col


# ================================================================ a folha (o Cycles)

# (o `brilho` dos `noite_*` na folha, de dia: 0, como no jogo; as tocas e os sinais ficam escuros)

AMBIENTES = {
    "deserto": {"ceu": (0.86, 0.62, 0.48), "ceu_forca": 0.7, "sol": (1.0, 0.88, 0.72), "sol_forca": 4.8,
                "sol_alto": 36.0, "sol_rumo": 210.0, "chao": "aerial_sand", "chao_cor": "#a8683f", "chao_escala": 0.3,
                "exposicao": -0.35, "brilho": 0.0},
    "floresta": {"ceu": (0.3, 0.24, 0.42), "ceu_forca": 1.0, "sol": (0.95, 0.88, 1.0), "sol_forca": 5.5,
                 "sol_alto": 40.0, "sol_rumo": 205.0, "chao": "mud_forest", "chao_cor": "#4a3658", "chao_escala": 0.3,
                 "exposicao": 0.6, "brilho": 0.0},
    "alagado": {"ceu": (0.5, 0.58, 0.6), "ceu_forca": 1.0, "sol": (1.0, 0.97, 0.92), "sol_forca": 4.2,
                "sol_alto": 42.0, "sol_rumo": 150.0, "chao": "brown_mud", "chao_cor": "#5a685a", "chao_escala": 0.3,
                "agua": "#3a5864", "agua_raio": 42.0, "exposicao": 0.35, "brilho": 0.0},
    "gelo": {"ceu": (0.62, 0.72, 0.85), "ceu_forca": 1.0, "sol": (1.0, 0.95, 0.88), "sol_forca": 3.0,
             "sol_alto": 22.0, "sol_rumo": 215.0, "chao": "snow_02", "chao_cor": "#e4eaf3", "chao_escala": 0.25,
             "lago": "#8fb5d8", "lago_raio": 24.0, "exposicao": -0.5, "brilho": 0.0},
}


def _cena_base(amb):
    K.limpar_cena()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    try:
        pref = bpy.context.preferences.addons["cycles"].preferences
        pref.compute_device_type = "METAL"
        pref.get_devices()
        for d in pref.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception as e:
        print("sem GPU:", e)
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 1280, 720
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Punchy"
    sc.view_settings.exposure = amb["exposicao"]
    w = bpy.data.worlds.new("ceu")
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*amb["ceu"], 1.0)
    bg.inputs["Strength"].default_value = amb["ceu_forca"]
    sol = bpy.data.lights.new("sol", "SUN")
    sol.energy = amb["sol_forca"]
    sol.color = amb["sol"]
    sol.angle = R(2.0)
    ob = bpy.data.objects.new("sol", sol)
    sc.collection.objects.link(ob)
    ob.rotation_euler = (R(90.0 - amb["sol_alto"]), 0.0, R(amb["sol_rumo"]))
    return sc


def _plano(nome, raio, y, segs, relevo=None, furo=None):
    t = bmesh.new()
    bmesh.ops.create_grid(t, x_segments=segs, y_segments=segs, size=raio)
    if furo:
        bmesh.ops.delete(t, geom=[f for f in t.faces if f.calc_center_median().length < furo], context="FACES")
    for v in t.verts:
        x, z = v.co.x, v.co.y
        v.co = V((x, y + (relevo(x, z) if relevo else 0.0), z))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
    me = bpy.data.meshes.new(nome)
    t.to_mesh(me)
    t.free()
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob, me


def _material_chao(amb, tex, cor, escala, aspero=0.95, relevo=0.6):
    m = bpy.data.materials.new("chao_" + tex)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    co = nt.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    t = _textura(nt, co, tex, "diff", escala)
    t2 = _textura(nt, co, tex, "diff", escala * 0.13)
    ru = nt.nodes.new("ShaderNodeTexNoise")
    ru.inputs["Scale"].default_value = 0.02
    nt.links.new(co, ru.inputs["Vector"])
    nt.links.new(_mix(nt, ru.outputs["Fac"], _tingida(nt, t, tex, cor, 1.1), _tingida(nt, t2, tex, cor, 1.0)),
                 p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = aspero
    alt = _textura(nt, co, tex, "disp", escala, False)
    b = nt.nodes.new("ShaderNodeBump")
    b.inputs["Strength"].default_value = relevo
    b.inputs["Distance"].default_value = 0.08
    nt.links.new(alt.outputs["Color"], b.inputs["Height"])
    nt.links.new(b.outputs["Normal"], p.inputs["Normal"])
    return m


def _chao(amb):
    liso = max(amb.get("agua_raio", 0.0), amb.get("lago_raio", 0.0)) * 1.15

    def relevo(x, z):
        d = math.hypot(x, z)
        y = 0.15 * math.sin(x * 0.13) * math.cos(z * 0.11) * O.suave(liso, liso + 12.0, d)
        return y + O.suave(55.0, 150.0, d) * (5.0 + 4.0 * math.sin(x * 0.023 + 1.3) * math.cos(z * 0.019) +
                                              2.5 * math.sin((x + z) * 0.05)) + (RELEVO_EXTRA(x, z) if RELEVO_EXTRA else 0.0)
    ob, me = _plano("Chao", 600.0, -0.02, 220, relevo, furo=RELEVO_RAIO if RELEVO_EXTRA else None)
    mat_chao = _material_chao(amb, amb["chao"], amb["chao_cor"], amb["chao_escala"])
    me.materials.append(mat_chao)
    if RELEVO_EXTRA:
        r = RELEVO_RAIO + 8.0
        ob, me = _plano("ChaoPerto", r, -0.01, int(r * 2 / 0.3), relevo, furo=None)
        me.materials.append(mat_chao)
    if "agua" in amb:
        ob, me = _disco("Agua", amb["agua_raio"], 0.1)
        m = bpy.data.materials.new("agua")
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (*O.linear(O.rgb(amb["agua"])), 1.0)
        p.inputs["Roughness"].default_value = 0.06
        p.inputs["Alpha"].default_value = 0.88
        me.materials.append(m)
    if "lago" in amb:
        ob, me = _disco("Lago", amb["lago_raio"], 0.03)
        me.materials.append(_material_chao(amb, "marble_rock_01", amb["lago"], 0.06, aspero=0.12, relevo=0.25))


def _disco(nome, raio, y):
    """O disco de `raio` na altura `y`, com a borda torta (a água, o lago)."""
    t = bmesh.new()
    vs = []
    for k in range(72):
        a = k * math.tau / 72
        r = raio * (1.0 + 0.12 * noise.noise(V((math.cos(a) * 2.0, math.sin(a) * 2.0, 0.3))))
        vs.append(t.verts.new(V((math.cos(a) * r, y, math.sin(a) * r))))
    f = t.faces.new(vs)
    f.normal_update()
    if f.normal.y < 0:
        f.normal_flip()
    bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
    me = bpy.data.meshes.new(nome)
    t.to_mesh(me)
    t.free()
    ob = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob, me


def _sonda(pos, rumo):
    try:
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "armaduras", "recon02.glb"))
        for x in bpy.data.objects:
            if x not in antes and x.parent is None:
                x.location = K.G2B @ V((pos.x, pos.y, -pos.z))
                x.rotation_mode = "XYZ"
                x.rotation_euler = (0.0, 0.0, R(rumo))
    except Exception as e:
        print("sem sonda:", e)


def _camera(sc, de, para, lente):
    cam = bpy.data.cameras.new("cam")
    cam.lens = lente
    cam.clip_end = 1500.0
    ob = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(ob)
    de_b, para_b = K.G2B @ V(de), K.G2B @ V(para)
    ob.location = de_b
    ob.rotation_euler = (para_b - de_b).to_track_quat("-Z", "Y").to_euler()
    sc.camera = ob


def fotografar(marco, bioma, saida, prefixo, so=None):
    """As vistas do marco no Cycles: `saida/<prefixo>_<vista>.png`, as três da folha dos marcos (geral, lado,
    perto) ou só as de `so` (a `heroi`, dos lugares pequenos: de três quartos, do lado da leitura)."""
    amb = AMBIENTES[bioma]
    leitura = V((marco.leitura.x, 0.0, -marco.leitura.z))
    sp, rumo = marco.sonda
    densas, _ = preparar(marco, False)
    sc = _cena_base(amb)
    _chao(amb)
    cor_chao = amb["chao_cor"]
    mats = []
    for nome in K.MATS:
        if _ehpele(nome):
            mats.append(material_pele(nome, cor_chao))
        else:
            mats.append(material_vertices(nome, amb["brilho"] if nome.startswith("noite_") else 0.0))
    for nome, t in densas:
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)  # (cada face com o liso dela: os sinais e as placas de gelo ficam chapados)
        t.free()
        for m in mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(nome, me)
        sc.collection.objects.link(ob)
    _sonda(sp, rumo)
    os.makedirs(saida, exist_ok=True)
    tam, alto = marco.tam, marco.alto
    grande = max(tam, alto * 0.85)
    fora = V((leitura.x, 0.0, leitura.z)) if marco.fora is None else V((marco.fora[0], 0.0, -marco.fora[1]))
    fora = fora.normalized() if fora.length > 1e-3 else V((0.0, 0.0, -1.0))
    lado = V((fora.z, 0.0, -fora.x))
    vistas = {
        "geral": ((fora * 1.2 + lado * 0.9).normalized() * grande * 2.1 + V((0, grande * 1.05 + alto * 0.2, 0)),
                  V((0.0, alto * 0.28, 0.0)), 24.0),
        "lado": (lado * -grande * 2.3 + fora * tam * 0.3 + V((0, alto * 0.42, 0)), V((0.0, alto * 0.42, 0.0)),
                 26.0),
        "perto": (leitura + fora * 9.0 + lado * 5.0 + V((0, 3.0, 0)), leitura.lerp(V((0, 0, 0)), 0.45)
                  + V((0, alto * 0.3, 0)), 22.0),
    }
    d = max(tam * 1.6, alto * 1.8) + 4.0
    alvo = leitura * 0.3 + V((0.0, alto * 0.32, 0.0))
    vistas["heroi"] = (alvo + (fora + lado * 0.75).normalized() * d * 0.88 + V((0, d * 0.47, 0)), alvo, 26.0)
    for vista, (de, para, lente) in vistas.items():
        if (so is None and vista == "heroi") or (so is not None and vista not in so):
            continue
        _camera(sc, de, para, lente)
        sc.render.filepath = os.path.join(saida, "%s_%s.png" % (prefixo, vista))
        bpy.ops.render.render(write_still=True)
        print("FOTO", sc.render.filepath)


# ================================================================ o jogo


def exportar(marco, caminho):
    """O `marco.glb`: cada parte em `<nome>_alto` (desbastada, com as peles e os `noite_*`), e a `Colisao`."""
    K.limpar_cena()
    densas, col = preparar(marco, True)
    mats = []
    for nome in K.MATS:
        m = bpy.data.materials.new(nome)
        if nome in K.EMISSAO:
            m.use_nodes = True
            p = m.node_tree.nodes["Principled BSDF"]
            p.inputs["Emission Color"].default_value = (*K.EMISSAO[nome], 1.0)
            p.inputs["Emission Strength"].default_value = 1.0
        if nome.startswith("transl_"):  # (o gelo de ver através: a cor e o alfa no material, que o jogo lê)
            m.use_nodes = True
            p = m.node_tree.nodes["Principled BSDF"]
            c = O.rgb(nome[7:])
            p.inputs["Base Color"].default_value = (*O.linear(c), 1.0)
            p.inputs["Alpha"].default_value = O.ALFA.get(nome, 0.45)
            m.surface_render_method = "BLENDED"
        mats.append(m)
    obs = []
    for nome, t in densas + [("Colisao", col)]:
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        if nome == "Colisao":
            for f in t.faces:
                f.material_index = K.M_IDX["pecas"]
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)  # (cada face com o liso dela: os sinais e as placas de gelo ficam chapados)
        t.free()
        for m in mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(nome if nome == "Colisao" else nome + "_alto", me)
        bpy.context.scene.collection.objects.link(ob)
        obs.append(ob)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in obs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.gltf(filepath=caminho, export_format="GLB", use_selection=True, export_apply=False,
                              export_yup=True, export_image_format="NONE", export_vertex_color="NAME",
                              export_vertex_color_name="Col")
    for ob in obs:
        print("  %s: %d triângulos" % (ob.name, len(ob.data.polygons)))
    print("OK %s: %.0f KB" % (os.path.relpath(caminho, RAIZ), os.path.getsize(caminho) / 1024.0))
    gravar_peles()
    copiar_texturas([n for n in marco.mascara])


def folha_lote(titulo, itens, pasta, saida):
    """A folha de um lote de lugares (relatório §241): uma linha por lugar, os três caminhos lado a lado na vista
    `heroi`. `itens` = [(lugar, nome, [(caminho, nome, texto)])], as fotos `pasta/<lugar>_<caminho>_heroi.png`."""
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 560, 315
    h = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:22px;letter-spacing:1px'>%s "
         "<span style='font-size:14px;color:#9aa'>(Cycles, texturas CC0; a sonda dá a escala)</span></div>" % titulo]
    for lugar, nome, cams in itens:
        h.append("<div style='padding:12px 18px 0'><b style='font-size:20px;color:#f0b47a'>%s</b></div>" % nome)
        h.append("<div style='display:flex;gap:6px;padding:6px 18px'>")
        for k, rot, txt in cams:
            h.append("<div style='width:%dpx'><img src='file://%s/%s_%s_heroi.png' style='width:%dpx;height:%dpx;"
                     "display:block;border-radius:4px'><div style='padding:4px 2px 0;font-size:13px;line-height:1.3'>"
                     "<b style='color:#f0b47a'>%s · %s</b> <span style='color:#b8b2a6'>— %s</span></div></div>"
                     % (L, pasta, lugar, k, L, A, k, rot, txt))
        h.append("</div>")
    h.append("</body></html>")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 3 * L + 48, 56 + len(itens) * (A + 92) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


def folha(titulo, linhas, pasta, saida):
    """A folha de três caminhos (o Chrome monta): `linhas` = [(chave, nome, texto)], as fotos
    `pasta/<chave>_{geral,lado,perto}.png`."""
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 560, 315
    h = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:22px;letter-spacing:1px'>%s "
         "<span style='font-size:14px;color:#9aa'>(Cycles, texturas CC0; a sonda dá a escala)</span></div>" % titulo]
    for k, nome, txt in linhas:
        h.append("<div style='padding:10px 18px 0'><b style='font-size:19px;color:#f0b47a'>%s · %s</b> "
                 "<span style='color:#b8b2a6'>— %s</span></div>" % (k, nome, txt))
        h.append("<div style='display:flex;gap:6px;padding:6px 18px'>")
        for v, rot in (("geral", "de cima"), ("lado", "de lado"), ("perto", "no ponto de leitura")):
            h.append("<div style='position:relative'><img src='file://%s/%s_%s.png' style='width:%dpx;height:%dpx;"
                     "display:block;border-radius:4px'><div style='position:absolute;left:8px;bottom:6px;"
                     "font-size:13px;color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>" % (pasta, k, v, L, A, rot))
        h.append("</div>")
    h.append("</body></html>")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 3 * L + 48, 56 + len(linhas) * (A + 46) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)
