shader_type spatial;
// Os marcos em alta (relatório §238–§239): o modelo denso do Blender (tools/ossada_alta.py, tools/kit_alta.py) vestido
// com texturas de foto (CC0, assets/lugares/texturas), projetadas pelos três eixos no espaço do modelo, sem UV, como a
// caixa do Blender que fez a folha. Cada pele (scripts/jogo/peles_alto.gd) junta quatro texturas; a cor dos vértices
// traz as máscaras feitas no Blender:
//   R: a mistura das duas do corpo (a `b` onde o ruído grande sobe);
//   G: a terceira, as manchas (o osso encardido, o musgo, o limo, a geada);
//   B: a oclusão (a sombra de contato);
//   A: a do pé (a areia, a lama, a neve), na cor do chão do planeta.
// Cada textura é tingida pela cor do jogo: o brilho dela dividido pela média (o desenho em volta de 1) vezes a cor.
#include "res://scripts/jogo/marco_alto.gdshaderinc"
