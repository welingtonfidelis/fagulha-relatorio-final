#!/usr/bin/env python3
"""Os lugares de estudo por bioma (docs/VISUAL-LUGARES.md §8): a folha 2D dos quatro biomas, com a sonda RECON-02 do
jogo ao lado para a escala.

Em cada bioma (deserto, gelo, floresta, alagado):
  - a pergunta difícil em destaque: de dia, com o drone lendo e a sonda de guarda, e de noite;
  - seis lugares: uma resposta comum na cara do bioma (a água; no deserto, o abrigo), a ossada do bicho de lá (cada
    bioma tem o seu: pedido dele), os dois achados só dele, o marco só dele e a nave de quem veio antes no estado
    do bioma.
O chão de cada bioma tem as cores do jogo (`Mundo`, scripts/mundo/mundo.gd).

Usa as peças da folha dos lugares (`rascunhos_lugares.py`), que usa o motor das folhas da sonda (`proposta_sonda.py`).

Rodar: python3 tools/rascunhos_biomas.py  ->  tools/capturas/lugares/folha_biomas.png (e folha_biomas_<bioma>.png)
Metros; y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import random

import proposta_sonda as ps
import rascunhos_base as rb
import rascunhos_lugares as rl
from proposta_sonda import Peca, caixa, cilindro, esfera, loft, prisma_y
from rascunhos_base import C, P, disco, faixa, luz, mover, poca, viga
from rascunhos_lugares import (FUMO, L, VAPOR, achatar, angulo_para, ao_redor, baliza, cristal, inseto, lajes, lerp,
                               lido_ate, linha, mancha, monolito, nuvem, recolorir, rego, rocha, rot, transformar)

B_COR = rl.B_COR

# Ligado pelo exportador do jogo (`tools/lugares_glb.py`): as esferas pequenas e repetidas (as pétalas, o pólen, os
# bulbos, as copas, os ovos) com menos gomos e os cipós da colmeia em passos maiores, para os lugares da floresta caberem
# em 15 mil triângulos (relatório §213). A folha fica como era.
JOGO = False
# os biomas cujo marco o jogo tira do Blender (tools/marcos_blender.py → <bioma>/marco.glb, relatório §236): no
# arquivo do lugar ficam só o chão pintado e o enfeite (as árvores, os fungos, os juncos, a água)
MARCO_3D = set()


def _so_chao(pecas):
    return [p for p in pecas if p.vies <= -9000.0]


def gomos(n, m):
    """Os gomos de uma esfera pequena: `n` em volta e `m` de um polo ao outro; no jogo, uns dois terços."""
    return (max(4, round(n * 0.67)), max(2, round(m * 0.67))) if JOGO else (n, m)


# as cores de cada bioma (o chão é o do jogo; o resto, tons do mesmo chão)
D = {"chao": "#9c603b", "mancha": "#87492b", "duna": "#b37148", "duna2": "#a5653f", "rocha": "#7d452b",
     "rocha2": "#62351f", "estrato": "#93583a", "fenda": "#1f130d", "agua_funda": "#27616b", "vidro": "#cfe3d8",
     "vidro2": "#a9c9be", "queimado": "#3c271b", "casca": "#c9a77a", "casca2": "#a28159", "furo": "#2a1a12"}
G = {"chao": "#c2ccdb", "mancha": "#a8bad3", "neve": "#eef2f8", "neve2": "#d8e0eb", "rocha": "#5e6479",
     "rocha2": "#4b5064", "gelo": "#a3c6e4", "gelo2": "#84abd2", "lago": "#8fb5d8", "lago_fundo": "#2d4a6b",
     "racha": "#4a6890", "molhado": "#4c4b53", "poca": "#3f6f86", "transl": "#b9def5", "bicho": "#1c2539",
     "pingente": "#d4ebf8", "quitina": "#28324c", "risco": "#eef5fc"}
# (o gelo que se vê através vai aceso: assim a cor fica chapada e o grupo transparente a acha no desenho)
F = {"chao": "#3e2b4c", "mancha": "#21443e", "musgo": "#2f5c50", "musgo2": "#4a3a5c", "tronco": "#47303f",
     "tronco2": "#38263a", "copa": "#335c57", "copa2": "#5d3a6b", "bulbo": "#45b8a3", "bulbo2": "#b74fb0",
     "rocha": "#3a3e3a", "petala": "#9d3a6c", "petala2": "#d0749e", "visgo": "#e0cd6a", "agua": "#2f8088",
     "folha": "#2c5550", "fundo": "#2a1d27", "osso": "#cfc6ae"}
A = {"chao": "#5a685a", "mancha": "#5f6549", "lama": "#40392b", "agua": "#3a5864", "agua2": "#44626d",
     "limo": "#5a6a3c", "rocha": "#5b625b", "rocha2": "#474d48", "ilha": "#6e7c55", "junco": "#7f8c52",
     "pendao": "#5a3a24", "tronco": "#3a342b", "copa": "#425b39", "limpa": "#48c8d2", "onda": "#a9e6ea",
     "ovo": "#d8cfb0", "veia": "#6c4b7c", "folha": "#4f6a3a"}

# o que acende de noite (a cor do dia -> a da noite) e o que se vê através
rl.NOITE_COR.update({
    D["agua_funda"]: "#55e8f4", D["vidro"]: "#9ff7de", D["vidro2"]: "#7fe0c6",
    G["lago_fundo"]: "#3aa9cc", G["poca"]: "#55d8ee",
    F["bulbo"]: "#7dffe6", F["bulbo2"]: "#ff7af0", F["petala2"]: "#ff8fc8", F["visgo"]: "#fff07a", F["agua"]: "#55e8f4",
    A["limpa"]: "#6ff2ff", A["onda"]: "#b8fbff", A["veia"]: "#c47aff",
})
TRANSL_N = "#2b4a66"
# a água pintada no chão: no jogo, com as marolas e as gotas da água dos lagos (relatório §214)
AGUA = {D["agua_funda"], G["poca"], F["agua"], A["agua"], A["agua2"], A["limpa"], rl.L["agua"]}
rl.TRANSP.update({G["transl"]: 0.45, TRANSL_N: 0.5})
rl.NOITE_TRANSP[G["transl"]] = TRANSL_N
rb.EMITE.update(set(rl.NOITE_COR.values()))

# ---------------------------------------------------------------- ajudas


def cortar(pecas, y0):
    """Corta o que fica abaixo de y0 (o que afunda na areia, no gelo ou na água)."""
    out = []
    for p in pecas:
        faces = []
        for f in p.faces:
            g = []
            n = len(f)
            for i in range(n):
                a, b = f[i], f[(i + 1) % n]
                da, db = a[1] - y0, b[1] - y0
                if da >= 0:
                    g.append(a)
                if (da >= 0) != (db >= 0):
                    g.append(lerp(a, b, da / (da - db)))
            if len(g) >= 3:
                faces.append(g)
        if faces:
            out.append(Peca(faces, p.cor, emite=p.emite, grupo=p.grupo, vies=p.vies, contorno=p.contorno))
    return out


def descer(pecas, dy):
    return transformar(pecas, lambda q: (q[0], q[1] - dy, q[2]))


def escalar(pecas, sx, sy, sz):
    return transformar(pecas, lambda q: (q[0] * sx, q[1] * sy, q[2] * sz))


def bezier(p0, p1, p2, p3, n):
    pts = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        pts.append(tuple(u ** 3 * p0[j] + 3 * u * u * t * p1[j] + 3 * u * t * t * p2[j] + t ** 3 * p3[j]
                         for j in range(3)))
    return pts


def tubo(pts, r0, r1, cor, n=7, **kw):
    out = []
    m = len(pts) - 1
    for i in range(m):
        out.append(cilindro(pts[i], pts[i + 1], r0 + (r1 - r0) * i / m, r0 + (r1 - r0) * (i + 1) / m, n=n, cor=cor,
                            **kw))
    return out


def ramos(b, d, l, r_, niveis, rng, cor, abre=0.55, sobe=0.2, emite=False):
    """Um galho que se abre em galhos menores (o vidro de raio, os chifres)."""
    t = (b[0] + d[0] * l, b[1] + d[1] * l, b[2] + d[2] * l)
    out = [cilindro(b, t, r_, r_ * 0.72, n=6, cor=cor, emite=emite)]
    if niveis > 0:
        for _ in range(2 if rng.random() < 0.7 else 1):
            nd = (d[0] + rng.uniform(-abre, abre), d[1] + rng.uniform(-0.1, sobe), d[2] + rng.uniform(-abre, abre))
            k = math.sqrt(sum(x * x for x in nd)) or 1.0
            out += ramos(t, tuple(x / k for x in nd), l * 0.72, r_ * 0.72, niveis - 1, rng, cor, abre, sobe, emite)
    return out


def monte(c, r_, h, cor, sem=1, contorno=False):
    """Uma duna, um monte de neve, um banco de lama."""
    return rocha(c, r_, h, sem=sem, cor=cor, n=12, perfil=((0.0, 1.0), (0.35, 0.86), (0.7, 0.55), (1.0, 0.18)),
                 contorno=contorno)


def mesa(c, r_, h, sem, cores):
    """A mesa do deserto: camadas de arenito, de topo chato."""
    out = []
    for j in range(4):
        out.append(rocha((c[0], c[1] + h * j / 4, c[2]), r_ * (1 - 0.05 * j), h / 4, sem=sem, cor=cores[j % 2], n=9,
                         perfil=((0.0, 1.0), (1.0, 0.97))))
    return out


def chapa(qs, esp, cor, **kw):
    """Uma chapa fina por quatro (ou três) pontos: as cascas ocas."""
    a, b, c = qs[0], qs[1], qs[2]
    u = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    v = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    k = math.sqrt(sum(x * x for x in n)) or 1.0
    n = tuple(x / k * esp / 2 for x in n)
    return P(loft([[(q[0] - n[0], q[1] - n[1], q[2] - n[2]) for q in qs],
                   [(q[0] + n[0], q[1] + n[1], q[2] + n[2]) for q in qs]]), cor, **kw)


def juncos(c, n, rng, raio=1.2, alto=(1.2, 2.4), cor=None):
    out = []
    for _ in range(n):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0, raio)
        b = (c[0] + math.cos(a) * d, 0.0, c[2] + math.sin(a) * d)
        h = rng.uniform(*alto)
        t = (b[0] + rng.uniform(-0.35, 0.35), h, b[2] + rng.uniform(-0.35, 0.35))
        out.append(cilindro(b, t, 0.06, 0.02, n=4, cor=cor or A["junco"]))
        if rng.random() < 0.35:
            out.append(cilindro(lerp(b, t, 0.78), lerp(b, t, 0.95), 0.1, 0.07, n=5, cor=A["pendao"]))
    return out


def pingente(p, l, r_=0.22, cor=None):
    return cilindro(p, (p[0], p[1] - l, p[2]), r_, 0.02, n=6, cor=cor or G["pingente"])


def arvore(c, h, sem, tronco=None, copa=None, copa2=None, bulbo=None):
    """A árvore da floresta: o tronco, a copa em cúpulas achatadas e os bulbos pendurados (acendem de noite)."""
    rng = random.Random(sem)
    tronco, copa, copa2, bulbo = tronco or F["tronco"], copa or F["copa"], copa2 or F["copa2"], bulbo or F["bulbo"]
    b = (c[0], 0.0, c[2])
    t = (c[0] + rng.uniform(-0.5, 0.5), h, c[2] + rng.uniform(-0.5, 0.5))
    m = lerp(b, t, 0.55)
    out = [cilindro(b, m, 0.3 + h * 0.035, 0.22 + h * 0.022, n=8, cor=tronco),
           cilindro(m, t, 0.22 + h * 0.022, 0.15, n=8, cor=tronco)]
    for k in range(4):
        a = k * math.tau / 4 + rng.uniform(0, 1)
        out.append(cilindro((c[0], 0.9, c[2]), (c[0] + math.cos(a) * 1.5, 0.0, c[2] + math.sin(a) * 1.5), 0.28, 0.08,
                            n=6, cor=tronco))
    for k, (dx, dy, dz, rr) in enumerate(((0.0, 0.0, 0.0, 0.3), (0.18, -0.08, 0.1, 0.2), (-0.16, -0.05, -0.12, 0.22))):
        y0 = t[1] + dy * h
        cn, cm = (10, 4) if JOGO else (12, 5)
        out += achatar([esfera((t[0] + dx * h, y0, t[2] + dz * h), rr * h, -25.0, 90.0, n=cn, m=cm,
                               cor=copa2 if k == 1 else copa)], 0.5, y0)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0.15, 0.3) * h
        top = (t[0] + math.cos(a) * d, t[1] - 0.12 * h, t[2] + math.sin(a) * d)
        bot = (top[0], top[1] - rng.uniform(0.6, 1.4), top[2])
        out.append(viga(top, bot, 0.03, tronco))
        bn, bm = gomos(8, 4)
        out.append(esfera(bot, 0.22, n=bn, m=bm, cor=bulbo))
    return out


def ossos_soltos(n, rng, raio0, raio1, cor=None, c=(0.0, 0.0, 0.0)):
    out = []
    for _ in range(n):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(raio0, raio1)
        p = (c[0] + math.cos(a) * d, 0.1, c[2] + math.sin(a) * d)
        b = rng.uniform(0, math.tau)
        out.append(viga(p, (p[0] + math.cos(b) * 1.3, 0.14, p[2] + math.sin(b) * 1.3), 0.11, cor or L["osso2"]))
    return out


def rot_ponto(q, rx=0.0, rz=0.0):
    ax, az = math.radians(rx), math.radians(rz)
    x, y, z = q
    y, z = y * math.cos(ax) - z * math.sin(ax), y * math.sin(ax) + z * math.cos(ax)
    x, y = x * math.cos(az) - y * math.sin(az), x * math.sin(az) + y * math.cos(az)
    return (x, y, z)


# ---------------------------------------------------------------- a nave de quem veio antes, em cada bioma
# A nave caída é a nave da base (relatório §235): o modelo vem do Blender (tools/base_blender.py → assets/lugares/
# nave_caida_<q>.glb, o mesmo nos quatro biomas), nas três quedas de tools/nave_caida.py, sorteadas pela semente do
# planeta. Aqui fica só o enfeite de cada bioma em volta dela, um por queda (`<bioma>/nave_<q>.glb`): o rastro (a) ou
# a cratera (b, c), a terra empurrada, os caquinhos, e a areia, o gelo, os cipós e a água nos pontos do casco que
# `nave_caida.ponto` dá. A folha 2D dos biomas desenha só o enfeite (a nave não está nela).

import nave_caida as nc  # noqa: E402


def _f(x, z, y=0.0):
    """Um ponto do jogo (x, z) no desenho da folha (z ao contrário)."""
    return (x, y, -z)


def _casco(q, p, bioma):
    """O ponto `p` da nave (de pé) no desenho da folha, na queda `q`."""
    return nc.folha(nc.ponto(q, p, bioma))


def _eixo(q, bioma):
    """O eixo do casco no chão do jogo: (x, z) do pé e do topo."""
    a, b = nc.ponto(q, (0.0, 1.15, 0.0), bioma), nc.ponto(q, (0.0, 12.0, 0.0), bioma)
    return (a[0], a[2]), (b[0], b[2])


def _livre(q, bioma, x, z, folga):
    """O ponto (x, z) do jogo está a `folga` m do casco (4,6 m em volta do eixo), das peças soltas, das chapas e da
    leitura?"""
    (ax, az), (bx, bz) = _eixo(q, bioma)
    dx, dz = bx - ax, bz - az
    t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / max(dx * dx + dz * dz, 1e-6)))
    if math.hypot(x - ax - dx * t, z - az - dz * t) < 4.6 + folga:
        return False
    d = nc.DADOS[q]
    for _, sx, sz, *_r in d["soltas"]:
        if math.hypot(x - sx, z - sz) < 4.5 + folga:
            return False
    for cx, cz, *_r in d["chapas"]:
        if math.hypot(x - cx, z - cz) < 3.0 + folga:
            return False
    return math.hypot(x - nc.LEITURA[0], z - nc.LEITURA[1]) > 3.5 + folga


def _rentes(q, bioma, n, longe=3.5):
    """Até `n` pontos do contorno do casco rentes ao chão (no jogo: x, z), um longe do outro, e a direção de fora."""
    (ax, az), (bx, bz) = _eixo(q, bioma)
    mx, mz = (ax + bx) / 2, (az + bz) / 2
    pts = sorted((nc.ponto(q, c, bioma) for c in nc._contorno()), key=lambda w: w[1])
    out = []
    for w in pts:
        if w[1] > 1.2 or len(out) >= n:
            break
        if all(math.hypot(w[0] - o[0], w[2] - o[1]) > longe for o in out):
            k = math.hypot(w[0] - mx, w[2] - mz) or 1.0
            out.append((w[0], w[2], (w[0] - mx) / k, (w[2] - mz) / k))
    return out


def _pernas_no_ar(q, bioma):
    """Os segmentos das pernas (no desenho da folha), da queda `q`: (de, até)."""
    out = []
    for k in range(6):
        pts = [_casco(q, p, bioma) for p in nc.perna(q, k)]
        out += list(zip(pts, pts[1:]))
    return out


def nave_queda(estado, q, bioma, k):
    """O enfeite comum da nave caída `q`: a mancha do chão, o rastro (a) ou a cratera (b, c) com a borda levantada,
    a terra empurrada, os caquinhos e a sonda morta no pé. `k` as cores do chão (sulco, rego, berma)."""
    d = nc.DADOS[q]
    cx, cz = d["centro"]
    rng = random.Random(21 + ord(q))
    out = [mancha(_f(cx, cz), 13.0, k["sulco"], sem=33, vies=-9700.0)]
    if q == "a":
        pts = [_f(x, z) for x, z in d["rastro"]]
        out += rego(pts, 8.0, k["rego"], vies=-9500.0)
        # as bordas do rastro, levantadas, e a terra empurrada na frente da nave
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            dx, dz = b[0] - a[0], b[2] - a[2]
            n = math.hypot(dx, dz)
            nx, nz = -dz / n, dx / n
            for j, t in enumerate((0.2, 0.55, 0.9)):
                c = lerp(a, b, t)
                for lado in (-1.0, 1.0):
                    out.append(_da_queda(monte((c[0] + nx * 4.6 * lado, 0.0, c[2] + nz * 4.6 * lado), 2.8, 0.4,
                                               k["berma"], sem=35 + i * 7 + j * 2 + (lado > 0))))
        fx, fz = d["frente"]
        out.append(_da_queda(monte(_f(fx, fz), 5.5, 1.3, k["berma"], sem=37)))
        caminho = [(x, z) for x, z in d["rastro"]]
        for _ in range(18):
            i = rng.randrange(len(caminho) - 1)
            t = rng.random()
            x = caminho[i][0] + (caminho[i + 1][0] - caminho[i][0]) * t + rng.uniform(-3.5, 3.5)
            z = caminho[i][1] + (caminho[i + 1][1] - caminho[i][1]) * t + rng.uniform(-3.5, 3.5)
            if _livre(q, bioma, x, z, 0.3):
                out += [_da_queda(c) for c in _caquinho(rng, x, z)]
    else:
        x, z, r = d["cratera"]
        out.append(mancha(_f(x, z), r, k["rego"], sem=34, vies=-9500.0))
        for j in range(8):
            a = j * math.tau / 8 + rng.uniform(-0.15, 0.15)
            px, pz = x + math.cos(a) * (r + 1.2), z + math.sin(a) * (r + 1.2)
            if _livre(q, bioma, px, pz, -1.5):
                out.append(_da_queda(monte(_f(px, pz), rng.uniform(2.8, 3.6), rng.uniform(0.3, 0.5), k["berma"],
                                           sem=40 + j)))
        for _ in range(26):
            a = rng.uniform(0, math.tau)
            dd = rng.uniform(r - 1.0, r + 9.0)
            px, pz = x + math.cos(a) * dd, z + math.sin(a) * dd
            if _livre(q, bioma, px, pz, 0.3):
                out += [_da_queda(c) for c in _caquinho(rng, px, pz)]
    out += rl.sonda_morta(rl.PONTO_C1, -150.0, incl=10.0)
    if estado == "depois":
        out.append(luz((rl.PONTO_C1[0], 2.9, rl.PONTO_C1[2]), 0.25, C["mente"]))
    return out, {"rn": 3.0, "ra": 26.0, "c": rl.PONTO_C1, "alto": 3.0, "marco": 15.0,
                 "afunda": nc.AFUNDA_BIOMA[bioma]}


def _da_queda(p):
    """Marca a peça do chão da queda (as bordas, os caquinhos, as lajes de gelo): o glb da nave em alta (relatório
    §243, tools/quedas_alta.py) traz o dela e o tools/lugares_glb.py tira estas."""
    p.grupo = "queda"
    return p


def _caquinho(rng, x, z):
    """Um caco de chapa no chão (no jogo: x, z)."""
    cor = rng.choice((L["velho"], C["grafite"], L["velho_l"], C["painel"]))
    return mover([caixa((0, 0.12, 0), (rng.uniform(0.5, 1.6), rng.uniform(0.15, 0.35), rng.uniform(0.4, 1.2)), cor=cor)],
                 _f(x, z), rng.uniform(0, 180))


# ---------------------------------------------------------------- deserto


def d_poco(estado):
    """A água do deserto: o poço fundo numa fenda; de noite, o vapor sobe e a água brilha lá no fundo."""
    out = [mancha((0, 0, 0), 15.0, D["mancha"], sem=301, vies=-9700.0)]
    rng = random.Random(31)
    fenda = [(-16.0, 0, -7.0), (-8.0, 0, -3.2), (0.0, 0, 0.0), (8.0, 0, 3.0), (15.0, 0, 4.4)]
    out += rego(fenda, 2.4, D["fenda"], vies=-9300.0)
    for i in range(len(fenda) - 1):
        a, b = fenda[i], fenda[i + 1]
        d = (b[0] - a[0], b[2] - a[2])
        k = math.hypot(*d)
        nx, nz = -d[1] / k, d[0] / k
        yaw = math.degrees(math.atan2(d[0], d[1]))
        for t in (0.15, 0.4, 0.65, 0.9):
            p = lerp(a, b, t)
            if math.hypot(p[0], p[2]) < 4.2:
                continue
            out += lajes(p, nx, nz, yaw, rng, 1.3, D["rocha"], D["estrato"])
    # o poço: a boca redonda no meio da fenda, a roda de pedras e a água lá no fundo
    out.append(disco((0, 0, 0), 2.6, D["fenda"], y=0.0, alto=0.04, n=16, vies=-8800.0))
    out.append(disco((0.2, 0, 0.1), 1.0, D["agua_funda"], y=0.04, alto=0.01, n=14, vies=-8700.0))
    for k in range(12):
        a = k * math.tau / 12
        h = rng.uniform(0.5, 1.0)
        c = (math.cos(a) * 3.1, 0, math.sin(a) * 3.1)
        out.append(rocha(c, 0.75, h, sem=310 + k, cor=D["rocha2"], n=6))
        if lido_ate(estado, k / 12):
            out.append(caixa((c[0], h * 0.95, c[2]), (0.5, 0.08, 0.5), cor=L["lido"], emite=True, contorno=False))
    # as mesas atrás e as dunas
    out += mesa((-12.0, 0, -10.0), 5.5, 7.0, 320, (D["rocha"], D["estrato"]))
    out += mesa((7.0, 0, -12.0), 4.0, 5.0, 321, (D["estrato"], D["rocha"]))
    out.append(monte((10.0, 0, 9.0), 5.0, 1.6, D["duna"], sem=322))
    out.append(monte((-9.0, 0, 8.0), 4.0, 1.2, D["duna2"], sem=323))
    # o vapor só de noite
    for dx, dy, dz, rr in ((0.1, 0.8, 0.0, 1.2), (0.3, 2.0, 0.1, 1.5), (0.7, 3.4, 0.2, 1.8), (1.3, 5.0, 0.3, 2.2),
                           (2.1, 6.8, 0.4, 2.6), (3.0, 8.6, 0.5, 2.9)):
        for p in nuvem((dx, dy, dz), rr):
            p.grupo = "noite"
            out.append(p)
    return out, {"rn": 3.6, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 1.2, "cor": B_COR["agua"]}


def d_abrigo(estado):
    out = [mancha((0, 0, -2), 14.0, D["mancha"], sem=330, vies=-9700.0)]
    out += mesa((0, 0, -7.0), 7.5, 9.0, 331, (D["rocha"], D["estrato"]))
    out.append(caixa((0, 1.8, -0.6), (4.2, 3.6, 0.4), cor=D["furo"]))
    out.append(caixa((0, 3.85, -0.3), (5.4, 0.7, 1.2), cor=D["rocha2"]))
    out.append(monte((0.3, 0, 1.0), 2.6, 0.6, D["duna"], sem=332))
    rng = random.Random(33)
    for k in range(10):
        a = rng.uniform(-0.3, math.pi + 0.3)
        d = rng.uniform(5, 12)
        out.append(rocha((math.cos(a) * d, 0, math.sin(a) * d - 1), rng.uniform(0.6, 1.5), rng.uniform(0.6, 1.6),
                         sem=333 + k, cor=D["rocha2"]))
    out.append(monte((-9.0, 0, 3.0), 4.0, 1.3, D["duna2"], sem=344))
    return out, {"rn": 4.0, "ra": 14.0, "c": (0.0, 0.0, 1.0), "alto": 3.6}


def d_ossada(estado):
    """O verme da areia: a cabeça de boca redonda e as costelas em arco saindo da areia."""
    out = [mancha((-6, 0, -3), 14.0, D["mancha"], sem=340, vies=-9700.0)]
    rng = random.Random(34)
    esp = []
    for i in range(16):
        t = i / 15
        esp.append((2.0 - t * 22.0, 0.0, 2.0 - t * 8.0 + math.sin(t * math.pi * 1.7) * 4.0))
    nv = 0
    for i in range(1, len(esp) - 1):
        a, b = esp[i - 1], esp[i + 1]
        p = esp[i]
        d = (b[0] - a[0], b[2] - a[2])
        k = math.hypot(*d)
        nx, nz = -d[1] / k, d[0] / k
        R = 2.5 * (1 - i / 17) + 0.4
        nv += 1
        acesa = lido_ate(estado, nv / 14)
        out.append(prisma_y(p, 0.5 * (1 - i / 20), 6, -0.2, 0.35, cor=L["lido"] if acesa else L["osso2"],
                            emite=acesa))
        if i % 3 == 2 and i > 8:
            continue  # umas costelas a areia já cobriu
        arco = [(p[0] + nx * R * math.cos(th), R * 1.15 * math.sin(th), p[2] + nz * R * math.cos(th))
                for th in [j * math.pi / 8 for j in range(9)]]
        quebra = 9 if (i % 4) else 6
        for j in range(quebra - 1):
            out.append(viga(arco[j], arco[j + 1], 0.17 * (1 - i / 22), L["osso"]))
    # a cabeça: um tubo de osso que acaba numa boca redonda, de dentes para dentro
    cab = []
    an = [[(w * math.cos(k * math.tau / 12), 1.3 + w * 0.9 * math.sin(k * math.tau / 12), z) for k in range(12)]
          for z, w in ((-1.6, 1.0), (-0.6, 1.35), (0.6, 1.5), (1.5, 1.65))]
    cab.append(P(loft(an), L["osso"]))
    cab.append(cilindro((0, 1.3, 1.52), (0, 1.3, 1.6), 1.45, n=14, cor=D["furo"]))
    for k in range(14):
        a = k * math.tau / 14
        q = (math.cos(a) * 1.5, 1.3 + math.sin(a) * 1.35, 1.6)
        cab.append(cilindro(q, (math.cos(a) * 0.75, 1.3 + math.sin(a) * 0.65, 2.0), 0.16, 0.02, n=5, cor=L["osso2"]))
    for s in (-1, 1):
        cab.append(caixa((s * 0.8, 2.25, 0.3), (0.35, 0.3, 0.4), cor=L["lido"] if estado == "depois" else C["furo"],
                         emite=estado == "depois"))
    out += mover(rot(cab, (0, 0, 0), rx=-6), (3.6, -0.2, 3.4), 70.0)
    out.append(monte((-17.0, 0, -6.0), 5.0, 1.4, D["duna"], sem=345))
    out.append(monte((-8.0, 0, 3.5), 3.4, 1.0, D["duna2"], sem=346))
    out += ossos_soltos(6, rng, 6, 13, L["osso2"], (-6, 0, -2))
    return out, {"rn": 4.5, "ra": 16.0, "c": (-2.0, 0.0, 0.5), "alto": 3.0}


def d_vidro(estado):
    """O vidro de raio: os tubos de vidro ramificados onde o raio caiu, no chão queimado."""
    out = [mancha((0, 0, 0), 12.0, D["mancha"], sem=350, vies=-9700.0),
           mancha((0, 0, 0), 5.5, D["queimado"], sem=351, vies=-9600.0, y=0.02)]
    rng = random.Random(35)
    pontas = []
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.2, 0.2)
        pts = [(0.0, 0, 0.0)]
        d, aa = 0.0, a
        for _ in range(4):
            d += rng.uniform(2.0, 3.2)
            aa += rng.uniform(-0.35, 0.35)
            pts.append((math.cos(aa) * d, 0, math.sin(aa) * d))
        out += rego(pts, 0.3, D["queimado"], vies=-9500.0)
        pontas.append(pts[-1])
    for k, (x, z, l, r_) in enumerate(((0.0, 0.0, 3.2, 0.36), (1.3, 0.8, 2.4, 0.28), (-1.1, 1.0, 2.0, 0.26),
                                       (0.6, -1.3, 2.6, 0.28), (-1.4, -0.8, 1.7, 0.22))):
        acesa = lido_ate(estado, k / 5)
        d = (rng.uniform(-0.25, 0.25), 1.0, rng.uniform(-0.25, 0.25))
        kk = math.sqrt(sum(v * v for v in d))
        out += ramos((x, 0, z), tuple(v / kk for v in d), l, r_, 3, rng,
                     L["lido"] if acesa else (D["vidro"] if k % 2 == 0 else D["vidro2"]), 0.6, 0.15, emite=acesa)
    for k, p in enumerate(pontas[::2]):
        out += ramos(p, (0.0, 1.0, 0.0), rng.uniform(0.6, 1.2), 0.14, 2, rng, D["vidro2"], 0.7, 0.1)
    for _ in range(12):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4, 11)
        q = (math.cos(a) * d, 0.08, math.sin(a) * d)
        b = rng.uniform(0, math.tau)
        out.append(cilindro(q, (q[0] + math.cos(b) * 0.8, 0.12, q[2] + math.sin(b) * 0.8), 0.1, 0.06, n=5,
                            cor=D["vidro"]))
    out.append(monte((-8.0, 0, -6.0), 4.0, 1.2, D["duna"], sem=352))
    return out, {"rn": 3.5, "ra": 12.0, "c": (0.0, 0.0, 0.0), "alto": 5.0}


def d_carapaca(estado):
    """A carapaça trocada: o casco vazio de um bicho de 9 m, aberto pelas costas, com as patas soltas."""
    out = [mancha((0, 0, 0), 12.0, D["mancha"], sem=360, vies=-9700.0)]
    rng = random.Random(36)
    corpo = []
    segs = ((-4.4, 0.7, 0.55), (-3.4, 1.1, 0.85), (-2.2, 1.5, 1.2), (-0.8, 1.85, 1.45), (0.6, 1.95, 1.55),
            (2.0, 1.8, 1.4), (3.2, 1.4, 1.1))
    for i in range(len(segs) - 1):
        z0, rx0, ry0 = segs[i]
        z1, rx1, ry1 = segs[i + 1]
        cor = D["casca"] if i % 2 else D["casca2"]
        for s in (-1, 1):
            abre = 0.35 * s  # as metades abertas para os lados, pelas costas
            ths = [j * (math.pi * 0.42) / 4 for j in range(5)]
            for j in range(4):
                t0, t1 = ths[j], ths[j + 1]
                q = [(s * rx0 * math.cos(t0) + abre, ry0 * math.sin(t0), z0),
                     (s * rx1 * math.cos(t0) + abre, ry1 * math.sin(t0), z1 - 0.1),
                     (s * rx1 * math.cos(t1) + abre, ry1 * math.sin(t1), z1 - 0.1),
                     (s * rx0 * math.cos(t1) + abre, ry0 * math.sin(t1), z0)]
                corpo.append(chapa(q, 0.12, cor, contorno=False))
    # a casca da cabeça, com os buracos dos olhos, e as presas vazias
    corpo.append(esfera((0, 0.2, 4.2), 1.25, 0.0, 90.0, n=12, m=5, cor=D["casca"]))
    for s in (-1, 1):
        corpo.append(caixa((s * 0.55, 0.95, 5.1), (0.4, 0.3, 0.2), cor=D["furo"]))
        corpo.append(cilindro((s * 0.5, 0.3, 5.2), (s * 0.2, 0.15, 6.4), 0.18, 0.03, n=6, cor=D["casca2"]))
    out += mover(rot(corpo, (0, 0, 0), rz=8), (0.0, 0.0, 0.0), 40.0)
    # as patas, ocas, umas soltas pela areia
    for k in range(8):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(2.6, 7.0)
        p = (math.cos(a) * d, 0.15, math.sin(a) * d)
        b = a + rng.uniform(-1, 1)
        j = (p[0] + math.cos(b) * 1.6, 0.6, p[2] + math.sin(b) * 1.6)
        e = (j[0] + math.cos(b + 0.6) * 1.4, 0.1, j[2] + math.sin(b + 0.6) * 1.4)
        out.append(viga(p, j, 0.14, D["casca2"]))
        out.append(viga(j, e, 0.1, D["casca"]))
    out.append(monte((-3.0, 0, -4.0), 3.2, 1.2, D["duna"], sem=361))
    out.append(monte((6.0, 0, -6.0), 4.0, 1.3, D["duna2"], sem=362))
    return out, {"rn": 4.0, "ra": 12.0, "c": (0.0, 0.0, 0.0), "alto": 2.0}


def d_marco(estado):
    """A ossada colossal meio coberta pelas dunas."""
    pecas, m = rl.c_ossada(estado)
    if "deserto" in MARCO_3D:
        # a ossada em alta, o arco (relatório §238, tools/ossada_alta.py): a leitura na frente do focinho do crânio
        # virado, e o bicho todo mede uns 45 m
        m = dict(m, c=(6.0, 0.0, 23.0), ra=30.0, marco=24.0)
        # a mancha grande da folha antiga não casa com o bicho novo (a borda dela aparecia clara ao lado das
        # costelas): o chão fica só com uma marca mínima, que o `deitar` do jogo usa para reconhecer o modelo
        return [mancha((0, 0, 0), 0.3, D["mancha"], sem=1, vies=-9700.0)], m
    pecas = [p for p in pecas if p.cor != L["chapeu2"]]
    pecas = recolorir(pecas, {L["mancha"]: D["mancha"]})
    for k, (x, z, rr, h) in enumerate(((-9.0, -22.0, 8.0, 3.2), (-3.0, -13.0, 5.5, 1.8), (6.0, -3.0, 4.5, 1.3),
                                       (-10.0, -4.0, 5.0, 1.5), (9.0, 8.0, 4.0, 1.0))):
        pecas.append(monte((x, 0, z), rr, h, D["duna"] if k % 2 == 0 else D["duna2"], sem=370 + k))
    return pecas, m


def d_nave(estado, q="b"):
    """A nave caída no deserto: a areia amontoada contra o casco onde ele encosta no chão."""
    k = {"sulco": D["mancha"], "rego": D["queimado"], "berma": D["duna2"]}
    out, m = nave_queda(estado, q, "deserto", k)
    for j, (x, z, fx, fz) in enumerate(_rentes(q, "deserto", 3)):
        out.append(monte(_f(x + fx * 1.2, z + fz * 1.2), 3.6, 1.3, D["duna2"], sem=380 + j))
    return out, m


# ---------------------------------------------------------------- gelo


def g_energia(estado):
    """A energia do gelo: a fissura quente que derrete o gelo em volta."""
    out = [mancha((0, 0, 0), 8.5, G["molhado"], sem=401, vies=-9700.0)]
    rng = random.Random(41)
    for k in range(7):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(3.0, 7.0)
        out.append(mancha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.8, 1.6), G["poca"], sem=402 + k,
                          vies=-9600.0, y=0.02))
    fis = [(-8.5, 0, -3.6), (-4.0, 0, -1.5), (0.0, 0, 0.0), (4.5, 0, 2.0), (8.5, 0, 2.8)]
    out += rego(fis, 1.8, L["basalto"], vies=-9300.0)
    out += rego(fis, 0.5, L["magma"], vies=-9200.0, y=0.05, emite=True)
    out.append(rocha((0, 0, 0), 2.2, 2.4, sem=409, cor=L["basalto"], perfil=((0, 1), (0.5, 0.75), (1, 0.45))))
    d = disco((0, 0, 0), 0.8, L["magma"], y=2.42, alto=0.03, n=8, vies=0.0)
    d.emite = True
    out.append(d)
    for dx, dy, dz, rr in ((0.1, 3.0, 0.1, 1.0), (0.4, 4.2, 0.2, 1.3), (1.0, 5.6, 0.3, 1.7), (1.8, 7.2, 0.4, 2.1),
                           (-3.6, 0.8, -1.4, 0.9), (-3.2, 1.9, -1.2, 1.2), (4.0, 0.9, 1.8, 0.9), (4.6, 2.0, 2.0, 1.2)):
        out += nuvem((dx, dy, dz), rr)
    for k, p in enumerate(fis[1::2]):
        if lido_ate(estado, k / 2):
            out.append(linha((p[0] - 1.0, 0.1, p[2] - 0.4), (p[0] + 1.0, 0.1, p[2] + 0.4), 0.08))
    # a borda do gelo: as lajes quebradas em roda, a beira de dentro levantada
    for k in range(18):
        a = k * math.tau / 18 + rng.uniform(-0.08, 0.08)
        dd = rng.uniform(8.6, 9.8)
        w, h, prof = rng.uniform(2.0, 3.2), rng.uniform(0.6, 1.0), rng.uniform(1.6, 2.6)
        laje = rot([caixa((0, 0, 0), (w, h, prof), cor=G["gelo"] if k % 2 else G["gelo2"])], (0, 0, 0),
                   rx=rng.uniform(14, 32))
        yaw = math.degrees(math.atan2(-math.cos(a), -math.sin(a)))
        out += mover(laje, (math.cos(a) * dd, h * 0.4, math.sin(a) * dd), yaw)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        out.append(monte((math.cos(a) * 13, 0, math.sin(a) * 13), rng.uniform(2.0, 3.2), rng.uniform(0.6, 1.1),
                         G["neve"], sem=410 + k))
    return out, {"rn": 4.5, "ra": 14.0, "c": (0.0, 0.0, 0.0), "alto": 2.4, "cor": B_COR["energia"]}


def g_agua(estado):
    """A água do gelo: o lago congelado com a rachadura e o buraco no meio."""
    out = [disco((0, 0, 0), 11.0, G["lago"], y=0.0, alto=0.05, n=36, vies=-9650.0)]
    rng = random.Random(42)
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.2, 0.2)
        pts, d, aa = [(math.cos(a) * 1.8, 0, math.sin(a) * 1.8)], 1.8, a
        for _ in range(4):
            d += rng.uniform(1.6, 2.6)
            aa += rng.uniform(-0.3, 0.3)
            pts.append((math.cos(aa) * min(d, 10.5), 0, math.sin(aa) * min(d, 10.5)))
        out += rego(pts, 0.16, G["racha"], vies=-9400.0, y=0.06)
    out.append(disco((0, 0, 0), 1.8, G["lago_fundo"], y=0.05, alto=0.01, n=14, vies=-9000.0))
    for k in range(8):
        a = k * math.tau / 8 + rng.uniform(-0.2, 0.2)
        d = rng.uniform(1.9, 2.8)
        laje = rot([caixa((0, 0, 0), (rng.uniform(0.7, 1.3), 0.25, rng.uniform(0.6, 1.0)), cor=G["gelo"])], (0, 0, 0),
                   rx=rng.uniform(-25, 25), rz=rng.uniform(-20, 20))
        out += mover(laje, (math.cos(a) * d, 0.2, math.sin(a) * d), rng.uniform(0, 180))
        if lido_ate(estado, k / 8):
            out.append(linha((math.cos(a) * 1.9, 0.1, math.sin(a) * 1.9), (math.cos(a) * 3.6, 0.1, math.sin(a) * 3.6),
                             0.07))
    for k in range(12):
        a = k * math.tau / 12 + rng.uniform(-0.1, 0.1)
        out.append(monte((math.cos(a) * 12.0, 0, math.sin(a) * 12.0), rng.uniform(1.8, 2.8), rng.uniform(0.7, 1.2),
                         G["neve"] if k % 2 else G["neve2"], sem=420 + k))
    for k in range(4):
        a = rng.uniform(0, math.tau)
        out.append(rocha((math.cos(a) * 13.5, 0, math.sin(a) * 13.5), rng.uniform(1.0, 1.8), rng.uniform(1.0, 2.2),
                         sem=432 + k, cor=G["rocha"]))
    return out, {"rn": 3.0, "ra": 13.0, "c": (0.0, 0.0, 0.0), "alto": 0.6, "cor": B_COR["agua"]}


def cranio_presas(olhos):
    """O crânio do bicho de presas: largo e pesado, com as duas presas curvas para a frente e para cima."""
    an = [[(w * math.cos(k * math.tau / 10), yc + h * math.sin(k * math.tau / 10), z) for k in range(10)]
          for z, w, h, yc in ((-1.6, 1.4, 1.1, 1.6), (-0.6, 1.65, 1.35, 1.8), (0.4, 1.55, 1.2, 1.6),
                              (1.3, 1.3, 0.9, 1.25), (2.0, 1.05, 0.6, 0.95))]
    sk = [P(loft(an), L["osso"])]
    qx = [[(w * math.cos(k * math.tau / 8), yc + h * math.sin(k * math.tau / 8), z) for k in range(8)]
          for z, w, h, yc in ((-0.6, 1.1, 0.35, 0.45), (1.0, 0.85, 0.3, 0.4))]
    sk.append(P(loft(qx), L["osso2"]))
    sk.append(caixa((0, 1.25, 2.05), (0.8, 0.5, 0.2), cor=C["furo"]))
    for s in (-1, 1):
        sk.append(caixa((s * 1.05, 2.1, 0.7), (0.45, 0.4, 0.3), cor=L["lido"] if olhos else C["furo"], emite=olhos))
        pts = bezier((s * 0.85, 0.95, 1.6), (s * 1.3, 0.15, 3.6), (s * 2.3, 0.5, 5.4), (s * 2.7, 2.7, 5.2), 8)
        sk += tubo(pts, 0.36, 0.06, "#e8dfc6", n=8)
    return sk


def g_ossada(estado):
    """O bicho de presas: o crânio pesado; o peito ainda preso num bloco de gelo."""
    out = [mancha((-3, 0, -3), 12.0, G["mancha"], sem=440, vies=-9700.0)]
    rng = random.Random(44)
    out += mover(rot(cranio_presas(estado == "depois"), (0, 0, 0), rx=-6), (2.2, 0.0, 3.0), 35.0)
    esp = [(0.6, 2.6, 0.2), (-1.2, 2.9, -1.6), (-3.2, 2.6, -3.6), (-5.2, 2.0, -5.6), (-7.2, 1.3, -7.6),
           (-9.2, 0.6, -9.4), (-11.0, 0.1, -11.0)]
    nv = 0
    for i in range(len(esp) - 1):
        a, b = esp[i], esp[i + 1]
        nv += 1
        acesa = lido_ate(estado, nv / 7)
        out.append(viga(a, b, 0.3, L["osso2"]))
        out.append(cilindro(a, (a[0], a[1] + 0.8, a[2]), 0.14, 0.03, n=6, cor=L["lido"] if acesa else L["osso"],
                            emite=acesa))
        if i < 4:
            p = lerp(a, b, 0.4)
            d = (b[0] - a[0], b[2] - a[2])
            k = math.hypot(*d)
            nx, nz = -d[1] / k, d[0] / k
            wid = 2.8 - i * 0.3
            for s in (-1, 1):
                pts = [(p[0] + s * nx * wid * math.sin(th), p[1] * math.cos(th) + 0.1, p[2] + s * nz * wid * math.sin(th))
                       for th in [j * math.pi / 10 for j in range(6)]]
                for j in range(5):
                    out.append(viga(pts[j], pts[j + 1], 0.17, L["osso"]))
    # o bloco de gelo que ainda prende o peito e o rabo
    out.append(rocha((-6.0, 0, -6.0), 3.6, 3.2, sem=445, cor=G["transl"], n=9, perfil=((0, 1), (0.5, 0.95), (1, 0.6)),
                     vies=2.0, emite=True))
    out.append(monte((-10.0, 0, -10.0), 3.4, 1.2, G["neve"], sem=446))
    out.append(monte((4.0, 0, -4.0), 3.0, 1.0, G["neve2"], sem=447))
    out += ossos_soltos(5, rng, 5, 11, L["osso2"], (-2, 0, -2))
    return out, {"rn": 4.5, "ra": 14.0, "c": (-1.0, 0.0, -0.5), "alto": 3.0}


def g_preso(estado):
    """Um inseto grande dentro de um bloco de gelo."""
    out = [mancha((0, 0, 0), 11.0, G["mancha"], sem=450, vies=-9700.0)]
    rng = random.Random(45)
    out += inseto((0.0, 0.7, 0.0), 30.0, 2.4, G["bicho"])
    out.append(rocha((0, 0, 0), 3.0, 4.2, sem=451, cor=G["transl"], n=8, perfil=((0, 1), (0.4, 1.0), (0.8, 0.8), (1, 0.45)),
                     vies=2.0, emite=True))
    if estado == "depois":
        out.append(luz((0.6, 1.6, 0.9), 0.18, C["mente"]))
    for k in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(3.6, 7.5)
        laje = rot([caixa((0, 0, 0), (rng.uniform(0.6, 1.5), rng.uniform(0.3, 0.8), rng.uniform(0.5, 1.2)),
                          cor=G["gelo"] if k % 2 else G["gelo2"])], (0, 0, 0), rx=rng.uniform(-30, 30),
                   rz=rng.uniform(-30, 30))
        out += mover(laje, (math.cos(a) * d, 0.3, math.sin(a) * d), rng.uniform(0, 180))
    for k, (x, z, rr, h) in enumerate(((-6.0, -5.0, 2.6, 2.6), (6.0, -6.0, 2.0, 2.0), (-8.0, 4.0, 1.6, 1.4))):
        out.append(rocha((x, 0, z), rr, h, sem=452 + k, cor=G["gelo2"], n=7))
    for k in range(4):
        a = rng.uniform(0, math.tau)
        out.append(monte((math.cos(a) * 10, 0, math.sin(a) * 10), rng.uniform(2.0, 3.0), 0.9, G["neve"], sem=456 + k))
    return out, {"rn": 3.5, "ra": 11.0, "c": (0.0, 0.0, 0.0), "alto": 4.2}


def g_cascata(estado):
    """A cascata congelada: a água que caía do paredão, parada em colunas de gelo."""
    out = [mancha((0, 0, 0), 12.0, G["mancha"], sem=460, vies=-9700.0)]
    rng = random.Random(46)
    for k, (x, z, rr, h) in enumerate(((-6.5, -7.0, 4.6, 8.0), (0.0, -8.0, 5.0, 10.0), (6.5, -7.0, 4.2, 8.5),
                                       (-12.0, -5.0, 3.6, 5.5), (12.0, -5.0, 3.2, 5.0))):
        out.append(rocha((x, 0, z), rr, h, sem=461 + k, cor=G["rocha"] if k % 2 else G["rocha2"], n=8,
                         perfil=((0, 1), (0.6, 0.9), (0.9, 0.7), (1, 0.5))))
        out.append(monte((x, h * 0.97, z), rr * 0.5, 0.5, G["neve"], sem=470 + k))
    # a cortina de colunas de gelo descendo do lábio do paredão
    for k in range(16):
        x = -3.0 + k * 0.4 + rng.uniform(-0.15, 0.15)
        topo = (x, rng.uniform(8.8, 9.9), -4.8 + rng.uniform(-0.2, 0.2))
        pe = (x + rng.uniform(-0.3, 0.3), rng.uniform(0.2, 2.2), -2.0 + rng.uniform(-0.3, 0.6))
        out.append(cilindro(topo, pe, rng.uniform(0.35, 0.65), rng.uniform(0.2, 0.5), n=7,
                            cor=G["pingente"] if k % 3 else G["gelo"]))
    out.append(monte((0.0, 0, -1.4), 3.4, 1.5, G["gelo"], sem=480, contorno=True))
    # a poça congelada no pé, e os pingentes nas beiradas das pedras do lado
    out.append(disco((0.5, 0, 2.6), 5.0, G["lago"], y=0.0, alto=0.05, n=24, vies=-9600.0))
    out += rego([(-2.0, 0, 1.0), (0.0, 0, 3.0), (3.0, 0, 4.0)], 0.14, G["racha"], vies=-9400.0, y=0.06)
    for k, (x, y, z) in enumerate(((-4.6, 6.8, -3.6), (-4.0, 6.6, -3.2), (-3.4, 7.0, -3.4), (4.0, 7.2, -3.6),
                                   (4.6, 6.9, -3.4), (5.2, 7.0, -3.8))):
        out.append(pingente((x, y, z), rng.uniform(1.0, 2.2), 0.24))
    for k, (dx, dz) in enumerate(((-3.0, 3.0), (3.6, 3.4), (0.5, 6.0))):
        if lido_ate(estado, k / 3):
            out.append(linha((dx - 0.8, 0.12, dz), (dx + 0.8, 0.12, dz), 0.07))
    return out, {"rn": 4.0, "ra": 14.0, "c": (0.0, 0.0, 1.0), "alto": 4.0}


def plano_elipse(c, rx, rz, yaw, cor, vies, y=0.03, n=18):
    a = math.radians(yaw)
    pts = []
    for k in range(n):
        t = k * math.tau / n
        x, z = math.cos(t) * rx, math.sin(t) * rz
        pts.append((c[0] + x * math.cos(a) + z * math.sin(a), c[2] - x * math.sin(a) + z * math.cos(a)))
    return rb.plano(pts, y, y + 0.01, cor, contorno=False, vies=vies)


def g_marco(estado):
    """O lago congelado com o bicho gigante embaixo; o ponto de leitura é a garra que furou o gelo na beira."""
    out, m = _g_marco(estado)
    if "gelo" in MARCO_3D:
        # a cabeça em alta (relatório §239, tools/marcos_alta.py garra_c): o bicho põe a cabeça para fora no meio do
        # lago, o corpo segue por baixo do gelo (a sombra); a leitura na frente das mandíbulas, já na neve. O furo
        # escuro da garra antiga, na beira, sai.
        chao = [p for p in _so_chao(out)
                if not (p.cor == G["lago_fundo"] and math.dist(p.centro, (10.0, 0, 12.0)) < 3.0)]
        return chao, dict(m, c=(0.0, 0.0, 22.0), ra=24.0, marco=16.0)
    return out, m


def _g_marco(estado):
    out = [disco((0, 0, 0), 19.0, G["lago_fundo"], y=0.0, alto=0.02, n=48, vies=-9900.0)]
    sil, v = G["bicho"], -9850.0
    out.append(plano_elipse((-2.0, 0, -2.0), 4.6, 8.5, 35.0, sil, v))
    out.append(plano_elipse((-6.5, 0, -9.0), 5.6, 7.0, 35.0, sil, v))
    out.append(plano_elipse((2.2, 0, 4.4), 3.0, 3.0, 35.0, sil, v))
    for s in (-1, 1):
        out += rego([(2.8 + s * 1.2, 0, 6.6), (3.6 + s * 2.2, 0, 8.4), (3.0 + s * 3.0, 0, 9.6)], 0.6, sil, vies=v,
                    y=0.035)
    for k, (x, z, a) in enumerate(((0.6, 1.0, 0.7), (-1.6, -0.6, 0.5), (-3.6, -2.6, 0.3), (-0.2, -3.4, -2.6),
                                   (-2.2, -5.2, -2.8), (-4.2, -7.0, -3.0))):
        j = (x + math.cos(a) * 7.0, 0, z + math.sin(a) * 7.0)
        pe = (x + math.cos(a + 0.5) * 12.0, 0, z + math.sin(a + 0.5) * 12.0)
        out += rego([(x, 0, z), j, pe], 1.1 - 0.1 * (k % 3), sil, vies=v, y=0.035)
    out.append(disco((0, 0, 0), 19.0, G["transl"], y=0.06, alto=0.02, n=48, vies=-9800.0, emite=True))
    rng = random.Random(48)
    for k in range(10):
        a = k * math.tau / 10 + rng.uniform(-0.2, 0.2)
        pts, d, aa = [], rng.uniform(2, 6), a
        for _ in range(4):
            pts.append((math.cos(aa) * d, 0, math.sin(aa) * d))
            d += rng.uniform(2.5, 4.0)
            aa += rng.uniform(-0.25, 0.25)
        out += rego(pts, 0.14, G["risco"], vies=-9700.0, y=0.09)
    # a beira: neve e lâminas de gelo empurradas para cima, que se veem de longe
    for k in range(20):
        a = k * math.tau / 20 + rng.uniform(-0.08, 0.08)
        out.append(monte((math.cos(a) * 19.8, 0, math.sin(a) * 19.8), rng.uniform(2.0, 3.2), rng.uniform(0.8, 1.4),
                         G["neve"] if k % 2 else G["neve2"], sem=490 + k))
        if k % 3 == 0 and math.hypot(math.cos(a) * 18.5 - 10.0, math.sin(a) * 18.5 - 12.0) > 7.0:
            b = (math.cos(a) * 18.5, 0, math.sin(a) * 18.5)
            h = rng.uniform(4.0, 9.0)
            out += cristal(b, (b[0] + rng.uniform(-1, 1), h, b[2] + rng.uniform(-1, 1)), 0.9 + h * 0.06, G["gelo"])
    # a garra que furou o gelo: o ponto de leitura
    pc = (10.0, 0.0, 12.0)
    out.append(disco(pc, 2.4, G["lago_fundo"], y=0.08, alto=0.01, n=12, vies=-9000.0))
    viva = estado == "depois"
    pts = bezier((pc[0], 0.0, pc[2]), (pc[0] - 0.3, 3.0, pc[2] - 0.2), (pc[0] + 0.8, 5.6, pc[2] + 0.4),
                 (pc[0] + 2.4, 5.0, pc[2] + 1.2), 6)
    out += tubo(pts, 0.7, 0.12, G["quitina"], n=8)
    out += tubo(bezier(pts[3], (pc[0] - 1.0, 4.6, pc[2]), (pc[0] - 1.8, 3.8, pc[2] + 0.4),
                       (pc[0] - 1.6, 2.8, pc[2] + 0.8), 4), 0.35, 0.06, G["quitina"])
    if viva:
        out.append(luz(pts[2], 0.25, C["mente"]))
    for k in range(7):
        a = k * math.tau / 7
        laje = rot([caixa((0, 0, 0), (1.1, 0.25, 0.8), cor=G["gelo"])], (0, 0, 0), rx=rng.uniform(15, 40))
        out += mover(laje, (pc[0] + math.cos(a) * 2.6, 0.3, pc[2] + math.sin(a) * 2.6),
                     math.degrees(math.atan2(-math.cos(a), -math.sin(a))))
    return out, {"rn": 3.0, "ra": 21.0, "c": pc, "alto": 4.0, "marco": 9.0}


def g_nave(estado, q="b"):
    """A nave caída no gelo: pingentes nas pernas no ar, neve contra o casco, lajes de gelo em volta."""
    k = {"sulco": G["mancha"], "rego": G["racha"], "berma": G["gelo"]}
    out, m = nave_queda(estado, q, "gelo", k)
    rng = random.Random(49)
    for a, b in _pernas_no_ar(q, "gelo"):
        for t in (0.3, 0.7):
            c = lerp(a, b, t)
            if c[1] > 1.6:
                for _ in range(2):
                    out.append(pingente((c[0] + rng.uniform(-0.3, 0.3), c[1] - 0.2, c[2] + rng.uniform(-0.3, 0.3)),
                                        rng.uniform(0.6, min(1.8, c[1] - 0.6)), 0.18))
    for j, (x, z, fx, fz) in enumerate(_rentes(q, "gelo", 3)):
        out.append(monte(_f(x + fx * 1.0, z + fz * 1.0), 2.8, 0.8, G["neve"], sem=510 + j))
    feitas = 0
    for _ in range(60):
        if feitas >= 7:
            break
        a, dd = rng.uniform(0, math.tau), rng.uniform(8.5, 13.0)
        x, z = 1.0 + math.cos(a) * dd, 1.0 + math.sin(a) * dd
        if not _livre(q, "gelo", x, z, 0.5):
            continue
        laje = rot([caixa((0, 0, 0), (rng.uniform(1.6, 2.8), rng.uniform(0.5, 0.9), rng.uniform(1.8, 3.0)),
                          cor=G["gelo"] if feitas % 2 else G["gelo2"])], (0, 0, 0), rx=rng.uniform(25, 55))
        out += [_da_queda(c) for c in mover(laje, _f(x, z, 1.0), math.degrees(math.atan2(-(x - 1.0), (z - 1.0))))]
        feitas += 1
    return out, m


# ---------------------------------------------------------------- floresta


def raiz_arco(de, pe, alto, r0, r1, cor):
    meio = ((de[0] + pe[0]) / 2, max(de[1], alto), (de[2] + pe[2]) / 2)
    pts = bezier(de, (lerp(de, meio, 0.6)[0], alto * 1.1, lerp(de, meio, 0.6)[2]),
                 (lerp(meio, pe, 0.5)[0], alto * 0.9, lerp(meio, pe, 0.5)[2]), pe, 7)
    return tubo(pts, r0, r1, cor, n=7)


def f_perigo(estado):
    """O perigo da floresta: o ninho ativo escondido sob as raízes de um toco gigante."""
    out = [mancha((0, 0, 0), 14.0, F["fundo"], sem=501, vies=-9700.0)]
    rng = random.Random(51)
    out.append(rocha((0, 0, -3.5), 3.2, 6.0, sem=502, cor=F["tronco"], n=10,
                     perfil=((0, 1.3), (0.2, 1.0), (0.8, 0.92), (1, 0.86))))
    for k in range(7):
        a = k * math.tau / 7
        b = (math.cos(a) * 2.2, 6.0, -3.5 + math.sin(a) * 2.2)
        out.append(cilindro(b, (b[0] + math.cos(a) * 0.4, 6.0 + rng.uniform(0.8, 2.2), b[2] + math.sin(a) * 0.4), 0.5,
                            0.05, n=5, cor=F["tronco2"]))
    # as raízes em arco por cima do ninho
    for k in range(7):
        a = math.radians(-20 + k * 36.0)
        de = (math.cos(a) * 2.4, rng.uniform(2.2, 3.6), -3.5 + math.sin(a) * 2.4 + 0.6)
        pe = (math.cos(a) * rng.uniform(8.0, 10.5), 0.0, -3.5 + math.sin(a) * rng.uniform(8.0, 10.5) + 1.5)
        out += raiz_arco(de, pe, rng.uniform(3.4, 4.6), 0.7, 0.3, F["tronco"] if k % 2 else F["tronco2"])
    # o ninho: o buraco, os ovos acesos e os insetos saindo por entre as raízes
    out.append(mancha((0, 0, 2.0), 4.2, L["toca"], sem=503, vies=-9600.0, y=0.02))
    for k in range(6):
        a = k * 1.05 + 0.2
        c = (math.cos(a) * 2.6, 0, 2.0 + math.sin(a) * 2.2)
        for j in range(4):
            out.append(esfera((c[0] + rng.uniform(-0.5, 0.5), 0.35 + j * 0.12, c[2] + rng.uniform(-0.5, 0.5)), 0.36,
                              n=8 if JOGO else 10, m=4 if JOGO else 5, cor=L["ovo_vivo"], emite=True))
    for k in range(6):
        a = rng.uniform(-0.4, math.pi + 0.4)
        d = rng.uniform(5, 9)
        out += inseto((math.cos(a) * d, 0, 2.0 + math.sin(a) * d), math.degrees(math.atan2(math.cos(a), math.sin(a))),
                      1.3)
    out += ossos_soltos(7, rng, 6, 12, F["osso"], (0, 0, 2))
    for k, (x, z) in enumerate(((-9.0, -9.0), (7.0, -11.0), (-12.0, 1.0))):
        out += arvore((x, 0, z), rng.uniform(9, 12), 520 + k)
    for k in range(10):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(9, 14)
        h = rng.uniform(0.5, 1.2)
        out += rl.fungo((math.cos(a) * d, 0, math.sin(a) * d), h, h * 0.45, rng.choice((L["chapeu"], L["chapeu2"])))
    return out, {"rn": 4.5, "ra": 14.0, "c": (0.0, 0.0, 2.0), "alto": 4.5, "cor": B_COR["perigo"]}


def f_agua(estado):
    """A água da floresta: a nascente entre as raízes."""
    out = [mancha((0, 0, 0), 12.0, F["mancha"], sem=530, vies=-9700.0)]
    rng = random.Random(53)
    out += arvore((0.0, 0, -3.0), 10.0, 531)
    for k in range(5):
        a = math.radians(-10 + k * 50.0)
        de = (math.cos(a) * 0.7, 1.8, -3.0 + math.sin(a) * 0.7)
        pe = (math.cos(a) * 5.0, 0.0, -3.0 + math.sin(a) * 5.0 + 1.2)
        out += raiz_arco(de, pe, 2.2, 0.45, 0.2, F["tronco"])
    out.append(disco((0.0, 0, 0.6), 2.3, F["agua"], y=0.02, alto=0.03, n=16, vies=-8800.0))
    out += rego([(1.4, 0, 2.2), (3.6, 0, 5.4), (6.8, 0, 7.8), (10.5, 0, 9.0)], 0.7, F["agua"], vies=-9000.0)
    for k in range(8):
        a = k * math.tau / 8
        out.append(rocha((math.cos(a) * 2.6, 0, 0.6 + math.sin(a) * 2.4), 0.55, 0.45, sem=532 + k, cor=F["rocha"], n=6))
        if lido_ate(estado, k / 8):
            out.append(caixa((math.cos(a) * 2.6, 0.48, 0.6 + math.sin(a) * 2.4), (0.4, 0.06, 0.4), cor=L["lido"],
                             emite=True, contorno=False))
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.5, 10)
        out.append(mancha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(1.0, 2.2), F["musgo"], sem=540 + k,
                          vies=-9600.0, y=0.02))
    for k in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4, 10)
        h = rng.uniform(0.4, 1.0)
        out += rl.fungo((math.cos(a) * d, 0, math.sin(a) * d), h, h * 0.45, rng.choice((L["chapeu"], L["chapeu2"])))
    out += arvore((-8.0, 0, -6.0), 8.0, 550)
    return out, {"rn": 3.5, "ra": 12.0, "c": (0.0, 0.0, 0.6), "alto": 2.0, "cor": B_COR["agua"]}


def f_ossada(estado):
    """O bicho de galhos: o crânio com os chifres em galhos, as costelas com musgo e uma árvore nova por dentro."""
    out = [mancha((-3, 0, -2), 12.0, F["musgo"], sem=560, vies=-9700.0)]
    rng = random.Random(56)
    an = [[(w * math.cos(k * math.tau / 10), yc + h * math.sin(k * math.tau / 10), z) for k in range(10)]
          for z, w, h, yc in ((-1.2, 0.9, 0.8, 1.1), (-0.3, 1.0, 0.9, 1.2), (0.8, 0.7, 0.6, 0.9), (2.2, 0.45, 0.35, 0.6),
                              (3.0, 0.3, 0.2, 0.45))]
    cab = [P(loft(an), F["osso"])]
    for s in (-1, 1):
        cab.append(caixa((s * 0.62, 1.55, 0.4), (0.35, 0.3, 0.3), cor=L["lido"] if estado == "depois" else C["furo"],
                         emite=estado == "depois"))
        cab += ramos((s * 0.5, 1.9, -0.6), (s * 0.45, 0.85, -0.3), 1.6, 0.2, 3, rng, F["osso"], 0.5, 0.35)
    out += mover(rot(cab, (0, 0, 0), rz=12), (2.5, 0.0, 3.2), 50.0)
    esp = [(0.6, 1.4, 0.8), (-1.2, 1.5, -0.8), (-3.2, 1.3, -2.6), (-5.2, 1.0, -4.4), (-7.0, 0.6, -6.2),
           (-8.8, 0.2, -8.0)]
    nv = 0
    for i in range(len(esp) - 1):
        a, b = esp[i], esp[i + 1]
        nv += 1
        acesa = lido_ate(estado, nv / 6)
        out.append(viga(a, b, 0.24, F["osso"]))
        out.append(esfera(lerp(a, b, 0.5), 0.3, n=8, m=4, cor=L["lido"] if acesa else F["musgo"], emite=acesa))
        if i < 4:
            p = lerp(a, b, 0.5)
            d = (b[0] - a[0], b[2] - a[2])
            k = math.hypot(*d)
            nx, nz = -d[1] / k, d[0] / k
            for s in (-1, 1):
                wid = 2.0 if s > 0 else 1.4
                pts = [(p[0] + s * nx * wid * math.sin(th), 0.2 + (p[1] + 1.2) * math.sin(th + 0.3) * (1 - th / 3),
                        p[2] + s * nz * wid * math.sin(th)) for th in [j * math.pi / 8 for j in range(6)]]
                for j in range(5):
                    out.append(viga(pts[j], pts[j + 1], 0.14, F["osso"] if j < 3 else F["musgo"]))
    out += arvore((-2.0, 0, -1.8), 5.5, 561)
    for c in ((0.2, 1.9, 0.6), (-3.0, 1.7, -2.4), (-6.0, 1.1, -5.4), (1.6, 0.3, 1.8)):
        out += rl.fungo(c, 0.4, 0.25, L["chapeu2"])
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 11)
        out.append(mancha((math.cos(a) * d - 2, 0, math.sin(a) * d - 2), rng.uniform(1.0, 2.0), F["musgo2"],
                          sem=570 + k, vies=-9600.0, y=0.02))
    out += ossos_soltos(5, rng, 5, 10, F["osso"], (-2, 0, -2))
    return out, {"rn": 4.5, "ra": 13.0, "c": (-1.0, 0.0, 0.0), "alto": 3.0}


def f_resina(estado):
    pecas, m = rl.a_resina(estado)
    pecas = recolorir(pecas, {L["chao_ambar"]: F["musgo2"], L["tronco"]: F["tronco"]})
    rng = random.Random(58)
    for k, (x, z) in enumerate(((-9.0, -7.0), (-11.0, 4.0))):
        pecas += arvore((x, 0, z), rng.uniform(8, 11), 580 + k)
    return pecas, m


def petala(comp, larg, esp, cor, ergue, yaw, base):
    pn, pm = (8, 4) if JOGO else (12, 6)
    e = escalar([esfera((0, 0, 0), 1.0, n=pn, m=pm, cor=cor)], larg, esp, comp)
    e = transformar(e, lambda q: (q[0], q[1], q[2] + comp * 0.92))
    return mover(rot(e, (0, 0, 0), rx=ergue), base, yaw)


def flor(c, alto, comp, rng, insetos=0, sem_pe=False):
    out = []
    if not sem_pe:
        out.append(cilindro((c[0], 0, c[2]), (c[0], alto, c[2]), 0.4, 0.3, n=8, cor=F["folha"]))
    for k in range(5):
        out += petala(comp * 0.9, comp * 0.35, 0.08, F["folha"], 5.0, k * 72.0 + 20, (c[0], 0.05, c[2]))
    topo = (c[0], alto, c[2])
    for k in range(6):
        y = k * 60.0 + rng.uniform(-8, 8)
        out += petala(comp, comp * 0.55, 0.12, F["petala"], 28.0, y, topo)
        a = math.radians(y)
        for t in (0.5, 0.8):
            p = (topo[0] + math.sin(a) * comp * 1.84 * t * 0.88, topo[1] + comp * 1.84 * t * 0.47 + 0.14,
                 topo[2] + math.cos(a) * comp * 1.84 * t * 0.88)
            out.append(esfera(p, 0.1 * comp, n=4 if JOGO else 6, m=2 if JOGO else 3, cor=F["visgo"]))
        tip = (topo[0] + math.sin(a) * comp * 1.84 * 0.97 * 0.88, topo[1] + comp * 1.84 * 0.97 * 0.47,
               topo[2] + math.cos(a) * comp * 1.84 * 0.97 * 0.88)
        tn, tm = gomos(8, 4)
        out.append(esfera(tip, 0.16 * comp, n=tn, m=tm, cor=F["petala2"]))
    out.append(disco(topo, comp * 0.45, C["furo"], y=alto + 0.1, alto=0.02, n=10, vies=0.0))
    for k in range(5):
        a = k * math.tau / 5
        b = (topo[0] + math.cos(a) * 0.2 * comp, alto + 0.1, topo[2] + math.sin(a) * 0.2 * comp)
        t = (b[0] + math.cos(a) * 0.2, alto + comp * 0.7, b[2] + math.sin(a) * 0.2)
        out.append(cilindro(b, t, 0.05, 0.03, n=4, cor=F["folha"]))
        out.append(esfera(t, 0.1, n=4 if JOGO else 6, m=2 if JOGO else 3, cor=F["visgo"]))
    for j in range(insetos):
        a = math.radians(j * 60.0 + 30)
        p = (topo[0] + math.sin(a) * comp * 1.1, topo[1] + comp * 0.75, topo[2] + math.cos(a) * comp * 1.1)
        out += inseto(p, j * 70.0, 0.55 * comp / 2.4)
    return out


def f_flor(estado):
    """A flor-armadilha: pétalas grudentas com insetos presos; de noite, as pontas acendem."""
    out = [mancha((0, 0, 0), 11.0, F["musgo2"], sem=590, vies=-9700.0)]
    rng = random.Random(59)
    out += flor((0, 0, 0), 1.8, 2.6, rng, insetos=3)
    for k, (x, z, s) in enumerate(((5.0, -3.0, 1.3), (-4.6, -2.6, 1.1), (3.0, 5.0, 0.9), (-6.0, 4.0, 0.8))):
        out += flor((x, 0, z), 0.9 * s, 1.3 * s, rng, insetos=1 if k == 0 else 0)
    if estado == "depois":
        out.append(luz((0, 2.4, 0), 0.25, C["mente"]))
    out += ossos_soltos(6, rng, 3, 9, F["osso"])
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4, 8)
        out.append(esfera((math.cos(a) * d, 0.12, math.sin(a) * d), 0.3, -90.0, 20.0, n=8, m=3, cor=L["inseto"]))
    for k, (x, z) in enumerate(((-9.0, -8.0), (8.0, -10.0))):
        out += arvore((x, 0, z), rng.uniform(8, 11), 595 + k)
    return out, {"rn": 3.5, "ra": 11.0, "c": (0.0, 0.0, 0.0), "alto": 4.5}


def f_marco(estado):
    """A colmeia em torre tomada pelo mato."""
    pecas, m = rl.c_colmeia(estado)
    pecas = recolorir(pecas, {L["revirado"]: F["mancha"], L["barro"]: "#4d3b3d", L["barro2"]: "#3f3138",
                              L["terra"]: F["rocha"]})
    tres_d = "floresta" in MARCO_3D
    if tres_d:
        # a catedral em alta (relatório §239, tools/marcos_alta.py colmeia_a): a torre de 28 m com a boca no pé, de
        # frente para a leitura; sem a árvore no topo, os fungos mais longe da torre (a base dela é mais larga)
        pecas = _so_chao(pecas)
        m = dict(m, c=(0.0, 0.0, 15.0), ra=24.0, marco=28.0)
    for v in range(0 if tres_d else 5):
        pts = []
        for j in range(0, 36, 2 if JOGO else 1):
            y = j * 0.66
            rr = 6.2 * (1 - 0.85 * (y / 26.0) ** 1.3) * 1.02 + 0.3
            a = v * math.tau / 5 + j * 0.2
            pts.append((math.cos(a) * rr, y, math.sin(a) * rr))
        for j in range(len(pts) - 1):
            pecas.append(viga(pts[j], pts[j + 1], 0.24, F["musgo"]))
    if not tres_d:
        topo = arvore((0, 0, 0), 5.0, 601)
        pecas += transformar(topo, lambda q: (q[0], q[1] + 25.4, q[2]))
    rng = random.Random(60)
    for k, (x, z) in enumerate(((-13.0, -10.0), (12.0, -12.0), (-16.0, 6.0))):
        pecas += arvore((x, 0, z), rng.uniform(10, 13), 610 + k)
    for k in range(12):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(12, 17) if tres_d else rng.uniform(7, 12)
        h = rng.uniform(0.5, 1.2)
        pecas += rl.fungo((math.cos(a) * d, 0, math.sin(a) * d), h, h * 0.45, rng.choice((L["chapeu"], L["chapeu2"])))
    return pecas, m


def f_nave(estado, q="b"):
    """A nave caída na floresta: cipós subindo pelas pernas, musgo no casco, uma árvore crescida nela (na barriga
    virada da c, no rastro da a, ao lado da b) e a mata em volta."""
    k = {"sulco": F["mancha"], "rego": F["fundo"], "berma": F["musgo2"]}
    out, m = nave_queda(estado, q, "floresta", k)
    rng = random.Random(62)
    for a, b in _pernas_no_ar(q, "floresta"):
        out.append(viga((a[0], a[1] + 0.25, a[2]), (b[0], b[1] + 0.25, b[2]), 0.2, F["musgo"]))
    # o musgo no casco, nas partes de cima
    cima = sorted((_casco(q, c, "floresta") for c in nc._contorno()), key=lambda w: -w[1])
    feitas = []
    for w in cima:
        if len(feitas) >= 6:
            break
        if all(math.dist(w, f) > 2.5 for f in feitas):
            feitas.append(w)
            out += achatar([esfera(w, 0.9, n=10, m=5, cor=F["musgo2"])], 0.6, w[1])
    # a árvore crescida nela
    d = nc.DADOS[q]
    if q == "c":
        base = _casco(q, (0.0, 1.6, 0.0), "floresta")  # a barriga, virada para cima
    elif q == "a":
        base = _f(*d["rastro"][1])
    else:
        base = _f(-15.5, 11.0)  # ao lado da pétala caída
    out += transformar(arvore((0, 0, 0), 4.5 if q == "c" else 7.5, 620), lambda p: (p[0] + base[0], p[1] + base[1], p[2] + base[2]))
    feitas = 0
    for _ in range(40):
        if feitas >= 3:
            break
        a, dd = rng.uniform(0, math.tau), rng.uniform(18.0, 24.0)
        x, z = 1.0 + math.cos(a) * dd, 1.0 + math.sin(a) * dd
        if _livre(q, "floresta", x, z, 1.5):
            out += arvore(_f(x, z), rng.uniform(9, 13), 630 + feitas)
            feitas += 1
    for j in range(14):
        a, dd = rng.uniform(0, math.tau), rng.uniform(7, 17)
        x, z = 1.0 + math.cos(a) * dd, 1.0 + math.sin(a) * dd
        if _livre(q, "floresta", x, z, 0.2):
            h = rng.uniform(0.5, 1.2)
            out += rl.fungo(_f(x, z), h, h * 0.45, rng.choice((L["chapeu"], L["chapeu2"])))
    return out, m


# ---------------------------------------------------------------- alagado


def agua(c, r_, sem, cor=None):
    return mancha(c, r_, cor or A["agua"], sem=sem, vies=-9650.0, y=0.015)


def arvore_morta(c, h, sem):
    rng = random.Random(sem)
    t = (c[0] + rng.uniform(-0.6, 0.6), h, c[2] + rng.uniform(-0.6, 0.6))
    out = [cilindro((c[0], 0, c[2]), t, 0.35, 0.12, n=7, cor=A["tronco"])]
    for k in range(3):
        b = lerp((c[0], 0, c[2]), t, rng.uniform(0.45, 0.85))
        a = rng.uniform(0, math.tau)
        out.append(cilindro(b, (b[0] + math.cos(a) * 1.6, b[1] + rng.uniform(0.4, 1.2), b[2] + math.sin(a) * 1.6), 0.12,
                            0.03, n=5, cor=A["tronco"]))
    return out


def a_solo(estado):
    """O solo do alagado: a ilha de rocha firme no meio da lama."""
    out = [mancha((0, 0, 0), 16.0, A["lama"], sem=701, vies=-9700.0)]
    rng = random.Random(71)
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.3, 0.3)
        d = rng.uniform(8.0, 13.0)
        out.append(agua((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(2.6, 4.2), 702 + k))
    out.append(rocha((0, 0, 0), 5.4, 1.4, sem=711, cor=A["rocha"], n=11, perfil=((0, 1), (0.6, 0.97), (1, 0.93))))
    out.append(rocha((0, 1.32, 0), 4.6, 0.12, sem=711, cor=A["ilha"], n=11, perfil=((0, 1), (1, 1))))
    for k in range(10):
        a = k * math.tau / 10
        acesa = lido_ate(estado, k / 10)
        if acesa:
            out.append(caixa((math.cos(a) * 4.6, 1.48, math.sin(a) * 4.6), (0.7, 0.06, 0.3), cor=L["lido"], emite=True,
                             contorno=False))
    for k in range(5):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(1.0, 3.5)
        out.append(rocha((math.cos(a) * d, 1.4, math.sin(a) * d), rng.uniform(0.3, 0.7), rng.uniform(0.3, 0.6),
                         sem=720 + k, cor=A["rocha2"], n=6))
    for k in range(10):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6.5, 14.0)
        out += juncos((math.cos(a) * d, 0, math.sin(a) * d), 9, rng, 1.0)
    for k, (x, z) in enumerate(((-10.0, -8.0), (9.0, -10.0), (-13.0, 4.0))):
        out += arvore_morta((x, 0, z), rng.uniform(5, 8), 730 + k)
    for k in range(10):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 14)
        out.append(esfera((math.cos(a) * d, 0.0, math.sin(a) * d), 0.22, 0.0, 90.0, n=8, m=3, cor=A["limo"]))
    return out, {"rn": 5.5, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 1.5, "cor": B_COR["solo"]}


def a_agua(estado):
    """A água do alagado: a fonte limpa brotando no meio da água parada."""
    out = [mancha((0, 0, 0), 13.0, A["agua"], sem=740, vies=-9700.0)]
    rng = random.Random(74)
    for k in range(7):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5, 11)
        out.append(mancha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(1.2, 2.6), A["limo"], sem=741 + k,
                          vies=-9600.0, y=0.02))
    out.append(disco((0, 0, 0), 2.6, A["limpa"], y=0.02, alto=0.03, n=18, vies=-9000.0))
    for rr in (0.9, 1.7):
        out += ps.anel_deitado((0, 0, 0), rr, rr + 0.12, 0.05, 0.07, gomos=16, cor=A["onda"], vies=-8900.0,
                               contorno=False)
    for k in range(6):
        out.append(esfera((rng.uniform(-0.5, 0.5), 0.1, rng.uniform(-0.5, 0.5)), 0.12, n=6, m=3, cor=A["onda"]))
    for k in range(10):
        a = k * math.tau / 10
        out.append(rocha((math.cos(a) * 3.1, 0, math.sin(a) * 3.1), 0.7, 0.5, sem=750 + k, cor=A["rocha"], n=6))
        if lido_ate(estado, k / 10):
            out.append(caixa((math.cos(a) * 3.1, 0.52, math.sin(a) * 3.1), (0.45, 0.06, 0.45), cor=L["lido"], emite=True,
                             contorno=False))
    for k in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5, 12)
        out += juncos((math.cos(a) * d, 0, math.sin(a) * d), 8, rng, 1.0)
    for k in range(8):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.5, 11)
        out.append(disco((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.4, 0.7), A["folha"], y=0.03, alto=0.02,
                         n=8, vies=-8800.0))
    out += arvore_morta((-9.0, 0, -7.0), 6.0, 760)
    return out, {"rn": 3.5, "ra": 13.0, "c": (0.0, 0.0, 0.0), "alto": 1.0, "cor": B_COR["agua"]}


def cranio_nadador(olhos):
    an = [[(w * math.cos(k * math.tau / 10), yc + h * math.sin(k * math.tau / 10), z) for k in range(10)]
          for z, w, h, yc in ((-1.2, 1.4, 0.55, 0.6), (0.0, 1.7, 0.6, 0.6), (1.4, 1.3, 0.45, 0.5), (2.6, 0.9, 0.3, 0.4),
                              (3.4, 0.6, 0.2, 0.35))]
    sk = [P(loft(an), L["osso"])]
    for s in (-1, 1):
        sk.append(caixa((s * 0.9, 1.05, 0.3), (0.45, 0.22, 0.4), cor=L["lido"] if olhos else C["furo"], emite=olhos))
        for j in range(7):
            z = 0.6 + j * 0.42
            w = 1.3 - j * 0.11
            sk.append(cilindro((s * w, 0.3, z), (s * w, -0.05, z + 0.05), 0.07, 0.01, n=4, cor=L["osso2"]))
    return sk


def a_ossada(estado):
    """O bicho nadador: as costas em lombadas saindo da água, as nadadeiras de ossos, o crânio chato na lama."""
    out = [mancha((-4, 0, -3), 14.0, A["agua"], sem=770, vies=-9700.0),
           mancha((7.5, 0, -2.6), 4.0, A["lama"], sem=771, vies=-9600.0, y=0.02)]
    rng = random.Random(77)
    out += mover(cranio_nadador(estado == "depois"), (7.5, 0.0, -2.6), 119.0)
    pts = []
    for i in range(26):
        t = i / 25
        x, z = 5.0 - t * 18.0, -1.5 + t * 10.0 + math.sin(t * 4.0) * 1.2
        y = 2.8 * abs(math.sin(t * math.pi * 2.4)) * (1 - 0.4 * t) - 0.5
        pts.append((x, y, z))
    vert = []
    nv = 0
    for i in range(len(pts) - 1):
        vert.append(viga(pts[i], pts[i + 1], 0.24 * (1 - i / 40), L["osso2"]))
        if pts[i][1] > 0.4 and i % 2 == 0:
            nv += 1
            acesa = lido_ate(estado, nv / 8)
            vert.append(cilindro(pts[i], (pts[i][0], pts[i][1] + 0.7, pts[i][2]), 0.12, 0.03, n=6,
                                 cor=L["lido"] if acesa else L["osso"], emite=acesa))
            d = (pts[i + 1][0] - pts[i][0], pts[i + 1][2] - pts[i][2])
            k = math.hypot(*d)
            nx, nz = -d[1] / k, d[0] / k
            for s in (-1, 1):
                arco = [(pts[i][0] + s * nx * 1.3 * math.sin(th), pts[i][1] * math.cos(th) - 0.3 * math.sin(th),
                         pts[i][2] + s * nz * 1.3 * math.sin(th)) for th in [j * math.pi / 8 for j in range(5)]]
                for j in range(4):
                    vert.append(viga(arco[j], arco[j + 1], 0.1, L["osso"]))
    out += cortar(vert, 0.02)
    for c, a0 in (((3.2, 0.0, -1.0), 150.0), ((2.6, 0.0, 0.6), -40.0), ((-6.0, 0.0, 5.2), 160.0)):
        for j in range(5):
            a = math.radians(a0 + j * 16.0)
            out.append(viga((c[0], 0.15, c[2]), (c[0] + math.sin(a) * 3.0, 0.2, c[2] + math.cos(a) * 3.0), 0.09,
                            L["osso"]))
    for c in pts[2::5]:
        out += ps.anel_deitado((c[0], 0, c[2]), 1.6, 1.75, 0.02, 0.03, gomos=12, cor=A["onda"], vies=-9500.0,
                               contorno=False)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 12)
        out += juncos((math.cos(a) * d - 3, 0, math.sin(a) * d - 3), 8, rng, 1.0)
    return out, {"rn": 4.5, "ra": 14.0, "c": (-2.0, 0.0, 2.6), "alto": 2.6}


def a_ambar(estado):
    """A poça de âmbar que pinga de uma árvore de raízes altas, com insetos presos."""
    out = [mancha((0, 0, 0), 12.0, A["lama"], sem=780, vies=-9700.0)]
    rng = random.Random(78)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        out.append(agua((math.cos(a) * 9.5, 0, math.sin(a) * 9.5), rng.uniform(2.4, 3.6), 781 + k))
    out.append(disco((0, 0, 0), 4.4, L["ambar2"], y=0.0, alto=0.08, n=20, vies=-8800.0))
    out.append(disco((0, 0, 0), 3.8, L["ambar"], y=0.08, alto=0.02, n=20, vies=-8700.0))
    for k, (x, z, esc) in enumerate(((1.2, 0.8, 1.0), (-1.6, 1.4, 0.8), (-0.4, -1.8, 1.2), (2.2, -1.2, 0.7),
                                     (-2.4, -0.6, 0.9))):
        out += inseto((x, -0.05, z), 70.0 * k, esc)
    tronco = (-1.5, 0.0, -5.5)
    out.append(cilindro((tronco[0], 2.6, tronco[2]), (tronco[0] + 0.3, 8.0, tronco[2]), 0.5, 0.2, n=8, cor=A["tronco"]))
    for k in range(7):
        a = k * math.tau / 7
        pe = (tronco[0] + math.cos(a) * 3.2, 0.0, tronco[2] + math.sin(a) * 3.2)
        out += raiz_arco((tronco[0], 2.8, tronco[2]), pe, 3.2, 0.24, 0.14, A["tronco"])
    out += achatar([esfera((tronco[0] + 0.3, 8.0, tronco[2]), 2.6, -25.0, 90.0, n=12, m=5, cor=A["copa"])], 0.5, 8.0)
    for k, (dx, dz) in enumerate(((1.2, 2.0), (0.4, 3.2), (-0.6, 2.6))):
        b = (tronco[0] + dx * 0.4, 3.4, tronco[2] + dz * 0.4)
        out.append(cilindro(b, (tronco[0] + dx, 0.1, tronco[2] + dz), 0.12, 0.2, n=6, cor=L["ambar"]))
    if lido_ate(estado, 0.0):
        out += ps.anel_deitado((0, 0, 0), 4.5, 4.65, 0.1, 0.12, gomos=24, cor=L["lido"], emite=True, contorno=False)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 11)
        out += juncos((math.cos(a) * d, 0, math.sin(a) * d), 8, rng, 1.0)
    return out, {"rn": 4.5, "ra": 12.0, "c": (0.0, 0.0, 0.0), "alto": 3.0}


def a_ovo(estado):
    """O ovo gigante boiando, com as veias que acendem de noite e os ovos menores em volta."""
    out = [mancha((0, 0, 0), 12.0, A["agua"], sem=790, vies=-9700.0),
           mancha((0, 0, 0), 4.2, A["limo"], sem=791, vies=-9600.0, y=0.02)]
    rng = random.Random(79)

    def ovo(c, rx, ry, inc, yaw, veias):
        e = escalar([esfera((0, 0, 0), 1.0, n=16, m=10, cor=A["ovo"])], rx, ry, rx)
        vs = []
        for v in range(veias):
            a0 = v * math.tau / veias + rng.uniform(-0.2, 0.2)
            pts = []
            for j in range(10):
                lat = -0.2 + j * 1.5 / 9
                a = a0 + math.sin(j * 1.1 + v) * 0.18
                pts.append((math.cos(lat) * math.cos(a) * rx * 1.03, math.sin(lat) * ry * 1.03,
                            math.cos(lat) * math.sin(a) * rx * 1.03))
            for j in range(9):
                vs.append(cilindro(pts[j], pts[j + 1], 0.07 * rx, 0.07 * rx, n=4, cor=A["veia"], contorno=False))
        pecas = rot(e + vs, (0, 0, 0), rz=inc)
        pecas = mover(pecas, c, yaw)
        return cortar(pecas, 0.02)
    out += ovo((0.0, 1.2, 0.0), 2.2, 3.4, 16.0, 20.0, 7)
    if estado == "depois":
        out.append(luz((0.6, 4.6, 0.4), 0.22, C["mente"]))
    for k, (x, z, s) in enumerate(((3.6, 1.6, 0.45), (-3.2, 2.4, 0.38), (2.0, -3.6, 0.4))):
        out += ovo((x, 0.5 * s, z), 2.2 * s, 3.4 * s, rng.uniform(-20, 20), rng.uniform(0, 180), 4)
    out += ps.anel_deitado((0, 0, 0), 2.9, 3.05, 0.02, 0.03, gomos=20, cor=A["onda"], vies=-9500.0, contorno=False)
    for k in range(8):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5, 11)
        out += juncos((math.cos(a) * d, 0, math.sin(a) * d), 8, rng, 1.0)
    for k in range(10):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.5, 10)
        out.append(disco((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.4, 0.7), A["folha"], y=0.03, alto=0.02,
                         n=8, vies=-8800.0))
    out += arvore_morta((-8.0, 0, -7.0), 6.5, 795)
    return out, {"rn": 3.5, "ra": 12.0, "c": (0.0, 0.0, 0.0), "alto": 4.5}


def a_marco(estado):
    """O círculo de monólitos meio afundado; o ponto é a pedra do meio, numa ilha de lama."""
    pecas, m = rl.c_monolitos(estado)
    pecas = recolorir(pecas, {"#4c4846": A["lama"]})
    if "alagado" in MARCO_3D:
        # o círculo em alta (relatório §239, tools/marcos_alta.py monolitos_a): dez lâminas a 15 m, dois pórticos e o
        # altar dos sinais na ilha do meio; a leitura na frente do altar
        pecas = _so_chao(pecas)
        m = dict(m, c=(0.0, 0.0, 4.5), ra=21.0, marco=17.0)
    anel = [p for p in pecas if math.hypot(p.centro[0], p.centro[2]) > 11.0]
    resto = [p for p in pecas if math.hypot(p.centro[0], p.centro[2]) <= 11.0]
    out = resto + cortar(descer(anel, 3.5), 0.02)
    out.append(agua((0, 0, 0), 21.0, 800))
    out.append(mancha((0, 0, 0), 4.2, A["lama"], sem=801, vies=-9600.0, y=0.02))
    rng = random.Random(80)
    for k in range(12):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(8, 20)
        out += juncos((math.cos(a) * d, 0, math.sin(a) * d), 8, rng, 1.2)
    for k, (x, z) in enumerate(((-18.0, -10.0), (16.0, -14.0))):
        out += arvore_morta((x, 0, z), rng.uniform(6, 9), 810 + k)
    return out, m


def a_nave(estado, q="b"):
    """A nave caída no alagado: o casco mais afundado (`nave_caida.AFUNDA_BIOMA`), a água em volta, as marolas onde
    o casco sai da água, juncos."""
    k = {"sulco": A["lama"], "rego": A["agua2"], "berma": A["lama"]}
    out, m = nave_queda(estado, q, "alagado", k)
    cx, cz = nc.DADOS[q]["centro"]
    out.append(agua(_f(cx, cz - 1.0), 19.0, 820))
    out.append(mancha(rl.PONTO_C1, 4.5, A["lama"], sem=821, vies=-9600.0, y=0.02))
    rng = random.Random(82)
    for j in range(16):
        a, dd = rng.uniform(0, math.tau), rng.uniform(9, 20)
        x, z = cx + math.cos(a) * dd, cz + math.sin(a) * dd
        if _livre(q, "alagado", x, z, 0.5):
            out += juncos(_f(x, z), 8, rng, 1.2)
    for x, z, fx, fz in _rentes(q, "alagado", 3, longe=4.5):
        c = _f(x + fx * 0.6, z + fz * 0.6)
        out += ps.anel_deitado(c, 3.0, 3.2, 0.02, 0.03, gomos=20, cor=A["onda"], vies=-9500.0, contorno=False)
    return out, m


# ---------------------------------------------------------------- a cena e a folha


def cena_b(fn, estado, chao, sonda_ang=-12.0, ponto=False, com_baliza=False):
    pecas, m = fn(estado)
    c, rn, ra = m["c"], m["rn"], m["ra"]
    out = []
    if ponto:
        for f in rl.anel_tracejado(c, rn + 2.5, C["mente"], 0.45):
            f.faces = [[(q[0], 0.1, q[2]) for q in face] for face in f.faces]
            out.append(Peca(f.faces, f.cor, emite=True, vies=-8000.0, contorno=False))
    out.append(disco((0, 0, 0), ra + 3.0, chao, vies=-10000.0, n=56))
    out += pecas
    if com_baliza and estado == "depois":
        out += baliza(ao_redor(c, 40.0, rn + 0.8), m.get("cor", C["laranja"]))
    dist = m.get("sonda_dist") or rn + 6.5
    sp = ao_redor(c, sonda_ang, dist)
    out += rl.sonda_rc(sp, sonda_ang if estado == "lendo" else angulo_para(sp, c))
    if estado == "lendo":
        alto = m["alto"]
        dp = ao_redor(c, 62.0, rn + 2.5)
        dp = (dp[0], min(3.0, max(1.6, alto * 0.45)), dp[2])
        alvo = (c[0], min(alto * 0.45, 2.6), c[2])
        out += rl.mente(dp, angulo_para(dp, c))
        out += rl.escaner(dp, alvo, min(3.0, rn * 0.6), min(alto, 4.0))
    out.append(poca(c, rn + 1.0, "#2a3440"))
    return out, m


BIOMAS = [
    ("deserto", "Deserto", D, d_poco, "a água",
     "A pergunta difícil é a <b>água</b>: um poço fundo numa fenda. De dia, é só um buraco escuro entre as lajes; de "
     "noite, o vapor sobe e a água brilha lá no fundo.",
     [(d_abrigo, "O abrigo", "a caverna na base da mesa, com a areia entrando (a água já é a pergunta difícil)"),
      (d_ossada, "A ossada: o verme da areia", "a cabeça de boca redonda, de dentes para dentro, e as costelas em "
                                               "arco saindo da areia uma atrás da outra"),
      (d_vidro, "O vidro de raio", "os tubos de vidro ramificados onde o raio caiu, no chão queimado; de noite, "
                                   "brilham fraco"),
      (d_carapaca, "A carapaça trocada", "o casco vazio de um bicho de 9 m, aberto pelas costas, com as patas "
                                         "soltas pela areia"),
      (d_marco, "O marco: a ossada colossal", "o esqueleto de 16 m meio coberto pelas dunas; o ponto de leitura é o "
                                              "crânio"),
      (d_nave, "A nave de quem veio antes", "enterrada na areia até as pernas; a antena e as pétalas pelo chão")]),
    ("gelo", "Gelo", G, g_energia, "a energia",
     "A pergunta difícil é a <b>energia</b>: a fissura quente que derrete o gelo em volta. A água fica em poças, o "
     "vapor sobe e a borda do gelo quebra em lajes.",
     [(g_agua, "A água", "o lago congelado com a rachadura e o buraco no meio, a água escura por baixo"),
      (g_ossada, "A ossada: o bicho de presas", "o crânio largo com as duas presas curvas; o peito e o rabo ainda "
                                                "presos num bloco de gelo"),
      (g_preso, "O bicho preso no gelo", "um inseto grande dentro de um bloco de gelo, com as lascas em volta"),
      (g_cascata, "A cascata congelada", "a água que caía do paredão, parada em colunas de gelo, e a poça "
                                         "congelada no pé"),
      (g_marco, "O marco: o bicho sob o lago", "a sombra de um bicho de 30 m embaixo do gelo; o ponto de leitura é "
                                               "a garra que furou o gelo na beira"),
      (g_nave, "A nave de quem veio antes", "presa no gelo que cresceu em volta, com pingentes nas pernas e lajes "
                                            "de gelo encostadas")]),
    ("floresta", "Floresta", F, f_perigo, "o perigo",
     "A pergunta difícil é o <b>perigo</b>: o ninho ativo escondido sob as raízes de um toco gigante. Os ovos "
     "acendem de noite, e os insetos saem por entre as raízes.",
     [(f_agua, "A água", "a nascente entre as raízes de uma árvore, escorrendo num rego pelo musgo"),
      (f_ossada, "A ossada: o bicho de galhos", "o crânio com os chifres em galhos, as costelas cobertas de musgo e "
                                                "uma árvore nova crescendo por dentro"),
      (f_resina, "A árvore que sangra resina", "a árvore seca que sangra resina em poças, com insetos presos"),
      (f_flor, "A flor-armadilha", "a flor gigante de pétalas grudentas, com insetos presos; de noite, as pontas "
                                   "acendem"),
      (f_marco, "O marco: a colmeia tomada pelo mato", "a torre de barro de 26 m com cipós subindo e uma árvore no "
                                                       "alto; o ponto é a boca no pé"),
      (f_nave, "A nave de quem veio antes", "tomada pelo mato: cipós pelo casco e uma árvore crescendo em cima")]),
    ("alagado", "Alagado", A, a_solo, "o solo",
     "A pergunta difícil é o <b>solo</b>: a ilha de rocha firme no meio da lama, o único chão onde a colônia pode "
     "construir.",
     [(a_agua, "A água", "a fonte limpa brotando no meio da água parada, na roda de pedras"),
      (a_ossada, "A ossada: o bicho nadador", "as costas em lombadas saindo da água, as nadadeiras de ossos e o "
                                              "crânio chato na lama"),
      (a_ambar, "A poça de âmbar", "o âmbar que pinga de uma árvore de raízes altas, com insetos presos"),
      (a_ovo, "O ovo gigante boiando", "um ovo de 7 m boiando, com as veias que acendem de noite, e ovos menores "
                                       "em volta"),
      (a_marco, "O marco: os monólitos afundados", "o círculo de lâminas meio afundado na água; o ponto é a pedra do "
                                                   "meio, numa ilha de lama"),
      (a_nave, "A nave de quem veio antes", "meio afundada no alagado; a sonda dela, morta na margem, é o ponto de "
                                            "leitura")]),
]


def bloco(chave, nome, cores, destaque, pergunta, texto, seis):
    lendo, m = cena_b(destaque, "lendo", cores["chao"])
    big = rl.desenha(lendo, "base_l34", 1060, "bio_%s_lendo.svg" % chave)
    noite, _ = cena_b(destaque, "depois", cores["chao"], sonda_ang=20.0, com_baliza=True)
    nt = rl.desenha(rl.de_noite(noite), "base_l34", 640, "bio_%s_noite.svg" % chave, noite=True, sem=("planta",))
    tipos = []
    for k, (fn, t, rot_) in enumerate(seis):
        marco = t.startswith("O marco") or t.startswith("A nave")
        p, _ = cena_b(fn, "antes", cores["chao"], ponto=marco)
        tipos.append(rl.desenha(p, "base_l34", 740, "bio_%s_tipo%d.svg" % (chave, k)) + (t, rot_))
    print("BIOMA", chave, len(lendo), "peças no destaque")
    amostras = "".join('<i style="background:%s"></i>' % cores[c] for c in ("chao", "mancha", "rocha"))
    h = ['<div class="bloco"><div class="linha"><div class="txt"><h2>%s</h2><div class="cores">%s<span>o chão do '
         'jogo</span></div><p>%s</p><p class="c">Lida, a baliza fica com a cor da pergunta (%s), e a história do '
         'planeta anda.</p></div>' % (nome, amostras, texto, pergunta)]
    nome_, Lp, Ap, _ = big
    h.append('<div class="q"><img src="%s" width="%d" height="%d"><span>A pergunta difícil, de dia: o drone lendo e '
             'a sonda de guarda</span></div>' % (nome_, Lp, Ap))
    nome_, Lp, Ap, _ = nt
    h.append('<div class="q"><img class="noite" src="%s" width="%d" height="%d"><span>de noite, lida, com a baliza'
             '</span></div></div><div class="seis">' % (nome_, Lp, Ap))
    for nome_, Lp, Ap, _, t, rot_ in tipos:
        h.append('<div class="t"><img src="%s" width="%d" height="%d"><b>%s</b><span>%s</span></div>' % (
            nome_, Lp, Ap, t, rot_))
    h.append("</div></div>")
    alt_linha = max(big[2] + 40, nt[2] + 40, 520)
    alt_seis = sum(max(t[2] for t in tipos[i:i + 3]) + 72 for i in (0, 3))
    return "".join(h), alt_linha + alt_seis + 40


CSS = rl.CSS + ('.cores{display:flex;align-items:center;gap:6px;margin:0 0 12px}.cores i{width:26px;height:26px;'
                'border-radius:4px;display:inline-block;border:1px solid #444}.cores span{font-size:13px;'
                'color:#8f949c;margin-left:6px}.txt p b{color:#f0a060}')

SUB = ('Pedido dele: cada bioma com lugares próprios (VISUAL-LUGARES §8), e a ossada muda com o bioma, porque o mesmo '
       'bicho não viveria em todos os planetas. Em cada bioma: a pergunta difícil em destaque (a história daquele '
       'planeta), de dia e de noite; embaixo, seis lugares: uma resposta comum na cara do bioma, a ossada do bicho '
       'de lá, os dois achados só dele, o marco só dele e a nave de quem veio antes. O chão de cada um tem as cores '
       'do jogo. A sonda RECON-02 está em cada desenho para a escala (4,5 m de largura); nos marcos e na nave, o '
       'anel ciano marca o ponto de leitura.')


def html(blocos, titulo, sub):
    return ('<html><head><meta charset="utf-8"><style>%s</style></head><body><h1>%s</h1><div class="sub">%s</div>%s'
            '</body></html>' % (CSS, titulo, sub, "".join(blocos)))


def main():
    ps.VISTAS["base_l34"] = lambda p: rb._tres_quartos(p, 34.0, 28.0)
    os.makedirs(rl.SAIDA, exist_ok=True)
    feitos = []
    for chave, nome, cores, destaque, pergunta, texto, seis in BIOMAS:
        feitos.append((chave, nome) + bloco(chave, nome, cores, destaque, pergunta, texto, seis))
    rl.foto(html([b for _, _, b, _ in feitos], "Os lugares de estudo em cada bioma", SUB), "folha_biomas",
            150 + sum(a for _, _, _, a in feitos))
    for chave, nome, b, a in feitos:
        rl.foto(html([b], "Os lugares de estudo: " + nome.lower(), SUB), "folha_biomas_" + chave, 150 + a)


if __name__ == "__main__":
    main()
