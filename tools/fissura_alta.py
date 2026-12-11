#!/usr/bin/env python3
"""A fissura da base em alta (relatório §251): a folha de três caminhos para a abertura no chão que hoje é uma fila
de caixas acesas (`Base._fissura`). Ele marcou a de (-124, -6) no gelo (2026-12-11): "é só um conjunto de retângulos
com brilho no centro". As três seguem a faixa comprida (uns 16 m), para não virar o lugar de estudo "energia" (a boca
redonda de magma no meio das colunas de basalto):

- A, a fenda: o chão rachado de verdade. A vala rasa, a boca estreita e funda no meio dela, a brasa só lá embaixo
  (acende as paredes de dentro), as lajes da crosta levantadas pela beira, umas caídas na boca, e o enxofre na boca;
- B, a costura de brasa: a crosta inchada como uma cicatriz e partida em zigue-zague no alto; a lava viva na
  costura com as cascas boiando e as rachaduras acesas descendo pelos lados;
- C, os respiros: a fila de chaminés de mineral (branco, ocre, enxofre) em cima da rachadura, cada uma com a boca
  acesa e o jato de vapor, e os terraços do mineral em volta com as poças quentes.

Em volta das três, o gelo derretido (o chão molhado e as poças) e o vapor. A folha é no gelo, onde ele viu: de cima,
de lado, de perto e de noite (a brasa é o que se vê de longe à noite).

Uso (Blender em segundo plano): `Blender --background --python tools/fissura_alta.py -- [A B C]`
  → tools/capturas/fissura_alta/<caminho>_<vista>.png e tools/capturas/fissura_alta/folha.png
"""
import bisect
import math
import os
import random
import subprocess
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector, noise  # noqa: E402

import achados_alta as AA  # noqa: E402
import kit_alta as KA  # noqa: E402
import kit_blender as K  # noqa: E402
import kit_organico as O  # noqa: E402
import marcos_alta as MA  # noqa: E402

RAIZ = KA.RAIZ
SAIDA = os.path.join(RAIZ, "tools", "capturas", "fissura_alta")
V = Vector
NADA = MA.KA_NADA
TAU = math.tau

# ================================================================ as peles e os materiais

# (a fenda e o degelo, os do caminho escolhido, moram no kit_alta.PELES; as do B e do C só na folha: `main`)
PELES_FOLHA = {
    # a costura: a crosta de basalto, a queimada, a enferrujada perto da lava; o pé no chão molhado
    "alto_crosta": {"a": "dark_rock", "b": "burned_ground_01", "c": "rock_boulder_cracked", "pe": "gravelly_sand",
                    "escala_a": 0.3, "escala_b": 0.35, "escala_c": 0.35, "escala_pe": 0.5,
                    "cor_a": "#5c5856", "cor_b": "#463c36", "cor_c": "#9a5e40", "cor_pe": "#5a5754",
                    "contraste_a": 1.4, "contraste_b": 1.2, "contraste_c": 1.2, "contraste_pe": 1.0,
                    "aspero_escala": 0.9, "aspero_pe": 0.6},
    # os respiros: o sal branco, o ocre das faixas, o enxofre da boca; o pé volta para o chão
    "alto_mineral": {"a": "marble_rock_01", "b": "rock_face", "c": "aerial_sand", "pe": "gravelly_sand",
                     "escala_a": 0.4, "escala_b": 0.35, "escala_c": 0.45, "escala_pe": 0.5,
                     "cor_a": "#f0e9da", "cor_b": "#d08a44", "cor_c": "#ecd040", "cor_pe": "chao",
                     "contraste_a": 1.1, "contraste_b": 1.25, "contraste_c": 1.1, "contraste_pe": 1.0,
                     "aspero_escala": 0.8, "aspero_pe": 0.8},
}
FENDA = O.material("alto_fenda")
DEGELO = O.material("alto_degelo")
CROSTA = O.material("alto_crosta")
MINERAL = O.material("alto_mineral")
BRASA = O.material("luz_ff611f")
BRASA_FRACA = O.material("luz_c8401a")
PECAS = O.material("pecas")
POCA = O.cor_fn("#141a1e", aspero=0.14)  # (no jogo, a mais clara e lisa refletia o céu: buracos brancos)
POCA_QUENTE = O.cor_fn("#3d98a2", aspero=0.03)
RISCO = O.cor_fn("#2b2826", aspero=0.9)
QUENTE = O.cor_fn("#2a1208", aspero=0.5)  # (o fundo escuro das luzes: com o branco, de dia a brasa ficava rosa)
SONDA = (V((9.5, 0.0, 6.5)), 215.0)  # a sonda de lado, olhando a fissura

# o brilho das luzes no Cycles (o kit desliga as `luz_*` de dia; a fissura é a luz)
BRILHO = {BRASA: 9.0, BRASA_FRACA: 3.0}
_mv = KA.material_vertices


def _material_vertices(nome, brilho=0.0):
    return _mv(nome, BRILHO.get(nome, brilho))


KA.material_vertices = _material_vertices

# o gelo da folha, sem o lago do meio (o da garra), e a noite dele
_gelo = {k: v for k, v in KA.AMBIENTES["gelo"].items() if not k.startswith("lago")}
KA.AMBIENTES["gelo_fissura"] = _gelo
KA.AMBIENTES["gelo_fissura_noite"] = dict(_gelo, ceu=(0.035, 0.045, 0.08), ceu_forca=1.0, sol=(0.55, 0.65, 1.0),
                                          sol_forca=0.3, sol_alto=40.0, exposicao=0.4)


def G(p):
    """Um ponto do jogo (a frente em -Z) na folha (a frente em +z), onde o kit monta."""
    return V((p[0], p[1], -p[2]))


# ================================================================ a linha da fissura (no jogo: x, z)

PONTOS = [(-7.8, 0.3), (-5.9, -0.25), (-3.9, 0.35), (-1.8, -0.3), (0.3, 0.25), (2.4, -0.4), (4.5, 0.25),
          (6.5, -0.2), (8.3, 0.15)]
N = 90
LINHA = O.catmull([V((x, 0.0, z)) for x, z in PONTOS], N)
_L = [0.0]
for _i in range(1, N):
    _L.append(_L[-1] + (LINHA[_i] - LINHA[_i - 1]).length)
U = [l / _L[-1] for l in _L]
TG = [(LINHA[min(N - 1, i + 1)] - LINHA[max(0, i - 1)]).normalized() for i in range(N)]
NR = [V((-t.z, 0.0, t.x)) for t in TG]  # o lado +1
XS = [p.x for p in LINHA]


def afina(u):
    """0 nas pontas da fissura, 1 no meio."""
    return math.sin(math.pi * max(0.0, min(1.0, u))) ** 0.7


def em(u):
    """O ponto, a tangente e o lado (+1) da linha em `u` (0 a 1)."""
    u = max(0.0, min(1.0, u))
    i = min(N - 2, max(0, bisect.bisect_right(U, u) - 1))
    f = (u - U[i]) / max(1e-9, U[i + 1] - U[i])
    return LINHA[i].lerp(LINHA[i + 1], f), TG[i].lerp(TG[i + 1], f).normalized(), NR[i].lerp(NR[i + 1], f).normalized()


def perto_linha(x, z):
    """(distância, u, lado) do ponto (x, z) do jogo à linha (a linha anda em x: só os trechos perto contam)."""
    i0 = bisect.bisect_left(XS, x)
    best = (1e18, 0.0, 1.0)
    for i in range(max(0, i0 - 16), min(N - 1, i0 + 16)):
        a, b = LINHA[i], LINHA[i + 1]
        abx, abz = b.x - a.x, b.z - a.z
        apx, apz = x - a.x, z - a.z
        t = max(0.0, min(1.0, (apx * abx + apz * abz) / (abx * abx + abz * abz)))
        dx, dz = apx - abx * t, apz - abz * t
        d2 = dx * dx + dz * dz
        if d2 < best[0]:
            best = (d2, U[i] + (U[i + 1] - U[i]) * t, 1.0 if dz * abx - dx * abz >= 0.0 else -1.0)
    return math.sqrt(best[0]), best[1], best[2]


def onda(x, z):
    """O relevo miúdo do chão da folha (o `kit_alta._chao` sem lago: liso = 0); no jogo, nada."""
    if JOGO[0]:
        return 0.0
    return 0.15 * math.sin(x * 0.13) * math.cos(z * 0.11) * O.suave(0.0, 12.0, math.hypot(x, z))


JOGO = [False]  # montando para o jogo: o chão liso, sem a boca funda no relevo (lá é o furo do Terrain3D)
CUR = {}  # o caminho que está sendo montado: "extra" (o relevo dele), "degelo" (o raio do chão molhado)


def extra(x, z):
    return CUR["extra"](x, z) if "extra" in CUR else 0.0


def chao(x, z):
    """A altura do chão da folha em (x, z) do jogo."""
    return onda(x, z) + extra(x, z)


def _pe(co, de=-0.25, ate=0.35):
    return 1.0 - O.suave(de, ate, co.y - chao(co.x, co.z))


# ================================================================ as peças comuns

def lona(no, grade, mat, fn=NADA, quer=None, smooth=True):
    """A superfície aberta pela grade de pontos `grade[i][k]` (na folha); `quer(centro)`: para onde as faces olham."""
    t = bmesh.new()
    vs = [[t.verts.new(p) for p in linha] for linha in grade]
    for i in range(len(vs) - 1):
        for k in range(len(vs[0]) - 1):
            try:
                t.faces.new((vs[i][k], vs[i][k + 1], vs[i + 1][k + 1], vs[i + 1][k]))
            except ValueError:
                pass
    t.normal_update()
    if quer is not None:
        s = sum(f.normal.dot(quer(f.calc_center_median())) * f.calc_area() for f in t.faces)
        if s < 0.0:
            bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, mat, fn, smooth)


CIMA = lambda c: V((0.0, 1.0, 0.0))  # noqa: E731


def raio_degelo(x, z):
    d, u, s = perto_linha(x, z)
    r0, r1 = CUR["degelo"]
    r = r0 + r1 * afina(u) + 0.8 * noise.noise(V((x * 0.33, 1.7, z * 0.33)))
    if "degelo_min" not in CUR:
        return r
    # (a borda torta: sem isto, onde o mínimo manda, a saia saía reta ao longo da linha)
    return max(r, CUR["degelo_min"](u) + 0.9 * abs(noise.noise(V((x * 0.41, 5.3, z * 0.41)))))


def degelo(no, poca, fura, sem, alto=lambda x, z: 0.012):
    """O chão onde o gelo derreteu: a malha deitada no chão até o raio torto (a borda volta para o chão do planeta
    pela máscara), sem o miolo `fura(d, u)` (o que a peça já cobre), e as poças."""
    passo = 0.25
    xs = [-14.5 + passo * i for i in range(int(30.0 / passo) + 1)]
    zs = [-7.5 + passo * j for j in range(int(15.0 / passo) + 1)]
    t = bmesh.new()
    vs = {}
    info = {}
    for i, x in enumerate(xs):
        for j, z in enumerate(zs):
            d, u, s = perto_linha(x, z)
            info[i, j] = (d, u, raio_degelo(x, z), fura(d, u))
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            q = ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))
            if any(info[c][3] for c in q) or not any(info[c][0] < info[c][2] for c in q):
                continue
            for c in q:
                if c not in vs:
                    x, z = xs[c[0]], zs[c[1]]
                    d, u, R, _ = info[c]
                    if d > R:  # (puxado para a borda, na direção da linha: a borda fica lisa)
                        p = em(u)[0]
                        f = R / d
                        x, z = p.x + (x - p.x) * f, p.z + (z - p.z) * f
                    vs[c] = t.verts.new(G((x, chao(x, z) + alto(x, z), z)))
            t.faces.new([vs[c] for c in q])
    t.normal_update()
    if sum(f.normal.y for f in t.faces) < 0.0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    O.anexar(no, t, DEGELO, NADA)
    rng = random.Random(sem)
    feitas = 0
    for _ in range(200 if not JOGO[0] else 0):  # (no jogo, sem as poças: refletiam o céu como buracos brancos)
        if feitas >= 7:
            break
        x, z = rng.uniform(-9.0, 9.5), rng.uniform(-5.0, 5.0)
        d, u, s = perto_linha(x, z)
        if fura(d, u) or fura(d - 1.0, u) or d > raio_degelo(x, z) - 0.9:
            continue
        O.laje(poca, G((x, chao(x, z) + 0.04, z)), rng.uniform(0.35, 0.8), 0.02, PECAS, POCA, lados=13,
               sem=sem + feitas, torto=0.45)
        feitas += 1


def masc_degelo(co, nr):
    d, u, s = perto_linha(co.x, co.z)
    n = noise.fractal(co * 0.6 + V((7.0, 0.0, 3.0)), 0.6, 2.0, 3)
    r = O.suave(-0.1, 0.35, n)
    g = 0.7 * O.suave(0.1, 0.45, noise.noise(co * 0.35 + V((1.0, 9.0, 2.0))))
    R = raio_degelo(co.x, co.z)
    return (r, g, O.suave(R - 1.6, R - 0.05, d))


def pedrinhas(no, pele, n, d_de, d_ate, sem, tam=(0.12, 0.4), ponta=0.06, quina=False):
    """As pedras soltas pela beira da fissura."""
    rng = random.Random(sem)
    for k in range(n):
        u = rng.uniform(ponta, 1.0 - ponta)
        p, tg, nr = em(u)
        s = rng.choice((-1.0, 1.0))
        q = p + nr * s * rng.uniform(d_de(u), d_ate(u))
        r = rng.uniform(*tam)
        O.bolha(no, G((q.x, chao(q.x, q.z) + r * 0.15, q.z)), (r, r * rng.uniform(0.5, 0.8), r * rng.uniform(0.7, 1.0)),
                pele, NADA, sub=1 if quina else 2, ruido=0.45 if quina else 0.3, sem=sem + k, achata_base=-r * 0.3,
                rot=KA.gira(ry=rng.uniform(0, 360), rz=rng.uniform(-15, 15)))


def lajota(no, pele, q, raio, esp, sobe, para_dentro, gira_y, sem, lados=7):
    """A placa da crosta em `q` (jogo), levantada `sobe` graus do lado `para_dentro` (jogo, deitado)."""
    eixo = G(V((-para_dentro.z, 0.0, para_dentro.x)))  # deitado, de lado para a borda que sobe
    m = Matrix.Rotation(math.radians(sobe), 4, eixo.normalized())
    if (m @ G(para_dentro)).y < 0.0:
        m = Matrix.Rotation(-math.radians(sobe), 4, eixo.normalized())
    O.laje(no, G(q), raio, esp, pele, NADA, lados=lados, rot=m @ KA.gira(ry=gira_y), sem=sem, torto=0.4)


# ================================================================ o vapor (só na folha: no jogo são partículas)

def _mat_vapor(dens):
    m = bpy.data.materials.new("vapor")
    m.use_nodes = True
    nt = m.node_tree
    out = None
    for n in list(nt.nodes):
        if n.type == "OUTPUT_MATERIAL":
            out = n
        else:
            nt.nodes.remove(n)
    vol = nt.nodes.new("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (0.93, 0.94, 0.96, 1.0)
    co = nt.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    pos = nt.nodes.new("ShaderNodeNewGeometry").outputs["Position"]
    estica = nt.nodes.new("ShaderNodeVectorMath")
    estica.operation = "MULTIPLY"
    estica.inputs[1].default_value = (1.0, 1.0, 0.55)
    nt.links.new(pos, estica.inputs[0])
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.1
    nz.inputs["Detail"].default_value = 6.0
    nt.links.new(estica.outputs["Vector"], nz.inputs["Vector"])

    def mat(op, a, b):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = op
        for k, x in enumerate((a, b)):
            if isinstance(x, (int, float)):
                n.inputs[k].default_value = x
            else:
                nt.links.new(x, n.inputs[k])
        return n.outputs[0]

    ln = nt.nodes.new("ShaderNodeVectorMath")
    ln.operation = "LENGTH"
    nt.links.new(co, ln.inputs[0])
    borda = nt.nodes.new("ShaderNodeMapRange")
    borda.inputs["From Min"].default_value = 1.0
    borda.inputs["From Max"].default_value = 0.35
    nt.links.new(ln.outputs["Value"], borda.inputs["Value"])
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(co, sep.inputs[0])
    alto = nt.nodes.new("ShaderNodeMapRange")
    alto.inputs["From Min"].default_value = -1.0
    alto.inputs["From Max"].default_value = 1.0
    alto.inputs["To Min"].default_value = 1.0
    alto.inputs["To Max"].default_value = 0.1
    nt.links.new(sep.outputs["Z"], alto.inputs["Value"])
    fumo = mat("MAXIMUM", mat("MULTIPLY", mat("SUBTRACT", nz.outputs["Fac"], 0.42), 3.0), 0.0)
    d = mat("MULTIPLY", mat("MULTIPLY", mat("MULTIPLY", fumo, borda.outputs["Result"]), alto.outputs["Result"]), dens)
    nt.links.new(d, vol.inputs["Density"])
    nt.links.new(vol.outputs[0], out.inputs["Volume"])
    return m


def vapores(lista, dens=0.5):
    """As colunas de vapor: [(centro no jogo, raio, meia altura)]."""
    m = _mat_vapor(dens)
    for k, (c, r, h) in enumerate(lista):
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=3, radius=1.0)
        me = bpy.data.meshes.new("vapor%d" % k)
        t.to_mesh(me)
        t.free()
        me.materials.append(m)
        ob = bpy.data.objects.new("vapor%d" % k, me)
        ob.location = K.G2B @ V(c)
        ob.scale = (r, r, h)
        ob.rotation_euler = (0.0, 0.0, k * 1.7)
        bpy.context.scene.collection.objects.link(ob)


# ================================================================ A, a fenda

def boca_a(u):
    return 0.08 + 0.55 * afina(u)


def serra_a(u, s):
    """O quanto a beira do lado `s` foge da linha: a borda rasgada, diferente dos dois lados."""
    return 0.2 * afina(u) * (noise.noise(V((u * 40.0, s * 5.0, 0.3))) + 0.5 * noise.noise(V((u * 95.0, s * 2.0, 1.1))))


def vala_a(d, u):
    """A vala rasa em volta da boca (sem a boca)."""
    a = afina(u)
    b = boca_a(u)
    w = 0.9 + 1.5 * a
    return -0.45 * a * (1.0 - O.suave(b * 0.9, w, d))


def extra_a(x, z):
    d, u, s = perto_linha(x, z)
    b = boca_a(u)
    if JOGO[0]:
        return vala_a(d, u)
    return vala_a(d, u) - 7.0 * (1.0 - O.suave(b + 0.3, b + 0.55, d)) * O.suave(0.02, 0.2, afina(u))


def masc_fenda(co, nr):
    d, u, s = perto_linha(co.x, co.z)
    a = afina(u)
    D = 0.45 * a
    b = boca_a(u)
    n = noise.fractal(co * 0.45 + V((2.0, 5.0, 1.0)), 0.6, 2.0, 3)
    r = max(O.suave(-0.2, 0.3, n), O.suave(-D - 0.6, -D - 2.2, co.y))
    enx = (O.suave(-D - 0.9, -D - 0.35, co.y) * O.suave(-D + 0.25, -D - 0.05, co.y)
           * (1.0 - O.suave(b + 0.1, b + 0.5, d)) * O.suave(0.05, 0.35, noise.noise(co * 1.3 + V((4.0, 1.0, 7.0)))))
    return (r, 0.8 * enx, _pe(co) * O.suave(b + 0.15, b + 0.4, d))


def fenda():
    CUR.clear()
    CUR["extra"] = extra_a
    CUR["degelo"] = (1.1, 1.9)
    # o degelo cobre o furo do terreno no jogo: o Terrain3D tira os triângulos em volta de cada ponto furado (até
    # 1,42 m), e o furo vai até `boca + 0,3 afina + 0,72` (Mundo.fenda_furo)
    # (no jogo a borda some em manchas, `fenda_saia.gdshader`, do pé 0,3 em diante: tem de começar fora do furo)
    CUR["degelo_min"] = lambda u: boca_a(u) + 0.3 * afina(u) + (3.6 if JOGO[0] else 2.45)
    m = KA.Marco()
    m.mascara[FENDA] = masc_fenda
    m.mascara[DEGELO] = masc_degelo
    paredes = m.parte("Paredes", subdiv=1, ruido=0.12, desbaste=0.5)
    lajes = m.parte("Lajes", subdiv=1, ruido=0.04, desbaste=0.5)
    chao_m = m.parte("Degelo", subdiv=0, ruido=0.0, desbaste=0.6, solido=True)
    poca = m.parte("Pocas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    tampa = m.parte("SoColisao", subdiv=0, ruido=0.0, desbaste=1.0, solido=True)
    risco = m.parte("Riscos", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    # as paredes da boca: o perfil de cada lado, da vala até o fundo, com as saliências
    for s in (-1.0, 1.0):
        grade = []
        for i in range(N):
            u = U[i]
            a = afina(u)
            b = max(0.05, boca_a(u) + serra_a(u, s))
            D = 0.45 * a
            H = 0.4 + 3.2 * math.sqrt(a)

            def j(k):
                return 0.12 * a * noise.noise(V((u * 14.0, k * 1.7, s * 3.1)))
            # a crosta de cima (a beira de 30 cm, que passa por cima do buraco), o oco embaixo dela e a parede
            # (no jogo a beira afina nas pontas: a ponta cortada reta aparecia)
            c1, c2 = (b + 0.5 + 0.5 * a, b + 0.25 + 0.25 * a) if JOGO[0] else (b + 1.0, b + 0.5)
            perfil = [(c1, vala_a(c1, u) + 0.04), (c2, vala_a(c2, u) + 0.06),
                      (b + 0.04, -D + 0.08 + j(0)), (b - 0.1, -D - 0.12), (b - 0.06, -D - 0.32),
                      (b + 0.18 + j(2), -D - 0.6), (b * 0.85 + j(3), -D - H * 0.4), (b + 0.05 + j(4), -D - H * 0.6),
                      (b * 0.55 + j(5), -D - H * 0.82), (b * 0.15, -D - H)]
            linha = []
            for d, y in perfil:
                q = LINHA[i] + NR[i] * (s * d)
                linha.append(G((q.x, y + onda(q.x, q.z), q.z)))
            grade.append(linha)

        def quer(c, s=s):
            d, u, lado = perto_linha(c.x, -c.z)
            p, tg, nr = em(u)
            return G(-nr * s) + V((0.0, 0.4, 0.0))
        lona(paredes, grade, FENDA, quer=quer)
    # a brasa lá no fundo
    pts = []
    for i in range(N):
        a = afina(U[i])
        if a < 0.2:
            continue
        D = 0.45 * a
        H = 0.4 + 3.2 * math.sqrt(a)
        q = LINHA[i]
        pts.append((G((q.x, -D - H + 0.1 + onda(q.x, q.z), q.z)), 0.08 + 0.2 * a))
    O.tubo(luz, [p for p, _ in pts], [r for _, r in pts], BRASA, QUENTE, lados=8, secao=(0.45, 1.0),
           cima=(0.0, 1.0, 0.0))
    rng = random.Random(5100)
    # as lajes da crosta pela beira, levantadas para a boca; umas caídas dentro dela
    for k in range(36):
        u = rng.uniform(0.07, 0.93)
        p, tg, nr = em(u)
        s = rng.choice((-1.0, 1.0))
        b = max(0.05, boca_a(u) + serra_a(u, s))
        d = b + rng.uniform(0.2, 1.3)
        q = p + nr * s * d
        q.y = vala_a(d, u) + onda(q.x, q.z) + 0.06
        perto_ = 1.0 - (d - b) / 1.3
        lajota(lajes, FENDA, q, rng.uniform(0.4, 1.0) * (0.55 + 0.45 * afina(u)), rng.uniform(0.2, 0.34),
               rng.uniform(6.0, 22.0) + 26.0 * perto_ * rng.random(), -nr * s, rng.uniform(0, 360), 5200 + k,
               lados=5)
    for k in range(5):
        u = rng.uniform(0.25, 0.75)
        p, tg, nr = em(u)
        a = afina(u)
        q = p + nr * rng.uniform(-0.2, 0.2)
        q.y = -0.45 * a - rng.uniform(0.5, 1.0) + onda(q.x, q.z)
        O.laje(lajes, G(q), boca_a(u) * 1.05, 0.18, FENDA, NADA, lados=6,
               rot=KA.gira(rx=rng.uniform(-60, 60), ry=math.degrees(math.atan2(tg.x, tg.z)), rz=rng.uniform(40, 70)),
               sem=5300 + k, torto=0.3)
    pedrinhas(lajes, FENDA, 14, lambda u: boca_a(u) + 0.4, lambda u: 0.9 + 1.8 * afina(u), 5400, quina=True)
    # as rachaduras finas em volta, de viés (en échelon), escuras de dia e mornas de noite
    for k in range(16):
        u0 = rng.uniform(0.1, 0.9)
        s = rng.choice((-1.0, 1.0))
        b = boca_a(u0)
        d0 = b + rng.uniform(0.6, 0.9)
        comp = rng.uniform(0.7, 1.4)
        vies = rng.uniform(0.04, 0.09) * rng.choice((-1.0, 1.0))
        pts = []
        for j in range(9):
            t = j / 8.0
            p, tg, nr = em(u0 + vies * t)
            q = p + nr * s * (d0 + comp * t * 0.7) + tg * rng.uniform(-0.08, 0.08)
            pts.append(G((q.x, chao(q.x, q.z) + 0.016, q.z)))
        O.tubo(risco, pts, lambda t: 0.045 * (1.0 - 0.8 * t) + 0.008, PECAS, RISCO, lados=4,
               secao=(0.08, 1.0), cima=(0.0, 1.0, 0.0))
    # no jogo o degelo fica mais alto no fundo da vala (o Terrain3D liga os pontos de metro em metro e corta a curva)
    degelo(chao_m, poca, lambda d, u: d < boca_a(u) + 0.45, 5500,
           alto=(lambda x, z: 0.03 - 0.09 * extra(x, z)) if JOGO[0] else (lambda x, z: 0.012))
    # a tampa da boca (só no corpo sólido): o furo do terreno também tira o chão sólido, e a sonda passa por cima
    grade = []
    for i in range(N):
        a = afina(U[i])
        w = boca_a(U[i]) + 0.3 * a + 1.0
        linha = []
        for f in (-1.0, 0.0, 1.0):
            q = LINHA[i] + NR[i] * (f * w)
            linha.append(G((q.x, -0.45 * a - 0.1, q.z)))
        grade.append(linha)
    lona(tampa, grade, FENDA, quer=CIMA)
    vap = []
    for k in range(7):
        u = 0.18 + 0.64 * k / 6.0
        p, tg, nr = em(u)
        a = afina(u)
        vap.append((V((p.x, 1.3 + 0.6 * a, p.z)), 0.6 + 0.3 * a, 2.2 + 0.8 * a))
    m.leitura = V((0.0, 0.0, 3.0))
    m.sonda = SONDA
    return m, vap


# ================================================================ B, a costura de brasa

HB = 0.85


def largura_b(u):
    return 0.8 + 2.6 * afina(u)


def costura_b(u):
    """A meia largura da costura acesa."""
    return 0.06 + 0.42 * afina(u) * (0.8 + 0.2 * noise.noise(V((u * 9.0, 0.3, 0.7))))


def alto_b(d, u):
    a = afina(u)
    w = largura_b(u)
    return HB * a * max(0.0, 1.0 - (d / w) ** 2) ** 1.6


def lava_b(u):
    return HB * afina(u) * 0.5


def masc_crosta(co, nr):
    d, u, s = perto_linha(co.x, co.z)
    n = noise.fractal(co * 0.5 + V((3.0, 3.0, 8.0)), 0.6, 2.0, 3)
    r = O.suave(-0.15, 0.35, n)
    perto = 1.0 - O.suave(costura_b(u) + 0.1, costura_b(u) + 1.0, d)
    g = 0.85 * perto * O.suave(-0.3, 0.2, noise.noise(co * 1.1 + V((5.0, 2.0, 2.0))))
    return (r, g, _pe(co, -0.2, 0.25))


def costura():
    CUR.clear()
    CUR["degelo"] = (1.9, 3.6)
    m = KA.Marco()
    m.mascara[CROSTA] = masc_crosta
    m.mascara[DEGELO] = masc_degelo
    crosta = m.parte("Crosta", subdiv=1, ruido=0.03, desbaste=0.5)
    cascas = m.parte("Cascas", subdiv=1, ruido=0.02, desbaste=0.5)
    chao_m = m.parte("Degelo", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    poca = m.parte("Pocas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    # as duas metades da crosta inchada, de fora até a beira da costura (virada para cima) e para dentro
    for s in (-1.0, 1.0):
        grade = []
        for i in range(N):
            u = U[i]
            a = afina(u)
            w = largura_b(u)
            g = costura_b(u)
            perfil = [(w + 0.3, -0.14), (w, 0.0)]
            for k in range(1, 10):
                d = w - (w - g - 0.3) * k / 9.0
                perfil.append((d, alto_b(d, u) + 0.05 * a * noise.noise(V((u * 20.0, d * 1.3, s)))))
            perfil += [(g + 0.14, alto_b(g + 0.14, u) + 0.17 * a), (g + 0.03, alto_b(g, u) + 0.12 * a),
                       (g - 0.01, lava_b(u) + 0.06), (g - 0.04, lava_b(u) - 0.12)]
            linha = []
            for d, y in perfil:
                q = LINHA[i] + NR[i] * (s * d)
                linha.append(G((q.x, y + chao(q.x, q.z), q.z)))
            grade.append(linha)
        lona(crosta, grade, CROSTA, quer=CIMA)
    # a lava da costura
    grade = []
    for i in range(N):
        g = costura_b(U[i])
        linha = []
        for f in (-1.0, -0.5, 0.0, 0.5, 1.0):
            q = LINHA[i] + NR[i] * (f * (g + 0.02))
            linha.append(G((q.x, lava_b(U[i]) + chao(q.x, q.z) + 0.02 * (1.0 - abs(f)), q.z)))
        grade.append(linha)
    lona(luz, grade, BRASA, quer=CIMA)
    rng = random.Random(6100)
    # as cascas boiando
    for k in range(48):
        u = rng.uniform(0.08, 0.92)
        p, tg, nr = em(u)
        g = costura_b(u)
        q = p + nr * rng.uniform(-0.45, 0.45) * g
        q.y = lava_b(u) + chao(q.x, q.z) + 0.03
        O.laje(cascas, G(q), g * rng.uniform(0.6, 1.0), 0.06, CROSTA, NADA, lados=6,
               rot=KA.gira(rx=rng.uniform(-6, 6), ry=rng.uniform(0, 360), rz=rng.uniform(-6, 6)), sem=6200 + k,
               torto=0.35)
    # as rachaduras acesas que descem pelos lados
    for k in range(20):
        u0 = rng.uniform(0.1, 0.9)
        s = rng.choice((-1.0, 1.0))
        g = costura_b(u0)
        comp = rng.uniform(0.9, max(1.0, largura_b(u0) - g - 0.3))
        deriva = rng.uniform(-0.035, 0.035)
        pts = []
        for j in range(11):
            t = j / 10.0
            u = u0 + deriva * t
            p, tg, nr = em(u)
            d = g + 0.12 + comp * t
            q = p + nr * s * d + tg * (rng.uniform(-0.12, 0.12) if 0 < j < 10 else 0.0)
            pts.append(G((q.x, alto_b(d, u) + chao(q.x, q.z) + 0.005, q.z)))
        O.tubo(luz, pts, lambda t: 0.035 * (1.0 - 0.7 * t) + 0.008, BRASA_FRACA, QUENTE, lados=4,
               secao=(0.35, 1.0), cima=(0.0, 1.0, 0.0))
        if rng.random() < 0.5:  # o galho
            j0 = rng.randint(3, 6)
            a0 = pts[j0]
            dirx = (pts[-1] - a0).normalized()
            lado = V((-dirx.z, 0.0, dirx.x)) * rng.choice((-1.0, 1.0))
            gal = [a0 + (dirx * 0.6 + lado) * (0.22 * j) + V((0.0, -0.01 * j, 0.0)) for j in range(5)]
            O.tubo(luz, gal, lambda t: 0.02 * (1.0 - 0.7 * t) + 0.006, BRASA_FRACA, QUENTE, lados=4,
                   secao=(0.35, 1.0), cima=(0.0, 1.0, 0.0))
    # as bolhas da crosta
    for k in range(5):
        u = rng.uniform(0.15, 0.85)
        p, tg, nr = em(u)
        s = rng.choice((-1.0, 1.0))
        d = costura_b(u) + rng.uniform(0.6, 0.6 + largura_b(u) * 0.45)
        q = p + nr * s * d
        r = rng.uniform(0.3, 0.6)
        O.bolha(crosta, G((q.x, alto_b(d, u) + chao(q.x, q.z) - r * 0.15, q.z)), (r, r * 0.3, r * 0.8), CROSTA,
                NADA, sub=2, ruido=0.2, sem=6300 + k, achata_base=-r * 0.2)
    pedrinhas(cascas, CROSTA, 10, lambda u: largura_b(u) - 0.2, lambda u: largura_b(u) + 1.4, 6400, quina=True)
    degelo(chao_m, poca, lambda d, u: d < largura_b(u) - 0.35, 6500)
    vap = []
    for k in range(8):
        u = 0.15 + 0.7 * k / 7.0
        p, tg, nr = em(u)
        vap.append((V((p.x, lava_b(u) + 1.7, p.z)), 0.6, 2.2))
    m.leitura = V((0.0, 0.0, 3.0))
    m.sonda = SONDA
    return m, vap


# ================================================================ C, os respiros

# (u, de lado, altura) de cada chaminé
CHAMINES = [(0.1, 0.25, 0.7), (0.27, -0.3, 1.7), (0.45, 0.2, 2.7), (0.6, -0.25, 1.3), (0.76, 0.3, 2.1),
            (0.9, -0.2, 0.8)]


_CH = []


def _chamines():
    if not _CH:
        for u, dd, h in CHAMINES:
            p, tg, nr = em(u)
            q = p + nr * dd
            _CH.append((q.x, q.z, h, 0.5 + 0.3 * h))
    return _CH


def masc_mineral(co, nr):
    x, z, h, rb = min(_chamines(), key=lambda c: (c[0] - co.x) ** 2 + (c[1] - co.z) ** 2)
    dc = math.hypot(co.x - x, co.z - z)
    n = noise.fractal(co * 0.7 + V((1.0, 4.0, 6.0)), 0.6, 2.0, 3)
    faixa = 0.5 + 0.5 * math.sin(co.y * 10.0 + n * 3.0)
    y = co.y - chao(co.x, co.z)
    if dc < rb * 1.5 and y > 0.42:  # a chaminé: as faixas de ocre, o enxofre na boca
        r = 0.85 * O.suave(0.4, 0.8, faixa)
        g = O.suave(h - 1.0, h - 0.2, co.y)
    else:  # os terraços: o enxofre perto, o ocre no meio, o sal branco longe
        r = 0.9 * (1.0 - O.suave(0.6, 2.0 + 0.3 * h, dc + 0.5 * n))
        g = 0.9 * (1.0 - O.suave(0.2, 1.0, dc + 0.4 * n))
    return (r, g, _pe(co, -0.02, 0.1))


def respiros():
    CUR.clear()
    CUR["degelo"] = (1.7, 1.6)
    m = KA.Marco()
    m.mascara[MINERAL] = masc_mineral
    m.mascara[DEGELO] = masc_degelo
    corpo = m.parte("Chamines", subdiv=1, ruido=0.03, desbaste=0.5)
    terr = m.parte("Terracos", subdiv=1, ruido=0.015, desbaste=0.5)
    chao_m = m.parte("Degelo", subdiv=0, ruido=0.0, desbaste=0.6, solido=False)
    poca = m.parte("Pocas", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    luz = m.parte("Brasa", subdiv=0, ruido=0.0, desbaste=1.0, solido=False)
    rng = random.Random(7100)
    vap = []
    # a rachadura: as duas beiras de mineral e o brilho fraco entre elas
    for s in (-1.0, 1.0):
        pts = []
        for i in range(3, N - 3):
            q = LINHA[i] + NR[i] * (s * (0.22 + 0.12 * afina(U[i])))
            pts.append(G((q.x, chao(q.x, q.z) + 0.05, q.z)))
        O.tubo(terr, pts, lambda t: 0.05 + 0.13 * afina(t), MINERAL, NADA, lados=8, secao=(0.55, 1.0),
               cima=(0.0, 1.0, 0.0), ruido=0.04, sem=7110 + int(s))
    grade = []
    for i in range(3, N - 3):
        w = 0.2 + 0.12 * afina(U[i])
        linha = []
        for f in (-1.0, 0.0, 1.0):
            q = LINHA[i] + NR[i] * (f * w)
            linha.append(G((q.x, chao(q.x, q.z) + 0.035, q.z)))
        grade.append(linha)
    lona(luz, grade, BRASA_FRACA, quer=CIMA)
    # as chaminés, com os terraços em volta e a boca acesa
    for k, (x, z, h, rb) in enumerate(_chamines()):
        y0 = chao(x, z)
        rt = 0.2 + 0.05 * h
        perfil = [(rb * 1.25, y0 - 0.25), (rb * 1.12, y0 + 0.08), (rb * 0.9, y0 + 0.3 * h), (rb * 0.62, y0 + 0.55 * h),
                  (rt * 1.35, y0 + 0.82 * h), (rt * 1.12, y0 + h), (rt * 0.78, y0 + h + 0.04),
                  (rt * 0.58, y0 + h - 0.25), (rt * 0.48, y0 + h - 0.8)]
        AA.torno(corpo, G((x, 0.0, z)), perfil, MINERAL, 7200 + k * 7, lados=40,
                 camadas=AA.estratos(7300 + k, passo=0.22, forca=0.035), forma=0.13)
        O.bolha(luz, G((x, y0 + h - 0.7, z)), (rt * 0.55, 0.12, rt * 0.55), BRASA, QUENTE, sub=2, ruido=0.1,
                sem=7400 + k)
        raios = [1.0, 0.74, 0.52, 0.34]
        for j, f in enumerate(raios):
            r = (0.95 + 0.6 * h) * f
            off = V((rng.uniform(-0.25, 0.25), 0.0, rng.uniform(-0.25, 0.25))) * r
            O.laje(terr, G((x + off.x, y0 + 0.05 + 0.1 * j, z + off.z)), r, 0.16, MINERAL, NADA, lados=12,
                   rot=KA.gira(ry=rng.uniform(0, 360)), sem=7500 + k * 5 + j, torto=0.3)
        if h >= 1.3:  # a poça quente no terraço de cima
            a = rng.uniform(0, TAU)
            r1 = (0.95 + 0.6 * h) * 0.74
            px, pz = x + math.cos(a) * r1 * 0.6, z + math.sin(a) * r1 * 0.6
            O.laje(poca, G((px, y0 + 0.05 + 0.1 + 0.09, pz)), r1 * 0.32, 0.02, PECAS, POCA_QUENTE, lados=10,
                   sem=7600 + k, torto=0.3)
        vap.append((V((x, y0 + h + 1.2 + 0.2 * h, z)), 0.32 + 0.08 * h, 1.4 + 0.35 * h))
    for k in range(8):  # os terraços soltos pela rachadura
        u = rng.uniform(0.05, 0.95)
        p, tg, nr = em(u)
        q = p + nr * rng.uniform(-0.6, 0.6)
        O.laje(terr, G((q.x, chao(q.x, q.z) + 0.04, q.z)), rng.uniform(1.0, 1.8), 0.12, MINERAL, NADA, lados=12,
               rot=KA.gira(ry=rng.uniform(0, 360)), sem=7700 + k, torto=0.3)
    degelo(chao_m, poca, lambda d, u: False, 7800)
    m.leitura = V((0.0, 0.0, 3.0))
    m.sonda = SONDA
    return m, vap


# ================================================================ a folha

CAMINHOS = {
    "A": ("A fenda", "o chão rachado de verdade: a vala rasa, a boca estreita e funda com a brasa só lá embaixo, as "
          "lajes da crosta levantadas na beira e o enxofre na boca", fenda),
    "B": ("A costura de brasa", "a crosta inchada como uma cicatriz, partida em zigue-zague no alto: a lava viva na "
          "costura com as cascas boiando e as rachaduras acesas descendo pelos lados", costura),
    "C": ("Os respiros", "a fila de chaminés de mineral (sal, ocre, enxofre) em cima da rachadura, cada uma com a boca "
          "acesa e o jato de vapor; os terraços em volta com as poças quentes", respiros),
}
# as vistas no jogo: (de, para, lente)
VISTAS = {
    "geral": ((-8.5, 10.5, 12.5), (0.6, -0.6, 0.0), 26.0),
    "lado": ((2.0, 2.4, 14.5), (0.6, 0.0, 0.0), 30.0),
    "perto": ((1.2, 3.0, 3.9), (0.2, -1.8, -0.3), 24.0),
    "noite": ((-6.5, 7.5, 9.5), (0.6, -0.4, 0.0), 28.0),
}
PERTO = {"B": ((1.6, 2.7, 4.3), (0.3, 0.1, -0.2), 26.0), "C": ((2.6, 3.0, 6.0), (0.4, 0.9, 0.0), 28.0)}


def montar(chave, noite):
    """A cena do caminho `chave` no Cycles (de dia ou de noite)."""
    marco, vap = CAMINHOS[chave][2]()
    # (na cena do kit, as partes ficam nas coordenadas do jogo: o relevo e as câmeras também)
    KA.RELEVO_EXTRA = extra
    KA.RELEVO_RAIO = 14.0
    amb = KA.AMBIENTES["gelo_fissura_noite" if noite else "gelo_fissura"]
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
        bmesh.ops.transform(t, matrix=K.G2B.to_4x4(), verts=t.verts)
        me = bpy.data.meshes.new(nome)
        t.to_mesh(me)
        t.free()
        for mt in mats:
            me.materials.append(mt)
        sc.collection.objects.link(bpy.data.objects.new(nome, me))
    sp, rumo = marco.sonda
    KA._sonda(V((sp.x, sp.y, -sp.z)), rumo)
    vapores(vap, 0.6 if noite else 0.45)
    if noite:  # a luz da brasa na cena (a da malha acesa sozinha acende pouco o vapor)
        for k in range(3):
            p, tg, nr = em(0.25 + 0.25 * k)
            lz = bpy.data.lights.new("brasa%d" % k, "POINT")
            lz.energy = 900.0
            lz.color = (1.0, 0.45, 0.15)
            lz.shadow_soft_size = 1.5
            ob = bpy.data.objects.new("brasa%d" % k, lz)
            ob.location = K.G2B @ V((p.x, 0.3, p.z))
            sc.collection.objects.link(ob)
    return sc


def fotografar(chave):
    os.makedirs(SAIDA, exist_ok=True)
    for noite in (False, True):
        sc = montar(chave, noite)
        for vista, (de, para, lente) in VISTAS.items():
            if (vista == "noite") != noite:
                continue
            if vista == "perto" and chave in PERTO:
                de, para, lente = PERTO[chave]
            KA._camera(sc, de, para, lente)
            sc.render.filepath = os.path.join(SAIDA, "%s_%s.png" % (chave, vista))
            bpy.ops.render.render(write_still=True)
            print("FOTO", sc.render.filepath)


def folha():
    chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
    L, A = 480, 270
    rot = (("geral", "de cima"), ("lado", "de lado"), ("perto", "de perto"), ("noite", "de noite"))
    h = ["<html><body style='margin:0;background:#16191e;font:15px Helvetica,sans-serif;color:#e8e2d6'>",
         "<div style='padding:14px 18px 4px;font-size:22px;letter-spacing:1px'>A FISSURA · três caminhos em alta "
         "<span style='font-size:14px;color:#9aa'>(Cycles, texturas CC0, no gelo; a sonda dá a escala)</span></div>"]
    for k, (nome, txt, _) in CAMINHOS.items():
        h.append("<div style='padding:10px 18px 0'><b style='font-size:19px;color:#f0b47a'>%s · %s</b> "
                 "<span style='color:#b8b2a6'>— %s</span></div>" % (k, nome, txt))
        h.append("<div style='display:flex;gap:6px;padding:6px 18px'>")
        for v, r in rot:
            h.append("<div style='position:relative'><img src='file://%s/%s_%s.png' style='width:%dpx;height:%dpx;"
                     "display:block;border-radius:4px'><div style='position:absolute;left:8px;bottom:6px;"
                     "font-size:13px;color:#fff;text-shadow:0 1px 3px #000'>%s</div></div>" % (SAIDA, k, v, L, A, r))
        h.append("</div>")
    h.append("</body></html>")
    saida = os.path.join(SAIDA, "folha.png")
    with open(saida + ".html", "w") as f:
        f.write("".join(h))
    W, H = 4 * L + 54, 56 + len(CAMINHOS) * (A + 46) + 16
    subprocess.run([chrome, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + saida, "--window-size=%d,%d" % (W, H),
                    "file://" + saida + ".html"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    os.remove(saida + ".html")
    print("FOLHA", saida)


def jogo():
    """A fenda (o A, escolhido em 2026-12-11) para o jogo: assets/fissura/fenda.glb."""
    JOGO[0] = True
    m, _ = fenda()
    m.alvo, m.col_alvo = 22000, 2500
    KA.exportar(m, os.path.join(RAIZ, "assets", "fissura", "fenda.glb"))


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    O.material("pecas")
    if "jogo" in args:
        jogo()
        return
    KA.PELES.update(PELES_FOLHA)
    so = [a for a in args if a in CAMINHOS]
    if "folha" not in args or so:
        for chave in CAMINHOS:
            if so and chave not in so:
                continue
            fotografar(chave)
    folha()


if __name__ == "__main__":
    main()
