#!/usr/bin/env python3
"""Folha 2D das telas da história (relatório §281), três caminhos cada, antes de fazer no jogo.

Ele escolheu (2026-12-11): o fim 1, o protocolo; o depois 2, as sondas que ficaram; o prólogo com a Arca C. O motor
das falas, a Arca e o prólogo já estão no jogo (§279–§280). Faltam três telas novas:

- **O relatório final:** no último estudo do 4º planeta, o destino da Arca (ou nenhum) e o protocolo de pouso, que
  desliga as sondas do planeta: cumprir ou poupar.
- **A conversa, no arquivo da Terra:** tudo o que a Arca, a Dalva e as sondas disseram, para reler, e o prólogo
  para rever.
- **A rede, no depois:** as sondas antigas ainda ligadas, de planeta em planeta; as trazidas entram na rede.

    python3 tools/rascunhos_telas_historia.py

Saída: tools/capturas/rascunhos_historia/folha_telas.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_historia")

W = 1700
ALTURA = 1840
ARCA = "#c9d6e3"
VIGIA = "#ffb04a"
FERRUGEM = "#f27354"
OURO = "#ffcc59"
BRANCO = "#eef1f4"
VERMELHO = "#ff3b30"
PLANETAS = [("Poeira", "deserto", "#ff8c40", 6), ("Vidro", "gelo", "#73d9ff", 5), ("Musgo", "floresta", "#f259e6", 6),
            ("Lodo", "alagado", "#4dffd9", 4)]


def _fichas(n, cor):
    return "".join(f"<i class='pt' style='background:{cor if k < n else '#333a44'}'></i>" for k in range(6))


# ------------------------------------------------------------------------------------------------ o relatório final

def final_duas():
    """1: duas perguntas, uma depois da outra, em cartões grandes."""
    dest = "".join(
        f"<div class='cd{' on' if nome == 'Musgo' else ''}'><span class='bola' style='border-color:{cor}'></span>"
        f"<b>{nome}</b><span class='bio'>{bio}</span><span class='pts'>{_fichas(n, cor)}</span></div>"
        for nome, bio, cor, n in PLANETAS)
    return (
        "<div class='tela'><div class='tt'>relatório final · 1 de 2</div><div class='tl'>para onde a Arca vai</div>"
        f"<div class='grade2'>{dest}<div class='cd nenhum'><b>nenhum</b><span class='bio'>seguir procurando</span>"
        "</div></div>"
        "<div class='seta'>→</div>"
        "<div class='tt' style='margin-top:4px'>relatório final · 2 de 2</div><div class='tl'>protocolo de pouso: "
        "as sondas do planeta são desligadas</div>"
        "<div class='esc'><span class='op'><b>cumprir</b><br><small>a descida do manual</small></span>"
        "<span class='op on'><b>poupar as sondas</b><br><small>2 ligadas no Musgo</small></span></div></div>")


def final_mesa():
    """2: a mesa da vigia: uma tela só, o destino à esquerda e o protocolo à direita, com as duas assinaturas."""
    lista = "".join(
        f"<div class='dest{' sel' if nome == 'Musgo' else ''}'><span class='bola' style='border-color:{cor}'></span>"
        f"<span class='dn'>{nome}</span><span class='pts'>{_fichas(n, cor)}</span></div>"
        for nome, _, cor, n in PLANETAS)
    lista += ("<div class='dest'><span class='bola' style='border-color:#5a626d'></span><span class='dn' "
              "style='color:#8b96a3;width:auto'>nenhum</span></div>")
    return (
        "<div class='tela'><div class='tt'>relatório final</div><div class='duas'>"
        f"<div><div class='tl'>o destino</div>{lista}</div>"
        "<div class='mesa'><div class='tl'>o protocolo de pouso</div>"
        "<div class='chave'><span class='bt'></span><span>desligar as sondas do planeta</span></div>"
        f"<div class='fala' style='border-color:{VIGIA}'><b style='color:{VIGIA}'>Dalva</b> “Eu só assino "
        "embaixo.”</div>"
        "<div class='ass'><span>sonda 9</span><span>Dalva</span></div>"
        "<div class='op on' style='margin-top:6px'>transmitir</div></div></div></div>")


def final_pagina():
    """3: a página do relatório, a mesma da carga: o relatório final datilografado, e a escolha nas últimas linhas."""
    linhas = "".join(
        f"<div class='pl'><span class='bola' style='border-color:{cor}'></span>{nome}<span class='bio'>{bio}</span>"
        f"<span class='pts'>{_fichas(n, cor)}</span></div>" for nome, bio, cor, n in PLANETAS)
    return (
        "<div class='tela papel'><div class='cab'>RELATÓRIO FINAL · PARA A COLÔNIA</div>"
        "<div class='big'>Para onde a Arca vai</div>"
        f"{linhas}<div class='rg'></div>"
        "<div class='pl'>destino: <b style='color:#ff9a4d'>&nbsp;Musgo</b><span class='cur'></span></div>"
        "<div class='pl'>protocolo de pouso: <span class='op mini'>cumprir</span><span class='op mini on'>"
        "poupar as sondas</span></div></div>")


FINAIS = [
    {"num": "1", "cor": LARANJA, "titulo": "Duas perguntas", "tela": final_duas,
     "frase": "Primeiro o destino, depois o protocolo, cada um numa tela de cartões grandes, como a escolha do "
              "próximo planeta de hoje.",
     "itens": [("o peso", "no segundo cartão, o número de sondas ainda ligadas no planeta escolhido"),
               ("nenhum", "pula o protocolo: a Arca segue, e o jogo também"),
               ("para fazer", "baixo: os cartões do fim de hoje (`HudJogo._fim`)")]},
    {"num": "2", "cor": VIGIA, "titulo": "A mesa da vigia", "tela": final_mesa,
     "frase": "Uma tela só: o destino à esquerda, o protocolo à direita, e embaixo as duas assinaturas, a da sonda e "
              "a da Dalva, antes de transmitir.",
     "itens": [("o peso", "a chave do protocolo começa ligada (é o manual); desligar é escolher"),
               ("a vigia", "a fala dela muda com a chave e com o destino"),
               ("para fazer", "médio: uma tela nova, com folha própria de detalhe")]},
    {"num": "3", "cor": CIANO, "titulo": "A página do relatório", "tela": final_pagina,
     "frase": "A mesma página da carga (o papel do relatório), agora a final: os quatro planetas com as fichas, e a "
              "escolha escrita nas duas últimas linhas.",
     "itens": [("o peso", "o relatório inteiro na frente de quem escolhe; o cursor pisca na linha do destino"),
               ("a ligação", "o jogo começa e termina na mesma página"),
               ("para fazer", "médio: a `PaginaCarga` com linhas que se escolhem")]},
]


# ------------------------------------------------------------------------------------------------ a conversa

ABAS = ("<div class='abas'><span>ESPÉCIES</span><span>LUGARES</span><span>PROJETOS</span>"
        "<span class='on'>CONVERSA</span></div>")


def conversa_fio():
    """1: o fio: as falas em ordem, numa coluna, separadas pelos planetas."""
    falas = [("Arca", ARCA, "Arca para a sonda 9. São 3.400 dormindo..."),
             ("a vigia", VIGIA, "Aqui dentro não tem dia. Eu inventei um..."),
             ("caixa-preta da sonda 4", FERRUGEM, "Faz três anos que ninguém responde..."),
             ("sonda 9", CIANO, "Essa caixa-preta usa a minha assinatura."),
             ("Dalva", VIGIA, "Meu nome é Dalva. Ninguém aqui me chama...")]
    h = ["<div class='tela'><div class='ta'>ARQUIVO DA TERRA</div>", ABAS, "<div class='duas'><div>",
         "<div class='pv'>▶ rever o prólogo</div>"]
    for k, (quem, cor, t) in enumerate(falas):
        if k in (0, 2):
            h.append(f"<div class='sep'>planeta {1 if k == 0 else 2}</div>")
        h.append(f"<div class='fl'><b style='color:{cor}'>{quem}</b> {t}</div>")
    h.append("</div><div class='card'><div class='tl'>planeta 2 · Vidro</div><div class='cn'>14 falas</div>"
             "<div class='tl'>as setas andam pelo fio</div></div></div></div>")
    return "".join(h)


def conversa_planetas():
    """2: os capítulos: um item por planeta, como as páginas de hoje; o card mostra as falas daquele planeta."""
    itens = "".join(
        f"<div class='it2{' on' if k == 1 else ''}'><span class='bola' style='border-color:{cor}'></span>"
        f"<small>{k + 1}</small><b>{nome}</b><span class='mini'>{n * 2} falas</span></div>"
        for k, (nome, _, cor, n) in enumerate(PLANETAS))
    return (
        f"<div class='tela'><div class='ta'>ARQUIVO DA TERRA</div>{ABAS}<div class='duas'>"
        f"<div><div class='g4'><div class='it2'><span class='play'>▶</span><b>o prólogo</b></div>{itens}"
        "<div class='it2'><span class='bola' style='border-color:#5a626d'></span><b>as quedas</b>"
        "<span class='mini'>2</span></div></div></div>"
        "<div class='card'><div class='tl'>planeta 2 · Vidro</div>"
        f"<div class='fl'><b style='color:{VIGIA}'>Dalva</b> Meu turno é de vinte anos...</div>"
        f"<div class='fl'><b style='color:{CIANO}'>sonda 9</b> Essa caixa-preta usa...</div>"
        f"<div class='fl'><b style='color:{VIGIA}'>Dalva</b> Eram você: a mesma mente...</div></div></div></div>")


def conversa_vozes():
    """3: as vozes: um item por quem falou; as sondas de antes e as quedas do jogador lado a lado, todas iguais."""
    vozes = [("Arca", ARCA, "arca"), ("Dalva", VIGIA, "vigia")]
    for n, ouvida in ((2, True), (3, False), (4, True), (5, True), (6, True), (7, False)):
        vozes.append((f"sonda {n}" if ouvida else "?", FERRUGEM if ouvida else "#4a525d", "sonda"))
    vozes += [("sonda 9", CIANO, "sonda"), ("sonda 10", CIANO, "sonda")]
    itens = "".join(f"<div class='it3{' on' if nome == 'sonda 5' else ''}'><span class='ic' style='color:{cor}'>"
                    f"{'◈' if ic == 'arca' else ('◉' if ic == 'vigia' else '⌂')}</span><b>{nome}</b></div>"
                    for nome, cor, ic in vozes)
    return (
        f"<div class='tela'><div class='ta'>ARQUIVO DA TERRA</div>{ABAS}<div class='duas'>"
        f"<div><div class='g5'>{itens}</div><div class='pv' style='margin-top:6px'>▶ rever o prólogo</div></div>"
        f"<div class='card'><div class='tl' style='color:{FERRUGEM}'>caixa-preta · lida no Lodo</div>"
        "<div class='cn'>sonda 5</div><div class='fl'>“Ainda estou aqui. Faz trinta anos que ninguém responde.”</div>"
        f"<div class='fl'><b style='color:{VERMELHO}'>● ainda ligada</b></div></div></div></div>")


CONVERSAS = [
    {"num": "1", "cor": LARANJA, "titulo": "O fio", "tela": conversa_fio,
     "frase": "Uma quarta aba no arquivo: as falas na ordem em que chegaram, numa coluna, com um divisor por "
              "planeta. O prólogo fica no topo.",
     "itens": [("ler", "como um diário de bordo; as setas descem pelo fio"),
               ("para fazer", "baixo: uma lista que rola, com as cores dos avisos")]},
    {"num": "2", "cor": VIGIA, "titulo": "Os capítulos", "tela": conversa_planetas,
     "frase": "Um item por planeta vencido, como as páginas de hoje (ícones grandes e o card à direita). O card "
              "mostra as falas daquele planeta.",
     "itens": [("mais", "um item para o prólogo e um para as quedas do jogador"),
               ("para fazer", "baixo: igual às três abas de hoje")]},
    {"num": "3", "cor": CIANO, "titulo": "As vozes", "tela": conversa_vozes,
     "frase": "Um item por quem falou: a Arca, a Dalva, cada sonda de antes e cada queda sua, com o mesmo ícone. "
              "As que faltam ouvir ficam com “?”.",
     "itens": [("o tema", "as sondas de antes e as suas ficam lado a lado, iguais: a cópia na cara"),
               ("o depois", "as que ainda estão ligadas ganham o ponto vermelho; é o começo da rede"),
               ("para fazer", "baixo: as três abas de hoje já são assim")]},
]


# ------------------------------------------------------------------------------------------------ a rede

def rede_mapa():
    """1: o mapa: os planetas vencidos como bolas, com as luzes das sondas ainda ligadas; no próximo planeta."""
    pts = [(60, 92, "#ff8c40", 2, 1, "Poeira"), (160, 52, "#73d9ff", 1, 1, "Vidro"), (260, 110, "#f259e6", 2, 0, "Musgo"),
           (352, 62, "#4dffd9", 1, 0, "Lodo")]
    e = []
    for (x1, y1, *_), (x2, y2, *_) in zip(pts, pts[1:]):
        e.append(f"<line x1='{x1}' y1='{y1}' x2='{x2}' y2='{y2}' stroke='#39414c' stroke-width='1.6' "
                 "stroke-dasharray='5 4'/>")
    for x, y, cor, n, salvas, nome in pts:
        e.append(f"<circle cx='{x}' cy='{y}' r='21' fill='#1c2027' stroke='{cor}' stroke-width='2.4'/>")
        for k in range(n):
            lx = x - 7 + k * 14 if n > 1 else x
            if k < salvas:
                e.append(f"<circle cx='{lx}' cy='{y}' r='4' fill='{CIANO}'/>")
            else:
                e.append(f"<circle cx='{lx}' cy='{y}' r='3.4' fill='{VERMELHO}'/><circle cx='{lx}' cy='{y}' r='8' "
                         f"fill='none' stroke='{VERMELHO}' stroke-opacity='.45'/>")
        e.append(f"<text x='{x}' y='{y + 36}' fill='#8b96a3' font-size='10' text-anchor='middle'>{nome}</text>")
    svg = (f"<svg width='420' height='160' xmlns='http://www.w3.org/2000/svg' "
           f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(e)}</svg>")
    return (
        "<div class='tela'><div class='tt'>próximo planeta</div><div class='tl'>a rede: 2 de 6 sondas · as luzes "
        f"vermelhas ainda estão sozinhas</div>{svg}"
        "<div class='esc'><span class='op on'><b>Musgo</b><br><small>2 ligadas</small></span><span class='op'>"
        "<b>um planeta novo</b><br><small>sem ninguém</small></span></div></div>")


def rede_aba():
    """2: a aba da rede, no arquivo: um item por sonda trazida, o card com a voz dela e o presente."""
    itens = "".join(
        f"<div class='it3{' on' if n == 4 else ''}'><span class='ic' style='color:{CIANO if ok else VERMELHO}'>⌂</span>"
        f"<b>sonda {n}</b><span class='mini'>{'na rede' if ok else 'ligada'}</span></div>"
        for n, ok in ((4, True), (6, True), (2, False), (5, False), (7, False), (3, False)))
    return (
        "<div class='tela'><div class='ta'>ARQUIVO DA TERRA</div><div class='abas'><span>ESPÉCIES</span>"
        "<span>LUGARES</span><span>PROJETOS</span><span>CONVERSA</span><span class='on'>REDE</span></div>"
        f"<div class='duas'><div><div class='g3'>{itens}</div></div>"
        f"<div class='card'><div class='tl' style='color:{CIANO}'>na rede · trazida da Poeira</div>"
        "<div class='cn'>sonda 4</div><div class='fl'>“Continuo mandando. Agora alguém lê.”</div>"
        f"<div class='fl'><b style='color:{OURO}'>presente</b> a tinta ferrugem</div></div></div></div>")


def rede_voz():
    """3: a rede no jogo: as sondas trazidas falam na calma, como a Dalva, e ajudam na luta."""
    return (
        "<div class='tela jogo'>"
        f"<div class='av'><span class='ic' style='color:{CIANO}'>⌂</span><div><b style='color:{CIANO}'>"
        "SONDA 4 · NA REDE</b><br>“Tem um ninho atrás da pedra grande. Eu caí por causa dele.”</div></div>"
        f"<div class='av'><span class='ic' style='color:{VIGIA}'>◉</span><div><b style='color:{VIGIA}'>DALVA</b>"
        "<br>“Agora são três falando comigo. O corredor ficou barulhento.”</div></div>"
        "<div class='chao'></div><div class='sonda'></div>"
        f"<div class='alvo'><span style='color:{VERMELHO}'>●</span> sonda 5 · ainda ligada · 340 m</div>"
        f"<div class='rd'><span style='color:{CIANO}'>⌂ ⌂</span> <span style='color:#4a525d'>⌂ ⌂ ⌂ ⌂</span></div>"
        "</div>")


REDES = [
    {"num": "1", "cor": LARANJA, "titulo": "O mapa", "tela": rede_mapa,
     "frase": "A rede aparece na escolha do próximo planeta: os planetas vencidos, com as luzes das sondas que "
              "ainda estão sozinhas. Ir buscar é escolher para onde ir.",
     "itens": [("o resgate", "no planeta, a sonda ligada é um lugar de estudo no destroço dela, com a horda"),
               ("para fazer", "médio: a escolha do próximo planeta ganha o mapa")]},
    {"num": "2", "cor": VIGIA, "titulo": "A aba da rede", "tela": rede_aba,
     "frase": "Uma aba a mais no arquivo: cada sonda trazida, com a fala dela e o presente que deu (uma tinta, um "
              "projeto). As que faltam, em vermelho.",
     "itens": [("o presente", "cada uma dá uma coisa dela: a tinta do casco, uma arma, um projeto"),
               ("para fazer", "baixo: igual às abas de hoje")]},
    {"num": "3", "cor": CIANO, "titulo": "As vozes na partida", "tela": rede_voz,
     "frase": "Sem tela nova: as sondas trazidas falam na calma, como a Dalva, e contam do planeta. Um aviso "
              "aponta para a sonda ligada mais perto.",
     "itens": [("a rede", "uma fileira de ícones, só no mapa e na pausa (o HUD fica limpo)"),
               ("para fazer", "médio: falas novas por sonda; o motor das falas já existe")]},
]


# ------------------------------------------------------------------------------------------------ a folha

def _bloco(titulo, sub, caminhos):
    h = [f"<div class='caixa'><div class='sec'>{titulo}</div><div class='secs'>{sub}</div><div class='tres'>"]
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
    .secs{{color:{CINZA};font-size:12.5px;margin-bottom:10px}}
    .tres{{display:flex;gap:14px}}
    .c{{flex:1;background:#171b21;border-radius:8px;padding:12px;display:flex;flex-direction:column;gap:8px}}
    .n{{font-size:26px;font-weight:700;margin-right:8px}}
    .ct{{font-size:18px;font-weight:600}}
    .fr{{font-size:13px;line-height:1.4;color:{BRANCO}}}
    .it{{font-size:12.2px;line-height:1.38;color:#c3cad3}}
    .it b{{color:{BRANCO};font-weight:600}}
    .tela{{background:#0f1216;border-radius:6px;padding:12px 14px;height:300px;box-sizing:border-box;
          position:relative;overflow:hidden}}
    .tt{{color:{LARANJA};font-size:13px;font-weight:600;letter-spacing:.4px;text-transform:uppercase}}
    .ta{{color:{LARANJA};font-size:17px;font-weight:600;letter-spacing:.3px}}
    .tl{{color:{CINZA};font-size:11px;margin:4px 0 6px}}
    .abas{{display:flex;gap:14px;font-size:10.5px;color:#7b8693;margin:6px 0 8px;letter-spacing:.3px}}
    .abas .on{{color:{BRANCO};border-bottom:2px solid {LARANJA};padding-bottom:3px}}
    .duas{{display:flex;gap:12px}}
    .duas>div:first-child{{flex:1.2}}
    .card{{flex:1;border-left:2px solid {LARANJA};background:#161a1f;padding:8px 10px;border-radius:0 4px 4px 0}}
    .cn{{font-size:16px;color:{BRANCO};margin-bottom:4px}}
    .fl{{font-size:11px;line-height:1.35;color:#c3cad3;margin-bottom:4px}}
    .fl b{{font-weight:600;margin-right:4px}}
    .sep{{font-size:9.5px;color:#6b7581;text-transform:uppercase;letter-spacing:.6px;border-top:1px solid #2a3038;
         padding-top:3px;margin:5px 0 3px}}
    .pv{{font-size:11px;color:{ARCA};border:1px solid #39414c;border-radius:4px;padding:3px 8px;display:inline-block;
        margin-bottom:4px}}
    .dest{{display:flex;align-items:center;gap:8px;padding:4px 8px;border-radius:5px;margin-bottom:2px}}
    .dest.sel{{background:rgba(221,118,49,.16);outline:1px solid rgba(221,118,49,.6)}}
    .bola{{width:10px;height:10px;border-radius:50%;border:2.5px solid;flex:none;display:inline-block}}
    .dn{{width:58px;font-size:12px;color:{BRANCO}}}
    .pts{{display:inline-flex;gap:3px;margin-left:auto}}
    .pt{{width:8px;height:8px;border-radius:2px;display:inline-block}}
    .esc{{display:flex;gap:8px;margin-top:6px}}
    .op{{flex:1;text-align:center;border:1.5px solid #4a525d;border-radius:6px;padding:6px 0;font-size:12px;
        color:#c3cad3}}
    .op small{{color:{CINZA};font-size:10px}}
    .op.on{{border-color:{LARANJA};color:{BRANCO};background:rgba(221,118,49,.12)}}
    .op.mini{{flex:none;padding:2px 8px;font-size:11px;margin-left:6px;display:inline-block}}
    .grade2{{display:grid;grid-template-columns:1fr 1fr;gap:5px}}
    .cd{{background:#161a1f;border:1.5px solid #2a3038;border-radius:6px;padding:5px 8px;display:flex;
        align-items:center;gap:6px;font-size:12px;color:{BRANCO}}}
    .cd.on{{border-color:{LARANJA};background:rgba(221,118,49,.12)}}
    .cd.nenhum{{color:{CINZA};grid-column:span 2}}
    .bio{{color:{CINZA};font-size:10.5px}}
    .seta{{color:#4a525d;font-size:14px;margin:2px 0 0 4px}}
    .mesa{{flex:1;background:#161a1f;border-radius:6px;padding:6px 10px}}
    .chave{{display:flex;align-items:center;gap:8px;font-size:11.5px;color:{BRANCO};margin:4px 0 8px}}
    .bt{{width:26px;height:14px;border-radius:7px;background:{LARANJA};position:relative;flex:none}}
    .bt:after{{content:'';position:absolute;right:2px;top:2px;width:10px;height:10px;border-radius:50%;
              background:#fff}}
    .fala{{font-size:11px;color:#c3cad3;border-left:2px solid;padding-left:7px;margin-bottom:8px}}
    .ass{{display:flex;gap:10px}}
    .ass span{{flex:1;border-bottom:1px solid #6b7581;font:italic 13px Georgia,serif;color:{BRANCO};
              padding:0 0 2px 4px}}
    .papel{{background:#0e1115}}
    .cab{{color:#7b8693;font-size:10.5px;letter-spacing:2.4px}}
    .big{{color:{BRANCO};font-size:24px;margin:4px 0 8px}}
    .pl{{display:flex;align-items:center;gap:8px;font-size:12px;color:{BRANCO};margin-bottom:5px}}
    .rg{{height:2px;background:{LARANJA};margin:6px 0 8px}}
    .cur{{width:7px;height:15px;background:{CIANO};display:inline-block}}
    .g4{{display:grid;grid-template-columns:repeat(3,1fr);gap:6px}}
    .g5{{display:grid;grid-template-columns:repeat(5,1fr);gap:5px}}
    .g3{{display:grid;grid-template-columns:repeat(3,1fr);gap:6px}}
    .it2,.it3{{background:#161a1f;border-radius:4px;height:62px;display:flex;flex-direction:column;
              align-items:center;justify-content:center;gap:3px;font-size:10.5px;color:{BRANCO};position:relative}}
    .it3{{height:52px}}
    .it2.on,.it3.on{{outline:1.5px solid {LARANJA}}}
    .it2 small{{position:absolute;left:6px;top:4px;color:#6b7581;font-size:9px}}
    .it2 b,.it3 b{{font-weight:500}}
    .mini{{color:{CINZA};font-size:9.5px}}
    .play{{color:{ARCA};font-size:15px}}
    .ic{{font-size:17px;line-height:1}}
    .jogo{{background:linear-gradient(#141b24,#26302a)}}
    .av{{display:flex;gap:8px;align-items:flex-start;background:rgba(10,12,16,.75);border-radius:5px;padding:6px 8px;
        width:300px;font-size:11px;color:#c3cad3;margin-bottom:6px}}
    .av b{{font-size:10.5px;letter-spacing:.4px}}
    .chao{{position:absolute;left:0;right:0;bottom:0;height:70px;background:#2a3528}}
    .sonda{{position:absolute;left:46%;bottom:44px;width:34px;height:26px;border-radius:6px 6px 3px 3px;
           background:#c9ced6}}
    .alvo{{position:absolute;right:14px;top:150px;font-size:11px;color:{BRANCO};background:rgba(10,12,16,.6);
          padding:3px 8px;border-radius:4px}}
    .rd{{position:absolute;left:14px;bottom:10px;font-size:13px;letter-spacing:2px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>As telas da história — três caminhos cada</div>",
         "<div class='sub'>Ele escolheu o fim 1 (o protocolo), o depois 2 (as sondas que ficaram) e o prólogo com a "
         "Arca C. As falas, a Arca e o prólogo já estão no jogo (§279–§280). Faltam três telas: o relatório final, a "
         "conversa no arquivo e a rede do depois. Os nomes dos planetas e as falas novas são exemplos.</div>",
         _bloco("O relatório final", "no último estudo do 4º planeta: o destino da Arca (ou nenhum) e o protocolo "
                "de pouso, que desliga as sondas do planeta", FINAIS),
         _bloco("A conversa, no arquivo da Terra", "tudo o que a Arca, a Dalva e as sondas disseram, para reler, e o "
                "prólogo para rever", CONVERSAS),
         _bloco("A rede, no depois", "depois do relatório final, as sondas antigas ainda ligadas, de planeta em "
                "planeta; as trazidas entram na rede e dão um presente", REDES),
         "<div class='nota'>Dá para juntar: o 3 do relatório final fecha o jogo na mesma página em que ele começa; o "
         "3 da conversa já mostra as sondas ligadas, e o 2 e o 3 da rede cabem juntos (a aba e as vozes). Os fins "
         "(cumprir, poupar, nenhum) se escrevem com a tela escolhida.</div>",
         "</body></html>"]
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_telas")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
