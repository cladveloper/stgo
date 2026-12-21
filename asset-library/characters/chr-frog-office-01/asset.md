# Ranas oficinistas (`chr-frog-office-01`)

Familia de ranas oficinistas (NPC). `variant` 0–9; `VARIANT_COUNT` en el generador.

| # | Quién es | Rasgos |
|---|---|---|
| 0 | El jefe de sección | rechoncho, camisa celeste arremangada, carpeta naranja |
| 1 | El trasnochado | oliva, camisa afuera, ojos casi cerrados, café |
| 2 | El practicante | chico, manga corta, mochila, portapapeles |
| 3 | El gerente | alto, terno azul marino, lentes, maletín |
| 4 | El abuelo | gris verdoso con manchas, chaleco de rombos, papeles |
| 5 | La ejecutiva | chaqueta y falda, lentes, portapapeles, reloj |
| 6 | La profe | cárdigan rojo, credencial, aros, ojos grandes |
| 7 | La del café | chaleco beige, moño, agotada |
| 8 | La nueva | camisa a rayas abierta, bolso cruzado, zapatillas de colores |
| 9 | La jefa | traje burdeo, lentes ojo de gato, cartera |

- Fichas: `CC.FROGS`. Referencias: `referencias/personajes/ranas-hombres.png`, `ranas-mujeres.png`.
- Compatibilidad: 0–4 hombres, 5–9 mujeres; variantes nuevas al final.

Hecho con el kit de personajes: para cambiarlo se edita su ficha ([docs/CHARACTER_PIPELINE.md](../../../docs/CHARACTER_PIPELINE.md)). Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Variantes en la biblioteca

Cada variante tiene su nombre y su descripción en `manifest.json` (`variants`) y su render en `renders/vNN-<nombre>.png`. La hoja con todas es `renders/variants.png`, que también es el preview. Los objetos que llevan en la mano están registrados en `prop-hand-objects-01`.

## Historial

- 2026-12-21: variantes nombradas en el manifiesto y visibles una por una en la biblioteca. Geometría sin cambios.
- 1.0.0 (2026-12-21): rehecho con el kit de personajes (antes: primitivas apiladas y versiones experimentales).
- 0.1.0 (2026-12-20): creado.
