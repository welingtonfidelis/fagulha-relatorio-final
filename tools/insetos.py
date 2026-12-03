# Os insetos do jogo (2026-12-03), feitos por script como o robô do Fagulha. O usuário pediu bichos menos
# "formiga e besouro" e mais perto dos aracnídeos de guerra de ficção científica: grandes, de patas longas e
# arqueadas, foices na frente e mandíbulas. O desenho é nosso: a família tem casca ocre de placas sobrepostas,
# juntas escuras e as frestas acesas em brasa (a "fagulha" do planeta), nada copiado de filme ou jogo.
#
#   Folha para discutir:  blender -b --factory-startup -P tools/insetos.py -- folha /caminho/folha.png
#   Para o jogo:          blender -b --factory-startup -P tools/insetos.py -- exportar assets/insetos
#
# Cada espécie sai num .glb com uma malha por peça, cada peça no próprio espaço (a junta na origem; o segmento
# de pata ao longo de +Z, com o "alto" em +Y; a frente do bicho em +Z, a esquerda em +X, como na Godot). O C++
# do enxame monta o bicho a cada quadro: o corpo, a cabeça que olha, as mandíbulas, o abdome que balança, as
# patas por IK de dois ossos com os pés presos no chão, as foices e as asas. Os números do esqueleto (onde fica
# cada junta, o comprimento de cada osso, onde o pé descansa) vão em `esqueletos.json`, na mesma pasta.
# A carcaça é uma malha só por espécie, o bicho morto de patas encolhidas.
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


# ---------------------------------------------------------------- peças comuns
def segmento_pata(comp, r0, r1, cor, espinhos=0, ponta=False, joelho=False, grosso=1.0, n=10, curvo=0.0):
    """Um osso de pata ao longo de +Z, de `comp` m, do raio `r0` na junta ao `r1` no fim. `curvo` entorta o
    meio para trás (para baixo do osso, -Y)."""
    m = Malha()
    tab = [(0.0, r0 * 0.85), (0.08, r0 * 1.1 * grosso), (0.35, (r0 * 0.6 + r1 * 0.4) * grosso), (0.92, r1), (1.0, r1 * 0.9)]
    if ponta:
        tab = [(0.0, r0 * 0.85), (0.1, r0 * 1.15 * grosso), (0.3, r0 * 0.9 * grosso), (0.75, r1 * 1.4), (0.97, r1 * 0.35), (1.0, 0.004)]
    nn = 14
    rs = interp(tab, nn)
    pts = [V(0, -curvo * math.sin(math.pi * k / (nn - 1)), comp * k / (nn - 1)) for k in range(nn)]
    secs = [(r[0] * 0.92, r[0]) for r in rs]
    cores = [mistura(JUNTA, cor, min(1.0, 4 * min(k, nn - 1 - k) / nn)) for k in range(nn)]
    if ponta:
        cores = [mistura(JUNTA, mistura(cor, PONTA, max(0.0, (k / (nn - 1) - 0.62) / 0.38)), min(1.0, 5 * k / nn)) for k in range(nn)]
    loft(m, pts, secs, cor, n=n, crista=0.35, barriga=CASCA_ESCURA, cores=cores, ini="plano", fim="ponto" if ponta else "plano")
    for k in range(espinhos):
        t = 0.25 + 0.55 * k / max(1, espinhos - 1)
        r = (r0 * (1 - t) + r1 * t) * grosso
        espinho(m, V(0, r * 0.8, comp * t), V(0, 1.0, -0.55), r * 1.7, r * 0.35, CASCA_ESCURA)
    if joelho:
        espinho(m, V(0, r0 * 0.7, r0 * 0.3), V(0, 1.0, -0.3), r0 * 3.6, r0 * 0.45, OCRE_CLARO)
    return m


def olhos(m, pontos, raio):
    for p in pontos:
        elipsoide(m, p, raio, raio, raio, (1, 1, 1), n=8, aneis=4, mat=BRASA)


def cauda_blindada(m, comp, r_max, cor, anel_cor, n_anel=5, sobe=0.3, ponta=0.15, achata=0.85, frestas=True, espinhos=True):
    """O abdome de placas que se encaixam uma na outra (como a cauda de uma lagosta), de 0 a -`comp` em Z."""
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
        if espinhos and 0 < k < n_anel - 1:
            p = centro[(i0 + i1) // 2]
            r = r_max * perfil[(i0 + i1) // 2][0]
            espinho(m, p + V(0, r * achata * 0.9, 0), V(0, 1, -0.6), r * 0.45, r * 0.1, CASCA_ESCURA)
    fim = centro[-1]
    t = (centro[-1] - centro[-3]).normalized()
    espinho(m, fim, t, ponta, r_max * 0.12, PONTA)
    return centro


def placas_dorso(m, z0, z1, larg, alt, y0, cor, n=3, espinhos=True):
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
            p = pts[3 + 2 * k]
            espinho(m, p, V(-1.0 * lado, -0.2, 0.3), grossura * 1.4, grossura * 0.3, PONTA)
        P[nome] = m


def foice(comp, larg, cor):
    m = Malha()
    nn = 16
    ctrl = [V(0, 0, 0), V(0, 0.05, comp * 0.3), V(0, 0.02, comp * 0.6), V(0, -0.1, comp * 0.86), V(0, -0.25, comp)]
    pts = curva(ctrl, nn)
    rs = interp([(0, 0.07, 0.075), (0.15, 0.055, larg * 0.8), (0.45, 0.035, larg), (0.8, 0.025, larg * 0.6), (1.0, 0.004, 0.004)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=10, ini="plano", fim="ponto", expo=1.6,
         cores=[mistura(JUNTA, mistura(cor, PONTA, max(0.0, k / nn - 0.4)), min(1.0, 4 * k / nn)) for k in range(nn)])
    for k in range(3, nn - 2, 2):
        espinho(m, pts[k] + V(0, -rs[k][1] * 0.8, 0), V(0, -1.0, 0.5), 0.085, 0.018, PONTA)
    espinho(m, pts[2] + V(0, rs[2][1] * 0.7, 0), V(0, 1.0, -0.4), 0.14, 0.025, CASCA_ESCURA)
    return m


def asa(comp, larg):
    m = Malha()
    nn = 10
    for camada, (dy, cor) in enumerate(((0.004, (1, 1, 1)), (-0.004, (1, 1, 1)))):
        pass
    pts = [V(0, 0, comp * k / (nn - 1)) for k in range(nn)]
    rs = interp([(0, 0.04), (0.2, larg * 0.8), (0.55, larg), (0.85, larg * 0.7), (1.0, 0.02)], nn)
    loft(m, pts, [(r[0], 0.006) for r in rs], (1, 1, 1), n=8, ini="plano", fim="ponto", mat=ASA)
    # nervuras escuras por cima
    for dx in (-0.45, 0.0, 0.4):
        loft(m, [V(larg * dx * 0.2, 0.008, 0.02), V(larg * dx * 0.7, 0.008, comp * 0.5), V(larg * dx * 0.5, 0.008, comp * 0.9)],
             [(0.012, 0.006), (0.008, 0.005), (0.004, 0.004)], CASCA_ESCURA, n=5, ini="plano", fim="ponto")
    elipsoide(m, V(0, 0, 0.03), 0.04, 0.03, 0.06, JUNTA, n=6, aneis=3)
    return m


# ---------------------------------------------------------------- O corredor (o guerreiro da massa)
def corredor():
    P = {}
    m = Malha()
    pts = [V(0, -0.02, -0.46), V(0, 0.03, -0.3), V(0, 0.05, -0.08), V(0, 0.05, 0.14), V(0, 0.03, 0.32), V(0, 0.0, 0.47)]
    loft(m, pts, [(0.15, 0.12), (0.27, 0.2), (0.31, 0.24), (0.29, 0.23), (0.23, 0.18), (0.14, 0.11)], OCRE, n=14,
         barriga=BARRIGA, crista=0.25, expo=2.6, plano=0.75, ini="plano", fim="plano")
    placas_dorso(m, -0.46, 0.46, 0.31, 0.17, 0.06, OCRE_CLARO, n=3)
    for x in (-1, 1):
        for z in (0.16, -0.26):
            elipsoide(m, V(0.26 * x, -0.03, z), 0.1, 0.1, 0.1, JUNTA, n=8, aneis=4)
    for z in (-0.12, 0.16):
        loft(m, [V(0, -0.03, z - 0.012), V(0, -0.03, z + 0.012)], [(0.28, 0.19), (0.28, 0.19)], (1, 1, 1), n=14, mat=BRASA, plano=0.7,
             ini=None, fim=None)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 1.05, 0.34, OCRE, CASCA_ESCURA, n_anel=5, sobe=0.32, ponta=0.22)
    P["abdomen"] = m
    # cabeça: um elmo comprido e anguloso, com a crista que cobre a nuca e dois chifres para trás
    m = Malha()
    nn = 12
    rs = interp([(0.0, 0.15, 0.14), (0.25, 0.2, 0.16), (0.6, 0.15, 0.12), (0.85, 0.09, 0.07), (1.0, 0.05, 0.035)], nn)
    pts = curva([V(0, 0, 0), V(0, 0.02, 0.2), V(0, -0.03, 0.42), V(0, -0.12, 0.62)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], OCRE, n=14, barriga=CASCA_ESCURA, crista=0.5, expo=2.8, ini="plano", fim="ponto",
         ponta_fim=0.04, cores=[mistura(OCRE_CLARO, OCRE, k / nn) for k in range(nn)])
    loft(m, curva([V(0, 0.1, 0.42), V(0, 0.17, 0.2), V(0, 0.16, -0.05), V(0, 0.1, -0.2)], 8),
         [(0.05, 0.03), (0.14, 0.05), (0.18, 0.06), (0.16, 0.05), (0.1, 0.03), (0.05, 0.02), (0.03, 0.015), (0.01, 0.01)],
         OCRE_CLARO, n=10, crista=0.6, expo=2.8, ini="ponto", fim="ponto", cores=[mistura(OCRE_CLARO, CASCA_ESCURA, k / 10) for k in range(8)])
    for lado in (-1, 1):
        espinho(m, V(0.1 * lado, 0.17, 0.02), V(0.3 * lado, 0.55, -1.0), 0.42, 0.05, OCRE_CLARO)
        espinho(m, V(0.15 * lado, 0.08, 0.14), V(0.9 * lado, 0.35, -1.0), 0.2, 0.035, CASCA_ESCURA)
        olhos(m, [V(0.16 * lado, 0.05, 0.25), V(0.145 * lado, 0.02, 0.33), V(0.12 * lado, -0.01, 0.4)], 0.026)
    elipsoide(m, V(0, -0.12, 0.5), 0.06, 0.04, 0.08, JUNTA, n=8, aneis=4)
    P["cabeca"] = m
    mandibulas(P, 0.5, 0.05, OCRE_CLARO, abre=0.09, serras=3)
    P["coxa_0"] = segmento_pata(1.2, 0.09, 0.075, OCRE, espinhos=2)
    P["canela_0"] = segmento_pata(1.7, 0.08, 0.035, mistura(OCRE, CASCA_ESCURA, 0.45), ponta=True, joelho=True, curvo=0.06)
    P["coxa_1"] = segmento_pata(1.25, 0.095, 0.078, OCRE, espinhos=2)
    P["canela_1"] = segmento_pata(1.8, 0.082, 0.036, mistura(OCRE, CASCA_ESCURA, 0.45), ponta=True, joelho=True, curvo=0.06)
    P["braco"] = segmento_pata(0.6, 0.08, 0.07, OCRE, espinhos=1)
    P["foice"] = foice(1.0, 0.13, mistura(OCRE, CASCA_ESCURA, 0.3))
    esq = {
        "escala": 0.8, "altura": 1.02, "raio": 0.8, "voa": False,
        "cabeca": [0.0, 0.06, 0.45], "abdomen": [0.0, 0.0, -0.44],
        "mandibulas": [[0.09, -0.08, 0.5], [-0.09, -0.08, 0.5]],
        "pernas": [
            {"par": 0, "quadril": [0.27, -0.02, 0.16], "l1": 1.2, "l2": 1.7, "pe": [1.1, -1.02, 0.95], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.26, -0.02, -0.26], "l1": 1.25, "l2": 1.8, "pe": [1.1, -1.02, -1.1], "polo": [0.3, 1.0, -0.15]},
        ],
        "bracos": {"ombro": [0.17, 0.08, 0.42], "l1": 0.6, "l2": 1.0, "guarda": [0.24, 0.05, 1.25], "golpe": [0.15, -0.95, 1.55],
                   "erguida": [0.45, 1.05, 0.75], "polo": [0.45, 1.0, -0.5]},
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
    placas_dorso(m, -0.28, 0.3, 0.2, 0.11, 0.05, OCRE_CLARO, n=2)
    for x in (-1, 1):
        elipsoide(m, V(0.18 * x, 0.0, 0.14), 0.07, 0.07, 0.07, JUNTA, n=8, aneis=4)
        elipsoide(m, V(0.17 * x, 0.04, -0.14), 0.1, 0.1, 0.1, JUNTA, n=8, aneis=4)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.75, 0.22, cor, OCRE_CLARO, n_anel=4, sobe=0.35, ponta=0.16)
    P["abdomen"] = m
    m = Malha()
    nn = 10
    rs = interp([(0.0, 0.11, 0.1), (0.3, 0.13, 0.11), (0.7, 0.08, 0.07), (1.0, 0.03, 0.03)], nn)
    pts = curva([V(0, 0, 0), V(0, 0.0, 0.15), V(0, -0.04, 0.3), V(0, -0.08, 0.4)], nn)
    loft(m, pts, [(r[0], r[1]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.4, expo=2.6, ini="plano", fim="ponto")
    espinho(m, V(0, 0.08, 0.12), V(0, 0.45, 1.0), 0.38, 0.04, OCRE_CLARO)  # o chifre da frente
    for lado in (-1, 1):
        olhos(m, [V(0.1 * lado, 0.04, 0.16), V(0.085 * lado, 0.02, 0.23)], 0.022)
    P["cabeca"] = m
    mandibulas(P, 0.24, 0.03, OCRE_CLARO, abre=0.05, serras=1)
    P["coxa_0"] = segmento_pata(0.6, 0.06, 0.05, cor, espinhos=1)
    P["canela_0"] = segmento_pata(0.85, 0.055, 0.025, mistura(cor, OCRE, 0.3), ponta=True)
    P["coxa_1"] = segmento_pata(0.85, 0.09, 0.08, OCRE_CLARO, espinhos=3, grosso=1.5)  # a coxa de pulo
    P["canela_1"] = segmento_pata(1.0, 0.07, 0.03, mistura(cor, OCRE, 0.3), ponta=True, joelho=True)
    esq = {
        "escala": 1.0, "altura": 0.62, "raio": 0.5, "voa": False,
        "cabeca": [0.0, 0.03, 0.31], "abdomen": [0.0, 0.02, -0.27],
        "mandibulas": [[0.05, -0.06, 0.36], [-0.05, -0.06, 0.36]],
        "pernas": [
            {"par": 0, "quadril": [0.18, 0.0, 0.14], "l1": 0.6, "l2": 0.85, "pe": [0.6, -0.62, 0.75], "polo": [0.4, 1.0, 0.2]},
            {"par": 1, "quadril": [0.17, 0.04, -0.14], "l1": 0.85, "l2": 1.0, "pe": [0.5, -0.62, -0.55], "polo": [0.15, 1.0, -0.9]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O zumbidor (o que voa)
def zumbidor():
    P = {}
    cor = mistura(CASCA_ESCURA, OCRE, 0.5)
    m = Malha()
    elipsoide(m, V(0, 0, 0), 0.16, 0.15, 0.22, cor, n=12, aneis=6, barriga=BARRIGA)
    placas_dorso(m, -0.2, 0.2, 0.15, 0.08, 0.1, OCRE_CLARO, n=2, espinhos=False)
    P["torax"] = m
    m = Malha()
    centro = cauda_blindada(m, 0.95, 0.16, cor, OCRE_CLARO, n_anel=5, sobe=-0.25, ponta=0.3, frestas=False, espinhos=False)
    P["abdomen"] = m
    m = Malha()
    elipsoide(m, V(0, 0, 0.1), 0.12, 0.11, 0.12, cor, n=12, aneis=6)
    for lado in (-1, 1):  # olhos grandes de muitas faces, acesos
        elipsoide(m, V(0.09 * lado, 0.03, 0.13), 0.06, 0.07, 0.075, (1, 1, 1), n=10, aneis=5, mat=BRASA)
        espinho(m, V(0.04 * lado, 0.1, 0.12), V(0.4 * lado, 1.0, 0.6), 0.22, 0.012, CASCA_ESCURA)  # antenas
    P["cabeca"] = m
    mandibulas(P, 0.16, 0.022, OCRE_CLARO, abre=0.03, serras=1)
    P["coxa_0"] = segmento_pata(0.4, 0.035, 0.03, cor)
    P["canela_0"] = segmento_pata(0.5, 0.03, 0.015, cor, ponta=True)
    P["coxa_1"] = segmento_pata(0.45, 0.035, 0.03, cor)
    P["canela_1"] = segmento_pata(0.55, 0.03, 0.015, cor, ponta=True)
    P["asa"] = asa(1.15, 0.24)
    esq = {
        "escala": 1.0, "altura": 0.0, "raio": 0.45, "voa": True,
        "cabeca": [0.0, 0.02, 0.2], "abdomen": [0.0, 0.0, -0.18],
        "mandibulas": [[0.035, -0.06, 0.2], [-0.035, -0.06, 0.2]],
        "pernas": [
            {"par": 0, "quadril": [0.12, -0.1, 0.08], "l1": 0.4, "l2": 0.5, "pe": [0.22, -0.55, 0.3], "polo": [0.5, 1.0, 0.6]},
            {"par": 1, "quadril": [0.12, -0.1, -0.08], "l1": 0.45, "l2": 0.55, "pe": [0.25, -0.6, -0.4], "polo": [0.5, 1.0, -0.4]},
        ],
        "asas": [
            {"base": [0.1, 0.13, 0.08], "dir": [1.0, 0.12, 0.25], "comp": 1.15, "fase": 0.0},
            {"base": [0.1, 0.11, -0.06], "dir": [1.0, 0.05, -0.35], "comp": 1.0, "fase": 0.25},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O couraçado (o escudo que abre brecha)
def couracado():
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.45)
    m = Malha()
    pts = [V(0, -0.02, -0.55), V(0, 0.05, -0.32), V(0, 0.08, 0.0), V(0, 0.06, 0.3), V(0, 0.02, 0.52)]
    loft(m, pts, [(0.34, 0.24), (0.52, 0.34), (0.58, 0.38), (0.54, 0.35), (0.4, 0.26)], cor, n=16, barriga=BARRIGA, crista=0.2, expo=2.8,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.55, 0.5, 0.58, 0.24, 0.12, mistura(OCRE_CLARO, OSSO, 0.3), n=4)
    for x in (-1, 1):
        for z in (0.3, 0.0, -0.3):
            elipsoide(m, V(0.5 * x, -0.1, z), 0.13, 0.13, 0.13, JUNTA, n=8, aneis=4)
    for z in (-0.2, 0.15):
        loft(m, [V(0, -0.08, z - 0.015), V(0, -0.08, z + 0.015)], [(0.52, 0.3), (0.52, 0.3)], (1, 1, 1), n=16, mat=BRASA, plano=0.7,
             ini=None, fim=None)
    P["torax"] = m
    m = Malha()
    cauda_blindada(m, 0.9, 0.55, cor, CASCA_ESCURA, n_anel=4, sobe=0.1, ponta=0.15, achata=0.75)
    P["abdomen"] = m
    # a cabeça é o escudo: uma placa larga e curva de osso, com veios escuros
    m = Malha()
    elipsoide(m, V(0, -0.05, 0.18), 0.3, 0.22, 0.26, cor, n=12, aneis=6)
    # o escudo: uma concha larga de osso, inclinada para trás, com veios e o rebordo escuro
    inc = Matrix.Rotation(R(-22), 3, "X")
    c0 = V(0, 0.12, 0.42)
    esc = Malha()
    elipsoide(esc, V(0, 0, 0), 0.78, 0.6, 0.16, OSSO, n=20, aneis=8)
    for q, x in enumerate((-0.45, -0.22, 0.0, 0.22, 0.45)):
        h = 0.55 * math.cos(x * 1.6)
        loft(esc, [V(x, -h * 0.85, 0.11 - abs(x) * 0.12), V(x * 1.05, 0.0, 0.16 - abs(x) * 0.14), V(x, h * 0.85, 0.11 - abs(x) * 0.12)],
             [(0.03, 0.035)] * 3, mistura(OSSO, CASCA_ESCURA, 0.55), n=6, ini="ponto", fim="ponto", alto=(0, 0, 1))
    for k in range(16):
        a = 2 * math.pi * k / 16
        espinho(esc, V(0.74 * math.cos(a), 0.56 * math.sin(a), 0.0), V(math.cos(a), math.sin(a), 0.25), 0.12, 0.035, CASCA_ESCURA)
    for lado in (-1, 1):
        espinho(esc, V(0.55 * lado, 0.4, 0.0), V(0.5 * lado, 0.9, -0.4), 0.45, 0.07, OSSO)
    m.juntar(esc, Matrix.Translation(c0) @ inc.to_4x4())
    for lado in (-1, 1):
        olhos(m, [V(0.2 * lado, -0.22, 0.38)], 0.03)
    P["cabeca"] = m
    mandibulas(P, 0.3, 0.06, OSSO, abre=0.08, serras=2)
    P["coxa_0"] = segmento_pata(0.6, 0.12, 0.1, cor, espinhos=2, grosso=1.2)
    P["canela_0"] = segmento_pata(0.85, 0.1, 0.05, mistura(cor, OCRE_CLARO, 0.2), ponta=True, joelho=True)
    P["coxa_1"] = segmento_pata(0.6, 0.12, 0.1, cor, espinhos=2, grosso=1.2)
    P["canela_1"] = segmento_pata(0.85, 0.1, 0.05, mistura(cor, OCRE_CLARO, 0.2), ponta=True, joelho=True)
    P["coxa_2"] = segmento_pata(0.65, 0.12, 0.1, cor, espinhos=2, grosso=1.2)
    P["canela_2"] = segmento_pata(0.9, 0.1, 0.05, mistura(cor, OCRE_CLARO, 0.2), ponta=True, joelho=True)
    esq = {
        "escala": 1.0, "altura": 0.72, "raio": 1.05, "voa": False,
        "cabeca": [0.0, 0.05, 0.52], "abdomen": [0.0, 0.0, -0.55],
        "mandibulas": [[0.12, -0.3, 0.38], [-0.12, -0.3, 0.38]],
        "pernas": [
            {"par": 0, "quadril": [0.5, -0.1, 0.3], "l1": 0.6, "l2": 0.85, "pe": [1.0, -0.72, 0.85], "polo": [0.4, 1.0, 0.1]},
            {"par": 1, "quadril": [0.5, -0.1, 0.0], "l1": 0.6, "l2": 0.85, "pe": [1.1, -0.72, 0.0], "polo": [0.4, 1.0, 0.0]},
            {"par": 2, "quadril": [0.5, -0.1, -0.3], "l1": 0.65, "l2": 0.9, "pe": [1.0, -0.72, -0.85], "polo": [0.4, 1.0, -0.1]},
        ],
    }
    return P, esq


# ---------------------------------------------------------------- O cuspidor (o saco de ácido)
def cuspidor():
    P = {}
    cor = mistura(OCRE, CASCA_ESCURA, 0.25)
    m = Malha()
    pts = [V(0, 0.0, -0.3), V(0, 0.03, -0.12), V(0, 0.04, 0.1), V(0, 0.02, 0.26), V(0, 0.0, 0.34)]
    loft(m, pts, [(0.14, 0.12), (0.22, 0.17), (0.23, 0.18), (0.19, 0.15), (0.12, 0.1)], cor, n=12, barriga=BARRIGA, crista=0.3, expo=2.4,
         plano=0.7, ini="plano", fim="plano")
    placas_dorso(m, -0.3, 0.32, 0.23, 0.12, 0.06, OCRE_CLARO, n=2)
    for x in (-1, 1):
        for z in (0.14, -0.16):
            elipsoide(m, V(0.2 * x, -0.02, z), 0.08, 0.08, 0.08, JUNTA, n=8, aneis=4)
    P["torax"] = m
    # o saco: verde aceso por dentro, costelas escuras por cima, levantado para trás
    m = Malha()
    eixo = V(0, 0.55, -0.85).normalized()
    centro = eixo * 0.55
    elipsoide(m, centro, 0.4, 0.38, 0.55, (1, 1, 1), n=14, aneis=8, mat=ACIDO, eixo=eixo)
    for k in range(4):
        f = -0.6 + 1.2 * k / 3
        r = 0.405 * math.cos(math.asin(max(-1, min(1, f)))) + 0.01
        c = centro + eixo * 0.55 * f
        loft(m, [c - eixo * 0.018, c + eixo * 0.018], [(r, r * 0.95), (r, r * 0.95)], CASCA_ESCURA, n=14, ini=None, fim=None,
             alto=(0, 0.85, 0.55))
    costas = Malha()
    placas_dorso(costas, -0.45, 0.45, 0.3, 0.16, 0.3, mistura(OCRE_CLARO, CASCA_ESCURA, 0.3), n=3)
    m.juntar(costas, Matrix.Translation(centro) @ Matrix.Rotation(math.atan2(0.55, 0.85), 4, "X"))
    loft(m, [V(0, 0, 0), centro - eixo * 0.45], [(0.14, 0.12), (0.22, 0.2)], cor, n=12, ini="plano", fim="plano")
    P["abdomen"] = m
    # a cabeça: o pescoço comprido que termina no bocal
    m = Malha()
    nn = 12
    pts = curva([V(0, 0, 0), V(0, 0.12, 0.18), V(0, 0.28, 0.34), V(0, 0.38, 0.5)], nn)
    rs = interp([(0, 0.11), (0.4, 0.08), (0.8, 0.075), (1.0, 0.1)], nn)
    loft(m, pts, [(r[0], r[0]) for r in rs], cor, n=12, barriga=CASCA_ESCURA, crista=0.3, ini="plano", fim="plano",
         cores=[mistura(cor, OCRE_CLARO, 0.4 if k % 3 == 0 else 0.0) for k in range(nn)])
    fim = pts[-1]
    t = (pts[-1] - pts[-2]).normalized()
    elipsoide(m, fim + t * 0.02, 0.06, 0.06, 0.03, (1, 1, 1), n=10, aneis=3, mat=ACIDO, eixo=t)
    for lado in (-1, 1):
        olhos(m, [pts[3] + V(0.08 * lado, 0.04, 0.0)], 0.022)
        espinho(m, pts[5] + V(0.06 * lado, 0.05, 0), V(0.5 * lado, 0.6, -0.6), 0.14, 0.025, CASCA_ESCURA)
    P["cabeca"] = m
    mandibulas(P, 0.18, 0.025, OCRE_CLARO, abre=0.04, serras=1)
    P["coxa_0"] = segmento_pata(0.85, 0.065, 0.055, cor, espinhos=1)
    P["canela_0"] = segmento_pata(1.15, 0.06, 0.028, mistura(cor, CASCA_ESCURA, 0.3), ponta=True, joelho=True)
    P["coxa_1"] = segmento_pata(0.9, 0.065, 0.055, cor, espinhos=1)
    P["canela_1"] = segmento_pata(1.2, 0.06, 0.028, mistura(cor, CASCA_ESCURA, 0.3), ponta=True, joelho=True)
    esq = {
        "escala": 1.0, "altura": 0.8, "raio": 0.6, "voa": False,
        "cabeca": [0.0, 0.04, 0.32], "abdomen": [0.0, 0.03, -0.28],
        "mandibulas": [[0.04, 0.36, 0.52], [-0.04, 0.36, 0.52]],
        "pernas": [
            {"par": 0, "quadril": [0.2, -0.02, 0.14], "l1": 0.85, "l2": 1.15, "pe": [0.85, -0.8, 0.75], "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.2, -0.02, -0.16], "l1": 0.9, "l2": 1.2, "pe": [0.85, -0.8, -0.8], "polo": [0.3, 1.0, -0.15]},
        ],
    }
    return P, esq


ESPECIES = {"corredor": corredor, "saltador": saltador, "zumbidor": zumbidor, "couracado": couracado, "cuspidor": cuspidor}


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
    out.append(("abdomen", cs @ Matrix.Translation(V(esq["abdomen"])) @ rot_x(0.08 + 0.25 * levanta)))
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


def construir():
    tudo = {}
    for nome, fn in ESPECIES.items():
        P, esq = fn()
        P["carcaca"] = carcaca(P, esq)
        obs = {k: para_blender(m, "%s_%s" % (nome, k)) for k, m in P.items()}
        for ob in obs.values():
            ob.location = (0, 0, -900)
        tudo[nome] = (P, esq, obs)
    return tudo


# ---------------------------------------------------------------- a folha
def folha():
    import blf
    import imbuf
    import numpy as np
    PW, PH = 1280, 800
    TMP = os.path.join(os.path.dirname(SAIDA), "_paineis")
    os.makedirs(TMP, exist_ok=True)
    tudo = construir()
    # o robô do jogador, para a escala
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets/vale/robo_v2.glb"))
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

    def bicho(nome, x, z, rumo, alto=None, andando=False, **kw):
        P, esq, obs = tudo[nome]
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
    limpar()
    bicho("corredor", 0, 0, R(-25), andando=True, boca=0.4)
    por_robo(2.3, 1.5, R(200))
    mirar((-4.0, 2.4, 5.2), (0.5, 0.7, 0.2), lente=38)
    PAINEIS.append(("O corredor andando, com o robô (1,2 m) ao lado", render("corredor_anda")))
    limpar()
    bicho("corredor", 0, 0, R(160), inclina=R(12), erguer=1.0, levanta=0.6, boca=1.0)
    por_robo(-0.8, -2.6, R(10))
    mirar((3.4, 1.5, -4.4), (0, 1.0, 0.2), lente=38)
    PAINEIS.append(("O corredor ergue as foices antes do golpe", render("corredor_golpe")))
    limpar()
    bicho("saltador", -1.3, 0, R(35), boca=0.6)
    bicho("zumbidor", 1.5, -0.6, R(-30), alto=1.9, bate=0.45, boca=0.5)
    por_robo(0.4, 2.0, R(180))
    mirar((-1.0, 2.0, 5.6), (0.2, 0.8, -0.2), lente=38)
    PAINEIS.append(("O saltador (patas de pulo) e o zumbidor (voa)", render("saltador_zumbidor")))
    limpar()
    bicho("couracado", -1.5, 0, R(25), boca=0.5)
    bicho("cuspidor", 2.0, -0.6, R(-35), boca=0.3)
    por_robo(0.4, 2.6, R(180))
    mirar((-0.8, 2.4, 6.6), (0.3, 0.8, -0.3), lente=36)
    PAINEIS.append(("O couraçado (escudo de osso) e o cuspidor (saco de ácido)", render("couracado_cuspidor")))
    limpar()
    por_robo(-4.8, 0, R(90))
    bicho("saltador", -3.0, 0, R(90))
    bicho("corredor", 0.0, 0, R(90))
    bicho("cuspidor", 3.4, 0, R(90))
    bicho("couracado", 6.6, 0, R(90))
    bicho("zumbidor", 9.4, 0, R(90), alto=1.9, bate=0.2)
    mirar((2.3, 1.2, 20), (2.3, 1.2, 0), orto=16.0)
    PAINEIS.append(("De perfil: robô, saltador, corredor, cuspidor, couraçado e zumbidor", render("perfil")))
    limpar()
    for k in range(10):
        x = -9 + (k % 5) * 4.4 + random.uniform(-1.2, 1.2)
        z = -3 - (k // 5) * 5.0 + random.uniform(-1.5, 1.5)
        bicho("corredor", x, z, R(random.uniform(-25, 25)), andando=k % 2 == 0, ataque=random.uniform(0, 0.2),
              boca=random.uniform(0, 1), olhar=random.uniform(-0.3, 0.3))
    bicho("saltador", -12.5, 1.0, R(40), andando=True)
    bicho("saltador", 11.0, 0.5, R(-45), andando=True)
    bicho("couracado", 1.0, -14.0, R(5))
    bicho("cuspidor", -5.0, -15.0, R(10))
    bicho("zumbidor", 5.0, -8.0, R(-10), alto=3.2, bate=0.6)
    por_robo(0.0, 7.0, R(180))
    mirar((1.5, 2.0, 11.0), (-1.0, 0.6, -6), lente=26)
    PAINEIS.append(("Uma horda que vem espalhada, vista de perto do robô", render("bando")))
    mirar((0.0, 34.0, 8.0), (0.0, 0.0, -4.0), lente=30)
    PAINEIS.append(("A mesma, de cima: uma frente larga, não uma fila", render("bando_cima")))
    limpar()
    for k, nome in enumerate(("saltador", "corredor", "cuspidor", "couracado", "zumbidor")):
        carcaca_em(nome, -6 + k * 3.0, 0, R(30 + 40 * k))
    por_robo(-8.6, 0.8, R(120))
    mirar((0.0, 5.0, 7.5), (0.0, 0.0, 0.0), lente=30)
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
def exportar():
    os.makedirs(SAIDA, exist_ok=True)
    tudo = construir()
    esqs = {}
    for nome, (P, esq, obs) in tudo.items():
        bpy.ops.object.select_all(action="DESELECT")
        for ob in obs.values():
            ob.location = (0, 0, 0)
            ob.name = ob.name.split("_", 1)[1]
            ob.select_set(True)
        bpy.context.view_layer.objects.active = next(iter(obs.values()))
        bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB", use_selection=True,
                                  export_apply=True, export_vertex_color="ACTIVE", export_yup=True, export_image_format="NONE")
        for ob in obs.values():
            bpy.data.objects.remove(ob)
        esqs[nome] = esq
    with open(os.path.join(SAIDA, "esqueletos.json"), "w") as f:
        json.dump(esqs, f, indent=1)
    print("ok", SAIDA)


if MODO == "folha":
    folha()
else:
    exportar()
