---
name: prop-creator
description: Crear o modificar props, mobiliario urbano y decals low poly (prefijos prop-, fur-, dec-). Usar junto a 3d-asset-manager.
---

# prop-creator

## Cuándo activar
Bancas, faroles, basureros, quioscos, señalética (`fur-` en `street-furniture/`), objetos sueltos (`prop-` en `props/`) y decals (`dec-`).

## Leer primero
3d-asset-manager, `docs/ART_DIRECTION.md`.

## Herramientas
3d-asset-manager. Base existente: `fur-bench-01`.

## Flujo
1. Buscar; preferir una variante paramétrica antes que un asset nuevo.
2. Modelar con 1–6 primitivas; los detalles finos se leen por color, no por geometría.
3. Agregar colisión si el jugador puede chocar con el prop.

## Restricciones
Menos de 300 triángulos; escala humana (banca: 0.45–0.5 m de alto). Pivote en el centro de la base, frente hacia +Z. Los decals son planos con offset de 0.01 m; sin texturas, salvo que se autorice.

## Nombres
`fur-<tipo>-<NN>`, `prop-<tipo>-<NN>`, `dec-<tipo>-<NN>`.

## Exportación
Estándar.

## Checklist
- [ ] Tamaño comparado con el personaje
- [ ] Colisión adecuada
- [ ] Checklist del 3d-asset-manager

## Documentación
`asset.md`.
