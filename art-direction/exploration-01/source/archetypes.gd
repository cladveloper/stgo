extends RefCounted
## Arquetipos de prueba (NO son los personajes definitivos). Se describen de
## forma semántica: especie, altura, complexión, vestuario, ojos y objeto.
## Cada estilo los interpreta con su propia gramática (styles.gd).

const ARCHETYPES := [
	{
		"id": "flaco", "name": "Hombre alto y muy flaco",
		"species": "human", "height": 2.0, "build": 0.0, "eyes": 2,
		"top": "hoodie", "bottom": "jeans", "shoes": "sneakers", "hair": "beanie", "prop": "",
		"palette": {"skin": "#c98e62", "top": "#d9a23a", "bottom": "#2f3440", "shoes": "#eeeeea",
			"hair": "#2a2320", "accent": "#c0392b"},
	},
	{
		"id": "bajita", "name": "Mujer bajita con chaqueta de cuero y bototos",
		"species": "human", "height": 1.5, "build": 0.45, "eyes": 2,
		"top": "leather", "bottom": "jeans", "shoes": "boots", "hair": "bob", "prop": "",
		"palette": {"skin": "#e9b896", "top": "#2b2220", "bottom": "#3a4f7a", "shoes": "#3a2a1f",
			"hair": "#7a2e1d", "accent": "#d8d2c4"},
	},
	{
		"id": "rana", "name": "Rana oficinista con maletín",
		"species": "frog", "height": 1.55, "build": 0.65, "eyes": 2,
		"top": "shirt_tie", "bottom": "pants", "shoes": "shoes", "hair": "", "prop": "briefcase",
		"palette": {"skin": "#6fa04a", "top": "#f2efe6", "bottom": "#3b3f4a", "shoes": "#1f1c1c",
			"hair": "#3f6a2a", "accent": "#b03a3a"},
	},
	{
		"id": "mago", "name": "Mago de un solo ojo",
		"species": "mage", "height": 1.7, "build": 0.35, "eyes": 1,
		"top": "robe", "bottom": "robe", "shoes": "shoes", "hair": "beard", "prop": "staff",
		"palette": {"skin": "#8e8ac9", "top": "#3d2f6e", "bottom": "#3d2f6e", "shoes": "#2a1f3d",
			"hair": "#e8e4f0", "accent": "#66e0ff"},
	},
	{
		"id": "ciclope", "name": "Cíclope gigante",
		"species": "cyclops", "height": 3.2, "build": 1.0, "eyes": 1,
		"top": "bare", "bottom": "overalls", "shoes": "bare", "hair": "", "prop": "",
		"palette": {"skin": "#b9a07a", "top": "#b9a07a", "bottom": "#4a6a8a", "shoes": "#8d7a5c",
			"hair": "#5a4632", "accent": "#e8e0c8"},
	},
]
