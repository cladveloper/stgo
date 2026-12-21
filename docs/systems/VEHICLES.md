# Sistema de vehículos

Autos, patrullas y buses sobre una base compartida. Modelos: sedán, 3 taxis, 4 patrullas de Carabineros y 3 buses Red, todos construidos por el kit de vehículos a partir de fichas ([../VEHICLE_PIPELINE.md](../VEHICLE_PIPELINE.md)). Motos: pendiente.

## Componentes (`scripts/vehicles/`)

| Archivo | Componente | Responsabilidad |
|---|---|---|
| `vehicle_config.gd` | VehicleConfiguration | Todos los parámetros (recurso). |
| `vehicle_presets.gd` | Presets | `sedan()`, `taxi(clave)`, `police(tipo)`, `bus(tipo, recorrido)`. `from_catalog()` copia la geometría (ruedas, asiento, puerta) desde la ficha del modelo. |
| `vehicle.gd` | VehicleController | `RigidBody3D`: input del conductor, cuerpo, colisiones, turbo, choques, enderezado; reúne los demás componentes. |
| `vehicle_physics.gd` | VehiclePhysics | Suspensión por rayos, neumáticos, dirección asistida, frenos, aerodinámica. |
| `vehicle_transmission.gd` | VehicleTransmission | RPM, curva de torque, caja automática R/N/1–5. |
| `vehicle_camera.gd` | VehicleCamera | Cámara de conducción. |
| `vehicle_interaction.gd` | VehicleInteraction | Detectar, subir y bajar. |
| `vehicle_hud.gd` | VehicleHUD | Velocímetro y tablero. |
| `vehicle_audio.gd` | VehicleAudio | Motor, neumáticos y choques sintetizados. |
| `vehicle_effects.gd` | VehicleEffects | Ruedas, luces de freno, humo. |

`vehicle.gd` construye el modelo y sus cajas de colisión desde la ficha (`config.model_key`); el contrato modelo ↔ vehículo está en [../VEHICLE_PIPELINE.md](../VEHICLE_PIPELINE.md) y lo verifica `assetctl.py qa`.

## Controles

| Tecla | A pie | Conduciendo |
|---|---|---|
| E | Subir (cerca de la puerta del conductor) | Bajar (bajo 22 km/h) |
| W / S | Moverse | Acelerar / frenar y luego reversa |
| A / D | Moverse | Girar |
| Espacio | Saltar | Freno de mano |
| Shift | Correr | Turbo (mientras dure la carga) |
| Mouse | Cámara | Orbitar la cámara (vuelve sola detrás del auto) |
| Z / X | Girar la cámara | — |

El giro de cámara con teclado pasó de Q/E a **Z/X** porque E ahora es subir y bajar. Al conducir, el controlador a pie está desactivado: no ataca, no esquiva, no cambia de personaje y los mobs lo ignoran.

## Subir y bajar (VehicleInteraction)

Es una máquina de estados con tiempos fijos, sin callbacks sueltos: `ON_FOOT → ENTERING → DRIVING → EXITING → ON_FOOT`.

1. **Detectar**: a ≤ 2,4 m de la puerta del conductor, con el jugador en un estado libre (en el suelo y sin golpear), aparece un Label3D «E · Conducir» sobre la puerta.
2. **Entrar** (0,8 s):
   - el jugador camina hasta la puerta mirando al auto (clip `walk`);
   - luego se desliza al asiento mientras pasa a `drive_sit`.
   - Desde el inicio se desactivan su física y su colisión.
3. **Conducir**:
   - el jugador sigue la transformación del asiento cada cuadro;
   - se activan la cámara del vehículo y el HUD, y arranca el motor (audio).
4. **Salir** (bajo `exit_max_kmh`, 0,45 s): busca un espacio libre en este orden:
   - el lado del conductor, el otro lado, atrás, adelante y dos posiciones más alejadas;
   - en cada uno prueba una cápsula del tamaño del jugador y que haya suelo debajo;
   - como último recurso, el techo.
5. **Al terminar**: el jugador recupera física, colisión, cámara (detrás de él) y estado `idle`.

## Física (VehiclePhysics)

- **Suspensión**: un rayo por rueda, con resorte y amortiguador. La carga de cada rueda es la fuerza de su resorte, y de ahí sale la **transferencia de peso real**: al frenar carga adelante, al acelerar atrás, al girar afuera. Barra estabilizadora por eje.
- **Neumáticos**:
  - la fuerza lateral es proporcional al deslizamiento, con tope en carga × fricción;
  - **tracción trasera**: al superar el límite, la cola se suelta;
  - el **freno de mano** multiplica el agarre trasero por `drift_factor` y frena las traseras.
- **Dirección**: el ángulo máximo baja con la velocidad (34° → 7°). Una **asistencia de estabilidad** frena el giro sobre sí mismo que excede lo que pide el volante; con freno de mano se reduce para dejar derrapar.
- **Resistencias**: aire (v²), rodadura (v) y carga aerodinámica (v²).
- **Colisiones**: el chasis y el habitáculo son cajas de `RigidBody3D`, con CCD activado. Un choque se detecta como pérdida brusca de velocidad: sacude la cámara y suena un golpe.
- **Enderezado**: si queda volcado y casi detenido durante 1,5 s, se endereza.

## Transmisión (VehicleTransmission)

- **RPM**: con marcha puesta, salen de la velocidad real de las ruedas × relación × diferencial; en neutro suben libres con el acelerador.
- **Torque**: curva con máximo hacia el 65 % del rango y caída al corte.
- **Cambios automáticos**: sube sobre 6.000 rpm y baja bajo 2.500. Cada cambio corta la tracción 0,2 s; ese tirón es parte de la sensación, y el audio baja un instante.
- **Marchas**: N detenido sin acelerar; R al mantener S detenido (hasta 28 km/h).

## HUD (VehicleHUD)

Dial de 270° con aguja, arco de velocidad y marcas cada 20 km/h; al centro, número grande, km/h y la marcha (R/N/1–5, resaltada al cambiar). Además:
- arco de RPM con zona roja;
- nombre del vehículo y "MÁX km/h";
- "(P) FRENO DE MANO";
- barra de turbo.

**Todo se lee cada cuadro del estado físico**, sin valores simulados: el número es `round(speed_kmh())` (verificado contra la física en la prueba V5). Aparece y desaparece con un fundido de 0,25 s. Sin combustible: no se implementó.

## Cámara (VehicleCamera)

- **Seguimiento**: detrás del auto, con retraso; lo sigue al conducir en reversa.
- **Velocidad**: la distancia pasa de 5 m a 7,4 m y el FOV de 64° a 80° (curva ^1,4).
- **Aceleración**: al acelerar la cámara se queda atrás y al frenar se adelanta.
- **Vibración**: sobre 90 km/h y en los choques (trauma).
- **Mouse**: órbita horizontal y vertical que vuelve al centro tras 1,2 s sin moverlo.
- **Paredes**: un SpringArm3D evita atravesar edificios.

## Audio (VehicleAudio)

El proyecto no tiene archivos de sonido, así que todo se sintetiza en tiempo real con `AudioStreamGenerator` a 22.050 Hz:
- **motor**: armónicos a la frecuencia de encendido (RPM/60 × 2), con más armónicos al acelerar y una caída en cada cambio;
- **neumáticos**: ruido proporcional al deslizamiento trasero;
- **choques**: ráfaga de ruido que decae.

Solo suena con conductor. **Verificado** que la frecuencia sigue las RPM (prueba V13). **No verificado**: cómo suena; falta escucharlo.

## Parámetros (`vehicle_config.gd`)

| Grupo | Parámetros (valores del sedán) |
|---|---|
| Motor | `max_speed_kmh` 150, `acceleration` 1.0, `engine_torque` 260 Nm, `idle_rpm` 900, `redline_rpm` 6800 |
| Transmisión | `shift_up_rpm` 6000, `shift_down_rpm` 2500, `gear_ratios` [3.8, 2.45, 1.72, 1.3, 1.0], `reverse_ratio` 3.1, `final_drive` 3.5, `shift_time` 0.2 s |
| Turbo | `turbo_multiplier` 1.4, `turbo_capacity` 3 s, `turbo_regen` 0.35/s |
| Frenos y dirección | `braking` 11000 N, `max_steer_deg` 34, `high_speed_steer_deg` 7, `steering_sensitivity` 1.0, `steering_speed` 3.2 rad/s, `stability_assist` 0.55 |
| Neumáticos | `grip` 1.0, `tire_friction` 1.25, `drift_factor` 0.35, `rear_grip` 0.92 |
| Masa y suspensión | `mass` 1250 kg, `suspension_rest` 0.3 m, `suspension_travel` 0.2 m, `suspension_stiffness` 52000, `suspension_damping` 4500, `anti_roll` 9000, `center_of_mass_y` -0.25 |
| Aerodinámica | `drag` 0.42, `rolling_resistance` 14, `downforce` 1.2 |
| Geometría | `wheel_radius`, `wheelbase`, `track`, `seat`, `door` (vienen de la ficha); `wheel_drop` 0.2 |
| Modelo | `model_key` (clave del catálogo), `model_params` |

El taxi cambia: 135 km/h, 1380 kg, 240 Nm, suspensión más blanda, más derrape (0.42) y turbo de 2 s.

## Pruebas

Comando: `$GODOT --path . -- --capture=<tag> [--tests=vehicles] [--telemetry]`. `--telemetry` imprime cada medio segundo la velocidad, la marcha, las RPM, la fuerza motriz y la carga de cada rueda.

| # | Prueba | Resultado medido |
|---|---|---|
| V1 | Al acercarse aparece «E · Conducir» | PASS |
| V2 | Transición animada (caminar, sentarse) | PASS, 0,82 s, conductor exactamente en el asiento |
| V3 | Respuesta inmediata | PASS, ~4 km/h a los 0,25 s |
| V4 | Velocidad progresiva | PASS, 0 → 57 km/h en ~2,5 s y cambio a 2.ª |
| V5 | Velocímetro = física | PASS, diferencia ≤ 1,5 km/h en 10 muestras |
| V6 | Frenado | PASS, de ~40 km/h a 0 en ~1,1 s |
| V7 | Reversa | PASS |
| V8 | Cámara detrás del auto | PASS |
| V9 | Choca con la iglesia sin atravesarla | PASS |
| V10 | Baja sin quedar atrapado | PASS |
| V10b | Puerta contra un muro: baja por el otro lado | PASS |
| V11 | Recupera controles y cámara | PASS |
| V12 | HUD aparece y desaparece | PASS |
| V13 | Frecuencia del motor según RPM | PASS |
| V14 | Freno de mano + giro = derrape | PASS |

**Límite medido**: en la plaza actual (140 m), la recta más larga no alcanza para llegar a 120 km/h. Las diferencias de sensación a 120 km/h (FOV, distancia, vibración) están implementadas, pero no se verificaron en una recta real. Falta un mapa con calles.

## Manejo medido por vehículo (`assetctl.py drive`)

`tools/godot/vehicle_drive_test.gd` conduce cada vehículo en suelo plano y falla si sale del rango de su clase (constante `TARGETS`). Medición del 2026-12-21:

| Vehículo | Clase | 0→50 km/h (s) | Frenado desde 50 (m) | Radio de giro (m) | Inclinación (°) | Reversa (m/s) |
|---|---|---|---|---|---|---|
| Sedán | car | 2,2 | 9,9 | 4,7 | 0,6 | 7,8 |
| Taxi compacto | car | 2,7 | 11,2 | 5,1 | 0,7 | 7,8 |
| Taxi mediano | car | 2,9 | 11,2 | 5,4 | 0,7 | 7,2 |
| Taxi antiguo | car | 2,6 | 11,3 | 4,9 | 0,8 | 7,8 |
| Carabineros sedán | car | 2,0 | 9,8 | 4,7 | 0,7 | 7,8 |
| Carabineros SUV | truck | 3,1 | 9,9 | 6,2 | 0,7 | 6,5 |
| Carabineros camioneta | truck | 3,1 | 9,9 | 6,4 | 1,0 | 6,5 |
| Carabineros Camaro | sport | 1,7 | 9,9 | 5,1 | 0,7 | 7,8 |
| Bus Red | bus | 11,1 | 11,2 | 10,2 | 0,2 | 5,4 |
| Bus Red eléctrico | bus | 7,1 | 12,0 | 10,3 | 0,2 | 6,8 |
| Bus Red articulado | bus_long | 10,6 | 15,1 | 11,3 | 0,2 | 5,4 |

Rangos por clase: `car` 0→50 en 2–5 s, radio 3,5–7,5 m; `sport` 1,4–3,2 s; `truck` 2,6–6,5 s, radio 4,8–9 m; `bus` 6,5–13 s, radio 9–14 m, frenado 9–24 m; `bus_long` 8–16 s, radio 9,5–16 m. Son rangos de juego (manejo ágil), no de simulador: lo que importa es que cada clase se sienta distinta y en el orden correcto. En el giro de prueba el remolque del articulado llega a 32°.

Hallazgos de esta prueba, corregidos:
- **Vehículo dormido**: un auto estacionado entra en reposo físico y dormido ignoraba la fuerza del motor (al subir no aceleraba hasta dar reversa). `set_driver()` ahora lo despierta y le impide dormirse con conductor.
- **Chasis a ras de suelo**: la caja de colisión empezaba al borde del modelo y podía rozar el suelo al cabecear; ahora parte 10 cm más arriba.
- El articulado necesitaba más torque (2 100 Nm) para llegar a 50 km/h.

## Cámara según el tamaño

`VehicleCamera` toma distancia, altura, punto de mira e inclinación de la configuración (`cam_*`). `from_catalog()` los calcula para vehículos de más de 6 m: un bus de 12 m se mira desde ~11 m y 3,5 m de alto, el articulado desde ~17 m, apuntando al centro de la carrocería. Los autos conservan 5–7,4 m.

## Bus articulado

El cuerpo trasero es el nodo `Trailer`, con origen en la rótula. `VehicleEffects._update_trailer()` lo trata como un acoplado: conserva su rumbo en el mundo y lo corrige con la velocidad lateral de la rótula dividida por la distancia a su eje (tope ±43°); en reversa tiende a cerrarse, como uno real. Su caja de colisión gira con él (`vehicle.set_trailer_angle`). La física de ruedas sigue siendo la de los dos ejes del cuerpo delantero.

## Pendiente

- **Motocicletas**: preset y física propia (inclinación visual al girar, una rueda por eje, equilibrio simplificado), cámara más cercana y pose del conductor.
- **Buses y patrullas**: manejo medido y dentro de rango (tabla de arriba), pero **nadie lo ha probado conduciendo a mano en la plaza**, y las pruebas V1–V14 siguen usando el sedán. El remolque del articulado no tiene ruedas con física propia: no empuja ni frena al cuerpo delantero. El articulado se comporta como un cuerpo rígido de 18 m.
- **Colectivos**.
- Combustible, luces delanteras como SpotLight (de día no hacen falta) y animación del volante según la dirección.
