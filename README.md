# Fagulha: Relatório Final

Ação em 3ª pessoa e construção de base num planeta hostil. Um robô-sonda pousa para mapear o planeta e
transmitir para uma futura colônia. Os insetoides de lá existem aos milhões e vêm em hordas. O robô ergue a
base, fabrica coletores e robôs de combate, entra em prédios para ser melhorado e veste armaduras maiores.

Feito na Godot 4.7 com GDScript, sobre a base do [Fagulha](../fagulha). O enxame do
[Outpost 7](../posto-avancado) é portado para C++ (GDExtension).

**Estado:** Etapa 2, o progresso (energia, biomassa, dados e relatórios, o estágio 2 com o couraçado e o
cuspidor, o cilindro de montagem, a Forja e as armas da massa): feita no Mac (doc §27). As Etapas 0, 1 e 2
esperam o PC.

## Rodar

```bash
godot --path .                                # joga (teclado e mouse ou DualSense)
godot --path . -- --rapido                    # calmas e avisos curtos
godot --headless --path . -- --teste-jogo     # bateria de 5 ciclos: "JOGO OK"
godot --headless --path . -- --teste-etapa2   # bateria da Etapa 2: "ETAPA2 OK"
godot --path . -- --foto-etapa2               # fotos da Etapa 2 em tools/capturas/
godot --path . -- --teste                     # a cena de teste do enxame (Etapa 0)
```

Na partida:
- M (Create ou touchpad no controle) abre a visão do drone, onde se constrói;
- E (triângulo) usa o prédio perto: a antena, o cilindro de montagem ou a Forja;
- T (seta para a direita) escaneia.

## Documentação

Tudo o que foi decidido, o desenho do jogo e as etapas: [docs/RELATORIO-FINAL.md](docs/RELATORIO-FINAL.md).
