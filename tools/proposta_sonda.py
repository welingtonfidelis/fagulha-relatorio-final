#!/usr/bin/env python3
"""A fase visual (docs/VISUAL-SONDA.md): a proposta nova da sonda e do drone, em 2D, nas cinco vistas retas.

Ele pediu (2026-12-08) uma proposta só em 2D, de frente, costas, topo e dos dois lados, com o contexto: uma sonda
mandada a outro planeta para avaliar uma colônia humana; o planeta é hostil, por isso as armas; o drone encaixado é o
cérebro da operação e sai para escanear e estudar os lugares enquanto a sonda o protege.

Para as cinco vistas baterem entre si, o desenho sai de um modelo só: peças convexas em 3D (caixas, cilindros, esferas,
lofts) projetadas sem perspectiva em cada vista, com sombreado chapado pela luz de quem desenha (do alto à esquerda) e
contorno escuro. Não é o 3D do jogo: é a prancha do desenhista, com as medidas certas.

Saída: tools/capturas/proposta/*.svg (+ previa.png). Rodar: python3 tools/proposta_sonda.py
Metros; x para a direita da sonda, y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import subprocess

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "capturas", "proposta")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

COR = {
    "casco": "#e6e0d1",     # branco quente de instrumento
    "grafite": "#41454d",
    "escuro": "#25282d",
    "furo": "#121417",
    "ambar": "#eba32c",     # o sinal: juntas, faixas, perigo
    "prata": "#a9afb7",
    "mente": "#62e4ff",     # a luz da mente (o drone e o encaixe)
    "farol": "#fff1c9",
    "chama": "#ff8a3a",
}

# ---------------------------------------------------------------- vetores


def soma(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def menos(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vez(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def ponto(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cruz(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    n = math.sqrt(ponto(a, a))
    return (a[0] / n, a[1] / n, a[2] / n) if n > 1e-12 else (0.0, 0.0, 0.0)


# ---------------------------------------------------------------- o 3D do jogo (tools/recon02_glb.py)

# Exportando para o jogo: o desenho segue o mesmo, mas os truques de prancha (o brilho e a sombra pintados dos painéis
# e dos sulcos) saem, que no 3D a luz é de verdade.
EXPORTANDO = False
# As juntas do modelo do jogo: nome -> {"pai", "pivo" (o ponto da junta, nas coordenadas do desenho), "mira" (só os
# pistões: o -Z local aponta para lá), "cima"}. Cada peça nova fica na junta atual (`no`).
NOS = {}
_NO = [None]


def no(nome, pai=None, pivo=(0.0, 0.0, 0.0), mira=None, cima=None):
    """Daqui em diante as peças novas ficam na junta `nome` (registrada na primeira vez). Devolve a anterior, para
    `volta`."""
    if nome is not None and nome not in NOS:
        NOS[nome] = {"pai": pai, "pivo": pivo, "mira": mira, "cima": cima}
    ant = _NO[0]
    _NO[0] = nome
    return ant


def volta(nome):
    _NO[0] = nome


MARCAS = {}  # os pontos vazios do modelo (a boca do canhão, os tubos): nome -> {"pai", "em", "eixo_y"}


def marca(nome, pai, em, eixo_y=None):
    MARCAS[nome] = {"pai": pai, "em": em, "eixo_y": eixo_y}


# ---------------------------------------------------------------- as peças


class Peca:
    def __init__(self, faces, cor, emite=False, tag=None, ancora=None, grupo=None, vies=0.0, contorno=True):
        self.faces = faces
        self.cor = cor
        self.emite = emite
        self.tag = tag
        self.ancora = ancora
        self.grupo = grupo
        self.vies = vies
        self.contorno = contorno
        self.no = _NO[0]
        self.mat = None  # um material que o jogo troca (a faixa da mente, o olho); None: pela cor
        pts = [p for f in faces for p in f]
        self.centro = vez((sum(p[0] for p in pts), sum(p[1] for p in pts), sum(p[2] for p in pts)), 1.0 / len(pts))
        self.pts = pts
        # a normal de cada face (Newell), virada para fora do centro (as peças são convexas)
        self.normais = []
        for f in faces:
            n = [0.0, 0.0, 0.0]
            for i, a in enumerate(f):
                b = f[(i + 1) % len(f)]
                n[0] += (a[1] - b[1]) * (a[2] + b[2])
                n[1] += (a[2] - b[2]) * (a[0] + b[0])
                n[2] += (a[0] - b[0]) * (a[1] + b[1])
            n = norm(tuple(n))
            fc = vez(tuple(map(sum, zip(*f))), 1.0 / len(f))
            if ponto(n, menos(fc, self.centro)) < 0:
                n = vez(n, -1.0)
            self.normais.append(n)


def loft(aneis, tampas=True):
    n = len(aneis[0])
    faces = []
    for i in range(len(aneis) - 1):
        a, b = aneis[i], aneis[i + 1]
        for j in range(n):
            faces.append([a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]])
    if tampas:
        faces.append(list(aneis[0]))
        faces.append(list(aneis[-1]))
    return faces


def base_de(eixo):
    e = norm(eixo)
    u = norm(cruz(e, (0, 1, 0))) if abs(e[1]) < 0.9 else norm(cruz(e, (1, 0, 0)))
    return e, u, cruz(e, u)


def anel(c, eixo, r, n, fase=0.0):
    _, u, v = base_de(eixo)
    return [soma(c, soma(vez(u, r * math.cos(fase + 2 * math.pi * k / n)), vez(v, r * math.sin(fase + 2 * math.pi * k / n))))
            for k in range(n)]


def cilindro(p0, p1, r0, r1=None, n=18, fase=0.0, **kw):
    eixo = menos(p1, p0)
    return Peca(loft([anel(p0, eixo, r0, n, fase), anel(p1, eixo, r0 if r1 is None else r1, n, fase)]), **kw)


def caixa(c, s, **kw):
    x0, x1 = c[0] - s[0] / 2, c[0] + s[0] / 2
    y0, y1 = c[1] - s[1] / 2, c[1] + s[1] / 2
    z0, z1 = c[2] - s[2] / 2, c[2] + s[2] / 2
    a = [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]
    b = [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)]
    return Peca(loft([a, b]), **kw)


def esfera(c, r, lat0=-90.0, lat1=90.0, n=20, m=10, **kw):
    aneis = []
    for i in range(m + 1):
        lat = math.radians(lat0 + (lat1 - lat0) * i / m)
        rr = max(r * math.cos(lat), r * 0.02)
        y = c[1] + r * math.sin(lat)
        aneis.append([(c[0] + rr * math.cos(2 * math.pi * k / n), y, c[2] + rr * math.sin(2 * math.pi * k / n)) for k in range(n)])
    return Peca(loft(aneis), **kw)


def setor(c, r0, r1, a0, a1, y0, y1, **kw):
    """Um gomo de anel deitado (convexo): de r0 a r1, dos ângulos a0 a a1 (graus, no plano xz), de y0 a y1."""
    def p(r, a, y):
        return (c[0] + r * math.cos(math.radians(a)), c[1] + y, c[2] + r * math.sin(math.radians(a)))
    baixo = [p(r0, a0, y0), p(r1, a0, y0), p(r1, a1, y0), p(r0, a1, y0)]
    cima = [p(r0, a0, y1), p(r1, a0, y1), p(r1, a1, y1), p(r0, a1, y1)]
    return Peca(loft([baixo, cima]), **kw)


def anel_deitado(c, r0, r1, y0, y1, gomos=24, **kw):
    return [setor(c, r0, r1, 360.0 * k / gomos, 360.0 * (k + 1) / gomos, y0, y1, **kw) for k in range(gomos)]


def prisma_y(c, r, n, y0, y1, fase=0.0, **kw):
    return cilindro((c[0], y0, c[2]), (c[0], y1, c[2]), r, n=n, fase=fase, **kw)


# ---------------------------------------------------------------- a sonda


def secao(z, w, yb, yt, ch):
    """A seção do casco em z: um octógono de fundo largo e quinas de cima chanfradas."""
    pts = [(-w, yb + 0.15), (-w + 0.15, yb), (w - 0.15, yb), (w, yb + 0.15), (w, yt - ch), (w - ch * 1.2, yt),
           (-w + ch * 1.2, yt), (-w, yt - ch)]
    return [(x, y, z) for x, y in pts]


def pata(lado, zq, ang, tag=None):
    """Uma pata: o quadril no flanco, a coxa branca sobe até o joelho (abaixo da coroa), a canela grafite desce até um
    pé largo de pouso (não uma ponta de inseto)."""
    pecas = []
    H = (lado * 0.86, 1.45, zq)
    d = norm((lado * math.cos(math.radians(ang)), 0.0, math.sin(math.radians(ang))))
    K = soma(soma(H, vez(d, 0.70)), (0, 0.60, 0))
    F = soma(H, vez(d, 1.50))
    F = (F[0], 0.0, F[2])
    A = (F[0], 0.22, F[2])
    pecas.append(cilindro(soma(H, vez(d, -0.05)), soma(H, vez(d, 0.16)), 0.17, n=16, cor=COR["grafite"], tag=tag,
                          ancora=soma(vez(K, 0.15), vez(A, 0.85))))
    pecas.append(cilindro(soma(H, vez(d, 0.16)), soma(H, vez(d, 0.20)), 0.10, n=14, cor=COR["ambar"]))
    pecas.append(cilindro(soma(soma(H, vez(d, 0.12)), (0, 0.04, 0)), K, 0.145, 0.105, n=6, fase=math.pi / 6, cor=COR["casco"]))
    p0 = soma(soma(H, vez(d, 0.24)), (0, -0.13, 0))
    p1 = soma(soma(K, vez(menos(H, K), 0.24)), (0, -0.10, 0))
    pecas.append(cilindro(p0, p1, 0.032, n=8, cor=COR["prata"]))
    perp = norm(cruz(d, (0, 1, 0)))
    pecas.append(cilindro(soma(K, vez(perp, -0.12)), soma(K, vez(perp, 0.12)), 0.115, n=16, cor=COR["grafite"], vies=0.7))
    pecas.append(cilindro(soma(K, vez(perp, -0.135)), soma(K, vez(perp, 0.135)), 0.068, n=14, cor=COR["ambar"], vies=0.72))
    pecas.append(cilindro(K, A, 0.10, 0.07, n=6, fase=math.pi / 6, cor=COR["grafite"]))
    pecas.append(cilindro(soma(K, vez(menos(A, K), 0.12)), soma(K, vez(menos(A, K), 0.55)), 0.118, 0.095, n=6, fase=math.pi / 6,
                          cor=COR["casco"], vies=0.6))
    pecas.append(esfera(A, 0.07, n=12, m=6, cor=COR["escuro"]))
    pecas.append(cilindro(A, (F[0], 0.07, F[2]), 0.04, n=10, cor=COR["prata"]))
    pecas.append(cilindro((F[0], 0.0, F[2]), (F[0], 0.085, F[2]), 0.20, 0.16, n=18, cor=COR["grafite"]))
    return pecas


def drone(c, doca=False):
    """A mente: a esfera branca por cima e grafite por baixo, um olho só na frente, alto como uma cabeça (azul bem,
    vermelho ferida), a auréola do pulso em volta da cintura, três turbinas em dutos (que pousam na coroa), o emissor do
    escâner embaixo e a antena atrás."""
    g = "drone"
    P = []
    yh = -0.065  # a cintura: a auréola e as turbinas

    def em(p):
        return soma(c, p)
    P.append(esfera(c, 0.25, 0.0, 90.0, cor=COR["casco"], grupo=g, tag=None if doca else 1, ancora=em((0, 0.22, -0.04))))
    P.append(esfera(c, 0.25, -90.0, 0.0, cor=COR["grafite"], grupo=g))
    # a auréola do pulso: o anel grafite com a luz por dentro
    for k, sg in enumerate(anel_deitado(em((0, yh, 0)), 0.33, 0.39, -0.024, 0.024, 24, cor=COR["grafite"], grupo=g)):
        if k == 6 and not doca:
            sg.tag, sg.ancora = 6, em((0.0, yh, 0.36))
        P.append(sg)
    for sg in anel_deitado(em((0, yh, 0)), 0.295, 0.33, -0.011, 0.011, 24, cor=COR["mente"], emite=True, grupo=g):
        P.append(sg)
    # as turbinas: atrás e nas duas frentes
    for k, ang in enumerate((-90.0, 30.0, 150.0)):
        a = math.radians(ang)
        dc = (0.55 * math.cos(a), yh, 0.55 * math.sin(a))
        P.append(setor(em((0, yh, 0)), 0.22, 0.43, ang - 7, ang + 7, -0.02, 0.02, cor=COR["grafite"], grupo=g))
        P.append(cilindro(em(soma(dc, (0, -0.045, 0))), em(soma(dc, (0, 0.045, 0))), 0.14, n=22, cor=COR["casco"], grupo=g,
                          tag=3 if (not doca and k == 1) else None, ancora=em(soma(dc, (0, 0.05, 0)))))
        P.append(cilindro(em(soma(dc, (0, 0.0, 0))), em(soma(dc, (0, 0.016, 0))), 0.143, n=22, cor=COR["ambar"], grupo=g))
        P.append(cilindro(em(soma(dc, (0, 0.045, 0))), em(soma(dc, (0, 0.05, 0))), 0.115, n=22, cor=COR["furo"], grupo=g))
        P.append(cilindro(em(soma(dc, (0, 0.05, 0))), em(soma(dc, (0, 0.056, 0))), 0.035, n=12, cor=COR["prata"], grupo=g))
        P.append(cilindro(em(soma(dc, (0, -0.05, 0))), em(soma(dc, (0, -0.045, 0))), 0.115, n=22, cor=COR["furo"], grupo=g))
    # o olho, alto na frente
    ye = 0.07
    P.append(cilindro(em((0, ye, 0.185)), em((0, ye, 0.252)), 0.105, n=22, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 2, ancora=em((0, ye, 0.26))))
    P.append(cilindro(em((0, ye, 0.252)), em((0, ye, 0.262)), 0.078, n=22, cor=COR["mente"], emite=True, grupo=g))
    P.append(cilindro(em((0.022, ye + 0.022, 0.262)), em((0.022, ye + 0.022, 0.266)), 0.02, n=12, cor="#ecfcff", emite=True, grupo=g))
    # o emissor do escâner, embaixo
    P.append(cilindro(em((0, -0.21, 0)), em((0, -0.30, 0)), 0.088, n=20, cor=COR["escuro"], grupo=g,
                      tag=None if doca else 4, ancora=em((0, -0.30, 0))))
    P.append(cilindro(em((0, -0.30, 0)), em((0, -0.306, 0)), 0.062, n=20, cor=COR["mente"], emite=True, grupo=g))
    # a antena atrás, com a luz âmbar na ponta
    P.append(caixa(em((0, 0.275, -0.12)), (0.02, 0.10, 0.06), cor=COR["grafite"], grupo=g, tag=None if doca else 5,
                   ancora=em((0, 0.32, -0.13))))
    P.append(esfera(em((0, 0.335, -0.135)), 0.018, n=10, m=5, cor=COR["ambar"], emite=True, grupo=g))
    return P


def sonda(com_drone=True):
    P = []
    # o casco: um módulo de pouso baixo, mais largo no meio, a cara de instrumentos na frente
    aneis = [secao(-1.55, 0.62, 1.15, 1.70, 0.18), secao(-1.25, 0.80, 1.05, 1.85, 0.25), secao(0.90, 0.88, 1.00, 1.88, 0.28),
             secao(1.45, 0.70, 1.05, 1.70, 0.22), secao(1.62, 0.55, 1.15, 1.55, 0.15)]
    P.append(Peca(loft(aneis), COR["casco"]))
    P.append(caixa((0, 0.95, -0.05), (1.2, 0.12, 2.3), cor=COR["grafite"]))  # a chapa da barriga
    # as faixas âmbar nos flancos
    for s in (-1, 1):
        P.append(caixa((s * 0.885, 1.53, 0.0), (0.03, 0.06, 1.3), cor=COR["ambar"]))
    # a insígnia da missão nos flancos: um planeta com a órbita
    for s_ in (-1, 1):
        P.append(cilindro((s_ * 0.86, 1.34, -0.55), (s_ * 0.895, 1.34, -0.55), 0.13, n=22, cor=COR["grafite"]))
        P.append(cilindro((s_ * 0.895, 1.34, -0.55), (s_ * 0.90, 1.34, -0.55), 0.075, n=22, cor=COR["ambar"]))
        P.append(caixa((s_ * 0.901, 1.34, -0.55), (0.006, 0.022, 0.25), cor=COR["casco"]))
    # a cara: o visor com três lentes e os faróis
    P.append(caixa((0, 1.38, 1.632), (0.76, 0.16, 0.05), cor=COR["escuro"], tag=13, ancora=(0.0, 1.38, 1.66)))
    for x, r in ((-0.22, 0.045), (0.0, 0.058), (0.22, 0.045)):
        P.append(cilindro((x, 1.38, 1.655), (x, 1.38, 1.672), r, n=16, cor=COR["mente"], emite=True))
    for s in (-1, 1):
        P.append(cilindro((s * 0.37, 1.22, 1.60), (s * 0.37, 1.22, 1.665), 0.045, n=14, cor=COR["farol"], emite=True))
    # a traseira: a porta escura e a luz âmbar
    P.append(caixa((0, 1.34, -1.562), (0.72, 0.24, 0.03), cor=COR["escuro"]))
    P.append(caixa((0, 1.57, -1.565), (0.6, 0.05, 0.03), cor=COR["ambar"], emite=True))
    # a coroa de guarda: a torre gira em volta da mente
    P.append(cilindro((0, 1.86, 0.15), (0, 2.12, 0.15), 0.84, 0.78, n=32, cor=COR["grafite"], tag=2, ancora=(-0.72, 2.12, 0.55)))
    P.append(cilindro((0, 2.12, 0.15), (0, 2.185, 0.15), 0.655, n=32, cor=COR["mente"], emite=True))
    P.append(cilindro((0, 2.12, 0.15), (0, 2.20, 0.15), 0.62, n=32, cor=COR["escuro"]))
    if com_drone:
        dr = drone((0, 2.31, 0.15), doca=True)
        dr[0].tag, dr[0].ancora = 1, (0.0, 2.50, 0.10)  # (a mente na doca)
        P += dr
    else:
        P.append(cilindro((0, 2.20, 0.15), (0, 2.205, 0.15), 0.56, n=32, cor=COR["mente"], emite=True, tag=1, ancora=(0.0, 2.21, 0.15)))
    # as ombreiras da coroa: uma metralhadora em cada (a da esquerda é a de começo) e os foguetes por fora
    for s in (-1, 1):
        x = s * 0.86
        P.append(caixa((x, 2.125, 0.15), (0.28, 0.34, 0.80), cor=COR["casco"]))
        P.append(caixa((x, 2.297, 0.10), (0.285, 0.008, 0.5), cor=COR["ambar"]))
        P.append(cilindro((x, 2.12, 0.55), (x, 2.12, 1.05), 0.075, n=14, cor=COR["grafite"], tag=3 if s > 0 else None,
                          ancora=(x, 2.12, 0.85)))
        P.append(cilindro((x, 2.12, 1.05), (x, 2.12, 1.55), 0.034, n=12, cor=COR["escuro"]))
        P.append(cilindro((x, 2.12, 1.47), (x, 2.12, 1.58), 0.055, n=12, cor=COR["escuro"]))
        rx = s * 1.13
        P.append(caixa((rx, 2.12, 0.15), (0.22, 0.26, 0.56), cor=COR["grafite"], tag=4 if s > 0 else None, ancora=(rx, 2.25, 0.15)))
        for dx in (-0.05, 0.05):
            for dy in (-0.06, 0.06):
                P.append(cilindro((rx + dx, 2.12 + dy, 0.43), (rx + dx, 2.12 + dy, 0.445), 0.038, n=12, cor=COR["furo"]))
    # o canhão, embaixo da mente, na frente da coroa
    P.append(caixa((0, 1.97, 0.86), (0.42, 0.20, 0.26), cor=COR["grafite"], tag=5, ancora=(0.0, 1.97, 1.6)))
    P.append(cilindro((0, 1.97, 0.99), (0, 1.97, 2.40), 0.068, n=14, cor=COR["escuro"]))
    P.append(cilindro((0, 1.97, 2.26), (0, 1.97, 2.46), 0.10, n=8, fase=math.pi / 8, cor=COR["escuro"]))
    # os morteiros no deque de trás: seis tubos em duas fileiras
    P.append(caixa((0, 1.90, -0.98), (0.72, 0.10, 0.44), cor=COR["grafite"]))
    for x in (-0.24, 0.0, 0.24):
        for z in (-0.86, -1.10):
            P.append(cilindro((x, 1.95, z), (x, 2.34, z), 0.066, n=14, cor=COR["grafite"],
                              tag=6 if (x == 0.24 and z == -0.86) else None, ancora=(0.0, 2.34, -0.98)))
            P.append(cilindro((x, 2.34, z), (x, 2.345, z), 0.048, n=14, cor=COR["furo"]))
    # a antena do relatório à Terra (esquerda) e o mastro do clima (direita), no rabo
    P.append(cilindro((-0.36, 1.76, -1.40), (-0.36, 2.48, -1.40), 0.026, n=10, cor=COR["prata"], tag=11, ancora=(-0.36, 2.55, -1.40)))
    eixo = norm((0.0, 0.8, -0.6))
    cd = (-0.36, 2.53, -1.40)
    P.append(cilindro(cd, soma(cd, vez(eixo, 0.035)), 0.20, 0.21, n=22, cor=COR["casco"]))
    P.append(cilindro(soma(cd, vez(eixo, 0.035)), soma(cd, vez(eixo, 0.15)), 0.012, n=8, cor=COR["prata"]))
    P.append(cilindro((0.36, 1.76, -1.40), (0.36, 2.84, -1.40), 0.018, n=10, cor=COR["prata"], tag=12, ancora=(0.36, 2.80, -1.40)))
    P.append(caixa((0.36, 2.78, -1.40), (0.09, 0.06, 0.09), cor=COR["casco"]))
    P.append(esfera((0.36, 2.875, -1.40), 0.035, n=10, m=5, cor=COR["ambar"], emite=True))
    # as minas: o tambor embaixo do rabo, com as faixas de perigo
    P.append(caixa((0, 1.07, -1.42), (0.5, 0.10, 0.2), cor=COR["grafite"]))
    P.append(cilindro((-0.40, 0.92, -1.42), (0.40, 0.92, -1.42), 0.20, n=18, cor=COR["grafite"], tag=8, ancora=(0.0, 0.92, -1.62)))
    for s in (-1, 1):
        P.append(cilindro((s * 0.22, 0.92, -1.42), (s * 0.30, 0.92, -1.42), 0.205, n=18, cor=COR["ambar"]))
    # o lança-chamas embaixo do queixo
    P.append(caixa((0, 0.98, 1.27), (0.28, 0.16, 0.46), cor=COR["grafite"], tag=7, ancora=(0.0, 0.98, 1.80)))
    P.append(cilindro((0, 0.98, 1.50), (0, 0.98, 1.76), 0.045, n=12, cor=COR["escuro"]))
    P.append(cilindro((0, 0.98, 1.72), (0, 0.98, 1.80), 0.062, n=12, cor=COR["escuro"]))
    P.append(esfera((0.045, 0.94, 1.80), 0.022, n=10, m=5, cor=COR["chama"], emite=True))
    # a aranha de guarda presa na barriga
    P.append(caixa((-0.2, 0.84, 0.0), (0.05, 0.12, 0.14), cor=COR["prata"]))
    P.append(caixa((0.2, 0.84, 0.0), (0.05, 0.12, 0.14), cor=COR["prata"]))
    P.append(prisma_y((0, 0, 0), 0.30, 6, 0.62, 0.80, fase=math.pi / 6, cor=COR["grafite"], tag=9, ancora=(0.0, 0.66, 0.30)))
    P.append(prisma_y((0, 0, 0), 0.305, 6, 0.69, 0.73, fase=math.pi / 6, cor=COR["ambar"]))
    P.append(cilindro((0, 0.66, 0.24), (0, 0.66, 0.50), 0.028, n=10, cor=COR["escuro"]))
    for k in range(6):
        a = math.radians(30 + 60 * k)
        P.append(cilindro((0.26 * math.cos(a), 0.66, 0.26 * math.sin(a)), (0.42 * math.cos(a), 0.50, 0.42 * math.sin(a)), 0.025,
                          n=8, cor=COR["escuro"]))
    # os drones de apoio nos flancos de trás
    for s in (-1, 1):
        c = (s * 1.02, 1.92, -0.50)
        P.append(caixa((s * 0.88, 1.80, -0.50), (0.16, 0.16, 0.10), cor=COR["grafite"]))
        P.append(caixa(c, (0.22, 0.08, 0.22), cor=COR["casco"], tag=10 if s > 0 else None, ancora=(c[0], 1.97, c[2])))
        P.append(caixa((c[0], 1.962, c[2]), (0.08, 0.006, 0.08), cor=COR["ambar"]))
        for dx in (-0.14, 0.14):
            for dz in (-0.14, 0.14):
                P.append(cilindro((c[0] + dx, 1.93, c[2] + dz), (c[0] + dx, 1.95, c[2] + dz), 0.085, n=16, cor=COR["grafite"]))
    # as seis patas: as da frente para a frente, as do meio para o lado, as de trás para trás
    for s in (-1, 1):
        for zq, ang in ((1.0, 35.0), (0.0, 0.0), (-1.0, -35.0)):
            P += pata(s, zq, ang, tag=14 if (s > 0 and zq == 0.0) else None)
    return P


# ---------------------------------------------------------------- as vistas

VISTAS = {
    # (u, v, profundidade para quem olha)
    "frente": lambda p: (-p[0], p[1], p[2]),
    "costas": lambda p: (p[0], p[1], -p[2]),
    "topo": lambda p: (p[0], p[2], p[1]),
    "direita": lambda p: (p[2], p[1], p[0]),
    "esquerda": lambda p: (-p[2], p[1], -p[0]),
}
LUZ = norm((-0.45, 0.65, 0.62))


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def tom(h, k):
    r, g, b = rgb(h)
    return "#%02x%02x%02x" % tuple(max(0, min(255, int(round(c * k)))) for c in (r, g, b))


def casca(pts):
    pts = sorted(set((round(x, 4), round(y, 4)) for x, y in pts))
    if len(pts) < 3:
        return pts

    def giro(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    baixo, cima = [], []
    for p in pts:
        while len(baixo) >= 2 and giro(baixo[-2], baixo[-1], p) <= 0:
            baixo.pop()
        baixo.append(p)
    for p in reversed(pts):
        while len(cima) >= 2 and giro(cima[-2], cima[-1], p) <= 0:
            cima.pop()
        cima.append(p)
    return baixo[:-1] + cima[:-1]


def desenhar(pecas, vista, escala, margem=0.35, chao=True, tags=True, sem=(), ordem="max"):
    pj = VISTAS[vista]
    pecas = [p for p in pecas if p.grupo not in sem]
    us, vs = [], []
    for p in pecas:
        for q in p.pts:
            u, v, _ = pj(q)
            us.append(u)
            vs.append(v)
    u0, u1, v0, v1 = min(us) - margem, max(us) + margem, min(vs) - margem, max(vs) + margem
    if chao and vista != "topo":
        v0 = min(v0, -0.25)
    L, A = (u1 - u0) * escala, (v1 - v0) * escala

    def xy(q):
        u, v, _ = pj(q)
        return ((u - u0) * escala, (v1 - v) * escala)

    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %.1f %.1f" width="%.0f" height="%.0f">' % (L, A, L, A)]
    if chao and vista != "topo":
        yc = (v1 - 0.0) * escala
        out.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#000" fill-opacity="0.28"/>' % (
            L / 2, yc, L * 0.36, 0.07 * escala))
        out.append('<line x1="0" y1="%.1f" x2="%.1f" y2="%.1f" stroke="#59606b" stroke-width="1.5"/>' % (yc, L, yc))
    def chave(p):
        # um adesivo (`sobre` = a peça onde ele cola, `fora` = para onde ele olha) vem logo depois da peça quando olha
        # para quem vê, e logo antes (escondido por ela) quando não; sem `fora`, sempre depois
        h = getattr(p, "sobre", None)
        if h is not None:
            return chave(h) + (0.0005 if (p.fora is None or pj(p.fora)[2] > 0.02) else -0.0005)
        if ordem == "centro":  # nas vistas de três quartos, o ponto mais perto engana nas peças grandes
            return pj(p.centro)[2] + p.vies
        return max(pj(q)[2] for q in p.pts) + p.vies
    ordem = sorted(pecas, key=chave)
    # as peças de um mesmo `liso` (os gomos de um anel) não têm contorno cada uma: o contorno do conjunto sai depois da
    # última delas a ser pintada
    ultimo, juntos = {}, {}
    for i, p in enumerate(ordem):
        k = getattr(p, "liso", None)
        if k is not None:
            ultimo[k] = i
            juntos.setdefault(k, []).extend(p.pts)
    for i, p in enumerate(ordem):
        k = getattr(p, "liso", None)
        if k is not None and ultimo[k] == i:
            cs = casca([xy(q) for q in juntos[k]])
            fim = '<polygon points="%s" fill="none" stroke="#14161a" stroke-width="1.3" stroke-linejoin="round"/>' % (
                " ".join("%.1f,%.1f" % c for c in cs))
        else:
            fim = None
        polis = []
        for f, n in zip(p.faces, p.normais):
            nu, nv, nd = pj(n)
            if nd <= 1e-4:
                continue
            if p.emite:
                cor = p.cor
            else:
                cor = tom(p.cor, 0.60 + 0.50 * max(0.0, nu * LUZ[0] + nv * LUZ[1] + nd * LUZ[2]))
            pts = " ".join("%.1f,%.1f" % xy(q) for q in f)
            polis.append('<polygon points="%s" fill="%s" stroke="%s" stroke-width="0.7" stroke-linejoin="round"/>' % (pts, cor, cor))
        if not polis:
            if fim:
                out.append(fim)
            continue
        out += polis
        if fim:
            out.append(fim)
        elif p.contorno and k is None:
            cs = casca([xy(q) for q in p.pts])
            pts = " ".join("%.1f,%.1f" % c for c in cs)
            if p.emite:
                out.append('<polygon points="%s" fill="none" stroke="%s" stroke-opacity="0.45" stroke-width="3.5" stroke-linejoin="round"/>' % (pts, p.cor))
            else:
                out.append('<polygon points="%s" fill="none" stroke="#14161a" stroke-width="1.3" stroke-linejoin="round"/>' % pts)
    if tags:
        for p in pecas:
            if p.tag is None or p.ancora is None:
                continue
            if vista not in TAGS_EM or p.tag not in TAGS_EM[vista]:
                continue
            x, y = xy(p.ancora)
            dx, dy = DESLOCA.get((vista, p.tag), (0, 0))
            x, y = x + dx, y + dy
            out.append('<circle cx="%.1f" cy="%.1f" r="11" fill="%s" stroke="#14161a" stroke-width="1.6"/>' % (x, y, COR["ambar"]))
            out.append('<text x="%.1f" y="%.1f" text-anchor="middle" font-family="Helvetica, Arial, sans-serif" font-size="12" '
                       'font-weight="700" fill="#14161a">%d</text>' % (x, y + 4.2, p.tag))
    out.append("</svg>")
    return "\n".join(out), (L, A)


# onde vão os números de cada vista (a sonda numa vista de lado e no topo; o drone na frente e de lado)
TAGS_EM = {}
DESLOCA = {}


def gravar(nome, svg):
    with open(os.path.join(SAIDA, nome + ".svg"), "w") as arq:
        arq.write(svg)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    medidas = {}
    S = 92.0  # px por metro na sonda
    sp = sonda(True)
    TAGS_EM.clear()
    TAGS_EM.update({"direita": {1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14}, "topo": {1, 2, 3, 4, 5, 6, 10, 11, 12}})
    DESLOCA.update({("direita", 1): (0, -16), ("direita", 2): (-6, 4), ("direita", 3): (0, -18),
                    ("direita", 5): (0, -16), ("direita", 6): (0, -18), ("direita", 7): (16, 14), ("direita", 8): (-18, 8),
                    ("direita", 9): (0, 18), ("direita", 11): (-16, -8), ("direita", 12): (14, -4), ("direita", 13): (18, 0),
                    ("direita", 14): (26, 0), ("direita", 4): (-40, 0),
                    ("topo", 1): (0, 0), ("topo", 2): (-30, 30), ("topo", 3): (-22, -30), ("topo", 4): (-26, 0),
                    ("topo", 5): (18, -30), ("topo", 6): (0, 0), ("topo", 10): (-26, 0), ("topo", 11): (-20, 16),
                    ("topo", 12): (20, 16)})
    for v in VISTAS:
        svg, tam = desenhar(sp, v, S)
        gravar("sonda_" + v, svg)
        medidas["sonda_" + v] = tam
    sem = sonda(False)
    svg, tam = desenhar(sem, "costas", S * 0.62, tags=False)
    gravar("sonda_costas_sem_drone", svg)
    svg, tam2 = desenhar(sem, "topo", S * 0.62, tags=False)
    gravar("sonda_topo_sem_drone", svg)
    # o drone sozinho, voando
    D = 300.0
    dp = drone((0, 0, 0), doca=False)
    TAGS_EM.clear()
    TAGS_EM.update({"frente": {2, 3, 4, 6}, "direita": {1, 3, 4, 5}, "topo": {1, 3, 5, 6}})
    DESLOCA.clear()
    DESLOCA.update({("frente", 2): (26, 18), ("frente", 3): (0, -18), ("frente", 4): (0, 16), ("frente", 6): (-44, 14),
                    ("direita", 1): (-20, -4), ("direita", 3): (0, -18), ("direita", 4): (0, 16), ("direita", 5): (-16, -10),
                    ("direita", 6): (0, 18), ("topo", 1): (-40, -22), ("topo", 3): (0, 0), ("topo", 5): (20, 0),
                    ("topo", 6): (0, 26)})
    for v in VISTAS:
        svg, tam = desenhar(dp, v, D, margem=0.16, chao=False)
        gravar("drone_" + v, svg)
        medidas["drone_" + v] = tam
    with open(os.path.join(SAIDA, "medidas.txt"), "w") as arq:
        for k, (l, a) in medidas.items():
            arq.write("%s %.0f %.0f\n" % (k, l, a))
    # a prévia para conferir
    imgs = "".join('<div style="display:inline-block;margin:8px;vertical-align:top;background:#262a31">'
                   '<img src="%s.svg"><div style="color:#ccc;font:13px sans-serif">%s</div></div>' % (n, n)
                   for n in ["sonda_frente", "sonda_costas", "sonda_direita", "sonda_esquerda", "sonda_topo",
                             "sonda_costas_sem_drone", "sonda_topo_sem_drone",
                             "drone_frente", "drone_costas", "drone_direita", "drone_esquerda", "drone_topo"])
    html = os.path.join(SAIDA, "previa.html")
    with open(html, "w") as arq:
        arq.write('<html><body style="margin:0;background:#1b1e23;width:2400px">%s</body></html>' % imgs)
    png = os.path.join(SAIDA, "previa.png")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,1500", "file://" + html],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("PROPOSTA", SAIDA)


if __name__ == "__main__":
    main()
