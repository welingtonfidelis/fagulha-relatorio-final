"""A nave de quem veio antes (relatório §234–§235): as três quedas da nave da base, no plano do lugar.

A nave caída é a nave da base (`tools/base_blender.py`, `build_nave`) que não conseguiu pousar. Pedido dele
(2026-12-10): as pernas dobradas, para ficar claro que o pouso deu errado, e o casco encostado no chão (as pétalas são
painéis frágeis: nenhuma escora a nave). E as três quedas da folha (`tools/rascunhos_nave_caida.py`), sorteadas pela
semente do planeta, para a nave não se repetir igual de um planeta para o outro:

- a: de lado. Entrou baixa, raspou e escorregou até deitar; o rastro vem de trás dela.
- b: sentada e torta. Desceu rápido demais, as pernas cederam abertas, a barriga cavou de um lado.
- c: de cabeça para baixo. Capotou e bateu de topo; as pernas para o ar.

Este arquivo é só números e contas (sem o Blender): o `tools/base_blender.py` monta o modelo de cada queda
(`assets/lugares/nave_caida_<q>.glb`, o mesmo nos quatro biomas) e o `tools/rascunhos_biomas.py` põe o enfeite de cada
bioma em volta (o rastro, a cratera, a areia, o gelo, os cipós, a água), nos pontos do casco que `ponto` dá.

Coordenadas do jogo (Godot): y para cima, a frente da nave em -Z. O meio do lugar em (0, 0, 0). A folha dos biomas
desenha com z ao contrário (`folha`).
"""
import math

QUEDAS = "abc"

# O casco afunda mais em cada bioma (m, além do `afunda` da queda): a areia cobre, a água sobe. O jogo baixa o casco
# (não as peças soltas) por isto, pelas medidas do lugar (`afunda`).
AFUNDA_BIOMA = {"deserto": 0.6, "gelo": 0.3, "floresta": 0.0, "alagado": 1.6}

# o ponto da leitura e a sonda morta no pé da nave (rascunhos_lugares.PONTO_C1, no jogo): nada da queda cai ali
LEITURA = (8.0, -9.5)


def _poses_b_pe(r, torce, k, y0=1.0, t=12.0):
    """A altura do pé `k` da queda b no chão inclinado dela (no espaço da nave): o chão sobe para o lado +Z, que é o
    lado que afunda quando a nave é posta torta (12° em volta de X)."""
    a = math.radians(30.0 + k * 60.0 + torce)
    return y0 + math.cos(a) * r * math.tan(math.radians(t)) + 0.35


def _pernas_b():
    cru = [(0, (6.8, 3.0), 9.0, 12.0), (1, (7.3, 3.8), 9.8, 0.0), (2, (7.0, 4.8), 9.0, -10.0),
           (3, (6.9, 5.0), 8.6, 6.0), (4, (7.1, 4.2), 9.4, 14.0)]
    out = [None] * 6
    for k, j, rp, t in cru:
        out[k] = {"joelho": j, "pe": (rp, _poses_b_pe(rp, t, k)), "torce_pe": t}
    out[5] = {"quebra": True, "joelho": (6.9, 3.2)}
    return out


# Cada queda:
#   pernas: as seis (k = 0..5, a 30° + k·60° em volta do eixo; `build_nave(pernas)`): joelho e pé em (raio, altura),
#     torção em graus, `quebra` partida no joelho;
#   giro: as rotações do casco, aplicadas da direita para a esquerda (como Basis(eixo, ângulo) * ... no Godot);
#   centro: onde fica o meio do casco (x, z); afunda: o casco este tanto dentro do chão;
#   petalas: as que ficam presas, k -> graus a partir de aberta (99,5 = fechada); as outras vão soltas;
#   rampa / mastro: presos (graus; o mastro em volta de um eixo) ou None (soltos);
#   soltas: (peça, x, z, rumo em graus, inclinação em graus) das peças no chão, pelo meio delas;
#   chapas: (x, z, rumo, inclinação, (largura, altura, espessura)) das chapas arrancadas do casco, no chão;
#   arrancar: as faces do casco (k = 0..7, 0 em +Z) sem a chapa de fora;
#   amassar: (ponto, raio, fundo) no espaço da nave: o casco afunda para dentro ali.
DADOS = {
    "a": {
        "pernas": [{"quebra": True, "joelho": (6.9, 6.2)},
                   {"joelho": (7.2, 7.5), "pe": (9.6, 10.5), "torce_pe": 18.0},
                   {"joelho": (6.6, 4.2), "pe": (8.0, 1.0), "torce_pe": -12.0},
                   {"joelho": (4.9, 7.0), "pe": (5.0, 9.8), "torce_pe": 10.0},
                   {"joelho": (4.8, 7.4), "pe": (4.9, 10.4)},
                   {"joelho": (4.9, 6.9), "pe": (5.1, 9.6), "torce_pe": -8.0}],
        # deitada sobre o lado -X; o topo aponta para trás, para o rastro (que vem de +X+Z)
        "giro": [("y", 145.6), ("z", 86.0)],
        "centro": (1.0, 1.0), "afunda": 0.5,
        "petalas": {1: 48.0}, "rampa": 62.0, "mastro": None,
        # (o casco deitado vai do pé, no centro, até o topo, uns 12 m para o rastro)
        "soltas": [("Petala_0", 16.5, 12.5, 35.0, 4.0), ("Petala_3", -9.5, 11.0, 115.0, -3.0),
                   ("Petala_2", 18.0, -1.5, 70.0, 6.0),
                   ("Mastro_baixo", 22.5, 17.0, 30.0, 3.0), ("Mastro_cima", 12.0, 18.5, 100.0, -4.0)],
        "chapas": [(4.0, 14.0, 40.0, 8.0, (2.5, 4.8, 0.35)), (16.0, 1.0, 110.0, -6.0, (2.7, 6.2, 0.36))],
        "arrancar": [2, 1],
        "amassar": [((-4.6, 7.0, 0.0), 3.6, 0.9), ((-3.4, 11.6, 0.0), 2.6, 0.7), ((-4.0, 3.0, 2.5), 2.2, 0.5)],
        # o rastro: de onde raspou até a nave (x, z); a areia empurrada na frente dela
        "rastro": [(23.0, 16.0), (13.0, 9.0), (4.5, 3.4)],
        "frente": (-6.0, -3.0),
    },
    "b": {
        "pernas": _pernas_b(),
        # torta 12° para o lado +Z da nave, que fica virado para longe da leitura
        "giro": [("y", -36.9), ("x", 12.0)],
        "centro": (1.0, 1.0), "afunda": None,  # (pelos pés: o chão inclinado das pernas, `apoio`)
        "apoio": (0.0, 1.0, 0.0),
        "petalas": {0: 66.0, 1: 18.0, 3: 92.0}, "rampa": None, "mastro": ((1.0, 0.0, 0.4), 38.0),
        "soltas": [("Petala_2", -10.0, 15.5, -37.0, 3.0), ("Rampa", -10.0, -5.0, 100.0, 0.0)],
        "chapas": [(-12.0, 2.0, 60.0, 5.0, (2.7, 6.2, 0.36)), (6.0, 13.0, 160.0, -4.0, (2.5, 4.8, 0.35))],
        "arrancar": [0],
        "amassar": [((0.0, 1.9, 3.8), 3.0, 0.6), ((2.6, 2.6, 3.6), 2.0, 0.4)],
        "cratera": (1.0, 1.0, 8.0),
    },
    "c": {
        "pernas": [{"joelho": (6.55, 5.85), "pe": (7.9, 0.0)},
                   {"joelho": (6.4, 3.6), "pe": (5.2, 0.0)},
                   {"joelho": (6.0, 3.0), "pe": (4.0, 0.6), "torce_pe": 20.0},
                   {"quebra": True, "joelho": (6.6, 5.2)},
                   {"joelho": (6.6, 4.0), "pe": (6.0, -0.6)},
                   {"joelho": (6.2, 3.4), "pe": (4.6, 0.4), "torce_pe": -15.0}],
        "giro": [("y", 15.0), ("z", 10.0), ("x", 180.0)],
        "centro": (1.0, 1.0), "afunda": 1.0,
        "petalas": {}, "rampa": 124.4, "mastro": None,
        "soltas": [("Petala_1", 14.0, 4.5, 75.0, -5.0), ("Petala_3", -12.5, -2.0, 250.0, 4.0),
                   ("Petala_0", 3.0, 15.0, 10.0, 6.0), ("Petala_2", -9.0, 12.0, 140.0, -3.0),
                   ("Mastro_baixo", 15.5, 15.0, 160.0, 2.0), ("Mastro_cima", -4.5, -13.0, 35.0, -3.0)],
        "chapas": [(11.0, -3.0, 20.0, 6.0, (2.5, 4.8, 0.35)), (-15.0, 6.0, 80.0, -5.0, (2.7, 6.2, 0.36))],
        "arrancar": [2, 5],
        "amassar": [((0.0, 12.0, 0.0), 4.6, 1.0), ((3.0, 11.0, -2.0), 2.4, 0.6)],
        "cratera": (1.0, 1.0, 7.0),
    },
}


# ---------------------------------------------------------------- as contas

def _rot(eixo, graus):
    """A matriz de Basis(eixo, ângulo) do Godot (a rotação de mão direita), por linhas."""
    if isinstance(eixo, str):
        eixo = {"x": (1.0, 0.0, 0.0), "y": (0.0, 1.0, 0.0), "z": (0.0, 0.0, 1.0)}[eixo]
    n = math.sqrt(sum(c * c for c in eixo))
    x, y, z = (c / n for c in eixo)
    a = math.radians(graus)
    c, s, t = math.cos(a), math.sin(a), 1.0 - math.cos(a)
    return ((t * x * x + c, t * x * y - s * z, t * x * z + s * y),
            (t * x * y + s * z, t * y * y + c, t * y * z - s * x),
            (t * x * z - s * y, t * y * z + s * x, t * z * z + c))


def _mul(a, b):
    return tuple(tuple(sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)) for i in range(3))


def _aplicar(m, p):
    return tuple(sum(m[i][k] * p[k] for k in range(3)) for i in range(3))


def giro(q):
    """A rotação do casco da queda `q` (por linhas)."""
    m = ((1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0))
    for eixo, graus in DADOS[q]["giro"]:
        m = _mul(m, _rot(eixo, graus))
    return m


def _contorno():
    """Pontos do contorno do casco (no espaço da nave, sem as pernas): o octógono em várias alturas e os jatos."""
    pts = []
    for i in range(16):
        a = i * math.tau / 16
        for r, y in ((3.45, 1.9), (4.3, 3.4), (4.6, 3.3), (4.6, 8.9), (4.6, 11.1), (4.05, 11.45), (3.5, 12.0)):
            pts.append((math.sin(a) * r, y, math.cos(a) * r))
    for k in range(4):
        a = math.radians(45.0 + k * 90.0)
        for d in (-0.68, 0.68):
            pts.append((math.sin(a) * (2.25 + d), 1.15, math.cos(a) * (2.25 + d)))
    return pts


def transformacao(q):
    """(rotação, deslocamento): leva um ponto da nave (de pé, no meio em 0) ao lugar, com o casco no chão."""
    d = DADOS[q]
    m = giro(q)
    if d.get("apoio"):
        y = -_aplicar(m, d["apoio"])[1]
    else:
        y = -d["afunda"] - min(_aplicar(m, p)[1] for p in _contorno())
    return m, (d["centro"][0], y, d["centro"][1])


def ponto(q, p, bioma=None):
    """O ponto `p` da nave (de pé) no lugar, na queda `q`, com o casco afundado do bioma."""
    m, t = transformacao(q)
    r = _aplicar(m, p)
    return (r[0] + t[0], r[1] + t[1] - AFUNDA_BIOMA.get(bioma, 0.0), r[2] + t[2])


def folha(p):
    """Um ponto do jogo no desenho da folha dos biomas (z ao contrário)."""
    return (p[0], p[1], -p[2])


def perna(q, k):
    """A perna `k` da queda `q` em pontos da nave: o quadril, o joelho e (se não quebrou) o pé."""
    pose = DADOS[q]["pernas"][k] or {}
    a = math.radians(30.0 + k * 60.0)
    aj = a + math.radians(pose.get("torce_joelho", 0.0))
    ap = a + math.radians(pose.get("torce_pe", 0.0))
    rj, yj = pose.get("joelho", (6.55, 5.85))
    out = [(math.sin(a) * 4.25, 5.45, math.cos(a) * 4.25), (math.sin(aj) * rj, yj, math.cos(aj) * rj)]
    if not pose.get("quebra"):
        rp, yp = pose.get("pe", (7.65, 0.35))
        out.append((math.sin(ap) * rp, yp, math.cos(ap) * rp))
    return out


def sorteio(semente):
    """A queda do planeta da `semente` (o mesmo sorteio do jogo, `LugaresVisual.queda_de`)."""
    return QUEDAS[(semente * 613 + 17) % 3]
