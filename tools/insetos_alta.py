#!/usr/bin/env python3
"""Os insetos em alta (relatório §255): o corredor e o alfa (o couraçado novo) em três caminhos, para a folha.

O pedido dele (§254): menos tipos, com acabamento bem feito no modelo e texturas que encaixam e causam um pouco mais
de temor. As seis espécies vão seguir o caminho escolhido; a folha começa pelo corredor, que é também a base do
couraçado (o macho alfa: o corredor maior e com mais placas).

- **A, a quitina de guerra:** o predador blindado. Quitina escura e molhada em placas sobrepostas e serrilhadas,
  as pontas cor de osso, as frestas e os olhos em brasa, as foices de louva-a-deus.
- **B, o couro e o osso:** o visceral. As placas de osso rachado sobre a carne escura e úmida com veias, o crânio de
  órbitas fundas e a boca de muitos dentes, o saco translúcido aceso no abdome, seis patas.
- **C, a crosta do planeta:** o bicho nascido das fendas. As lajes de rocha sobre um núcleo em brasa que brilha
  pelas juntas, os cristais de obsidiana nas costas e as foices de vidro preto, seis patas pesadas.

As peças são as do jogo (`tools/insetos.py`, `PECAS` do `enxame_no.gd`): o tórax, a cabeça, as mandíbulas, o abdome,
as patas em coxa e canela, o braço e a foice, cada uma no próprio espaço (a junta na origem, a frente em +Z, o alto
em +Y; os segmentos ao longo de +Z). A pose é a do jogo (`insetos.pose`, a mesma conta do C++), então o que a folha
mostra é o que o enxame pode mexer. As peles são as do kit em alta (`kit_alta.material_pele`: quatro texturas CC0
misturadas pela cor dos vértices), e o desbaste já é o do jogo (`ALVO`, uns 11 mil triângulos por bicho).

  blender -b --factory-startup -P tools/insetos_alta.py -- folha [rapido]
  -> tools/capturas/insetos_alta/folha.png
"""
import math
import os
import subprocess
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import kit_alta as KA  # noqa: E402

# a pose do jogo, do gerador antigo (o modo "biblioteca" não faz nada ao importar)
_argv = sys.argv
sys.argv = [_argv[0], "--", "biblioteca", os.path.join(AQUI, "capturas")]
import insetos as I  # noqa: E402
sys.argv = _argv

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RAPIDO = "rapido" in ARGS
RAIZ = os.path.dirname(AQUI)
SAIDA = os.path.join(AQUI, "capturas", "insetos_alta")
V = Vector
R = math.radians

# ================================================================ as peles (só na folha, até a escolha)

KA.PELES.update({
    # A: a quitina escura em bandas, os riscos claros do gasto, as pontas de osso
    "alto_quitina": {"a": "dark_rock_02", "b": "tiger_rock", "c": "rock_boulder_cracked", "pe": "marble_rock_01",
                     "escala_a": 1.1, "escala_b": 0.8, "escala_c": 1.4, "escala_pe": 1.6,
                     "cor_a": "#3b2620", "cor_b": "#61301f", "cor_c": "#9c8366", "cor_pe": "#e2d3b2",
                     "contraste_a": 1.3, "contraste_b": 1.35, "contraste_c": 1.2, "contraste_pe": 1.0,
                     "aspero_escala": 0.4, "aspero_pe": 0.4},
    # B: a carne crua e a roxa, as veias (as raízes tingidas), o osso seco
    "alto_carne": {"a": "rust_coarse_01", "b": "brown_mud_03", "c": "roots", "pe": "worn_rock_natural_01",
                   "escala_a": 1.0, "escala_b": 0.9, "escala_c": 1.6, "escala_pe": 1.6,
                   "cor_a": "#7e2422", "cor_b": "#b86a5e", "cor_c": "#e2533c", "cor_pe": "#e9dfc9",
                   "contraste_a": 1.25, "contraste_b": 1.1, "contraste_c": 2.4, "contraste_pe": 1.0,
                   "aspero_escala": 0.32, "aspero_pe": 0.7},
    # C: a rocha da crosta, a escura, a fuligem em volta das juntas, a obsidiana dos cristais
    "alto_crosta": {"a": "rock_face", "b": "cliff_side", "c": "burned_ground_01", "pe": "dark_rock",
                    "escala_a": 0.9, "escala_b": 0.8, "escala_c": 1.2, "escala_pe": 1.4,
                    "cor_a": "#ab9883", "cor_b": "#807164", "cor_c": "#3a2a22", "cor_pe": "#1a181c",
                    "contraste_a": 1.3, "contraste_b": 1.3, "contraste_c": 1.1, "contraste_pe": 1.0,
                    "aspero_escala": 1.0, "aspero_pe": 0.1},
})
BRASA = "luz_ff5a14"  # (A: as frestas e os olhos)
OLHO_B = "luz_ffd88a"  # (B: os olhos no fundo das órbitas)
SACO_B = "transl_c8402c"  # (B: o saco aceso do abdome)
LAVA = "luz_ff6a1a"  # (C: o núcleo que brilha pelas juntas)
FORCA_LUZ = {BRASA: 9.0, OLHO_B: 7.0, LAVA: 3.2}
for _m in ("alto_quitina", "alto_carne", "alto_crosta", BRASA, OLHO_B, SACO_B, LAVA):
    O.material(_m)

# os triângulos de cada peça no jogo (o desbaste); as patas e os braços se desenham duas vezes
ALVO = {"torax": 2000, "abdomen": 2000, "cabeca": 1500, "mandibula_e": 280, "mandibula_d": 280, "braco": 300,
        "foice": 520, "coxa_0": 520, "canela_0": 460, "coxa_1": 520, "canela_1": 460, "coxa_2": 440, "canela_2": 400}
ALFA_MAIS = 1.3  # o alfa tem mais placas: mais triângulos


def limite(x):
    return max(0.0, min(1.0, x))


# ================================================================ a pintura

def pinta(r=0.0, g=0.0, a=0.0, rn=0.0, gn=0.0, esc=2.2, sem=0, topo=0.0):
    """A cor dos vértices das peles: R mistura a→b, G põe a c, A põe o pé; o B fica para a oclusão. `rn`/`gn`: o
    quanto o ruído mexe em R e G; `topo`: o G nas faces viradas para cima (o gasto)."""
    off = V((sem * 3.1, sem * 1.7, sem * 5.3))

    def fn(co, nr):
        n1 = noise.fractal(co * esc + off, 0.7, 2.0, 3)
        n2 = noise.fractal(co * esc * 1.7 + off + V((7.0, 3.0, 1.0)), 0.7, 2.0, 3)
        return (limite(r + rn * n1), limite(g + gn * n2 + topo * max(0.0, nr.y)), 1.0, a)
    return fn


def ponta_fn(base, topo, a0=0.0, a1=1.0, de=0.55, r=0.0, g=0.0, rn=0.3, sem=0):
    """A pintura que vira pé (o osso, a obsidiana) da `base` para o `topo`: o A sobe a partir de `de` do caminho."""
    b, t = V(base), V(topo)
    eixo = t - b
    L2 = max(1e-6, eixo.length_squared)
    fn0 = pinta(r=r, g=g, rn=rn, sem=sem)

    def fn(co, nr):
        c = fn0(co, nr)
        u = limite((co - b).dot(eixo) / L2)
        return (c[0], c[1], 1.0, a0 + (a1 - a0) * O.suave(de, 1.0, u))
    return fn


def luz_fn(co, nr):
    return (1.0, 1.0, 1.0, 1.0)


# ================================================================ as formas

def tubo(no_, pts, raios, mat, fn, n=10, lados=12, secao=(1.0, 1.0), cima=(0.0, 1.0, 0.0), ponta=False, ruido=0.0,
         sem=0, smooth=True):
    if isinstance(raios, (int, float)):
        raios = [float(raios)] * n
    O.tubo(no_, O.catmull([V(p) for p in pts], n), raios, mat, fn, lados=lados, secao=secao, cima=V(cima),
           ponta=ponta, ruido=ruido, ruido_escala=3.0, sem=sem, smooth=smooth)


def espinho(no_, base, topo, largura, mat, fn=None, lados=5, sem=0, de=0.35):
    O.lamina(no_, base, topo, largura, largura * 0.7, mat, fn or ponta_fn(base, topo, de=de, r=0.3, sem=sem),
             lados=lados, sem=sem, torto=0.2)


def olho(no_, c, r, mat):
    O.bolha(no_, c, (r, r, r), mat, luz_fn, sub=1, ruido=0.0)


def casca(no_, grade, eixo_y, esp, mat, fn, borda=0.5, smooth=True, liso_dentro=False):
    """A placa grossa pela grade de pontos (linhas ao longo do corpo, colunas ao redor): a face de fora, a de dentro
    (para o eixo do corpo, em y = `eixo_y`, ou `eixo_y(z)`, na mesma fatia z) e a beira, com as quinas vivas. A beira
    gasta: o G sobe `borda`."""
    t = bmesh.new()
    lay = t.verts.layers.float_color.new(O.COL)
    L, C = len(grade), len(grade[0])
    fora = [[t.verts.new(V(p)) for p in linha] for linha in grade]
    dentro = []
    for linha in grade:
        d = []
        for p in linha:
            p = V(p)
            ax = V((0.0, eixo_y(p.z) if callable(eixo_y) else eixo_y, p.z))
            r = (p - ax).length
            d.append(t.verts.new(ax + (p - ax) * max(0.05, 1.0 - esp / max(1e-4, r))))
        dentro.append(d)
    de_dentro = []
    for i in range(L - 1):
        for j in range(C - 1):
            t.faces.new((fora[i][j], fora[i + 1][j], fora[i + 1][j + 1], fora[i][j + 1]))
            de_dentro.append(t.faces.new((dentro[i][j], dentro[i][j + 1], dentro[i + 1][j + 1], dentro[i + 1][j])))
    for i in range(L - 1):  # as beiras dos lados (as colunas 0 e C-1)
        for j in (0, C - 1):
            t.faces.new((fora[i][j], dentro[i][j], dentro[i + 1][j], fora[i + 1][j]))
    for j in range(C - 1):  # a da frente e a de trás (as linhas 0 e L-1)
        for i in (0, L - 1):
            t.faces.new((fora[i][j], fora[i][j + 1], dentro[i][j + 1], dentro[i][j]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    t.normal_update()
    for e in t.edges:  # (a quina entre a face de fora, ou a de dentro, e a beira)
        if len(e.link_faces) == 2 and e.link_faces[0].normal.dot(e.link_faces[1].normal) < 0.5:
            e.smooth = False
    mi = K.M_IDX[O.material(mat)]
    for f in t.faces:
        f.material_index = mi
        f.smooth = smooth
    if liso_dentro:  # (a face de dentro quase não se vê: lisa, ela divide os vértices e custa a metade)
        for f in de_dentro:
            f.smooth = True
    for i in range(L):
        for j in range(C):
            na_beira = 1.0 if (i in (0, L - 1) or j in (0, C - 1)) else 0.0
            for v in (fora[i][j], dentro[i][j]):
                c = fn(v.co, v.normal)
                v[lay] = (c[0], limite(c[1] + borda * na_beira), c[2], c[3])
    no_.anexar(t)


def placa(no_, z0, z1, larg0, alt0, larg1, alt1, y, mat, fn, arco=200.0, esp=0.035, n=5, m=13, baixo=False, aba=0.0,
          torto=0.0, sem=0, gira=0.0, borda=0.5, smooth=True):
    """A placa em arco (o dorso; a barriga com `baixo`) de z0 a z1, com a seção elíptica de cada ponta, a borda de
    trás (z1) levantada `aba` metros, o contorno torto (`torto`, a pedra) e girada `gira` graus em volta do corpo."""
    grade = []
    off = V((sem * 2.3, sem * 5.1, 0.0))
    for i in range(n):
        t = i / (n - 1)
        z = z0 + (z1 - z0) * t
        lx = larg0 + (larg1 - larg0) * t
        ly = alt0 + (alt1 - alt0) * t
        lev = aba * t * t
        linha = []
        for k in range(m):
            th = R(gira - arco / 2.0 + arco * k / (m - 1))
            sx, sy = math.sin(th), math.cos(th)
            if baixo:
                sy = -sy
            f = 1.0 + torto * noise.noise(V((sx * 2.0, sy * 2.0, z * 3.0)) + off)
            yc = y(z) if callable(y) else y
            linha.append((lx * sx * f * (1.0 + lev / max(0.05, lx)), yc + (ly * f + lev) * sy, z))
        grade.append(linha)
    casca(no_, grade, y, esp, mat, fn, borda=borda, smooth=smooth)


def segmento(no_, L, r0, r1, mat, fn, arco=0.06, secao=(1.15, 0.8), lados=10, bojo=0.25, ponta=False, n=10, ruido=0.0,
             sem=0, smooth=True, desce=0.0):
    """O segmento de pata ao longo de +Z (de 0 a L), arqueado `arco`·L para cima (+Y, o lado do joelho), com o bojo
    do músculo perto da junta; `desce`: a ponta cai para -Y (o gancho da foice)."""
    def yz(u):
        return arco * L * math.sin(math.pi * u) - desce * L * u ** 3
    pts = [V((0.0, yz(u), L * u)) for u in (0.0, 0.25, 0.5, 0.75, 1.0)]

    def rf(u):
        return (r0 + (r1 - r0) * u) * (1.0 + bojo * math.sin(math.pi * min(1.0, u * 2.0)) * (1.0 - u))
    tubo(no_, pts, rf, mat, fn, n=n, lados=lados, secao=secao, ponta=ponta, ruido=ruido, sem=sem, smooth=smooth)
    return Seg(L, yz, rf, secao)


class Seg:
    """O eixo do segmento (`y(z)`) e o raio de cada ponto, para as mangas e os dentes."""

    def __init__(self, L, yz, rf, secao):
        self.L, self.yz, self.rf, self.secao = L, yz, rf, secao

    def y(self, z):
        return self.yz(limite(z / self.L))

    def ponto(self, u):
        return V((0.0, self.yz(u), self.L * u))

    def borda(self, u, d):
        """O ponto da superfície na direção `d` (só x e y contam) a `u` do caminho."""
        r = self.rf(u)
        dx, dy = d[0], d[1]
        n = math.hypot(dx, dy) or 1.0
        return self.ponto(u) + V((dx / n * r * self.secao[1], dy / n * r * self.secao[0], 0.0)) * 0.85


def manga(no_, seg, z0, z1, r0, r1, mat, fn, arco=230.0, esp=0.025, aba=0.02, sem=0, torto=0.0, lascada=False):
    """A placa que cobre o segmento `seg` por cima (a manga), de z0 a z1, seguindo o arco dele. `lascada`: a pedra
    de faces chapadas e contorno torto (o C)."""
    sc = seg.secao
    placa(no_, z0, z1, r0 * sc[1] * 1.12, r0 * sc[0] * 1.12, r1 * sc[1] * 1.12, r1 * sc[0] * 1.12, seg.y, mat, fn,
          arco=arco, esp=esp, n=3 if lascada else 4, m=6 if lascada else 7, aba=aba, torto=torto, sem=sem,
          gira=(sem * 37.0) % 60.0 if lascada else 0.0, smooth=not lascada)


def serra(no_, seg, n, comp, larg, mat, de=0.15, ate=0.9, para=(0.0, 1.0, 0.35), sem=0, fn=None):
    """`n` dentes saindo da superfície do segmento `seg` (de `de` a `ate` do caminho), apontando para `para`."""
    d = V(para).normalized()
    for k in range(n):
        u = de + (ate - de) * (k + 0.5) / n
        b = seg.borda(u, d)
        espinho(no_, b, b + d * comp * (1.0 - 0.35 * u), larg, mat, fn, sem=sem + k)


# ================================================================ o acabamento de cada peça

def ocluir(t, raios=12, dist=0.45, forca=0.85):
    """A oclusão no B da cor dos vértices das peles (cada peça sozinha: no jogo elas se mexem)."""
    arvore = BVHTree.FromBMesh(t)
    lay = t.verts.layers.float_color.get(O.COL)
    if lay is None:
        return
    dirs = O._hemisferio(raios)
    t.normal_update()
    for v in t.verts:
        if not v.link_faces or not K.MATS[v.link_faces[0].material_index].startswith("alto_"):
            continue
        nr = v.normal
        if nr.length < 1e-6:
            continue
        base = nr.to_track_quat("Z", "Y").to_matrix()
        o = v.co + nr * 0.008
        tapa = 0.0
        for d in dirs:
            hit = arvore.ray_cast(o, base @ d, dist)
            if hit[0] is not None:
                tapa += 1.0 - 0.6 * hit[3] / dist
        c = v[lay]
        v[lay] = (c[0], c[1], 1.0 - forca * tapa / len(dirs), c[3])


def acabar(no_, alvo):
    """A peça em triângulos, com a oclusão (o desbaste só se passar muito do `alvo`: ele come os espinhos primeiro)."""
    d = no_.bm
    no_.bm = None
    bmesh.ops.triangulate(d, faces=d.faces)
    if alvo and len(d.faces) > alvo * 1.25:
        print("  (desbaste de %s: %d -> %d)" % (no_.nome, len(d.faces), alvo))
        d2 = KA.leve(d, alvo / len(d.faces))
        d.free()
        d = d2
    ocluir(d)
    return d


# ================================================================ o esqueleto (o do jogo, `esqueletos.json`)

def esqueleto(pares, perna=1.0):
    """O esqueleto do jogo (`esqueletos.json`), com as patas `perna` vezes o comprimento (as de hoje, com 1,3 + 2,0,
    deixam os joelhos a 2,4 m e o bicho com cara de aranha; com 0,8, a 1,9 m: o bicho de guerra, mais baixo)."""
    esq = {"escala": 1.0, "altura": 1.0, "raio": 0.72, "voa": False, "cabeca": [0.0, 0.08, 0.5],
           "abdomen": [0.0, 0.02, -0.46], "mandibulas": [[0.13, -0.06, 0.82], [-0.13, -0.06, 0.82]],
           "bracos": {"ombro": [0.19, 0.06, 0.4], "l1": 0.62, "l2": 1.2, "guarda": [0.3, 0.25, 1.2],
                      "golpe": [0.15, -0.95, 1.7], "erguida": [0.55, 1.2, 0.75], "polo": [0.45, 1.0, -0.5]}}
    if pares == 2:  # (o de hoje: duas patas de cada lado e as foices)
        esq["pernas"] = [
            {"par": 0, "quadril": [0.27, -0.04, 0.16], "l1": 1.3 * perna, "l2": 2.0 * perna, "pe": [1.3, -1.0, 1.05],
             "polo": [0.3, 1.0, 0.1]},
            {"par": 1, "quadril": [0.26, -0.04, -0.26], "l1": 1.35 * perna, "l2": 2.1 * perna, "pe": [1.35, -1.0, -1.25],
             "polo": [0.3, 1.0, -0.15]}]
    else:
        esq["pernas"] = [
            {"par": 0, "quadril": [0.25, -0.04, 0.26], "l1": 1.2 * perna, "l2": 1.9 * perna, "pe": [1.2, -1.0, 1.25],
             "polo": [0.3, 1.0, 0.15]},
            {"par": 1, "quadril": [0.28, -0.04, -0.02], "l1": 1.3 * perna, "l2": 2.0 * perna, "pe": [1.5, -1.0, 0.0],
             "polo": [0.3, 1.0, 0.0]},
            {"par": 2, "quadril": [0.25, -0.04, -0.3], "l1": 1.3 * perna, "l2": 2.05 * perna, "pe": [1.3, -1.0, -1.35],
             "polo": [0.3, 1.0, -0.15]}]
    return esq


def fresta(no_, z0, z1, lx, ly, y, mat, arco=150.0):
    """A brasa que vaza da fresta entre duas placas, só em cima (o arco): a faixa de z0 a z1, deitada sobre a placa
    de trás logo atrás da beira levantada da da frente (lx, ly: o raio de fora da placa de trás ali)."""
    placa(no_, z0, z1, lx + 0.012, ly + 0.012, lx + 0.012, ly + 0.012, y, mat, luz_fn, arco=arco, esp=0.015, n=2, m=13,
          borda=0.0)


# ================================================================ A, a quitina de guerra

def caminho_a(alfa):
    M = "alto_quitina"
    pc = {}
    g = 1.12 if alfa else 1.0  # (o alfa: as placas maiores e mais grossas)
    nucleo = pinta(r=0.2, g=0.15, rn=0.4, gn=0.3)

    def casco(sem):  # a placa: as bandas da textura, o gasto claro em cima e nas beiras
        return pinta(r=0.55, rn=0.45, topo=0.35, sem=sem)
    # ---- o tórax: o núcleo, a gola alta atrás da cabeça, duas placas sobrepostas com a quilha serrilhada
    t = O.no("torax")
    tubo(t, [(0, -0.04, -0.5), (0, 0.0, -0.25), (0, 0.04, 0.05), (0, 0.05, 0.3), (0, 0.02, 0.5)],
         lambda u: 0.11 + 0.1 * math.sin(math.pi * u) ** 0.7, M, nucleo, lados=16, secao=(0.85, 1.15))
    # a gola (o escudo do pescoço): sobe atrás da cabeça e deixa o bicho corcunda
    placa(t, 0.56, 0.12, 0.27 * g, 0.24 * g, 0.36 * g, 0.36 * g, 0.04, M, casco(1), arco=220, esp=0.045 * g,
          aba=0.12 * g, sem=1, borda=0.6)
    fresta(t, 0.14, 0.07, 0.3 * g, 0.235 * g, 0.03, BRASA)
    for i, (z0, z1) in enumerate(((0.16, -0.2), (-0.16, -0.52))):
        placa(t, z0, z1, 0.3 * g, 0.24 * g, 0.29 * g, 0.22 * g, 0.03, M, casco(2 + i), arco=215, esp=0.04 * g,
              aba=0.05, sem=2 + i, borda=0.6)
        if i == 0:
            fresta(t, -0.18, -0.25, 0.3 * g, 0.235 * g, 0.03, BRASA)
    for k in range(5 if alfa else 4):  # a quilha: os espinhos do dorso, maiores na gola
        zz = 0.36 - k * 0.2
        h = (0.2 if k == 0 else 0.12) * g
        y0 = 0.04 + (0.38 if k == 0 else 0.25) * g
        espinho(t, (0, y0 - 0.02, zz), (0, y0 + h, zz - 0.12), 0.035 * g, M, sem=k)
    for s in (-1, 1):  # os espinhos da beira da gola, para os lados
        for k in range(3):
            a = R(70 + k * 22)
            b = V((s * math.sin(a) * 0.34 * g, 0.04 + math.cos(a) * 0.34 * g, 0.2 - k * 0.02))
            espinho(t, b, b + V((s * math.sin(a), math.cos(a), -0.6)).normalized() * 0.14 * g, 0.03, M, sem=10 + k)
    if alfa:  # as ombreiras do macho
        for s in (-1, 1):
            placa(t, 0.3, -0.3, 0.38, 0.32, 0.4, 0.3, 0.02, M, casco(9), arco=70, esp=0.05, aba=0.06, gira=s * 70.0,
                  sem=4 + s, borda=0.6)
            for k in range(3):
                espinho(t, (s * 0.4, 0.14, 0.2 - k * 0.2), (s * 0.58, 0.24, 0.1 - k * 0.2), 0.035, M, sem=20 + k)
    pc["torax"] = t
    # ---- a cabeça: a cunha comprida e chata, o elmo com a crista, seis olhos em brasa por baixo da aba
    c = O.no("cabeca")
    tubo(c, [(0, 0.0, -0.08), (0, 0.02, 0.18), (0, -0.02, 0.42), (0, -0.07, 0.62), (0, -0.1, 0.72)],
         lambda u: 0.19 * (1.0 - u) ** 0.55 + 0.03, M, nucleo, lados=16, secao=(0.62, 1.12), ponta=True)
    placa(c, 0.6, -0.12, 0.1 * g, 0.07 * g, 0.22 * g, 0.17 * g, 0.0, M, casco(5), arco=150, esp=0.035,
          aba=0.08 * g, sem=5, borda=0.6)
    for k in range(4):  # a crista serrilhada do elmo
        zz = 0.42 - k * 0.15
        espinho(c, (0, 0.06 + 0.04 * k, zz), (0, 0.15 + 0.05 * k, zz - 0.1), 0.025, M, sem=30 + k)
    for s in (-1, 1):
        for p, r in (((s * 0.175, -0.01, 0.34), 0.036), ((s * 0.14, -0.03, 0.46), 0.03), ((s * 0.19, 0.01, 0.22), 0.03)):
            olho(c, p, r, BRASA)
        a, b = (s * 0.11, 0.1, 0.0), (s * (0.34 if alfa else 0.26), 0.44 if alfa else 0.34, -0.42)
        tubo(c, [a, (s * 0.18, 0.26, -0.18), b], lambda u: 0.055 * (1.0 - u) + 0.006, M,
             ponta_fn(a, b, de=0.45, r=0.4), n=10, lados=8, cima=(0, 0, 1), ponta=True)
        for k in range(3):  # os palpos e os dentes da boca
            b = V((s * (0.03 + 0.025 * k), -0.12, 0.6 - 0.04 * k))
            espinho(c, b, b + V((s * 0.01, -0.1, 0.05)), 0.014, M, sem=40 + k)
    pc["cabeca"] = c
    # ---- as mandíbulas: os ganchos grandes, que se cruzam na frente, com os dentes de dentro
    for nome, s in (("mandibula_e", 1), ("mandibula_d", -1)):
        m = O.no(nome)
        pts = [(0, 0, 0), (s * 0.13, 0.0, 0.24), (s * 0.1, 0.0, 0.5), (-s * 0.12, 0.02, 0.72)]
        tubo(m, pts, lambda u: 0.085 * (1.0 - u) ** 0.8 + 0.008, M, ponta_fn(pts[0], pts[-1], de=0.45, r=0.45),
             n=14, lados=8, secao=(0.55, 1.0), ponta=True)
        cs = O.catmull([V(q) for q in pts], 10)
        for k in range(4):
            p = cs[2 + k * 2]
            espinho(m, p, p + V((-s * 0.08, -0.005, 0.04)), 0.016, M, sem=50 + k)
        pc[nome] = m
    # ---- o abdome: cinco bandas com as beiras levantadas e a brasa nas frestas, a barriga clara, o ferrão
    ab = O.no("abdomen")

    def raio_ab(z):
        u = limite(-z / 1.15)
        return 0.12 + 0.2 * math.sin(math.pi * min(1.0, u * 1.08)) ** 0.75, 0.06 + 0.1 * math.sin(math.pi * u)
    tubo(ab, [(0, 0.0, 0.04), (0, 0.06, -0.3), (0, 0.15, -0.7), (0, 0.13, -1.0), (0, 0.07, -1.16)],
         lambda u: 0.11 + 0.18 * math.sin(math.pi * min(1.0, u * 1.08)) ** 0.75, M, nucleo, lados=16,
         secao=(0.88, 1.05), ponta=True)
    for i in range(5):
        z0, z1 = 0.0 - i * 0.21, -0.27 - i * 0.21
        r0, y0 = raio_ab(z0)
        r1, y1 = raio_ab(z1)
        ym = (y0 + y1) / 2
        placa(ab, z0, z1, r0 * 1.12 * g, r0 * 1.0 * g, r1 * 1.18 * g, r1 * 1.06 * g, ym, M, casco(10 + i), arco=235,
              esp=0.035, aba=0.05, sem=10 + i, borda=0.6)
        placa(ab, z0, z1, r0 * 1.04, r0 * 0.95, r1 * 1.04, r1 * 0.95, ym, M, pinta(r=0.15, g=0.6, rn=0.3, sem=20 + i),
              arco=105, esp=0.025, baixo=True, sem=20 + i, borda=0.2)
        if i < 4:
            r2, y2 = raio_ab(z1)
            fresta(ab, z1 + 0.02, z1 - 0.045, r2 * 1.14 * g, r2 * 1.02 * g, (y2 + raio_ab(z1 - 0.21)[1]) / 2, BRASA,
                   arco=200)
        if alfa and i < 4:
            espinho(ab, (0, y1 + r1 * 1.0, (z0 + z1) / 2), (0, y1 + r1 * 1.0 + 0.14, (z0 + z1) / 2 - 0.12), 0.04, M,
                    sem=60 + i)
    espinho(ab, (0, 0.08, -1.1), (0, 0.24, -1.5), 0.05, M, de=0.2)
    pc["abdomen"] = ab
    # ---- as patas: a coxa grossa e blindada com o espigão do joelho, a canela em lâmina com a agulha de osso
    esq = esqueleto(2, perna=0.8)
    for perna in esq["pernas"]:
        par, l1, l2 = perna["par"], perna["l1"], perna["l2"]
        co = O.no("coxa_%d" % par)
        sg = segmento(co, l1, 0.105 * g, 0.075 * g, M, nucleo, arco=0.06, bojo=0.3)
        manga(co, sg, 0.03, l1 * 0.52, 0.125 * g, 0.1 * g, M, casco(par), aba=0.03)
        manga(co, sg, l1 * 0.48, l1 * 0.96, 0.1 * g, 0.08 * g, M, casco(par + 3), aba=0.03)
        b = sg.borda(0.92, (0, 1))
        espinho(co, b, b + V((0, 0.2 if alfa else 0.15, 0.08)), 0.04, M, de=0.3)
        serra(co, sg, 3, 0.1, 0.022, M, de=0.15, ate=0.75, para=(0, 1, -0.3), sem=par * 5)
        pc["coxa_%d" % par] = co
        ca = O.no("canela_%d" % par)
        sg = segmento(ca, l2, 0.085 * g, 0.006, M, ponta_fn((0, 0, 0), (0, 0, l2), de=0.7, r=0.4), arco=0.07,
                      secao=(1.6, 0.48), bojo=0.12, ponta=True, n=14)
        serra(ca, sg, 6, 0.09, 0.016, M, de=0.06, ate=0.62, para=(0, 0.7, 1.0), sem=par * 9)
        pc["canela_%d" % par] = ca
    # ---- a foice: o braço blindado e a lâmina larga com os dentes de dentro e o gume de osso
    br = O.no("braco")
    sg = segmento(br, 0.62, 0.085, 0.075, M, nucleo, arco=0.05)
    manga(br, sg, 0.03, 0.58, 0.095, 0.085, M, casco(8), aba=0.02)
    pc["braco"] = br
    fo = O.no("foice")
    sg = segmento(fo, 1.2, 0.1 * g, 0.008, M, ponta_fn((0, 0, 0), (0, -0.25, 1.2), de=0.55, r=0.4), arco=0.1,
                  secao=(2.1, 0.4), bojo=0.18, ponta=True, n=14, desce=0.26)
    serra(fo, sg, 8 if alfa else 6, 0.12, 0.022, M, de=0.08, ate=0.85, para=(0, -1.0, 0.35), sem=70)
    b = sg.borda(0.05, (0, 1))
    espinho(fo, b, b + V((0, 0.18, -0.16)), 0.035, M, sem=80)
    pc["foice"] = fo
    return pc, esq


# ================================================================ B, o couro e o osso

def caminho_b(alfa):
    M = "alto_carne"
    pc = {}
    g = 1.12 if alfa else 1.0
    carne = pinta(r=0.4, g=0.45, rn=0.6, gn=0.7, esc=2.4)  # (a carne crua, a roxa e as veias)
    veias = pinta(r=0.6, g=0.75, rn=0.5, gn=0.6, esc=3.0)

    def osso(sem):  # o osso seco; as manchas de carne por baixo nas beiras
        return pinta(r=0.3, g=0.0, a=1.0, rn=0.3, sem=sem)
    # ---- o tórax: a carne com veias à mostra, duas placas de osso rachado por cima, as costelas
    t = O.no("torax")
    tubo(t, [(0, -0.04, -0.5), (0, 0.0, -0.25), (0, 0.04, 0.05), (0, 0.05, 0.3), (0, 0.02, 0.5)],
         lambda u: 0.13 + 0.11 * math.sin(math.pi * u) ** 0.7, M, carne, lados=16, secao=(0.9, 1.1), ruido=0.015)
    for i, (z0, z1) in enumerate(((0.5, 0.08), (0.0, -0.42))):
        placa(t, z0, z1, 0.18 * g, 0.2 * g, 0.2 * g, 0.22 * g, 0.04, M, osso(i), arco=120, esp=0.04, aba=0.03,
              torto=0.1, sem=i, borda=0.0)
    for k in range(5):  # as costelas, dos lados
        z = 0.32 - k * 0.16
        for s_ in (-1, 1):
            pts = [(s_ * 0.06, 0.27, z), (s_ * 0.27, 0.17, z - 0.02), (s_ * 0.31, -0.05, z - 0.04), (s_ * 0.2, -0.2, z - 0.05)]
            tubo(t, pts, lambda u: 0.026 * (1.0 - 0.5 * u), M, osso(k), n=8, lados=6, cima=(0, 0, 1))
    for k in range(4 if alfa else 3):  # as vértebras do dorso
        O.bolha(t, (0, 0.27 * g, 0.4 - k * 0.26), (0.05, 0.05, 0.07), M, osso(k), sub=1, ruido=0.15)
        espinho(t, (0, 0.3 * g, 0.4 - k * 0.26), (0, (0.5 if alfa else 0.42) * g, 0.32 - k * 0.26), 0.035, M,
                osso(k), sem=30 + k)
    if alfa:
        for s_ in (-1, 1):
            placa(t, 0.45, -0.25, 0.34, 0.3, 0.36, 0.3, 0.0, M, osso(5), arco=70, esp=0.05, aba=0.05, gira=s_ * 62.0,
                  sem=5 + s_, torto=0.12, borda=0.0)
    pc["torax"] = t
    # ---- a cabeça: o crânio de osso por cima da carne, as órbitas fundas, a boca redonda de dentes em dois anéis
    c = O.no("cabeca")
    tubo(c, [(0, 0, -0.08), (0, 0.02, 0.2), (0, -0.02, 0.45), (0, -0.06, 0.6)],
         lambda u: 0.17 * (1.0 - u) ** 0.35 + 0.08, M, carne, lados=16, secao=(0.85, 1.05))
    placa(c, 0.5, -0.1, 0.17 * g, 0.16 * g, 0.22 * g, 0.21 * g, 0.02, M, osso(3), arco=190, esp=0.045, aba=0.05,
          torto=0.07, sem=3, borda=0.0)
    for s_ in (-1, 1):  # as órbitas: o buraco escuro no osso e o olho pequeno lá dentro
        O.bolha(c, (s_ * 0.11, 0.1, 0.36), (0.065, 0.055, 0.06), M, pinta(r=0.9, g=1.0), sub=2, ruido=0.1)
        olho(c, (s_ * 0.12, 0.11, 0.4), 0.026, OLHO_B)
        olho(c, (s_ * 0.17, 0.05, 0.3), 0.018, OLHO_B)
    for anel, (rr, n, comp) in enumerate(((0.1, 14, 0.08), (0.065, 10, 0.06))):  # a boca de lampreia
        for k in range(n):
            a = k * math.tau / n + anel * 0.2
            b = V((math.cos(a) * rr, -0.06 + math.sin(a) * rr * 0.85, 0.6 - anel * 0.05))
            espinho(c, b, b + V((-math.cos(a) * comp * 0.7, -math.sin(a) * comp * 0.6, comp * 0.6)), 0.014, M,
                    pinta(a=1.0, r=0.2), sem=k + anel * 20)
    O.bolha(c, (0, -0.06, 0.55), (0.09, 0.08, 0.04), M, pinta(r=0.9, g=1.0), sub=2, ruido=0.1)  # (a goela)
    if alfa:  # a coroa de chifres de osso
        for k in range(5):
            a = R(-60 + k * 30)
            b = V((math.sin(a) * 0.17, 0.18, -0.02 - 0.03 * abs(k - 2)))
            espinho(c, b, b + V((math.sin(a) * 0.13, 0.32, -0.2)), 0.04, M, osso(k), sem=40 + k)
    pc["cabeca"] = c
    for nome, s_ in (("mandibula_e", 1), ("mandibula_d", -1)):  # os ganchos de osso
        m = O.no(nome)
        pts = [(0, 0, 0), (s_ * 0.12, 0.0, 0.22), (s_ * 0.09, -0.02, 0.46), (-s_ * 0.08, -0.06, 0.64)]
        tubo(m, pts, lambda u: 0.06 * (1.0 - u) + 0.007, M, pinta(a=1.0, r=0.3), n=12, lados=8, secao=(0.7, 1.0),
             ponta=True)
        pc[nome] = m
    # ---- o abdome: a carne inchada de veias, as costelas e a espinha de osso, as pústulas acesas dos lados
    ab = O.no("abdomen")

    def raio_ab(u):
        return 0.12 + 0.22 * math.sin(math.pi * min(1.0, u * 1.05)) ** 0.7
    tubo(ab, [(0, 0.0, 0.04), (0, 0.06, -0.3), (0, 0.14, -0.7), (0, 0.12, -1.0), (0, 0.06, -1.16)],
         lambda u: raio_ab(u), M, veias, lados=18, secao=(0.95, 1.05), ponta=True, ruido=0.03, sem=4)
    for k in range(6):
        z = -0.3 - k * 0.13
        u = -z / 1.16
        rr = raio_ab(u) + 0.02
        yc = 0.06 + 0.09 * math.sin(math.pi * u)
        pts = [(math.cos(a) * rr * 1.05, yc + math.sin(a) * rr * 0.95, z) for a in
               (math.radians(d) for d in range(-200, 25, 25))]
        tubo(ab, pts, 0.022, M, osso(k), n=12, lados=6, cima=(0, 0, 1))
        O.bolha(ab, (0, yc + rr * 0.95 + 0.02, z), (0.05, 0.045, 0.055), M, osso(k), sub=1, ruido=0.12)
        if k < 5:
            for s_ in (-1, 1):  # as pústulas acesas entre as costelas
                a = R(-25)
                p = V((s_ * math.cos(a) * rr * 1.0, yc + math.sin(a) * rr * 0.9, z - 0.065))
                olho(ab, p, 0.04 if k in (1, 2, 3) else 0.03, OLHO_B)
    espinho(ab, (0, 0.08, -1.12), (0, 0.18, -1.42), 0.05, M, osso(9), de=0.2)
    pc["abdomen"] = ab
    # ---- as patas: a carne magra com as mangas de osso, os nós das juntas, a garra
    esq = esqueleto(2, perna=0.8)
    for perna in esq["pernas"]:
        par, l1, l2 = perna["par"], perna["l1"], perna["l2"]
        co = O.no("coxa_%d" % par)
        sg = segmento(co, l1, 0.075, 0.055, M, carne, arco=0.05, secao=(1.05, 0.9), bojo=0.3)
        manga(co, sg, 0.06, l1 * 0.45, 0.08, 0.07, M, osso(par), arco=260, esp=0.03, aba=0.01, torto=0.06)
        manga(co, sg, l1 * 0.55, l1 * 0.92, 0.07, 0.06, M, osso(par + 2), arco=260, esp=0.03, aba=0.01, torto=0.06)
        O.bolha(co, (0, sg.y(l1), l1), (0.08, 0.08, 0.08), M, osso(par), sub=2, ruido=0.15)
        pc["coxa_%d" % par] = co
        ca = O.no("canela_%d" % par)
        sg = segmento(ca, l2 * 0.82, 0.055, 0.035, M, carne, arco=0.04, secao=(1.05, 0.9))
        manga(ca, sg, 0.05, l2 * 0.5, 0.06, 0.048, M, osso(par + 4), arco=260, esp=0.025, torto=0.06)
        a, b = V((0, sg.y(l2 * 0.78), l2 * 0.78)), V((0, -0.12, l2))
        tubo(ca, [a, a.lerp(b, 0.5) + V((0, 0.04, 0)), b], lambda u: 0.045 * (1.0 - u) + 0.004, M,
             pinta(a=1.0, r=0.3), n=10, lados=8, ponta=True)
        pc["canela_%d" % par] = ca
    br = O.no("braco")
    sg = segmento(br, 0.62, 0.07, 0.06, M, carne, arco=0.05, secao=(1.05, 0.9))
    manga(br, sg, 0.05, 0.58, 0.075, 0.065, M, osso(7), arco=260, esp=0.03, torto=0.06)
    pc["braco"] = br
    fo = O.no("foice")  # o gancho de osso
    sg = segmento(fo, 1.2, 0.08 * g, 0.008, M, pinta(a=1.0, r=0.3), arco=0.12, secao=(1.7, 0.45), bojo=0.1,
                  ponta=True, n=14, desce=0.3)
    serra(fo, sg, 6, 0.1, 0.02, M, de=0.1, ate=0.8, para=(0, -1.0, 0.3), sem=70, fn=pinta(a=1.0))
    pc["foice"] = fo
    return pc, esq


# ================================================================ C, a crosta do planeta

def caminho_c(alfa):
    M = "alto_crosta"
    pc = {}
    g = 1.12 if alfa else 1.0
    vidro = pinta(a=1.0, r=0.2)

    def rocha(sem):
        return pinta(r=0.45, g=0.05, rn=0.6, gn=0.25, esc=1.8, sem=sem)
    # ---- o tórax: o núcleo em brasa e as lajes de rocha em mosaico por cima, com os cristais
    t = O.no("torax")
    tubo(t, [(0, -0.04, -0.5), (0, 0.0, -0.25), (0, 0.04, 0.05), (0, 0.05, 0.3), (0, 0.02, 0.5)],
         lambda u: 0.11 + 0.11 * math.sin(math.pi * u) ** 0.7, LAVA, luz_fn, lados=14, secao=(0.85, 1.1))
    for i in range(3):
        z0 = 0.52 - i * 0.34
        for s_ in (-1, 1):
            placa(t, z0, z0 - 0.31, 0.27 * g, 0.24 * g, 0.29 * g, 0.26 * g, 0.03, M, rocha(i + s_), arco=105, esp=0.06,
                  gira=s_ * 50.0, torto=0.18, sem=i * 2 + s_, borda=0.25, smooth=False)
        placa(t, z0, z0 - 0.31, 0.24, 0.21, 0.25, 0.22, 0.0, M, rocha(i + 9), arco=120, esp=0.05, baixo=True,
              torto=0.12, sem=i + 9, borda=0.25)
    for k in range(5 if alfa else 3):  # os cristais de obsidiana nas costas
        zz = 0.3 - k * (0.16 if alfa else 0.25)
        for s_ in ((-1, 1) if k % 2 == 0 else (0,)):
            b = V((s_ * 0.1, 0.27 * g, zz))
            espinho(t, b, b + V((s_ * 0.12, 0.3 + 0.08 * (k % 2), -0.12)) * g, 0.05 * g, M, vidro, lados=6, sem=k)
    if alfa:
        for s_ in (-1, 1):
            placa(t, 0.55, 0.0, 0.38, 0.32, 0.4, 0.34, 0.0, M, rocha(7), arco=70, esp=0.07, aba=0.04, gira=s_ * 70.0,
                  torto=0.15, sem=7 + s_, borda=0.25)
    pc["torax"] = t
    # ---- a cabeça: o elmo de rocha, as fendas dos olhos em brasa, os chifres de vidro
    c = O.no("cabeca")
    tubo(c, [(0, 0.0, -0.02), (0, 0.02, 0.22), (0, -0.04, 0.5)], 0.08, LAVA, luz_fn, lados=10)
    for k, (z0, z1, w0, w1) in enumerate(((0.36, -0.12, 0.17, 0.2), (0.62, 0.3, 0.11, 0.16))):
        placa(c, z0, z1, w0 * g, w0 * 0.95 * g, w1 * g, w1 * 0.95 * g, 0.0, M, rocha(k), arco=250, esp=0.06, torto=0.18,
              sem=k, borda=0.25, smooth=False)
        placa(c, z0, z1, w0 * 0.85, w0 * 0.7, w1 * 0.85, w1 * 0.7, -0.02, M, rocha(k + 4), arco=100, esp=0.05,
              baixo=True, torto=0.14, sem=k + 4, borda=0.25)
    for s_ in (-1, 1):
        tubo(c, [(s_ * 0.15, 0.04, 0.2), (s_ * 0.18, 0.06, 0.29), (s_ * 0.16, 0.03, 0.38)], 0.022, LAVA, luz_fn, n=6,
             lados=6, cima=(0, 1, 0))
        b = V((s_ * 0.12, 0.13, -0.02))
        espinho(c, b, b + V((s_ * 0.18, 0.34, -0.36)) * (1.25 if alfa else 1.0), 0.05, M, vidro, lados=6, sem=12)
    pc["cabeca"] = c
    for nome, s_ in (("mandibula_e", 1), ("mandibula_d", -1)):
        m = O.no(nome)
        espinho(m, V((0, 0, 0)), V((-s_ * 0.1, -0.04, 0.62)), 0.055, M, vidro, lados=6, sem=3)
        pc[nome] = m
    # ---- o abdome: as bandas de rocha com as juntas acesas e o cacho de cristais na ponta
    ab = O.no("abdomen")
    tubo(ab, [(0, 0, 0.04), (0, 0.05, -0.3), (0, 0.1, -0.7), (0, 0.1, -1.0), (0, 0.06, -1.15)],
         lambda u: 0.11 + 0.2 * math.sin(math.pi * min(1.0, u * 1.1)) ** 0.8, LAVA, luz_fn, lados=14, secao=(0.9, 1.05),
         ponta=True)
    for i in range(4):
        z0, z1 = -0.02 - i * 0.27, -0.26 - i * 0.27
        u0, u1 = limite(-z0 / 1.15), limite(-z1 / 1.15)
        r0 = 0.11 + 0.2 * math.sin(math.pi * min(1.0, u0 * 1.1)) ** 0.8
        r1 = 0.11 + 0.2 * math.sin(math.pi * min(1.0, u1 * 1.1)) ** 0.8
        y = 0.05 + 0.06 * math.sin(math.pi * (u0 + u1) / 2)
        for s_ in (-1, 1):
            placa(ab, z0, z1, r0 * 1.15 * g, r0 * 1.05 * g, r1 * 1.18 * g, r1 * 1.08 * g, y, M, rocha(i * 2 + s_),
                  arco=118, esp=0.06, gira=s_ * 52.0, torto=0.18, sem=i * 2 + s_, borda=0.25, smooth=False)
        placa(ab, z0, z1, r0 * 1.08, r0 * 1.0, r1 * 1.1, r1 * 1.02, y, M, rocha(i + 20), arco=125, esp=0.05,
              baixo=True, torto=0.14, sem=i + 20, borda=0.25)
    for k in range(5):
        a = k * math.tau / 5
        b = V((math.cos(a) * 0.06, 0.08 + math.sin(a) * 0.06, -1.05))
        espinho(ab, b, b + V((math.cos(a) * 0.15, 0.12 + math.sin(a) * 0.12, -0.3)), 0.04, M, vidro, lados=6, sem=k)
    pc["abdomen"] = ab
    # ---- as patas: a rocha em gomos, as juntas acesas, a ponta de vidro
    esq = esqueleto(2, perna=0.8)
    for perna in esq["pernas"]:
        par, l1, l2 = perna["par"], perna["l1"], perna["l2"]
        co = O.no("coxa_%d" % par)
        sg = segmento(co, l1, 0.07, 0.055, LAVA, luz_fn, arco=0.05, lados=8)
        for k in range(3):
            z0 = 0.03 + k * l1 * 0.325
            manga(co, sg, z0, z0 + l1 * 0.3, 0.1 * g, 0.088 * g, M, rocha(par * 3 + k), arco=330, esp=0.04, aba=0.01,
                  torto=0.22, sem=par * 3 + k, lascada=True)
        pc["coxa_%d" % par] = co
        ca = O.no("canela_%d" % par)
        sg = segmento(ca, l2 * 0.75, 0.055, 0.045, LAVA, luz_fn, arco=0.04, lados=8)
        for k in range(2):
            z0 = 0.03 + k * l2 * 0.36
            manga(ca, sg, z0, min(l2 * 0.75, z0 + l2 * 0.34), 0.08 * g, 0.065 * g, M, rocha(par * 5 + k), arco=330,
                  esp=0.035, torto=0.22, sem=par * 5 + k, lascada=True)
        espinho(ca, (0, 0, l2 * 0.68), (0, -0.02, l2), 0.055, M, vidro, lados=6, sem=par)
        pc["canela_%d" % par] = ca
    br = O.no("braco")
    sg = segmento(br, 0.62, 0.06, 0.05, LAVA, luz_fn, arco=0.04, lados=8)
    manga(br, sg, 0.03, 0.6, 0.095, 0.085, M, rocha(5), arco=330, esp=0.04, torto=0.22, sem=5, lascada=True)
    pc["braco"] = br
    fo = O.no("foice")  # a lâmina de vidro preto saindo de um punho de rocha
    sg = segmento(fo, 1.2, 0.09 * g, 0.006, M, ponta_fn((0, 0, 0.2), (0, -0.2, 1.2), a0=0.6, de=0.15), arco=0.08,
                  secao=(2.1, 0.3), bojo=0.05, ponta=True, n=14, desce=0.22, lados=8, smooth=False)
    manga(fo, sg, 0.0, 0.3, 0.095 * g, 0.085 * g, M, rocha(6), arco=330, esp=0.04, torto=0.22, sem=6, lascada=True)
    pc["foice"] = fo
    return pc, esq


CAMINHOS = {
    "A": ("A quitina de guerra", caminho_a,
          "a quitina escura e molhada em placas serrilhadas, a gola alta que deixa o bicho corcunda, as pontas de "
          "osso, as frestas e os olhos em brasa, as pinças e as foices"),
    "B": ("O couro e o osso", caminho_b,
          "o osso por cima da carne viva e molhada com as veias, o crânio de órbitas fundas e a boca redonda de "
          "dentes, as costelas e as pústulas acesas no abdome"),
    "C": ("A crosta do planeta", caminho_c,
          "as lajes lascadas de rocha sobre o núcleo em brasa que brilha pelas juntas, os cristais e as foices de "
          "obsidiana: o bicho que nasce das fendas"),
}

# ================================================================ a cena (o Cycles)


def materiais():
    out = []
    for nome in K.MATS:
        if nome.startswith("alto_"):
            m = KA.material_pele(nome, "#a8683f")
            for nd in m.node_tree.nodes:  # (o relevo dos marcos, 5 cm, entorta a luz numa pata de 10 cm)
                if nd.bl_idname == "ShaderNodeBump":
                    nd.inputs["Distance"].default_value = 0.012
                    nd.inputs["Strength"].default_value = 0.7
            out.append(m)
        elif nome in FORCA_LUZ:
            m = bpy.data.materials.new(nome)
            m.use_nodes = True
            p = m.node_tree.nodes["Principled BSDF"]
            c = O.linear(O.rgb(nome[4:]))
            p.inputs["Base Color"].default_value = (*c, 1.0)
            p.inputs["Emission Color"].default_value = (*c, 1.0)
            p.inputs["Emission Strength"].default_value = FORCA_LUZ.get(nome, 6.0)
            out.append(m)
        elif nome == SACO_B:
            m = bpy.data.materials.new(nome)
            m.use_nodes = True
            p = m.node_tree.nodes["Principled BSDF"]
            c = O.linear(O.rgb(nome[7:]))
            p.inputs["Base Color"].default_value = (*c, 1.0)
            p.inputs["Roughness"].default_value = 0.18
            p.inputs["Transmission Weight"].default_value = 0.35
            p.inputs["Emission Color"].default_value = (c[0], c[1] * 0.7, c[2] * 0.5, 1.0)
            p.inputs["Emission Strength"].default_value = 2.2
            # as veias escuras no saco: um ruído que escurece a cor
            nt = m.node_tree
            ru = nt.nodes.new("ShaderNodeTexNoise")
            ru.inputs["Scale"].default_value = 9.0
            ru.inputs["Detail"].default_value = 6.0
            cr = nt.nodes.new("ShaderNodeValToRGB")
            cr.color_ramp.elements[0].position = 0.45
            cr.color_ramp.elements[0].color = (0.08, 0.01, 0.01, 1.0)
            cr.color_ramp.elements[1].position = 0.55
            cr.color_ramp.elements[1].color = (*c, 1.0)
            nt.links.new(ru.outputs["Fac"], cr.inputs["Fac"])
            nt.links.new(cr.outputs["Color"], p.inputs["Base Color"])
            out.append(m)
        else:
            out.append(KA.material_vertices(nome))
    return out


def construir(chave, alfa, mats):
    """As peças do caminho em objetos do Blender (escondidos), e o esqueleto."""
    pc, esq = CAMINHOS[chave][1](alfa)
    obs = {}
    tri = {}
    for nome, no_ in pc.items():
        alvo = int(ALVO[nome] * (ALFA_MAIS if alfa else 1.0))
        d = acabar(no_, alvo)
        tri[nome] = len(d.faces)
        bmesh.ops.transform(d, matrix=K.G2B.to_4x4(), verts=d.verts)
        me = bpy.data.meshes.new("%s_%s_%s" % (chave, "alfa" if alfa else "corredor", nome))
        d.to_mesh(me)
        d.free()
        for m in mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.location = (0.0, 0.0, -900.0)
        obs[nome] = ob
    # (os triângulos desenhados: as patas, os braços e as foices aparecem duas vezes)
    dobro = sum(v for k, v in tri.items() if k.startswith(("coxa", "canela", "braco", "foice")))
    total = sum(tri.values()) + dobro
    print("INSETOS ALTA %s %s: %d triângulos desenhados (%s)" % (chave, "alfa" if alfa else "corredor", total,
                                                                  ", ".join("%s %d" % kv for kv in sorted(tri.items()))))
    return obs, esq, total


def por(obs, esq, x, z, rumo, escala, andando=False, **kw):
    """O bicho posado no chão (Godot): o tórax em (x, altura, z), virado `rumo`, na `escala` do jogo."""
    esq = dict(esq, escala=escala)
    c = I.corpo_em(x, z, rumo, esq["altura"] * escala, kw.pop("inclina", 0.0))
    pes = []
    for perna in esq["pernas"]:
        for lado in (1, -1):
            pl = V(perna["pe"])
            pl.x *= lado
            fw = c @ (pl * escala)
            fw.y = 0.0
            pes.append(fw)
    if andando:
        for k in range(len(pes)):
            if (k + k // 2) % 2 == 0:
                pes[k] += (c.to_3x3() @ V((0, 0, 0.35 * escala))) + V((0, 0.3 * escala, 0))
    vistos = []
    for nome, mg in I.pose(esq, c, pes=pes, **kw):
        ob = bpy.data.objects.new(nome + "_v", obs[nome].data)
        bpy.context.scene.collection.objects.link(ob)
        ob.matrix_world = I.G2B @ mg @ I.G2B_INV
        vistos.append(ob)
    return vistos


def sonda(x, z, rumo):
    """A RECON-02 do jogo, com a mente no encaixe, de frente para -Z girada `rumo` graus (Godot)."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "armaduras", "recon02.glb"))
    novos = [o for o in bpy.data.objects if o not in antes]
    doca = next((o for o in novos if o.name.startswith("Doca_Mente")), None)
    if doca is not None:
        antes2 = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, "assets", "armaduras", "mente.glb"))
        for o in bpy.data.objects:
            if o not in antes2 and o.parent is None:
                o.parent = doca
                o.matrix_parent_inverse.identity()
                o.location = (0, 0, 0)
                o.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    xf = Matrix.Translation(K.G2B @ V((x, 0.0, z))) @ Matrix.Rotation(R(rumo), 4, "Z")
    for o in novos:
        if o.parent is None:
            o.matrix_world = xf @ o.matrix_world


def camera(sc, de, para, lente):
    KA._camera(sc, V(de), V(para), lente)


def render(sc, nome):
    sc.render.filepath = os.path.join(SAIDA, nome + ".png")
    bpy.ops.render.render(write_still=True)
    print("FOTO", sc.render.filepath)


# o deserto dos marcos com o sol atrás da câmera, à direita (lá ele vem de 210°: os bichos ficavam contra a luz)
AMB = dict(KA.AMBIENTES["deserto"], sol_rumo=35.0, sol_alto=38.0)
ESCALA = 1.22  # o corredor no jogo (`EnxameNo.TAMANHO`, relatório §254)
ESCALA_ALFA = 1.6  # o couraçado no jogo


def fotografar(chave):
    amb = AMB
    sc = KA._cena_base(amb)
    if RAPIDO:
        sc.cycles.samples = 16
        sc.render.resolution_x, sc.render.resolution_y = 960, 540
    KA._chao(amb)
    mats = materiais()
    cor, esq, n_cor = construir(chave, False, mats)
    alfa, esq_a, n_alfa = construir(chave, True, mats)
    sonda(-0.5, -10.0, 200.0)
    # 1. o grupo: o corredor vindo, o alfa ao lado, a sonda atrás (a escala)
    vis = por(cor, esq, -1.6, 2.6, R(18), ESCALA, andando=True, boca=0.5)
    vis += por(alfa, esq_a, 4.2, -1.2, R(-12), ESCALA_ALFA, boca=0.3, levanta=0.2)
    camera(sc, (8.0, 3.3, 13.0), (1.0, 1.9, -1.0), 30.0)
    render(sc, "%s_grupo" % chave)
    for o in vis:
        bpy.data.objects.remove(o)
    # 2. de perto: o corredor ergue as foices e abre a boca, de três quartos (a sonda ao fundo)
    vis = por(cor, esq, 0.0, 0.0, R(30), ESCALA, erguer=0.75, boca=1.0, levanta=0.35)
    camera(sc, (3.6, 2.2, 4.9), (-0.25, 1.55, 0.15), 32.0)
    render(sc, "%s_perto" % chave)
    for o in vis:
        bpy.data.objects.remove(o)
    # 3. de lado: o corredor andando e o alfa atrás dele, com a sonda
    vis = por(cor, esq, -4.2, 1.0, R(90), ESCALA, andando=True, boca=0.4)
    vis += por(alfa, esq_a, 3.4, -1.0, R(90), ESCALA_ALFA, boca=0.3)
    camera(sc, (0.5, 2.0, 16.0), (0.5, 1.9, 0.0), 40.0)
    render(sc, "%s_lado" % chave)
    for o in vis:
        bpy.data.objects.remove(o)
    return n_cor, n_alfa


def folha(tris):
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 600, 338
    h = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:23px;letter-spacing:1px'>Os insetos em alta: o corredor e o alfa "
         "<span style='font-size:14px;color:#9aa'>(Cycles, texturas CC0, desbastados para o jogo; no tamanho do jogo, "
         "com a sonda atrás)</span></div>"]
    for chave, (nome, _, texto) in CAMINHOS.items():
        n_cor, n_alfa = tris[chave]
        h.append("<div style='padding:12px 18px 0'><b style='font-size:20px;color:#f0b47a'>%s · %s</b> "
                 "<span style='color:#b8b2a6'>— %s · %d mil triângulos (o alfa %d mil)</span></div>" % (
                     chave, nome, texto, round(n_cor / 1000), round(n_alfa / 1000)))
        h.append("<div style='display:flex;gap:6px;padding:6px 18px'>")
        for v, rot in (("grupo", "o corredor, o alfa e a sonda"), ("perto", "de perto, no bote"),
                       ("lado", "de lado")):
            h.append("<div style='position:relative'><img src='file://%s/%s_%s.png' style='width:%dpx;height:%dpx;"
                     "display:block;border-radius:4px'><div style='position:absolute;left:8px;bottom:6px;"
                     "font-size:13px;color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>" % (SAIDA, chave, v, L, A,
                                                                                                 rot))
        h.append("</div>")
    h.append("</body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 3 * L + 48, 60 + len(CAMINHOS) * (A + 52) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


if __name__ == "__main__" and ARGS and ARGS[0] == "folha":
    os.makedirs(SAIDA, exist_ok=True)
    so = [a for a in ARGS[1:] if a in CAMINHOS]
    tris = {}
    for chave in (so or list(CAMINHOS)):
        tris[chave] = fotografar(chave)
    if not so:
        folha(tris)

if __name__ == "__main__" and ARGS and ARGS[0] == "contar":
    K.limpar_cena()
    _mats = materiais()
    for _k in CAMINHOS:
        for _a in (False, True):
            construir(_k, _a, _mats)

if __name__ == "__main__" and ARGS and ARGS[0] == "estudo":
    # a vista de trabalho: o corredor e o alfa de um caminho, de 3/4 e de lado, sem a sonda
    _k = ARGS[1] if len(ARGS) > 1 else "A"
    os.makedirs(SAIDA, exist_ok=True)
    _sc = KA._cena_base(AMB)
    _sc.cycles.samples = 24
    KA._chao(AMB)
    _mats = materiais()
    _c, _e, _ = construir(_k, False, _mats)
    _a, _ea, _ = construir(_k, True, _mats)
    _v = por(_c, _e, 0.0, 0.0, R(30), ESCALA, boca=0.6, erguer=0.4, levanta=0.2)
    camera(_sc, (3.4, 2.3, 4.6), (-0.2, 1.4, 0.2), 30.0)
    render(_sc, "estudo_%s_34" % _k)
    camera(_sc, (6.5, 1.6, -2.2), (0.0, 1.3, 0.3), 32.0)
    render(_sc, "estudo_%s_lado" % _k)
    for _o in _v:
        bpy.data.objects.remove(_o)
    por(_a, _ea, 0.0, 0.0, R(-25), ESCALA_ALFA, boca=0.3, erguer=0.2)
    camera(_sc, (-4.0, 2.8, 5.5), (0.2, 1.6, 0.0), 30.0)
    render(_sc, "estudo_%s_alfa" % _k)
