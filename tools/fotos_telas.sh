#!/bin/bash
# Todas as telas do jogo numa pasta (a fase visual dos menus e do HUD, docs/VISUAL-HUD.md), em tools/capturas/telas/:
# - menu_NN: a órbita, o jogo novo, os ajustes (uma foto por aba) e o arquivo da Terra (vazio e cheio), dos bots
#   --foto-orbita, --foto-ajustes e --foto-arquivo;
# - descida_NN: a descida (a tela de carga) e o pouso, do --foto-orbita;
# - jogo_NN e hud_NN: as telas de dentro do jogo e os recortes de cada parte do HUD, do --foto-sonda --telas;
# - fundo_calma, fundo_luta e fundo_oficina (com oficina.json): as fotos sem o HUD dos rascunhos 2D
#   (tools/rascunhos_hud.py e tools/rascunhos_hud2.py), do --telas e do --oficina;
# - oficina_<id>: o menu do conserto e das melhorias com cada escolhida (VISUAL-HUD §8), do --menu.
# E a folha de contato em tools/capturas/telas_folha.png (tools/folha_telas.py).
# Rodar da raiz do projeto: bash tools/fotos_telas.sh
set -e
C=tools/capturas
T=$C/telas
rm -rf $T
mkdir -p $T
godot --path . -- --foto-orbita > /dev/null 2>&1 || true
godot --path . -- --foto-ajustes > /dev/null 2>&1 || true
godot --path . -- --foto-arquivo > /dev/null 2>&1 || true
godot --path . -- --foto-sonda --telas 2>&1 | grep -E "SONDA TELAS|SCRIPT ERROR" || true
godot --path . -- --foto-sonda --oficina --bioma=deserto 2>&1 | grep -E "SONDA OFICINA OK|SCRIPT ERROR" || true
godot --path . -- --foto-sonda --menu --bioma=deserto 2>&1 | grep -E "SONDA MENU|SCRIPT ERROR" || true
cp $C/inicio_1_orbita.png $T/menu_01_orbita.png
cp $C/inicio_1_destino.png $T/menu_02_jogo_novo.png
k=3
for a in 1_audio 2_video 3_controle 4_leitura; do
  cp $C/ajustes_${a}_100.png $T/menu_0${k}_ajustes_${a#*_}.png
  k=$((k + 1))
done
cp $C/arquivo_1_vazio.png $T/menu_07_arquivo_vazio.png
cp $C/arquivo_2_cheio.png $T/menu_08_arquivo_cheio.png
k=1
for a in 2_solta 3_mergulho 4_brasa 5_ar 6_nuvens 7_chao 8_retro 9_pouso; do
  cp $C/inicio_${a}.png $T/descida_0${k}_${a#*_}.png
  k=$((k + 1))
done
python3 tools/folha_telas.py
ls $T | wc -l
