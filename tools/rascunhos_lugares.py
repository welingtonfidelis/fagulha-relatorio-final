#!/usr/bin/env python3
"""Os lugares de estudo na fase visual (docs/VISUAL-LUGARES.md §6): três caminhos em 2D, com a sonda RECON-02 do
jogo ao lado para a escala.

  A. Os seis, crescidos: os mesmos seis tipos (a sonda antiga, a ossada, o cristal, o ninho, a pedra marcada, a
     resina); o núcleo do tamanho de hoje e uma área de 15 a 25 m em volta contando a história; as partes lidas
     acendem em ciano.
  B. As perguntas da colônia: água, ar, solo, energia, abrigo e perigo; no fim, o drone crava a baliza da sonda com a
     cor da pergunta, e a ficha da colônia se preenche.
  C. Os marcos: seis marcos de 15 a 25 m que se veem do mapa inteiro; o drone lê o ponto de leitura no pé de cada um.

Cada caminho: um lugar em destaque (de três quartos com o drone lendo e a sonda de guarda; a planta com o núcleo e a
área; de noite, chegando de longe; antes e depois do estudo) e os seis tipos lado a lado. Usa o motor das folhas da
sonda (`proposta_sonda.py`) e as peças de `rascunhos_base.py`.

Rodar: python3 tools/rascunhos_lugares.py  ->  tools/capturas/lugares/folha_lugares.png (e folha_lugares_a/b/c.png)
Metros; y para cima, z para a frente. O chão em y = 0.
"""
import math
import os
import random
import subprocess

import proposta_sonda as ps
import rascunhos_base as rb
import recon02 as r
from proposta_sonda import Peca, caixa, cilindro, esfera, loft, prisma_y
from rascunhos_base import C, P, disco, faixa, luz, mover, poca, viga

SAIDA = os.path.join(rb.AQUI, "capturas", "lugares")

L = {
    "chao": "#5a524a",
    "rocha": "#655d54", "rocha2": "#544d46", "laje": "#6c6359",
    "osso": "#d9cfb6", "osso2": "#c2b69c", "mancha": "#3e362f",
    "roxo": "#9c6ce8", "roxo2": "#7c52c9", "lilas": "#5a5060", "veio": "#241e28",
    "terra": "#6d4f37", "barro": "#82623f", "barro2": "#6c5036", "revirado": "#5c4634", "toca": "#2c1712",
    "ovo": "#ddd6bc",
    "monolito": "#3b3d44", "glifo0": "#2e5853", "glifo": "#5ff0d8",
    "tronco": "#4c3c31", "ambar": "#d98b25", "ambar2": "#b06812", "chao_ambar": "#5f4b35", "inseto": "#211b17",
    "sinter": "#d5ccb4", "sinter2": "#c1b79e", "crosta": "#8e897b", "agua": "#3dbfcc", "jato": "#e6f2f0",
    "chamine": "#6d6457", "enxofre": "#cbb645", "chao_enxofre": "#76693c", "gas": "#c9cc98", "boca": "#5a2310",
    "tapete": "#4e6541", "tapete2": "#5c4c6a", "pe_fungo": "#d2c7b2", "chapeu": "#8c5fa9", "chapeu2": "#6f9150",
    "lamela": "#3d3040",
    "basalto": "#38332f", "queimado": "#2a2624", "magma": "#ff6a2a",
    "areia": "#857860", "ovo_vivo": "#d0382c", "quitina": "#3b2b27",
    "sulco": "#3a322b", "berma": "#6a5946", "pano": "#d6ccb6", "pano2": "#c86a33",
    "velho": "#aaa18f", "velho_l": "#9a6c48",
    "lido": "#62e4ff",    # o que o drone já leu (a cor da mente)
    "leque": "#62e5fe",   # os leques do escâner (transparentes)
    "feixe": "#4c9dfe",   # o farol azul do lugar (transparente)
    "marca": "#8cc2ff",
    "planta_area": "#ece3cb",
    "pisca": "#ff4a3a",
    "janela": "#2e2b26",  # as janelas da nave caída (acesas de noite)
}
# o que acende de noite (a cor do dia -> a da noite)
NOITE_COR = {
    L["roxo"]: "#b98cff", L["roxo2"]: "#a274f5", L["ambar"]: "#ffae42", L["ambar2"]: "#e8901f",
    L["agua"]: "#55e8f4", L["chapeu"]: "#d595ff", L["chapeu2"]: "#a9ff7c", L["toca"]: "#d9563a",
    L["glifo0"]: "#3a9488", L["boca"]: "#ff7a30", L["janela"]: "#ffb648",
}
# o que se vê através (chapado e transparente): de dia e a cor de noite
VAPOR, GAS, FUMO = "#eef4f3", "#dcdc98", "#4d4741"
VAPOR_N, GAS_N, FUMO_N = "#3d6b74", "#4a4c30", "#5c2d18"
NOITE_TRANSP = {VAPOR: VAPOR_N, GAS: GAS_N, FUMO: FUMO_N}
TRANSP = {L["leque"]: 0.26, L["feixe"]: 0.5, VAPOR: 0.55, GAS: 0.5, FUMO: 0.6, VAPOR_N: 0.45, GAS_N: 0.45,
          FUMO_N: 0.55}
rb.EMITE.update(set(NOITE_COR.values()) | {L["magma"], L["glifo"], L["lido"], L["feixe"], L["marca"], L["pisca"],
                                           L["ovo_vivo"], C["mente"]})


def nuvem(c, r_, cor=VAPOR, achata=1.0):
    """Vapor, gás ou fumaça: uma bola chapada e transparente."""
    e = esfera(c, r_, n=14, m=7, cor=cor, emite=True, contorno=False)
    return achatar([e], achata, c[1]) if achata != 1.0 else [e]

# ---------------------------------------------------------------- transformações


def lerp(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def transformar(pecas, f):
    novas = []
    for p in pecas:
        n = Peca([[f(q) for q in face] for face in p.faces], p.cor, emite=p.emite, grupo=p.grupo, vies=p.vies,
                 contorno=p.contorno)
        if hasattr(p, "liso"):
            n.liso = p.liso
        novas.append(n)
    return novas


def rot(pecas, c=(0.0, 0.0, 0.0), rx=0.0, rz=0.0, ry=0.0):
    """Gira em volta de `c`: primeiro em x, depois em z, depois em y (graus)."""
    ax, az, ay = math.radians(rx), math.radians(rz), math.radians(ry)

    def f(q):
        x, y, z = q[0] - c[0], q[1] - c[1], q[2] - c[2]
        y, z = y * math.cos(ax) - z * math.sin(ax), y * math.sin(ax) + z * math.cos(ax)
        x, y = x * math.cos(az) - y * math.sin(az), x * math.sin(az) + y * math.cos(az)
        x, z = x * math.cos(ay) + z * math.sin(ay), -x * math.sin(ay) + z * math.cos(ay)
        return (x + c[0], y + c[1], z + c[2])
    return transformar(pecas, f)


def achatar(pecas, ky, y0=0.0):
    return transformar(pecas, lambda q: (q[0], y0 + (q[1] - y0) * ky, q[2]))


def recolorir(pecas, mapa, apagar=False):
    out = []
    for p in pecas:
        cor = mapa.get(p.cor, p.cor)
        em = p.emite and not apagar
        if p.emite and apagar:
            cor = C["grafite"]
        n = Peca(p.faces, cor, emite=em, grupo=p.grupo, vies=p.vies, contorno=p.contorno)
        if hasattr(p, "liso"):
            n.liso = p.liso
        out.append(n)
    return out


def angulo_para(de, para):
    """O yaw (graus) que vira o +z de uma peça em `de` para `para`."""
    return math.degrees(math.atan2(para[0] - de[0], para[2] - de[2]))


# ---------------------------------------------------------------- peças dos lugares


def rocha(c, r_, h, sem=1, cor=None, n=7, perfil=((0.0, 1.0), (0.45, 0.9), (0.8, 0.6), (1.0, 0.28)), **kw):
    rng = random.Random(sem)
    fase = rng.random() * 6
    jit = [0.82 + 0.34 * rng.random() for _ in range(n)]
    aneis = []
    for fy, fr in perfil:
        anel = []
        for i in range(n):
            a = fase + i * math.tau / n
            rr = r_ * fr * jit[i] * (0.94 + 0.12 * rng.random())
            anel.append((c[0] + math.cos(a) * rr, c[1] + fy * h, c[2] + math.sin(a) * rr))
        aneis.append(anel)
    return P(loft(aneis), cor or L["rocha"], **kw)


def cristal(b, topo, r_, cor=None, ponta=0.22):
    cor = cor or L["roxo"]
    m = lerp(b, topo, 1 - ponta)
    return [cilindro(b, m, r_, r_ * 0.94, n=6, cor=cor), cilindro(m, topo, r_ * 0.94, 0.03, n=6, cor=cor)]


def lamina(a, b, c, cor=None):
    """Um triângulo fino (os leques do escâner), com as duas faces."""
    u = (b[0] - a[0], b[1] - a[1], b[2] - a[2])
    v = (c[0] - a[0], c[1] - a[1], c[2] - a[2])
    n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
    k = math.sqrt(sum(x * x for x in n)) or 1.0
    n = tuple(x / k * 0.015 for x in n)
    cima = [(p[0] + n[0], p[1] + n[1], p[2] + n[2]) for p in (a, b, c)]
    baixo = [(p[0] - n[0], p[1] - n[1], p[2] - n[2]) for p in (a, b, c)]
    return P(loft([baixo, cima]), cor or L["leque"], emite=True, contorno=False)


def linha(a, b, r_=0.06, cor=None):
    return cilindro(a, b, r_, n=6, cor=cor or L["lido"], emite=True, contorno=False)


def mancha(c, r_, cor, sem=1, n=12, vies=-9600.0, y=0.012):
    """Uma mancha de chão irregular (a área do lugar)."""
    rng = random.Random(sem)
    pts = []
    for i in range(n):
        a = i * math.tau / n
        rr = r_ * (0.8 + 0.3 * rng.random())
        pts.append((c[0] + math.cos(a) * rr, c[2] + math.sin(a) * rr))
    return rb.plano(pts, y, y + 0.01, cor, contorno=False, vies=vies)


def rego(pts, w, cor, vies=-9000.0, y=0.03, emite=False):
    out = []
    for i in range(len(pts) - 1):
        f = faixa(pts[i], pts[i + 1], w, cor, vies=vies, y=y)
        f.emite = emite
        out.append(f)
        if i > 0:
            d = disco(pts[i], w / 2, cor, y=y, alto=0.01, n=10, vies=vies)
            d.emite = emite
            out.append(d)
    return out


def inseto(c, yaw=0.0, esc=1.0, cor=None):
    cor = cor or L["inseto"]
    out = [esfera((0, 0.25, -0.35), 0.38, n=10, m=5, cor=cor), esfera((0, 0.28, 0.2), 0.26, n=10, m=5, cor=cor),
           esfera((0, 0.3, 0.52), 0.18, n=8, m=4, cor=cor)]
    for z in (-0.1, 0.18, 0.4):
        for s in (-1, 1):
            out.append(viga((s * 0.15, 0.3, z), (s * 0.55, 0.45, z + 0.05), 0.035, cor))
            out.append(viga((s * 0.55, 0.45, z + 0.05), (s * 0.75, 0.0, z + 0.1), 0.03, cor))
    out = transformar(out, lambda q: (q[0] * esc, q[1] * esc, q[2] * esc))
    return mover(out, c, yaw)


def monolito(w, d, h, glifos=0, cor_g=None, sem=1, cor=None):
    """A lâmina de pedra: afina para cima e lasca no topo; os sinais na face da frente (+z)."""
    rng = random.Random(sem)
    perfil = ((0.0, 1.0, 1.0, 0.0), (0.5, 0.96, 0.95, 0.04), (0.85, 0.82, 0.85, 0.08),
              (1.0, 0.5, 0.7, 0.28 * rng.choice((-1, 1))))
    aneis = []
    for fy, fw, fd, dx in perfil:
        ww, dd, ox = w * fw / 2, d * fd / 2, dx * w
        aneis.append([(ox - ww, h * fy, -dd), (ox + ww, h * fy, -dd), (ox + ww, h * fy, dd), (ox - ww, h * fy, dd)])
    out = [P(loft(aneis), cor or L["monolito"])]
    cor_g = cor_g or L["glifo"]
    for k in range(glifos):
        fy = 0.12 + 0.62 * k / max(1, glifos)
        fd = 1.0 - 0.1 * fy / 0.5 if fy < 0.5 else 0.95 - 0.1 * (fy - 0.5) / 0.35
        fw = 1.0 - 0.04 * fy / 0.5 if fy < 0.5 else 0.96 - 0.14 * (fy - 0.5) / 0.35
        z = d * fd / 2 + 0.03
        gw = w * fw * rng.uniform(0.25, 0.55)
        x = rng.uniform(-0.2, 0.2) * w * fw
        out.append(caixa((x, h * fy, z), (gw, 0.13, 0.05), cor=cor_g, emite=cor_g == L["glifo"], contorno=False))
        if rng.random() < 0.6:
            out.append(caixa((x + gw * 0.6, h * fy + 0.2, z), (0.14, 0.4, 0.05), cor=cor_g, emite=cor_g == L["glifo"],
                             contorno=False))
    return out


def fungo(c, h, rc, cor_chapeu, inclina=0.0):
    out = [cilindro((0, 0, 0), (0, h, 0), max(0.12, rc * 0.16), max(0.1, rc * 0.12), n=10, cor=L["pe_fungo"]),
           cilindro((0, h - 0.15, 0), (0, h - 0.05, 0), rc * 0.92, n=16, cor=L["lamela"])]
    out += achatar([esfera((0, h - 0.1, 0), rc, 0.0, 90.0, n=16, m=5, cor=cor_chapeu)], 0.45, h - 0.1)
    if inclina:
        out = rot(out, (0, 0, 0), rz=inclina)
    return mover(out, c, 0.0)


def baliza(c, cor_bandeira):
    """A baliza da sonda cravada no lugar lido: o mastro, a bandeira da pergunta e a luz da mente."""
    out = [prisma_y(c, 0.35, 6, 0.0, 0.3, cor=C["grafite"]),
           viga((c[0], 0.0, c[2]), (c[0], 3.6, c[2]), 0.07, C["casco"]),
           caixa((c[0] + 0.55, 3.15, c[2]), (1.0, 0.7, 0.05), cor=cor_bandeira),
           caixa((c[0], 1.6, c[2]), (0.22, 0.5, 0.22), cor=C["laranja"]),
           luz((c[0], 3.75, c[2]), 0.16, C["mente"])]
    return out


def feixe(c, alto):
    """O farol de hoje: a faixa azul que sobe do lugar e a marca que flutua em cima."""
    topo = alto + 9.0
    return [cilindro((c[0], 0.3, c[2]), (c[0], topo, c[2]), 0.32, n=10, cor=L["feixe"], emite=True, contorno=False),
            cilindro((c[0], topo + 0.6, c[2]), (c[0], topo + 1.5, c[2]), 0.55, 0.02, n=4, cor=L["marca"], emite=True),
            cilindro((c[0], topo + 0.6, c[2]), (c[0], topo - 0.3, c[2]), 0.55, 0.02, n=4, cor=L["marca"], emite=True)]


def anel_tracejado(c, r_, cor, larg=0.35, passo=1.7):
    """Um anel tracejado bem alto (só a planta o mostra): a volta do drone ou a borda da área."""
    out = []
    n = max(8, int(math.tau * r_ / passo))
    for k in range(n):
        a0, a1 = k * math.tau / n, (k + 0.55) * math.tau / n
        p0 = (c[0] + math.cos(a0) * r_, 0.0, c[2] + math.sin(a0) * r_)
        p1 = (c[0] + math.cos(a1) * r_, 0.0, c[2] + math.sin(a1) * r_)
        f = faixa(p0, p1, larg, cor, vies=0.0, y=40.0)
        f.emite = True
        f.grupo = "planta"
        out.append(f)
    return out


# ---------------------------------------------------------------- A. os seis, crescidos


def lido_ate(estado, frac):
    """As partes que o drone já leu: antes nada, lendo até a metade, depois todas."""
    return {"antes": False, "lendo": frac < 0.5, "depois": True}[estado]


def a_sonda(estado):
    out = []
    cap = [cilindro((-2.6, 0, 0), (2.2, 0, 0), 1.9, 1.1, n=12, cor=L["velho"]),
           cilindro((2.2, 0, 0), (3.0, 0, 0), 1.1, 0.7, n=12, cor=C["grafite"]),
           cilindro((-2.95, 0, 0), (-2.6, 0, 0), 2.1, 2.05, n=14, cor=C["queimado"]),
           cilindro((-0.65, 0, 0), (-0.25, 0, 0), 1.6, 1.56, n=12, cor=L["velho_l"])]
    for k, x in enumerate((-1.9, -1.2, 0.6, 1.5)):
        rr = 1.9 - 0.8 * (x + 2.6) / 4.8
        acesa = lido_ate(estado, k / 4)
        cap.append(caixa((x, rr * 0.97, 0), (0.12, 0.1, rr * 1.3), cor=L["lido"] if acesa else C["friso"], emite=acesa,
                         contorno=False))
    cap.append(caixa((0.5, 0.3, 1.45), (1.1, 1.0, 0.14), cor=C["furo"]))
    # a asa solar quebrada, de pé
    asa = [caixa((0, 1.6, 0), (0.12, 3.2, 1.7), cor=C["painel"]), caixa((0, 3.25, 0), (0.14, 0.12, 1.8), cor=C["laranja"])]
    cap += mover(rot(asa, (0, 0, 0), rz=-28, rx=10), (0.8, 1.2, -1.0), 0.0)
    asa2 = [caixa((0, 0.9, 0), (0.12, 1.8, 1.7), cor=C["painel"])]
    cap += mover(rot(asa2, (0, 0, 0), rz=70), (2.5, 0.3, -2.6), 30.0)
    # as pernas, de lado, para cima
    for z, a in ((-1.2, -35), (1.0, 30)):
        cap.append(viga((1.0, -0.4, z), (2.2, 2.4, z * 1.8), 0.1, C["grafite"]))
        cap.append(viga((2.2, 2.4, z * 1.8), (2.6, 2.9, z * 2.0), 0.08, C["prata"]))
    # a antena: o mastro torto e o prato; lida, ela volta a transmitir
    viva = estado == "depois"
    cap.append(viga((-1.4, 1.6, 0.2), (-1.8, 4.2, 0.6), 0.08, C["grafite"]))
    cap.append(cilindro((-1.8, 4.2, 0.6), (-2.3, 4.6, 0.9), 0.9, 0.2, n=12, cor=C["casco"]))
    cap.append(luz((-1.8, 4.35, 0.6), 0.2, L["lido"] if viva else L["pisca"]))
    out += mover(rot(cap, (0, 0, 0), rz=-10, rx=6), (0, 1.25, 0), 20.0)
    # a área: o sulco da queda, as bermas, os pedaços e o paraquedas preso nas pedras
    sul = [(-1.5, 0, -1.0), (-5.5, 0, -6.0), (-10.0, 0, -11.0), (-14.0, 0, -15.5)]
    out.append(mancha((-8, 0, -8), 9.0, L["sulco"], sem=3, vies=-9700.0))
    out += rego(sul, 3.2, C["queimado"], vies=-9500.0)
    rng = random.Random(5)
    for i in range(len(sul) - 1):
        a, b = sul[i], sul[i + 1]
        dx, dz = b[0] - a[0], b[2] - a[2]
        k = math.hypot(dx, dz)
        nx, nz = -dz / k, dx / k
        yaw = math.degrees(math.atan2(dx, dz))
        for s in (-1, 1):
            # a berma: a terra que a queda empurrou para os lados, baixa e em pedaços
            for t in (0.18, 0.5, 0.82):
                alto = (0.55 - 0.12 * i) * rng.uniform(0.7, 1.2)
                berma = rot([caixa((0, 0, 0), (1.5, alto, k * 0.3), cor=L["sulco"])], (0, 0, 0), rz=s * 18,
                            rx=rng.uniform(-6, 6))
                p = (a[0] + dx * t + s * nx * 2.3, alto * 0.25, a[2] + dz * t + s * nz * 2.3)
                out += mover(berma, p, yaw + rng.uniform(-10, 10))
    for k in range(14):
        t = rng.random()
        i = min(2, int(t * 3))
        p = lerp(sul[i], sul[i + 1], t * 3 - i)
        p = (p[0] + rng.uniform(-3, 3), 0.15, p[2] + rng.uniform(-3, 3))
        cor = rng.choice((L["velho"], C["grafite"], C["laranja"], C["painel"], C["prata"]))
        out += mover([caixa((0, 0.12, 0), (rng.uniform(0.4, 1.2), 0.25, rng.uniform(0.3, 0.9)), cor=cor)], p,
                     rng.uniform(0, 180))
    pq = (9.0, 0, -6.0)
    for k, (dx, dz, rr, h) in enumerate(((0, 0, 1.6, 1.8), (2.6, 1.0, 1.2, 1.3), (-1.8, 2.0, 1.0, 1.0), (1.0, -2.2, 1.3, 1.5))):
        out.append(rocha((pq[0] + dx, 0, pq[2] + dz), rr, h, sem=20 + k))
    # o paraquedas murcho por cima das pedras: a cúpula achatada em gomos brancos e laranja, torta
    gomos = []
    for k in range(10):
        a0, a1 = k * 36.0, (k + 1) * 36.0
        gomos.append(ps.setor((0, 0, 0), 0.3, 3.4, a0, a1, 0.0, 0.08, cor=L["pano"] if k % 2 else L["pano2"]))
    gomos = transformar(gomos, lambda q: (q[0], q[1] + 1.6 * (1 - (q[0] ** 2 + q[2] ** 2) / 11.6), q[2]))
    out += mover(rot(gomos, (0, 0, 0), rz=12, rx=-8), (pq[0] + 0.5, 0.4, pq[2] + 0.3), 20.0)
    for dz in (-0.6, 0.0, 0.6):
        out.append(viga((2.2, 0.4, dz * 0.5), (pq[0] - 2.4, 1.2, pq[2] + 1.4 + dz), 0.03, C["escuro"]))
    return out, {"rn": 4.5, "ra": 20.0, "c": (0.0, 0.0, 0.0), "alto": 4.6}


def cranio(olhos_lidos):
    """O crânio do bicho (3,8 m de comprimento): a caixa, o queixo, as órbitas, as presas e os chifres para trás."""
    an = []
    for z, w, h, yc in ((-1.8, 1.2, 1.0, 1.4), (-1.0, 1.45, 1.3, 1.6), (0.0, 1.3, 1.15, 1.5), (0.9, 0.95, 0.8, 1.2),
                        (1.8, 0.6, 0.45, 0.9), (2.4, 0.35, 0.25, 0.7)):
        an.append([(w * math.cos(k * math.tau / 10), yc + h * math.sin(k * math.tau / 10), z) for k in range(10)])
    cr = [P(loft(an), L["osso"])]
    queixo = [[(w * math.cos(k * math.tau / 8), yc + h * math.sin(k * math.tau / 8), z) for k in range(8)]
              for z, w, h, yc in ((-0.8, 1.0, 0.4, 0.4), (0.8, 0.8, 0.35, 0.3), (2.0, 0.45, 0.2, 0.25))]
    cr.append(P(loft(queixo), L["osso2"]))
    for s in (-1, 1):
        cr.append(caixa((s * 0.75, 2.0, 0.55), (0.55, 0.42, 0.3), cor=L["lido"] if olhos_lidos else C["furo"],
                        emite=olhos_lidos))
        cr.append(cilindro((s * 0.45, 0.9, 2.0), (s * 0.7, -0.1, 3.0), 0.2, 0.02, n=8, cor=L["osso"]))
        cr.append(cilindro((s * 0.9, 2.6, -1.2), (s * 1.9, 3.8, -2.6), 0.32, 0.04, n=8, cor=L["osso2"]))
    for k in range(4):
        x = -0.45 + k * 0.3
        cr.append(cilindro((x, 0.55, 1.9 - abs(x) * 0.6), (x * 1.1, 0.15, 2.0 - abs(x) * 0.6), 0.07, 0.01, n=5,
                           cor=L["osso"]))
    return cr


def a_ossada(estado):
    out = [mancha((-2, 0, -4), 11.0, L["mancha"], sem=7, vies=-9700.0)]
    # o crânio, de frente, meio enterrado
    out += mover(rot(cranio(estado == "depois"), (0, 0, 0), rx=-8), (1.5, 0.0, 2.2), 25.0)
    # o peito: as costelas em arco sobre a coluna, que some no chão pela área
    esp = [(0.0, 3.6, -1.2), (-1.5, 3.4, -3.2), (-3.4, 2.6, -5.6), (-5.6, 1.7, -8.4), (-8.0, 0.9, -11.4),
           (-10.6, 0.4, -14.6), (-13.2, 0.1, -17.6)]
    nv = 0
    for i in range(len(esp) - 1):
        a, b = esp[i], esp[i + 1]
        for t in (0.0, 0.5):
            p = lerp(a, b, t)
            nv += 1
            acesa = lido_ate(estado, nv / 12)
            out.append(prisma_y(p, 0.42, 6, p[1] - 0.35, p[1] + 0.25, cor=L["osso2"]))
            out.append(cilindro((p[0], p[1] + 0.25, p[2]), (p[0] + 0.1, p[1] + 0.85, p[2] + 0.2), 0.12, 0.03, n=6,
                                cor=L["lido"] if acesa else L["osso"], emite=acesa))
    for i, (a, b, wid, quebra) in enumerate(((esp[0], esp[1], 4.6, 1.0), (esp[1], esp[2], 4.4, 0.75),
                                             (esp[2], esp[3], 3.8, 1.0), (esp[3], esp[4], 3.0, 0.6))):
        p = lerp(a, b, 0.3)
        H = p[1]
        d = (b[0] - a[0], b[2] - a[2])
        k = math.hypot(*d)
        nx, nz = -d[1] / k, d[0] / k
        for s in (-1, 1):
            q = quebra if s > 0 else 1.0
            pts = []
            for j in range(6):
                th = (j / 5) * math.pi / 2 * q
                pts.append((p[0] + s * nx * wid * math.sin(th), H * math.cos(th), p[2] + s * nz * wid * math.sin(th)))
            for j in range(5):
                out.append(viga(pts[j], pts[j + 1], 0.2 - 0.02 * j, L["osso"]))
    # ossos soltos e os fungos que brilham de noite
    rng = random.Random(9)
    for k in range(10):
        c = (rng.uniform(-14, 10), 0.1, rng.uniform(-16, 10))
        if math.hypot(c[0], c[2]) < 6:
            continue
        a = rng.uniform(0, math.tau)
        out.append(viga(c, (c[0] + math.cos(a) * 1.4, 0.15, c[2] + math.sin(a) * 1.4), 0.12, L["osso2"]))
    for c in ((-1.2, 3.7, -2.2), (-3.0, 2.9, -5.0), (2.6, 0.4, 3.6), (-6.0, 1.9, -8.6), (0.6, 0.3, -3.0)):
        out.append(esfera(c, 0.25, n=8, m=4, cor=L["chapeu2"]))
    return out, {"rn": 5.0, "ra": 19.0, "c": (0.0, 0.0, 0.0), "alto": 4.6}


VEIO = [(-18.0, 0, -8.5), (-9.0, 0, -2.0), (0.0, 0, 0.0), (9.0, 0, 4.6), (18.0, 0, 6.0)]


def lajes(p, nx, nz, yaw, rng, tam=1.0, cor=None, cor2=None):
    """As lajes que a rachadura levantou dos dois lados, cada uma de um jeito (umas faltam, outras se apoiam)."""
    out = []
    for s in (-1, 1):
        if rng.random() < 0.25:
            continue
        w, h, d = rng.uniform(1.2, 2.4) * tam, rng.uniform(0.25, 0.5) * tam, rng.uniform(1.4, 2.6) * tam
        laje = [caixa((0, 0, 0), (w, h, d), cor=rng.choice((cor or L["laje"], cor2 or L["rocha2"])))]
        laje = rot(laje, (0, 0, 0), rz=-s * rng.uniform(10, 38), rx=rng.uniform(-8, 8))
        off = rng.uniform(0.9, 1.7) * tam
        out += mover(laje, (p[0] + s * nx * off, h * 0.6 + rng.uniform(0, 0.25), p[2] + s * nz * off),
                     yaw + rng.uniform(-28, 28))
    return out


def a_cristal(estado):
    out = []
    out += rego(VEIO, 8.0, L["lilas"], vies=-9700.0, y=0.012)
    # a rachadura, em pedaços: acende do núcleo para fora com a leitura
    rng = random.Random(2)
    for i in range(len(VEIO) - 1):
        a, b = VEIO[i], VEIO[i + 1]
        n = int(math.hypot(b[0] - a[0], b[2] - a[2]) / 1.5)
        for j in range(n):
            p0, p1 = lerp(a, b, j / n), lerp(a, b, (j + 1) / n)
            dist = math.hypot((p0[0] + p1[0]) / 2, (p0[2] + p1[2]) / 2)
            acesa = estado == "depois" or (estado == "lendo" and dist < 9.0)
            f = faixa(p0, p1, 0.9 if dist > 3 else 1.4, L["lido"] if acesa else L["veio"], vies=-9000.0, y=0.03)
            f.emite = acesa
            out.append(f)
        d = (b[0] - a[0], b[2] - a[2])
        k = math.hypot(*d)
        nx, nz = -d[1] / k, d[0] / k
        yaw = math.degrees(math.atan2(d[0], d[1]))
        for j in range(n):
            if j % 2:
                continue
            p = lerp(a, b, (j + 0.5) / n)
            if math.hypot(p[0], p[2]) < 4.5:
                continue
            out += lajes(p, nx, nz, yaw, rng, 1.0 - 0.3 * math.hypot(p[0], p[2]) / 20.0)
            if rng.random() < 0.7:
                h = rng.uniform(0.8, 2.4)
                q = (p[0] + rng.uniform(-0.4, 0.4), 0, p[2] + rng.uniform(-0.4, 0.4))
                out += cristal(q, (q[0] + rng.uniform(-0.5, 0.5), h, q[2] + rng.uniform(-0.5, 0.5)), 0.22 + h * 0.08,
                               L["roxo2"])
    # o núcleo: o pé de rocha e os prismas
    out.append(rocha((0, 0, 0), 3.6, 1.6, sem=4, cor=L["rocha2"]))
    for k, (dx, dz, h, rr, tx, tz) in enumerate(((0.0, 0.0, 7.6, 0.95, 0.4, -0.2), (1.6, 0.8, 5.2, 0.7, 1.6, 0.6),
                                                 (-1.4, 1.0, 4.4, 0.62, -1.8, 1.0), (0.6, -1.5, 5.8, 0.7, 0.8, -1.8),
                                                 (-1.2, -1.0, 3.4, 0.5, -2.2, -1.4), (2.4, -0.6, 2.8, 0.45, 3.6, -1.0),
                                                 (-2.5, 0.0, 2.2, 0.4, -3.6, 0.2), (0.3, 2.1, 2.6, 0.45, 0.5, 3.4))):
        b = (dx, 0.6, dz)
        out += cristal(b, (dx + tx, h, dz + tz), rr, L["roxo"] if k % 3 else L["roxo2"])
    # a poeira lilás e as lascas soltas pela área
    for k in range(7):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(7, 16)
        c = (math.cos(a) * d, 0, math.sin(a) * d)
        out.append(mancha(c, rng.uniform(1.2, 2.6), L["lilas"], sem=200 + k, vies=-9650.0, y=0.015))
        for j in range(rng.randint(1, 3)):
            q = (c[0] + rng.uniform(-1, 1), 0, c[2] + rng.uniform(-1, 1))
            h = rng.uniform(0.4, 1.0)
            out += cristal(q, (q[0] + rng.uniform(-0.3, 0.3), h, q[2] + rng.uniform(-0.3, 0.3)), 0.15 + h * 0.08,
                           L["roxo2"])
    return out, {"rn": 4.5, "ra": 20.0, "c": (0.0, 0.0, 0.0), "alto": 7.6}


def a_ninho(estado):
    out = [mancha((0, 0, 0), 14.0, L["revirado"], sem=11, vies=-9700.0)]
    rng = random.Random(6)
    an = []
    for y, rr in ((0.0, 4.4), (1.2, 4.0), (2.6, 3.3), (3.8, 2.5), (4.8, 1.8)):
        an.append([(math.cos(k * math.tau / 11) * rr * (0.9 + 0.2 * rng.random()), y,
                    math.sin(k * math.tau / 11) * rr * (0.9 + 0.2 * rng.random())) for k in range(11)])
    out.append(P(loft(an), L["barro"]))
    out.append(disco((0, 0, 0), 1.45, L["toca"], y=4.8, alto=0.04, n=10, vies=0.0))
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        b = (math.cos(a) * 1.6, 4.6, math.sin(a) * 1.6)
        out.append(cilindro(b, (math.cos(a) * 2.2, 5.6 + rng.random() * 0.6, math.sin(a) * 2.2), 0.35, 0.05, n=5,
                            cor=L["barro2"]))
    # as bocas na encosta e as camadas lidas
    for k, (a, y) in enumerate(((0.3, 1.2), (1.4, 2.4), (2.4, 1.0), (3.6, 2.0), (4.7, 1.4), (5.6, 2.8))):
        rr = 4.4 - 0.55 * y
        out += mover([caixa((0, y, rr - 0.05), (0.9, 0.7, 0.25), cor=L["toca"])], (0, 0, 0), math.degrees(a))
    for j, y in enumerate((0.8, 2.0, 3.2)):
        acesa = lido_ate(estado, j / 3)
        if acesa:
            rr = 4.4 - 0.55 * y + 0.08
            for k in range(16):
                a0, a1 = k * math.tau / 16, (k + 1) * math.tau / 16
                out.append(linha((math.cos(a0) * rr, y, math.sin(a0) * rr), (math.cos(a1) * rr, y, math.sin(a1) * rr),
                                 0.06))
    # as cascas dos ovos
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(4.8, 6.0)
        out.append(esfera((math.cos(a) * d, 0.35, math.sin(a) * d), 0.45, -90.0, 10.0, n=10, m=3, cor=L["ovo"]))
    # a área: montes menores, bocas de túnel e o chão revirado
    for k, (x, z, rr, h) in enumerate(((-9.0, -6.0, 1.8, 2.6), (8.0, -8.0, 1.5, 2.0), (-7.0, 8.0, 1.3, 1.6),
                                       (11.0, 4.0, 1.1, 1.3), (2.0, -12.0, 1.4, 1.8))):
        out.append(rocha((x, 0, z), rr, h, sem=30 + k, cor=L["barro"], n=8))
        out += mover([caixa((0, h * 0.35, rr * 0.75), (0.6, 0.5, 0.2), cor=L["toca"])], (x, 0, z), 30.0 * k)
    for k, (x, z) in enumerate(((-12.0, 1.0), (6.0, 10.0), (12.0, -3.0), (-4.0, -11.0), (-11.0, 10.0))):
        out += ps.anel_deitado((x, 0, z), 0.8, 1.3, 0.0, 0.35, gomos=10, cor=L["terra"])
        out.append(disco((x, 0, z), 0.82, L["toca"], y=0.05, alto=0.02, n=10, vies=-100.0))
    for k in range(26):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 14)
        out.append(rocha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.3, 0.6), rng.uniform(0.2, 0.45),
                         sem=60 + k, cor=L["terra"], n=5))
    return out, {"rn": 4.5, "ra": 15.0, "c": (0.0, 0.0, 0.0), "alto": 5.6}


def a_pedra(estado):
    out = [mancha((0, 0, 0), 15.0, "#4f4b48", sem=13, vies=-9700.0)]
    out += mover(rot(monolito(2.3, 1.3, 7.8, glifos=7, sem=1), (0, 0, 0), rz=5), (0, 0, 0), 20.0)
    # o círculo de pedras menores, algumas tombadas; os sinais delas acendem com a leitura
    rng = random.Random(8)
    for k in range(9):
        a = k * math.tau / 9 + 0.3
        c = (math.cos(a) * 12.5, 0, math.sin(a) * 12.5)
        acesa = lido_ate(estado, k / 9)
        cg = L["glifo"] if acesa else L["glifo0"]
        pedra = monolito(1.4, 0.8, rng.uniform(2.6, 4.2), glifos=3, cor_g=cg, sem=10 + k)
        yaw = math.degrees(a) + 90 + 90
        if k in (1, 4, 6):
            pedra = rot(pedra, (0, 0, 0), rx=-84)
            pedra = transformar(pedra, lambda q: (q[0], q[1] + 0.4, q[2]))
            yaw = math.degrees(a) + 20
        out += mover(pedra, c, -math.degrees(a) - 90)
    for k in range(18):
        a = k * math.tau / 18
        out.append(prisma_y((math.cos(a) * 8.0, 0, math.sin(a) * 8.0), 0.7, 5, 0.0, 0.18, fase=k, cor=L["monolito"]))
    return out, {"rn": 3.5, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 7.8}


def a_resina(estado):
    out = [mancha((4, 0, 4), 13.0, L["chao_ambar"], sem=17, vies=-9700.0)]
    tr = [(0, 0, 0), (0.3, 2.6, 0.2), (0.1, 5.2, -0.2), (-0.35, 7.4, 0.15), (0.0, 9.0, 0.0)]
    rr = [1.35, 1.05, 0.82, 0.55, 0.3]
    for i in range(4):
        out.append(cilindro(tr[i], tr[i + 1], rr[i], rr[i + 1], n=9, cor=L["tronco"]))
    for k in range(6):
        a = k * math.tau / 6 + 0.4
        out.append(cilindro((0, 0.9, 0), (math.cos(a) * 3.4, -0.1, math.sin(a) * 3.4), 0.55, 0.12, n=7, cor=L["tronco"]))
    for a, y, l in ((0.5, 6.0, 3.6), (2.4, 7.0, 3.0), (4.0, 5.2, 3.2), (5.4, 8.0, 2.4)):
        b = (math.cos(a) * 0.5, y, math.sin(a) * 0.5)
        out.append(cilindro(b, (math.cos(a) * l, y + l * 0.7, math.sin(a) * l), 0.32, 0.05, n=6, cor=L["tronco"]))
    # a resina escorrendo pelo tronco e as rachaduras lidas
    for k, (a, y0, y1) in enumerate(((0.6, 6.4, 1.0), (1.3, 4.6, 0.4), (2.2, 5.6, 1.6), (5.8, 3.8, 0.2), (0.0, 7.2, 4.0))):
        r0 = 1.35 - (1.35 - 0.6) * y0 / 8.0 + 0.05
        r1 = 1.35 - (1.35 - 0.6) * y1 / 8.0 + 0.05
        out.append(cilindro((math.cos(a) * r0, y0, math.sin(a) * r0), (math.cos(a) * r1, y1, math.sin(a) * r1), 0.16,
                            0.24, n=6, cor=L["ambar"]))
    for k, a in enumerate((3.0, 3.7, 4.4, 5.1)):
        acesa = lido_ate(estado, k / 4)
        if acesa:
            out.append(linha((math.cos(a) * 1.4, 0.6, math.sin(a) * 1.4), (math.cos(a) * 0.62, 7.2, math.sin(a) * 0.62),
                             0.06))
    # as poças que descem pela área, com os insetos presos
    pocas = [((0.0, 0, 0.0), 2.6), ((3.2, 0, 2.8), 1.7), ((5.6, 0, 5.6), 1.4), ((8.6, 0, 7.0), 2.0),
             ((11.6, 0, 9.6), 1.3), ((14.0, 0, 11.0), 1.0), ((6.0, 0, 9.5), 1.2)]
    for i, (c, rp) in enumerate(pocas):
        out.append(disco(c, rp, L["ambar2"], y=0.0, alto=0.08, n=14, vies=-8800.0))
        out.append(disco(c, rp * 0.75, L["ambar"], y=0.08, alto=0.02, n=14, vies=-8700.0))
        if i in (1, 3, 4):
            out += inseto((c[0] + 0.2, -0.05, c[2]), 40.0 * i, 0.9)
    out.append(rocha((2.0, 0, 6.5), 1.2, 1.6, sem=41, cor=L["ambar2"], n=8))
    return out, {"rn": 3.5, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 9.0}


# ---------------------------------------------------------------- B. as perguntas da colônia


B_COR = {"agua": "#3dbfcc", "ar": "#d8d873", "solo": "#8fd16a", "energia": "#ff8a3a", "abrigo": "#e3d3ad",
         "perigo": "#ff5a48"}


def b_agua(estado):
    out = [mancha((0, 0, 0), 15.0, L["crosta"], sem=21, vies=-9700.0)]
    for k in range(7):
        rr = 6.2 - k * 0.8
        c = (k * 0.12, 0, -k * 0.1)
        out.append(prisma_y(c, rr, 16, k * 0.42, (k + 1) * 0.42, fase=k * 0.3, cor=L["sinter"] if k % 2 else L["sinter2"]))
        out.append(prisma_y(c, rr - 0.3, 16, (k + 1) * 0.42, (k + 1) * 0.42 + 0.02, fase=k * 0.3, cor=L["agua"],
                            contorno=False))
    topo = 7 * 0.42
    jx, jz = 0.84, -0.7
    # o jato do gêiser: a coluna d'água que se abre em leque no alto, e o vapor que a cobre e sobe
    out.append(cilindro((jx, topo, jz), (jx + 0.1, topo + 6.5, jz), 0.42, 0.55, n=10, cor=L["jato"]))
    out.append(cilindro((jx + 0.1, topo + 6.5, jz), (jx + 0.3, topo + 9.0, jz + 0.1), 0.55, 1.1, n=10, cor=L["jato"]))
    for dx, dy, dz, rr in ((0.3, 9.2, 0.1, 1.5), (-0.9, 8.6, -0.4, 1.1), (1.5, 8.8, 0.5, 1.2), (0.6, 10.4, -0.3, 1.8),
                           (2.2, 11.8, 0.2, 2.3), (3.6, 13.2, 0.4, 2.6), (0.0, 1.2, 0.8, 1.6), (-1.4, 1.6, -0.8, 1.3),
                           (1.2, 4.0, 0.2, 1.4), (0.6, 2.4, 0.0, 1.9)):
        out += nuvem((jx + dx, topo + dy, jz + dz), rr)
    # os regos que escorrem, as poças e os respiros
    rng = random.Random(4)
    for k, a in enumerate((0.4, 1.9, 3.3, 4.6, 5.6)):
        pts = []
        for j in range(6):
            d = 5.6 + j * 2.0
            aa = a + math.sin(j * 1.3 + k) * 0.15
            pts.append((math.cos(aa) * d, 0, math.sin(aa) * d))
        out += rego(pts, 0.7, L["agua"], vies=-9000.0)
        e = pts[-1]
        out.append(disco(e, 1.2 + rng.random() * 0.6, L["agua"], y=0.02, alto=0.03, n=12, vies=-8800.0))
    for k, (x, z) in enumerate(((-10.0, -3.0), (6.0, -11.0), (11.0, 6.0))):
        out.append(prisma_y((x, 0, z), 1.2, 10, 0.0, 0.6, cor=L["sinter2"]))
        out.append(disco((x, 0, z), 0.5, L["agua"], y=0.6, alto=0.02, n=10, vies=0.0))
        out += nuvem((x + 0.2, 1.4, z), 0.7)
        out += nuvem((x + 0.6, 2.4, z + 0.2), 0.95)
    return out, {"rn": 6.0, "ra": 17.0, "c": (0.0, 0.0, 0.0), "alto": 3.0, "cor": B_COR["agua"]}


def b_ar(estado):
    out = [mancha((0, 0, 0), 15.0, L["chao_enxofre"], sem=23, vies=-9700.0)]
    rng = random.Random(12)
    an = []
    for y, rr in ((0.0, 3.4), (1.6, 2.7), (3.6, 2.0), (5.6, 1.6), (7.4, 1.4), (8.4, 1.55)):
        an.append([(math.cos(k * math.tau / 9) * rr * (0.9 + 0.2 * rng.random()), y,
                    math.sin(k * math.tau / 9) * rr * (0.9 + 0.2 * rng.random())) for k in range(9)])
    for j in range(len(an) - 1):  # (em gomos: a chaminé afina e abre de novo na boca)
        out.append(P(loft([an[j], an[j + 1]]), L["chamine"]))
    out.append(prisma_y((0, 0, 0), 1.6, 9, 8.0, 8.55, cor=L["enxofre"]))
    out.append(disco((0, 0, 0), 1.0, L["boca"], y=8.55, alto=0.03, n=9, vies=0.0))
    # a pluma: o gás que sai da boca e se abre com o vento
    for dx, dy, dz, rr in ((0.1, 9.4, 0.0, 1.0), (0.5, 10.6, 0.1, 1.35), (1.1, 11.9, 0.3, 1.7), (1.9, 13.3, 0.5, 2.1),
                           (3.0, 14.8, 0.7, 2.5), (4.4, 16.2, 0.9, 2.9), (6.0, 17.4, 1.1, 3.2)):
        out += nuvem((dx, dy, dz), rr, GAS)
    for k in range(5):
        a = rng.uniform(0, math.tau)
        out.append(rocha((math.cos(a) * 3.6, 0, math.sin(a) * 3.6), 1.0, 1.0, sem=70 + k, cor=L["chamine"]))
    for k, (x, z) in enumerate(((-9.0, 4.0), (7.0, -9.0), (10.0, 6.0))):
        out.append(rocha((x, 0, z), 0.9, 1.4, sem=80 + k, cor=L["chamine"], perfil=((0, 1), (0.6, 0.7), (1, 0.5))))
        out.append(disco((x, 0, z), 0.35, L["boca"], y=1.42, alto=0.02, n=8, vies=0.0))
        out += nuvem((x + 0.2, 2.2, z), 0.6, GAS)
        out += nuvem((x + 0.6, 3.1, z + 0.1), 0.85, GAS)
    for k in range(9):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5, 13)
        out.append(mancha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.8, 1.8), L["enxofre"], sem=90 + k,
                          vies=-9400.0, y=0.02))
    return out, {"rn": 4.0, "ra": 15.0, "c": (0.0, 0.0, 0.0), "alto": 8.6, "cor": B_COR["ar"]}


def b_solo(estado):
    out = [mancha((0, 0, 0), 15.0, L["tapete"], sem=25, vies=-9700.0)]
    rng = random.Random(14)
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(3, 11)
        out.append(mancha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(1.5, 3.0), L["tapete2"], sem=100 + k,
                          vies=-9500.0, y=0.02))
    for c, h, rc, cor, inc in (((0, 0, 0), 6.2, 2.7, L["chapeu"], 0), ((2.6, 0, 1.4), 4.2, 1.8, L["chapeu2"], -10),
                               ((-2.2, 0, 1.8), 3.4, 1.5, L["chapeu"], 12), ((-1.0, 0, -2.6), 4.8, 2.0, L["chapeu2"], 8),
                               ((2.0, 0, -2.2), 2.6, 1.1, L["chapeu"], -14), ((3.8, 0, -0.4), 1.8, 0.8, L["chapeu2"], 0)):
        out += fungo(c, h, rc, cor, inc)
    for k in range(28):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5.5, 14)
        h = rng.uniform(0.5, 1.3)
        out += fungo((math.cos(a) * d, 0, math.sin(a) * d), h, h * 0.45, rng.choice((L["chapeu"], L["chapeu2"])))
    return out, {"rn": 4.5, "ra": 15.0, "c": (0.0, 0.0, 0.0), "alto": 6.2, "cor": B_COR["solo"]}


JOGO_SEM_REGO = [False]  # (tools/lugares_glb.py liga: no jogo a boca de magma não tem mais a faixa do chão)


def b_energia(estado):
    out = [mancha((0, 0, 0), 15.0, L["queimado"], sem=27, vies=-9700.0)]
    fis = [(-17.0, 0, -7.0), (-8.0, 0, -2.6), (0.0, 0, 0.0), (8.0, 0, 3.6), (16.0, 0, 5.2)]
    # (o rego de basalto e a faixa de magma do chão saíram do jogo: a língua de lava do modelo em alta, relatório §323)
    if not JOGO_SEM_REGO[0]:
        out += rego(fis, 2.2, L["basalto"], vies=-9300.0)
        out += rego(fis, 0.6, L["magma"], vies=-9200.0, y=0.05, emite=True)
    rng = random.Random(3)
    for i in range(len(fis) - 1):
        a, b = fis[i], fis[i + 1]
        d = (b[0] - a[0], b[2] - a[2])
        k = math.hypot(*d)
        nx, nz = -d[1] / k, d[0] / k
        yaw = math.degrees(math.atan2(d[0], d[1]))
        for t in (0.12, 0.38, 0.62, 0.88):
            p = lerp(a, b, t)
            dist = math.hypot(p[0], p[2])
            if dist < 3.0:
                continue
            out += lajes(p, nx, nz, yaw, rng, 1.5 if dist < 7 else 1.0, L["basalto"], "#2f2b28")
    out.append(rocha((0, 0, 0), 2.6, 3.4, sem=5, cor=L["basalto"], perfil=((0, 1), (0.5, 0.75), (1, 0.45))))
    out.append(disco((0, 0, 0), 0.9, L["magma"], y=3.42, alto=0.03, n=8, vies=0.0))
    out[-1].emite = True
    for dx, dy, dz, rr in ((0.1, 4.2, 0.1, 0.8), (0.4, 5.2, 0.2, 1.1), (0.9, 6.4, 0.3, 1.4), (1.7, 7.8, 0.4, 1.8)):
        out += nuvem((dx, dy, dz), rr, FUMO)
    for k, (x, z) in enumerate(((-11.0, -4.5), (5.0, 2.0), (12.0, 4.6))):
        out.append(prisma_y((x, 0, z), 0.6, 6, 0.0, 0.5, cor=L["basalto"]))
        d = disco((x, 0, z), 0.32, L["magma"], y=0.5, alto=0.02, n=6, vies=0.0)
        d.emite = True
        out.append(d)
    return out, {"rn": 4.5, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 3.5, "cor": B_COR["energia"]}


def b_abrigo(estado):
    out = [mancha((0, 0, -2), 15.0, L["areia"], sem=29, vies=-9700.0)]
    for s in (-1, 1):
        out.append(rocha((s * 4.2, 0, 0), 2.0, 3.4, sem=40 + s, cor=L["rocha"], perfil=((0, 1), (0.5, 0.85), (1, 0.75))))
        out.append(rocha((s * 4.0, 3.2, 0.1), 1.7, 3.0, sem=43 + s, cor=L["rocha2"], perfil=((0, 1), (0.5, 0.9), (1, 0.8))))
    for k in range(9):
        th = math.pi * (k + 0.5) / 9
        c = (math.cos(th) * 4.1, 6.0 + math.sin(th) * 3.0, 0.0)
        pedra = [caixa((0, 0, 0), (1.7, 1.5, 2.4), cor=L["rocha"] if k % 2 else L["laje"])]
        out += mover(rot(pedra, (0, 0, 0), rz=math.degrees(th) - 90), c, 0.0)
    # a boca da caverna atrás, no morro
    out.append(rocha((0, 0, -8.0), 6.5, 5.0, sem=47, cor=L["rocha2"], n=9, perfil=((0, 1), (0.5, 0.85), (1, 0.45))))
    out.append(caixa((0, 1.5, -2.6), (3.2, 3.0, 0.3), cor=C["furo"]))
    out.append(caixa((0, 3.1, -2.4), (3.8, 0.3, 0.4), cor=L["rocha"]))
    rng = random.Random(15)
    for k in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(6, 14)
        out.append(rocha((math.cos(a) * d, 0, math.sin(a) * d - 2), rng.uniform(0.6, 1.6), rng.uniform(0.6, 1.8),
                         sem=110 + k, cor=L["rocha"]))
    return out, {"rn": 5.0, "ra": 16.0, "c": (0.0, 0.0, 0.0), "alto": 9.0, "cor": B_COR["abrigo"]}


def b_perigo(estado):
    out = [mancha((0, 0, 0), 14.0, L["revirado"], sem=31, vies=-9700.0)]
    rng = random.Random(16)
    an = []
    for y, rr in ((0.0, 4.0), (1.4, 3.5), (2.8, 2.6), (4.0, 1.6), (4.8, 0.6)):
        an.append([(math.cos(k * math.tau / 10) * rr * (0.9 + 0.2 * rng.random()), y,
                    math.sin(k * math.tau / 10) * rr * (0.9 + 0.2 * rng.random())) for k in range(10)])
    out.append(P(loft(an), L["quitina"]))
    for k in range(9):
        a = k * math.tau / 9
        y = 1.0 + (k % 3) * 1.1
        rr = 4.0 - 0.55 * y
        b = (math.cos(a) * rr, y, math.sin(a) * rr)
        out.append(cilindro(b, (math.cos(a) * (rr + 1.6), y + 1.4, math.sin(a) * (rr + 1.6)), 0.28, 0.02, n=5,
                            cor=L["barro2"]))
    for k, a in enumerate((0.4, 1.7, 3.0, 4.4, 5.5)):
        out += mover([caixa((0, 1.0 + (k % 2) * 1.3, 3.5 - (k % 2) * 0.7), (1.0, 0.8, 0.25), cor=L["toca"])], (0, 0, 0),
                     math.degrees(a))
    # os ovos acesos na base e os insetos saindo
    for k in range(5):
        a = k * 1.25 + 0.3
        c = (math.cos(a) * 4.5, 0, math.sin(a) * 4.5)
        for j in range(4):
            out.append(esfera((c[0] + rng.uniform(-0.5, 0.5), 0.35 + j * 0.15, c[2] + rng.uniform(-0.5, 0.5)),
                              0.38, n=10, m=5, cor=L["ovo_vivo"], emite=True))
    for k in range(6):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(5, 10)
        out += inseto((math.cos(a) * d, 0, math.sin(a) * d), math.degrees(a) + 180, 1.3)
    for k in range(9):
        c = (rng.uniform(-13, 13), 0.1, rng.uniform(-13, 13))
        if math.hypot(c[0], c[2]) < 6:
            continue
        a = rng.uniform(0, math.tau)
        out.append(viga(c, (c[0] + math.cos(a) * 1.2, 0.12, c[2] + math.sin(a) * 1.2), 0.1, L["osso"]))
    return out, {"rn": 4.5, "ra": 14.0, "c": (0.0, 0.0, 0.0), "alto": 5.6, "cor": B_COR["perigo"]}


# ---------------------------------------------------------------- C. os marcos


def sonda_morta(em, yaw, incl=8.0):
    ps.NOS.clear()
    ps.MARCAS.clear()
    pecas = r.sonda(r.COMECO, com_drone=False)
    pecas = recolorir(pecas, {C["casco"]: L["velho"], C["laranja"]: L["velho_l"]}, apagar=True)
    pecas = rot(pecas, (0, 0, 0), rz=incl, rx=-4)
    pecas = transformar(pecas, lambda q: (q[0], q[1] - 0.35, q[2]))
    return mover(pecas, em, yaw)


PONTO_C1 = (8.0, 0.0, 9.5)


def faixa_oito(r_, y0, y1, cor, emite=False, so=None):
    """Uma faixa nas faces do casco de oito lados (as chapas finas por fora de cada face, sem tampa)."""
    o = math.pi / 8
    ap = r_ * math.cos(math.pi / 8)
    w = 2 * r_ * math.sin(math.pi / 8)
    out = []
    for k in range(8):
        if so is not None and k not in so:
            continue
        t = o + (k + 0.5) * math.tau / 8
        out += mover([caixa((0, (y0 + y1) / 2, ap + 0.04), (w * (0.98 if so is None else 0.5), y1 - y0, 0.08), cor=cor,
                            emite=emite)], (0, 0, 0), math.degrees(t) + 180.0)
    return out


def c_nave(estado):
    """A nave da sexta sonda, caída: o casco de oito lados meio enterrado, a antena tombada, a sonda dela no pé."""
    out = [mancha((-2, 0, -2), 15.0, L["sulco"], sem=33, vies=-9700.0)]
    out += rego([(-3.0, 0, -3.0), (-10.0, 0, -10.0), (-17.0, 0, -16.0)], 6.0, C["queimado"], vies=-9500.0)
    viva = estado == "depois"
    o = math.pi / 8
    casco = [prisma_y((0, 0, 0), 4.6, 8, 0.0, 11.0, cor=L["velho"], fase=o),
             prisma_y((0, 0, 0), 3.6, 8, 11.0, 11.9, cor=C["grafite"], fase=o),
             prisma_y((0, 0, 0), 4.0, 8, -1.2, 0.0, cor=C["grafite"], fase=o)]
    casco += faixa_oito(4.6, 3.7, 4.2, L["velho_l"])
    casco += faixa_oito(4.6, 6.6, 6.9, C["mente"] if viva else C["grafite"], emite=viva)
    casco += faixa_oito(4.6, 8.4, 9.2, L["janela"], so=(0, 1, 2, 7))
    # as pernas quebradas que sobraram, de pé; a luz de emergência na ponta da mais alta
    ponta = None
    for k, (a, l) in enumerate(((30, 9.0), (150, 6.5), (270, 4.0))):
        f = (math.sin(math.radians(a)), math.cos(math.radians(a)))
        q = (f[0] * 4.3, 5.4, f[1] * 4.3)
        p = (f[0] * (4.3 + l * 0.8), 5.4 + l * 0.6, f[1] * (4.3 + l * 0.8))
        casco.append(viga(q, p, 0.5, C["grafite"]))
        casco.append(cilindro(p, (p[0] + f[0] * 0.3, p[1] + 0.3, p[2] + f[1] * 0.3), 0.62, n=10, cor=C["escuro"]))
        ponta = ponta or (p[0] + f[0] * 0.4, p[1] + 0.7, p[2] + f[1] * 0.4)
    casco.append(luz(ponta, 0.35, L["pisca"]))
    casco.append(viga((0, 11.9, 0), (0.3, 15.5, 0), 0.28, C["grafite"]))
    casco.append(cilindro((0.3, 15.5, 0), (0.5, 16.2, 0), 0.5, n=8, cor=C["laranja"]))
    out += mover(rot(casco, (0, 0, 0), rz=-28, rx=6), (1.0, 2.2, -1.0), 30.0)
    out.append(rocha((1.0, 0, -1.0), 6.4, 2.6, sem=58, cor=L["berma"], n=10,
                     perfil=((0, 1), (0.5, 0.85), (1, 0.6))))
    # a antena tombada: o mastro de treliça no chão, o prato quebrado
    a, b = (-6.0, 0.4, 2.5), (-24.0, 0.4, 9.0)
    for t0 in range(6):
        p0, p1 = lerp(a, b, t0 / 6), lerp(a, b, (t0 + 1) / 6)
        out.append(viga(p0, p1, 0.32, C["grafite"]))
        out.append(viga((p0[0], 0.9, p0[2]), (p1[0], 0.9, p1[2]), 0.12, L["velho_l"] if t0 % 2 else C["grafite"]))
    out.append(cilindro((-24.5, 0.6, 9.2), (-25.4, 2.6, 9.5), 2.2, 0.6, n=14, cor=L["velho"]))
    # as pétalas arrancadas
    out += mover(rot([caixa((0, 0, 0), (8.0, 0.35, 5.0), cor=L["velho"])], (0, 0, 0), rz=14), (9.0, 1.0, -7.0), 60.0)
    out += mover(rot([caixa((0, 0, 0), (7.0, 0.35, 4.6), cor=C["painel"])], (0, 0, 0), rz=-48), (-9.0, 2.4, -3.0), 10.0)
    rng = random.Random(21)
    for k in range(16):
        c = (rng.uniform(-18, 16), 0.15, rng.uniform(-18, 16))
        if math.hypot(c[0], c[2]) < 7:
            continue
        cor = rng.choice((L["velho"], C["grafite"], L["velho_l"], C["painel"]))
        out += mover([caixa((0, 0.2, 0), (rng.uniform(0.6, 1.8), 0.4, rng.uniform(0.5, 1.4)), cor=cor)], c,
                     rng.uniform(0, 180))
    # a sonda dela, morta no pé da nave: o ponto de leitura
    out += sonda_morta(PONTO_C1, -150.0, incl=10.0)
    if viva:
        out.append(luz((PONTO_C1[0], 2.9, PONTO_C1[2]), 0.25, C["mente"]))
    return out, {"rn": 3.0, "ra": 26.0, "c": PONTO_C1, "alto": 3.0, "marco": 15.0}


def c_ossada(estado):
    out = [mancha((0, 0, -4), 20.0, L["mancha"], sem=37, vies=-9700.0)]
    esp = [(0.0, 15.0, 6.0), (-0.6, 15.6, 2.0), (-1.4, 14.6, -2.5), (-2.4, 12.6, -7.0), (-3.6, 9.6, -11.5),
           (-5.0, 6.2, -16.0), (-6.6, 3.0, -20.5), (-8.4, 0.6, -25.0)]
    for i in range(len(esp) - 1):
        a, b = esp[i], esp[i + 1]
        out.append(viga(a, b, 0.8, L["osso2"]))
        out.append(cilindro(a, (a[0], a[1] + 1.8, a[2] - 0.6), 0.4, 0.05, n=6, cor=L["osso"]))
    for i in range(1, 6):
        p = esp[i]
        H = p[1]
        wid = H * 0.55 + 3.0
        for s in (-1, 1):
            q = 1.0 if (i + s) % 3 else 0.62
            pts = []
            for j in range(7):
                th = (j / 6) * math.pi / 2 * q
                pts.append((p[0] + s * wid * math.sin(th), H * math.cos(th), p[2]))
            for j in range(6):
                out.append(viga(pts[j], pts[j + 1], 0.55 - 0.05 * j, L["osso"]))
    # o crânio na frente, caído de lado: o ponto de leitura
    cr = transformar(cranio(estado == "depois"), lambda q: (q[0] * 2.7, q[1] * 2.7, q[2] * 2.7))
    out += mover(rot(cr, (0, 0, 0), rz=24, rx=-6), (2.5, -0.8, 9.0), 25.0)
    for c in ((-0.8, 15.8, 1.0), (-2.6, 12.8, -7.4), (3.6, 9.0, 2.0), (-4.2, 6.6, -16.0), (-8.0, 3.0, -11.5)):
        out.append(esfera(c, 0.5, n=8, m=4, cor=L["chapeu2"]))
    return out, {"rn": 4.5, "ra": 26.0, "c": (4.5, 0.0, 13.5), "alto": 4.0, "marco": 16.0}


def c_cristais(estado):
    out = [mancha((0, 0, 0), 18.0, L["lilas"], sem=39, vies=-9700.0)]
    out.append(rocha((0, 0, 0), 8.0, 2.4, sem=50, cor=L["rocha2"], n=9))
    rng = random.Random(22)
    for k, (dx, dz, h, rr, tx, tz) in enumerate(((0.0, 0.0, 24.0, 2.3, 1.0, -0.6), (4.0, 2.0, 15.0, 1.6, 4.0, 2.0),
                                                 (-3.6, 2.4, 13.0, 1.5, -5.0, 2.6), (1.6, -4.0, 17.0, 1.7, 2.0, -5.0),
                                                 (-3.0, -3.0, 11.0, 1.3, -4.6, -4.0), (6.4, -1.6, 9.0, 1.2, 5.6, -3.0),
                                                 (-6.4, -0.4, 8.0, 1.1, -6.0, 0.6), (2.2, 5.6, 7.0, 1.0, 3.6, 3.4),
                                                 (-1.8, 6.0, 5.0, 0.8, -2.6, 4.0), (8.0, 3.6, 5.5, 0.9, 5.0, 2.0),
                                                 (-8.6, -4.6, 6.0, 0.9, -5.4, -3.0))):
        b = (dx, 1.0, dz)
        out += cristal(b, (dx + tx, h, dz + tz), rr, L["roxo"] if k % 3 else L["roxo2"])
    # a ponta caída no pé: o ponto de leitura
    viva = estado == "depois"
    out += cristal((7.0, 0.8, 12.0), (2.0, 1.6, 15.0), 1.0, L["lido"] if viva else L["roxo2"])
    if viva:
        for pc in out[-2:]:
            pc.emite = True
    for k in range(14):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(11, 20)
        q = (math.cos(a) * d, 0, math.sin(a) * d)
        h = rng.uniform(1.0, 3.2)
        out += cristal(q, (q[0] + rng.uniform(-0.8, 0.8), h, q[2] + rng.uniform(-0.8, 0.8)), 0.3 + h * 0.08, L["roxo2"])
    return out, {"rn": 3.0, "ra": 24.0, "c": (5.0, 0.0, 13.0), "alto": 2.0, "marco": 24.0}


def c_colmeia(estado):
    out = [mancha((0, 0, 0), 18.0, L["revirado"], sem=41, vies=-9700.0)]
    rng = random.Random(23)

    def torre(c, h, r0, sem, cor):
        an = []
        n = 8
        for j in range(n + 1):
            y = h * j / n
            rr = r0 * (1 - 0.85 * (j / n) ** 1.3) * (1.0 + 0.12 * math.sin(j * 2.1 + sem))
            an.append([(c[0] + math.cos(k * math.tau / 11) * rr * (0.92 + 0.16 * rng.random()), y,
                        c[2] + math.sin(k * math.tau / 11) * rr * (0.92 + 0.16 * rng.random())) for k in range(11)])
        pecas = []
        for j in range(n):
            pecas.append(P(loft([an[j], an[j + 1]]), cor))
        return pecas, an
    t, an = torre((0, 0, 0), 26.0, 6.2, 1, L["barro"])
    out += t
    for j in range(1, 8):
        ring = an[j]
        y = ring[0][1]
        cx = sum(q[0] for q in ring) / len(ring)
        cz = sum(q[2] for q in ring) / len(ring)
        rr = sum(math.hypot(q[0] - cx, q[2] - cz) for q in ring) / len(ring)
        a = j * 1.7
        out += mover([caixa((0, y, rr - 0.1), (1.4 - j * 0.1, 1.0 - j * 0.06, 0.3), cor=L["toca"])], (0, 0, 0),
                     math.degrees(a))
    for k, (x, z, h, r0) in enumerate(((-9.0, -4.0, 12.0, 3.0), (7.0, -8.0, 9.0, 2.4), (-6.0, 8.0, 7.0, 2.0))):
        tt, _ = torre((x, 0, z), h, r0, k + 5, L["barro2"])
        out += tt
    # a boca no pé: o ponto de leitura
    viva = estado == "depois"
    out.append(rocha((7.0, 0, 11.0), 3.0, 2.8, sem=52, cor=L["barro2"], n=9))
    out += mover([caixa((0, 1.0, 2.5), (1.8, 1.4, 0.3), cor=C["mente"] if viva else L["toca"], emite=viva)],
                 (7.0, 0, 11.0), 40.0)
    for k in range(18):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(9, 19)
        out.append(rocha((math.cos(a) * d, 0, math.sin(a) * d), rng.uniform(0.4, 0.9), rng.uniform(0.3, 0.8),
                         sem=120 + k, cor=L["terra"], n=5))
    return out, {"rn": 3.5, "ra": 22.0, "c": (7.0, 0.0, 11.0), "alto": 2.8, "marco": 26.0}


def c_monolitos(estado):
    out = [mancha((0, 0, 0), 19.0, "#4c4846", sem=43, vies=-9700.0)]
    rng = random.Random(24)
    viva = estado == "depois"
    for k in range(9):
        a = k * math.tau / 9 + 0.2
        c = (math.cos(a) * 14.0, 0, math.sin(a) * 14.0)
        h = rng.uniform(10.0, 17.0)
        m = monolito(2.6, 1.1, h, glifos=5, cor_g=L["glifo"] if viva else L["glifo0"], sem=60 + k)
        m = rot(m, (0, 0, 0), rx=rng.uniform(-9, 6), rz=rng.uniform(-5, 5))
        out += mover(m, c, -math.degrees(a) - 90)
    for k in range(28):
        a = k * math.tau / 28
        out.append(prisma_y((math.cos(a) * 9.0, 0, math.sin(a) * 9.0), 0.9, 5, 0.0, 0.22, fase=k, cor=L["monolito"]))
    # a pedra do meio: o ponto de leitura
    out += monolito(3.6, 2.2, 1.3, glifos=2, cor_g=L["glifo"] if viva else L["glifo0"], sem=99)
    return out, {"rn": 3.0, "ra": 20.0, "c": (0.0, 0.0, 0.0), "alto": 1.3, "marco": 17.0, "sonda_dist": 18.0}


def c_ambar(estado):
    out = [mancha((0, 0, 0), 20.0, L["chao_ambar"], sem=45, vies=-9700.0)]
    out.append(disco((0, 0, 0), 14.0, L["ambar2"], y=0.0, alto=0.1, n=24, vies=-8900.0))
    out.append(disco((0, 0, 0), 12.5, L["ambar"], y=0.1, alto=0.02, n=24, vies=-8800.0))
    rng = random.Random(25)
    for k in range(16):
        a = k * math.tau / 16 + rng.uniform(-0.1, 0.1)
        out.append(rocha((math.cos(a) * 14.2, 0, math.sin(a) * 14.2), rng.uniform(1.0, 1.8), rng.uniform(0.6, 1.4),
                         sem=130 + k, cor=L["ambar2"], n=6))
    # o bicho gigante preso no âmbar
    b = L["inseto"]
    out += achatar([esfera((-5.0, 0.0, -5.0), 5.0, 0.0, 90.0, n=16, m=6, cor=b)], 0.5)
    out.append(esfera((0.0, 1.0, 0.0), 3.0, 0.0, 90.0, n=14, m=6, cor=b))
    out.append(esfera((3.0, 2.6, 3.0), 2.0, n=14, m=7, cor=b))
    for s in (-1, 1):
        out.append(cilindro((3.6 + s * 0.8, 1.8, 4.4), (4.4 + s * 1.8, 0.2, 6.6), 0.45, 0.06, n=6, cor=b))
    for k, (x, z, a) in enumerate(((1.4, 1.6, 0.6), (-1.0, 2.4, 1.6), (-3.0, 1.0, 2.2), (1.8, -1.4, -0.4),
                                   (-0.6, -2.6, -1.2), (-3.2, -1.6, -1.9))):
        joelho = (x + math.cos(a) * 4.0, 9.0 + (k % 3) * 1.6, z + math.sin(a) * 4.0)
        pe = (x + math.cos(a) * 8.0, 0.0, z + math.sin(a) * 8.0)
        out.append(viga((x, 1.0, z), joelho, 0.45, b))
        out.append(viga(joelho, pe, 0.32, b))
    out.append(cilindro((3.8, 4.0, 3.2), (6.0, 9.0, 4.6), 0.12, 0.03, n=5, cor=b))
    out.append(cilindro((2.6, 4.0, 3.8), (3.2, 9.6, 6.6), 0.12, 0.03, n=5, cor=b))
    # a margem: o ponto de leitura, com um bicho pequeno preso
    viva = estado == "depois"
    out.append(disco((9.5, 0, 12.0), 2.4, L["ambar2"], y=0.0, alto=0.5, n=12, vies=-200.0))
    out += inseto((9.5, 0.2, 12.0), 30.0, 1.4, C["mente"] if viva else None)
    return out, {"rn": 3.0, "ra": 22.0, "c": (9.5, 0.0, 12.0), "alto": 1.0, "marco": 12.0}


# ---------------------------------------------------------------- a cena e o desenho


def sonda_rc(em, yaw):
    ps.NOS.clear()
    ps.MARCAS.clear()
    return mover(r.sonda(r.COMECO, com_drone=False), em, yaw)


def mente(em, yaw):
    ps.NOS.clear()
    return mover(r.drone((0.0, 0.0, 0.0)), em, yaw)


def escaner(pos, alvo, larg, alto):
    """O drone lendo: os dois leques de laser da lente até o lugar e as linhas que eles riscam nele."""
    dx, dz = alvo[0] - pos[0], alvo[2] - pos[2]
    k = math.hypot(dx, dz) or 1.0
    d = (dx / k, 0.0, dz / k)
    lado = (-d[2], 0.0, d[0])
    lente = (pos[0] + d[0] * 0.3, pos[1], pos[2] + d[2] * 0.3)
    yh = alvo[1] + alto * 0.15
    h1 = (alvo[0] + lado[0] * larg, yh, alvo[2] + lado[2] * larg)
    h2 = (alvo[0] - lado[0] * larg, yh, alvo[2] - lado[2] * larg)
    off = larg * 0.3
    v1 = (alvo[0] + lado[0] * off, alvo[1] + alto * 0.6, alvo[2] + lado[2] * off)
    v2 = (alvo[0] + lado[0] * off, max(0.15, alvo[1] - alto * 0.5), alvo[2] + lado[2] * off)
    return [lamina(lente, h1, h2), lamina(lente, v1, v2), linha(h1, h2, 0.07), linha(v1, v2, 0.07),
            luz(lente, 0.12, C["mente"])]


def ao_redor(c, ang, dist):
    a = math.radians(ang)
    return (c[0] + math.sin(a) * dist, 0.0, c[2] + math.cos(a) * dist)


def cena(fn, estado, caminho, sonda_ang=-12.0, sonda_dist=None, recorte=None, sonda=True, ponto=False):
    pecas, m = fn(estado)
    c, rn, ra = m["c"], m["rn"], m["ra"]
    if sonda_dist is None:
        sonda_dist = m.get("sonda_dist")
    out = []
    if ponto:
        # o anel ciano no chão: onde o drone lê (o ponto de leitura dos marcos)
        for f in anel_tracejado(c, rn + 2.5, C["mente"], 0.45):
            f.grupo = None
            f.faces = [[(q[0], 0.08, q[2]) for q in face] for face in f.faces]
            out.append(Peca(f.faces, f.cor, emite=True, vies=-8000.0, contorno=False))
    if recorte:
        def dentro(p):
            return all(math.hypot(q[0] - c[0], q[2] - c[2]) <= recorte * 1.15 for q in p.pts)
        pecas = [p for p in pecas if dentro(p)]
        out.append(disco(c, recorte, L["chao"], vies=-10000.0, n=40))
    else:
        out.append(disco((0, 0, 0), ra + 3.0, L["chao"], vies=-10000.0, n=56))
    out += pecas
    alto = m["alto"]
    if estado == "antes":
        out += feixe(c, m.get("marco", alto))
    if estado == "depois" and caminho in "bc":
        out += baliza(ao_redor(c, 40.0, rn + 0.8), m.get("cor", C["laranja"]))
    if sonda:
        dist = sonda_dist if sonda_dist is not None else rn + 6.5
        sp = ao_redor(c, sonda_ang, dist)
        if estado == "lendo":
            out += sonda_rc(sp, sonda_ang)  # de costas para o lugar, de guarda
        else:
            out += sonda_rc(sp, angulo_para(sp, c))
    if estado == "lendo":
        dp = ao_redor(c, 62.0, rn + 2.5)
        dp = (dp[0], min(3.0, max(1.6, alto * 0.45)), dp[2])
        alvo = (c[0], min(alto * 0.45, 2.6), c[2])
        out += mente(dp, angulo_para(dp, c))
        out += escaner(dp, alvo, min(3.0, rn * 0.6), min(alto, 4.0))
    out.append(poca(c, rn + 1.0, "#2a3440"))
    return out, m


def planta(fn, caminho):
    pecas, m = cena(fn, "depois", caminho, sonda_ang=-12.0)
    pecas += anel_tracejado(m["c"], m["rn"] + 2.5, C["mente"], 0.45)
    pecas += anel_tracejado((0, 0, 0), m["ra"], L["planta_area"], 0.5, 2.2)
    return pecas, m


def de_noite(pecas):
    def escuro(h):
        a, b = ps.rgb(h), ps.rgb(rb.NOITE)
        return "#%02x%02x%02x" % tuple(int(b[i] + (a[i] - b[i]) * 0.2) for i in range(3))
    out = []
    for p in pecas:
        if p.cor in NOITE_TRANSP:
            cor, em = NOITE_TRANSP[p.cor], True
        elif p.emite:
            cor, em = p.cor, True
        elif p.cor in NOITE_COR:
            cor, em = NOITE_COR[p.cor], True
        else:
            cor, em = escuro(p.cor), False
        n = Peca(p.faces, cor, emite=em, grupo=p.grupo, vies=p.vies, contorno=p.contorno)
        if hasattr(p, "liso"):
            n.liso = p.liso
        out.append(n)
    return out


def escala_para(pecas, vista, largura, sem):
    pj = ps.VISTAS[vista]
    us = [pj(q)[0] for p in pecas if p.grupo not in sem for q in p.pts]
    return largura / (max(us) - min(us) + 0.8)


def transparente(svg):
    """As peças que se veem através: os polígonos seguidos de uma mesma cor transparente vão num grupo só com a
    opacidade, pintados cheios por dentro (assim as faces não deixam a malha à mostra)."""
    out, aberto = [], None
    for l in svg.split("\n"):
        cor = None
        if l.startswith("<polygon") and 'fill="#' in l:
            c = l.split('fill="', 1)[1][:7]
            if c in TRANSP:
                cor = c
        if cor != aberto:
            if aberto is not None:
                out.append("</g>")
            if cor is not None:
                out.append('<g opacity="%.2f">' % TRANSP[cor])
            aberto = cor
        out.append(l)
    return "\n".join(out)


def desenha(pecas, vista, largura, nome, noite=False, sem=("noite", "planta")):
    esc = escala_para(pecas, vista, largura, sem)
    svg, (larg, alt) = ps.desenhar(pecas, vista, esc, margem=0.4, chao=False, tags=False, sem=sem,
                                   ordem="max" if vista == "topo" else "centro")
    if noite:
        svg = rb.brilho(svg)
    svg = transparente(svg)
    with open(os.path.join(SAIDA, nome), "w") as f:
        f.write(svg)
    return nome, larg, alt, esc


# ---------------------------------------------------------------- a folha


CAMINHOS = [
    ("a", "A. Os seis, crescidos", a_cristal, "do cristal", [
        (a_sonda, "A sonda antiga", "o sulco da queda, os pedaços pelo caminho, o paraquedas preso nas pedras; lida, "
                                    "a antena volta a transmitir"),
        (a_ossada, "A ossada", "o crânio e o peito no núcleo; a coluna some no chão pela área, sobre a mancha escura; "
                               "lida, as vértebras acendem"),
        (a_cristal, "O cristal", "o veio racha o chão por 40 m, com pontas e lajes levantadas pelo caminho; lido, a "
                                 "rachadura acende do meio para fora"),
        (a_ninho, "O ninho", "montes menores e bocas de túnel em volta, o chão revirado, as cascas; de noite, as bocas "
                             "brilham"),
        (a_pedra, "A pedra marcada", "o monólito no meio de um círculo de pedras, três tombadas; lida, os sinais de "
                                     "todas acendem"),
        (a_resina, "A resina", "a árvore seca que sangra a resina, escorrendo em poças com insetos presos"),
    ],
     "Os mesmos seis tipos e as mesmas regras. O núcleo (o que o drone circula) fica do tamanho de hoje; em volta, "
     "uma área de 15 a 25 m conta a história. Cada um tem a sua luz de noite, e o que o drone lê acende em ciano e "
     "fica aceso: no mapa e de noite se vê o que já foi lido.",
     "Nível e planeta: no nível alto, a área cresce (o veio mais longo, mais pedras no círculo); no gelo, a mesma "
     "forma com outra pele.",
     "Dá: o mais curto; os projetos e o arquivo da Terra não mudam.",
     "Custa: os lugares seguem sem dizer por que a colônia precisa deles."),
    ("b", "B. As perguntas da colônia", b_agua, "da água", [
        (b_agua, "Água", "a fonte quente em terraços, o gêiser, os regos que escorrem e as poças"),
        (b_ar, "Ar", "a chaminé de pedra que sopra gás, o chão amarelo de enxofre e os respiros menores"),
        (b_solo, "Solo", "o campo de fungos num tapete vivo; de noite, os chapéus acendem"),
        (b_energia, "Energia", "a fissura quente que corta o chão, as lajes levantadas e o respiro no meio"),
        (b_abrigo, "Abrigo", "o arco de rocha e a boca da caverna no morro atrás"),
        (b_perigo, "Perigo", "o ninho ativo: os ovos acesos, os insetos saindo, os ossos das presas"),
    ],
     "Os tipos viram o que uma colônia precisa saber. Cada lugar tem a cara da pergunta e uma cor; lido, o drone "
     "crava a baliza da sonda com a bandeira dessa cor, e a ficha da colônia se preenche.",
     "Nível e planeta: no nível alto, a mesma pergunta com uma resposta mais rica e mais perigosa (o gêiser maior); "
     "no gelo, a água vira gêiser de gelo.",
     "Dá: a história do jogo em todo lugar e um motivo para explorar (\"ainda falta achar água\").",
     "Custa: os tipos mudam, e com eles os projetos da Terra e os textos; o caminho com mais trabalho fora do 3D."),
    ("c", "C. Os marcos", c_nave, "da nave da sexta sonda", [
        (c_nave, "A nave da sexta sonda", "o casco caído e meio enterrado, a antena tombada; a sonda dela, morta no "
                                          "pé, é o ponto de leitura"),
        (c_ossada, "A ossada colossal", "costelas de 16 m; o ponto de leitura é o crânio"),
        (c_cristais, "A floresta de cristais", "prismas de até 24 m; o ponto de leitura é a ponta caída"),
        (c_colmeia, "A colmeia em torre", "a torre de barro de 26 m e as menores; o ponto é a boca no pé"),
        (c_monolitos, "O círculo de monólitos", "lâminas de até 17 m em roda; o ponto é a pedra do meio"),
        (c_ambar, "O lago de âmbar", "o bicho gigante preso no âmbar; o ponto é a margem, com um bicho pequeno"),
    ],
     "Menos lugares e maiores: cada um é um marco de 12 a 26 m que se vê do mapa inteiro. O drone não circula o "
     "marco: lê o ponto de leitura no pé dele, do tamanho de hoje (nos seis embaixo, o anel ciano no chão). Lido, a "
     "baliza fica no ponto e o marco acende.",
     "Nível e planeta: uns 8 por planeta no lugar de 15; os de nível alto, mais longe, são os maiores.",
     "Dá: o mapa ganha geografia, e o jogador se guia pelos marcos e não pela bússola; os prints mais bonitos.",
     "Custa: modelos grandes e caros, e o caminho mais arriscado para os 60 fps."),
]

FICHA = [("agua", "água", True), ("ar", "ar", True), ("solo", "solo", False), ("energia", "energia", True),
         ("abrigo", "abrigo", False), ("perigo", "perigo", True)]


def bloco(chave, titulo, destaque, nome_dest, seis, texto, nivel, da, custa):
    rec = None if chave == "c" else 13.0
    # o destaque: lendo; a planta; de noite de longe; antes e depois
    lendo, m = cena(destaque, "lendo", chave)
    big = desenha(lendo, "base_l34", 1040, "lug_%s_lendo.svg" % chave)
    pl, _ = planta(destaque, chave)
    pla = desenha(pl, "topo", 400, "lug_%s_planta.svg" % chave, sem=("noite",))
    noite, _ = cena(destaque, "antes", chave, sonda_ang=20.0, sonda_dist=m["ra"] + 6.0)
    nt = desenha(de_noite(noite), "base_l34_longe", 400, "lug_%s_noite.svg" % chave, noite=True, sem=("planta",))
    antes, _ = cena(destaque, "antes", chave, recorte=rec)
    depois, _ = cena(destaque, "depois", chave, recorte=rec)
    an = desenha(antes, "base_l34", 400, "lug_%s_antes.svg" % chave)
    de = desenha(depois, "base_l34", 400, "lug_%s_depois.svg" % chave)
    tipos = []
    for k, (fn, nome, rot_) in enumerate(seis):
        p, _ = cena(fn, "antes", chave, sonda_ang=-12.0, ponto=chave == "c")
        p = [q for q in p if not (q.cor in (L["feixe"], L["marca"]))]
        tipos.append(desenha(p, "base_l34", 740, "lug_%s_tipo%d.svg" % (chave, k)) + (nome, rot_))
    print("CAMINHO", chave, len(lendo), "peças no destaque")
    h = []
    h.append('<div class="bloco"><div class="linha"><div class="txt"><h2>%s</h2><p>%s</p><p class="n">%s</p>'
             '<p class="c">%s</p><p>%s</p>' % (titulo, texto, nivel, da, custa))
    if chave == "b":
        h.append('<div class="ficha"><b>A ficha da colônia</b>')
        for k, nome, ok in FICHA:
            h.append('<div class="item%s"><i style="background:%s"></i>%s<span>%s</span></div>' % (
                "" if ok else " falta", B_COR[k], nome, "lida" if ok else "falta achar"))
        h.append("</div>")
    h.append("</div>")
    nome, Lp, Ap, _ = big
    h.append('<div class="q"><img src="%s" width="%d" height="%d"><span>O estudo %s: o drone circula o núcleo e risca '
             'as linhas do escâner; a sonda de guarda</span></div>' % (nome, Lp, Ap, nome_dest))
    nome, Lp, Ap, esc = pla
    h.append('<div class="col"><div class="q"><img src="%s" width="%d" height="%d"><div class="regua" '
             'style="width:%dpx"></div><span>a planta: a volta do drone (ciano) e a área (tracejado claro); a régua '
             'tem 10 m</span></div>' % (nome, Lp, Ap, int(esc * 10)))
    nome, Lp, Ap, _ = nt
    h.append('<div class="q"><img class="noite" src="%s" width="%d" height="%d"><span>de noite, chegando de longe'
             '</span></div></div>' % (nome, Lp, Ap))
    h.append('<div class="col">')
    for (nome, Lp, Ap, _), rot_ in ((an, "antes do estudo: o farol azul de hoje"),
                                    (de, "depois: %s" % {"a": "o veio lido fica aceso",
                                                         "b": "a baliza com a bandeira da água",
                                                         "c": "a baliza no ponto e a nave acesa"}[chave])):
        h.append('<div class="q"><img src="%s" width="%d" height="%d"><span>%s</span></div>' % (nome, Lp, Ap, rot_))
    h.append("</div></div><div class=\"seis\">")
    for nome, Lp, Ap, _, t, rot_ in tipos:
        h.append('<div class="t"><img src="%s" width="%d" height="%d"><b>%s</b><span>%s</span></div>' % (
            nome, Lp, Ap, t, rot_))
    h.append("</div></div>")
    alt_linha = max(big[2] + 40, pla[2] + nt[2] + 110, an[2] + de[2] + 90, 700 if chave == "b" else 560)
    alt_seis = sum(max(t[2] for t in tipos[i:i + 3]) + 72 for i in (0, 3))
    return "".join(h), alt_linha + alt_seis + 40


CSS = ('body{margin:0;background:#1b1e23;color:#e8e4da;font-family:-apple-system,Helvetica,Arial,sans-serif;'
       'width:2400px}h1{font-size:34px;margin:28px 32px 4px}.sub{color:#a8acb3;font-size:17px;margin:0 32px 18px;'
       'max-width:2250px;line-height:1.45}.bloco{margin:10px 32px 30px;padding:18px;background:#22262d;'
       'border-radius:10px}.linha{display:flex;align-items:flex-start;gap:18px}.txt{width:330px;flex:none}'
       '.txt h2{font-size:26px;margin:2px 0 12px;color:#f0a060}.txt p{font-size:16px;line-height:1.45;color:#c9ccd2;'
       'margin:0 0 12px}.txt .c{color:#9ad8ea}.txt .n{color:#b9b3a3}.q{display:flex;flex-direction:column;'
       'align-items:center}.q span{font-size:13px;color:#8f949c;margin-top:4px;max-width:400px;text-align:center}'
       '.col{display:flex;flex-direction:column;gap:14px}.noite{background:#0c1018;border-radius:6px}'
       '.regua{height:4px;background:#e8e4da;margin-top:4px}.seis{display:flex;flex-wrap:wrap;gap:16px 18px;'
       'margin-top:18px;border-top:1px solid #333840;padding-top:14px}.t{width:740px;display:flex;'
       'flex-direction:column;align-items:center;justify-content:flex-end}.t b{font-size:19px;color:#f0a060;'
       'margin-top:4px}.t span{font-size:14px;color:#c9ccd2;text-align:center;max-width:640px;line-height:1.35}'
       '.ficha{background:#1b1e23;border-radius:8px;padding:12px 14px;margin-top:6px}.ficha b{display:block;'
       'font-size:15px;margin-bottom:8px;color:#e8e4da}.item{display:flex;align-items:center;gap:8px;font-size:15px;'
       'color:#e8e4da;margin:5px 0}.item i{width:14px;height:14px;border-radius:3px;display:inline-block}'
       '.item span{margin-left:auto;color:#9ad8ea;font-size:13px}.item.falta{color:#7d828a}.item.falta i'
       '{opacity:0.35}.item.falta span{color:#7d828a}')

SUB = ('Pedido dele: os lugares de estudo (os itens de pesquisa). O que todo caminho segue: o núcleo, o que o drone '
       'circula, fica do tamanho de hoje (até uns 6 m de raio) para a volta do drone e a defesa não mudarem; o lugar '
       'se lê de longe, de dia e de noite; o estudo aparece no próprio lugar e o lido fica marcado; até uns 15 mil '
       'triângulos por lugar. A sonda RECON-02 do jogo está em cada desenho para a escala (4,5 m de largura). Em '
       'cada caminho: um lugar em destaque e, embaixo, os seis tipos.')


def html(blocos, titulo, sub):
    return ('<html><head><meta charset="utf-8"><style>%s</style></head><body><h1>%s</h1><div class="sub">%s</div>%s'
            '</body></html>' % (CSS, titulo, sub, "".join(blocos)))


def foto(conteudo, nome, altura):
    caminho = os.path.join(SAIDA, nome + ".html")
    with open(caminho, "w") as f:
        f.write(conteudo)
    png = os.path.join(SAIDA, nome + ".png")
    subprocess.run([ps.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", "--screenshot=" + png, "--window-size=2400,%d" % int(altura),
                    "file://" + caminho], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png, altura)


def main():
    ps.VISTAS["base_l34"] = lambda p: rb._tres_quartos(p, 34.0, 28.0)
    ps.VISTAS["base_l34_longe"] = lambda p: rb._tres_quartos(p, 34.0, 4.0)
    os.makedirs(SAIDA, exist_ok=True)
    feitos = []
    for chave, titulo, destaque, nome_dest, seis, texto, nivel, da, custa in CAMINHOS:
        feitos.append((chave, titulo) + bloco(chave, titulo, destaque, nome_dest, seis, texto, nivel, da, custa))
    foto(html([b for _, _, b, _ in feitos], "Os lugares de estudo: três caminhos", SUB), "folha_lugares",
         150 + sum(a for _, _, _, a in feitos))
    for chave, titulo, b, a in feitos:
        foto(html([b], "Os lugares de estudo: " + titulo, SUB), "folha_lugares_" + chave, 150 + a)


if __name__ == "__main__":
    main()
