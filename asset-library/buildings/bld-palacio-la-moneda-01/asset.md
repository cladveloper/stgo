# Palacio de La Moneda (`bld-palacio-la-moneda-01`)

Reconstrucción low-poly del **Palacio de La Moneda** (Santiago Centro, Joaquín Toesca, 1784–1805), sede presidencial de Chile entre Moneda (norte), Morandé (oriente), Teatinos (poniente) y Plaza de la Ciudadanía / Alameda (sur).

## Dimensiones y referencia (OpenStreetMap)
- Planta: rectángulo mínimo del polígono OSM `relation/394238`: **103,1 × 112,1 m**, rotación 7,59° (en el mundo `rotation_y = 187,593°` para que el frente mire al norte), centro `(−51,774; 235,498)`.
- Patios en sus posiciones reales (coordenadas locales del generador): Patio de los Cañones (27,4 × 28,4 m, norte), Patio de los Naranjos (71 × 39,5 m, sur, con la Pila de Meléndez y dos jardines), Patio de las Camelias y Patio de los Canelos (13 × 10 m, laterales).
- Alturas: cornisa 11,6 m (2 pisos de 5,6 m), balaustrada 1,3 m; cuerpo central norte de 3 pisos a 15,2 m (+ frontón 3,2 m); cuerpo central sur con ático a 14,2 m.
- Puerta de Morandé 80 en la fachada oriente, a 18,1 m del extremo norte (punto OSM).

## Fachadas
- **Norte** (calle Moneda / Plaza de la Constitución): cuerpo central saliente 1,6 m, 4 pares de columnas toscanas, portón arqueado con reja (`arch-arched-opening-01`), 3 ventanas con frontoncillos en el 3er piso, cornisa, balaustrada con remates y frontón con medallón.
- **Sur** (Plaza de la Ciudadanía): cuerpo central de 3 vanos con columnas pareadas, Puerta de la Alameda, balcones de fierro, ático con balaustrada, remates y medallón.
- **Oriente y poniente**: ritmo continuo de pilastras; rejas en el piso 1 y balcones en el piso 2.
- 19–20 vanos por lado (≈ 5,5 m), con zócalo de piedra, imposta y cornisa.

## Paleta
Estuco crema-marfil `#e8e0cf`, zócalo `#afa89a`, molduras `#f2ece0`, techos planos `#5c6168`, fierro forjado `#1e2126`, vanos `#2b3640`.

## Técnica
- Kit de edificios `scripts/kit/building_kit.gd`: una malla con una superficie por material (9). ≈ 6 750 triángulos.
- Colisiones simplificadas por ala (`LP.solid_box`) y por cuerpo central.
- Las banderas las pone el mundo (`CivicDistrictBuilder._palace_flags`) para no sumar superficies.
- Naranjos y palmas de los patios: `VegetationSystem` (lista que arma `CivicDistrictBuilder` desde OSM).

## Historial

- 0.2.0 (2026-12-21): rehecho con el kit de edificios sobre las medidas OSM (antes 9 m corrido al norte, invadiendo calle Moneda); patios reales, 4 fachadas con su ritmo, Morandé 80, paleta sobria.
- 0.1.0 (2026-12-21): primera versión.
