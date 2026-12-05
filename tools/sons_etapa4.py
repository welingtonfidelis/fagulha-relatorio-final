#!/usr/bin/env python3
"""Os sons do pedido de 2026-12-05 (doc §48), sintetizados (só a biblioteca padrão do Python):

- o tiro de metralhadora das torres (`metralha_1` a `_3`) e as cápsulas que caem tilintando (`capsula_1` a `_4`);
- os insetos: o enxame chiando perto (`enxame_loop`), as asas do zumbidor (`zumbido_loop`), a morte
  (`inseto_morre_1` a `_4`), o grito dos grandes (`inseto_grito_1` e `_2`), a mordida (`mordida_1` a `_3`) e a
  bala entrando no corpo (`carne_1` a `_4`);
- a música: a da calma (`musica_calma`, 64 s, um laço) e a da horda (`musica_horda`, 32 s, um laço), em 22 kHz;
- e, do pedido seguinte (doc §51), o estudo de um lugar: o raio do escâner (`estudo_loop`, 2 s, um laço) e o
  estudo que se perdeu (`estudo_perdido`);
- e, do pedido seguinte (doc §52), a munição que o módulo repõe (`municao_repor`): uma granada entrando no
  lançador, o clique do engate e um tranco de metal.
- e, da Etapa 4 fechada (doc §66), as máquinas: o motor (`maquina_motor_loop`, 2 s, um laço), o giro da torre
  (`torre_giro_loop`, 1 s, um laço; também o guindaste do hangar, mais grave), o canhão do cerco (`cerco_canhao`),
  o morteiro saindo do tubo (`morteiro_tubo`) e a âncora (`ancora`: o chiado hidráulico e as garras cravando).

Grava em assets/sons/ (WAV mono, 16 bits). Os laços fecham sem emenda: o rabo do fim volta somado no começo.

    python3 tools/sons_etapa4.py            # todos
    python3 tools/sons_etapa4.py musica     # só os que têm "musica" no nome
"""
import math
import os
import random
import struct
import sys
import wave

PASTA = os.path.join(os.path.dirname(__file__), "..", "assets", "sons")
TAXA = 44100
TAU = 2.0 * math.pi


def gravar(nome, amostras, taxa=TAXA, pico_alvo=0.89):
    pico = max(1e-6, max(abs(a) for a in amostras))
    escala = pico_alvo / pico
    caminho = os.path.join(PASTA, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(taxa)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, a * escala)) * 32767)) for a in amostras))
    print("%s: %.2f s" % (os.path.normpath(caminho), len(amostras) / taxa))


def vazio(dur, taxa=TAXA):
    return [0.0] * int(dur * taxa)


def somar(dest, fonte, inicio, ganho=1.0):
    """Soma `fonte` em `dest` a partir da amostra `inicio`; o que passa do fim volta no começo (laços)."""
    n = len(dest)
    for i, a in enumerate(fonte):
        dest[(inicio + i) % n] += a * ganho


def emendar(s, n):
    """Fecha um laço de `n` amostras sem estalo: o que passa de `n` se mistura (mesma potência) ao começo, e o
    fim volta para o começo como se o som continuasse."""
    f = len(s) - n
    out = s[:n]
    for i in range(f):
        k = i / f
        out[i] = s[i] * math.sqrt(k) + s[n + i] * math.sqrt(1.0 - k)
    return out


def passa_baixa(s, corte, taxa=TAXA):
    a = 1.0 - math.exp(-TAU * corte / taxa)
    y = 0.0
    out = []
    for x in s:
        y += a * (x - y)
        out.append(y)
    return out


def passa_alta(s, corte, taxa=TAXA):
    baixo = passa_baixa(s, corte, taxa)
    return [x - b for x, b in zip(s, baixo)]


def ressoa(s, freq, q, taxa=TAXA):
    """Um passa-banda ressonante (biquad RBJ, ganho de pico constante)."""
    w0 = TAU * freq / taxa
    alfa = math.sin(w0) / (2.0 * q)
    b0, b2 = alfa, -alfa
    a0, a1, a2 = 1.0 + alfa, -2.0 * math.cos(w0), 1.0 - alfa
    b0, b2, a1, a2 = b0 / a0, b2 / a0, a1 / a0, a2 / a0
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in s:
        y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return out


def eco(s, atraso, ganho, vezes, taxa=TAXA):
    d = int(atraso * taxa)
    out = list(s) + [0.0] * (d * vezes)
    for k in range(1, vezes + 1):
        g = ganho ** k
        for i, a in enumerate(s):
            out[i + d * k] += a * g
    return out


def saturar(s, forca):
    return [math.tanh(a * forca) for a in s]


def ruido(n, rnd):
    u = rnd.uniform
    return [u(-1.0, 1.0) for _ in range(n)]


def ping(freq, dur, decai, taxa=TAXA, fase=0.0):
    """Uma senoide que morre depressa: o tique da quitina, o tilintar do latão."""
    n = int(dur * taxa)
    return [math.sin(fase + TAU * freq * i / taxa) * math.exp(-(i / taxa) / decai) for i in range(n)]


# ---------------------------------------------------------------- as armas

def metralha(semente):
    """O tiro da torre: o estalo, o sopro grave, o baque no peito, o ferrolho e o eco curto lá fora."""
    rnd = random.Random(semente)
    dur = 0.5
    n = int(dur * TAXA)
    r = ruido(n, rnd)
    estalo = passa_alta(r, 1800.0)
    sopro = passa_baixa(r, 900.0 * rnd.uniform(0.85, 1.15))
    rabo = passa_baixa(ruido(n, rnd), 420.0)
    s = []
    f0 = rnd.uniform(50.0, 62.0)
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        f = f0 + 95.0 * math.exp(-t / 0.018)
        fase += TAU * f / TAXA
        v = estalo[i] * math.exp(-t / 0.005) * 1.3
        v += sopro[i] * math.exp(-t / 0.045) * 2.6
        v += math.sin(fase) * math.exp(-t / 0.07) * 1.0 * min(1.0, t / 0.0015)
        if t > 0.008:
            v += rabo[i] * math.exp(-(t - 0.008) / 0.16) * 1.4
        s.append(v)
    ferrolho = ressoa(ruido(int(0.012 * TAXA), rnd), rnd.uniform(2400.0, 3100.0), 8.0)
    somar_em = int(rnd.uniform(0.045, 0.06) * TAXA)
    for i, a in enumerate(ferrolho):
        s[somar_em + i] += a * 1.6 * math.exp(-i / (0.003 * TAXA))
    s = saturar(s, 1.6)
    return eco(s, 0.11, 0.22, 2)


def capsula(semente):
    """Uma cápsula de latão caindo no chão: dois ou três quiques tilintando, cada um mais fraco."""
    rnd = random.Random(semente)
    s = vazio(0.42)
    f0 = rnd.uniform(2900.0, 3700.0)
    t = 0.0
    forca = 1.0
    for _ in range(rnd.choice([2, 3, 3])):
        quique = [0.0] * int(0.16 * TAXA)
        for mult, decai, g in ((1.0, 0.08, 1.0), (1.71, 0.055, 0.6), (2.53, 0.04, 0.45), (3.39, 0.03, 0.3)):
            p = ping(f0 * mult * rnd.uniform(0.99, 1.01), 0.16, decai * forca ** 0.5, fase=rnd.uniform(0, TAU))
            for i, a in enumerate(p):
                quique[i] += a * g
        tique = passa_alta(ruido(int(0.004 * TAXA), rnd), 3000.0)
        for i, a in enumerate(tique):
            quique[i] += a * 1.2
        somar(s, quique, int(t * TAXA), forca)
        t += rnd.uniform(0.07, 0.12) * forca ** 0.3
        forca *= rnd.uniform(0.35, 0.5)
    return s


# ---------------------------------------------------------------- os insetos

def estridular(dur, freq_ini, freq_fim, pulsos, rnd, aspero=0.25):
    """O chiado do inseto: um tom que cai, picado em pulsos (o atrito das patas e das asas) e áspero."""
    n = int(dur * TAXA)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        k = t / dur
        f = freq_ini + (freq_fim - freq_ini) * k
        fase += TAU * f * (1.0 + aspero * rnd.uniform(-1, 1) * 0.1) / TAXA
        pulso = 0.5 + 0.5 * math.sin(TAU * pulsos * t)
        v = math.sin(fase) + 0.5 * math.sin(2.02 * fase) + 0.3 * math.sin(3.1 * fase)
        v = v * pulso ** 2 + rnd.uniform(-1, 1) * aspero * pulso
        s.append(v)
    return s


def triturar(dur, densidade, rnd, grave=1500.0, agudo=4200.0):
    """O estalar da quitina: grãos curtos de ruído soando em frequências sorteadas."""
    s = vazio(dur)
    n = int(dur * densidade)
    for _ in range(n):
        g = ressoa(ruido(int(0.004 * TAXA), rnd), rnd.uniform(grave, agudo), 5.0)
        g = [a * math.exp(-i / (0.0012 * TAXA)) for i, a in enumerate(g)]
        somar(s, g, int(rnd.uniform(0, dur - 0.005) * TAXA), rnd.uniform(0.3, 1.0))
    return s


def inseto_morre(semente):
    """A morte: a casca estalando, o molhado de dentro e um guincho curto que cai."""
    rnd = random.Random(semente)
    dur = 0.5
    s = vazio(dur)
    somar(s, triturar(0.09, 320, rnd), 0, 1.6)
    n = int(0.3 * TAXA)
    r = ruido(n, rnd)
    corte = rnd.uniform(500.0, 800.0)
    molhado = []
    y = 0.0
    for i in range(n):
        t = i / TAXA
        fc = corte * (1.0 + 0.8 * math.sin(TAU * 23.0 * t) ** 2)
        a = 1.0 - math.exp(-TAU * fc / TAXA)
        y += a * (r[i] - y)
        molhado.append(y * math.exp(-t / 0.08) * min(1.0, t / 0.01))
    somar(s, molhado, int(0.012 * TAXA), 3.0)
    gu = estridular(rnd.uniform(0.18, 0.26), rnd.uniform(1400, 1900), rnd.uniform(700, 950), rnd.uniform(38, 55), rnd)
    gu = [a * math.exp(-(i / TAXA) / 0.09) * min(1.0, i / (0.008 * TAXA)) for i, a in enumerate(gu)]
    somar(s, gu, int(0.02 * TAXA), 0.55)
    return saturar(s, 1.3)


def inseto_grito(semente):
    """O grito dos grandes (o couraçado investindo, a horda chegando): um rosnado grave e um guincho em cima."""
    rnd = random.Random(semente)
    dur = 1.0
    n = int(dur * TAXA)
    s = []
    fase = 0.0
    f0 = rnd.uniform(68.0, 84.0)
    aspero = 0.0
    for i in range(n):
        t = i / TAXA
        fase += TAU * f0 * (1.0 + 0.06 * math.sin(TAU * 3.0 * t)) / TAXA
        serra = (fase / TAU) % 1.0 * 2.0 - 1.0
        if i % 40 == 0:
            aspero = rnd.uniform(0.4, 1.0)
        s.append(serra * aspero)
    s = passa_baixa(s, 900.0)
    gu = estridular(0.8, rnd.uniform(2100, 2500), rnd.uniform(1100, 1400), rnd.uniform(55, 70), rnd, 0.35)
    somar(s, gu, int(0.08 * TAXA), 0.35)
    env = [min(1.0, (i / TAXA) / 0.12) * math.exp(-max(0.0, i / TAXA - 0.35) / 0.25) for i in range(n)]
    return eco(saturar([a * e for a, e in zip(s, env)], 1.4), 0.13, 0.25, 2)


def mordida(semente):
    """A mordida: as mandíbulas batendo duas vezes e o estalo do que foi mordido."""
    rnd = random.Random(semente)
    s = vazio(0.22)
    for t in (0.0, rnd.uniform(0.05, 0.075)):
        clique = ressoa(ruido(int(0.006 * TAXA), rnd), rnd.uniform(2200, 3400), 6.0)
        clique = [a * math.exp(-i / (0.0018 * TAXA)) for i, a in enumerate(clique)]
        somar(s, clique, int(t * TAXA), 2.0)
    somar(s, triturar(0.07, 260, rnd, 900.0, 3000.0), int(0.08 * TAXA), 1.0)
    return saturar(s, 1.2)


def carne(semente):
    """A bala entrando no corpo: um baque molhado e curto, com respingos."""
    rnd = random.Random(semente)
    dur = 0.2
    n = int(dur * TAXA)
    r = passa_baixa(ruido(n, rnd), rnd.uniform(1100, 1600))
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        fase += TAU * (75.0 + 90.0 * math.exp(-t / 0.012)) / TAXA
        v = math.sin(fase) * math.exp(-t / 0.035) * 1.2
        v += r[i] * math.exp(-t / 0.03) * 3.0
        s.append(v)
    for _ in range(rnd.randint(4, 8)):
        gota = passa_baixa(ruido(int(0.01 * TAXA), rnd), rnd.uniform(1500, 3000))
        gota = [a * math.exp(-i / (0.003 * TAXA)) for i, a in enumerate(gota)]
        somar(s, gota, int(rnd.uniform(0.015, 0.12) * TAXA), rnd.uniform(0.6, 1.4))
    return saturar(s, 1.5)


def enxame_loop():
    """Muitos insetos perto: o tique-taque das patas e mandíbulas, os chiados soltos e o arrastar no chão."""
    rnd = random.Random(41)
    dur = 4.0
    s = vazio(dur)
    for _ in range(int(dur * 75)):
        p = ping(rnd.uniform(1700, 5200), 0.008, 0.0013, fase=rnd.uniform(0, TAU))
        somar(s, p, int(rnd.uniform(0, dur) * TAXA), rnd.uniform(0.1, 0.55))
    for _ in range(int(dur * 2.2)):
        tr = estridular(rnd.uniform(0.1, 0.25), rnd.uniform(2600, 4200), rnd.uniform(2000, 3200), rnd.uniform(35, 60), rnd, 0.2)
        tr = [a * math.sin(math.pi * i / len(tr)) for i, a in enumerate(tr)]
        somar(s, tr, int(rnd.uniform(0, dur) * TAXA), rnd.uniform(0.08, 0.2))
    n = len(s)
    arrasta = emendar(passa_baixa(passa_alta(ruido(n + int(0.2 * TAXA), rnd), 700.0), 3000.0), n)
    fase = rnd.uniform(0, TAU)
    lento = [0.5 + 0.5 * math.sin(TAU * 3 * i / n + fase) for i in range(n)]
    for i in range(n):
        s[i] += arrasta[i] * 0.35 * (0.4 + 0.6 * lento[i]) * (0.6 + 0.4 * rnd.random())
    return s


def zumbido_loop():
    """As asas de uns zumbidores voando perto: três zumbidos grossos que oscilam e batem um no outro."""
    rnd = random.Random(43)
    dur = 3.0
    laco = int(dur * TAXA)
    n = laco + int(0.2 * TAXA)  # um pouco a mais, para a emenda
    s = [0.0] * n
    for f0, vib, prof, deriva in ((160.0, 6.0, 0.035, 1), (185.0 + 1.0 / 3.0, 7.0, 0.03, 2), (211.0 + 2.0 / 3.0, 9.0, 0.04, 1)):
        fase = rnd.uniform(0, TAU)
        for i in range(n):
            t = i / TAXA
            f = f0 * (1.0 + prof * math.sin(TAU * vib * t) + 0.03 * math.sin(TAU * deriva / dur * t))
            fase += TAU * f / TAXA
            v = 0.0
            for k in range(1, 9):
                v += math.sin(k * fase) / k
            s[i] += v * (0.8 + 0.2 * math.sin(TAU * 2.0 / dur * t + f0))
    s = passa_baixa(s, 2400.0)
    zz = passa_alta(ruido(n, rnd), 2000.0)
    return emendar([a + z * 0.12 for a, z in zip(s, zz)], laco)


# ---------------------------------------------------------------- a música

MT = 22050  # a taxa da música


def nota(nome):
    """'D2' -> Hz (lá 4 = 440)."""
    tons = {"C": -9, "C#": -8, "Db": -8, "D": -7, "D#": -6, "Eb": -6, "E": -5, "F": -4, "F#": -3, "Gb": -3,
            "G": -2, "G#": -1, "Ab": -1, "A": 0, "A#": 1, "Bb": 1, "B": 2}
    letra, oit = nome[:-1], int(nome[-1])
    return 440.0 * 2.0 ** ((tons[letra] + 12 * (oit - 4)) / 12.0)


def pad(dest, inicio, dur, notas, ganho, ataque=2.5, solta=3.0, corte=900.0):
    """Um acorde de cordas sintéticas: duas serras levemente desafinadas por nota, num passa-baixa que respira."""
    n = int((dur + solta) * MT)
    s = [0.0] * n
    for nm in notas:
        f = nota(nm)
        for desaf in (0.9965, 1.0035):
            fase = random.random()
            inc = f * desaf / MT
            for i in range(n):
                fase += inc
                s[i] += (fase % 1.0) * 2.0 - 1.0
    y1 = y2 = 0.0
    out = []
    for i in range(n):
        t = i / MT
        fc = corte * (1.0 + 0.35 * math.sin(TAU * 0.11 * (inicio / MT + t)))
        a = 1.0 - math.exp(-TAU * fc / MT)
        y1 += a * (s[i] - y1)
        y2 += a * (y1 - y2)
        env = min(1.0, t / ataque) if t < dur else math.exp(-(t - dur) / (solta / 3.0))
        out.append(y2 * env)
    somar(dest, out, inicio, ganho / len(notas))


def sino(dest, inicio, freq, ganho, decai=2.4):
    n = int(decai * 3 * MT)
    s = []
    for i in range(n):
        t = i / MT
        e = math.exp(-t / decai)
        s.append((math.sin(TAU * freq * t) + 0.35 * math.sin(TAU * freq * 2.76 * t) * math.exp(-t / 0.4)
                  + 0.15 * math.sin(TAU * freq * 5.4 * t) * math.exp(-t / 0.15)) * e * min(1.0, t / 0.004))
    somar(dest, s, inicio, ganho)


def musica_calma():
    """A calma (64 s): acordes largos em ré menor, um grave de fundo, sinos soltos com eco e o vento do planeta."""
    random.seed(7)
    dur = 64.0
    m = [0.0] * int(dur * MT)
    acordes = [("D2", ["A3", "C4", "E4", "F4"]), ("Bb1", ["F3", "A3", "D4", "E4"]), ("G1", ["F3", "Bb3", "D4", "A4"]),
               ("A1", ["E3", "A3", "D4", "E4"]), ("D2", ["A3", "C4", "E4", "F4"]), ("F1", ["E3", "A3", "C4", "G4"]),
               ("C2", ["G3", "C4", "D4", "E4"]), ("A1", ["G3", "C#4", "E4", "A4"])]
    for k, (baixo, notas) in enumerate(acordes):
        ini = int(k * 8.0 * MT)
        pad(m, ini, 8.0, notas, 0.55)
        f = nota(baixo)
        n = int(11.0 * MT)
        grave = [math.sin(TAU * f * i / MT) * min(1.0, i / MT / 1.5) * (1.0 if i < 8 * MT else math.exp(-(i / MT - 8.0) / 1.0)) for i in range(n)]
        somar(m, grave, ini, 0.3)
    escala = ["D5", "F5", "G5", "A5", "C6", "D6", "A4"]
    t = 1.5
    sinos = [0.0] * len(m)
    while t < dur - 0.5:
        sino(sinos, int(t * MT), nota(random.choice(escala)), random.uniform(0.08, 0.14))
        t += random.choice([1.0, 1.5, 2.0, 3.0, 4.0])
    ecoado = eco(sinos, 0.42, 0.4, 4, MT)
    somar(m, ecoado, 0, 1.0)
    vento = passa_baixa(passa_baixa([random.uniform(-1, 1) for _ in range(len(m))], 500.0, MT), 700.0, MT)
    for i in range(len(m)):
        t = i / MT
        m[i] += vento[i] * 0.7 * math.sin(TAU * t / 32.0) ** 2  # some nas emendas do laço
    return m


def bumbo(freq=52.0, dur=0.45):
    n = int(dur * MT)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / MT
        fase += TAU * (freq + 120.0 * math.exp(-t / 0.03)) / MT
        s.append(math.sin(fase) * math.exp(-t / 0.16) * min(1.0, t / 0.002))
    return s


def caixa(dur=0.25):
    n = int(dur * MT)
    r = passa_alta([random.uniform(-1, 1) for _ in range(n)], 900.0, MT)
    return [(r[i] * math.exp(-(i / MT) / 0.06) + 0.5 * math.sin(TAU * 185.0 * i / MT) * math.exp(-(i / MT) / 0.04)) for i in range(n)]


def chimbal(dur=0.06):
    n = int(dur * MT)
    r = passa_alta([random.uniform(-1, 1) for _ in range(n)], 6000.0, MT)
    return [r[i] * math.exp(-(i / MT) / 0.015) for i in range(n)]


def tambor(freq, dur=0.6):
    n = int(dur * MT)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / MT
        fase += TAU * (freq + freq * 0.6 * math.exp(-t / 0.05)) / MT
        s.append((math.sin(fase) + 0.3 * random.uniform(-1, 1) * math.exp(-t / 0.02)) * math.exp(-t / 0.22))
    return s


def serra_baixo(dest, inicio, freq, dur, ganho, corte=380.0):
    n = int(dur * MT)
    s = []
    fase = 0.0
    y = 0.0
    a = 1.0 - math.exp(-TAU * corte / MT)
    for i in range(n):
        t = i / MT
        fase += freq / MT
        x = (fase % 1.0) * 2.0 - 1.0
        y += a * (x - y)
        env = min(1.0, t / 0.005) * math.exp(-t / (dur * 0.9))
        s.append(y * env)
    somar(dest, s, inicio, ganho)


def musica_horda():
    """A horda (32 s, 120 bpm): tambores graves, um baixo que martela em ré frígio, acordes curtos e, na metade, a
    tensão subindo (mais tambor e uma linha aguda)."""
    random.seed(11)
    bpm = 120.0
    b = 60.0 / bpm
    compassos = 16
    dur = compassos * 4 * b
    m = [0.0] * int(dur * MT)
    k_bumbo = bumbo()
    k_caixa = caixa()
    k_hat = chimbal()
    toms = [tambor(70.0), tambor(95.0), tambor(120.0)]
    baixo = ["D1", "D1", "Eb1", "D1", "D1", "C1", "D1", "Eb1"]
    acordes = [["D3", "F3", "A3"], ["Bb2", "D3", "F3"], ["Eb3", "G3", "Bb3"], ["C3", "Eb3", "G3"]]
    for c in range(compassos):
        t0 = c * 4 * b
        tenso = c >= 8
        for passo in range(16):  # semicolcheias
            t = t0 + passo * b / 4.0
            i = int(t * MT)
            if passo in (0, 6, 10) or (tenso and passo in (3, 14)):
                somar(m, k_bumbo, i, 0.9)
            if passo in (4, 12):
                somar(m, k_caixa, i, 0.45)
            if passo % 2 == 0:
                somar(m, k_hat, i, 0.12 if passo % 4 else 0.18)
            if passo % 2 == 0:
                f = nota(baixo[(passo // 2) % 8]) * 2.0
                serra_baixo(m, i, f, b / 2.0 * 0.95, 0.32)
        if c % 4 == 3 or tenso and c % 2 == 1:
            for k, tt in enumerate((0.0, 0.25, 0.5, 0.75)):
                somar(m, toms[2 - min(2, k)], int((t0 + 3 * b + tt * b) * MT), 0.5)
        if c % 2 == 0:
            ac = acordes[(c // 2) % 4]
            pad(m, int(t0 * MT), b * 1.5, ac, 0.5, ataque=0.02, solta=0.6, corte=1400.0)
        if tenso:
            linha = ["A4", "Bb4", "A4", "G4", "A4", "Bb4", "C5", "Bb4"]
            f = nota(linha[c - 8])
            n = int(4 * b * MT)
            s = []
            fase = 0.0
            for i in range(n):
                tt = i / MT
                fase += f * (1.0 + 0.006 * math.sin(TAU * 5.5 * tt)) / MT
                x = (fase % 1.0) * 2.0 - 1.0
                s.append(x * min(1.0, tt / 0.3) * min(1.0, (4 * b - tt) / 0.2))
            somar(m, passa_baixa(s, 1800.0, MT), int(t0 * MT), 0.09 * (0.6 + 0.4 * (c - 8) / 7.0))
    return m


# ---------------------------------------------------------------- o estudo de um lugar (doc §51)

def estudo_loop():
    """O raio do escâner estudando um lugar: um zumbido elétrico limpo, com uma varredura que sobe e desce a cada
    meio segundo (a grade passando no objeto) e uns bipes miúdos de leitura."""
    rnd = random.Random(51)
    dur = 2.0
    laco = int(dur * TAXA)
    n = laco + int(0.2 * TAXA)
    s = [0.0] * n
    fase = 0.0
    fase2 = 0.0
    for i in range(n):
        t = i / TAXA
        f = 220.0 * (1.0 + 0.004 * math.sin(TAU * 0.5 * t))
        fase += TAU * f / TAXA
        fase2 += TAU * (f * 1.5 + 0.7) / TAXA
        zumbe = math.sin(fase) * 0.5 + math.sin(2 * fase) * 0.22 + math.sin(3 * fase) * 0.1 + math.sin(fase2) * 0.16
        s[i] += zumbe * 0.55
    fv = 0.0  # a varredura: um tom que sobe e desce (900 a 1600 Hz) duas vezes por ciclo
    for i in range(n):
        t = i / TAXA
        vai = 0.5 - 0.5 * math.cos(TAU * 2.0 / dur * t)
        fv += TAU * (900.0 + 700.0 * vai) / TAXA
        s[i] += math.sin(fv) * 0.09 * (0.6 + 0.4 * math.sin(TAU * 13.0 * t) ** 2)
    for k in range(10):  # os bipes de leitura, em notas altas soltas
        t0 = rnd.uniform(0.0, dur)
        somar(s, ping(rnd.choice((2093.0, 2349.0, 2637.0, 3136.0)), 0.07, 40.0), int(t0 * TAXA), 0.12)
    s = passa_baixa(s, 5200.0)
    return emendar(s, laco)


def estudo_perdido():
    """O estudo se perdeu (o robô se mexeu): dois bipes que descem e um chiado curto, como um sinal que cai."""
    rnd = random.Random(52)
    s = vazio(0.55)
    for k, (f0, f1) in enumerate(((1400.0, 900.0), (900.0, 420.0))):
        t0 = int(k * 0.16 * TAXA)
        fase = 0.0
        m = int(0.18 * TAXA)
        for i in range(m):
            x = i / m
            fase += TAU * (f0 + (f1 - f0) * x) / TAXA
            s[t0 + i] += (math.sin(fase) + 0.3 * math.sin(3 * fase)) * (1.0 - x) ** 1.5 * 0.5
    chiado = passa_alta(ruido(int(0.25 * TAXA), rnd), 1500.0)
    somar(s, [c * (1.0 - i / len(chiado)) ** 2 for i, c in enumerate(chiado)], int(0.3 * TAXA), 0.12)
    return s


def municao_repor():
    """Uma unidade entrando no lançador: o deslizar curto, o clique do engate e o tranco grave do metal."""
    rnd = random.Random(53)
    s = vazio(0.32)
    # o deslizar: chiado filtrado que sobe
    desliza = ressoa(ruido(int(0.07 * TAXA), rnd), 2600.0, 3.0)
    somar(s, [c * math.sin(math.pi * i / len(desliza)) for i, c in enumerate(desliza)], 0, 0.35)
    # o clique do engate: dois tiques de latão bem juntos
    for t, f, g in ((0.075, 3100.0, 0.55), (0.092, 2300.0, 0.4)):
        somar(s, ping(f, 0.05, 0.006), int(t * TAXA), g)
        somar(s, passa_alta(ruido(int(0.006 * TAXA), rnd), 2500.0), int(t * TAXA), 0.5 * g)
    # o tranco: um baque grave e curto, com a ressonância da caixa
    tranco = passa_baixa(ruido(int(0.12 * TAXA), rnd), 500.0)
    somar(s, [c * math.exp(-i / TAXA / 0.03) for i, c in enumerate(tranco)], int(0.1 * TAXA), 1.6)
    somar(s, ping(170.0, 0.18, 0.05), int(0.1 * TAXA), 0.5)
    somar(s, ping(620.0, 0.12, 0.03), int(0.1 * TAXA), 0.18)
    return saturar(s, 1.4)


# ---------------------------------------------------------------- as máquinas (doc §66)

def maquina_motor_loop():
    """O motor de uma máquina de seis patas: um ronco elétrico grave (o 55 Hz e os harmônicos num passa-baixa que
    respira), o assobio fino dos servos e um rumor de ruído embaixo."""
    rnd = random.Random(661)
    dur = 2.0
    laco = int(dur * TAXA)
    n = laco + int(0.25 * TAXA)
    s = [0.0] * n
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        f = 55.0 * (1.0 + 0.01 * math.sin(TAU * 0.5 * t))
        fase += TAU * f / TAXA
        serra = sum(math.sin(k * fase) / k for k in range(1, 9))
        s[i] = serra * (0.75 + 0.25 * math.sin(TAU * 2.0 * t) ** 2)
    s = passa_baixa(s, 420.0)
    fs = 0.0
    for i in range(n):
        t = i / TAXA
        fs += TAU * (760.0 + 18.0 * math.sin(TAU * 1.0 * t)) / TAXA
        s[i] += math.sin(fs) * 0.05 + math.sin(2.0 * fs) * 0.015
    rumor = passa_baixa(ruido(n, rnd), 160.0)
    for i in range(n):
        s[i] += rumor[i] * 2.2
    return emendar(saturar(s, 1.3), laco)


def torre_giro_loop():
    """A torre girando: o assobio do servo (um tom com o terceiro harmônico) e o tique miúdo das engrenagens."""
    rnd = random.Random(662)
    dur = 1.0
    laco = int(dur * TAXA)
    n = laco + int(0.15 * TAXA)
    s = [0.0] * n
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        fase += TAU * (520.0 + 6.0 * math.sin(TAU * 3.0 * t)) / TAXA
        s[i] = math.sin(fase) * 0.4 + math.sin(3.0 * fase) * 0.12 + math.sin(0.5 * fase) * 0.18
    dente = 1.0 / 48.0  # os dentes da engrenagem passando
    k = 0
    while k * dente < dur + 0.15:
        somar(s, ressoa(ruido(int(0.004 * TAXA), rnd), 2400.0, 4.0), int(k * dente * TAXA), 0.35)
        k += 1
    return emendar(passa_baixa(s, 3800.0), laco)


def cerco_canhao():
    """O canhão do cerco: o estalo seco da boca, o estrondo grave que empurra o ar, o coice do cano voltando com
    um tranco de metal e o eco longo lá fora."""
    rnd = random.Random(663)
    s = vazio(1.9)
    estalo = passa_alta(ruido(int(0.03 * TAXA), rnd), 1200.0)
    somar(s, [c * math.exp(-i / TAXA / 0.006) for i, c in enumerate(estalo)], 0, 1.2)
    estrondo = passa_baixa(ruido(int(0.9 * TAXA), rnd), 220.0)
    somar(s, [c * math.exp(-i / TAXA / 0.22) for i, c in enumerate(estrondo)], 0, 6.0)
    fase = 0.0
    m = int(0.8 * TAXA)
    grave = []
    for i in range(m):
        t = i / TAXA
        fase += TAU * (62.0 - 24.0 * min(1.0, t / 0.4)) / TAXA
        grave.append(math.sin(fase) * math.exp(-t / 0.28))
    somar(s, grave, 0, 1.3)
    somar(s, ping(230.0, 0.3, 0.06), int(0.12 * TAXA), 0.45)  # o coice: o cano batendo no fim do curso
    somar(s, ping(910.0, 0.15, 0.025), int(0.12 * TAXA), 0.22)
    s = eco(s, 0.21, 0.32, 3)
    return saturar(s, 1.6)


def morteiro_tubo():
    """Um morteiro saindo do tubo: o estampido oco (o tubo ressoando) e o sopro que sobe."""
    rnd = random.Random(664)
    s = vazio(0.75)
    oco = ressoa(ruido(int(0.12 * TAXA), rnd), 170.0, 5.0)
    somar(s, [c * math.exp(-i / TAXA / 0.05) for i, c in enumerate(oco)], 0, 3.0)
    somar(s, ping(120.0, 0.25, 0.07), 0, 0.6)
    sopro = ruido(int(0.6 * TAXA), rnd)
    sobe = []
    for i, c in enumerate(sopro):
        x = i / len(sopro)
        sobe.append(c * math.sin(math.pi * x) ** 2 * 0.5)
    somar(s, ressoa(sobe, 1100.0, 1.2), int(0.04 * TAXA), 0.6)
    return saturar(s, 1.3)


def ancora():
    """O cerco ancorando: o chiado da hidráulica descendo, as seis garras cravando no chão (dois baques graves) e o
    tranco do casco assentando."""
    rnd = random.Random(665)
    s = vazio(1.6)
    chiado = passa_alta(ruido(int(0.9 * TAXA), rnd), 2200.0)
    somar(s, [c * min(1.0, i / (0.05 * TAXA)) * (1.0 - i / len(chiado)) ** 1.5 for i, c in enumerate(chiado)], 0, 0.22)
    for t0, g in ((0.62, 1.0), (0.78, 0.8), (1.2, 1.2)):
        baque = passa_baixa(ruido(int(0.2 * TAXA), rnd), 300.0)
        somar(s, [c * math.exp(-i / TAXA / 0.05) for i, c in enumerate(baque)], int(t0 * TAXA), 2.2 * g)
        somar(s, ping(85.0, 0.3, 0.08), int(t0 * TAXA), 0.5 * g)
        somar(s, ping(410.0, 0.12, 0.03), int(t0 * TAXA), 0.15 * g)
    return saturar(s, 1.5)


SONS = {
    "metralha_1": lambda: metralha(1), "metralha_2": lambda: metralha(2), "metralha_3": lambda: metralha(3),
    "capsula_1": lambda: capsula(11), "capsula_2": lambda: capsula(12), "capsula_3": lambda: capsula(13),
    "capsula_4": lambda: capsula(14),
    "inseto_morre_1": lambda: inseto_morre(21), "inseto_morre_2": lambda: inseto_morre(22),
    "inseto_morre_3": lambda: inseto_morre(23), "inseto_morre_4": lambda: inseto_morre(24),
    "inseto_grito_1": lambda: inseto_grito(31), "inseto_grito_2": lambda: inseto_grito(32),
    "mordida_1": lambda: mordida(41), "mordida_2": lambda: mordida(42), "mordida_3": lambda: mordida(43),
    "carne_1": lambda: carne(51), "carne_2": lambda: carne(52), "carne_3": lambda: carne(53), "carne_4": lambda: carne(54),
    "enxame_loop": enxame_loop, "zumbido_loop": zumbido_loop,
    "estudo_loop": estudo_loop, "estudo_perdido": estudo_perdido, "municao_repor": municao_repor,
    "maquina_motor_loop": maquina_motor_loop, "torre_giro_loop": torre_giro_loop, "cerco_canhao": cerco_canhao,
    "morteiro_tubo": morteiro_tubo, "ancora": ancora,
}
MUSICAS = {"musica_calma": musica_calma, "musica_horda": musica_horda}

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f())
    for nome, f in MUSICAS.items():
        if filtro in nome:
            gravar(nome, f(), MT, 0.8)
