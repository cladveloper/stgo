# Mástil con bandera chilena (`fur-flagpole-chile-01`)

Mástil grafito con remate dorado y bandera chilena: cuartel azul con estrella blanca de 5 puntas, franja blanca y franja roja. El paño ondea con `shaders/flag_wind.gdshader`; el GLB lleva solo los colores.

- **Parámetros:** `pole_height` (6,5 m), `flag_w`, `flag_h`, `giant` (Bandera Bicentenario: mástil grueso, grilla 24×12, ondeo lento) y `phase`.
- **Geometría:** `build_flagpole()` en `scripts/world/chilean_flag.gd`, la misma que llaman `civic_district_builder.gd` y `plaza_de_armas_builder.gd`, con la firma intacta.
- **Categoría:** al principio se propuso `prop-chilean-flag-01`, pero un mástil de 6–8 m pasa el máximo de 5 m de props. Es mobiliario urbano.
- **Cambios en `chilean_flag.gd`:**
  - la bandera normal baja de una grilla de 16×8 a 12×6, para quedar bajo los 300 triángulos;
  - el remate baja de 8×4 a 6×3;
  - se corrigió el orden de la cara trasera de la estrella (tenía la normal invertida).
  La gigante no cambia.

## Historial
- 0.1.0 (2026-12-21): registrado.
