"""A junta de bola da torre em 2D (ele, 2026-12-09, relatório §201): a torre sobe 20 cm e se apoia numa bola, então
inclina inteira um pouco para cima, para baixo e para os lados; o canhão, que não tem berço, aponta junto com ela.
Três jeitos de fazer a junta:

  A. Bola à mostra: a esfera de metal num colar aparafusado no teto, com a faixa laranja.
  B. Saia sanfonada: a bola escondida por um fole de borracha preso entre dois anéis; a sanfona amassa de um lado.
  C. Bola com pistões: uma bola menor no meio e quatro pistões entre o teto e a torre, como os das patas.

Os desenhos saem do mesmo modelo do jogo (`tools/recon02.py`, com `PESCOCO` desligado e `TORRE_EXTRA`): a torre é
girada em volta do meio da bola e a junta é desenhada depois, já na pose.

Ele não quis nenhum dos três: desenhou a bola sozinha entre a torre e o corpo, sem anéis, e só para cima e para baixo
(sem inclinar de lado). Essa virou o modelo do jogo (`recon02.BOLA`); `--bola` desenha a folha dela, de hoje e dela
nivelada, no máximo para cima e no máximo para baixo (`Andador.TORRE_BAIXO`/`TORRE_CIMA`).

Rodar: python3 tools/recon02_junta.py [--bola]  ->  tools/capturas/junta/folha_junta.png (folha_bola.png)
"""
import math
import os
import subprocess
import sys

import proposta_sonda as ps
import recon02 as r
from proposta_sonda import Peca, anel, cilindro, esfera, loft, menos, soma, vez
from recon02 import COR, Y_TETO, TORRE_Z
from recon02_corpo import da_perna, tres_quartos

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "junta")
SOBE = 0.20  # m a mais da torre
KIT = {"canhao"}  # o canhão é quem passa a seguir a torre
INCLINA = 12.0  # graus nas poses
Y_FUNDO = 2.28 + r.TORRE_SOBE + SOBE  # o fundo da torre, depois de subir


# ---------------------------------------------------------------- girar a torre

def _gira(v, eixo, a):
    """Gira o vetor `v` de `a` rad em volta do eixo x ("x") ou z ("z")."""
    c, s = math.cos(a), math.sin(a)
    if eixo == "x":
        return (v[0], v[1] * c - v[2] * s, v[1] * s + v[2] * c)
    return (v[0] * c - v[1] * s, v[0] * s + v[1] * c, v[2])


def _gira_ponto(p, pivo, eixo, a):
    return soma(pivo, _gira(menos(p, pivo), eixo, a))


def da_torre(no):
    while no is not None:
        if no == "Torre":
            return True
        no = ps.NOS.get(no, {}).get("pai")
    return False


def inclinar(pecas, pivo, eixo, a):
    """Gira as peças da torre (da junta Torre para dentro) em volta de `pivo`."""
    for p in pecas:
        if not da_torre(p.no):
            continue
        p.faces = [[_gira_ponto(q, pivo, eixo, a) for q in f] for f in p.faces]
        p.pts = [_gira_ponto(q, pivo, eixo, a) for q in p.pts]
        p.centro = _gira_ponto(p.centro, pivo, eixo, a)
        p.normais = [_gira(n, eixo, a) for n in p.normais]
        if p.ancora is not None:
            p.ancora = _gira_ponto(p.ancora, pivo, eixo, a)
        if getattr(p, "fora", None) is not None:
            p.fora = _gira(p.fora, eixo, a)


# ---------------------------------------------------------------- as três juntas

def _cima(eixo, a):
    return _gira((0.0, 1.0, 0.0), eixo, a)


def _na_torre(p, pivo, eixo, a):
    """Um ponto preso à torre (desenhado com ela nivelada), já na pose."""
    return _gira_ponto(p, pivo, eixo, a)


def _flange(P, pivo, eixo, a, r_, cor="grafite", alto=0.04):
    """O disco preso embaixo da torre."""
    tz = TORRE_Z
    p0 = _na_torre((0.0, Y_FUNDO - alto, tz), pivo, eixo, a)
    p1 = _na_torre((0.0, Y_FUNDO + 0.005, tz), pivo, eixo, a)
    P.append(cilindro(p0, p1, r_, n=32, cor=COR[cor]))


def _parafusos(P, y, raio, k, r_=0.018):
    tz = TORRE_Z
    for i in range(k):
        t = 2 * math.pi * (i + 0.5) / k
        c = (raio * math.cos(t), y, tz + raio * math.sin(t))
        P.append(cilindro(c, soma(c, (0, 0.012, 0)), r_, n=8, cor=COR["prata"]))


def junta_a(P, eixo, a):
    """A. Bola à mostra: o colar no teto segura a bola de metal; um pescoço curto prende a bola à torre."""
    pivo = (0.0, Y_TETO + 0.19, TORRE_Z)
    tz = TORRE_Z
    # o colar: um tronco de cone grafite com a faixa laranja e os parafusos em cima
    P.append(cilindro((0, Y_TETO - 0.01, tz), (0, Y_TETO + 0.07, tz), 0.46, 0.42, n=32, cor=COR["grafite"]))
    P.append(cilindro((0, Y_TETO + 0.07, tz), (0, Y_TETO + 0.09, tz), 0.425, n=32, cor=COR["laranja"]))
    P.append(cilindro((0, Y_TETO + 0.09, tz), (0, Y_TETO + 0.15, tz), 0.42, 0.34, n=32, cor=COR["grafite"]))
    _parafusos(P, Y_TETO + 0.115, 0.39, 10)
    # a bola e o pescoço dela, que vai com a torre
    P.append(esfera(pivo, 0.23, n=28, m=14, cor=COR["prata"]))
    p0 = _na_torre(soma(pivo, (0, 0.15, 0)), pivo, eixo, a)
    p1 = _na_torre((0.0, Y_FUNDO - 0.03, tz), pivo, eixo, a)
    P.append(cilindro(p0, p1, 0.16, n=24, cor=COR["escuro"]))
    _flange(P, pivo, eixo, a, 0.34)
    return pivo


def junta_b(P, eixo, a):
    """B. Saia sanfonada: o fole de borracha entre o anel do teto e o da torre esconde a bola."""
    pivo = (0.0, Y_TETO + 0.19, TORRE_Z)
    tz = TORRE_Z
    base = (0.0, Y_TETO + 0.05, tz)
    P.append(cilindro((0, Y_TETO - 0.01, tz), base, 0.56, n=36, cor=COR["grafite"]))
    _parafusos(P, Y_TETO + 0.05, 0.52, 12)
    topo_c = _na_torre((0.0, Y_FUNDO - 0.05, tz), pivo, eixo, a)
    cima = _cima(eixo, a)
    dobras = 7
    for i in range(dobras):
        t0, t1 = i / dobras, (i + 1) / dobras
        c0 = soma(vez(base, 1 - t0), vez(topo_c, t0))
        c1 = soma(vez(base, 1 - t1), vez(topo_c, t1))
        e0 = soma(vez((0.0, 1.0, 0.0), 1 - t0), vez(cima, t0))
        e1 = soma(vez((0.0, 1.0, 0.0), 1 - t1), vez(cima, t1))
        r0 = 0.50 if i % 2 == 0 else 0.42
        r1 = 0.42 if i % 2 == 0 else 0.50
        P.append(Peca(loft([anel(c0, e0, r0, 32), anel(c1, e1, r1, 32)]), COR["escuro"]))
    # o anel de cima, laranja, preso à torre
    p0 = _na_torre((0.0, Y_FUNDO - 0.06, tz), pivo, eixo, a)
    p1 = _na_torre((0.0, Y_FUNDO + 0.005, tz), pivo, eixo, a)
    P.append(cilindro(p0, p1, 0.53, n=36, cor=COR["laranja"]))
    return pivo


def _pistao(P, a0, a1):
    """Um pistão de `a0` (no teto) a `a1` (na torre): o corpo grafite até um pouco mais da metade, a haste prata, o
    colar laranja e os olhais."""
    d = menos(a1, a0)
    m = soma(a0, vez(d, 0.56))
    P.append(esfera(a0, 0.045, n=12, m=6, cor=COR["grafite"]))
    P.append(cilindro(a0, m, 0.05, n=14, cor=COR["grafite"]))
    P.append(cilindro(soma(m, vez(d, -0.03)), m, 0.058, n=14, cor=COR["laranja"]))
    P.append(cilindro(m, a1, 0.024, n=10, cor=COR["prata"]))
    P.append(esfera(a1, 0.04, n=12, m=6, cor=COR["grafite"]))


def junta_c(P, eixo, a):
    """C. Bola com pistões: a bola menor num pedestal, e quatro pistões nas diagonais entre o teto e a torre."""
    pivo = (0.0, Y_TETO + 0.17, TORRE_Z)
    tz = TORRE_Z
    P.append(cilindro((0, Y_TETO - 0.01, tz), (0, Y_TETO + 0.06, tz), 0.24, 0.20, n=28, cor=COR["grafite"]))
    P.append(esfera(pivo, 0.15, n=24, m=12, cor=COR["prata"]))
    p0 = _na_torre(soma(pivo, (0, 0.10, 0)), pivo, eixo, a)
    p1 = _na_torre((0.0, Y_FUNDO - 0.03, tz), pivo, eixo, a)
    P.append(cilindro(p0, p1, 0.11, n=20, cor=COR["escuro"]))
    _flange(P, pivo, eixo, a, 0.52)
    for sx in (-1, 1):
        for sz in (-1, 1):
            b = (sx * 0.34, Y_TETO + 0.03, tz + sz * 0.40)
            P.append(cilindro((b[0], Y_TETO - 0.005, b[2]), (b[0], Y_TETO + 0.025, b[2]), 0.07, n=12, cor=COR["grafite"]))
            t = _na_torre((sx * 0.36, Y_FUNDO - 0.06, tz + sz * 0.42), pivo, eixo, a)
            _pistao(P, b, t)
    return pivo


# o pivô de cada uma (o meio da bola), para girar a torre antes de desenhar a junta
PIVOS = {"a": Y_TETO + 0.19, "b": Y_TETO + 0.19, "c": Y_TETO + 0.17}
JUNTAS = {"a": junta_a, "b": junta_b, "c": junta_c}

CAMINHOS = (
    ("hoje", "Hoje", "O pescoço curto e escuro: a torre só gira em volta dele. O canhão fica fixo na torre; quem sobe e "
                     "desce são os berços das metralhadoras."),
    ("a", "A · Bola à mostra", "A esfera de metal num colar aparafusado no teto, com a faixa laranja, e um pescoço "
                               "curto da bola até a torre. Mostra a mecânica e é a mais fácil de ler; a bola fica à "
                               "mostra para a poeira e o gelo."),
    ("b", "B · Saia sanfonada", "A bola fica escondida por um fole de borracha escura entre o anel do teto e o anel "
                                "laranja da torre. Faz sentido num planeta hostil (protege da areia e do gelo); a "
                                "sanfona amassa de um lado e estica do outro quando a torre inclina."),
    ("c", "C · Bola com pistões", "Uma bola menor no meio e quatro pistões nas diagonais, iguais aos das patas, entre "
                                  "o teto e a torre. Os pistões esticam e encolhem quando ela inclina e mostram quem a "
                                  "move; é a mais cheia de peças."),
)

POSES = (  # (vista, eixo, graus, só o corpo?, escala, rótulo)
    ("tres_quartos", "x", 0.0, False, 74.0, "três quartos, nivelada"),
    ("direita", "x", 0.0, True, 88.0, "de lado, nivelada"),
    ("direita", "x", -INCLINA, True, 88.0, "o canhão para cima, %d°" % INCLINA),
    ("direita", "x", INCLINA, True, 88.0, "o canhão para baixo, %d°" % INCLINA),
    ("frente", "z", INCLINA, True, 88.0, "de frente, %d° de lado" % INCLINA),
)


PADRAO = (r.PESCOCO, r.BOLA, r.TORRE_EXTRA)
LIMITE = 20.0  # o quanto a torre dele inclina no jogo (`Andador.TORRE_BAIXO`/`TORRE_CIMA`)


def montar(chave, eixo, graus):
    ps.NOS.clear()
    ps.MARCAS.clear()
    if chave == "hoje":
        r.PESCOCO, r.BOLA, r.TORRE_EXTRA = True, False, 0.0
        pecas = r.sonda(KIT)
    elif chave == "bola":  # a dele: o modelo do jogo
        r.PESCOCO, r.BOLA, r.TORRE_EXTRA = PADRAO
        pecas = r.sonda(KIT)
        inclinar(pecas, ps.NOS["Torre"]["pivo"], eixo, math.radians(graus))
    else:
        r.PESCOCO, r.BOLA, r.TORRE_EXTRA = False, False, SOBE
        pecas = r.sonda(KIT)
        a = math.radians(graus)
        pivo = (0.0, PIVOS[chave], TORRE_Z)
        inclinar(pecas, pivo, eixo, a)
        ps.no("Casco")
        extra = []
        JUNTAS[chave](extra, eixo, a)
        pecas += extra
    ps.TAGS_EM.clear()
    r.PESCOCO, r.BOLA, r.TORRE_EXTRA = PADRAO
    return pecas


def girar_torre(pecas, graus):
    """Gira a torre em volta do eixo dela (de pé), para a vista de três quartos com ela de lado."""
    a = math.radians(graus)
    pv = ps.NOS["Torre"]["pivo"]

    def g(v):
        return (v[0] * math.cos(a) + v[2] * math.sin(a), v[1], -v[0] * math.sin(a) + v[2] * math.cos(a))

    def gp(p):
        return soma(pv, g(menos(p, pv)))
    for p in pecas:
        if not da_torre(p.no):
            continue
        p.faces = [[gp(q) for q in f] for f in p.faces]
        p.pts = [gp(q) for q in p.pts]
        p.centro = gp(p.centro)
        p.normais = [g(n) for n in p.normais]
        if p.ancora is not None:
            p.ancora = gp(p.ancora)
        if getattr(p, "fora", None) is not None:
            p.fora = g(p.fora)


def folha(nome, titulo_folha, sub, linhas, largura, altura):
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:%dpx}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:2200px;line-height:1.45}'
            '.linha{display:flex;align-items:flex-end;gap:14px;margin:10px 32px 22px;padding:16px;background:#22262d;'
            'border-radius:10px}.txt{width:300px;flex:none;align-self:flex-start}.txt h2{font-size:24px;'
            'margin:2px 0 10px;color:#f0a060}.txt p{font-size:16px;line-height:1.45;color:#c9ccd2;margin:0}'
            '.q{display:flex;flex-direction:column;align-items:center}.q span{font-size:13px;color:#8f949c;'
            'margin-top:4px}</style></head><body><h1>%s</h1><div class="sub">%s</div>' % (largura, titulo_folha, sub)]
    for titulo, texto, imgs in linhas:
        html.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p></div>' % (titulo, texto))
        for arq, L, A, rotulo in imgs:
            html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                arq, L, A, rotulo))
        html.append("</div>")
    html.append("</body></html>")
    caminho = os.path.join(SAIDA, nome + ".html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, nome + ".png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=%d,%d" % (largura, altura),
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


def desenho(pecas, vista, esc, so_corpo, arq):
    if so_corpo:
        pecas = [p for p in pecas if not da_perna(p.no)]
    svg, (L, A) = ps.desenhar(pecas, vista, esc, margem=0.12, chao=False, tags=False,
                              ordem="centro" if vista.startswith("tres") else "max")
    with open(os.path.join(SAIDA, arq), "w") as f:
        f.write(svg)
    return L, A


def main_bola():
    """A folha da bola dele: hoje e a dele, nivelada e nos dois limites; e de três quartos com a torre de lado."""
    ps.VISTAS["tres_quartos"] = tres_quartos
    os.makedirs(SAIDA, exist_ok=True)
    linhas = []
    for chave, titulo, texto, poses in (
            ("hoje", "Hoje", "O pescoço curto e escuro: a torre só gira em volta dele, e o canhão sobe e desce sozinho "
                             "na frente da torre, sem berço.",
             (("tres_quartos", "x", 0.0, 0.0, False, 74.0, "três quartos"),
              ("direita", "x", 0.0, 0.0, True, 88.0, "de lado"),
              ("frente", "x", 0.0, 0.0, True, 88.0, "de frente"))),
            ("bola", "A bola dele", "A torre sobe 20 cm e se apoia numa bola grafite de 80 cm, sem anéis. Ela gira os "
                                    "360° de antes e inclina inteira para cima e para baixo, até %d°, em volta do meio "
                                    "da bola; o canhão vai junto com ela. As metralhadoras somam o berço por cima." % LIMITE,
             (("tres_quartos", "x", 0.0, 0.0, False, 74.0, "três quartos"),
              ("direita", "x", 0.0, 0.0, True, 88.0, "de lado, nivelada"),
              ("direita", "x", -LIMITE, 0.0, True, 88.0, "para cima, %d°" % LIMITE),
              ("direita", "x", LIMITE, 0.0, True, 88.0, "para baixo, %d°" % LIMITE),
              ("frente", "x", 0.0, 0.0, True, 88.0, "de frente"),
              ("tres_quartos", "x", -LIMITE, 70.0, True, 88.0, "a torre de lado, para cima")))):
        imgs = []
        for vista, eixo, graus, gira, so_corpo, esc, rotulo in poses:
            pecas = montar(chave, eixo, graus)
            if gira:
                girar_torre(pecas, gira)
            arq = "%s_%d.svg" % (chave, len(imgs))
            L, A = desenho(pecas, vista, esc, so_corpo, arq)
            imgs.append((arq, L, A, rotulo))
        linhas.append((titulo, texto, imgs))
    folha("folha_bola", "A torre na bola dele", "Do rascunho dele: só a bola entre a torre e o corpo, sem anéis em "
          "cima ou embaixo. Sem inclinar de lado: o giro de 360° de hoje e a inclinação para cima e para baixo. "
          "A sonda com o canhão instalado; desenhos do mesmo modelo do jogo.", linhas, 2640, 1060)


def main():
    ps.VISTAS["tres_quartos"] = tres_quartos
    os.makedirs(SAIDA, exist_ok=True)
    blocos = []
    for chave, titulo, texto in CAMINHOS:
        imgs = []
        for vista, eixo, graus, so_corpo, esc, rotulo in POSES:
            if chave == "hoje" and graus != 0.0:
                continue
            pecas = montar(chave, eixo, graus)
            if so_corpo:
                pecas = [p for p in pecas if not da_perna(p.no)]
            svg, (L, A) = ps.desenhar(pecas, vista, esc, margem=0.12, chao=False, tags=False,
                                      ordem="centro" if vista.startswith("tres") else "max")
            nome = "%s_%d.svg" % (chave, len(imgs))
            with open(os.path.join(SAIDA, nome), "w") as f:
                f.write(svg)
            imgs.append((nome, L, A, rotulo))
        blocos.append((titulo, texto, imgs))
    html = ['<html><head><meta charset="utf-8"><style>body{margin:0;background:#1b1e23;color:#e8e4da;'
            'font-family:-apple-system,Helvetica,Arial,sans-serif;width:2640px}h1{font-size:34px;margin:28px 32px 4px}'
            '.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;max-width:2200px;line-height:1.45}'
            '.linha{display:flex;align-items:flex-end;gap:14px;margin:10px 32px 22px;padding:16px;background:#22262d;'
            'border-radius:10px}.txt{width:300px;flex:none;align-self:flex-start}.txt h2{font-size:24px;'
            'margin:2px 0 10px;color:#f0a060}.txt p{font-size:16px;line-height:1.45;color:#c9ccd2;margin:0}'
            '.q{display:flex;flex-direction:column;align-items:center}.q span{font-size:13px;color:#8f949c;'
            'margin-top:4px}</style></head><body>'
            '<h1>A torre numa bola: três caminhos</h1><div class="sub">A torre sobe 20 cm e se apoia numa bola: '
            'inclina inteira até uns 15° para cima, para baixo e para os lados. O canhão, que não tem berço, aponta '
            'junto com ela; as metralhadoras somam o berço por cima. Nas encostas, ela pode se nivelar sozinha até esse '
            'limite. Nas poses, %d°. A sonda com o canhão instalado; desenhos do mesmo modelo do jogo.</div>' % INCLINA]
    for titulo, texto, imgs in blocos:
        html.append('<div class="linha"><div class="txt"><h2>%s</h2><p>%s</p></div>' % (titulo, texto))
        for nome, L, A, rotulo in imgs:
            html.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (
                nome, L, A, rotulo))
        html.append("</div>")
    html.append("</body></html>")
    caminho = os.path.join(SAIDA, "folha_junta.html")
    with open(caminho, "w") as f:
        f.write("".join(html))
    png = os.path.join(SAIDA, "folha_junta.png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2640,1980",
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


if __name__ == "__main__":
    main_bola() if "--bola" in sys.argv else main()
