# Carabinero de guardia (`chr-carabinero-guard-01`)

Carabinero de la Guardia de Palacio, de pie y firme en la entrada norte de La Moneda (Plaza de la Constitución). NPC estático, no jugable. Serio, mentón alto, mirada al frente. 1,71 m.

Ficha: `CARABINERO` en `scripts/kit/character_catalog.gd`. El generador solo llama a `CK.build(CC.CARABINERO)`.

## Referencia

Según Wikipedia (es), [Guardia de Palacio de Carabineros de Chile](https://es.wikipedia.org/wiki/Guardia_de_Palacio_de_Carabineros_de_Chile), sección «Uniforme», el uniforme de invierno lleva:

- gorra verde, similar a la de los primeros carabineros (1927);
- blusa verde de cuello subido, con el escudo nacional en el brazo derecho;
- terciado blanco cruzado;
- pantalón de montar verde;
- botas negras de montar;
- carabina Mauser modelo 1935 con bayoneta.

El color institucional es verde oliva. En verano, la blusa es blanca.

No se revisaron fotos oficiales. No se verificaron cordones, guantes ni el escudo del brazo, que quedó fuera.

## Decisiones

- **Quepí** (`head.hat.style: kepi`): copa verde que se angosta hacia arriba, banda más oscura, visera de charol, barboquejo negro e insignia dorada.
- **Guerrera** (`top.type: tunic`): cerrada, de cuello alto, con cinco botones dorados y bolsillos de pecho con tapa.
- **Correaje**: terciado blanco (`sash` de una franja) y cinturón blanco con hebilla dorada (`extras: belt`).
- **Pantalón**: verde, del mismo tono que la guerrera, con botas de montar negras (`shoes.type: riding`). El pantalón no tiene el vuelo de un pantalón de montar; queda pendiente.
- **Carabina con bayoneta** (`props: rifle`): en descanso, culata en el suelo junto al pie derecho.
- **Paleta**: verde `#3e4a30`, banda `#2c3622`, blanco `#efeee8`, dorado `#c9a640`, negro `#121214`.
- **Pose**: el clip de locomoción `attention` (firme), agregado a `anim-humanoid-locomotion-01` para cualquier personaje.

Las piezas nuevas son opciones reutilizables del kit: `hat`, `tunic`, `riding`, `belt` y `rifle`.

## Uso en el juego

```gdscript
const Carabinero := preload("res://asset-library/characters/chr-carabinero-guard-01/source/generator.gd")
var guard := NpcBody.new()            # scripts/npc/npc_body.gd (o un Node3D si no necesita física)
guard.setup(Carabinero.build(), 1.7, 0.3)
guard.animator.set_locomotion("attention", 1.0)
```

Sin `NpcBody`, basta con `CharacterAnimator.new(modelo)` y `set_locomotion("attention", 1.0)`.

## Historial

- 0.1.0 (2026-12-21): creado. 3 770 triángulos, 2 superficies. QA: 0 errores. Tiene el aviso «en run baja 0,06 m», que comparten todos los personajes.
