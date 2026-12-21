# Guía de modelado

Cómo se construye la geometría de personajes, vehículos y accesorios. El estilo que debe resultar está en [ART_DIRECTION.md](ART_DIRECTION.md). El entorno (edificios, vegetación, mobiliario) sigue usando primitivas de `scripts/lowpoly.gd`; ver las skills `building-creator`, `environment-creator` y `prop-creator`.

## Principio

**Todo es procedural y dirigido por datos.** Un asset es una *ficha* (Dictionary) que un *kit* convierte en geometría. No se modela a mano ni se importan mallas.

```
ficha (catálogo) ──▶ kit (character_kit / vehicle_kit) ──▶ piezas (lofts) ──▶ una malla pintada
```

| Capa | Archivo | Rol |
|---|---|---|
| Primitiva | `scripts/mesh/loft_mesh.gd` | Loft: une anillos en una superficie; pinta por color de vértice |
| Atajos | `scripts/mesh/mesh_kit.gd` (`MK`) | `facet`, `segment`, `sweep`, `ring`, material `painted()` |
| Base de kits | `scripts/kit/kit_common.gd` (`KC`) | `loft`, `seg`, `disc`, `sweep`, `box`, `tones`, `merge`, `static_mesh`, `emissive` |
| Kits | `scripts/kit/character_kit.gd`, `character_heads.gd`, `character_props.gd`, `vehicle_kit.gd` | Componentes reutilizables |
| Catálogos | `scripts/kit/character_catalog.gd`, `vehicle_catalog.gd` | Las fichas |
| Assets | `asset-library/<cat>/<id>/source/generator.gd` | 15 líneas: `Kit.build(Catálogo.ficha)` |

## Convenciones

- Metros, Y arriba, **frente hacia +Z**, izquierda del modelo = +X.
- Pivote en el suelo (y = 0): personajes entre los pies; vehículos en el centro entre ejes.
- Caras con frente en sentido horario (Godot). El loft lo resuelve; no invertir a mano.
- Personajes: medidas en unidades del esqueleto (`rig-humanoid-01`); la estatura la da `scale` en el nodo intermedio `Scale`.
- Deterministas: la misma ficha produce la misma malla (el "azar" usa `seed`).

## El loft

Un loft es una lista de **anillos**; cada anillo es una sección superelíptica:

```gdscript
KC.r(centro, semiancho, frente, atrás, shade, {"e": 2.0})   # anillo de un color (el del loft)
KC.rc(centro, semiancho, frente, atrás, Color, shade)       # anillo con color propio
KC.loft(c, "Hueso", [anillos…], lados, color_o_null, opciones, pesos_por_anillo)
```

- `axis "y"` (por defecto): anillos horizontales apilados (torso, piernas). `axis "z"`: anillos verticales a lo largo del largo (zapatos, carrocerías).
- `e`: 2 = elipse; 3–6 = rectángulo redondeado (carrocerías 4,5–6; cajas 6–8).
- `arc` + `thickness`: sección abierta con grosor, forro y cantos (capuchas, cortinas de pelo).
- Lados: 8–12 en cuerpos, 4–6 en detalles.

Otras piezas de `KC`: `seg` (pieza orientada de A a B: barras, mechones, solapas), `disc` (placa plana: ojos, insignias, pasos de rueda), `sweep` (tubo por una polilínea: cordones, colas, defensas, marcos de lentes), `box`.

## Uniones

- Las piezas que se doblan (brazo, pierna, torso) son **un solo loft** con pesos por anillo: la articulación va flanqueada por anillos 25 % / 50 % / 75 %.
- Dos piezas que se tocan comparten un anillo idéntico o una queda dentro de la otra; nunca coplanares.
- Las tapas (bocas de manga, ruedos) llevan `cap_shade` oscuro: se leen como sombra.

## Reglas

1. Reutilizar antes de crear: si falta una prenda o un equipamiento, agregarlo al kit como opción, no al generador del asset.
2. Un asset nuevo es una ficha nueva. Un generador no contiene geometría propia.
3. Silueta primero: mirar el asset en gris o a contraluz antes de pintar detalles.
4. Lo que no cambia la silueta se resuelve con color (placa o trazo).
5. Después de cada cambio: render en el estudio y **mirar la imagen** ([TESTING_GUIDELINES.md](TESTING_GUIDELINES.md)).

## Errores frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| Se ve "por dentro" o negro | Caras invertidas | No tocar `invert`; revisar que el anillo no tenga radios negativos |
| Franja o línea en una unión | Dos tapas coplanares | Compartir el anillo y quitar la tapa (`cap_start` / `cap_end`) |
| Triángulos estirados en diagonal | La base del loft queda sobre su borde más bajo | El centro del anillo debe quedar bajo el borde inferior de todos los anillos |
| Pieza que flota al animar | Hueso equivocado o pieza rígida que cruza una articulación | Pesos por anillo, o partirla |
| Rasgo que no se lee | Demasiado chico o del mismo tono que el fondo | Agrandar; subir contraste |
| Triángulos degenerados (falla QA) | Anillo de radio 0 o dos anillos en el mismo punto | Radio mínimo 2 mm; separar anillos |
