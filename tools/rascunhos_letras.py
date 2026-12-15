#!/usr/bin/env python3
"""Folha das letras do jogo (relatório §324): a letra da Godot de hoje e as três letras livres baixadas (OFL, em
`assets/ui/letras/`), nas telas do próprio jogo.

O OK dele para baixar (2026-12-14): "pode baixar". As fotos são do jogo com cada letra (`Letras.aplicar`, que troca
o `ThemeDB.fallback_font`, de onde todas as telas tiram a letra):

    godot --path . -- --foto-ajustes --letra=<nome>
    godot --path . -- --foto-sonda --telas --bioma=floresta --semente=12 --letra=<nome>

com `<nome>` em padrao, exo2, barlow e rajdhani, cada uma copiada para `tools/capturas/rascunhos_letras/<nome>/`.
Aqui só se recortam quatro telas (o menu da órbita, os avisos da partida, o fim e o card do conserto) e se juntam
numa folha, uma letra por linha.

    python3 tools/rascunhos_letras.py

Saída: tools/capturas/rascunhos_letras/folha_letras.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_letras")

LETRAS = [
    ("padrao", "Hoje", "a letra da Godot"),
    ("exo2", "A · Exo 2", "técnica, de cantos quadrados; a que a 1ª rodada do HUD propunha para o caminho C (VISUAL-HUD §5)"),
    ("barlow", "B · Barlow Semi Condensed", "estreita e limpa, de placa e painel; da família proposta para o caminho A (VISUAL-HUD §5)"),
    ("rajdhani", "C · Rajdhani", "estreita e quadrada, de ficção científica; uma sugestão nova"),
]
# (arquivo, x, y, largura, altura), na tela de 1600 × 900
CORTES = [
    ("ajustes_0_menu_100.png", 90, 190, 610, 510, "o menu da órbita"),
    ("jogo_11_hud_avisos.png", 10, 30, 495, 400, "os avisos da partida"),
    ("jogo_18_fim_vitoria.png", 440, 95, 740, 425, "o fim do planeta"),
    ("jogo_04_menu_conserto_melhorias.png", 1145, 145, 420, 460, "o card da oficina"),
]
ALTO = 300  # a altura de cada recorte na folha
W = 1880


def corte(nome, arq, x, y, w, h):
    k = ALTO / h
    return (f'<div class="c" style="width:{w * k:.0f}px;height:{ALTO}px;background-image:url({nome}/{arq});'
            f'background-size:{1600 * k:.0f}px {900 * k:.0f}px;background-position:-{x * k:.0f}px -{y * k:.0f}px"></div>')


def main():
    linhas = []
    for nome, titulo, desc in LETRAS:
        cs = "".join(corte(nome, *c[:5]) for c in CORTES)
        linhas.append(f'<div class="l"><div class="n"><h2>{titulo}</h2><p>{desc}</p></div>{cs}</div>')
    rotulos = "".join(f'<div class="r" style="width:{c[3] * ALTO / c[4]:.0f}px">{c[5]}</div>' for c in CORTES)
    html = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>*{{margin:0;padding:0;box-sizing:border-box}}
body{{background:{FUNDO};color:{TEXTO};font-family:'Avenir Next';padding:34px 30px}}
h1{{font-size:34px;font-weight:600}}h1 span{{color:{LARANJA}}}
.sub{{font-size:17px;color:{CINZA};margin:6px 0 22px}}
.l{{display:flex;gap:14px;align-items:center;margin-bottom:22px}}
.n{{width:230px;flex:none}}h2{{font-size:22px;font-weight:600}}.n p{{font-size:14px;color:{CINZA};margin-top:6px}}
.c{{flex:none;border-radius:6px;border:1px solid #2c323b;background-repeat:no-repeat}}
.rs{{display:flex;gap:14px;margin:0 0 10px 244px}}.r{{flex:none;font-size:14px;color:{CINZA}}}
</style></head><body><h1>As letras do jogo <span>· fotos do jogo com cada uma</span></h1>
<p class="sub">As três são livres (OFL) e vieram do Google Fonts; o que uma letra não tem (setas, símbolos) cai na da
Godot. Todas no seminegrito, o peso da de hoje.</p><div class="rs">{rotulos}</div>{"".join(linhas)}</body></html>"""
    base = os.path.join(SAIDA, "folha_letras")
    with open(base + ".html", "w") as arq:
        arq.write(html)
    foto(base + ".html", base + ".png", W, 120 + 130 + len(LETRAS) * (ALTO + 22))
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
