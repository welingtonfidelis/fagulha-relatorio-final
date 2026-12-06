#!/usr/bin/env python3
"""Os sons do bloco I do plano (o som), sintetizados como os da `sons_etapa4.py` (que dá as ferramentas):

- I1, o som de cada planeta (doc §115): um laço contínuo por bioma (`amb_deserto_loop`, `amb_alagado_loop`,
  `amb_gelo_loop`, `amb_floresta_loop`, 10 s cada) e dois sons soltos por bioma, que tocam de lugares ao acaso
  (`amb_deserto_pedras`, `amb_deserto_uivo`, `amb_alagado_bolhas`, `amb_alagado_gota`, `amb_gelo_estalo`,
  `amb_gelo_rangido`, `amb_floresta_canto`, `amb_floresta_galho`).
- I2, um som de aviso por espécie perigosa (doc §116): o gorgolejo do cuspidor antes do cuspe
  (`cuspidor_gorgolejo`), o assobio descendo da vespa no mergulho (`vespa_mergulho_1` e `_2`), o ronco grave do
  escavador cavando (`escavador_ronco_loop`, 2 s, um laço) e o passo pesado da matriz (`matriz_passo_1` a `_3`).

Grava em assets/sons/ (WAV mono, 16 bits). Os laços fecham sem emenda.

    python3 tools/sons_bloco_i.py              # todos
    python3 tools/sons_bloco_i.py gelo         # só os que têm "gelo" no nome
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, emendar, gravar, passa_alta, passa_baixa, ping, ressoa, ruido, saturar, somar, vazio

LACO = 10.0  # segundos de cada laço de bioma
SOBRA = 0.5  # o que passa do laço, para a emenda


def _rajadas(n, rnd, lentas=3, rapidas=11, fundo=0.35):
    """Um envelope de vento: ondas lentas e mais rápidas que fecham no laço (múltiplos inteiros do laço)."""
    laco = int(LACO * TAXA)
    fases = [rnd.uniform(0, TAU) for _ in range(4)]
    out = []
    for i in range(n):
        t = (i % laco) / laco
        v = 0.55 * math.sin(TAU * lentas * t + fases[0]) + 0.3 * math.sin(TAU * (lentas + 2) * t + fases[1])
        v += 0.15 * math.sin(TAU * rapidas * t + fases[2]) + 0.1 * math.sin(TAU * (rapidas * 2 + 1) * t + fases[3])
        out.append(fundo + (1.0 - fundo) * (0.5 + 0.5 * v))
    return out


def _banda_movel(s, env, baixo, alto, rnd):
    """O ruído passado por um passa-banda que anda com o vento: mais forte, mais agudo."""
    out = []
    y1 = y2 = 0.0
    for i, x in enumerate(s):
        if i % 64 == 0:
            f = baixo + (alto - baixo) * env[i]
            w0 = TAU * f / TAXA
            alfa = math.sin(w0) / (2.0 * 1.2)
            a0 = 1.0 + alfa
            b0 = alfa / a0
            a1 = -2.0 * math.cos(w0) / a0
            a2 = (1.0 - alfa) / a0
        y = b0 * x - a1 * y1 - a2 * y2
        y2, y1 = y1, y
        out.append(y)
    return out


# ---------------------------------------------------------------- os laços
def amb_deserto_loop():
    """O vento seco: ruído grave que sobe e desce em rajadas, a areia chiando rente ao chão nas rajadas fortes."""
    rnd = random.Random(1501)
    laco = int(LACO * TAXA)
    n = laco + int(SOBRA * TAXA)
    env = _rajadas(n, rnd, 2, 9, 0.3)
    vento = _banda_movel(ruido(n, rnd), env, 180.0, 700.0, rnd)
    areia = passa_alta(ruido(n, rnd), 3500.0)
    s = [v * (0.25 + 0.75 * e) + a * 0.05 * max(0.0, e - 0.55) * 2.2 for v, a, e in zip(vento, areia, env)]
    return emendar(passa_baixa(s, 6000.0), laco)


def amb_alagado_loop():
    """A chuva na água: um chiado denso de gotas, mais grave longe, e a água correndo baixo por baixo."""
    rnd = random.Random(1502)
    laco = int(LACO * TAXA)
    n = laco + int(SOBRA * TAXA)
    s = [0.0] * n
    chuva = passa_baixa(passa_alta(ruido(n, rnd), 1200.0), 7000.0)
    env = _rajadas(n, rnd, 3, 13, 0.6)
    for i in range(n):
        s[i] = chuva[i] * 0.35 * env[i]
    # as gotas perto: estalos curtos com um tom que cai (a gota na poça)
    for _ in range(int(LACO * 28)):
        f = rnd.uniform(900.0, 2600.0)
        dur = rnd.uniform(0.02, 0.05)
        k = int(dur * TAXA)
        gota = [math.sin(TAU * f * (1.0 - 0.5 * i / k) * i / TAXA) * math.exp(-i / (0.25 * k)) for i in range(k)]
        somar(s, gota, int(rnd.uniform(0, LACO) * TAXA), rnd.uniform(0.05, 0.22))
    agua = passa_baixa(ruido(n, rnd), 260.0)
    for i in range(n):
        s[i] += agua[i] * 0.9
    return emendar(s, laco)


def amb_gelo_loop():
    """O vento frio: um sopro fino e alto, com assobios que vêm e vão, e o gelo rangendo baixo de vez em quando."""
    rnd = random.Random(1503)
    laco = int(LACO * TAXA)
    n = laco + int(SOBRA * TAXA)
    env = _rajadas(n, rnd, 2, 7, 0.25)
    sopro = _banda_movel(ruido(n, rnd), env, 500.0, 1500.0, rnd)
    s = [v * (0.3 + 0.7 * e) * 0.8 for v, e in zip(sopro, env)]
    # dois assobios ressonantes, cada um com o seu fôlego
    for freq, q, ganho, lentas in ((1180.0, 30.0, 0.9, 1), (1730.0, 40.0, 0.6, 3)):
        apito = ressoa(ruido(n, rnd), freq, q)
        env2 = _rajadas(n, rnd, lentas, 5, 0.0)
        for i in range(n):
            s[i] += apito[i] * ganho * max(0.0, env2[i] - 0.45) * 1.8
    return emendar(passa_baixa(s, 5000.0), laco)


def amb_floresta_loop():
    """A floresta viva: um coro de insetos em pulsos (dois tons batendo), as folhas mexendo e chamados distantes."""
    rnd = random.Random(1504)
    laco = int(LACO * TAXA)
    n = laco + int(SOBRA * TAXA)
    s = [0.0] * n
    # o coro: duas cigarras longe, pulsando em ritmos que fecham no laço
    for f0, pulsos, ganho in ((4300.0, 140, 0.12), (5100.0, 190, 0.08)):
        fase = rnd.uniform(0, TAU)
        for i in range(n):
            t = (i % laco) / laco
            pulso = max(0.0, math.sin(TAU * pulsos * t)) ** 3
            vai = 0.5 + 0.5 * math.sin(TAU * 2 * t + fase)
            s[i] += math.sin(TAU * f0 * i / TAXA) * pulso * ganho * (0.4 + 0.6 * vai)
    folhas_env = _rajadas(n, rnd, 3, 17, 0.2)
    folhas = passa_baixa(passa_alta(ruido(n, rnd), 1800.0), 6000.0)
    for i in range(n):
        s[i] += folhas[i] * 0.12 * folhas_env[i]
    # chamados distantes: um tom que sobe e cai, com eco
    for _ in range(5):
        f = rnd.uniform(700.0, 1100.0)
        dur = rnd.uniform(0.25, 0.45)
        k = int(dur * TAXA)
        fase = 0.0
        canto = []
        for i in range(k):
            x = i / k
            fase += TAU * f * (1.0 + 0.35 * math.sin(math.pi * x)) / TAXA
            canto.append(math.sin(fase) * math.sin(math.pi * x) ** 2)
        canto = passa_baixa(canto, 1800.0)
        somar(s, canto, int(rnd.uniform(0, LACO) * TAXA), rnd.uniform(0.06, 0.12))
    return emendar(s, laco)


# ---------------------------------------------------------------- os soltos
def amb_deserto_pedras():
    """Pedras rolando numa encosta longe: estalos secos que se espaçam e somem."""
    rnd = random.Random(1511)
    s = vazio(1.6)
    t = 0.0
    passo = 0.05
    while t < 1.3:
        k = int(0.012 * TAXA)
        clique = [a * math.exp(-i / (0.0025 * TAXA)) for i, a in enumerate(passa_baixa(ruido(k, rnd), rnd.uniform(1500, 3000)))]
        somar(s, clique, int(t * TAXA), rnd.uniform(0.4, 1.0) * (1.0 - t / 1.4))
        t += passo * rnd.uniform(0.5, 1.6)
        passo *= 1.12
    return passa_baixa(s, 3200.0)


def amb_deserto_uivo():
    """Um uivo de vento longe, passando por uma fenda: um tom ressonante que sobe e cai em 2,5 s."""
    rnd = random.Random(1512)
    n = int(2.6 * TAXA)
    base = ruido(n, rnd)
    out = []
    y1 = y2 = 0.0
    for i, x in enumerate(base):
        if i % 64 == 0:
            k = i / n
            f = 420.0 + 260.0 * math.sin(math.pi * k)
            w0 = TAU * f / TAXA
            alfa = math.sin(w0) / (2.0 * 18.0)
            a0 = 1.0 + alfa
            b0 = alfa / a0
            a1 = -2.0 * math.cos(w0) / a0
            a2 = (1.0 - alfa) / a0
        y = b0 * x - a1 * y1 - a2 * y2
        y2, y1 = y1, y
        out.append(y * math.sin(math.pi * i / n) ** 1.5)
    return out


def amb_alagado_bolhas():
    """Bolhas subindo do lodo: uns gorgolejos com o tom subindo."""
    rnd = random.Random(1521)
    s = vazio(1.2)
    t = 0.0
    while t < 0.9:
        f = rnd.uniform(220.0, 480.0)
        k = int(rnd.uniform(0.04, 0.08) * TAXA)
        fase = 0.0
        b = []
        for i in range(k):
            fase += TAU * f * (1.0 + 1.2 * i / k) / TAXA
            b.append(math.sin(fase) * math.sin(math.pi * i / k))
        somar(s, b, int(t * TAXA), rnd.uniform(0.5, 1.0))
        t += rnd.uniform(0.05, 0.2)
    return passa_baixa(s, 2000.0)


def amb_alagado_gota():
    """Uma gota grande caindo numa poça funda, com o eco de uma gruta."""
    rnd = random.Random(1522)
    k = int(0.09 * TAXA)
    fase = 0.0
    g = []
    for i in range(k):
        fase += TAU * 1500.0 * (1.0 - 0.6 * i / k) / TAXA
        g.append(math.sin(fase) * math.exp(-i / (0.3 * k)))
    s = vazio(1.4)
    somar(s, g, 0, 1.0)
    for d, ganho in ((0.18, 0.35), (0.37, 0.18), (0.6, 0.08)):
        somar(s, passa_baixa(g, 1100.0), int(d * TAXA), ganho)
    return s


def amb_gelo_estalo():
    """O gelo rachando longe: um estalo seco e o tom grave que corre pela placa."""
    rnd = random.Random(1531)
    s = vazio(1.5)
    k = int(0.01 * TAXA)
    somar(s, [a * math.exp(-i / (0.002 * TAXA)) for i, a in enumerate(ruido(k, rnd))], 0, 1.0)
    # o "pew" do gelo: um tom que desce depressa (a onda correndo na placa)
    n = int(0.6 * TAXA)
    fase = 0.0
    tom = []
    for i in range(n):
        t = i / TAXA
        f = 180.0 + 1400.0 * math.exp(-t * 14.0)
        fase += TAU * f / TAXA
        tom.append(math.sin(fase) * math.exp(-t * 5.0))
    somar(s, tom, int(0.003 * TAXA), 0.7)
    return passa_baixa(s, 4500.0)


def amb_gelo_rangido():
    """O gelo rangendo: um atrito grave em pulsos irregulares, como uma porta de madeira dura."""
    rnd = random.Random(1532)
    n = int(1.3 * TAXA)
    s = [0.0] * n
    t = 0.0
    f = rnd.uniform(70.0, 95.0)
    while t < 1.1:
        k = int(0.012 * TAXA)
        pulso = [math.sin(TAU * f * 6 * i / TAXA) * math.exp(-i / (0.003 * TAXA)) for i in range(k)]
        somar(s, pulso, int(t * TAXA), 0.6 + 0.4 * math.sin(math.pi * t / 1.1))
        t += 1.0 / f * rnd.uniform(0.8, 1.4) * 2.0
        f *= rnd.uniform(0.99, 1.012)
    return passa_baixa(saturar(s, 1.5), 1600.0)


def amb_floresta_canto():
    """Um bicho da floresta chamando: três notas que sobem, com o fim trinado."""
    rnd = random.Random(1541)
    s = vazio(1.3)
    t = 0.0
    for nota, dur in ((1250.0, 0.12), (1500.0, 0.12), (1850.0, 0.35)):
        k = int(dur * TAXA)
        fase = 0.0
        c = []
        for i in range(k):
            x = i / k
            trino = 0.04 * math.sin(TAU * 28.0 * i / TAXA) if dur > 0.2 else 0.0
            fase += TAU * nota * (1.0 + 0.08 * x + trino) / TAXA
            c.append((math.sin(fase) + 0.25 * math.sin(2 * fase)) * math.sin(math.pi * x) ** 1.5)
        somar(s, c, int(t * TAXA), 0.8)
        t += dur + 0.05
    return passa_baixa(s, 5000.0)


def amb_floresta_galho():
    """Um galho grosso estalando e as folhas caindo."""
    rnd = random.Random(1542)
    s = vazio(1.4)
    for k, (d, ganho) in enumerate(((0.0, 1.0), (0.035, 0.6), (0.09, 0.45))):
        n = int(0.02 * TAXA)
        estalo = [a * math.exp(-i / (0.004 * TAXA)) for i, a in enumerate(passa_baixa(ruido(n, rnd), 2200.0))]
        somar(s, estalo, int(d * TAXA), ganho)
    n = int(1.1 * TAXA)
    folhas = passa_alta(ruido(n, rnd), 2500.0)
    folhas = [a * math.sin(math.pi * i / n) * 0.12 for i, a in enumerate(folhas)]
    somar(s, folhas, int(0.12 * TAXA), 1.0)
    return s


SONS = {
    "amb_deserto_loop": amb_deserto_loop,
    "amb_alagado_loop": amb_alagado_loop,
    "amb_gelo_loop": amb_gelo_loop,
    "amb_floresta_loop": amb_floresta_loop,
    "amb_deserto_pedras": amb_deserto_pedras,
    "amb_deserto_uivo": amb_deserto_uivo,
    "amb_alagado_bolhas": amb_alagado_bolhas,
    "amb_alagado_gota": amb_alagado_gota,
    "amb_gelo_estalo": amb_gelo_estalo,
    "amb_gelo_rangido": amb_gelo_rangido,
    "amb_floresta_canto": amb_floresta_canto,
    "amb_floresta_galho": amb_floresta_galho,
}


# ---------------------------------------------------------------- I2: os avisos das espécies perigosas
def cuspidor_gorgolejo():
    """O ácido subindo pela garganta: bolhas que sobem de tom, um ronco molhado por baixo e o estalo do fim."""
    rnd = random.Random(1601)
    dur = 0.62
    s = vazio(dur + 0.1)
    t = 0.0
    while t < dur - 0.08:
        k = t / dur
        f = 180.0 + 520.0 * k * k + rnd.uniform(-40, 40)
        n = int(rnd.uniform(0.025, 0.05) * TAXA)
        fase = 0.0
        b = []
        for i in range(n):
            fase += TAU * f * (1.0 + 0.9 * i / n) / TAXA
            b.append(math.sin(fase) * math.sin(math.pi * i / n))
        somar(s, b, int(t * TAXA), 0.45 + 0.55 * k)
        t += rnd.uniform(0.02, 0.05)
    n = int(dur * TAXA)
    ronco = passa_baixa(ruido(n, rnd), 220.0)
    for i in range(n):
        x = i / n
        s[i] += ronco[i] * 2.2 * math.sin(math.pi * x) * (0.6 + 0.4 * math.sin(TAU * 23.0 * i / TAXA))
    # o estalo do fim: a boca abrindo
    k = int(0.03 * TAXA)
    somar(s, [a * math.exp(-i / (0.006 * TAXA)) for i, a in enumerate(passa_baixa(ruido(k, rnd), 2500.0))], int((dur - 0.04) * TAXA), 1.4)
    return saturar(s, 1.3)


def vespa_mergulho(semente):
    """A vespa caindo em cima: o assobio que desce de tom (a queda e o Doppler) e o zumbido das asas crescendo."""
    rnd = random.Random(semente)
    dur = rnd.uniform(1.3, 1.6)
    n = int(dur * TAXA)
    ini = rnd.uniform(2600.0, 3200.0)
    fim = ini * rnd.uniform(0.3, 0.38)
    fase = fase2 = 0.0
    s = []
    for i in range(n):
        x = i / n
        f = ini * (fim / ini) ** (x ** 1.4)
        fase += TAU * f / TAXA
        fase2 += TAU * (150.0 + 60.0 * x) / TAXA
        apito = math.sin(fase) * (0.25 + 0.75 * x) * min(1.0, (1.0 - x) * 12.0)
        asa = 0.0
        for k in range(1, 6):
            asa += math.sin(k * fase2) / k
        s.append(apito * 0.55 + asa * 0.22 * x * x * min(1.0, (1.0 - x) * 12.0))
    chiado = passa_alta(ruido(n, rnd), 3000.0)
    return [a + c * 0.05 * (i / n) for i, (a, c) in enumerate(zip(s, chiado))]


def escavador_ronco_loop():
    """Um escavador cavando embaixo da terra: o ronco grave que pulsa, o raspar das garras e as pedras partindo."""
    rnd = random.Random(1611)
    dur = 2.0
    laco = int(dur * TAXA)
    n = laco + int(0.2 * TAXA)
    s = [0.0] * n
    grave = passa_baixa(passa_baixa(ruido(n, rnd), 90.0), 90.0)
    for i in range(n):
        t = (i % laco) / laco
        s[i] = grave[i] * 9.0 * (0.6 + 0.4 * math.sin(TAU * 5 * t))
    raspa = ressoa(ruido(n, rnd), 320.0, 3.0)
    for i in range(n):
        t = (i % laco) / laco
        pulso = max(0.0, math.sin(TAU * 7 * t)) ** 2
        s[i] += raspa[i] * 0.35 * pulso
    for _ in range(9):
        k = int(0.015 * TAXA)
        pedra = [a * math.exp(-i / (0.004 * TAXA)) for i, a in enumerate(passa_baixa(ruido(k, rnd), 1200.0))]
        somar(s, pedra, int(rnd.uniform(0, dur) * TAXA), rnd.uniform(0.3, 0.7))
    return emendar(passa_baixa(s, 1500.0), laco)


def matriz_passo(semente):
    """O passo da matriz: a pancada grave da pata no chão, o estalo da quitina e a terra esfarelando."""
    rnd = random.Random(semente)
    s = vazio(0.7)
    n = int(0.5 * TAXA)
    f0 = rnd.uniform(46.0, 58.0)
    fase = 0.0
    baque = []
    for i in range(n):
        t = i / TAXA
        fase += TAU * f0 * (1.0 + 0.6 * math.exp(-t * 30.0)) / TAXA
        baque.append(math.sin(fase) * math.exp(-t * 9.0))
    somar(s, baque, 0, 1.0)
    k = int(0.02 * TAXA)
    somar(s, [a * math.exp(-i / (0.003 * TAXA)) for i, a in enumerate(passa_alta(ruido(k, rnd), 1500.0))], 0, 0.5)
    k = int(0.3 * TAXA)
    terra = passa_baixa(ruido(k, rnd), 900.0)
    somar(s, [a * math.exp(-i / (0.08 * TAXA)) for i, a in enumerate(terra)], int(0.02 * TAXA), 0.5)
    return saturar(s, 1.6)


SONS.update({
    "cuspidor_gorgolejo": cuspidor_gorgolejo,
    "vespa_mergulho_1": lambda: vespa_mergulho(1621),
    "vespa_mergulho_2": lambda: vespa_mergulho(1622),
    "escavador_ronco_loop": escavador_ronco_loop,
    "matriz_passo_1": lambda: matriz_passo(1631),
    "matriz_passo_2": lambda: matriz_passo(1632),
    "matriz_passo_3": lambda: matriz_passo(1633),
})

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f(), pico_alvo=0.8 if nome.endswith("_loop") else 0.89)
