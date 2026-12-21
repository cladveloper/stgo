# Bernardo (`chr-bernardo-01`)

Bernardo, protagonista jugable. Tímido e irónico, ahora con look urbano: chaqueta deportiva negra cerrada con cuello alto y dos franjas blancas por las mangas (sin logos), bermuda de mezclilla negra ancha bajo la rodilla, calcetines blancos, zapatillas negras de puntera blanca, lentes de sol y cadena de billetera. Jopo negro, párpados caídos y media sonrisa.

- Ficha: `CC.BERNARDO` en `scripts/kit/character_catalog.gd`.
- Referencias: `referencias/personajes/bernardo-eloisa.png` (personaje), `referencias/personajes/bernardo-look-2.png` (look, solo estilo).
- Decisiones: la foto se traduce al lenguaje del juego: dos franjas en vez de tres y ningún logo ni marca; la bermuda es un tubo propio del kit (`bottom.length` 0,4, `fit: wide`) para que la pantorrilla conserve su grosor. Se conservan `quiff` (hueso `Dyn_quiff`), `scale` 0,775 y la cara.

Hecho con el kit de personajes: para cambiarlo se edita su ficha ([docs/CHARACTER_PIPELINE.md](../../../docs/CHARACTER_PIPELINE.md)). Medidas y resultado de calidad: `qa.json`.

![preview](preview.png)

## Historial

- 1.1.0 (2026-12-21): look nuevo según `bernardo-look-2.png` (chaqueta `track`, bermuda, calcetines, puntera blanca, lentes `sun`, `wallet_chain`).
- 1.0.0 (2026-12-21): rehecho con el kit de personajes (antes: primitivas apiladas y versiones experimentales).
- 0.1.0 (2026-12-20): creado.
