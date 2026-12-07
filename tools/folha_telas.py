#!/usr/bin/env python3
"""A folha de contato das telas (doc §134): as fotos de tools/capturas/telas/*.png em miniatura, numa grade com o
nome de cada uma, para ele ver todas de uma vez antes de desenhar os menus novos.

Com `robo`, as do `--foto-robo` (tools/capturas/robo/, robo_folha.png); com `missao`, as do `--foto-missao`
(tools/capturas/missao/, missao_folha.png); com `sonda`, as do `--foto-sonda` (tools/capturas/sonda/, sonda_folha.png). Rodar depois do `--foto-telas` (e do tools/fotos_telas.sh, que junta a órbita e os ajustes):
python3 tools/folha_telas.py. Sai em tools/capturas/telas_folha.png (e .svg). Usa o `sips` do macOS para as
miniaturas.
"""
import base64
import glob
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rascunhos_2d import SAIDA, Folha, salvar  # noqa: E402

COLUNAS = 4
LARG = 460
ALTO = round(LARG * 9 / 16)


def miniatura(caminho, pasta):
    saida = os.path.join(pasta, os.path.basename(caminho))
    subprocess.run(["sips", "-Z", str(LARG * 2), caminho, "--out", saida], check=True, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    with open(saida, "rb") as f:
        return "data:image/png;base64," + base64.b64encode(f.read()).decode()


def folha_telas(pasta="telas", titulo="As telas e o HUD de hoje",
                frase="Para o rascunho dos menus novos. Cada uma em tamanho cheio em tools/capturas/telas/."):
    fotos = sorted(glob.glob(os.path.join(SAIDA, pasta, "*.png")))
    linhas = (len(fotos) + COLUNAS - 1) // COLUNAS
    passo_x, passo_y = LARG + 24, ALTO + 44
    f = Folha(40 + COLUNAS * passo_x, 110 + linhas * passo_y)
    f.texto(40, 50, "%s · %d fotos" % (titulo, len(fotos)), 30, "#f2f0ea", "bold")
    f.texto(40, 80, frase, 16, "#a9adb6")
    with tempfile.TemporaryDirectory() as tmp:
        for i, caminho in enumerate(fotos):
            x = 40 + (i % COLUNAS) * passo_x
            y = 104 + (i // COLUNAS) * passo_y
            f.add(f'<image x="{x}" y="{y}" width="{LARG}" height="{ALTO}" href="{miniatura(caminho, tmp)}"/>')
            f.add(f'<rect x="{x}" y="{y}" width="{LARG}" height="{ALTO}" fill="none" stroke="#3a3d45" '
                  f'stroke-width="1.5"/>')
            nome = os.path.splitext(os.path.basename(caminho))[0].replace("_", " ")
            f.texto(x, y + ALTO + 22, nome, 15, "#d6d8dd")
    return f


if __name__ == "__main__":
    if sys.argv[1:] == ["robo"]:
        salvar(folha_telas("robo", "O RECON-01 no jogo", "O robô pelo rascunho dele (doc §136). Cada uma em "
                           "tamanho cheio em tools/capturas/robo/."), "robo_folha")
    elif sys.argv[1:] == ["sonda"]:
        salvar(folha_telas("sonda", "A sonda: o ciclo em cinza", "As etapas P1, P1.1 e P2 (relatório §149 a §151). Cada uma em "
                           "tamanho cheio em tools/capturas/sonda/."), "sonda_folha")
    elif sys.argv[1:] == ["missao"]:
        salvar(folha_telas("missao", "A missão da defesa do posto", "A etapa M1 em cinza (relatório §147). Cada uma em "
                           "tamanho cheio em tools/capturas/missao/."), "missao_folha")
    else:
        salvar(folha_telas(), "telas_folha")
