class_name ChaoAlto
## Feito por tools/chao_alta.py (relatório §244): as camadas do chão de cada bioma, na ordem do Terrain3D
## (0 plano, 1 mancha, 2 cascalho, 3 rocha): [camada, textura de origem, uv_scale (1 / metros)]. As imagens
## em assets/chao/<bioma>/<camada>_albedo.webp e _normal.webp.

const D := {
	"deserto": [["plano", "sand_01", 0.333], ["mancha", "mud_cracked_dry_03", 0.312], ["cascalho", "dry_ground_rocks", 0.200], ["rocha", "tiger_rock", 0.167]],
	"gelo": [["plano", "snow_02", 0.286], ["mancha", "snow_03", 0.333], ["cascalho", "rocks_ground_02", 0.286], ["rocha", "rock_face_04", 0.200]],
	"floresta": [["plano", "forest_ground_04", 0.222], ["mancha", "forest_leaves_04", 0.385], ["cascalho", "roots", 0.333], ["rocha", "mossy_rock", 0.200]],
	"alagado": [["plano", "brown_mud_02", 0.385], ["mancha", "brown_mud_03", 0.385], ["cascalho", "river_small_rocks", 0.250], ["rocha", "rock_ground", 0.286]],
}
