#!/usr/bin/env python3
"""A boca de magma: a folha de três caminhos para a fila de pedras e o magma dela (relatório §323).

O que ele disse (2026-12-14), olhando o lugar "energia" (a boca de magma): "as colunas de basalto estao boas, mas as
pedras em fila saindo da coluna e o magma entre elas esta ruim". Hoje a fissura do lugar são as lajes levantadas dos
dois lados de uma linha de 33 m que passa pelas colunas, três bocas pequenas (cinco colunas baixas com um disco de
magma) e, no chão, uma faixa chapada de magma num rego de basalto (`tools/rascunhos_lugares.b_energia`).

As colunas, a boca de cima e as pedras soltas ficam (`achados_comuns.energia(lingua=False)`). Os três caminhos para
o resto:

- A, a costura de lava: a crosta inchada saindo do pé das colunas como uma cicatriz, partida no alto, com a lava viva
  na costura (as cascas boiando) e as rachaduras acesas descendo pelos lados; afina e apaga longe das colunas (a
  costura da folha da fissura da base, `fissura_alta.costura`, na linha da boca);
- B, os poços de lava: a lava corre embaixo, num tubo; um lombo baixo (o teto) sai das colunas pela linha de hoje e,
  onde o teto caiu, quatro poços redondos mostram a lava acesa com as cascas boiando (a fenda da base, a primeira
  ideia do B, saiu escura e igual à da base);
- C, a língua de lava: sem linha nenhuma. A lava transborda da boca de cima, desce entre as colunas e escorre numa
  língua de uns 10 m (o canal aceso no meio com as cascas, as beiras de crosta, a frente redonda que racha acesa);
  do outro lado, duas línguas velhas, frias, de cordas de lava.

A folha é na floresta e no deserto, de cima, de onde a câmera do jogo olha (atrás da sonda), de perto e de noite.

Uso (Blender em segundo plano): `Blender --background --python tools/boca_magma_alta.py -- [A B C] [folha]`
  → tools/capturas/boca_magma/<caminho>_<vista>.png e tools/capturas/boca_magma/folha.png
"""
import math
import os
import random
import subprocess
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402
from mathutils import Vector, noise  # noqa: E402

import achados_alta as AA  # noqa: E402
import achados_comuns as C  # noqa: E402
import fissura_alta as F  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import lingua_lava as LL  # noqa: E402

V = Vector
G = F.G
NADA = F.NADA
RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "boca_magma")

# a lava acesa de dia também (no jogo o magma é `luz_*`, que brilha sempre)
# (a 9, a da folha da fissura, a lava aberta saía branca)
F.BRILHO.update({C.MAGMA: 3.0, C.MAGMA2: 4.0, F.BRASA: 2.2, F.BRASA_FRACA: 1.4})

# a noite dos dois biomas da folha
for _b in ("floresta", "deserto"):
    KA.AMBIENTES[_b + "_noite"] = dict(KA.AMBIENTES[_b], ceu=(0.03, 0.035, 0.07), ceu_forca=1.0,
                                       sol=(0.55, 0.65, 1.0), sol_forca=0.3, sol_alto=40.0, exposicao=0.9)

# ================================================================ a linha da fissura (no jogo: x, z)

# a mesma direção da fissura de hoje (a folha antiga em +z: (-17, -7) ... (16, 5.2)), mais curta e torta
PONTOS = [(-14.0, 5.8), (-10.5, 4.3), (-7.0, 2.3), (-3.5, 1.2), (0.0, 0.0), (3.5, -1.4), (7.0, -3.3), (10.0, -4.0),
          (13.0, -4.9)]


def _linha(pontos):
    F.PONTOS = pontos
    F.LINHA = O.catmull([V((x, 0.0, z)) for x, z in pontos], F.N)
    comp = [0.0]
    for i in range(1, F.N):
        comp.append(comp[-1] + (F.LINHA[i] - F.LINHA[i - 1]).length)
    F.U = [c / comp[-1] for c in comp]
    F.TG = [(F.LINHA[min(F.N - 1, i + 1)] - F.LINHA[max(0, i - 1)]).normalized() for i in range(F.N)]
    F.NR = [V((-t.z, 0.0, t.x)) for t in F.TG]
    F.XS = [p.x for p in F.LINHA]


def afina_boca(u):
    """0 dentro das colunas e nas pontas; a fissura é mais larga onde sai do pé das colunas."""
    p = F.em(u)[0]
    d = math.hypot(p.x, p.z)
    return (1.0 - O.suave(3.5, 14.0, d)) ** 0.8 * O.suave(1.6, 3.3, d)


_linha(PONTOS)
F.afina = afina_boca
_lona = F.lona


def _lona_quente(no, grade, mat, fn=NADA, quer=None, smooth=True):
    """(a lava aberta com a cor de baixo escura: com a branca dos vértices, o brilho saía branco)"""
    _lona(no, grade, mat, F.QUENTE if mat == F.BRASA else fn, quer, smooth)


F.lona = _lona_quente
F.degelo = lambda *a, **k: None  # (sem o gelo derretido: a boca de magma fica no deserto, na floresta e no alagado)


def juntar(m, outro):
    m.partes += outro.partes
    m.mascara.update(outro.mascara)


# ================================================================ A, a costura da fissura da base

def costura(bioma):
    m = C.energia(bioma, lingua=False)
    c, vap = F.costura()
    juntar(m, c)
    return m, vap, [V((p.x, 0.5, p.z)) for p in (F.em(0.3)[0], F.em(0.72)[0], F.em(0.85)[0])]


# ================================================================ B, os poços de lava

# (u na linha, o raio) de cada poço: a lava corre embaixo, num tubo, e aparece onde o teto caiu
POCOS = [(0.25, 0.75), (0.36, 0.9), (0.68, 1.0), (0.79, 0.75)]
TUBO_H = 0.55  # m: o lombo do teto do tubo onde ele é mais alto
FUNDO = 0.2  # m: o quanto o lombo afunda dentro do poço (raso: a lava aparece de longe, da câmera do jogo)


def largura_tubo(u):
    return 0.7 + 1.3 * F.afina(u)


def alto_tubo(d, u):
    w = largura_tubo(u)
    return TUBO_H * F.afina(u) ** 0.7 * max(0.0, 1.0 - (d / w) ** 2) ** 1.4


def _pocos():
    return [(F.em(u)[0], r, u) for u, r in POCOS]


def afunda(x, z):
    """O quanto o lombo afunda em (x, z): a boca de cada poço."""
    a = 0.0
    for p, r, _ in _pocos():
        d = math.hypot(x - p.x, z - p.z)
        a = max(a, FUNDO * (1.0 - O.suave(r * 0.75, r * 1.15, d)))
    return a


def masc_teto(co, nr):
    """O teto do tubo: a pedra escura e a queimada; a enferrujada só em volta das bocas."""
    n = noise.fractal(co * 0.5 + V((3.0, 3.0, 8.0)), 0.6, 2.0, 3)
    g = 0.0
    for p, r, _ in _pocos():
        g = max(g, 1.0 - O.suave(r * 1.0, r * 1.8, math.hypot(co.x - p.x, co.z - p.z)))
    g *= 0.85 * O.suave(-0.3, 0.2, noise.noise(co * 1.1 + V((5.0, 2.0, 2.0))))
    return (O.suave(-0.15, 0.35, n), g, F._pe(co, -0.2, 0.25))


def pocos(bioma):
    m = C.energia(bioma, lingua=False)
    m.mascara[F.CROSTA] = masc_teto
    F.CUR.clear()
    teto = m.parte("Teto", subdiv=1, ruido=0.03, desbaste=0.5)
    cascas = m.parte("Cascas", subdiv=1, ruido=0.02, desbaste=0.5)
    luz = m.parte("Lava", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    # o teto do tubo: o lombo baixo pela linha, afundado nas bocas
    for s in (-1.0, 1.0):
        grade = []
        for i in range(F.N):
            u = F.U[i]
            w = largura_tubo(u)
            linha = []
            for k in range(12):
                d = (w + 0.3) * (1.0 - k / 11.0)
                q = F.LINHA[i] + F.NR[i] * (s * d)
                y = alto_tubo(d, u) - 0.12 * O.suave(w, w + 0.3, d) - afunda(q.x, q.z)
                y += 0.04 * F.afina(u) * noise.noise(V((u * 25.0, d * 1.5, s)))
                linha.append(G((q.x, y + F.chao(q.x, q.z), q.z)))
            grade.append(linha)
        F.lona(teto, grade, F.CROSTA, quer=F.CIMA)
    rng = random.Random(8100)
    vap, luzes = [], []
    for k, (p, r, u) in enumerate(_pocos()):
        topo = alto_tubo(0.0, u) + F.chao(p.x, p.z)
        lava_y = topo - FUNDO + 0.05
        # a beira quebrada da boca (o teto partido em volta) e a lava lá dentro, com as cascas
        AA.torno(teto, G((p.x, 0.0, p.z)), [(r * 1.2, topo - 0.05), (r * 1.05, topo + 0.05), (r * 0.92, topo + 0.03),
                                            (r * 0.82, lava_y - 0.02), (r * 0.7, lava_y - 0.1)], F.CROSTA,
                 8200 + k, lados=36, forma=0.22, recorte=lambda a, k=k: 0.5 * max(0.0, math.sin(a * 2.0 + k)) ** 4,
                 tampa=False)
        C.disco(luz, G((p.x, lava_y, p.z)), r * 0.86, F.BRASA, F.QUENTE, y=0.0, lados=24, sem=8300 + k)
        for j in range(rng.randint(3, 5)):
            a = rng.uniform(0, math.tau)
            q = p + V((math.cos(a), 0.0, math.sin(a))) * r * rng.uniform(0.0, 0.5)
            O.laje(cascas, G((q.x, lava_y + 0.02, q.z)), r * rng.uniform(0.18, 0.32), 0.04, F.CROSTA, NADA, lados=6,
                   rot=KA.gira(ry=rng.uniform(0, 360)), sem=8400 + 10 * k + j, torto=0.35)
        # as lajes do teto que caíram na beira
        for j in range(3):
            a = rng.uniform(0, math.tau)
            q = p + V((math.cos(a), 0.0, math.sin(a))) * r * rng.uniform(1.25, 1.7)
            F.lajota(cascas, F.CROSTA, V((q.x, alto_tubo(F.perto_linha(q.x, q.z)[0], u) + F.chao(q.x, q.z) + 0.05,
                                          q.z)), rng.uniform(0.25, 0.45), 0.12, rng.uniform(15, 35),
                     (p - q).normalized(), rng.uniform(0, 360), 8500 + 10 * k + j, lados=5)
        vap.append((V((p.x, topo + 1.4, p.z)), 0.45 + 0.3 * r, 1.6))
        luzes.append(V((p.x, topo + 0.3, p.z)))
    # as rachaduras finas e mornas no alto do teto, entre os poços
    for k in range(14):
        u0 = rng.uniform(0.14, 0.86)
        if F.afina(u0) < 0.25:
            continue
        s = rng.choice((-1.0, 1.0))
        pts = []
        for j in range(8):
            u = u0 + 0.012 * j * rng.uniform(0.6, 1.0)
            pp, tg, nr = F.em(u)
            d = abs(0.05 * s + 0.25 * j / 7.0 * s + rng.uniform(-0.05, 0.05))
            q = pp + nr * s * d
            pts.append(G((q.x, alto_tubo(d, u) - afunda(q.x, q.z) + F.chao(q.x, q.z) + 0.006, q.z)))
        O.tubo(luz, pts, lambda t: 0.014 * (1.0 - 0.5 * t) + 0.005, F.BRASA_FRACA, F.QUENTE, lados=4,
               secao=(0.3, 1.0), cima=(0.0, 1.0, 0.0))
    return m, vap, luzes


# ================================================================ C, a língua de lava (tools/lingua_lava.py, a do jogo)

def lingua(bioma):
    LL.CHAO[0] = F.chao
    m = C.energia(bioma, lingua=False)
    vap, luzes = LL.montar(m)
    return m, vap, luzes


# ================================================================ a folha

CAMINHOS = {
    "A": ("A costura de lava", "a crosta inchada sai do pé das colunas como uma cicatriz, partida no alto, com a lava "
          "viva na costura e as rachaduras acesas pelos lados; afina e apaga longe das colunas", costura),
    "B": ("Os poços de lava", "a lava corre embaixo, num tubo: um lombo baixo sai das colunas e, onde o teto caiu, "
          "quatro poços redondos com a lava acesa e as cascas boiando; de noite, uma fila de brasas", pocos),
    "C": ("A língua de lava", "sem linha: a lava transborda da boca de cima, desce entre as colunas e escorre numa "
          "língua de 10 m com o canal aceso e a frente rachada; do outro lado, línguas velhas e frias", lingua),
}
# as vistas (no jogo: de, para, lente); "jogo" é a câmera atrás da sonda, olhando para a boca
_ps = V((4.0, 0.0, -9.0))
_ol = (V((0.0, 0.0, 0.0)) - _ps).normalized()
VISTAS = {
    "geral": ("floresta", (7.0, 15.0, -21.0), (0.5, 0.0, -0.5), 26.0),
    "jogo": ("floresta", tuple(_ps - _ol * 6.8 + V((0.0, 3.3, 0.0))), (0.4, 1.2, 0.0), 22.0),
    "perto": ("deserto", (8.2, 2.4, -7.6), (3.8, 0.2, -1.8), 26.0),
    "noite": ("floresta_noite", (6.0, 9.5, -15.0), (1.0, 0.0, -1.0), 26.0),
}
ROTULOS = {"geral": "de cima", "jogo": "da câmera do jogo", "perto": "de perto (deserto)", "noite": "de noite"}


def montar(chave, amb_nome):
    bioma = amb_nome.split("_")[0]
    marco, vap, luzes = CAMINHOS[chave][2](bioma)
    KA.RELEVO_EXTRA = F.extra
    KA.RELEVO_RAIO = 16.0
    amb = KA.AMBIENTES[amb_nome]
    densas, _ = KA.preparar(marco, False)
    sc = KA._cena_base(amb)
    KA._chao(amb)
    mats = []
    for nome in K.MATS:
        if KA._ehpele(nome):
            mats.append(KA.material_pele(nome, amb["chao_cor"]))
        else:
            mats.append(KA.material_vertices(nome, 0.0))
    for nome, t in densas:
        bmesh_transform(t)
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)
        t.free()
        for mt in mats:
            me.materials.append(mt)
        sc.collection.objects.link(bpy.data.objects.new(nome, me))
    sp, rumo = marco.sonda
    KA._sonda(sp, rumo)
    F.vapores(vap, 0.5 if amb_nome.endswith("noite") else 0.35)
    if amb_nome.endswith("noite"):  # a luz da lava na cena
        for k, p in enumerate(luzes + [V((0.0, 2.6, 0.0))]):
            lz = bpy.data.lights.new("lava%d" % k, "POINT")
            lz.energy = 700.0
            lz.color = (1.0, 0.45, 0.15)
            lz.shadow_soft_size = 1.5
            ob = bpy.data.objects.new("lava%d" % k, lz)
            ob.location = K.G2B @ p
            sc.collection.objects.link(ob)
    return sc


def bmesh_transform(t):
    import bmesh
    bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)


def fotografar(chave):
    os.makedirs(SAIDA, exist_ok=True)
    feitas = {}
    for vista, (amb, de, para, lente) in VISTAS.items():
        F.CUR.clear()
        if amb not in feitas:
            feitas.clear()
            feitas[amb] = montar(chave, amb)
        sc = feitas[amb]
        KA._camera(sc, V(de), V(para), lente)
        sc.render.filepath = os.path.join(SAIDA, "%s_%s.png" % (chave, vista))
        bpy.ops.render.render(write_still=True)
        print("FOTO", sc.render.filepath)


def folha():
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 480, 270
    h = ["<html><head><meta charset='utf-8'></head><body style='margin:0;background:#16191e;"
         "font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:22px;letter-spacing:1px'>A BOCA DE MAGMA · a fissura em três "
         "caminhos <span style='font-size:14px;color:#9aa'>(Cycles, texturas CC0; as colunas, a boca de cima e as "
         "pedras soltas ficam; a sonda dá a escala)</span></div>",
         "<div style='padding:8px 18px 0'><b style='font-size:19px;color:#9aa'>Hoje · no jogo</b> <span "
         "style='color:#b8b2a6'>— as lajes em fila dos dois lados da linha, as bocas pequenas e a faixa de magma "
         "chapada no chão</span></div><div style='display:flex;gap:6px;padding:6px 18px'>"]
    for arq, r in (("01_deserto_energia_dia.png", "de cima (deserto)"), ("02_floresta_energia_noite.png", "de noite")):
        h.append("<div style='position:relative'><img src='file://%s/tools/capturas/lugares/%s' style='width:%dpx;"
                 "height:%dpx;display:block;border-radius:4px;object-fit:cover'><div style='position:absolute;"
                 "left:8px;bottom:6px;font-size:13px;color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>"
                 % (RAIZ, arq, L, A, r))
    h.append("</div>")
    for k, (nome, txt, _) in CAMINHOS.items():
        h.append("<div style='padding:10px 18px 0'><b style='font-size:19px;color:#f0b47a'>%s · %s</b> "
                 "<span style='color:#b8b2a6'>— %s</span></div>" % (k, nome, txt))
        h.append("<div style='display:flex;gap:6px;padding:6px 18px'>")
        for v in VISTAS:
            h.append("<div style='position:relative'><img src='file://%s/%s_%s.png' style='width:%dpx;height:%dpx;"
                     "display:block;border-radius:4px'><div style='position:absolute;left:8px;bottom:6px;"
                     "font-size:13px;color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>"
                     % (SAIDA, k, v, L, A, ROTULOS[v]))
        h.append("</div>")
    h.append("</body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 4 * L + 54, 56 + (len(CAMINHOS) + 1) * (A + 46) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    KA.PELES.update(F.PELES_FOLHA)
    so = [a for a in args if a in CAMINHOS]
    if "folha" not in args or so:
        for chave in CAMINHOS:
            if so and chave not in so:
                continue
            fotografar(chave)
    folha()


if __name__ == "__main__":
    main()
