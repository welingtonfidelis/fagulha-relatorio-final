#!/usr/bin/env python3
"""Gerador hard-surface em Blender para a base A3 (assets/base/*.glb).

Substitui os prismas lisos de tools/base_glb.py por modelos industriais/aeroespaciais
alinhados ao nível de detalhe da RECON-02, mantendo exatamente a hierarquia de nós,
marcas e materiais esperados por scripts/jogo/base_nave.gd. As peças (box, cyl, prism...),
os materiais e a exportação são do kit comum, tools/kit_blender.py (docs/PADRAO-MODELOS.md).

Coordenadas de trabalho: Godot (Y cima, -Z frente, +X direita).
Conversão para Blender antes da exportação glTF (export_yup=True):
  G2B: (gx, gy, gz) -> (gx, -gz, gy)

Executar (todos, ou só os nomes dados depois de `--`):
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/base_blender.py
  /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/base_blender.py -- fabrica
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit_blender import *  # noqa: E402,F403 (o kit: peças, materiais e exportação)
import revestimento as RV  # noqa: E402 (o esqueleto por fora: docs/VISUAL-BASE.md §14)

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "assets", "base")

DOBRA_R = 4.4
DOBRA_Y = 11.2
PORTA_PIVO = (0.0, 3.4, -4.3)
ARANHA_K = 2.6
# O berço da sonda fica este tanto mais para a frente da saída do túnel (ele, 2026-12-10, relatório §231): a câmera do
# começo, 8 m atrás e 6 m acima da sonda, ficava em cima do túnel, e a viga do portal escondia a sonda.
AVANCO_BERCO = 8.0


# ==============================================================================
# 1. NAVE-MÃE (nave.glb)
# ==============================================================================

def build_nave(pernas=None, arrancar=()):
    """A nave da base. Para a nave caída (relatório §234–§235, `build_nave_caida`): `pernas`, seis poses (ou None),
    cada uma um dict com `joelho` e `pe` em (raio, altura), `torce_joelho`/`torce_pe` em graus em volta do eixo e
    `quebra` (a perna partida no joelho, sem a parte de baixo); `arrancar`, as faces (k = 0..7, 0 em +Z) sem a chapa
    de fora (fica o miolo escuro e um pedaço torto da chapa, pendurado no alto)."""
    nos = []
    corpo = NoBuilder("Corpo", (0.0, 0.0, 0.0))
    nos.append(corpo)

    o = math.pi / 8.0

    # --- Escudo térmico inferior e baia de propulsão (y = 1.9 .. 3.4)
    prism(corpo, (0.0, 2.15, 0.0), 3.45, 4.30, 1.25, 8, "escuro", fase=o, bevel=0.06)
    prism(corpo, (0.0, 1.95, 0.0), 2.75, 3.35, 0.25, 8, "ouro", fase=o, bevel=0.02)
    prism(corpo, (0.0, 3.25, 0.0), 4.48, 4.55, 0.28, 8, "grafite", fase=o, bevel=0.04)

    # 4 Propulsores vetorizados detalhados
    for k in range(4):
        a = R(45.0 + k * 90.0)
        bx, bz = math.sin(a) * 2.25, math.cos(a) * 2.25
        # Gimbal e turbobomba
        cyl(corpo, (bx, 2.35, bz), (bx, 2.02, bz), 0.42, "grafite", n=14)
        cyl(corpo, (bx, 2.02, bz), (bx, 1.88, bz), 0.48, "laranja", n=14)
        # Sino principal do motor
        cyl(corpo, (bx, 1.90, bz), (bx, 1.15, bz), 0.36, "escuro", r1=0.68, n=16)
        cyl(corpo, (bx, 1.48, bz), (bx, 1.38, bz), 0.56, "metal", r1=0.60, n=16)
        nos.append(NoBuilder("Jato_%d" % k, (bx, 1.15, bz), corpo, vazio=True))

    # --- Corpo principal segmentado: núcleo interno + 8 módulos de baia
    prism(corpo, (0.0, 3.45, 0.0), 4.05, 4.05, 7.55, 8, "escuro", fase=o, bevel=0.03)
    # 8 pilares estruturais entre baias
    for k in range(8):
        a = k * math.pi / 4.0 + o
        px, pz = math.sin(a) * 4.42, math.cos(a) * 4.42
        box(corpo, (px, 7.20, pz), (0.65, 7.55, 0.72), "grafite", bevel=0.04, rot=(0.0, a, 0.0))

    # Painéis de blindagem / tanques / radiadores por face (frente -Z é k=4, yaw=0)
    # Face k=0 está em +Z (costas); face k=4 em -Z (porta/rampa)
    for k in range(8):
        ang = k * math.pi / 4.0
        ca, sa = math.cos(ang), math.sin(ang)
        # Em Godot: frente é -Z -> dir = (sin(ang), 0, cos(ang)), k=4 => ang=pi => (0,0,-1)
        nx, nz = math.sin(ang), math.cos(ang)
        if k in arrancar and k != 4:
            # a chapa arrancada: o miolo à mostra, os tubos rompidos e o pedaço que ficou, torto, no alto
            box(corpo, (nx * 4.12, 6.4, nz * 4.12), (2.3, 5.4, 0.12), "furo", bevel=0.01, rot=(0.0, ang, 0.0))
            box(corpo, (nx * 4.55, 9.35, nz * 4.55), (2.3, 1.5, 0.28), "casco", bevel=0.03, rot=(R(-28.0), ang, R(9.0)))
            for s in (-0.7, 0.5):
                cyl(corpo, (nx * 4.3 + ca * s, 4.0, nz * 4.3 - sa * s), (nx * 4.6 + ca * s, 6.3, nz * 4.7 - sa * s),
                    0.09, "metal", n=8)
            continue
        if k == 4:
            # Frente (-Z): câmara da porta / escotilha
            box(corpo, (0.0, 7.55, -4.42), (3.4, 1.4, 0.45), "casco", bevel=0.04, inset=0.14, inset_area=0.4)
            box(corpo, (0.0, 5.10, -4.18), (2.7, 3.3, 0.32), "furo", bevel=0.02)
            # Moldura chanfrada da porta
            box(corpo, (-1.55, 5.10, -4.35), (0.42, 3.5, 0.36), "grafite", bevel=0.03)
            box(corpo, (1.55, 5.10, -4.35), (0.42, 3.5, 0.36), "grafite", bevel=0.03)
            box(corpo, (0.0, 6.90, -4.38), (3.55, 0.42, 0.40), "laranja", bevel=0.03)
            box(corpo, (0.0, 6.60, -4.45), (2.3, 0.14, 0.12), "luz_fogo", bevel=0.01)
            box(corpo, (0.0, 3.45, -4.38), (3.1, 0.18, 0.32), "listras", bevel=0.02)
        elif k in (2, 6):
            # Laterais (+X e -X): radiadores com aletas e janela da mente
            box(corpo, (nx * 4.28, 6.20, nz * 4.28), (2.5, 4.8, 0.35), "casco", bevel=0.04, rot=(0.0, ang, 0.0), inset=0.18, inset_area=0.6)
            for s in (-0.8, 0.0, 0.8):
                tx, tz = nx * 4.46 + ca * s, nz * 4.46 - sa * s
                box(corpo, (tx, 6.0, tz), (0.14, 3.2, 0.20), "metal", bevel=0.01, rot=(0.0, ang, 0.0))
            box(corpo, (nx * 4.35, 9.75, nz * 4.35), (2.2, 0.50, 0.25), "luz_azul", bevel=0.02, rot=(0.0, ang, 0.0))
        elif k in (1, 3, 5, 7):
            # Diagonais: tanques pressurizados expostos com manta térmica dourada e tubos
            box(corpo, (nx * 4.15, 7.20, nz * 4.15), (2.1, 6.8, 0.22), "grafite", bevel=0.03, rot=(0.0, ang, 0.0))
            for ty in (5.0, 7.6):
                c_tk = (nx * 4.45, ty, nz * 4.45)
                esfera(corpo, c_tk, 0.82, "ouro" if ty < 6.0 else "casco", n=14)
                cyl(corpo, (nx * 4.45, ty - 0.9, nz * 4.45), (nx * 4.45, ty + 0.9, nz * 4.45), 0.14, "metal", n=10)
            # Tubulação vertical lateral
            for s in (-0.65, 0.65):
                p0 = (nx * 4.35 + ca * s, 3.8, nz * 4.35 - sa * s)
                p1 = (nx * 4.35 + ca * s, 10.4, nz * 4.35 - sa * s)
                cyl(corpo, p0, p1, 0.09, "metal", n=8)
        else:
            # Costas (+Z): painel de serviço pesado com grade e acesso
            box(corpo, (nx * 4.32, 7.0, nz * 4.32), (2.7, 6.2, 0.36), "casco", bevel=0.05, rot=(0.0, ang, 0.0), inset=0.2, inset_area=0.6)
            box(corpo, (nx * 4.48, 6.4, nz * 4.48), (1.8, 0.38, 0.18), "laranja", bevel=0.02, rot=(0.0, ang, 0.0))

    # Cintas superiores e faixa da mente
    prism(corpo, (0.0, 8.85, 0.0), 4.62, 4.62, 0.28, 8, "luz_azul", fase=o, bevel=0.01)
    prism(corpo, (0.0, 10.75, 0.0), 4.55, 4.15, 0.75, 8, "casco", fase=o, bevel=0.05)
    prism(corpo, (0.0, 11.45, 0.0), 4.05, 3.50, 0.55, 8, "grafite", fase=o, bevel=0.04)
    prism(corpo, (0.0, 11.00, 0.0), 4.60, 4.60, 0.22, 8, "laranja", fase=o, bevel=0.02)

    # --- 6 Pernas articuladas com pistões hidráulicos e sapatas
    for k in range(6):
        a = R(30.0 + k * 60.0)
        pose = (pernas[k] if pernas else None) or {}
        fx, fz = math.sin(a), math.cos(a)
        aj = a + R(pose.get("torce_joelho", 0.0))
        ap = a + R(pose.get("torce_pe", 0.0))
        lat_x, lat_z = math.cos(aj), -math.sin(aj)
        rj, yj = pose.get("joelho", (6.55, 5.85))
        rp, yp = pose.get("pe", (7.65, 0.35))
        quadril = Vector((fx * 4.25, 5.45, fz * 4.25))
        joelho = Vector((math.sin(aj) * rj, yj, math.cos(aj) * rj))
        pe = Vector((math.sin(ap) * rp, yp, math.cos(ap) * rp))
        ancora = Vector((fx * 4.45, 3.25, fz * 4.45))

        # Suporte do quadril no casco
        box(corpo, quadril, (0.95, 0.90, 0.95), "grafite", bevel=0.04, rot=(0.0, a, 0.0))
        # Braço superior duplo (wishbone)
        for s in (-0.28, 0.28):
            off = Vector((lat_x * s, 0.0, lat_z * s))
            strut(corpo, quadril + off, joelho + off * 0.75, 0.24, 0.28, "grafite", bevel=0.02)
        # Articulação do joelho
        cyl(corpo, joelho - Vector((lat_x * 0.45, 0.0, lat_z * 0.45)), joelho + Vector((lat_x * 0.45, 0.0, lat_z * 0.45)), 0.48, "escuro", n=14)
        cyl(corpo, joelho - Vector((lat_x * 0.48, 0.0, lat_z * 0.48)), joelho + Vector((lat_x * 0.48, 0.0, lat_z * 0.48)), 0.30, "laranja", n=14)
        if pose.get("quebra"):
            # partida no joelho: um toco da perna de baixo e o pistão solto, pendurado
            toco = joelho.lerp(pe, 0.22)
            strut(corpo, joelho, toco, 0.46, 0.46, "casco", bevel=0.04)
            cyl(corpo, ancora, ancora.lerp(toco, 0.6), 0.16, "laranja", n=10)
            continue
        # Perna inferior telescópica
        meio_pe = joelho.lerp(pe, 0.52)
        strut(corpo, joelho, meio_pe, 0.46, 0.46, "casco", bevel=0.04)
        cyl(corpo, meio_pe, pe, 0.22, "metal", r1=0.18, n=12)
        # Pistão amortecedor diagonal (casco -> meia perna)
        mid_pist = ancora.lerp(meio_pe, 0.55)
        cyl(corpo, ancora, mid_pist, 0.16, "laranja", n=10)
        cyl(corpo, mid_pist, meio_pe, 0.10, "metal", n=10)
        # Sapata articulada no chão
        prism(corpo, (pe.x, pe.y - 0.35, pe.z), 1.05, 0.85, 0.24, 8, "escuro", fase=o, bevel=0.03)
        cyl(corpo, (pe.x, 0.22, pe.z), (pe.x, 0.42, pe.z), 0.32, "grafite", n=12)

    nos.append(NoBuilder("Luz_Porta", (0.0, 4.6, -7.0), corpo, vazio=True))
    nos.append(NoBuilder("Saida", (0.0, 0.0, -10.5), corpo, vazio=True))

    # --- 4 Pétalas Solares articuladas (pivô em DOBRA_R, DOBRA_Y; desenhadas abertas)
    for k, ang_deg in enumerate((180, 90, 0, 270)):
        # k=0 em -Z (ang=180 em torno de Y onde 0 é +Z), garantindo todos os 4 lados
        a = R(ang_deg)
        pivo = (math.sin(a) * DOBRA_R, DOBRA_Y, math.cos(a) * DOBRA_R)
        pet = NoBuilder("Petala_%d" % k, pivo, corpo)
        nos.append(pet)

        # Construir no referencial da pétala (+Z local na direção radial fora) e girar por `ang_deg`
        ex, ez = Vector((math.cos(a), 0.0, -math.sin(a))), Vector((math.sin(a), 0.0, math.cos(a)))

        def wp(lx, ly, lz):
            p = Vector((0.0, DOBRA_Y, 0.0)) + ex * lx + Vector((0.0, ly, 0.0)) + ez * (DOBRA_R + lz)
            return p

        # Estrutura de sustentação da pétala (y0=0, y1=-1.5 ao longo de 9.4m de comprimento)
        w0, w1, L_pet, dy_pet = 3.2, 4.2, 9.4, -1.55
        # Moldura externa da pétala (loft chanfrado)
        quad_b = [wp(-w0, -0.26, 0.0), wp(w0, -0.26, 0.0), wp(w1, dy_pet - 0.24, L_pet), wp(-w1, dy_pet - 0.24, L_pet)]
        quad_t = [wp(-w0, 0.0, 0.0), wp(w0, 0.0, 0.0), wp(w1, dy_pet, L_pet), wp(-w1, dy_pet, L_pet)]
        loft_rings(pet, [quad_b, quad_t], "casco", smooth=False, bevel=0.025)

        # Borda laranja aerodinâmica na ponta
        borda_b = [wp(-w1 * 0.99, dy_pet - 0.26, L_pet * 0.94), wp(w1 * 0.99, dy_pet - 0.26, L_pet * 0.94),
                   wp(w1 * 1.01, dy_pet - 0.26, L_pet * 1.01), wp(-w1 * 1.01, dy_pet - 0.26, L_pet * 1.01)]
        borda_t = [wp(-w1 * 0.99, dy_pet + 0.05, L_pet * 0.94), wp(w1 * 0.99, dy_pet + 0.05, L_pet * 0.94),
                   wp(w1 * 1.01, dy_pet + 0.05, L_pet * 1.01), wp(-w1 * 1.01, dy_pet + 0.05, L_pet * 1.01)]
        loft_rings(pet, [borda_b, borda_t], "laranja", smooth=False, bevel=0.015)

        # Sub-painéis solares no topo (3 faixas x 2 colunas)
        for row in range(3):
            t0 = 0.05 + row * 0.295
            t1 = t0 + 0.265
            for col_s in (-1, 1):
                u0 = 0.04 if col_s > 0 else -0.92
                u1 = 0.92 if col_s > 0 else -0.04
                wa0 = w0 + (w1 - w0) * t0
                wa1 = w0 + (w1 - w0) * t1
                ya0, ya1 = dy_pet * t0, dy_pet * t1
                za0, za1 = L_pet * t0, L_pet * t1
                sb = [wp(u0 * wa0, ya0 + 0.01, za0), wp(u1 * wa0, ya0 + 0.01, za0),
                      wp(u1 * wa1, ya1 + 0.01, za1), wp(u0 * wa1, ya1 + 0.01, za1)]
                st_ = [wp(u0 * wa0, ya0 + 0.07, za0), wp(u1 * wa0, ya0 + 0.07, za0),
                       wp(u1 * wa1, ya1 + 0.07, za1), wp(u0 * wa1, ya1 + 0.07, za1)]
                loft_rings(pet, [sb, st_], "solar", smooth=False)

        # Treliça visível por baixo da pétala (muito visível na câmera do jogo!)
        for s in (-0.82, 0.0, 0.82):
            p_a = wp(s * w0, -0.34, 0.25)
            p_b = wp(s * w1, dy_pet - 0.32, L_pet * 0.92)
            strut(pet, p_a, p_b, 0.18, 0.20, "grafite", bevel=0.02)
        for t in (0.33, 0.66):
            wt = w0 + (w1 - w0) * t
            yt = dy_pet * t - 0.33
            zt = L_pet * t
            strut(pet, wp(-wt * 0.85, yt, zt), wp(wt * 0.85, yt, zt), 0.16, 0.18, "grafite", bevel=0.015)
        # Atuadores na dobradiça
        for s in (-1.4, 1.4):
            cyl(pet, wp(s, -0.15, -0.25), wp(s, -0.15, 0.25), 0.20, "laranja", n=10)
            cyl(pet, wp(s, -0.45, 0.1), wp(s, -0.55, 2.2), 0.09, "metal", n=8)

    # --- Rampa articulada (pivô em PORTA_PIVO = (0, 3.4, -4.3), desenhada no chão)
    rampa = NoBuilder("Rampa", PORTA_PIVO, corpo)
    nos.append(rampa)
    # Laje inclinada de (0, 3.4, -4.3) até (0, 0.06, -9.5)
    p_top = Vector((0.0, 3.4, -4.3))
    p_bot = Vector((0.0, 0.08, -9.5))
    r_len = (p_bot - p_top).length
    r_ang = math.atan2(p_top.y - p_bot.y, abs(p_bot.z - p_top.z))
    mid_r = (p_top + p_bot) * 0.5
    box(rampa, mid_r - Vector((0.0, 0.14, 0.0)), (2.85, 0.26, r_len), "grafite", bevel=0.03, rot=(-r_ang, 0.0, 0.0))
    for t in (0.15, 0.35, 0.55, 0.75, 0.90):
        pt_t = p_top.lerp(p_bot, t)
        box(rampa, pt_t + Vector((0.0, 0.02, 0.0)), (2.45, 0.06, 0.18), "laranja", bevel=0.01, rot=(-r_ang, 0.0, 0.0))
    for s in (-1.48, 1.48):
        strut(rampa, p_top + Vector((s, 0.16, 0.0)), p_bot + Vector((s, 0.16, 0.0)), 0.12, 0.16, "laranja", bevel=0.02)
        strut(rampa, p_top + Vector((s, 0.75, -0.3)), p_bot + Vector((s, 0.55, 0.2)), 0.07, 0.07, "metal", bevel=0.01)
        for tt in (0.15, 0.55, 0.92):
            pb = p_top.lerp(p_bot, tt) + Vector((s, 0.0, 0.0))
            cyl(rampa, pb, pb + Vector((0.0, 0.62, 0.0)), 0.045, "grafite", n=8)

    # --- Mastro telescópico em treliça + Antena Parabólica + Farol
    mastro = NoBuilder("Mastro", (0.0, 11.9, 0.0), corpo)
    nos.append(mastro)
    cyl(mastro, (0.0, 10.8, 0.0), (0.0, 12.2, 0.0), 0.75, "grafite", n=12)
    torre_trelica(mastro, (0.0, 11.8, 0.0), (0.0, 20.8, 0.0), 0.34, 9, 0.055, "grafite", "metal")
    for y in (14.4, 17.5, 20.6):
        prism(mastro, (0.0, y, 0.0), 0.60, 0.60, 0.24, 8, "laranja", bevel=0.02)
    # Antena parabólica voltada para cima/lado
    prato_parabolico(mastro, (1.15, 14.3, 0.65), (0.7, 0.65, 0.4), 1.45, 0.42, "casco", "metal")
    strut(mastro, (0.0, 13.7, 0.0), (1.05, 14.2, 0.6), 0.14, 0.14, "grafite")
    # Gaiola e Farol no topo
    prism(mastro, (0.0, 20.9, 0.0), 0.52, 0.42, 0.25, 8, "escuro", bevel=0.02)
    esfera(mastro, (0.0, 21.48, 0.0), 0.38, "luz_fogo", n=14)
    for k in range(4):
        ang_g = k * math.pi * 0.5 + math.pi * 0.25
        gx, gz = math.cos(ang_g) * 0.44, math.sin(ang_g) * 0.44
        cyl(mastro, (gx, 21.1, gz), (gx * 0.7, 21.95, gz * 0.7), 0.03, "grafite", n=6)
    cyl(mastro, (0.0, 21.95, 0.0), (0.0, 22.8, 0.0), 0.035, "metal", r1=0.015, n=8)
    nos.append(NoBuilder("Farol", (0.0, 21.5, 0.0), mastro, vazio=True))

    return nos


# ==============================================================================
# 2. FÁBRICA E BERÇO ABERTO (fabrica.glb)
#    (Em BaseNave: rotacionada 180°, então -Z local aponta para +Z no mundo!)
# ==============================================================================

def build_fabrica():
    nos = []
    raiz = NoBuilder("Fabrica", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # Salão de manufatura atrás do berço (+Z local)
    salao = NoBuilder("Casca_Salao", (0.0, 0.0, 0.0), raiz)
    nos.append(salao)
    sz = 2.2
    # Fundação profunda (-1.2m) + corpo octogonal chanfrado
    prism(salao, (0.0, -1.2, sz), 6.9, 6.2, 5.4, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    prism(salao, (0.0, 4.1, sz), 6.0, 4.4, 1.5, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    # 8 contrafortes externos impressos
    for k in range(8):
        a = k * math.pi / 4.0 + math.pi / 8.0
        if abs(math.sin(a)) < 0.45 and math.cos(a) < 0:
            continue  # deixa frente para o túnel livre
        rx, rz = math.sin(a) * 6.25, sz + math.cos(a) * 6.25
        box(salao, (rx, 1.5, rz), (0.85, 5.4, 1.35), "impresso", bevel=0.04, rot=(0.0, a, 0.0))

    # Dois silos de matéria-prima (pó metálico / regolito sinterizado)
    for idx, (sx, sz_t, ht) in enumerate(((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2))):
        t_no = NoBuilder("Casca_Torre%d" % (idx + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(t_no)
        prism(t_no, (sx, -1.2, sz_t), 1.75, 1.40, ht + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
        for k in range(6):
            a = k * math.pi / 3.0
            box(t_no, (sx + math.cos(a) * 1.45, ht * 0.42, sz_t + math.sin(a) * 1.45),
                (0.28, ht * 0.78, 0.36), "impresso", bevel=0.02, rot=(0.0, -a, 0.0))

    # Túnel de transferência impresso ligando o salão ao berço aberto (-Z)
    vest = NoBuilder("Casca_Vestibulo", (0.0, 0.0, 0.0), raiz)
    nos.append(vest)
    box(vest, (0.0, 1.4, -4.1), (4.8, 5.2, 3.8), "impresso", bevel=0.06)

    # O esqueleto por fora de cada casca (tools/revestimento.py; o jogo o mostra de baixo para cima depois da
    # impressão). A frente do salão fica livre para o túnel; o túnel, aberto para o portal.
    cost = [math.atan2(math.cos(a), math.sin(a)) for a in (k * math.pi / 4.0 + math.pi / 8.0 for k in range(8))]
    v = NoBuilder("Veste_Salao", (0.0, 0.0, 0.0), raiz)
    nos.append(v)
    RV.esqueleto(v, RV.Prisma((0.0, -1.2, sz), 6.9, 6.2, 5.4, 8, math.pi / 8, cost, costela_fora=0.78,
                              livres=((-math.pi / 2.0, 4.2),)))
    RV.esqueleto(v, RV.Prisma((0.0, 4.1, sz), 6.0, 4.4, 1.5, 8, math.pi / 8, [], costela_fora=0.0, telhado=True))
    for idx, (sx, sz_t, ht) in enumerate(((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2))):
        v = NoBuilder("Veste_Torre%d" % (idx + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(v)
        RV.esqueleto(v, RV.Prisma((sx, -1.2, sz_t), 1.75, 1.40, ht + 1.2, 6, math.pi / 6,
                                  [j * math.pi / 3.0 for j in range(6)], costela_fora=0.22))
    v = NoBuilder("Veste_Vestibulo", (0.0, 0.0, 0.0), raiz)
    nos.append(v)
    RV.esqueleto(v, RV.Caixa(2.4, -1.2, 4.0, -6.0, -4.1))

    # Peças industriais da Terra acopladas aos prédios impressos
    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # Domo técnico no teto do salão
    prism(pecas, (0.0, 5.55, sz), 2.7, 2.3, 0.45, 8, "grafite", fase=math.pi / 8, bevel=0.03)
    prism(pecas, (0.0, 5.95, sz), 1.9, 1.6, 0.22, 8, "luz_azul", fase=math.pi / 8)
    # Tanques dourados e coletores no topo dos silos + tubulação descendo até o berço
    for sx, sz_t, ht in ((-4.9, 5.4, 8.6), (4.9, 5.4, 7.2)):
        prism(pecas, (sx, ht, sz_t), 1.55, 1.25, 0.55, 6, "grafite", fase=math.pi / 6, bevel=0.03)
        cyl(pecas, (sx, ht + 0.5, sz_t), (sx, ht + 1.35, sz_t), 0.72, "ouro", n=14)
        cyl(pecas, (sx, ht + 1.35, sz_t), (sx, ht + 1.55, sz_t), 0.55, "laranja", n=14)
        esfera(pecas, (sx, ht + 1.72, sz_t), 0.22, "luz_fogo", n=10)
        # Duto descendo dos silos até uma caixa de junção ao lado do berço
        sign = -1.0 if sx < 0 else 1.0
        cyl(pecas, (sx, ht * 0.6, sz_t - 1.2), (sign * 4.2, 3.2, -3.5), 0.22, "metal", n=10)
        cyl(pecas, (sign * 4.2, 3.2, -3.5), (sign * 4.05, 0.45, -7.85), 0.20, "grafite", n=10)
        box(pecas, (sign * 4.05, 0.35, -7.85), (0.65, 0.70, 0.65), "escuro", bevel=0.03)

    # Portal aberto de saída do túnel para o berço (sem parede preta!)
    z_portal = -6.0
    box(pecas, (-2.35, 2.1, z_portal), (0.65, 4.2, 0.75), "grafite", bevel=0.04)
    box(pecas, (2.35, 2.1, z_portal), (0.65, 4.2, 0.75), "grafite", bevel=0.04)
    box(pecas, (0.0, 4.35, z_portal), (5.5, 0.65, 0.85), "laranja", bevel=0.04)
    box(pecas, (0.0, 3.95, z_portal - 0.38), (3.8, 0.14, 0.12), "luz_azul", bevel=0.01)
    box(pecas, (0.0, 1.9, z_portal + 0.2), (3.6, 3.8, 0.25), "furo", bevel=0.01)

    # --- BERÇO ABERTO DE IMPRESSÃO 3D DA SONDA (em z = -9.4 - AVANCO_BERCO, aberto para -Z!)
    zb = -9.4 - AVANCO_BERCO
    nos.append(NoBuilder("Luz_Porta", (0.0, 3.6, zb + 0.2), pecas, vazio=True))
    berco = NoBuilder("Berco", (0.0, 0.0, zb), raiz)
    nos.append(berco)

    # A passarela do portal até o berço: uma laje rente ao chão com as duas faixas de luz (nada de pé, para não
    # tampar a câmera do começo)
    z0, z1 = z_portal - 0.4, zb + 4.5
    zm, comp = (z0 + z1) * 0.5, z0 - z1
    box(berco, (0.0, 0.03, zm), (3.6, 0.06, comp), "grafite", bevel=0.01)
    for sx in (-1.55, 1.55):
        box(berco, (sx, 0.065, zm), (0.08, 0.02, comp), "luz_azul")

    # Fundação impressa + plataforma rente ao chão (piso interno a ~0.06m para os pés da sonda pisarem certo)
    prism(berco, (0.0, -1.2, zb), 5.1, 4.7, 1.24, 8, "impresso", fase=math.pi / 8, bevel=0.04)
    prism(berco, (0.0, 0.02, zb), 4.45, 4.35, 0.05, 8, "grafite", fase=math.pi / 8, bevel=0.02)
    prism(berco, (0.0, 0.05, zb), 3.85, 3.85, 0.03, 8, "escuro", fase=math.pi / 8)

    # Anel lateral de proteção nas bordas laterais/traseiras (deixando a frente -Z livre)
    for k in range(8):
        ang_b = k * math.pi / 4.0
        if math.cos(ang_b) < -0.5:
            continue
        bx, bz = math.sin(ang_b) * 4.15, zb + math.cos(ang_b) * 4.15
        box(berco, (bx, 0.16, bz), (2.4, 0.22, 0.45), "grafite", bevel=0.03, rot=(0.0, ang_b, 0.0))

    # Faixa de aviso na saída (-Z)
    box(berco, (0.0, 0.06, zb - 4.05), (3.5, 0.04, 0.42), "listras", bevel=0.01)

    # Grade central luminosa + 6 apoios de calibração das patas
    for gz in (-1.8, -0.6, 0.6, 1.8):
        box(berco, (0.0, 0.085, zb + gz), (4.2, 0.025, 0.10), "luz_azul")
    for k in range(6):
        a = R(30.0 + k * 60.0)
        fx, fz = math.sin(a) * 2.55, zb + math.cos(a) * 2.55
        prism(berco, (fx, 0.06, fz), 0.42, 0.36, 0.06, 6, "laranja", bevel=0.01)

    # Sem braços (ele, 2026-12-10, relatório §233): o corpo novo é montado pelos drones da base, que soldam em volta.

    nos.append(NoBuilder("Vaga", (0.0, 0.08, zb), berco, vazio=True))
    return nos


# ==============================================================================
# 3. REFINARIA (refinaria.glb)
# ==============================================================================

def build_refinaria():
    nos = []
    raiz = NoBuilder("Refinaria", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # Torre impressa escalonada com contrafortes verticais
    chamine = NoBuilder("Casca_Chamine", (0.0, 0.0, 0.0), raiz)
    nos.append(chamine)
    prism(chamine, (0.0, -1.2, 0.0), 3.45, 3.05, 4.8, 8, "impresso", fase=math.pi / 8, bevel=0.05)
    prism(chamine, (0.0, 3.5, 0.0), 2.85, 2.05, 7.7, 6, "impresso", fase=math.pi / 6, bevel=0.05)
    for k in range(6):
        a = k * math.pi / 3.0 + math.pi / 6.0
        rx, rz = math.cos(a) * 2.55, math.sin(a) * 2.55
        box(chamine, (rx, 2.8, rz), (0.48, 7.6, 0.72), "impresso", bevel=0.03, rot=(0.0, -a, 0.0))
    # Pedestal impresso do ciclone lateral
    prism(chamine, (2.9, -1.2, 1.4), 1.45, 1.25, 4.2, 6, "impresso", bevel=0.04)

    # O esqueleto por fora (tools/revestimento.py), livre do lado do ciclone, dos radiadores (+Z) e da esteira
    v = NoBuilder("Veste_Chamine", (0.0, 0.0, 0.0), raiz)
    nos.append(v)
    ciclone = math.atan2(1.4, 2.9)
    esteira = math.atan2(-1.2, -1.55)
    RV.esqueleto(v, RV.Prisma((0.0, -1.2, 0.0), 3.45, 3.05, 4.8, 8, math.pi / 8, [], costela_fora=0.05,
                              livres=((ciclone, 4.0),)))
    RV.esqueleto(v, RV.Prisma((0.0, 3.5, 0.0), 2.85, 2.05, 7.7, 6, math.pi / 6,
                              [k * math.pi / 3.0 + math.pi / 6.0 for k in range(6)], costela_fora=0.05,
                              livres=((ciclone, 12.0), (math.pi / 2.0, 6.2), (esteira, 9.0))))

    # Hardware da Terra acoplado à refinaria pronta
    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # Coroa e exaustor treliçado no topo (h = 11.2 .. 12.2)
    prism(pecas, (0.0, 11.05, 0.0), 2.45, 2.45, 0.35, 6, "grafite", fase=math.pi / 6, bevel=0.03)
    prism(pecas, (0.0, 11.38, 0.0), 2.52, 2.52, 0.20, 6, "laranja", fase=math.pi / 6, bevel=0.02)
    for k in range(6):
        a = k * math.pi / 3.0
        px, pz = math.cos(a) * 1.85, math.sin(a) * 1.85
        cyl(pecas, (px, 11.4, pz), (px, 12.3, pz), 0.11, "grafite", n=8)
    prism(pecas, (0.0, 12.15, 0.0), 2.05, 1.75, 0.32, 6, "escuro", fase=math.pi / 6, bevel=0.02)
    # Ciclone separador metálico lateral + tanque dourado + tubulação
    cyl(pecas, (2.9, 3.0, 1.4), (2.9, 7.4, 1.4), 1.05, "casco", r1=1.05, n=16, bevel=0.03)
    cyl(pecas, (2.9, 7.4, 1.4), (2.9, 8.2, 1.4), 1.05, "laranja", r1=0.35, n=16)
    cyl(pecas, (2.9, 5.0, 1.4), (2.9, 6.2, 1.4), 1.10, "ouro", n=16)
    cyl(pecas, (2.9, 8.2, 1.4), (0.8, 9.2, 0.4), 0.24, "metal", n=10)
    # Banco de radiadores frontais
    for rx in (-0.8, 0.0, 0.8):
        box(pecas, (rx, 4.6, 2.85), (0.16, 2.6, 0.45), "metal", bevel=0.01)
    box(pecas, (0.0, 3.1, 3.08), (1.4, 0.16, 0.14), "luz_azul", bevel=0.01)
    nos.append(NoBuilder("Vapor", (0.0, 12.45, 0.0), pecas, vazio=True))

    # Máquinas de entrada (Tremonha + Esteira blindada com minério): sempre visíveis
    maquinas = NoBuilder("Maquinas", (0.0, 0.0, 0.0), raiz)
    nos.append(maquinas)
    tx, tz = -6.0, -4.6  # Tremonha em GLB (era (-6, 0, 4.6) no rascunho)
    # Base e pernas da tremonha
    prism(maquinas, (tx, -1.2, tz), 2.2, 1.9, 1.35, 8, "impresso", bevel=0.04)
    for sx in (-1.35, 1.35):
        for sz in (-1.35, 1.35):
            strut(maquinas, (tx + sx, 0.1, tz + sz), (tx + sx * 0.82, 3.1, tz + sz * 0.82), 0.22, 0.22, "escuro", bevel=0.02)
    # Funil da tremonha com anel aberto, interior escuro e rolos trituradores visíveis
    cyl(maquinas, (tx, 1.4, tz), (tx, 3.45, tz), 0.72, "grafite", r1=2.05, n=8, bevel=0.03, smooth=False)
    for k in range(8):
        a = k * math.pi / 4.0
        ax, az = tx + math.sin(a) * 1.92, tz + math.cos(a) * 1.92
        box(maquinas, (ax, 3.58, az), (1.65, 0.28, 0.32), "laranja", bevel=0.025, rot=(0.0, a, 0.0))
    cyl(maquinas, (tx, 3.10, tz), (tx, 3.52, tz), 1.68, "furo", n=8, smooth=False)
    for off in (-0.42, 0.42):
        cyl(maquinas, (tx - 1.25, 3.54, tz + off), (tx + 1.25, 3.54, tz + off), 0.20, "metal", n=12)
        for rx in (-0.75, -0.25, 0.25, 0.75):
            cyl(maquinas, (tx + rx - 0.06, 3.54, tz + off), (tx + rx + 0.06, 3.54, tz + off), 0.26, "grafite", n=10)
    esfera(maquinas, (tx + 1.85, 3.78, tz + 0.7), 0.14, "luz_fogo", n=8)
    esfera(maquinas, (tx - 1.85, 3.78, tz - 0.7), 0.14, "luz_fogo", n=8)

    # Esteira coberta com arcos e cristais subindo até a refinaria
    a_est = Vector((tx, 2.2, tz))
    b_est = Vector((-1.55, 7.6, -1.2))
    d_est = b_est - a_est
    L_est = d_est.length
    torre_trelica(maquinas, a_est - Vector((0.0, 0.25, 0.0)), b_est - Vector((0.0, 0.25, 0.0)), 0.48, 6, 0.055, "grafite", "escuro")
    strut(maquinas, a_est, b_est, 1.15, 0.28, "grafite", bevel=0.02)
    for s in (-0.58, 0.58):
        strut(maquinas, a_est + Vector((s * 0.6, 0.22, -s * 0.6)), b_est + Vector((s * 0.6, 0.22, -s * 0.6)), 0.10, 0.22, "laranja", bevel=0.01)
    # Pilares de apoio da esteira + arcos protetores + blocos de cristal azul
    for f in (0.28, 0.58):
        p = a_est.lerp(b_est, f)
        strut(maquinas, (p.x, -0.5, p.z), p - Vector((0.0, 0.3, 0.0)), 0.26, 0.26, "escuro", bevel=0.02)
        box(maquinas, p + Vector((0.0, 0.52, 0.0)), (1.28, 0.45, 0.65), "casco", bevel=0.03,
            rot=(0.0, math.atan2(d_est.x, d_est.z), 0.0))
    for f in (0.18, 0.42, 0.68, 0.86):
        p = a_est.lerp(b_est, f) + Vector((0.0, 0.28, 0.0))
        prism(maquinas, p, 0.24, 0.05, 0.42, 5, "cristal", fase=f * 4.0)

    nos.append(NoBuilder("Tremonha", (tx, 0.0, tz), maquinas, vazio=True))
    return nos


# ==============================================================================
# 4. HANGAR DE DRONES ESCALONADO (hangar.glb)
#    (Em BaseNave: rotacionado 180°, então -Z local aponta para +Z no mundo!)
# ==============================================================================

HANGAR_PLATAFORMAS = (
    (0.0, 0.0, 2.55, 6.4),
    (-4.1, -2.5, 2.15, 4.8),
    (-3.7, 2.9, 1.95, 3.4),
)


def build_hangar():
    nos = []
    raiz = NoBuilder("Hangar", (0.0, 0.0, 0.0))
    nos.append(raiz)

    # 3 torres escalonadas baixas/médias impressas em 3D (não competem com o mastro da nave)
    for k, (x, z, r, h) in enumerate(HANGAR_PLATAFORMAS):
        c_no = NoBuilder("Casca_%d" % (k + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(c_no)
        prism(c_no, (x, -1.2, z), r * 1.14, r * 0.92, h + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
        for j in range(6):
            a = j * math.pi / 3.0
            box(c_no, (x + math.cos(a) * r * 0.96, h * 0.45, z + math.sin(a) * r * 0.96),
                (0.32, h * 0.85, 0.44), "impresso", bevel=0.025, rot=(0.0, -a, 0.0))
        # o esqueleto por fora (tools/revestimento.py); a baia de serviço da torre principal fica livre
        v = NoBuilder("Veste_%d" % (k + 1), (0.0, 0.0, 0.0), raiz)
        nos.append(v)
        RV.esqueleto(v, RV.Prisma((x, -1.2, z), r * 1.14, r * 0.92, h + 1.2, 6, math.pi / 6,
                                  [j * math.pi / 3.0 for j in range(6)], costela_fora=0.42,
                                  livres=((-math.pi / 2.0, 3.0),) if k == 0 else ()))

    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)

    # Pontes treliçadas ligando os níveis
    for idx_b in (1, 2):
        x0, z0, _, h0 = HANGAR_PLATAFORMAS[0]
        x1, z1, _, h1 = HANGAR_PLATAFORMAS[idx_b]
        torre_trelica(pecas, (x0, h0 - 1.1, z0), (x1, h1 - 0.7, z1), 0.30, 4, 0.05, "grafite", "metal")

    # 3 Pads de pouso detalhados no topo
    for k, (x, z, r, h) in enumerate(HANGAR_PLATAFORMAS):
        prism(pecas, (x, h, z), r * 1.08, r * 1.02, 0.30, 6, "grafite", fase=math.pi / 6, bevel=0.03)
        prism(pecas, (x, h + 0.28, z), r * 0.88, r * 0.88, 0.08, 6, "escuro", fase=math.pi / 6)
        prism(pecas, (x, h + 0.34, z), r * 0.56, r * 0.56, 0.06, 6, "laranja", fase=math.pi / 6)
        prism(pecas, (x, h + 0.38, z), r * 0.44, r * 0.44, 0.04, 6, "grafite", fase=math.pi / 6)
        for j in range(6):
            a = j * math.pi / 3.0 + math.pi / 6.0
            lx, lz = x + math.cos(a) * r * 0.90, z + math.sin(a) * r * 0.90
            esfera(pecas, (lx, h + 0.38, lz), 0.11, "luz_azul", n=8)
        # Defletor lateral e haste de antena no pad principal
        if k == 0:
            box(pecas, (x + r * 0.86, h * 0.5, z), (0.24, h * 0.55, 0.75), "luz_azul", bevel=0.02)
        nos.append(NoBuilder("Pouso_%d" % (k + 1), (x, h + 0.42, z), pecas, vazio=True))

    # Baia de serviço na base da torre principal (-Z)
    box(pecas, (0.0, 1.35, -2.28), (2.2, 2.7, 0.35), "furo", bevel=0.02)
    box(pecas, (-1.25, 1.35, -2.35), (0.35, 2.8, 0.42), "grafite", bevel=0.03)
    box(pecas, (1.25, 1.35, -2.35), (0.35, 2.8, 0.42), "grafite", bevel=0.03)
    box(pecas, (0.0, 2.85, -2.38), (3.0, 0.36, 0.45), "laranja", bevel=0.03)
    box(pecas, (0.0, 2.52, -2.42), (1.85, 0.11, 0.08), "luz_azul", bevel=0.01)
    nos.append(NoBuilder("Luz_Porta", (0.0, 2.4, -3.8), pecas, vazio=True))
    return nos


# ==============================================================================
# 5. TORRE EXTRA / RELÉ DE EXPANSÃO (extra.glb)
# ==============================================================================

def build_extra():
    nos = []
    raiz = NoBuilder("Extra", (0.0, 0.0, 0.0))
    nos.append(raiz)

    torre = NoBuilder("Casca_Torre", (0.0, 0.0, 0.0), raiz)
    nos.append(torre)
    h = 8.4
    prism(torre, (0.0, -1.2, 0.0), 2.8, 1.85, h + 1.2, 6, "impresso", fase=math.pi / 6, bevel=0.04)
    for k in range(6):
        a = k * math.pi / 3.0
        box(torre, (math.cos(a) * 2.1, h * 0.44, math.sin(a) * 2.1),
            (0.36, h * 0.84, 0.55), "impresso", bevel=0.03, rot=(0.0, -a, 0.0))

    # O esqueleto por fora (tools/revestimento.py; era o andaime das peças até a §250)
    v = NoBuilder("Veste_Torre", (0.0, 0.0, 0.0), raiz)
    nos.append(v)
    RV.esqueleto(v, RV.Prisma((0.0, -1.2, 0.0), 2.8, 1.85, h + 1.2, 6, math.pi / 6,
                              [k * math.pi / 3.0 for k in range(6)], costela_fora=0.35))

    pecas = NoBuilder("Pecas", (0.0, 0.0, 0.0), raiz)
    nos.append(pecas)
    # O relé orbital no topo
    torre_trelica(pecas, (0.0, h, 0.0), (0.0, h + 3.2, 0.0), 0.42, 4, 0.05, "grafite", "metal")
    esfera(pecas, (0.0, h + 3.45, 0.0), 0.26, "luz_azul", n=12)
    return nos


# ==============================================================================
# 6. ARANHA DE OBRA / EXTRATOR AUTÔNOMO (extrator.glb)
#    (Escala ARANHA_K = 2.6; frente -Z; 6 patas compatíveis com BaseNave._patas)
# ==============================================================================

PATAS_EXTRATOR = ((-1, 1), (1, 1), (-1, 0), (1, 0), (-1, -1), (1, -1))  # 0..5 = FE, FD, ME, MD, TE, TD


def build_extrator():
    K = ARANHA_K
    nos = []
    aranha = NoBuilder("Aranha", (0.0, 0.0, 0.0))
    nos.append(aranha)

    # Chassi de carregadeira industrial (distinto da aranha de combate!)
    box(aranha, (0.0, -0.02 * K, 0.0), (0.54 * K, 0.15 * K, 0.74 * K), "grafite", bevel=0.02 * K)
    box(aranha, (0.0, 0.06 * K, -0.02 * K), (0.58 * K, 0.11 * K, 0.72 * K), "casco", bevel=0.025 * K, inset=0.03 * K, inset_area=0.05)
    # Para-choque dianteiro industrial (-Z) com listras de aviso e barra de faróis âmbar
    box(aranha, (0.0, 0.02 * K, -0.39 * K), (0.52 * K, 0.12 * K, 0.08 * K), "listras", bevel=0.015 * K)
    box(aranha, (0.0, 0.08 * K, -0.395 * K), (0.36 * K, 0.045 * K, 0.03 * K), "luz_fogo", bevel=0.005 * K)
    # Pacotes de bateria dourados nas laterais + proteção laranja
    for s in (-1, 1):
        box(aranha, (s * 0.28 * K, 0.04 * K, 0.06 * K), (0.07 * K, 0.10 * K, 0.42 * K), "ouro", bevel=0.01 * K)
        box(aranha, (s * 0.29 * K, 0.095 * K, 0.0), (0.04 * K, 0.028 * K, 0.62 * K), "laranja", bevel=0.006 * K)
        esfera(aranha, (s * 0.18 * K, 0.06 * K, 0.36 * K), 0.025 * K, "luz_fogo", n=8)

    # Caçamba fixa com grade protetora + Carga separada (`Carga`)
    y0 = 0.12 * K
    box(aranha, (0.0, y0 + 0.02 * K, 0.04 * K), (0.46 * K, 0.04 * K, 0.54 * K), "grafite", bevel=0.01 * K)
    for s in (-1, 1):
        box(aranha, (s * 0.22 * K, y0 + 0.09 * K, 0.04 * K), (0.03 * K, 0.14 * K, 0.54 * K), "casco", bevel=0.008 * K)
        box(aranha, (s * 0.22 * K, y0 + 0.17 * K, 0.04 * K), (0.04 * K, 0.024 * K, 0.56 * K), "laranja", bevel=0.005 * K)
    box(aranha, (0.0, y0 + 0.09 * K, 0.30 * K), (0.46 * K, 0.14 * K, 0.03 * K), "casco", bevel=0.008 * K)
    box(aranha, (0.0, y0 + 0.06 * K, -0.22 * K), (0.46 * K, 0.08 * K, 0.03 * K), "casco", bevel=0.008 * K)

    carga = NoBuilder("Carga", (0.0, y0 + 0.03 * K, 0.04 * K), aranha)
    nos.append(carga)
    cristais = (
        (-0.08, -0.04, 0.16, (-0.3, 0.2), 0.055),
        (0.08, -0.06, 0.19, (0.3, -0.1), 0.060),
        (0.00, 0.09, 0.15, (0.1, 0.3), 0.050),
        (-0.11, 0.14, 0.12, (-0.2, 0.2), 0.042),
        (0.11, 0.12, 0.13, (0.3, 0.2), 0.045),
        (0.00, -0.14, 0.11, (0.0, -0.2), 0.040),
    )
    for cx, cz, alt_c, inc, r0 in cristais:
        p0 = Vector((cx * K, y0 + 0.03 * K, (0.04 + cz) * K))
        p1 = p0 + Vector((inc[0] * alt_c * 0.35 * K, alt_c * K, inc[1] * alt_c * 0.35 * K))
        cyl(carga, p0, p1, r0 * K, "cristal", r1=0.008 * K, n=6, smooth=False)

    # Broca frontal giratória (`Broca` gira em torno de Vector3.FORWARD = -Z)
    p_broca = (0.0, -0.045 * K, -0.40 * K)
    box(aranha, (0.0, -0.035 * K, -0.36 * K), (0.14 * K, 0.09 * K, 0.08 * K), "grafite", bevel=0.01 * K)
    broca = NoBuilder("Broca", p_broca, aranha)
    nos.append(broca)
    pb = Vector(p_broca)
    cyl(broca, pb, pb + Vector((0.0, 0.0, -0.04 * K)), 0.055 * K, "grafite", n=14)
    cyl(broca, pb + Vector((0.0, 0.0, -0.04 * K)), pb + Vector((0.0, 0.0, -0.06 * K)), 0.062 * K, "laranja", n=14)
    cyl(broca, pb + Vector((0.0, 0.0, -0.06 * K)), pb + Vector((0.0, 0.0, -0.22 * K)), 0.052 * K, "metal", r1=0.006 * K, n=10)
    for j in range(3):
        a = j * math.tau / 3.0
        q0 = pb + Vector((math.cos(a) * 0.042 * K, math.sin(a) * 0.042 * K, -0.065 * K))
        q1 = pb + Vector((math.cos(a + 1.3) * 0.015 * K, math.sin(a + 1.3) * 0.015 * K, -0.19 * K))
        cyl(broca, q0, q1, 0.010 * K, "escuro", r1=0.004 * K, n=6)

    # 6 Patas articuladas (geometria exata de AranhaGuarda * ARANHA_K)
    # Em Godot: frente = -Z, então fila = +1 é frente -> z = -fila * ...
    for kj, (sx, fila) in enumerate(PATAS_EXTRATOR):
        fz = -fila  # em Godot: frente (0,1) tem z < 0; trás (4,5) tem z > 0
        H = Vector((sx * 0.25 * K, -0.03 * K, fz * 0.21 * K))
        H1 = Vector((sx * 0.29 * K, H.y, H.z))
        Pe = Vector((sx * 0.66 * K, -0.55 * K, fz * 0.40 * K))
        Kn = Vector((sx * 0.43 * K, (H.y + Pe.y) * 0.5 + 0.22 * K, (H.z + Pe.z) * 0.5))

        # Tambor do quadril no chassi
        cyl(aranha, (H.x, -0.09 * K, H.z), (H.x, 0.03 * K, H.z), 0.052 * K, "grafite", n=14)
        cyl(aranha, (H.x, 0.03 * K, H.z), (H.x, 0.045 * K, H.z), 0.042 * K, "laranja", n=14)

        # Coxa: mira de H1 -> Kn com cima = -Z (em Godot)
        rot_coxa = mira_basis(H1, Kn, (0.0, 0.0, -1.0))
        coxa = NoBuilder("Ar_Coxa_%d" % kj, H1, aranha, rot_godot=rot_coxa)
        nos.append(coxa)
        l1 = (Kn - H1).length
        # No espaço local da coxa: segmento vai de (0,0,0) até (0,0,-l1)
        strut(coxa, (0.0, 0.0, 0.0), (0.0, 0.0, -l1), 0.072 * K, 0.086 * K, "casco", bevel=0.012 * K)
        strut(coxa, (0.0, 0.0, -0.06 * K), (0.0, 0.04 * K, -l1 * 0.82), 0.036 * K, 0.036 * K, "laranja", bevel=0.006 * K)
        # Disco do joelho
        cyl(coxa, (0.0, -0.04 * K, -l1), (0.0, 0.04 * K, -l1), 0.042 * K, "grafite", n=14)
        cyl(coxa, (0.0, -0.045 * K, -l1), (0.0, 0.045 * K, -l1), 0.028 * K, "laranja", n=14)

        # Canela: de Kn -> Pe (irmã da coxa, filha direta de Aranha, como em destacavel.py!)
        rot_can = mira_basis(Kn, Pe, (0.0, 0.0, -1.0))
        canela = NoBuilder("Ar_Canela_%d" % kj, Kn, aranha, rot_godot=rot_can)
        nos.append(canela)
        l2 = (Pe - Kn).length
        ponta0 = l2 - 0.09 * K
        cyl(canela, (0.0, 0.0, 0.0), (0.0, 0.0, -ponta0), 0.024 * K, "grafite", n=12)
        strut(canela, (0.0, 0.0, -ponta0 * 0.14), (0.0, 0.0, -ponta0 * 0.72), 0.056 * K, 0.068 * K, "casco", bevel=0.01 * K)
        strut(canela, (0.0, 0.0, -ponta0 * 0.35), (0.0, 0.0, -ponta0 * 0.44), 0.060 * K, 0.072 * K, "laranja", bevel=0.008 * K)
        cyl(canela, (0.0, 0.0, -ponta0), (0.0, 0.0, -l2 - 0.02 * K), 0.030 * K, "metal", r1=0.006 * K, n=12)
        # Marca Ar_Pe_k no fim da canela (local: (0, 0, -l2))
        nos.append(NoBuilder("Ar_Pe_%d" % kj, Pe, canela, vazio=True))

    return nos




MODELOS = (
    ("nave", build_nave),
    ("fabrica", build_fabrica),
    ("refinaria", build_refinaria),
    ("hangar", build_hangar),
    ("extra", build_extra),
    ("extrator", build_extrator),
)


# ==============================================================================
# A NAVE CAÍDA (assets/lugares/nave_caida_<q>.glb; relatório §234–§235)
#    A nave da base que não conseguiu pousar, nas três quedas de tools/nave_caida.py (as poses, os amassados, as
#    peças soltas): já posta no chão, no plano do lugar (o meio em 0), igual nos quatro biomas. Nós: `NaveCaida`
#    (raiz), `Casco` (o corpo, com o que ficou preso nele) e cada peça solta no chão, com o pivô embaixo do meio
#    dela (o jogo assenta cada uma no relevo: `LugaresVisual.deitar`).
# ==============================================================================

import nave_caida as NC  # noqa: E402

PETALA_INCLINA = 9.36  # graus: a pétala aberta desce 1,55 m em 9,4 m; deitada no chão, fica reta
RAMPA_INCLINA = 32.6  # graus: a rampa aberta, do casco ao chão
MASTRO_PARTE = 16.4  # m: a altura onde o mastro partiu


def _m4(linhas, t=(0.0, 0.0, 0.0)):
    return Matrix(((linhas[0][0], linhas[0][1], linhas[0][2], t[0]),
                   (linhas[1][0], linhas[1][1], linhas[1][2], t[1]),
                   (linhas[2][0], linhas[2][1], linhas[2][2], t[2]),
                   (0.0, 0.0, 0.0, 1.0)))


def _gira_em(pivo, eixo, graus):
    """A rotação de `graus` em volta de `eixo` passando por `pivo` (como Basis(eixo, ângulo) do Godot)."""
    p = Vector(pivo)
    return Matrix.Translation(p) @ Matrix.Rotation(R(graus), 4, Vector(eixo).normalized()) @ Matrix.Translation(-p)


def _dobradica(pivo):
    """O eixo da dobradiça de uma pétala (ou da rampa) com o pivô em `pivo`: fechar é girar positivo nele."""
    fora = Vector((pivo[0], 0.0, pivo[2])).normalized()
    return fora.cross(Vector((0.0, 1.0, 0.0)))


def _amassar(bm, amassados, semente):
    """Afunda o casco para dentro em volta de cada (ponto, raio, fundo), com um tremido para parecer chapa torta."""
    import random
    rng = random.Random(semente)
    tremor = [0.7 + 0.6 * rng.random() for _ in range(len(bm.verts))]
    for c, r, fundo in amassados:
        c = Vector(c)
        dentro = Vector((-c.x, 0.0, -c.z))
        if dentro.length < 0.5:
            dentro = Vector((0.0, -1.0 if c.y > 6.0 else 1.0, 0.0))
        dentro.normalize()
        for i, v in enumerate(bm.verts):
            d = (v.co - c).length
            if d < r:
                f = (1.0 - d / r) ** 2
                v.co += dentro * fundo * f * tremor[i]


def _deitar_solta(bm, nome, x, z, rumo, inclina):
    """A peça solta deitada no chão do lugar: reta, o meio em (x, z), girada `rumo` e inclinada `inclina` graus,
    um pouco enterrada. Devolve o pivô (embaixo do meio dela, no chão)."""
    if nome.startswith("Petala"):
        k = int(nome[-1])
        a = R((180, 90, 0, 270)[k])
        pivo = (math.sin(a) * DOBRA_R, DOBRA_Y, math.cos(a) * DOBRA_R)
        bmesh.ops.transform(bm, matrix=_gira_em(pivo, _dobradica(pivo), PETALA_INCLINA), verts=bm.verts)
    elif nome == "Rampa":
        bmesh.ops.transform(bm, matrix=_gira_em(PORTA_PIVO, _dobradica(PORTA_PIVO), RAMPA_INCLINA), verts=bm.verts)
    else:  # o mastro: deitado ao longo de -Z
        bmesh.ops.transform(bm, matrix=Matrix.Rotation(R(-90.0), 4, "X"), verts=bm.verts)
    lo = Vector([min(v.co[i] for v in bm.verts) for i in range(3)])
    hi = Vector([max(v.co[i] for v in bm.verts) for i in range(3)])
    meio = (lo + hi) * 0.5
    bmesh.ops.transform(bm, matrix=Matrix.Translation(-meio), verts=bm.verts)
    M = Matrix.Rotation(R(rumo), 4, "Y") @ Matrix.Rotation(R(inclina), 4, "X")
    bmesh.ops.transform(bm, matrix=M, verts=bm.verts)
    baixo = min(v.co.y for v in bm.verts)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(Vector((x, -baixo - 0.12, z))), verts=bm.verts)
    return (x, 0.0, z)


def _parte(bm, y, fica_baixo):
    """Uma cópia de `bm` cortada na altura `y`: a parte de baixo ou a de cima."""
    c = bm.copy()
    geom = c.verts[:] + c.edges[:] + c.faces[:]
    bmesh.ops.bisect_plane(c, geom=geom, plane_co=(0.0, y, 0.0), plane_no=(0.0, 1.0, 0.0),
                           clear_outer=fica_baixo, clear_inner=not fica_baixo)
    return c


def build_nave_caida(q):
    d = NC.DADOS[q]
    nos = build_nave(d["pernas"], d["arrancar"])
    nos = [n for n in nos if not n.vazio]
    por = {n.nome: n for n in nos}
    # as luzes apagadas
    luzes = {M_IDX[m] for m in MATS if m.startswith("luz")}
    for n in nos:
        for f in n.bm.faces:
            if f.material_index in luzes:
                f.material_index = M_IDX["escuro"]
    corpo = por["Corpo"]
    corpo.nome = "Casco"
    _amassar(corpo.bm, d["amassar"], ord(q))
    raiz = NoBuilder("NaveCaida", (0.0, 0.0, 0.0), vazio=True)
    corpo.pai = raiz
    # o que fica preso, na pose da queda (em volta do pivô, no espaço da nave)
    presos = []
    for k in range(4):
        pet = por["Petala_%d" % k]
        if k in d["petalas"]:
            bmesh.ops.transform(pet.bm, matrix=_gira_em(pet.pivo, _dobradica(pet.pivo), d["petalas"][k]),
                                verts=pet.bm.verts)
            presos.append(pet)
    if d["rampa"] is not None:
        r = por["Rampa"]
        bmesh.ops.transform(r.bm, matrix=_gira_em(r.pivo, _dobradica(r.pivo), d["rampa"]), verts=r.bm.verts)
        presos.append(r)
    if d["mastro"] is not None:
        m = por["Mastro"]
        eixo, graus = d["mastro"]
        bmesh.ops.transform(m.bm, matrix=_gira_em(m.pivo, eixo, graus), verts=m.bm.verts)
        presos.append(m)
    # o casco e o que ficou preso, postos no chão do lugar
    rot, t = NC.transformacao(q)
    M = _m4(rot, t)
    for n in [corpo] + presos:
        bmesh.ops.transform(n.bm, matrix=M, verts=n.bm.verts)
        n.pivo = M @ n.pivo
    out = [raiz, corpo] + presos
    # as peças soltas, deitadas no chão
    for nome, x, z, rumo, inclina in d["soltas"]:
        if nome.startswith("Mastro_"):
            bm = _parte(por["Mastro"].bm, MASTRO_PARTE, nome == "Mastro_baixo")
        else:
            bm = por[nome].bm.copy()
        no = NoBuilder(nome, (0.0, 0.0, 0.0), raiz)
        no.bm.free()
        no.bm = bm
        no.pivo = Vector(_deitar_solta(bm, nome, x, z, rumo, inclina))
        out.append(no)
    # as chapas arrancadas, no chão
    for i, (x, z, rumo, inclina, (lw, la, le)) in enumerate(d["chapas"]):
        no = NoBuilder("Chapa_%d" % i, (x, 0.0, z), raiz)
        y = le * 0.5 + abs(math.sin(R(inclina))) * la * 0.5 - 0.15
        box(no, (x, y, z), (lw, le, la), "casco", bevel=0.03, rot=(R(inclina), R(rumo), 0.0), inset=0.14,
            inset_area=0.6)
        out.append(no)
    for n in nos:
        if n not in out and n.bm is not None:
            n.bm.free()
    return out


CAIDA = tuple(("nave_caida_" + q, (lambda q=q: build_nave_caida(q))) for q in NC.QUEDAS)
SAIDA_LUGARES = os.path.join(RAIZ, "assets", "lugares")


def main():
    so = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for nome, fn in MODELOS:
        if not so or nome in so:
            exportar_modelo(nome, fn, SAIDA)
    for nome, fn in CAIDA:
        if not so or nome in so:
            exportar_modelo(nome, fn, SAIDA_LUGARES)


if __name__ == "__main__":
    main()
