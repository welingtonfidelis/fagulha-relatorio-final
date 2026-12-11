# Os insetos do jogo (2026-12-03), feitos por script como o robô do Fagulha. O usuário pediu bichos menos
# "formiga e besouro" e mais perto dos aracnídeos de guerra de ficção científica: grandes, de patas longas e
# arqueadas, foices na frente e mandíbulas. O desenho é nosso: a família tem casca ocre de placas sobrepostas,
# juntas escuras e as frestas acesas em brasa (a "fagulha" do planeta), nada copiado de filme ou jogo.
# A segunda passada (doc §29) puxou para o gosto do usuário sem copiar nada: patas em lâmina, serrilhadas e mais
# altas que o corpo (o joelho com espigão, a canela curva como foice e terminada em agulha), placas de rebordo
# serrilhado, o aríete do couraçado, as asas grandes do zumbidor, o saco de artilharia do cuspidor; e duas
# espécies comuns para variar a mesma horda: o rastejador (baixo, chato, de matilha) e o ferrão (a cauda em arco
# que pica de mais longe).
#
#   Folha para discutir:  blender -b --factory-startup -P tools/insetos.py -- folha /caminho/folha.png
#   Para o jogo:          blender -b --factory-startup -P tools/insetos.py -- exportar assets/insetos
#   O estágio 3 (§75):    blender -b --factory-startup -P tools/insetos.py -- estagio3 /caminho/folha.png
#   Os de hoje e a sonda: blender -b --factory-startup -P tools/insetos.py -- escala /caminho/pasta
#                         (as dez no tamanho do jogo ao lado da sonda RECON-02; relatório §253)
#
# Cada espécie sai num .glb com uma malha por peça, cada peça no próprio espaço (a junta na origem; o segmento
# de pata ao longo de +Z, com o "alto" em +Y; a frente do bicho em +Z, a esquerda em +X, como na Godot). O C++
# do enxame monta o bicho a cada quadro: o corpo, a cabeça que olha, as mandíbulas, o abdome que balança, as
# patas por IK de dois ossos com os pés presos no chão, as foices e as asas. Os números do esqueleto (onde fica
# cada junta, o comprimento de cada osso, onde o pé descansa) vão em `esqueletos.json`, na mesma pasta.
# A carcaça é uma malha só por espécie, o bicho morto de patas encolhidas. Ela sai reduzida a umas
# `CARCACA_FACES` faces (doc §84): o jogo junta até 1.500 no chão, e com a malha inteira (6 a 11 mil faces) elas
# custavam 8 ms da GPU no PC.
# Materiais por nome (o jogo troca pelos dele): quitina (a casca, com a cor nos vértices), brasa (as frestas e
# os olhos acesos), asa (a membrana) e acido (o saco do cuspidor).
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
MODO = argv[0]
SAIDA = os.path.abspath(argv[1])
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob)
scene = bpy.context.scene
col = scene.collection
R = math.radians

# Godot (x, y, z) -> Blender (x, -z, y)
G2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
G2B_INV = G2B.inverted()
MATS = ["quitina", "brasa", "asa", "acido"]
QUI, BRASA, ASA, ACIDO = 0, 1, 2, 3


def V(*a):
    return Vector(a[0] if len(a) == 1 else a)


def mistura(a, b, t):
    return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))


def tom(c, f):
    return tuple(min(1.0, c[k] * f) for k in range(3))


# ---------------------------------------------------------------- a malha de uma peça (coordenadas da Godot)
class Malha:
    def __init__(self):
        self.v = []
        self.c = []
        self.f = []  # (índices, material)

    def p(self, pos, cor):
        self.v.append(Vector(pos))
        self.c.append(tuple(cor))
        return len(self.v) - 1

    def juntar(self, outra, xf=None):
        base = len(self.v)
        for k, pos in enumerate(outra.v):
            self.v.append((xf @ pos) if xf is not None else pos.copy())
            self.c.append(outra.c[k])
        for idx, m in outra.f:
            self.f.append((tuple(i + base for i in idx), m))


def _quadros(pts, alto):
    n = len(pts)
    T = []
    for k in range(n):
        t = pts[min(n - 1, k + 1)] - pts[max(0, k - 1)]
        T.append(t.normalized())
    u = Vector(alto) - T[0] * Vector(alto).dot(T[0])
    if u.length < 1e-4:
        u = Vector((0, 0, 1)) - T[0] * T[0].z
    u.normalize()
    U = []
    for k in range(n):
        if k > 0:
            u = T[k - 1].rotation_difference(T[k]) @ u
            u = (u - T[k] * u.dot(T[k])).normalized()
        U.append(u.copy())
    S = [U[k].cross(T[k]).normalized() for k in range(n)]
    return T, U, S


def loft(m, pts, secs, cor, n=12, barriga=None, crista=0.0, expo=2.0, plano=None, ini="ponto", fim="ponto",
         ponta_ini=0.0, ponta_fim=0.0, mat=QUI, alto=(0, 1, 0), cores=None, escuro_fim=0.0):
    """Um tubo pelos pontos `pts`, com a seção (rx, ry) de cada ponto. `crista` levanta uma quilha no alto;
    `plano` achata a barriga; `expo` > 2 deixa a seção mais quadrada. As tampas: "ponto" (fecha num bico de
    `ponta`), "plano" ou None."""
    pts = [Vector(p) for p in pts]
    T, U, S = _quadros(pts, alto)
    aneis = []
    for k, p in enumerate(pts):
        rx, ry = secs[k][0], secs[k][1]
        ck = cores[k] if cores else cor
        anel = []
        for j in range(n):
            th = 2.0 * math.pi * j / n
            sn, cs = math.sin(th), math.cos(th)
            x = rx * math.copysign(abs(sn) ** (2.0 / expo), sn)
            y = ry * math.copysign(abs(cs) ** (2.0 / expo), cs)
            if crista:
                y += ry * crista * max(0.0, cs) ** 12
            if plano is not None and y < -ry * plano:
                y = -ry * plano
            c = ck
            if barriga is not None:
                c = mistura(c, barriga, max(0.0, min(1.0, (-cs - 0.15) / 0.6)))
            c = tom(c, 0.82 + 0.3 * max(0.0, cs))
            if escuro_fim and (k == 0 or k == len(pts) - 1):
                c = tom(c, 1.0 - escuro_fim)
            anel.append(m.p(p + S[k] * x + U[k] * y, c))
        aneis.append(anel)
    for k in range(len(aneis) - 1):
        a, b = aneis[k], aneis[k + 1]
        for j in range(n):
            j2 = (j + 1) % n
            m.f.append(((a[j], b[j], b[j2], a[j2]), mat))

    def tampa(anel, p, t, tipo, ponta):
        if tipo is None:
            return
        c = m.c[anel[0]]
        centro = m.p(p + t * ponta if tipo == "ponto" else p, c)
        for j in range(n):
            m.f.append(((anel[j], anel[(j + 1) % n], centro), mat))

    tampa(aneis[0], pts[0], -T[0], ini, ponta_ini)
    tampa(aneis[-1], pts[-1], T[-1], fim, ponta_fim)


def elipsoide(m, centro, rx, ry, rz, cor, n=12, aneis=7, mat=QUI, barriga=None, eixo=(0, 0, 1), alto=(0, 1, 0)):
    eixo = Vector(eixo).normalized()
    c = Vector(centro)
    pts, secs = [], []
    for k in range(aneis + 1):
        f = -1.0 + 2.0 * k / aneis
        a = math.asin(max(-1.0, min(1.0, f)))
        pts.append(c + eixo * rz * f)
        secs.append((max(0.001, rx * math.cos(a)), max(0.001, ry * math.cos(a))))
    loft(m, pts, secs, cor, n=n, barriga=barriga, ini="plano", fim="plano", mat=mat, alto=alto)


def espinho(m, base, direcao, comp, raio, cor, n=6, mat=QUI):
    d = Vector(direcao).normalized()
    a = d.orthogonal().normalized()
    b = d.cross(a)
    base = Vector(base)
    anel = [m.p(base + (a * math.cos(2 * math.pi * j / n) + b * math.sin(2 * math.pi * j / n)) * raio, cor) for j in range(n)]
    ponta = m.p(base + d * comp, tom(cor, 1.25))
    fundo = m.p(base - d * raio * 0.5, cor)
    for j in range(n):
        m.f.append(((anel[j], anel[(j + 1) % n], ponta), mat))
        m.f.append(((anel[(j + 1) % n], anel[j], fundo), mat))


def curva(pontos, n):
    """Catmull-Rom pelos pontos de controle, com `n` amostras."""
    P = [Vector(p) for p in pontos]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for k in range(n):
        t = k / (n - 1) * (len(P) - 3)
        i = min(int(t), len(P) - 4)
        u = t - i
        p0, p1, p2, p3 = P[i], P[i + 1], P[i + 2], P[i + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (-p0 + 3 * p1 - 3 * p2 + p3) * u * u * u))
    return out


def interp(tab, n):
    """Interpola uma tabela [(t, valor...)] em `n` amostras de t de 0 a 1."""
    out = []
    for k in range(n):
        t = k / (n - 1)
        for j in range(len(tab) - 1):
            if tab[j][0] <= t <= tab[j + 1][0]:
                f = (t - tab[j][0]) / max(1e-6, tab[j + 1][0] - tab[j][0])
                f = f * f * (3 - 2 * f)
                out.append(tuple(tab[j][q] + (tab[j + 1][q] - tab[j][q]) * f for q in range(1, len(tab[j]))))
                break
    return out


# ---------------------------------------------------------------- as cores da família
OCRE = (0.46, 0.29, 0.13)
OCRE_CLARO = (0.68, 0.5, 0.27)
CASCA_ESCURA = (0.17, 0.1, 0.06)
JUNTA = (0.07, 0.045, 0.035)
BARRIGA = (0.56, 0.46, 0.33)
PONTA = (0.84, 0.76, 0.6)
OSSO = (0.8, 0.74, 0.62)
FERRUGEM = (0.5, 0.22, 0.09)  # o ferrão puxa para o vermelho


# ---------------------------------------------------------------- peças comuns
def serra(m, pts, alturas, de, ate, n, comp, raio, cor, lado=1, inclina=0.8, alto=(0, 1, 0)):
    """Dentes de serra no fio de cima (`lado` 1, o "alto" da curva) ou no de baixo (-1) da curva `pts`, de `de`
    a `ate` (frações da curva), cada um tombado para a frente dela (`inclina`). `alturas[k]` é a distância do
    eixo ao fio naquele ponto."""
    pts = [Vector(p) for p in pts]
    T, U, S = _quadros(pts, alto)
    nn = len(pts)
    for k in range(n):
        t = de + (ate - de) * k / max(1, n - 1)
        i = min(nn - 1, max(0, int(round(t * (nn - 1)))))
        u = U[i] * lado
        espinho(m, pts[i] + u * alturas[i] * 0.8, u + T[i] * inclina, comp, raio, cor, n=4)


def coxa(comp, r0, r1, cor, dentes=3, joelho=0.0, grosso=1.0, n=10):
    """O fêmur, do quadril (z = 0) ao joelho (z = `comp`): achatado dos lados, com uma quilha serrilhada no fio de
    fora da dobra (+Y) e, com `joelho` > 0, o espigão que passa do joelho para o alto (a silhueta das patas mais
    altas que o corpo)."""
    m = Malha()
    nn = 12
    rs = interp([(0.0, r0 * 0.85), (0.1, r0 * 1.12 * grosso), (0.45, (r0 * 0.55 + r1 * 0.45) * grosso), (0.88, r1 * 1.08), (1.0, r1 * 0.85)], nn)
    pts = [V(0, 0, comp * k / (nn - 1)) for k in range(nn)]
    cores = [mistura(JUNTA, cor, min(1.0, 4 * min(k, nn - 1 - k) / nn)) for k in range(nn)]
    loft(m, pts, [(r[0] * 0.8, r[0]) for r in rs], cor, n=n, crista=0.45, expo=2.4, barriga=CASCA_ESCURA, cores=cores,
         ini="plano", fim="plano")
    if dentes:
        serra(m, pts, [r[0] * 1.4 for r in rs], 0.18, 0.78, dentes, r1 * 2.0, r1 * 0.36, CASCA_ESCURA, inclina=1.1)
    if joelho:
        espinho(m, V(0, r1 * 0.9, comp * 0.93), V(0, 1.0, 0.45), joelho, r1 * 0.42, OCRE_CLARO)
    return m


def lamina(comp, larg, esp, cor, dentes=5, curvo=0.1, ganchos=1, n=8):
    """A canela em lâmina, do joelho (z = 0) ao pé: fina dos lados (`esp`), larga no plano da pata (`larg`),
    curva como uma foice para o fio de dentro (-Y), que é serrilhado com os dentes virados para a ponta; um
    gancho para trás perto do joelho e a agulha no fim."""
    m = Malha()
    nn = 16
    rs = interp([(0.0, esp * 0.9, larg * 0.7), (0.08, esp * 1.15, larg * 1.05), (0.32, esp, larg), (0.7, esp * 0.72, larg * 0.72),
                 (0.9, esp * 0.38, larg * 0.3), (1.0, 0.003, 0.003)], nn)
    pts = [V(0, -curvo * math.sin(math.pi * k / (nn - 1)), comp * k / (nn - 1)) for k in range(nn)]
    cores = [mistura(JUNTA, mistura(cor, PONTA, max(0.0, (k / (nn - 1) - 0.62) / 0.38)), min(1.0, 5 * k / nn)) for k in range(nn)]
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=n, expo=1.5, barriga=CASCA_ESCURA, cores=cores, ini="plano", fim="ponto")
    if dentes:
        serra(m, pts, [r[1] for r in rs], 0.2, 0.74, dentes, larg * 1.25, esp * 0.75, PONTA, lado=-1, inclina=1.2)
    for k in range(ganchos):
        z = comp * (0.07 + 0.1 * k)
        espinho(m, V(0, larg * 0.85, z), V(0, 1.0, -0.55), larg * 1.7, esp * 0.6, OCRE_CLARO)
    return m


def olhos(m, pontos, raio):
    for p in pontos:
        elipsoide(m, p, raio, raio, raio, (1, 1, 1), n=8, aneis=4, mat=BRASA)


def cauda_blindada(m, comp, r_max, cor, anel_cor, n_anel=5, sobe=0.3, ponta=0.15, achata=0.85, frestas=True, espinhos=True,
                   dorso=0.45, laterais=0.0):
    """O abdome de placas que se encaixam uma na outra (como a cauda de uma lagosta), de 0 a -`comp` em Z. Os
    espinhos do dorso têm `dorso` vezes o raio; com `laterais` > 0, cada anel ganha um par de espinhos dos lados."""
    ctrl = [V(0, 0, 0), V(0, sobe * 0.1, -comp * 0.3), V(0, sobe * 0.4, -comp * 0.65), V(0, sobe, -comp)]
    centro = curva(ctrl, 40)
    perfil = interp([(0.0, 0.55), (0.25, 1.0), (0.55, 0.92), (0.85, 0.55), (1.0, 0.2)], 40)
    for k in range(n_anel):
        t0 = k / n_anel
        t1 = (k + 1.25) / n_anel
        i0, i1 = int(t0 * 39), min(39, int(t1 * 39))
        pts = centro[i0:i1 + 1]
        rs = []
        for q in range(i0, i1 + 1):
            f = (q - i0) / max(1, i1 - i0)
            r = r_max * perfil[q][0] * (0.86 + 0.14 * f)
            rs.append((r, r * achata))
        cores = [mistura(anel_cor, cor, min(1.0, 3 * (q - i0) / max(1, i1 - i0))) for q in range(i0, i1 + 1)]
        cores[-1] = tom(cores[-1], 0.7)
        loft(m, pts, rs, cor, n=14, barriga=BARRIGA, crista=0.25, expo=2.3, plano=0.8, cores=cores, ini="plano", fim="plano")
        if frestas and 0 < k < n_anel - 1:
            p = centro[i0]
            r = r_max * perfil[i0][0] * 0.86
            elipsoide(m, p + V(0, -r * achata * 0.55, 0), r * 0.75, 0.045, 0.03, (1, 1, 1), n=10, aneis=3, mat=BRASA)
        meio = (i0 + i1) // 2
        p = centro[meio]
        r = r_max * perfil[meio][0]
        if espinhos and 0 < k < n_anel - 1:
            espinho(m, p + V(0, r * achata * 0.9, 0), V(0, 1, -0.6), r * dorso, r * 0.11, CASCA_ESCURA)
        if laterais and k < n_anel - 1:
            for lado in (-1, 1):
                espinho(m, p + V(r * 0.92 * lado, r * achata * 0.2, 0), V(lado, 0.3, -0.7), r * laterais, r * 0.09, CASCA_ESCURA, n=4)
    fim = centro[-1]
    t = (centro[-1] - centro[-3]).normalized()
    espinho(m, fim, t, ponta, r_max * 0.12, PONTA)
    return centro


def placas_dorso(m, z0, z1, larg, alt, y0, cor, n=3, espinhos=True, serra_n=0, borda=0.0):
    """As placas do dorso, de trás (`z0`) para a frente, cada uma passando um pouco por cima da de trás. Com
    `serra_n`, o rebordo de trás de cada placa sai em dentes; com `borda` > 0, um espinho de lado em cada placa."""
    passo = (z1 - z0) / n
    for k in range(n):
        a = z0 + k * passo - passo * 0.15
        b = a + passo * 1.3
        zs = [a + (b - a) * q / 5 for q in range(6)]
        ps = [V(0, y0 + alt * 0.25 * math.sin(math.pi * q / 5), z) for q, z in enumerate(zs)]
        rr = [0.6, 0.9, 1.0, 1.0, 0.9, 0.55]
        loft(m, ps, [(larg * r, alt * r) for r in rr], cor, n=14, crista=0.5, expo=2.7, plano=0.05, ini="plano", fim="plano",
             cores=[mistura(cor, CASCA_ESCURA, 0.6 if q == 0 else 0.0) for q in range(6)])
        if espinhos:
            for lado in (-1, 1):
                espinho(m, V(larg * 0.35 * lado, y0 + alt * 0.9, a + passo * 0.1), V(0.3 * lado, 0.55, -1.0), alt * 0.75, alt * 0.13,
                        CASCA_ESCURA)
        for q in range(serra_n):
            f = -0.8 + 1.6 * q / max(1, serra_n - 1)
            y = y0 + alt * 0.62 * math.sqrt(max(0.0, 1.0 - f * f))
            espinho(m, V(larg * 0.55 * f, y, a + passo * 0.06), V(f * 0.5, 0.4, -1.0), alt * 0.6, alt * 0.12, CASCA_ESCURA, n=4)
        if borda:
            for lado in (-1, 1):
                espinho(m, V(larg * 0.9 * lado, y0 + alt * 0.12, a + passo * 0.6), V(lado, -0.1, -0.45), borda, alt * 0.13,
                        OCRE_CLARO, n=4)


def mandibulas(P, comp, grossura, cor, abre=0.07, serras=2):
    for nome, lado in (("mandibula_e", 1), ("mandibula_d", -1)):
        m = Malha()
        ctrl = [V(0, 0, 0), V(abre * lado, -0.02, comp * 0.3), V(abre * lado, -0.04, comp * 0.62), V(0.0, -0.06, comp * 0.9),
                V(-abre * 0.9 * lado, -0.05, comp)]
        pts = curva(ctrl, 11)
        rs = interp([(0, grossura), (0.3, grossura * 1.1), (0.8, grossura * 0.5), (1.0, 0.004)], 11)
        loft(m, pts, [(r[0], r[0] * 1.25) for r in rs], cor, n=8, ini="plano", fim="ponto",
             cores=[mistura(JUNTA, mistura(cor, PONTA, k / 10), min(1.0, 3 * k / 10)) for k in range(11)])
        for k in range(serras):
            p = pts[2 + 2 * k] if serras > 3 else pts[3 + 2 * k]
            espinho(m, p, V(-1.0 * lado, -0.2, 0.3), grossura * 1.4, grossura * 0.3, PONTA)
        P[nome] = m


def foice(comp, larg, cor):
    """A foice do corredor: a lâmina curva com a serra de dentes no fio de dentro e dois ganchos nas costas."""
    m = Malha()
    nn = 16
    ctrl = [V(0, 0, 0), V(0, 0.05, comp * 0.3), V(0, 0.02, comp * 0.6), V(0, -0.1, comp * 0.86), V(0, -0.25, comp)]
    pts = curva(ctrl, nn)
    rs = interp([(0, 0.07, 0.075), (0.15, 0.055, larg * 0.8), (0.45, 0.035, larg), (0.8, 0.025, larg * 0.6), (1.0, 0.004, 0.004)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=10, ini="plano", fim="ponto", expo=1.6,
         cores=[mistura(JUNTA, mistura(cor, PONTA, max(0.0, k / nn - 0.4)), min(1.0, 4 * k / nn)) for k in range(nn)])
    for k in range(3, nn - 2, 2):
        espinho(m, pts[k] + V(0, -rs[k][1] * 0.8, 0), V(0, -1.0, 0.6), comp * 0.1, 0.02, PONTA, n=4)
    for k in (2, 6):
        espinho(m, pts[k] + V(0, rs[k][1] * 0.7, 0), V(0, 1.0, -0.4), comp * 0.14, 0.025, CASCA_ESCURA)
    return m


def asa(comp, larg):
    """A asa: a membrana (material asa, meio transparente) com as nervuras escuras por cima e a borda de ataque
    mais grossa, com espinhos na raiz."""
    m = Malha()
    nn = 12
    pts = [V(0, 0, comp * k / (nn - 1)) for k in range(nn)]
    rs = interp([(0, 0.04), (0.18, larg * 0.85), (0.5, larg), (0.82, larg * 0.75), (1.0, 0.02)], nn)
    loft(m, pts, [(r[0], 0.006) for r in rs], (1, 1, 1), n=8, ini="plano", fim="ponto", mat=ASA)
    for dx in (0.85, 0.35, -0.15, -0.6):
        loft(m, [V(larg * dx * 0.3, 0.008, 0.02), V(larg * dx * 0.8, 0.008, comp * 0.45), V(larg * dx * 0.55, 0.008, comp * 0.9)],
             [(0.014 if dx > 0.8 else 0.01, 0.007), (0.009, 0.005), (0.004, 0.004)], CASCA_ESCURA, n=5, ini="plano", fim="ponto")
    for z in (0.35, 0.65):
        loft(m, [V(larg * 0.7, 0.009, comp * z), V(-larg * 0.55, 0.009, comp * (z + 0.04))], [(0.006, 0.004), (0.004, 0.003)],
             CASCA_ESCURA, n=4, ini="plano", fim="plano", alto=(0, 1, 0))
    elipsoide(m, V(0, 0, 0.04), 0.05, 0.035, 0.08, JUNTA, n=6, aneis=3)
    espinho(m, V(larg * 0.25, 0.01, 0.1), V(0.4, 0.3, 1.0), 0.16, 0.02, CASCA_ESCURA, n=4)
    return m


def juntas(m, pontos, r):
    for p in pontos:
        for lado in (-1, 1):
            elipsoide(m, V(p[0] * lado, p[1], p[2]), r, r, r, JUNTA, n=8, aneis=4)


def fresta(m, y, z, rx, ry):
    """Uma fresta acesa (brasa) atravessando o corpo por baixo."""
    loft(m, [V(0, y, z - 0.012), V(0, y, z + 0.012)], [(rx, ry), (rx, ry)], (1, 1, 1), n=14, mat=BRASA, plano=0.7, ini=None, fim=None)


# ---------------------------------------------------------------- O corredor (o guerreiro da massa)
def corredor():
    P = {}
    m = Malha()
    pts = [V(0, -0.02, -0.46), V(0, 0.03, -0.3), V(0, 0.06, -0.08), V(0, 0.06, 0.14), V(0, 0.04, 0.32), V(0, 0.0, 0.47)]
    loft(m, pts, [(0.15, 0.12), (0.27, 0.2), (0.31, 0.24), (0.29, 0.23), (0.23, 0.18), (0.14, 0.11)], OCRE, n=14,
         barriga=BARRIGA, crista=0.25, expo=2.6, plano=0.75, ini="plano", fim="plano")
    placas_dorso(m, -0.46, 0.46, 0.31, 0.17, 0.07, OCRE_CLARO, n=3, serra_n=5, borda=0.18)
    juntas(m, [(0.26, -0.03, 0.16), (0.26, -0.03, -0.26)], 0.1)
    fresta(m, -0.03, -0.12, 0.28, 0.19)
    fresta(m, -0.03, 0.16, 0.28, 0.19)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 1.1, 0.36, OCRE, CASCA_ESCURA, n_anel=5, sobe=0.34, ponta=0.32, dorso=0.75, laterais=0.6)
    P["abdomen"] = m
    # a cabeça: um elmo comprido e anguloso, a crista serrilhada que cobre a nuca e os chifres para trás
    m = Malha()
    nn = 12
    rs = interp([(0.0, 0.15, 0.14), (0.25, 0.2, 0.16), (0.6, 0.15, 0.12), (0.85, 0.09, 0.07), (1.0, 0.05, 0.035)], nn)
    pts = curva([V(0, 0, 0), V(0, 0.02, 0.2), V(0, -0.03, 0.42), V(0, -0.12, 0.62)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], OCRE, n=14, barriga=CASCA_ESCURA, crista=0.5, expo=2.8, ini="plano", fim="ponto",
         ponta_fim=0.04, cores=[mistura(OCRE_CLARO, OCRE, k / nn) for k in range(nn)])
    crista = curva([V(0, 0.1, 0.42), V(0, 0.17, 0.2), V(0, 0.16, -0.05), V(0, 0.1, -0.2)], 8)
    rc = [(0.05, 0.03), (0.14, 0.05), (0.18, 0.06), (0.16, 0.05), (0.1, 0.03), (0.05, 0.02), (0.03, 0.015), (0.01, 0.01)]
    loft(m, crista, rc, OCRE_CLARO, n=10, crista=0.6, expo=2.8, ini="ponto", fim="ponto",
         cores=[mistura(OCRE_CLARO, CASCA_ESCURA, k / 10) for k in range(8)])
    serra(m, crista, [r[1] * 1.6 for r in rc], 0.1, 0.75, 5, 0.1, 0.022, CASCA_ESCURA, inclina=0.9)
    for lado in (-1, 1):
        espinho(m, V(0.1 * lado, 0.17, 0.02), V(0.3 * lado, 0.55, -1.0), 0.56, 0.055, OCRE_CLARO)
        espinho(m, V(0.15 * lado, 0.08, 0.14), V(0.9 * lado, 0.35, -1.0), 0.24, 0.035, CASCA_ESCURA)
        olhos(m, [V(0.16 * lado, 0.05, 0.25), V(0.145 * lado, 0.02, 0.33), V(0.12 * lado, -0.01, 0.4)], 0.026)
    elipsoide(m, V(0, -0.12, 0.5), 0.06, 0.04, 0.08, JUNTA, n=8, aneis=4)
    P["cabeca"] = m
    mandibulas(P, 0.52, 0.05, OCRE_CLARO, abre=0.09, serras=4)
    canela = mistura(OCRE, CASCA_ESCURA, 0.4)
    P["coxa_0"] = coxa(1.3, 0.09, 0.07, OCRE, dentes=4, joelho=0.34)
    P["canela_0"] = lamina(2.0, 0.13, 0.036, canela, dentes=6)
    P["coxa_1"] = coxa(1.35, 0.095, 0.072, OCRE, dentes=4, joelho=0.36)
    P["canela_1"] = lamina(2.1, 0.135, 0.038, canela, dentes=6)
    P["braco"] = coxa(0.65, 0.08, 0.07, OCRE, dentes=2)
    P["foice"] = foice(1.15, 0.15, mistura(OCRE, CASCA_ESCURA, 0.3))
    esq = {
        "escala": 1.0, "altura": 1.0, "raio": 0.72, "voa": False,
        "cabeca": [0.0, 0.06, 0.45], "abdomen": [0.0, 0.0, -0.44],
        "mandibulas": [[0.09, -0.08, 0.5], [-0.09, -0.08, 0.5]],
        "pernas": [
            {"par": 0, "quadril": [0.27, -0.02, 0.16], "l1": 1.3, "l2": 2.0, "pe": [1.3, -1.0, 1.05], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.26, -0.02, -0.26], "l1": 1.35, "l2": 2.1, "pe": [1.35, -1.0, -1.25], "polo": [0.3, 1.0, -0.15]},
        ],
        "bracos": {"ombro": [0.17, 0.08, 0.42], "l1": 0.65, "l2": 1.15, "guarda": [0.26, 0.08, 1.3], "golpe": [0.15, -0.95, 1.7],
                   "erguida": [0.48, 1.15, 0.8], "polo": [0.45, 1.0, -0.5]},
    }
    return P, esq


# ---------------------------------------------------------------- O saltador (o que flanqueia e pula)
def saltador():
    P = {}
    cor = mistura(CASCA_ESCURA, OCRE, 0.35)
    m = Malha()
    pts = [V(0, 0.0, -0.28), V(0, 0.03, -0.12), V(0, 0.04, 0.08), V(0, 0.02, 0.24), V(0, -0.01, 0.32)]
    loft(m, pts, [(0.12, 0.1), (0.19, 0.15), (0.2, 0.16), (0.16, 0.13), (0.1, 0.08)], cor, n=12, barriga=BARRIGA, crista=0.3, expo=2.4,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.28, 0.3, 0.2, 0.11, 0.05, OCRE_CLARO, n=2, serra_n=4, borda=0.1)
    elipsoide(m, V(0.18, 0.0, 0.14), 0.07, 0.07, 0.07, JUNTA, n=8, aneis=4)
    elipsoide(m, V(-0.18, 0.0, 0.14), 0.07, 0.07, 0.07, JUNTA, n=8, aneis=4)
    juntas(m, [(0.17, 0.04, -0.14)], 0.1)
    fresta(m, -0.02, 0.0, 0.19, 0.14)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.75, 0.22, cor, OCRE_CLARO, n_anel=4, sobe=0.35, ponta=0.24, dorso=0.7, laterais=0.45)
    P["abdomen"] = m
    m = Malha()
    nn = 10
    rs = interp([(0.0, 0.11, 0.1), (0.3, 0.13, 0.11), (0.7, 0.08, 0.07), (1.0, 0.03, 0.03)], nn)
    pts = curva([V(0, 0, 0), V(0, 0.0, 0.15), V(0, -0.04, 0.3), V(0, -0.08, 0.4)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.4, expo=2.6, ini="plano", fim="ponto")
    # o chifre da frente, serrilhado nas costas, e dois menores para trás
    chifre = curva([V(0, 0.08, 0.1), V(0, 0.22, 0.24), V(0, 0.4, 0.34), V(0, 0.52, 0.32)], 9)
    rch = [(0.05, 0.05), (0.045, 0.045), (0.04, 0.04), (0.033, 0.033), (0.026, 0.026), (0.02, 0.02), (0.014, 0.014), (0.008, 0.008), (0.003, 0.003)]
    loft(m, chifre, rch, OCRE_CLARO, n=8, ini="plano", fim="ponto", alto=(0, 0, -1),
         cores=[mistura(OCRE_CLARO, PONTA, k / 8) for k in range(9)])
    serra(m, chifre, [r[1] for r in rch], 0.2, 0.7, 3, 0.07, 0.014, CASCA_ESCURA, lado=1, inclina=0.6, alto=(0, 0, -1))
    for lado in (-1, 1):
        espinho(m, V(0.08 * lado, 0.09, 0.02), V(0.5 * lado, 0.6, -1.0), 0.22, 0.03, CASCA_ESCURA)
        olhos(m, [V(0.1 * lado, 0.04, 0.16), V(0.085 * lado, 0.02, 0.23)], 0.022)
    P["cabeca"] = m
    mandibulas(P, 0.26, 0.03, OCRE_CLARO, abre=0.05, serras=2)
    canela = mistura(cor, OCRE, 0.3)
    P["coxa_0"] = coxa(0.62, 0.06, 0.05, cor, dentes=2, joelho=0.14)
    P["canela_0"] = lamina(0.9, 0.065, 0.028, canela, dentes=4)
    P["coxa_1"] = coxa(0.88, 0.1, 0.085, OCRE_CLARO, dentes=5, joelho=0.26, grosso=1.45)  # a coxa de pulo
    P["canela_1"] = lamina(1.05, 0.085, 0.032, canela, dentes=5)
    esq = {
        "escala": 1.0, "altura": 0.62, "raio": 0.5, "voa": False,
        "cabeca": [0.0, 0.03, 0.31], "abdomen": [0.0, 0.02, -0.27],
        "mandibulas": [[0.05, -0.06, 0.36], [-0.05, -0.06, 0.36]],
        "pernas": [
            {"par": 0, "quadril": [0.18, 0.0, 0.14], "l1": 0.62, "l2": 0.9, "pe": [0.62, -0.62, 0.78], "polo": [0.4, 1.0, 0.2]},
            {"par": 1, "quadril": [0.17, 0.04, -0.14], "l1": 0.88, "l2": 1.05, "pe": [0.52, -0.62, -0.58], "polo": [0.15, 1.0, -0.9]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O zumbidor (o que voa)
def zumbidor():
    P = {}
    cor = mistura(CASCA_ESCURA, OCRE, 0.5)
    m = Malha()
    elipsoide(m, V(0, 0, 0), 0.17, 0.16, 0.24, cor, n=12, aneis=6, barriga=BARRIGA)
    placas_dorso(m, -0.22, 0.22, 0.16, 0.09, 0.1, OCRE_CLARO, n=2, espinhos=False, serra_n=4)
    for lado in (-1, 1):
        espinho(m, V(0.07 * lado, 0.17, 0.12), V(0.35 * lado, 1.0, 0.25), 0.2, 0.03, CASCA_ESCURA)
    juntas(m, [(0.12, 0.12, 0.06)], 0.05)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 1.1, 0.17, cor, OCRE_CLARO, n_anel=6, sobe=-0.3, ponta=0.4, dorso=0.6, laterais=0.4)
    P["abdomen"] = m
    m = Malha()
    elipsoide(m, V(0, 0, 0.1), 0.12, 0.11, 0.12, cor, n=12, aneis=6)
    for lado in (-1, 1):  # olhos grandes de muitas faces, acesos
        elipsoide(m, V(0.09 * lado, 0.03, 0.13), 0.065, 0.075, 0.08, (1, 1, 1), n=10, aneis=5, mat=BRASA)
        espinho(m, V(0.04 * lado, 0.1, 0.12), V(0.4 * lado, 1.0, 0.6), 0.26, 0.012, CASCA_ESCURA)  # antenas
        espinho(m, V(0.06 * lado, 0.09, 0.04), V(0.3 * lado, 0.5, -1.0), 0.16, 0.025, OCRE_CLARO)
    P["cabeca"] = m
    mandibulas(P, 0.2, 0.025, OCRE_CLARO, abre=0.035, serras=2)
    P["coxa_0"] = coxa(0.42, 0.035, 0.03, cor, dentes=1)
    P["canela_0"] = lamina(0.6, 0.04, 0.016, cor, dentes=3, ganchos=0)
    P["coxa_1"] = coxa(0.46, 0.035, 0.03, cor, dentes=1)
    P["canela_1"] = lamina(0.65, 0.04, 0.016, cor, dentes=3, ganchos=0)
    P["asa"] = asa(1.5, 0.3)
    esq = {
        "escala": 1.1, "altura": 0.0, "raio": 0.45, "voa": True,
        "cabeca": [0.0, 0.02, 0.21], "abdomen": [0.0, 0.0, -0.19],
        "mandibulas": [[0.035, -0.06, 0.21], [-0.035, -0.06, 0.21]],
        "pernas": [
            {"par": 0, "quadril": [0.12, -0.1, 0.08], "l1": 0.42, "l2": 0.6, "pe": [0.25, -0.6, 0.32], "polo": [0.5, 1.0, 0.6]},
            {"par": 1, "quadril": [0.12, -0.1, -0.08], "l1": 0.46, "l2": 0.65, "pe": [0.28, -0.65, -0.42], "polo": [0.5, 1.0, -0.4]},
        ],
        "asas": [
            {"base": [0.1, 0.14, 0.08], "dir": [1.0, 0.12, 0.25], "comp": 1.5, "fase": 0.0},
            {"base": [0.1, 0.12, -0.07], "dir": [1.0, 0.05, -0.4], "comp": 1.5, "fase": 0.25},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O couraçado (o aríete que abre brecha)
def couracado():
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.45)
    m = Malha()
    pts = [V(0, -0.02, -0.55), V(0, 0.05, -0.32), V(0, 0.08, 0.0), V(0, 0.06, 0.3), V(0, 0.02, 0.52)]
    loft(m, pts, [(0.34, 0.24), (0.52, 0.34), (0.58, 0.38), (0.54, 0.35), (0.4, 0.26)], cor, n=16, barriga=BARRIGA, crista=0.2, expo=2.8,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.55, 0.5, 0.58, 0.24, 0.12, mistura(OCRE_CLARO, OSSO, 0.3), n=4, serra_n=6, borda=0.3)
    juntas(m, [(0.5, -0.1, 0.3), (0.5, -0.1, 0.0), (0.5, -0.1, -0.3)], 0.13)
    fresta(m, -0.08, -0.2, 0.52, 0.3)
    fresta(m, -0.08, 0.15, 0.52, 0.3)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.95, 0.55, cor, CASCA_ESCURA, n_anel=4, sobe=0.1, ponta=0.22, achata=0.72, dorso=0.6, laterais=0.42)
    P["abdomen"] = m
    # a cabeça é o aríete: três lâminas grossas de osso sobrepostas como telhas, em proa (o meio avança), cada uma
    # com o rebordo de baixo serrilhado; uma serra de dentes grandes na quilha do meio, chifres nos cantos de cima,
    # presas embaixo e as fendas dos olhos acesas no vão entre a primeira lâmina e a segunda
    m = Malha()
    elipsoide(m, V(0, -0.08, 0.12), 0.32, 0.24, 0.28, cor, n=12, aneis=6)
    lj = Malha()
    nn = 13
    W = 0.9

    def proa(x):
        return 0.3 * (1.0 - min(1.0, abs(x) / W)) ** 1.3

    for y, meia, avanco, larg in ((0.32, 0.21, 0.1, 0.82), (0.0, 0.21, 0.05, 0.9), (-0.3, 0.19, 0.0, 0.84)):
        xs = [-larg + 2 * larg * k / (nn - 1) for k in range(nn)]
        alt = [meia * (1.0 - 0.3 * (x / larg) ** 2) for x in xs]
        loft(lj, [V(x, y, proa(x) + avanco) for x in xs], [(0.075, a) for a in alt], OSSO, n=12, expo=3.2, ini="plano", fim="plano",
             barriga=mistura(OSSO, CASCA_ESCURA, 0.75),
             cores=[mistura(OSSO, mistura(OCRE_CLARO, CASCA_ESCURA, 0.45), abs(x / larg) ** 1.6) for x in xs])
        for k in range(1, nn - 1):
            x = xs[k]
            espinho(lj, V(x, y - alt[k] * 0.85, proa(x) + avanco + 0.03), V(0, -1.0, 0.55), 0.1 + 0.05 * (k % 2), 0.035,
                    mistura(OSSO, CASCA_ESCURA, 0.4), n=4)
    for k in range(5):
        y = -0.42 + 0.22 * k
        espinho(lj, V(0, y, proa(0) + 0.1 + 0.04), V(0, -0.25, 1.0), 0.16 + 0.05 * (k % 2), 0.05, CASCA_ESCURA, n=4)
    for lado in (-1, 1):
        espinho(lj, V(0.74 * lado, 0.42, 0.04), V(0.55 * lado, 0.9, -0.35), 0.55, 0.08, OSSO)
        espinho(lj, V(0.62 * lado, -0.4, 0.1), V(0.25 * lado, -0.3, 1.0), 0.6, 0.08, OSSO)
        elipsoide(lj, V(0.3 * lado, 0.09, proa(0.3) + 0.06), 0.09, 0.02, 0.03, (1, 1, 1), n=8, aneis=3, mat=BRASA)
    m.juntar(lj, Matrix.Translation(V(0, 0.12, 0.4)) @ Matrix.Rotation(R(-20), 4, "X"))
    P["cabeca"] = m
    mandibulas(P, 0.32, 0.06, OSSO, abre=0.08, serras=3)
    canela = mistura(cor, OCRE_CLARO, 0.2)
    for par, l1 in ((0, 0.7), (1, 0.7), (2, 0.75)):
        P["coxa_%d" % par] = coxa(l1, 0.13, 0.11, cor, dentes=3, joelho=0.24, grosso=1.2)
        P["canela_%d" % par] = lamina(1.0 + 0.05 * (par == 2), 0.15, 0.065, canela, dentes=4, curvo=0.06)
    esq = {
        "escala": 1.15, "altura": 0.72, "raio": 0.95, "voa": False,
        "cabeca": [0.0, 0.05, 0.52], "abdomen": [0.0, 0.0, -0.55],
        "mandibulas": [[0.12, -0.3, 0.38], [-0.12, -0.3, 0.38]],
        "pernas": [
            {"par": 0, "quadril": [0.5, -0.1, 0.3], "l1": 0.7, "l2": 1.0, "pe": [1.15, -0.72, 0.95], "polo": [0.4, 1.0, 0.1]},
            {"par": 1, "quadril": [0.5, -0.1, 0.0], "l1": 0.7, "l2": 1.0, "pe": [1.28, -0.72, 0.0], "polo": [0.4, 1.0, 0.0]},
            {"par": 2, "quadril": [0.5, -0.1, -0.3], "l1": 0.75, "l2": 1.05, "pe": [1.15, -0.72, -0.98], "polo": [0.4, 1.0, -0.1]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O cuspidor (a artilharia de ácido, sobre pernas de pau)
def cuspidor():
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.25)
    m = Malha()
    pts = [V(0, 0.0, -0.3), V(0, 0.03, -0.12), V(0, 0.04, 0.1), V(0, 0.02, 0.26), V(0, 0.0, 0.34)]
    loft(m, pts, [(0.14, 0.12), (0.22, 0.17), (0.23, 0.18), (0.19, 0.15), (0.12, 0.1)], cor, n=12, barriga=BARRIGA, crista=0.3, expo=2.4,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.3, 0.32, 0.23, 0.12, 0.06, OCRE_CLARO, n=2, serra_n=4, borda=0.1)
    juntas(m, [(0.2, -0.02, 0.16), (0.22, -0.02, 0.0), (0.2, -0.02, -0.18)], 0.075)
    P["torax"] = m
    # o saco: verde aceso por dentro, cintado de costelas escuras, blindado por cima e com as chaminés de ácido
    m = Malha()
    eixo = V(0, 0.6, -0.8).normalized()
    centro = eixo * 0.66
    elipsoide(m, centro, 0.5, 0.46, 0.68, (1, 1, 1), n=16, aneis=8, mat=ACIDO, eixo=eixo)
    # as cintas: anéis grossos de casca em volta do saco, cada um com a crista de espinhos por cima
    cima = V(0, 0.8, 0.6)
    lado_s = cima.cross(eixo).normalized()
    for k in range(5):
        f = -0.7 + 1.4 * k / 4
        r = 0.505 * math.cos(math.asin(max(-1, min(1, f)))) + 0.02
        c = centro + eixo * 0.68 * f
        loft(m, [c - eixo * 0.04, c, c + eixo * 0.04], [(r, r * 0.93), (r + 0.03, r * 0.93 + 0.03), (r, r * 0.93)],
             mistura(CASCA_ESCURA, OCRE, 0.3), n=16, ini=None, fim=None, alto=(0, 0.8, 0.6), barriga=JUNTA)
        for q in (-1, 0, 1):
            d = (cima + lado_s * 0.55 * q).normalized()
            espinho(m, c + d * (r * 0.93 + 0.02), d - eixo * 0.5, 0.1 + 0.06 * (q == 0), 0.028, OCRE_CLARO, n=4)
    rot = Matrix.Translation(centro) @ Matrix.Rotation(math.atan2(0.6, 0.8), 4, "X")
    chamine = Malha()
    for x, z in ((0.22, -0.15), (-0.22, -0.15), (0.0, 0.2)):
        base = V(x, 0.36, z)
        topo = V(x * 1.4, 0.62, z - 0.06)
        loft(chamine, [base, (base + topo) * 0.5, topo], [(0.07, 0.07), (0.055, 0.055), (0.075, 0.075)], CASCA_ESCURA, n=10, ini="plano",
             fim=None, alto=(0, 0, 1))
        elipsoide(chamine, topo, 0.06, 0.06, 0.025, (1, 1, 1), n=10, aneis=3, mat=ACIDO, eixo=(topo - base).normalized())
    m.juntar(chamine, rot)
    loft(m, [V(0, 0, 0), centro - eixo * 0.5], [(0.14, 0.12), (0.24, 0.22)], cor, n=12, ini="plano", fim="plano")
    P["abdomen"] = m
    # a cabeça: o pescoço comprido em anéis que termina no bocal largo, aceso por dentro
    m = Malha()
    nn = 14
    pts = curva([V(0, 0, 0), V(0, 0.14, 0.2), V(0, 0.32, 0.38), V(0, 0.44, 0.58)], nn)
    rs = interp([(0, 0.11), (0.4, 0.08), (0.8, 0.075), (1.0, 0.1)], nn)
    loft(m, pts, [(r[0], r[0]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.3, ini="plano", fim="plano",
         cores=[mistura(cor, OCRE_CLARO, 0.45 if k % 3 == 0 else 0.0) for k in range(nn)])
    fim = pts[-1]
    t = (pts[-1] - pts[-2]).normalized()
    loft(m, [fim - t * 0.02, fim + t * 0.06, fim + t * 0.1], [(0.1, 0.1), (0.14, 0.14), (0.15, 0.15)], CASCA_ESCURA, n=12, ini=None,
         fim=None, alto=(0, 1, 0))
    elipsoide(m, fim + t * 0.05, 0.12, 0.12, 0.04, (1, 1, 1), n=12, aneis=3, mat=ACIDO, eixo=t)
    for lado in (-1, 1):
        olhos(m, [pts[3] + V(0.08 * lado, 0.04, 0.0), pts[4] + V(0.075 * lado, 0.05, 0.0)], 0.02)
        espinho(m, pts[6] + V(0.06 * lado, 0.05, 0), V(0.5 * lado, 0.6, -0.6), 0.2, 0.026, CASCA_ESCURA)
        espinho(m, pts[9] + V(0.05 * lado, 0.05, 0), V(0.5 * lado, 0.7, -0.4), 0.14, 0.02, CASCA_ESCURA)
    P["cabeca"] = m
    mandibulas(P, 0.18, 0.025, OCRE_CLARO, abre=0.04, serras=1)
    canela = mistura(cor, CASCA_ESCURA, 0.3)
    for par, l1, l2 in ((0, 1.0, 1.45), (1, 0.95, 1.4), (2, 1.0, 1.5)):
        P["coxa_%d" % par] = coxa(l1, 0.065, 0.055, cor, dentes=3, joelho=0.2)
        P["canela_%d" % par] = lamina(l2, 0.075, 0.03, canela, dentes=5)
    esq = {
        "escala": 1.0, "altura": 1.05, "raio": 0.62, "voa": False,
        "cabeca": [0.0, 0.04, 0.32], "abdomen": [0.0, 0.03, -0.28],
        "mandibulas": [[0.05, 0.42, 0.86], [-0.05, 0.42, 0.86]],
        "pernas": [
            {"par": 0, "quadril": [0.2, -0.02, 0.16], "l1": 1.0, "l2": 1.45, "pe": [0.95, -1.05, 0.9], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.22, -0.02, 0.0], "l1": 0.95, "l2": 1.4, "pe": [1.12, -1.05, 0.0], "polo": [0.3, 1.0, 0.0]},
            {"par": 2, "quadril": [0.2, -0.02, -0.18], "l1": 1.0, "l2": 1.5, "pe": [0.95, -1.05, -0.92], "polo": [0.3, 1.0, -0.15]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O rastejador (o comum de matilha: baixo, chato, rápido)
def rastejador():
    P = {}
    cor = mistura(CASCA_ESCURA, OCRE, 0.42)
    m = Malha()
    # a carapaça: um escudo chato e largo, de rebordo serrilhado e uma fileira de espinhos no meio
    zs = [-0.4, -0.25, 0.0, 0.22, 0.36]
    ls = [0.2, 0.36, 0.42, 0.38, 0.22]
    loft(m, [V(0, 0.02 * math.sin(math.pi * (z + 0.4) / 0.76), z) for z in zs], [(l, l * 0.36) for l in ls], cor, n=16, barriga=BARRIGA,
         crista=0.45, expo=3.0, plano=0.45, ini="plano", fim="plano",
         cores=[mistura(cor, OCRE_CLARO, 0.25) for _ in zs])
    for k in range(11):
        z = -0.34 + 0.66 * k / 10
        w = 0.0
        for q in range(len(zs) - 1):
            if zs[q] <= z <= zs[q + 1]:
                f = (z - zs[q]) / (zs[q + 1] - zs[q])
                w = ls[q] + (ls[q + 1] - ls[q]) * f
        for lado in (-1, 1):
            espinho(m, V(w * 0.94 * lado, -0.01, z), V(lado, 0.12, -0.35), 0.1 + 0.05 * (k % 2), 0.03, OCRE_CLARO, n=4)
    for z in (-0.22, 0.0, 0.2):
        espinho(m, V(0, 0.17, z), V(0, 1.0, -0.7), 0.16, 0.035, CASCA_ESCURA)
    juntas(m, [(0.3, -0.04, 0.2), (0.33, -0.04, 0.0), (0.3, -0.04, -0.2)], 0.06)
    fresta(m, -0.06, 0.3, 0.2, 0.07)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.48, 0.2, cor, OCRE_CLARO, n_anel=3, sobe=0.04, ponta=0.16, achata=0.55, dorso=0.6, laterais=0.6)
    P["abdomen"] = m
    # a cabeça: uma cunha baixa, com quatro olhos acesos, debaixo da carapaça
    m = Malha()
    nn = 8
    pts = curva([V(0, 0, 0), V(0, 0.0, 0.1), V(0, -0.02, 0.2)], nn)
    rs = interp([(0, 0.15, 0.07), (0.6, 0.13, 0.06), (1.0, 0.06, 0.03)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.3, expo=2.8, ini="plano", fim="ponto")
    for lado in (-1, 1):
        olhos(m, [V(0.08 * lado, 0.05, 0.1), V(0.12 * lado, 0.04, 0.05)], 0.018)
    P["cabeca"] = m
    mandibulas(P, 0.42, 0.04, OCRE_CLARO, abre=0.12, serras=3)
    canela = mistura(cor, OCRE, 0.25)
    for par in range(3):
        P["coxa_%d" % par] = coxa(0.45, 0.06, 0.05, cor, dentes=2, joelho=0.12)
        P["canela_%d" % par] = lamina(0.72, 0.065, 0.028, canela, dentes=4, curvo=0.08)
    esq = {
        "escala": 0.9, "altura": 0.36, "raio": 0.45, "voa": False,
        "cabeca": [0.0, -0.03, 0.34], "abdomen": [0.0, 0.0, -0.38],
        "mandibulas": [[0.07, -0.05, 0.48], [-0.07, -0.05, 0.48]],
        "pernas": [
            {"par": 0, "quadril": [0.3, -0.03, 0.2], "l1": 0.45, "l2": 0.72, "pe": [0.82, -0.36, 0.68], "polo": [0.2, 1.0, 0.1]},
            {"par": 1, "quadril": [0.33, -0.03, 0.0], "l1": 0.45, "l2": 0.72, "pe": [0.95, -0.36, 0.0], "polo": [0.2, 1.0, 0.0]},
            {"par": 2, "quadril": [0.3, -0.03, -0.2], "l1": 0.45, "l2": 0.72, "pe": [0.82, -0.36, -0.62], "polo": [0.2, 1.0, -0.1]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O ferrão (o comum de alcance: a cauda em arco que pica de longe)
def ferrao():
    P = {}
    cor = mistura(FERRUGEM, OCRE, 0.35)
    m = Malha()
    pts = [V(0, 0.0, -0.34), V(0, 0.04, -0.16), V(0, 0.06, 0.06), V(0, 0.04, 0.26), V(0, 0.0, 0.38)]
    loft(m, pts, [(0.18, 0.13), (0.27, 0.19), (0.29, 0.2), (0.25, 0.17), (0.15, 0.11)], cor, n=14, barriga=BARRIGA, crista=0.3, expo=2.6,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.34, 0.36, 0.29, 0.15, 0.06, mistura(OCRE_CLARO, FERRUGEM, 0.3), n=3, serra_n=4, borda=0.13)
    juntas(m, [(0.26, -0.03, 0.2), (0.28, -0.03, 0.0), (0.26, -0.03, -0.2)], 0.075)
    fresta(m, -0.03, 0.08, 0.27, 0.17)
    P["torax"] = m
    # a cauda: sete gomos num arco que sobe por trás e passa por cima do corpo, com a glândula acesa na ponta e a
    # agulha curva virada para a frente. O C++ gira a peça inteira para a frente no golpe (`cauda`).
    m = Malha()
    ctrl = [V(0, 0, 0), V(0, 0.14, -0.38), V(0, 0.65, -0.72), V(0, 1.25, -0.6), V(0, 1.6, -0.15), V(0, 1.58, 0.35)]
    eixo = curva(ctrl, 60)
    T, U, S = _quadros(eixo, (0, 1, 0))
    n_gomo = 7
    for k in range(n_gomo):
        i0 = int(k * 59 / n_gomo)
        i1 = min(59, int((k + 1.2) * 59 / n_gomo))
        gomo = eixo[i0:i1 + 1]
        r = 0.2 - 0.1 * k / (n_gomo - 1)
        nq = len(gomo)
        prof = [r * (0.78 + 0.28 * math.sin(math.pi * q / (nq - 1))) for q in range(nq)]
        cores = [mistura(OCRE_CLARO, cor, min(1.0, 3 * q / (nq - 1))) for q in range(nq)]
        cores[-1] = tom(cores[-1], 0.7)
        loft(m, gomo, [(p, p * 0.9) for p in prof], cor, n=12, barriga=BARRIGA, crista=0.3, expo=2.3, cores=cores, ini="plano", fim="plano",
             alto=(0, 1, 0))
        meio = (i0 + i1) // 2
        fora = -U[meio]  # U aponta para dentro do arco
        espinho(m, eixo[meio] + fora * r * 0.95, fora - T[meio] * 0.5, r * 0.8, r * 0.13, CASCA_ESCURA)
        for lado in (-1, 1):
            espinho(m, eixo[meio] + S[meio] * r * 0.9 * lado, S[meio] * lado + fora * 0.3 - T[meio] * 0.5, r * 0.55, r * 0.1, CASCA_ESCURA, n=4)
        if 0 < k < n_gomo - 1:
            elipsoide(m, eixo[i0] + U[i0] * r * 0.6, r * 0.55, 0.03, 0.025, (1, 1, 1), n=8, aneis=3, mat=BRASA, eixo=T[i0], alto=U[i0])
    fim = eixo[-1]
    t = T[-1]
    elipsoide(m, fim + t * 0.1, 0.13, 0.12, 0.16, (1, 1, 1), n=12, aneis=6, mat=BRASA, eixo=t)
    for f in (-0.5, 0.4):
        c = fim + t * (0.1 + 0.16 * f)
        rr = 0.135 * math.cos(math.asin(f)) + 0.008
        loft(m, [c - t * 0.015, c + t * 0.015], [(rr, rr * 0.93), (rr, rr * 0.93)], CASCA_ESCURA, n=12, ini=None, fim=None, alto=(0, 1, 0))
    baixo = V(0, -1, 0)
    agulha = curva([fim + t * 0.22, fim + t * 0.36 + baixo * 0.03, fim + t * 0.46 + baixo * 0.16, fim + t * 0.48 + baixo * 0.34], 9)
    ra = [(0.06 - 0.0065 * k, 0.06 - 0.0065 * k) for k in range(9)]
    loft(m, agulha, ra, PONTA, n=8, ini="plano", fim="ponto", alto=(0, 1, 0),
         cores=[mistura(CASCA_ESCURA, PONTA, k / 8) for k in range(9)])
    P["abdomen"] = m
    # a cabeça: baixa, sob um capuz chato de rebordo serrilhado, com seis olhos acesos
    m = Malha()
    nn = 9
    pts = curva([V(0, 0, 0), V(0, 0.02, 0.14), V(0, -0.03, 0.28), V(0, -0.08, 0.36)], nn)
    rs = interp([(0, 0.17, 0.12), (0.4, 0.19, 0.12), (0.8, 0.12, 0.08), (1, 0.05, 0.04)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.3, expo=2.8, ini="plano", fim="ponto")
    elipsoide(m, V(0, 0.1, 0.1), 0.27, 0.05, 0.2, mistura(OCRE_CLARO, FERRUGEM, 0.3), n=14, aneis=5)
    for k in range(7):
        a = math.pi * (0.15 + 0.7 * k / 6)
        espinho(m, V(0.26 * math.cos(a), 0.1, 0.1 + 0.19 * math.sin(a)), V(math.cos(a), 0.15, math.sin(a)), 0.09, 0.025, CASCA_ESCURA, n=4)
    for lado in (-1, 1):
        olhos(m, [V(0.11 * lado, 0.05, 0.22), V(0.15 * lado, 0.04, 0.16), V(0.07 * lado, 0.04, 0.27)], 0.02)
    P["cabeca"] = m
    mandibulas(P, 0.3, 0.04, OCRE_CLARO, abre=0.07, serras=2)
    canela = mistura(cor, CASCA_ESCURA, 0.35)
    for par, l1, l2 in ((0, 0.85, 1.25), (1, 0.85, 1.3), (2, 0.9, 1.3)):
        P["coxa_%d" % par] = coxa(l1, 0.075, 0.062, cor, dentes=3, joelho=0.2)
        P["canela_%d" % par] = lamina(l2, 0.085, 0.034, canela, dentes=5)
    esq = {
        "escala": 1.05, "altura": 0.78, "raio": 0.65, "voa": False, "cauda": 1.15,
        "cabeca": [0.0, 0.03, 0.38], "abdomen": [0.0, 0.05, -0.32],
        "mandibulas": [[0.07, -0.07, 0.62], [-0.07, -0.07, 0.62]],
        "pernas": [
            {"par": 0, "quadril": [0.26, -0.03, 0.2], "l1": 0.85, "l2": 1.25, "pe": [1.0, -0.78, 0.95], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.28, -0.03, 0.0], "l1": 0.85, "l2": 1.3, "pe": [1.15, -0.78, 0.05], "polo": [0.3, 1.0, 0.0]},
            {"par": 2, "quadril": [0.26, -0.03, -0.2], "l1": 0.9, "l2": 1.3, "pe": [1.0, -0.78, -0.85], "polo": [0.3, 1.0, -0.15]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O estágio 3 (doc §74 a §76)
# Os corpos escolhidos nos rascunhos 2D: o G1 (o escavador toupeira), o B1 (a vespa-bomba) e o M1 (a rainha-sacola).
# As peças seguem o mesmo esquema das outras espécies, e o C++ monta os três desde o passo 5.4 (§76): a exportação
# leva as dez espécies, e a folha `estagio3` mostra os três com o corredor e o robô.
def pa(comp, larg, cor):
    """A pá do escavador: o antebraço grosso que abre numa concha larga e chata, de bordas serrilhadas e com quatro
    garras de osso na ponta. Ao longo de +Z; a concha cava com o lado de baixo (-Y)."""
    m = Malha()
    nn = 14
    pts = curva([V(0, 0, 0), V(0, 0.03, comp * 0.35), V(0, 0.01, comp * 0.7), V(0, -0.07, comp)], nn)
    rs = interp([(0.0, 0.075, 0.085), (0.3, 0.09, 0.08), (0.52, larg * 0.62, 0.065), (0.82, larg, 0.05), (1.0, larg * 0.88, 0.032)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=14, expo=2.8, crista=0.3, barriga=CASCA_ESCURA, ini="plano", fim="plano",
         cores=[mistura(JUNTA, mistura(cor, OCRE_CLARO, 0.4 * k / nn), min(1.0, 4 * k / nn)) for k in range(nn)])
    for k in range(7, nn - 1, 2):
        for lado in (-1, 1):
            espinho(m, pts[k] + V(rs[k][0] * 0.95 * lado, 0, 0), V(lado, 0.1, 0.7), 0.09, 0.022, CASCA_ESCURA, n=4)
    for q in range(4):
        x = larg * (-0.72 + 0.48 * q)
        espinho(m, pts[-1] + V(x, -0.01, -0.01), V(x * 0.8, -0.3, 1.0), 0.24, 0.04, OSSO)
    for k in (3, 8):
        espinho(m, pts[k] + V(0, rs[k][1] * 1.1, 0), V(0, 1.0, -0.45), 0.13, 0.03, OCRE_CLARO)
    return m


def escavador():
    """G1 · A toupeira: baixa e larga, um escudo em cúpula por cima do tórax e da cabeça, as patas da frente em pás.
    Cava de cabeça, jogando a terra para trás com as pás (o `ataque` leva as pás para dentro do chão)."""
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.2)
    m = Malha()
    pts = [V(0, -0.02, -0.4), V(0, 0.04, -0.2), V(0, 0.07, 0.05), V(0, 0.05, 0.28), V(0, 0.0, 0.42)]
    loft(m, pts, [(0.26, 0.17), (0.38, 0.24), (0.42, 0.27), (0.38, 0.24), (0.26, 0.17)], cor, n=16, barriga=BARRIGA, crista=0.15,
         expo=2.6, plano=0.7, ini="plano", fim="plano")
    # o escudo: uma cúpula de placas que passa por cima da cabeça, com espinhos no alto e no rebordo da frente
    nn = 8
    escudo = [V(0, 0.12 + 0.1 * math.sin(math.pi * k / (nn - 1)), -0.22 + 0.92 * k / (nn - 1)) for k in range(nn)]
    rs = [0.3, 0.42, 0.5, 0.55, 0.55, 0.51, 0.43, 0.3]
    loft(m, escudo, [(r, r * 0.55) for r in rs], OCRE_CLARO, n=18, crista=0.25, expo=2.2, plano=0.1, ini="plano", fim="plano",
         cores=[mistura(OCRE_CLARO, CASCA_ESCURA, 0.55 if k in (0, nn - 1) else 0.08 * (k % 2)) for k in range(nn)])
    for k in range(1, nn - 1):
        z = escudo[k].z
        y = escudo[k].y + rs[k] * 0.55 * 1.15
        espinho(m, V(0, y, z), V(0, 1.0, -0.55), 0.16 + 0.05 * (k % 2), 0.035, CASCA_ESCURA)
        for lado in (-1, 1):
            espinho(m, V(rs[k] * 0.55 * lado, y - 0.1, z), V(0.6 * lado, 0.8, -0.5), 0.12, 0.028, CASCA_ESCURA, n=4)
            espinho(m, V(rs[k] * 0.98 * lado, escudo[k].y - 0.03, z), V(lado, -0.15, -0.3), 0.1, 0.026, OCRE_CLARO, n=4)
    for k in range(7):
        a = math.pi * (0.08 + 0.84 * k / 6)
        espinho(m, V(0.27 * math.cos(a), 0.13 + 0.12 * math.sin(a), 0.68), V(0.5 * math.cos(a), 0.35 * math.sin(a), 1.0), 0.15, 0.03,
                PONTA, n=4)
    juntas(m, [(0.38, -0.05, 0.08), (0.38, -0.05, -0.22), (0.3, -0.03, 0.3)], 0.09)
    fresta(m, -0.05, -0.08, 0.38, 0.2)
    fresta(m, -0.05, 0.16, 0.36, 0.19)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.95, 0.4, cor, OCRE_CLARO, n_anel=5, sobe=0.12, ponta=0.22, achata=0.62, dorso=0.5, laterais=0.5)
    P["abdomen"] = m
    # a cabeça: uma cunha baixa debaixo do escudo, com o focinho de osso de abrir a terra
    m = Malha()
    nn = 9
    pts = curva([V(0, 0, 0), V(0, -0.02, 0.15), V(0, -0.08, 0.3), V(0, -0.14, 0.4)], nn)
    rs = interp([(0, 0.2, 0.13), (0.4, 0.2, 0.12), (0.8, 0.12, 0.07), (1.0, 0.05, 0.03)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.2, expo=2.8, ini="plano", fim="ponto")
    for lado in (-1, 1):
        olhos(m, [V(0.13 * lado, 0.03, 0.14), V(0.16 * lado, 0.0, 0.08), V(0.1 * lado, 0.01, 0.2)], 0.022)
    espinho(m, V(0, -0.1, 0.36), V(0, -0.3, 1.0), 0.24, 0.07, OSSO)
    P["cabeca"] = m
    mandibulas(P, 0.22, 0.04, OCRE_CLARO, abre=0.06, serras=2)
    canela = mistura(cor, CASCA_ESCURA, 0.3)
    P["coxa_0"] = coxa(0.8, 0.075, 0.062, cor, dentes=3, joelho=0.22)
    P["canela_0"] = lamina(1.15, 0.1, 0.034, canela, dentes=5)
    P["coxa_1"] = coxa(0.85, 0.078, 0.064, cor, dentes=3, joelho=0.24)
    P["canela_1"] = lamina(1.2, 0.1, 0.034, canela, dentes=5)
    P["braco"] = coxa(0.5, 0.1, 0.09, cor, dentes=2, grosso=1.3)
    P["foice"] = pa(0.85, 0.24, mistura(OCRE, CASCA_ESCURA, 0.35))
    esq = {
        "escala": 1.0, "altura": 0.6, "raio": 0.75, "voa": False,
        "cabeca": [0.0, -0.02, 0.44], "abdomen": [0.0, 0.0, -0.4],
        "mandibulas": [[0.07, -0.12, 0.72], [-0.07, -0.12, 0.72]],
        "pernas": [
            {"par": 0, "quadril": [0.38, -0.05, 0.08], "l1": 0.8, "l2": 1.15, "pe": [1.05, -0.6, 0.5], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.38, -0.05, -0.22], "l1": 0.85, "l2": 1.2, "pe": [1.05, -0.6, -0.9], "polo": [0.3, 1.0, -0.15]},
        ],
        "bracos": {"ombro": [0.3, -0.03, 0.3], "l1": 0.5, "l2": 0.85, "guarda": [0.45, -0.48, 1.0], "golpe": [0.28, -0.8, 1.1],
                   "erguida": [0.5, 0.35, 1.05], "polo": [0.6, 1.0, -0.4]},
    }
    return P, esq


def bombardeiro():
    """B1 · A vespa-bomba: cintura fina e um abdome grande, o saco de fogo, de anéis de casca com a brasa acesa
    entre eles. No mergulho o saco dobra para a frente, por baixo do corpo (a `cauda` negativa)."""
    P = {}
    cor = mistura(CASCA_ESCURA, OCRE, 0.55)
    m = Malha()
    elipsoide(m, V(0, 0, 0), 0.2, 0.19, 0.27, cor, n=12, aneis=6, barriga=BARRIGA)
    placas_dorso(m, -0.24, 0.24, 0.19, 0.1, 0.11, OCRE_CLARO, n=2, espinhos=False, serra_n=4)
    for lado in (-1, 1):
        espinho(m, V(0.08 * lado, 0.2, 0.08), V(0.35 * lado, 1.0, -0.3), 0.22, 0.03, CASCA_ESCURA)
    juntas(m, [(0.15, -0.1, 0.1), (0.16, -0.1, 0.0), (0.15, -0.1, -0.1)], 0.045)
    P["torax"] = m
    m = Malha()
    loft(m, [V(0, 0, 0), V(0, -0.01, -0.12), V(0, -0.02, -0.22)], [(0.07, 0.07), (0.045, 0.045), (0.08, 0.08)], CASCA_ESCURA, n=10,
         ini="plano", fim="plano")
    eixo = V(0, -0.22, -1.0).normalized()
    centro = V(0, -0.02, -0.22) + eixo * 0.6
    elipsoide(m, centro, 0.4, 0.38, 0.6, (1, 1, 1), n=16, aneis=8, mat=BRASA, eixo=eixo)
    cima = (V(0, 1, 0) - eixo * eixo.y).normalized()
    n_anel = 6
    for k in range(n_anel):
        f0 = -0.9 + 1.8 * k / n_anel + 0.02
        f1 = f0 + 1.8 / n_anel - 0.07
        fs = [f0 + (f1 - f0) * q / 3 for q in range(4)]
        ps = [centro + eixo * 0.6 * f for f in fs]
        rs = [(0.415 * math.sqrt(max(0.0, 1 - f * f)) + 0.012, 0.395 * math.sqrt(max(0.0, 1 - f * f)) + 0.012) for f in fs]
        c0 = OCRE_CLARO if k % 2 == 0 else mistura(OCRE, OCRE_CLARO, 0.4)
        loft(m, ps, rs, c0, n=16, barriga=BARRIGA, crista=0.12, ini=None, fim=None, alto=cima,
             cores=[mistura(c0, CASCA_ESCURA, 0.5 if q == 3 else 0.0) for q in range(4)])
        meio = centro + eixo * 0.6 * (f0 + f1) / 2
        r = 0.4 * math.sqrt(max(0.0, 1 - ((f0 + f1) / 2) ** 2))
        if 0 < k < n_anel - 1:
            espinho(m, meio + cima * r * 1.02, cima - eixo * 0.5, 0.12, 0.025, CASCA_ESCURA, n=4)
    fim = centro + eixo * 0.6
    elipsoide(m, fim - eixo * 0.02, 0.13, 0.12, 0.06, OCRE, n=12, aneis=4, eixo=eixo)
    espinho(m, fim + eixo * 0.02, eixo - cima * 0.15, 0.3, 0.045, PONTA)
    P["abdomen"] = m
    m = Malha()
    elipsoide(m, V(0, 0, 0.1), 0.14, 0.13, 0.13, cor, n=12, aneis=6)
    for lado in (-1, 1):
        elipsoide(m, V(0.1 * lado, 0.03, 0.13), 0.07, 0.085, 0.09, (1, 1, 1), n=10, aneis=5, mat=BRASA)
        espinho(m, V(0.04 * lado, 0.12, 0.15), V(0.3 * lado, 1.0, 0.8), 0.32, 0.012, CASCA_ESCURA)
        espinho(m, V(0.07 * lado, 0.1, 0.03), V(0.3 * lado, 0.5, -1.0), 0.14, 0.022, OCRE_CLARO)
    P["cabeca"] = m
    mandibulas(P, 0.2, 0.03, OCRE_CLARO, abre=0.04, serras=2)
    for par in range(3):
        P["coxa_%d" % par] = coxa(0.4, 0.035, 0.03, cor, dentes=1)
        P["canela_%d" % par] = lamina(0.55 + 0.03 * par, 0.04, 0.016, cor, dentes=3, ganchos=0)
    P["asa"] = asa(1.7, 0.34)
    esq = {
        "escala": 1.25, "altura": 0.0, "raio": 0.6, "voa": True, "cauda": -1.7,
        "cabeca": [0.0, 0.02, 0.25], "abdomen": [0.0, -0.02, -0.24],
        "mandibulas": [[0.04, -0.07, 0.25], [-0.04, -0.07, 0.25]],
        "pernas": [
            {"par": 0, "quadril": [0.13, -0.12, 0.1], "l1": 0.4, "l2": 0.55, "pe": [0.28, -0.6, 0.35], "polo": [0.5, 1.0, 0.6]},
            {"par": 1, "quadril": [0.14, -0.12, 0.0], "l1": 0.4, "l2": 0.58, "pe": [0.32, -0.62, 0.0], "polo": [0.5, 1.0, 0.0]},
            {"par": 2, "quadril": [0.13, -0.12, -0.1], "l1": 0.4, "l2": 0.61, "pe": [0.3, -0.64, -0.38], "polo": [0.5, 1.0, -0.4]},
        ],
        "asas": [
            {"base": [0.1, 0.16, 0.1], "dir": [1.0, 0.15, 0.3], "comp": 1.7, "fase": 0.0},
            {"base": [0.1, 0.14, -0.06], "dir": [1.0, 0.05, -0.35], "comp": 1.7, "fase": 0.25},
        ],
    }
    return P, esq


def matriz():
    """M1 · A rainha-sacola: o saco de ovos translúcido nas costas (material asa), aceso pelos ovos de dentro e
    cintado de casca; as crias caem pelas fendas de baixo. Pernas compridas de lâmina, a cabeça baixa de presas."""
    import random
    rnd = random.Random(7)
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.3)
    m = Malha()
    pts = [V(0, -0.02, -0.42), V(0, 0.04, -0.25), V(0, 0.07, 0.0), V(0, 0.05, 0.25), V(0, 0.0, 0.4)]
    loft(m, pts, [(0.22, 0.16), (0.32, 0.22), (0.35, 0.24), (0.31, 0.21), (0.22, 0.15)], cor, n=14, barriga=BARRIGA, crista=0.25,
         expo=2.6, plano=0.72, ini="plano", fim="plano")
    placas_dorso(m, -0.42, 0.4, 0.34, 0.17, 0.07, OCRE_CLARO, n=3, serra_n=5, borda=0.16)
    juntas(m, [(0.3, -0.03, 0.22), (0.32, -0.03, 0.0), (0.3, -0.03, -0.22)], 0.08)
    fresta(m, -0.03, 0.05, 0.32, 0.21)
    P["torax"] = m
    # o saco
    m = Malha()
    eixo = V(0, 0.32, -1.0).normalized()
    centro = V(0, 0.04, 0) + eixo * 1.02
    cima = (V(0, 1, 0) - eixo * eixo.y).normalized()
    lado_s = cima.cross(eixo).normalized()
    loft(m, [V(0, 0, 0), V(0, 0.02, -0.16), centro - eixo * 0.82], [(0.16, 0.13), (0.2, 0.16), (0.32, 0.28)], cor, n=12,
         ini="plano", fim="plano")
    elipsoide(m, centro, 0.64, 0.58, 0.92, (1, 1, 1), n=18, aneis=9, mat=ASA, eixo=eixo, alto=cima)
    feitos = []
    while len(feitos) < 32:
        u = V(rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))
        if u.length > 0.86 or any((u - q).length < 0.3 for q in feitos):
            continue
        feitos.append(u)
        p = centro + lado_s * u.x * 0.52 + cima * u.y * 0.46 + eixo * u.z * 0.76
        d = V(rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)).normalized()
        elipsoide(m, p, 0.065, 0.065, 0.095, (1, 1, 1), n=8, aneis=4, mat=BRASA, eixo=d)
    # as veias escuras por fora da membrana, de ponta a ponta
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        d = cima * math.cos(a) + lado_s * math.sin(a)
        vs = []
        for q in range(9):
            f = -0.9 + 1.8 * q / 8
            r = math.cos(math.asin(f))
            rr = math.hypot(0.58 * math.cos(a), 0.64 * math.sin(a)) * r + 0.008
            vs.append(centro + eixo * 0.92 * f + d * rr + lado_s * 0.04 * math.sin(3 * f + k))
        loft(m, vs, [(0.016, 0.012)] * 9, mistura(CASCA_ESCURA, FERRUGEM, 0.4), n=5, ini="ponto", fim="ponto", alto=d)
    for k in range(4):
        f = -0.62 + 1.24 * k / 3
        r = math.cos(math.asin(f))
        c = centro + eixo * 0.92 * f
        rx, ry = 0.64 * r + 0.025, 0.58 * r + 0.025
        loft(m, [c - eixo * 0.05, c, c + eixo * 0.05], [(rx, ry), (rx + 0.03, ry + 0.03), (rx, ry)], mistura(CASCA_ESCURA, OCRE, 0.35),
             n=18, ini=None, fim=None, alto=cima, barriga=JUNTA)
        for q in (-1, 0, 1):
            d = (cima + lado_s * 0.6 * q).normalized()
            espinho(m, c + d * (ry + 0.02), d - eixo * 0.4, 0.16 + 0.08 * (q == 0), 0.035, OCRE_CLARO, n=4)
    for f in (-0.35, 0.05, 0.45):
        r = math.cos(math.asin(f))
        elipsoide(m, centro + eixo * 0.92 * f - cima * 0.58 * r * 0.98, 0.2 * r, 0.03, 0.06, (1, 1, 1), n=10, aneis=3, mat=BRASA,
                  eixo=eixo, alto=cima)
    fim = centro + eixo * 0.92
    elipsoide(m, fim - eixo * 0.03, 0.2, 0.18, 0.08, mistura(CASCA_ESCURA, OCRE, 0.35), n=12, aneis=4, eixo=eixo, alto=cima)
    espinho(m, fim, eixo, 0.3, 0.05, PONTA)
    P["abdomen"] = m
    # a cabeça: baixa e larga, com a crista de espinhos, três olhos de cada lado e as presas de osso
    m = Malha()
    nn = 10
    pts = curva([V(0, 0, 0), V(0, -0.02, 0.16), V(0, -0.08, 0.3), V(0, -0.16, 0.4)], nn)
    rs = interp([(0, 0.2, 0.16), (0.35, 0.22, 0.16), (0.75, 0.14, 0.1), (1, 0.06, 0.04)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], mistura(OCRE_CLARO, OCRE, 0.4), n=14, barriga=CASCA_ESCURA, crista=0.4, expo=2.7,
         ini="plano", fim="ponto")
    for x in (-0.1, 0.0, 0.1):
        espinho(m, V(x, 0.14, 0.12), V(x * 2, 1.0, -0.6), 0.26 if x == 0 else 0.2, 0.04, CASCA_ESCURA)
    for lado in (-1, 1):
        olhos(m, [V(0.15 * lado, 0.05, 0.18), V(0.18 * lado, 0.02, 0.11), V(0.12 * lado, 0.02, 0.25)], 0.028)
        espinho(m, V(0.1 * lado, -0.12, 0.3), V(0.15 * lado, -1.0, 0.45), 0.36, 0.035, OSSO)
    P["cabeca"] = m
    mandibulas(P, 0.4, 0.05, OSSO, abre=0.09, serras=3)
    canela = mistura(cor, CASCA_ESCURA, 0.35)
    for par, l1, l2 in ((0, 1.3, 1.9), (1, 1.3, 1.95), (2, 1.35, 2.0)):
        P["coxa_%d" % par] = coxa(l1, 0.085, 0.07, cor, dentes=4, joelho=0.32)
        P["canela_%d" % par] = lamina(l2, 0.12, 0.036, canela, dentes=6)
    esq = {
        "escala": 1.9, "altura": 1.0, "raio": 0.85, "voa": False,
        "cabeca": [0.0, 0.04, 0.4], "abdomen": [0.0, 0.03, -0.4],
        "mandibulas": [[0.08, -0.12, 0.7], [-0.08, -0.12, 0.7]],
        "pernas": [
            {"par": 0, "quadril": [0.3, -0.03, 0.22], "l1": 1.3, "l2": 1.9, "pe": [1.25, -1.0, 1.05], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.32, -0.03, 0.0], "l1": 1.3, "l2": 1.95, "pe": [1.45, -1.0, 0.0], "polo": [0.3, 1.0, 0.0]},
            {"par": 2, "quadril": [0.3, -0.03, -0.22], "l1": 1.35, "l2": 2.0, "pe": [1.25, -1.0, -1.1], "polo": [0.3, 1.0, -0.15]},
        ],
    }
    return P, esq


# A ordem é a das espécies no C++ (0 a 6; as do estágio 3, de 7 a 9, vêm depois, na ordem de `ESTAGIO3`).
ESPECIES = {"corredor": corredor, "saltador": saltador, "zumbidor": zumbidor, "couracado": couracado, "cuspidor": cuspidor,
            "rastejador": rastejador, "ferrao": ferrao}
ESTAGIO3 = {"escavador": escavador, "bombardeiro": bombardeiro, "matriz": matriz}


# ---------------------------------------------------------------- pose (a mesma conta do C++)
def ik(quad, pe, l1, l2, polo):
    d = pe - quad
    dist = max(1e-4, d.length)
    dc = min(max(dist, abs(l1 - l2) + 1e-3), l1 + l2 - 1e-3)
    dirv = d / dist
    perp = polo - dirv * polo.dot(dirv)
    perp.normalize()
    ca = (l1 * l1 + dc * dc - l2 * l2) / (2 * l1 * dc)
    a = math.acos(max(-1.0, min(1.0, ca)))
    return quad + dirv * math.cos(a) * l1 + perp * math.sin(a) * l1, perp


def base_seg(a, b, polo):
    z = (b - a).normalized()
    y = polo - z * polo.dot(z)
    y.normalize()
    x = y.cross(z)
    m = Matrix.Identity(4)
    for k in range(3):
        m[k][0], m[k][1], m[k][2] = x[k], y[k], z[k]
        m[k][3] = a[k]
    return m


def rot_y(a):
    return Matrix.Rotation(a, 4, "Y")


def rot_x(a):
    return Matrix.Rotation(a, 4, "X")


def pose(esq, corpo, pes=None, ataque=0.0, boca=0.3, olhar=0.0, levanta=0.0, erguer=0.0, bate=0.0, morto=False):
    """As peças no mundo (Godot): lista de (nome da malha, matriz). `corpo` é a matriz do tórax (sem a escala da
    espécie); `pes`, os pés no mundo (por padrão, o descanso no chão); `ataque` de 0 (guarda) a 1 (a foice no
    chão); `erguer` levanta as foices; `bate` é o ângulo das asas; `morto` encolhe as patas sobre a barriga."""
    s = esq["escala"]
    S = Matrix.Scale(s, 4)
    cs = corpo @ S
    rot = corpo.to_3x3()
    out = [("torax", cs)]
    cab = cs @ Matrix.Translation(V(esq["cabeca"])) @ rot_y(olhar) @ rot_x(-0.15 - 0.3 * levanta)
    out.append(("cabeca", cab))
    for k, nome in enumerate(("mandibula_e", "mandibula_d")):
        lado = 1 if k == 0 else -1
        out.append((nome, cab @ Matrix.Translation(V(esq["mandibulas"][k]) - V(esq["cabeca"])) @ rot_y(lado * boca * 0.6)))
    # a cauda do ferrão gira inteira para a frente no golpe (o C++ faz a mesma conta); morto, fica deitada atrás
    cauda = esq.get("cauda", 0.0)
    ab = 0.08 + 0.25 * levanta + cauda * ataque
    if morto and cauda:
        ab = -1.75 if cauda > 0 else 0.35
    out.append(("abdomen", cs @ Matrix.Translation(V(esq["abdomen"])) @ rot_x(ab)))
    k = 0
    for perna in esq["pernas"]:
        for lado in (1, -1):
            q = V(perna["quadril"])
            q.x *= lado
            pl = V(perna["pe"])
            pl.x *= lado
            polo = V(perna["polo"])
            polo.x *= lado
            hw = cs @ q
            if morto:
                fw = cs @ V(q.x * 1.6, q.y - 0.55, q.z * 1.25 + 0.1)
                polo = V(lado * 0.8, -1.0, 0.0)
            elif pes:
                fw = pes[k]
            else:
                fw = cs @ pl
                fw.y = corpo[1][3] - esq["altura"] * s
            joelho, perp = ik(hw, fw, perna["l1"] * s, perna["l2"] * s, rot @ polo)
            out.append(("coxa_%d" % perna["par"], base_seg(hw, joelho, perp) @ S))
            out.append(("canela_%d" % perna["par"], base_seg(joelho, joelho + (fw - joelho).normalized() * perna["l2"] * s, perp) @ S))
            k += 1
    b = esq.get("bracos")
    if b:
        for lado in (1, -1):
            o = V(b["ombro"])
            o.x *= lado
            alvo = V(b["guarda"]).lerp(V(b["golpe"]), ataque).lerp(V(b["erguida"]), erguer)
            if morto:
                alvo = V(0.25, -0.5, 0.5)
            alvo.x *= lado
            polo = V(b["polo"])
            polo.x *= lado
            ow = cs @ o
            aw = cs @ alvo
            cot, perp = ik(ow, aw, b["l1"] * s, b["l2"] * s, rot @ polo)
            out.append(("braco", base_seg(ow, cot, perp) @ S))
            out.append(("foice", base_seg(cot, cot + (aw - cot).normalized() * b["l2"] * s, perp) @ S))
    for w in esq.get("asas", []):
        for lado in (1, -1):
            base = V(w["base"])
            base.x *= lado
            d = V(w["dir"]).normalized()
            d.x *= lado
            a = lado * (bate + 0.6 * w["fase"] * math.sin(bate * 3.0))
            if morto:
                a = -lado * 0.5
            d = Matrix.Rotation(a, 3, "Z") @ d
            bw = cs @ base
            out.append(("asa", base_seg(bw, bw + rot @ d * w["comp"] * s, rot @ V(0, 1, 0)) @ S))
    return out


def corpo_em(x, z, rumo, altura, inclina=0.0, rola=0.0):
    return Matrix.Translation(V(x, altura, z)) @ rot_y(rumo) @ rot_x(-inclina) @ Matrix.Rotation(rola, 4, "Z")


def carcaca(P, esq):
    """A malha do bicho morto: de costas, as patas encolhidas, num corpo só, com o chão em y = 0."""
    s = esq["escala"]
    alt = 0.22 * s if not esq.get("voa") else 0.18
    pecas = pose(esq, corpo_em(0, alt, 0.0, alt, rola=math.pi * 0.92), boca=0.8, morto=True, levanta=-0.5)
    m = Malha()
    for nome, mg in pecas:
        m.juntar(P[nome], mg)
    return m


# ---------------------------------------------------------------- Blender
_mats = {}


def material(nome):
    if nome in _mats:
        return _mats[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    if nome == "quitina":
        at = nt.nodes.new("ShaderNodeAttribute")
        at.attribute_name = "Col"
        nt.links.new(at.outputs["Color"], p.inputs["Base Color"])
        p.inputs["Roughness"].default_value = 0.42
        p.inputs["Coat Weight"].default_value = 0.35
        p.inputs["Coat Roughness"].default_value = 0.25
    elif nome == "brasa":
        p.inputs["Base Color"].default_value = (1.0, 0.35, 0.05, 1)
        p.inputs["Emission Color"].default_value = (1.0, 0.38, 0.06, 1)
        p.inputs["Emission Strength"].default_value = 6.0
    elif nome == "asa":
        p.inputs["Base Color"].default_value = (0.5, 0.33, 0.12, 1)
        p.inputs["Alpha"].default_value = 0.45
        p.inputs["Roughness"].default_value = 0.2
    elif nome == "acido":
        p.inputs["Base Color"].default_value = (0.3, 0.9, 0.15, 1)
        p.inputs["Emission Color"].default_value = (0.35, 1.0, 0.15, 1)
        p.inputs["Emission Strength"].default_value = 4.0
    _mats[nome] = m
    return m


def para_blender(malha, nome):
    me = bpy.data.meshes.new(nome)
    bm = bmesh.new()
    vs = [bm.verts.new(G2B.to_3x3() @ p) for p in malha.v]
    bm.verts.ensure_lookup_table()
    usados = []
    for idx, mat in malha.f:
        try:
            f = bm.faces.new([vs[i] for i in idx])
        except ValueError:
            continue
        f.material_index = mat
        f.smooth = True
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # arestas vivas acima de 55°: separa as normais (o "auto smooth" de antes)
    vivas = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > R(55)]
    bmesh.ops.split_edges(bm, edges=vivas)
    bm.to_mesh(me)
    bm.free()
    # cor nos cantos, pela posição do vértice mais perto (o split duplicou vértices)
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    from mathutils.kdtree import KDTree
    kd = KDTree(len(malha.v))
    for k, p in enumerate(malha.v):
        kd.insert(G2B.to_3x3() @ p, k)
    kd.balance()
    for poly in me.polygons:
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            _, k, _ = kd.find(me.vertices[vi].co)
            c = malha.c[k]
            attr.data[li].color = (c[0] ** 2.2, c[1] ** 2.2, c[2] ** 2.2, 1.0)
    me.color_attributes.active_color = attr
    for nm in MATS:
        me.materials.append(material(nm))
    ob = bpy.data.objects.new(nome, me)
    col.objects.link(ob)
    return ob


def montar(pecas, malhas_bl, xf_mundo=None):
    """Cópias ligadas das peças na pose (Godot) para a folha."""
    obs = []
    for nome, mg in pecas:
        if xf_mundo is not None:
            mg = xf_mundo @ mg
        ob = bpy.data.objects.new(nome + "_v", malhas_bl[nome].data)
        ob.matrix_world = G2B @ mg @ G2B_INV
        col.objects.link(ob)
        obs.append(ob)
    return obs


def construir(especies=ESPECIES):
    tudo = {}
    for nome, fn in especies.items():
        P, esq = fn()
        P["carcaca"] = carcaca(P, esq)
        obs = {k: para_blender(m, "%s_%s" % (nome, k)) for k, m in P.items()}
        for ob in obs.values():
            ob.location = (0, 0, -900)
        tudo[nome] = (P, esq, obs)
    return tudo


# ---------------------------------------------------------------- a folha
def paineis_estagio3(PAINEIS, bicho, carcaca_em, por_robo, mirar, render, limpar, vistos):
    """Os painéis da folha do estágio 3 (doc §75): cada bicho com o robô e o corredor para a escala, na ação dele, e
    o perfil da família com os três novos."""
    terra = (0.3, 0.2, 0.13)
    m = Malha()
    elipsoide(m, V(0, 0, 0), 0.8, 0.42, 0.8, terra, n=16, aneis=6)
    import random
    rnd = random.Random(3)
    for k in range(14):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.7, 1.5)
        elipsoide(m, V(math.cos(a) * r, 0.02, math.sin(a) * r * 0.8), rnd.uniform(0.06, 0.14), rnd.uniform(0.05, 0.1),
                  rnd.uniform(0.06, 0.14), tom(terra, rnd.uniform(0.8, 1.2)), n=6, aneis=3)
    monte = {"monte": para_blender(m, "monte")}
    monte["monte"].location = (0, 0, -900)
    monte["monte"].data.materials.clear()
    monte["monte"].data.materials.append(bpy.data.materials["chao"])

    limpar()
    bicho("escavador", 0, 0, R(-25), andando=True, boca=0.5)
    bicho("corredor", -3.4, -2.6, R(-15))
    por_robo(2.3, 1.6, R(200))
    mirar((-5.6, 2.5, 6.6), (-0.3, 0.8, -0.6), lente=34)
    PAINEIS.append(("G1 · O escavador (a toupeira), com o corredor e o robô (1,2 m)", render("escavador_anda")))
    limpar()
    bicho("escavador", 0, 0, R(90), alto=0.4, inclina=R(-16), ataque=1.0, boca=0.9, levanta=-0.3)
    vistos.extend(montar([("monte", Matrix.Translation(V(1.45, -0.16, 0.0)))], monte))
    vistos.extend(montar([("monte", Matrix.Translation(V(-2.3, -0.22, 0.4)) @ Matrix.Scale(0.65, 4))], monte))
    por_robo(-1.2, 2.6, R(120))
    mirar((4.4, 1.7, 4.6), (0.3, 0.45, -0.1), lente=34)
    PAINEIS.append(("Cavando: as pás entram no chão e a terra sai para trás", render("escavador_cava")))
    limpar()
    bicho("bombardeiro", 0, 0, R(72), alto=2.2, bate=0.45, boca=0.4)
    por_robo(1.8, 2.2, R(200))
    bicho("corredor", -3.0, -3.0, R(-20))
    mirar((-4.8, 2.4, 6.8), (-0.2, 1.6, -0.4), lente=32)
    PAINEIS.append(("B1 · A vespa-bomba voando, com o corredor e o robô", render("bombardeiro_voa")))
    limpar()
    bicho("bombardeiro", 0, 0, R(90), alto=2.3, inclina=R(-38), ataque=1.0, bate=0.12, boca=0.9)
    por_robo(-2.8, 1.0, R(90))
    mirar((0.4, 1.9, 7.0), (0.1, 1.6, 0.0), lente=34)
    PAINEIS.append(("O mergulho: o saco de fogo dobra para a frente, por baixo do corpo", render("bombardeiro_mergulho")))
    limpar()
    bicho("matriz", 0, 0, R(38), andando=True, boca=0.4)
    bicho("corredor", 4.2, 2.4, R(-70))
    por_robo(2.2, 4.4, R(200))
    mirar((-9.6, 4.6, 12.0), (0.2, 2.0, -0.8), lente=32)
    PAINEIS.append(("M1 · A rainha-sacola, com o corredor e o robô", render("matriz_anda")))
    limpar()
    bicho("matriz", 0, 0, R(90), boca=0.6)
    for x, z, a, anda in ((-2.0, 0.3, 200, True), (-2.9, 1.2, 150, False), (-1.4, 1.6, 120, True), (-3.6, -0.5, 230, True),
                          (-0.6, 2.4, 100, False), (-4.4, 1.9, 170, True)):
        bicho("rastejador", x, z, R(a), andando=anda, esc=0.42, boca=0.7)
    por_robo(3.6, 2.2, R(230))
    mirar((-0.6, 1.8, 10.5), (-1.0, 1.6, 0.0), lente=32)
    PAINEIS.append(("As crias caem pelas fendas de baixo do saco, enquanto ela anda", render("matriz_crias")))
    limpar()
    por_robo(-10.2, 0, R(90))
    for nome, x, alto in (("corredor", -7.0, None), ("escavador", -2.6, None), ("matriz", 3.6, None), ("bombardeiro", 10.6, 2.6)):
        bicho(nome, x, 0, R(90), alto=alto, bate=0.2)
    mirar((0.6, 2.6, 30), (0.6, 2.6, 0), orto=25.0)
    PAINEIS.append(("De perfil: robô, corredor, escavador, rainha-sacola e vespa-bomba", render("perfil_estagio3")))
    limpar()
    for k, nome in enumerate(("escavador", "bombardeiro", "matriz")):
        carcaca_em(nome, -5.0 + k * 4.5, 0, R(30 + 50 * k))
    por_robo(-8.0, 1.4, R(120))
    mirar((0.0, 9.0, 13.0), (0.0, 0.0, 0.3), lente=26)
    PAINEIS.append(("As carcaças dos três (viram biomassa)", render("carcacas_estagio3")))


def folha():
    import blf
    import imbuf
    import numpy as np
    PW, PH = 1280, 800
    TMP = os.path.join(os.path.dirname(SAIDA), "_paineis")
    os.makedirs(TMP, exist_ok=True)
    tudo = construir(dict(ESPECIES, **ESTAGIO3) if MODO == "estagio3" else ESPECIES)
    # a sonda do jogador, para a escala (o robô RECON saiu na limpeza do relatório §162)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets/armaduras/andador.glb"))
    robo = [o for o in bpy.context.selected_objects]
    raiz_robo = [o for o in robo if o.parent is None]

    def por_robo(x, z, rumo=0.0):
        for o in raiz_robo:
            o.location = G2B.to_3x3() @ V(x, 0, z)
            o.rotation_mode = "XYZ"
            o.rotation_euler = (math.pi / 2, 0, rumo) if abs(o.rotation_euler.x - math.pi / 2) < 0.01 else (0, 0, rumo)
        bpy.context.view_layer.update()

    chao = bpy.data.objects.new("chao", bpy.data.meshes.new("chao"))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=80.0)
    bm.to_mesh(chao.data)
    bm.free()
    mc = bpy.data.materials.new("chao")
    mc.use_nodes = True
    mc.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.21, 0.13, 0.09, 1)
    mc.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
    chao.data.materials.append(mc)
    col.objects.link(chao)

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

    luz("sol", "SUN", (-6, -4, 9), (0, 0, 0), 3.5, cor=(1.0, 0.9, 0.78))
    luz("preenche", "AREA", (8, -8, 4), (0, 0, 1), 1800, 10.0, (0.7, 0.8, 1.0))
    luz("recorte", "AREA", (0, 9, 6), (0, 0, 1), 3500, 8.0, (1.0, 0.75, 0.5))
    world = bpy.data.worlds.new("ceu")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.35, 0.28, 0.24, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = PW
    scene.render.resolution_y = PH
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
        scene.eevee.taa_render_samples = 32
        scene.eevee.use_raytracing = True
    except Exception as ex:
        print("eevee", ex)
    cam_d = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_d)
    col.objects.link(cam)
    scene.camera = cam

    def mirar(loc_g, alvo_g, lente=50, orto=None):
        cam.location = G2B.to_3x3() @ V(loc_g)
        cam.rotation_euler = (G2B.to_3x3() @ (V(alvo_g) - V(loc_g))).to_track_quat("-Z", "Y").to_euler()
        if orto:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = orto
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lente

    vistos = []

    def limpar():
        for o in vistos:
            bpy.data.objects.remove(o)
        vistos.clear()

    def render(nome):
        caminho = os.path.join(TMP, nome + ".png")
        scene.render.filepath = caminho
        bpy.ops.render.render(write_still=True)
        return caminho

    for o in robo:
        if any(k in o.name for k in ("chama", "brasa")):
            o.hide_render = True
    import random
    random.seed(4)

    def bicho(nome, x, z, rumo, alto=None, andando=False, esc=None, **kw):
        P, esq, obs = tudo[nome]
        if esc:
            esq = dict(esq, escala=esc)
        s = esq["escala"]
        h = esq["altura"] * s if alto is None else alto
        c = corpo_em(x, z, rumo, h, kw.pop("inclina", 0.0))
        pes = None
        if not esq.get("voa"):
            pes = []
            for perna in esq["pernas"]:
                for lado in (1, -1):
                    pl = V(perna["pe"])
                    pl.x *= lado
                    fw = c @ (pl * s)
                    fw.y = 0.0
                    pes.append(fw)
            if andando:
                for k in range(len(pes)):
                    if (k + k // 2) % 2 == 0:
                        pes[k] += (c.to_3x3() @ V(0, 0, 0.35 * s)) + V(0, 0.3 * s, 0)
        vistos.extend(montar(pose(esq, c, pes=pes, **kw), obs))

    def carcaca_em(nome, x, z, rumo):
        P, esq, obs = tudo[nome]
        vistos.extend(montar([("carcaca", Matrix.Translation(V(x, 0, z)) @ rot_y(rumo))], obs))

    PAINEIS = []
    if MODO == "estagio3":
        paineis_estagio3(PAINEIS, bicho, carcaca_em, por_robo, mirar, render, limpar, vistos)
    else:
        limpar()
        bicho("corredor", 0, 0, R(-25), andando=True, boca=0.4)
        por_robo(2.6, 1.8, R(200))
        mirar((-5.0, 2.8, 6.4), (0.4, 0.9, 0.0), lente=38)
        PAINEIS.append(("O corredor andando, com o robô (1,2 m) ao lado", render("corredor_anda")))
        limpar()
        bicho("corredor", 0, 0, R(160), inclina=R(12), erguer=1.0, levanta=0.6, boca=1.0)
        por_robo(-0.9, -3.0, R(10))
        mirar((4.2, 1.8, -5.4), (0, 1.2, 0.2), lente=38)
        PAINEIS.append(("O corredor ergue as foices antes do golpe", render("corredor_golpe")))
        limpar()
        bicho("saltador", -1.4, 0, R(35), boca=0.6)
        bicho("zumbidor", 1.7, -0.6, R(-30), alto=2.0, bate=0.45, boca=0.5)
        por_robo(0.4, 2.2, R(180))
        mirar((-1.0, 2.2, 6.4), (0.2, 0.9, -0.2), lente=38)
        PAINEIS.append(("O saltador (patas de pulo) e o zumbidor (voa)", render("saltador_zumbidor")))
        limpar()
        bicho("couracado", -1.9, 0, R(25), boca=0.5)
        bicho("cuspidor", 2.3, -0.6, R(-35), boca=0.3)
        por_robo(0.3, 3.0, R(180))
        mirar((-1.0, 2.8, 8.0), (0.3, 1.0, -0.3), lente=36)
        PAINEIS.append(("O couraçado (o aríete) e o cuspidor (a artilharia de ácido)", render("couracado_cuspidor")))
        limpar()
        bicho("rastejador", -2.4, 0.4, R(20), andando=True, boca=0.8)
        bicho("rastejador", -0.6, 1.4, R(-5), boca=0.3)
        bicho("rastejador", -1.3, -1.3, R(35), andando=True, boca=0.5)
        bicho("ferrao", 2.2, -0.6, R(-30), boca=0.4)
        por_robo(0.4, 3.2, R(180))
        mirar((-1.0, 2.6, 7.6), (0.3, 0.8, -0.2), lente=36)
        PAINEIS.append(("Os comuns novos: rastejadores (em matilha) e o ferrão", render("rastejador_ferrao")))
        limpar()
        bicho("ferrao", 0, 0, 0.0, ataque=1.0, inclina=R(-8), boca=0.8)
        por_robo(0.0, 2.1, R(180))
        mirar((5.6, 1.9, 0.9), (0.0, 1.0, 0.9), lente=34)
        PAINEIS.append(("O ferrão pica de mais longe: a cauda inteira gira para a frente", render("ferrao_golpe")))
        limpar()
        por_robo(-10.5, 0, R(90))
        for nome, x, alto in (("rastejador", -8.3, None), ("saltador", -5.6, None), ("corredor", -2.0, None), ("ferrao", 1.9, None),
                              ("cuspidor", 5.4, None), ("couracado", 9.0, None), ("zumbidor", 12.6, 2.2)):
            bicho(nome, x, 0, R(90), alto=alto, bate=0.2)
        mirar((1.0, 1.9, 30), (1.0, 1.9, 0), orto=24.0)
        PAINEIS.append(("De perfil: robô, rastejador, saltador, corredor, ferrão, cuspidor, couraçado e zumbidor", render("perfil")))
        limpar()
        for k in range(8):
            x = -9 + (k % 4) * 5.6 + random.uniform(-1.2, 1.2)
            z = -3 - (k // 4) * 6.0 + random.uniform(-1.5, 1.5)
            bicho("corredor", x, z, R(random.uniform(-25, 25)), andando=k % 2 == 0, ataque=random.uniform(0, 0.2),
                  boca=random.uniform(0, 1), olhar=random.uniform(-0.3, 0.3))
        for k in range(6):
            x = -10 + k * 3.8 + random.uniform(-0.8, 0.8)
            z = 1.5 - (k % 2) * 2.5 + random.uniform(-0.8, 0.8)
            bicho("rastejador", x, z, R(random.uniform(-35, 35)), andando=k % 2 == 1, boca=random.uniform(0, 1))
        bicho("ferrao", -4.0, -9.5, R(15))
        bicho("ferrao", 6.5, -10.0, R(-20))
        bicho("saltador", -13.5, 0.0, R(40), andando=True)
        bicho("saltador", 12.0, -0.5, R(-45), andando=True)
        bicho("couracado", 1.0, -16.0, R(5))
        bicho("cuspidor", -8.0, -17.0, R(10))
        bicho("zumbidor", 5.0, -7.0, R(-10), alto=3.4, bate=0.6)
        por_robo(0.0, 8.0, R(180))
        mirar((1.5, 2.2, 12.5), (-1.0, 0.7, -6), lente=26)
        PAINEIS.append(("Uma horda misturada, vista de perto do robô", render("bando")))
        mirar((0.0, 38.0, 9.0), (0.0, 0.0, -5.0), lente=30)
        PAINEIS.append(("A mesma, de cima: uma frente larga, não uma fila", render("bando_cima")))
        limpar()
        for k, nome in enumerate(("rastejador", "saltador", "corredor", "ferrao", "cuspidor", "couracado", "zumbidor")):
            carcaca_em(nome, -10.5 + k * 3.5, 0, R(30 + 40 * k))
        por_robo(-13.2, 1.2, R(120))
        mirar((0.0, 10.0, 14.5), (0.0, 0.0, 0.3), lente=24)
        PAINEIS.append(("As carcaças (viram biomassa)", render("carcacas")))
    # monta a folha
    G, TOPO = 16, 46
    W = 2 * PW + 3 * G
    linhas = (len(PAINEIS) + 1) // 2
    H = linhas * (PH + TOPO) + (linhas + 1) * G
    tela = np.zeros((H, W, 4), np.float32)
    tela[..., :3] = (0.09, 0.10, 0.11)
    tela[..., 3] = 1
    for k, (_, png) in enumerate(PAINEIS):
        im = bpy.data.images.load(png)
        px = np.array(im.pixels[:], np.float32).reshape(PH, PW, 4)
        cc, r = k % 2, k // 2
        x0 = G + cc * (PW + G)
        y0 = G + (linhas - 1 - r) * (PH + TOPO + G)
        tela[y0:y0 + PH, x0:x0 + PW] = px
    out = bpy.data.images.new("folha", W, H, alpha=False)
    out.pixels[:] = tela.ravel()
    out.filepath_raw = SAIDA
    out.file_format = "PNG"
    out.save()
    fb = blf.load("/System/Library/Fonts/Supplemental/Arial Bold.ttf")
    ib = imbuf.load(SAIDA)
    with blf.bind_imbuf(fb, ib):
        for k, (titulo, _) in enumerate(PAINEIS):
            cc, r = k % 2, k // 2
            blf.size(fb, 24)
            blf.color(fb, 0.95, 0.95, 0.92, 1)
            blf.position(fb, G + cc * (PW + G), G + (linhas - 1 - r) * (PH + TOPO + G) + PH + 14, 0)
            blf.draw_buffer(fb, titulo)
    imbuf.write(ib, filepath=SAIDA)
    print("ok", SAIDA, W, H)


# ---------------------------------------------------------------- exportar
CARCACA_FACES = 750


def reduzir_carcaca(ob):
    """A carcaça barata: o Decimate (colapso) até umas `CARCACA_FACES` faces, aplicado na exportação."""
    faces = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    if faces <= CARCACA_FACES:
        return
    mod = ob.modifiers.new("barata", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = CARCACA_FACES / faces
    mod.use_collapse_triangulate = True


def exportar():
    # os insetos do jogo saem do tools/aliens_alta.py desde a §257 (a couraça, só as seis que ficaram); este exportar
    # refaria os modelos velhos e as quatro espécies que saíram do C++ (relatório §267)
    if "--velhos" not in sys.argv:
        raise SystemExit("insetos.py exportar: os modelos do jogo saem de tools/aliens_alta.py -- exportar "
                         "(relatório §257, §267); para refazer os velhos mesmo assim: -- exportar --velhos")
    os.makedirs(SAIDA, exist_ok=True)
    tudo = construir(dict(ESPECIES, **ESTAGIO3))  # as dez, na ordem do C++ (doc §76)
    esqs = {}
    for nome, (P, esq, obs) in tudo.items():
        bpy.ops.object.select_all(action="DESELECT")
        for ob in obs.values():
            ob.location = (0, 0, 0)
            ob.name = ob.name.split("_", 1)[1]
            ob.select_set(True)
        reduzir_carcaca(obs["carcaca"])
        bpy.context.view_layer.objects.active = next(iter(obs.values()))
        bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB", use_selection=True,
                                  export_apply=True, export_vertex_color="ACTIVE", export_yup=True, export_image_format="NONE")
        for ob in obs.values():
            bpy.data.objects.remove(ob)
        esqs[nome] = esq
    with open(os.path.join(SAIDA, "esqueletos.json"), "w") as f:
        json.dump(esqs, f, indent=1)
    print("ok", SAIDA)


# ---------------------------------------------------------------- os de hoje e a sonda (relatório §253)
PAPEL = {
    "rastejador": "pequeno e chato, vem em matilha e gruda nas patas",
    "saltador": "patas de pulo: salta de longe em cima da presa",
    "corredor": "o comum: corre e golpeia com as foices",
    "ferrao": "a cauda em arco pica de mais longe",
    "cuspidor": "a artilharia: o saco de ácido cospe de longe",
    "couracado": "o aríete blindado: aguenta muito e empurra",
    "zumbidor": "voa a uns 3 m e mergulha",
    "escavador": "cava por baixo do chão e sai perto (estágio 3)",
    "bombardeiro": "voa e mergulha com o saco de fogo (estágio 3)",
    "matriz": "a rainha: as crias caem do saco de ovos (estágio 3)",
}
NOME_TELA = {"couracado": "couraçado", "ferrao": "ferrão"}


def tamanho_jogo():
    """O multiplicador `TAMANHO` de cada espécie no jogo (scripts/enxame/enxame_no.gd), por cima do `escala`."""
    import re
    txt = open(os.path.join(RAIZ, "scripts/enxame/enxame_no.gd")).read()
    bloco = txt[txt.index("const TAMANHO := {"):]
    bloco = bloco[:bloco.index("}")]
    return {k: float(v) for k, v in re.findall(r'"(\w+)": *([0-9.]+)', bloco)}


def escala():
    """A folha dos insetos de hoje com a sonda: o perfil com a régua, de cima, a vista da câmera do jogo e cada um
    de perto, todos no tamanho do jogo (o `escala` do esqueleto × o `TAMANHO` do enxame)."""
    import subprocess
    os.makedirs(SAIDA, exist_ok=True)
    PW, PH = 1280, 720
    TAM = tamanho_jogo()
    tudo = construir(dict(ESPECIES, **ESTAGIO3))
    # a sonda: o modelo do jogo, parado na pose do desenho; a mente no encaixe dela
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets/armaduras/recon02.glb"))
    sonda = list(bpy.context.selected_objects)
    doca = next((o for o in sonda if o.name.startswith("Doca_Mente")), None)
    if doca is not None:
        bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets/armaduras/mente.glb"))
        mente = list(bpy.context.selected_objects)
        for o in mente:
            if o.parent is None:
                o.parent = doca
                o.matrix_parent_inverse.identity()
                o.location = (0, 0, 0)
                o.rotation_mode = "XYZ"
                o.rotation_euler = (0, 0, 0)
        sonda += mente
    for o in sonda:
        if o.type == "MESH" and any(k in o.name.lower() for k in ("chama", "jato")):
            o.hide_render = True
    raiz_sonda = [o for o in sonda if o.parent is None]
    bpy.context.view_layer.update()
    base_sonda = {o.name: o.matrix_world.copy() for o in raiz_sonda}  # (o casco nasce na altura do quadril)

    def caixa(obs):
        lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
        for o in obs:
            if o.type != "MESH" or o.hide_render:
                continue
            m = o.matrix_world
            for v in o.data.vertices:
                p = m @ v.co
                lo = Vector(map(min, lo, p))
                hi = Vector(map(max, hi, p))
        return lo, hi  # (Blender: z para cima)

    def por_sonda(x, z, rumo=0.0):
        """A sonda em (x, z) do Godot, de frente para -Z girada `rumo` (rad, para a esquerda)."""
        xf = Matrix.Translation(G2B.to_3x3() @ V(x, 0, z)) @ Matrix.Rotation(rumo, 4, "Z")
        for o in raiz_sonda:
            o.matrix_world = xf @ base_sonda[o.name]
        bpy.context.view_layer.update()

    # o chão com o quadriculado de 1 m (a escala em todas as vistas)
    chao = bpy.data.objects.new("chao", bpy.data.meshes.new("chao"))
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=120.0)
    bm.to_mesh(chao.data)
    bm.free()
    mc = bpy.data.materials.new("chao")
    mc.use_nodes = True
    nt = mc.node_tree
    pb = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    xd = nt.nodes.new("ShaderNodeTexChecker")
    xd.inputs["Scale"].default_value = 1.0
    xd.inputs["Color1"].default_value = (0.20, 0.13, 0.09, 1)
    xd.inputs["Color2"].default_value = (0.25, 0.17, 0.12, 1)
    # o Checker com escala 1 faz quadrados de 0,5: as coordenadas vão pela metade
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.5, 0.5, 0.5)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    nt.links.new(mp.outputs["Vector"], xd.inputs["Vector"])
    nt.links.new(xd.outputs["Color"], pb.inputs["Base Color"])
    pb.inputs["Roughness"].default_value = 0.95
    chao.data.materials.append(mc)
    col.objects.link(chao)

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

    luz("sol", "SUN", (-6, -8, 9), (0, 0, 0), 3.2, cor=(1.0, 0.92, 0.8))
    luz("ceu", "SUN", (8, 6, 7), (0, 0, 0), 0.8, cor=(0.7, 0.8, 1.0))
    world = bpy.data.worlds.new("ceu")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.42, 0.36, 0.32, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.7
    scene.render.engine = "BLENDER_EEVEE"
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
        scene.eevee.taa_render_samples = 32
    except Exception as ex:
        print("eevee", ex)
    cam_d = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cam_d)
    col.objects.link(cam)
    scene.camera = cam

    def mirar(loc_g, alvo_g, lente=50, orto=None, fov=None):
        cam.location = G2B.to_3x3() @ V(loc_g)
        cam.rotation_euler = (G2B.to_3x3() @ (V(alvo_g) - V(loc_g))).to_track_quat("-Z", "Y").to_euler()
        cam_d.sensor_fit = "AUTO"
        if orto:
            cam_d.type = "ORTHO"
            cam_d.ortho_scale = orto
        else:
            cam_d.type = "PERSP"
            cam_d.lens = lente
            if fov:
                cam_d.sensor_fit = "VERTICAL"
                cam_d.angle_y = math.radians(fov)

    vistos = []

    def limpar():
        for o in vistos:
            bpy.data.objects.remove(o)
        vistos.clear()

    def render(nome, w=PW, h=PH):
        scene.render.resolution_x = w
        scene.render.resolution_y = h
        caminho = os.path.join(SAIDA, nome + ".png")
        scene.render.filepath = caminho
        bpy.ops.render.render(write_still=True)
        return caminho

    def bicho(nome, x, z, rumo, alto=None, andando=False, elite=False, **kw):
        P, esq, obs = tudo[nome]
        s = esq["escala"] * TAM.get(nome, 1.0) * (1.2 if elite else 1.0)
        esq = dict(esq, escala=s)
        h = esq["altura"] * s if alto is None else alto
        c = corpo_em(x, z, rumo, h, kw.pop("inclina", 0.0))
        pes = None
        if not esq.get("voa"):
            pes = []
            for perna in esq["pernas"]:
                for lado in (1, -1):
                    pl = V(perna["pe"])
                    pl.x *= lado
                    fw = c @ (pl * s)
                    fw.y = 0.0
                    pes.append(fw)
            if andando:
                for k in range(len(pes)):
                    if (k + k // 2) % 2 == 0:
                        pes[k] += (c.to_3x3() @ V(0, 0, 0.35 * s)) + V(0, 0.3 * s, 0)
        novos = montar(pose(esq, c, pes=pes, **kw), obs)
        vistos.extend(novos)
        return novos

    # 1. as medidas: cada um parado, de frente para +X, no tamanho do jogo
    VOO = 3.0  # ALTURA_VOO do enxame (enxame.cpp)
    medidas = {}
    ordem = ["rastejador", "saltador", "escavador", "corredor", "ferrao", "cuspidor", "couracado", "matriz",
             "zumbidor", "bombardeiro"]
    for nome in ordem:
        limpar()
        voa = tudo[nome][1].get("voa")
        obs = bicho(nome, 0, 0, R(90), alto=VOO if voa else None, boca=0.3)
        bpy.context.view_layer.update()
        lo, hi = caixa(obs)
        medidas[nome] = {"alto": hi.z - (lo.z if voa else 0.0), "comp": hi.x - lo.x, "larg": hi.y - lo.y,
                         "x0": lo.x, "x1": hi.x, "topo": hi.z, "voa": bool(voa)}
    limpar()
    por_sonda(0, 0, R(90))  # de frente para +X
    lo, hi = caixa(sonda)
    # o topo da torre sem a antena e o prato: o teto da cabeça (y 2,98 + TORRE_SOBE no desenho)
    altos = sorted(((caixa([o])[1].z, o.name) for o in sonda if o.type == "MESH"), reverse=True)
    print("ESCALA os mais altos da sonda:", ["%s %.2f" % (n, z) for z, n in altos[:6]])
    hi_t = Vector((0, 0, 2.98 + 0.30))
    medidas["sonda"] = {"alto": hi.z, "torre": hi_t.z, "comp": hi.x - lo.x, "larg": hi.y - lo.y, "x0": lo.x, "x1": hi.x}
    for k, m in medidas.items():
        print("ESCALA %-12s altura %.2f m, comprimento %.2f m, largura %.2f m%s" % (
            k, m["alto"], m["comp"], m["larg"], " (voa)" if m.get("voa") else ""))
    with open(os.path.join(SAIDA, "medidas.json"), "w") as f:
        json.dump(medidas, f, indent=1)

    # 2. o perfil: a sonda e os dez em fila, do menor ao maior, com a régua (a folha desenha as linhas)
    GAP = 1.1
    xs = {}
    x = 0.0
    for nome in ["sonda"] + ordem:
        m = medidas[nome]
        xs[nome] = x - m["x0"]
        x += m["comp"] + GAP
    largura = x - GAP
    cx = largura / 2.0
    for nome in ordem:
        bicho(nome, xs[nome] - cx, 0, R(90), alto=VOO if medidas[nome]["voa"] else None, bate=0.2, boca=0.3)
    por_sonda(xs["sonda"] - cx, 0, R(90))
    PERFIL_W, PERFIL_H = 2400, 440
    orto = largura + 1.6
    alto_cam = orto * PERFIL_H / PERFIL_W / 2 - 0.45  # o chão a 0,45 m da beira de baixo
    mirar((0.0, alto_cam, 60.0), (0.0, alto_cam, 0.0), orto=orto)
    render("perfil", PERFIL_W, PERFIL_H)
    ppm = PERFIL_W / orto
    perfil = {"ppm": ppm, "chao": PERFIL_H / 2 + alto_cam * ppm, "w": PERFIL_W, "h": PERFIL_H,
              "x": {k: PERFIL_W / 2 + (xs[k] - cx + (medidas[k]["x0"] + medidas[k]["x1"]) / 2) * ppm for k in xs}}
    # 3. de cima: quanto chão cada um ocupa
    mirar((0.0, 40.0, 0.001), (0.0, 0.0, 0.0), orto=orto)
    cam.rotation_euler = (0, 0, 0)
    render("de_cima", PERFIL_W, 300)
    # 4. pela câmera do jogo: atrás e acima da sonda (camera_sonda.gd: ALTO 4,34, OMBRO 0,51, LONGE 8,07, pitch
    # -0,12, campo de 70°), com um bando misturado na frente
    limpar()
    por_sonda(0, 0, 0.0)
    import random
    random.seed(7)
    for k in range(9):
        bicho("corredor", random.uniform(-7, 7), -random.uniform(7, 16), R(180 + random.uniform(-25, 25)),
              andando=k % 2 == 0, boca=random.uniform(0, 1))
    for k in range(7):
        bicho("rastejador", random.uniform(-6, 6), -random.uniform(5, 10), R(180 + random.uniform(-35, 35)),
              andando=k % 2 == 1, boca=random.uniform(0, 1))
    bicho("saltador", -5.5, -6.5, R(150), andando=True)
    bicho("ferrao", 4.8, -11.0, R(200))
    bicho("cuspidor", -3.5, -19.0, R(185))
    bicho("couracado", 2.0, -18.0, R(175))
    bicho("zumbidor", 3.5, -9.0, R(190), alto=VOO, bate=0.5)
    bicho("matriz", -1.0, -29.0, R(180))
    foco_y = 1.75
    piv = V(0.509, foco_y + 4.34, 0.0)
    d = V(0, math.sin(-0.12), -math.cos(-0.12))
    cam_p = piv - d * 8.071
    mirar(tuple(cam_p), tuple(piv + d * 10.0), fov=70.0)
    render("camera_jogo")
    # 5. cada um de perto, de três quartos, no quadriculado de 1 m (a sonda sai do quadro)
    por_sonda(-500.0, 0.0)
    perto = []
    for nome in ordem:
        limpar()
        m = medidas[nome]
        voa = m["voa"]
        # (os voadores mais de lado, para o corpo não sumir atrás das asas)
        bicho(nome, 0, 0, R(100 if voa else 35), alto=(1.2 * m["alto"] + 0.6) if voa else None, boca=0.5, bate=0.3)
        tam = max(m["comp"], m["larg"], m["alto"] * 1.4)
        dist = (0.95 if voa else 1.25) * tam + 1.4
        if voa:  # o corpo no meio do quadro e a sombra no chão embaixo
            alvo_y = 1.2 * m["alto"] + 0.6
            mirar((dist * 0.82, alvo_y + dist * 0.30, dist * 0.82), (0.0, alvo_y * 0.62, 0.0), lente=50)
        else:
            alvo_y = m["topo"] * 0.5
            mirar((dist * 0.82, alvo_y + dist * 0.42, dist * 0.82), (0.0, alvo_y * 0.8, 0.0), lente=50)
        perto.append((nome, render("perto_" + nome, 760, 520)))
    limpar()

    # a folha (o Chrome monta): o perfil com a régua, de cima, a câmera do jogo e os dez de perto
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    W = PERFIL_W + 36
    hs = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
          "<div style='padding:16px 18px 6px;font-size:24px;letter-spacing:1px'>Os insetos de hoje e a sonda "
          "<span style='font-size:15px;color:#9aa'>(os modelos do jogo no tamanho do jogo; quadriculado de 1 m; "
          "a elite é 1,2× maior e cada bicho varia ±8%)</span></div>"]
    # o perfil
    pf = perfil
    hs.append("<div style='position:relative;margin:6px 18px;width:%dpx;height:%dpx'>" % (pf["w"], pf["h"] + 54))
    hs.append("<img src='file://%s/perfil.png' style='position:absolute;left:0;top:0;width:%dpx;height:%dpx;"
              "border-radius:4px'>" % (SAIDA, pf["w"], pf["h"]))
    for mm in (1, 2, 3, 4):
        y = pf["chao"] - mm * pf["ppm"]
        if y < 4:
            continue
        hs.append("<div style='position:absolute;left:0;top:%.0fpx;width:%dpx;border-top:1px dashed rgba(255,255,255,"
                  "0.28)'></div><div style='position:absolute;left:6px;top:%.0fpx;font-size:13px;color:#ddd;"
                  "text-shadow:0 1px 2px #000'>%d m</div>" % (y, pf["w"], y - 18, mm))
    for nome, xp in pf["x"].items():
        m = medidas[nome]
        rot = "a sonda" if nome == "sonda" else NOME_TELA.get(nome, nome)
        if nome == "sonda":
            txt = "%.1f m (torre %.1f m)" % (m["alto"], m["torre"])
        elif m["voa"]:
            txt = "%.1f m de corpo, voa a ~3 m" % m["alto"]
        else:
            txt = "%.1f m" % m["alto"]
        hs.append("<div style='position:absolute;left:%.0fpx;top:%dpx;width:200px;margin-left:-100px;text-align:center;"
                  "line-height:1.25'><b style='color:%s;font-size:15px'>%s</b><br><span style='font-size:13px;"
                  "color:#b8b2a6'>%s</span></div>" % (xp, pf["h"] + 6, "#7ac8f0" if nome == "sonda" else "#f0b47a", rot, txt))
    hs.append("</div>")
    hs.append("<div style='padding:4px 18px 0;color:#9aa;font-size:14px'>De cima: o chão que cada um ocupa</div>")
    hs.append("<img src='file://%s/de_cima.png' style='margin:4px 18px;width:%dpx;height:300px;border-radius:4px;"
              "display:block'>" % (SAIDA, pf["w"]))
    # a câmera do jogo
    hs.append("<div style='display:flex;gap:14px;padding:10px 18px 0;align-items:flex-start'>")
    hs.append("<img src='file://%s/camera_jogo.png' style='width:1280px;height:720px;border-radius:4px'>" % SAIDA)
    ms = medidas["sonda"]
    linhas = ["<b style='font-size:19px;color:#f0b47a'>Pela câmera do jogo</b>",
              "Atrás e acima da sonda, como no jogo (8 m atrás, 70° de campo): um bando de corredores e rastejadores, "
              "um saltador, um ferrão, um zumbidor, o cuspidor e o couraçado mais atrás, e a matriz no fundo, a 29 m.",
              "<br><b style='color:#7ac8f0'>A sonda:</b> %.1f m até a antena, %.1f m até o teto da torre, %.1f × %.1f m "
              "de patas abertas." % (ms["alto"], ms["torre"], ms["comp"], ms["larg"]),
              "<br><b style='color:#f0b47a'>As medidas no jogo</b> (altura × comprimento):"]
    for nome in ordem:
        m = medidas[nome]
        linhas.append("<span style='color:#e8e2d6'>%s</span> <span style='color:#b8b2a6'>%.1f × %.1f m%s</span>" % (
            NOME_TELA.get(nome, nome), m["alto"], m["comp"], " (voa)" if m["voa"] else ""))
    hs.append("<div style='width:%dpx;line-height:1.5;font-size:15px'>%s</div>" % (W - 1280 - 50, "<br>".join(linhas)))
    hs.append("</div>")
    # os dez de perto
    hs.append("<div style='display:flex;flex-wrap:wrap;gap:12px;padding:14px 18px 18px'>")
    for nome, png in perto:
        m = medidas[nome]
        hs.append("<div style='width:%dpx'><img src='file://%s' style='width:%dpx;height:%dpx;display:block;"
                  "border-radius:4px'><div style='padding:5px 2px 0;font-size:14px;line-height:1.3'><b style='color:"
                  "#f0b47a;font-size:16px'>%s</b> <span style='color:#e8e2d6'>%.1f m</span> <span style='color:"
                  "#b8b2a6'>— %s</span></div></div>" % (464, png, 464, 318, NOME_TELA.get(nome, nome), m["alto"],
                                                        PAPEL[nome]))
    hs.append("</div></body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w") as f:
        f.write("".join(hs))
    H = 70 + pf["h"] + 54 + 30 + 300 + 20 + 720 + 30 + 2 * (318 + 60) + 30
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


if MODO in ("folha", "estagio3"):
    folha()
elif MODO == "escala":
    escala()
elif MODO == "biblioteca":
    pass  # (importado por outro gerador, que usa a pose: tools/insetos_alta.py)
else:
    exportar()
