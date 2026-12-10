#!/usr/bin/env python3
"""Folha 2D da tela de carga (relatório §227): três caminhos, para ele escolher antes de ir ao jogo.

O pedido (ele, 2026-12-08, PLANO-SONDA P6): uma tela de carga sem cara de tela de carga. A ideia do vídeo saiu
(2026-12-10): um vídeo fica defasado a cada mudança de modelo, e a descida de hoje já está, porque o módulo que desce
(a cápsula branca e laranja da `Descida`) não é a nave da base que aparece no pouso.

Hoje: a órbita, o módulo se solta, pega fogo, cai pelas nuvens, acende os retrofoguetes e some na poeira (12,4 s;
o que o jogo precisa carregar fica pronto em 1 s). Aí a cortina da poeira, laranja, com "montando..." e uma barra,
cobre a montagem do jogo (2,6 s no Mac, 3,5 s no PC, em etapas que travam a tela), e abre na base já pronta.

- A. A chegada de verdade: o que desce é a nave da base (o mesmo `nave.glb` do jogo); o fogo da entrada é a cortina
  e cobre a montagem; o fogo se apaga dentro do jogo, e a chegada que a `BaseNave` já tem (descer, abrir as pétalas,
  baixar a rampa) acontece ali, com a sonda saindo do berço. Nada é desenho à parte: muda o modelo, muda a descida.
- B. A câmera da mente: a descida vista pela câmera do drone, com a telemetria (altura, velocidade, calor) por cima
  do chão de verdade; a montagem do jogo é a estática do sinal; o sinal limpa já no jogo. Não mostra modelo nenhum.
- C. O relatório: da órbita, um corte para a página do relatório deste planeta (o nome, o bioma, as seis perguntas
  da colônia) escrita pela mente enquanto o jogo monta; uma linha fina embaixo do nome é o andamento. O mais curto.

    python3 tools/rascunhos_carga.py

Saída: tools/capturas/rascunhos_carga/folha.png (+ .html).
"""
import os
import random

from rascunhos_hud import foto

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "rascunhos_carga")
CAP = os.path.join(AQUI, "capturas")

W, H = 1600, 1775
FUNDO = "#15181d"
CARTAO = "#1c2027"
TEXTO = "#d8dde4"
CINZA = "#8b96a3"
LARANJA = "#dd7631"
CIANO = "#58d6ff"
QW, QH = 352, 198  # o quadro, 16:9


def foto_de(nome):
    return "file://" + os.path.join(CAP, nome)


def quadro(fundo, svg="", legenda="", filtro=""):
    """Um quadro do roteiro: `fundo` é uma foto do jogo (ou uma cor), `svg` o que vai por cima."""
    bg = f"background:url('{fundo}') center/cover" if fundo.startswith("file://") else f"background:{fundo}"
    return (f"<div class='q'><div class='tela' style=\"{bg};{filtro}\"></div>"
            f"<svg class='por_cima' viewBox='0 0 {QW} {QH}' xmlns='http://www.w3.org/2000/svg'>{svg}</svg>"
            f"<div class='leg'>{legenda}</div></div>")


def nave_fechada(x, y, k=1.0, fogo=False):
    """A nave da base fechada (as pétalas dobradas), de lado, para os quadros da órbita."""
    s = ""
    if fogo:
        s += (f"<ellipse cx='{x}' cy='{y + 30 * k}' rx='{26 * k}' ry='{40 * k}' fill='#ffb060' opacity='0.55'/>"
              f"<ellipse cx='{x}' cy='{y + 26 * k}' rx='{16 * k}' ry='{26 * k}' fill='#fff2c8' opacity='0.8'/>")
    s += (f"<polygon points='{x - 16 * k},{y + 18 * k} {x + 16 * k},{y + 18 * k} {x + 12 * k},{y - 18 * k} {x - 12 * k},{y - 18 * k}' "
          f"fill='#5b4a3c' stroke='#1a1410' stroke-width='1.2'/>"
          f"<polygon points='{x - 12 * k},{y - 18 * k} {x + 12 * k},{y - 18 * k} {x + 4 * k},{y - 30 * k} {x - 4 * k},{y - 30 * k}' "
          f"fill='#2c3a55' stroke='#1a1410' stroke-width='1'/>"
          f"<rect x='{x - 16 * k}' y='{y + 2 * k}' width='{32 * k}' height='{3 * k}' fill='{LARANJA}'/>"
          f"<circle cx='{x}' cy='{y - 6 * k}' r='{3 * k}' fill='{CIANO}'/>")
    return s


def telemetria(alt, vel, calor, extra=""):
    t = (f"<g font-family='Menlo, monospace' font-size='10' fill='{CIANO}'>"
         f"<text x='12' y='20'>ALT {alt}</text><text x='12' y='34'>VEL {vel}</text><text x='12' y='48'>CALOR {calor}</text></g>"
         f"<circle cx='{QW / 2}' cy='{QH / 2}' r='26' fill='none' stroke='{CIANO}' stroke-width='1.2' opacity='0.8'/>"
         f"<path d='M{QW / 2 - 40} {QH / 2}h10M{QW / 2 + 30} {QH / 2}h10M{QW / 2} {QH / 2 - 40}v10M{QW / 2} {QH / 2 + 30}v10' "
         f"stroke='{CIANO}' stroke-width='1.2'/>"
         f"<rect x='{QW - 30}' y='10' width='18' height='12' rx='3' fill='none' stroke='{CIANO}'/>"
         f"<circle cx='{QW - 21}' cy='16' r='3' fill='{CIANO}'/>")
    linhas = "".join(f"<rect x='0' y='{y}' width='{QW}' height='1' fill='#000' opacity='0.18'/>" for y in range(0, QH, 3))
    return linhas + t + extra


def estatica(semente, forca):
    r = random.Random(semente)
    s = ""
    for _ in range(int(380 * forca)):
        x, y = r.uniform(0, QW), r.uniform(0, QH)
        c = r.choice(["#ffffff", "#9fb3c2", "#2b3440"])
        s += f"<rect x='{x:.0f}' y='{y:.0f}' width='{r.uniform(2, 14):.0f}' height='1.5' fill='{c}' opacity='{r.uniform(0.3, 0.9):.2f}'/>"
    for _ in range(int(6 * forca)):
        y = r.uniform(0, QH)
        s += f"<rect x='0' y='{y:.0f}' width='{QW}' height='{r.uniform(2, 6):.0f}' fill='#c8d6e0' opacity='0.25'/>"
    return s


PERGUNTAS = ["água", "ar", "solo", "energia", "abrigo", "perigo"]


def pagina(escritas, parte):
    """A página do relatório: o nome do planeta, o bioma e as perguntas da colônia (as `escritas` primeiras)."""
    s = (f"<rect width='{QW}' height='{QH}' fill='#0f1318'/>"
         f"<text x='26' y='34' fill='{CINZA}' font-size='9' letter-spacing='2'>RELATÓRIO 1 · PARA A COLÔNIA</text>"
         f"<text x='26' y='62' fill='{TEXTO}' font-size='22' font-weight='600'>Orouko VI</text>"
         f"<text x='26' y='80' fill='{LARANJA}' font-size='11'>deserto · 13 lugares · 2 ninhos</text>"
         f"<rect x='26' y='88' width='300' height='2' fill='#2a3038'/>"
         f"<rect x='26' y='88' width='{300 * parte:.0f}' height='2' fill='{LARANJA}'/>")
    for i, p in enumerate(PERGUNTAS):
        x, y = 26 + (i % 3) * 104, 112 + (i // 3) * 38
        cor = TEXTO if i < escritas else "#3a414b"
        s += (f"<rect x='{x}' y='{y}' width='94' height='28' rx='5' fill='#161b22' stroke='{'#3b4652' if i < escritas else '#232931'}'/>"
              f"<circle cx='{x + 14}' cy='{y + 14}' r='6' fill='none' stroke='{CIANO if i < escritas else '#3a414b'}' stroke-width='1.5'/>"
              f"<text x='{x + 26}' y='{y + 18}' fill='{cor}' font-size='11'>{p}{' ?' if i < escritas else ''}</text>")
    if escritas < 6:
        s += f"<rect x='{26 + (escritas % 3) * 104 + 30}' y='{112 + (escritas // 3) * 38 + 8}' width='7' height='12' fill='{CIANO}'/>"
    s += (f"<circle cx='{QW - 34}' cy='40' r='13' fill='#20242b' stroke='#5c6570' stroke-width='2'/>"
          f"<circle cx='{QW - 34}' cy='40' r='6' fill='{CIANO}'/>")
    return s


def linha_do_tempo(fases, total=16.0):
    """A régua dos segundos: [(de, até, cor, texto)]."""
    w = 4 * QW + 3 * 14
    s = f"<svg width='{w}' height='46' xmlns='http://www.w3.org/2000/svg'>"
    for de, ate, cor, txt in fases:
        x0, x1 = de / total * w, ate / total * w
        s += (f"<rect x='{x0:.0f}' y='6' width='{max(2, x1 - x0 - 2):.0f}' height='16' rx='3' fill='{cor}'/>"
              f"<text x='{(x0 + x1) / 2:.0f}' y='18' fill='#0f1216' font-size='10.5' text-anchor='middle'>{txt}</text>")
    for k in range(0, int(total) + 1, 2):
        x = k / total * w
        s += f"<text x='{min(w - 10, max(8, x)):.0f}' y='38' fill='{CINZA}' font-size='10' text-anchor='middle'>{k} s</text>"
    return s + "</svg>"


def hoje():
    return [
        quadro(foto_de("carga_hoje/inicio_2_solta.png"), "", "o módulo se solta (a cápsula antiga)"),
        quadro(foto_de("carga_hoje/inicio_4_brasa.png"), "", "o fogo da entrada"),
        quadro(foto_de("carga_hoje/inicio_8_retro.png"), "", "retrofoguetes na poeira"),
        quadro(foto_de("carga_hoje/inicio_8b_cortina.png"), "", "a cortina com a barra (o jogo monta)"),
    ], linha_do_tempo([(0, 1.0, "#8b96a3", "carga"), (1.0, 12.4, "#6f5a4a", "a descida (já carregado; pula com um botão)"),
                       (12.4, 15.4, "#c9733f", "cortina 2,6–3,5 s"), (15.4, 16, "#7fae6d", "jogo")])


def caminho_a():
    orbita = (f"<circle cx='{QW / 2}' cy='330' r='230' fill='#c27447'/>"
              f"<circle cx='{QW / 2}' cy='330' r='230' fill='none' stroke='#f7c79a' stroke-width='6' opacity='0.35'/>"
              + nave_fechada(QW / 2 + 20, 70, 1.4))
    fogo = (nave_fechada(QW / 2, 60, 1.3, fogo=True)
            + f"<text x='{QW / 2}' y='{QH - 16}' fill='#fff2c8' font-size='11' text-anchor='middle'>o fogo dura o que a montagem durar</text>")
    return [
        quadro("radial-gradient(circle at 50% 30%, #1b2333, #07090d)", orbita, "a nave da base se solta (o nave.glb do jogo)"),
        quadro(foto_de("carga_hoje/inicio_4_brasa.png"), fogo, "o fogo da entrada cobre a montagem"),
        quadro(foto_de("base/01_chegada_descendo.png"), "", "o fogo se apaga dentro do jogo: ela desce"),
        quadro(foto_de("base/03_chegada_abrindo.png"), "", "pousa, abre as pétalas; a sonda sai do berço"),
    ], linha_do_tempo([(0, 1.0, "#8b96a3", "carga"), (1.0, 4.0, "#6f5a4a", "órbita e mergulho"),
                       (4.0, 7.5, "#e0904a", "fogo = montagem do jogo"), (7.5, 14.0, "#4f7d9a", "a chegada da BaseNave, no jogo"),
                       (14.0, 16, "#7fae6d", "jogo")])


def caminho_b():
    return [
        quadro(foto_de("carga_hoje/inicio_5_ar.png"), telemetria("31 km", "2,1 km/s", "1.650 °C"), "a câmera da mente, dentro do fogo da entrada"),
        quadro(foto_de("carga_hoje/inicio_6_nuvens.png"), telemetria("8.400 m", "910 m/s", "1.240 °C"), "o chão de verdade, com a telemetria"),
        quadro(foto_de("carga_hoje/inicio_7_chao.png"),
               telemetria("640 m", "88 m/s", "310 °C", estatica(3, 1.0)
                          + f"<text x='{QW / 2}' y='{QH - 14}' fill='{CIANO}' font-size='11' text-anchor='middle' font-family='Menlo, monospace'>SINAL ▂▃▅▇</text>"),
               "a montagem do jogo é a estática do sinal", "filter:saturate(0.5) brightness(0.8)"),
        quadro(foto_de("carga_hoje/inicio_9_pouso.png"), telemetria("0 m", "0 m/s", "41 °C", estatica(5, 0.25)), "o sinal limpa já no jogo"),
    ], linha_do_tempo([(0, 1.0, "#8b96a3", "carga"), (1.0, 7.0, "#4f7d9a", "descida pela câmera da mente"),
                       (7.0, 10.5, "#8aa5b8", "estática = montagem"), (10.5, 11.5, "#58d6ff", "limpa"), (11.5, 16, "#7fae6d", "jogo")])


def caminho_c():
    menu = (f"<circle cx='250' cy='150' r='120' fill='#c27447'/>"
            f"<text x='24' y='60' fill='{TEXTO}' font-size='15' font-weight='600'>RELATÓRIO FINAL</text>"
            f"<text x='24' y='86' fill='{TEXTO}' font-size='11'>Continuar</text>"
            f"<text x='24' y='104' fill='{LARANJA}' font-size='11'>› Novo jogo</text>"
            f"<text x='24' y='122' fill='{CINZA}' font-size='11'>Arquivo da Terra</text>")
    return [
        quadro("radial-gradient(circle at 70% 70%, #1b2333, #07090d)", menu, "a órbita: Novo jogo"),
        quadro("#0f1318", pagina(2, 0.3), "corte para o relatório; a mente escreve"),
        quadro("#0f1318", pagina(6, 1.0), "pronto: a linha laranja chegou ao fim"),
        quadro(foto_de("carga_hoje/inicio_9_pouso.png"), "", "esmaece direto no jogo"),
    ], linha_do_tempo([(0, 0.6, "#8b96a3", "corte"), (0.6, 4.6, "#c9733f", "a página, enquanto carrega e monta"),
                       (4.6, 5.4, "#58d6ff", "esmaece"), (5.4, 16, "#7fae6d", "jogo")])


CAMINHOS = [
    ("Hoje", "a descida com o módulo antigo e a cortina", hoje,
     "O módulo que desce não é a nave da base que aparece no pouso. A descida dura 12,4 s, mas o que o jogo precisa "
     "carregar fica pronto em 1 s; o resto é a cortina, uma tela laranja com texto e barra, enquanto o jogo monta "
     "parado.", "—"),
    ("A", "A chegada de verdade", caminho_a,
     "A nave da base desce (o mesmo modelo do jogo, carregado do jogo). O fogo da entrada, que já cobre a tela inteira, "
     "vira a cortina: dura o que a montagem durar, e os trancos dela somem no tremor do fogo. O fogo se apaga dentro do "
     "jogo, e a chegada que a base já tem (descer, abrir as pétalas, baixar a rampa) roda ali, mais curta, com a sonda "
     "saindo do berço. Muda o modelo, muda a descida.",
     "médio: a cena da órbita usa o nave.glb; a montagem vai para baixo do fogo; a chegada da BaseNave vira o começo do jogo"),
    ("B", "A câmera da mente", caminho_b,
     "A descida inteira vista pela câmera do drone: o chão de verdade que a descida já desenha, com a telemetria por "
     "cima (altura, velocidade, calor). A montagem do jogo é a estática do sinal: os trancos parecem interferência. O "
     "sinal limpa já com o jogo na tela. Não mostra modelo nenhum, então nada fica defasado.",
     "médio: a moldura da câmera e a estática por cima da descida de hoje; o módulo antigo sai de cena"),
    ("C", "O relatório", caminho_c,
     "Da órbita, um corte para a página do relatório deste planeta: o nome, o bioma, os lugares e as seis perguntas da "
     "colônia, que a mente escreve enquanto o jogo carrega e monta; a linha laranja embaixo do nome é o andamento. "
     "Esmaece direto no jogo. O mais curto (uns 5 s) e o que mais conta a história; perde o espetáculo da descida.",
     "baixo: uma tela de texto e ícones; a descida sai"),
]


def html():
    linhas = []
    for letra, nome, fn, texto, custo in CAMINHOS:
        quadros, regua = fn()
        titulo = f"<b>{letra}.</b> {nome}" if len(letra) == 1 else f"<b class='hoje'>{letra}:</b> {nome}"
        linhas.append(f"""
<div class='cartao'>
  <div class='titulo'>{titulo}</div>
  <div class='quadros'>{''.join(quadros)}</div>
  <div class='regua'>{regua}</div>
  <div class='texto'>{texto}</div>
  {'' if custo == '—' else f"<div class='custo'>Para fazer: {custo}.</div>"}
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
.quadros {{ display:flex; gap:14px; }}
.q {{ position:relative; width:{QW}px; }}
.tela {{ width:{QW}px; height:{QH}px; border-radius:8px; }}
.por_cima {{ position:absolute; left:0; top:0; width:{QW}px; height:{QH}px; border-radius:8px; }}
.leg {{ color:{CINZA}; font-size:12.5px; margin-top:5px; }}
.regua {{ margin-top:8px; }}
.texto {{ color:{TEXTO}; line-height:1.45; margin-top:4px; max-width:1480px; font-size:14px; }}
.custo {{ color:{CINZA}; margin-top:6px; font-size:13px; }}
</style></head><body>
<div class='topo'><h1>A tela de carga: três caminhos sem vídeo</h1>
<p>O vídeo saiu: ficaria defasado a cada mudança de modelo. Os três caminhos usam só o que o jogo já desenha. A régua
de cada um mostra os segundos de um jogo novo no Mac (no PC a montagem leva 1 s a mais).</p></div>
{''.join(linhas)}
</body></html>"""


def main():
    os.makedirs(SAIDA, exist_ok=True)
    base = os.path.join(SAIDA, "folha")
    with open(base + ".html", "w") as arq:
        arq.write(html())
    foto(base + ".html", base + ".png", W, H)
    print("RASCUNHO", base + ".png")


if __name__ == "__main__":
    main()
