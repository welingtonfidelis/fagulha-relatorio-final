# O robô do jogador redesenhado (doc §136): a Unidade Exploradora Bípede RECON-01, do rascunho dele "redesign
# adulto" (docs/rascunhos/robo_recon01_dele.jpg e as quatro vistas em robo_recon01_vistas_dele.jpg). Sem o rosto de
# criança: a cabeça é um módulo de sensores comprido com as lentes do LiDAR; o chassi blindado de placas com as
# faixas laranja e azul; ombreiras grandes; braços de garra; pernas com os amortecedores à mostra atrás; pés de
# dois dedos; a mochila de suporte com as grades, as células, as bolsas, as antenas e as mangueiras. Branco gasto
# com poeira laranja (a poeira é do jogo, no shader `robo_recon.gdshader`).
#
#   blender -b --factory-startup -P tools/robo_recon.py -- exportar assets/robo/recon.glb
#   blender -b --factory-startup -P tools/robo_recon.py -- previa /caminho/folha.png
#
# Mesmas juntas do robô de antes (`assets/vale/robo_v2.glb`), com os mesmos nomes e a mesma árvore, para o
# `ArmaduraVisual` animar igual (andar, mirar, a luva que torce, os dedos que fecham, as armas do punho e as peças
# das melhorias):
#   raiz > quadrilE/D > joelhoE/D > jarreteE/D > tornozeloE/D (o jarrete é da perna de lobo, doc §137)
#   raiz > tronco > cabeca, costas (> podE/D, aletaE/D > aletaE0..2), ombroE/D > cotoveloE/D > luvaE/D >
#          punhoE/D > dedosE/D; luvaE/D > bocaE/D
# Cada junta é um nó vazio; a malha dela é a filha `casco_<junta>`, com a origem na junta. As malhas com nome que o
# jogo procura: chama_pe e brasa_pe (o jato dos pés), chama_estab e brasa_estab (os das costas). A antena é o
# mastro da mochila.
#
# Coordenadas do modelo do jogo (y para cima, a FRENTE EM +Z, como o robo_v2; o jogo vira o modelo), com o lado
# esquerdo dele (E) em +X. Em metros; a cabeça acaba em 1,20 m (o robô de antes tinha 1,22 com a antena).
# Materiais por família, como os do robo_v2 (o jogo troca pelos dele): placa_clara, placa_escura, placa_cinza,
# laranja, detalhe (o azul), vidro, lente, calor, chama, borracha e aco.
import math
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import pecas3d  # noqa: E402
from pecas3d import G2B, R, V, Peca, caixa, casca, cilindro, esfera, viga  # noqa: E402

pecas3d.MATS[:] = ["placa_clara", "placa_escura", "placa_cinza", "laranja", "detalhe", "vidro", "lente", "calor",
                   "chama", "borracha", "aco"]
CLARA, ESCURA, CINZA, LARANJA, AZUL, VIDRO, LENTE, CALOR, CHAMA, BORRACHA, ACO = range(11)
pecas3d.CORES.update({
    "placa_clara": ((0.86, 0.83, 0.76), 0.1, 0.55, 0.0),
    "placa_escura": ((0.2, 0.205, 0.22), 0.55, 0.45, 0.0),
    "placa_cinza": ((0.53, 0.54, 0.56), 0.4, 0.5, 0.0),
    "laranja": ((0.93, 0.48, 0.14), 0.1, 0.55, 0.0),
    "detalhe": ((0.3, 0.45, 0.72), 0.1, 0.5, 0.0),
    "vidro": ((0.03, 0.035, 0.04), 0.3, 0.12, 0.0),
    "lente": ((0.5, 0.85, 1.0), 0.0, 0.3, 1.2),
    "calor": ((1.0, 0.42, 0.1), 0.0, 0.4, 2.0),
    "chama": ((1.0, 0.5, 0.18), 0.0, 0.4, 7.0),
    "borracha": ((0.07, 0.07, 0.075), 0.0, 0.9, 0.0),
    "aco": ((0.68, 0.69, 0.71), 0.9, 0.3, 0.0),
})

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])
LADOS = ((1, "E"), (-1, "D"))


def X(s, x, y, z):
    """Um ponto do lado `s` (1 esquerdo, -1 direito): o x espelha."""
    return V(s * x, y, z)


# ---------------------------------------------------------------- as juntas (lado esquerdo; o direito espelha x)
JUNTAS = {}  # nome -> (posição, mãe)


def junta(nome, pos, mae=None):
    JUNTAS[nome] = (V(*pos), mae)


QUADRIL = V(0.13, 0.615, 0.0)  # as juntas da perna esquerda
JOELHO = V(0.142, 0.392, 0.108)
TORNOZELO = V(0.142, 0.085, 0.0)
# o jarrete: a placa de baixo, paralela à coxa (do quadril ao joelho), com 0,215 m
JARRETE = TORNOZELO + V(0, JOELHO.y - QUADRIL.y, JOELHO.z - QUADRIL.z).normalized() * -0.215
JARRETE.x = 0.142

junta("raiz", (0, 0.64, 0))
junta("tronco", (0, 0.715, 0), "raiz")
junta("cabeca", (0, 1.03, 0.0), "tronco")
junta("costas", (0, 0.92, -0.15), "tronco")
for s, l in LADOS:
    # a perna de lobo (doc §137): o joelho à frente, o jarrete alto atrás e o tornozelo embaixo do quadril; a placa
    # do jarrete ao tornozelo é paralela à coxa (o jogo dobra as duas juntas juntas, como um pantógrafo)
    junta("quadril" + l, (s * 0.13, 0.615, 0.0), "raiz")
    junta("joelho" + l, (s * JOELHO.x, JOELHO.y, JOELHO.z), "quadril" + l)
    junta("jarrete" + l, (s * JARRETE.x, JARRETE.y, JARRETE.z), "joelho" + l)
    junta("tornozelo" + l, (s * TORNOZELO.x, TORNOZELO.y, TORNOZELO.z), "jarrete" + l)
    junta("ombro" + l, (s * 0.225, 0.935, -0.015), "tronco")
    junta("cotovelo" + l, (s * 0.245, 0.74, -0.015), "ombro" + l)
    junta("luva" + l, (s * 0.27, 0.715, -0.015), "cotovelo" + l)
    junta("punho" + l, (s * 0.275, 0.535, -0.01), "luva" + l)
    junta("dedos" + l, (s * 0.279, 0.468, 0.0), "punho" + l)
    # a boca do tiro: o mesmo lugar em relação ao punho que no robo_v2 (na frente da luva reta)
    junta("boca" + l, (s * 0.272, 0.52, 0.072), "luva" + l)
    junta("pod" + l, (s * 0.1, 0.79, -0.22), "costas")
    junta("aleta" + l, (s * 0.142, 1.07, -0.205), "costas")
    for i in range(3):
        junta("aleta%s%d" % (l, i), (s * 0.142, 1.07, -0.205), "aleta" + l)

PECAS = {}  # nome da junta -> Peca da malha dela
EXTRAS = []  # (Peca, junta mãe): as malhas com nome (jatos, antena)


def malha(nome_junta):
    if nome_junta not in PECAS:
        PECAS[nome_junta] = Peca("casco_" + nome_junta, JUNTAS[nome_junta][0])
    return PECAS[nome_junta]


def extra(nome, nome_junta):
    pc = Peca(nome, JUNTAS[nome_junta][0])
    EXTRAS.append((pc, nome_junta))
    return pc


# ---------------------------------------------------------------- ajudas: planos, faixas, mangueiras, lentes
class Plano:
    """Um plano de uma face: `o` no meio, `u` para a direita de quem olha de fora, `v` para cima; `n` sai da face."""

    def __init__(self, o, u, v):
        self.o = Vector(o)
        self.u = Vector(u).normalized()
        v = Vector(v)
        self.v = (v - self.u * v.dot(self.u)).normalized()
        self.n = self.u.cross(self.v)

    def p(self, x, y, h=0.0):
        return self.o + self.u * x + self.v * y + self.n * h


def placa(pc, pl, pts, mat, esp=0.004, base=0.0, k=0.0):
    """Um polígono convexo (em u, v) saltado da face: de `base` a `base + esp` para fora."""
    casca(pc, [pl.p(x, y, base) for x, y in pts] + [pl.p(x, y, base + esp) for x, y in pts], mat, k)


def retangulo(u0, v0, u1, v1):
    return [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]


def faixa(pc, pl, a, b, larg, mat, esp=0.0025, base=0.0):
    """Uma faixa pintada de `a` a `b` (em u, v), com as pontas cortadas na vertical e `larg` de altura."""
    (ua, va), (ub, vb) = a, b
    h = larg * 0.5
    placa(pc, pl, [(ua, va - h), (ub, vb - h), (ub, vb + h), (ua, va + h)], mat, esp, base)


def linhas(pc, pl, u0, u1, v0, n, passo, mat=ESCURA, esp=0.002, larg=0.004, base=0.0):
    """Os riscos de painel (o "≡" do rascunho): `n` traços de u0 a u1, descendo de `v0`."""
    for i in range(n):
        y = v0 - i * passo
        placa(pc, pl, retangulo(u0, y - larg * 0.5, u1, y + larg * 0.5), mat, esp, base)


def grade(pc, pl, u0, v0, u1, v1, n, base=0.0):
    """Uma grade de ventilação: o fundo escuro afundado e `n` lâminas deitadas."""
    placa(pc, pl, retangulo(u0, v0, u1, v1), ESCURA, 0.004, base - 0.002)
    placa(pc, pl, retangulo(u0 - 0.004, v0 - 0.004, u1 + 0.004, v1 + 0.004), CINZA, 0.002, base - 0.002)
    alto = (v1 - v0) / n
    for i in range(n):
        y = v0 + (i + 0.5) * alto
        placa(pc, pl, retangulo(u0 + 0.002, y - alto * 0.22, u1 - 0.002, y + alto * 0.22), CINZA, 0.005, base)


def parafuso(pc, pl, u, v, r=0.006, base=0.0):
    cilindro(pc, pl.p(u, v, base - 0.002), pl.p(u, v, base + 0.004), r, CINZA, 8)


def _catmull(pts, n):
    """`n` pontos ao longo da curva que passa por `pts`."""
    pts = [Vector(p) for p in pts]
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    seg = len(pts) - 1
    saida = []
    for i in range(n):
        t = i / (n - 1) * seg
        k = min(int(t), seg - 1)
        u = t - k
        p0, p1, p2, p3 = ext[k], ext[k + 1], ext[k + 2], ext[k + 3]
        saida.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u +
                            (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u))
    return saida


def mangueira(pc, pts, r, mat=BORRACHA, lados=8, passo=0.011, gomos=True):
    """Uma mangueira sanfonada pela curva que passa por `pts`: anéis de raio cheio e fino se alternando."""
    comp = sum((Vector(pts[i + 1]) - Vector(pts[i])).length for i in range(len(pts) - 1))
    n = max(4, int(comp / passo) + 1)
    cs = _catmull(pts, n)
    t = bmesh.new()
    aneis = []
    normal = None
    for i, c in enumerate(cs):
        d = (cs[min(i + 1, n - 1)] - cs[max(i - 1, 0)]).normalized()
        if normal is None:
            normal = d.orthogonal().normalized()
        normal = (normal - d * normal.dot(d)).normalized()
        b = d.cross(normal)
        rr = r * (0.8 if gomos and i % 2 else 1.0)
        aneis.append([t.verts.new(c + (normal * math.cos(j * math.tau / lados) + b * math.sin(j * math.tau / lados)) * rr)
                      for j in range(lados)])
    for i in range(n - 1):
        for j in range(lados):
            j2 = (j + 1) % lados
            f = t.faces.new([aneis[i][j], aneis[i][j2], aneis[i + 1][j2], aneis[i + 1][j]])
            f.material_index = mat
            f.smooth = True
    for anel in (aneis[0], aneis[-1]):
        f = t.faces.new(anel)
        f.material_index = mat
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    pc.anexar(t)


def lente(pc, c, d, r):
    """Uma lente de câmera em `c` olhando para `d`: o tubo escuro, o aro, o vidro e o brilho no meio."""
    c = Vector(c)
    d = Vector(d).normalized()
    cilindro(pc, c - d * 0.012, c + d * 0.012, r * 1.28, ESCURA, 20)
    cilindro(pc, c + d * 0.006, c + d * 0.011, r * 1.36, ESCURA, 20)
    cilindro(pc, c + d * 0.012, c + d * 0.0145, r, VIDRO, 20)
    cilindro(pc, c + d * 0.0145, c + d * 0.0152, r * 0.3, LENTE, 12)


def girar_z(v, graus):
    a = R(graus)
    return Vector((v.x * math.cos(a) - v.y * math.sin(a), v.x * math.sin(a) + v.y * math.cos(a), v.z))


# ---------------------------------------------------------------- a bacia
def bacia():
    pc = malha("raiz")
    caixa(pc, (0, 0.625, -0.005), (0.2, 0.1, 0.17), ESCURA, k=0.02)
    # o cinto e a placa da frente, pendurada
    caixa(pc, (0, 0.668, 0.0), (0.22, 0.04, 0.2), CLARA, k=0.012)
    casca(pc, [V(sx * 0.06, 0.66, z) for sx in (-1, 1) for z in (0.05, 0.102)] +
          [V(sx * 0.05, 0.505, z) for sx in (-1, 1) for z in (0.045, 0.086)], CLARA, k=0.01)
    pl = Plano((0, 0.585, 0.094), (1, 0, 0), (0, 0.155, 0.016))
    placa(pc, pl, retangulo(-0.022, 0.04, 0.022, 0.05), ESCURA, 0.003)
    placa(pc, pl, retangulo(-0.038, -0.07, 0.038, 0.005), CINZA, 0.004, k=0.002)
    for u in (-0.03, 0.03):
        parafuso(pc, pl, u, 0.022, 0.0045)
    # atrás: a placa de baixo das costas
    casca(pc, [V(sx * 0.1, 0.70, z) for sx in (-1, 1) for z in (-0.08, -0.112)] +
          [V(sx * 0.075, 0.53, z) for sx in (-1, 1) for z in (-0.07, -0.1)], CLARA, k=0.012)
    pt = Plano((0, 0.61, -0.106), (-1, 0, 0), (0, 0.17, -0.012))
    placa(pc, pt, retangulo(-0.05, -0.06, 0.05, 0.03), CINZA, 0.004, k=0.002)
    # os encaixes escuros das coxas
    for s, _ in LADOS:
        cilindro(pc, X(s, 0.05, 0.615, 0), X(s, 0.075, 0.615, 0), 0.055, ESCURA, 20)
        for i in range(3):
            x = 0.055 + i * 0.008
            cilindro(pc, X(s, x, 0.615, 0), X(s, x + 0.004, 0.615, 0), 0.06, ESCURA, 20)


# ---------------------------------------------------------------- as pernas
def face(a, b, h0, h1, u, lado=1.0):
    """O plano da face de uma viga de `a` (em cima) a `b` (embaixo), de altura `h0` a `h1` no eixo que não é `u`:
    `lado` 1 a face da frente (para onde a viga olha com u para a direita), -1 a de trás. v sobe pela viga."""
    a, b, u = Vector(a), Vector(b), Vector(u)
    n = u.cross((a - b).normalized())
    pa, pb = a + n * (h0 * 0.5 * lado), b + n * (h1 * 0.5 * lado)
    return Plano((pa + pb) * 0.5, u * lado, pa - pb)


def pernas():
    for s, l in LADOS:
        # a junta redonda do quadril, do lado de fora (o disco escuro grande do rascunho)
        q = malha("quadril" + l)
        cilindro(q, X(s, 0.06, 0.615, 0.0), X(s, 0.2, 0.615, 0.0), 0.05, ESCURA, 22)
        cilindro(q, X(s, 0.2, 0.615, 0.0), X(s, 0.208, 0.615, 0.0), 0.034, CINZA, 18)
        cilindro(q, X(s, 0.2, 0.615, 0.0), X(s, 0.212, 0.615, 0.0), 0.012, ESCURA, 10)
        # a coxa: a placa branca grande, do quadril até o joelho, mais estreita embaixo; a faixa laranja na da
        # esquerda, os riscos atrás e o pistão de trás
        cima = X(s, 0.142, 0.66, -0.024)
        baixo = X(s, JOELHO.x, JOELHO.y + 0.03, JOELHO.z - 0.015)
        viga(q, cima, baixo, (0.104, 0.118), (0.086, 0.096), CLARA, (1, 0, 0), k=0.02)
        pf = face(cima, baixo, 0.118, 0.096, (1, 0, 0))
        if s > 0:
            faixa(q, pf, (-0.03, -0.085), (0.04, -0.005), 0.028, LARANJA)
            faixa(q, pf, (-0.004, -0.095), (0.04, -0.045), 0.009, LARANJA)
        pt = face(cima, baixo, 0.118, 0.096, (1, 0, 0), -1)
        linhas(q, pt, -0.03, 0.03, 0.06, 3, 0.012)
        sobe = (cima - baixo).normalized()
        frente = Vector((1, 0, 0)).cross(sobe)
        p0 = cima - sobe * 0.06 - frente * 0.066
        cilindro(q, p0, p0 - sobe * 0.1, 0.017, ESCURA, 14)
        cilindro(q, p0 + sobe * 0.004, p0 - sobe * 0.012, 0.022, CINZA, 14)
        cilindro(q, p0 - sobe * 0.1, p0 - sobe * 0.15, 0.007, ACO, 10)
        # a joelheira laranja na frente do joelho, deitada com a coxa (a da direita com a faixa azul)
        giro = math.atan2(sobe.z, sobe.y)  # o y da caixa vai para o `sobe`
        jp = X(s, JOELHO.x, JOELHO.y, JOELHO.z) - sobe * 0.028
        caixa(q, jp + frente * 0.044, (0.098, 0.11, 0.022), ESCURA, k=0.006, giro=(giro, 0, 0))
        caixa(q, jp + frente * 0.06, (0.086, 0.096, 0.02), LARANJA, k=0.009, giro=(giro, 0, 0))
        pj = Plano(jp + frente * 0.07, (1, 0, 0), sobe)
        if s < 0:
            faixa(q, pj, (-0.034, -0.036), (0.034, 0.028), 0.024, AZUL)
            faixa(q, pj, (-0.034, -0.004), (0.008, 0.038), 0.011, AZUL)

        # joelho: a junta escura e a haste que volta até o jarrete (duas barras e o pistão no meio)
        kj = X(s, JOELHO.x, JOELHO.y, JOELHO.z)
        hj = X(s, JARRETE.x, JARRETE.y, JARRETE.z)
        j = malha("joelho" + l)
        cilindro(j, X(s, 0.088, kj.y, kj.z), X(s, 0.196, kj.y, kj.z), 0.043, ESCURA, 22)
        for x0, x1 in ((0.196, 0.205), (0.079, 0.088)):
            cilindro(j, X(s, x0, kj.y, kj.z), X(s, x1, kj.y, kj.z), 0.029, CINZA, 18)
            cilindro(j, X(s, x0, kj.y, kj.z), X(s, x1 + (0.003 if x0 > 0.1 else -0.003), kj.y, kj.z), 0.012,
                     ESCURA, 10)
        for dx in (-0.034, 0.034):
            viga(j, kj + Vector((dx, 0, 0)), hj + Vector((dx, 0, 0)), (0.016, 0.046), (0.016, 0.04), ESCURA,
                 (1, 0, 0), k=0.005)
        vai = (hj - kj).normalized()
        embaixo = Vector((0, vai.z, -vai.y))  # de lado à haste, para baixo
        if embaixo.y > 0:
            embaixo = -embaixo
        p0 = kj + vai * 0.04 + embaixo * 0.012
        cilindro(j, p0, p0 + vai * 0.1, 0.017, CINZA, 14)
        cilindro(j, p0 + vai * 0.1, hj - vai * 0.03 + embaixo * 0.012, 0.008, ACO, 10)

        # o jarrete: a junta redonda e a placa branca longa até o tornozelo (a "canela" do rascunho), com os
        # riscos na frente, o amortecedor atrás e o bloco escuro do tornozelo embaixo
        h = malha("jarrete" + l)
        cilindro(h, X(s, 0.092, hj.y, hj.z), X(s, 0.192, hj.y, hj.z), 0.038, ESCURA, 20)
        for x0, x1 in ((0.192, 0.199), (0.085, 0.092)):
            cilindro(h, X(s, x0, hj.y, hj.z), X(s, x1, hj.y, hj.z), 0.026, CINZA, 16)
        tz = X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z)
        sobe2 = (hj - tz).normalized()
        frente2 = Vector((1, 0, 0)).cross(sobe2)
        c0 = hj + sobe2 * 0.03 + frente2 * 0.012
        c1 = tz + sobe2 * 0.052 + frente2 * 0.014
        viga(h, c0, c1, (0.094, 0.068), (0.084, 0.058), CLARA, (1, 0, 0), k=0.016)
        pc = face(c0, c1, 0.068, 0.058, (1, 0, 0))
        placa(h, pc, retangulo(-0.03, 0.0, 0.03, 0.026), ESCURA, 0.003)
        linhas(h, pc, -0.024, 0.024, 0.06, 3, 0.009, CINZA, 0.0025, 0.0035, 0.003)
        a0 = hj - frente2 * 0.03 - sobe2 * 0.03
        cilindro(h, a0, a0 - sobe2 * 0.09, 0.015, ESCURA, 14)
        cilindro(h, a0, a0 - sobe2 * 0.012, 0.02, CINZA, 14)
        cilindro(h, a0 - sobe2 * 0.09, tz - frente2 * 0.03 + sobe2 * 0.02, 0.007, ACO, 10)
        caixa(h, tz + sobe2 * 0.036 + frente2 * 0.008, (0.106, 0.032, 0.07), ESCURA, k=0.007,
              giro=(math.atan2(sobe2.z, sobe2.y), 0, 0))

        # tornozelo e pé: a junta, a sola, o calcanhar, os dois dedos e o bocal do jato embaixo
        t = malha("tornozelo" + l)
        cilindro(t, X(s, 0.092, 0.085, 0.0), X(s, 0.192, 0.085, 0.0), 0.032, ESCURA, 20)
        for x0, x1 in ((0.192, 0.199), (0.085, 0.092)):
            cilindro(t, X(s, x0, 0.085, 0.0), X(s, x1, 0.085, 0.0), 0.021, CINZA, 16)
        caixa(t, X(s, 0.142, 0.009, 0.035), (0.138, 0.018, 0.255), ESCURA, k=0.006)
        casca(t, [X(s, x, 0.018, z) for x in (0.078, 0.206) for z in (-0.092, 0.0)] +
              [X(s, x, 0.064, z) for x in (0.084, 0.2) for z in (-0.075, -0.012)], CLARA, k=0.012)
        for x0, x1 in ((0.077, 0.122), (0.162, 0.207)):
            casca(t, [X(s, x, 0.018, z) for x in (x0, x1) for z in (0.0, 0.163)] +
                  [X(s, x, 0.068, 0.01) for x in (x0, x1)] + [X(s, x, 0.046, 0.15) for x in (x0, x1)],
                  CLARA, k=0.009)
        caixa(t, X(s, 0.142, 0.033, 0.07), (0.04, 0.03, 0.15), ESCURA, k=0.006)
        cilindro(t, X(s, 0.142, -0.001, 0.0), X(s, 0.142, 0.004, 0.0), 0.046, ESCURA, 18)
        b = extra("brasa_pe", "tornozelo" + l)
        cilindro(b, X(s, 0.142, -0.0015, 0.0), X(s, 0.142, 0.003, 0.0), 0.036, CALOR, 16)
        c = extra("chama_pe", "tornozelo" + l)
        cilindro(c, X(s, 0.142, 0.0, 0.0), X(s, 0.142, -0.3, 0.0), 0.045, CHAMA, 14, r2=0.0)


# ---------------------------------------------------------------- o tronco
def tronco():
    pc = malha("tronco")
    # a barriga escura de gomos e a coluna
    for i, y in enumerate((0.7, 0.725, 0.75)):
        caixa(pc, (0, y, -0.005), (0.19 - 0.02 * (i % 2), 0.018, 0.15), ESCURA, k=0.006)
    cilindro(pc, (0, 0.69, -0.02), (0, 0.78, -0.02), 0.05, CINZA, 16)
    # o peito: placas chanfradas, mais largo em cima
    aneis = ((0.745, 0.1, 0.105, -0.1), (0.83, 0.165, 0.14, -0.125), (0.965, 0.165, 0.125, -0.125),
             (1.04, 0.12, 0.075, -0.1))
    casca(pc, [V(sx * x, y, z) for y, x, zf, zt in aneis for sx in (-1, 1) for z in (zf, zt)], CLARA, k=0.02)
    # a face do meio: a placa grande com as faixas laranja e azul, as costuras e os rebites
    pa = Plano((0, 0.8975, 0.1325), (1, 0, 0), (0, 0.135, -0.015))
    placa(pc, pa, [(-0.15, -0.062), (0.15, -0.062), (0.158, -0.02), (0.158, 0.05), (0.14, 0.063), (-0.14, 0.063),
                   (-0.158, 0.05), (-0.158, -0.02)], CLARA, 0.006, k=0.003)
    for u in (-0.058, 0.058):
        placa(pc, pa, retangulo(u - 0.0015, -0.06, u + 0.0015, 0.06), ESCURA, 0.0015, 0.006)
    faixa(pc, pa, (-0.056, -0.045), (0.05, 0.042), 0.03, LARANJA, base=0.006)
    faixa(pc, pa, (0.022, -0.045), (0.13, 0.045), 0.03, AZUL, base=0.006)
    for u, v in ((-0.14, -0.048), (0.14, -0.048), (-0.142, 0.048), (0.142, 0.048), (-0.075, 0.052), (0.075, 0.052)):
        parafuso(pc, pa, u, v, 0.0045, 0.006)
    # a face de baixo: a escotilha cinza com a alça
    pb = Plano((0, 0.7875, 0.1225), (1, 0, 0), (0, 0.085, 0.035))
    placa(pc, pb, retangulo(-0.067, -0.042, 0.067, 0.04), CINZA, 0.016, k=0.006)
    placa(pc, pb, retangulo(-0.026, 0.01, 0.026, 0.024), ESCURA, 0.004, 0.016)
    for u in (-0.055, 0.055):
        for v in (-0.032, 0.03):
            parafuso(pc, pb, u, v, 0.004, 0.016)
    # a face de cima: as saídas laranja dos lados do pescoço e a gola
    pcima = Plano((0, 1.0025, 0.1), (1, 0, 0), (0, 0.075, -0.05))
    for s, _ in LADOS:
        u0, u1 = sorted((s * 0.088, s * 0.14))
        placa(pc, pcima, retangulo(u0, -0.016, u1, 0.016), LARANJA, 0.012, k=0.003)
        for i in range(3):
            placa(pc, pcima, retangulo(u0 + 0.008, -0.01 + i * 0.009, u1 - 0.008, -0.006 + i * 0.009), ESCURA,
                  0.002, 0.012)
        caixa(pc, X(s, 0.085, 1.045, -0.012), (0.04, 0.03, 0.16), CLARA, k=0.01)
    caixa(pc, (0, 1.035, -0.012), (0.13, 0.03, 0.13), ESCURA, k=0.008)
    # as portas dos lados do peito, com a mangueira que desce e volta para dentro
    for s, _ in LADOS:
        d = Vector((s * 0.6, 0, 0.8)).normalized()
        c = X(s, 0.152, 0.815, 0.11)
        cilindro(pc, c - d * 0.01, c + d * 0.012, 0.024, ESCURA, 16)
        cilindro(pc, c + d * 0.008, c + d * 0.014, 0.028, CINZA, 16)
        mangueira(pc, [c + d * 0.01, X(s, 0.172, 0.76, 0.09), X(s, 0.162, 0.718, 0.045), X(s, 0.12, 0.715, -0.01)],
                  0.014)
        # o encaixe do ombro e a placa das costas
        cilindro(pc, X(s, 0.15, 0.935, -0.015), X(s, 0.19, 0.935, -0.015), 0.05, ESCURA, 18)
    caixa(pc, (0, 0.92, -0.13), (0.2, 0.2, 0.02), CINZA, k=0.006)


# ---------------------------------------------------------------- a cabeça: o módulo de sensores
def cabeca():
    pc = malha("cabeca")
    cilindro(pc, (0, 1.015, -0.01), (0, 1.075, -0.01), 0.03, ESCURA, 14)
    for y in (1.03, 1.045, 1.06):
        cilindro(pc, (0, y, -0.01), (0, y + 0.006, -0.01), 0.036, ESCURA, 14)
    for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        mangueira(pc, [V(sx * 0.024, 1.02, sz * 0.02 - 0.01), V(sx * 0.03, 1.05, sz * 0.03 - 0.01),
                       V(sx * 0.02, 1.08, sz * 0.03 - 0.01)], 0.006, passo=0.008)
    # o bloco do meio (alto, com a lente grande e a do queixo) e os dois blocos dos lados (com uma lente cada)
    caixa(pc, (0, 1.115, 0.015), (0.094, 0.17, 0.25), CLARA, k=0.014)
    caixa(pc, (0, 1.19, -0.005), (0.104, 0.03, 0.2), CLARA, k=0.008)
    for z in (-0.06, -0.015, 0.03):
        caixa(pc, (0, 1.206, z), (0.07, 0.004, 0.012), ESCURA, k=0.0)
    pf = Plano((0, 1.105, 0.14), (1, 0, 0), (0, 1, 0))
    placa(pc, pf, retangulo(-0.04, -0.075, 0.04, 0.035), ESCURA, 0.004, k=0.002)
    placa(pc, pf, retangulo(-0.03, 0.045, 0.03, 0.06), CINZA, 0.004, k=0.001)
    lente(pc, (0, 1.105, 0.148), (0, 0, 1), 0.026)
    lente(pc, (0, 1.05, 0.148), (0, 0, 1), 0.016)
    for s, _ in LADOS:
        caixa(pc, X(s, 0.0735, 1.105, 0.0), (0.053, 0.09, 0.21), CLARA, k=0.012)
        pl = Plano(X(s, 0.0735, 1.105, 0.105), (1, 0, 0), (0, 1, 0))
        placa(pc, pl, retangulo(-0.022, -0.03, 0.022, 0.03), ESCURA, 0.004, k=0.002)
        lente(pc, X(s, 0.0735, 1.105, 0.113), (0, 0, 1), 0.017)
        # a caixinha com a alça do lado
        caixa(pc, X(s, 0.103, 1.11, -0.025), (0.012, 0.05, 0.045), CINZA, k=0.003)
        caixa(pc, X(s, 0.11, 1.11, -0.025), (0.004, 0.034, 0.008), ESCURA, k=0.0)
        # atrás: a tampa escura
        caixa(pc, X(s, 0.0735, 1.105, -0.107), (0.04, 0.06, 0.006), ESCURA, k=0.002)
    # a faixa laranja e azul do lado direito, perto da frente
    pd = Plano((-0.1, 1.105, 0.0), (0, 0, 1), (0, 1, 0))
    faixa(pc, pd, (0.005, -0.03), (0.06, 0.03), 0.026, LARANJA)
    faixa(pc, pd, (0.03, -0.03), (0.085, 0.03), 0.014, AZUL)
    # a haste curta da cabeça, para trás (não é a "antena" das melhorias, que fica na mochila)
    h = extra("haste", "cabeca")
    caixa(h, (-0.058, 1.199, -0.045), (0.02, 0.012, 0.02), ESCURA, k=0.003)
    cilindro(h, (-0.058, 1.2, -0.045), (-0.065, 1.235, -0.14), 0.0035, ACO, 8)
    esfera(h, (-0.065, 1.235, -0.14), 0.006, ESCURA, 8)


# ---------------------------------------------------------------- a mochila
def mochila():
    pc = malha("costas")
    caixa(pc, (0, 0.9475, -0.205), (0.28, 0.335, 0.135), CLARA, k=0.03)
    caixa(pc, (0, 1.12, -0.2), (0.2, 0.012, 0.11), CINZA, k=0.003)
    caixa(pc, (0, 1.155, -0.195), (0.168, 0.07, 0.1), CLARA, k=0.012)
    pt = Plano((0, 1.155, -0.245), (-1, 0, 0), (0, 1, 0))
    placa(pc, pt, retangulo(-0.06, -0.012, 0.06, 0.012), ESCURA, 0.003, k=0.001)
    for i in range(4):
        placa(pc, pt, retangulo(-0.05 + i * 0.026, -0.003, -0.034 + i * 0.026, 0.003), CINZA, 0.0015, 0.003)
    # as costas: a grade da esquerda, os riscos, as duas células com a ponta laranja, as tampas e as bolsas
    pb = Plano((0, 0.9475, -0.2725), (-1, 0, 0), (0, 1, 0))
    grade(pc, pb, -0.095, 0.0, -0.04, 0.11, 7)
    linhas(pc, pb, -0.01, 0.015, 0.07, 3, 0.012)
    for u in (0.03, 0.068):
        placa(pc, pb, retangulo(u, 0.0, u + 0.032, 0.11), ESCURA, 0.016, k=0.003)
        placa(pc, pb, [(u + 0.004, 0.07), (u + 0.028, 0.1), (u + 0.004, 0.1)], LARANJA, 0.003, 0.016)
        placa(pc, pb, retangulo(u + 0.006, 0.104, u + 0.026, 0.112), CINZA, 0.004, 0.016)
    for u0, u1 in ((-0.125, -0.005), (0.015, 0.135)):
        placa(pc, pb, retangulo(u0, -0.06, u1, -0.005), CLARA, 0.035, k=0.006)
    for s, _ in LADOS:
        caixa(pc, X(s, 0.07, 0.83, -0.29), (0.072, 0.095, 0.04), CLARA, k=0.008)
        pv = Plano(X(s, 0.07, 0.83, -0.31), (-1, 0, 0), (0, 1, 0))
        placa(pc, pv, retangulo(-0.026, 0.026, 0.026, 0.034), CINZA, 0.003)
        for su in (-1, 1):
            faixa(pc, pv, (su * 0.012, -0.002), (0.0, -0.014), 0.005, ESCURA, 0.002)
    caixa(pc, (0, 0.86, -0.285), (0.052, 0.03, 0.03), ESCURA, k=0.004)
    # os lados: a cápsula com a grade grande e as duas saídas das mangueiras
    for s, _ in LADOS:
        pl = Plano(X(s, 0.14, 0.99, -0.2), (0, 0, -s), (0, 1, 0))
        grade(pc, pl, -0.022, -0.07, 0.022, 0.07, 9)
        for z in (-0.218, -0.19):
            cilindro(pc, X(s, 0.135, 0.875, z), X(s, 0.152, 0.875, z), 0.012, ESCURA, 12)
        # as mangueiras: das saídas dos lados para a cintura, e do engate do meio, em U, para os lados
        mangueira(pc, [X(s, 0.15, 0.875, -0.218), X(s, 0.175, 0.81, -0.2), X(s, 0.165, 0.74, -0.13),
                       X(s, 0.125, 0.715, -0.07)], 0.011)
        mangueira(pc, [X(s, 0.15, 0.875, -0.19), X(s, 0.168, 0.83, -0.17), X(s, 0.15, 0.77, -0.12),
                       X(s, 0.11, 0.73, -0.085)], 0.009)
        mangueira(pc, [X(s, 0.016, 0.85, -0.29), X(s, 0.05, 0.77, -0.305), X(s, 0.12, 0.755, -0.27),
                       X(s, 0.158, 0.8, -0.215)], 0.011)
        mangueira(pc, [X(s, 0.008, 0.85, -0.292), X(s, 0.03, 0.74, -0.29), X(s, 0.1, 0.72, -0.24),
                       X(s, 0.152, 0.765, -0.17), X(s, 0.17, 0.85, -0.13)], 0.01)
    # as antenas da direita: a alta é o mastro da melhoria da antena
    a = extra("antena", "costas")
    caixa(a, (-0.09, 1.122, -0.235), (0.026, 0.02, 0.026), ESCURA, k=0.003)
    cilindro(a, (-0.09, 1.13, -0.235), (-0.09, 1.33, -0.235), 0.004, ACO, 8)
    esfera(a, (-0.09, 1.333, -0.235), 0.0065, ESCURA, 8)
    caixa(pc, (-0.062, 1.198, -0.215), (0.016, 0.014, 0.016), ESCURA, k=0.002)
    cilindro(pc, (-0.062, 1.2, -0.215), (-0.062, 1.27, -0.215), 0.0035, ACO, 8)
    # os jatos de baixo (o jogo inclina os pods para trás): o bocal aberto um pouco para fora
    for s, l in LADOS:
        p = malha("pod" + l)
        c0 = JUNTAS["pod" + l][0]
        d = girar_z(Vector((0, -1, 0)), s * 20)
        cilindro(p, c0 + d * 0.0, c0 + d * 0.022, 0.018, ESCURA, 14)
        cilindro(p, c0 + d * 0.02, c0 + d * 0.028, 0.023, LARANJA, 14)
        cilindro(p, c0 + d * 0.028, c0 + d * 0.062, 0.016, CINZA, 16, r2=0.027)
        b = extra("brasa_estab", "pod" + l)
        cilindro(b, c0 + d * 0.054, c0 + d * 0.057, 0.021, CALOR, 14)
        c = extra("chama_estab", "pod" + l)
        cilindro(c, c0 + d * 0.06, c0 + d * 0.2, 0.023, CHAMA, 14, r2=0.0)


# ---------------------------------------------------------------- os braços
def bracos():
    for s, l in LADOS:
        # ombro: a junta, a ombreira grande com as faixas do lado de fora e o braço de cima
        o = malha("ombro" + l)
        cilindro(o, X(s, 0.17, 0.935, -0.015), X(s, 0.255, 0.935, -0.015), 0.048, ESCURA, 20)
        perfil = ((0.29, 0.865, 0.075), (0.29, 0.975, 0.082), (0.215, 1.03, 0.082), (0.15, 1.01, 0.075),
                  (0.155, 0.93, 0.07), (0.22, 0.86, 0.075))
        casca(o, [X(s, x, y, -0.015 + sz * dz) for x, y, dz in perfil for sz in (-1, 1)], CLARA, k=0.02)
        pf = Plano(X(s, 0.29, 0.92, -0.015), (0, 0, -s), (0, 1, 0))
        faixa(o, pf, (0.062, -0.035), (-0.062, 0.025), 0.032, LARANJA)
        faixa(o, pf, (0.062, -0.006), (-0.062, 0.044), 0.012, AZUL)
        pfr = Plano(X(s, 0.22, 0.94, 0.06), (1, 0, 0), (0, 1, 0))
        parafuso(o, pfr, s * 0.022, -0.035, 0.011)
        if s > 0:
            for i in range(2):
                faixa(o, pfr, (0.012 + i * 0.016, 0.0), (0.027 + i * 0.016, 0.035), 0.012, AZUL, 0.002)
        caixa(o, X(s, 0.235, 0.825, -0.015), (0.088, 0.1, 0.096), CLARA, k=0.015)
        pb = Plano(X(s, 0.279, 0.825, -0.015), (0, 0, -s), (0, 1, 0))
        placa(o, pb, retangulo(-0.03, -0.03, 0.02, 0.035), CINZA, 0.003, k=0.002)
        linhas(o, pb, -0.022, 0.012, 0.022, 3, 0.011, ESCURA, 0.002, 0.004, 0.003)
        cilindro(o, X(s, 0.232, 0.93, -0.015), X(s, 0.236, 0.86, -0.015), 0.035, ESCURA, 14)
        cilindro(o, X(s, 0.238, 0.79, -0.015), X(s, 0.243, 0.745, -0.015), 0.03, ESCURA, 14)
        mangueira(o, [X(s, 0.262, 0.885, -0.065), X(s, 0.292, 0.83, -0.06), X(s, 0.288, 0.765, -0.04),
                      X(s, 0.268, 0.735, -0.02)], 0.009)

        # cotovelo: a junta escura larga, com o cubo do lado de fora
        c = malha("cotovelo" + l)
        cilindro(c, X(s, 0.2, 0.74, -0.015), X(s, 0.29, 0.74, -0.015), 0.042, ESCURA, 20)
        cilindro(c, X(s, 0.29, 0.74, -0.015), X(s, 0.299, 0.74, -0.015), 0.028, CINZA, 18)
        cilindro(c, X(s, 0.29, 0.74, -0.015), X(s, 0.303, 0.74, -0.015), 0.011, ESCURA, 10)
        for x in (0.215, 0.235, 0.255, 0.275):
            cilindro(c, X(s, x, 0.74, -0.015), X(s, x + 0.006, 0.74, -0.015), 0.046, ESCURA, 20)

        # antebraço (na luva, que torce: o +z da luva reta é o lado de fora do braço parado): a placa grande, o
        # painel cinza e os riscos azuis de fora, a faixa azul do pulso e o pulso escuro
        u = malha("luva" + l)
        cx = 0.27
        casca(u, [X(s, cx + sx * 0.052, 0.705, -0.015 + sz * 0.045) for sx in (-1, 1) for sz in (-1, 1)] +
              [X(s, cx + sx * 0.06, 0.578, -0.015 + sz * 0.054) for sx in (-1, 1) for sz in (-1, 1)], CLARA,
              k=0.016)
        cilindro(u, X(s, cx, 0.728, -0.015), X(s, cx, 0.703, -0.015), 0.034, ESCURA, 16)
        pu = Plano(X(s, cx, 0.64, 0.035), (1, 0, 0), (0, 0.127, -0.009))
        placa(u, pu, retangulo(-0.026, 0.012, 0.026, 0.05), CINZA, 0.004, k=0.002)
        placa(u, pu, retangulo(-0.012, 0.024, 0.012, 0.038), ESCURA, 0.002, 0.004)
        linhas(u, pu, -0.018, 0.018, -0.012, 3, 0.011, AZUL, 0.002, 0.005)
        caixa(u, X(s, cx, 0.565, -0.015), (0.126, 0.024, 0.114), AZUL, k=0.006)
        cilindro(u, X(s, cx + 0.002, 0.553, -0.013), X(s, cx + 0.004, 0.534, -0.012), 0.04, ESCURA, 16)

        # mão: a palma escura com a placa branca nas costas (o +z) e o polegar do lado de dentro
        m = malha("punho" + l)
        px = 0.275
        casca(m, [X(s, px + sx * 0.036, 0.535, -0.01 + sz * 0.03) for sx in (-1, 1) for sz in (-1, 1)] +
              [X(s, px + sx * 0.04, 0.475, -0.01 + sz * 0.032) for sx in (-1, 1) for sz in (-1, 1)], ESCURA,
              k=0.01)
        pm = Plano(X(s, px, 0.505, 0.022), (1, 0, 0), (0, 1, 0))
        placa(m, pm, retangulo(-0.03, -0.026, 0.03, 0.022), CLARA, 0.008, k=0.003)
        placa(m, pm, retangulo(-0.018, 0.004, 0.018, 0.01), ESCURA, 0.002, 0.008)
        viga(m, X(s, px - 0.034, 0.52, -0.026), X(s, px - 0.042, 0.478, -0.038), (0.022, 0.024), (0.02, 0.022),
             ESCURA, (0, 0, 1), k=0.005)
        viga(m, X(s, px - 0.042, 0.478, -0.038), X(s, px - 0.038, 0.448, -0.03), (0.02, 0.021), (0.014, 0.014),
             CINZA, (0, 0, 1), k=0.004)
        caixa(m, X(s, px - 0.04, 0.5, -0.024), (0.012, 0.03, 0.02), CLARA, k=0.003)

        # dedos: três garras de duas falanges, um pouco curvas para a palma (o -z), na junta que fecha
        d = malha("dedos" + l)
        cilindro(d, X(s, px - 0.035, 0.468, 0.0), X(s, px + 0.04, 0.468, 0.0), 0.011, ESCURA, 12)
        for dx in (-0.022, 0.003, 0.028):
            fx = px + dx
            viga(d, X(s, fx, 0.47, 0.0), X(s, fx, 0.433, -0.005), (0.018, 0.022), (0.016, 0.02), ESCURA, (1, 0, 0),
                 k=0.004)
            caixa(d, X(s, fx, 0.452, 0.012), (0.017, 0.026, 0.006), CLARA, k=0.002)
            viga(d, X(s, fx, 0.433, -0.005), X(s, fx, 0.404, -0.017), (0.016, 0.019), (0.013, 0.015), CINZA,
                 (1, 0, 0), k=0.003)
            viga(d, X(s, fx, 0.404, -0.017), X(s, fx, 0.388, -0.032), (0.012, 0.014), (0.005, 0.006), ESCURA,
                 (1, 0, 0), k=0.0)


# ---------------------------------------------------------------- montar, exportar e a prévia
# o corpo mais leve (doc §137: "o corpo no geral parece pesado demais"): cada malha encolhe em volta da junta dela,
# em x (a largura), y e z; a cabeça, as mãos e as pernas (já finas) ficam como estão
AFINAR = {
    "costas": (0.86, 0.94, 0.86),
    "ombro": (0.86, 0.9, 0.9),
    "cotovelo": (0.88, 0.92, 0.92),
    "luva": (0.86, 1.0, 0.86),
    "tronco": (0.94, 1.0, 0.94),
    "raiz": (0.9, 1.0, 0.92),
    "tornozelo": (0.9, 1.0, 0.9),
}


def afinar():
    for nome, pc in list(PECAS.items()) + [(n, pc) for pc, n in EXTRAS]:
        k = AFINAR.get(nome.rstrip("ED"))
        if k is None:
            continue
        piv = JUNTAS[nome][0]
        for v in pc.bm.verts:
            d = v.co - piv
            v.co = piv + Vector((d.x * k[0], d.y * k[1], d.z * k[2]))


def construir():
    bacia()
    pernas()
    tronco()
    cabeca()
    mochila()
    bracos()
    afinar()


def montar():
    """As juntas viram nós vazios na árvore; cada malha é filha da junta dela, com a origem nela."""
    obs = {}
    for nome, (pos, mae) in JUNTAS.items():
        e = bpy.data.objects.new(nome, None)
        e.empty_display_size = 0.03
        pecas3d.col.objects.link(e)
        obs[nome] = e
    for nome, (pos, mae) in JUNTAS.items():
        e = obs[nome]
        if mae is None:
            e.location = G2B @ pos
        else:
            e.parent = obs[mae]
            e.location = G2B @ (pos - JUNTAS[mae][0])
    malhas = []
    for nome, pc in PECAS.items():
        malhas.append((pecas3d.objeto(pc), nome))
    for pc, nome in EXTRAS:
        malhas.append((pecas3d.objeto(pc), nome))
    for ob, nome in malhas:
        ob.parent = obs[nome]
        ob.location = (0, 0, 0)
        uv_repouso(ob, JUNTAS[nome][0])
    return obs, [ob for ob, _ in malhas]


def uv_repouso(ob, pivo):
    """Guarda nas UVs onde cada vértice fica no robô parado (no espaço do modelo da Godot): UV = (x, y) e UV2 =
    (z, 0). O shader do jogo põe a poeira e os riscos por aí, então eles não escorregam quando a junta gira, e
    continuam certos quando o jogo junta as malhas de uma junta. (O glTF vira o v: aqui vai 1 - v.)"""
    me = ob.data
    uv1 = me.uv_layers.new(name="repouso_xy")
    uv2 = me.uv_layers.new(name="repouso_z")
    for loop in me.loops:
        b = me.vertices[loop.vertex_index].co
        g = Vector((b.x, b.z, -b.y)) + pivo
        uv1.data[loop.index].uv = (g.x, 1.0 - g.y)
        uv2.data[loop.index].uv = (g.z, 1.0)


def exportar():
    construir()
    juntas, malhas = montar()
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in list(juntas.values()) + malhas:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = juntas["raiz"]
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_image_format="NONE")
    tris = sum(sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in malhas)
    print("ok %s (%d juntas, %d malhas, %d triângulos)" % (SAIDA, len(juntas), len(malhas), tris))


VISTAS = (  # nome, de onde (Godot), para onde
    ("frente", V(0, 0.66, 6), V(0, 0.66, 0)),
    ("costas", V(0, 0.66, -6), V(0, 0.66, 0)),
    ("direita", V(-6, 0.66, 0), V(0, 0.66, 0)),
    ("esquerda", V(6, 0.66, 0), V(0, 0.66, 0)),
)


def previa():
    """As quatro vistas do rascunho dele (frente, costas, direita, esquerda), lado a lado e em projeção paralela,
    com o contorno a traço, numa folha só. Com `PREVIA_3_4=1`, uma vista em 3/4 a mais."""
    import numpy as np
    construir()
    juntas, malhas = montar()
    for ob in malhas:
        if ob.name.startswith(("chama", "brasa")):
            ob.hide_render = True
    scene = bpy.context.scene
    col = pecas3d.col

    def luz(nome, tipo, loc, alvo, energia, tam=1.0, cor=(1, 1, 1)):
        d = bpy.data.lights.new(nome, tipo)
        d.energy = energia
        d.color = cor
        if tipo == "AREA":
            d.size = tam
        o = bpy.data.objects.new(nome, d)
        o.location = loc
        o.rotation_euler = (Vector(alvo) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        col.objects.link(o)

    luz("sol", "SUN", (-3, -6, 8), (0, 0, 0.6), 3.2, cor=(1.0, 0.96, 0.9))
    luz("preenche", "AREA", (6, 5, 3), (0, 0, 0.6), 400, 6.0, (0.85, 0.9, 1.0))
    luz("contra", "AREA", (-5, 6, 4), (0, 0, 0.6), 300, 6.0, (1.0, 0.95, 0.9))
    world = bpy.data.worlds.new("fundo")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.63, 0.65, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    PW, PH = 560, 900
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = PW
    scene.render.resolution_y = PH
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "Standard"
        scene.eevee.taa_render_samples = 32
    except Exception as ex:
        print("eevee", ex)
    try:
        scene.render.use_freestyle = True
        scene.render.line_thickness = 1.2
        fs = bpy.context.view_layer.freestyle_settings
        ls = fs.linesets[0] if fs.linesets else fs.linesets.new("contorno")
        ls.select_by_visibility = True
        ls.select_silhouette = True
        ls.select_border = True
        ls.select_crease = True
        fs.crease_angle = R(140)
        ls.linestyle.color = (0.05, 0.05, 0.06)
        ls.linestyle.thickness = 1.3
    except Exception as ex:
        print("freestyle", ex)
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 1.5
    cam = bpy.data.objects.new("cam", cam_d)
    col.objects.link(cam)
    scene.camera = cam
    tmp = SAIDA + "_vistas"
    os.makedirs(tmp, exist_ok=True)
    vistas = list(VISTAS)
    if os.environ.get("PREVIA_3_4"):
        vistas.append(("tres_quartos", V(3.2, 1.6, 4.2), V(0, 0.66, 0)))
    imgs = []
    for nome, de, para in vistas:
        cam.location = G2B @ de
        cam.rotation_euler = (G2B @ (para - de)).to_track_quat("-Z", "Y").to_euler()
        caminho = os.path.join(tmp, nome + ".png")
        scene.render.filepath = caminho
        bpy.ops.render.render(write_still=True)
        img = bpy.data.images.load(caminho)
        imgs.append(np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4))
    folha = np.concatenate(imgs, axis=1)
    out = bpy.data.images.new("folha", folha.shape[1], PH, alpha=True)
    out.pixels = folha.ravel()
    out.filepath_raw = SAIDA
    out.file_format = "PNG"
    out.save()
    print("FOLHA", SAIDA)


if MODO == "exportar":
    exportar()
else:
    previa()
