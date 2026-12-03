# Fagulha: Relatório Final

Ação em 3ª pessoa e construção de base num planeta hostil. Um robô-sonda pousa para mapear o planeta e
transmitir para uma futura colônia. Os insetoides de lá são gigantes e vêm em ondas que cercam a base. O robô ergue a
base, fabrica coletores e robôs de combate, entra em prédios para ser melhorado e veste armaduras maiores.

Feito na Godot 4.7 com GDScript, sobre a base do [Fagulha](../fagulha). O enxame do
[Outpost 7](../posto-avancado) é portado para C++ (GDExtension).

**Estado:** Etapa 2, o progresso, feita no Mac (doc §27). Depois veio a horda nova (doc §28):
- dezenas a centenas de insetos grandes e fortes, com corpos feitos no Blender e patas por IK;
- a horda em ondas, que chegam abertas, esperam fora do alcance das torres e investem juntas;
- o cerco em volta do robô;
- um começo mais apertado.

Depois os corpos foram refeitos (doc §29): patas em lâmina serrilhadas e mais altas que o corpo, o aríete do
couraçado, o saco de artilharia do cuspidor. Vieram também dois comuns para variar a mesma horda: o rastejador,
em matilha, e o ferrão, que pica de longe com a cauda.

As etapas esperam o PC.

## Rodar

```bash
godot --path .                                # joga (teclado e mouse ou DualSense)
godot --path . -- --rapido                    # calmas e avisos curtos
godot --headless --path . -- --teste-jogo     # bateria de 5 ciclos: "JOGO OK"
godot --headless --path . -- --teste-etapa2   # bateria da Etapa 2: "ETAPA2 OK"
godot --path . -- --foto-etapa2               # fotos da Etapa 2 em tools/capturas/
godot --path . -- --foto-jogo                 # a onda parada, a investida e a visão do drone
godot --path . -- --teste                     # a cena de teste do enxame (Etapa 0)
godot --headless --path . -s tools/teste_enxame.gd   # bateria do enxame: "ENXAME OK"
godot --path . -s tools/foto_enxame.gd               # fotos dos insetos, do cerco e da onda
```

Os insetos saem do Blender:

```bash
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/insetos.py -- exportar assets/insetos
```

O enxame é C++ (GDExtension): depois de mexer em `enxame/src/`, compile.

```bash
cd enxame && ../.venv/bin/scons platform=macos arch=arm64 target=template_debug
```

Na partida:
- M (Create ou touchpad no controle) abre a visão do drone, onde se constrói;
- E (triângulo) usa o prédio perto: a antena, o cilindro de montagem ou a Forja;
- T (seta para a direita) escaneia.

## Documentação

Tudo o que foi decidido, o desenho do jogo e as etapas: [docs/RELATORIO-FINAL.md](docs/RELATORIO-FINAL.md).
