# Objetos de mano (`prop-hand-objects-01`)

Objetos que los personajes llevan en la mano: la clave `props` de su ficha en `scripts/kit/character_catalog.gd`. Se registran para que estén en la biblioteca y se puedan buscar y ver uno por uno.

## Variantes

| # | Objeto | Quién lo usa |
|---|---|---|
| 0 | Maletín (`briefcase`) | rana Gerente |
| 1 | Cartera (`handbag`) | rana Jefa |
| 2 | Lonchera (`lunchbox`) | sin uso actual |
| 3 | Café (`coffee`) | ranas Trasnochado y Del Café |
| 4 | Carpeta (`folder`) | rana Jefe de sección |
| 5 | Cuaderno o libreta (`notebook`) | rana Profe; carabineros Sargento gordo y Carabinera de tránsito |
| 6 | Planilla (`clipboard`) | ranas Practicante y Ejecutiva |
| 7 | Papeles (`papers`) | rana Abuelo |
| 8 | Bastón (`cane`) | rata Tata (como arma) |
| 9 | Radio (`radio`) | carabineros Flaco larguirucho y Flaco con lentes |
| 10 | Luma (`baton`) | carabinero Grandote de patrulla |
| 11 | Carabina con bayoneta (`rifle`) | Carabinero de guardia |

Cada variante tiene su render en `renders/vNN-<nombre>.png`. La hoja con todas es `renders/variants.png`, que también se usa como preview.

## Cómo se construye

- **Forma:** `generator.gd` solo llama a `Props.standalone(kind)` de `scripts/kit/character_props.gd`, que reutiliza `_shape`. Es exactamente la misma forma que se ve en la mano del personaje.
- **Orientación:** cada objeto se dibuja como queda con el brazo en su pose de agarre. Por eso el maletín cuelga y la carabina está de pie.
- **Pivote:** al centro de la base.
- **Pose de agarre y de uso:** `HOLDS` en el mismo archivo. La aplica `scripts/character/prop_carry.gd`.

Un objeto nuevo va al kit, con una entrada en `HOLDS` y una rama en `_shape`. Después se agrega su nombre a `KINDS` en el generador, a `VARIANT_COUNT` y a `manifest.variants`.

## Historial

- 0.1.0 (2026-12-21): registrado. La geometría ya existía en el kit.
