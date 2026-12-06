#!/usr/bin/env python3
"""Os sons do bloco G do plano (doc §102, a G3): um aviso curto para cada alerta do trilho, sintetizados como os da
`sons_etapa4.py` (que dá as ferramentas). Cada um tem uma cara própria, para o ouvido saber o que é sem olhar:

- `alerta_tunel`: dois baques graves de terra, o chão batendo por baixo;
- `alerta_muro`: o estalo seco de pedra rachando, duas vezes;
- `alerta_coletor`: o bipe de dois tons do coletor, descendo (o sinal dele pedindo ajuda);
- `alerta_energia`: o zumbido da rede caindo de tom até apagar;
- `alerta_modulo`: três bipes agudos e rápidos, o mais urgente;
- `alerta_vespa`: o zumbido de asa subindo, com o tique do ferrão no fim.

Grava em assets/sons/ (WAV mono, 16 bits).

    python3 tools/sons_bloco_g.py           # todos
    python3 tools/sons_bloco_g.py alerta_m  # só os que têm "alerta_m" no nome
"""
import math
import random
import sys

from sons_etapa4 import TAXA, TAU, gravar, passa_alta, passa_baixa, ressoa, ruido, somar, vazio


def bipe(freq, dur, ganho=1.0, harm=0.25):
    """Um bipe limpo, com ataque e soltura curtos (sem estalo)."""
    n = int(dur * TAXA)
    s = []
    for i in range(n):
        t = i / TAXA
        env = min(1.0, t / 0.006) * min(1.0, (dur - t) / 0.03)
        f = TAU * freq * t
        s.append((math.sin(f) + harm * math.sin(2.0 * f) + 0.1 * math.sin(3.0 * f)) * env * ganho)
    return s


def alerta_tunel():
    rnd = random.Random(1201)
    s = vazio(0.95)
    for k, t0 in enumerate((0.0, 0.34)):
        n = int(0.5 * TAXA)
        terra = passa_baixa(ruido(n, rnd), 260.0)
        fase = 0.0
        for i in range(n):
            t = i / TAXA
            fase += TAU * (42.0 + 50.0 * math.exp(-t / 0.03)) / TAXA
            v = math.sin(fase) * math.exp(-t / 0.16) * min(1.0, t / 0.004) * 1.2
            v += terra[i] * math.exp(-t / 0.12) * 2.2
            s[int(t0 * TAXA) + i] += v * (1.0 if k == 0 else 0.85)
    return s


def alerta_muro():
    rnd = random.Random(1202)
    s = vazio(0.7)
    for t0, g in ((0.0, 1.0), (0.16, 0.8)):
        n = int(0.3 * TAXA)
        r = ruido(n, rnd)
        estalo = passa_alta(r, 1400.0)
        corpo = ressoa(passa_baixa(r, 1800.0), rnd.uniform(380.0, 460.0), 4.0)
        for i in range(n):
            t = i / TAXA
            v = estalo[i] * math.exp(-t / 0.006) * 1.8
            v += corpo[i] * math.exp(-t / 0.07) * 1.4
            # os grãozinhos caindo depois do estalo
            if t > 0.02 and rnd.random() < 0.004:
                v += rnd.uniform(-0.6, 0.6)
            s[int(t0 * TAXA) + i] += v * g
    return passa_baixa(s, 6000.0)


def alerta_coletor():
    s = vazio(0.62)
    for k, (f, t0) in enumerate(((880.0, 0.0), (660.0, 0.16), (880.0, 0.34), (660.0, 0.5))):
        somar(s, bipe(f, 0.11, 0.8 if k < 2 else 0.55), int(t0 * TAXA))
    return s


def alerta_energia():
    rnd = random.Random(1204)
    dur = 0.9
    n = int(dur * TAXA)
    chiado = passa_alta(ruido(n, rnd), 2500.0)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        u = t / dur
        f = 120.0 * (1.0 - 0.75 * u * u)
        fase += TAU * f / TAXA
        zumbe = math.sin(fase) + 0.5 * math.sin(3.0 * fase) + 0.25 * math.sin(5.0 * fase)
        env = min(1.0, t / 0.02) * (1.0 - u) ** 1.3
        v = zumbe * env * 0.9 + chiado[i] * math.exp(-t / 0.05) * 0.5
        s.append(v)
    # o clique do relé que desarma, no começo
    somar(s, ressoa(ruido(int(0.01 * TAXA), rnd), 2000.0, 8.0), 0, 1.2)
    return s


def alerta_modulo():
    s = vazio(0.6)
    for k in range(3):
        somar(s, bipe(1320.0, 0.085, 0.9, 0.35), int(k * 0.13 * TAXA))
        somar(s, bipe(1980.0, 0.085, 0.25, 0.1), int(k * 0.13 * TAXA))
    return s


def alerta_vespa():
    rnd = random.Random(1206)
    dur = 0.75
    n = int(dur * TAXA)
    s = []
    fase = 0.0
    for i in range(n):
        t = i / TAXA
        u = t / dur
        f = 170.0 + 260.0 * u
        fase += TAU * f / TAXA
        asa = (fase / TAU) % 1.0
        serra = 2.0 * asa - 1.0
        trem = 0.7 + 0.3 * math.sin(TAU * 34.0 * t)
        env = min(1.0, t / 0.05) * min(1.0, (dur - t) / 0.08)
        s.append(serra * trem * env * 0.7)
    s = passa_baixa(s, 2400.0)
    somar(s, ressoa(ruido(int(0.008 * TAXA), rnd), 3400.0, 12.0), int(0.66 * TAXA), 1.1)
    return s


SONS = {
    "alerta_tunel": alerta_tunel,
    "alerta_muro": alerta_muro,
    "alerta_coletor": alerta_coletor,
    "alerta_energia": alerta_energia,
    "alerta_modulo": alerta_modulo,
    "alerta_vespa": alerta_vespa,
}

if __name__ == "__main__":
    filtro = sys.argv[1] if len(sys.argv) > 1 else ""
    for nome, f in SONS.items():
        if filtro in nome:
            gravar(nome, f())
