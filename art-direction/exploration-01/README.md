# Exploración de dirección de arte 01 · personajes

**Estado: exploración. Ninguna dirección está aprobada.** No se modelaron personajes definitivos (Abril, Bernardo, etc.) y nada de esto toca el juego ni `asset-library/`.

## Ver

Abrir `gallery/index.html` en el navegador. Es una página local, sin servidor.

Vistas:
- **Propuestas**: alineación, silueta, rostros, ficha, evaluación y distancia de juego.
- **Comparador**: un arquetipo en los 7 estilos.
- **Siluetas** y **evaluación técnica**.
- **Tus referencias**: análisis de las 9 imágenes en `references/`.
- **Tu selección**: arma el mensaje "me gusta la anatomía de la 2…" para enviar.

## Cómo está hecho

Dos capas:
- `source/archetypes.gd`: los 5 arquetipos de prueba descritos de forma semántica (especie, altura, complexión, vestuario, ojos y objeto).
- `source/styles.gd`: 7 **gramáticas de estilo** que interpretan esos arquetipos. Cada una define proporciones, vocabulario de formas (extremidad, torso, cabeza), rostro, materiales (`source/shaders/`) e iluminación.

`source/body_builder.gd` es común: las diferencias entre estilos salen solo de las gramáticas. Esta separación es un primer borrador del futuro generador de personajes (Fase 2).

| # | Estilo | Idea |
|---|---|---|
| 1 | Facetado Andino | El estilo actual del juego llevado a los personajes |
| 2 | Vinilo Coleccionable | Juguete de diseñador, chibi brillante |
| 3 | Plastilina Stop-Motion | Artesanal, abollado, ojos de botón |
| 4 | Tinta Gráfica | Cómic 3D, cel de 3 bandas, contorno, anatomía exagerada |
| 5 | Retablo de Madera | Marionetas talladas y pintadas, articulaciones a la vista |
| 6 | Sombra Lunar | Dark whimsical, espigados, ojos luminosos |
| 7 | Pincelada Facetada | Derivada de las referencias del usuario |

## Regenerar

```sh
$GODOT --path . res://art-direction/exploration-01/source/explorer.tscn -- --style=<id>   # un estilo (~1–2 min)
# luego convertir boards/*.png → gallery/img/*.jpg (sips) y actualizar METRICS en gallery/index.html
```

Salidas por estilo en `boards/<id>/`:
- `lineup.png` (alineación ortográfica), `silhouettes.png` y `far.png` (vista a ~11 m);
- `portraits/` y `faces/`.

Las métricas van a `boards/metrics.json` (triángulos, piezas y materiales por personaje; GPU, CPU y draw calls de una multitud de 25).

## Límites conocidos

- Formas primitivas: comunican el lenguaje, no la calidad final de modelado.
- Personajes sin fusionar (unos 40 draw calls cada uno). En producción se fusionan por material, como el jugador actual.
- Poses estáticas: la compatibilidad con animación se evaluó por diseño (articulaciones, proporciones y rig), no animando cada estilo.
