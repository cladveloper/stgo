# Dirección de arte · Biblia visual

**Santiago en low poly facetado: personajes de cabeza grande, vehículos de proporción real, color plano con degradado por pieza.** Todo asset nuevo debe respetar este documento; cambiarlo requiere autorización explícita del usuario. Versión 2 (2026-12-21): reemplaza la dirección "Santiago colonial" como guía de personajes y vehículos; el entorno colonial existente sigue siendo válido (sección [Entorno](#entorno)).

Documentos hermanos: [MODELING_GUIDELINES.md](MODELING_GUIDELINES.md) (cómo se construye), [MATERIALS_AND_TEXTURES.md](MATERIALS_AND_TEXTURES.md), [CHARACTER_PIPELINE.md](CHARACTER_PIPELINE.md), [VEHICLE_PIPELINE.md](VEHICLE_PIPELINE.md), [ANIMATION_PIPELINE.md](ANIMATION_PIPELINE.md). Estudio de referencia técnica: [research/KAYKIT_STUDY.md](research/KAYKIT_STUDY.md).

## Qué es y qué no es

| Es | No es |
|---|---|
| Santiago contemporáneo: micros Red, taxis negro-amarillo, Carabineros, oficinistas, gente de la calle | Un RPG medieval con otra textura |
| Humanos, ranas y ratas antropomorfas del mismo universo, con carácter | Mascotas tiernas genéricas |
| Facetas visibles, siluetas rotundas, pocos colores por personaje | Cápsulas lisas tipo juguete de plástico, ni cajas apiladas |
| Un sistema: fichas de datos sobre kits compartidos | Modelos sueltos hechos a mano uno por uno |

De KayKit se **conserva** el método (un esqueleto para todos, cabeza grande y legible, piezas con cotas fijas, un material, degradado vertical por pieza, accesorios colgados de huesos). Se **transforma** el tema (urbano, no fantástico), la proporción (3,5 cabezas en vez de 2,2) y la técnica (procedural con color de vértice en vez de mallas y paleta en textura).

## Referencias

Las imágenes originales del usuario están en `referencias/` (`personajes/`, `vehiculos/`, `estilo/`). Son **material de consulta**: definen quién es cada personaje y qué vehículo es cada uno (ropa, colores, accesorios, actitud, modelo), no el nivel de detalle ni la técnica. Cada ficha del catálogo las traduce a este lenguaje.

| Referencia | Resultado (hoja de contacto en `docs/art/`) |
|---|---|
| `personajes/bernardo-eloisa.png` | `protagonistas.png`, `protagonistas-espalda.png` |
| `personajes/ranas-hombres.png`, `ranas-mujeres.png` | `ranas-hombres.png`, `ranas-mujeres.png` |
| `personajes/ratas-mujeres.png`, `ratas-hombres.png` | `ratas-mujeres.png`, `ratas-hombres.png` |
| `vehiculos/taxis.png` | `taxis.png` |
| `vehiculos/red-bus-1…3.png` | `veh-bus-red-01.png`, `veh-bus-red-electric-01.png`, `veh-bus-red-articulated-01.png` |
| `vehiculos/carabineros-1…4.png` | `carabineros.png`, `carabineros-atras.png` |

Las tres especies juntas: `docs/art/especies.png`; caras: `docs/art/caras.png`; movimiento: `docs/art/pose-*.png`. Se regeneran con `tools/qa/contact_sheets.sh`.

![Especies](art/especies.png)

## Geometría

- **Facetada**: normales planas por triángulo; las caras se leen como planos. Nada de sombreado suave en personajes ni vehículos.
- **Secciones de 8 a 12 lados** en cuerpo y cabeza; 4 a 6 en detalles (cordones, lentes, barras). Ruedas: 16.
- **Formas continuas**: torso, brazos y piernas son superficies únicas que se afinan y doblan; no hay primitivas apiladas ni uniones a la vista.
- **Nivel de abstracción**: se modela lo que cambia la silueta (capucha, hocico, baliza, parachoques). Lo demás es color: botones, costuras, manillas, líneas de puerta son placas o trazos planos. Sin dedos individuales en humanos; sin dibujo de neumático.
- **Bordes**: los cantos son aristas duras; el redondeo sale del número de lados, no de biseles.
- **Densidad** (presupuestos en [ASSET_QUALITY_STANDARDS.md](ASSET_QUALITY_STANDARDS.md)): personaje 2 000–3 500 triángulos; auto 3 000–4 500; bus 3 500–5 500.

## Personajes

![Protagonistas](art/protagonistas.png)

### Proporciones compartidas (las tres especies)

Medidas del kit en unidades del esqueleto; la estatura final la da `scale` en la ficha.

| Cota | Valor | Fracción de la altura humana |
|---|---|---|
| Altura total (humano, cabeza ×1,22) | ≈ 2,23 u | 1 |
| Cabeza (mentón a coronilla) | ≈ 0,71 u | ≈ 1/3,2 → se lee como "3 cabezas y media" con pelo o capucha |
| Hombros (alto / semiancho) | 1,40 u / 0,21 u | 0,63 |
| Cadera (hueso) | 0,92 u | 0,41 |
| Rodilla / tobillo | 0,48 u / 0,09 u | 0,22 / 0,04 |
| Muñeca | 0,87 u | 0,39 |
| Manos y pies | grandes: mano ≈ 0,19 u de alto, zapatilla ≈ 0,37 u de largo | — |

- **Cabeza grande** para que la cara se lea desde la cámara del juego; cuerpo compacto de hombros caídos; manos y pies sobredimensionados.
- **Estatura** (con `scale`): protagonistas 1,6–1,85 m; ranas 1,4–1,8 m; ratas 1,55–1,9 m. Todo personaje jugable sentado mide ≤ 1,45 m.
- **Contextura** se varía con `build` (`girth`, `belly`, `shoulders`, `legs`, `arms`, `hips`), nunca moviendo articulaciones.

### Diferenciación entre especies

Mismo cuerpo, mismo cuello, mismas manos base, mismo sistema de rasgos. Cambia el cráneo:

| | Humano | Rana | Rata |
|---|---|---|---|
| Cráneo | redondo, mentón marcado | ancho y bajo, casi sin cuello | redondo con hocico largo |
| Ojos | óvalo blanco, iris grande, párpado y pestaña | domos sobre la cabeza, disco dorado, pupila horizontal (o redonda en personajes "tiernos") | rasgados, pequeños, **emisivos** (rojo, ámbar) |
| Rasgo propio | nariz en cuña, orejas, pelo | boca ancha que cruza la cara, garganta clara, dedos largos | orejas grandes rosadas, bigotes, incisivos, mechones de mejilla, cola |
| Manos | mitón con pulgar | mitón + 3 dedos largos | mitón rosado + 3 garras |
| Piel | 1 color | piel + vientre/garganta claro (`skin2`) | pelaje + hocico claro (`skin2`) |

### Rasgos faciales y expresividad

![Caras](art/caras.png)

La cara es **geometría plana pegada al cráneo** (sin texturas), con pocos parámetros que definen el carácter:

- `lid` (párpado, 0–0,7): 0 despierto; 0,3 relajado; 0,4 cansado/irónico (Bernardo); 0,6 agotado (ranas del café).
- `brow` (grados): negativo = cejas caídas hacia afuera (melancolía); positivo = ceño (ratas 14–32).
- `mouth`: `smirk` (media sonrisa ladeada), `smile`, `flat`, `frown`, `open` (ranas), `grin` / `snarl` / `teeth` (ratas).
- Rasgos grandes: el ojo humano mide ≈ 12 cm de ancho a escala real. Si un rasgo no se lee a 10 m, es demasiado chico.
- Cada personaje tiene **una actitud** escrita en su ficha (comentario): "el trasnochado", "la jefa", "el choro". La actitud decide párpado, cejas, boca y accesorio.

### Vestuario y accesorios

- **3 a 5 colores por personaje**: piel/pelaje, prenda superior, prenda inferior, calzado y un acento (corbata, mechón, carpeta).
- Prendas urbanas contemporáneas: polerón, polera, camisa, terno, chaqueta de cuero, cárdigan, chaleco, abrigo, mezclilla; pantalón, falda, mini, short; zapatilla, zapato, botín, bototo, taco, ballerina.
- Los bordes (puño, pretina, cuello, solapa) van en un tono más oscuro de la misma prenda.
- **Un accesorio que cuente quién es**: café, carpeta, maletín, mochila, credencial, fierro, bastón, cigarro en la oreja. Máximo dos objetos más lo puesto.
- Ratas: ropa gastada (roturas con pelaje a la vista, mezclilla, cuero). Ranas: ropa de oficina, cada una con su grado de orden o desorden.

### Lenguaje corporal

Postura base erguida y relajada; el carácter corporal lo ponen las animaciones ([ANIMATION_PIPELINE.md](ANIMATION_PIPELINE.md)): las ratas usan los clips `zombie_*` (encorvadas), las ranas caminan con paso de oficinista.

## Vehículos

![Carabineros](art/carabineros.png)

- **Proporción real, forma simplificada**: largo, ancho, alto, distancia entre ejes y radio de rueda salen de medidas reales del tipo de vehículo. Lo estilizado es el facetado y la ausencia de detalle fino, no las proporciones.
- **Cada modelo tiene su silueta**: no se cambia el color de una misma carrocería. Lo que distingue: largo de capó y maleta, altura de cintura, caída del techo, tamaño de rueda, voladizos.
- **Carrocería** = volumen bajo continuo + cabina de vidrio con techo y pilares. Zócalo y parachoques oscuros.
- **Vidrios**: translúcidos oscuros en autos (se ve al conductor); opacos azul noche en buses.
- **Identidad chilena**:
  - Taxi: negro con techo amarillo y letrero TAXI; el antiguo lleva franja amarilla lateral.
  - Carabineros: verde institucional `#1f5a33`, puertas y techo blancos, baliza azul, defensa negra, escudo, "CARABINEROS DE CHILE", "133" y sigla de unidad en el techo.
  - Bus Red: rojo `#c4222b`, techo y equipos blancos, letrero ámbar con recorrido (506, 508, 509, 516, 518, 519), logo "Red", puertas con barras amarillas.
  - Patentes: `BJ·DY·42` (4 letras + 2 números), `XA·58·21` (formato antiguo), `RP-4820` / `AP-5712` (Carabineros), `LZ·RB·86` (buses).
- **Textos** (patentes, letreros, rótulos) son `Label3D`, no texturas.
- **Desgaste y suciedad**: mugre pintada en la parte baja de la carrocería, graduada por modelo con `dirt` (un taxi antiguo va mucho más sucio que una patrulla). Sin óxido ni abolladuras.

## Color y materiales

- **Color plano con degradado por pieza**: cada pieza va de un tono oscuro (abajo, pliegues, bocas de manga) a uno claro (arriba). Variación por cara mínima (≈ 3 %), solo para que las facetas no se fundan.
- **Paleta urbana**: saturación media. Rojos apagados (`#8b1e24` polerón, `#c4222b` bus), verde institucional, negros que no son negros (`#1e1e22`, nunca `#000`), pieles cálidas, verdes rana entre `#3f8a48` y `#8a9a4a`, pelajes gris, café, blanco sucio y rojizo.
- **Sin brillo**: tela, piel, pelaje y pintura mate (rugosidad 0,85–0,9; metal 0). Solo brillan vidrios y emisivos (ojos de rata, focos, luces de freno, baliza).
- Detalle en [MATERIALS_AND_TEXTURES.md](MATERIALS_AND_TEXTURES.md).

## Iluminación y presentación

- **En el juego**: preset `cinematic` ([LIGHTING.md](LIGHTING.md)): sol dorado bajo, sombra azulada, ACES, saturación neutra, luz de contra fría que separa la silueta.
- **En revisión**: estudio de `tools/godot/studio.gd`: fondo carbón `#1c1e22` (claro para vehículos oscuros), luz principal cálida arriba-izquierda, relleno hemisférico generoso (nada queda en negro), contorno frío, base de piedra poligonal, FOV 30.
- Un asset debe verse bien en **ambas**: si solo funciona con la luz de estudio, no está terminado.

## Entorno

El entorno existente (plaza colonial, iglesia, casas, palmeras) sigue la dirección original: primitivas facetadas con el shader `mat-lowpoly-faceted-01` (pinceladas triangulares en espacio mundo), luz cálida y sombra azul. Paleta: muros `#d6bd68`, tejas `#b8603a`, plaza `#cdb98c`, follaje `#4f7d2f`. Parámetros del shader por tipo: muros `jitter` 0,07 / `cell` 1,6; follaje 0,10–0,12 / 0,7–1,0; suelo 0,10 / 2,8.

## Abierto (requiere decisión del usuario)

- Óxido, abolladuras y suciedad en muros (la mugre de vehículos ya existe: `dirt`).
- Entorno urbano contemporáneo (calles, paraderos, edificios) con este mismo lenguaje.
- Expresiones faciales animadas más allá del pestañeo (hoy la expresión base es fija por personaje).
