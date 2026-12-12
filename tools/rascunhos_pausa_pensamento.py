#!/usr/bin/env python3
"""Folha 2D da pausa nova e do jeito de mostrar os pensamentos da sonda (relatório §283), três caminhos cada.

- **A pausa:** com a ficha e a rede, a coluna cresceu e, centrada como está, empurra o "Sair do jogo" para fora da
  tela; em cima sobra um vão grande. Três jeitos de redistribuir.
- **O pensamento:** a sonda pensa quando o jogador para para olhar ou ouvir (já no jogo, por enquanto como um aviso).
  Três jeitos de mostrar, com a cor esquentando do tom "registro" ao tom "viva".

    python3 tools/rascunhos_pausa_pensamento.py

Saída: tools/capturas/rascunhos_historia/folha_pausa_pensamento.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_historia")

W = 1700
ALTURA = 1340
BRANCO = "#eef1f4"
OURO = "#ffcc59"
VERMELHO = "#ff3b30"
TONS = [("registro", "#9ebdd1"), ("curiosa", "#b6c4cc"), ("pessoal", "#cfcbbf"), ("sentida", "#e7d2ad"),
        ("viva", "#ffdba8")]
BOTOES = ["Voltar ao jogo", "Partir para o próximo planeta", "Ajustes", "Controles", "Arquivo da Terra",
          "Voltar à órbita", "Sair do jogo"]
ICONES = ["▶", "→", "⚙", "◎", "▤", "◯", "⏻"]
CURTOS = ["voltar", "partir", "ajustes", "controles", "arquivo", "órbita", "sair"]
FICHA = ["água", "ar", "solo", "energia", "abrigo", "perigo"]


def _ficha(lidas=2, rotulo=True):
    h = "".join(f"<span class='fi{' on' if k < lidas else ''}'>◇{'<small>' + n + '</small>' if rotulo else ''}</span>"
                for k, n in enumerate(FICHA))
    return f"<div class='ficha'>{h}</div>"


def _rede(trazidas=1, aqui=1):
    h = "".join(f"<span class='rs' style='color:{CIANO if k < trazidas else (VERMELHO if k < trazidas + aqui else '#3a414b')}'>"
                "●</span>" for k in range(8))
    return f"<div class='rede'>{h}</div>"


def _fundo_jogo(sonda=True, tarde=False):
    t = " tarde" if tarde else ""
    return (f"<div class='ceu{t}'></div><div class='morro{t}'></div><div class='chao{t}'></div>"
            + ("<div class='sonda'><i></i><i></i><i></i><i></i></div>" if sonda else ""))


# ------------------------------------------------------------------------------------------------ a pausa

def pausa_colunas():
    """1: duas colunas: os botões começam no alto, à esquerda; o planeta num cartão à direita."""
    bts = "".join(f"<div class='bt{' on' if k == 0 else ''}'>{b}</div>" for k, b in enumerate(BOTOES))
    return (f"<div class='tela jogo escuro'>{_fundo_jogo()}<div class='vel'></div>"
            "<div class='p1e'><div class='pt'>PAUSA</div>" + bts + "</div>"
            "<div class='p1d'><div class='pn'>Orudrirun IV</div><div class='pb'>gelo · estudado</div>"
            "<div class='pr'>ficha da colônia · 2 de 6</div>" + _ficha() +
            "<div class='pr'>a rede · 1 de 8</div>" + _rede() +
            "<div class='ps'>gravado há 1 min</div></div></div>")


def pausa_compacta():
    """2: a mesma coluna, compacta, do alto: o título menor, o planeta numa linha, a ficha e a rede lado a lado."""
    bts = "".join(f"<div class='bt cp{' on' if k == 0 else ''}'>{b}</div>" for k, b in enumerate(BOTOES))
    return (f"<div class='tela jogo escuro'>{_fundo_jogo()}<div class='vel'></div>"
            "<div class='p2'><div class='pt'>PAUSA</div><div class='pb'>Orudrirun IV · gelo · estudado · "
            "gravado há 1 min</div>"
            "<div class='lado'><div>" + "<div class='pr'>ficha · 2 de 6</div>" + _ficha(rotulo=False) + "</div>"
            "<div><div class='pr'>a rede · 1 de 8</div>" + _rede() + "</div></div>" + bts + "</div></div>")


def pausa_fileira():
    """3: o planeta no alto, à esquerda, e os botões numa fileira de ícones embaixo, com o nome curto."""
    bts = "".join(f"<div class='ib{' on' if k == 0 else ''}'><span>{i}</span><small>{n}</small></div>"
                  for k, (i, n) in enumerate(zip(ICONES, CURTOS)))
    return (f"<div class='tela jogo escuro'>{_fundo_jogo()}<div class='vel'></div>"
            "<div class='p3'><div class='pt'>PAUSA</div><div class='pn'>Orudrirun IV</div>"
            "<div class='pb'>gelo · estudado · gravado há 1 min</div>"
            "<div class='pr'>ficha da colônia · 2 de 6</div>" + _ficha() +
            "<div class='pr'>a rede · 1 de 8</div>" + _rede() + "</div>"
            f"<div class='fileira'>{bts}</div></div>")


PAUSAS = [
    {"num": "1", "titulo": "Duas colunas", "cor": LARANJA, "tela": pausa_colunas,
     "frase": "Os botões começam no alto, à esquerda, e cabem todos. O planeta, a ficha e a rede vão para um "
              "cartão à direita; a sonda fica no meio, à vista.",
     "itens": [("bom", "nada some embaixo, mesmo se a pausa ganhar mais coisas; o cartão tem espaço para crescer"),
               ("contra", "o olho vai para dois lugares"),
               ("para fazer", "pouco: mudar a caixa da pausa em duas")]},
    {"num": "2", "titulo": "A coluna compacta", "cor": CIANO, "tela": pausa_compacta,
     "frase": "A mesma coluna de hoje, só que do alto e mais justa: o título menor, o planeta numa linha só, a "
              "ficha e a rede lado a lado, e menos espaço entre os botões.",
     "itens": [("bom", "a menor mudança; quem já conhece a pausa acha tudo no mesmo lugar"),
               ("contra", "fica cheia se entrar mais uma linha; a ficha perde os nomes (só os ícones)"),
               ("para fazer", "muito pouco: medidas e a fileira lado a lado")]},
    {"num": "3", "titulo": "A fileira de ícones", "cor": OURO, "tela": pausa_fileira,
     "frase": "O planeta, a ficha e a rede no alto, à esquerda, como uma página. Os botões viram uma fileira de "
              "ícones embaixo, com o nome curto, e as setas andam de lado.",
     "itens": [("bom", "a tela respira; segue a regra do HUD com ícones e pouco texto"),
               ("contra", "ícone novo para cada botão; o mouse precisa mirar mais"),
               ("para fazer", "médio: os sete ícones e a navegação de lado")]},
]


# ------------------------------------------------------------------------------------------------ o pensamento

def _tons():
    return "<div class='tons'>" + "".join(
        f"<span style='color:{c}'>{n}</span>" + ("<b>›</b>" if k < 4 else "") for k, (n, c) in enumerate(TONS)) + "</div>"


def pens_aviso():
    """1: o aviso do canto, como o rádio, com o título "pensamento" e sem o chiado (como está no jogo hoje)."""
    return (f"<div class='tela jogo'>{_fundo_jogo(tarde=True)}"
            f"<div class='av' style='border-color:{TONS[4][1]}'><span class='ic'>◉</span><div><b style='color:"
            f"{TONS[4][1]}'>PENSAMENTO</b><br>“Aprendi a ouvir o planeta respirar. Ele respira devagar, como quem "
            "dorme.”</div></div>"
            f"<div class='av' style='border-color:#ffb04a;opacity:.55'><span class='ic' style='color:#ffb04a'>((·))"
            "</span><div><b style='color:#ffb04a'>DALVA</b><br>“…”</div></div></div>")


def pens_legenda():
    """2: uma legenda no terço de baixo, sem caixa nem ícone, que aparece e some devagar."""
    return (f"<div class='tela jogo'>{_fundo_jogo(tarde=True)}"
            f"<div class='leg' style='color:{TONS[4][1]}'>Aprendi a ouvir o planeta respirar.<br>Ele respira "
            "devagar, como quem dorme.</div></div>")


def pens_sonda():
    """3: o texto pequeno em cima da sonda, no mundo, seguindo ela, e some quando ela anda."""
    return (f"<div class='tela jogo'>{_fundo_jogo(tarde=True)}"
            f"<div class='sob' style='color:{TONS[4][1]}'>Aprendi a ouvir o planeta respirar.<br>Ele respira "
            "devagar, como quem dorme.</div><div class='fio'></div></div>")


PENSAMENTOS = [
    {"num": "1", "titulo": "O aviso", "cor": LARANJA, "tela": pens_aviso,
     "frase": "Como o rádio: no canto de cima, com o título \"pensamento\", sem o chiado. É o que está no jogo "
              "agora.",
     "itens": [("bom", "pronto; quem perdeu a parada ainda lê"),
               ("contra", "parece mais uma mensagem de fora, e não a sonda pensando; disputa o canto com a Dalva")]},
    {"num": "2", "titulo": "A legenda", "cor": CIANO, "tela": pens_legenda,
     "frase": "Uma legenda no terço de baixo, sem caixa nem ícone, que entra e sai devagar. O rádio fica no canto; "
              "o pensamento fica no meio da vista.",
     "itens": [("bom", "separa a voz de dentro da voz de fora; a cor do tom aparece sozinha"),
               ("contra", "cobre um pedaço do chão por uns segundos (só na parada, nunca andando)")]},
    {"num": "3", "titulo": "Em cima da sonda", "cor": OURO, "tela": pens_sonda,
     "frase": "O texto pequeno no mundo, em cima do casco, seguindo a sonda; ela andou, ele some.",
     "itens": [("bom", "é dela, sem dúvida; a vista fica limpa"),
               ("contra", "lê pior de longe e com a câmera girando; às vezes fica atrás de um morro")]},
]


# ------------------------------------------------------------------------------------------------ a folha

def _bloco(titulo, sub, caminhos, extra=""):
    h = [f"<div class='caixa'><div class='sec'>{titulo}</div><div class='secs'>{sub}</div>{extra}<div class='tres'>"]
    for c in caminhos:
        h.append(f"<div class='c'><div><span class='n' style='color:{c['cor']}'>{c['num']}</span>"
                 f"<span class='ct'>{c['titulo']}</span></div><div class='fr'>{c['frase']}</div>{c['tela']()}"
                 + "".join(f"<div class='it'><b>{k}:</b> {v}</div>" for k, v in c["itens"]) + "</div>")
    h.append("</div></div>")
    return "".join(h)


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .caixa{{margin:0 16px 16px;background:{CARTAO};border-radius:10px;padding:12px 16px}}
    .sec{{font-size:19px;font-weight:600;margin:4px 0 2px}}
    .secs{{color:{CINZA};font-size:12.5px;margin-bottom:10px;line-height:1.4}}
    .tres{{display:flex;gap:14px}}
    .c{{flex:1;background:#171b21;border-radius:8px;padding:12px;display:flex;flex-direction:column;gap:8px}}
    .n{{font-size:26px;font-weight:700;margin-right:8px}}
    .ct{{font-size:18px;font-weight:600}}
    .fr{{font-size:13px;line-height:1.4;color:{BRANCO};min-height:54px}}
    .it{{font-size:12.2px;line-height:1.38;color:#c3cad3}}
    .it b{{color:{BRANCO};font-weight:600}}
    .tela{{border-radius:6px;height:290px;box-sizing:border-box;position:relative;overflow:hidden}}
    .jogo{{background:#0f1216}}
    .ceu{{position:absolute;inset:0;background:linear-gradient(#5d6f86,#a9b9c9 55%)}}
    .morro{{position:absolute;left:-10%;right:-10%;top:38%;height:30%;background:#d9e2ea;
           border-radius:50% 50% 0 0}}
    .chao{{position:absolute;left:0;right:0;bottom:0;height:46%;background:linear-gradient(#e6edf2,#c4d0da)}}
    .sonda{{position:absolute;left:47%;bottom:26px;width:40px;height:30px;border-radius:7px 7px 3px 3px;
           background:#eef1f4;box-shadow:0 0 0 2px #e07a2e inset}}
    .sonda i{{position:absolute;bottom:-14px;width:6px;height:18px;background:#d8dde3}}
    .sonda i:nth-child(1){{left:-8px}} .sonda i:nth-child(2){{left:6px}} .sonda i:nth-child(3){{right:6px}}
    .sonda i:nth-child(4){{right:-8px}}
    .ceu.tarde{{background:linear-gradient(#1d2433,#4a4f66 50%,#8a6f6a)}}
    .morro.tarde{{background:#3b4252}}
    .chao.tarde{{background:linear-gradient(#4b5262,#2a2f3a)}}
    .vel{{position:absolute;inset:0;background:rgba(6,8,12,.62)}}
    .pt{{color:{LARANJA};font-size:19px;font-weight:700;letter-spacing:.5px}}
    .pn{{color:{BRANCO};font-size:14px;font-weight:600}}
    .pb{{color:{CINZA};font-size:9.5px;margin-bottom:4px}}
    .pr{{color:#9aa4b0;font-size:8.5px;margin:5px 0 2px}}
    .ps{{color:#6b7581;font-size:8.5px;margin-top:6px}}
    .ficha{{display:flex;gap:7px}}
    .fi{{color:#4a525d;font-size:12px;display:flex;flex-direction:column;align-items:center;line-height:1}}
    .fi small{{font-size:6.5px;margin-top:2px}}
    .fi.on{{color:{CIANO}}}
    .rede{{display:flex;gap:6px;font-size:12px}}
    .bt{{color:#c3cad3;font-size:10.5px;padding:3px 7px;margin:1px 0}}
    .bt.on{{background:rgba(255,255,255,.07);border-left:2px solid {LARANJA};color:{BRANCO}}}
    .bt.cp{{padding:2px 7px;font-size:10px}}
    .p1e{{position:absolute;left:22px;top:20px;width:190px}}
    .p1e .pt{{margin-bottom:6px}}
    .p1d{{position:absolute;right:18px;top:28px;width:170px;background:rgba(20,24,30,.85);border-left:2px solid
          {LARANJA};padding:8px 10px;border-radius:0 4px 4px 0}}
    .p2{{position:absolute;left:22px;top:14px;width:300px}}
    .lado{{display:flex;gap:16px;margin-bottom:6px}}
    .p3{{position:absolute;left:22px;top:16px;width:250px}}
    .fileira{{position:absolute;left:0;right:0;bottom:16px;display:flex;justify-content:center;gap:8px}}
    .ib{{width:52px;height:46px;border-radius:6px;background:rgba(20,24,30,.8);border:1.5px solid #39414c;
        display:flex;flex-direction:column;align-items:center;justify-content:center;color:#c3cad3}}
    .ib span{{font-size:15px;line-height:1}}
    .ib small{{font-size:8px;margin-top:3px}}
    .ib.on{{border-color:{LARANJA};color:{BRANCO};background:rgba(221,118,49,.14)}}
    .av{{position:absolute;left:10px;top:10px;display:flex;gap:7px;align-items:flex-start;width:280px;
        background:linear-gradient(90deg,rgba(8,7,6,.72),rgba(8,7,6,0));border-left:2px solid;padding:5px 7px;
        font-size:10px;color:#dfe4ea;line-height:1.35}}
    .av + .av{{top:66px}}
    .av b{{font-size:10px;letter-spacing:.4px}}
    .ic{{font-size:14px;color:#ffdba8;width:20px;text-align:center}}
    .leg{{position:absolute;left:0;right:0;bottom:84px;text-align:center;font:italic 14px Georgia,serif;
         line-height:1.45;text-shadow:0 1px 3px rgba(0,0,0,.7)}}
    .sob{{position:absolute;left:50%;transform:translateX(-50%);bottom:96px;text-align:center;font:italic 10.5px
         Georgia,serif;line-height:1.35;text-shadow:0 1px 3px rgba(0,0,0,.7);width:230px}}
    .fio{{position:absolute;left:50%;bottom:62px;width:1px;height:28px;background:rgba(255,219,168,.5)}}
    .tons{{display:flex;gap:8px;align-items:center;font-size:12.5px;margin:-2px 0 10px}}
    .tons b{{color:#4a525d;font-weight:400}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A pausa e o pensamento da sonda — três caminhos cada</div>",
         "<div class='sub'>Os pensamentos já estão no jogo (a sonda pensa quando ele para para olhar ou ouvir, um por "
         "parada), mostrados por enquanto como um aviso. A pausa ganhou a ficha e a rede, e a coluna centrada passou "
         "da tela: o \"Sair do jogo\" some embaixo, e em cima sobra um vão grande. Os nomes e as falas são exemplos."
         "</div>",
         _bloco("A pausa", "a mesma pausa de hoje (o jogo escurecido atrás); muda só onde cada coisa fica", PAUSAS),
         _bloco("O pensamento da sonda", "a cor esquenta com o tom, que vem de quantas vezes ele já parou para "
                "olhar (do registro seco ao vivo); vale para os três caminhos", PENSAMENTOS, _tons()),
         "<div class='nota'>Dá para juntar: a fileira de ícones (3) com o cartão à direita (1) e, no pensamento, a "
         "legenda (2) com o aviso só quando ele abrir o arquivo da Terra (a aba CONVERSA já guarda os "
         "pensamentos).</div>",
         "</body></html>"]
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_pausa_pensamento")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
