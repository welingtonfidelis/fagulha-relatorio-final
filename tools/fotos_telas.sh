#!/bin/bash
# Todas as telas do jogo numa pasta (doc §134): a órbita, o novo destino, os ajustes e o pouso (do --foto-orbita e
# do --foto-ajustes, com o prefixo 00_) e as do jogo (do --foto-telas, 01_ em diante), em tools/capturas/telas/,
# e a folha de contato em tools/capturas/telas_folha.png. Rodar da raiz do projeto: bash tools/fotos_telas.sh
set -e
C=tools/capturas
rm -rf $C/telas
godot --path . -- --foto-orbita > /dev/null 2>&1 || true
godot --path . -- --foto-ajustes > /dev/null 2>&1 || true
godot --path . -- --foto-telas 2>&1 | grep -E "FOTO TELAS|SCRIPT ERROR" || true
mkdir -p $C/telas
cp $C/inicio_1_orbita.png $C/telas/00_1_orbita.png
cp $C/inicio_1_destino.png $C/telas/00_2_novo_destino.png
k=3
for a in 1_audio 2_video 3_controle 4_leitura; do
  cp $C/ajustes_${a}_100.png $C/telas/00_${k}_ajustes_${a#*_}.png
  k=$((k + 1))
done
cp $C/inicio_9_pouso.png $C/telas/00_7_pouso.png
python3 tools/folha_telas.py
ls $C/telas | wc -l
