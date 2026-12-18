#!/usr/bin/env python3
"""Os trovões da tempestade elétrica (relatório §357.1) com gravações do Freesound, para ele ouvir antes de entrar no jogo.

Ele as escolheu em 2026-12-18 no lugar do trovão provisório (o som de explosão mais grave). As três são CC0 (conferidas
na página de cada uma). Foram baixadas como prévia mp3 de 128 kbps e passadas para WAV com
`afconvert -f WAVE -d LEI16@44100`. Ficam fora do git, em ~/Builds/relatorio-final/trovoes-freesound/wav:

  T02 th_loud, Pingel (2689)                      um estouro a uns 120 m, e o ronco que volta
  T05 Closeup Thunder Strike 01, loganzsound (840628)   o mais forte e o mais curto
  T06 Thunder, crack, pretty close, TRP (616992)  o estalo e um rolar comprido

As três são de perto. Cada uma vira três distâncias:
- perto (até 30 m): a gravação do estalo em diante, inteira;
- meio (30 a 70 m): mais abafada, com o ataque mais mole e um pouco de eco;
- longe (mais de 70 m): só o corpo depois do estalo, mais lento, só o grave e com mais eco. É o ronco do fundo da
  tempestade.

  python3 -I tools/trovoes.py <pasta dos wav> <saída>
  python3 -I tools/trovoes.py <pasta dos wav> --jogo

Com --jogo, grava em assets/sons `trovao_<distância>_<n>.wav` (mono, 16 bits, 44,1 kHz). Sem, grava na saída um WAV por
distância (os três em fila) e duas cenas de 36 s com o deserto, o vento da tempestade e os raios caindo nas mesmas
horas: `0_tempestade.wav` com os trovões novos e `0_tempestade_antes.wav` com o provisório, para comparar.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vozes_insetos import (TAXA, SONS, ler, gravar, tom, passa_baixa, passa_alta, janela, ganho, nivelar, eco,
                           somar, laco)

BRUTOS = {"t02": "T02_2689_th_loud.wav", "t05": "T05_840628_closeup_strike.wav",
          "t06": "T06_616992_crack_pretty_close.wav"}
# gravação -> (procura o estalo a partir de, s; quanto dura o de perto, s; quanto dura o de longe, s)
TROVOES = [("t02", 0.35, 9.0, 10.0), ("t05", 0.45, 6.0, 7.0), ("t06", 0.85, 11.0, 12.0)]
NIVEL = {"perto": -13.0, "meio": -16.0, "longe": -19.0}  # rms em dB das partes que soam


def estalo(s, de):
    """A amostra em que o estalo começa: a primeira acima de -30 dB depois de `de` s, menos 15 ms."""
    i = int(de * TAXA)
    while i < len(s) and abs(s[i]) < 0.0316:
        i += 1
    return max(0, i - int(0.015 * TAXA))


def trovoes(brutos):
    """distância -> os três trovões."""
    out = {"perto": [], "meio": [], "longe": []}
    for nome, de, dura_perto, dura_longe in TROVOES:
        s = passa_alta(brutos[nome], 25.0)
        i = estalo(s, de)
        perto = janela(s[i:i + int(dura_perto * TAXA)], 0.003, 1.8)
        out["perto"].append(nivelar(perto, NIVEL["perto"]))
        meio = eco(passa_baixa(perto, 1600.0), 0.25, 1.8)
        out["meio"].append(nivelar(janela(meio, 0.05, 1.5), NIVEL["meio"]))
        # de longe: sem o estalo (os agudos não chegam), mais lento e só o grave
        corpo = s[i + int(0.25 * TAXA):i + int(dura_longe * TAXA)]
        longe = eco(passa_baixa(tom(corpo, 0.88), 420.0), 0.4, 2.5, 1.3)
        out["longe"].append(nivelar(janela(longe, 0.5, 2.5), NIVEL["longe"]))
    return out


def jogo(pasta):
    brutos = {k: ler(os.path.join(pasta, v)) for k, v in BRUTOS.items()}
    for d, lista in trovoes(brutos).items():
        for n, s in enumerate(lista):
            gravar(os.path.join(SONS, "trovao_%s_%d.wav" % (d, n + 1)), s)
            print("trovao_%s_%d  %.2f s" % (d, n + 1, len(s) / TAXA))


# a cena: (hora do raio em s, distância em m, qual dos três). Os de perto têm o aviso 1,6 s antes.
RAIOS = [(1.0, 110, 2), (4.2, 85, 0), (7.5, 45, 1), (10.5, 120, 1), (15.0, 6, 0), (19.0, 55, 2), (22.5, 95, 0),
         (27.0, 4, 2), (31.0, 100, 1)]
DURA = 36.0


def db_de(d):
    """O volume no jogo pela distância (o mesmo que o raios.gd vai usar)."""
    if d < 30.0:
        return 0.0
    if d < 70.0:
        return -2.0 - 4.0 * (d - 30.0) / 40.0
    return -6.0 - 8.0 * min(1.0, (d - 70.0) / 90.0)


def fundo():
    """O deserto e o vento da tempestade elétrica."""
    cena = laco(ler(os.path.join(SONS, "amb_deserto_loop.wav")), DURA, -14.0)
    somar(cena, laco(ler(os.path.join(SONS, "vento_loop.wav")), DURA, -15.0), 0.0)
    return cena


def aviso(cena, t):
    solda = ler(os.path.join(SONS, "solda.wav"))
    for k in range(3):
        somar(cena, solda, t - 1.6 + k * 0.45, -9.0)


def cena_nova(tr, saida):
    cena = fundo()
    for t, d, n in RAIOS:
        if d < 30:
            aviso(cena, t)
        qual = "perto" if d < 30 else ("meio" if d < 70 else "longe")
        atraso = d / 343.0 if d >= 25 else 0.0
        somar(cena, tr[qual][n], t + atraso, db_de(d))
    cena = janela(cena[:int(DURA * TAXA)], 0.5, 2.0)
    gravar(os.path.join(saida, "0_tempestade.wav"), nivelar(cena, -18.0, -1.0))


def cena_antes(saida):
    """O provisório de agora: de perto o golpe no chão mais agudo e a explosão a 0,65; de longe a explosão a 0,42–0,55."""
    cena = fundo()
    golpe = ler(os.path.join(SONS, "golpe_chao.wav"))
    explosao = [ler(os.path.join(SONS, "explosao_%d.wav" % k)) for k in (1, 2)]
    for t, d, n in RAIOS:
        if d < 30:
            aviso(cena, t)
        db = 2.0 + (-14.0 - 2.0) * min(1.0, d / 160.0)
        atraso = d / 343.0 if d > 25 else 0.0
        if d < 25:
            somar(cena, tom(golpe, 1.35), t, db - 2.0)
        somar(cena, tom(explosao[n % 2], 0.65 if d < 25 else 0.42 + 0.04 * n), t + atraso, db)
    cena = janela(cena[:int(DURA * TAXA)], 0.5, 2.0)
    gravar(os.path.join(saida, "0_tempestade_antes.wav"), nivelar(cena, -18.0, -1.0))


def main(pasta, saida):
    if saida == "--jogo":
        jogo(pasta)
        return
    os.makedirs(saida, exist_ok=True)
    brutos = {k: ler(os.path.join(pasta, v)) for k, v in BRUTOS.items()}
    tr = trovoes(brutos)
    for k, d in enumerate(("perto", "meio", "longe")):
        fila = []
        t = 0.3
        for s in tr[d]:
            somar(fila, s, t)
            t += len(s) / TAXA + 0.8
        gravar(os.path.join(saida, "%d_%s.wav" % (k + 1, d)), fila)
        print("%-6s %s  (%.1f s)" % (d, "  ".join("%.1f" % (len(s) / TAXA) for s in tr[d]), len(fila) / TAXA))
    cena_nova(tr, saida)
    cena_antes(saida)
    print("cenas  %.0f s" % DURA)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
