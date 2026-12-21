# Ratas (`chr-rat-zombie-01`)

Familia de ratas urbanas (mob que persigue y golpea). `variant` 0–9; sin parámetros = variante 0.

| # | Quién es | Rasgos |
|---|---|---|
| 0 | La Cuero | gris, chaqueta de cuero, bototos |
| 1 | La Chica | café, polerón burdeo, jeans rotos |
| 2 | La Pálida | blanca, pelo negro largo, abrigo, fierro |
| 3 | La Punk | rojiza, mezclilla corta, mini, piercings, puntas |
| 4 | La Vieja | gris clara, cárdigan mostaza, bolso, cigarro en la oreja |
| 5 | El Capucha | gris, cuero sobre polerón |
| 6 | El Chascón | café, chaqueta gastada, jeans rotos |
| 7 | El Largo | blanco, alto, abrigo negro |
| 8 | El Choro | rojizo, chaleco de mezclilla, brazos gruesos |
| 9 | El Tata | gris claro, abrigo café, boina, bastón |

- Fichas: `CC.RATS`. Referencias: `referencias/personajes/ratas-mujeres.png`, `ratas-hombres.png`.
- Ojos emisivos (1 draw call extra). La postura encorvada la dan los clips `zombie_*`.
- El ID conserva `zombie` por compatibilidad con el código existente.

Hecho con el kit de personajes: para cambiarlo se edita su ficha ([docs/CHARACTER_PIPELINE.md](../../../docs/CHARACTER_PIPELINE.md)). Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Variantes en la biblioteca

Cada variante tiene su nombre y su descripción en `manifest.json` (`variants`) y su render en `renders/vNN-<nombre>.png`. La hoja con todas es `renders/variants.png`, que también es el preview. Las armas (`weapon` de cada ficha) están registradas en `prop-rat-weapons-01`, y el bastón del Tata en `prop-hand-objects-01`. En el manifiesto, cada variante lleva su `weapon` y su tipo de comportamiento (`ai`).

## Historial

- 2026-12-21: variantes nombradas en el manifiesto y visibles una por una en la biblioteca. Geometría sin cambios.
- 1.0.0 (2026-12-21): rehecho con el kit de personajes (antes: primitivas apiladas y versiones experimentales).
- 0.1.0 (2026-12-20): creado.
