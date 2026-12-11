"""O rastejador novo em alta (relatório §260): o estudo 3D no Cycles, antes de ir para o jogo.

O retorno dele à proposta 2D (§259), com a foto de um boneco de um filme como referência: "o seu modelo tem o corpo
redondo demais, as patas tem nenhum detalhe sendo quase um cilindro fino". Ele quer lembrar daquele tipo de bicho
ao ver os nossos. Fica a leitura das qualidades, não a forma do personagem do filme:
- nada redondo: as chapas são facetadas, com quinas vivas, a seção em losango achatado, as beiras em lâmina;
- as patas são anatomia: o fêmur com quilha e farpas, a patela na junta, a tíbia em anéis com a dobra de uma
  terceira junta, a ponta em lâmina com serra;
- as listras irregulares, serrilhadas, de juntas e de lados, no escuro da quitina molhada.

Segue a descrição dele (§259): sem olhos; a frente tomada pelas pinças horizontais com a serra por dentro e a
mandíbula de baixo espinhosa; a crista de lâminas para trás; as duas foices dobradas sobre as costas; quatro patas
finas de várias juntas, na ponta. O esqueleto é o do corredor (duas patas por lado, `braco` e `foice`).

    blender -b --factory-startup -P tools/rastejador_alta.py -- estudo [rapido]
    -> tools/capturas/rastejador_alta/*.png e folha.png
"""
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
_argv = sys.argv
sys.argv = [_argv[0], "--"]
import aliens_alta as A  # noqa: E402
sys.argv = _argv

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Vector as V, noise  # noqa: E402

IA, K, O, I = A.IA, A.K, A.O, A.I
R = math.radians
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in ARGS
A.RAPIDO = RAPIDO
SAIDA = os.path.join(AQUI, "capturas", "rastejador_alta")
IA.SAIDA = SAIDA
PELE, BRASA = A.PELE, A.BRASA

# a cor do estudo: a quitina preta, as listras âmbar (o canal G, que no jogo é a poeira do bioma) e o osso
A.BIOMAS["deserto"] = dict(A.BIOMAS["deserto"], cor_a="#0a090b", cor_b="#141216", cor_c="#c8521a", cor_pe="#e8d6ae")
A.ASPERO = 0.42


# ================================================================ a pintura

def listra(co, u, n, sem, fase=0.0, larg=0.5):
    """A listra serrilhada: as faixas ao longo de `u` (0 a 1), com a beira em dente de serra e torta pelo ruído."""
    off = V((sem * 2.7, sem * 1.3, sem * 4.1))
    v = math.sin(2.0 * math.pi * (n * u + fase) + 1.4 * noise.noise(co * 6.0 + off))
    dente = 0.35 * ((u * n * 9.0 + 0.5 * noise.noise(co * 3.0 + off)) % 1.0)
    return O.suave(larg - 0.06, larg + 0.06, v + dente)


def casco_fn(sem, z0, z1, n=3.0):
    """A chapa: preta (R alto), as listras âmbar só nos lados (as faces viradas para fora) e na diagonal."""
    off = V((sem * 3.1, sem * 1.7, 0.0))

    def fn(co, nr):
        u = (co.z - z0) / (z1 - z0) + 0.35 * co.y
        lado = O.suave(0.45, 0.8, abs(nr.x)) * O.suave(-0.6, 0.1, nr.y)
        g = lado * listra(co, u, n, sem, larg=0.55)
        r = IA.limite(0.92 + 0.08 * noise.noise(co * 4.0 + off))
        return (r, g, 1.0, 0.0)
    return fn


def perna_fn(L, sem, n=3.0, osso_de=0.86, fase=0.0, juntas=(0.0, 1.0)):
    """A pata: preta, as faixas serrilhadas só perto das `juntas` (0 a 1 do segmento), a ponta de osso."""
    def fn(co, nr):
        u = IA.limite(co.z / L)
        a = O.suave(osso_de, osso_de + 0.08, u)
        perto = max(math.exp(-((u - j) / 0.14) ** 2) for j in juntas)
        g = listra(co, u, n, sem, fase, larg=0.25) * perto * (1.0 - a)
        return (0.92, g, 1.0, a)
    return fn


def casco_alien(sem, topo=0.1):
    """A chapa preta: as listras âmbar serrilhadas só nos lados, finas e na diagonal (no lugar do `A.casco`, que
    espalha a poeira do bioma em manchas)."""
    off = V((sem * 3.1, sem * 1.7, 0.0))

    def fn(co, nr):
        lado = O.suave(0.5, 0.85, abs(nr.x)) * O.suave(-0.5, 0.2, nr.y)
        u = co.z * 1.7 + 0.7 * co.y
        g = lado * listra(co, u, 1.0, sem, larg=0.8)
        return (IA.limite(0.92 + 0.08 * noise.noise(co * 4.0 + off)), g, 1.0, 0.0)
    return fn


def mancha_fn(sem, quanto=0.6):
    """As manchas do rascunho dele: o âmbar e o vermelho em borrões tortos (o G), mais nas faces dos lados."""
    off = V((sem * 2.3, sem * 4.1, sem * 1.9))

    def fn(co, nr):
        n1 = noise.fractal(co * 5.0 + off, 0.6, 2.0, 3)
        lado = 0.55 + 0.45 * O.suave(0.3, 0.8, abs(nr.x))
        g = O.suave(0.77 - quanto * 0.15, 0.87 - quanto * 0.15, n1 * 0.5 + 0.5) * lado
        return (IA.limite(0.92 + 0.08 * noise.noise(co * 4.0 + off)), g, 1.0, 0.0)
    return fn


def casco_trilobita(sem, topo=0.1):
    """A chapa da carapaça: preta, as manchas âmbar e vermelhas nos lados e na beira de trás de cada segmento."""
    base = mancha_fn(sem, 0.35)

    def fn(co, nr):
        r, g, b, a = base(co, nr)
        tras = O.suave(-0.35, -0.8, nr.z) * O.suave(0.55, 0.85, abs(nr.x)) * 0.8
        return (r, IA.limite(g + tras), b, a)
    return fn


A.casco = casco_trilobita  # (a `carapaca`, a `placa` e a `barriga` do aliens_alta pintam por ele)


def lamina_fn(base, topo):
    """A lâmina preta com o bico de osso."""
    return IA.ponta_fn(base, topo, de=0.72, r=0.92, rn=0.05)


def carne_fn(sem):
    return IA.pinta(r=0.15, rn=0.1, g=0.0, sem=sem)


# ================================================================ as formas

def faca(no_, base, topo, larg_dir, larg, esp, fn, sem=0, curva=0.0, costas=0.45):
    """A lâmina chata e facetada da `base` ao `topo`: a seção em losango (o gume para `larg_dir`, as costas mais
    curtas), que afina até o bico; `curva` entorta o meio para o lado do gume."""
    b, t = V(base), V(topo)
    eixo = t - b
    w = V(larg_dir)
    th = eixo.cross(w).normalized()
    w = th.cross(eixo).normalized()
    bm = bmesh.new()
    anéis = []
    for fy, fr in ((0.0, 1.0), (0.45, 0.82), (0.8, 0.42)):
        c = b + eixo * fy + w * (curva * eixo.length * math.sin(math.pi * fy))
        anéis.append([bm.verts.new(c + w * larg * fr), bm.verts.new(c + th * esp * fr),
                      bm.verts.new(c - w * larg * fr * costas), bm.verts.new(c - th * esp * fr)])
    bico = bm.verts.new(t)
    for a0, a1 in zip(anéis, anéis[1:]):
        for k in range(4):
            bm.faces.new((a0[k], a0[(k + 1) % 4], a1[(k + 1) % 4], a1[k]))
    for k in range(4):
        bm.faces.new((anéis[-1][k], anéis[-1][(k + 1) % 4], bico))
    bm.faces.new(list(reversed(anéis[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    O.anexar(no_, bm, PELE, fn, smooth=False)


def osso_fn(base, topo):
    return IA.ponta_fn(base, topo, de=0.35, r=0.8, rn=0.1)


def anéis_r(base, picos, alto=0.16, larg=0.035):
    """O raio de um segmento com os anéis saltados nos pontos `picos` (0 a 1)."""
    def rf(u):
        r = base(u)
        for p in picos:
            r *= 1.0 + alto * math.exp(-((u - p) / larg) ** 2)
        return r
    return rf


def anel(no_, seg_pts, r_, sem, larg=0.06):
    """A junta saltada: o anel facetado mais grosso que o segmento, com as manchas âmbar e vermelhas."""
    IA.tubo(no_, seg_pts, lambda u: r_ * (1.0 + 0.12 * math.sin(math.pi * u)), PELE, mancha_fn(sem, 0.75), n=5, lados=7,
            smooth=False)


def garras(no_, p, d, cima, comp, sem):
    """As duas unhas em gancho na ponta da pata (de agulha), viradas para a frente e para baixo."""
    d, cima = V(d).normalized(), V(cima).normalized()
    lado = d.cross(cima).normalized()
    for s_ in (-1, 1):
        b = V(p) + lado * s_ * comp * 0.18 - d * comp * 0.25
        pts = [b, b + cima * comp * 0.45 + lado * s_ * comp * 0.2, b + cima * comp * 0.7 + d * comp * 0.45]
        IA.tubo(no_, pts, lambda u: comp * 0.12 * (1.0 - u) + 0.003, PELE, osso_fn(pts[0], pts[-1]), n=6, lados=5,
                ponta=True, smooth=False)


def coxa(nome, L, r0, r1, sem):
    """O fêmur: facetado, grosso no quadril, a quilha de farpas, e o anel da junta grande no joelho."""
    co = O.no(nome)
    base = lambda u: (r0 + (r1 - r0) * u) * (1.0 + 0.2 * math.sin(math.pi * min(1.0, u * 1.6)) * (1.0 - u))  # noqa
    pts = [V((0.0, 0.04 * L * math.sin(math.pi * u), L * u)) for u in (0.0, 0.25, 0.5, 0.75, 1.0)]
    IA.tubo(co, pts, anéis_r(base, (0.1,)), PELE, perna_fn(L, sem, n=3.0, osso_de=2.0, juntas=(0.0,)), n=20, lados=6,
            secao=(0.75, 1.2), smooth=False)
    for k, u in enumerate((0.35, 0.6)):  # as farpas de cima, deitadas para trás
        y = 0.04 * L * math.sin(math.pi * u) + base(u) * 0.62
        b, tp = (0.0, y, L * u), (0.0, y + r0 * 0.8, L * u - r0 * 0.9)
        faca(co, b, tp, (0, 0, 1), r0 * 0.4, r0 * 0.1, casco_alien(sem + k), sem=sem + k)
    anel(co, [(0.0, 0.0, L * 0.86), (0.0, 0.0, L * 0.93), (0.0, 0.0, L)], r1 * 1.35, sem + 3)
    O.bolha(co, V((0.0, 0.0, L)), (r1 * 1.3, r1 * 1.2, r1 * 1.1), PELE, casco_alien(sem + 5), sub=1, ruido=0.12,
            sem=sem)
    return co


def canela(nome, L, r0, sem):
    """A pata de agulha: o pedaço de cima, a junta falsa com o anel e a dobra (a terceira junta), o de baixo fino e
    comprido como agulha, mais um anel, e as duas unhas em gancho na ponta."""
    ca = O.no(nome)
    j, dobra = 0.42, 0.08 * L
    pts1 = [V((0.0, dobra * u / j, L * u)) for u in (0.0, j * 0.5, j)]
    IA.tubo(ca, pts1, lambda u: r0 * (1.0 - 0.2 * u), PELE, perna_fn(L, sem, n=4.0, osso_de=2.0, juntas=(0.0,)), n=12,
            lados=6, secao=(0.8, 1.15), smooth=False)
    jp = V((0.0, dobra, L * j))
    anel(ca, [jp - V((0, dobra * 0.12, L * 0.05)), jp, jp + V((0, -dobra * 0.1, L * 0.05))], r0 * 1.15, sem + 2)
    meio = V((0.0, dobra * 0.45, L * 0.74))
    pts2 = [jp, meio, V((0.0, 0.0, L))]
    IA.tubo(ca, pts2, lambda u: r0 * 0.6 * (1.0 - 0.75 * u) + 0.004, PELE, perna_fn(L, sem + 1, n=5.0, osso_de=0.9,
                                                                                    juntas=(j, 0.74)),
            n=14, lados=6, secao=(1.0, 1.0), smooth=False)
    anel(ca, [meio - V((0, 0, L * 0.03)), meio, meio + V((0, 0, L * 0.03))], r0 * 0.55, sem + 4)
    garras(ca, (0.0, 0.0, L * 0.98), (0, 0, 1), (0, 1, 0), r0 * 2.2, sem + 6)
    return ca


def braco(L, r, sem):
    """O braço da foice, que sai das costas: facetado, a quilha de farpas e o cotovelo saltado."""
    br = O.no("braco")
    base = lambda u: r * (1.0 - 0.15 * u) * (1.0 + 0.18 * math.sin(math.pi * u))  # noqa
    pts = [V((0.0, 0.04 * L * math.sin(math.pi * u), L * u)) for u in (0.0, 0.5, 1.0)]
    IA.tubo(br, pts, base, PELE, perna_fn(L, sem, n=2.0, osso_de=2.0, juntas=(0.0,)), n=14, lados=6, secao=(0.8, 1.15),
            smooth=False)
    for k, u in enumerate((0.4, 0.7)):
        y = base(u) * 0.62
        b, tp = (0.0, y, L * u), (0.0, y + r * 1.0, L * u - r * 0.9)
        faca(br, b, tp, (0, 0, 1), r * 0.45, r * 0.11, casco_alien(sem + k), sem=sem + k)
    anel(br, [(0.0, 0.0, L * 0.84), (0.0, 0.0, L * 0.92), (0.0, 0.0, L)], r * 1.3, sem + 3)
    O.bolha(br, V((0.0, 0.0, L)), (r * 1.3, r * 1.25, r * 1.1), PELE, casco_alien(sem + 4), sub=1, ruido=0.12, sem=sem)
    return br


def foice(L, r, sem):
    """A foice raptorial: a lâmina larga de lado que cai em gancho, a serra de dentes de osso por dentro (maiores
    perto da ponta) e o esporão na base."""
    fo = O.no("foice")
    sg = IA.segmento(fo, L, r, 0.006, PELE, perna_fn(L, sem, n=3.0, osso_de=0.7, juntas=(0.0,)), arco=0.05,
                     secao=(2.2, 0.42), bojo=0.14, ponta=True, n=18, lados=6, desce=0.42, smooth=False)
    IA.serra(fo, sg, 10, r * 1.2, r * 0.24, PELE, de=0.15, ate=0.9, para=(0, -1.0, 0.25), sem=sem + 4,
             fn=osso_fn((0, 0, 0), (0, 0, L)))
    b = sg.borda(0.05, (0, -1))
    faca(fo, b, b + V((0.0, -r * 1.6, r * 0.8)), (0, 0, 1), r * 0.5, r * 0.12, osso_fn(b, b + V((0, -r, 0))),
         sem=sem + 20)
    return fo


def maxila(no_, z0, y0, comp, larg, sem):
    """A maxila de cima (a maior das duas, a assimetria): a lâmina larga e chata que sai da cabeça para a frente e cai
    em gancho, com as duas fileiras de dentes por baixo."""
    pts = [V((0.0, y0, z0)), V((0.0, y0 + 0.02, z0 + comp * 0.4)), V((0.0, y0 - 0.03, z0 + comp * 0.78)),
           V((0.0, y0 - comp * 0.3, z0 + comp))]
    cs = O.catmull(pts, 16)
    IA.tubo(no_, pts, lambda u: larg * (1.0 - u) ** 0.7 + 0.006, PELE, mancha_fn(sem, 0.55), n=16, lados=6,
            secao=(0.42, 1.0), ponta=True, smooth=False)
    for k in range(7):
        q = cs[2 + k * 2]
        u = k / 6.0
        r_ = larg * (1.0 - (2 + k * 2) / 16.0) ** 0.7
        for s_ in (-1, 1):
            b = q + V((s_ * r_ * 0.75, -r_ * 0.3, 0.0))
            tp = b + V((s_ * r_ * 0.1, -larg * (0.55 + 0.35 * math.sin(math.pi * u)), larg * 0.1))
            IA.espinho(no_, b, tp, larg * 0.11, PELE, osso_fn(b, tp), sem=sem + k * 2 + s_, lados=4)


def mandibula(nome, s, comp, larg, sem):
    """A mandíbula de baixo (metade): mais curta que a maxila, sai para a frente e sobe em gancho, com os dentes
    por cima. As duas metades abrem para os lados no jogo."""
    m = O.no(nome)
    pts = [V((0.0, 0.0, 0.0)), V((s * comp * 0.12, -0.04, comp * 0.4)), V((s * comp * 0.06, 0.0, comp * 0.78)),
           V((-s * comp * 0.05, comp * 0.28, comp))]
    cs = O.catmull(pts, 14)
    IA.tubo(m, pts, lambda u: larg * (1.0 - u) ** 0.75 + 0.005, PELE, mancha_fn(sem, 0.55), n=14, lados=6,
            secao=(0.55, 1.0), ponta=True, smooth=False)
    for k in range(5):
        q = cs[3 + k * 2]
        r_ = larg * (1.0 - (3 + k * 2) / 14.0) ** 0.75
        b = q + V((0.0, r_ * 0.4, 0.0))
        tp = b + V((-s * r_ * 0.3, larg * (0.5 + 0.3 * math.sin(math.pi * k / 4)), larg * 0.05))
        IA.espinho(m, b, tp, larg * 0.12, PELE, osso_fn(b, tp), sem=sem + k, lados=4)
    return m


def cauda(no_, pts, r0, sem, n=9):
    """A cauda segmentada que sobe atrás: `n` anéis de casco que encaixam um no outro (a boca de cada um mais
    larga), a brasa nas juntas, a farpa de cada segmento para trás e o ferrão curvo na ponta."""
    cs = O.catmull([V(p) for p in pts], n * 4 + 1)
    for i in range(n):
        a, m_, b = cs[i * 4], cs[i * 4 + 2], cs[i * 4 + 4]
        u = i / n
        r_ = r0 * (1.0 - 0.62 * u)
        IA.tubo(no_, [a, m_, b + (b - m_) * 0.25], [r_ * 1.22, r_ * 1.05, r_ * 0.86], PELE, mancha_fn(sem + i, 0.6),
                n=3, lados=7, smooth=False)
        d = (b - a).normalized()
        cima = d.cross(V((1.0, 0.0, 0.0))).normalized()
        if cima.y < 0:
            cima = -cima
        q = m_ + cima * r_ * 0.95
        tp = q + cima * r_ * 1.5 - d * r_ * 1.3
        faca(no_, q, tp, d, r_ * 0.5, r_ * 0.14, lamina_fn(q, tp), sem=sem + 20 + i)
        for s_ in (-1, 1):
            q2 = m_ + V((s_ * r_ * 1.0, 0.0, 0.0))
            tp2 = q2 + V((s_ * r_ * 0.9, 0.0, 0.0)) - d * r_ * 0.9
            faca(no_, q2, tp2, d, r_ * 0.3, r_ * 0.1, lamina_fn(q2, tp2), sem=sem + 40 + i * 2 + s_)
    f0 = cs[-1]
    d = (cs[-1] - cs[-3]).normalized()
    ferrao = [f0, f0 + d * r0 * 1.6, f0 + d * r0 * 2.6 + V((0.0, -r0 * 0.6, -r0 * 0.8))]
    IA.tubo(no_, ferrao, lambda u: r0 * 0.4 * (1.0 - u) + 0.004, PELE, osso_fn(ferrao[0], ferrao[-1]), n=10, lados=6,
            ponta=True, smooth=False)


def trilobita(no_, pf, cortes, sem):
    """A carapaça segmentada: as chapas pelos `cortes`, curtas e em degrau, e as pontas laterais de cada segmento
    (as pleuras) para fora e para trás."""
    A.carapaca(no_, pf, cortes, sem, degrau=0.05, esp=0.035, fenda=0.026, m=9, fresta=False)
    for k, (za, zb) in enumerate(zip(cortes, cortes[1:])):
        z = zb + (za - zb) * 0.25
        for s_ in (-1, 1):
            q = pf.ponto(z, s_ * R(pf.tmax - 6.0))
            tp = q + V((s_ * 0.12, -0.05, -0.12))
            faca(no_, q, tp, (0, -0.3, 1), 0.045, 0.016, lamina_fn(q, tp), sem=sem + 50 + k * 2 + s_)


# ================================================================ o bicho (pelo rascunho dele)

ESQ = {"escala": 1.0, "altura": 0.78, "raio": 0.6, "voa": False, "cabeca": [0.0, -0.04, 0.48],
       "abdomen": [0.0, 0.04, -0.3], "mandibulas": [[0.1, -0.2, 0.92], [-0.1, -0.2, 0.92]],
       "pernas": [
           {"par": 0, "quadril": [0.22, -0.14, 0.24], "l1": 0.95, "l2": 1.25, "pe": [1.1, -0.78, 1.0], "polo": [0.3, 1.0, 0.25]},
           {"par": 1, "quadril": [0.22, -0.12, -0.2], "l1": 1.0, "l2": 1.3, "pe": [1.1, -0.78, -1.05], "polo": [0.3, 1.0, -0.25]}],
       "bracos": {"ombro": [0.18, 0.2, 0.12], "l1": 0.72, "l2": 1.0, "guarda": [0.32, 1.25, 0.78],
                  "golpe": [0.15, -0.7, 1.5], "erguida": [0.42, 1.5, 0.45], "polo": [0.3, 1.0, -1.0]}}


def rastejador():
    esq = dict(ESQ)
    pc = {}
    t = O.no("torax")
    A.miolo(t, [(0, -0.1, 0.48), (0, -0.06, 0.1), (0, -0.03, -0.3)], lambda u: 0.17 + 0.05 * math.sin(math.pi * u),
            (0.75, 1.3), 1)
    PT = A.Perfil([(0.52, 0.27, 0.14, -0.04), (0.3, 0.42, 0.24, 0.0), (0.0, 0.47, 0.28, 0.04), (-0.32, 0.44, 0.26, 0.05)],
                  p=1.5, crista=0.04, tmax=114.0)
    trilobita(t, PT, [0.52, 0.34, 0.16, -0.02, -0.18, -0.32], 1)
    A.barriga(t, [(0.42, -0.3, 0.2, 0.1, 0.24, 0.12, -0.12)], 40)
    pc["torax"] = t

    ab = O.no("abdomen")
    A.miolo(ab, [(0, -0.02, -0.28), (0, 0.02, -0.6), (0, 0.06, -0.88)], lambda u: 0.19 * (1.0 - 0.45 * u) + 0.03,
            (0.75, 1.25), 2)
    PA = A.Perfil([(-0.27, 0.43, 0.26, 0.05), (-0.55, 0.38, 0.24, 0.07), (-0.8, 0.27, 0.19, 0.09),
                   (-0.98, 0.16, 0.13, 0.11)], p=1.5, crista=0.04, tmax=114.0)
    trilobita(ab, PA, [-0.27, -0.42, -0.57, -0.72, -0.86, -0.98], 5)
    cauda(ab, [(0.0, 0.1, -0.92), (0.0, 0.26, -1.16), (0.0, 0.52, -1.38), (0.0, 0.8, -1.54), (0.0, 1.04, -1.7),
               (0.0, 1.16, -1.9)], 0.15, 60)
    A.pivo(ab, esq["abdomen"])
    pc["abdomen"] = ab

    c = O.no("cabeca")
    # sem olhos: o crânio em cunha comprida, em chapas
    PC = A.Perfil([(0.98, 0.15, 0.08, -0.08), (0.8, 0.29, 0.15, -0.04), (0.6, 0.32, 0.18, -0.02),
                   (0.44, 0.29, 0.17, -0.02)], p=1.45, crista=0.035, tmax=120.0)
    A.miolo(c, [(0, -0.1, 0.46), (0, -0.12, 0.72), (0, -0.14, 0.92)], lambda u: 0.13 * (1.0 - 0.35 * u), (0.7, 1.2), 3)
    A.carapaca(c, PC, [0.98, 0.8, 0.62, 0.44], 7, degrau=0.03, esp=0.03, fenda=0.02, m=9, fresta=False)
    maxila(c, 0.9, -0.08, 0.82, 0.15, 90)
    A.pivo(c, esq["cabeca"])
    pc["cabeca"] = c
    pc["mandibula_e"] = mandibula("mandibula_e", 1, 0.62, 0.1, 100)
    pc["mandibula_d"] = mandibula("mandibula_d", -1, 0.62, 0.1, 110)
    for p in esq["pernas"]:
        k = p["par"]
        pc["coxa_%d" % k] = coxa("coxa_%d" % k, p["l1"], 0.085, 0.06, 10 * k + 120)
        pc["canela_%d" % k] = canela("canela_%d" % k, p["l2"], 0.06, 10 * k + 140)
    b = esq["bracos"]
    pc["braco"] = braco(b["l1"], 0.075, 160)
    pc["foice"] = foice(b["l2"], 0.1, 170)
    return pc, esq


A.ESPECIES["rastejador2"] = rastejador
A.ALVO["rastejador2"] = {"torax": 2600, "abdomen": 3200, "cabeca": 1000, "mandibula": 600, "coxa": 700, "canela": 800,
                         "braco": 500, "foice": 700}
A.TAMANHO["rastejador2"] = 1.3


# ================================================================ as fotos

def cena():
    sc = A.cena("deserto")
    p = bpy.data.materials["couraca"].node_tree.nodes["Principled BSDF"]
    p.inputs["Coat Weight"].default_value = 0.45  # a quitina molhada
    p.inputs["Coat Roughness"].default_value = 0.12
    return sc


def vistas():
    esp = "rastejador2"
    os.makedirs(SAIDA, exist_ok=True)
    K.limpar_cena()
    sc = cena()
    obs, esq, total = A.construir_foto(esp)
    s = A.escala_jogo(esp, esq)
    print("ESTUDO: %d triângulos vivos, escala %.2f" % (total, s))
    v = A.por(obs, esq, 0.0, 0.0, R(-30), s, boca=0.6, erguer=0.0, levanta=0.1)
    alto = (esq["altura"] + 0.5) * s
    d = 4.0 * s
    fotos = [("heroi", (d * 0.85, alto + d * 0.3, d * 0.95), (0.0, alto * 0.62, 0.3 * s), 32.0),
             ("lado", (d * 1.55, alto * 0.75, -d * 0.1), (0.0, alto * 0.6, 0.15 * s), 30.0),
             ("frente", (-d * 0.15, alto * 0.55, d * 1.45), (0.0, alto * 0.55, 0.0), 30.0),
             ("tras", (-d * 0.9, alto + d * 0.35, -d * 0.9), (0.0, alto * 0.6, 0.0), 32.0),
             ("cima", (d * 0.1, d * 1.9, d * 0.35), (0.0, alto * 0.4, 0.0), 30.0),
             ("perto", (d * 0.42, alto * 0.95, d * 0.58), (0.0, alto * 0.55, 0.45 * s), 30.0)]
    for nome, de, para, lente in fotos:
        IA.camera(sc, de, para, lente)
        IA.render(sc, nome)
    for o in v:
        bpy.data.objects.remove(o)
    # a horda vindo para a sonda, pela câmera alta de trás dela (como no jogo)
    IA.sonda(0.0, 0.0, 0.0)
    rnd = random.Random(5)
    vis = []
    for k in range(11):
        x = rnd.uniform(-5.5, 5.5)
        z = -4.5 - k * 1.1 + rnd.uniform(-0.8, 0.8)
        vis += A.por(obs, esq, x, z, R(rnd.uniform(-25.0, 25.0)), s * rnd.uniform(0.92, 1.08), boca=0.5,
                     erguer=rnd.choice((0.0, 0.0, 0.6)), andando=True)
    IA.camera(sc, (0.0, 4.6, 6.8), (0.0, 1.3, -7.5), 30.0)
    IA.render(sc, "horda")
    for o in vis:
        bpy.data.objects.remove(o)


def folha():
    import subprocess
    nomes = [("heroi", "de três quartos"), ("perto", "as pinças e a foice, de perto"), ("lado", "de lado"),
             ("frente", "de frente"), ("tras", "de trás"), ("cima", "de cima"), ("horda", "a horda vindo para a sonda")]
    h = ["<html><head><meta charset='utf-8'><style>body{margin:0;background:#16191e;color:#e8e4da;font-family:"
         "-apple-system,Helvetica,Arial,sans-serif}h1{font-size:30px;margin:20px 26px 4px}.s{color:#a8acb3;"
         "font-size:16px;margin:0 26px 12px;max-width:1900px;line-height:1.45}.g{display:flex;flex-wrap:wrap;gap:8px;"
         "margin:0 26px}.f{position:relative}.f img{width:970px;display:block;border-radius:6px}.f b{position:absolute;"
         "left:10px;bottom:8px;font-size:17px;text-shadow:0 1px 3px #000}</style></head><body>"
         "<h1>O rastejador pelo rascunho dele: o estudo em alta</h1><div class='s'>A carapaça segmentada tipo "
         "trilobita, com as pontas dos segmentos para fora; a cauda de nove anéis com farpas, que sobe atrás e acaba "
         "em ferrão. Sem olhos: a maxila de cima grande, que cai em gancho, e a de baixo em duas metades que sobem, "
         "todas com dentes. As duas foices raptoriais nas costas, erguidas. As quatro patas de agulha, com as juntas "
         "saltadas e as duas unhas na ponta. Preto molhado com as manchas âmbar e vermelhas.</div>"
         "<div class='g'>"]
    for n, rot in nomes:
        h.append("<div class='f'><img src='%s.png'><b>%s</b></div>" % (n, rot))
    h.append("</div></body></html>")
    caminho = os.path.join(SAIDA, "folha.html")
    with open(caminho, "w") as f:
        f.write("".join(h))
    png = os.path.join(SAIDA, "folha.png")
    subprocess.run(["/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", "--headless=new", "--disable-gpu",
                    "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files",
                    "--screenshot=" + png, "--window-size=2000,%d" % (130 + 4 * 555), "file://" + caminho], check=True,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(caminho)
    print("FOLHA", png)


if __name__ == "__main__" and ARGS and ARGS[0] == "estudo":
    vistas()
    folha()
