#!/usr/bin/env python3
"""Folha 2D da mira da sonda (relatório §194): três caminhos, para ele escolher antes de ir ao jogo.

O retorno dele (2026-12-09):

> só essa bolinha no centro da tela ficou ruim de identificar a mira, alguma ideia?

Hoje a mira é um ponto branco de 2 px com uma sombra de 3,4 px (`HudTeste._desenhar_mira`), e em volta, a 40 px, o
arco do calor das metralhadoras e o da carga do canhão (`HudJogo._mira`), que só aparecem com o calor ou com o
canhão. No chão claro do deserto o ponto some.

Os três caminhos mantêm os arcos de hoje e a regra do HUD limpo (só forma, sem texto). Todos ganham a borda escura
em volta do traço branco, que é o que segura a leitura em chão claro e escuro. Cada um mostra quatro estados no
tamanho real do jogo (1600×900): no deserto de dia, de noite, sobre um inseto (a mira avisa que o tiro pega) e no
acerto. Os fundos são fotos do jogo sem a mira (`--sem-mira`), recortadas em volta do meio.

- A. Cruz aberta: quatro traços com o meio livre e o ponto. Sobre o inseto os traços fecham e ficam laranja; no
  acerto, quatro riscos em X piscam.
- B. Anel: um anel fino com o ponto. Sobre o inseto o anel fecha e fica vermelho, com quatro cantos de trava; no
  acerto, o anel pulsa para fora.
- C. Tripé: três traços a 120°, como as pernas da sonda, e o ponto. Sobre o inseto os traços giram e apontam para o
  meio, laranja; no acerto, o ponto vira um losango.

    python3 tools/rascunhos_mira.py

Saída em tools/capturas/rascunhos_mira/: folha.png (e o html).
"""
import math
import os

from rascunhos_hud import CHROME, foto  # noqa: F401  (o Chrome sem janela, como as outras folhas)

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_mira")
FUNDOS = os.path.join(SAIDA, "fundos")

BR = "#f4f1ea"  # o branco do HUD
LAR = "#ff9e4d"  # o laranja (HudJogo.LAR)
VER = "#ff4d38"  # o vermelho (HudJogo.VER)
SOMBRA = "rgba(0,0,0,.55)"
MIRA_R = 40  # os arcos de hoje
TW, TH = 360, 240  # cada quadro, em pixels do jogo (1:1)

# os fundos: (arquivo em FUNDOS, o ponto do jogo no meio do recorte, o nome)
CENAS = [
    ("dia.png", (800, 470), "deserto de dia"),
    ("noite.png", (800, 430), "de noite"),
    ("luta.png", (566, 468), "sobre um inseto"),
    ("luta.png", (566, 468), "acerto"),
]


def traco(x1, y1, x2, y2, cor, w=2.2):
    return (f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{SOMBRA}" stroke-width="{w + 2.6}" stroke-linecap="round"/>'
            f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{cor}" stroke-width="{w}" stroke-linecap="round"/>')


def ponto(cx, cy, cor, r=2.2):
    return f'<circle cx="{cx}" cy="{cy}" r="{r + 1.5}" fill="{SOMBRA}"/><circle cx="{cx}" cy="{cy}" r="{r}" fill="{cor}"/>'


def anel(cx, cy, r, cor, w=1.8):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{SOMBRA}" stroke-width="{w + 2.6}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{cor}" stroke-width="{w}"/>')


def arco(cx, cy, r, de, ate, cor, w=3.0, a=1.0):
    """O arco da mira de hoje: de `de` a `ate` graus, 0 à direita, no sentido do relógio."""
    a0, a1 = math.radians(de), math.radians(ate)
    x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    grande = 1 if abs(ate - de) > 180 else 0
    varre = 1 if ate > de else 0
    d = f"M{x0:.1f},{y0:.1f} A{r},{r} 0 {grande},{varre} {x1:.1f},{y1:.1f}"
    return (f'<path d="{d}" fill="none" stroke="rgba(0,0,0,{0.3 * a})" stroke-width="{w + 2}"/>'
            f'<path d="{d}" fill="none" stroke="{cor}" stroke-opacity="{a}" stroke-width="{w}"/>')


def arcos_de_hoje(cx, cy, calor):
    """O calor (à direita, de -40° a 40°) e a carga do canhão (à esquerda), como no jogo."""
    s = arco(cx, cy, MIRA_R, -40, 40, BR, a=0.22)
    if calor > 0:
        s += arco(cx, cy, MIRA_R, 40 - 80 * calor, 40, LAR)
    s += arco(cx, cy, MIRA_R, 140, 220, BR, a=0.22) + arco(cx, cy, MIRA_R, 140, 220, BR, a=0.95)
    return s


def mira_a(cx, cy, estado):
    cor = LAR if estado in ("alvo", "acerto") else BR
    vao, comp = (3.5, 6.5) if estado in ("alvo", "acerto") else (5.5, 7.5)
    s = ""
    for ang in (0, 90, 180, 270):
        a = math.radians(ang)
        s += traco(cx + math.cos(a) * vao, cy + math.sin(a) * vao, cx + math.cos(a) * (vao + comp),
                   cy + math.sin(a) * (vao + comp), cor)
    s += ponto(cx, cy, cor, 1.8)
    if estado == "acerto":
        for ang in (45, 135, 225, 315):
            a = math.radians(ang)
            s += traco(cx + math.cos(a) * 10, cy + math.sin(a) * 10, cx + math.cos(a) * 17, cy + math.sin(a) * 17, BR, 2.0)
    return s


def mira_b(cx, cy, estado):
    if estado == "normal":
        return anel(cx, cy, 10, BR) + ponto(cx, cy, BR)
    s = anel(cx, cy, 7.5, VER, 2.2) + ponto(cx, cy, VER)
    for ang in (45, 135, 225, 315):  # os cantos da trava
        a = math.radians(ang)
        px, py = cx + math.cos(a) * 13, cy + math.sin(a) * 13
        dx, dy = math.copysign(5, math.cos(a)), math.copysign(5, math.sin(a))
        s += traco(px, py, px - dx, py, VER, 2.0) + traco(px, py, px, py - dy, VER, 2.0)
    if estado == "acerto":
        s += anel(cx, cy, 17, BR, 1.4)
    return s


def mira_c(cx, cy, estado):
    alvo = estado in ("alvo", "acerto")
    cor = LAR if alvo else BR
    s = ""
    for ang in (90, 210, 330):  # para baixo e para os lados de cima: as pernas da sonda
        a = math.radians(ang)
        r0, r1 = (5.0, 12.0) if alvo else (6.5, 14.0)
        giro = math.radians(14 if alvo else 0)
        x0, y0 = cx + math.cos(a) * r0, cy + math.sin(a) * r0
        x1, y1 = cx + math.cos(a + giro) * r1, cy + math.sin(a + giro) * r1
        s += traco(x0, y0, x1, y1, cor, 2.4)
    if estado == "acerto":
        d = 5.5
        s += (f'<polygon points="{cx},{cy - d} {cx + d},{cy} {cx},{cy + d} {cx - d},{cy}" fill="{BR}" stroke="{SOMBRA}" stroke-width="2"/>')
    else:
        s += ponto(cx, cy, cor, 2.0)
    return s


def mira_hoje(cx, cy, estado):
    return f'<circle cx="{cx}" cy="{cy}" r="3.4" fill="rgba(0,0,0,.45)"/><circle cx="{cx}" cy="{cy}" r="2" fill="#f4f1ea"/>'


CAMINHOS = [
    ("hoje", "Hoje", "o ponto de 2 px", mira_hoje),
    ("a", "A. Cruz aberta", "quatro traços com o meio livre; sobre o inseto fecham e ficam laranja; no acerto, um X pisca", mira_a),
    ("b", "B. Anel", "um anel fino; sobre o inseto ele fecha, fica vermelho e ganha os cantos da trava; no acerto, pulsa", mira_b),
    ("c", "C. Tripé", "três traços como as pernas da sonda; sobre o inseto giram para o meio; no acerto, o ponto vira losango", mira_c),
]
ESTADOS = ["normal", "normal", "alvo", "acerto"]


def quadro(fundo, ponto_jogo, desenho, estado, calor):
    url = "file://" + os.path.join(FUNDOS, fundo)
    px, py = ponto_jogo
    cx, cy = TW / 2, TH / 2
    svg = (f'<svg width="{TW}" height="{TH}" viewBox="0 0 {TW} {TH}" style="position:absolute;left:0;top:0">'
           f'{arcos_de_hoje(cx, cy, calor)}{desenho(cx, cy, estado)}</svg>')
    return (f'<div class="q" style="background:url({url}) {-(px - TW / 2)}px {-(py - TH / 2)}px / 1600px 900px no-repeat">'
            f'{svg}</div>')


def grande(desenho, estado):
    """A forma de perto (3x), num cinza neutro."""
    s = 3.0
    svg = (f'<svg width="{TW * 0.5}" height="{TH}" viewBox="0 0 {TW * 0.5 / s} {TH / s}">'
           f'{desenho(TW * 0.25 / s, TH * 0.5 / s, estado)}</svg>')
    return f'<div class="z">{svg}</div>'


def main():
    os.makedirs(SAIDA, exist_ok=True)
    linhas = []
    for chave, nome, texto, desenho in CAMINHOS:
        qs = "".join(quadro(f, p, desenho, e, 0.55 if i == 2 else 0.0) for i, ((f, p, _), e) in enumerate(zip(CENAS, ESTADOS)))
        linhas.append(f'<div class="linha"><div class="rot"><b>{nome}</b><span>{texto}</span></div>'
                      f'{grande(desenho, "normal")}{qs}</div>')
    topo = "".join(f'<div class="cab">{c[2]}</div>' for c in CENAS)
    html = f"""<!DOCTYPE html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0;padding:0}}
body{{background:#15171a;color:{BR};font-family:'Avenir Next',sans-serif;padding:28px 30px}}
h1{{font-size:26px;font-weight:600;margin-bottom:4px}}
p.sub{{font-size:15px;color:rgba(244,241,234,.7);margin-bottom:18px}}
.linha{{display:flex;gap:10px;align-items:center;margin-bottom:14px}}
.rot{{width:210px;display:flex;flex-direction:column;gap:6px}}
.rot b{{font-size:20px}} .rot span{{font-size:13px;color:rgba(244,241,234,.72);line-height:1.35}}
.z{{width:{TW * 0.5}px;height:{TH}px;background:#5b5e63;display:flex;align-items:center;justify-content:center}}
.q{{position:relative;width:{TW}px;height:{TH}px;overflow:hidden}}
.cabs{{display:flex;gap:10px;margin-left:{210 + 10 + TW * 0.5 + 10}px;margin-bottom:6px}}
.cab{{width:{TW}px;font-size:14px;color:rgba(244,241,234,.75)}}
.cab0{{position:absolute}}
</style></head><body>
<h1>A mira da sonda: três caminhos</h1>
<p class="sub">No tamanho do jogo (1600×900). Os arcos do calor e do canhão continuam como hoje. À esquerda, a forma de perto.</p>
<div class="cabs">{topo}</div>
{"".join(linhas)}
</body></html>"""
    caminho = os.path.join(SAIDA, "folha.html")
    with open(caminho, "w") as f:
        f.write(html)
    largura = 30 * 2 + 210 + 10 + int(TW * 0.5) + 10 + 4 * TW + 3 * 10
    altura = 28 + 40 + 40 + 30 + len(CAMINHOS) * (TH + 14) + 20
    foto(caminho, os.path.join(SAIDA, "folha.png"), largura, altura)
    print("FOLHA", os.path.join(SAIDA, "folha.png"))


if __name__ == "__main__":
    main()
