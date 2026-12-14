#!/usr/bin/env python3
"""Folha 2D da tela do zoom (relatório §319): três caminhos para o que aparece na tela com o zoom ligado.

O pedido dele (2026-12-14): "coloca no botao r3 uma açao de ampliar a tela, tipo uma mira ou funçao pra enchegar em
zoom e ver mais longe". O zoom já está no jogo (R3, V ou o botão do meio: 4×, a câmera vai para cima da sonda, a
mira fica mais lenta e a fauna é desenhada mais longe), por enquanto só com a mira de sempre. Os fundos são fotos do
jogo (o bot `--foto-sonda --zoom`): o gelo, com o arado-monolito a 200 m.

    python3 tools/rascunhos_zoom.py

Saída: tools/capturas/rascunhos_zoom/folha_zoom.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_zoom")

W = 1700
ALTURA = 1150
BRANCO = "#eef1f4"
FUNDO_ZOOM = "fundo_gelo.png"
DIST = "204 m"


def _mira():
    return ("<svg class='abs' viewBox='0 0 520 293'><g stroke='#fff' stroke-width='1.4'>"
            "<line x1='253' y1='146.5' x2='257' y2='146.5'/><line x1='263' y1='146.5' x2='267' y2='146.5'/>"
            "<line x1='260' y1='139.5' x2='260' y2='143.5'/><line x1='260' y1='149.5' x2='260' y2='153.5'/></g>"
            "<circle cx='260' cy='146.5' r='1.2' fill='#fff'/></svg>")


def _vidas():
    return ("<div class='vidas'><div><i style='width:100%;background:#eef1f4'></i></div>"
            f"<div><i style='width:100%;background:{CIANO}'></i></div></div>")


def _bussola():
    return "<div class='bus'><i></i><b>◆</b></div>"


def quadro():
    """1: só um quadro fino em volta do meio, o aumento e a distância; o resto do HUD fica."""
    q = ("<svg class='abs' viewBox='0 0 520 293'><g stroke='rgba(238,241,244,.85)' stroke-width='1.5' fill='none'>"
         "<path d='M150 70 h22 M150 70 v16'/><path d='M370 70 h-22 M370 70 v16'/>"
         "<path d='M150 223 h22 M150 223 v-16'/><path d='M370 223 h-22 M370 223 v-16'/></g>"
         "<text x='366' y='238' fill='rgba(238,241,244,.9)' font-size='10' text-anchor='end'"
         " font-family='Helvetica'>4×</text>"
         f"<text x='260' y='170' fill='{LARANJA}' font-size='10' text-anchor='middle' font-family='Helvetica'"
         f" font-weight='600'>{DIST}</text></svg>")
    return (f"<div class='tela'><img src='{FUNDO_ZOOM}'>{_bussola()}{_vidas()}{q}{_mira()}</div>")


def luneta():
    """2: um círculo de luneta: fora dele escurece; a régua no aro, a distância embaixo; o HUD some."""
    aro = ["<svg class='abs' viewBox='0 0 520 293'>"
           "<circle cx='260' cy='146.5' r='128' fill='none' stroke='rgba(10,12,14,.9)' stroke-width='5'/>"
           "<circle cx='260' cy='146.5' r='124' fill='none' stroke='rgba(238,241,244,.35)' stroke-width='1'/>"]
    for k in range(72):
        import math
        a = k * 5 * math.pi / 180
        r0 = 124 if k % 6 else 116
        aro.append(f"<line x1='{260 + r0 * math.cos(a):.1f}' y1='{146.5 + r0 * math.sin(a):.1f}' "
                   f"x2='{260 + 124 * math.cos(a):.1f}' y2='{146.5 + 124 * math.sin(a):.1f}' "
                   "stroke='rgba(238,241,244,.45)' stroke-width='0.8'/>")
    aro.append("<g stroke='rgba(238,241,244,.55)' stroke-width='0.8'>"
               "<line x1='140' y1='146.5' x2='244' y2='146.5'/><line x1='276' y1='146.5' x2='380' y2='146.5'/>"
               "<line x1='260' y1='26' x2='260' y2='130'/><line x1='260' y1='163' x2='260' y2='266'/></g>"
               f"<text x='260' y='262' fill='{LARANJA}' font-size='10' text-anchor='middle' font-family='Helvetica'"
               f" font-weight='600'>{DIST}</text>"
               "<text x='380' y='70' fill='rgba(238,241,244,.8)' font-size='9.5' font-family='Helvetica'>4×</text>"
               "</svg>")
    return (f"<div class='tela'><img src='{FUNDO_ZOOM}'><div class='fora'></div>{''.join(aro)}{_mira()}</div>")


def visor():
    """3: o visor de estudo da sonda: a tela inteira com uma linha de leitura; mirando num bicho ou num lugar, o quadro
    prende nele com o nome e a distância (e, se quiser, registra no diário)."""
    escala = "".join(f"<i style='top:{t}%'></i>" for t in range(18, 84, 6))
    caixa = ("<svg class='abs' viewBox='0 0 520 293'><g fill='none' stroke='" + CIANO + "' stroke-width='1.3'>"
             "<path d='M236 126 h8 M236 126 v8'/><path d='M300 126 h-8 M300 126 v8'/>"
             "<path d='M236 170 h8 M236 170 v-8'/><path d='M300 170 h-8 M300 170 v-8'/></g>"
             "<line x1='300' y1='130' x2='330' y2='108' stroke='" + CIANO + "' stroke-width='0.9'/>"
             "<text x='334' y='104' fill='" + CIANO + "' font-size='10.5' font-family='Helvetica' font-weight='600'>"
             "arado-monolito</text>"
             "<text x='334' y='117' fill='rgba(238,241,244,.85)' font-size='9' font-family='Helvetica'>"
             f"{DIST} · 3,3 m/s</text>"
             "<rect x='334' y='122' width='70' height='2.5' fill='rgba(238,241,244,.2)'/>"
             "<rect x='334' y='122' width='44' height='2.5' fill='" + CIANO + "'/>"
             "</svg>")
    return (f"<div class='tela'><img src='{FUNDO_ZOOM}'><div class='tinta'></div><div class='linhas'></div>"
            f"{_bussola()}{_vidas()}<div class='escala e'>{escala}</div><div class='escala d'>{escala}</div>"
            f"<div class='zx'>4×</div>{caixa}{_mira()}</div>")


CAMINHOS = [
    {"num": "1", "cor": LARANJA, "titulo": "Quadro fino", "tela": quadro,
     "frase": "Quase nada muda: quatro cantos finos em volta do meio, o 4× e a distância do ponto mirado embaixo "
              "da mira. A bússola e as vidas continuam.",
     "itens": [("a favor", "o mais limpo; dá para atirar e andar de zoom sem perder o HUD"),
               ("contra", "lê pouco como \"luneta\"; o zoom parece só um campo de visão fechado")]},
    {"num": "2", "cor": CIANO, "titulo": "Luneta", "tela": luneta,
     "frase": "Um círculo de luneta: fora dele a tela escurece, o aro tem a régua e a cruz fina vai de ponta a ponta. "
              "A distância fica embaixo, no aro. O HUD some enquanto o zoom está ligado.",
     "itens": [("a favor", "é o \"tipo uma mira\" do pedido; dá vontade de ficar olhando de longe"),
               ("contra", "esconde as vidas e as armas; tapa os lados, que é onde chegam os insetos")]},
    {"num": "3", "cor": "#c8a6ff", "titulo": "Visor de estudo", "tela": visor,
     "frase": "A tela inteira num leve tom de sensor, com uma régua de cada lado. Mirando num bicho ou num lugar de "
              "estudo, um quadro prende nele com o nome, a distância e a velocidade.",
     "itens": [("a favor", "liga o zoom ao estudo: dá para achar e reconhecer o que está longe antes de ir"),
               ("contra", "mais coisa na tela; o quadro que prende precisa de um raio a mais por quadro"),
               ("dá para somar", "segurar a mira 2 s num bicho novo registra no diário (a barra embaixo do nome)")]},
]


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .caixa{{margin:0 16px 16px;background:{CARTAO};border-radius:10px;padding:12px 16px}}
    .sec{{font-size:19px;font-weight:600;margin:4px 0 2px}}
    .secs{{color:{CINZA};font-size:12.5px;margin-bottom:10px;line-height:1.4}}
    .tres{{display:flex;gap:14px}}
    .c{{flex:1;min-width:0;background:#171b21;border-radius:8px;padding:12px;display:flex;flex-direction:column;gap:8px}}
    .n{{font-size:26px;font-weight:700;margin-right:8px}}
    .ct{{font-size:18px;font-weight:600}}
    .fr{{font-size:13px;line-height:1.4;color:{BRANCO};min-height:72px}}
    .it{{font-size:12.2px;line-height:1.38;color:#c3cad3}}
    .it b{{color:{BRANCO};font-weight:600}}
    .tela{{width:100%;aspect-ratio:520/293;position:relative;overflow:hidden;border-radius:6px;background:#0f1216}}
    .tela img{{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}}
    .abs{{position:absolute;inset:0;width:100%;height:100%}}
    .vidas{{position:absolute;left:12px;bottom:12px;display:flex;flex-direction:column;gap:6px}}
    .vidas div{{width:80px;height:2px;background:rgba(238,241,244,.25)}}
    .vidas i{{display:block;height:2px}}
    .bus{{position:absolute;left:170px;top:9px;width:180px;height:1px;background:rgba(238,241,244,.55)}}
    .bus i{{position:absolute;left:89px;top:2px;width:1px;height:4px;background:#fff}}
    .bus b{{position:absolute;left:118px;top:-6px;color:{CIANO};font-size:9px}}
    .fora{{position:absolute;inset:0;background:radial-gradient(circle at 50% 50%,rgba(0,0,0,0) 0,rgba(0,0,0,0) 124px,
          rgba(4,5,7,.93) 128px)}}
    .tinta{{position:absolute;inset:0;background:rgba(40,120,150,.13);mix-blend-mode:multiply}}
    .linhas{{position:absolute;inset:0;background:repeating-linear-gradient(0deg,rgba(255,255,255,.035) 0 1px,
            transparent 1px 3px)}}
    .escala{{position:absolute;top:0;bottom:0;width:10px}}
    .escala.e{{left:26px}} .escala.d{{right:26px}}
    .escala i{{position:absolute;left:0;width:10px;height:1px;background:rgba(238,241,244,.45)}}
    .escala i:nth-child(3n+1){{width:16px}}
    .escala.d i{{left:auto;right:0}}
    .zx{{position:absolute;right:22px;bottom:12px;color:rgba(238,241,244,.85);font-size:10px}}
    .agora{{display:flex;gap:14px;margin:0 16px 16px}}
    .agora div{{flex:1;background:{CARTAO};border-radius:10px;padding:10px 12px}}
    .agora img{{width:100%;height:250px;object-fit:cover;border-radius:6px;display:block}}
    .agora b{{display:block;font-size:14px;margin-bottom:6px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A tela do zoom (R3) — três caminhos</div>",
         "<div class='sub'>O zoom já está no jogo: o R3 (V ou o botão do meio do mouse) liga e desliga, 4×, a câmera "
         "sobe para cima da sonda, a mira fica mais lenta e a fauna é desenhada mais longe. Por enquanto só com a mira "
         "de sempre. Os três caminhos são para o que aparece na tela com ele ligado. O fundo é o jogo: o gelo, com o "
         "arado-monolito a 200 m.</div>",
         "<div class='agora'><div><b>Sem o zoom</b><img src='sem_gelo.png'></div>"
         "<div><b>Com o zoom, como está no jogo agora</b><img src='com_gelo.png'></div></div>",
         "<div class='caixa'><div class='sec'>Com o zoom ligado</div><div class='secs'>a mira, a câmera e o 4× são "
         "os mesmos nos três; muda só o que se desenha por cima</div><div class='tres'>"]
    for c in CAMINHOS:
        h.append(f"<div class='c'><div><span class='n' style='color:{c['cor']}'>{c['num']}</span>"
                 f"<span class='ct'>{c['titulo']}</span></div><div class='fr'>{c['frase']}</div>{c['tela']()}"
                 + "".join(f"<div class='it'><b>{k}:</b> {v}</div>" for k, v in c["itens"]) + "</div>")
    h.append("</div></div>")
    h.append("<div class='nota'>Dá para juntar: o quadro fino (1) com o nome que prende no bicho (3), sem a régua "
             "nem o tom. O aumento também pode ter dois degraus (3× e 8×, o R3 passando de um para o outro).</div>")
    h.append("</body></html>")
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_zoom")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
