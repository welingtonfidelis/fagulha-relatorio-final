"""O chão em alta (relatório §244): as texturas de foto (CC0, Poly Haven, em tools/texturas) passadas para o formato
do Terrain3D, quatro por bioma:

    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/chao_alta.py

Grava em assets/chao/<bioma>/:
- <camada>_albedo.webp: a cor quase sem tinta (o mapa de cor do planeta pinta por cima, como no chão antigo), com o
  brilho médio do chão antigo e o desenho da foto; a altura (o `disp`) vai no alfa, para a mistura pela altura;
- <camada>_normal.webp: a normal (OpenGL, verde para cima) e, no alfa, a aspereza.
E escreve scripts/mundo/chao_alto.gd (`ChaoAlto.D`): as camadas de cada bioma, com o tamanho de cada textura.

As camadas: `plano` (o chão de sempre), `mancha` (as manchas grandes do mapa de cor), `cascalho` (pedrinhas, raízes,
o que junta nas beiras) e `rocha` (as encostas). Quem escolhe onde vai cada uma é o `Mundo.textura`.
"""

import os
import bpy
import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEX = os.path.join(RAIZ, "tools", "texturas")
SAI = os.path.join(RAIZ, "assets", "chao")
LADO = 1024
QUALIDADE = 90
LUM = np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)

# camada: (textura, tamanho no chão em m, tinta da foto que fica (0 cinza, 1 a foto), contraste, brilho médio)
# o tamanho é o da foto (Poly Haven) aumentado: o planeta é outro, e a repetição some
CAMADAS = ("plano", "mancha", "cascalho", "rocha")
CHAO = {
    "deserto": {
        "plano": ("sand_01", 3.0, 0.3, 1.0, 0.8),
        "mancha": ("mud_cracked_dry_03", 3.2, 0.3, 1.1, 0.78),
        "cascalho": ("dry_ground_rocks", 5.0, 0.35, 1.0, 0.76),
        "rocha": ("tiger_rock", 6.0, 0.3, 1.1, 0.72),
    },
    "gelo": {
        "plano": ("snow_02", 3.5, 0.15, 1.0, 0.84),
        "mancha": ("snow_03", 3.0, 0.15, 1.0, 0.82),
        "cascalho": ("rocks_ground_02", 3.5, 0.2, 1.0, 0.72),
        "rocha": ("rock_face_04", 5.0, 0.2, 1.1, 0.7),
    },
    "floresta": {
        "plano": ("forest_ground_04", 4.5, 0.3, 1.0, 0.76),
        "mancha": ("forest_leaves_04", 2.6, 0.3, 1.0, 0.76),
        "cascalho": ("roots", 3.0, 0.3, 1.1, 0.72),
        "rocha": ("mossy_rock", 5.0, 0.3, 1.0, 0.7),
    },
    "alagado": {
        "plano": ("brown_mud_02", 2.6, 0.3, 1.0, 0.76),
        "mancha": ("brown_mud_03", 2.6, 0.3, 1.1, 0.74),
        "cascalho": ("river_small_rocks", 4.0, 0.35, 1.0, 0.74),
        "rocha": ("rock_ground", 3.5, 0.3, 1.0, 0.7),
    },
}


def ler(nome, mapa):
    caminho = os.path.join(TEX, nome, "%s_%s_1k.jpg" % (nome, mapa))
    im = bpy.data.images.load(caminho)
    im.colorspace_settings.name = "Non-Color"
    if tuple(im.size) != (LADO, LADO):
        im.scale(LADO, LADO)
    a = np.array(im.pixels[:], dtype=np.float32).reshape(LADO, LADO, 4)
    bpy.data.images.remove(im)
    return a


def gravar(px, caminho):
    im = bpy.data.images.new(os.path.basename(caminho), LADO, LADO, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels[:] = np.clip(px, 0.0, 1.0).astype(np.float32).ravel()
    im.file_format = "WEBP"
    im.save(filepath=caminho, quality=QUALIDADE)
    bpy.data.images.remove(im)


def esticar(x, baixo=2.0, alto=98.0):
    a, b = np.percentile(x, [baixo, alto])
    return np.clip((x - a) / max(b - a, 1e-4), 0.0, 1.0)


def camada(nome, tinta, contraste, media):
    cor = ler(nome, "diff")[..., :3]
    lum = cor @ LUM
    m = float(lum.mean())
    # o desenho em volta da média, com o contraste; a tinta da foto (o tom de cada pedrinha) quase toda tirada
    x = np.power(np.maximum(lum / m, 1e-4), contraste)
    y = media * x
    # o claro demais dobra devagar antes de 1 (sem estourar em branco chapado)
    y = np.where(y > 0.9, 0.9 + 0.1 * np.tanh((y - 0.9) / 0.1), y)
    croma = cor / np.maximum(lum, 1e-4)[..., None]
    croma = croma / np.maximum(croma.reshape(-1, 3).mean(0), 1e-4)  # a tinta média da foto sai (o planeta pinta)
    rgb = y[..., None] * (1.0 + (croma - 1.0) * tinta)
    altura = esticar(ler(nome, "disp")[..., 0])
    albedo = np.concatenate([rgb, (0.05 + 0.95 * altura)[..., None]], axis=-1)
    nor = ler(nome, "nor_gl")[..., :3]
    aspero = ler(nome, "rough")[..., 0]
    normal = np.concatenate([nor, aspero[..., None]], axis=-1)
    # (as imagens do Blender começam embaixo; a textura do jogo, em cima: tanto faz, que repete, mas fica igual à foto)
    return albedo[::-1], normal[::-1], float(lum.std() / m)


def main():
    linhas = []
    for bioma, cs in CHAO.items():
        pasta = os.path.join(SAI, bioma)
        os.makedirs(pasta, exist_ok=True)
        campos = []
        for c in CAMADAS:
            nome, tam, tinta, contraste, media = cs[c]
            albedo, normal, desvio = camada(nome, tinta, contraste, media)
            gravar(albedo, os.path.join(pasta, "%s_albedo.webp" % c))
            gravar(normal, os.path.join(pasta, "%s_normal.webp" % c))
            print("CHAO: %s/%s = %s (%.1f m, desvio %.2f)" % (bioma, c, nome, tam, desvio))
            campos.append('["%s", "%s", %.3f]' % (c, nome, 1.0 / tam))
        linhas.append('\t"%s": [%s],' % (bioma, ", ".join(campos)))
    gd = os.path.join(RAIZ, "scripts", "mundo", "chao_alto.gd")
    with open(gd, "w", encoding="utf-8") as f:
        f.write("class_name ChaoAlto\n")
        f.write("## Feito por tools/chao_alta.py (relatório §244): as camadas do chão de cada bioma, na ordem do Terrain3D\n")
        f.write("## (0 plano, 1 mancha, 2 cascalho, 3 rocha): [camada, textura de origem, uv_scale (1 / metros)]. As imagens\n")
        f.write("## em assets/chao/<bioma>/<camada>_albedo.webp e _normal.webp.\n\n")
        f.write("const D := {\n")
        f.write("\n".join(linhas) + "\n")
        f.write("}\n")
    print("CHAO OK")


main()
