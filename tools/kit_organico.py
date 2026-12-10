#!/usr/bin/env python3
"""O kit orgânico em Blender: osso, pedra, barro, gelo, areia (docs/PADRAO-MODELOS.md §6; relatório §236).

O par do `kit_blender` (o hard-surface da base) para os lugares de estudo, que são bichos, rochas e montes. A régua é
outra: a forma vem de tubos curvos com seção achatada, de anéis com ruído e de montes suaves, sem chanfro; o
acabamento vem da cor nos vértices, como no resto dos lugares (`tools/lugares_glb.py`): a cor da folha do bioma, o
gasto pelo ruído, a terra no pé, a poeira em cima e a sombra de contato (`sombrear`: os raios que batem em outra
peça ou no chão escurecem o vértice).

A cor vai no atributo "Col" de cada vértice, na cor de tela (sRGB, como a folha) com a aspereza no alfa, e o jogo a
lê no material `pecas` (`LugaresVisual._material_bioma`, `cor_vertice`). O que brilha sempre vai em `luz_<cor>`; o
que só acende de noite (as tocas da colmeia, os sinais dos monólitos), em `noite_<cor do dia>`, com o brilho da
noite da folha (`rascunhos_lugares.NOITE_COR`) no material.

Coordenadas: as do Godot (Y cima, -Z frente), como no `kit_blender`. As folhas desenham com a frente em +z: `F`
passa um ponto da folha para o jogo.

Uso, num gerador rodado pelo Blender em segundo plano:
  from kit_blender import NoBuilder, exportar_modelo
  import kit_organico as O
  no = O.no("Marco")
  O.tubo(no, pontos, raios, "pecas", pintar=O.cor_fn("#d9cfb6"))
  O.sombrear([no])
  exportar_modelo("marco", lambda: [no], pasta, cores=True)
"""
import math
import random

import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

import kit_blender as K

COL = "Col"


def F(x, y, z):
    """Um ponto da folha (a frente em +z) no jogo (a frente em -Z)."""
    return Vector((x, y, -z))


# ---------------------------------------------------------------- cores e materiais


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def linear(c):
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c)


def mistura(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def suave(a, b, x):
    """smoothstep"""
    t = max(0.0, min(1.0, (x - a) / (b - a))) if b != a else float(x >= a)
    return t * t * (3.0 - 2.0 * t)


ALFA = {}  # transl_<cor> -> o alfa


def material(nome, noite=None):
    """Registra no kit um material dos lugares: `pecas`, `luz_<rrggbb>`, `noite_<rrggbb>` (com `noite`, a cor do
    brilho de noite) ou `alto_<pele>` (a pele de textura dos marcos em alta, tools/kit_alta.py). Devolve o nome."""
    if nome in K.M_IDX:
        return nome
    K.MATS.append(nome)
    K.M_IDX[nome] = len(K.MATS) - 1
    if nome == "pecas" or nome.startswith("alto_"):  # (alto_*: a pele de textura dos marcos em alta, kit_alta)
        K.CORES_PREVIA[nome] = ((0.8, 0.8, 0.8), 0.0, 0.8, 0.0)
    elif nome.startswith("luz_"):
        c = rgb(nome[4:])
        K.CORES_PREVIA[nome] = (c, 0.0, 0.4, 0.0)
        K.EMISSAO[nome] = linear(c)
    elif nome.startswith("noite_"):
        c = rgb(nome[6:])
        K.CORES_PREVIA[nome] = (c, 0.0, 0.8, 0.0)
        K.EMISSAO[nome] = linear(rgb(noite or nome[6:]))
    elif nome.startswith("transl_"):  # (o gelo de ver através, com o alfa `noite`; só nos lugares em alta)
        c = rgb(nome[7:])
        K.CORES_PREVIA[nome] = (c, 0.0, 0.15, 0.0)
        ALFA[nome] = noite if noite is not None else 0.45
    else:
        raise ValueError(nome)
    return nome


def no(nome, pivo=(0.0, 0.0, 0.0), pai=None):
    n = K.NoBuilder(nome, pivo, pai)
    n.bm.verts.layers.float_color.new(COL)
    return n


def cor_fn(cor, aspero=0.8, gasto=None, gasto_escala=0.6, terra=None, terra_alto=0.8, poeira=None, poeira_forca=0.35,
           sem=0):
    """A pintura comum: a `cor` com manchas de `gasto` pelo ruído, a `terra` subindo do chão até `terra_alto` e a
    `poeira` nas faces viradas para cima. Cores em "#rrggbb"."""
    c0 = rgb(cor)
    g = rgb(gasto) if gasto else None
    t = rgb(terra) if terra else None
    p = rgb(poeira) if poeira else None
    off = Vector((sem * 13.1, sem * 7.3, sem * 3.7))

    def fn(co, nrm):
        c = c0
        if g:
            n = noise.fractal(co * gasto_escala + off, 0.8, 2.0, 3)
            c = mistura(c, g, suave(-0.15, 0.45, n))
        if p and nrm.y > 0.3:
            c = mistura(c, p, poeira_forca * suave(0.3, 0.9, nrm.y))
        if t:
            c = mistura(c, t, 0.85 * (1.0 - suave(-0.2, terra_alto, co.y)))
        return (*c, aspero)
    return fn


def pintar(t, fn):
    """Pinta os vértices do bmesh `t` com `fn(posição, normal) -> (r, g, b, aspereza)`."""
    lay = t.verts.layers.float_color.get(COL) or t.verts.layers.float_color.new(COL)
    t.normal_update()
    for v in t.verts:
        v[lay] = fn(v.co, v.normal)


def _fechar(t, mat, smooth=True):
    mi = K.M_IDX[material(mat)]
    for f in t.faces:
        f.material_index = mi
        f.smooth = smooth


def anexar(no_, t, mat, fn, smooth=True):
    _fechar(t, mat, smooth)
    pintar(t, fn)
    no_.anexar(t)


# ---------------------------------------------------------------- curvas


def catmull(pts, n):
    """`n` pontos pela curva de Catmull-Rom que passa por `pts` (as pontas repetidas)."""
    P = [Vector(p) for p in pts]
    P = [P[0] + (P[0] - P[1])] + P + [P[-1] + (P[-1] - P[-2])]
    out = []
    seg = len(P) - 3
    for i in range(n):
        u = i / (n - 1) * seg
        k = min(int(u), seg - 1)
        s = u - k
        p0, p1, p2, p3 = P[k], P[k + 1], P[k + 2], P[k + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * s + (2 * p0 - 5 * p1 + 4 * p2 - p3) * s * s
                          + (-p0 + 3 * p1 - 3 * p2 + p3) * s * s * s))
    return out


def bezier(a, b, c, d, n):
    a, b, c, d = Vector(a), Vector(b), Vector(c), Vector(d)
    return [(1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d
            for t in (i / (n - 1) for i in range(n))]


def _quadros(pts, cima=None):
    """Os quadros que andam pela curva sem girar (transporte paralelo): (tangente, normal, binormal) por ponto."""
    tg = []
    for i in range(len(pts)):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        d = b - a
        tg.append(d.normalized() if d.length > 1e-8 else Vector((0, 1, 0)))
    u = Vector(cima) if cima else Vector((0.0, 1.0, 0.0))
    if abs(u.dot(tg[0])) > 0.95:
        u = Vector((1.0, 0.0, 0.0)) if abs(tg[0].x) < 0.9 else Vector((0.0, 0.0, 1.0))
    nrm = (u - tg[0] * u.dot(tg[0])).normalized()
    out = []
    for i, t in enumerate(tg):
        if i > 0:
            q = tg[i - 1].rotation_difference(t)
            nrm = (q @ nrm)
            nrm = (nrm - t * nrm.dot(t)).normalized()
        out.append((t, nrm, t.cross(nrm).normalized()))
    return out


def tubo(no_, pts, raios, mat, fn, lados=10, secao=(1.0, 1.0), cima=None, tampa0=True, ponta=False, ruido=0.0,
         ruido_escala=1.0, sem=0, torcao=0.0, smooth=True):
    """O tubo pela lista de pontos `pts` (use `catmull`/`bezier` para curvar), com o raio de cada ponto (`raios`: lista
    ou função de 0 a 1), a seção achatada (`secao`: o raio na normal e na binormal da curva; a normal começa em
    `cima`), girando `torcao` radianos até a ponta. `ponta`: fecha num bico; senão, numa tampa. `ruido`: o quanto
    a superfície sai do lugar (m)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    rs = [raios(i / (n - 1)) for i in range(n)] if callable(raios) else list(raios)
    qs = _quadros(pts, cima)
    t = bmesh.new()
    off = Vector((sem * 5.3, sem * 2.9, sem * 8.1))
    aneis = []
    for i, (p, (tg, nr, bn)) in enumerate(zip(pts, qs)):
        r = rs[i]
        anel = []
        for k in range(lados):
            a = k * math.tau / lados + torcao * i / max(1, n - 1)
            d = nr * (math.cos(a) * secao[0]) + bn * (math.sin(a) * secao[1])
            q = p + d * r
            if ruido > 0.0:
                q += d.normalized() * ruido * noise.noise(q * ruido_escala + off)
            anel.append(t.verts.new(q))
        aneis.append(anel)
    for i in range(n - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((aneis[i][k], aneis[i][k2], aneis[i + 1][k2], aneis[i + 1][k]))
    if tampa0:
        t.faces.new(list(reversed(aneis[0])))
    if ponta:
        bico = t.verts.new(pts[-1] + qs[-1][0] * rs[-1] * 0.6)
        for k in range(lados):
            t.faces.new((aneis[-1][k], aneis[-1][(k + 1) % lados], bico))
    else:
        t.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    anexar(no_, t, mat, fn, smooth)


def aneis(no_, rings, mat, fn, tampa0=True, tampa1=True, smooth=True):
    """Loft entre anéis de pontos (mesmo número), com as tampas."""
    t = bmesh.new()
    vs = [[t.verts.new(Vector(p)) for p in r] for r in rings]
    m = len(vs[0])
    for i in range(len(vs) - 1):
        for k in range(m):
            k2 = (k + 1) % m
            t.faces.new((vs[i][k], vs[i][k2], vs[i + 1][k2], vs[i + 1][k]))
    if tampa0:
        t.faces.new(list(reversed(vs[0])))
    if tampa1:
        t.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    anexar(no_, t, mat, fn, smooth)


# ---------------------------------------------------------------- formas


def bolha(no_, c, raios, mat, fn, sub=2, ruido=0.15, ruido_escala=0.8, sem=0, rot=None, achata_base=None):
    """A pedra, o torrão: uma esfera de `raios` (x, y, z) com o ruído grande. `achata_base`: o y (local) abaixo do qual
    ela é cortada reta (a pedra assentada)."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=sub, radius=1.0)
    off = Vector((sem * 3.3, sem * 1.7, sem * 5.9))
    for v in t.verts:
        d = v.co.normalized()
        n = noise.fractal(d * 1.6 * ruido_escala + off, 0.7, 2.0, 3)
        v.co = Vector((d.x * raios[0], d.y * raios[1], d.z * raios[2])) * (1.0 + ruido * n)
        if achata_base is not None and v.co.y < achata_base:
            v.co.y = achata_base
    if rot is not None:  # (uma Matrix 4x4)
        bmesh.ops.transform(t, matrix=rot, verts=t.verts)
    bmesh.ops.translate(t, vec=Vector(c), verts=t.verts)
    anexar(no_, t, mat, fn)


def monte(no_, c, rx, rz, h, mat, fn, rumo=0.0, crista=0.35, aneis_n=7, lados=20, ruido=0.08, sem=0, saia=0.25):
    """O monte de areia ou neve, que o vento empurrou: a planta elíptica (`rx` na direção `rumo`, graus; `rz` de lado),
    o topo deslocado para o lado do vento (`crista`: 0 no meio, 0,5 na borda) e a encosta de baixo do vento mais
    curta. A borda desce `saia` metros abaixo do chão (o relevo do jogo varia)."""
    t = bmesh.new()
    a = math.radians(rumo)
    ca, sa = math.cos(a), math.sin(a)
    off = Vector((sem * 2.1, 0.0, sem * 4.7))
    cx, cz = c[0], c[2]
    topo = t.verts.new((cx + ca * rx * crista, c[1] + h, cz - sa * rx * crista))
    vs = []
    for j in range(1, aneis_n + 2):
        f = min(1.0, j / aneis_n)
        anel = []
        for k in range(lados):
            th = k * math.tau / lados
            u, w = math.cos(th), math.sin(th)
            # a crista no lado do vento (u > 0): o topo fica perto dela
            x = (crista + (u - crista) * f) * rx
            z = w * rz * f
            # (o perfil chega ao chão sem degrau; o último anel desce `saia` para o relevo do jogo não descobrir a borda)
            alto = h * (1.0 - f * f) ** 2 * (1.0 + 0.5 * f * max(0.0, -u))
            if j > aneis_n:
                alto = -saia
                x, z = x * 1.04, z * 1.04
            px, pz = cx + ca * x + sa * z, cz - sa * x + ca * z
            q = Vector((px, c[1] + alto, pz))
            q.y += ruido * h * noise.noise(q * 0.5 + off) * (1.0 - f) if j < aneis_n else 0.0
            anel.append(t.verts.new(q))
        vs.append(anel)
    for k in range(lados):
        t.faces.new((topo, vs[0][k], vs[0][(k + 1) % lados]))
    for j in range(len(vs) - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((vs[j][k], vs[j + 1][k], vs[j + 1][k2], vs[j][k2]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    anexar(no_, t, mat, fn)


def lamina(no_, base, topo, largura, espessura, mat, fn, lados=6, sem=0, torto=0.25):
    """O caco pontudo (gelo, cristal, espinho): o prisma de `lados` lados que afina da `base` até o bico no `topo`,
    com a seção irregular."""
    rng = random.Random(sem)
    b, tp = Vector(base), Vector(topo)
    eixo = tp - b
    qs = _quadros([b, b + eixo * 0.5, tp])
    _, nr, bn = qs[0]
    t = bmesh.new()
    rings = []
    for fy, fr in ((0.0, 1.0), (0.55, 0.8), (0.85, 0.45)):
        c = b + eixo * fy
        anel = []
        for k in range(lados):
            a = k * math.tau / lados
            r = fr * (1.0 + torto * (rng.random() - 0.5))
            anel.append(t.verts.new(c + nr * math.cos(a) * largura * r + bn * math.sin(a) * espessura * r))
        rings.append(anel)
    bico = t.verts.new(tp)
    for i in range(len(rings) - 1):
        for k in range(lados):
            k2 = (k + 1) % lados
            t.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    for k in range(lados):
        t.faces.new((rings[-1][k], rings[-1][(k + 1) % lados], bico))
    t.faces.new(list(reversed(rings[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    anexar(no_, t, mat, fn, smooth=False)


def laje(no_, c, raio, espessura, mat, fn, lados=7, rot=None, sem=0, torto=0.35):
    """A placa quebrada (gelo, pedra chata): o contorno irregular de `lados` pontas, com a espessura."""
    rng = random.Random(sem)
    t = bmesh.new()
    cima, baixo = [], []
    for k in range(lados):
        a = k * math.tau / lados + rng.uniform(-0.25, 0.25)
        r = raio * (1.0 - torto * rng.random())
        x, z = math.cos(a) * r, math.sin(a) * r
        cima.append(t.verts.new((x, espessura * 0.5, z)))
        baixo.append(t.verts.new((x * 0.92, -espessura * 0.5, z * 0.92)))
    t.faces.new(cima)
    t.faces.new(list(reversed(baixo)))
    for k in range(lados):
        k2 = (k + 1) % lados
        t.faces.new((cima[k], baixo[k], baixo[k2], cima[k2]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    if rot is not None:
        bmesh.ops.transform(t, matrix=rot, verts=t.verts)
    bmesh.ops.translate(t, vec=Vector(c), verts=t.verts)
    anexar(no_, t, mat, fn, smooth=False)


def ruido_vertices(no_, amp, escala, sem=0, so_acima=None):
    """Mexe os vértices de todo o nó ao longo da normal (o gasto da pedra, o barro)."""
    t = no_.bm
    t.normal_update()
    off = Vector((sem * 1.3, sem * 9.1, sem * 4.4))
    for v in t.verts:
        if so_acima is not None and v.co.y < so_acima:
            continue
        v.co += v.normal * amp * noise.fractal(v.co * escala + off, 0.75, 2.0, 3)


def da_folha(no_):
    """Passa o nó, montado nas coordenadas da folha (a frente em +z), para as do jogo (a frente em -Z)."""
    bmesh.ops.transform(no_.bm, matrix=Matrix.Scale(-1.0, 4, (0.0, 0.0, 1.0)), verts=no_.bm.verts)
    bmesh.ops.reverse_faces(no_.bm, faces=no_.bm.faces)
    no_.bm.normal_update()


def juntar(no_, outro, matriz=None):
    """Junta o bmesh do nó `outro` (montado à parte, por exemplo para girar o conjunto) no `no_`."""
    if matriz is not None:
        bmesh.ops.transform(outro.bm, matrix=matriz, verts=outro.bm.verts)
    no_.anexar(outro.bm)
    outro.bm = None


def superficie(t, origem, direcao, longe=50.0):
    """O ponto e a normal onde o raio de `origem` na `direcao` bate no bmesh `t` (ou None)."""
    arvore = BVHTree.FromBMesh(t)
    p, nrm, _, _ = arvore.ray_cast(Vector(origem), Vector(direcao).normalized(), longe)
    return (p, nrm) if p is not None else None


# ---------------------------------------------------------------- a sombra de contato


def _hemisferio(n):
    """`n` direções em volta de +Z, mais densas perto do eixo (cosseno)."""
    out = []
    ouro = math.pi * (3.0 - math.sqrt(5.0))
    for i in range(n):
        u = (i + 0.5) / n
        r = math.sqrt(u)
        a = i * ouro
        out.append(Vector((r * math.cos(a), r * math.sin(a), math.sqrt(max(0.0, 1.0 - u)))))
    return out


def sombrear(nos, raios=24, dist=4.0, forca=0.8, chao_y=0.0, extra=()):
    """Escurece a cor de cada vértice pela parte do céu que outra peça (ou o chão, em `chao_y`) tapa até `dist`
    metros: a sombra de contato, que o jogo não tem nos lugares. `extra`: outros nós que tapam e não são pintados
    (o monte de areia do lado)."""
    vs, ps = [], []
    for n in list(nos) + list(extra):
        if n.bm is None:
            continue
        off = len(vs)
        n.bm.verts.index_update()
        vs += [v.co.copy() for v in n.bm.verts]  # (o bmesh do nó já está nas coordenadas do modelo)
        ps += [[off + v.index for v in f.verts] for f in n.bm.faces]
    arvore = BVHTree.FromPolygons(vs, ps, epsilon=0.0)
    dirs = _hemisferio(raios)
    for n in nos:
        t = n.bm
        lay = t.verts.layers.float_color[COL]
        t.normal_update()
        for v in t.verts:
            nr = v.normal
            if nr.length < 1e-6:
                continue
            base = nr.to_track_quat("Z", "Y").to_matrix()
            o = v.co + nr * 0.04
            tapa = 0.0
            for d in dirs:
                w = base @ d
                hit = arvore.ray_cast(o, w, dist)
                if hit[0] is not None:
                    tapa += 1.0 - 0.6 * hit[3] / dist
                elif w.y < -1e-4:
                    s = (o.y - chao_y) / -w.y
                    if 0.0 <= s < dist:
                        tapa += 1.0 - 0.6 * s / dist
            f = 1.0 - forca * tapa / len(dirs)
            c = v[lay]
            v[lay] = (c[0] * f, c[1] * f, c[2] * f, c[3])


__all__ = [n for n in dir() if not n.startswith("__")]
