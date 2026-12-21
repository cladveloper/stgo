# Semáforo de Santiago (`fur-traffic-light-01`)

Poste grafito con brazo en voladizo hacia -X. La cabeza Norte-Sur está en la punta y la Este-Oeste en el poste, girada 90°.

- **Cabezas:** caja grafito con tres lentes hexagonales. Apagados son rojo, ámbar y verde oscuros; el encendido es emisivo (`KF.lens_on`). Cada lente tiene una visera inclinada encima.
- **Parámetros del preview:** `ns` / `ew` eligen el lente encendido de cada cabeza (`r`, `y`, `g` o vacío). Por defecto, rojo en las dos: una luz distinta en cada cabeza suma materiales y pasa el máximo de 4 superficies.
- **Geometría:** `traffic_light_parts()` en `scripts/kit/furniture_kit.gd`, la misma fuente que usa `scripts/world/traffic_light_system.gd`. Pone uno por esquina con semáforos OSM y cambia el material de los lentes (tags `ns_r` … `ew_g`) según la fase.
- **Presupuesto:** 276 triángulos y 4 superficies (grafito y los tres colores de lente).
- **Pivote:** al pie del poste, donde se ancla. QA avisa que el centro está desplazado.

## Historial
- 0.1.0 (2026-12-21): registrado, con la geometría movida desde `traffic_light_system.gd` al kit. Después se rehízo la cabeza (lentes de color, viseras), porque antes las tres luces no se distinguían.
