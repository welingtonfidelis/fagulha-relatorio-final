#!/usr/bin/env python3
"""O ícone do jogo (relatório §228): o caminho C da folha (`tools/rascunhos_icone.py`), o emblema da missão.

Grava dois SVG em assets/ui/ e os PNG pela própria Godot (`tools/svg_png.gd`, sem programa de fora):
- icone.svg / icone.png (512 px): o ícone do projeto (a janela no Linux e no Windows), quadrado de cantos redondos
  ocupando tudo;
- icone_mac.svg / icone_mac.png (1024 px): o do Mac, com a margem que o Dock espera (o desenho em 824 de 1024).

    python3 tools/icone_jogo.py
"""
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)
UI = os.path.join(RAIZ, "assets", "ui")

LARANJA = "#dd7631"
CIANO = "#58d6ff"
TRACO = "#f1ece2"
CANTO = 114


def desenho():
    """O emblema, num quadro de 512: o campo azul-noite, o anel laranja, o planeta em arco, a sonda em traço e a
    mente em órbita (o mesmo da folha)."""
    return f"""
<defs>
  <radialGradient id='campo' cx='0.5' cy='0.42' r='0.6'>
    <stop offset='0' stop-color='#22364d'/><stop offset='1' stop-color='#0f1a28'/>
  </radialGradient>
  <clipPath id='disco'><circle cx='256' cy='256' r='176'/></clipPath>
  <clipPath id='quadro'><rect x='0' y='0' width='512' height='512' rx='{CANTO}'/></clipPath>
</defs>
<g clip-path='url(#quadro)'>
  <rect width='512' height='512' fill='#121820'/>
  <circle cx='256' cy='256' r='212' fill='{LARANJA}'/>
  <circle cx='256' cy='256' r='190' fill='#121820'/>
  <circle cx='256' cy='256' r='176' fill='url(#campo)'/>
  <g clip-path='url(#disco)'>
    <circle cx='256' cy='620' r='300' fill='#c8643a'/>
    <circle cx='256' cy='628' r='300' fill='#a24c32'/>
    <circle cx='150' cy='150' r='2.5' fill='#fff' opacity='0.8'/><circle cx='330' cy='120' r='2' fill='#fff' opacity='0.7'/>
    <circle cx='372' cy='210' r='2.5' fill='#fff' opacity='0.6'/><circle cx='120' cy='245' r='2' fill='#fff' opacity='0.6'/>
  </g>
  <ellipse cx='256' cy='232' rx='150' ry='54' fill='none' stroke='{CIANO}' stroke-width='5' stroke-dasharray='14 12'
    opacity='0.8' transform='rotate(-14 256 232)'/>
  <g fill='none' stroke='{TRACO}' stroke-width='15' stroke-linecap='round' stroke-linejoin='round'>
    <rect x='196' y='246' width='120' height='58' rx='10'/>
    <path d='M214 304 L176 372 M256 304 L256 378 M298 304 L336 372'/>
    <path d='M228 246 L228 222'/>
  </g>
  <circle cx='388' cy='196' r='24' fill='#20242b' stroke='{TRACO}' stroke-width='6'/>
  <circle cx='388' cy='196' r='11' fill='{CIANO}'/>
</g>"""


def svg(lado, margem):
    """O desenho de 512 posto num quadro de `lado`, com `margem` em volta (a escala vem do `lado`)."""
    k = (lado - 2 * margem) / 512.0
    return (f"<svg width='{lado}' height='{lado}' viewBox='0 0 {lado} {lado}' xmlns='http://www.w3.org/2000/svg'>"
            f"<g transform='translate({margem} {margem}) scale({k:.6f})'>{desenho()}</g></svg>\n")


def main():
    pares = [("icone", 512, 0), ("icone_mac", 1024, 100)]
    for nome, lado, margem in pares:
        with open(os.path.join(UI, nome + ".svg"), "w") as f:
            f.write(svg(lado, margem))
    args = []
    for nome, _lado, _m in pares:
        args += [f"res://assets/ui/{nome}.svg", f"res://assets/ui/{nome}.png"]
    subprocess.run(["godot", "--headless", "--path", RAIZ, "--script", "res://tools/svg_png.gd", "--"] + args, check=True)
    for nome, _l, _m in pares:
        print("ICONE", os.path.join(UI, nome + ".png"))


if __name__ == "__main__":
    main()
