#!/usr/bin/env python3
"""Folha 2D das bolinhas do marcador do estudo (relatório §322): três caminhos para o nível e as ondas.

O que ele notou (2026-12-14): "quando chego em um local pra estudar tem 2 bolinhas em baixo do marcador, mas quando
inicio o estudo as bolinhas mudam. achei que a bolinha que via antes da pesquisa representava a dificuldade". Hoje,
antes do estudo, as bolinhas embaixo do anel são o nível do lugar; no estudo, as mesmas bolinhas viram as ondas.
A ideia dele: "colocar a contagem de ondas na curva de cima do marcador e nivel na de baixo" (o caminho 1), mais duas
sugestões. Os fundos são fotos do jogo (o bot `--foto-sonda --rascunho-ondas`): uma boca de magma de nível 2 na
floresta, antes e no meio do estudo; os marcadores são desenhados por cima nas medidas do jogo (o anel de 36 px numa
tela de 1600 × 900), num recorte ampliado.

    python3 tools/rascunhos_ondas.py

Saída: tools/capturas/rascunhos_ondas/folha_ondas.png (+ .html).
"""
import math
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CINZA, FUNDO, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_ondas")

W = 1700
ALTURA = 1830
BRANCO = "#f4f1ea"
CIANO = "#6fe0ff"
VER = "#ff5248"
NIVEIS = ["#b3ffb3", "#f2e58c", "#ff9e40", "#ff4d38", "#ff4d38"]  # TelaSonda.NIVEIS
ANEL = 36.0
C = (781.0, 339.0)  # o meio do anel na foto (o bot imprime)
RECORTE = (631, 240, 300, 169)  # x, y, largura, altura em px do jogo
MEDIA = 18.5  # s entre ondas (ModoSonda.ONDA_A_CADA)
PRIMEIRA = 8.0
TEMPO = [60, 90, 120, 150, 180]


def previstas(nivel):
    return 1 + math.floor(max(0.0, TEMPO[nivel - 1] - PRIMEIRA) / MEDIA)


def _p(c, r, graus):
    a = math.radians(graus)
    return c[0] + r * math.cos(a), c[1] + r * math.sin(a)


def _arco(c, r, a0, a1, cor, larg):
    x0, y0 = _p(c, r, a0)
    x1, y1 = _p(c, r, a1)
    grande = 1 if (a1 - a0) > 180 else 0
    return (f"<path d='M{x0:.1f} {y0:.1f} A{r} {r} 0 {grande} 1 {x1:.1f} {y1:.1f}' fill='none' stroke='{cor}' "
            f"stroke-width='{larg}' stroke-linecap='round'/>")


def _anel(c, q):
    """O anel de hoje (`TelaSonda._anel`): o contorno claro e o azul que enche de cima, no sentido do relógio."""
    s = (f"<circle cx='{c[0]}' cy='{c[1]}' r='{ANEL}' fill='none' stroke='rgba(0,0,0,.25)' stroke-width='4.5'/>"
         f"<circle cx='{c[0]}' cy='{c[1]}' r='{ANEL}' fill='none' stroke='rgba(244,241,234,.18)' stroke-width='2.5'/>")
    if q > 0.002:
        s += _arco(c, ANEL, -90, -90 + 360 * q, CIANO, 2.5)
    return s


def _ponto(x, y, r, cor, vazio=False, borda=False):
    fora = (f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r + 1.4}' fill='rgba(8,10,12,.7)'/>" if borda else "")
    if vazio:
        return fora + (f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r}' fill='rgba(244,241,234,.12)' "
                       f"stroke='rgba(244,241,234,.8)' stroke-width='1.1'/>")
    if borda:
        return fora + f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r}' fill='{cor}'/>"
    return (f"<circle cx='{x + .6:.1f}' cy='{y + 1:.1f}' r='{r}' fill='rgba(0,0,0,.3)'/>"
            f"<circle cx='{x:.1f}' cy='{y:.1f}' r='{r}' fill='{cor}'/>")


# ---------------------------------------------------------------- os caminhos: (centro, nível, ondas, vindas, q)

def duas_curvas(c, nivel, n, vindas, q):
    """1 (a ideia dele): as ondas no arco de cima, por fora do anel; o nível no arco de baixo, na cor dele."""
    s = _anel(c, q)
    r = ANEL + 9
    for i in range(n):
        x, y = _p(c, r, -90 + (i - (n - 1) / 2) * 15)
        s += _ponto(x, y, 3.0, VER, vazio=i >= vindas, borda=True)
    for i in range(nivel):
        x, y = _p(c, r, 90 - (i - (nivel - 1) / 2) * 13)
        s += _ponto(x, y, 2.8, NIVEIS[nivel - 1])
    return s


def relogio(c, nivel, n, vindas, q):
    """2: cada onda é um risquinho no anel, onde ela deve chegar; o nível embaixo, como hoje, sem mudar."""
    s = _anel(c, q)
    total = TEMPO[nivel - 1]
    for k in range(n):
        f = min(0.98, (PRIMEIRA + k * MEDIA) / total)
        a = -90 + 360 * f
        x0, y0 = _p(c, ANEL - 6, a)
        x1, y1 = _p(c, ANEL + 6, a)
        cor = VER if k < vindas else "rgba(244,241,234,.85)"
        s += (f"<line x1='{x0:.1f}' y1='{y0:.1f}' x2='{x1:.1f}' y2='{y1:.1f}' stroke='rgba(0,0,0,.4)' stroke-width='4' "
              f"stroke-linecap='round'/><line x1='{x0:.1f}' y1='{y0:.1f}' x2='{x1:.1f}' y2='{y1:.1f}' stroke='{cor}' "
              f"stroke-width='2.2' stroke-linecap='round'/>")
    for i in range(nivel):
        s += _ponto(c[0] + (i - (nivel - 1) * 0.5) * 9.0, c[1] + 28.0 + 20.0, 2.6, NIVEIS[nivel - 1])
    return s


def divisas(c, nivel, n, vindas, q):
    """3: o nível vira divisas (as de patente) à esquerda do anel; as ondas numa fileira embaixo."""
    s = _anel(c, q)
    x = c[0] - ANEL - 15
    alto = (nivel - 1) * 6.0
    for i in range(nivel):
        y = c[1] + alto / 2 - i * 6.0
        d = f"M{x - 7:.1f} {y + 3:.1f} L{x:.1f} {y - 3:.1f} L{x + 7:.1f} {y + 3:.1f}"
        s += (f"<path d='{d}' fill='none' stroke='rgba(0,0,0,.45)' stroke-width='4.4' stroke-linejoin='round' "
              f"stroke-linecap='round'/><path d='{d}' fill='none' stroke='{NIVEIS[nivel - 1]}' stroke-width='2.4' "
              f"stroke-linejoin='round' stroke-linecap='round'/>")
    for i in range(n):
        s += _ponto(c[0] + (i - (n - 1) * 0.5) * 10.0, c[1] + 48.0, 3.0, VER, vazio=i >= vindas)
    return s


CAMINHOS = [
    {"num": "1", "cor": "#ffb35c", "titulo": "Duas curvas", "marca": duas_curvas, "dele": True,
     "frase": "A sua ideia. No arco de cima, uma bolinha por onda: vazias antes do estudo, vermelhas quando a onda "
              "vem. No arco de baixo, o nível, na cor dele. As duas ficam do começo ao fim.",
     "itens": [("a favor", "antes de soltar o drone, já se vê a dificuldade e quantas ondas vêm; nada muda de lugar"),
               ("contra", "em cima, as bolinhas passam por cima do losango do farol; no último estudo (10 ondas) o "
                          "arco de cima fica quase cheio")]},
    {"num": "2", "cor": CIANO, "titulo": "Relógio de ondas", "marca": relogio,
     "frase": "O anel já é o relógio do estudo. Cada onda vira um risquinho no anel, onde ela deve chegar. O azul "
              "enche e, quando passa um risquinho, a onda vem e ele fica vermelho. O nível fica embaixo, sem mudar.",
     "itens": [("a favor", "diz também quando vem a próxima onda; nada novo fora do anel"),
               ("contra", "as ondas chegam a cada 15 a 22 s: o risquinho é uma estimativa (ele anda para onde a "
                          "onda veio de verdade)")]},
    {"num": "3", "cor": "#c8a6ff", "titulo": "Divisas", "marca": divisas,
     "frase": "O nível vira divisas (as de patente), na cor dele, à esquerda do anel. As ondas ficam numa fileira "
              "embaixo: vazias antes do estudo, vermelhas quando vêm. Formas diferentes para coisas diferentes.",
     "itens": [("a favor", "a divisa lê como \"mais difícil\" sem explicar; o desenho de hoje quase não muda"),
               ("contra", "um desenho novo no HUD; com o anel, as divisas e a fileira, o marcador fica mais largo")]},
]


def _tela(fundo, corpo, recorte=RECORTE):
    x, y, w, h = recorte
    return (f"<svg class='tela' viewBox='{x} {y} {w} {h}'><image href='{fundo}' x='0' y='0' width='1600' "
            f"height='900'/>{corpo}</svg>")


def _niveis(marca):
    """Os níveis 1, 3 e 5, antes do estudo, num fundo escuro."""
    corpo = ""
    for k, nv in enumerate([1, 3, 5]):
        c = (62.0 + 108.0 * k, 50.0)
        corpo += marca(c, nv, previstas(nv), 0, 0.0)
        corpo += (f"<text x='{c[0]}' y='110' text-anchor='middle' fill='{CINZA}' font-size='7.5' "
                  f"font-family='Helvetica'>nível {nv} · {previstas(nv)} ondas</text>")
    return f"<svg class='niv' viewBox='0 0 332 116'>{corpo}</svg>"


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .caixa{{margin:0 16px 16px;background:{CARTAO};border-radius:10px;padding:12px 16px}}
    .sec{{font-size:19px;font-weight:600;margin:4px 0 2px}}
    .secs{{color:{CINZA};font-size:12.5px;margin-bottom:10px;line-height:1.4}}
    .dois{{display:flex;gap:14px}} .dois>div{{flex:1}}
    .tres{{display:flex;gap:14px}}
    .c{{flex:1;min-width:0;background:#171b21;border-radius:8px;padding:12px;display:flex;flex-direction:column;gap:8px}}
    .n{{font-size:26px;font-weight:700;margin-right:8px}}
    .ct{{font-size:18px;font-weight:600}}
    .dele{{font-size:12px;color:#ffb35c;margin-left:8px;font-weight:600}}
    .fr{{font-size:13px;line-height:1.4;color:{BRANCO};min-height:74px}}
    .it{{font-size:12.2px;line-height:1.38;color:#c3cad3}}
    .it b{{color:{BRANCO};font-weight:600}}
    .tela{{display:block;width:100%;aspect-ratio:{RECORTE[2]}/{RECORTE[3]};border-radius:6px;background:#0f1216}}
    .niv{{display:block;width:100%;aspect-ratio:332/116;border-radius:6px;background:#0d1014}}
    .rot{{font-size:12px;color:{CINZA};margin:2px 0 3px}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>As bolinhas do estudo: o nível e as ondas (relatório §322)</div>",
         "<div class='sub'>Hoje, antes do estudo, as bolinhas embaixo do anel são o <b>nível</b> do lugar (a "
         "dificuldade: o tempo do estudo, a força da horda e a experiência). No estudo, as mesmas bolinhas viram as "
         "<b>ondas</b> que vêm (vermelhas as que vieram), e o número muda. O exemplo é do jogo: uma boca de magma de "
         "nível 2, com 90 s de estudo e 5 ondas previstas; no meio, com 37% e 2 ondas vindas. Os recortes são a "
         "tela do jogo ampliada 1,8 vez.</div>",
         "<div class='caixa'><div class='sec'>Hoje</div><div class='secs'>Antes: 2 bolinhas amarelas (o nível 2). "
         "No estudo: 5 bolinhas (as ondas), 2 vermelhas.</div><div class='dois'>"
         f"<div><div class='rot'>chegando perto</div>{_tela('hoje_antes.png', '')}</div>"
         f"<div><div class='rot'>no meio do estudo</div>{_tela('hoje_durante.png', '')}</div></div></div>",
         "<div class='caixa'><div class='sec'>Os três caminhos</div><div class='secs'>Em cada um: chegando perto, no "
         "meio do estudo (37%, 2 de 5 ondas) e os níveis 1, 3 e 5 lado a lado, antes do estudo.</div>"
         "<div class='tres'>"]
    for cm in CAMINHOS:
        m = cm["marca"]
        antes = _tela("fundo_antes.png", m(C, 2, 5, 0, 0.0))
        durante = _tela("fundo_durante.png", m(C, 2, 5, 2, 0.37))
        itens = "".join(f"<div class='it'><b>{a}:</b> {b}</div>" for a, b in cm["itens"])
        dele = "<span class='dele'>a sua ideia</span>" if cm.get("dele") else ""
        h.append(f"<div class='c'><div><span class='n' style='color:{cm['cor']}'>{cm['num']}</span>"
                 f"<span class='ct'>{cm['titulo']}</span>{dele}</div><div class='fr'>{cm['frase']}</div>"
                 f"<div><div class='rot'>chegando perto</div>{antes}</div>"
                 f"<div><div class='rot'>no meio do estudo</div>{durante}</div>"
                 f"<div><div class='rot'>os níveis, antes do estudo</div>{_niveis(m)}</div>{itens}</div>")
    h.append("</div></div></body></html>")
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_ondas")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("FOLHA", base + ".png")


if __name__ == "__main__":
    main()
