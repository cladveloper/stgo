extends RefCounted
## Catálogo de personajes: una FICHA por personaje o variante. Los generadores de
## asset-library/characters/* solo llaman a `CK.build(ficha)`. Para un personaje
## nuevo o una variante: agregar una ficha aquí (ver docs/CHARACTER_PIPELINE.md).
## Las fichas traducen las referencias de `referencias/personajes/` al lenguaje
## visual del juego; no las copian.

# --- Protagonistas -------------------------------------------------------------

const BERNARDO := {"name": "Bernardo", "scale": 0.775, "skin": "#e0b093", "build": {"girth": 0.95, "legs": 0.9, "arms": 0.94},
	"head": {"lid": 0.42, "brow": -8.0, "mouth": "smirk", "glasses": "sun", "glasses_color": "#1a1a1e",
		"hair": {"style": "quiff", "color": "#141216"}},
	"top": {"type": "track", "color": "#1c1c21", "stripes": 2, "stripe_color": "#ecebe4"},
	"bottom": {"type": "shorts", "color": "#2a2a2f", "fit": "wide", "length": 0.4},
	"shoes": {"type": "sneaker", "color": "#1e1e22", "sole": "#ecebe4", "accent": "#ecebe4", "toe": "#ecebe4",
		"socks": "#efeee8", "sock_height": 0.3},
	"extras": ["wallet_chain"]}

const ELOISA := {"name": "Eloisa", "scale": 0.72, "skin": "#eec6aa", "build": {"girth": 0.88, "legs": 0.88, "arms": 0.88, "shoulders": 0.94},
	"head": {"lid": 0.25, "brow": 4.0, "mouth": "smirk", "liner": true, "earrings": true,
		"hair": {"style": "flow", "color": "#7a4632"}},
	"top": {"type": "tube", "color": "#f1efe9"},
	"bottom": {"type": "mini", "color": "#f1efe9", "flare": 1.06},
	"shoes": {"type": "combat", "color": "#1f1e22", "sole": "#2c2a2a", "accent": "#b9bcc3"}, "extras": ["ring_belt"]}

# --- Personajes de Santiago ----------------------------------------------------

# Roberto: el metalero desocupado de 19 años. Afro enorme, ojos saltones de
# caricatura, narigón, barba de puntos colorina; polerón gris, jeans azules.
const ROBERTO := {"name": "Roberto", "scale": 0.74, "skin": "#f2cba8", "build": {"girth": 0.92, "legs": 0.92, "arms": 0.92, "shoulders": 0.92},
	"head": {"lid": 0.0, "brow": -4.0, "mouth": "flat", "eyes": "#141216", "iris": 0.55, "nose": 2.1,
		"hair": {"style": "afro", "color": "#141216"}, "beard": {"style": "stubble", "color": "#c8643a"}},
	"top": {"type": "sweater", "color": "#46464c"},
	"bottom": {"type": "pants", "color": "#1f2a78"},
	"shoes": {"type": "sneaker", "color": "#1e1e22", "sole": "#ecebe4", "accent": "#ecebe4"}}

# Gabriel: el presidente joven. Barba cerrada, pelo revuelto, camisa azul
# arremangada que deja ver el tatuaje del antebrazo; serio, de brazos firmes. 1,71 m.
const GABRIEL := {"name": "Gabriel", "scale": 0.76, "skin": "#e4b994", "build": {"girth": 1.02, "belly": 0.02, "shoulders": 1.04},
	"head": {"lid": 0.2, "brow": 4.0, "mouth": "flat", "hair": {"style": "side", "color": "#2a1d16"}, "beard": {"style": "full", "color": "#1e1612"}},
	"top": {"type": "shirt", "color": "#26304a", "sleeve": "rolled", "tucked": false, "hem": 0.86},
	"bottom": {"type": "pants", "color": "#1f2230"},
	"shoes": {"type": "dress", "color": "#2a2420", "sole": "#17120e"}, "extras": ["tattoo"]}

# Sebastián: el empresario. Pelo canoso con partidura, sonrisa amplia, camisa
# blanca sin corbata, pantalón azul marino con cinturón y reloj. 1,66 m.
const SEBASTIAN := {"name": "Sebastian", "scale": 0.74, "skin": "#e6b898", "build": {"girth": 0.94},
	"head": {"lid": 0.22, "brow": -10.0, "mouth": "grin", "age": 0.75, "hair": {"style": "side", "color": "#cfccc6"}},
	"top": {"type": "shirt", "color": "#f2f1ec"},
	"bottom": {"type": "pants", "color": "#1f2638", "belt": "#17171a"},
	"shoes": {"type": "dress", "color": "#141416", "sole": "#0c0c0e"}, "extras": ["watch"]}

# Michelle: la doctora. Pelo corto rubio cobrizo, lentes finos, sonrisa
# cálida; chaqueta azul de cuello cerrado y collar de perlas. 1,56 m.
const MICHELLE := {"name": "Michelle", "scale": 0.69, "skin": "#ecc3a4",
	"build": {"girth": 1.04, "belly": 0.03, "hips": 1.08, "shoulders": 0.94, "legs": 0.92, "arms": 0.94},
	"head": {"lid": 0.2, "brow": -4.0, "mouth": "smile", "age": 0.55, "glasses": "rect", "glasses_color": "#a08462",
		"hair": {"style": "side", "color": "#b9865a", "low": 1.6, "open": 1.3}},
	"top": {"type": "jacket", "color": "#24305a", "inner": "#1c2648", "lapels": false, "hem": 0.84},
	"bottom": {"type": "pants", "color": "#1f2640"},
	"shoes": {"type": "flat", "color": "#17171a"}, "extras": ["pearls"]}

# Salvador: el compañero presidente, el mayor de todos. Lentes gruesos de marco
# negro, bigote entrecano, canas en las sienes, arrugas; terno oscuro cerrado,
# corbata burdeo y banda presidencial. 1,70 m.
const SALVADOR := {"name": "Salvador", "scale": 0.74, "skin": "#d9a684", "build": {"girth": 1.08, "belly": 0.07, "shoulders": 1.04},
	"head": {"lid": 0.38, "brow": -4.0, "mouth": "flat", "age": 0.85, "eyes": "#2a1c14", "glasses": "thick", "glasses_color": "#141216",
		"hair": {"style": "slick", "color": "#1e1a18", "temples": "#8d8882"}, "beard": {"style": "mustache", "color": "#4a4440"}},
	"top": {"type": "suit", "color": "#262a33", "inner": "#f2f0ea", "tie": "#6e2230", "closed": true},
	"bottom": {"type": "pants", "color": "#262a33"},
	"shoes": {"type": "dress", "color": "#141416", "sole": "#0c0c0e"}, "extras": ["sash"]}

# --- Ranas oficinistas: 0–4 hombres, 5–9 mujeres -------------------------------------

const FROGS := [
	# 0 · El jefe de sección: rechoncho, camisa celeste arremangada, carpeta naranja.
	{"name": "RanaJefeSeccion", "species": "frog", "scale": 0.78, "skin": "#6fa84a", "skin2": "#c9d98a", "build": {"girth": 1.14, "belly": 0.08, "legs": 1.05},
		"head": {"lid": 0.22, "mouth": "smile"}, "top": {"type": "shirt", "color": "#c9dbef", "sleeve": "rolled", "tie": "#34466a"},
		"bottom": {"type": "pants", "color": "#7a5232", "belt": "#4a2e1c"}, "shoes": {"type": "dress", "color": "#6a3a22", "sole": "#3a2214"},
		"props": [{"type": "folder", "hand": "L"}]},
	# 1 · El trasnochado: verde oliva, camisa arrugada afuera, corbata suelta, café.
	{"name": "RanaTrasnochado", "species": "frog", "scale": 0.76, "skin": "#8a9a4a", "skin2": "#c4c48a", "build": {"girth": 0.96},
		"head": {"lid": 0.62, "mouth": "frown"}, "top": {"type": "shirt", "color": "#c9c7c1", "sleeve": "rolled", "tucked": false, "hem": 0.84, "tie": "#4a4c50"},
		"bottom": {"type": "pants", "color": "#2f302f"}, "shoes": {"type": "dress", "color": "#3a2e26", "sole": "#1f1814"}, "props": ["coffee"]},
	# 2 · El practicante: chico, manga corta, mochila y portapapeles.
	{"name": "RanaPracticante", "species": "frog", "scale": 0.66, "skin": "#7cc04a", "skin2": "#d2ea94", "build": {"girth": 0.9, "legs": 0.92, "arms": 0.92},
		"head": {"lid": 0.0, "pupil": "round", "mouth": "smile", "scale": 1.2},
		"top": {"type": "shirt", "color": "#f0eee6", "sleeve": "short", "tucked": false, "hem": 0.86, "tie": "#2c2c30"},
		"bottom": {"type": "pants", "color": "#c9b48a", "cuffs": true}, "shoes": {"type": "sneaker", "color": "#4a4a50", "sole": "#ecebe4"},
		"props": [{"type": "clipboard", "hand": "L"}], "extras": ["backpack"]},
	# 3 · El gerente: alto, terno azul marino, lentes y maletín.
	{"name": "RanaGerente", "species": "frog", "scale": 0.82, "skin": "#4f9a50", "skin2": "#a9d29a", "build": {"girth": 0.98, "shoulders": 1.05},
		"head": {"lid": 0.3, "mouth": "flat", "glasses": "rect"}, "top": {"type": "suit", "color": "#262d3e", "inner": "#f2f0ea", "tie": "#5a2e22"},
		"bottom": {"type": "pants", "color": "#262d3e"}, "shoes": {"type": "dress", "color": "#17171a", "sole": "#0e0e10"}, "props": ["briefcase"]},
	# 4 · El abuelo: gris verdoso con manchas, chaleco de rombos, papeles.
	{"name": "RanaAbuelo", "species": "frog", "scale": 0.72, "skin": "#9fb08f", "skin2": "#d6dcc4", "build": {"girth": 1.06, "belly": 0.05},
		"head": {"lid": 0.42, "mouth": "flat", "glasses": "round", "glasses_color": "#5a4a3a", "spots": "#7c8c6a"},
		"top": {"type": "sweater", "color": "#7a5236", "arm_color": "#e8dfc8", "roll": false, "collar": true, "pattern": "argyle", "pattern_color": "#b98a5a"},
		"bottom": {"type": "pants", "color": "#6a4428"}, "shoes": {"type": "dress", "color": "#7a4a2a", "sole": "#3a2214"},
		"props": [{"type": "papers", "hand": "L"}]},
	# 5 · La ejecutiva: chaqueta y falda oscuras, lentes, portapapeles y reloj.
	{"name": "RanaEjecutiva", "species": "frog", "scale": 0.76, "skin": "#4f9a50", "skin2": "#a9d29a", "build": {"girth": 0.9, "legs": 0.9, "arms": 0.9},
		"head": {"lid": 0.3, "mouth": "flat", "glasses": "rect"}, "top": {"type": "suit", "color": "#2a2c33", "inner": "#f2f0ea"},
		"bottom": {"type": "skirt", "color": "#222328", "tights": "#3a2a24"}, "shoes": {"type": "heel", "color": "#17171a"},
		"props": [{"type": "clipboard", "hand": "L"}], "extras": ["watch"]},
	# 6 · La profe: cárdigan rojo, blusa estampada, credencial y aros.
	{"name": "RanaProfe", "species": "frog", "scale": 0.72, "skin": "#7cbf4c", "skin2": "#d0e894", "build": {"girth": 1.0, "hips": 1.05},
		"head": {"lid": 0.0, "cute": true, "lashes": true, "mouth": "open", "earrings": true},
		"top": {"type": "cardigan", "color": "#8e2b2e", "inner": "#2f9a8a", "pattern": "dots"}, "bottom": {"type": "pants", "color": "#1f2026"},
		"shoes": {"type": "flat", "color": "#1d1d1d"}, "props": [{"type": "notebook", "hand": "L"}], "extras": ["lanyard"]},
	# 7 · La del café: verde oliva, chaleco beige grande, moño, ojos casi cerrados.
	{"name": "RanaDelCafe", "species": "frog", "scale": 0.72, "skin": "#8a9a4a", "skin2": "#c4c48a", "build": {"girth": 1.05, "arms": 1.08},
		"head": {"lid": 0.62, "mouth": "frown", "hair": {"style": "bun", "color": "#5a3a24"}},
		"top": {"type": "sweater", "color": "#d9c4a0"}, "bottom": {"type": "pants", "color": "#24262a", "cuffs": true},
		"shoes": {"type": "flat", "color": "#3a3a3a", "sole": "#ecebe4"}, "props": ["coffee"]},
	# 8 · La nueva: camisa a rayas abierta, bolso cruzado, zapatillas de colores.
	{"name": "RanaNueva", "species": "frog", "scale": 0.68, "skin": "#7fca50", "skin2": "#d4ee9a", "build": {"girth": 0.9, "legs": 0.9, "arms": 0.9},
		"head": {"lid": 0.0, "cute": true, "mouth": "open", "hair": {"style": "bob", "color": "#5a3a24"}, "scale": 1.18},
		"top": {"type": "jacket", "color": "#b8d0e8", "inner": "#f2f0ea", "lapels": false, "sleeve": "rolled", "hem": 0.82},
		"bottom": {"type": "pants", "color": "#26324a", "cuffs": true}, "shoes": {"type": "sneaker", "color": "#f0f0ea", "sole": "#e0b040", "accent": "#2aa8a0"},
		"extras": ["messenger"]},
	# 9 · La jefa: verde oscuro, traje burdeo, lentes ojo de gato, cartera.
	{"name": "RanaJefa", "species": "frog", "scale": 0.8, "skin": "#3f8a48", "skin2": "#9ccc8c", "build": {"girth": 0.92, "legs": 0.92, "arms": 0.9},
		"head": {"lid": 0.34, "mouth": "smirk", "glasses": "cateye", "glasses_color": "#5a1e1e"},
		"top": {"type": "suit", "color": "#6e1f2a", "inner": "#1c1a1e"}, "bottom": {"type": "pants", "color": "#6e1f2a", "fit": "slim"},
		"shoes": {"type": "heel", "color": "#17171a"}, "props": ["handbag"], "extras": ["watch"]},
]

# --- Ratas: 0–4 mujeres, 5–9 hombres ----------------------------------------------
# "weapon" (bat, knife, pipe, stones, cane; vacío = garras) y "ai" (balanced,
# runner, brute, thrower, leaper, elder) definen cómo pelea cada una; los números
# están en scripts/npc/rat_profiles.gd. La clave "ai" no afecta al modelo.

const RATS := [
	# 0 · La Cuero: gris, chaqueta de cuero, botas con hebillas.
	{"name": "RataCuero", "species": "rat", "scale": 0.78, "skin": "#55545a", "skin2": "#77757c", "build": {"girth": 0.9, "legs": 0.9, "arms": 0.9},
		"head": {"eyes": "#ff2a1e", "mouth": "grin"}, "top": {"type": "jacket", "color": "#35323a", "inner": "#3c383e", "zipper": true},
		"bottom": {"type": "pants", "color": "#222226", "fit": "slim"}, "shoes": {"type": "combat", "color": "#1f1e22", "sole": "#2c2a2a", "accent": "#b9bcc3"}, "weapon": "knife", "ai": "balanced"},
	# 1 · La Chica: café, polerón burdeo, jeans rotos, encorvada y sonriente.
	{"name": "RataChica", "species": "rat", "scale": 0.7, "skin": "#7a5a3e", "skin2": "#a2805e", "build": {"girth": 0.94},
		"head": {"eyes": "#ff5a2a", "mouth": "grin", "brow": 14.0, "hair": {"style": "spiky", "color": "#6a4c34"}},
		"top": {"type": "hoodie", "color": "#87394a"}, "bottom": {"type": "pants", "color": "#3f4b5f", "rips": true, "cuffs": true},
		"shoes": {"type": "sneaker", "color": "#36363a", "sole": "#dedad2"}, "ai": "runner"},
	# 2 · La Pálida: blanca, pelo negro largo, abrigo largo y un fierro.
	{"name": "RataPalida", "species": "rat", "scale": 0.8, "skin": "#d6d2ca", "skin2": "#ebe7df", "build": {"girth": 0.86, "legs": 0.86, "arms": 0.86},
		"head": {"eyes": "#ff2a1e", "mouth": "teeth", "hair": {"style": "long", "color": "#141216"}},
		"top": {"type": "coat", "color": "#302c2a", "inner": "#3a3638"}, "bottom": {"type": "pants", "color": "#222226", "fit": "slim", "rips": true},
		"shoes": {"type": "boot", "color": "#3a2a20", "sole": "#1f1814"}, "weapon": "pipe", "ai": "leaper"},
	# 3 · La Punk: rojiza, mezclilla corta, mini, medias rotas, piercings y puntas.
	{"name": "RataPunk", "species": "rat", "scale": 0.74, "skin": "#a0503e", "skin2": "#c47c62", "build": {"girth": 0.9, "legs": 0.9, "arms": 0.9},
		"head": {"eyes": "#ffc22a", "mouth": "snarl", "brow": 30.0, "piercings": true, "hair": {"style": "spiky", "color": "#8a4030"}},
		"top": {"type": "crop", "color": "#4b5b74", "inner": "#29282b"}, "bottom": {"type": "mini", "color": "#222125", "tights": "#2e2426", "belt": "#2a2220"},
		"shoes": {"type": "combat", "color": "#1f1e22", "sole": "#2c2a2a", "accent": "#b9bcc3"}, "extras": ["studs"], "weapon": "bat", "ai": "balanced"},
	# 4 · La Vieja: gris clara, cárdigan mostaza, bolso y cigarro en la oreja.
	{"name": "RataVieja", "species": "rat", "scale": 0.7, "skin": "#a6a29a", "skin2": "#cdc9c0", "build": {"girth": 1.0, "belly": 0.03},
		"head": {"eyes": "#c8382a", "glow": 1.4, "mouth": "teeth", "brow": 16.0, "cigarette": true, "hair": {"style": "shaggy", "color": "#bdb9b0"}},
		"top": {"type": "cardigan", "color": "#9a6a32", "inner": "#6a5a48"}, "bottom": {"type": "pants", "color": "#5a4a38", "fit": "wide"},
		"shoes": {"type": "boot", "color": "#5a3a22", "sole": "#2e1c10"}, "extras": [{"type": "messenger", "color": "#a08a60"}], "weapon": "stones", "ai": "thrower"},
	# 5 · El Capucha: gris, cuero sobre polerón, zapatillas.
	{"name": "RataCapucha", "species": "rat", "scale": 0.8, "skin": "#55545a", "skin2": "#77757c", "build": {"girth": 0.98, "shoulders": 1.04},
		"head": {"eyes": "#ff2a1e", "mouth": "grin"}, "top": {"type": "jacket", "color": "#35323a", "inner": "#2e2e33", "zipper": true, "hood": "down"},
		"bottom": {"type": "pants", "color": "#222226"}, "shoes": {"type": "sneaker", "color": "#2a2a2e", "sole": "#dedad2"}, "weapon": "knife", "ai": "balanced"},
	# 6 · El Chascón: café, chaqueta gastada, jeans rotos.
	{"name": "RataChascon", "species": "rat", "scale": 0.72, "skin": "#7a5a3e", "skin2": "#a2805e", "build": {"girth": 0.96},
		"head": {"eyes": "#ff5a2a", "mouth": "grin", "brow": 14.0, "hair": {"style": "spiky", "color": "#6a4c34"}},
		"top": {"type": "jacket", "color": "#5a4a36", "inner": "#4a4038", "lapels": false, "band": true},
		"bottom": {"type": "pants", "color": "#3f4b5f", "rips": true, "cuffs": true}, "shoes": {"type": "sneaker", "color": "#36363a", "sole": "#dedad2"}, "weapon": "stones", "ai": "runner"},
	# 7 · El Largo: blanco, alto y flaco, abrigo negro largo.
	{"name": "RataLargo", "species": "rat", "scale": 0.84, "skin": "#d6d2ca", "skin2": "#ebe7df", "build": {"girth": 0.88, "legs": 0.86, "arms": 0.86},
		"head": {"eyes": "#ff2a1e", "mouth": "teeth", "brow": 28.0}, "top": {"type": "coat", "color": "#302c2a", "inner": "#3c3a3a"},
		"bottom": {"type": "pants", "color": "#222226", "fit": "slim", "rips": true}, "shoes": {"type": "boot", "color": "#3a2a20", "sole": "#1f1814"}, "ai": "leaper"},
	# 8 · El Choro: rojizo, chaleco de mezclilla sin mangas, brazos gruesos.
	{"name": "RataChoro", "species": "rat", "scale": 0.78, "skin": "#a0503e", "skin2": "#c47c62", "build": {"girth": 1.02, "arms": 1.18, "shoulders": 1.06},
		"head": {"eyes": "#ffc22a", "mouth": "snarl", "brow": 32.0, "hair": {"style": "spiky", "color": "#8a4030"}},
		"top": {"type": "vest", "color": "#4b5b74", "inner": "#29282b"}, "bottom": {"type": "pants", "color": "#4e4234", "rips": true},
		"shoes": {"type": "boot", "color": "#4a3424", "sole": "#241810"}, "weapon": "bat", "ai": "brute"},
	# 9 · El Tata: gris claro, abrigo café, camisa a cuadros, boina y bastón.
	{"name": "RataTata", "species": "rat", "scale": 0.72, "skin": "#a6a29a", "skin2": "#cdc9c0", "build": {"girth": 1.0, "belly": 0.03},
		"head": {"eyes": "#c8382a", "glow": 1.4, "mouth": "teeth", "brow": 18.0, "cap": "#6a5a48"},
		"top": {"type": "coat", "color": "#7a6040", "inner": "#9a4a3a", "tails": 0.62}, "bottom": {"type": "pants", "color": "#4a4038", "fit": "wide"},
		"shoes": {"type": "boot", "color": "#5a3a22", "sole": "#2e1c10"}, "weapon": "cane", "ai": "elder"},
]


static func frog(variant: int) -> Dictionary:
	return FROGS[variant % FROGS.size()]


static func rat(variant: int) -> Dictionary:
	return RATS[variant % RATS.size()]


## Arma y tipo de comportamiento de una rata (los lee scripts/npc/rat_profiles.gd).
static func rat_profile(variant: int) -> Dictionary:
	var r: Dictionary = RATS[variant % RATS.size()]
	return {"weapon": r.get("weapon", ""), "ai": r.get("ai", "balanced"), "name": r.name}
