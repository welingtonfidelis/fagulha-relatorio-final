#!/usr/bin/env python3
"""Os marcos dos quatro biomas refeitos em Blender (relatório §236), pelo kit orgânico (tools/kit_organico.py).

A forma é a da folha dos biomas aprovada (tools/rascunhos_biomas.py, VISUAL-LUGARES §9), nos mesmos lugares e
tamanhos; o que muda é o acabamento: os ossos com vértebras, costelas achatadas e o crânio com órbitas, os monólitos
gastos e com os sinais entalhados, a colmeia em camadas de barro com as tocas fundas, a garra de quitina saindo do
gelo; tudo com a cor nos vértices e a sombra de contato.

Cada marco vai em assets/lugares/<bioma>/marco.glb (o nó `Marco`, nas coordenadas do lugar). O chão pintado, as
árvores, os fungos, os juncos e a água continuam no <bioma>/<tipo>.glb do `tools/lugares_glb.py` (que, no jogo,
deixa de fora o que este arquivo refaz); o jogo junta os dois (`LugaresVisual._montar_bioma`).

Substituídos pelos marcos em alta (relatório §238–§239: tools/ossada_alta.py e tools/marcos_alta.py), que escrevem
o mesmo marco.glb; estes só saem pedindo:
Rodar: /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python tools/marcos_blender.py
       -- --velho deserto gelo floresta alagado
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import rascunhos_biomas as rb  # noqa: E402
import rascunhos_lugares as rl  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "lugares")
L, D, G, Fl, A = rl.L, rb.D, rb.G, rb.F, rb.A
R = math.radians
V = Vector


def _gira(rx=0.0, ry=0.0, rz=0.0):
    return (Matrix.Rotation(R(ry), 4, "Y") @ Matrix.Rotation(R(rx), 4, "X") @ Matrix.Rotation(R(rz), 4, "Z"))


# ================================================================ o deserto: a ossada colossal

# a coluna da folha (rascunhos_lugares.c_ossada): da frente (z +6, a 15 m) até a cauda enterrada (z -25)
ESPINHA = [(0.0, 15.0, 6.0), (-0.6, 15.6, 2.0), (-1.4, 14.6, -2.5), (-2.4, 12.6, -7.0), (-3.6, 9.6, -11.5),
           (-5.0, 6.2, -16.0), (-6.6, 3.0, -20.5), (-8.4, 0.6, -25.0)]
# os montes de areia da folha (rascunhos_biomas.d_marco): x, z, raio, altura
DUNAS = ((-9.0, -22.0, 8.0, 3.2), (-3.0, -13.0, 5.5, 1.8), (6.0, -3.0, 4.5, 1.3), (-10.0, -4.0, 5.0, 1.5),
         (9.0, 8.0, 4.0, 1.0))
VENTO = 205.0  # graus: para onde a crista das dunas aponta


def _osso(sem=0, aspero=0.62):
    return O.cor_fn(L["osso"], aspero, gasto="#a8987a", gasto_escala=0.35, terra=D["duna2"], terra_alto=1.1,
                    poeira=D["duna"], poeira_forca=0.3, sem=sem)


def _areia(sem=0, h=1.5):
    """A areia do monte: a cor do chão da folha (a do relevo) no pé, clareando para a crista."""
    pe, crista = O.rgb(D["chao"]), O.rgb(D["duna"])
    off = V((sem * 3.1, 0.0, sem * 1.9))

    def fn(co, nrm):
        t = O.suave(0.05, h * 0.9, co.y) * (0.75 + 0.25 * noise.noise(co * 0.4 + off))
        return (*O.mistura(pe, crista, t), 0.92)
    return fn


def _vertebra(no, c, tg, s, fn, alta, sem):
    """A vértebra: o corpo curto e cinturado no eixo `tg`, o espinho de cima deitado para a cauda e as duas asas."""
    up = (V((0, 1, 0)) - tg * tg.y).normalized()
    lado = tg.cross(up).normalized()
    pts = [c + tg * (u - 0.5) * 1.15 * s for u in (0.0, 0.5, 1.0)]
    O.tubo(no, pts, [r * s for r in (0.74, 0.56, 0.74)], "pecas", fn, lados=7, ruido=0.05 * s, sem=sem)
    topo = c + up * alta * s + tg * 0.75 * s
    O.tubo(no, O.catmull([c + up * 0.35 * s, c + up * alta * 0.55 * s + tg * 0.2 * s, topo], 4),
           lambda u: (0.5 - 0.38 * u) * s, "pecas", fn, lados=5, secao=(1.0, 0.38), cima=tg, ponta=True, sem=sem + 1)
    for sd in (-1, 1):
        ponta = c + lado * sd * 1.55 * s - up * 0.3 * s
        O.tubo(no, [c + lado * sd * 0.3 * s, c + lado * sd * 0.95 * s - up * 0.1 * s, ponta],
               lambda u: (0.3 - 0.18 * u) * s, "pecas", fn, lados=5, secao=(1.0, 0.45), cima=tg, ponta=True,
               sem=sem + 2)


def _costela(no, topo, lado, alto, largo, q, z, s0, fn, rng, sem):
    """A costela em arco do alto da coluna até a areia, achatada na direção do corpo; `q` < 1 é a quebrada (a ponta
    rachada no ar e o pedaço de baixo caído na areia)."""
    pts = []
    for i in range(15):
        th = i / 14 * math.pi / 2 * (q if q < 1.0 else 1.12)
        x = topo[0] + lado * (0.6 + (largo - 0.6) * math.sin(th)) * (1.0 + 0.1 * math.sin(2 * th))
        y = (alto - 0.4) * math.cos(th) + 0.1
        if y < -0.7:
            break
        pts.append(V((x, y, z + 0.6 * math.sin(th) * (1 if sem % 2 else -1))))
    n = len(pts)
    O.tubo(no, pts, lambda u: s0 * (1.0 - 0.45 * u), "pecas", fn, lados=7, secao=(1.0, 0.52), cima=(0, 0, 1),
           ponta=q < 1.0, ruido=0.06, ruido_escala=0.7, sem=sem)
    O.bolha(no, (topo[0] + lado * 0.55, alto - 0.2, z), (0.62, 0.55, 0.7), "pecas", fn, sub=1, ruido=0.2, sem=sem)
    if q < 1.0:  # o pedaço de baixo, caído
        th0 = math.pi / 2 * q
        x0 = topo[0] + lado * (0.6 + (largo - 0.6) * math.sin(th0))
        pedaco = [V((x0 + lado * 0.6, 0.25, z + 0.4)), V((x0 + lado * 2.2, 0.35, z + 1.2 * rng.uniform(-1, 1))),
                  V((x0 + lado * 3.8, 0.1, z + 2.4 * rng.uniform(-1, 1)))]
        O.tubo(no, O.catmull(pedaco, 8), lambda u: s0 * (0.62 - 0.25 * u), "pecas", fn, lados=7, secao=(1.0, 0.55),
               cima=(0, 1, 0), sem=sem + 7)
        O.monte(no, (x0 + lado * 2.4, 0.0, z + 0.6), 2.2, 1.4, 0.45, "pecas", _areia(sem, 0.45), rumo=VENTO, sem=sem,
                lados=12, aneis_n=4)
    return pts[-1] if n else None


def _cranio(sem):
    """O crânio de 11 m (o da folha 2,7 vezes maior), no próprio eixo (o focinho em +z): a caixa com a crista, as
    órbitas fundas com a borda, as narinas, os dentes de cima, as presas para baixo, os chifres para trás e o queixo
    solto."""
    no = O.no("_cranio")
    fn = _osso(sem)
    escuro = O.cor_fn("#22160f", 0.95)
    aneis = []
    for z, hw, hh, yc in ((-5.7, 1.2, 1.1, 3.9), (-5.0, 2.6, 2.4, 3.9), (-3.6, 3.6, 3.3, 4.2), (-1.8, 3.95, 3.6, 4.3),
                          (0.0, 3.6, 3.2, 4.0), (1.4, 3.0, 2.6, 3.5), (2.6, 2.3, 1.9, 2.9), (3.8, 1.75, 1.35, 2.4),
                          (5.0, 1.3, 1.0, 2.0), (6.0, 0.95, 0.72, 1.8), (6.6, 0.45, 0.4, 1.7)):
        anel = []
        for k in range(24):
            a = k * math.tau / 24
            ca, sa = math.cos(a), math.sin(a)
            x = hw * math.copysign(abs(ca) ** 0.8, ca)
            y = yc + hh * math.copysign(abs(sa) ** 0.8, sa) * (0.75 if sa < 0 else 1.0)
            p = V((x, y, z))
            # a crista do alto, as arcadas sobre as órbitas e as maçãs
            p.y += 0.45 * math.exp(-(x / 0.5) ** 2) * (1.0 if sa > 0 else 0.0) * O.suave(2.0, -4.0, z)
            for sx in (-1, 1):
                for cc, rr, f in (((sx * 2.2, 5.7, 1.5), 1.1, 0.75), ((sx * 3.1, 3.0, 0.6), 0.9, 0.45),
                                  ((sx * 2.9, 3.6, -1.4), 1.3, 0.35)):
                    d = (p - V(cc)).length
                    p += V((sx * 0.4, 0.6, 0.2)).normalized() * f * math.exp(-(d / rr) ** 2)
            anel.append(p)
        aneis.append(anel)
    O.aneis(no, aneis, "pecas", fn)
    O.ruido_vertices(no, 0.08, 0.5, sem)
    corpo = no.bm.copy()
    # as órbitas e as narinas: o furo de verdade na caixa, onde o raio de fora bate nela, e o fundo escuro lá dentro
    furos = []
    for sx in (-1, 1):
        for alvo, r in (((sx * 2.0, 4.9, 1.9), 1.0), ((sx * 0.45, 3.0, 5.6), 0.3)):
            de = V(alvo) + V((sx * 4.0, 2.0, 1.2))
            achou = O.superficie(corpo, de, V(alvo) - de)
            if achou:
                furos.append((achou[0], achou[1], r))
    corpo.free()
    no.bm.faces.ensure_lookup_table()
    tirar = [f for f in no.bm.faces if any((f.calc_center_median() - p).length < r for p, _, r in furos)]
    bmesh.ops.delete(no.bm, geom=tirar, context="FACES")
    for p, nr, r in furos:
        O.bolha(no, p - nr * r * 0.95, (r * 1.05, r * 0.95, r * 1.05), "pecas", escuro, sub=2 if r > 0.5 else 1,
                ruido=0.1, sem=sem + 3)
    # os dentes de cima e as presas
    for sx in (-1, 1):
        for i in range(0, 7, 2 if sx > 0 else 1):
            z = 1.4 + i * 0.75
            hw = 2.9 - i * 0.28
            b = V((sx * hw * 0.82, 1.9 - i * 0.05, z))
            O.tubo(no, [b + V((0, 0.4, 0)), b, b + V((0, -0.55 - 0.1 * (i % 2), 0.08))],
                   [0.2, 0.18, 0.08], "pecas", fn, lados=5, ponta=True, sem=sem + i)
        O.tubo(no, O.bezier((sx * 1.2, 1.9, 4.4), (sx * 1.5, 0.4, 5.2), (sx * 1.8, -0.6, 6.6), (sx * 2.3, -0.4, 7.9),
                            9), lambda u: 0.6 - 0.5 * u, "pecas", fn, lados=8, ponta=True, sem=sem + 11)
        # os chifres, com os anéis de crescimento
        O.tubo(no, O.bezier((sx * 2.3, 6.6, -2.6), (sx * 3.6, 8.6, -4.4), (sx * 5.4, 9.8, -6.0), (sx * 6.1, 9.0, -8.2),
                            16), lambda u: (0.95 - 0.85 * u) * (1.0 + 0.07 * math.sin(u * 40.0)), "pecas", fn,
               lados=10, ponta=True, sem=sem + 12)
    # o queixo, solto e um pouco aberto
    q = O.no("_queixo")
    for sx in (-1, 1):
        O.tubo(q, O.catmull([(sx * 3.0, 2.2, -2.6), (sx * 3.1, 1.1, 0.2), (sx * 2.4, 0.75, 3.4), (sx * 1.1, 0.65, 5.5),
                             (sx * 0.15, 0.7, 6.1)], 14), lambda u: 0.65 - 0.2 * u, "pecas", fn, lados=8,
               secao=(1.0, 0.45), cima=(sx, 0, 0), sem=sem + 20 + sx)
        for i in range(4):
            b = V((sx * (2.5 - i * 0.4), 1.2, 2.0 + i * 0.9))
            O.tubo(q, [b, b + V((0, 0.5, 0.05))], [0.16, 0.06], "pecas", fn, lados=5, ponta=True, sem=sem + 30 + i)
    O.juntar(no, q, Matrix.Translation((0.6, -0.9, 0.9)) @ Matrix.Rotation(R(14.0), 4, "X"))
    return no


def colosso():
    rng = random.Random(370)
    no = O.no("Marco")
    fn = _osso(1)
    # a coluna: as vértebras pela curva, maiores na frente; as do fim afundam na areia
    curva = O.catmull(ESPINHA, 400)
    comp = [0.0]
    for a, b in zip(curva, curva[1:]):
        comp.append(comp[-1] + (b - a).length)
    total = comp[-1]
    d, i, k = 0.4, 0, 0
    while d < total - 0.5:
        while comp[i + 1] < d:
            i += 1
        c = curva[i]
        tg = (curva[min(i + 1, len(curva) - 1)] - curva[max(i - 1, 0)]).normalized()
        f = d / total
        s = 1.05 - 0.6 * f
        if c.y > 0.4:
            _vertebra(no, c, tg, s, fn, alta=2.6 - 1.2 * f + 0.4 * math.sin(k * 1.7), sem=10 + k * 3)
        d += 1.45 * s + 0.22
        k += 1
    # as costelas: as da folha (i 1 a 5, as dos dois lados; a cada três, uma quebrada)
    pes = []
    for i in range(1, 6):
        p = ESPINHA[i]
        H = p[1]
        largo = H * 0.55 + 3.0
        for sd in (-1, 1):
            q = 1.0 if (i + sd) % 3 else 0.62
            pe = _costela(no, p, sd, H, largo, q, p[2], 0.62 - 0.03 * i, fn, rng, sem=100 + i * 10 + sd)
            if pe is not None and q == 1.0:
                pes.append(pe)
    # o pescoço caído: as vértebras soltas na areia entre o peito e o crânio
    for k, (x, z, ry) in enumerate(((1.2, 4.6, 30), (2.6, 3.2, -50), (-1.4, 3.0, 80), (0.4, 1.2, 10))):
        s = 0.95 - 0.05 * k
        t = O.no("_solta")
        _vertebra(t, V((0, 0, 0)), V((0, 0, 1)), s, fn, alta=1.8, sem=200 + k)
        O.juntar(no, t, Matrix.Translation((x, 0.35 * s, z)) @ _gira(rx=rng.uniform(-30, 30), ry=ry,
                                                                     rz=rng.uniform(60, 110)))
    # o crânio, caído de lado na frente: o ponto de leitura é o focinho
    cr = _cranio(300)
    O.juntar(no, cr, Matrix.Translation((2.5, -0.8, 9.0)) @ _gira(rx=-6.0, ry=25.0, rz=24.0))
    # a areia: as dunas da folha, os montes no pé das costelas e contra o crânio
    for k, (x, z, rr, h) in enumerate(DUNAS):
        O.monte(no, (x, 0.0, z), rr * 1.3, rr, h * 1.35, "pecas", _areia(k, h * 1.35),
                rumo=VENTO + rng.uniform(-15, 15), crista=0.3, aneis_n=6, lados=18, sem=370 + k)
    for k, pe in enumerate(pes):
        O.monte(no, (pe.x, 0.0, pe.z), 1.9, 1.4, 0.6, "pecas", _areia(k + 9, 0.6), rumo=VENTO, sem=380 + k, lados=12,
                aneis_n=4)
    for k, (x, z, rr, h) in enumerate(((-1.6, 8.0, 3.2, 1.2), (5.4, 5.6, 2.6, 0.9))):
        O.monte(no, (x, 0.0, z), rr, rr * 0.7, h, "pecas", _areia(k + 20, h), rumo=VENTO, sem=390 + k, lados=14,
                aneis_n=5)
    O.da_folha(no)
    O.sombrear([no], raios=24, dist=5.0, forca=0.75)
    return [no]


# ================================================================ o alagado: os monólitos meio afundados

GLIFO = L["glifo0"]  # (de dia apagado; de noite, a cor da noite da folha)
AFUNDA_MONOLITO = 3.5  # m: o anel afunda na lama (rascunhos_biomas.a_marco)


def _pedra_molhada(sem=0, aspero=0.85):
    """A pedra dos monólitos: o cinza-azulado com o gasto mais claro, o líquen em cima, a faixa de limo e o escuro
    molhado perto da água."""
    base, gasto, limo, lama = O.rgb(L["monolito"]), O.rgb(A["rocha"]), O.rgb(A["limo"]), O.rgb(A["lama"])
    off = V((sem * 7.7, sem * 1.3, sem * 2.9))

    def fn(co, nrm):
        n = noise.fractal(co * 0.45 + off, 0.8, 2.0, 3)
        c = O.mistura(base, gasto, O.suave(-0.1, 0.5, n))
        risco = noise.noise(V((co.x * 2.5, co.y * 0.25, co.z * 2.5)) + off)  # (os escorridos da chuva)
        c = O.mistura(c, base, 0.5 * O.suave(0.2, 0.6, risco))
        if nrm.y > 0.25:
            c = O.mistura(c, limo, 0.6 * O.suave(0.25, 0.8, nrm.y) * O.suave(-0.1, 0.4, noise.noise(co * 1.3 + off)))
        c = O.mistura(c, limo, 0.55 * O.suave(1.6, 0.4, co.y))
        c = O.mistura(c, lama, 0.75 * O.suave(0.5, -0.1, co.y))
        return (*c, aspero if co.y > 0.8 else 0.5)
    return fn


def _laje_de_pedra(no, w, d, h, y0, sem, perfil=None, lados=16, cortes=14):
    """A lâmina de pedra da folha (rascunhos_lugares.monolito): afina para cima e lasca no topo, com a quina gasta e o
    ruído da pedra. No próprio eixo: a base em `y0`, a face dos sinais em +z."""
    rng = random.Random(sem)
    perfil = perfil or ((0.0, 1.0, 1.0, 0.0), (0.5, 0.96, 0.95, 0.04), (0.85, 0.82, 0.85, 0.08),
                        (1.0, 0.5, 0.7, 0.28 * rng.choice((-1, 1))))

    def em(fy):
        for a, b in zip(perfil, perfil[1:]):
            if fy <= b[0]:
                t = (fy - a[0]) / (b[0] - a[0])
                return [x + (y - x) * t for x, y in zip(a[1:], b[1:])]
        return list(perfil[-1][1:])
    off = V((sem * 3.0, sem * 0.7, sem * 5.0))
    rings = []
    for j in range(cortes + 1):
        fy = j / cortes
        fw, fd, dx = em(fy)
        hw, hd = w * fw / 2, d * fd / 2
        anel = []
        for k in range(lados):
            a = k * math.tau / lados + math.pi / lados
            ca, sa = math.cos(a), math.sin(a)
            x = hw * math.copysign(abs(ca) ** 0.35, ca)
            z = hd * math.copysign(abs(sa) ** 0.35, sa)
            y = y0 + h * fy
            if j == cortes:  # (o topo lascado, torto)
                y += 0.35 * h / 12.0 * (rng.random() - 0.5) - 0.25 * x / max(hw, 0.1) * (1 if dx > 0 else -1)
            p = V((x + dx * w, y, z))
            nr = V((ca, 0.0, sa))
            p += nr * (0.07 * noise.fractal(p * 0.9 + off, 0.75, 2.0, 3) + 0.03 * noise.noise(
                V((p.x * 3.0, p.y * 0.3, p.z * 3.0)) + off))
            anel.append(p)
        rings.append(anel)
    O.aneis(no, rings, "pecas", _pedra_molhada(sem), tampa0=False)


def _sinais(no, alvo, quantos, w, y_de, y_ate, sem, minimo_y=0.45):
    """Os sinais entalhados na face +z do `alvo` (o bmesh da pedra, já no lugar): as barras e os traços onde o raio
    de fora bate na pedra, um pouco para fora dela."""
    rng = random.Random(sem)
    noite = rl.NOITE_COR[GLIFO]
    mat = O.material("noite_" + GLIFO.lstrip("#"), noite)
    fn = O.cor_fn(GLIFO, 0.6)
    for k in range(quantos):
        y = y_de + (y_ate - y_de) * k / max(1, quantos)
        if y < minimo_y:
            continue
        gw = w * rng.uniform(0.25, 0.5)
        x = rng.uniform(-0.18, 0.18) * w
        tracos = [(x, y, gw, 0.13)]
        if rng.random() < 0.6:
            tracos.append((x + gw * 0.55, y + 0.22, 0.14, 0.42))
        if rng.random() < 0.4:
            tracos.append((x - gw * 0.55, y - 0.2, 0.14, 0.3))
        for tx, ty, sw, sh in tracos:
            achou = O.superficie(alvo, (tx, ty, 6.0), (0.0, 0.0, -1.0))
            if not achou:
                continue
            p, nr = achou
            t = bmesh.new()
            bmesh.ops.create_cube(t, size=1.0)
            bmesh.ops.scale(t, vec=V((sw, sh, 0.05)), verts=t.verts)
            bmesh.ops.transform(t, matrix=Matrix.Translation(p + nr * 0.005) @ nr.to_track_quat("Z", "Y").to_matrix()
                                .to_4x4(), verts=t.verts)
            O.anexar(no, t, mat, fn, smooth=False)


def monolitos():
    rng = random.Random(24)  # (a mesma ordem da folha: a altura, a inclinação para fora e para o lado)
    no = O.no("Marco")
    for k in range(9):
        a = k * math.tau / 9 + 0.2
        c = V((math.cos(a) * 14.0, 0.0, math.sin(a) * 14.0))
        h = rng.uniform(10.0, 17.0)
        rx, rz = rng.uniform(-9, 6), rng.uniform(-5, 5)
        p = O.no("_pedra")
        _laje_de_pedra(p, 2.6, 1.1, h, -AFUNDA_MONOLITO, 60 + k)
        _sinais(p, p.bm.copy(), 5, 2.6, -AFUNDA_MONOLITO + h * 0.12, -AFUNDA_MONOLITO + h * 0.74, 60 + k)
        # a gola de lama e limo no pé, onde a pedra entra na água
        gola = []
        for j in range(13):
            t = j * math.tau / 12
            gola.append(V((math.cos(t) * 1.75, 0.05, math.sin(t) * 0.95)))
        O.tubo(p, gola, [0.32] * len(gola), "pecas", O.cor_fn(A["lama"], 0.5, gasto=A["limo"], gasto_escala=1.2,
                                                             sem=k), lados=5, secao=(1.0, 0.4), cima=(0, 1, 0))
        O.juntar(no, p, Matrix.Translation(c) @ _gira(ry=-math.degrees(a) - 90.0) @ _gira(rx=rx, rz=rz))
    # as pedras de passar em roda, meio na água
    for k in range(28):
        a = k * math.tau / 28
        O.bolha(no, (math.cos(a) * 9.0, 0.02, math.sin(a) * 9.0), (0.95, 0.32, 0.8), "pecas",
                _pedra_molhada(100 + k, 0.7), sub=1, ruido=0.25, sem=100 + k, achata_base=-0.15,
                rot=_gira(ry=-math.degrees(a)))
    # a pedra do meio, na ilha de lama: o ponto de leitura
    p = O.no("_meio")
    _laje_de_pedra(p, 3.6, 2.2, 1.6, -0.3, 99, perfil=((0.0, 1.0, 1.0, 0.0), (0.7, 0.97, 0.95, 0.0),
                                                     (1.0, 0.86, 0.8, 0.05)), cortes=5, lados=18)
    _sinais(p, p.bm.copy(), 2, 3.6, 0.35, 1.0, 99, minimo_y=0.2)
    O.juntar(no, p)
    O.da_folha(no)
    O.sombrear([no], raios=20, dist=4.0, forca=0.7)
    return [no]


# ================================================================ a floresta: a colmeia em torre

BARRO, BARRO2 = "#4d3b3d", "#3f3138"  # (o barro da folha, recolorido para a floresta em rascunhos_biomas.f_marco)
TOCA = L["toca"]  # (escura de dia; de noite, a brasa da folha)


def _barro(sem=0, cor=BARRO):
    base, gasto, musgo, pe = O.rgb(cor), O.rgb("#5e4a45"), O.rgb(Fl["musgo"]), O.rgb(Fl["mancha"])
    off = V((sem * 2.2, sem * 5.1, sem * 0.9))

    def fn(co, nrm):
        n = noise.fractal(co * 0.5 + off, 0.8, 2.0, 3)
        c = O.mistura(base, gasto, O.suave(-0.2, 0.5, n))
        if nrm.y > 0.15:  # o musgo no beiral de cada camada
            c = O.mistura(c, musgo, 0.8 * O.suave(0.15, 0.6, nrm.y) * O.suave(-0.3, 0.3, noise.noise(co * 0.8 + off)))
        c = O.mistura(c, pe, 0.6 * O.suave(1.5, 0.0, co.y))
        return (*c, 0.88)
    return fn


def _raio_torre(y, h, r0, sem):
    """O raio da torre da folha (rascunhos_lugares.c_colmeia), com as camadas de barro: cada uma sai num beiral e
    recolhe para cima."""
    f = max(0.0, min(1.0, y / h))
    r = r0 * (1 - 0.85 * f ** 1.3) * (1.0 + 0.12 * math.sin(f * 8 * 2.1 + sem))
    camada = (y / 1.35) % 1.0
    return r * (1.0 + 0.075 * (1.0 - camada) ** 2)


def _torre(no, c, h, r0, sem, cor, lados=18, passo=0.46):
    off = V((sem * 4.4, 0.0, sem * 1.1))
    n = max(4, int(h / passo))
    rings = []
    for j in range(n + 1):
        y = h * j / n
        r = _raio_torre(y, h, r0, sem)
        anel = []
        for k in range(lados):
            a = k * math.tau / lados
            d = V((math.cos(a), 0.0, math.sin(a)))
            rr = r * (1.0 + 0.06 * noise.noise(d * 2.0 + V((0, y * 0.25, 0)) + off))
            anel.append(V((c[0], y - (0.3 if j == 0 else 0.0), c[2])) + d * rr)
        rings.append(anel)
    rings.append([V((c[0], h + 0.25, c[2]))] * lados)
    O.aneis(no, rings[:-1], "pecas", _barro(sem, cor), tampa0=False)


def _toca(no, alvo, de, para, w, hh, sem):
    """A toca: o buraco fundo (escuro de dia, em brasa de noite) com a beira de barro em volta."""
    achou = O.superficie(alvo, de, V(para) - V(de))
    if not achou:
        return
    p, nr = achou
    base = nr.to_track_quat("Z", "Y").to_matrix()
    noite = rl.NOITE_COR[TOCA]
    O.bolha(no, p - nr * 0.22, (w * 0.5, hh * 0.5, 0.4), O.material("noite_" + TOCA.lstrip("#"), noite),
            O.cor_fn(TOCA, 0.95), sub=2 if w > 2.0 else 1, ruido=0.16, sem=sem, rot=base.to_4x4())
    # a beira de barro, torta e mais grossa em cima (o beiral), com o pé chato
    beira, raios = [], []
    for j in range(15):
        t = j * math.tau / 14
        r = 1.0 + 0.16 * noise.noise(V((math.cos(t) * 2.0, math.sin(t) * 2.0, sem * 0.37)))
        y = max(math.sin(t), -0.55)
        beira.append(p + base @ V((math.cos(t) * w * 0.6 * r, y * hh * 0.6 * r, 0.0)))
        raios.append(0.1 + 0.12 * (0.5 + 0.5 * math.sin(t)) * r)
    raios[-1] = raios[0]
    beira[-1] = beira[0]
    O.tubo(no, beira, raios, "pecas", _barro(sem), lados=5, cima=nr, sem=sem, ruido=0.04)


def colmeia():
    rng = random.Random(23)
    no = O.no("Marco")
    torre = O.no("_torre")
    _torre(torre, (0.0, 0.0, 0.0), 26.0, 6.2, 1, BARRO)
    corpo = torre.bm.copy()
    O.juntar(no, torre)
    # as tocas da folha: sete, subindo em volta
    for j in range(1, 8):
        y = 26.0 * j / 8
        a = j * 1.7
        d = V((math.cos(a), 0.0, -math.sin(a)))
        _toca(no, corpo, V((0.0, y, 0.0)) + d * 12.0, (0.0, y, 0.0), 1.5 - j * 0.1, 1.1 - j * 0.06, 400 + j)
    # as cinco trepadeiras em espiral, com as folhas
    folha = O.cor_fn(Fl["folha"], 0.7, gasto=Fl["musgo"], gasto_escala=1.5)
    cipo = O.cor_fn(Fl["musgo"], 0.8, gasto=Fl["tronco2"], gasto_escala=0.8)
    for v in range(5):
        pts = []
        for j in range(0, 37, 3):
            y = j * 0.66
            a = v * math.tau / 5 + j * 0.2
            r = _raio_torre(y, 26.0, 6.2, 1) * 1.04 + 0.22
            pts.append(V((math.cos(a) * r, y, math.sin(a) * r)))
        curva = O.catmull(pts, 26)
        O.tubo(no, curva, lambda u: 0.2 - 0.09 * u, "pecas", cipo, lados=5, sem=500 + v)
        for i in range(3, len(curva) - 2, 5):
            p = curva[i]
            fora = V((p.x, 0.0, p.z)).normalized()
            for s in (-1, 1):
                tgt = (curva[i + 1] - curva[i - 1]).normalized()
                ponta = p + fora * 0.5 + tgt * s * 0.9 + V((0, -0.25, 0))
                O.lamina(no, p + fora * 0.1, ponta, 0.42, 0.06, "pecas", folha, lados=4, sem=600 + v * 50 + i + s)
    # as três torres pequenas da folha
    for k, (x, z, h, r0) in enumerate(((-9.0, -4.0, 12.0, 3.0), (7.0, -8.0, 9.0, 2.4), (-6.0, 8.0, 7.0, 2.0))):
        _torre(no, (x, 0.0, z), h, r0, k + 5, BARRO2, lados=10, passo=0.75)
    # a boca no pé: o monte de barro com a entrada funda virada para fora (o ponto de leitura)
    bc = V((7.0, 0.0, 11.0))
    m = O.no("_boca")
    O.bolha(m, bc, (3.6, 2.4, 3.4), "pecas", _barro(52, BARRO2), sub=2, ruido=0.22, sem=52, achata_base=-0.2)
    monte = m.bm.copy()
    O.juntar(no, m)
    fora = V((bc.x, 0.0, bc.z)).normalized()
    _toca(no, monte, bc + fora * 8.0 + V((0, 0.9, 0)), bc + V((0, 0.9, 0)), 2.6, 1.9, 452)
    # os torrões espalhados
    for k in range(16):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(9, 19)
        O.bolha(no, (math.cos(a) * d, 0.0, math.sin(a) * d), (rng.uniform(0.4, 0.9),) * 3, "pecas",
                _barro(120 + k, BARRO2), sub=1, ruido=0.3, sem=120 + k, achata_base=0.0)
    corpo.free()
    monte.free()
    O.da_folha(no)
    O.sombrear([no], raios=20, dist=4.0, forca=0.7)
    return [no]


# ================================================================ o gelo: a garra que furou o lago

PC = V((10.0, 0.0, 12.0))  # o ponto de leitura da folha (rascunhos_biomas.g_marco)


def _gelo(sem=0, cor=G["gelo"]):
    return O.cor_fn(cor, 0.3, gasto=G["gelo2"], gasto_escala=0.7, poeira=G["neve"], poeira_forca=0.5, sem=sem)


def _neve(sem=0):
    return O.cor_fn(G["neve"], 0.75, gasto=G["neve2"], gasto_escala=0.25, sem=sem)


def _quitina(sem=0):
    base, claro, neve = O.rgb("#1d2438"), O.rgb("#34405e"), O.rgb(G["neve"])
    off = V((sem * 1.9, sem * 3.3, 0.0))

    def fn(co, nrm):
        c = O.mistura(base, claro, O.suave(-0.2, 0.5, noise.fractal(co * 1.2 + off, 0.8, 2.0, 2)))
        if nrm.y > 0.75:  # a geada só no que está bem de cima
            c = O.mistura(c, neve, 0.3 * O.suave(0.75, 1.0, nrm.y))
        return (*c, 0.9)  # (fosca: o céu claro do gelo, refletido, clareava a quitina)
    return fn


def garra():
    rng = random.Random(48)
    no = O.no("Marco")
    q = _quitina(1)
    # a pata que saiu do gelo: dois gomos e a unha virada para baixo
    pts = O.bezier((PC.x, -0.6, PC.z), (PC.x - 0.4, 3.2, PC.z - 0.3), (PC.x + 0.9, 6.0, PC.z + 0.4),
                   (PC.x + 2.7, 5.0, PC.z + 1.3), 20)

    def raio(u):
        junta = 1.0 - 0.2 * math.exp(-((u - 0.42) / 0.05) ** 2) - 0.16 * math.exp(-((u - 0.72) / 0.04) ** 2)
        gomo = 1.0 + 0.08 * math.sin(u * math.tau * 2.0)
        return (0.78 - 0.62 * u) * junta * gomo
    O.tubo(no, pts, raio, "pecas", q, lados=10, secao=(1.0, 0.82), ponta=True, ruido=0.03, sem=1)
    for i in range(3, 16, 3):  # os espinhos nas costas da pata
        p = pts[i]
        tg = (pts[i + 1] - pts[i - 1]).normalized()
        fora = tg.cross(V((0, 0, 1))).normalized()
        if fora.y < 0:
            fora = -fora
        r = raio(i / 19)
        O.tubo(no, [p + fora * r * 0.7, p + fora * (r + 0.45) - tg * 0.2], [0.13, 0.02], "pecas", q, lados=5,
               ponta=True, sem=10 + i)
    dedo = O.bezier(pts[11], (PC.x - 1.0, 4.8, PC.z), (PC.x - 1.9, 3.9, PC.z + 0.5), (PC.x - 1.7, 2.7, PC.z + 0.9), 12)
    O.tubo(no, dedo, lambda u: 0.36 - 0.3 * u, "pecas", q, lados=8, ponta=True, sem=2)
    # as placas de gelo quebradas em volta do furo, levantadas para fora
    for k in range(8):
        a = k * math.tau / 8 + rng.uniform(-0.2, 0.2)
        d = rng.uniform(2.3, 3.0)
        c = PC + V((math.cos(a) * d, 0.12, math.sin(a) * d))
        inclina = rng.uniform(18, 42)
        rot = _gira(ry=-math.degrees(a) + 90.0) @ _gira(rx=-inclina)
        O.laje(no, c, rng.uniform(0.8, 1.2), 0.28, "pecas", _gelo(700 + k, G["gelo"] if k % 2 else G["gelo2"]),
               rot=rot, sem=700 + k)
    for k in range(10):  # os cacos pequenos
        a = rng.uniform(0, math.tau)
        d = rng.uniform(3.2, 5.0)
        O.laje(no, PC + V((math.cos(a) * d, 0.05, math.sin(a) * d)), rng.uniform(0.25, 0.45), 0.12, "pecas",
               _gelo(720 + k), lados=5, rot=_gira(rx=rng.uniform(-20, 20), ry=rng.uniform(0, 360)), sem=720 + k)
    # a beira do lago: os montes de neve e as lâminas de gelo empurradas para cima
    for k in range(20):
        a = k * math.tau / 20 + rng.uniform(-0.08, 0.08)
        x, z = math.cos(a) * 19.8, math.sin(a) * 19.8
        O.monte(no, (x, 0.0, z), rng.uniform(2.6, 3.6), rng.uniform(1.8, 2.4), rng.uniform(0.9, 1.4), "pecas",
                _neve(800 + k), rumo=-math.degrees(a), crista=0.15, lados=10, aneis_n=3, sem=800 + k)
        b = V((math.cos(a) * 18.4, 0.0, math.sin(a) * 18.4))
        if k % 3 == 0 and (b - PC).length > 7.0:
            for j in range(3):
                h = rng.uniform(4.0, 9.0) * (1.0 if j == 0 else rng.uniform(0.35, 0.6))
                pe = b + V((rng.uniform(-1.2, 1.2), -0.3, rng.uniform(-1.2, 1.2)))
                topo = pe + V((rng.uniform(-1.4, 1.4) - math.cos(a) * h * 0.15, h,
                               rng.uniform(-1.4, 1.4) - math.sin(a) * h * 0.15))
                O.lamina(no, pe, topo, 0.75 + h * 0.06, 0.55 + h * 0.04, "pecas",
                         _gelo(900 + k * 3 + j, G["gelo"] if j % 2 else G["gelo2"]), lados=6, sem=900 + k * 3 + j)
    O.da_folha(no)
    O.sombrear([no], raios=20, dist=4.0, forca=0.65)
    return [no]


# ================================================================ a saída

MARCOS = {"deserto": colosso, "alagado": monolitos, "floresta": colmeia, "gelo": garra}


def main():
    so = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    # os quatro marcos do jogo agora são os em alta (relatório §238–§239: tools/ossada_alta.py e
    # tools/marcos_alta.py); estes, os do §236, só saem pedindo pelo nome e com --velho
    if "--velho" not in so:
        print("os marcos do jogo são os em alta (tools/ossada_alta.py, tools/marcos_alta.py); use -- --velho <bioma>")
        return
    so = [b for b in so if b != "--velho"]
    O.material("pecas")
    for bioma, fn in MARCOS.items():
        if so and bioma not in so:
            continue
        K.exportar_modelo("marco", fn, os.path.join(SAIDA, bioma), cores=True)


if __name__ == "__main__":
    main()
