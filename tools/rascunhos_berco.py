#!/usr/bin/env python3
"""Folha 2D do berço da sonda (relatório §230): três caminhos para a plataforma onde a sonda é montada.

O pedido (ele, 2026-12-10): "o que mais incomoda é esse prédio atrás dela, que tampa a visão inicial do jogador ao
iniciar o jogo. Uma plataforma mais limpa ou afastada do prédio deve resolver."

As fotos são do jogo (`godot --path . -- --foto-sonda --berco --bioma=deserto --semente=12` → tools/capturas/berco/):
a vista do começo é a câmera do jogo, 8 m atrás e 6 m acima da sonda; as plataformas são maquetes cinza e laranja
(discos e caixas), só para ver a câmera de verdade. O corte embaixo de cada caminho é desenho, em escala.

- A. O pátio aberto: uma plataforma redonda, solta, 14 m na frente da fábrica; os drones levam as peças.
- B. O casulo que abre: uma cápsula de quatro pétalas, 14 m na frente; no começo ela abre e vira plataforma.
- C. O berço que gira: 10 m na frente, a sonda montada virada para a base; no começo o disco gira meia volta.

    python3 tools/rascunhos_berco.py

Saída: tools/capturas/rascunhos_berco/folha.png (+ .html).
"""
import math
import os

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(AQUI, "capturas")
SAIDA = os.path.join(CAP, "rascunhos_berco")

W, H = 1600, 4040
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
VERMELHO = "#e0574a"
QW, QH = 740, 416  # cada foto (16:9)
CW, CH = 1496, 356  # o corte

# o corte: s = metros da fábrica para fora (o meio da fábrica em 0), y = metros acima do chão
PXM = 28.0
S0 = -10.0
CHAO = 312.0
# a câmera do jogo (CameraSonda): o pivô 4,34 m acima do foco (0,75 m), 8,07 m atrás, inclinada -0,12 rad, fov 70
CAM_ATRAS = 8.07 * math.cos(0.12)
CAM_ALTA = 0.75 + 4.34 + 8.07 * math.sin(0.12)
INCLINA = -0.12
FOV = math.radians(70.0)


def arq(nome):
    return "file://" + os.path.join(CAP, nome)


def X(s):
    return 22.0 + (s - S0) * PXM


def Y(y):
    return CHAO - y * PXM


def caixa(s0, s1, y0, y1, cor, borda="#5d6773", op=1.0, tracejado=False):
    t = " stroke-dasharray='6 5'" if tracejado else ""
    return (f"<rect x='{X(s0):.1f}' y='{Y(y1):.1f}' width='{(s1 - s0) * PXM:.1f}' height='{(y1 - y0) * PXM:.1f}' "
            f"fill='{cor}' stroke='{borda}' stroke-width='1.5' opacity='{op}'{t}/>")


def poli(pts, cor, borda="#5d6773", op=1.0, tracejado=False):
    t = " stroke-dasharray='6 5'" if tracejado else ""
    p = " ".join(f"{X(s):.1f},{Y(y):.1f}" for s, y in pts)
    return f"<polygon points='{p}' fill='{cor}' stroke='{borda}' stroke-width='1.5' opacity='{op}'{t}/>"


def rotulo(s, y, texto, cor=CINZA, tam=17, meio=True, peso=400):
    a = " text-anchor='middle'" if meio else ""
    return f"<text x='{X(s):.1f}' y='{Y(y):.1f}' fill='{cor}' font-size='{tam}' font-weight='{peso}'{a}>{texto}</text>"


def fabrica(com_berco=True, op=1.0):
    """A fábrica de lado, do modelo (tools/base_blender.py): o salão, os silos, o túnel, o portal e o berço de hoje."""
    imp, esc, lar = "#7d7468", "#2c3138", LARANJA
    s = ""
    # os silos (atrás do salão) com os tanques dourados
    s += caixa(-7.15, -3.65, 0, 8.6, "#6c645a", op=op)
    s += caixa(-6.12, -4.68, 8.6, 10.15, "#b88a3e", op=op)
    s += f"<circle cx='{X(-5.4):.1f}' cy='{Y(10.32):.1f}' r='5' fill='#ffb060' opacity='{op}'/>"
    # o salão, o andar de cima e o domo azul
    s += caixa(-8.7, 4.3, 0, 4.2, imp, op=op)
    s += poli([(-8.2, 4.2), (4.0, 4.2), (2.2, 5.6), (-6.6, 5.6)], imp, op=op)
    s += caixa(-4.9, 0.5, 5.6, 6.0, esc, op=op)
    s += caixa(-4.1, -0.3, 6.0, 6.15, CIANO, borda=CIANO, op=op)
    # o túnel e o portal
    s += caixa(2.2, 6.0, 0, 4.0, "#867c70", op=op)
    s += caixa(5.6, 6.4, 0, 4.2, esc, op=op)
    s += caixa(5.57, 6.43, 4.03, 4.68, lar, borda=lar, op=op)
    if com_berco:
        # o arco do berço (a treliça) e a plataforma
        s += caixa(7.6, 8.0, 0, 5.4, esc, op=op)
        s += caixa(7.4, 8.2, 5.15, 5.65, lar, borda=lar, op=op)
        s += caixa(4.3, 14.5, -0.2, 0.06, "#4a4e55", op=op)
    s += rotulo(-2.2, 2.0, "fábrica", "#e8e0d4", 16) if op > 0.5 else ""
    return s


def sonda(sp, frente=1.0, op=1.0, tracejado=False):
    """A sonda de lado (um pictograma em escala): as patas abertas, o corpo e a torre."""
    f = frente
    cor = "#d7d9dc"
    t = " stroke-dasharray='5 4'" if tracejado else ""
    s = ""
    for d in (-2.3, -0.9, 0.9, 2.3):  # as patas
        joelho = (sp + d * 0.75, 2.4 if abs(d) > 1 else 2.2)
        s += (f"<polyline points='{X(sp + d * 0.35):.1f},{Y(1.5):.1f} {X(joelho[0]):.1f},{Y(joelho[1]):.1f} "
              f"{X(sp + d):.1f},{Y(0.05):.1f}' fill='none' stroke='#9aa0a6' stroke-width='4' opacity='{op}'{t}/>")
    s += caixa(sp - 1.45, sp + 1.45, 1.15, 2.55, cor, borda="#8a9097", op=op, tracejado=tracejado)
    s += caixa(sp - 0.75 * f - 0.0, sp + 0.75, 2.55, 3.15, "#bfc3c8", borda="#8a9097", op=op, tracejado=tracejado) \
        if f > 0 else caixa(sp - 0.75, sp + 0.75, 2.55, 3.15, "#bfc3c8", borda="#8a9097", op=op, tracejado=tracejado)
    # o canhão aponta para a frente
    s += caixa(min(sp + 0.6 * f, sp + 2.0 * f), max(sp + 0.6 * f, sp + 2.0 * f), 2.75, 2.95, "#555b63", op=op)
    return s


def camera(sp, frente=1.0, op=1.0, tracejado=False, cone=True):
    """A câmera do jogo atrás da sonda em `sp`, olhando para `frente` (+1 para fora, -1 para a fábrica), e o que ela
    vê (o cone, no corte)."""
    cs = sp - CAM_ATRAS * frente
    cy = CAM_ALTA
    s = ""
    if cone:
        alcance = 60.0
        cima = INCLINA + FOV / 2
        baixo = INCLINA - FOV / 2
        p1 = (cs + math.cos(cima) * alcance * frente, cy + math.sin(cima) * alcance)
        # a borda de baixo bate no chão
        d = cy / -math.tan(baixo)
        p2 = (cs + d * frente, 0.0)
        s += poli([(cs, cy), p1, (cs + 60 * frente, 0.0), p2], CIANO, borda="none", op=0.09 * op)
        s += (f"<line x1='{X(cs):.1f}' y1='{Y(cy):.1f}' x2='{X(p2[0]):.1f}' y2='{Y(0):.1f}' stroke='{CIANO}' "
              f"stroke-width='1.5' opacity='{0.6 * op}' stroke-dasharray='7 5'/>")
        p3 = (cs + math.cos(cima) * 14 * frente, cy + math.sin(cima) * 14)
        s += (f"<line x1='{X(cs):.1f}' y1='{Y(cy):.1f}' x2='{X(p3[0]):.1f}' y2='{Y(p3[1]):.1f}' stroke='{CIANO}' "
              f"stroke-width='1.5' opacity='{0.6 * op}' stroke-dasharray='7 5'/>")
    t = " stroke-dasharray='4 3'" if tracejado else ""
    x, y = X(cs), Y(cy)
    s += (f"<g opacity='{op}'><rect x='{x - 13:.1f}' y='{y - 9:.1f}' width='26' height='18' rx='3' fill='{CIANO}'"
          f" stroke='#0d1116' stroke-width='1.5'{t}/>"
          f"<polygon points='{x + 13 * frente:.1f},{y - 6:.1f} {x + 23 * frente:.1f},{y - 11:.1f} "
          f"{x + 23 * frente:.1f},{y + 11:.1f} {x + 13 * frente:.1f},{y + 6:.1f}' fill='{CIANO}'/></g>")
    return s


def chao():
    s = f"<line x1='0' y1='{CHAO}' x2='{CW}' y2='{CHAO}' stroke='#6a5a4c' stroke-width='2.5'/>"
    s += f"<rect x='0' y='{CHAO}' width='{CW}' height='{CH - CHAO}' fill='#2a2420'/>"
    # a régua: 5 m
    s += (f"<line x1='{CW - 190}' y1='{CH - 6}' x2='{CW - 190 + 5 * PXM:.0f}' y2='{CH - 6}' stroke='{CINZA}' "
          f"stroke-width='3'/><text x='{CW - 182 + 5 * PXM:.0f}' y='{CH - 1}' fill='{CINZA}' font-size='14'>5 m</text>")
    return s


def cota(s0, s1, y, texto):
    return (f"<line x1='{X(s0):.1f}' y1='{Y(y):.1f}' x2='{X(s1):.1f}' y2='{Y(y):.1f}' stroke='{CINZA}' stroke-width='1.5'"
            f" marker-start='url(#seta)' marker-end='url(#seta)'/>" + rotulo((s0 + s1) / 2, y + 0.25, texto, CINZA, 14))


def disco(sp, r, alto=0.16):
    return caixa(sp - r - 0.3, sp + r + 0.3, 0, 0.1, LARANJA, borda=LARANJA) + caixa(sp - r, sp + r, 0, alto, "#5a5f66")


def corte_hoje():
    sp = 9.4
    s = chao() + fabrica()
    s += camera(sp)
    # o que a viga do portal esconde: abaixo da linha da câmera pela quina de cima da viga
    cs, cy = sp - CAM_ATRAS, CAM_ALTA
    k = (4.68 - cy) / (6.43 - cs)
    fim = cs + (0 - cy) / k
    s += poli([(6.43, 4.68), (fim, 0.0), (6.43, 0.0)], "#000", borda="none", op=0.45)
    s += (f"<line x1='{X(cs):.1f}' y1='{Y(cy):.1f}' x2='{X(fim):.1f}' y2='{Y(0):.1f}' stroke='{VERMELHO}' "
          f"stroke-width='2'/>")
    s += sonda(sp, op=0.55)
    s += rotulo(sp + 6.4, 5.2, "a viga do portal esconde a sonda", VERMELHO, 17, peso=600)
    s += rotulo(cs - 0.4, cy + 0.8, "a câmera do começo", CIANO, 15)
    s += rotulo(sp, -0.75, "o berço de hoje", CINZA, 14)
    return s


def corte_a():
    sp = 23.4
    s = chao() + fabrica(com_berco=False)
    s += caixa(4.3, 9.0, -0.2, 0.06, "#4a4e55")  # o chão impresso na saída do túnel
    s += disco(sp, 5.2)
    s += caixa(sp - 2.0, sp + 2.0, 0, 0.5, "#24282e")  # os braços deitados (dos lados, atrás da sonda no corte)
    s += camera(sp)
    s += sonda(sp)
    # um drone levando uma peça da fábrica para o pátio
    for t in (0.0, 0.33, 0.66):
        x0, y0 = 7.0 + t * 9, 2.2 + math.sin(t * math.pi) * 1.4
        s += f"<circle cx='{X(x0):.1f}' cy='{Y(y0):.1f}' r='2.5' fill='{CINZA}'/>"
    s += (f"<g transform='translate({X(14.2):.1f},{Y(3.0):.1f})'><rect x='-14' y='-4' width='28' height='7' rx='2' "
          f"fill='#c9cdd2'/><rect x='-6' y='3' width='12' height='9' fill='{LARANJA}'/></g>")
    s += rotulo(11.0, 1.2, "os drones levam as peças", CINZA, 14)
    s += cota(9.4, sp, -0.75, "14 m mais longe do prédio")
    s += rotulo(sp - CAM_ATRAS - 0.4, CAM_ALTA + 0.8, "a câmera do começo", CIANO, 15)
    return s


def corte_b():
    sp = 23.4
    s = chao() + fabrica(com_berco=False)
    s += caixa(4.3, 9.0, -0.2, 0.06, "#4a4e55")
    # a cápsula fechada (o fantasma tracejado): as pétalas de pé formando o casulo
    for lado in (-1, 1):
        dobra = sp + lado * 4.7
        topo = (dobra + lado * -1.6, 4.8)
        s += (f"<line x1='{X(dobra):.1f}' y1='{Y(0.2):.1f}' x2='{X(topo[0]):.1f}' y2='{Y(topo[1]):.1f}' "
              f"stroke='{CINZA}' stroke-width='3' stroke-dasharray='8 6'/>")
    s += rotulo(sp, 5.6, "fechada: o casulo onde a sonda é montada", CINZA, 14)
    # abertas, deitadas: a de trás e a da frente (laranja, a rampa)
    s += caixa(sp - 9.7, sp - 4.7, 0, 0.22, "#5a5f66")
    s += caixa(sp + 4.7, sp + 9.7, 0, 0.22, LARANJA, borda=LARANJA)
    s += disco(sp, 4.4)
    # as setas da abertura
    for lado in (-1, 1):
        cx, cy = X(sp + lado * 4.7), Y(0.2)
        r = 3.6 * PXM
        a0, a1 = math.radians(70), math.radians(18)
        x0, y0 = cx + lado * r * math.cos(a0), cy - r * math.sin(a0)
        x1, y1 = cx + lado * r * math.cos(a1), cy - r * math.sin(a1)
        s += (f"<path d='M{x0:.1f},{y0:.1f} A{r:.1f},{r:.1f} 0 0,{1 if lado > 0 else 0} {x1:.1f},{y1:.1f}' fill='none' "
              f"stroke='{LARANJA}' stroke-width='2' marker-end='url(#seta_l)'/>")
    s += camera(sp)
    s += sonda(sp)
    s += rotulo(sp + 7.2, -0.75, "a pétala da frente vira a rampa", LARANJA, 14)
    s += cota(9.4, sp - 5.2, -0.75, "14 m mais longe")
    s += rotulo(sp - CAM_ATRAS - 0.4, CAM_ALTA + 0.8, "a câmera do começo", CIANO, 15)
    return s


def corte_c():
    sp = 19.4
    s = chao() + fabrica(com_berco=False)
    s += caixa(4.3, 9.0, -0.2, 0.06, "#4a4e55")
    s += disco(sp, 4.6)
    s += caixa(sp - 0.35, sp + 0.35, 0, 4.2, "#a85a24", borda="#a85a24", op=0.55)  # os braços dos lados
    # antes do giro: a sonda virada para a base, a câmera do lado de fora olhando a fábrica
    s += camera(sp, frente=-1.0)
    s += sonda(sp, frente=-1.0)
    # depois do giro: a câmera do outro lado (tracejada)
    s += camera(sp, frente=1.0, op=0.55, tracejado=True, cone=False)
    s += rotulo(sp - CAM_ATRAS, CAM_ALTA + 0.8, "depois do giro", CIANO, 14)
    s += rotulo(sp + CAM_ATRAS + 0.2, CAM_ALTA + 0.8, "a câmera do começo", CIANO, 15)
    # a seta do giro
    r = 2.4 * PXM
    cx, cy = X(sp), Y(4.2)
    s += (f"<path d='M{cx + r:.1f},{cy:.1f} A{r:.1f},{r * 0.35:.1f} 0 1,1 {cx - r:.1f},{cy:.1f}' fill='none' "
          f"stroke='{LARANJA}' stroke-width='2.5' marker-end='url(#seta_l)'/>")
    s += rotulo(sp, 5.5, "o disco gira meia volta", LARANJA, 15, peso=600)
    s += cota(9.4, sp - 5.0, -0.75, "10 m mais longe")
    return s


DEFS = (f"<defs><marker id='seta' viewBox='0 0 10 10' refX='5' refY='5' markerWidth='7' markerHeight='7' "
        f"orient='auto-start-reverse'><path d='M0,0 L10,5 L0,10 z' fill='{CINZA}'/></marker>"
        f"<marker id='seta_l' viewBox='0 0 10 10' refX='5' refY='5' markerWidth='7' markerHeight='7' orient='auto'>"
        f"<path d='M0,0 L10,5 L0,10 z' fill='{LARANJA}'/></marker></defs>")


def quadro(img, legenda, extra=""):
    return (f"<div class='q'><div class='tela' style=\"background:url('{arq(img)}') center/cover\"></div>{extra}"
            f"<div class='leg'>{legenda}</div></div>")


def corte(fn, legenda):
    return (f"<div class='corte'><svg viewBox='0 0 {CW} {CH}' width='{CW}' height='{CH}' "
            f"xmlns='http://www.w3.org/2000/svg'>{DEFS}{fn()}</svg><div class='leg'>{legenda}</div></div>")


DEPOIS = (f"<div class='inset'><div class='tela_p' style=\"background:url('{arq('berco/c_gira_depois.png')}') "
          f"center/cover\"></div><div class='leg_p'>depois do giro</div></div>")

CAMINHOS = [
    ("A", "O pátio aberto", "berco/a_patio.png", "berco/a_patio_de_fora.png", "", corte_a,
     "O berço sai do prédio: uma plataforma redonda, solta, 14 m na frente da fábrica, sem nada por cima. Os drones "
     "da base levam as peças impressas da fábrica até ela, como na obra dos prédios, e os dois braços de montagem "
     "deitam no chão quando a sonda fica pronta. No começo, só a sonda e o planeta na frente; a base fica inteira "
     "atrás, para quem virar a câmera. A solda do corpo novo continua no pátio.",
     "pequeno: tirar o berço do modelo da fábrica e fazer a plataforma solta no kit Blender; a vaga, a trilha e o "
     "caminho dos drones de solda mudam de ponto"),
    ("B", "O casulo que abre", "berco/b_casulo.png", "berco/b_casulo_de_fora.png", "", corte_b,
     "Uma cápsula fechada, solta, 14 m na frente da fábrica, com quatro pétalas como as da nave. A sonda é montada "
     "lá dentro; quando o jogo começa, as pétalas abrem e deitam no chão, e a da frente (laranja) vira a rampa de "
     "saída. É o mesmo gesto da nave, que se abre ao pousar. Aberta, fica uma plataforma limpa; volta a fechar para "
     "montar um corpo novo.",
     "médio: a cápsula com as pétalas no kit Blender e a abertura no começo (uns 2 s, com a câmera de perto antes "
     "de subir)"),
    ("C", "O berço que gira", "berco/c_gira_comeco.png", "berco/c_gira_de_fora.png", DEPOIS, corte_c,
     "O berço fica 10 m na frente da fábrica, e a sonda é montada virada para a base. A primeira imagem do jogo é a "
     "base inteira (a fábrica, a nave, os painéis) com a sonda na frente. Então o disco gira meia volta (uns 3 s), a "
     "câmera gira junto e a sonda fica de frente para o planeta. Os braços de montagem ficam dos lados, de pé.",
     "médio: o disco e os braços no kit Blender e o giro no começo, com a câmera junto; o controle só depois do giro "
     "(ou o giro termina na hora se mexer)"),
]


def html():
    linhas = [f"""
<div class='cartao'>
  <div class='titulo'><b class='hoje'>Hoje:</b> o berço colado na fábrica</div>
  <div class='quadros'>{quadro("berco/hoje.png", "o começo do jogo: a câmera em cima do túnel da fábrica")}{quadro("berco/hoje_de_fora.png", "o berço de hoje, de fora")}</div>
  {corte(corte_hoje, "o corte, de lado, em escala: a câmera do jogo e o que ela vê (azul)")}
  <div class='texto'>A sonda nasce no berço colado na fábrica, virada para fora. A câmera do começo fica 8 m atrás e 6 m
  acima dela, em cima do túnel, e a viga laranja do portal esconde a sonda: é a primeira coisa que se vê no jogo. Os três
  caminhos tiram o prédio de trás da câmera.</div>
</div>"""]
    for letra, nome, comeco, fora, extra, fn, texto, custo in CAMINHOS:
        linhas.append(f"""
<div class='cartao'>
  <div class='titulo'><b>{letra}.</b> {nome}</div>
  <div class='quadros'>{quadro(comeco, "o começo do jogo (a plataforma é maquete)", extra)}{quadro(fora, "de fora")}</div>
  {corte(fn, "o corte, de lado, em escala")}
  <div class='texto'>{texto}</div>
  <div class='custo'>Para fazer: {custo}.</div>
</div>""")
    return f"""<html><head><meta charset='utf-8'><style>
body {{ margin:0; background:{FUNDO}; color:{TEXTO}; font:15px -apple-system, 'Helvetica Neue', sans-serif; }}
.topo {{ padding:24px 34px 4px; }}
.topo h1 {{ font-size:26px; margin:0 0 6px; font-weight:600; }}
.topo p {{ margin:0; color:{CINZA}; max-width:1480px; line-height:1.45; }}
.cartao {{ background:{CARTAO}; border-radius:14px; padding:16px 18px; margin:16px 34px; }}
.titulo {{ font-size:19px; margin-bottom:10px; }}
.titulo b {{ color:{LARANJA}; }}
.titulo b.hoje {{ color:{CINZA}; }}
.quadros {{ display:flex; gap:16px; }}
.q {{ position:relative; width:{QW}px; }}
.tela {{ width:{QW}px; height:{QH}px; border-radius:8px; }}
.inset {{ position:absolute; right:10px; top:10px; width:250px; }}
.tela_p {{ width:250px; height:141px; border-radius:6px; border:2px solid {CARTAO}; }}
.leg_p {{ position:absolute; left:8px; bottom:6px; font-size:12px; color:#fff; text-shadow:0 1px 3px #000; }}
.corte {{ margin-top:12px; }}
.corte svg {{ background:#12161b; border-radius:8px; display:block; }}
.leg {{ color:{CINZA}; font-size:12.5px; margin-top:5px; }}
.texto {{ color:{TEXTO}; line-height:1.45; margin-top:8px; max-width:1500px; font-size:14px; }}
.custo {{ color:{CINZA}; margin-top:6px; font-size:13px; }}
</style></head><body>
<div class='topo'><h1>O berço da sonda: três caminhos para a plataforma</h1>
<p>A fábrica fica como está; muda onde e como a sonda é montada, para o prédio sair de trás da câmera do começo. As
fotos são do jogo, com a câmera de verdade; as plataformas são maquetes cinza e laranja. O corte embaixo é desenho, em
escala.</p></div>
{''.join(linhas)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w") as f:
        f.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
