"""As folhas de cada espécie (relatório §291): de frente, de costas e de lado, sem perspectiva, no tamanho do jogo.

Usa o gerador `tools/aliens_alta.py` como biblioteca (não muda nada nele) e enquadra cada bicho pela caixa dele.
Rodar:
  blender -b --factory-startup -P tools/folha_insetos.py -- corredor cuspidor zumbidor couracado matriz
-> tools/capturas/aliens_alta/folha_<espécie>_{frente,costas,lado}.png e folha_medidas.json (a caixa de cada um, m).
"""
import json
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
_argv = sys.argv
sys.argv = [_argv[0], "--", "biblioteca"]
import aliens_alta as AA  # noqa: E402
sys.argv = _argv

import bpy  # noqa: E402
from mathutils import Vector as V  # noqa: E402

LARG, ALT = 780, 520
FOLGA = 1.12


def caixa_godot(obs):
    """A caixa (mín, máx) dos objetos `obs`, no espaço do Godot (y para cima)."""
    volta = AA.I.G2B_INV
    lo = V((1e9, 1e9, 1e9))
    hi = V((-1e9, -1e9, -1e9))
    for ob in obs:
        for c in ob.bound_box:
            p = volta @ (ob.matrix_world @ V(c))
            lo = V((min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)))
            hi = V((max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)))
    return lo, hi


def folha(esp, medidas):
    sc = AA.cena("deserto")
    sc.cycles.samples = 32
    sc.render.resolution_x, sc.render.resolution_y = LARG, ALT
    sc.render.film_transparent = True
    for o in list(sc.collection.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    sol = next(o for o in sc.collection.objects if o.type == "LIGHT")
    obs, esq, total = AA.construir_foto(esp)
    s = AA.escala_jogo(esp, esq)
    vistos = AA.por(obs, esq, 0.0, 0.0, 0.0, s, boca=0.3, voo=1.2 * s)
    lo, hi = caixa_godot(vistos)
    c = (lo + hi) * 0.5
    d = hi - lo
    medidas[esp] = {"largura": round(d.x, 3), "altura": round(d.y, 3), "comprimento": round(d.z, 3),
                    "chao": round(lo.y, 3), "triangulos": total}
    print("FOLHA %s: %d triângulos vivos, %.2f m de largura, %.2f de altura, %.2f de comprimento" % (
        esp, total, d.x, d.y, d.z))
    for nome, olho, larg in (("frente", V((0.0, 0.0, 1.0)), d.x), ("costas", V((0.0, 0.0, -1.0)), d.x),
                             ("lado", V((1.0, 0.0, 0.0)), d.z)):
        de = c + olho * 30.0
        AA.IA.camera(sc, tuple(de), tuple(c), 50.0)
        luz = (olho + V((0.0, 1.1, 0.0)) + olho.cross(V((0.0, 1.0, 0.0))) * 0.5).normalized()
        sol.rotation_euler = (AA.K.G2B @ luz).to_track_quat("Z", "Y").to_euler()
        sc.camera.data.type = "ORTHO"
        sc.camera.data.ortho_scale = max(larg, d.y * LARG / ALT) * FOLGA
        AA.IA.render(sc, "folha_%s_%s" % (esp, nome))
    for ob in vistos:
        bpy.data.objects.remove(ob)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(AA.SAIDA, exist_ok=True)
    arq = os.path.join(AA.SAIDA, "folha_medidas.json")
    medidas = json.load(open(arq)) if os.path.exists(arq) else {}
    for esp in args:
        folha(esp, medidas)
    json.dump(medidas, open(arq, "w"), indent=1, ensure_ascii=False)
