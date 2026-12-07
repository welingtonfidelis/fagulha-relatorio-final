# O robô do jogador (doc §145): o RECON-01 leve "L1, o patrulheiro" da folha da §144, com o suporte "C2, disco
# giratório" nas costas. Referência dele: o robô batedor do filme Chappie, nas proporções (ombros a 18 % da altura,
# braços e pernas de gente), nas juntas escuras à mostra e nas placas brancas finas por cima; a cara e as antenas
# dele não: a cabeça é o nosso módulo de sensores (as lentes do LiDAR), com a pintura gasta, as faixas laranja e
# azul e a mochila. As armas ficam do jeito convencional (gatilho, carregador): a pistola no coldre da coxa direita
# e as duas armas grandes em pé nas costas, a coronha para cima, presas nas duas travas do disco; na troca o disco
# gira e as travas giram ao contrário (como numa roda-gigante), então a arma escolhida chega em pé atrás do ombro
# direito. As mãos têm três dedos e o polegar, cada um com duas falanges, e o indicador fica no gatilho.
#
#   blender -b --factory-startup -P tools/robo_recon.py -- exportar assets/robo/recon.glb
#   blender -b --factory-startup -P tools/robo_recon.py -- previa /caminho/folha.png
#
# As juntas têm os nomes que o `ArmaduraVisual` anima (andar, mirar, pular, sentar):
#   raiz > quadrilE/D > joelhoE/D > tornozeloE/D > pontaE/D (a perna de gente; o jarrete da perna de lobo saiu)
#   raiz > tronco > cabeca; costas (> podE/D, aletaE/D, disco > travaE/D > pesada, fuzil); ombroE/D > cotoveloE/D >
#          luvaE/D > punhoE/D > indE/D, medE/D, anelE/D (> ind2, med2, anel2), polE/D (> pol2), pegaE/D, bocaE/D
#   quadrilD > coldre > pistola > boca_pistola
# A `pega` é o meio do cabo na mão fechada: a arma na mão fica presa nela, na mesma orientação em que fica no coldre
# (o cano para baixo, o topo da arma para a frente), então o braço levantado para a frente aponta o cano.
# As peças que funcionam (doc §141), cada uma na sua junta, que o jogo move a cada quadro:
#   - os pistões: o corpo em `pc_<nome>` e a haste em `ph_<nome>`, presos em juntas diferentes e apontados um para o
#     outro; a mola do amortecedor em `pm_<nome>`, que encolhe;
#   - os dedos dos pés em `pontaE/D` (filha do tornozelo), que dobram na dobradiça;
#   - as antenas em `mastro`, `mastro2` (da mochila) e `mastro3` (a haste da cabeça), que balançam.
# Cada junta é um nó vazio; a malha dela é a filha `casco_<junta>`, com a origem na junta. As malhas com nome que o
# jogo procura: chama_pe e brasa_pe (o jato dos pés), chama_estab e brasa_estab (os das costas). A antena é o
# mastro da mochila.
#
# Coordenadas do modelo do jogo (y para cima, a FRENTE EM +Z; o jogo vira o modelo), com o lado esquerdo dele (E)
# em +X. Em metros do modelo (o jogo não escala: com o porte de 0,48 o robô tem 1,25 m; a folha da §144 media em
# "2,6 m", a metade disto). Materiais por família, como os do robo_v2 (o jogo troca pelos dele): placa_clara,
# placa_escura, placa_cinza, laranja, detalhe (o azul), vidro, lente, calor, chama, borracha e aco.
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


QUADRIL = V(0.072, 0.6, 0.0)  # as juntas do lado esquerdo (o direito espelha x)
JOELHO = V(0.078, 0.33, 0.006)
TORNOZELO = V(0.08, 0.062, -0.006)
PONTA = V(0.08, 0.016, 0.072)  # a dobradiça dos dedos do pé
OMBRO = V(0.138, 0.935, -0.012)
COTOVELO = V(0.162, 0.722, -0.022)
ANTEBRACO = V(0.163, 0.706, -0.022)  # a luva: o antebraço, que pode torcer
PUNHO = V(0.178, 0.515, -0.012)
NOS = 0.467  # a altura dos nós dos dedos
DEDO_X = 0.171  # os dedos saem do lado de dentro da palma (a palma olha para o corpo)
DEDOS = (("ind", 0.006), ("med", -0.012), ("anel", -0.03))  # o indicador na frente: é o do gatilho
FALANGE = (0.024, 0.021)
POLEGAR = (V(0.166, 0.498, 0.018), V(0.159, 0.479, 0.033), V(0.152, 0.463, 0.04))  # a base, a junta e a ponta
PEGA = V(0.159, 0.4825, -0.012)  # o meio do cabo na mão fechada (lado esquerdo)
# o saque da pistola (doc §145): o braço direito desce um pouco para trás e para dentro até o cabo da pistola no
# coldre; o jogo usa estes mesmos ângulos (`ArmaduraVisual.SAQUE`), então a mão chega onde o cabo está
SAQUE_OMBRO = (4.0, 3.0)  # graus em x e em z do ombro direito
SAQUE_COTOVELO = 0.0
DISCO = V(0, 0.86, -0.178)
TRAVA = (V(0.076, 0.86, -0.24), V(-0.076, 0.86, -0.205))  # a da esquerda mais funda: as armas passam uma pela outra
PRESA = 0.33  # onde a trava abraça a arma, da coronha (entre a mira e a proteção do cano)


def _rx(g):
    return Matrix.Rotation(R(g), 3, "X")


def _rz(g):
    return Matrix.Rotation(R(g), 3, "Z")


def no_saque(p):
    """Onde o ponto `p` da mão direita fica com o braço na pose do saque (a rotação das juntas é Rx·Rz, a da Godot)."""
    om = X(-1, OMBRO.x, OMBRO.y, OMBRO.z)
    co = X(-1, COTOVELO.x, COTOVELO.y, COTOVELO.z)
    p1 = co + _rx(SAQUE_COTOVELO) @ (Vector(p) - co)
    return om + _rx(SAQUE_OMBRO[0]) @ _rz(SAQUE_OMBRO[1]) @ (p1 - om)


COLDRE = no_saque(X(-1, PEGA.x, PEGA.y, PEGA.z))  # o meio do cabo da pistola guardada

junta("raiz", (0, 0.62, 0))
junta("tronco", (0, 0.68, -0.005), "raiz")
junta("cabeca", (0, 0.995, 0.002), "tronco")
junta("costas", (0, 0.905, -0.09), "tronco")
junta("disco", tuple(DISCO), "costas")
for s, l in LADOS:
    junta("quadril" + l, tuple(X(s, QUADRIL.x, QUADRIL.y, QUADRIL.z)), "raiz")
    junta("joelho" + l, tuple(X(s, JOELHO.x, JOELHO.y, JOELHO.z)), "quadril" + l)
    junta("tornozelo" + l, tuple(X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z)), "joelho" + l)
    junta("ponta" + l, tuple(X(s, PONTA.x, PONTA.y, PONTA.z)), "tornozelo" + l)
    junta("ombro" + l, tuple(X(s, OMBRO.x, OMBRO.y, OMBRO.z)), "tronco")
    junta("cotovelo" + l, tuple(X(s, COTOVELO.x, COTOVELO.y, COTOVELO.z)), "ombro" + l)
    junta("luva" + l, tuple(X(s, ANTEBRACO.x, ANTEBRACO.y, ANTEBRACO.z)), "cotovelo" + l)
    junta("punho" + l, tuple(X(s, PUNHO.x, PUNHO.y, PUNHO.z)), "luva" + l)
    junta("pega" + l, tuple(X(s, PEGA.x, PEGA.y, PEGA.z)), "punho" + l)
    # de onde o tiro sai sem arma na mão: na frente do punho fechado
    junta("boca" + l, tuple(X(s, 0.162, 0.43, 0.0)), "punho" + l)
    for nome, z in DEDOS:
        junta(nome + l, tuple(X(s, DEDO_X, NOS, z)), "punho" + l)
        junta(nome + "2" + l, tuple(X(s, DEDO_X, NOS - FALANGE[0], z)), nome + l)
    junta("pol" + l, tuple(X(s, POLEGAR[0].x, POLEGAR[0].y, POLEGAR[0].z)), "punho" + l)
    junta("pol2" + l, tuple(X(s, POLEGAR[1].x, POLEGAR[1].y, POLEGAR[1].z)), "pol" + l)
    junta("pod" + l, tuple(X(s, 0.068, 0.792, -0.13)), "costas")
    junta("aleta" + l, tuple(X(s, 0.08, 1.0, -0.13)), "costas")
    for i in range(3):
        junta("aleta%s%d" % (l, i), tuple(X(s, 0.08, 1.0, -0.13)), "aleta" + l)
for (s, l), t in zip(LADOS, TRAVA):
    junta("trava" + l, tuple(t), "disco")
junta("pesada", tuple(TRAVA[0] + V(0, 0, -0.024)), "travaE")
junta("fuzil", tuple(TRAVA[1] + V(0, 0, -0.024)), "travaD")
junta("coldre", tuple(COLDRE), "quadrilD")
junta("pistola", tuple(COLDRE), "coldre")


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



# ---------------------------------------------------------------- ajudas de forma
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


# ---------------------------------------------------------------- o corpo L1 (doc §145)
def _no_membro(a, b, y):
    """O ponto do eixo de um membro de `a` a `b` na altura `y` (os membros são quase em pé)."""
    a, b = Vector(a), Vector(b)
    t = (y - a.y) / (b.y - a.y)
    return a + (b - a) * t


def _casca_membro(pc, a, b, secoes, mat, k=0.008, s=1):
    """Uma placa em volta de um membro de `a` a `b`: cada seção é (y, meia largura de fora, meia largura de dentro,
    frente, trás), medidas do eixo; `s` é o lado (a largura de fora vai para +x no esquerdo)."""
    pts = []
    for y, fora, dentro, fr, tr in secoes:
        c = _no_membro(a, b, y)
        for dx in (s * fora, -s * dentro):
            for dz in (fr, -tr):
                pts.append(c + Vector((dx, 0, dz)))
    casca(pc, pts, mat, k)


def _junta_x(pc, c, x0, x1, r, s=1, tampa=True):
    """Uma junta redonda em x (o eixo de um joelho, de um cotovelo): o cilindro escuro, a tampa cinza do lado de fora
    e o ponto laranja no meio dela."""
    c = Vector(c)
    cilindro(pc, V(s * x0, c.y, c.z), V(s * x1, c.y, c.z), r, ESCURA, 18)
    if tampa:
        cilindro(pc, V(s * x1, c.y, c.z), V(s * (x1 + 0.004), c.y, c.z), r * 0.72, CINZA, 16)
        cilindro(pc, V(s * x1, c.y, c.z), V(s * (x1 + 0.006), c.y, c.z), r * 0.3, LARANJA, 10)


def bacia():
    pc = malha("raiz")
    # o núcleo escuro e o cinto com os frisos cinza
    caixa(pc, (0, 0.61, -0.004), (0.112, 0.072, 0.096), ESCURA, k=0.014)
    caixa(pc, (0, 0.655, -0.004), (0.13, 0.024, 0.112), ESCURA, k=0.007)
    for y in (0.645, 0.665):
        caixa(pc, (0, y, -0.004), (0.134, 0.004, 0.116), CINZA, k=0.0015)
    # a placa branca da frente, pendurada no cinto, e a de trás
    casca(pc, [V(sx * 0.046, 0.646, z) for sx in (-1, 1) for z in (0.05, 0.062)] +
          [V(sx * 0.024, 0.566, z) for sx in (-1, 1) for z in (0.043, 0.055)], CLARA, k=0.007)
    pf = Plano((0, 0.606, 0.06), (1, 0, 0), (0, 0.08, 0.007))
    placa(pc, pf, retangulo(-0.016, -0.004, 0.016, 0.02), CINZA, 0.003, k=0.001)
    for u in (-0.024, 0.024):
        parafuso(pc, pf, u, 0.03, 0.0032)
    casca(pc, [V(sx * 0.05, 0.648, z) for sx in (-1, 1) for z in (-0.054, -0.066)] +
          [V(sx * 0.032, 0.575, z) for sx in (-1, 1) for z in (-0.048, -0.06)], CLARA, k=0.007)
    # as caixas dos motores das coxas
    for s, _ in LADOS:
        cilindro(pc, X(s, 0.03, QUADRIL.y, 0), X(s, 0.05, QUADRIL.y, 0), 0.033, ESCURA, 20)
        cilindro(pc, X(s, 0.046, QUADRIL.y, 0), X(s, 0.051, QUADRIL.y, 0), 0.037, CINZA, 20)


def pernas():
    for s, l in LADOS:
        h = X(s, QUADRIL.x, QUADRIL.y, QUADRIL.z)
        k = X(s, JOELHO.x, JOELHO.y, JOELHO.z)
        t = X(s, TORNOZELO.x, TORNOZELO.y, TORNOZELO.z)
        # ---- a coxa: o motor do quadril do lado de fora, o osso escuro e a placa branca por cima (aberta atrás)
        q = malha("quadril" + l)
        cilindro(q, X(s, 0.053, h.y, 0), X(s, 0.11, h.y, 0), 0.029, ESCURA, 20)
        cilindro(q, X(s, 0.11, h.y, 0), X(s, 0.115, h.y, 0), 0.021, CINZA, 16)
        cilindro(q, X(s, 0.11, h.y, 0), X(s, 0.118, h.y, 0), 0.008, ESCURA, 10)
        pq = Plano(X(s, 0.115, h.y, 0), (0, 0, s), (0, 1, 0))
        for i in range(6):
            a = R(i * 60 + 30)
            parafuso(q, pq, 0.0155 * math.cos(a), 0.0155 * math.sin(a), 0.0024)
        viga(q, h + V(0, -0.025, 0), k + V(0, 0.022, 0), (0.034, 0.036), (0.03, 0.032), ESCURA, (1, 0, 0), k=0.006)
        _casca_membro(q, h, k, ((0.57, 0.04, 0.036, 0.042, 0.012), (0.47, 0.038, 0.034, 0.045, 0.014),
                                (0.39, 0.03, 0.028, 0.036, 0.006)), CLARA, k=0.01, s=s)
        # a placa da frente saltada, com a faixa laranja na esquerda, e os riscos de fora
        fr = _no_membro(h, k, 0.48)
        pf = Plano(fr + Vector((0, 0, 0.045)), (1, 0, 0), (k - h).normalized() * -1)
        placa(q, pf, [(-0.026, -0.05), (0.026, -0.05), (0.03, 0.04), (0.02, 0.062), (-0.02, 0.062), (-0.03, 0.04)],
              CLARA, 0.005, k=0.002)
        if s > 0:
            faixa(q, pf, (-0.024, -0.034), (0.026, 0.03), 0.016, LARANJA, base=0.005)
        else:
            placa(q, pf, retangulo(-0.016, -0.044, 0.016, -0.036), ESCURA, 0.002, 0.005)
        po = Plano(fr + Vector((s * 0.038, 0, 0)), (0, 0, -s), (0, 1, 0))
        linhas(q, po, -0.015, 0.012, 0.03, 3, 0.01, CINZA, 0.002, 0.003)
        # a mangueira de fora, do motor do quadril para o joelho
        mangueira(q, [X(s, 0.112, 0.575, -0.02), X(s, 0.122, 0.48, -0.018), X(s, 0.112, 0.39, -0.012),
                      X(s, 0.1, 0.355, -0.01)], 0.0055, passo=0.008)
        # o pistão do joelho (doc §145): o corpo atrás da coxa e a haste num ressalto da canela atrás do joelho;
        # encolhe quando o joelho dobra
        pistao("joelho" + l, X(s, JOELHO.x, 0.53, -0.04), "quadril" + l, X(s, JOELHO.x, k.y + 0.008, -0.05),
               "joelho" + l, r=0.011, rh=0.006, corpo=0.5, entra=0.42)
        for dx in (-0.016, 0.016):
            viga(q, X(s, JOELHO.x + dx, 0.552, -0.012), X(s, JOELHO.x + dx, 0.53, -0.04), (0.005, 0.02), (0.005, 0.016),
                 CINZA, (1, 0, 0), k=0.002)

        # ---- o joelho e a canela: a junta, a joelheira laranja, o osso, a placa da frente, o amortecedor atrás
        j = malha("joelho" + l)
        _junta_x(j, k, JOELHO.x - 0.03, JOELHO.x + 0.03, 0.023, s)
        arco(j, k, (0, 0, 1), (0, 1, 0), 0.026, 0.034, [(-0.026, -62), (0.026, -62), (0.026, 38), (-0.026, 38)],
             LARANJA)
        if s < 0:
            arco(j, k, (0, 0, 1), (0, 1, 0), 0.0335, 0.0355, [(-0.024, -30), (0.024, -10), (0.024, 0), (-0.024, -20)],
                 AZUL)
        viga(j, k + V(0, -0.02, 0), t + V(0, 0.026, 0), (0.028, 0.03), (0.024, 0.026), ESCURA, (1, 0, 0), k=0.005)
        _casca_membro(j, k, t, ((0.3, 0.032, 0.03, 0.036, -0.004), (0.2, 0.031, 0.029, 0.034, -0.006),
                                (0.12, 0.028, 0.026, 0.03, -0.008)), CLARA, k=0.009, s=s)
        pc_ = Plano(_no_membro(k, t, 0.21) + Vector((0, 0, 0.035)), (1, 0, 0), (0, 1, 0))
        placa(j, pc_, [(-0.02, -0.07), (0.02, -0.07), (0.024, 0.06), (0.012, 0.08), (-0.012, 0.08), (-0.024, 0.06)],
              CLARA, 0.004, k=0.0015)
        linhas(j, pc_, -0.012, 0.012, 0.05, 3, 0.008, CINZA, 0.0018, 0.003, 0.004)
        # o ressalto atrás do joelho, onde a haste do pistão prende
        alca = X(s, JOELHO.x, k.y + 0.008, -0.05)
        for dx in (-0.014, 0.014):
            viga(j, X(s, JOELHO.x + dx, k.y - 0.012, -0.012), alca + Vector((dx, 0, 0)), (0.005, 0.022),
                 (0.005, 0.016), CINZA, (1, 0, 0), k=0.002)
        cilindro(j, alca - Vector((0.018, 0, 0)), alca + Vector((0.018, 0, 0)), 0.006, ACO, 10)
        # o amortecedor do tornozelo (doc §141), atrás da canela, com a mola laranja: encolhe quando o calcanhar sobe
        pistao("amortecedor" + l, X(s, TORNOZELO.x, 0.27, -0.034), "joelho" + l,
               X(s, TORNOZELO.x, 0.078, -0.05), "tornozelo" + l, r=0.012, rh=0.006, corpo=0.5, entra=0.5,
               mola=LARANJA)
        for dx in (-0.014, 0.014):
            viga(j, X(s, TORNOZELO.x + dx, 0.29, -0.008), X(s, TORNOZELO.x + dx, 0.27, -0.034), (0.005, 0.02),
                 (0.005, 0.016), CINZA, (1, 0, 0), k=0.002)
        mangueira(j, [X(s, 0.105, 0.31, -0.008), X(s, 0.112, 0.22, -0.016), X(s, 0.104, 0.1, -0.012)], 0.005,
                  passo=0.008)

        # ---- o pé (doc §139: bipartido, o calcanhar e os dedos no chão e o meio erguido), com o jato no meio
        p = malha("tornozelo" + l)
        _junta_x(p, t, TORNOZELO.x - 0.026, TORNOZELO.x + 0.026, 0.019, s)
        for sx in (1, -1):
            casca(p, [X(s, TORNOZELO.x + sx * x, y, z) for x in (0.028, 0.033) for y, z in
                      ((0.068, -0.02), (0.068, 0.012), (0.03, -0.03), (0.03, 0.026))], ESCURA, k=0.003)
        caixa(p, X(s, TORNOZELO.x, 0.006, -0.03), (0.06, 0.012, 0.052), BORRACHA, k=0.004)
        casca(p, [X(s, TORNOZELO.x + sx * 0.031, y, z) for sx in (-1, 1) for y, z in
                  ((0.012, -0.058), (0.012, -0.004), (0.046, -0.05), (0.05, -0.01))], CLARA, k=0.008)
        casca(p, [X(s, TORNOZELO.x + sx * 0.028, y, z) for sx in (-1, 1) for y, z in
                  ((0.018, -0.004), (0.016, 0.066), (0.048, -0.006), (0.036, 0.066))], ESCURA, k=0.005)
        pe_ = Plano(X(s, TORNOZELO.x, 0.044, 0.03), (1, 0, 0), (0, 0.4, -1))
        placa(p, pe_, retangulo(-0.022, -0.02, 0.022, 0.016), CLARA, 0.004, k=0.0015)
        if s > 0:
            faixa(p, pe_, (-0.02, -0.004), (0.02, 0.0), 0.006, LARANJA, base=0.004)
        # o olhal do amortecedor, em cima do calcanhar
        ob = X(s, TORNOZELO.x, 0.078, -0.05)
        for dx in (-0.013, 0.013):
            viga(p, X(s, TORNOZELO.x + dx, 0.046, -0.04), ob + Vector((dx, 0, 0)), (0.005, 0.02), (0.005, 0.014),
                 ESCURA, (1, 0, 0), k=0.002)
        cilindro(p, ob - Vector((0.017, 0, 0)), ob + Vector((0.017, 0, 0)), 0.0055, ACO, 10)
        # a dobradiça dos dedos e os dedos (na junta `ponta`, que dobra)
        pt = X(s, PONTA.x, PONTA.y, PONTA.z)
        cilindro(p, pt - Vector((0.03, 0, 0)), pt + Vector((0.03, 0, 0)), 0.0105, ESCURA, 14)
        d = malha("ponta" + l)
        caixa(d, X(s, PONTA.x, 0.005, 0.102), (0.058, 0.01, 0.058), BORRACHA, k=0.003)
        casca(d, [X(s, PONTA.x + sx * 0.029, y, z) for sx in (-1, 1) for y, z in
                  ((0.01, 0.07), (0.01, 0.132), (0.032, 0.07), (0.022, 0.128))], CLARA, k=0.007)
        pd = Plano(X(s, PONTA.x, 0.03, 0.1), (1, 0, 0), (0, 0.3, -1))
        for i in range(3):
            placa(d, pd, retangulo(-0.02, -0.014 + i * 0.008, 0.02, -0.011 + i * 0.008), CINZA, 0.002)
        # o jato embaixo do meio erguido
        jp = X(s, TORNOZELO.x, 0.016, 0.03)
        cilindro(p, jp + V(0, 0.008, 0), jp, 0.016, ESCURA, 16)
        b = extra("brasa_pe", "tornozelo" + l)
        cilindro(b, jp + V(0, 0.001, 0), jp + V(0, -0.002, 0), 0.012, CALOR, 14)
        c = extra("chama_pe", "tornozelo" + l)
        cilindro(c, jp, jp + V(0, -0.24, 0), 0.02, CHAMA, 14, r2=0.0)


def tronco():
    pc = malha("tronco")
    # a espinha à mostra na cintura (o Chappie): a coluna escura, as vértebras e os dois pistões da frente
    cilindro(pc, (0, 0.66, -0.026), (0, 0.79, -0.026), 0.016, ESCURA, 14)
    for i, y in enumerate((0.684, 0.705, 0.726, 0.747)):
        caixa(pc, (0, y, -0.026), (0.064 - 0.012 * (i % 2), 0.011, 0.05 - 0.01 * (i % 2)), CINZA if i % 2 == 0 else
              ESCURA, k=0.003)
    for s, l in LADOS:
        pistao("barriga" + l, X(s, 0.03, 0.672, 0.034), "raiz", X(s, 0.032, 0.772, 0.04), "tronco", r=0.0075,
               rh=0.0042, corpo=0.5, entra=0.45)
        mangueira(pc, [X(s, 0.046, 0.668, -0.03), X(s, 0.058, 0.72, -0.042), X(s, 0.05, 0.78, -0.04)], 0.0065,
                  LARANJA if s > 0 else BORRACHA, passo=0.008)
    # o peito: em V, largo nos ombros e fino na cintura
    aneis = ((0.762, 0.058, 0.048, -0.062), (0.815, 0.096, 0.076, -0.08), (0.905, 0.116, 0.08, -0.086),
             (0.962, 0.11, 0.058, -0.08), (0.988, 0.074, 0.034, -0.064))
    casca(pc, [V(sx * x, y, z) for y, x, zf, zt in aneis for sx in (-1, 1) for z in (zf, zt)], CLARA, k=0.014)
    caixa(pc, (0, 0.763, -0.008), (0.09, 0.012, 0.096), ESCURA, k=0.004)
    # a placa do meio com as faixas laranja e azul na diagonal, as costuras e os rebites
    pa = Plano((0, 0.866, 0.079), (1, 0, 0), (0, 0.09, 0.004))
    placa(pc, pa, [(-0.08, -0.036), (0.08, -0.036), (0.088, 0.0), (0.088, 0.03), (0.074, 0.04), (-0.074, 0.04),
                   (-0.088, 0.03), (-0.088, 0.0)], CLARA, 0.005, k=0.002)
    for u in (-0.034, 0.034):
        placa(pc, pa, retangulo(u - 0.001, -0.034, u + 0.001, 0.038), ESCURA, 0.0012, 0.005)
    faixa(pc, pa, (-0.03, -0.028), (0.03, 0.03), 0.018, LARANJA, base=0.005)
    faixa(pc, pa, (0.014, -0.028), (0.074, 0.03), 0.018, AZUL, base=0.005)
    for u, v in ((-0.078, -0.028), (0.078, -0.028), (-0.08, 0.026), (0.08, 0.026)):
        parafuso(pc, pa, u, v, 0.0032, 0.005)
    # embaixo: a escotilha cinza
    pb = Plano((0, 0.79, 0.067), (1, 0, 0), (0, 0.053, 0.028))
    placa(pc, pb, retangulo(-0.036, -0.016, 0.036, 0.018), CINZA, 0.008, k=0.003)
    placa(pc, pb, retangulo(-0.014, 0.004, 0.014, 0.011), ESCURA, 0.003, 0.008)
    # em cima: as saídas laranja dos lados do pescoço e a gola escura
    pcima = Plano((0, 0.977, 0.046), (1, 0, 0), (0, 0.026, -0.024))
    for s, _ in LADOS:
        u0, u1 = sorted((s * 0.04, s * 0.078))
        placa(pc, pcima, retangulo(u0, -0.008, u1, 0.008), LARANJA, 0.006, k=0.002)
        for i in range(2):
            placa(pc, pcima, retangulo(u0 + 0.005, -0.005 + i * 0.007, u1 - 0.005, -0.002 + i * 0.007), ESCURA,
                  0.0015, 0.006)
    caixa(pc, (0, 0.99, -0.01), (0.07, 0.016, 0.07), ESCURA, k=0.005)
    cilindro(pc, (0, 0.996, -0.006), (0, 1.004, -0.006), 0.026, CINZA, 16)
    # os encaixes dos ombros e a placa das costas (onde a mochila prende)
    for s, _ in LADOS:
        cilindro(pc, X(s, 0.098, OMBRO.y, OMBRO.z), X(s, 0.118, OMBRO.y, OMBRO.z), 0.03, ESCURA, 18)
        for z in (-0.04, 0.026):
            parafuso(pc, Plano(X(s, 0.112, 0.86, z), (0, 0, -s), (0, 1, 0)), 0.0, 0.0, 0.003)
    caixa(pc, (0, 0.89, -0.086), (0.13, 0.15, 0.01), CINZA, k=0.004)


PESCOCO = 0.0  # (a cabeça nova já nasce com o pescoço à mostra)


def cabeca():
    pc = malha("cabeca")
    # o pescoço mecânico: a coluna, as vértebras, os dois pistões da frente e as mangueiras de trás
    cilindro(pc, (0, 0.99, -0.006), (0, 1.07, -0.006), 0.014, ESCURA, 12)
    for i in range(4):
        y = 1.012 + i * 0.016
        caixa(pc, (0, y, -0.006), (0.05 - 0.008 * (i % 2), 0.007, 0.04 - 0.006 * (i % 2)), ESCURA if i % 2 else CINZA,
              k=0.0015)
    for sx, l in LADOS:
        pistao("pescoco" + l, V(sx * 0.022, 0.996, 0.028), "tronco", V(sx * 0.022, 1.066, 0.032), "cabeca",
               r=0.0068, rh=0.0038, corpo=0.5, entra=0.45)
        mangueira(pc, [V(sx * 0.02, 0.99, -0.034), V(sx * 0.03, 1.03, -0.04), V(sx * 0.02, 1.068, -0.032)], 0.0048,
                  passo=0.007)
    caixa(pc, (0, 1.07, 0.006), (0.066, 0.008, 0.086), CINZA, k=0.0025)
    # o módulo de sensores: o bloco do meio, alto, com a lente grande e a do queixo; os dois dos lados, com uma
    # lente cada; a tampa de cima com as fendas
    caixa(pc, (0, 1.123, 0.016), (0.078, 0.1, 0.146), CLARA, k=0.011)
    caixa(pc, (0, 1.178, 0.004), (0.084, 0.014, 0.11), CLARA, k=0.005)
    for z in (-0.03, 0.0, 0.03):
        caixa(pc, (0, 1.186, z), (0.052, 0.003, 0.008), ESCURA, k=0.0)
    pf = Plano((0, 1.115, 0.089), (1, 0, 0), (0, 1, 0))
    placa(pc, pf, retangulo(-0.028, -0.042, 0.028, 0.026), ESCURA, 0.003, k=0.0015)
    placa(pc, pf, retangulo(-0.02, 0.032, 0.02, 0.04), CINZA, 0.003, k=0.001)
    lente(pc, (0, 1.122, 0.093), (0, 0, 1), 0.017)
    lente(pc, (0, 1.083, 0.093), (0, 0, 1), 0.0105)
    for s, _ in LADOS:
        caixa(pc, X(s, 0.064, 1.122, 0.004), (0.05, 0.066, 0.124), CLARA, k=0.009)
        pl = Plano(X(s, 0.064, 1.122, 0.066), (1, 0, 0), (0, 1, 0))
        placa(pc, pl, retangulo(-0.016, -0.02, 0.016, 0.02), ESCURA, 0.003, k=0.0015)
        lente(pc, X(s, 0.064, 1.122, 0.07), (0, 0, 1), 0.011)
        caixa(pc, X(s, 0.091, 1.124, -0.016), (0.008, 0.034, 0.03), CINZA, k=0.002)
        caixa(pc, X(s, 0.096, 1.124, -0.016), (0.003, 0.024, 0.006), ESCURA, k=0.0)
        caixa(pc, X(s, 0.064, 1.122, -0.059), (0.03, 0.04, 0.004), ESCURA, k=0.0015)
    pd = Plano((-0.089, 1.122, 0.004), (0, 0, 1), (0, 1, 0))
    faixa(pc, pd, (0.004, -0.02), (0.04, 0.02), 0.017, LARANJA)
    faixa(pc, pd, (0.02, -0.02), (0.056, 0.02), 0.009, AZUL)
    # a haste da cabeça, para cima e para trás (doc §141: balança como mola)
    junta("mastro3", (-0.045, 1.184, -0.034), "cabeca")
    hs = extra("haste", "mastro3")
    caixa(hs, (-0.045, 1.184, -0.034), (0.014, 0.01, 0.014), ESCURA, k=0.002)
    cilindro(hs, (-0.045, 1.186, -0.034), (-0.05, 1.29, -0.094), 0.0026, ACO, 8)
    esfera(hs, (-0.05, 1.292, -0.095), 0.0045, ESCURA, 8)


def mochila():
    pc = malha("costas")
    caixa(pc, (0, 0.905, -0.132), (0.19, 0.228, 0.072), CLARA, k=0.018)
    caixa(pc, (0, 1.023, -0.128), (0.15, 0.01, 0.06), CINZA, k=0.003)
    caixa(pc, (0, 1.036, -0.13), (0.11, 0.018, 0.05), CLARA, k=0.006)
    pt = Plano((0, 1.036, -0.156), (-1, 0, 0), (0, 1, 0))
    placa(pc, pt, retangulo(-0.04, -0.005, 0.04, 0.005), ESCURA, 0.002, k=0.0008)
    # a placa de trás: a base escura do disco, as grades dos cantos, os riscos e os rebites
    pb = Plano((0, 0.905, -0.168), (-1, 0, 0), (0, 1, 0))
    cilindro(pc, DISCO + V(0, 0, 0.012), DISCO + V(0, 0, 0.002), 0.066, ESCURA, 32)
    for u in (-0.068, 0.068):
        grade(pc, pb, u - 0.014, 0.05, u + 0.014, 0.096, 5)
        grade(pc, pb, u - 0.014, -0.098, u + 0.014, -0.06, 4)
    for u, v in ((-0.084, 0.0), (0.084, 0.0)):
        parafuso(pc, pb, u, v, 0.0035)
    # os lados: a grade grande e as mangueiras que descem para a cintura
    for s, _ in LADOS:
        pl = Plano(X(s, 0.095, 0.915, -0.132), (0, 0, -s), (0, 1, 0))
        grade(pc, pl, -0.018, -0.06, 0.018, 0.06, 8)
        cilindro(pc, X(s, 0.09, 0.82, -0.115), X(s, 0.1, 0.82, -0.115), 0.009, ESCURA, 12)
        mangueira(pc, [X(s, 0.098, 0.82, -0.115), X(s, 0.108, 0.77, -0.1), X(s, 0.09, 0.72, -0.07),
                       X(s, 0.06, 0.7, -0.04)], 0.0075)
    # as antenas (doc §141): cada uma na sua junta, na base, que o jogo balança como mola
    junta("mastro", (0.052, 1.045, -0.124), "costas")
    junta("mastro2", (0.022, 1.045, -0.142), "costas")
    a = extra("antena", "mastro")
    caixa(a, (0.052, 1.04, -0.124), (0.016, 0.014, 0.016), ESCURA, k=0.002)
    cilindro(a, (0.052, 1.045, -0.124), (0.052, 1.24, -0.124), 0.0028, ACO, 8)
    esfera(a, (0.052, 1.243, -0.124), 0.0048, ESCURA, 8)
    a2 = extra("antena2", "mastro2")
    cilindro(a2, (0.022, 1.045, -0.142), (0.022, 1.11, -0.142), 0.0025, ACO, 8)
    esfera(a2, (0.022, 1.112, -0.142), 0.004, ESCURA, 8)
    # os jatos de baixo (o jogo inclina os pods para trás): o bocal aberto um pouco para fora
    for s, l in LADOS:
        p = malha("pod" + l)
        c0 = JUNTAS["pod" + l][0]
        d = girar_z(Vector((0, -1, 0)), s * 20)
        cilindro(p, c0, c0 + d * 0.016, 0.014, ESCURA, 14)
        cilindro(p, c0 + d * 0.015, c0 + d * 0.021, 0.018, LARANJA, 14)
        cilindro(p, c0 + d * 0.021, c0 + d * 0.046, 0.012, CINZA, 16, r2=0.02)
        b = extra("brasa_estab", "pod" + l)
        cilindro(b, c0 + d * 0.04, c0 + d * 0.042, 0.016, CALOR, 14)
        c = extra("chama_estab", "pod" + l)
        cilindro(c, c0 + d * 0.045, c0 + d * 0.16, 0.017, CHAMA, 14, r2=0.0)


# ---------------------------------------------------------------- as armas de verdade (doc §145)
def _arma(pc, o, cano, cima, pesada=False):
    """A arma grande, do jeito convencional, na nossa pintura: a coronha em `o`, o cano para `cano` e o topo (a
    mira) para `cima`. 0,6 m da coronha à boca. Devolve a boca."""
    cano, cima = Vector(cano).normalized(), Vector(cima).normalized()
    lado = cano.cross(cima)

    def P(u, w, e=0.0):
        return Vector(o) + cano * u + cima * w + lado * e

    def perfil(pts, e, mat, k=0.003, e0=None):
        e0 = -e if e0 is None else e0
        casca(pc, [P(u, w, ee) for u, w in pts for ee in (e0, e)], mat, k)

    # a coronha e a soleira
    perfil([(0.0, -0.04), (0.024, -0.046), (0.166, -0.024), (0.166, 0.028), (0.0, 0.028)], 0.009, CINZA, k=0.004)
    perfil([(-0.003, -0.045), (0.014, -0.045), (0.014, 0.031), (-0.003, 0.031)], 0.0105, ESCURA, k=0.002)
    # o cabo, o gatilho e o guarda-mato
    perfil([(0.183, -0.024), (0.222, -0.024), (0.207, -0.09), (0.176, -0.086)], 0.0085, ESCURA, k=0.003)
    perfil([(0.226, -0.026), (0.231, -0.026), (0.229, -0.045), (0.225, -0.043)], 0.0025, CINZA, k=0.0)
    perfil([(0.208, -0.055), (0.262, -0.055), (0.262, -0.05), (0.208, -0.05)], 0.004, ESCURA, k=0.0)
    perfil([(0.256, -0.05), (0.262, -0.05), (0.262, -0.026), (0.256, -0.026)], 0.004, ESCURA, k=0.0)
    # o corpo, com as faixas dos dois lados
    perfil([(0.157, -0.028), (0.378, -0.028), (0.378, 0.037), (0.166, 0.046), (0.157, 0.028)], 0.012, CLARA, k=0.004)
    for e0, e1 in ((0.0118, 0.0136), (-0.0136, -0.0118)):
        perfil([(0.277, -0.028), (0.3, -0.028), (0.328, 0.037), (0.305, 0.037)], e1, LARANJA, k=0.0, e0=e0)
        perfil([(0.314, -0.028), (0.327, -0.028), (0.354, 0.037), (0.341, 0.037)], e1, AZUL, k=0.0, e0=e0)
        perfil([(0.17, 0.0), (0.26, 0.0), (0.26, 0.004), (0.17, 0.004)], e1, ESCURA, k=0.0, e0=e0)
    # a mira em cima, com a lente azul na frente
    perfil([(0.208, 0.046), (0.322, 0.046), (0.322, 0.077), (0.208, 0.077)], 0.009, ESCURA, k=0.003)
    cilindro(pc, P(0.322, 0.0615), P(0.326, 0.0615), 0.0085, LENTE, 14)
    cilindro(pc, P(0.204, 0.0615), P(0.208, 0.0615), 0.0075, VIDRO, 14)
    if pesada:
        # o tambor da munição e a alça de carregar
        c = P(0.282, -0.062)
        cilindro(pc, c - lado * 0.015, c + lado * 0.015, 0.036, ESCURA, 24)
        for sl in (-1, 1):
            cilindro(pc, c + lado * sl * 0.015, c + lado * sl * 0.017, 0.016, LARANJA, 16)
        perfil([(0.222, 0.046), (0.238, 0.072), (0.33, 0.072), (0.346, 0.046)], 0.0055, ESCURA, k=0.002)
    else:
        # o carregador, com a ponta das balas aparecendo
        perfil([(0.254, -0.028), (0.302, -0.028), (0.294, -0.112), (0.254, -0.106)], 0.0085, ESCURA, k=0.003)
        perfil([(0.253, -0.1), (0.295, -0.106), (0.294, -0.114), (0.253, -0.108)], 0.0092, CINZA, k=0.001)
    # a proteção do cano com as fendas e a empunhadura da frente
    gr = 0.013 if pesada else 0.011
    perfil([(0.37, -0.023), (0.482, -0.018), (0.482, 0.028), (0.37, 0.032)], gr, CINZA, k=0.003)
    for i in range(3):
        u = 0.392 + i * 0.028
        perfil([(u, -0.01), (u + 0.014, -0.01), (u + 0.014, 0.017), (u, 0.017)], gr + 0.0006, ESCURA, k=0.0)
    perfil([(0.388, -0.023), (0.414, -0.023), (0.406, -0.078), (0.389, -0.078)], 0.0075, ESCURA, k=0.002)
    # o cano e o freio da boca
    rc = 0.0105 if pesada else 0.0072
    cilindro(pc, P(0.48, 0.0), P(0.6, 0.0), rc, ACO, 12)
    cilindro(pc, P(0.56, 0.0), P(0.6, 0.0), rc * 1.7, ESCURA, 12)
    return P(0.6, 0.0)


def _pistola(pc, g):
    """A pistola, do jeito convencional: `g` é o meio do cabo. No coldre e na mão ela fica igual: o cano para baixo
    (-y), o topo para a frente (+z) e o cabo inclinado para trás. 0,12 m. Devolve a boca."""
    g = Vector(g)
    cabo = Vector((0, math.sin(R(15)), -math.cos(R(15))))  # de cima (do ferrolho) para baixo (a base)
    viga(pc, g - cabo * 0.024, g + cabo * 0.027, (0.0125, 0.024), (0.012, 0.022), ESCURA, (1, 0, 0), k=0.003)
    caixa(pc, g + cabo * 0.029, (0.0135, 0.006, 0.026), CINZA, k=0.0015, giro=(R(-15), 0, 0))
    # o ferrolho branco por cima, com a faixa laranja e os riscos de trás
    caixa(pc, g + V(0, -0.033, 0.036), (0.0155, 0.118, 0.021), CLARA, k=0.003)
    for sx in (1, -1):
        caixa(pc, g + V(sx * 0.0081, -0.022, 0.036), (0.0012, 0.012, 0.02), LARANJA, k=0.0)
        for i in range(3):
            caixa(pc, g + V(sx * 0.0081, 0.012 + i * 0.006, 0.036), (0.0012, 0.0024, 0.016), ESCURA, k=0.0)
    # a armação escura embaixo, o guarda-mato e o gatilho
    caixa(pc, g + V(0, -0.038, 0.021), (0.0135, 0.076, 0.009), ESCURA, k=0.002)
    for a, b in ((V(0, -0.012, 0.016), V(0, -0.017, 0.001)), (V(0, -0.017, 0.001), V(0, -0.042, 0.001)),
                 (V(0, -0.042, 0.001), V(0, -0.046, 0.016))):
        viga(pc, g + a, g + b, (0.005, 0.0035), (0.005, 0.0035), ESCURA, (1, 0, 0), k=0.0)
    viga(pc, g + V(0, -0.024, 0.016), g + V(0, -0.022, 0.005), (0.0025, 0.004), (0.0025, 0.003), CINZA, (1, 0, 0),
         k=0.0)
    # a mira e a ponta do cano
    caixa(pc, g + V(0, 0.022, 0.048), (0.008, 0.006, 0.005), ESCURA, k=0.0)
    caixa(pc, g + V(0, -0.088, 0.048), (0.004, 0.005, 0.004), ESCURA, k=0.0)
    cilindro(pc, g + V(0, -0.092, 0.038), g + V(0, -0.098, 0.038), 0.0048, ACO, 10)
    return g + V(0, -0.098, 0.038)


def disco():
    d = malha("disco")
    c = DISCO
    cilindro(d, c + V(0, 0, 0.002), c + V(0, 0, -0.008), 0.058, ESCURA, 32)
    cilindro(d, c + V(0, 0, -0.008), c + V(0, 0, -0.011), 0.047, LARANJA, 32)
    cilindro(d, c + V(0, 0, -0.011), c + V(0, 0, -0.014), 0.035, ESCURA, 28)
    cilindro(d, c + V(0, 0, -0.014), c + V(0, 0, -0.022), 0.015, CINZA, 16)
    for i in range(8):
        a = R(i * 45 + 22.5)
        cilindro(d, c + V(0.052 * math.cos(a), 0.052 * math.sin(a), -0.008),
                 c + V(0.052 * math.cos(a), 0.052 * math.sin(a), -0.011), 0.0032, CINZA, 8)
    # o braço das duas travas, de um lado ao outro
    caixa(d, c + V(0, 0, -0.018), (0.18, 0.026, 0.01), CINZA, k=0.003)
    for s, l in LADOS:
        t = JUNTAS["trava" + l][0]
        cilindro(d, V(t.x, t.y, c.z - 0.012), V(t.x, t.y, c.z - 0.024), 0.017, ESCURA, 16)
        # a trava: o eixo (que gira ao contrário do disco), a placa magnética com a luz azul e as duas garras
        tr = malha("trava" + l)
        cilindro(tr, V(t.x, t.y, c.z - 0.022), t + V(0, 0, 0.004), 0.011, ACO, 12)
        caixa(tr, t + V(0, 0, -0.002), (0.074, 0.05, 0.008), ESCURA, k=0.002)
        caixa(tr, t + V(0, 0, -0.0065), (0.05, 0.008, 0.002), AZUL, k=0.0)
        for w in (-0.032, 0.045):  # nas bordas do corpo da arma (w é para dentro)
            caixa(tr, t + V(-s * w, 0, -0.016), (0.006, 0.04, 0.026), ESCURA, k=0.0015)
    # as duas armas grandes, em pé, a coronha para cima, o topo para dentro (o cabo e o carregador para fora: a mão
    # direita pega o cabo da que está atrás do ombro direito)
    for nome, (s, l), t in (("pesada", LADOS[0], TRAVA[0]), ("fuzil", LADOS[1], TRAVA[1])):
        a = malha(nome)
        o = t + V(0, PRESA, -0.024)
        boca = _arma(a, o, (0, -1, 0), (-s, 0, 0), pesada=nome == "pesada")
        junta("boca_" + nome, tuple(boca), nome)


def coldre():
    """O coldre na coxa direita, com a pistola dentro (o cabo para fora, para trás)."""
    c = malha("coldre")
    g = COLDRE
    # o corpo do coldre em volta do ferrolho e a tampa de cima
    caixa(c, g + V(0, -0.046, 0.036), (0.022, 0.092, 0.03), ESCURA, k=0.004)
    caixa(c, g + V(0, -0.002, 0.036), (0.024, 0.006, 0.032), CINZA, k=0.0015)
    caixa(c, g + V(0.011, -0.05, 0.036), (0.002, 0.03, 0.018), LARANJA, k=0.0)
    # a placa que prende na coxa e as duas cintas
    q = X(-1, QUADRIL.x, 0, 0)
    caixa(c, V((g.x + q.x - 0.036) * 0.5, g.y - 0.04, 0.016), (abs(g.x - q.x) - 0.036, 0.05, 0.014), ESCURA, k=0.003)
    p = malha("pistola")
    boca = _pistola(p, g)
    junta("boca_pistola", tuple(boca), "pistola")


def bracos():
    for s, l in LADOS:
        om = X(s, OMBRO.x, OMBRO.y, OMBRO.z)
        co = X(s, COTOVELO.x, COTOVELO.y, COTOVELO.z)
        an = X(s, ANTEBRACO.x, ANTEBRACO.y, ANTEBRACO.z)
        pu = X(s, PUNHO.x, PUNHO.y, PUNHO.z)
        # ---- o ombro: a bola escura, a ombreira fina por cima e por fora, o osso e a placa do braço
        o = malha("ombro" + l)
        esfera(o, om, 0.026, ESCURA, 18)
        d = (co - om).normalized()
        viga(o, om + d * 0.02, co - d * 0.018, (0.026, 0.028), (0.022, 0.024), ESCURA, (1, 0, 0), k=0.005)
        perfil = ((0.186, 0.9, 0.036), (0.19, 0.95, 0.04), (0.177, 0.978, 0.041), (0.128, 0.984, 0.037),
                  (0.114, 0.966, 0.033), (0.13, 0.91, 0.034))
        casca(o, [X(s, x, y, OMBRO.z + sz * dz) for x, y, dz in perfil for sz in (-1, 1)], CLARA, k=0.007)
        caixa(o, X(s, 0.158, 0.9, OMBRO.z), (0.062, 0.006, 0.074), ESCURA, k=0.0015)
        caixa(o, X(s, 0.152, 0.987, OMBRO.z), (0.05, 0.005, 0.05), CINZA, k=0.0015)
        pf = Plano(X(s, 0.19, 0.94, OMBRO.z), (0, 0, -s), (0, 1, 0))
        faixa(o, pf, (0.032, -0.024), (-0.032, 0.016), 0.016, LARANJA)
        faixa(o, pf, (0.032, -0.006), (-0.032, 0.03), 0.006, AZUL)
        _casca_membro(o, om, co, ((0.872, 0.026, 0.017, 0.026, 0.012), (0.775, 0.024, 0.015, 0.024, 0.01)), CLARA,
                      k=0.007, s=s)
        pb = Plano(_no_membro(om, co, 0.825) + Vector((s * 0.026, 0, 0)), (0, 0, -s), (0, 1, 0))
        placa(o, pb, retangulo(-0.014, -0.022, 0.012, 0.022), CINZA, 0.002, k=0.001)
        linhas(o, pb, -0.01, 0.008, 0.014, 3, 0.009, ESCURA, 0.0015, 0.0028, 0.002)
        mangueira(o, [X(s, 0.166, 0.905, -0.045), X(s, 0.182, 0.85, -0.044), X(s, 0.18, 0.77, -0.036),
                      X(s, 0.17, 0.735, -0.03)], 0.0052, passo=0.007)
        # o pistão de trás do braço (doc §141): estica quando o cotovelo dobra
        pistao("triceps" + l, X(s, 0.15, 0.885, -0.042), "ombro" + l, X(s, 0.163, 0.705, -0.05), "cotovelo" + l,
               r=0.0075, rh=0.0042, corpo=0.5, entra=0.35)
        for dx in (-0.011, 0.011):
            viga(o, X(s, 0.15 + dx, 0.902, -0.02), X(s, 0.15 + dx, 0.885, -0.042), (0.004, 0.016), (0.004, 0.012),
                 CINZA, (1, 0, 0), k=0.0015)

        # ---- o cotovelo: a junta escura com a tampa e o ressalto de trás (onde a haste do pistão prende)
        c = malha("cotovelo" + l)
        _junta_x(c, co, COTOVELO.x - 0.024, COTOVELO.x + 0.024, 0.02, s)
        al = X(s, 0.163, 0.705, -0.05)
        for dx in (-0.01, 0.01):
            viga(c, X(s, 0.163 + dx, 0.714, -0.026), al + Vector((dx, 0, 0)), (0.004, 0.016), (0.004, 0.012), CINZA,
                 (1, 0, 0), k=0.0015)
        cilindro(c, al - Vector((0.013, 0, 0)), al + Vector((0.013, 0, 0)), 0.0045, ACO, 8)

        # ---- o antebraço (como no rascunho dele): a casca branca em bloco, o painel de fora com os riscos azuis, a
        # faixa azul do pulso e, por dentro, os dois pistões do punho à mostra
        u = malha("luva" + l)
        cilindro(u, an + V(0, 0.01, 0), an + V(0, -0.012, 0), 0.02, ESCURA, 14)
        viga(u, an + V(0, -0.01, 0), pu + V(0, 0.03, 0), (0.022, 0.026), (0.022, 0.026), ESCURA, (1, 0, 0), k=0.004)
        _casca_membro(u, an, pu, ((0.69, 0.024, 0.016, 0.027, 0.025), (0.61, 0.027, 0.018, 0.03, 0.028),
                                  (0.565, 0.026, 0.018, 0.029, 0.027)), CLARA, k=0.008, s=s)
        po = Plano(_no_membro(an, pu, 0.628) + Vector((s * 0.027, 0, 0)), (0, 0, -s), (0, 1, 0))
        placa(u, po, [(-0.02, -0.036), (0.02, -0.036), (0.022, 0.03), (0.014, 0.04), (-0.014, 0.04), (-0.022, 0.03)],
              CLARA, 0.004, k=0.0015)
        placa(u, po, retangulo(-0.013, -0.004, 0.013, 0.022), CINZA, 0.002, 0.004)
        for i in range(3):
            faixa(u, po, (-0.012 + i * 0.008, -0.03), (-0.004 + i * 0.008, -0.012), 0.003, AZUL, esp=0.0015, base=0.004)
        for v in (-0.026, 0.032):
            parafuso(u, po, -0.016 if v > 0 else 0.016, v, 0.0026, 0.004)
        if s > 0:
            faixa(u, po, (-0.02, 0.008), (0.02, 0.03), 0.008, LARANJA, esp=0.0015, base=0.006)
        caixa(u, _no_membro(an, pu, 0.551), (0.06, 0.016, 0.064), AZUL, k=0.004)
        caixa(u, _no_membro(an, pu, 0.539), (0.054, 0.007, 0.058), ESCURA, k=0.002)
        for dz in (-0.014, 0.012):
            a0 = _no_membro(an, pu, 0.672) + Vector((-s * 0.022, 0, dz))
            a1 = _no_membro(an, pu, 0.6) + Vector((-s * 0.024, 0, dz))
            a2 = _no_membro(an, pu, 0.553) + Vector((-s * 0.024, 0, dz))
            cilindro(u, a0, a1, 0.0055, ESCURA, 10)
            cilindro(u, a1, a2, 0.003, ACO, 8)

        # ---- a mão: o pulso, a palma escura (olhando para o corpo), a placa branca das costas e a barra dos nós
        m = malha("punho" + l)
        cilindro(m, pu + V(0, 0, -0.026), pu + V(0, 0, 0.004), 0.012, ESCURA, 14)
        casca(m, [X(s, x, y, z) for x in (0.164, 0.19) for y, z0, z1 in ((0.512, -0.036, 0.012), (0.472, -0.041, 0.017))
                  for z in (z0, z1)], ESCURA, k=0.005)
        pm = Plano(X(s, 0.19, 0.492, -0.012), (0, 0, -s), (0, 1, 0))
        placa(m, pm, retangulo(-0.022, -0.017, 0.022, 0.014), CLARA, 0.0045, k=0.0018)
        placa(m, pm, retangulo(-0.012, 0.004, 0.012, 0.008), ESCURA, 0.0015, 0.0045)
        cilindro(m, X(s, DEDO_X, NOS + 0.002, -0.042), X(s, DEDO_X, NOS + 0.002, 0.016), 0.0072, CINZA, 12)
        p0 = X(s, POLEGAR[0].x, POLEGAR[0].y, POLEGAR[0].z)
        viga(m, X(s, 0.172, 0.506, 0.006), p0, (0.012, 0.014), (0.011, 0.012), ESCURA, (1, 0, 0), k=0.002)
        # os três dedos, cada um com duas falanges (as juntas fecham em volta do cabo)
        for nome, z in DEDOS:
            k0 = X(s, DEDO_X, NOS, z)
            k1 = k0 + V(0, -FALANGE[0], 0)
            k2 = k1 + V(0, -FALANGE[1], 0)
            f = malha(nome + l)
            cilindro(f, k0 + V(0, 0, -0.0066), k0 + V(0, 0, 0.0066), 0.0068, ESCURA, 12)
            viga(f, k0 + V(0, -0.004, 0), k1 + V(0, 0.003, 0), (0.0125, 0.012), (0.0115, 0.011), CINZA, (0, 0, 1),
                 k=0.002)
            caixa(f, k0 + V(s * 0.0062, -0.012, 0), (0.002, 0.013, 0.0085), CLARA, k=0.0005)
            f2 = malha(nome + "2" + l)
            cilindro(f2, k1 + V(0, 0, -0.006), k1 + V(0, 0, 0.006), 0.0058, ESCURA, 10)
            viga(f2, k1 + V(0, -0.003, 0), k2, (0.011, 0.0105), (0.0085, 0.008), ESCURA, (0, 0, 1), k=0.0018)
            caixa(f2, k1 + V(-s * 0.0048, -FALANGE[1] * 0.62, 0), (0.002, 0.009, 0.0075), BORRACHA, k=0.0)
        # o polegar, na frente da palma, por dentro
        p1 = X(s, POLEGAR[1].x, POLEGAR[1].y, POLEGAR[1].z)
        p2 = X(s, POLEGAR[2].x, POLEGAR[2].y, POLEGAR[2].z)
        t1 = malha("pol" + l)
        esfera(t1, p0, 0.0072, ESCURA, 10)
        viga(t1, p0, p1, (0.0125, 0.012), (0.0115, 0.011), CINZA, (1, 0, 0), k=0.002)
        t2 = malha("pol2" + l)
        esfera(t2, p1, 0.006, ESCURA, 10)
        viga(t2, p1, p2, (0.011, 0.0105), (0.0085, 0.008), ESCURA, (1, 0, 0), k=0.0018)


# ---------------------------------------------------------------- montar, exportar e a prévia
AFINAR = {}  # (a §137 afinava o corpo de antes; o L1 já nasce na medida)


def construir():
    bacia()
    pernas()
    tronco()
    cabeca()
    mochila()
    disco()
    bracos()
    coldre()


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
LANCA_POS = V(0.158, 1.08, -0.07)  # o meio do lançador da esquerda (o da direita espelha x): em cima da omoplata, à frente das armas das costas (doc §145)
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
    if os.environ.get("PREVIA_DE"):
        # PREVIA_DE e PREVIA_PARA ("x,y,z;x,y,z..."): as vistas livres, no lugar das quatro
        des = [V(*(float(x) for x in d.split(","))) for d in os.environ["PREVIA_DE"].split(";")]
        paras = [V(*(float(x) for x in d.split(","))) for d in os.environ["PREVIA_PARA"].split(";")]
        vistas = [("livre%d" % i, d, p - V(0, meio_y - 0.66, 0)) for i, (d, p) in enumerate(zip(des, paras))]
        vistas = [(n, d - V(0, meio_y - 0.66, 0), p) for n, d, p in vistas]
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
