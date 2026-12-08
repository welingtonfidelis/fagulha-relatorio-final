#!/usr/bin/env python3
"""A folha de contato das telas (a fase visual dos menus e do HUD, docs/VISUAL-HUD.md): todas as fotos de
tools/capturas/telas/ numa página só, em grupos (os menus da órbita, a descida, o jogo e as partes do HUD), cada uma
com o nome embaixo. As fotos vêm de `bash tools/fotos_telas.sh`.

Saída: tools/capturas/telas_folha.png. Rodar: python3 tools/folha_telas.py
"""
import glob
import os
import subprocess

import proposta_sonda as ps

AQUI = os.path.dirname(os.path.abspath(__file__))
TELAS = os.path.join(AQUI, "capturas", "telas")
SAIDA = os.path.join(AQUI, "capturas", "telas_folha")

GRUPOS = (
    ("menu_", "Os menus da órbita", 560),
    ("descida_", "A descida (a tela de carga)", 560),
    ("jogo_", "O jogo: o HUD e as telas de dentro", 560),
    ("hud_", "As partes do HUD (recortes da tela da luta, no tamanho real)", None),
)


def rotulo(arq):
    nome = os.path.splitext(os.path.basename(arq))[0]
    partes = nome.split("_")
    return "%s · %s" % (partes[1], " ".join(partes[2:]))


def main():
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#16191e;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2440px}h1{font-size:34px;margin:28px 32px 4px}'
            'h2{font-size:24px;color:#f0a060;margin:26px 32px 12px}.sub{color:#a8acb3;font-size:17px;margin:0 32px 8px}'
            '.grade{display:flex;flex-wrap:wrap;gap:22px 20px;margin:0 32px}.q{display:flex;flex-direction:column}'
            '.q img{border:1px solid #333a44;border-radius:4px}.q span{font-size:15px;color:#b9bdc4;margin-top:6px}'
            '</style></head><body><h1>As telas do jogo, uma a uma</h1>'
            '<div class="sub">Para analisar e refazer os menus e o HUD. Cada foto está inteira em '
            'tools/capturas/telas/ com o mesmo nome.</div>']
    alto = 140
    for prefixo, titulo, largura in GRUPOS:
        arqs = sorted(glob.glob(os.path.join(TELAS, prefixo + "*.png")))
        if not arqs:
            continue
        html.append("<h2>%s</h2><div class=\"grade\">" % titulo)
        linha_x, linha_h = 0, 0
        for a in arqs:
            w, h = tamanho(a)
            if largura:
                h = round(h * largura / w)
                w = largura
            if linha_x + w > 2376:
                alto += linha_h + 50
                linha_x, linha_h = 0, 0
            linha_x += w + 20
            linha_h = max(linha_h, h)
            html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                "file://" + a, w, h, rotulo(a)))
        alto += linha_h + 50 + 70
        html.append("</div>")
    html.append("</body></html>")
    caminho = SAIDA + ".html"
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = SAIDA + ".png"
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2440,%d" % (alto + 40),
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def tamanho(arq):
    """Largura e altura de um PNG, lidas do cabeçalho."""
    with open(arq, "rb") as f:
        cab = f.read(24)
    return int.from_bytes(cab[16:20], "big"), int.from_bytes(cab[20:24], "big")


if __name__ == "__main__":
    main()
