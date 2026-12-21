# Luminaria (`fur-street-lamp-01`)

Poste cuadrado grafito de 5,6 m con brazo de 1,1 m hacia +Z, que en el juego apunta a la calle.

- **Geometría:** `street_lamp_parts()` en `scripts/kit/furniture_kit.gd`.
- **En el juego:** `street_sign_system.gd` las funde todas en una malla por material (`KF.append` / `KF.commit`, nodo `Streetlights`), así que siguen costando un draw call.
- **Cambio:** antes el brazo quedaba siempre alineado al eje X, sin importar la calle. Ahora cada luminaria gira para que el brazo apunte a la calzada.

## Historial
- 0.1.0 (2026-12-21): registrado. La geometría se movió desde `street_sign_system.gd` al kit.
