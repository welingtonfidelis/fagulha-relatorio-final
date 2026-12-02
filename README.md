# Fagulha: Relatório Final

Ação em 3ª pessoa e construção de base num planeta hostil. Um robô-sonda pousa para mapear o planeta e
transmitir para uma futura colônia. Os insetoides de lá existem aos milhões e vêm em hordas. O robô ergue a
base, fabrica coletores e robôs de combate, entra em prédios para ser melhorado e veste armaduras maiores.

Feito na Godot 4.7 com GDScript, sobre a base do [Fagulha](../fagulha). O enxame do
[Outpost 7](../posto-avancado) é portado para C++ (GDExtension).

**Estado:** Etapa 1, o ciclo mínimo (base, coletores, três espécies, calma → aviso → horda, visão do drone):
feita no Mac (doc §26). A Etapa 0 (doc §25) e a Etapa 1 esperam o PC.

## Rodar

```bash
godot --path .                                # joga (teclado e mouse ou DualSense)
godot --path . -- --rapido                    # calmas e avisos curtos
godot --headless --path . -- --teste-jogo     # bateria de 5 ciclos: "JOGO OK"
godot --path . -- --teste                     # a cena de teste do enxame (Etapa 0)
```

Na partida, M (Create ou touchpad no controle) abre a visão do drone, onde se constrói.

## Documentação

Tudo o que foi decidido, o desenho do jogo e as etapas: [docs/RELATORIO-FINAL.md](docs/RELATORIO-FINAL.md).
