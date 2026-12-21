# Estándares de calidad de assets

Un asset está terminado cuando **pasa todo esto**. Cómo ejecutar cada prueba: [TESTING_GUIDELINES.md](TESTING_GUIDELINES.md).

## Presupuestos

| Categoría | Triángulos | Superficies (draw calls) | Texturas |
|---|---|---|---|
| Personaje | ≤ 6 500 (objetivo 2 000–3 500) | ≤ 3 (objetivo 1; 2 con ojos emisivos) | Ninguna (máx. 1024 px si se autoriza) |
| Auto, camioneta | ≤ 7 000 (objetivo 3 000–4 500) | ≤ 40 (hoy 10–13: cuerpo, vidrio, 4 ruedas, luces, baliza) | Ninguna |
| Bus | ≤ 10 000 | ≤ 40 | Ninguna |
| Edificio singular / común | ≤ 8 000 | ≤ 12 tras `LP.bake` | Ninguna |
| Detalle arquitectónico | ≤ 1 500 | ≤ 8 | Ninguna |
| Árbol, palmera | ≤ 400 | ≤ 4 | Ninguna |
| Mobiliario / prop | ≤ 300 / ≤ 600 | ≤ 4 / ≤ 6 | Ninguna |

Valores medidos de cada asset: [ASSET_CATALOG.md](ASSET_CATALOG.md) y su `qa.json`. Rendimiento en escena: [PERFORMANCE.md](PERFORMANCE.md).

## Chequeos automáticos (`assetctl.py qa` → `qa.json`)

| Grupo | Chequeo | Nivel |
|---|---|---|
| Geometría | Generador compila; hay geometría; vértices finitos | error |
| | Normales presentes y unitarias | error |
| | Triángulos con la normal invertida respecto de la cara (> 1 %) | error |
| | Triángulos degenerados (> 3 %) | error en personajes y vehículos; aviso en entorno |
| | Escala dentro del rango de la categoría | error |
| | Base en y = 0 (± 5 cm) | error en personajes y vehículos |
| | Centrado en X (vehículos) / pivote cerca del centro | error / aviso |
| Rendimiento | Triángulos, superficies y tamaño de textura dentro del presupuesto | error |
| Personajes | Un `Skeleton3D` llamado `Skeleton3D`, hijo de `Scale` | error |
| | Los 18 huesos del rig, con sus padres; ningún hueso extra salvo los dinámicos `Dyn_*` (pelo) | error |
| | Pesos: 4 por vértice, suman 1, huesos válidos | error |
| | Ningún hueso sin vértices | error |
| | Todos los clips (procedurales y retargeteados) se reproducen sin huesos no finitos | error |
| | En idle, caminar, correr, agacharse y aterrizar el cuerpo no baja del suelo (> 12 cm error; > 6 cm aviso) | error / aviso |
| | Sentado (`drive_sit`) ≤ 1,45 m | error si es jugable; aviso si no |
| Vehículos | 4 ruedas del contrato, con `Spin`, centradas, redondas, apoyadas en el suelo, simétricas | error |
| | Trocha, distancia entre ejes y radio iguales a la ficha; origen centrado entre ejes | error |
| | `Headlights` adelante y `BrakeLights` atrás, emisivas, con material compartido | error |
| | Sin colisiones propias; cajas de colisión acordes al modelo | error |
| | Conductor a la izquierda; ≥ 1,45 m de los pies al techo | error |
| | Patentes; baliza si la ficha la pide | error |
| | Articulado: nodo `Trailer` en la rótula, con `TrailerBody` y sus ruedas | error |

Las familias (`VARIANT_COUNT` en el generador) se revisan **variante por variante**.

## Chequeos de biblioteca (`assetctl.py validate`)

Manifiesto completo, ID y carpeta correctos, fuentes presentes, GLB válido y re-importable con las mismas dimensiones, materiales, dependencias existentes, referencias `res://asset-library/…` sin romper, previews al día, **informe de calidad presente, sin errores y al día**. Lista completa en [ASSET_PIPELINE.md](ASSET_PIPELINE.md#validación-assetctlpy-validate-id).

## Regresión (`assetctl.py regress`)

Compara triángulos (± 5 %), superficies, dimensiones (± 3 cm o 2 %), huesos, altura, altura sentado, trocha y distancia entre ejes de cada asset y variante contra `tools/qa/baseline.json`. Un cambio no intencional es un error; uno intencional se acepta con `assetctl.py baseline <id>`.

## Revisión visual (obligatoria; no se automatiza)

Con el estudio (`tools/qa/studio.sh`) y mirando la imagen:

- [ ] Silueta reconocible en pequeño y a contraluz.
- [ ] Coherente con [ART_DIRECTION.md](ART_DIRECTION.md): facetado, 3–5 colores, rasgos grandes, proporciones del kit.
- [ ] Sin huecos, cruces ni piezas flotando: frente, perfil, espalda y 3/4.
- [ ] Personajes: cara (`--view=head`) y al menos caminar, golpear y sentado.
- [ ] Vehículos: 3/4 delantero, 3/4 trasero y lado; rótulos legibles y derechos.
- [ ] Se ve bien con `--light=game` (la luz del juego), no solo en el estudio.
- [ ] Dentro del juego: `--capture=<tag>` y mirar `screenshots/<tag>_*.png`.

## Definición de terminado

1. `assetctl.py qa <id>` sin errores.
2. `assetctl.py validate <id>` sin errores (los avisos se justifican en `asset.md`).
3. `assetctl.py regress` sin cambios inesperados; línea base actualizada.
4. Revisión visual hecha, con las imágenes miradas.
5. Si toca kits, animaciones, vehículos, enemigos o el jugador: pruebas de juego completas (`tools/qa/capture.sh`, hoy 87).
6. Documentación al día (`asset.md`, `CHANGELOG.md`, `assetctl.py catalog`).
