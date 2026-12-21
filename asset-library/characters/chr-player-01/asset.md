# Roberto (`chr-player-01`)

> **v3.0.0 en `review`** (falta revisión del usuario): Roberto rehecho con el kit de personajes desde sus referencias. Se conserva el ID `chr-player-01` (era el personaje original del jugador). Versiones anteriores en `versions/1.0.0/` (primitivas rígidas) y `versions/2.1.0/` (malla con skin propia).

Roberto Manfinfla, 19 años, desocupado, metalero. Desganado, ojos saltones, siempre con cara de no entender. Su sello es el **afro**.

- Ficha: `CC.ROBERTO` en `scripts/kit/character_catalog.gd`.
- Referencias: `referencias/personajes/roberto-1.png` (ficha del personaje), `roberto-2.png` (vistas frente, perfil, espalda y sentado).
- Decisiones:
  - Afro casi esférico más ancho que los hombros, con borde sobre la frente y patillas gruesas hasta la mandíbula (peinado `afro`, nuevo en el kit; rebota con un hueso dinámico).
  - Ojos de caricatura: abiertos (`lid` 0) con iris chico (`iris` 0,55). Nariz grande que se lee de perfil (`nose` 2,1). Barba de puntos colorina (`beard.style: stubble`).
  - Polerón gris de cuello alto, jeans azul intenso, zapatillas negras con suela y cordones blancos.
  - 3 304 triángulos, 1 superficie; 1,65 m de alto con el afro; 1,30 m sentado (cabe en los vehículos).

Hecho con el kit de personajes: para cambiarlo se edita su ficha ([docs/CHARACTER_PIPELINE.md](../../../docs/CHARACTER_PIPELINE.md)). Medidas y resultado de calidad: `qa.json`. Vistas en `renders/`.

![preview](preview.png)

## Uso

```gdscript
const Asset := preload("res://asset-library/characters/chr-player-01/source/generator.gd")
add_child(Asset.build({}))
```

No está en `PLAYABLES` (scripts/player.gd) ni en el mundo: por ahora solo en la galería.

## Historial

- 3.0.0 (2026-12-21): Roberto rehecho como ficha del kit de personajes según sus referencias (afro, ojos saltones, nariz grande, barba de puntos). Sale de `deprecated` a `review`. La 2.1.0 queda en `versions/2.1.0/`.
- 2.1.0 (2026-12-20): cuerpo atlético (torso en V, deltoides, muslos y pantorrillas). Deprecado al pasar a Bernardo y Eloísa.
- 2.0.0 (2026-12-20): rehecho con esqueleto y skinning (10 superficies).
- 1.0.0 (2026-12-20): extraído del prototipo (`scripts/main.gd` / `scripts/player.gd`).
