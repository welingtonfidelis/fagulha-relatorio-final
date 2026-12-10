#!/usr/bin/env python3
"""Os lugares de estudo em alta (relatório §241): os achados e as perguntas de cada bioma, pelo kit dos marcos em
alta (tools/kit_alta.py), como os marcos (tools/marcos_alta.py, §239–§240). Cada lugar tem três caminhos; a folha
do lote mostra os três lado a lado, e o escolhido vai para o jogo.

O lote 1 é o deserto, os cinco lugares só dele:
- o poço (a água, a pergunta difícil): A a fenda, B o sumidouro, C as lajes;
- o abrigo: A a boca na mesa, B o arco, C o rochedo partido;
- a ossada do verme: A a cabeça, B o túnel de costelas, C o enrolado;
- o vidro de raio: A a árvore de raio, B o leque, C a cratera vidrada;
- a carapaça trocada: A aberta pelas costas, B agarrada na pedra, C meio enterrada.

Rodar: /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/achados_alta.py
       -- deserto [poco abrigo ...]   →  tools/capturas/achados_alta/deserto/<lugar>_<caminho>_heroi.png e a folha
       -- foto deserto poco A          →  só essa foto
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import kit_alta as KA  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402
import rascunhos_biomas as rb  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "achados_alta")
D = rb.D
V = Vector
R = math.radians
gira = KA.gira
NADA = MA.KA_NADA

PELE_A = O.material("alto_arenito")
PELE_O = O.material("alto_osso")
PELE_V = O.material("alto_vidro")
PELE_K = O.material("alto_casca")
PELE_D = O.material("alto_duna")
AGUA = O.material("noite_" + D["agua_funda"].lstrip("#"), rb.rl.NOITE_COR[D["agua_funda"]])
AGUA_FN = O.cor_fn(D["agua_funda"], 0.1)
VIDRO_N = O.material("noite_" + D["vidro"].lstrip("#"), rb.rl.NOITE_COR[D["vidro"]])
VIDRO_FN = O.cor_fn(D["vidro"], 0.15)


# ================================================================ as máscaras


def _masc_arenito(co, nr):
    """R: as faixas das camadas (a vermelha e a clara, que mudam com a altura e pouco de lado) e a rocha gasta em
    manchas; G: a areia assentada nas saliências e nas juntas; A: a areia do pé."""
    faixa = noise.noise(V((co.x * 0.015, co.y * 0.55 + 3.0, co.z * 0.015)))
    n = noise.fractal(co * 0.09 + V((2.0, 7.0, 1.0)), 0.6, 2.0, 3)
    r = max(0.0, min(1.0, O.suave(0.05, 0.25, faixa) + 0.35 * O.suave(0.1, 0.5, n)))
    areia = 0.8 * O.suave(0.6, 0.9, nr.y) * O.suave(-0.1, 0.3, noise.fractal(co * 0.35, 0.6, 2.0, 2))
    areia = max(areia, 0.55 * O.suave(0.3, 0.6, nr.y) * O.suave(0.5, 0.1, co.y))
    pe = 1.0 - O.suave(-0.4, 0.55, co.y)
    return (r, min(1.0, areia), pe)


def _masc_duna(co, nr):
    """Como o chão: a areia de longe (o C, maior) em manchas grandes, sem o cascalho nem o pé."""
    return (0.0, O.suave(-0.2, 0.4, noise.noise(co * 0.05)), 0.0)


def _masc_osso(co, nr):
    """R: o osso rachado; G: a mancha escura de baixo; A: a areia que sobe pelo pé e assenta em cima."""
    n = noise.fractal(co * 0.25 + V((4.0, 2.0, 9.0)), 0.6, 2.0, 3)
    r = O.suave(-0.2, 0.3, n)
    mancha = 0.7 * O.suave(1.4, 0.1, co.y) * O.suave(-0.2, 0.3, noise.fractal(co * 0.6, 0.6, 2.0, 2))
    pe = max(1.0 - O.suave(-0.3, 0.45, co.y), 0.45 * O.suave(0.75, 0.95, nr.y) *
             O.suave(0.0, 0.4, noise.noise(co * 0.8 + V((1.0, 0, 0)))))
    return (r, min(1.0, mancha), min(1.0, pe))


def _masc_vidro(co, nr):
    """R: o vidro mais escuro em veios; G: a crosta de areia fundida (o vidro aparece onde ela quebrou); A: o chão
    queimado no pé."""
    r = O.suave(-0.1, 0.4, noise.fractal(co * 0.7 + V((1.0, 5.0, 2.0)), 0.6, 2.0, 3))
    crosta = 0.85 * O.suave(-0.25, 0.2, noise.fractal(co * 0.45 + V((8.0, 1.0, 4.0)), 0.6, 2.0, 3))
    pe = 1.0 - O.suave(-0.15, 0.3, co.y)
    return (r, crosta, pe)


def _masc_casca(co, nr):
    """R: a dobra mais escura entre os gomos; G: a areia que entrou nas dobras e assentou por cima; A: o pé."""
    r = O.suave(-0.1, 0.35, noise.fractal(co * 0.35 + V((3.0, 3.0, 1.0)), 0.6, 2.0, 3))
    areia = 0.8 * O.suave(0.55, 0.9, nr.y) * O.suave(-0.2, 0.25, noise.fractal(co * 0.5, 0.6, 2.0, 2))
    pe = 1.0 - O.suave(-0.3, 0.5, co.y)
    return (r, areia, pe)


MASCARAS = {PELE_A: _masc_arenito, PELE_D: _masc_duna, PELE_O: _masc_osso, PELE_V: _masc_vidro,
            PELE_K: _masc_casca}


def novo(*peles):
    m = KA.Marco()
    for p in peles:
        m.mascara[p] = MASCARAS[p]
    return m


# ================================================================ a rocha em camadas


def estratos(sem, passo=0.75, forca=0.3):
    """O recuo das camadas pela altura: cada camada tem a espessura e a dureza dela; a dura sai, a mole entra, e o
    degrau entre elas é reto (a quina de cima de cada camada gasta um pouco, e a junta faz o sulco)."""
    rng = random.Random(sem)
    limites, y = [], -12.0
    while y < 40.0:
        limites.append(y)
        y += passo * rng.uniform(0.45, 1.6)
    duros = [rng.uniform(-1.0, 1.0) for _ in limites]

    def off(y):
        i = max(0, min(len(limites) - 2, int(_busca(limites, y))))
        f = (y - limites[i]) / (limites[i + 1] - limites[i])
        junta = math.exp(-(f / 0.06) ** 2) + math.exp(-((f - 1.0) / 0.06) ** 2)
        return forca * (duros[i] * (1.0 - 0.4 * O.suave(0.7, 1.0, f)) - 0.55 * junta)
    return off


def _busca(lista, y):
    lo, hi = 0, len(lista) - 1
    while lo < hi - 1:
        meio = (lo + hi) // 2
        if lista[meio] <= y:
            lo = meio
        else:
            hi = meio
    return lo


def _elipse(a, rx, rz):
    return 1.0 / math.sqrt((math.cos(a) / rx) ** 2 + (math.sin(a) / rz) ** 2)


def rochedo(no, c, rx, rz, h, sem, pele=PELE_A, passo=0.75, forca=0.3, inclina=0.06, rumo=0.0, topo=0.35,
            lados=96, y0=-0.6, sulcos=0.45, forma=0.07, passo_anel=0.12):
    """A mesa (ou a prateleira) de arenito: a planta elíptica (`rx`, `rz`, girada `rumo` graus), as paredes em camadas
    retas com os sulcos da chuva em V, a quina de cima gasta e o topo quase chato, fechado em anéis."""
    off = estratos(sem, passo, forca)
    sv = V((sem * 1.7, sem * 0.3, sem * 2.9))
    g = R(rumo)
    rng = random.Random(sem * 7 + 1)
    nl = rng.randint(7, 10)
    cantos = sorted((k + rng.uniform(-0.3, 0.3)) * math.tau / nl for k in range(nl))
    fator = [rng.uniform(0.82, 1.12) for _ in cantos]

    def plano(a):
        """A planta: a elipse cortada em lados quase retos entre os cantos."""
        a = a % math.tau
        for i in range(nl):
            a0, a1 = cantos[i], cantos[(i + 1) % nl] + (math.tau if i == nl - 1 else 0.0)
            aa = a if a >= a0 else a + math.tau
            if a0 <= aa <= a1:
                t = (aa - a0) / (a1 - a0)
                p0 = V((math.cos(a0), math.sin(a0))) * _elipse(a0 - g, rx, rz) * fator[i]
                p1 = V((math.cos(a1), math.sin(a1))) * _elipse(a1 - g, rx, rz) * fator[(i + 1) % nl]
                # o raio do ponto do segmento p0-p1 na direção a
                d = V((math.cos(a), math.sin(a)))
                e = p1 - p0
                den = d.x * e.y - d.y * e.x
                if abs(den) < 1e-6:
                    return p0.length
                return max(0.3, (p0.x * e.y - p0.y * e.x) / den)
        return _elipse(a - g, rx, rz)

    def raio(y, a):
        base = plano(a)
        n = noise.fractal(V((math.cos(a) * 2.5, math.sin(a) * 2.5, y * 0.04)) + sv, 0.6, 2.0, 3)
        corte = 1.0 - min(1.0, abs(noise.noise(V((math.cos(a) * 6.0, math.sin(a) * 6.0, y * 0.05)) + sv)) * 3.0)
        quina = noise.noise(V((math.cos(a) * 3.0, math.sin(a) * 3.0, y * 0.35)) + sv * 1.3)
        r = (base * (1.0 + forma * n) - sulcos * corte ** 2 * (0.5 + 0.5 * min(1.0, max(0.0, y) / max(1.0, h)))
             + 0.1 * quina + off(y) - inclina * max(0.0, y))
        if y > h - topo:
            r -= 0.7 * ((y - (h - topo)) / topo) ** 2
        return max(0.25, r)
    n = max(4, int((h - y0) / passo_anel))
    rings = []
    for j in range(n + 1):
        y = y0 + (h - y0) * j / n
        rings.append([V((c[0] + math.cos(a) * raio(y, a), y, c[2] + math.sin(a) * raio(y, a)))
                      for a in (k * math.tau / lados for k in range(lados))])
    # o topo: anéis cada vez menores, quase no plano (o chato gasto da mesa), até um anel pequeno com a tampa
    borda = rings[-1]
    for j, f in enumerate((0.92, 0.8, 0.64, 0.46, 0.27, 0.1)):
        anel = []
        for p in borda:
            q = V((c[0], 0.0, c[2])) + (V((p.x, 0.0, p.z)) - V((c[0], 0.0, c[2]))) * f
            q.y = h + 0.04 * (1.0 - f) * h ** 0.5 + 0.12 * noise.noise(q * 0.35 + sv)
            anel.append(q)
        rings.append(anel)
    O.aneis(no, rings, pele, NADA, tampa0=False, tampa1=True)


def torno(no, c, perfil, pele, sem, lados=72, recorte=None, camadas=None, forma=0.1, tampa=True):
    """A forma de revolução pelo `perfil` [(raio, y)] em volta de `c`: a cratera, o sumidouro. `recorte(a)` dá quanto
    a borda baixa no ângulo `a` (0 a 1: a brecha); `camadas`: os estratos na parede (a função de `estratos`)."""
    sv = V((sem * 2.3, sem * 0.9, sem * 1.1))
    denso_ = [perfil[0]]
    for (r0, y0), (r1, y1) in zip(perfil, perfil[1:]):
        n = max(1, int(math.hypot(r1 - r0, y1 - y0) / 0.2))
        denso_ += [(r0 + (r1 - r0) * i / n, y0 + (y1 - y0) * i / n) for i in range(1, n + 1)]
    perfil = denso_
    rings = []
    ymax = max(y for _, y in perfil)
    borda = max(range(len(perfil)), key=lambda j: perfil[j][1])
    for j, (r0, y0) in enumerate(perfil):
        anel = []
        for k in range(lados):
            a = k * math.tau / lados
            n = noise.fractal(V((math.cos(a) * 1.4, math.sin(a) * 1.4, j * 0.07)) + sv, 0.6, 2.0, 3)
            r = r0 * (1.0 + forma * n)
            y = y0
            if recorte:
                y = y0 * (1.0 - recorte(a) * O.suave(0.0, ymax, y0))
            if camadas and 0.15 < y0 < ymax - 0.05:
                r -= camadas(y) * (1.0 if j > borda else -1.0)
            anel.append(V((c[0] + math.cos(a) * r, y, c[2] + math.sin(a) * r)))
        rings.append(anel)
    O.aneis(no, rings, pele, NADA, tampa0=False, tampa1=tampa)


def pedras(no, c, r_de, r_ate, n, tam, sem, pele=PELE_A, a_de=0.0, a_ate=math.tau, alto=0.7):
    """As pedras soltas (o talude, o entulho) espalhadas em volta de `c`."""
    rng = random.Random(sem)
    for k in range(n):
        a = rng.uniform(a_de, a_ate)
        d = rng.uniform(r_de, r_ate)
        s = tam * rng.uniform(0.45, 1.2)
        O.bolha(no, (c[0] + math.cos(a) * d, 0.0, c[2] + math.sin(a) * d), (s, s * alto * rng.uniform(0.7, 1.2),
                s * rng.uniform(0.7, 1.0)), pele, NADA, sub=2, ruido=0.3, sem=sem + k, achata_base=-s * 0.35,
                rot=gira(ry=rng.uniform(0, 360), rz=rng.uniform(-12, 12)))


DUNAS = False  # (os montes desenhavam um disco no chão da folha; o chão do lugar no jogo já os faz)


def duna(no, c, rx, rz, h, rumo, sem, crista=0.3, sempre=False):
    if not (DUNAS or sempre):
        return
    O.monte(no, c, rx, rz, h, PELE_D, NADA, rumo=rumo, crista=crista, sem=sem, aneis_n=9, lados=28, ruido=0.12)


def agua(no, c, raio, y=0.03, sem=0, lados=28, torto=0.18):
    """A água funda (escura de dia, acesa de noite): o disco de borda torta."""
    t = bmesh.new()
    vs = []
    for k in range(lados):
        a = k * math.tau / lados
        r = raio * (1.0 + torto * noise.noise(V((math.cos(a) * 1.7, math.sin(a) * 1.7, sem * 0.31))))
        vs.append(t.verts.new(V((c[0] + math.cos(a) * r, y, c[2] + math.sin(a) * r))))
    meio = t.verts.new(V((c[0], y, c[2])))
    for k in range(lados):
        t.faces.new((meio, vs[(k + 1) % lados], vs[k]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, AGUA, AGUA_FN, smooth=True)


def rego_agua(no, pts, larg, sem):
    """A água no fundo da fenda: a fita torta pela curva."""
    curva = O.catmull([V(p) for p in pts], 40)
    t = bmesh.new()
    lados = []
    for i, p in enumerate(curva):
        a = curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]
        nr = V((-a.z, 0.0, a.x)).normalized()
        w = larg * (0.6 + 0.4 * noise.noise(V((i * 0.3, sem, 0.0))))
        lados.append((t.verts.new(p + nr * w), t.verts.new(p - nr * w)))
    for i in range(len(lados) - 1):
        t.faces.new((lados[i][0], lados[i + 1][0], lados[i + 1][1], lados[i][1]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, AGUA, AGUA_FN, smooth=True)


def boca_poco(no, agua_no, c, raio, sem, alto=0.65):
    """A boca do poço: o beiço de arenito em camadas em volta do buraco, o escuro de dentro e a água lá no fundo."""
    perfil = [(raio * 1.7, -0.3), (raio * 1.45, alto * 0.5), (raio * 1.22, alto), (raio * 1.0, alto * 0.95),
              (raio * 0.78, alto * 0.6), (raio * 0.72, 0.1), (raio * 0.7, 0.02)]
    torno(no, c, perfil, PELE_A, sem, lados=48, camadas=estratos(sem + 1, 0.3, 0.12), forma=0.28, tampa=False)
    rng = random.Random(sem + 2)
    for k in range(5):  # as lascas da beira, tortas, umas caídas para fora
        a = k * math.tau / 5 + rng.uniform(-0.3, 0.3)
        d = raio * rng.uniform(1.1, 1.6)
        O.laje(no, (c[0] + math.cos(a) * d, alto * rng.uniform(0.4, 0.9), c[2] + math.sin(a) * d),
               raio * rng.uniform(0.35, 0.55), 0.22, PELE_A, NADA, lados=6,
               rot=gira(ry=-math.degrees(a), rz=rng.uniform(-25, 25), rx=rng.uniform(-20, 20)), sem=sem + 10 + k)
    escuro = O.material("noite_" + D["fenda"].lstrip("#"), D["fenda"])
    t = bmesh.new()
    bmesh.ops.create_circle(t, cap_ends=True, segments=24, radius=raio * 0.74)
    bmesh.ops.rotate(t, verts=t.verts, cent=V((0, 0, 0)), matrix=Matrix.Rotation(R(-90.0), 3, "X"))
    bmesh.ops.translate(t, vec=V((c[0], 0.04, c[2])), verts=t.verts)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(agua_no, t, escuro, O.cor_fn(D["fenda"], 0.9))
    agua(agua_no, c, raio * 0.4, y=0.06, sem=sem)


def laje_rocha(no, c, w, d, h, sem, rx=0.0, ry=0.0, rz=0.0):
    """Uma laje grande de arenito (a lâmina gasta dos monólitos), posta em `c` com o giro."""
    p = O.no("_l")
    MA.laje(p, w, d, h, 0.0, sem, pele=PELE_A, lasca=1.5)
    O.juntar(no, p, Matrix.Translation(V(c)) @ gira(ry=ry) @ gira(rx=rx, rz=rz))


# ================================================================ o poço (a água do deserto)


def poco_a():
    """A fenda: o planalto baixo partido ao meio, a água lá no fundo da fenda, e o poço na boca dela."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    fundo = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rochedo(rocha, (-5.3, 0.0, -6.5), 4.5, 7.6, 4.6, 41, rumo=-5.0)
    rochedo(rocha, (5.1, 0.0, -6.0), 4.3, 7.2, 3.8, 42, rumo=7.0)
    rochedo(rocha, (-13.0, 0.0, -17.0), 5.0, 4.0, 8.5, 43, topo=1.0, inclina=0.1)
    boca_poco(rocha, fundo, (0.0, 0.0, 2.4), 1.6, 50)
    # as lascas caídas da beira da fenda e o talude
    for k, (x, z, rr) in enumerate(((-2.4, 1.6, 25.0), (2.6, 2.2, -30.0), (-3.6, 4.4, 10.0))):
        O.laje(rocha, (x, 0.25, z), 1.2, 0.35, PELE_A, NADA, lados=7, rot=gira(rx=rr, ry=k * 70.0), sem=60 + k)
    pedras(rocha, (0.0, 0.0, -6.0), 7.0, 11.0, 12, 0.8, 70, a_de=-0.3, a_ate=math.pi + 0.3)
    duna(areia, (7.5, 0.0, 4.5), 4.5, 3.0, 1.0, 20.0, 80)
    duna(areia, (-1.0, 0.0, -9.5), 2.4, 1.3, 0.9, 90.0, 81)
    duna(areia, (-8.5, 0.0, 2.5), 4.0, 2.6, 0.8, -30.0, 82)
    m.leitura = V((0.0, 0.0, 2.6))
    m.sonda = (V((4.0, 0.0, 6.0)), 215.0)
    m.tam, m.alto = 12.0, 3.5
    return m


def poco_b():
    """O sumidouro: o chão desabou numa roda de paredes em camadas; a água no fundo, as lajes caídas pela brecha."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    fundo = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    perfil = [(10.5, -0.5), (9.4, 0.25), (8.3, 1.0), (7.4, 1.8), (6.8, 2.5), (6.4, 2.75), (6.0, 2.7), (5.75, 2.3),
              (5.6, 1.8), (5.5, 1.3), (5.35, 0.8), (5.2, 0.35), (4.9, 0.08), (3.0, 0.02)]
    brecha = lambda a: 0.85 * math.exp(-((math.atan2(math.sin(a - R(80.0)), math.cos(a - R(80.0)))) / 0.42) ** 2)
    torno(rocha, (0.0, 0.0, 0.0), perfil, PELE_A, 101, recorte=brecha, camadas=estratos(102, 0.55, 0.28))
    agua(fundo, (0.0, 0.0, -0.4), 4.4, y=0.06, sem=3)
    # as lajes que caíram pela brecha, inclinadas para dentro
    for k, (x, z, w, rx, ry) in enumerate(((0.8, 4.2, 2.6, 24.0, 10.0), (-1.6, 3.4, 2.0, 30.0, -25.0),
                                           (2.2, 2.6, 1.6, 40.0, 35.0))):
        O.laje(rocha, (x, 0.35, z), w, 0.5, PELE_A, NADA, lados=8, rot=gira(rx=rx, ry=ry), sem=110 + k)
    pedras(rocha, (0.0, 0.0, 0.0), 8.5, 12.5, 14, 0.75, 120)
    duna(areia, (-4.0, 0.0, 8.5), 4.0, 2.2, 0.8, 30.0, 130)
    duna(areia, (8.0, 0.0, -6.0), 4.5, 2.6, 1.2, -40.0, 131)
    m.leitura = V((0.6, 0.0, 3.0))
    m.sonda = (V((2.5, 0.0, 8.2)), 200.0)
    m.fora = (0.25, 1.0)
    m.tam, m.alto = 12.0, 3.0
    return m


def poco_c():
    """As lajes: três lajes enormes caídas umas contra as outras fazem uma tenda sobre o poço; o vapor sai pelo vão de
    cima."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    fundo = m.parte("Agua", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    for k, (a, h, w, tomb) in enumerate(((-30.0, 7.0, 4.4, 30.0), (95.0, 6.4, 4.0, 33.0), (210.0, 7.4, 4.6, 28.0))):
        c = V((math.cos(R(a)) * 3.6, -0.6, math.sin(R(a)) * 3.6))
        laje_rocha(rocha, c, w, 0.75, h, 200 + k, rx=-tomb, ry=90.0 - a)
    rochedo(rocha, (-9.0, 0.0, -8.0), 3.2, 2.6, 4.2, 210, topo=0.8)
    boca_poco(rocha, fundo, (0.0, 0.0, 0.0), 1.45, 220, alto=0.6)
    pedras(rocha, (0.0, 0.0, 0.0), 5.0, 10.5, 16, 0.75, 230)
    for k, (x, z) in enumerate(((5.6, -3.0), (-5.0, 3.6))):
        O.laje(rocha, (x, 0.3, z), 1.6, 0.45, PELE_A, NADA, lados=7, rot=gira(rx=18.0, ry=k * 120.0), sem=240 + k)
    duna(areia, (-6.0, 0.0, -1.5), 3.6, 3.0, 1.4, 0.0, 250, crista=0.4)
    duna(areia, (6.5, 0.0, 6.0), 4.0, 2.2, 0.8, 40.0, 251)
    m.leitura = V((0.0, 0.0, 0.0))
    m.sonda = (V((3.8, 0.0, 6.4)), 210.0)
    m.fora = (0.45, 1.0)
    m.tam, m.alto = 10.0, 7.0
    return m


# ================================================================ o abrigo


def abrigo_a():
    """A boca na mesa: a mesa alta em camadas com a caverna no pé, a camada dura fazendo o beiral em cima da boca."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    mesa = O.no("_mesa")
    rochedo(mesa, (0.0, 0.0, -7.0), 7.8, 5.4, 9.5, 301, topo=0.6, inclina=0.08, passo=0.9, rumo=12.0)
    MA.buraco(mesa, (1.0, 2.1, 6.0), (0.4, 2.1, -7.0), 5.8, 4.4, 3.8, PELE_A, D["furo"], D["furo"], 302, beira=0.55)
    O.juntar(rocha, mesa)
    pedras(rocha, (0.0, 0.0, -7.0), 6.8, 10.5, 16, 1.0, 310, a_de=-0.4, a_ate=math.pi + 0.4)
    pedras(rocha, (0.0, 0.0, 0.5), 2.6, 4.5, 6, 0.55, 320, a_de=0.3, a_ate=math.pi - 0.3)
    duna(areia, (0.4, 0.0, 0.9), 2.6, 1.8, 0.6, 90.0, 330)
    duna(areia, (-8.0, 0.0, 1.5), 4.0, 2.8, 1.2, -20.0, 331)
    duna(areia, (7.5, 0.0, -2.0), 3.0, 2.2, 1.0, 160.0, 332)
    m.leitura = V((0.0, 0.0, 2.0))
    m.sonda = (V((3.6, 0.0, 6.0)), 205.0)
    m.tam, m.alto = 11.0, 9.0
    return m


def abrigo_b():
    """O arco: dois pilares em camadas e o vão de pedra entre eles; embaixo, a sombra e a areia que o vento junta."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    rochedo(rocha, (-5.4, 0.0, -1.0), 2.9, 2.4, 5.6, 401, topo=0.3, inclina=0.03)
    rochedo(rocha, (5.6, 0.0, -1.4), 3.1, 2.6, 5.0, 402, topo=0.3, inclina=0.03)
    pts = O.catmull([V((-6.4, 4.2, -1.0)), V((-4.0, 6.6, -1.1)), V((0.0, 7.4, -1.2)), V((4.2, 6.4, -1.4)),
                     V((6.6, 3.8, -1.4))], 36)
    O.tubo(rocha, pts, lambda u: 1.65 - 0.55 * math.sin(math.pi * u), PELE_A, NADA, lados=20, secao=(1.0, 1.45),
           cima=V((0, 1, 0)), ruido=0.28, ruido_escala=0.45, sem=403)
    # a camada de cima do vão, mais larga (o arco é o resto de uma laje dura)
    O.laje(rocha, (0.0, 8.0, -1.2), 3.6, 0.7, PELE_A, NADA, lados=9, rot=gira(rz=3.0, ry=8.0), sem=404, torto=0.3)
    pedras(rocha, (0.0, 0.0, -1.0), 3.0, 10.0, 18, 0.85, 410)
    duna(areia, (0.0, 0.0, -0.6), 3.4, 2.4, 0.7, 90.0, 420)
    duna(areia, (-9.0, 0.0, -4.0), 4.0, 2.6, 1.3, -10.0, 421)
    m.leitura = V((0.0, 0.0, 1.5))
    m.sonda = (V((3.2, 0.0, 6.0)), 200.0)
    m.tam, m.alto = 10.0, 8.5
    return m


def _metade(no, c, raios, lado, vao, sem, pele=PELE_A, rumo=0.0):
    """Metade de um rochedo partido ao meio (o lado `lado` de x), afastada `vao` metros da outra: a pedra redonda
    achatada no lado da racha, com a face da quebra áspera."""
    t = O.no("_m")
    O.bolha(t, (0.0, 0.0, 0.0), raios, pele, NADA, sub=4, ruido=0.2, sem=sem, achata_base=-raios[1] * 0.55)
    off = V((sem * 1.1, 0.0, sem * 2.3))
    for v in t.bm.verts:
        if v.co.x * lado < 0.0:
            # (o lado da racha achatado quase no plano, com a quebra áspera)
            v.co.x = v.co.x * 0.04 + lado * 0.3 * noise.fractal(v.co * 0.45 + off, 0.6, 2.0, 3)
    t.bm.normal_update()
    O.juntar(no, t, Matrix.Translation(V(c) + V((lado * vao * 0.5, 0.0, 0.0))) @ gira(ry=rumo))


def abrigo_c():
    """O rochedo partido: a pedra redonda enorme rachada ao meio, uma laje caída por cima do vão fazendo o teto."""
    m = novo(PELE_A, PELE_D)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    _metade(rocha, (0.0, 2.2, -2.0), (5.6, 4.6, 5.0), -1, 2.8, 501, rumo=-8.0)
    _metade(rocha, (0.0, 2.2, -2.0), (5.6, 4.6, 5.0), 1, 2.8, 501, rumo=-8.0)
    O.laje(rocha, (0.2, 6.1, -1.6), 3.0, 0.8, PELE_A, NADA, lados=8, rot=gira(rx=-10.0, rz=8.0), sem=502, torto=0.25)
    pedras(rocha, (0.0, 0.0, -2.0), 6.5, 11.0, 16, 0.9, 510)
    duna(areia, (0.0, 0.0, 0.4), 2.2, 3.2, 0.9, 90.0, 520)
    duna(areia, (8.0, 0.0, 2.5), 4.0, 2.4, 1.0, 20.0, 521)
    m.leitura = V((0.0, 0.0, 3.2))
    m.sonda = (V((3.8, 0.0, 6.8)), 205.0)
    m.tam, m.alto = 10.0, 6.5
    return m


# ================================================================ a ossada do verme


def anel_costela(no, c, eixo, raio, grossa, sem, de=-150.0, ate=150.0, corte=-0.6, quebra=None):
    """Uma costela em anel (o verme é um tubo de anéis): o arco de osso em volta do `eixo` (horizontal) por `c`, de
    `de` a `ate` graus (0 em cima), só o que fica acima de `corte` (o resto a areia tapa)."""
    e = V(eixo).normalized()
    lado = e.cross(V((0, 1, 0))).normalized()
    cima = lado.cross(e).normalized()
    rng = random.Random(sem)
    trechos, atual = [], []
    n = 34
    for i in range(n + 1):
        t = R(de + (ate - de) * i / n)
        r = raio * (1.0 + 0.05 * noise.noise(V((t * 2.0, sem * 0.7, 0.0))))
        p = V(c) + cima * (math.cos(t) * r) + lado * (math.sin(t) * r)
        if p.y < corte or (quebra and quebra[0] < math.degrees(t) < quebra[1]):
            if len(atual) > 2:
                trechos.append(atual)
            atual = []
            continue
        atual.append(p)
    if len(atual) > 2:
        trechos.append(atual)
    for k, pts in enumerate(trechos):
        O.tubo(no, pts, lambda u: grossa * (0.85 + 0.3 * math.sin(math.pi * u)), PELE_O, NADA, lados=9,
               secao=(1.0, 0.7), cima=e, ruido=grossa * 0.18, ruido_escala=1.6, sem=sem + k)
    # a vértebra em cima, com o espinho
    topo = V(c) + cima * raio
    if topo.y > corte:
        O.bolha(no, topo, (grossa * 2.2, grossa * 1.6, grossa * 2.8), PELE_O, NADA, sub=2, ruido=0.2, sem=sem + 9,
                rot=e.to_track_quat("Z", "Y").to_matrix().to_4x4())
        O.lamina(no, topo, topo + cima * grossa * rng.uniform(3.0, 4.5) - e * grossa * 1.5, grossa * 1.1,
                 grossa * 0.45, PELE_O, NADA, lados=6, sem=sem + 11)


def espinha(no, pts, grossa, sem, corte=-0.6):
    """A coluna que liga as vértebras, em gomos."""
    curva = O.catmull([V(p) for p in pts], max(12, len(pts) * 6))
    trechos, atual = [], []
    for p in curva:
        if p.y < corte:
            if len(atual) > 2:
                trechos.append(atual)
            atual = []
        else:
            atual.append(p)
    if len(atual) > 2:
        trechos.append(atual)
    for k, tr in enumerate(trechos):
        O.tubo(no, tr, lambda u: grossa * (0.8 + 0.25 * abs(math.sin(u * len(tr) * 0.9))), PELE_O, NADA, lados=10,
               ruido=grossa * 0.15, ruido_escala=1.4, sem=sem + k)


def cabeca_verme(no, matriz, boca=1.7, sem=0):
    """O crânio do verme: o funil de osso com a boca redonda na frente (+z local), os três anéis de dentes virados
    para dentro e as placas por cima. Montado à parte e posto por `matriz`."""
    o = O.no("_cab")
    rings = []
    perfil = [(-3.2, 0.9), (-2.4, 1.15), (-1.4, 1.35), (-0.4, 1.5), (0.6, 1.62), (1.4, boca), (1.75, boca * 1.02),
              (1.8, boca * 0.9), (1.5, boca * 0.8), (0.6, boca * 0.66), (-0.6, 0.85), (-1.4, 0.55)]
    for j, (z, r) in enumerate(perfil):
        anel = []
        for k in range(28):
            a = k * math.tau / 28
            rr = r * (1.0 + 0.06 * noise.noise(V((math.cos(a) * 2.0, math.sin(a) * 2.0, z * 0.5 + sem))))
            if j < 6:  # os sulcos dos anéis do crânio por fora
                rr *= 1.0 + 0.04 * math.cos(z * 5.0)
            anel.append(V((math.cos(a) * rr, math.sin(a) * rr * 0.92, z)))
        rings.append(anel)
    O.aneis(o, rings, PELE_O, NADA, tampa0=True, tampa1=True)
    rng = random.Random(sem)
    for fila, (z, r, n, tam) in enumerate(((1.55, boca * 0.86, 16, 0.75), (1.05, boca * 0.74, 13, 0.6),
                                           (0.45, boca * 0.66, 11, 0.45))):
        for k in range(n):
            a = k * math.tau / n + fila * 0.3
            base = V((math.cos(a) * r, math.sin(a) * r * 0.92, z))
            ponta = V((math.cos(a) * r * 0.35, math.sin(a) * r * 0.35 * 0.92, z - tam * 0.9))
            O.lamina(o, base, ponta, 0.16 * tam / 0.75 + 0.05, 0.1, PELE_O, NADA, lados=5, sem=sem + fila * 40 + k,
                     torto=0.35)
    for k in range(7):  # as placas do crânio, por cima
        z = -2.8 + k * 0.62
        a = R(90.0 + rng.uniform(-20, 20))
        r = 1.0 + 0.6 * (z + 3.2) / 4.0
        O.bolha(o, (math.cos(a) * r * 0.9, math.sin(a) * r * 0.95, z), (0.5, 0.18, 0.32), PELE_O, NADA, sub=2,
                ruido=0.15, sem=sem + 100 + k)
    O.juntar(no, o, matriz)


def verme_a():
    """A cabeça: o crânio de boca redonda empinado para fora da areia, e o corpo de anéis que mergulha e volta em
    lombadas atrás dele."""
    m = novo(PELE_O, PELE_D)
    osso = m.parte("Osso", subdiv=1, ruido=0.04, desbaste=0.4)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    cabeca_verme(osso, Matrix.Translation(V((2.2, 1.0, 2.4))) @ gira(ry=25.0) @ gira(rx=-24.0), sem=601)
    # o corpo: a espinha em lombadas, mergulhando na areia
    esp = []
    for i in range(30):
        t = i / 29
        x = 0.8 - t * 17.0
        z = -0.4 - t * 7.0 + math.sin(t * math.pi * 1.6) * 3.2
        y = 1.0 + 2.4 * math.sin(t * math.pi * 3.0 + 0.4) * (1.0 - 0.5 * t) - 0.6 * t
        esp.append(V((x, y, z)))
    espinha(osso, esp, 0.42, 602)
    for i in range(1, 29, 2):
        p = esp[i]
        tg = esp[i + 1] - esp[i - 1]
        raio = 2.7 * (1.0 - i / 36.0)
        anel_costela(osso, p - V((0, raio, 0)), tg, raio, 0.27 * (1.0 - i / 40.0), 610 + i,
                     quebra=(60.0, 120.0) if i % 5 == 3 else None)
    rng = random.Random(620)
    for k in range(7):  # os ossos soltos
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.0, 10.0)
        p = V((-5.0 + math.cos(a) * d, 0.05, math.sin(a) * d))
        q = p + V((math.cos(a + 1.2), 0.0, math.sin(a + 1.2))) * rng.uniform(1.0, 2.2)
        O.tubo(osso, [p, (p + q) * 0.5 + V((0, 0.12, 0)), q], [0.16, 0.12, 0.15], PELE_O, NADA, lados=8, sem=630 + k)
    duna(areia, (-6.0, 0.0, -2.0), 6.0, 3.0, 1.2, -20.0, 640)
    duna(areia, (2.0, 0.0, -1.6), 3.0, 2.2, 1.0, 10.0, 641)
    duna(areia, (-15.0, 0.0, -9.0), 4.5, 3.0, 1.4, 0.0, 642)
    m.leitura = V((3.4, 0.0, 4.6))
    m.sonda = (V((6.5, 0.0, 7.5)), 215.0)
    m.tam, m.alto = 13.0, 5.0
    return m


def verme_b():
    """O túnel de costelas: os anéis inteiros, meio enterrados, em fila curva (dá para passar por dentro); o crânio
    tombado de lado no fim."""
    m = novo(PELE_O, PELE_D)
    osso = m.parte("Osso", subdiv=1, ruido=0.04, desbaste=0.4)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    esp = []
    for i in range(26):
        t = i / 25
        esp.append(V((5.0 - t * 15.0, 0.0, 4.0 - t * 11.0 + 3.0 * math.sin(t * math.pi))))
    topo = []
    for i in range(1, 25, 2):
        p = esp[i]
        tg = esp[i + 1] - esp[i - 1]
        raio = 3.4 * (1.0 - i / 34.0)
        c = p + V((0, raio * 0.45, 0))
        anel_costela(osso, c, tg, raio, 0.24 * (1.0 - i / 44.0), 700 + i, de=-178.0, ate=178.0, corte=-0.4,
                     quebra=(-120.0, -70.0) if i % 6 == 5 else None)
        topo.append(c + V((0, raio, 0)))
    espinha(osso, topo, 0.45, 720)
    cab = esp[0]
    cabeca_verme(osso, Matrix.Translation(cab + V((1.6, 0.6, 1.0))) @ gira(ry=-60.0) @ gira(rz=78.0, rx=-6.0),
                 sem=730)
    duna(areia, (-1.0, 0.0, -2.5), 5.0, 3.0, 1.3, 30.0, 740)
    duna(areia, (-13.0, 0.0, 4.0), 4.0, 2.4, 1.0, 120.0, 741)
    m.leitura = V((6.4, 0.0, 7.6))
    m.sonda = (V((9.2, 0.0, 10.0)), 220.0)
    m.fora = (0.8, 1.0)
    m.tam, m.alto = 13.0, 6.0
    return m


def verme_c():
    """A boca na areia: o crânio ficou enterrado de pé; no chão só se vê a boca redonda com os três anéis de dentes,
    como um poço que morde, e as costelas em arco saindo da areia atrás."""
    m = novo(PELE_O, PELE_D)
    osso = m.parte("Osso", subdiv=1, ruido=0.04, desbaste=0.4)
    escuro = m.parte("Garganta", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    cabeca_verme(osso, Matrix.Translation(V((0.0, -2.15, 0.0))) @ gira(rx=-88.0) @ Matrix.Scale(1.75, 4), sem=901)
    mat = O.material("noite_" + D["furo"].lstrip("#"), D["furo"])
    t = bmesh.new()
    bmesh.ops.create_circle(t, cap_ends=True, segments=32, radius=2.3)
    bmesh.ops.rotate(t, verts=t.verts, cent=V((0, 0, 0)), matrix=Matrix.Rotation(R(-90.0), 3, "X"))
    bmesh.ops.translate(t, vec=V((0.0, 0.05, 0.0)), verts=t.verts)
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(escuro, t, mat, O.cor_fn(D["furo"], 0.9))
    esp = []
    for i in range(22):
        t_ = i / 21
        esp.append(V((-2.5 - t_ * 12.0, 0.6 + 1.6 * math.sin(t_ * math.pi * 2.0) * (1.0 - 0.5 * t_), -3.0 - t_ * 6.0 +
                      2.5 * math.sin(t_ * math.pi))))
    espinha(osso, esp, 0.4, 902)
    for i in range(1, 21, 2):
        p = esp[i]
        tg = esp[i + 1] - esp[i - 1]
        raio = 2.6 * (1.0 - i / 30.0)
        anel_costela(osso, p - V((0, raio, 0)), tg, raio, 0.25 * (1.0 - i / 36.0), 910 + i,
                     quebra=(55.0, 120.0) if i % 5 == 3 else None)
    rng = random.Random(930)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.0, 8.0)
        p = V((math.cos(a) * d, 0.05, math.sin(a) * d))
        q = p + V((math.cos(a + 1.2), 0.0, math.sin(a + 1.2))) * rng.uniform(1.0, 2.0)
        O.tubo(osso, [p, (p + q) * 0.5 + V((0, 0.12, 0)), q], [0.17, 0.12, 0.16], PELE_O, NADA, lados=8, sem=940 + k)
    m.leitura = V((0.0, 0.0, 3.8))
    m.sonda = (V((3.2, 0.0, 6.6)), 210.0)
    m.tam, m.alto = 10.0, 4.0
    return m


# ================================================================ o vidro de raio


def raio_vidro(no, a, b, grossa, nivel, rng, sem, pontas, chao=False, desvio=0.35):
    """O tubo de vidro do raio, de `a` até `b`, em zigue-zague, com os galhos (até `nivel`) e a ponta oca (acesa de
    noite). `chao`: os galhos correm deitados na areia."""
    a, b = V(a), V(b)
    eixo = b - a
    n = max(4, int(eixo.length / 0.7))
    lado = eixo.cross(V((0.0, 1.0, 0.0)))
    if lado.length < 1e-3:
        lado = V((1.0, 0.0, 0.0))
    lado.normalize()
    outro = eixo.normalized().cross(lado).normalized()
    pts = [a]
    for i in range(1, n):
        t = i / n
        p = a + eixo * t + (lado * rng.uniform(-1, 1) + outro * rng.uniform(-1, 1) * (0.2 if chao else 1.0)) * \
            desvio * eixo.length / n * 1.6
        if chao:
            p.y = max(0.02, p.y)
        pts.append(p)
    pts.append(b)
    curva = O.catmull(pts, n * 3)
    O.tubo(no, curva, lambda u: grossa * (1.0 - 0.7 * u) * (1.0 + 0.12 * math.sin(u * 37.0 + sem)), PELE_V, NADA,
           lados=10, ruido=grossa * 0.22, ruido_escala=4.0 / max(0.3, grossa * 3), sem=sem, tampa0=not chao)
    pontas.append((b, (b - curva[-2]).normalized(), grossa * 0.3))
    if nivel <= 0:
        return
    for k in range(rng.randint(2, 3)):
        t = rng.uniform(0.25, 0.8)
        i = int(t * (len(curva) - 1))
        p = curva[i]
        d = (curva[min(i + 1, len(curva) - 1)] - curva[i]).normalized()
        giro = Matrix.Rotation(rng.uniform(-1.0, 1.0) * 0.9, 3, V((0, 1, 0)))
        if not chao:
            giro = Matrix.Rotation(rng.uniform(0.5, 1.0) * rng.choice((-1, 1)), 3, lado) @ giro
        d = giro @ d
        comp = eixo.length * (1.0 - t) * rng.uniform(0.45, 0.75)
        q = p + d * comp
        if chao:
            q.y = 0.05
        raio_vidro(no, p, q, grossa * 0.55, nivel - 1, rng, sem + 17 * (k + 1), pontas, chao, desvio)


def pontas_acesas(no, pontas):
    for p, d, r in pontas:
        O.bolha(no, p + d * r * 0.2, (r * 0.9, r * 0.9, r * 0.9), VIDRO_N, VIDRO_FN, sub=1, ruido=0.1)


def crosta(no, c, raio, h, sem):
    """A areia fundida em volta do pé do raio: o monte baixo e vidrado."""
    O.monte(no, c, raio, raio * 0.85, h, PELE_V, NADA, crista=0.0, sem=sem, aneis_n=8, lados=24, ruido=0.25)


def vidro_a():
    """A árvore de raio: o tubo grosso de vidro que o raio deixou em pé, com os galhos em zigue-zague, a crosta
    fundida no pé e os cacos em volta."""
    m = novo(PELE_V, PELE_D)
    vidro = m.parte("Vidro", subdiv=1, ruido=0.02, desbaste=0.5)
    luz = m.parte("Pontas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    rng = random.Random(901)
    pontas = []
    crosta(vidro, (0.0, 0.0, 0.0), 2.6, 0.55, 902)
    raio_vidro(vidro, (0.0, -0.3, 0.0), (0.6, 6.2, -0.4), 0.6, 2, rng, 903, pontas)
    raio_vidro(vidro, (0.3, 0.1, 0.2), (2.2, 3.0, 0.9), 0.26, 1, rng, 904, pontas)
    for k in range(9):  # os galhos de baixo, deitados na areia
        a = k * math.tau / 9 + rng.uniform(-0.2, 0.2)
        raio_vidro(vidro, (0.0, 0.1, 0.0), (math.cos(a) * rng.uniform(4.0, 7.5), 0.05, math.sin(a) *
                   rng.uniform(4.0, 7.5)), 0.16, 1, rng, 910 + k, pontas, chao=True)
    for k in range(14):  # os cacos
        a = rng.uniform(0, math.tau)
        d = rng.uniform(2.0, 8.0)
        p = V((math.cos(a) * d, 0.0, math.sin(a) * d))
        O.lamina(vidro, p, p + V((rng.uniform(-0.4, 0.4), rng.uniform(0.3, 0.8), rng.uniform(-0.4, 0.4))), 0.14, 0.08,
                 PELE_V, NADA, lados=5, sem=930 + k)
    pontas_acesas(luz, pontas)
    duna(areia, (-6.0, 0.0, -4.0), 4.0, 2.6, 1.0, -20.0, 940)
    m.leitura = V((0.0, 0.0, 2.6))
    m.sonda = (V((3.6, 0.0, 5.6)), 215.0)
    m.tam, m.alto = 8.0, 5.5
    return m


def vidro_b():
    """O leque: o raio bateu e correu pelo chão; o nó de vidro fundido no meio e os tubos ramificados deitados na
    areia queimada, em leque, com uns pedaços em pé."""
    m = novo(PELE_V, PELE_D)
    vidro = m.parte("Vidro", subdiv=1, ruido=0.02, desbaste=0.5)
    luz = m.parte("Pontas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    rng = random.Random(1001)
    pontas = []
    crosta(vidro, (0.0, 0.0, 0.0), 4.5, 0.3, 1002)
    O.bolha(vidro, (0.0, 0.5, 0.0), (1.3, 1.0, 1.2), PELE_V, NADA, sub=3, ruido=0.35, sem=1003)
    for k in range(11):
        a = k * math.tau / 11 + rng.uniform(-0.15, 0.15)
        d = rng.uniform(7.0, 10.5)
        raio_vidro(vidro, (math.cos(a) * 0.8, 0.15, math.sin(a) * 0.8), (math.cos(a) * d, 0.05, math.sin(a) * d), 0.3,
                   2, rng, 1010 + k, pontas, chao=True, desvio=0.5)
    for k, (dx, dz, h) in enumerate(((0.3, 0.2, 2.6), (-0.6, 0.4, 1.8), (0.4, -0.6, 2.1))):
        raio_vidro(vidro, (dx, 0.4, dz), (dx * 3.0, h, dz * 3.0), 0.22, 0, rng, 1030 + k, pontas)
    pontas_acesas(luz, pontas)
    m.leitura = V((0.0, 0.0, 2.8))
    m.sonda = (V((3.8, 0.0, 6.4)), 210.0)
    m.tam, m.alto = 10.0, 3.0
    return m


def vidro_c():
    """A cratera vidrada: o raio abriu um buraco raso; a borda de areia fundida, vidrada por dentro, com os cacos
    espetados para fora e o tubo em pé no meio."""
    m = novo(PELE_V, PELE_D)
    vidro = m.parte("Vidro", subdiv=1, ruido=0.02, desbaste=0.5)
    luz = m.parte("Pontas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    rng = random.Random(1101)
    pontas = []
    perfil = [(7.2, -0.4), (6.4, 0.2), (5.6, 0.7), (5.0, 1.05), (4.6, 1.15), (4.2, 1.0), (3.6, 0.55), (2.6, 0.15),
              (1.2, 0.02)]
    torno(vidro, (0.0, 0.0, 0.0), perfil, PELE_V, 1102, lados=64, forma=0.14)
    raio_vidro(vidro, (0.0, -0.2, 0.0), (-0.3, 3.4, 0.4), 0.34, 1, rng, 1103, pontas)
    for k in range(22):  # os cacos da borda, espetados para fora
        a = k * math.tau / 22 + rng.uniform(-0.1, 0.1)
        r = 4.7 + rng.uniform(-0.3, 0.3)
        p = V((math.cos(a) * r, 0.9, math.sin(a) * r))
        fora = V((math.cos(a), 0.0, math.sin(a)))
        O.lamina(vidro, p - fora * 0.2, p + fora * rng.uniform(0.6, 1.5) + V((0, rng.uniform(0.4, 1.4), 0)),
                 rng.uniform(0.18, 0.32), 0.1, PELE_V, NADA, lados=5, sem=1110 + k)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        raio_vidro(vidro, (math.cos(a) * 5.0, 0.6, math.sin(a) * 5.0), (math.cos(a) * 9.0, 0.05, math.sin(a) * 9.0),
                   0.18, 1, rng, 1140 + k, pontas, chao=True)
    pontas_acesas(luz, pontas)
    duna(areia, (-7.0, 0.0, -5.0), 3.6, 2.4, 1.0, -20.0, 1150)
    m.leitura = V((0.0, 0.0, 6.0))
    m.sonda = (V((3.2, 0.0, 9.0)), 210.0)
    m.tam, m.alto = 9.5, 3.5
    return m


# ================================================================ a carapaça trocada

SEGS = ((-4.6, 0.55, 0.45), (-3.6, 1.0, 0.85), (-2.4, 1.45, 1.2), (-1.0, 1.8, 1.45), (0.4, 1.95, 1.55),
        (1.8, 1.8, 1.45), (2.9, 1.45, 1.15), (3.5, 1.2, 1.0))


def _raios(z):
    for a, b in zip(SEGS, SEGS[1:]):
        if z <= b[0]:
            t = (z - a[0]) / (b[0] - a[0])
            return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
    return SEGS[-1][1], SEGS[-1][2]


def casca_metade(no, s, abre, sem, th_de=-105.0, th_ate=78.0, grossa=0.13):
    """Metade (`s` = ±1) do casco vazio: a seção em C de quitina (fora e dentro), dos gomos marcados, aberta pelas
    costas (`abre`: o quanto a metade tomba para o lado)."""
    rings = []
    zs = [SEGS[0][0] + (SEGS[-1][0] - SEGS[0][0]) * i / 56 for i in range(57)]
    for z in zs:
        rx, ry = _raios(z)
        f = (z - SEGS[0][0]) / 1.15
        gomo = 1.0 - 0.07 * (1.0 - abs(math.cos(math.pi * f))) ** 6
        fora, dentro = [], []
        for j in range(15):
            th = R(th_de + (th_ate - th_de) * j / 14)
            borda = 1.0 + 0.04 * noise.noise(V((z * 2.0, th * 3.0, sem)))
            x = s * rx * math.cos(th) * gomo * borda
            y = ry * math.sin(th) * gomo * borda
            x += s * abre * (math.sin(th) + 1.0) * 0.5 * ry
            fora.append(V((x, y, z)))
            k = 1.0 - grossa / max(rx, ry)
            dentro.append(V((x * k + s * (1 - k) * abre * 0.5, y * k, z)))
        rings.append(fora + list(reversed(dentro)))
    t = bmesh.new()
    vs = [[t.verts.new(p) for p in r] for r in rings]
    m = len(vs[0])
    for i in range(len(vs) - 1):
        for k in range(m):
            k2 = (k + 1) % m
            t.faces.new((vs[i][k], vs[i][k2], vs[i + 1][k2], vs[i + 1][k]))
    h = m // 2
    for r in (vs[0], vs[-1]):
        for j in range(h - 1):
            t.faces.new((r[j], r[j + 1], r[m - 2 - j], r[m - 1 - j]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    O.anexar(no, t, PELE_K, NADA)


def pata(no, ombro, joelho, pe, grossa, sem, oca=True):
    """A pata oca, em três gomos: do ombro ao joelho, do joelho ao tornozelo, a ponta em gancho."""
    ombro, joelho, pe = V(ombro), V(joelho), V(pe)
    torno_ = joelho.lerp(pe, 0.62) + V((0, 0.15, 0))
    O.tubo(no, [ombro, ombro.lerp(joelho, 0.5) + V((0, 0.15, 0)), joelho], lambda u: grossa * (1.0 - 0.25 * u),
           PELE_K, NADA, lados=9, ruido=0.02, sem=sem)
    O.bolha(no, joelho, (grossa * 1.2, grossa * 1.1, grossa * 1.2), PELE_K, NADA, sub=2, ruido=0.1, sem=sem + 1)
    O.tubo(no, [joelho, torno_], lambda u: grossa * (0.8 - 0.25 * u), PELE_K, NADA, lados=8, sem=sem + 2)
    O.tubo(no, [torno_, torno_.lerp(pe, 0.6) + V((0, 0.1, 0)), pe], lambda u: grossa * 0.5 * (1.0 - 0.8 * u), PELE_K,
           NADA, lados=7, ponta=True, sem=sem + 3)


def casco(no, abre, sem, patas=True, olhos=True):
    """O casco inteiro, no lugar dele (a barriga em y=0, a cabeça em +z): as duas metades, a cabeça com os buracos dos
    olhos, as presas vazias e as patas abertas."""
    o = O.no("_casco")
    for s in (-1, 1):
        casca_metade(o, s, abre, sem + s)
    cab = O.no("_cab")
    O.bolha(cab, (0.0, 0.25, 4.25), (1.25, 1.05, 1.1), PELE_K, NADA, sub=4, ruido=0.08, sem=sem + 5)
    if olhos:
        for s in (-1, 1):
            MA.buraco(cab, (s * 1.6, 0.85, 6.5), (s * 0.3, 0.5, 4.2), 0.62, 0.45, 0.35, PELE_K, D["furo"], D["furo"],
                      sem + 6 + s, beira=0.6)
    O.juntar(o, cab)
    for s in (-1, 1):
        O.tubo(o, O.catmull([V((s * 0.55, 0.0, 5.0)), V((s * 0.75, -0.1, 5.8)), V((s * 0.45, -0.15, 6.5)),
                             V((s * 0.05, -0.15, 6.8))], 14), lambda u: 0.2 * (1.0 - 0.85 * u), PELE_K, NADA,
               lados=8, ponta=True, sem=sem + 10 + s)
    if patas:
        for i, z in enumerate((2.2, 0.8, -0.6)):
            for s in (-1, 1):
                ab = 1.0 + 0.15 * i
                pata(o, (s * 1.3, -0.6, z), (s * 3.0 * ab, 1.0, z + 0.6 - i * 0.7), (s * 4.6 * ab, -1.1, z + 1.0 -
                     i * 1.6), 0.22, sem + 20 + i * 4 + s)
    O.juntar(no, o, Matrix.Translation(V((0.0, 1.1, 0.0))))


def carapaca_a():
    """Aberta pelas costas: o casco vazio deitado, as duas metades tombadas para os lados pela racha das costas, as
    patas ocas abertas e umas soltas na areia."""
    m = novo(PELE_K, PELE_D)
    casca = m.parte("Casca", subdiv=1, ruido=0.015, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    o = O.no("_c")
    casco(o, 0.45, 1201)
    O.juntar(casca, o, gira(ry=-25.0, rz=6.0))
    rng = random.Random(1210)
    for k in range(3):  # as patas soltas
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5.0, 8.0)
        p = V((math.cos(a) * d, 0.2, math.sin(a) * d))
        b = a + rng.uniform(-1.2, 1.2)
        j = p + V((math.cos(b) * 1.6, 0.55, math.sin(b) * 1.6))
        e = j + V((math.cos(b + 0.7) * 1.6, -0.6, math.sin(b + 0.7) * 1.6))
        pata(casca, p, j, e, 0.2, 1220 + k * 4)
    duna(areia, (-4.0, 0.0, -5.0), 3.6, 2.4, 1.1, -20.0, 1230)
    duna(areia, (5.5, 0.0, -4.0), 3.0, 2.0, 0.9, 30.0, 1231)
    m.leitura = V((0.5, 0.0, 6.5))
    m.sonda = (V((4.2, 0.0, 9.0)), 215.0)
    m.fora = (0.6, 1.0)
    m.tam, m.alto = 9.0, 3.6
    return m


def carapaca_b():
    """Agarrada na pedra: o bicho trocou de casca subindo o rochedo; o casco ficou de pé, preso pelas patas, com a
    racha das costas aberta para quem chega."""
    m = novo(PELE_K, PELE_A, PELE_D)
    casca = m.parte("Casca", subdiv=1, ruido=0.015, desbaste=0.45)
    rocha = m.parte("Rocha", subdiv=1, ruido=0.05, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    O.bolha(rocha, (0.0, 2.6, -3.0), (4.2, 5.0, 3.2), PELE_A, NADA, sub=4, ruido=0.18, sem=1301, achata_base=-2.4)
    rochedo(rocha, (-5.5, 0.0, -5.0), 2.6, 2.2, 3.4, 1302, topo=0.6)
    o = O.no("_c")
    casco(o, 0.3, 1303, patas=False)
    pernas = O.no("_p")
    for i, z in enumerate((2.2, 0.8, -0.6)):
        for s in (-1, 1):
            pata(pernas, (s * 1.3, 0.5, z), (s * 2.6, 0.2, z + 0.3), (s * 3.0, -1.2, z - 0.4), 0.22, 1310 + i * 4 + s)
    O.juntar(o, pernas)
    O.juntar(casca, o, Matrix.Translation(V((0.0, 3.9, 0.6))) @ gira(ry=-20.0) @ gira(rx=-62.0) @ gira(rz=180.0))
    pedras(rocha, (0.0, 0.0, -3.0), 4.5, 8.5, 12, 0.7, 1320)
    duna(areia, (4.5, 0.0, -1.0), 3.2, 2.2, 1.0, 40.0, 1330)
    m.leitura = V((0.0, 0.0, 3.0))
    m.sonda = (V((3.6, 0.0, 6.4)), 210.0)
    m.tam, m.alto = 8.5, 8.0
    return m


def carapaca_c():
    """Meio enterrada: a duna cobriu metade; só as costas abertas e umas patas saem da areia, e a areia escorre para
    dentro da racha."""
    m = novo(PELE_K, PELE_D)
    casca = m.parte("Casca", subdiv=1, ruido=0.015, desbaste=0.45)
    areia = m.parte("Areia", subdiv=1, ruido=0.0, desbaste=0.5, solido=False)
    o = O.no("_c")
    casco(o, 0.55, 1401)
    O.juntar(casca, o, Matrix.Translation(V((0.0, -1.2, 0.0))) @ gira(ry=30.0) @ gira(rx=8.0, rz=-14.0))
    duna(areia, (-3.5, 0.0, -2.5), 6.0, 4.0, 2.0, -60.0, 1410, crista=0.45, sempre=True)
    duna(areia, (0.2, 0.0, 0.0), 1.6, 3.2, 0.9, 30.0, 1411, sempre=True)
    duna(areia, (6.0, 0.0, -6.0), 3.5, 2.2, 1.0, 10.0, 1412)
    m.leitura = V((1.8, 0.0, 6.0))
    m.sonda = (V((5.0, 0.0, 8.4)), 215.0)
    m.tam, m.alto = 9.0, 3.0
    return m


# ================================================================ o lote

LOTES = {
    "deserto": ("OS LUGARES DO DESERTO · três caminhos em alta (lote 1)", [
        ("poco", "O poço (a água, a pergunta difícil)", [
            ("A", "A fenda", "o planalto partido, a água no fundo da fenda e o poço na boca dela", poco_a),
            ("B", "O sumidouro", "o chão desabou em roda; paredes em camadas, a água no fundo, a brecha para entrar",
             poco_b),
            ("C", "As lajes", "três lajes caídas umas contra as outras, em tenda sobre o poço", poco_c),
        ]),
        ("abrigo", "O abrigo", [
            ("A", "A boca na mesa", "a mesa alta em camadas, a caverna no pé e o beiral da camada dura", abrigo_a),
            ("B", "O arco", "dois pilares e o vão de pedra; embaixo, a sombra", abrigo_b),
            ("C", "O rochedo partido", "a pedra redonda rachada ao meio, com uma laje de teto no vão", abrigo_c),
        ]),
        ("ossada", "A ossada do verme", [
            ("A", "A cabeça", "o crânio de boca redonda empinado, o corpo de anéis em lombadas atrás", verme_a),
            ("B", "O túnel de costelas", "os anéis inteiros em fila curva, meio enterrados; o crânio tombado no fim",
             verme_b),
            ("C", "A boca na areia", "o crânio enterrado de pé: só a boca dentada no chão, como um poço que morde",
             verme_c),
        ]),
        ("vidro", "O vidro de raio", [
            ("A", "A árvore de raio", "o tubo de vidro em pé, em zigue-zague, com a crosta fundida no pé", vidro_a),
            ("B", "O leque", "os tubos deitados em leque pela areia queimada, saindo do nó fundido", vidro_b),
            ("C", "A cratera vidrada", "a borda fundida com os cacos espetados e o tubo em pé no meio", vidro_c),
        ]),
        ("carapaca", "A carapaça trocada", [
            ("A", "Aberta pelas costas", "o casco vazio deitado, as metades tombadas, as patas abertas", carapaca_a),
            ("B", "Agarrada na pedra", "o casco de pé, preso no rochedo, a racha das costas para quem chega",
             carapaca_b),
            ("C", "Meio enterrada", "só as costas abertas e umas patas saem da duna", carapaca_c),
        ]),
    ]),
}


# o caminho de cada lugar que vai para o jogo (ele, 2026-12-10: "pode decidir por si mesmo"): lugar da folha ->
# (o tipo do jogo, o caminho)
ESCOLHA = {
    "deserto": {"poco": ("agua", "B"), "abrigo": ("abrigo", "B"), "ossada": ("ossada", "C"), "vidro": ("vidro", "A"),
                "carapaca": ("carapaca", "A")},
}
ALVO = 22000  # triângulos de cada lugar no jogo (11 lugares por planeta; os marcos são à parte)
COL_ALVO = 5000
MEDIDAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "achados_alta.json")


def _fn(bioma, lugar, chave):
    for lg, _, cams in LOTES[bioma][1]:
        if lg == lugar:
            for k, _, _, fn in cams:
                if k == chave:
                    return fn
    raise KeyError((bioma, lugar, chave))


# os lugares comuns de cada bioma (scripts/mundo/mundo.gd: as seis perguntas e os achados cristal e pedra, menos os
# que o bioma tem próprios)
COMUNS_DE = {"deserto": ["ar", "solo", "energia", "perigo", "cristal", "pedra"],
             "gelo": ["ar", "solo", "abrigo", "perigo", "cristal", "pedra"],
             "floresta": ["ar", "solo", "energia", "abrigo", "cristal", "pedra"],
             "alagado": ["ar", "energia", "abrigo", "perigo", "cristal", "pedra"]}


def modelos(bioma):
    """Os lugares em alta do bioma: tipo -> (de onde vem, a função que monta o `Marco`)."""
    import achados_comuns as C
    r = {}
    for lugar, (tipo, chave) in ESCOLHA.get(bioma, {}).items():
        r[tipo] = ("%s %s" % (lugar, chave), _fn(bioma, lugar, chave))
    if bioma != "deserto":
        import achados_biomas as B
        for tipo in B.TIPOS[bioma]:
            r[tipo] = ("próprio", lambda tipo=tipo: B.modelo(tipo, bioma))
    for tipo in COMUNS_DE[bioma]:
        r[tipo] = ("comum", lambda tipo=tipo: C.modelo(tipo, bioma))
    return r


def previa(bioma, so=()):
    """A foto de cada lugar no Cycles (a vista de três quartos), para conferir antes do jogo:
    tools/capturas/achados_alta/<bioma>/jogo_<tipo>_heroi.png."""
    pasta = os.path.join(SAIDA, bioma)
    for tipo, (_, fn) in modelos(bioma).items():
        if so and tipo not in so:
            continue
        KA.fotografar(fn(), bioma, pasta, "jogo_" + tipo, so=("heroi",))


def jogo(bioma, so=()):
    """Os lugares em alta do bioma em `assets/lugares/<bioma>/<tipo>_alto.glb`, e as medidas em achados_alta.json (o
    tools/lugares_glb.py as lê e tira do glb do lugar o que o modelo novo já tem)."""
    import json
    med = json.load(open(MEDIDAS)) if os.path.exists(MEDIDAS) else {}
    for tipo, (caminho, fn) in modelos(bioma).items():
        if so and tipo not in so:
            continue
        m = fn()
        m.alvo, m.col_alvo = ALVO, COL_ALVO
        leitura, tam = V(m.leitura), m.tam
        ra = m.ra or max(12.0, tam + 2.0)
        manter = getattr(m, "manter", ["noite", "nuvem"])
        KA.exportar(m, os.path.join(RAIZ, "assets", "lugares", bioma, tipo + "_alto.glb"))
        med["%s/%s" % (bioma, tipo)] = {"c": [round(leitura.x, 2), round(leitura.z, 2)], "ra": round(ra, 1),
                                        "alto": round(min(m.alto, 8.0), 1), "caminho": caminho, "manter": manter}
    with open(MEDIDAS, "w") as f:
        json.dump(dict(sorted(med.items())), f, indent=1, ensure_ascii=False)
        f.write("\n")


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if args and args[0] == "jogo":
        jogo(args[1], args[2:])
        return
    if args and args[0] == "previa":
        previa(args[1], args[2:])
        return
    if args and args[0] == "foto":
        bioma, lugar, chave = args[1], args[2], args[3]
        for lg, _, cams in LOTES[bioma][1]:
            if lg == lugar:
                for k, _, _, fn in cams:
                    if k == chave:
                        KA.fotografar(fn(), bioma, os.path.join(SAIDA, bioma), "%s_%s" % (lugar, k), so=("heroi",))
        return
    bioma = args[0]
    so = args[1:]
    titulo, itens = LOTES[bioma]
    pasta = os.path.join(SAIDA, bioma)
    for lugar, _, cams in itens:
        if so and lugar not in so:
            continue
        for k, _, _, fn in cams:
            KA.fotografar(fn(), bioma, pasta, "%s_%s" % (lugar, k), so=("heroi",))
    KA.folha_lote(titulo, [(lg, nome, [(k, rot, txt) for k, rot, txt, _ in cams]) for lg, nome, cams in itens], pasta,
                  os.path.join(pasta, "folha.png"))


if __name__ == "__main__":
    main()
