#!/usr/bin/env python3
"""Folha 2D da história A, a Arca (relatório §277): a escolha final e o depois do fim, três caminhos cada.

Ele escolheu o A da folha da §276 e pediu:
- tocar o coração de quem joga: a vigia, acordada sozinha, conta coisas pessoais e talvez não veja o destino;
- a sonda vai entendendo que as sondas caídas antes eram ela (cópia e continuidade);
- a escolha final pesa as vidas de quem vai descer e as sondas que foram mandadas e abandonadas, e que sentiram;
- um depois do fim, para seguir jogando com o que ganhou, num planeta ou trocando de planeta, ainda ligado à história.

O roteiro está em docs/HISTORIA.md. Esta folha mostra o arco em cima e as duas decisões dele:
- A escolha final: 1 o protocolo, 2 o relatório inteiro, 3 a balança no destino.
- O depois: 1 a colônia desce, 2 as sondas que ficaram, 3 a próxima vigia.

    python3 tools/rascunhos_historia_a.py

Saída: tools/capturas/rascunhos_historia/folha_a.png (+ .html).
"""
import os

from rascunhos_hud import foto
from rascunhos_pancada import CARTAO, CIANO, CINZA, FUNDO, LARANJA, TEXTO

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_historia")

W = 1700
ALTURA = 1760
AMBAR = "#e8b04a"
VERMELHO = "#e0675a"
BRANCO = "#eef1f4"
LILAS = "#c79cff"
PLANETAS = [("deserto", "#ff8c40"), ("gelo", "#73d9ff"), ("floresta", "#f259e6"), ("alagado", "#4dffd9")]
FONTE = "font-family='-apple-system,Helvetica,sans-serif'"


def _quebra(texto, larg):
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


# ------------------------------------------------------------------------------------------------ o arco

ARCO_VIGIA = [("a espera", "“Aqui dentro não tem dia. Eu inventei um.”"),
              ("Dalva", "“Meu turno é de vinte anos. Já foram onze.” Diz o nome."),
              ("o módulo 14", "“Era o meu. Não tenho mais onde voltar a dormir.”"),
              ("“eu não desço”", "“Alguém tem que ficar acordado para os outros dormirem.”")]
ARCO_SONDA = [("as de antes", "as caixas-pretas falam de medo; ninguém responde a elas"),
              ("a assinatura", "“Essa caixa usa a minha assinatura.” A vigia: “Eram você.”"),
              ("a mão", "“Lembro do hangar e de uma mão no meu casco.” “Só uma de nós esteve lá.”"),
              ("a sonda 5", "ainda ligada: “Se a Arca vier, não deixa me apagarem.”")]


def arco():
    w, h = W - 64, 268
    e = [f"<rect width='{w}' height='{h}' fill='#12151a' rx='6'/>"]
    x0, passo = 210, 330
    for i, (nome, cor) in enumerate(PLANETAS):
        x = x0 + i * passo
        e.append(f"<line x1='{x}' y1='26' x2='{x}' y2='{h - 50}' stroke='#262c35' stroke-width='1'/>")
        e.append(f"<circle cx='{x}' cy='30' r='13' fill='#1c2027' stroke='{cor}' stroke-width='2.4'/>")
        e.append(f"<text x='{x}' y='35' fill='{BRANCO}' font-size='12.5' font-weight='600' "
                 f"text-anchor='middle'>{i + 1}</text>")
    for k, (rot, cor, passos, y) in enumerate((("a vigia", LARANJA, ARCO_VIGIA, 72),
                                                ("a sonda", CIANO, ARCO_SONDA, 150))):
        e.append(f"<text x='18' y='{y + 4}' fill='{cor}' font-size='14' font-weight='600'>{rot}</text>")
        e.append(f"<line x1='{x0 - 40}' y1='{y}' x2='{x0 + 3 * passo + 230}' y2='{y}' stroke='{cor}' "
                 "stroke-opacity='.35' stroke-width='2'/>")
        for i, (tit, txt) in enumerate(passos):
            x = x0 + i * passo
            e.append(f"<circle cx='{x}' cy='{y}' r='4.5' fill='{cor}'/>")
            e.append(f"<text x='{x + 10}' y='{y - 8}' fill='{cor}' font-size='12' font-weight='600'>{tit}</text>")
            for j, ln in enumerate(_quebra(txt, 46)):
                e.append(f"<text x='{x + 10}' y='{y + 20 + j * 14}' fill='#c3cad3' font-size='11.3'>{ln}</text>")
    y = h - 34
    e.append(f"<text x='18' y='{y}' fill='{VERMELHO}' font-size='12.5' font-weight='600'>o drone cai</text>")
    e.append(f"<text x='{x0 - 40}' y='{y}' fill='#c3cad3' font-size='11.5'>a vigia: “Mandaram a sonda 10. Eu sei "
             "que você não é a mesma. Vou falar com você do mesmo jeito.” A queda vira destroço num planeta seguinte "
             "do mesmo bioma, com a linha daquela partida; lida, a sonda diz: “Essa era eu. Eu não lembro de "
             "cair.”</text>")
    e.append(f"<text x='{x0 - 40}' y='{y + 18}' fill='{CINZA}' font-size='11'>o arco anda pelos planetas vencidos (um "
             "por bioma, na ordem do sorteio); a vigia fala só na calma, de 3 a 5 vezes por planeta</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


# ------------------------------------------------------------------------------------------------ as telas do fim

def _destinos(sel="floresta", fichas=(6, 5, 6, 4), extra=None, apaga=None):
    """A lista dos planetas vencidos no relatório final: a bola do bioma, o nome e a ficha (seis perguntas)."""
    h = []
    for (nome, cor), ficha in zip(PLANETAS, fichas):
        pontos = "".join(f"<span class='pt' style='background:{cor if k < ficha else '#333a44'}'></span>"
                         for k in range(6))
        mais = extra(nome) if extra else ""
        h.append(f"<div class='dest{' sel' if nome == sel else ''}'><span class='bola' style='border-color:{cor}'>"
                 f"</span><span class='dn'>{nome}</span><span class='pts'>{pontos}</span>{mais}</div>")
    h.append("<div class='dest'><span class='bola' style='border-color:#5a626d'></span>"
             "<span class='dn' style='color:#8b96a3;width:auto'>nenhum: seguir procurando</span></div>")
    return "".join(h)


def tela_protocolo():
    return ("<div class='tela'><div class='tt'>relatório final</div><div class='tl'>para onde a Arca vai</div>"
            + _destinos() +
            "<div class='tl' style='margin-top:10px'>protocolo de pouso: as sondas do planeta são desligadas</div>"
            "<div class='esc'><span class='op'>cumprir</span><span class='op on'>poupar as sondas</span></div></div>")


def tela_inteiro():
    return ("<div class='tela'><div class='tt'>relatório final</div><div class='tl'>para onde a Arca vai</div>"
            + _destinos(fichas=(6, 5, 6, 4)) +
            "<div class='tl' style='margin-top:10px'>os diários das sondas</div>"
            "<div class='esc'><span class='op on'>mandar inteiro</span><span class='op'>mandar limpo</span></div>"
            "<div class='tn'>limpo: os avisos delas somem da ficha (−2 na floresta)</div></div>")


def tela_balanca():
    luzes = {"deserto": 0, "gelo": 3, "floresta": 2, "alagado": 0}

    def extra(nome):
        n = luzes[nome]
        return ("<span class='luz'>" + "".join("<span class='lz'></span>" for _ in range(n))
                + (f"<span class='lt'>{n} ligadas</span>" if n else "<span class='lt'>nenhuma</span>") + "</span>")
    return ("<div class='tela'><div class='tt'>relatório final</div><div class='tl'>a colônia · as sondas "
            "ainda ligadas</div>" + _destinos(sel="gelo", fichas=(4, 6, 5, 3), extra=extra) +
            "<div class='tn' style='margin-top:12px'>o planeta escolhido recebe a colônia; as sondas dele são "
            "desligadas no pouso. O mais seguro é onde mais delas resistiram.</div></div>")


# ------------------------------------------------------------------------------------------------ o depois

def cena_colonia():
    w, h = 470, 230
    e = [f"<defs><linearGradient id='cc' x1='0' y1='0' x2='0' y2='1'><stop offset='0' stop-color='#0d1118'/>"
         f"<stop offset='1' stop-color='#1f2a33'/></linearGradient></defs>",
         f"<rect width='{w}' height='{h}' fill='url(#cc)'/>",
         f"<path d='M0,178 C90,170 160,184 250,176 C330,168 400,182 {w},174 L{w},{h} L0,{h}Z' fill='#263028'/>"]
    for x, y, t in ((120, 70, 70), (190, 40, 110), (260, 88, 52), (330, 20, 140)):
        e.append(f"<line x1='{x + 18}' y1='0' x2='{x}' y2='{y}' stroke='#ffd9a0' stroke-opacity='.35' "
                 "stroke-width='3'/>")
        e.append(f"<path d='M{x - 7},{y} h14 l-3,12 h-8Z' fill='#c9ced6'/>")
        e.append(f"<circle cx='{x}' cy='{y + 14}' r='4' fill='#ffb46b'/>")
    e.append("<rect x='38' y='150' width='54' height='26' fill='#3a424c'/><rect x='58' y='136' width='14' "
             "height='14' fill='#3a424c'/>")
    e.append("<text x='38' y='196' fill='#8b96a3' font-size='10'>a base</text>")
    for x, y in ((236, 176), (250, 180), (300, 178)):
        e.append(f"<ellipse cx='{x}' cy='{y}' rx='12' ry='4' fill='#ffb46b' fill-opacity='.35'/>")
    e.append("<path d='M206,166 l8,-8 l10,4 l6,-6 M210,168 l-5,8 M222,166 l4,9' stroke='#9aa3ad' "
             "stroke-width='2.2' fill='none'/>")
    for x, y in ((420, 172), (432, 178), (446, 170), (440, 186), (456, 180), (410, 184)):
        e.append(f"<circle cx='{x}' cy='{y}' r='2.6' fill='{VERMELHO}'/>")
    e.append(f"<path d='M404,176 l-30,2' stroke='{VERMELHO}' stroke-width='1.5' stroke-dasharray='4 3'/>")
    e.append("<text x='392' y='206' fill='#e0675a' font-size='10'>a horda</text>")
    e.append("<text x='218' y='210' fill='#ffb46b' font-size='10'>onde as cápsulas descem</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


def cena_sondas():
    w, h = 470, 230
    e = [f"<rect width='{w}' height='{h}' fill='#12151a'/>"]
    pts = [(70, 120, "#ff8c40", 2, 1), (170, 60, "#73d9ff", 1, 1), (270, 140, "#f259e6", 2, 0),
           (360, 70, "#4dffd9", 1, 0), (430, 160, "#9aa3ad", 2, 0)]
    for (x1, y1, *_), (x2, y2, *_) in zip(pts, pts[1:]):
        e.append(f"<line x1='{x1}' y1='{y1}' x2='{x2}' y2='{y2}' stroke='#39414c' stroke-width='1.6' "
                 "stroke-dasharray='5 4'/>")
    for i, (x, y, cor, n, salvas) in enumerate(pts):
        e.append(f"<circle cx='{x}' cy='{y}' r='22' fill='#1c2027' stroke='{cor}' stroke-width='2.4'/>")
        for k in range(n):
            lx, ly = x - 8 + k * 16, y + 2
            if k < salvas:
                e.append(f"<circle cx='{lx}' cy='{ly}' r='4' fill='{CIANO}'/>")
            else:
                e.append(f"<circle cx='{lx}' cy='{ly}' r='3.4' fill='#ff3b30'/><circle cx='{lx}' cy='{ly}' r='8' "
                         "fill='none' stroke='#ff3b30' stroke-opacity='.45'/>")
        e.append(f"<text x='{x}' y='{y + 38}' fill='#8b96a3' font-size='10' text-anchor='middle'>"
                 f"{'planeta ' + str(i + 1) if i < 4 else 'o próximo'}</text>")
    e.append(f"<circle cx='26' cy='206' r='4' fill='{CIANO}'/><text x='36' y='210' fill='#c3cad3' font-size='10.5'>"
             "trazida: a voz dela entra na rede</text>")
    e.append("<circle cx='246' cy='206' r='3.4' fill='#ff3b30'/><text x='256' y='210' fill='#c3cad3' "
             "font-size='10.5'>ainda ligada, sozinha</text>")
    e.append("<text x='18' y='22' fill='#c3cad3' font-size='11.5'>a rede: 2 de 9 sondas</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


def cena_vigia():
    w, h = 470, 230
    e = [f"<rect width='{w}' height='{h}' fill='#12151a'/>"]
    e.append("<rect x='16' y='16' width='300' height='58' rx='6' fill='#0a0c10' fill-opacity='.8'/>")
    e.append(f"<path d='M30,40a9 9 0 0 1 14 0M33,43a5 5 0 0 1 8 0' stroke='{LILAS}' stroke-width='1.7' fill='none'/>")
    e.append(f"<text x='54' y='36' fill='{LILAS}' font-size='12' font-weight='600'>a vigia nova</text>")
    e.append("<text x='54' y='53' fill='#c3cad3' font-size='11.3'>Li tudo o que a Dalva escreveu. Ela falava</text>")
    e.append("<text x='54' y='67' fill='#c3cad3' font-size='11.3'>de você. Pode continuar falando comigo.</text>")
    x0 = 40
    for i in range(7):
        x = x0 + i * 62
        cor = PLANETAS[i % 4][1] if i < 4 else "#9aa3ad"
        e.append(f"<circle cx='{x}' cy='150' r='{12 if i < 4 else 10}' fill='#1c2027' stroke='{cor}' "
                 f"stroke-width='2' stroke-opacity='{1 if i < 4 else .7}'/>")
        e.append(f"<text x='{x}' y='154' fill='{BRANCO}' font-size='11' text-anchor='middle'>{i + 1}</text>")
        if i >= 4:
            e.append(f"<path d='M{x - 7},{126} l7,-8 l7,8' stroke='{VERMELHO}' stroke-width='1.6' fill='none'/>")
    e.append(f"<line x1='{x0 + 3 * 62 + 31}' y1='132' x2='{x0 + 3 * 62 + 31}' y2='172' stroke='#5a626d' "
             "stroke-dasharray='3 3'/>")
    e.append("<text x='40' y='192' fill='#8b96a3' font-size='10.5'>o arco da Dalva</text>")
    e.append("<text x='290' y='192' fill='#8b96a3' font-size='10.5'>planetas novos, mais duros</text>")
    e.append("<text x='290' y='206' fill='#8b96a3' font-size='10.5'>uma carta por planeta vencido</text>")
    return f"<svg width='{w}' height='{h}' xmlns='http://www.w3.org/2000/svg' {FONTE}>{''.join(e)}</svg>"


# ------------------------------------------------------------------------------------------------ a folha

FINS = [
    {"num": "1", "titulo": "O protocolo", "cor": LARANJA, "tela": tela_protocolo,
     "frase": "A Arca tem uma regra: quando a colônia desce, as sondas do planeta são desligadas, porque as antigas "
              "são “instáveis”. As que sentiram, e você também.",
     "pesos": [("as vidas", "o destino pela ficha de cada planeta vencido."),
               ("as sondas", "cumprir o protocolo (a colônia desce sem risco) ou poupar as sondas (as pessoas descem "
                             "ao lado de mentes que têm medo, e ninguém sabe o que isso custa).")],
     "fins": ["cumprir: “Rumo corrigido.” No dia do pouso, as sondas apagam, uma por uma. Você é a última.",
              "poupar: a vigia assina a exceção. “Vão ter medo de vocês no começo. Vocês também.”",
              "nenhum: a Arca segue procurando. A Dalva não chega. As sondas ficam sozinhas, mas ligadas."]},
    {"num": "2", "titulo": "O relatório inteiro", "cor": AMBAR, "tela": tela_inteiro,
     "frase": "Os diários das sondas de antes têm os avisos que salvam gente (“não estude o poço de noite”), e "
              "também o medo delas. Quem lê o medo aplica o protocolo.",
     "pesos": [("as vidas", "mandar inteiro: a colônia desce sabendo tudo; a ficha fica completa."),
               ("as sondas", "mandar limpo: as sondas ficam escondidas e ligadas, mas a colônia perde os avisos "
                             "delas, e a ficha cai.")],
     "fins": ["inteiro: “Ficha completa.” A colônia sabe que as sondas sentiam e as desliga com cuidado. Lê os "
              "diários em voz alta no pouso.",
              "limpo: as sondas ficam. Na primeira noite, alguém da colônia estuda o poço.",
              "nenhum: igual ao 1."]},
    {"num": "3", "titulo": "A balança no destino", "cor": CIANO, "tela": tela_balanca,
     "frase": "Uma escolha só. Cada planeta vencido mostra a chance da colônia e as sondas ainda ligadas nele. A "
              "colônia desce onde você mandar, e as sondas de lá apagam no pouso.",
     "pesos": [("as vidas", "o planeta mais seguro é onde as sondas mais lutaram; por isso ainda há sondas "
                            "ligadas nele."),
               ("as sondas", "o planeta sem sondas ligadas é o mais arriscado para a colônia.")],
     "fins": ["o mais seguro: “Rumo corrigido.” As três sondas do gelo apagam no pouso, e a vigia lê os nomes "
              "delas.",
              "o sem sondas: a colônia desce no alagado, com a ficha incompleta. Ninguém precisa apagar.",
              "nenhum: igual ao 1."]},
]

DEPOIS = [
    {"num": "1", "titulo": "A colônia desce", "cor": LARANJA, "cena": cena_colonia,
     "frase": "Ficar no planeta escolhido. “Sessenta e um anos depois”: as cápsulas descem perto da base, e a horda "
              "vem atrás delas.",
     "itens": [("O jogo", "uma luta nova: proteger cada descida até as pessoas entrarem na base. Os estudos viram "
                          "pedidos da colônia (onde plantar, onde cavar), com tudo o que foi comprado."),
               ("A história", "as primeiras falas de quem desceu; a menina do coelho; o que aconteceu com a Dalva."),
               ("Se foi “nenhum”", "não há colônia: fica só o 2 ou o 3."),
               ("Para fazer", "pesado: as cápsulas, a luta da descida, os pedidos novos.")]},
    {"num": "2", "titulo": "As sondas que ficaram", "cor": CIANO, "cena": cena_sondas,
     "frase": "Ir de planeta em planeta buscar as sondas antigas ainda ligadas, para nenhuma ficar sozinha.",
     "itens": [("O jogo", "uma ou duas sondas ligadas por planeta, longe; trazer uma é um estudo no destroço dela, "
                          "com a horda. Cada uma trazida dá um presente dela (uma tinta, uma melhoria que ela tinha)."),
               ("A história", "a voz de cada uma entra na rede do arquivo, e ela conta o que viveu sozinha. Fecha o "
                              "peso das sondas abandonadas."),
               ("Com qualquer fim", "funciona com os três fins e com o 1 ou o 3 junto."),
               ("Para fazer", "médio: usa os destroços, os estudos e o arquivo; umas 20 falas.")]},
    {"num": "3", "titulo": "A próxima vigia", "cor": LILAS, "cena": cena_vigia,
     "frase": "A Dalva sai de cena. Outra vigia acorda, lê o que ela escreveu e continua a conversa nos planetas "
              "novos.",
     "itens": [("O jogo", "planetas novos sem fim, cada um mais duro (a horda sobe de nível). Trocar de planeta "
                          "quando quiser, com tudo o que foi comprado."),
               ("A história", "uma carta por planeta vencido. A vigia nova é a mesma função com outra pessoa: o "
                              "espelho da cópia."),
               ("Com qualquer fim", "funciona com os três fins; é o que segura o “sem fim”."),
               ("Para fazer", "baixo: as cartas e a dureza dos planetas novos.")]},
]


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
    .fim{{font-size:12px;line-height:1.38;color:#c3cad3;padding-left:10px;border-left:2px solid #333a44;
         margin-bottom:4px}}
    .tela{{background:#0f1216;border-radius:6px;padding:12px 14px;height:262px;box-sizing:border-box}}
    .tt{{color:{LARANJA};font-size:13px;font-weight:600;letter-spacing:.4px;text-transform:uppercase}}
    .tl{{color:{CINZA};font-size:11px;margin:4px 0 6px}}
    .tn{{color:{CINZA};font-size:11px;line-height:1.35;margin-top:6px}}
    .dest{{display:flex;align-items:center;gap:8px;padding:4px 8px;border-radius:5px;margin-bottom:2px}}
    .dest.sel{{background:rgba(221,118,49,.16);outline:1px solid rgba(221,118,49,.6)}}
    .bola{{width:10px;height:10px;border-radius:50%;border:2.5px solid;flex:none}}
    .dn{{width:78px;font-size:12px;color:{BRANCO}}}
    .pts{{display:flex;gap:4px}}
    .pt{{width:9px;height:9px;border-radius:2px;display:inline-block}}
    .luz{{display:flex;gap:4px;align-items:center;margin-left:14px}}
    .lz{{width:7px;height:7px;border-radius:50%;background:#ff3b30;box-shadow:0 0 6px #ff3b30}}
    .lt{{color:{CINZA};font-size:10.5px;margin-left:4px}}
    .esc{{display:flex;gap:8px;margin-top:4px}}
    .op{{flex:1;text-align:center;border:1.5px solid #4a525d;border-radius:6px;padding:6px 0;font-size:12px;
        color:#c3cad3}}
    .op.on{{border-color:{LARANJA};color:{BRANCO};background:rgba(221,118,49,.12)}}
    svg{{display:block;border-radius:6px}}
    .nota{{padding:0 22px 20px;color:{CINZA};font-size:12.5px;line-height:1.45}}
    """
    h = [f"<html><head><meta charset='utf-8'><style>{css}</style></head><body>",
         "<div class='topo'>A história A: a Arca — a escolha final e o depois</div>",
         "<div class='sub'>O roteiro inteiro está em docs/HISTORIA.md. Em cima, o arco: a vigia, acordada sozinha, "
         "conta a vida dela aos poucos; a sonda descobre que as caídas antes eram ela. Embaixo, as duas decisões: "
         "como a escolha final pesa as vidas e as sondas, e como o jogo segue depois. As falas são exemplos.</div>",
         f"<div class='caixa'><div class='sec'>O arco</div><div class='secs'>os dois fios, pelos quatro planetas "
         f"vencidos</div>{arco()}</div>",
         "<div class='caixa'><div class='sec'>A escolha final: três caminhos</div><div class='secs'>no último estudo "
         "do 4º planeta. Nos três, “nenhum” (seguir procurando) é legítimo, e nenhum fim é o certo.</div>"
         "<div class='tres'>"]
    for c in FINS:
        h.append(f"<div class='c'><div><span class='n' style='color:{c['cor']}'>{c['num']}</span>"
                 f"<span class='ct'>{c['titulo']}</span></div><div class='fr'>{c['frase']}</div>{c['tela']()}"
                 + "".join(f"<div class='it'><b>{k}:</b> {v}</div>" for k, v in c["pesos"])
                 + "<div class='it'><b>os fins:</b></div>"
                 + "".join(f"<div class='fim'>{f}</div>" for f in c["fins"]) + "</div>")
    h.append("</div></div>")
    h.append("<div class='caixa'><div class='sec'>O depois: três caminhos</div><div class='secs'>o jogo continua "
             "depois do relatório final, com tudo o que foi comprado</div><div class='tres'>")
    for c in DEPOIS:
        h.append(f"<div class='c'><div><span class='n' style='color:{c['cor']}'>{c['num']}</span>"
                 f"<span class='ct'>{c['titulo']}</span></div><div class='fr'>{c['frase']}</div>{c['cena']()}"
                 + "".join(f"<div class='it'><b>{k}:</b> {v}</div>" for k, v in c["itens"]) + "</div>")
    h.append("</div></div>")
    h.append("<div class='nota'>Dá para juntar os do depois: o 1 no planeta escolhido, o 2 nos outros e o 3 "
             "segurando o sem fim. A tela do relatório final e a página da conversa no arquivo ganham folha "
             "própria quando a escolha estiver feita.</div>")
    h.append("</body></html>")
    return "".join(h)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha_a")
    with open(base + ".html", "w", encoding="utf-8") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, ALTURA)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
