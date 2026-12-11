shader_type spatial;
// A saia do degelo da fenda (relatório §251): a pele dos marcos em alta (`marco_alto.gdshader`) com a borda que some
// no chão do Terrain3D em manchas, em vez de acabar numa linha. À parte: o `discard` custa a todos que o têm.
#define SOME_NO_PE
#include "res://scripts/jogo/marco_alto.gdshaderinc"
