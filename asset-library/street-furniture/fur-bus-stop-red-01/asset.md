# Paradero RED (`fur-bus-stop-red-01`)

Paradero de RED Movilidad con el frente hacia +Z (la calle).

- **Tótem de parada (siempre):** poste gris con panel blanco, cabezal rojo «RED» y los recorridos en Label3D oscuro.
- **Refugio (con `roof`):** cuatro pilares grises, techo gris con franja roja al frente, vidrio trasero y lateral, y banca.

En el juego, uno de cada dos paraderos lleva refugio. Los demás son solo el tótem.

- **Parámetros:** `roof` y `routes`.
- **Geometría:** `bus_stop_parts()` y `bus_stop_labels()` en `scripts/kit/furniture_kit.gd`.
- **En el juego:** `scripts/world/street_sign_system.gd` lo pone sobre los paraderos OSM, girado para que el frente mire a la calle más cercana.
- **Huella:** 3,2 × 1,6 m más el tótem, dentro del círculo de 2,2 m que ya se reserva en SpatialOccupancy.
- **Presupuesto:** 168 triángulos y 4 superficies (metal, vidrio, rojo y blanco).

## Historial
- 0.1.0 (2026-12-21): registrado, con la geometría movida desde `street_sign_system.gd` al kit. Después se rehízo como refugio RED real (antes era un tótem con una losa que no se reconocía como paradero).
