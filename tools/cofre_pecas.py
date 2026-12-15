#!/usr/bin/env python3
"""O cofre do povo antigo (relatório §327) para o `tools/lugares_glb.py`: o chão de cada bioma em volta dele e as
medidas do lugar. O modelo é o em alta (tools/cofre_alta.py, `cofre_alto.glb`): daqui só o `Chao` vai para o
`cofre.glb`, a mancha que tinge o relevo em volta do piso (a areia que o vento juntou, a neve, o musgo, a lama e a
água rasa do alagado).

O desenho tem a frente em +z, como as folhas; o ângulo do vento conta a partir dela.
"""
import math

import rascunhos_biomas as rbio
import rascunhos_lugares as rl

RN, RA, ALTO = 6.5, 14.0, 8.6  # m: a volta do drone (por cima da linha da beira do piso), a área e a altura
PISO_R = 7.0
# de onde o vento traz o chão que cobriu o piso (rad)
VENTO = {"deserto": 2.2, "gelo": 2.5, "floresta": 4.0, "alagado": 0.9}


def _para(bioma, d):
    """O ponto a `d` m do meio, do lado do vento."""
    return (math.sin(VENTO[bioma]) * d, 0.0, math.cos(VENTO[bioma]) * d)


def _chao(bioma):
    if bioma == "deserto":  # a areia mexida em volta e a duna clara que o vento encostou
        return [rl.mancha((0, 0, 0), 12.5, rbio.D["mancha"], sem=3271, vies=-9700.0),
                rl.mancha(_para(bioma, 5.5), 6.5, rbio.D["duna"], sem=3272, vies=-9600.0, y=0.02)]
    if bioma == "gelo":  # o gelo azulado em volta e a neve juntada
        return [rl.mancha((0, 0, 0), 12.5, rbio.G["mancha"], sem=3273, vies=-9700.0),
                rl.mancha(_para(bioma, 5.0), 7.0, rbio.G["neve"], sem=3274, vies=-9600.0, y=0.02)]
    if bioma == "floresta":  # o musgo que veio por cima do piso
        return [rl.mancha((0, 0, 0), 12.0, rbio.F["mancha"], sem=3275, vies=-9700.0),
                rl.mancha(_para(bioma, 4.5), 6.0, rbio.F["musgo"], sem=3276, vies=-9600.0, y=0.02)]
    # o alagado: a água rasa em volta e a ilha de lama em que o piso ficou
    return [rl.mancha((0, 0, 0), 13.0, rbio.A["agua"], sem=3277, vies=-9700.0),
            rl.mancha((0, 0, 0), PISO_R + 1.6, rbio.A["lama"], sem=3278, vies=-9600.0, y=0.02),
            rl.mancha(_para(bioma, 6.5), 3.6, rbio.A["limo"], sem=3279, vies=-9500.0, y=0.03)]


def cofre(bioma):
    """A função do lugar para o `BIOMAS` do `lugares_glb.py`."""
    def fn(estado):
        return _chao(bioma), {"rn": RN, "ra": RA, "c": (0.0, 0.0, 0.0), "alto": ALTO}
    return fn
