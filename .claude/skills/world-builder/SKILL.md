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
