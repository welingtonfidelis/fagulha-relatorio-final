#!/usr/bin/env python3
"""Folha 2D da história (relatório §276): três caminhos para o jogo ter uma história de começo, meio e fim.

O pedido (ele, 2026-12-11): "vamos pra historia, o restante pode ser depois".

Hoje há o mundo e os pedaços: a Terra manda sondas, o drone é a mente (a fagulha), as doze linhas das caixas-pretas,
a ficha da colônia com as seis perguntas, o último estudo com o feixe e o Arquivo da Terra entre as partidas. Falta
o fio: quem fala, o que se descobre de planeta em planeta e como acaba. Os caminhos diferem em quem fala e no
mistério:

- A. A Arca: uma nave com gente dormindo espera os relatórios; no fim, o jogador escolhe para onde ela vai.
- B. O que guarda o planeta: a horda é um bicho só, e o mesmo em todo planeta; no fim, transmitir tudo ou calar.
- C. A mesma fagulha: as sondas de antes são a mesma mente, com a voz da sua; as suas quedas viram destroços.

Nos três, o arco anda pelos planetas vencidos (quatro, um por bioma, e depois sem fim) e se conta nos lugares que já
existem: a descida, o aviso em cima à esquerda, a tela do fim e uma página nova no Arquivo da Terra. Sem cena e sem
voz falada. As falas da folha são exemplos.

    python3 tools/rascunhos_historia.py

Saída: tools/capturas/rascunhos_historia/folha.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_historia")

W = 1700
ALTURA = 1530
AMBAR = "#e8b04a"
OURO = "#f2c94c"
VERMELHO = "#e0675a"
BRANCO = "#eef1f4"
LINHA_W, LINHA_H = 560, 250  # o quadro do arco
BIOMA_COR = ["#ff8c40", "#73d9ff", "#f259e6", "#4dffd9"]  # só para dar cor aos quatro; a ordem é a do sorteio


# ------------------------------------------------------------------------------------------------ os quadros

def _quebra(texto, larg):
    """Quebra o texto em linhas de até `larg` letras (o SVG não quebra sozinho)."""
    linhas, atual = [], ""
    for p in texto.split():
        if atual and len(atual) + 1 + len(p) > larg:
            linhas.append(atual)
            atual = p
        else:
            atual = (atual + " " + p).strip()
    if atual:
        linhas.append(atual)
    return linhas


def arco(cor, passos, fim):
    """O arco pelos quatro planetas vencidos: um círculo por planeta e o que acontece nele, e o fim."""
    w, h = LINHA_W, LINHA_H
    e = [f"<rect width='{w}' height='{h}' fill='#12151a'/>"]
    y = 44
    xs = [62 + i * 118 for i in range(4)]
    e.append(f"<line x1='{xs[0]}' y1='{y}' x2='{w - 24}' y2='{y}' stroke='#3a414c' stroke-width='2'/>")
    e.append(f"<path d='M{w - 24},{y - 6} l10,6 l-10,6Z' fill='#3a414c'/>")
    for i, (x, (tit, txt)) in enumerate(zip(xs, passos)):
        c = BIOMA_COR[i]
        e.append(f"<circle cx='{x}' cy='{y}' r='15' fill='#1c2027' stroke='{c}' stroke-width='2.5'/>")
        e.append(f"<text x='{x}' y='{y + 5}' fill='{BRANCO}' font-size='13' font-weight='600' "
                 f"text-anchor='middle'>{i + 1}</text>")
        e.append(f"<text x='{x - 52}' y='{y + 36}' fill='{cor}' font-size='11.5' font-weight='600'>{tit}</text>")
        for k, ln in enumerate(_quebra(txt, 19)):
            e.append(f"<text x='{x - 52}' y='{y + 53 + k * 14}' fill='#c3cad3' font-size='11'>{ln}</text>")
    e.append(f"<text x='{xs[0] - 50}' y='18' fill='{CINZA}' font-size='10.5'>o planeta vencido: 1º, 2º, 3º e 4º "
             "(um por bioma, na ordem do sorteio)</text>")
    e.append(f"<text x='{w - 16}' y='{y + 20}' fill='{CINZA}' font-size='10.5' text-anchor='end'>depois:</text>")
    e.append(f"<text x='{w - 16}' y='{y + 34}' fill='{CINZA}' font-size='10.5' text-anchor='end'>sem fim</text>")
    e.append(f"<rect x='14' y='{h - 50}' width='{w - 28}' height='38' rx='6' fill='#1c2027' stroke='{cor}' "
             "stroke-opacity='.55'/>")
    e.append(f"<text x='26' y='{h - 34}' fill='{cor}' font-size='11.5' font-weight='600'>O fim</text>")
    for k, ln in enumerate(_quebra(fim, 92)):
        e.append(f"<text x='70' y='{h - 34 + k * 14}' fill='{BRANCO}' font-size='11.3'>{ln}</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' " \
           f"font-family='-apple-system,Helvetica,sans-serif'>{''.join(e)}</svg>"


def _icone(nome, cor):
    """Os ícones dos avisos (os mesmos traços do `Icones` do jogo, simplificados)."""
    d = {
        "sinal": "<path d='M5 15a9 9 0 0 1 14 0M8 18a5 5 0 0 1 8 0'/><circle cx='12' cy='20.5' r='1'/>",
        "caixa": "<path d='M3.5 8l8.5-4.5L20.5 8v9L12 21.5 3.5 17z'/><path d='M3.5 8L12 12.5 20.5 8M12 12.5v9'/>",
        "olho": "<path d='M2.5 12s3.5-6 9.5-6 9.5 6 9.5 6-3.5 6-9.5 6-9.5-6-9.5-6z'/><circle cx='12' cy='12' r='2.6'/>",
        "descida": "<path d='M12 3v13M7 11l5 5 5-5M5 20h14'/>",
    }[nome]
    return f"<svg width='18' height='18' viewBox='0 0 24 24' fill='none' stroke='{cor}' stroke-width='1.7' " \
           f"stroke-linecap='round' stroke-linejoin='round'>{d}</svg>"


def avisos(itens):
    """Como as falas aparecem no jogo: o aviso em cima à esquerda (o mesmo do diário das caixas-pretas)."""
    h = ["<div class='tela'>"]
    for onde, icone, cor, tit, txt in itens:
        h.append(f"<div class='onde'>{onde}</div><div class='av'><div class='ic'>{_icone(icone, cor)}</div><div>"
                 f"<div class='at' style='color:{cor}'>{tit}</div><div class='ax'>{txt}</div></div></div>")
    h.append("</div>")
    return "".join(h)


def fim_a():
    """O relatório final da Arca: o destino entre os planetas vencidos, pela ficha de cada um."""
    linhas = []
    for nome, cor, ficha in (("deserto", BIOMA_COR[0], 6), ("gelo", BIOMA_COR[1], 5),
                             ("floresta", BIOMA_COR[2], 6), ("alagado", BIOMA_COR[3], 4)):
        pontos = "".join(f"<span class='pt' style='background:{cor if k < ficha else '#333a44'}'></span>"
                         for k in range(6))
        sel = " sel" if nome == "floresta" else ""
        linhas.append(f"<div class='dest{sel}'><span class='bola' style='border-color:{cor}'></span>"
                      f"<span class='dn'>{nome}</span><span class='pts'>{pontos}</span></div>")
    linhas.append("<div class='dest'><span class='bola' style='border-color:#5a626d'></span>"
                  "<span class='dn' style='color:#8b96a3'>nenhum: seguir procurando</span></div>")
    return ("<div class='fim'><div class='ft' style='color:" + LARANJA + "'>o relatório final</div>"
            + "".join(linhas) + "<div class='fn'>a ficha de cada planeta: as seis perguntas</div></div>")


def fim_b():
    """O coração e a escolha: transmitir tudo ou calar."""
    svg = ("<svg width='280' height='92' xmlns='http://www.w3.org/2000/svg'>"
           "<defs><radialGradient id='cor'><stop offset='0' stop-color='#ffb46b'/>"
           "<stop offset='.5' stop-color='#a2462a' stop-opacity='.7'/><stop offset='1' stop-color='#3a1a14' "
           "stop-opacity='0'/></radialGradient></defs>"
           "<rect width='280' height='92' fill='#12151a'/>"
           "<path d='M0,78 C60,70 90,82 140,74 C190,66 220,80 280,72 L280,92 L0,92Z' fill='#2a2522'/>"
           "<ellipse cx='140' cy='62' rx='70' ry='34' fill='url(#cor)'/>"
           "<path d='M104,74 C112,40 126,30 140,28 C154,30 168,40 176,74' fill='none' stroke='#c9774a' "
           "stroke-width='2.4'/>"
           "<path d='M118,74 C122,52 130,44 140,42 C150,44 158,52 162,74' fill='none' stroke='#e0905a' "
           "stroke-width='1.8'/>"
           + "".join(f"<path d='M{x},{74} q{d},-18 {d * 2},-30' stroke='#7a3f2b' stroke-width='1.6' fill='none'/>"
                     for x, d in ((60, 6), (88, 4), (196, -4), (224, -6)))
           + "</svg>")
    return ("<div class='fim'><div class='ft' style='color:" + AMBAR + "'>o coração do planeta</div>" + svg
            + "<div class='esc'><span class='op' style='border-color:" + AMBAR + "'>transmitir tudo</span>"
            "<span class='op' style='border-color:#5a626d'>calar</span></div>"
            "<div class='fn'>transmitir: a colônia vem, e vai ter de queimar o planeta. Calar: ele fica com eles, e "
            "a Terra procura outro.</div></div>")


def fim_c():
    """A sua queda vira o destroço de uma partida seguinte."""
    svg = ["<svg width='280' height='104' xmlns='http://www.w3.org/2000/svg' "
           "font-family='-apple-system,Helvetica,sans-serif'><rect width='280' height='104' fill='#12151a'/>"]
    for x0, tit, cor in ((14, "partida 3: o drone cai", VERMELHO), (150, "partida 5, o mesmo bioma", CIANO)):
        svg.append(f"<rect x='{x0}' y='18' width='116' height='72' rx='5' fill='#1f3a42' fill-opacity='.55' "
                   f"stroke='#2f4650'/>")
        svg.append(f"<text x='{x0}' y='12' fill='{cor}' font-size='10.5' font-weight='600'>{tit}</text>")
    svg.append("<path d='M58,52 l8,8 M66,52 l-8,8' stroke='#e0675a' stroke-width='2.4'/>")
    svg.append("<circle cx='62' cy='56' r='13' fill='none' stroke='#e0675a' stroke-opacity='.5'/>")
    svg.append("<path d='M188,62 l10,-8 l12,4 l6,-6 M194,64 l-6,8 M206,60 l4,10' stroke='#8b96a3' "
               "stroke-width='2' fill='none'/>")
    svg.append("<circle cx='204' cy='52' r='2.6' fill='#ff3b30'/><circle cx='204' cy='52' r='7' fill='none' "
               "stroke='#ff3b30' stroke-opacity='.45'/>")
    svg.append("<path d='M132,54 h14' stroke='#5a626d' stroke-width='1.6'/><path d='M146,50 l5,4 l-5,4Z' "
               "fill='#5a626d'/>")
    svg.append("</svg>")
    return ("<div class='fim'><div class='ft' style='color:" + CIANO + "'>a sua queda vira destroço</div>"
            + "".join(svg)
            + "<div class='av' style='margin-top:6px'><div class='ic'>" + _icone("caixa", CIANO) + "</div><div>"
            "<div class='at' style='color:" + CIANO + "'>caixa-preta · sonda 9</div><div class='ax'>“Caí no alagado, "
            "de noite, no terceiro estudo. Perdi o corpo duas vezes. Ia para a torre de vapor.”</div></div></div>"
            "<div class='fn'>a linha sai da partida de verdade: o lugar, a hora, os corpos, o estudo.</div></div>")


# ------------------------------------------------------------------------------------------------ a folha

CAMINHOS = [
    {"letra": "A", "titulo": "A Arca", "cor": LARANJA,
     "frase": "Uma nave com gente dormindo está a caminho, e os relatórios da sonda decidem onde ela desce.",
     "itens": [
         ("Quem fala", "a Arca (a nave, em linhas curtas e frias) e a vigia, a única acordada a bordo, que lê "
                       "tudo e começa a escrever de volta."),
         ("O mistério", "para onde a Arca vai, e quanto ela aguenta esperar."),
         ("No jogo", "a ficha da colônia vira a nota do planeta (as seis perguntas e o que se achou). Na descida, "
                     "uma linha da Arca; na calma, a vigia de vez em quando; na tela do fim, a resposta."),
         ("O fim", "no 4º planeta, o relatório final escolhe o destino: um dos planetas vencidos, ou nenhum. "
                   "Os dois são legítimos."),
         ("Para fazer", "médio: umas 30 falas, a nota de cada planeta no arquivo e a tela do relatório final "
                        "(com folha antes)."),
     ],
     "passos": [("A espera", "a Arca: 3.400 dormindo, 61 anos de viagem. “Aguardamos o seu relatório.”"),
                ("A vigia", "ela acorda para ler e pergunta coisas pequenas: como é a noite aí."),
                ("A pressa", "a Arca perde um módulo de sono: “Perdemos 212. Precisamos escolher logo.”"),
                ("O relatório", "o último estudo carrega a escolha do destino.")],
     "fim": "o jogador escolhe o planeta (ou nenhum). “Rumo corrigido.” ou “Seguimos procurando.” A vigia "
            "escreve a última linha, diferente em cada fim.",
     "avisos": [("na descida", "descida", LARANJA, "Arca",
                 "3.400 dormindo. Aguardamos o seu relatório."),
                ("na calma", "sinal", LARANJA, "a vigia",
                 "Li sobre a noite daí. Aqui não tem noite. Tem só o corredor."),
                ("na tela do fim", "sinal", LARANJA, "Arca",
                 "Recebido. A água deste planeta foi anotada.")],
     "final": fim_a},
    {"letra": "B", "titulo": "O que guarda o planeta", "cor": AMBAR,
     "frase": "A horda não é um bando de bichos: é um ser só, que acorda quando o planeta é lido.",
     "itens": [
         ("Quem fala", "a própria sonda, num diário curto do que vai entendendo, e as caixas-pretas das de antes."),
         ("O mistério", "o que é a horda, por que ela guarda os lugares e por que as carcaças ficam ocas."),
         ("No jogo", "ler é avançar na história: cada espécie lida, cada tipo de lugar e cada ninho caído abre "
                     "uma linha. O último estudo do 4º planeta é num lugar novo: o coração."),
         ("O fim", "no coração, a transmissão final é uma escolha: transmitir tudo ou calar."),
         ("Para fazer", "médio a pesado: umas 30 falas ligadas às leituras, o coração (um lugar e um modelo novos) "
                        "e a tela da escolha (com folha antes)."),
     ],
     "passos": [("Os lugares", "lidos três: “Eles não guardam os lugares. Os lugares são parte deles.”"),
                ("Os ninhos", "um ninho cai: “Os ninhos se falam por baixo. Quando um cai, os outros sabem.”"),
                ("O mesmo grito", "“O grito daqui é o mesmo do outro planeta.” É um ser só, em todo lugar."),
                ("O coração", "o último estudo é o coração dele, e a horda maior do jogo.")],
     "fim": "transmitir tudo (a colônia vem, e vai ter de queimar o planeta) ou calar (o planeta fica com eles, e "
            "a Terra procura outro). Nenhum é o certo.",
     "avisos": [("ao ler uma espécie", "olho", AMBAR, "diário",
                 "As carcaças secam ocas. O que havia dentro voltou para o chão."),
                ("na caixa-preta", "caixa", AMBAR, "caixa-preta",
                 "Eles não querem a sonda. Querem o drone."),
                ("na descida do 4º", "descida", AMBAR, "diário",
                 "O chão daqui respira igual. Ele chegou antes de mim.")],
     "final": fim_b},
    {"letra": "C", "titulo": "A mesma fagulha", "cor": CIANO,
     "frase": "As sondas de antes eram a mesma mente: as caixas-pretas falam com a sua voz, e as suas quedas ficam "
              "no mapa.",
     "itens": [
         ("Quem fala", "as sondas de antes, que são você, e uma vez só, no fim, a Terra."),
         ("O mistério", "quem é você, quantas vezes já caiu e se alguém ainda escuta."),
         ("No jogo", "a descida diz o número da sonda (o do arquivo). Onde o seu drone caiu numa partida, nasce, "
                     "num planeta seguinte do mesmo bioma, um destroço com a caixa-preta escrita por aquela "
                     "partida."),
         ("O fim", "vencido o 4º planeta, a primeira resposta da Terra, de uma palavra. O arquivo abre o "
                   "relatório final: todas as sondas, as quedas e os planetas."),
         ("Para fazer", "baixo a médio: usa as caixas-pretas e o arquivo que já existem. Umas 20 falas, a queda "
                        "guardada no arquivo e a página do relatório final."),
     ],
     "passos": [("A assinatura", "lidas três caixas: “A assinatura delas é a mesma do meu drone.”"),
                ("As suas quedas", "o destroço de uma partida sua aparece no mapa, com a sua linha."),
                ("O silêncio", "“A Terra não responde há 31 anos. O arquivo ainda grava. Eu sigo.”"),
                ("A resposta", "o feixe do último estudo sobe, e desta vez alguém responde.")],
     "fim": "“Recebido.” A primeira resposta, depois de todas as sondas. O Arquivo da Terra abre o relatório final "
            "na voz dela: o que a mente viu, em cada corpo.",
     "avisos": [("na descida", "descida", CIANO, "sonda 9",
                 "A mesma mente, um corpo novo. Caí 8 vezes antes desta."),
                ("na caixa-preta", "caixa", CIANO, "caixa-preta · sonda 4",
                 "Se você está lendo isto, você sou eu. Não estude o poço de noite."),
                ("na tela do fim", "sinal", CIANO, "Terra",
                 "Recebido.")],
     "final": fim_c},
]

TABELA = [
    ("", "Quem fala", "O mistério", "O fim", "Muda no jogo", "Para fazer"),
    ("Hoje", "as 12 linhas das caixas-pretas", "—", "o feixe do último estudo; sem fim de história",
     "—", "—"),
    ("A. A Arca", "a Arca e a vigia", "para onde a Arca vai", "o jogador escolhe o planeta, ou nenhum",
     "a ficha da colônia vira a nota do planeta", "médio"),
    ("B. O que guarda o planeta", "a própria sonda", "o que é a horda", "transmitir tudo ou calar",
     "ler (espécies, lugares, ninhos) abre a história; o coração", "médio a pesado"),
    ("C. A mesma fagulha", "as sondas de antes, com a sua voz", "quem é você", "a primeira resposta da Terra",
     "as suas quedas viram destroços", "baixo a médio"),
]


def html():
    css = f"""
    body{{margin:0;background:{FUNDO};font:13px -apple-system,Helvetica,sans-serif;color:{TEXTO};width:{W}px}}
    .topo{{padding:18px 22px 4px;font-size:24px;font-weight:600}}
    .sub{{padding:0 22px 12px;color:{CINZA};font-size:13.5px;line-height:1.45}}
    .hoje{{margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:10px 14px;font-size:13px;color:#c3cad3;
          line-height:1.45}}
    .hoje b{{color:{BRANCO}}}
    .linha{{display:flex;gap:14px;margin:0 16px 14px;background:{CARTAO};border-radius:10px;padding:12px 14px}}
    .txt{{width:330px;flex:none}}
    .letra{{font-size:30px;font-weight:700;margin-right:8px}}
    .tit{{font-size:20px;font-weight:600}}
    .frase{{margin:6px 0 10px;font-size:13.5px;line-height:1.4;color:{BRANCO}}}
    .item{{margin:0 0 6px;font-size:12.3px;line-height:1.38;color:#c3cad3}}
    .item b{{color:{BRANCO};font-weight:600}}
    .col{{display:flex;flex-direction:column;gap:4px}}
    .cap{{color:{CINZA};font-size:11px;text-transform:uppercase;letter-spacing:.5px}}
    svg{{display:block;border-radius:6px}}
    .tela{{width:330px;height:250px;border-radius:6px;padding:8px 10px;box-sizing:border-box;
          background:linear-gradient(#1b2129,#262a2a 70%,#3a3128)}}
    .onde{{color:#7d8794;font-size:10px;margin:6px 0 2px}}
    .av{{display:flex;gap:8px;align-items:flex-start;background:rgba(10,12,16,.55);border-radius:6px;
        padding:6px 8px}}
    .ic{{flex:none;margin-top:1px}}
    .at{{font-size:12px;font-weight:600}}
    .ax{{font-size:11.5px;color:#c3cad3;line-height:1.35}}
    .fim{{width:300px;height:250px;box-sizing:border-box;background:#12151a;border-radius:6px;padding:10px}}
    .ft{{font-size:12.5px;font-weight:600;margin-bottom:8px}}
    .fn{{color:{CINZA};font-size:11px;line-height:1.35;margin-top:8px}}
    .dest{{display:flex;align-items:center;gap:8px;padding:5px 8px;border-radius:5px;margin-bottom:3px}}
    .dest.sel{{background:rgba(221,118,49,.18);outline:1px solid rgba(221,118,49,.6)}}
    .bola{{width:11px;height:11px;border-radius:50%;border:2.5px solid;flex:none}}
    .dn{{width:96px;font-size:12px;color:{BRANCO}}}
    .pts{{display:flex;gap:4px}}
    .pt{{width:9px;height:9px;border-radius:2px;display:inline-block}}
    .esc{{display:flex;gap:10px;margin-top:10px}}
    .op{{flex:1;text-align:center;border:1.5px solid;border-radius:6px;padding:7px 0;font-size:12.5px;
        color:{BRANCO}}}
    table.t{{margin:4px 16px 14px;border-collapse:collapse;width:{W - 32}px;font-size:13px}}
    .t td{{padding:7px 10px;border-bottom:1px solid #2a3039}}
    .t tr:first-child td{{color:{CINZA};font-size:12px;text-transform:uppercase;letter-spacing:.5px}}
    .t td:first-child{{font-weight:600;width:200px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A história — três caminhos</div>",
         "<div class='sub'>O fio que falta: quem fala, o que se descobre de planeta em planeta e como acaba. Nos "
         "três, o arco anda pelos planetas vencidos (quatro, um por bioma; depois, sem fim) e se conta onde o jogo "
         "já fala: a descida, o aviso em cima à esquerda, a tela do fim e uma página nova no Arquivo da Terra. Sem "
         "cena e sem voz falada; poucas linhas, curtas. As falas daqui são exemplos.</div>",
         "<div class='hoje'><b>Hoje:</b> o mundo está posto (a Terra manda sondas; o drone é a mente, a fagulha; a "
         "horda acorda com o estudo) e há pedaços soltos: as 12 linhas das caixas-pretas (“Transmiti tudo o que "
         "li. A Terra não respondeu.”), a ficha da colônia com as seis perguntas, o feixe do último estudo e o "
         "Arquivo da Terra entre as partidas. Não há quem responda, nem um mistério, nem um fim.</div>"]
    for c in CAMINHOS:
        h.append("<div class='linha'><div class='txt'>"
                 f"<span class='letra' style='color:{c['cor']}'>{c['letra']}</span><span class='tit'>{c['titulo']}</span>"
                 f"<div class='frase'>{c['frase']}</div>"
                 + "".join(f"<div class='item'><b>{k}:</b> {v}</div>" for k, v in c["itens"])
                 + "</div>")
        h.append(f"<div class='col'><span class='cap'>o arco</span>{arco(c['cor'], c['passos'], c['fim'])}</div>")
        h.append(f"<div class='col'><span class='cap'>como aparece</span>{avisos(c['avisos'])}</div>")
        h.append(f"<div class='col'><span class='cap'>o fim</span>{c['final']()}</div></div>")
    h.append("<table class='t'>" + "".join("<tr>" + "".join(f"<td>{x}</td>" for x in linha) + "</tr>"
                                            for linha in TABELA) + "</table>")
    h.append("<div class='nota'>Dá para juntar: o C (as suas quedas viram destroços, com a sua voz) cabe em "
             "qualquer um, e o A e o B se somam (a Arca espera, e o que a sonda descobre sobre a horda pesa na "
             "escolha). Quatro planetas no arco é uma proposta: quantos planetas é decisão sua.</div>")
    h.append("</body></html>")
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
