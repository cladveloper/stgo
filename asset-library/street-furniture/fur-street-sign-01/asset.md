# Letrero de esquina (`fur-street-sign-01`)

Poste de esquina de Santiago Centro con una placa por calle. Cada placa es negra (#181b20) con borde blanco, nombre en mayúsculas y numeración de cuadra a +X, y lleva una placa de flecha a -X (→ en sentido único, ↔ en doble sentido). El texto va por ambas caras con Label3D.

- **Geometría:** `street_sign()` en `scripts/kit/furniture_kit.gd`. La usa `scripts/world/street_sign_system.gd` con las calles reales de cada esquina; cada placa se gira según el vector de su calle.
- **Parámetro:** `plates: [{name, range, oneway, rot_y (grados), y}]`.
- **Pivote:** al pie del poste. Las placas salen hacia un lado.

## Historial
- 0.1.0 (2026-12-21): registrado. La geometría se movió desde `street_sign_system.gd` al kit.
