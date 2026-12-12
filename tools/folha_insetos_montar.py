#!/usr/bin/env python3
"""Junta as fotos de cada espécie numa folha (relatório §291): o Blender sem perspectiva em cima e o jogo embaixo, de
frente, de costas e de lado. Uma folha por espécie, no estilo da do rastejador.

Antes:
  blender -b --factory-startup -P tools/folha_insetos.py -- <espécies>   (o Blender e as medidas)
  godot --path . -- --foto-sonda --folha-modelos --bioma=deserto --especie=<espécie>   (o jogo, uma por vez;
      as fotos 01..03_folha_<espécie>_* renomeadas para bot_folha_<espécie>_*)
Rodar: python3 tools/folha_insetos_montar.py <espécies>  ->  tools/capturas/folhas/folha_<espécie>.png
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from rascunhos_hud import foto  # noqa: E402

BLENDER = os.path.join(AQUI, "capturas", "aliens_alta")
JOGO = os.path.join(AQUI, "capturas", "sonda")
SAIDA = os.path.join(AQUI, "capturas", "folhas")
TITULO = {"corredor": "O corredor", "cuspidor": "O cuspidor", "zumbidor": "O zumbidor", "couracado": "O couraçado",
          "matriz": "A matriz", "rastejador": "O rastejador"}
VISTAS = ("frente", "costas", "lado")
W, H = 700, 467


def num(x):
    return ("%.2f" % x).replace(".", ",")


def montar(esp, medidas):
    m = medidas.get(esp, {})
    sub = []
    if m:
        sub.append("%s m de largura · %s m de altura · %s m de comprimento" % (
            num(m["largura"]), num(m["altura"]), num(m["comprimento"])))
        sub.append("%s triângulos vivos" % format(m["triangulos"], ",").replace(",", "."))
    sub.append("no tamanho do jogo, pata a pata")
    linhas = [("Blender", "sem perspectiva,<br>pele do deserto", [os.path.join(BLENDER, "folha_%s_%s.png" % (esp, v))
                                                                  for v in VISTAS], "contain", "#1b1f26"),
              ("jogo", "deserto, de dia<br>(câmera do bot,<br>com perspectiva)",
               [os.path.join(JOGO, "bot_folha_%s_%s.png" % (esp, v)) for v in VISTAS], "cover", "#000")]
    h = ["<html><body style='margin:0;background:#0f1216;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<style>.c{width:%dpx;height:%dpx;border-radius:4px;overflow:hidden}.c img{width:100%%;height:100%%;"
         "display:block}.t{color:#e8a050;width:%dpx}.r{width:96px;flex:none;display:flex;flex-direction:column;"
         "justify-content:center}.r b{font-weight:500;font-size:16px}.r span{font-size:11px;color:#9aa1aa;"
         "margin-top:4px;line-height:1.35}</style>" % (W, H, W),
         "<div style='padding:20px 24px 2px;font-size:27px;font-weight:600'>%s: o Blender e o jogo</div>" % TITULO[esp],
         "<div style='padding:0 24px 12px;font-size:13px;color:#9aa1aa'>%s</div>" % " · ".join(sub),
         "<div style='display:flex;gap:8px;padding:0 24px 6px 128px'>%s</div>" % "".join(
             "<div class=t>%s</div>" % v for v in VISTAS)]
    for nome, desc, fotos, ajuste, fundo in linhas:
        h.append("<div style='display:flex;gap:8px;padding:4px 24px'><div class=r><b>%s</b><span>%s</span></div>"
                 % (nome, desc))
        for f in fotos:
            h.append("<div class=c style='background:%s'><img src='file://%s' style='object-fit:%s'></div>"
                     % (fundo, f, ajuste))
        h.append("</div>")
    h.append("</body></html>")
    os.makedirs(SAIDA, exist_ok=True)
    png = os.path.join(SAIDA, "folha_%s.png" % esp)
    html = png + ".html"
    open(html, "w").write("".join(h))
    foto(html, png, 24 + 104 + 3 * W + 2 * 8 + 24, 2 * H + 2 * 8 + 120)
    os.remove(html)
    print(png)


if __name__ == "__main__":
    arq = os.path.join(BLENDER, "folha_medidas.json")
    medidas = json.load(open(arq)) if os.path.exists(arq) else {}
    for esp in sys.argv[1:]:
        montar(esp, medidas)
