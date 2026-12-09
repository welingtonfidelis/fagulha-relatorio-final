"""O corpo novo da RECON-02 em 2D (ele, 2026-12-09, relatório §204): a descrição dele (quebrar a caixa em placas de
armadura, alargar o meio onde ficam as patas do meio, detalhes assimétricos, emendas, rebites, alças, grades, cabos
blindados, encaixe redondo na frente) e a imagem que ele mandou (`docs/referencias/corpo_recon02_mod.webp`: a casca
clara de quinas chanfradas sobre a saia grafite, os encaixes redondos das patas nas pontas e a engrenagem no meio, os
ombros no meio, as grades laranja atrás). Três caminhos:

  A. Como a imagem: a casca chanfrada sobre a saia grafite; os tambores da frente e de trás dentro de molduras
     redondas e o do meio dentro de uma engrenagem laranja, sob um ombro blindado; mangueiras laranja entre eles;
     placas com cantoneiras e alças; atrás, as grades laranja, o bloco das mangueiras e a caixa de serviço à direita.
  B. Ombros blindados: o meio bem mais largo, ombros altos de duas camadas que engolem o tambor do meio (a pata sai
     de dentro deles, com a engrenagem e os pistões à mostra); a casca de quinas cortadas em 45° na planta.
  C. O de hoje vestido: a caixa de hoje (a armadura em níveis) com os detalhes da imagem e a assimetria da
     descrição: a caixa de ventilação no flanco esquerdo, a caixa de serviço atrás à direita, os conduítes blindados
     embaixo.

O anel dentado da torre da imagem fica de fora nos três: a torre está na bola (sem anéis, o pedido dele, §202). No teto,
só chapas baixas como as de hoje (a torre inclina 20° por cima delas). O desgaste e a sujeira nas frestas são material
(o acabamento, por último).

Os desenhos saem do mesmo modelo do jogo (`tools/recon02.py`). Ele escolheu o B (§205): o corpo B e as peças comuns
foram para `tools/recon02.py` (`corpo_b`, o `CORPO` do jogo, com os ombros 6 cm mais para dentro que na 1ª folha);
aqui ficam o A e o C.

Rodar: python3 tools/recon02_corpo2.py  ->  tools/capturas/corpo2/folha_corpo2.png (os três lado a lado) e
folha_corpo2_a/b/c.png (as seis vistas de cada um, como a imagem dele)
"""
import math
import os
import subprocess

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, cilindro, loft, norm, soma, vez
from recon02 import (COR, UP, Z, Y_BARRIGA, Y_TETO, BAIAS, QUADRIS, alca, caixa, cola, corpo_b, corpo_imagem, engrenagem,
                     grade, mangueira, moldura_redonda, painel, parafuso, trapezio, viga)
from recon02_corpo import da_perna, tres_quartos
from recon02_junta import da_torre

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "corpo2")


# ---------------------------------------------------------------- A. como a imagem


A_CASCA = ((1.56, 0.55, -1.50, 1.50, 0.12), (2.20, 0.55, -1.54, 1.52, 0.14), (Y_TETO, 0.37, -1.34, 1.30, 0.10))
A_SAIA = ((Y_BARRIGA, 0.40, -1.28, 1.28, 0.10), (1.58, 0.50, -1.44, 1.44, 0.12))


def ombro_a(P, s, casca):
    """O ombro do meio da imagem: um trapézio claro em cima do tambor do meio, com a quina de cima chanfrada, a placa
    de cima com as cantoneiras, o farol redondo na face da frente e a alça."""
    o = Peca(loft(trapezio(((1.99, 0.03), (2.20, 0.0), (2.29, 0.07)), 0.53, 0.78, 0.44, 0.30, s)), COR["casco"])
    P.append(o)
    lado = (s, 0, 0)
    painel(P, o, COR["casco"], (s * 0.775, 2.10, 0.0), lado, UP, 0.48, 0.13, nivel=-1)
    for z in (-0.18, 0.18):
        parafuso(P, o, (s * 0.777, 2.10, z), lado)
    # o farol redondo na face da frente do ombro (a imagem, de frente)
    nf = norm((s * 0.14, 0.0, 0.25))
    c = (s * 0.66, 2.11, 0.367)
    P.append(cilindro(c, soma(c, vez(nf, 0.035)), 0.055, n=16, cor=COR["grafite"]))
    P.append(cilindro(soma(c, vez(nf, 0.035)), soma(c, vez(nf, 0.04)), 0.04, n=16, cor=COR["farol"], emite=True))
    alca(P, (s * 0.62, 2.29, -0.12), (s * 0.62, 2.29, 0.12), UP, alto=0.04)


def corpo_a_imagem(P, tem, em_casa, mente):
    corpo_imagem(P, tem, em_casa, mente, A_CASCA, A_SAIA, ombro_a)


# ---------------------------------------------------------------- C. o de hoje vestido


def corpo_c_vestido(P, tem, em_casa, mente):
    """O corpo A de hoje com os detalhes da imagem e a assimetria da descrição."""
    r.corpo_a(P, tem, em_casa, mente)
    w, zb = r.corpo_w, r.corpo_zb
    for s in (-1, 1):
        lado = (s, 0, 0)
        for zq in (QUADRIS[0], QUADRIS[2]):
            moldura_redonda(P, (s * (w(1.62) - 0.01), 1.62, zq), lado, 0.29)
        engrenagem(P, (s * w(1.62), 1.62, 0.0), lado, 0.26)
        # o conduíte blindado embaixo, com as braçadeiras, e as mangueiras até os encaixes
        y = 1.27
        P.append(cilindro((s * 0.47, y, -1.10), (s * 0.47, y, 1.10), 0.034, n=12, cor=COR["grafite"]))
        for z in (-0.9, -0.42, 0.42, 0.9):
            P.append(caixa((s * 0.47, y, z), (0.09, 0.085, 0.04), cor=COR["escuro"]))
        for zs in (1, -1):
            mangueira(P, [(s * 0.50, 1.33, zs * 1.04), (s * 0.55, 1.30, zs * 0.85), (s * 0.55, 1.30, zs * 0.40),
                          (s * 0.53, 1.36, zs * 0.28)])
        nq = norm((s * 1.0, 1.0, 0.0))
        for z in (-1.20, 1.14):
            alca(P, (s * 0.50, 2.37, z - 0.08), (s * 0.50, 2.37, z + 0.08), nq, alto=0.045)
    # a caixa de ventilação no flanco esquerdo, atrás, por cima do cinto (acima do tambor de trás e longe do tambor
    # das minas): a grade laranja na face de fora e o ventilador em cima
    cv = caixa((-0.66, 2.18, -1.12), (0.16, 0.24, 0.40), cor=COR["casco"])
    P.append(cv)
    grade(P, cv, (-0.742, 2.18, -1.12), (-1, 0, 0), UP, 0.34, 0.17)
    P.append(cilindro((-0.66, 2.30, -1.12), (-0.66, 2.32, -1.12), 0.12, n=20, cor=COR["grafite"]))
    for k in range(5):
        a = 2 * math.pi * k / 5
        P.append(viga((-0.66, 2.325, -1.12), (-0.66 + 0.10 * math.cos(a), 2.325, -1.12 + 0.10 * math.sin(a)), UP,
                      0.004, 0.02, cor=COR["escuro"]))
    alca(P, (-0.70, 2.30, -1.28), (-0.70, 2.30, -0.96), (-1, 0, 0), alto=0.035)
    # a caixa de serviço reforçada, atrás à direita, embaixo (o lugar da grade de lá)
    nb = (0, 0, -1)
    z0 = zb(1.48)
    serv = caixa((0.24, 1.48, z0 - 0.09), (0.40, 0.30, 0.16), cor=COR["grafite"])
    P.append(serv)
    tampa = caixa((0.24, 1.48, z0 - 0.173), (0.32, 0.22, 0.012), cor=COR["casco"])
    cola(P, tampa, serv, nb, False)
    for x in (0.10, 0.38):
        cola(P, caixa((x, 1.48, z0 - 0.18), (0.03, 0.08, 0.008), cor=COR["laranja"]), tampa, nb, False)
    alca(P, (0.16, 1.65, z0 - 0.12), (0.32, 1.65, z0 - 0.12), UP, alto=0.04)


# ---------------------------------------------------------------- a folha


CAMINHOS = (
    ("hoje", "Hoje", r.corpo_a,
     "A armadura em níveis: a caixa reta com o cinto de armadura em cima, as casas rebaixadas dos tambores das patas, "
     "a testa com os faróis e o encaixe octogonal da mente no peito."),
    ("a", "A · Como a imagem", corpo_a_imagem,
     "A casca clara de quinas chanfradas sobre a saia grafite. Os tambores da frente e de trás ficam em molduras "
     "redondas, o do meio numa engrenagem laranja, sob o ombro do meio; mangueiras laranja e o conduíte blindado entre "
     "eles. No teto, as placas com cantoneiras; nas quinas, as alças. Atrás, as grades laranja, o bloco das mangueiras "
     "e a caixa de serviço à direita."),
    ("b", "B · Ombros blindados", corpo_b,
     "A mesma linguagem, com o meio bem mais largo: ombros altos de duas camadas (o miolo grafite e a armadura clara) "
     "engolem o tambor do meio, e a pata sai pela face de fora, com a engrenagem e dois pistões à mostra. A casca tem "
     "as quinas cortadas em 45° na planta."),
    ("c", "C · O de hoje vestido", corpo_c_vestido,
     "A caixa de hoje com os detalhes da imagem: as molduras redondas e a engrenagem nos encaixes das patas, as "
     "mangueiras e o conduíte blindado embaixo, as alças. E a assimetria da descrição: a caixa de ventilação no "
     "flanco esquerdo, atrás, e a caixa de serviço atrás à direita."),
)

RESUMO = (  # (vista, escala, só o corpo?, rótulo)
    ("tres_quartos", 66.0, False, "com as patas e a torre"),
    ("tres_quartos", 100.0, True, "o corpo, três quartos"),
    ("direita", 84.0, True, "direita (a frente à direita)"),
)
DETALHE = (  # duas linhas, como a imagem dele
    (("tres_quartos", 150.0, "três quartos"), ("frente", 140.0, "frente"), ("topo", 112.0, "topo (a frente para cima)")),
    (("costas", 140.0, "costas"), ("direita", 112.0, "direita"), ("esquerda", 112.0, "esquerda")),
)
CSS = ('body{margin:0;background:#1b1e23;color:#e8e4da;font-family:-apple-system,Helvetica,Arial,sans-serif}'
       'h1{font-size:34px;margin:28px 32px 4px}.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:1700px;'
       'line-height:1.45}.linha{display:flex;align-items:flex-end;gap:22px;margin:10px 32px 22px;padding:16px;'
       'background:#22262d;border-radius:10px}.txt{width:330px;flex:none;align-self:flex-start}.txt h2{font-size:24px;'
       'margin:2px 0 10px;color:#f0a060}.txt p{font-size:15.5px;line-height:1.45;color:#c9ccd2;margin:0}'
       '.q{display:flex;flex-direction:column;align-items:center}.q span{font-size:14px;color:#8f949c;margin-top:6px}')


def _svg(pecas, vista, esc, nome):
    svg, (L, A) = ps.desenhar(pecas, vista, esc, margem=0.10, chao=False, tags=False,
                              ordem="centro" if vista.startswith("tres") else "max")
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(svg)
    return '<div class="q"><img src="%s" width="%d" height="%d"><span>%%s</span></div>' % (nome, L, A)


def _png(html, nome, largura, altura):
    caminho = os.path.join(SAIDA, nome + ".html")
    with open(caminho, "w") as f:
        f.write('<html><head><meta charset="utf-8"><style>%s body{width:%dpx}</style></head><body>%s</body></html>' % (
            CSS, largura, "".join(html)))
    png = os.path.join(SAIDA, nome + ".png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=%d,%d" % (largura, altura),
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def main():
    ps.VISTAS["tres_quartos"] = tres_quartos
    os.makedirs(SAIDA, exist_ok=True)
    padrao = r.CORPO
    resumo = ['<h1>O corpo novo: três caminhos</h1><div class="sub">Da descrição e da imagem dele. As patas se prendem '
              'nos três tambores de cada lado, que viram os encaixes redondos e a engrenagem da imagem. O anel dentado '
              'da torre fica de fora: ela está na bola (sem anéis). No teto, só chapas baixas (a torre inclina 20° por '
              'cima). Sem o desgaste (é material, vem no acabamento). A sonda como começa; desenhos do mesmo modelo do '
              'jogo. Cada caminho tem a sua folha com as seis vistas.</div>']
    for chave, titulo, fn, texto in CAMINHOS:
        r.CORPO = fn
        ps.NOS.clear()
        ps.MARCAS.clear()
        pecas = r.sonda(r.COMECO)
        ps.TAGS_EM.clear()
        so_corpo = [p for p in pecas if not da_perna(p.no) and not da_torre(p.no)]
        resumo.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p></div>' % (titulo, texto))
        for k, (vista, esc, so, rotulo) in enumerate(RESUMO):
            resumo.append(_svg(so_corpo if so else pecas, vista, esc, "%s_r%d.svg" % (chave, k)) % rotulo)
        resumo.append("</div>")
        if chave == "hoje":
            continue
        det = ['<h1>%s</h1><div class="sub">%s</div>' % (titulo, texto)]
        for i, linha in enumerate(DETALHE):
            det.append('<div class="linha">')
            for k, (vista, esc, rotulo) in enumerate(linha):
                det.append(_svg(so_corpo, vista, esc, "%s_d%d%d.svg" % (chave, i, k)) % rotulo)
            det.append("</div>")
        _png(det, "folha_corpo2_" + chave, 1500, 985)
    r.CORPO = padrao
    _png(resumo, "folha_corpo2", 1640, 1860)


if __name__ == "__main__":
    main()
