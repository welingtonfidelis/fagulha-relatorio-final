#!/usr/bin/env python3
"""As três folhas da sonda da folha de conceito dele no jogo (relatório §298; a do refino, de 3 m e seis patas com
a junta do meio, §304; o modelo: tools/sonda_refino.py).

Antes (uma Godot por vez):
  godot --path . -- --foto-sonda --vistas --bioma=deserto --semente=12         (o estúdio, sem perspectiva)
  godot --path . -- --foto-sonda --folha-modelos --bioma=deserto --semente=12  (a sonda no mundo)
  godot --path . -- --foto-sonda --fable --bioma=deserto --semente=12          (os encaixes de perto e o passo)
  godot --path . -- --foto-sonda --ombros --bioma=deserto --semente=12         (o choque das patas: choque.json)
  godot --path . -- --foto-sonda --vagas --bioma=deserto --semente=12          (a aranha, os drones e a mina saindo)
  godot --path . -- --foto-sonda --pata --bioma=deserto --semente=12           (a pata sozinha, de lado)
Rodar: python3 tools/folha_sonda_fable.py  ->  tools/capturas/folhas/folha_sonda_fable.png (o conceito, o modelo e o
jogo, de frente, de costas e de lado), folha_sonda_fable_encaixes.png (cada equipamento no lugar novo) e
folha_sonda_fable_passo.png (andando, no morro, mirando, o drone saindo; as patas de perto e o choque delas com o
corpo, relatório §299).
"""
import json
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
CAP = os.path.join(AQUI, "capturas")
SAIDA = os.path.join(CAP, "folhas")
CONCEITO = os.path.join(CAP, "conceito", "sonda_conceito.jpg")
VISTAS = os.path.join(CAP, "vistas")
JOGO = os.path.join(CAP, "sonda")
FABLE = os.path.join(CAP, "sonda_fable")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# a folha dele: 2576 × 1449, o chão em y = 1219; de cada vista, o x do meio (o eixo da torre) e o pedaço que é dela
# [x0, x1] (as vizinhas ficam fora). Eram 348 px por metro com a sonda de 2,12 m no teto da torre (§298); a do
# refino tem 2,45 m ali (ele pediu 3 m até a ponta da antena, §301): 301 px por metro
C_PX = 348.0 * 2.12 / 2.45
C_CHAO = 1219.0
C_VISTAS = {"frente": (470.0, 40.0, 900.0), "costas": (1290.0, 890.0, 1690.0), "lado": (2110.0, 1625.0, 2540.0)}
QW, QH = 620, 700  # o quadro de cada vista
POR_M = 186.0  # px por metro nos quadros retos (a sonda do refino tem 3,09 m de largura e 3 m de altura)
CHAO = 640  # o chão no quadro
MARGEM = 28

CSS = """
body { margin: 0; background: #1b1e23; color: #d9dde3; font-family: -apple-system, 'Helvetica Neue', sans-serif; }
.folha { padding: %dpx; }
h1 { font-size: 30px; margin: 0 0 4px 0; font-weight: 700; }
.sub { font-size: 16px; color: #9aa3ad; margin-bottom: 16px; line-height: 1.45; max-width: 1900px; }
.linha { display: flex; gap: 12px; margin-bottom: 12px; }
.rot { width: 190px; font-size: 18px; font-weight: 600; padding-top: 10px; }
.rot span { display: block; font-size: 14px; font-weight: 400; color: #9aa3ad; margin-top: 6px; line-height: 1.4; }
.q { position: relative; overflow: hidden; border-radius: 6px; background: #1f232b; }
.q img { position: absolute; }
.q .cheia { left: 0; top: 0; width: 100%%; height: 100%%; object-fit: cover; }
.q .inteira { object-fit: contain; }
.chao { position: absolute; left: 0; right: 0; height: 1px; background: rgba(255,255,255,0.16); }
.regua { position: absolute; left: 14px; bottom: 12px; font-size: 13px; color: #c8ced6; }
.regua div { height: 5px; background: #e8a33c; margin-bottom: 4px; border-radius: 1px; }
.cab { display: flex; gap: 12px; margin-bottom: 6px; font-size: 15px; color: #9aa3ad; }
.grade { display: grid; gap: 14px; }
.cartao .nome { font-size: 19px; font-weight: 600; margin: 8px 0 3px 0; }
.cartao .txt { font-size: 14.5px; color: #b9c0c9; line-height: 1.45; }
.tab table { border-collapse: collapse; margin: 10px 14px; font-size: 13px; width: calc(100%% - 28px); }
.tab th { text-align: left; color: #9aa3ad; font-weight: 600; padding: 4px 6px; border-bottom: 1px solid #3a404a; }
.tab td { padding: 4px 6px; border-bottom: 1px solid #2c313a; }
.tab td.n { text-align: right; white-space: nowrap; font-variant-numeric: tabular-nums; }
""" % MARGEM


def salvar(nome, corpo, largura, altura):
    os.makedirs(SAIDA, exist_ok=True)
    os.makedirs(FABLE, exist_ok=True)
    html = os.path.join(FABLE, nome + ".html")
    png = os.path.join(SAIDA, nome + ".png")
    with open(html, "w") as arq:
        arq.write('<!doctype html><html><head><meta charset="utf-8"><style>%s</style></head><body>'
                  '<div class="folha">%s</div></body></html>' % (CSS, corpo))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--screenshot={png}", f"--window-size={largura},{altura}",
                    "file://" + html], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def quadro(dentro, regua=True):
    r = ('<div class="chao" style="top:%dpx"></div><div class="regua"><div style="width:%dpx"></div>1 m</div>'
         % (CHAO, round(POR_M))) if regua else ""
    return '<div class="q" style="width:%dpx;height:%dpx">%s%s</div>' % (QW, QH, dentro, r)


def do_conceito(vista):
    """O pedaço da folha dele na escala do quadro: o eixo da torre no meio e o chão na linha."""
    cx, x0, x1 = C_VISTAS[vista]
    k = POR_M / C_PX
    w, h = 2576 * k, 1449 * k
    return quadro('<img src="%s" style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;'
                  'clip-path:inset(%.1fpx %.1fpx %.1fpx %.1fpx)">'
                  % (CONCEITO, QW / 2 - cx * k, CHAO - C_CHAO * k, w, h, 250 * k, (2576 - x1) * k, 218 * k, x0 * k))


def do_estudio(prefixo, vista, m):
    """A vista reta do bot (1200 px no lado do quadro dele, o meio da caixa no meio da foto)."""
    k = POR_M * m["lado"] / 1200.0
    alto = m["caixa"][1]
    return quadro('<img src="%s" style="left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx">'
                  % (os.path.join(VISTAS, "%s_%s.png" % (prefixo, vista)), QW / 2 - 600 * k,
                     CHAO - (600 + alto / 2 * 1200.0 / m["lado"]) * k, 1200 * k, 1200 * k))


def do_jogo(arquivo):
    return quadro('<img class="cheia" src="%s">' % arquivo, regua=False)


def linha(rotulo, sub, quadros):
    return ('<div class="linha"><div class="rot">%s<span>%s</span></div>%s</div>' % (rotulo, sub, "".join(quadros)))


def folha_vistas():
    with open(os.path.join(VISTAS, "vistas.json")) as arq:
        m = json.load(arq)
    cr, co = m["sonda_crua"], m["sonda_completa"]
    corpo = ['<h1>A sonda nova: a folha dele, o modelo e o jogo</h1><div class="sub">As três primeiras linhas na mesma '
             'escala (a régua laranja tem 1 m; a linha fina é o chão). O modelo: %s de comprimento, %s de largura e %s de altura (com '
             'tudo, %s de comprimento, pelo canhão). A RECON-02 tinha 5,13 m de largura e 4,24 m de altura; a '
             'primeira sonda desta folha, 2,6 m e 2,5 m.</div>'
             % (med(cr["caixa"][2]), med(cr["caixa"][0]), med(cr["caixa"][1]), med(co["caixa"][2])),
             '<div class="cab"><div style="width:190px"></div>%s</div>' % "".join(
                 '<div style="width:%dpx">%s</div>' % (QW, n) for n in ("Frente", "Costas", "Lado (a frente à esquerda)"))]
    corpo.append(linha("A folha dele", "o conceito, ampliado para a altura que ele pediu (3 m); os casulos dos lados "
                       "da torre não valem, e as patas são seis, com a junta do meio (as correções dele)",
                       [do_conceito(v) for v in ("frente", "costas", "lado")]))
    corpo.append(linha("O modelo, como começa", "sem perspectiva, luz de estúdio; uma metralhadora, o vão do canhão "
                       "fechado, o drone na doca", [do_estudio("sonda_crua", v, cr) for v in ("frente", "costas", "esquerda")]))
    corpo.append(linha("O modelo com tudo", "as duas metralhadoras com os foguetes em cima, o canhão, a aranha, os "
                       "drones de apoio nos cantos de trás da torre, os morteiros, e na camada da barriga o paiol "
                       "das minas e o tanque do lança-chamas",
                       [do_estudio("sonda_completa", v, co) for v in ("frente", "costas", "esquerda")]))
    corpo.append(linha("No jogo", "no deserto, com a câmera do bot (com perspectiva)",
                       [do_jogo(os.path.join(FABLE, "jogo_%s.png" % v)) for v in ("frente", "costas", "lado")]))
    salvar("folha_sonda_fable", "\n".join(corpo), MARGEM * 2 + 190 + 12 + (QW + 12) * 3, 130 + (QH + 12) * 4 + MARGEM)


def med(v):
    return ("%.2f" % v).replace(".", ",") + " m"


ENCAIXES = [
    ("encaixe_geral", "Tudo instalado", "A sonda com os nove equipamentos. A torre leva as armas que miram com ela e "
     "os três que saem dela; o casco, os morteiros nas costas e a camada da barriga."),
    ("encaixe_bercos", "2 metralhadoras e 2 lança-mísseis", "Um berço de cada lado da torre: a metralhadora rotativa "
     "na frente, a caixa de munição embaixo e a caixa de seis foguetes em cima. Sobem e descem juntos no munhão, de "
     "35° para baixo a 55° para cima, sem bater no corpo em rumo nenhum."),
    ("encaixe_canhao", "Canhão", "Na frente da torre. A torre só gira no anel: quem sobe e desce é o canhão, no "
     "munhão. Desce 18° para a frente e para trás, 16° a 17° por cima dos joelhos da frente e de trás e 15° por cima "
     "dos do meio (o cano passa a 9 cm deles)."),
    ("encaixe_aranha", "Aranha de guarda", "De pé na nuca da torre, a cabeça para cima e a barriga na parede (o "
     "pedido dele). Tem 77 % do tamanho da RECON-02: a torre cresceu 10 % e ela com a torre."),
    ("encaixe_apoio", "2 drones de apoio", "Nos cantos de trás da torre, um de cada lado, virados 45° para fora, "
     "atrás dos berços das metralhadoras (o pedido dele). Ficam a 19 cm do berço em qualquer mira e a 16 cm da aranha."),
    ("encaixe_morteiros", "Morteiro", "Os seis tubos numa mochila nas costas do casco, abaixo do giro da torre, "
     "deitados 45° para trás: o obus passa a 8 cm da aranha da nuca."),
    ("encaixe_minas", "Minas", "O paiol das minas é a metade de trás da camada da barriga, de 14 cm (era um tambor "
     "pendurado). A mina cai pela escotilha, que no jogo ficou com 30 cm de vão (eram 24 por 20 cm no rascunho) para "
     "a mina de 28 cm passar."),
    ("encaixe_chamas", "Lança-chamas", "O bico no queixo, embaixo da doca do drone, e o tanque dele na metade da "
     "frente da camada da barriga (o pedido dele: era um cilindro). O tanque aparece e some com o lança-chamas."),
    ("encaixe_doca", "Drone cérebro", "Na doca octogonal embaixo da frente. O drone tem 36 cm e a doca 53 cm (70 % "
     "da RECON-02, como o corpo)."),
    ("vaga_aranha_desce", "A aranha descendo", "Ela salta da nuca para trás e deita no pulo; cai de pé a 2,4 m atrás "
     "da sonda, anda até o lugar e crava. Na volta sobe deitada e fica de pé chegando na nuca. O bot confere: volta "
     "ao lugar do modelo, com as costas para trás."),
    ("vaga_apoio_sai", "Os drones de apoio saindo", "Decolam dos cantos de trás da torre e rondam a sonda; mandados "
     "de volta, pousam nos mesmos cantos (o bot confere: a 0 cm da vaga)."),
    ("vaga_mina", "A mina no chão", "A mina aparece no chão debaixo da escotilha da barriga, 79 cm abaixo dela, no "
     "meio das seis patas."),
]


def folha_encaixes():
    w = 620
    cart = []
    for arq, nome, txt in ENCAIXES:
        cart.append('<div class="cartao"><div class="q" style="width:%dpx;height:%dpx"><img class="cheia" '
                    'src="%s"></div><div class="nome">%s</div><div class="txt" style="width:%dpx">%s</div></div>'
                    % (w, w if arq.startswith("encaixe") else 349, os.path.join(FABLE, "%s.png" % arq), nome, w, txt))
    corpo = ['<h1>A sonda nova: cada equipamento na vaga dele</h1><div class="sub">A sonda do 3º rascunho no jogo '
             '(relatório §304): os drones de apoio nos cantos de trás da torre, a aranha de pé na nuca, e a camada '
             'da barriga com o paiol das minas e o tanque do lança-chamas. Fotos do jogo com luz de estúdio, tudo '
             'instalado; na última linha, no deserto, os três que saem da sonda.</div>',
             '<div class="grade" style="grid-template-columns:repeat(3, %dpx)">%s</div>' % (w, "".join(cart))]
    salvar("folha_sonda_fable_encaixes", "\n".join(corpo), MARGEM * 2 + w * 3 + 14 * 2,
           120 + (w + 118) * 3 + (349 + 118) + MARGEM)


PASSO = [
    ("plano", "Andando no plano", "O tripé: três patas no ar e três no chão, a 3,4 m/s. Cada passada leva 0,19 s e o "
     "pé vai até 32 cm para cada lado do descanso; o quadril gira até 31°. A junta do meio da canela dobra com a "
     "pata encolhida (o pé no ar) e estica com ela alongada."),
    ("morro", "No morro", "Subindo uma encosta de 20°: o casco quase de nível, as patas de trás esticando e as da "
     "frente dobrando na junta do meio. O descanso dos pés vai com a inclinação do casco, e o quadril não gira à toa."),
    ("garra", "Na garra", "Na encosta de 45°, de lado: o casco deita no morro (aqui visto de baixo do morro, por "
     "cima dela), os pés giram para cravar e as patas andam em onda, uma de cada lado por vez, a 2,1 m/s."),
    ("mira_baixo", "Mirando para baixo", "As metralhadoras descem 33° nos berços e o canhão 18° no munhão (15° por "
     "cima dos joelhos do meio)."),
    ("mira_cima", "Mirando para cima", "As metralhadoras sobem 55° e o canhão 20°."),
    ("drone", "O drone saindo", "Sai da doca pela frente e volta por ela; fora, o fundo da doca acende."),
]


PATAS = [
    ("/pata_lado", "A pata", "A do meio da direita sozinha, de lado (o corpo à direita). A coxa em bloco sobe para o joelho, no alto; a canela desce em duas partes, com a junta do "
     "meio entre elas, 15° dobrada para fora com a sonda de pé (o arco de aranha que ele pediu); embaixo, o tornozelo "
     "e a sapata. A junta do meio vai de 4° (a pata esticada) a 75° (toda encolhida)."),
    ("ligacao", "A ligação com o corpo", "As três patas da direita saem do casco: as dos cantos a 45° e a do meio no "
     "ombro, de lado. A coxa não sobe mais que 30° além do descanso (20° a do meio), e o joelho passa a 6 cm do giro "
     "da torre."),
]


def folha_passo():
    w, h = 800, 450
    cart = []
    for arq, nome, txt in PASSO + PATAS:
        # (as fotos de perto são quadradas: inteiras no quadro, sem cortar o pé)
        classe = "cheia inteira" if (arq, nome, txt) in PATAS else "cheia"
        cart.append('<div class="cartao"><div class="q" style="width:%dpx;height:%dpx"><img class="%s" '
                    'src="%s"></div><div class="nome">%s</div><div class="txt" style="width:%dpx">%s</div></div>'
                    % (w, h, classe, os.path.join(FABLE, (arq[1:] if arq.startswith("/") else "passo_" + arq) + ".png"), nome, w, txt))
    # os números do choque das patas (o bot `--foto-sonda --ombros` grava o choque.json)
    with open(os.path.join(FABLE, "choque.json")) as arq:
        ch = json.load(arq)
    def onde(txt):
        for de, para in (("Coxa_", "a coxa "), ("Canela_", "a canela "), ("Tarso_", "a canela de baixo "),
                         ("Pe_", "o pé "), ("Quadril_", "o quadril "), ("Canhao", "o canhão"),
                         (" FE", " da frente esquerda"), (" FD", " da frente direita"), (" ME", " do meio esquerda"),
                         (" MD", " do meio direita"), (" TE", " de trás esquerda"), (" TD", " de trás direita")):
            txt = txt.replace(de, para)
        return txt
    def cm(v):
        return ("%.1f" % v).replace(".", ",")
    linhas = "".join('<tr><td>%s</td><td class="n">%s cm</td><td>%s</td><td class="n">%s cm</td></tr>'
                     % (t["nome"], cm(t["folga_cm"]), onde(t["onde"]), cm(t["vizinhas_cm"])) for t in ch["testes"])
    linhas += ('<tr><td>mirando para baixo em volta (as armas e a torre contra as patas)</td><td class="n">%s cm</td>'
               '<td>%s</td><td></td></tr>' % (cm(ch["mira_cm"]), onde(ch["mira_onde"])))
    cart.append('<div class="cartao"><div class="q tab" style="width:%dpx;height:%dpx"><table>'
                '<tr><th>A sonda</th><th>Do corpo</th><th>Onde</th><th>Entre vizinhas</th></tr>%s</table></div>'
                '<div class="nome">O choque das patas com o corpo e entre elas</div><div class="txt" style="width:%dpx">'
                'A menor distância das patas (da coxa para baixo) ao casco, à saia, aos ombros, aos morteiros, à '
                'camada da barriga, ao bico e ao giro da torre e do canhão, e entre as patas vizinhas, medida no jogo '
                'a cada dois quadros, com tudo instalado e a toda velocidade. Nenhuma pata entra no corpo nem na '
                'vizinha.</div></div>' % (w, h, linhas, w))
    corpo = ['<h1>A sonda nova andando, mirando e soltando o drone</h1><div class="sub">Fotos do jogo, no deserto. '
             'Na última linha, as patas de perto (luz de estúdio) e o quanto elas passam do corpo.</div>',
             '<div class="grade" style="grid-template-columns:repeat(3, %dpx)">%s</div>' % (w, "".join(cart))]
    salvar("folha_sonda_fable_passo", "\n".join(corpo), MARGEM * 2 + w * 3 + 14 * 2, 120 + (h + 100) * 3 + MARGEM)


PATA_INTEIRA = [("lado", "De lado"), ("frente", "De frente"), ("quartos", "Em três quartos, por fora"),
                ("dentro", "Em três quartos, por dentro")]
PATA_PERTO = [
    ("quadril", "O quadril", "O tambor de servo grosso, de pé, em grafite, gira na torre do chassi; embaixo dele, o "
     "rolamento de aro laranja à mostra. Dois suportes blindados claros, com parafusos, levam o tambor deitado onde a "
     "coxa sobe e desce, com um rolamento de aro laranja de cada lado."),
    ("coxa", "A coxa, por baixo", "As placas claras inclinadas e chanfradas (a de cima e as duas saias), a placa cinza "
     "claro, as faixas laranja; por baixo, a viga escura, o pistão hidráulico que levanta a coxa e as duas hastes do "
     "comando. O pistão estica e encolhe quando a pata anda."),
    ("joelho", "O joelho", "A dobradiça pesada: o tambor escuro no garfo das duas guardas claras, com o pino de aro "
     "laranja e os parafusos laranja; a joelheira por fora; embaixo, o colar do segundo eixo."),
    ("canela_dentro", "A canela", "O quadro escuro de estrutura e a carcaça clara facetada, que afina para baixo, com "
     "as marcas laranja e a barra laranja na beira. Do lado de dentro, o amortecedor em pé, à mostra: o corpo, a "
     "haste e a mola."),
    ("pe", "O tornozelo e o pé", "A rótula (a bola no copo de aro laranja) com os dois estabilizadores hidráulicos, "
     "que acompanham o pé no chão torto. O pé largo de três dedos articulados: a junta, a sola grossa de borracha "
     "escura com os sulcos e a biqueira clara chanfrada; atrás, o calcanhar."),
    ("pe_lado", "O pé, de lado", "A sola de borracha tem 6 cm; os dedos abrem em leque de 72°, e o pé inteiro tem "
     "58 cm de comprido por 50 cm de largo."),
]


def folha_pata():
    """A pata sozinha (relatório §300): de pé, em fundo escuro, inteira em quatro vistas e de perto, peça por peça da
    descrição dele. Antes: godot --path . -- --foto-sonda --pata --bioma=deserto --semente=12"""
    w, h = 560, 560
    inteiras = "".join('<div class="cartao"><div class="q" style="width:%dpx;height:%dpx"><img class="cheia inteira" '
                       'src="%s"></div><div class="nome">%s</div></div>'
                       % (w, h, os.path.join(FABLE, "pata_%s.png" % arq), nome) for arq, nome in PATA_INTEIRA)
    wp = 751
    perto = "".join('<div class="cartao"><div class="q" style="width:%dpx;height:%dpx"><img class="cheia" src="%s">'
                    '</div><div class="nome">%s</div><div class="txt" style="width:%dpx">%s</div></div>'
                    % (wp, 520, os.path.join(FABLE, "pata_%s.png" % arq), nome, wp, txt) for arq, nome, txt in PATA_PERTO)
    corpo = ['<h1>A pata nova, sozinha</h1><div class="sub">Pela descrição dele: uma pata de aranha de máquina '
             'pesada, a coxa subindo e abrindo para fora, o joelho no alto e a canela descendo até o pé. É a pata do '
             'meio da direita, de pé, tirada do jogo com luz de estúdio. As cores são as três de fábrica que a pintura '
             'da oficina reconhece (o claro do casco, o laranja e o grafite), mais o metal dos pistões.</div>',
             '<div class="grade" style="grid-template-columns:repeat(4, %dpx)">%s</div>' % (w, inteiras),
             '<div style="height:18px"></div>',
             '<div class="grade" style="grid-template-columns:repeat(3, %dpx)">%s</div>' % (wp, perto)]
    salvar("folha_sonda_fable_pata", "\n".join(corpo), MARGEM * 2 + w * 4 + 14 * 3, 130 + (h + 50) + 18 + (520 + 118) * 2 + MARGEM)


def main():
    import sys
    if "--pata" in sys.argv:
        return folha_pata()
    folha_vistas()
    folha_encaixes()
    folha_passo()
    # (a folha da pata sozinha, da §300, só com `--pata`: é da pata de antes da junta do meio)


if __name__ == "__main__":
    main()
