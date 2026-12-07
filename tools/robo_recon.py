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
# As peças que funcionam (doc §141), cada uma na sua junta, que o jogo move a cada quadro:
#   - os pistões: o corpo em `pc_<nome>` e a haste em `ph_<nome>`, presos em juntas diferentes e apontados um para o
#     outro (o do joelho, §139, é `atuadorE/D` e `emboloE/D`); a mola do amortecedor em `pm_<nome>`, que encolhe;
#   - os dedos dos pés em `pontaE/D` (filha do tornozelo), que dobram na dobradiça;
#   - as antenas em `mastro`, `mastro2` (da mochila) e `mastro3` (a haste da cabeça), que balançam.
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
ATRAS_AMORT = 0.062  # o amortecedor do tornozelo, atrás do eixo do jarrete (doc §141)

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
    caixa(pc, (0, 0.668, 0.0), (0.22, 0.04, 0.2), ESCURA, k=0.012)
    for y in (0.656, 0.68):
        caixa(pc, (0, y, 0.0), (0.226, 0.006, 0.206), CINZA, k=0.002)
    for s, _ in LADOS:
        caixa(pc, X(s, 0.1, 0.632, 0.0), (0.03, 0.07, 0.13), ESCURA, k=0.006)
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


def arco(pc, c, u, w, r0, r1, cantos, mat, n=8):
    """Uma placa curva em volta do eixo x que passa por `c` (a joelheira que acompanha o rolamento do joelho):
    `cantos` são (x, graus) em volta: (x de cá, a0), (x de lá, a0'), (x de lá, a1'), (x de cá, a1), com x somado a
    c.x e o ângulo contado de `u` (0°) para `w` (90°); de raio `r0` (dentro) a `r1` (fora). Com os ângulos
    diferentes nos dois lados, vira uma faixa na diagonal."""
    c, u, w = Vector(c), Vector(u), Vector(w)
    t = bmesh.new()
    (xa, a0), (xb, b0), (xb2, b1), (xa2, a1) = cantos
    aneis = []
    for i in range(n + 1):
        f = i / n
        anel = []
        for x, a in ((xa + (xa2 - xa) * f, a0 + (a1 - a0) * f), (xb + (xb2 - xb) * f, b0 + (b1 - b0) * f)):
            d = u * math.cos(R(a)) + w * math.sin(R(a))
            anel.append([t.verts.new(c + Vector((x, 0, 0)) + d * r) for r in (r0, r1)])
        aneis.append(anel)
    for i in range(n):
        a, b = aneis[i], aneis[i + 1]
        for q in ((a[0][0], a[1][0], b[1][0], b[0][0]), (a[0][1], b[0][1], b[1][1], a[1][1]),
                  (a[0][0], b[0][0], b[0][1], a[0][1]), (a[1][0], a[1][1], b[1][1], b[1][0])):
            t.faces.new(q)
    for a in (aneis[0], aneis[-1]):
        t.faces.new((a[0][0], a[0][1], a[1][1], a[1][0]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    for f in t.faces:
        f.material_index = mat
    pc.anexar(t)


# ---------------------------------------------------------------- as peças que funcionam (doc §141)
# o pedido dele: "falta mecânica funcionando nas peças enquanto caminha, corre e salta". Os pistões que eram só
# desenho (o de baixo da haste do joelho, o amortecedor do tornozelo, os da barriga e os do pescoço) e os novos do
# cotovelo viram pistões de verdade: o corpo preso numa junta e a haste na outra, e o jogo aponta um para o outro.
def afinado(nome_junta, p):
    """O ponto `p` de uma malha da junta `nome_junta` depois do `afinar` (onde a peça fica no robô de verdade)."""
    k = AFINAR.get(nome_junta.rstrip("ED"))
    if k is None:
        return Vector(p)
    piv = JUNTAS[nome_junta][0]
    d = Vector(p) - piv
    return piv + Vector((d.x * k[0], d.y * k[1], d.z * k[2]))


def desafinado(nome_junta, p):
    """O contrário do `afinado`: onde desenhar, na malha afinada da junta, para a peça ficar em `p` depois do
    `afinar` (o olhal de um pistão, que não afina, preso numa malha que afina)."""
    k = AFINAR.get(nome_junta.rstrip("ED"))
    if k is None:
        return Vector(p)
    piv = JUNTAS[nome_junta][0]
    d = Vector(p) - piv
    return piv + Vector((d.x / k[0], d.y / k[1], d.z / k[2]))


def pistao(nome, a, mae_a, b, mae_b, r=0.01, rh=0.0055, corpo=0.55, entra=0.4, mola=None):
    """Um pistão que funciona: o corpo (a camisa escura com os dois colares cinza e o olhal de trás) na junta
    `pc_<nome>`, filha de `mae_a`, e a haste de aço com o olhal da ponta na `ph_<nome>`, filha de `mae_b`; `a` e `b`
    são os olhais, no robô parado. O corpo vai até `corpo` do caminho e a haste entra `entra` do corpo: a haste
    some dentro dele de 1 - 0,6 x `corpo`... até 1 + 0,4 x `corpo` do comprimento parado. Com `mola` (a cor), a mola
    em volta da haste, na junta `pm_<nome>` (filha do corpo, na boca dele), que o jogo encolhe e estica."""
    a, b = Vector(a), Vector(b)
    junta("pc_" + nome, tuple(a), mae_a)
    junta("ph_" + nome, tuple(b), mae_b)
    u = (b - a).normalized()
    comp = (b - a).length
    eixo = Vector((1, 0, 0)) if abs(u.x) < 0.9 else Vector((0, 0, 1))  # o pino dos olhais
    c = malha("pc_" + nome)
    cilindro(c, a - eixo * r * 0.95, a + eixo * r * 0.95, r * 0.85, ESCURA, 12)
    cilindro(c, a + u * r * 0.5, a + u * comp * corpo, r, ESCURA, 14)
    cilindro(c, a + u * r * 0.5, a + u * (r * 0.5 + 0.007), r * 1.2, CINZA, 14)
    cilindro(c, a + u * (comp * corpo - 0.008), a + u * comp * corpo, r * 1.18, CINZA, 14)
    h = malha("ph_" + nome)
    cilindro(h, b - eixo * rh * 1.7, b + eixo * rh * 1.7, rh * 1.55, ESCURA, 10)
    cilindro(h, b - u * rh * 1.2, b - u * (comp * (1.0 - corpo) + comp * corpo * entra), rh, ACO, 10)
    if mola is not None:
        g = a + u * comp * corpo
        junta("pm_" + nome, tuple(g), "pc_" + nome)
        m = malha("pm_" + nome)
        fim = b - u * rh * 2.2
        voltas = 6
        n = voltas * 12
        lado1 = u.cross(eixo).normalized()
        rm = r * 1.05
        pts = [g + (fim - g) * (i / n) + (eixo * math.cos(i / 12 * math.tau) + lado1 * math.sin(i / 12 * math.tau)) * rm
               for i in range(n + 1)]
        mangueira(m, pts, 0.0026, mola, lados=6, passo=0.006, gomos=False)


# o atuador do joelho (doc §139, pedido dele: "falta um pistão na parte da perna seguinte ao joelho, conectada à
# parte da coxa, pra dar sustentação e força"): o corpo preso atrás da coxa, no alto, e a haste presa na haste do
# joelho, atrás; cada um numa junta própria (`atuadorE/D` filha do quadril, `emboloE/D` filha do joelho), que o
# jogo aponta uma para a outra a cada quadro, então a haste entra e sai do corpo quando o joelho dobra
_COXA_CIMA = V(0.142, 0.66, -0.024)
_COXA_BAIXO = V(JOELHO.x, JOELHO.y + 0.03, JOELHO.z - 0.015)
_SOBE = (_COXA_CIMA - _COXA_BAIXO).normalized()
_FRENTE = Vector((1, 0, 0)).cross(_SOBE)
ATUADOR = _COXA_CIMA - _SOBE * 0.02 - _FRENTE * 0.075
_VAI = (JARRETE - JOELHO).normalized()
_ATRAS_HASTE = Vector((0, -_VAI.z, _VAI.y))
if _ATRAS_HASTE.y < 0:
    _ATRAS_HASTE = -_ATRAS_HASTE
EMBOLO = JOELHO + (JARRETE - JOELHO) * 0.55 + _ATRAS_HASTE * 0.036
ATUADOR.x = EMBOLO.x = 0.142
for _s, _l in LADOS:
    junta("atuador" + _l, (_s * ATUADOR.x, ATUADOR.y, ATUADOR.z), "quadril" + _l)
    junta("embolo" + _l, (_s * EMBOLO.x, EMBOLO.y, EMBOLO.z), "joelho" + _l)


def pernas():
    for s, l in LADOS:
        # a junta redonda do quadril, do lado de fora (o disco escuro grande do rascunho)
        q = malha("quadril" + l)
        cilindro(q, X(s, 0.06, 0.615, 0.0), X(s, 0.205, 0.615, 0.0), 0.054, ESCURA, 22)
        cilindro(q, X(s, 0.205, 0.615, 0.0), X(s, 0.213, 0.615, 0.0), 0.037, CINZA, 18)
        cilindro(q, X(s, 0.205, 0.615, 0.0), X(s, 0.217, 0.615, 0.0), 0.013, ESCURA, 10)
        for i in range(6):
            a = R(i * 60)
            parafuso(q, Plano(X(s, 0.213, 0.615, 0.0), (0, 0, s), (0, 1, 0)), 0.026 * math.cos(a),
                     0.026 * math.sin(a), 0.004)
        # a coxa: o bloco branco grosso, do quadril até o joelho, com a placa da frente saltada (a faixa laranja na
        # da esquerda), a placa de fora com os parafusos, a de dentro escura, os riscos atrás e a mangueira
        cima = X(s, _COXA_CIMA.x, _COXA_CIMA.y, _COXA_CIMA.z)
        baixo = X(s, _COXA_BAIXO.x, _COXA_BAIXO.y, _COXA_BAIXO.z)
        viga(q, cima, baixo, (0.118, 0.13), (0.1, 0.108), CLARA, (1, 0, 0), k=0.022)
        sobe, frente = _SOBE, _FRENTE
        pf = face(cima, baixo, 0.13, 0.108, (1, 0, 0))
        placa(q, pf, [(-0.048, -0.07), (0.048, -0.07), (0.052, 0.06), (0.04, 0.115), (-0.04, 0.115),
                      (-0.052, 0.06)], CLARA, 0.012, k=0.005)
        placa(q, pf, retangulo(-0.03, -0.098, 0.03, -0.084), ESCURA, 0.004)
        if s > 0:
            faixa(q, pf, (-0.034, -0.055), (0.04, 0.035), 0.03, LARANJA, base=0.012)
            faixa(q, pf, (-0.006, -0.066), (0.044, -0.012), 0.009, LARANJA, base=0.012)
        meio = (cima + baixo) * 0.5
        po = Plano(meio + Vector((s * 0.056, 0, 0)), -frente * s, sobe)
        placa(q, po, [(-0.042, -0.09), (0.03, -0.09), (0.044, -0.07), (0.044, 0.1), (-0.036, 0.11),
                      (-0.046, 0.09)], CLARA, 0.009, k=0.004)
        placa(q, po, retangulo(-0.03, 0.02, 0.03, 0.032), ESCURA, 0.003, 0.009)
        linhas(q, po, -0.026, 0.006, -0.02, 3, 0.011, CINZA, 0.002, 0.0035, 0.009)
        for u, v in ((-0.034, 0.096), (0.034, 0.088), (-0.034, -0.078), (0.034, -0.078)):
            parafuso(q, po, u, v, 0.0045, 0.009)
        pd = Plano(meio - Vector((s * 0.053, 0, 0)), frente * s, sobe)
        placa(q, pd, retangulo(-0.035, -0.08, 0.035, 0.07), ESCURA, 0.005, k=0.003)
        pt = face(cima, baixo, 0.13, 0.108, (1, 0, 0), -1)
        linhas(q, pt, -0.03, 0.03, 0.02, 3, 0.012)
        mangueira(q, [X(s, 0.19, 0.6, -0.062), X(s, 0.2, 0.5, -0.036), X(s, 0.2, 0.43, 0.02),
                      X(s, 0.19, 0.4, 0.05)], 0.008)
        # o olhal do atuador atrás da coxa, no alto
        at = X(s, ATUADOR.x, ATUADOR.y, ATUADOR.z)
        for dx in (-0.024, 0.024):
            viga(q, at + Vector((dx, 0, 0)) + frente * 0.045, at + Vector((dx, 0, 0)), (0.008, 0.04), (0.008, 0.03),
                 CINZA, (1, 0, 0), k=0.003)
        cilindro(q, at - Vector((0.03, 0, 0)), at + Vector((0.03, 0, 0)), 0.009, ACO, 10)
        # a joelheira laranja curva em volta do rolamento do joelho (doc §139: "curva um pouco mais esses
        # protetores na frente dos joelhos pra acompanhar mais o rolamento que faz a dobra"); a da direita com as
        # faixas azuis na diagonal
        kj = X(s, JOELHO.x, JOELHO.y, JOELHO.z)
        arco(q, kj, frente, sobe, 0.05, 0.063, [(-0.049, -64), (0.049, -64), (0.049, 50), (-0.049, 50)], ESCURA)
        arco(q, kj, frente, sobe, 0.062, 0.074, [(-0.045, -58), (0.045, -58), (0.045, 44), (-0.045, 44)], LARANJA)
        if s < 0:
            arco(q, kj, frente, sobe, 0.073, 0.0765, [(-0.042, -44), (0.042, -14), (0.042, 2), (-0.042, -28)], AZUL)
            arco(q, kj, frente, sobe, 0.073, 0.0765, [(-0.042, -20), (0.042, 10), (0.042, 17), (-0.042, -13)], AZUL)
        else:
            arco(q, kj, frente, sobe, 0.073, 0.0755, [(-0.03, 22), (0.03, 22), (0.03, 30), (-0.03, 30)], ESCURA)

        # joelho: a junta escura e a haste grossa que volta até o jarrete (duas barras, a espinha do meio, as
        # bochechas de fora e o pistão de baixo) e o olhal da haste do atuador
        hj = X(s, JARRETE.x, JARRETE.y, JARRETE.z)
        j = malha("joelho" + l)
        cilindro(j, X(s, 0.084, kj.y, kj.z), X(s, 0.2, kj.y, kj.z), 0.045, ESCURA, 22)
        for x0, x1 in ((0.2, 0.209), (0.075, 0.084)):
            cilindro(j, X(s, x0, kj.y, kj.z), X(s, x1, kj.y, kj.z), 0.031, CINZA, 18)
            cilindro(j, X(s, x0, kj.y, kj.z), X(s, x1 + (0.003 if x0 > 0.1 else -0.003), kj.y, kj.z), 0.012,
                     ESCURA, 10)
        for dx in (-0.038, 0.038):
            viga(j, kj + Vector((dx, 0, 0)), hj + Vector((dx, 0, 0)), (0.022, 0.058), (0.022, 0.05), ESCURA,
                 (1, 0, 0), k=0.006)
        vai = (hj - kj).normalized()
        embaixo = Vector((0, vai.z, -vai.y))  # de lado à haste, para baixo
        if embaixo.y > 0:
            embaixo = -embaixo
        viga(j, kj + vai * 0.03 + embaixo * 0.008, hj - vai * 0.03 + embaixo * 0.008, (0.05, 0.03), (0.046, 0.028),
             CINZA, (1, 0, 0), k=0.005)
        pe_ = Plano((kj + hj) * 0.5 + embaixo * 0.023, (1, 0, 0), -vai)
        linhas(j, pe_, -0.016, 0.016, 0.04, 4, 0.02, ESCURA, 0.002, 0.005)
        # o pistão de baixo, da haste ao jarrete (doc §141): encolhe quando o jarrete dobra
        p0 = kj + vai * 0.04 + embaixo * 0.032
        p1 = hj - vai * 0.03 + embaixo * 0.03
        pistao("haste" + l, p0, "joelho" + l, p1, "jarrete" + l, r=0.014, rh=0.007, corpo=0.5, entra=0.45)
        em = X(s, EMBOLO.x, EMBOLO.y, EMBOLO.z)
        base_em = em - _ATRAS_HASTE * 0.03
        for dx in (-0.02, 0.02):
            viga(j, base_em + Vector((dx, 0, 0)), em + Vector((dx, 0, 0)), (0.007, 0.034), (0.007, 0.026), CINZA,
                 (1, 0, 0), k=0.003)
        cilindro(j, em - Vector((0.026, 0, 0)), em + Vector((0.026, 0, 0)), 0.008, ACO, 10)

        # o atuador: o corpo (no atuador, preso à coxa) e a haste (no êmbolo, presa ao joelho), apontados um para
        # o outro no robô parado; o jogo os mantém apontados quando o joelho dobra
        rumo = (em - at).normalized()
        dist = (em - at).length
        a_ = malha("atuador" + l)
        cilindro(a_, at - Vector((0.017, 0, 0)), at + Vector((0.017, 0, 0)), 0.014, ESCURA, 14)
        cilindro(a_, at + rumo * 0.006, at + rumo * 0.15, 0.019, ESCURA, 16)
        cilindro(a_, at + rumo * 0.012, at + rumo * 0.03, 0.022, CINZA, 16)
        cilindro(a_, at + rumo * 0.13, at + rumo * 0.15, 0.022, CINZA, 16)
        cilindro(a_, at + rumo * 0.15, at + rumo * 0.158, 0.012, ESCURA, 12)
        mangueira(a_, [at + rumo * 0.022 + Vector((s * 0.02, 0, 0)), at + rumo * 0.06 + Vector((s * 0.034, 0, 0)),
                       at + rumo * 0.14 + Vector((s * 0.024, 0, 0))], 0.005, passo=0.008)
        e_ = malha("embolo" + l)
        cilindro(e_, em - Vector((0.014, 0, 0)), em + Vector((0.014, 0, 0)), 0.013, ESCURA, 14)
        cilindro(e_, em, em - rumo * (dist - 0.1), 0.0085, ACO, 12)
        cilindro(e_, em - rumo * 0.008, em - rumo * 0.026, 0.012, CINZA, 12)

        # o jarrete: a junta redonda e a placa branca longa até o tornozelo (a "canela" do rascunho), mais grossa,
        # com a placa da frente e os riscos, as nervuras dos lados, o amortecedor e a mangueira atrás e o bloco
        # escuro do tornozelo embaixo
        h = malha("jarrete" + l)
        cilindro(h, X(s, 0.088, hj.y, hj.z), X(s, 0.196, hj.y, hj.z), 0.041, ESCURA, 20)
        for x0, x1 in ((0.196, 0.204), (0.08, 0.088)):
            cilindro(h, X(s, x0, hj.y, hj.z), X(s, x1, hj.y, hj.z), 0.028, CINZA, 16)
        tz = X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z)
        sobe2 = (hj - tz).normalized()
        frente2 = Vector((1, 0, 0)).cross(sobe2)
        c0 = hj + sobe2 * 0.03 + frente2 * 0.014
        c1 = tz + sobe2 * 0.052 + frente2 * 0.016
        viga(h, c0, c1, (0.108, 0.08), (0.096, 0.066), CLARA, (1, 0, 0), k=0.018)
        pc = face(c0, c1, 0.08, 0.066, (1, 0, 0))
        placa(h, pc, [(-0.042, -0.05), (0.042, -0.05), (0.046, 0.04), (0.03, 0.07), (-0.03, 0.07), (-0.046, 0.04)],
              CLARA, 0.008, k=0.004)
        placa(h, pc, retangulo(-0.03, -0.004, 0.03, 0.022), ESCURA, 0.003, 0.008)
        linhas(h, pc, -0.024, 0.024, 0.056, 3, 0.009, CINZA, 0.0025, 0.0035, 0.011)
        for sx in (1, -1):
            viga(h, c0 + Vector((sx * 0.055, 0, 0)) + frente2 * 0.01, c1 + Vector((sx * 0.049, 0, 0)) + frente2 * 0.01,
                 (0.008, 0.03), (0.008, 0.026), ESCURA, (1, 0, 0), k=0.003)
        # o amortecedor (doc §141): do jarrete ao calcanhar, com a mola laranja, que encolhe quando o pé pisa e
        # dobra; atrás da placa (`ATRAS_AMORT`), para a mola aparecer de lado
        a0 = hj - frente2 * ATRAS_AMORT - sobe2 * 0.03
        b0 = tz - frente2 * ATRAS_AMORT + sobe2 * 0.02
        pistao("amortecedor" + l, a0, "jarrete" + l, b0, "tornozelo" + l, r=0.016, rh=0.008, corpo=0.5, entra=0.5,
               mola=LARANJA)
        mangueira(h, [hj + Vector((s * 0.06, 0, 0)) - frente2 * 0.02, hj + Vector((s * 0.062, 0, 0)) - sobe2 * 0.08,
                      tz + Vector((s * 0.058, 0, 0)) + sobe2 * 0.05 - frente2 * 0.01], 0.007)
        caixa(h, tz + sobe2 * 0.036 + frente2 * 0.008, (0.112, 0.034, 0.076), ESCURA, k=0.007,
              giro=(math.atan2(sobe2.z, sobe2.y), 0, 0))

        # tornozelo e pé (doc §139: "coloca ele bipartido, com o detalhe do calcanhar e o peito/dedos do pé
        # tocando o chão enquanto o meio fica um pouco elevado"): o calcanhar com o esporão atrás, o arco escuro
        # erguido no meio com a dobradiça dos dedos, e os dois dedos na frente, cada um com a sola de borracha;
        # o bocal do jato embaixo do arco
        t = malha("tornozelo" + l)
        cilindro(t, X(s, 0.092, 0.085, 0.0), X(s, 0.192, 0.085, 0.0), 0.032, ESCURA, 20)
        for x0, x1 in ((0.192, 0.199), (0.085, 0.092)):
            cilindro(t, X(s, x0, 0.085, 0.0), X(s, x1, 0.085, 0.0), 0.021, CINZA, 16)
        for sx in (1, -1):
            casca(t, [X(s, 0.142 + sx * x, y, z) for x in (0.05, 0.056) for y, z in
                      ((0.085, -0.018), (0.085, 0.018), (0.04, -0.034), (0.04, 0.03))], ESCURA, k=0.003)
        # o olhal do amortecedor, em cima do calcanhar (doc §141)
        hjb = X(s, JARRETE.x, JARRETE.y, JARRETE.z)
        sb = (hjb - X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z)).normalized()
        fb = Vector((1, 0, 0)).cross(sb)
        ob = X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z) - fb * ATRAS_AMORT + sb * 0.02
        for dx in (-0.016, 0.016):
            viga(t, desafinado("tornozelo" + l, Vector((ob.x + dx, 0.05, ob.z - 0.008))),
                 desafinado("tornozelo" + l, ob + Vector((dx, 0, 0))), (0.006, 0.03), (0.006, 0.022), ESCURA,
                 (1, 0, 0), k=0.002)
        # o calcanhar
        caixa(t, X(s, 0.142, 0.008, -0.062), (0.118, 0.016, 0.078), BORRACHA, k=0.005)
        casca(t, [X(s, x, 0.016, z) for x in (0.086, 0.198) for z in (-0.104, -0.024)] +
              [X(s, x, 0.058, z) for x in (0.092, 0.192) for z in (-0.084, -0.03)], CLARA, k=0.011)
        casca(t, [X(s, x, y, z) for x in (0.118, 0.166) for y, z in
                  ((0.02, -0.104), (0.05, -0.096), (0.016, -0.124), (0.034, -0.124))], ESCURA, k=0.004)
        # o arco do meio, erguido do chão, e a dobradiça dos dedos
        casca(t, [X(s, x, y, z) for x in (0.1, 0.184) for y, z in
                  ((0.03, -0.03), (0.028, 0.05), (0.06, -0.03), (0.05, 0.05))], ESCURA, k=0.006)
        cilindro(t, X(s, 0.082, 0.034, 0.056), X(s, 0.202, 0.034, 0.056), 0.016, ESCURA, 14)
        for x0, x1 in ((0.202, 0.208), (0.076, 0.082)):
            cilindro(t, X(s, x0, 0.034, 0.056), X(s, x1, 0.034, 0.056), 0.011, CINZA, 12)
        # os dois dedos, na junta `ponta` (doc §141), que dobra na dobradiça: ficam no chão quando o calcanhar sobe
        t_pe = t
        junta("ponta" + l, tuple(afinado("tornozelo" + l, X(s, 0.142, 0.034, 0.056))), "tornozelo" + l)
        t = malha("ponta" + l)
        for x0, x1 in ((0.078, 0.137), (0.147, 0.206)):
            caixa(t, X(s, (x0 + x1) * 0.5, 0.008, 0.118), (x1 - x0 - 0.004, 0.016, 0.104), BORRACHA, k=0.005)
            casca(t, [X(s, x, 0.016, z) for x in (x0, x1) for z in (0.062, 0.17)] +
                  [X(s, x, 0.052, 0.058) for x in (x0 + 0.004, x1 - 0.004)] +
                  [X(s, x, 0.036, 0.156) for x in (x0 + 0.004, x1 - 0.004)], CLARA, k=0.009)
            pdd = Plano(X(s, (x0 + x1) * 0.5, 0.045, 0.11), (1, 0, 0), (0, 0.3, -1))
            placa(t, pdd, retangulo(-0.018, -0.012, 0.018, -0.004), CINZA, 0.003)
        t = t_pe
        cilindro(t, X(s, 0.142, 0.022, 0.012), X(s, 0.142, 0.03, 0.012), 0.032, ESCURA, 18)
        b = extra("brasa_pe", "tornozelo" + l)
        cilindro(b, X(s, 0.142, 0.0205, 0.012), X(s, 0.142, 0.024, 0.012), 0.024, CALOR, 16)
        c = extra("chama_pe", "tornozelo" + l)
        cilindro(c, X(s, 0.142, 0.022, 0.012), X(s, 0.142, -0.28, 0.012), 0.036, CHAMA, 14, r2=0.0)


# ---------------------------------------------------------------- o tronco
def tronco():
    pc = malha("tronco")
    # a barriga preta de gomos (doc §139: "na parte do abdômen coloca mais cor preta nas peças"): cinco gomos
    # pretos, a coluna, os dois pistões da frente e as placas pretas dos lados
    for i, y in enumerate((0.692, 0.708, 0.724, 0.74, 0.756)):
        caixa(pc, (0, y, -0.008), (0.2 - 0.022 * (i % 2), 0.013, 0.16 - 0.014 * (i % 2)), ESCURA, k=0.004)
    cilindro(pc, (0, 0.69, -0.02), (0, 0.78, -0.02), 0.05, ESCURA, 16)
    for s, l in LADOS:
        # os pistões da frente (doc §141): o corpo na bacia e a haste no peito; o tronco que inclina e gira os
        # encolhe e estica
        pistao("barriga" + l, X(s, 0.047, 0.686, 0.074), "raiz", X(s, 0.047, 0.784, 0.079), "tronco", r=0.009,
               rh=0.005, corpo=0.5, entra=0.45)
        caixa(pc, X(s, 0.1, 0.725, -0.01), (0.026, 0.06, 0.13), ESCURA, k=0.005)
        caixa(pc, X(s, 0.112, 0.725, -0.01), (0.004, 0.04, 0.09), CINZA, k=0.001)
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
    cilindro(pc, (0, 1.04, -0.005), (0, 1.052, -0.005), 0.044, CINZA, 18)
    # as portas dos lados do peito, com a mangueira que desce e volta para dentro
    for s, _ in LADOS:
        d = Vector((s * 0.6, 0, 0.8)).normalized()
        c = X(s, 0.152, 0.815, 0.11)
        cilindro(pc, c - d * 0.01, c + d * 0.012, 0.024, ESCURA, 16)
        cilindro(pc, c + d * 0.008, c + d * 0.014, 0.028, CINZA, 16)
        mangueira(pc, [c + d * 0.01, X(s, 0.172, 0.76, 0.09), X(s, 0.162, 0.718, 0.045), X(s, 0.12, 0.715, -0.01)],
                  0.014, LARANJA if s > 0 else BORRACHA)
        # o encaixe do ombro e a placa das costas
        cilindro(pc, X(s, 0.15, 0.935, -0.015), X(s, 0.19, 0.935, -0.015), 0.05, ESCURA, 18)
    caixa(pc, (0, 0.92, -0.13), (0.2, 0.2, 0.02), CINZA, k=0.006)


# ---------------------------------------------------------------- a cabeça: o módulo de sensores
PESCOCO = 0.07  # quanto a cabeça subiu para o pescoço aparecer (doc §139)


def cabeca():
    pc = malha("cabeca")
    # o pescoço mecânico: a coluna preta com as vértebras, os dois pistões da frente, as mangueiras de trás e a
    # placa de encaixe embaixo da cabeça
    topo = 1.03 + PESCOCO  # onde a cabeça começa
    cilindro(pc, (0, 1.0, -0.008), (0, topo + 0.01, -0.008), 0.026, ESCURA, 14)
    for i in range(5):
        y = 1.052 + (topo - 1.062) * i / 4
        caixa(pc, (0, y, -0.008), (0.086 - 0.012 * (i % 2), 0.009, 0.064 - 0.008 * (i % 2)),
              ESCURA if i % 2 else CINZA, k=0.002)
    for sx, l in LADOS:
        # os pistões da frente (doc §141): o corpo no peito e a haste na cabeça
        pistao("pescoco" + l, V(sx * 0.035, 1.044, 0.034), "tronco", V(sx * 0.034, topo + 0.002, 0.04), "cabeca",
               r=0.009, rh=0.005, corpo=0.5, entra=0.45)
        mangueira(pc, [V(sx * 0.026, 1.03, -0.042), V(sx * 0.04, 1.075, -0.05), V(sx * 0.026, topo, -0.042)], 0.0065,
                  passo=0.008)
    caixa(pc, (0, topo + 0.004, 0.0), (0.09, 0.012, 0.12), CINZA, k=0.003)
    n0 = len(pc.bm.verts)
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
    pc.bm.verts.ensure_lookup_table()
    for i in range(n0, len(pc.bm.verts)):
        pc.bm.verts[i].co.y += PESCOCO
    # a haste curta da cabeça, para trás (não é a "antena" das melhorias, que fica na mochila)
    junta("mastro3", (-0.058, 1.2 + PESCOCO, -0.045), "cabeca")  # (doc §141) a haste balança como mola
    h = extra("haste", "mastro3")
    caixa(h, (-0.058, 1.199 + PESCOCO, -0.045), (0.02, 0.012, 0.02), ESCURA, k=0.003)
    cilindro(h, (-0.058, 1.2 + PESCOCO, -0.045), (-0.065, 1.235 + PESCOCO, -0.14), 0.0035, ACO, 8)
    esfera(h, (-0.065, 1.235 + PESCOCO, -0.14), 0.006, ESCURA, 8)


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
    # (doc §141) cada uma na sua junta, na base, que o jogo balança como mola
    junta("mastro", tuple(afinado("costas", (-0.09, 1.13, -0.235))), "costas")
    junta("mastro2", tuple(afinado("costas", (-0.062, 1.2, -0.215))), "costas")
    a = extra("antena", "mastro")
    caixa(a, (-0.09, 1.122, -0.235), (0.026, 0.02, 0.026), ESCURA, k=0.003)
    cilindro(a, (-0.09, 1.13, -0.235), (-0.09, 1.33, -0.235), 0.004, ACO, 8)
    esfera(a, (-0.09, 1.333, -0.235), 0.0065, ESCURA, 8)
    caixa(pc, (-0.062, 1.198, -0.215), (0.016, 0.014, 0.016), ESCURA, k=0.002)
    a2 = extra("antena2", "mastro2")
    cilindro(a2, (-0.062, 1.2, -0.215), (-0.062, 1.27, -0.215), 0.0035, ACO, 8)
    esfera(a2, (-0.062, 1.272, -0.215), 0.005, ESCURA, 8)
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
        # a ombreira em camadas, de quinas retas: a casca de cima, a lâmina de baixo com o friso escuro entre
        # elas, a nervura cinza em cima e o friso escuro da borda de dentro
        perfil = ((0.296, 0.9, 0.08), (0.296, 0.99, 0.084), (0.27, 1.022, 0.084), (0.165, 1.022, 0.08),
                  (0.15, 0.995, 0.076), (0.165, 0.93, 0.072), (0.23, 0.892, 0.078))
        casca(o, [X(s, x, y, -0.015 + sz * dz) for x, y, dz in perfil for sz in (-1, 1)], CLARA, k=0.008)
        casca(o, [X(s, x, y, -0.015 + sz * dz) for x, y, dz in
                  ((0.292, 0.856, 0.074), (0.294, 0.9, 0.076), (0.225, 0.896, 0.072), (0.215, 0.862, 0.07))
                  for sz in (-1, 1)], CLARA, k=0.006)
        caixa(o, X(s, 0.256, 0.893, -0.015), (0.074, 0.008, 0.158), ESCURA, k=0.002)
        caixa(o, X(s, 0.218, 1.026, -0.015), (0.09, 0.008, 0.11), CINZA, k=0.003)
        caixa(o, X(s, 0.152, 0.965, -0.015), (0.01, 0.06, 0.15), ESCURA, k=0.003)
        pf = Plano(X(s, 0.297, 0.945, -0.015), (0, 0, -s), (0, 1, 0))
        faixa(o, pf, (0.062, -0.035), (-0.062, 0.025), 0.032, LARANJA)
        faixa(o, pf, (0.062, -0.006), (-0.062, 0.044), 0.012, AZUL)
        pfr = Plano(X(s, 0.22, 0.95, 0.0665), (1, 0, 0), (0, 1, 0))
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

        # o pistão de trás do braço (doc §141): do braço de cima ao cotovelo, estica quando o cotovelo dobra
        pistao("triceps" + l, X(s, 0.226, 0.85, -0.066), "ombro" + l, X(s, 0.229, 0.716, -0.057), "cotovelo" + l,
               r=0.0085, rh=0.005, corpo=0.5, entra=0.35)
        # cotovelo: a junta escura larga, com o cubo do lado de fora
        c = malha("cotovelo" + l)
        viga(c, desafinado("cotovelo" + l, X(s, 0.229, 0.733, -0.036)), desafinado("cotovelo" + l, X(s, 0.229, 0.716, -0.057)),
             (0.014, 0.016), (0.014, 0.012), ESCURA, (1, 0, 0), k=0.002)
        cilindro(c, X(s, 0.2, 0.74, -0.015), X(s, 0.29, 0.74, -0.015), 0.042, ESCURA, 20)
        cilindro(c, X(s, 0.29, 0.74, -0.015), X(s, 0.299, 0.74, -0.015), 0.028, CINZA, 18)
        cilindro(c, X(s, 0.29, 0.74, -0.015), X(s, 0.303, 0.74, -0.015), 0.011, ESCURA, 10)
        for x in (0.215, 0.235, 0.255, 0.275):
            cilindro(c, X(s, x, 0.74, -0.015), X(s, x + 0.006, 0.74, -0.015), 0.046, ESCURA, 20)

        # antebraço (na luva, que torce: o +z da luva reta é o lado de fora do braço parado): a placa grande, o
        # painel cinza e os riscos azuis de fora, a faixa azul do pulso e o pulso escuro
        u = malha("luva" + l)
        cx = 0.27
        cilindro(u, X(s, cx, 0.728, -0.015), X(s, cx, 0.7, -0.015), 0.036, ESCURA, 16)
        casca(u, [X(s, cx + sx * 0.054, 0.708, -0.015 + sz * 0.047) for sx in (-1, 1) for sz in (-1, 1)] +
              [X(s, cx + sx * 0.061, 0.646, -0.015 + sz * 0.056) for sx in (-1, 1) for sz in (-1, 1)], CLARA,
              k=0.013)
        caixa(u, X(s, cx, 0.637, -0.015), (0.112, 0.016, 0.1), ESCURA, k=0.004)
        casca(u, [X(s, cx + sx * 0.059, 0.628, -0.015 + sz * 0.054) for sx in (-1, 1) for sz in (-1, 1)] +
              [X(s, cx + sx * 0.062, 0.578, -0.015 + sz * 0.057) for sx in (-1, 1) for sz in (-1, 1)], CLARA,
              k=0.012)
        # de fora (o +z da luva reta): a placa saltada com o painel, as linhas azuis e a faixa, e a grade embaixo
        pu = Plano(X(s, cx, 0.677, 0.038), (1, 0, 0), (0, 0.062, -0.009))
        placa(u, pu, [(-0.04, -0.026), (0.04, -0.026), (0.044, 0.02), (0.03, 0.03), (-0.03, 0.03), (-0.044, 0.02)],
              CLARA, 0.007, k=0.003)
        placa(u, pu, retangulo(-0.022, -0.006, 0.022, 0.016), CINZA, 0.003, 0.007)
        placa(u, pu, retangulo(-0.01, 0.0, 0.01, 0.01), ESCURA, 0.002, 0.01)
        if s > 0:
            faixa(u, pu, (-0.04, -0.022), (0.0, 0.02), 0.012, LARANJA, base=0.007)
        for u0 in (-0.03, 0.03):
            parafuso(u, pu, u0, -0.019, 0.004, 0.007)
        pg = Plano(X(s, cx, 0.603, 0.0425), (1, 0, 0), (0, 0.05, -0.003))
        grade(u, pg, -0.028, -0.012, 0.028, 0.012, 4)
        linhas(u, pg, -0.03, 0.03, -0.018, 2, 0.006, AZUL, 0.002, 0.004)
        # de dentro (o -z): os dois pistões do punho; dos lados, as nervuras escuras
        for dx in (-0.024, 0.024):
            cilindro(u, X(s, cx + dx, 0.705, -0.072), X(s, cx + dx, 0.64, -0.075), 0.008, ESCURA, 10)
            cilindro(u, X(s, cx + dx, 0.64, -0.075), X(s, cx + dx, 0.585, -0.077), 0.0045, ACO, 8)
        for sx in (-1, 1):
            viga(u, X(s, cx + sx * 0.062, 0.7, -0.015), X(s, cx + sx * 0.066, 0.584, -0.015), (0.008, 0.03),
                 (0.008, 0.034), ESCURA, (1, 0, 0), k=0.002)
        # o punho: a cinta azul, o anel escuro com os parafusos e o pulso
        caixa(u, X(s, cx, 0.566, -0.015), (0.13, 0.022, 0.118), AZUL, k=0.006)
        caixa(u, X(s, cx, 0.552, -0.015), (0.118, 0.008, 0.106), ESCURA, k=0.003)
        for i in range(4):
            a = R(45 + i * 90)
            cilindro(u, X(s, cx + 0.06 * math.cos(a), 0.566, -0.015 + 0.054 * math.sin(a)),
                     X(s, cx + 0.066 * math.cos(a), 0.566, -0.015 + 0.06 * math.sin(a)), 0.004, CINZA, 8)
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


# as peças que saíram de uma malha afinada para a junta delas (doc §141) encolhem em volta da junta de antes
AFINAR_PIVO = {"pontaE": "tornozeloE", "pontaD": "tornozeloD", "mastro": "costas", "mastro2": "costas"}


def afinar():
    for nome, pc in list(PECAS.items()) + [(n, pc) for pc, n in EXTRAS]:
        pivo = AFINAR_PIVO.get(nome, nome)
        k = AFINAR.get(pivo.rstrip("ED"))
        if k is None:
            continue
        piv = JUNTAS[pivo][0]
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


# ---------------------------------------------------------------- as armas do RECON-01 (doc §139)
# "os equipamentos dos ombros e armas estão infantis demais ainda": as armas do punho e os dois lançadores das
# costas desenhados no estilo do corpo (chapa branca gasta, metal escuro, sem as bocas coloridas), num glb à parte:
#   blender -b --factory-startup -P tools/robo_recon.py -- armas assets/robo/recon_armas.glb
# Os nomes são os que o jogo procura (`MelhoriasVisual`): arma_<nome>_<lado> (pistola, rajada, canhao, precisao),
# com boca_arma* na ponta, giro* nos canos da rajada e aletas* na precisão; vao_<lado> (a boca escura do punho,
# quando a mão entra); lanca_misseis e lanca_granadas. As armas ficam no espaço da luva (a origem na junta da luva,
# como as malhas dela): a raiz na saída do punho, o cano para -y e o +z para cima quando o braço aponta. Os
# lançadores ficam no espaço do tronco, nos lados da mochila.
SAIDA_PUNHO = V(0.004, -0.166, 0.002)  # a saída do punho, no espaço da luva esquerda (o direito espelha x)
LUVA = V(0.27, 0.715, -0.015)  # a junta da luva esquerda no modelo (para a poeira do shader)


def _no(nome, pos, mae=None, pos_mae=V(0, 0, 0)):
    e = bpy.data.objects.new(nome, None)
    e.empty_display_size = 0.02
    pecas3d.col.objects.link(e)
    e.location = G2B @ (pos - pos_mae)
    if mae is not None:
        e.parent = mae
    return e


def _malha_no(pc, e, repouso):
    """A malha da peça `pc` (com o pivô no lugar do nó `e`) presa em `e`; `repouso` leva o pivô para o modelo
    parado, onde o shader põe a poeira."""
    ob = pecas3d.objeto(pc)
    ob.parent = e
    ob.location = (0, 0, 0)
    uv_repouso(ob, pc.pivo + repouso)
    return ob


def _anel_parafusos(pc, c, r, y, n, raio_p=0.003):
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        cilindro(pc, c + V(r * math.cos(a), y, r * math.sin(a)), c + V(r * math.cos(a), y - 0.004, r * math.sin(a)),
                 raio_p, CINZA, 8)


def _boca_quebra(pc, c, y0, comp, larg, alto, fendas):
    """Um freio de boca: o bloco escuro com as fendas dos lados."""
    caixa(pc, c + V(0, y0 - comp * 0.5, 0), (larg, comp, alto), ESCURA, k=0.003)
    for i in range(fendas):
        y = y0 - comp * (i + 1) / (fendas + 1)
        for sx in (-1, 1):
            caixa(pc, c + V(sx * larg * 0.5, y, 0), (0.004, comp * 0.12, alto * 0.62), VIDRO, k=0.0)


def arma_pistola(pc, c, s):
    cilindro(pc, c + V(0, 0.004, 0), c + V(0, -0.016, 0), 0.04, ESCURA, 18)
    _anel_parafusos(pc, c, 0.034, -0.004, 6)
    caixa(pc, c + V(0, -0.052, 0.0), (0.05, 0.07, 0.052), CINZA, k=0.006)
    casca(pc, [c + V(x, y, z) for x in (-0.03, 0.03) for y, z in
               ((-0.018, 0.026), (-0.018, 0.034), (-0.09, 0.024), (-0.086, 0.036))], CLARA, k=0.006)
    for sx in (-1, 1):
        casca(pc, [c + V(sx * x, y, z) for x in (0.026, 0.032) for y, z in
                   ((-0.02, -0.022), (-0.02, 0.022), (-0.08, -0.02), (-0.08, 0.02))], CLARA, k=0.004)
        for i in range(3):
            caixa(pc, c + V(sx * 0.0325, -0.034 - i * 0.012, -0.002), (0.002, 0.006, 0.026), ESCURA, k=0.0)
    caixa(pc, c + V(0, -0.052, 0.04), (0.012, 0.05, 0.006), ESCURA, k=0.001)
    caixa(pc, c + V(0, -0.034, 0.046), (0.014, 0.01, 0.008), ESCURA, k=0.001)
    cilindro(pc, c + V(0, -0.086, 0.004), c + V(0, -0.12, 0.004), 0.017, ESCURA, 16)
    for i in range(3):
        y = -0.092 - i * 0.01
        cilindro(pc, c + V(0, y, 0.004), c + V(0, y - 0.004, 0.004), 0.0185, CINZA, 16)
    cilindro(pc, c + V(0, -0.12, 0.004), c + V(0, -0.14, 0.004), 0.011, ESCURA, 12)
    _boca_quebra(pc, c + V(0, 0, 0.004), -0.138, 0.022, 0.03, 0.024, 2)
    faixa(pc, Plano(c + V(s * 0.035, -0.05, 0.0), (0, 1, 0) if s > 0 else (0, -1, 0), (0, 0, 1)),
          (-0.018, -0.006), (0.018, -0.006), 0.004, LARANJA, 0.0015)
    return V(0, -0.162, 0.004)


def arma_rajada(pc, giro, c, s):
    cilindro(pc, c + V(0, 0.004, 0), c + V(0, -0.016, 0), 0.042, ESCURA, 18)
    _anel_parafusos(pc, c, 0.036, -0.004, 6)
    cilindro(pc, c + V(0, -0.016, 0), c + V(0, -0.07, 0), 0.04, CINZA, 20)
    for y in (-0.024, -0.062):
        cilindro(pc, c + V(0, y, 0), c + V(0, y - 0.005, 0), 0.042, ESCURA, 20)
    casca(pc, [c + V(x, y, z) for x in (-0.034, 0.034) for y, z in
               ((-0.022, 0.034), (-0.022, 0.046), (-0.068, 0.034), (-0.064, 0.046))], CLARA, k=0.005)
    caixa(pc, c + V(s * 0.05, -0.045, -0.006), (0.026, 0.05, 0.042), CINZA, k=0.004)
    caixa(pc, c + V(s * 0.064, -0.045, -0.006), (0.004, 0.036, 0.028), ESCURA, k=0.001)
    mangueira(pc, [c + V(s * 0.05, -0.02, -0.01), c + V(s * 0.046, -0.008, 0.012), c + V(s * 0.03, -0.014, 0.03)],
              0.006, passo=0.007)
    # o giro: os seis canos, as duas braçadeiras e o eixo, em volta do eixo do braço
    g = giro.pivo
    cilindro(giro, g + V(0, 0, 0), g + V(0, -0.15, 0), 0.008, ESCURA, 10)
    for i in range(6):
        a = math.tau * i / 6
        p = V(0.019 * math.cos(a), 0, 0.019 * math.sin(a))
        cilindro(giro, g + p, g + p + V(0, -0.15, 0), 0.0068, ESCURA, 10)
        cilindro(giro, g + p + V(0, -0.15, 0), g + p + V(0, -0.152, 0), 0.0045, VIDRO, 8)
    for y, r in ((-0.012, 0.031), (-0.09, 0.03), (-0.14, 0.029)):
        cilindro(giro, g + V(0, y, 0), g + V(0, y - 0.008, 0), r, CINZA if y > -0.1 else ESCURA, 18)
    return V(0, -0.225, 0)


def arma_canhao(pc, c, s):
    cilindro(pc, c + V(0, 0.004, 0), c + V(0, -0.016, 0), 0.044, ESCURA, 18)
    _anel_parafusos(pc, c, 0.038, -0.004, 8)
    caixa(pc, c + V(0, -0.05, 0), (0.07, 0.066, 0.066), ESCURA, k=0.008)
    for sx in (-1, 1):
        casca(pc, [c + V(sx * x, y, z) for x in (0.035, 0.041) for y, z in
                   ((-0.02, -0.028), (-0.02, 0.028), (-0.08, -0.024), (-0.08, 0.024))], CLARA, k=0.004)
    casca(pc, [c + V(x, y, z) for x in (-0.03, 0.03) for y, z in
               ((-0.02, 0.033), (-0.02, 0.041), (-0.08, 0.033), (-0.08, 0.04))], CLARA, k=0.004)
    caixa(pc, c + V(0, -0.05, 0.043), (0.026, 0.03, 0.006), CINZA, k=0.002)
    for i in range(4):
        y = -0.088 - i * 0.017
        cilindro(pc, c + V(0, y, 0), c + V(0, y - 0.009, 0), 0.036, CINZA, 20)
        cilindro(pc, c + V(0, y - 0.009, 0), c + V(0, y - 0.017, 0), 0.03, ESCURA, 20)
    cilindro(pc, c + V(0, -0.08, 0), c + V(0, -0.2, 0), 0.024, ESCURA, 18)
    cilindro(pc, c + V(0, -0.196, 0), c + V(0, -0.224, 0), 0.032, ESCURA, 18)
    for i in range(4):
        a = math.tau * (i + 0.5) / 4
        caixa(pc, c + V(0.031 * math.cos(a), -0.21, 0.031 * math.sin(a)), (0.008, 0.016, 0.008), VIDRO, k=0.0)
    cilindro(pc, c + V(0, -0.2245, 0), c + V(0, -0.226, 0), 0.02, VIDRO, 16)
    return V(0, -0.228, 0)


def arma_precisao(pc, aletas, c, s):
    cilindro(pc, c + V(0, 0.004, 0), c + V(0, -0.016, 0), 0.038, ESCURA, 18)
    _anel_parafusos(pc, c, 0.032, -0.004, 6)
    caixa(pc, c + V(0, -0.055, 0), (0.042, 0.08, 0.046), ESCURA, k=0.005)
    casca(pc, [c + V(x, y, z) for x in (-0.025, 0.025) for y, z in
               ((-0.018, 0.022), (-0.018, 0.03), (-0.096, 0.022), (-0.09, 0.03))], CLARA, k=0.004)
    for sx in (-1, 1):
        caixa(pc, c + V(sx * 0.0225, -0.06, -0.004), (0.004, 0.05, 0.03), CINZA, k=0.001)
    # a luneta em cima, com os dois apoios e a lente
    for y in (-0.03, -0.08):
        caixa(pc, c + V(0, y, 0.037), (0.012, 0.01, 0.014), ESCURA, k=0.001)
    cilindro(pc, c + V(0, -0.012, 0.05), c + V(0, -0.106, 0.05), 0.012, ESCURA, 14)
    cilindro(pc, c + V(0, -0.1, 0.05), c + V(0, -0.112, 0.05), 0.015, ESCURA, 14)
    cilindro(pc, c + V(0, -0.112, 0.05), c + V(0, -0.1135, 0.05), 0.011, LENTE, 12)
    cilindro(pc, c + V(0, -0.006, 0.05), c + V(0, -0.012, 0.05), 0.01, CINZA, 12)
    # o cano longo, com a camisa e o freio
    cilindro(pc, c + V(0, -0.09, 0), c + V(0, -0.18, 0), 0.013, CINZA, 14)
    for i in range(4):
        y = -0.1 - i * 0.02
        cilindro(pc, c + V(0, y, 0), c + V(0, y - 0.005, 0), 0.0145, ESCURA, 14)
    cilindro(pc, c + V(0, -0.18, 0), c + V(0, -0.285, 0), 0.0085, ESCURA, 12)
    _boca_quebra(pc, c, -0.28, 0.024, 0.022, 0.022, 2)
    # as aletas: quatro estabilizadores perto da boca, que abrem quando a arma termina de sair
    a = aletas.pivo
    for i in range(4):
        ang = math.tau * i / 4
        d = V(math.cos(ang), 0, math.sin(ang))
        casca(aletas, [a + d * r + V(0, y, 0) + V(-d.z, 0, d.x) * w for r, y in
                       ((0.011, 0.0), (0.011, -0.04), (0.026, -0.012), (0.026, -0.034)) for w in (-0.0015, 0.0015)],
              ESCURA, k=0.0)
    return V(0, -0.306, 0)


def lancador_misseis(pc, c, s):
    """O casulo de mísseis: a caixa blindada com as quatro tampas em cima (os mísseis escondidos), a placa de fora
    com os riscos e o aviso, a base escura que gira e o braço até a mochila."""
    caixa(pc, c + V(0, 0, 0), (0.072, 0.11, 0.092), CLARA, k=0.008)
    caixa(pc, c + V(0, 0.058, 0), (0.066, 0.008, 0.086), ESCURA, k=0.002)
    for i in range(4):
        x = (i % 2 - 0.5) * 0.032
        z = (i // 2 - 0.5) * 0.04
        caixa(pc, c + V(x, 0.063, z), (0.026, 0.004, 0.032), CINZA, k=0.002)
        caixa(pc, c + V(x, 0.066, z), (0.016, 0.002, 0.004), ESCURA, k=0.0)
    pl = Plano(c + V(s * 0.036, 0, 0), (0, 0, -s), (0, 1, 0))
    placa(pc, pl, [(-0.04, -0.045), (0.04, -0.045), (0.04, 0.03), (0.026, 0.045), (-0.04, 0.045)], CLARA, 0.006,
          k=0.003)
    linhas(pc, pl, -0.028, 0.0, 0.03, 3, 0.01, ESCURA, 0.002, 0.004, 0.006)
    for i in range(3):
        faixa(pc, pl, (0.008 + i * 0.01, -0.036), (0.016 + i * 0.01, -0.02), 0.004, LARANJA, 0.002, 0.006)
    for z in (-0.034, 0.034):
        parafuso(pc, pl, z, -0.036, 0.003, 0.006)
    caixa(pc, c + V(0, -0.064, 0), (0.05, 0.02, 0.06), ESCURA, k=0.004)
    cilindro(pc, c + V(-s * 0.03, -0.064, 0), c + V(-s * 0.07, -0.064, 0), 0.016, ESCURA, 14)


def lancador_granadas(pc, c, s):
    """O lançador de granadas: três tubos curtos em feixe, presos por duas cintas, com o escudo branco de fora, a
    culatra escura embaixo e o braço até a mochila."""
    for i in range(3):
        a = math.tau * i / 3 + math.pi / 2
        p = V(0.021 * math.cos(a), 0, 0.021 * math.sin(a))
        cilindro(pc, c + p + V(0, -0.05, 0), c + p + V(0, 0.07, 0), 0.017, ESCURA, 14)
        cilindro(pc, c + p + V(0, 0.07, 0), c + p + V(0, 0.071, 0), 0.012, VIDRO, 12)
    for y in (-0.02, 0.045):
        cilindro(pc, c + V(0, y, 0), c + V(0, y + 0.012, 0), 0.044, CINZA, 18)
    pl = Plano(c + V(s * 0.046, 0.0, 0), (0, 0, -s), (0, 1, 0))
    casca(pc, [c + V(s * x, y, z) for x in (0.04, 0.05) for y, z in
               ((-0.05, -0.04), (-0.05, 0.04), (0.06, -0.036), (0.06, 0.036))], CLARA, k=0.004)
    linhas(pc, pl, -0.024, 0.024, 0.04, 2, 0.01, ESCURA, 0.002, 0.004, 0.006)
    caixa(pc, c + V(0, -0.064, 0), (0.07, 0.026, 0.07), ESCURA, k=0.006)
    cilindro(pc, c + V(-s * 0.03, -0.064, 0), c + V(-s * 0.07, -0.064, 0), 0.016, ESCURA, 14)


LANCADORES = {"lanca_misseis": (1, lancador_misseis), "lanca_granadas": (-1, lancador_granadas)}
LANCA_POS = V(0.19, 1.0, -0.2)  # o meio do lançador da esquerda, no modelo (o da direita espelha x)
LANCA_INCLINA = 20.0  # graus para a frente: os mísseis e as granadas saem para cima e um pouco para a frente


def armas_glb():
    tudo = []
    for s, l in LADOS:
        c = X(s, SAIDA_PUNHO.x, SAIDA_PUNHO.y, SAIDA_PUNHO.z)
        repouso = X(s, LUVA.x, LUVA.y, LUVA.z)
        vao = _no("vao_" + l, c)
        pv = Peca("vao_disco_" + l, c)
        cilindro(pv, c + V(0, 0.001, 0), c + V(0, -0.001, 0), 0.043, VIDRO, 20)
        tudo += [vao, _malha_no(pv, vao, repouso)]
        for nome in ("pistola", "rajada", "canhao", "precisao"):
            raiz = _no("arma_%s_%s" % (nome, l), c)
            tudo.append(raiz)
            pc = Peca("arma_%s_%s_casco" % (nome, l), c)
            if nome == "rajada":
                gp = c + V(0, -0.07, 0)
                giro_no = _no("giro_rajada_" + l, gp, raiz, c)
                gpc = Peca("arma_rajada_%s_canos" % l, gp)
                boca = arma_rajada(pc, gpc, c, s)
                tudo += [giro_no, _malha_no(gpc, giro_no, repouso)]
            elif nome == "precisao":
                ap = c + V(0, -0.24, 0)
                al_no = _no("aletas_precisao_" + l, ap, raiz, c)
                apc = Peca("arma_precisao_%s_aletas" % l, ap)
                boca = arma_precisao(pc, apc, c, s)
                tudo += [al_no, _malha_no(apc, al_no, repouso)]
            elif nome == "canhao":
                boca = arma_canhao(pc, c, s)
            else:
                boca = arma_pistola(pc, c, s)
            tudo.append(_malha_no(pc, raiz, repouso))
            tudo.append(_no("boca_arma_%s_%s" % (nome, l), c + boca, raiz, c))
    tronco = JUNTAS["tronco"][0]
    for nome, (s, fazer) in LANCADORES.items():
        c = X(s, LANCA_POS.x, LANCA_POS.y, LANCA_POS.z)
        raiz = _no(nome, c - tronco)
        pc = Peca(nome + "_casco", c)
        fazer(pc, c, s)
        giro = Matrix.Translation(c) @ Matrix.Rotation(R(LANCA_INCLINA), 4, "X") @ Matrix.Translation(-c)
        bmesh.ops.transform(pc.bm, matrix=giro, verts=pc.bm.verts)
        # o braço do lançador até a mochila (sem inclinar)
        caixa(pc, c + V(-s * 0.06, -0.064, 0.0), (0.03, 0.03, 0.05), ESCURA, k=0.004)
        tudo += [raiz, _malha_no(pc, raiz, V(0, 0, 0))]
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in tudo:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = tudo[0]
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_image_format="NONE")
    malhas = [ob for ob in tudo if ob.type == "MESH"]
    tris = sum(sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in malhas)
    print("ok %s (%d malhas, %d triângulos)" % (SAIDA, len(malhas), tris))
    return tudo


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
    # PREVIA_ZOOM="escala,y": a câmera mais perto (o tamanho da vista em metros e a altura do meio)
    zoom = os.environ.get("PREVIA_ZOOM")
    escala, meio_y = (float(x) for x in zoom.split(",")) if zoom else (1.5, 0.66)
    cam_d.ortho_scale = escala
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
        de, para = de + V(0, meio_y - 0.66, 0), para + V(0, meio_y - 0.66, 0)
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
elif MODO == "armas":
    armas_glb()
else:
    previa()
