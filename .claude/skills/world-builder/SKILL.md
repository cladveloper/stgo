---
name: world-builder
description: Componer o modificar el mundo del juego (ubicación de edificios, vegetación, props, límites) en scripts/main.gd usando assets de la biblioteca.
---

# world-builder

## Cuándo activar
Agregar, mover o quitar elementos del mundo; nuevas zonas o calles; cambios de layout de la plaza.

## Leer primero
`docs/WORLD_DESIGN.md`, `docs/ARCHITECTURE.md`, 3d-asset-manager (para buscar assets).

## Herramientas
`assetctl.py search|where`, modo captura del juego.

## Flujo
1. Buscar el asset en la biblioteca; si no existe, activar la skill creadora correspondiente.
2. Instanciarlo en `scripts/main.gd` con un `preload` a su `source/generator.gd`, más posición y rotación. **No** copiar geometría en `main.gd`.
3. Respetar los corredores de circulación de `WORLD_DESIGN.md` (alrededor de la iglesia, ≥ 4 m).
4. Capturar (`--capture`) y revisar que no haya colisiones que bloqueen el paso ni cámaras atrapadas.
5. Regenerar el registro (cambian las referencias de escena).

## Restricciones
Área jugable de ±70 m (muros invisibles). Nada dentro del anillo de nubes (> 150 m). Mantener los FPS de captura.

## Nombres
Nodos de instancia en PascalCase descriptivo (`Iglesia`, `CasaNorte01`).

## Exportación
No aplica.

## Checklist
- [ ] Solo usa assets registrados
- [ ] Caminable alrededor de los edificios
- [ ] Capturas y FPS revisados
- [ ] `docs/WORLD_DESIGN.md` actualizado; registro regenerado

## Documentación
`docs/WORLD_DESIGN.md` (mapa y lista de instancias).

## Aprendizajes de Santiago Centro y Barrio Cívico
- **Mallas hijas con `LP.bake()`**: nunca anidar un `MeshInstance3D` como hijo directo de otro `MeshInstance3D` si el nodo padre pasa por `LP.bake()`; `LP.bake()` libera los `MeshInstance3D` en recorrido y falla al visitar hijos ya liberados. Usar un `Node3D` contenedor con hermanos (p. ej. `ChileanFlag` con paño y estrella como hermanos).
- **Banderas con viento**: usar `shaders/flag_wind.gdshader` + `scripts/world/chilean_flag.gd` (UV.x = 0 fijo al mástil, UV.x = 1 máximo movimiento; estrella blanca de 5 puntas con UV reales para acompañar la onda). Banderas gigantes (Bicentenario) usan `wind_speed` más lento (`1.55` vs `3.4`).
- **Edificios históricos de Santiago**: comparar siempre con fotos reales antes de modelar (p. ej. La Moneda tiene techos planos tras balaustrada con remates, cuerpo central de 3 pisos sin frontón gigante y ventanas con relieve real de marco, reja y balcón).
- **Entorno cívico**: usar pavimento de piedra/concreto (nunca arena), prados verdes geométricos, espejos de agua, luminarias y bloques ministeriales del Barrio Cívico para enmarcar la escala real del sector.
- **Red vial única y cero invasiones**: `RoadSystem` es la fuente única para calzadas, conectividad (`analyze_connectivity()`) y despeje (`is_on_road()`, `push_off_road()`). Ningún edificio, poste, señal o árbol puede invadir la calzada. Validar siempre con `tools/godot/validate_road_network.gd`.
