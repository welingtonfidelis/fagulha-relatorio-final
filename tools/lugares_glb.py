#!/usr/bin/env python3
"""Os lugares de estudo dos quatro biomas (docs/VISUAL-LUGARES.md §9–§10, passo L2): os modelos do jogo, das mesmas
peças das folhas (tools/rascunhos_biomas.py e tools/rascunhos_lugares.py), pelo exportador da sonda
(tools/recon02_glb.py), sem passar pelo Blender.

Cada lugar vira assets/lugares/<bioma>/<tipo>.glb, desenhado como está antes de ser lido:
- `Modelo`: o que fica de pé. As cores vão nos vértices (a aspereza no alfa), no material `pecas`. O que brilha
  sempre vai em `luz_<cor>`; o que só acende de noite, em `noite_<cor do dia>`; o que deixa ver através (o gelo, o
  vapor, a água clara), em `transl_<cor>`;
- `Chao`: as manchas e os regos do chão (as peças que a folha põe no fundo, `vies` até -9000). Só a face de cima,
  em triângulos de até `CHAO_LADO` m, para o jogo deitar cada vértice no relevo. A cor vai relativa ao chão da folha
  (0,5 é a cor do chão do planeta; mais escuro ou mais claro que ele), e o alfa some na borda (`CHAO_BORDA`): no
  jogo a mancha tinge o chão, sem virar uma chapa. Cada camada da folha (do fundo para cima) em `chao<k>`;
- a marca `Leitura`: o ponto que o drone circula (no pé do marco, não no meio dele).

A sonda morta no pé da nave não vai no arquivo (a RECON-02 inteira tem uns 40 mil triângulos): as medidas guardam
onde ela fica (`morta`: x, z e o rumo), e o jogo põe ali o corpo enferrujado dos destroços (`Destrocos`).

Os materiais levam o que o jogo precisa: `transl_*` com o alfa da folha; `noite_*` com a cor da noite no brilho. O
que a folha só desenha de noite (`grupo` "noite", o vapor do poço) vai em `noturno_*`, que o jogo só mostra no escuro.

As medidas de cada lugar (o raio do drone, o raio da área, a altura) vão em scripts/jogo/lugares_medidas.gd, que o
jogo lê.

O desenho tem a frente em +z; o jogo, em -Z (o exportador espelha).
Saída: assets/lugares/<bioma>/*.glb e scripts/jogo/lugares_medidas.gd. Rodar: python3 tools/lugares_glb.py
"""
import os
import sys

import proposta_sonda as ps
import rascunhos_biomas as rbio
rbio.JOGO = True  # (as esferas pequenas com menos gomos no jogo, relatório §213)
rbio.MARCO_3D = {"deserto", "gelo", "floresta", "alagado"}  # (os marcos refeitos em Blender, relatório §236)
import rascunhos_lugares as rl
rl.JOGO_SEM_REGO[0] = True  # (a boca de magma sem a faixa do chão: a língua de lava, relatório §323)
import recon02_glb as g
import json
import cofre_pecas

SAIDA = os.path.join(g.RAIZ, "assets", "lugares")
MEDIDAS = os.path.join(g.RAIZ, "scripts", "jogo", "lugares_medidas.gd")
CHAO_VIES = -9000.0  # as peças com o vies até aqui são o chão
CHAO_LADO = 2.0  # m: o lado mais comprido dos triângulos do chão
CHAO_Y0, CHAO_CAMADA = 0.02, 0.035  # m: a altura da camada de baixo e a de uma camada para a outra
CHAO_BORDA = 2.0  # m: a largura da borda que some (no máximo; menos nos regos finos)
CHAO_TRANSL = 0.55  # o gelo do chão leva o alfa da folha vezes isto (relatório §212)
CHAO_ESCALA = 12.0  # a cor do chão vai dividida por isto (o `escala` do lugar_chao.gdshader): até 12 vezes o chão
NUVEM = {rl.VAPOR, rl.GAS, rl.FUMO, rl.VAPOR_N, rl.GAS_N, rl.FUMO_N}
# o chão de cada folha (a cor de referência das manchas)
CHAO_FOLHA = {"deserto": rbio.D["chao"], "gelo": rbio.G["chao"], "floresta": rbio.F["chao"], "alagado": rbio.A["chao"]}

# os lugares de cada bioma: os da folha dos biomas (§9) e, para as outras perguntas e os achados de todo planeta, os
# da folha dos três caminhos (§7)
COMUNS = {
    "agua": rl.b_agua, "ar": rl.b_ar, "solo": rl.b_solo, "energia": rl.b_energia, "abrigo": rl.b_abrigo,
    "perigo": rl.b_perigo, "cristal": rl.a_cristal, "pedra": rl.a_pedra,
}
def _naves(fn):
    """A nave de quem veio antes: o enfeite de cada queda (relatório §235), `nave_<q>.glb`; o modelo da nave é o do
    Blender (assets/lugares/nave_caida_<q>.glb). As medidas são as mesmas nas três: vão em `nave`."""
    return {"nave_" + q: (lambda e, q=q: fn(e, q)) for q in "abc"}


BIOMAS = {
    "deserto": {"agua": rbio.d_poco, "abrigo": rbio.d_abrigo, "ossada": rbio.d_ossada, "vidro": rbio.d_vidro,
                "carapaca": rbio.d_carapaca, "colosso": rbio.d_marco, **_naves(rbio.d_nave),
                "cofre": cofre_pecas.cofre("deserto")},
    "gelo": {"energia": rbio.g_energia, "agua": rbio.g_agua, "ossada": rbio.g_ossada, "preso": rbio.g_preso,
             "cascata": rbio.g_cascata, "sob_gelo": rbio.g_marco, **_naves(rbio.g_nave),
             "cofre": cofre_pecas.cofre("gelo")},
    "floresta": {"perigo": rbio.f_perigo, "agua": rbio.f_agua, "ossada": rbio.f_ossada, "resina": rbio.f_resina,
                 "flor": rbio.f_flor, "colmeia": rbio.f_marco, **_naves(rbio.f_nave),
                 "cofre": cofre_pecas.cofre("floresta")},
    "alagado": {"solo": rbio.a_solo, "agua": rbio.a_agua, "ossada": rbio.a_ossada, "ambar": rbio.a_ambar,
                "ovo": rbio.a_ovo, "monolitos": rbio.a_marco, **_naves(rbio.a_nave),
                "cofre": cofre_pecas.cofre("alagado")},
}

# a aspereza pelo que a cor é: o claro do osso e do gelo mais liso, a terra e a rocha ásperas
ASPERO_PADRAO = 0.82


def _aspero(cor):
    r, gg, b = g.rgb(cor)
    claro = (r + gg + b) / 3.0
    azul = b - (r + gg) * 0.5
    if azul > 0.12 and claro > 0.55:  # gelo, neve
        return 0.35
    if claro > 0.7:  # osso
        return 0.6
    return ASPERO_PADRAO


def _transl():
    return set(rl.TRANSP) | set(getattr(rbio, "TRANSP_EXTRA", ()))


def material(p, transl):
    if p.grupo == "noite":
        return "noturno_" + _material(p, transl)
    return _material(p, transl)


def _material(p, transl):
    if p.cor in NUVEM:
        return "nuvem_" + p.cor.lstrip("#").lower()
    if p.cor in transl:
        return "transl_" + p.cor.lstrip("#").lower()
    if p.emite:
        return "luz_" + p.cor.lstrip("#").lower()
    if p.cor in rl.NOITE_COR:
        return "noite_" + p.cor.lstrip("#").lower()
    return "pecas"


_MORTAS = []


def _dividir(t):
    """Um triângulo em triângulos de lado até `CHAO_LADO` (corta o lado mais comprido ao meio)."""
    lados = [sum((t[(i + 1) % 3][k] - t[i][k]) ** 2 for k in (0, 2)) for i in range(3)]
    i = max(range(3), key=lambda k: lados[k])
    if lados[i] <= CHAO_LADO ** 2:
        return [t]
    a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]
    m = tuple((a[k] + b[k]) / 2 for k in range(3))
    return _dividir([a, m, c]) + _dividir([m, b, c])


def _dist_borda(v, poli):
    """A distância de `v` (no plano xz) à borda do polígono `poli`."""
    d = 1e9
    for i, a in enumerate(poli):
        b = poli[(i + 1) % len(poli)]
        ex, ez = b[0] - a[0], b[2] - a[2]
        l2 = ex * ex + ez * ez
        t = 0.0 if l2 < 1e-12 else max(0.0, min(1.0, ((v[0] - a[0]) * ex + (v[2] - a[2]) * ez) / l2))
        px, pz = a[0] + ex * t - v[0], a[2] + ez * t - v[2]
        d = min(d, (px * px + pz * pz) ** 0.5)
    return d


def chao(pecas, ref):
    """As peças do chão como o jogo as deita: a face de cima em triângulos pequenos, cada camada na altura dela, a
    cor relativa ao chão da folha `ref` e o alfa sumindo na borda (`Peca.cores`, por face e por canto). O gelo que se
    vê através (as cores de `_transl`, o lago do marco do gelo) leva o alfa da folha: deixa ver a sombra pintada embaixo
    dele (relatório §212)."""
    camadas = sorted({p.vies for p in pecas})
    rr = g.rgb(ref)
    transl = _transl()
    agua = getattr(rbio, "AGUA", set())
    out = []
    for p in pecas:
        k = camadas.index(p.vies)
        y = CHAO_Y0 + k * CHAO_CAMADA
        c = g.rgb(p.cor)
        # a razão na luz linear, como o shader multiplica (antes era nos valores de tela: o claro saía fraco e o escuro,
        # escuro demais), dividida por `CHAO_ESCALA` (o shader multiplica de volta): o verde-água da nascente precisa de
        # umas 11 vezes o verde do chão roxo da floresta (relatório §213)
        rel = tuple(min(1.0, a / max(b, 1e-4) / CHAO_ESCALA) for a, b in zip(g.linear(c), g.linear(rr)))
        # (no jogo, o sol da neve clareia o gelo: mais ralo que na folha, para a sombra de baixo aparecer de dia)
        opaco = rl.TRANSP.get(p.cor, 0.5) * CHAO_TRANSL if p.cor in transl else 1.0
        tris, polis = [], []
        for f, n in zip(p.faces, p.normais):
            if abs(n[1]) < 0.7 or max(q[1] for q in f) < max(q[1] for q in p.pts) - 1e-4:
                continue  # (só a face de cima)
            for i in range(1, len(f) - 1):
                for t in _dividir([f[0], f[i], f[i + 1]]):
                    tris.append(t)
                    polis.append(f)
        if not tris:
            continue
        # a borda: até `CHAO_BORDA` e até metade do raio de dentro da peça, para o meio ficar cheio (a rachadura fina e
        # o buraco pequeno do lago apareciam fracos com a borda mínima de 25 cm, relatório §212)
        meio = max(_dist_borda(v, f) for t, f in zip(tris, polis) for v in t)
        borda = max(0.02, min(CHAO_BORDA, meio * 0.5))
        q = ps.Peca([[(v[0], y, v[2]) for v in t] for t in tris], p.cor, emite=p.emite, vies=p.vies, contorno=False)
        q.normais = [(0.0, 1.0, 0.0)] * len(q.faces)
        q.cores = [[rel + (opaco * min(1.0, _dist_borda(v, f) / borda),) for v in t] for t, f in zip(tris, polis)]
        q.no = "Chao"
        # (o gelo do chão não acende: na folha ele vai aceso só para a cor ficar chapada)
        q.mat = "chao%d" % k + ("_agua" if p.cor in agua else "") + ("" if p.mat == "pecas" or p.cor in transl
                                                                     else "_" + p.mat)
        out.append(q)
    return out


def malha(no, quinas=False):
    """A `recon02_glb.malha`, com a cor de cada canto quando a peça tem `cores` (o chão). (`quinas`: o da
    `recon02_glb`, que passou a pedir; sem ele, este exportador parava desde o §298)"""
    if not any(hasattr(p, "cores") for p in no.pecas):
        return _malha(no, quinas)
    prims = {}
    for p in no.pecas:
        pr = prims.setdefault(g.material_de(p), {"pos": [], "nor": [], "cor": [], "idx": [], "chave": {}})
        for f, cs in zip(p.faces, p.cores):
            ids = []
            fj = [g.jogo(v) for v in f]
            nw = g.cross(g.sub(fj[1], fj[0]), g.sub(fj[2], fj[0]))
            if nw[1] < 0:  # (virado para cima)
                fj, cs = fj[::-1], cs[::-1]
            for v, c in zip(fj, cs):
                lv = g.mat_t_vec(no.rot, g.sub(v, no.pos))
                ch = (round(lv[0], 5), round(lv[1], 5), round(lv[2], 5), c)
                if ch not in pr["chave"]:
                    pr["chave"][ch] = len(pr["pos"])
                    pr["pos"].append(lv)
                    pr["nor"].append(g.mat_t_vec(no.rot, (0.0, 1.0, 0.0)))
                    pr["cor"].append(c)
                ids.append(pr["chave"][ch])
            if len(set(ids)) == 3:
                pr["idx"] += ids
    return prims


_malha = g.malha


def _sonda_morta(em, yaw, incl=8.0):
    """No lugar de `rl.sonda_morta`: só guarda onde ela fica."""
    _MORTAS.append((em[0], em[2], yaw))
    return []


class Glb(g.Glb):
    cor_sempre = True  # (o chão leva o alfa da borda; o que acende de noite, a cor de dia)

    def material(self, nome, amostra):
        novo = nome not in self.mats
        i = super().material(nome, amostra)
        if novo:
            m = self.g["materials"][i]
            if nome.startswith("transl_") or nome.startswith("nuvem_") or nome.startswith("noturno_nuvem_"):
                m["pbrMetallicRoughness"]["baseColorFactor"][3] = rl.TRANSP.get(amostra.cor, 0.5)
                m["alphaMode"] = "BLEND"
            elif "noite_" in nome:
                m["emissiveFactor"] = list(g.linear(g.rgb(rl.NOITE_COR[amostra.cor])))
        return i


# os lugares de estudo em alta (relatório §241, tools/achados_alta.py): "<bioma>/<tipo>" -> as medidas do modelo novo
# (a leitura `c`, a área `ra` e, se mudaram, `rn` e `alto`) e o que o glb do lugar guarda (`manter`). O modelo vai em
# `<bioma>/<tipo>_alto.glb`, que o jogo põe junto (`alta` nas medidas).
ALTA_JSON = os.path.join(os.path.dirname(os.path.abspath(__file__)), "achados_alta.json")
ALTA = json.load(open(ALTA_JSON)) if os.path.exists(ALTA_JSON) else {}


def _so_o_que_fica(pecas, manter):
    """O lugar em alta: o chão da folha e, do resto, só o que o modelo novo não tem (o vapor e as nuvens, os
    `noturno_*`; com "transl", o que se vê através)."""
    fica = []
    for p in pecas:
        if p.vies <= CHAO_VIES:
            fica.append(p)
        elif "noite" in manter and p.grupo == "noite":
            fica.append(p)
        elif "enfeite" in manter and p.grupo != "queda":  # (a nave, §243: o modelo novo só traz o chão da queda)
            fica.append(p)
        elif "nuvem" in manter and p.cor in NUVEM:
            fica.append(p)
        elif "transl" in manter and p.cor in _transl():
            fica.append(p)
    return fica


def exportar(bioma, tipo, fn, ref):
    ps.NOS.clear()
    ps.MARCAS.clear()
    _MORTAS.clear()
    pecas, m = fn("antes")
    m = dict(m)
    alta = ALTA.get("%s/%s" % (bioma, tipo))
    if alta:
        pecas = _so_o_que_fica(pecas, alta.get("manter", ["noite", "nuvem"]))
        m["c"] = (alta["c"][0], 0.0, alta["c"][1])
        for k in ("ra", "rn", "alto"):
            if k in alta:
                m[k] = alta[k]
        m["alta"] = True
    if _MORTAS:
        x, z, yaw = _MORTAS[0]
        m["morta"] = (x, -z, -yaw)  # no jogo: z espelhado, o giro ao contrário (graus)
    transl = _transl()
    ps.no(None)
    ps.no("Lugar")
    ps.no("Modelo", "Lugar")
    ps.no("Chao", "Lugar")
    for p in pecas:
        p.no = "Chao" if p.vies <= CHAO_VIES else "Modelo"
        p.mat = material(p, transl)
    pecas = [p for p in pecas if p.no == "Modelo"] + chao([p for p in pecas if p.no == "Chao"], ref)
    c = m["c"]
    ps.marca("Leitura", "Lugar", (c[0], 0.0, c[2]))
    raizes, nos = g.montar(pecas)
    gl = Glb()
    pasta = os.path.join(SAIDA, bioma)
    os.makedirs(pasta, exist_ok=True)
    tam = gl.gravar(raizes, os.path.join(pasta, tipo + ".glb"))
    return len(pecas), gl.tris, tam, m


def main():
    ps.EXPORTANDO = True
    g.aspero = _aspero  # (o exportador da sonda puxa a aspereza das cores da prancha dela)
    rl.sonda_morta = _sonda_morta
    g.malha = malha
    so = sys.argv[1:]  # rodar só uns: python3 tools/lugares_glb.py deserto gelo/nave
    medidas = {}
    pior = 0
    for bioma, proprios in BIOMAS.items():
        tipos = dict(COMUNS)
        tipos.update(proprios)
        medidas[bioma] = {}
        for tipo, fn in tipos.items():
            if so and bioma not in so and "%s/%s" % (bioma, tipo) not in so:
                continue
            ref = CHAO_FOLHA[bioma] if tipo in proprios else rl.L["chao"]
            n, tris, tam, m = exportar(bioma, tipo, fn, ref)
            pior = max(pior, tris)
            c = m["c"]
            medidas[bioma]["nave" if tipo.startswith("nave_") else tipo] = {
                "rn": m["rn"], "ra": m["ra"], "alto": m["alto"], "marco": m.get("marco", 0.0), "c": (c[0], -c[2]),
                "morta": m.get("morta"), "afunda": m.get("afunda"), "alta": m.get("alta", False)}
            print("%s/%s.glb: %d peças, %d triângulos, %.0f KB" % (bioma, tipo, n, tris, tam / 1024.0))
    print("o lugar com mais triângulos: %d" % pior)
    if not so:
        gravar_medidas(medidas)


def gravar_medidas(medidas):
    linhas = [
        "class_name LugaresMedidas",
        "## As medidas dos lugares dos biomas, geradas por tools/lugares_glb.py (não editar à mão): o raio que o drone",
        "## circula (`rn`, em volta da marca `Leitura`), o raio da área (`ra`), a altura (`alto`), o tamanho do marco",
        "## (`marco`, 0 nos outros), o ponto da leitura no plano do lugar (`c`, x e z do jogo) e, na nave, a sonda morta",
        "## no pé dela (`morta`: x, z e o rumo em graus) e quanto o casco dela afunda mais no bioma (`afunda`).",
        "",
        "const D := {",
    ]
    for bioma, tipos in medidas.items():
        linhas.append('\t"%s": {' % bioma)
        for tipo, m in tipos.items():
            morta = ', "morta": Vector3(%.2f, %.2f, %.1f)' % m["morta"] if m["morta"] else ""
            if m.get("afunda") is not None:
                morta += ', "afunda": %.2f' % m["afunda"]
            if m.get("alta"):
                morta += ', "alta": true'  # (o modelo em alta `<tipo>_alto.glb`, relatório §241)
            linhas.append('\t\t"%s": {"rn": %.2f, "ra": %.2f, "alto": %.2f, "marco": %.2f, "c": Vector2(%.2f, %.2f)%s},'
                          % (tipo, m["rn"], m["ra"], m["alto"], m["marco"], m["c"][0], m["c"][1], morta))
        linhas.append("\t},")
    linhas.append("}")
    with open(MEDIDAS, "w") as f:
        f.write("\n".join(linhas) + "\n")
    print("medidas em %s" % os.path.relpath(MEDIDAS, g.RAIZ))


if __name__ == "__main__":
    main()
