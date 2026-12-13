#!/usr/bin/env python3
"""A folha do pé estabilizador (relatório §308): o pé da folha dele ("PÉ ESTABILIZADOR (CONCEITO DE REVISÃO)") no
lugar da sapata de pouso da RECON-02, nas proporções da sonda do refino (tools/sonda_refino.py, `pe_tripe`).

Dois passos:
  /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/folha_sonda_pe.py
      -> tools/capturas/sonda_pe/*.png e medidas.json: o pé de hoje e o pé novo de frente, de lado, em 3/4 e por
         baixo, e a sonda inteira com o pé novo de frente e de lado (sem perspectiva, na escala do json)
  godot --path . -- --foto-sonda --pe --bioma=deserto --semente=12
      -> tools/capturas/sonda_pe/jogo_*.png (a sonda do worktree parada e andando no plano)
  python3 tools/folha_sonda_pe.py  ->  tools/capturas/folhas/folha_sonda_pe.png
O conceito: tools/capturas/conceito/pe_estabilizador.jpg (a folha do pé, se estiver lá) ou pe_conceito.jpg (o
recorte do pé na folha da sonda).
"""
import json
import math
import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
CAP = os.path.join(AQUI, "capturas")
SAIDA = os.path.join(CAP, "sonda_pe")
FOLHAS = os.path.join(CAP, "folhas")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

PE_PX = 880.0  # px por metro nas vistas do pé
PE_QUADRO = (700, 520)
PE_CHAO = 0.86  # nas vistas de pé, o chão fica a esta fração da altura do quadro
SONDA_PX = 190.0
SONDA_QUADRO = (760, 640)

# as vistas do pé (a pata sai para +x; o dedo grande aponta para +x): de onde a câmera olha e o "cima" da foto
VISTAS_PE = (
    ("frente", (1.0, 0.0, 0.0), (0.0, 1.0, 0.0)),
    ("lado", (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)),
    ("quartos", (0.72, 0.42, 0.62), (0.0, 1.0, 0.0)),
    ("baixo", (0.0, -1.0, 0.0), (1.0, 0.0, 0.0)),
)
VISTAS_SONDA = (("frente", (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)), ("lado", (-1.0, 0.0, 0.0), (0.0, 1.0, 0.0)))


# ---------------------------------------------------------------- no Blender


def no_blender():
    import bpy
    from mathutils import Matrix, Vector

    import proposta_sonda as ps
    import recon02 as r
    import sonda_refino as sr

    os.makedirs(SAIDA, exist_ok=True)
    ps.EXPORTANDO = True  # (as peças como vão para o jogo: o relevo de verdade, sem a luz pintada dos desenhos)

    def b(q):  # o modelo (x direita, y cima, z frente) -> Blender (z cima)
        return Vector((q[0], -q[2], q[1]))

    def linear(h):
        def c(v):
            v /= 255.0
            return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
        h = h.lstrip("#")
        return (c(int(h[0:2], 16)), c(int(h[2:4], 16)), c(int(h[4:6], 16)), 1.0)

    def limpar():
        for ob in list(bpy.data.objects):
            if ob.type == "MESH":
                bpy.data.objects.remove(ob, do_unlink=True)
        for m in list(bpy.data.meshes):
            bpy.data.meshes.remove(m)

    mats = {}

    def material(cor):
        if cor not in mats:
            m = bpy.data.materials.new(cor)
            m.diffuse_color = linear(cor)
            mats[cor] = m
        return mats[cor]

    def montar(P):
        por_cor = {}
        for p in P:
            vs, fs = por_cor.setdefault(p.cor, ([], []))
            for f, n in zip(p.faces, p.normais):
                nw = [0.0, 0.0, 0.0]
                for i, a in enumerate(f):
                    c = f[(i + 1) % len(f)]
                    nw[0] += (a[1] - c[1]) * (a[2] + c[2])
                    nw[1] += (a[2] - c[2]) * (a[0] + c[0])
                    nw[2] += (a[0] - c[0]) * (a[1] + c[1])
                ff = list(f) if nw[0] * n[0] + nw[1] * n[1] + nw[2] * n[2] >= 0 else list(reversed(f))
                i0 = len(vs)
                vs.extend(b(q) for q in ff)
                fs.append(list(range(i0, i0 + len(ff))))
        for cor, (vs, fs) in por_cor.items():
            me = bpy.data.meshes.new("m" + cor)
            me.from_pydata(vs, [], fs)
            me.update()
            me.materials.append(material(cor))
            ob = bpy.data.objects.new("o" + cor, me)
            bpy.context.scene.collection.objects.link(ob)

    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.color_type = "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_shadows = False
    sh.show_object_outline = True
    sh.object_outline_color = (0.03, 0.03, 0.04)
    sc.display.light_direction = (-0.35, 0.45, 0.82)
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = 0.85
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = "ORTHO"
    cam = bpy.data.objects.new("cam", cam_d)

    def foto(nome, pts, olha, cima, px, quadro, chao_em=None):
        """Sem perspectiva, `px` por metro, o meio da caixa de `pts` no meio do quadro; com `chao_em` e a câmera de
        pé, o chão (y = 0) fica nessa fração da altura. Devolve onde ficou o chão, em px da foto."""
        if cam.name not in sc.collection.objects:
            sc.collection.objects.link(cam)
        sc.camera = cam
        w = b(olha).normalized()  # da cena para a câmera
        u = b(cima).cross(w).normalized()
        v = w.cross(u)
        us = [b(q).dot(u) for q in pts]
        vs = [b(q).dot(v) for q in pts]
        ws = [b(q).dot(w) for q in pts]
        cu, cv = (min(us) + max(us)) / 2, (min(vs) + max(vs)) / 2
        if chao_em is not None and abs(v.z) > 0.99:
            cv = (chao_em - 0.5) * quadro[1] / px
        o = u * cu + v * cv + w * (max(ws) + 5.0)
        cam.matrix_world = Matrix(((u.x, v.x, w.x, o.x), (u.y, v.y, w.y, o.y), (u.z, v.z, w.z, o.z), (0, 0, 0, 1)))
        cam_d.clip_start, cam_d.clip_end = 0.1, 50.0
        sc.render.resolution_x, sc.render.resolution_y = quadro
        sc.render.resolution_percentage = 100
        cam_d.ortho_scale = max(quadro) / px
        sc.render.filepath = os.path.join(SAIDA, nome + ".png")
        bpy.ops.render.render(write_still=True)
        chao = quadro[1] / 2 + cv * px if abs(v.z) > 0.99 else None
        return {"chao": chao, "larg": (max(us) - min(us)), "alt": (max(vs) - min(vs))}

    def tris(P):
        return sum(len(f) - 2 for p in P for f in p.faces)

    med = {"pe_px": PE_PX, "sonda_px": SONDA_PX}
    for pe in ("sapata", "tripe"):
        sr.PE = pe
        P = sr.uma_pata()
        so_pe = [p for p in P if p.no.startswith("Pe_")]
        pts = [q for p in so_pe for q in p.pts]
        pivo = ps.NOS["Pe_FD"]["pivo"]
        # o pé com o tornozelo: o que é do pé, os amortecedores dele (o pé de hoje) e o tambor do tornozelo
        perto = [p for p in P if p.no.startswith(("Pe_", "Pistao_FD_1", "Pistao_FD_2"))
                 or (p.no.startswith("Tarso_") and math.dist(p.centro, pivo) < 0.14)]
        m = {"tris_pe": tris(so_pe), "tris_pata": tris(P), "pecas_pe": len(so_pe),
             "comprido": max(q[0] for q in pts) - min(q[0] for q in pts),
             "largo": max(q[2] for q in pts) - min(q[2] for q in pts),
             "alto": max(q[1] for q in pts), "tornozelo": pivo[1],
             "frente": max(q[0] for q in pts) - pivo[0], "tras": pivo[0] - min(q[0] for q in pts), "vistas": {}}
        limpar()
        montar(perto)
        # (o quadro no meio do pé com o tornozelo; os amortecedores do pé de hoje saem por cima)
        todos = [q for p in perto if not p.no.startswith("Pistao") for q in p.pts]
        for nome, olha, cima in VISTAS_PE:
            m["vistas"][nome] = foto("pe_%s_%s" % (pe, nome), todos, olha, cima, PE_PX, PE_QUADRO, PE_CHAO)
        med[pe] = m
    sr.PE = "tripe"
    P = sr.nova(r.COMECO)
    limpar()
    montar(P)
    todos = [q for p in P for q in p.pts]
    med["sonda"] = {"tris": tris(P), "vistas": {}}
    for nome, olha, cima in VISTAS_SONDA:
        med["sonda"]["vistas"][nome] = foto("sonda_%s" % nome, todos, olha, cima, SONDA_PX, SONDA_QUADRO)
    with open(os.path.join(SAIDA, "medidas.json"), "w") as arq:
        json.dump(med, arq, indent=1)
    print("FOLHA PE: fotos em", SAIDA)


# ---------------------------------------------------------------- a folha


CSS = """
body { margin: 0; background: #1b1e23; color: #d9dde3; font-family: -apple-system, 'Helvetica Neue', sans-serif; }
.folha { padding: 28px; }
h1 { font-size: 30px; margin: 0 0 4px 0; font-weight: 700; }
.sub { font-size: 16px; color: #9aa3ad; margin-bottom: 16px; line-height: 1.45; max-width: 2300px; }
.linha { display: flex; gap: 12px; margin-bottom: 12px; }
.rot { width: 200px; font-size: 18px; font-weight: 600; padding-top: 10px; flex: none; }
.rot span { display: block; font-size: 14px; font-weight: 400; color: #9aa3ad; margin-top: 6px; line-height: 1.4; }
.q { position: relative; overflow: hidden; border-radius: 6px; background: #262a33; flex: none; }
.q img { position: absolute; left: 0; top: 0; width: 100%; height: 100%; }
.q img.cobre { object-fit: cover; }
.q img.cabe { object-fit: contain; }
.chao { position: absolute; left: 0; right: 0; height: 1px; background: rgba(255,255,255,0.18); }
.regua { position: absolute; left: 14px; bottom: 12px; font-size: 13px; color: #e8a33c; }
.regua div { height: 4px; background: #e8a33c; margin-bottom: 4px; border-radius: 1px; }
.leg { position: absolute; left: 14px; top: 10px; font-size: 14px; color: #c8ced6; }
.cab { display: flex; gap: 12px; margin-bottom: 6px; font-size: 15px; color: #9aa3ad; }
"""


def br(v, casas=0):
    return ("%%.%df" % casas % v).replace(".", ",")


def quadro(img, w, h, leg="", chao=None, regua=None, classe=""):
    extra = ""
    if chao is not None:
        extra += '<div class="chao" style="top:%dpx"></div>' % round(chao)
    if regua:
        extra += '<div class="regua"><div style="width:%dpx"></div>%s</div>' % (round(regua[0]), regua[1])
    if leg:
        extra += '<div class="leg">%s</div>' % leg
    return '<div class="q" style="width:%dpx;height:%dpx"><img class="%s" src="%s">%s</div>' % (w, h, classe, img, extra)


def linha(rotulo, sub, quadros):
    return '<div class="linha"><div class="rot">%s<span>%s</span></div>%s</div>' % (rotulo, sub, "".join(quadros))


def folha():
    with open(os.path.join(SAIDA, "medidas.json")) as arq:
        med = json.load(arq)
    hoje, novo = med["sapata"], med["tripe"]
    k = 0.8  # as vistas do pé entram na folha a 80 %
    w, h = round(PE_QUADRO[0] * k), round(PE_QUADRO[1] * k)
    nomes = (("frente", "De frente"), ("lado", "De lado"), ("quartos", "Em três quartos"), ("baixo", "Por baixo (a frente em cima)"))

    def vistas(pe, m):
        return [quadro(os.path.join(SAIDA, "pe_%s_%s.png" % (pe, v)), w, h, leg=n,
                       chao=m["vistas"][v]["chao"] * k if m["vistas"][v]["chao"] is not None else None,
                       regua=(med["pe_px"] * k * 0.2, "20 cm")) for v, n in nomes]

    def texto(m):
        return ("%s cm de comprido (%s cm para fora do tornozelo e %s cm para trás), %s cm de largo; %s triângulos "
                "no pé, %s na pata inteira" % (br(m["comprido"] * 100), br(m["frente"] * 100), br(m["tras"] * 100),
                                              br(m["largo"] * 100), m["tris_pe"], m["tris_pata"]))
    conceito = os.path.join(CAP, "conceito", "pe_estabilizador.jpg")
    tem = os.path.exists(conceito)
    if not tem:
        conceito = os.path.join(CAP, "conceito", "pe_conceito.jpg")
    largo = 200 + 12 + (w + 12) * 4
    corpo = ['<h1>O pé estabilizador: o pé da folha dele na sonda de hoje</h1><div class="sub">O pé novo é um tripé: '
             'o dedo grande para fora, uma cunha clara em U sobre a sola escura, com a escora grafite por cima; os '
             'dois dedos de trás abertos %s°; o cubo redondo no chão; o braço com a janela até o olho, o gomo do '
             'meio do tambor do tornozelo, que ficou em dois gomos com o anel laranja. O tornozelo não saiu do '
             'lugar (a %s cm do chão) e a pata não mudou: o andar é o mesmo. As vistas do pé estão na mesma '
             'escala (a régua laranja tem 20 cm; a linha fina é o chão).</div>' % (br(130), br(novo["tornozelo"] * 100))]
    if tem:
        corpo.append(linha("A folha dele", "o pé estabilizador (conceito de revisão), só a sapata",
                           [quadro(conceito, round(h * 16 / 9), h, classe="cabe")]))
    else:
        corpo.append(linha("A folha dele", "o recorte do pé na folha da sonda; a folha do pé estabilizador (lado, topo e baixo), "
                           "que ele mandou depois e por onde o pé foi feito, não está em disco",
                           [quadro(conceito, round(h * 300 / 230), h, classe="cabe")]))
    corpo.append(linha("O pé de hoje", "a sapata de pouso da RECON-02, com a dobradiça e os dois amortecedores: "
                       + texto(hoje), vistas("sapata", hoje)))
    corpo.append(linha("O pé novo", "o pé estabilizador, no Blender: " + texto(novo), vistas("tripe", novo)))
    ws, hs = SONDA_QUADRO
    jogo = [("jogo_parada", "No jogo, parada"), ("jogo_andando", "No jogo, andando no plano"),
            ("jogo_pe", "No jogo, o pé de perto")]
    inteira = [quadro(os.path.join(SAIDA, "sonda_%s.png" % v), ws, hs, leg=n, chao=med["sonda"]["vistas"][v]["chao"],
                      regua=(med["sonda_px"], "1 m")) for v, n in (("frente", "De frente"), ("lado", "De lado (a frente à esquerda)"))]
    corpo.append(linha("A sonda inteira", "com o pé novo, como começa, no Blender (%s triângulos)"
                       % ("%d" % med["sonda"]["tris"]), inteira))
    fotos = [quadro(os.path.join(SAIDA, a + ".png"), round(hs * 16 / 9 * 0.62), round(hs * 0.62), leg=n, classe="cobre")
             for a, n in jogo if os.path.exists(os.path.join(SAIDA, a + ".png"))]
    if fotos:
        corpo.append(linha("No jogo", "a sonda do worktree, no deserto", fotos))
    os.makedirs(FOLHAS, exist_ok=True)
    html = os.path.join(SAIDA, "folha_sonda_pe.html")
    png = os.path.join(FOLHAS, "folha_sonda_pe.png")
    with open(html, "w") as arq:
        arq.write('<!doctype html><html><head><meta charset="utf-8"><style>%s</style></head><body>'
                  '<div class="folha">%s</div></body></html>' % (CSS, "\n".join(corpo)))
    alto = 28 * 2 + 110 + (h + 12) * 3 + (hs + 12) + (round(hs * 0.62) + 12 if fotos else 0)
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                    "--allow-file-access-from-files", f"--screenshot={png}", f"--window-size={largo + 56},{alto}",
                    "file://" + html], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("FOLHA", png)


if __name__ == "__main__":
    try:
        import bpy  # noqa: F401
    except ImportError:
        folha()
    else:
        no_blender()
