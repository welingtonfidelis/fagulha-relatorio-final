class_name PelesInsetos
## A pele dos insetos por bioma (relatório §257), gerada por tools/aliens_alta.py -- pele (não editar à mão):
## o pacote de cada bioma (assets/insetos/pele/<bioma>_cor.png e _rel.png), o brilho médio de cada canal (para
## tingir sem mudar o brilho), as cores e os contrastes. O `inseto_corpo.gdshader` (o tipo 3) faz a conta.

const LADRILHO := 1.250  # metros do esqueleto por ladrilho do pacote
const CONTRASTE := Vector4(1.30, 1.60, 1.10, 1.10)
const ASPERO := 0.80
const D := {
	"deserto": {"media": Vector4(0.2061, 0.3442, 0.5566, 0.5471), "cor_a": Color("1c0a08"), "cor_b": Color("3c1a12"), "cor_c": Color("b8935e"), "cor_pe": Color("ece2c8")},
	"gelo": {"media": Vector4(0.2061, 0.2898, 0.6481, 0.5471), "cor_a": Color("1c1824"), "cor_b": Color("46526a"), "cor_c": Color("e9eff6"), "cor_pe": Color("eef1f2")},
	"floresta": {"media": Vector4(0.2061, 0.2281, 0.4139, 0.5471), "cor_a": Color("1e1022"), "cor_b": Color("3e2a4a"), "cor_c": Color("52713d"), "cor_pe": Color("ddd6bc")},
	"alagado": {"media": Vector4(0.2061, 0.3442, 0.3410, 0.5471), "cor_a": Color("24140f"), "cor_b": Color("454026"), "cor_c": Color("5e4c31"), "cor_pe": Color("d7cdaf")},
}
