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

Depois o usuário mudou a ordem (doc §30): antes da tropa, o acabamento. A Etapa A, a abertura e os planetas, está
feita e falta jogar:
- o jogo abre com a nave na órbita do planeta e o menu (Continuar, Novo jogo, Sair);
- a tela de carga é a descida pela atmosfera;
- cada jogo novo cai num planeta diferente: deserto, floresta, alagado ou gelo;
- o save grava sozinho no começo de cada calma, e a pausa volta à órbita.

A Etapa B, o ambiente (doc §31), também está feita e falta jogar:
- o mapa tem 1 km de lado;
- a borda virou uma serra em volta da base, com a paisagem continuando até o horizonte;
- o chão tem textura;
- há lugares e jazidas novos perto da serra.

A Etapa C, a base bonita (doc §32), também está feita e falta jogar:
- os prédios foram redesenhados, com placas, poeira do planeta e estrago que queima;
- o extrator virou uma sonda de perfuração e os postes têm cabos;
- as jazidas são afloramentos com cristais, que encolhem conforme o metal sai;
- os coletores são robôs de extração de seis rodas, com braço e caçamba.

Depois veio o menu do drone com cartas e miniaturas dos prédios, e a reciclagem (doc §33). A poeira e o vapor da
base passaram a receber a luz da cena: no planeta de chuva eles brilhavam como focos de luz (doc §34). Na §36
veio a bússola no alto da tela (a casa da base, as hordas, os lugares de pesquisa e os coletores apanhando), a
colisão dos prédios e dos coletores feita pelo desenho e a letra do menu maior em tela pequena. Depois vem a
tropa (Etapa 3).

## Rodar

```bash
godot --path .                                # abre na órbita, com o menu (teclado e mouse ou DualSense)
godot --path . -- --direto                    # pula a órbita e joga no relevo de sempre
godot --path . -- --bioma=floresta            # pula a órbita e joga num bioma (deserto, floresta, alagado, gelo)
godot --headless --path . -- --teste-inicio   # o menu, o save e o Continuar: "INICIO OK"
godot --path . -- --foto-orbita               # fotos da abertura e da descida em tools/capturas/
godot --path . -- --foto-mundo --bioma=gelo   # fotos de um bioma em tools/capturas/ (com a serra)
godot --headless --path . -s tools/texturas_chao.gd  # refaz as texturas do chão em assets/chao/
godot --path . -- --rapido                    # calmas e avisos curtos
godot --headless --path . -- --teste-jogo     # bateria de 5 ciclos: "JOGO OK"
godot --headless --path . -- --teste-etapa2   # bateria da Etapa 2: "ETAPA2 OK"
godot --path . -- --foto-etapa2               # fotos da Etapa 2 em tools/capturas/
godot --path . -- --foto-base                 # fotos de perto dos prédios, jazidas e coletores
godot --path . -- --foto-base --bioma=alagado # as mesmas no planeta de chuva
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
- M (Create ou touchpad no controle) abre a visão do drone, onde se constrói pelas cartas de baixo (clique na
  carta, 1-0, - e =, ou L1/R1);
- na visão do drone, X (quadrado) liga a reciclagem: um clique recicla um prédio e arrastar pega uma área (volta
  metade do metal, menos o estrago);
- E (triângulo) usa o prédio perto: a antena, o cilindro de montagem ou a Forja;
- T (seta para a direita) escaneia.

## Documentação

Tudo o que foi decidido, o desenho do jogo e as etapas: [docs/RELATORIO-FINAL.md](docs/RELATORIO-FINAL.md).
