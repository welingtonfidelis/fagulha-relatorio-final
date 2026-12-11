#!/usr/bin/env python3
"""O revestimento dos prédios da base (docs/VISUAL-BASE.md §13–§14): a casca impressa com o chão do planeta é só a
primeira fase da obra; depois os drones vestem o prédio com o metal refinado. Ele escolheu o esqueleto por fora (o
caminho B da folha `tools/rascunhos_revestimento.py`, 2026-12-11): colunas nas quinas, anéis a cada 2 m, travas em X
nas faces alternadas e chapas só na coroa, com a casca à mostra entre as vigas.

O `tools/base_blender.py` põe o esqueleto de cada casca num nó `Veste_<nome>` do modelo (o `Casca_<nome>` dele), e o
jogo o mostra de baixo para cima depois da impressão (scripts/jogo/base_nave.gd, `VESTE`).

- `Prisma`: um prisma impresso de um prédio (como o `prism` do kit), com as costelas (os contrafortes impressos), a
  folga delas e as faces livres (a porta, o túnel, a esteira: sem travas nem anéis até uma altura).
- `Caixa`: uma caixa impressa aberta na frente (o túnel da fábrica): só os lados e o tampo se vestem.
- `esqueleto(no, P)`: o esqueleto de `P` no nó `no` do kit.
"""
import math

import bmesh
from mathutils import Matrix, Vector

import kit_blender as K

R = math.radians
V = Vector
RODAPE = 0.45  # m: a casca impressa fica à mostra até aqui (o prédio nasce do chão)


# ================================================================ os prismas impressos

def faces_prisma(c, r0, r1, h, n, fase):
    """As faces de lado do prisma do kit (`prism`), cada uma com os quatro cantos (bl, br, tl, tr), a normal de fora
    e o ângulo do centro dela em volta do eixo (atan2(z, x))."""
    t = bmesh.new()
    bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=n, radius1=r0, radius2=r1, depth=h)
    M = Matrix.Translation(V((c[0], c[1] + h * 0.5, c[2]))) @ Matrix.Rotation(fase, 4, "Y") @ \
        Matrix.Rotation(R(-90.0), 4, "X")
    bmesh.ops.transform(t, matrix=M, verts=t.verts)
    t.normal_update()
    eixo = V((c[0], 0.0, c[2]))
    faces = []
    for f in t.faces:
        if abs(f.normal.y) > 0.9:
            continue
        nf = f.normal.copy()
        if (f.calc_center_median() - eixo).dot(V((nf.x, 0.0, nf.z))) < 0:
            nf = -nf
        tg = V((0.0, 1.0, 0.0)).cross(nf).normalized()
        vs = sorted((v.co.copy() for v in f.verts), key=lambda p: p.y)
        bl, br = sorted(vs[:2], key=lambda p: p.dot(tg))
        tl, tr = sorted(vs[2:], key=lambda p: p.dot(tg))
        cm = (bl + br + tl + tr) * 0.25
        faces.append({"bl": bl, "br": br, "tl": tl, "tr": tr, "n": nf,
                      "ang": math.atan2(cm.z - c[2], cm.x - c[0])})
    t.free()
    faces.sort(key=lambda F: F["ang"])
    return faces


def ponto(F, u, v):
    return (F["bl"].lerp(F["br"], u)).lerp(F["tl"].lerp(F["tr"], u), v)


def placa(no, F, u0, u1, v0, v1, fora, esp, mat, bevel=0.015):
    """Uma chapa no plano da face `F` (de `u0` a `u1` na largura, de `v0` a `v1` na altura), `fora` metros para fora
    dela, com a espessura `esp`."""
    t = bmesh.new()
    n = F["n"]
    cantos = [ponto(F, u0, v0), ponto(F, u1, v0), ponto(F, u1, v1), ponto(F, u0, v1)]
    vs = [t.verts.new(p + n * fora) for p in cantos] + [t.verts.new(p + n * (fora + esp)) for p in cantos]
    t.faces.new([vs[0], vs[3], vs[2], vs[1]])
    t.faces.new([vs[4], vs[5], vs[6], vs[7]])
    for i in range(4):
        j = (i + 1) % 4
        t.faces.new([vs[i], vs[j], vs[4 + j], vs[4 + i]])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    K._prep(t, mat, bevel=min(bevel, esp * 0.4))
    no.anexar(t)


class Prisma:
    """Um prisma impresso de um prédio: o centro da base, os raios, a altura, os lados, a fase e os ângulos das
    costelas (os contrafortes impressos), que ficam no meio das faces ou nos cantos.

    - `costela_fora`: o quanto a costela sai da face (o esqueleto passa por fora dela);
    - `livres`: [(ângulo, altura)]: as faces viradas para o ângulo (a porta, o túnel, a esteira) ficam sem travas e
      sem anéis até a altura (e sem a coroa, se ela chega lá);
    - `telhado`: o telhado de um prédio (o esqueleto só o chapeia);
    - `porta` e `coberto`: da folha (a carenagem, `tools/rascunhos_revestimento.py`)."""

    def __init__(self, c, r0, r1, h, n, fase, costelas, costela_fora=0.4, livres=(), telhado=False, porta=None,
                 coberto=False):
        self.c, self.r0, self.r1, self.h, self.n, self.fase = c, r0, r1, h, n, fase
        self.faces = faces_prisma(c, r0, r1, h, n, fase)
        self.y0, self.y1 = c[1], c[1] + h
        self.base = max(RODAPE, c[1])  # onde a veste começa (o rodapé, ou o pé do telhado)
        self.costela_fora = costela_fora
        self.livres = livres
        self.telhado = telhado
        self.porta = porta
        self.coberto = coberto
        meio = 0
        for F in self.faces:
            if any(abs(math.remainder(F["ang"] - a, math.tau)) < R(12.0) for a in costelas):
                meio += 1
        self.no_meio = meio > len(self.faces) // 2

    def v(self, y):
        return (y - self.y0) / (self.y1 - self.y0)

    def raio(self, y):
        return self.r0 + (self.r1 - self.r0) * (y - self.y0) / self.h

    def livre(self, F):
        """Até que altura a face fica livre (0: nenhuma)."""
        return max([alt for ang, alt in self.livres if abs(math.remainder(F["ang"] - ang, math.tau)) < R(40.0)],
                   default=0.0)


class Caixa:
    """Uma caixa impressa (o túnel da fábrica, de -x a x, de y0 a y1 e de z0 a z1): só os lados ±x e o tampo se
    vestem; a frente fica aberta para o portal e o fundo entra no salão."""

    def __init__(self, x, y0, y1, z0, z1):
        self.x, self.y0, self.y1, self.z0, self.z1 = x, y0, y1, z0, z1
        self.base = RODAPE
        self.c = (0.0, y0, (z0 + z1) * 0.5)
        self.costela_fora, self.no_meio, self.telhado, self.porta, self.coberto = 0.0, False, False, None, False
        self.faces = []
        for s in (-1.0, 1.0):
            n = V((s, 0.0, 0.0))
            tg = V((0.0, 1.0, 0.0)).cross(n).normalized()
            cs = [V((s * x, y, z)) for y in (y0, y1) for z in (z0, z1)]
            bl, br = sorted(cs[:2], key=lambda p: p.dot(tg))
            tl, tr = sorted(cs[2:], key=lambda p: p.dot(tg))
            self.faces.append({"bl": bl, "br": br, "tl": tl, "tr": tr, "n": n, "ang": 0.0 if s > 0 else math.pi})

    def v(self, y):
        return (y - self.y0) / (self.y1 - self.y0)

    def livre(self, F):
        return 0.0

    def tampo(self, no, mat, fora):
        K.box(no, (0.0, self.y1 + fora + 0.04, self.c[2]), (2.0 * self.x + 0.1, 0.08, self.z1 - self.z0), mat,
              bevel=0.02)


# ================================================================ o esqueleto por fora

def esqueleto(no, P, ate=1.0):
    """O esqueleto por fora de `P`: colunas nas quinas (com a ponta laranja e a luz), anéis a cada 2 m, travas em X
    nas faces alternadas e chapas só na coroa (com a faixa laranja e a luz). O telhado vai todo de chapas. `ate`
    (a folha): a parte da altura já vestida, com a ponta quente das colunas na linha da obra."""
    fora = P.costela_fora + 0.04
    if P.telhado:
        for F in P.faces:
            placa(no, F, 0.0, 1.0, 0.02, 0.98, fora, 0.08, "casco")
            placa(no, F, 0.3, 0.7, 0.45, 0.52, fora + 0.08, 0.02, "luz_azul", bevel=0.004)
        return
    linha = P.base + (P.y1 - P.base) * ate
    eixo = V((P.c[0], 0.0, P.c[2]))
    for k, F in enumerate(P.faces):
        # a coluna no canto esquerdo da face (nos dois, na caixa aberta), para fora pela bissetriz
        for u in ((0.0, 1.0) if isinstance(P, Caixa) else (0.0,)):
            a, b = ponto(F, u, P.v(P.base - 0.3)), ponto(F, u, P.v(min(linha, P.y1 + 0.05)))
            rad_a = V((a.x - eixo.x, 0.0, a.z - eixo.z)).normalized()
            rad_b = V((b.x - eixo.x, 0.0, b.z - eixo.z)).normalized()
            K.strut(no, a + rad_a * (fora + 0.1), b + rad_b * (fora + 0.1), 0.3, 0.3, "grafite", bevel=0.03)
            if ate < 1.0:
                K.esfera(no, tuple(b + rad_b * (fora + 0.1) + V((0.0, 0.05, 0.0))), 0.12, "luz_fogo", n=8)
            else:
                topo_col = b + rad_b * (fora + 0.1)
                K.box(no, tuple(topo_col + V((0.0, 0.12, 0.0))), (0.42, 0.24, 0.42), "laranja", bevel=0.03)
                K.esfera(no, tuple(topo_col + V((0.0, 0.32, 0.0))), 0.09, "luz_azul", n=8)
    if isinstance(P, Caixa) and ate >= 1.0:
        P.tampo(no, "casco", fora)
    anel_ys = []
    y = P.base + 0.35
    while y < P.y1 - 1.3:
        anel_ys.append(y)
        y += 2.0
    for k, F in enumerate(P.faces):
        livre = P.livre(F)
        for y in anel_ys:
            if y > linha:
                break
            if y < livre + 0.25:
                continue
            placa(no, F, 0.0, 1.0, P.v(y - 0.11), P.v(y + 0.11), fora, 0.08, "metal", bevel=0.012)
        # as travas em X entre os anéis, nas faces alternadas
        if k % 2 == 0 and livre <= 0.0:
            for ya, yb in zip(anel_ys, anel_ys[1:] + [P.y1 - 1.2]):
                if yb > linha:
                    break
                for u0, u1 in ((0.06, 0.94), (0.94, 0.06)):
                    K.strut(no, ponto(F, u0, P.v(ya + 0.1)) + F["n"] * (fora + 0.02),
                            ponto(F, u1, P.v(yb - 0.1)) + F["n"] * (fora + 0.02), 0.12, 0.08, "metal", bevel=0.01)
        if ate >= 1.0 and livre < P.y1 - 1.25:
            placa(no, F, 0.0, 1.0, P.v(P.y1 - 1.15), P.v(P.y1 - 0.06), fora, 0.08, "casco")
            placa(no, F, 0.0, 1.0, P.v(P.y1 - 1.25), P.v(P.y1 - 1.13), fora + 0.02, 0.05, "laranja", bevel=0.01)
            placa(no, F, 0.3, 0.7, P.v(P.y1 - 0.42), P.v(P.y1 - 0.34), fora + 0.08, 0.02, "luz_azul", bevel=0.004)
