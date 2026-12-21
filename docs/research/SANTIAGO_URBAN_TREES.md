# Estudio del Arbolado Urbano de Santiago de Chile

Referencia botánica para modelar y poblar la vegetación 3D low-poly de **Santiago Centro** (calles, veredas, bandejones, Plaza de la Constitución, Plaza de la Ciudadanía y Plaza de Armas).

## 1. Datos de censos reales de Santiago
Estudios del arbolado urbano del Gran Santiago (Facultad de Ciencias Forestales de la Universidad de Chile, proyectos FONDECYT y catastros de parques metropolitanos publicados en *Chloris Chilensis*) muestran que aproximadamente el **85–86 %** del arbolado urbano corresponde a especies exóticas introducidas y el **14–15 %** a especies nativas, con una transición reciente hacia árboles nativos de menor consumo hídrico en nuevas plantaciones municipales.

## 2. Especies seleccionadas para el juego (6 especies arbóreas + arbustos y flores)

| # | Especie | Nombre científico | Presencia real en Santiago | Silueta y características 3D low-poly | Ubicación principal en el mapa |
|---|---|---|---|---|---|
| 1 | **Plátano oriental** | *Platanus × acerifolia* / *orientalis* | ~14 % en parques y avenidas tradicionales; árbol de sombra más icónico del centro. | Tronco alto grisáceo-crema moteado que se bifurca en 3–4 ramas gruesas ascendentes; copa amplia abovedada y estratificada verde medio-oliva (`11–14 m`). | Veredas anchas, Parque/Alameda, borde Plaza de la Constitución. |
| 2 | **Quillay** | *Quillaja saponaria* | Especie **nativa #1** (~13,8 % en parques urbanos, ~20,9 % en cerros isla). | Tronco oscuro rugoso ramificado; copa siempreverde densa, redondeada-irregular en capas verde esclerófilo profundo (`7–10 m`). | Plazas cívicas, veredas y bandejones. |
| 3 | **Liquidámbar** | *Liquidambar styraciflua* | ~6,3 %, una de las especies de mayor crecimiento en alineación de calles en Santiago. | Tronco recto esbelto; copa piramidal-ovalada muy ordenada con tonos verde brillante a ámbar otoñal suave (`9–12 m`). | Veredas de calles del centro (Morandé, Teatinos, Agustinas, Huérfanos). |
| 4 | **Ciruelo de flor** | *Prunus cerasifera 'Pissardii'* | ~4,0 % en calles y veredas (característico por su follaje burdeo). | Tronco delgado oscuro; copa compacta en vaso/abanico de follaje **púrpura-burdeo** (`5–7 m`). | Veredas residenciales y comerciales del centro. |
| 5 | **Palma chilena / canaria** | *Jubaea chilensis* / *Phoenix canariensis* | Patrimonio histórico emblemático de Plaza de Armas y la Alameda. | Estípite grueso columnar gris-pardo anillado (`8–13 m`) coronado por 14–16 frondas pinnadas arqueadas en dos niveles. | **Plaza de Armas** (arboleda icónica), bandejón de la Alameda y Plaza de la Ciudadanía. |
| 6 | **Jacarandá** | *Jacaranda mimosifolia* | Presencia ornamental selecta en plazas y avenidas céntricas. | Tronco y ramas abiertas irregulares; copa extendida con racimos de floración **violeta-azul** (`8–10 m`). | Acento ornamental en Plaza de Armas y Plaza de la Constitución. |

Además, se incluyen **arbustos ornamentales bajos** (boj / pittosporum en bordes de jardineras y tazas) y **macizos de flores** (cardenales, rayito de sol y lavanda) presentes en los prados de Plaza de la Constitución y Plaza de Armas.

## 3. Reglas de emplazamiento y rendimiento
- **Tazas de árbol (`alcorques`)**: los árboles de vereda nacen sobre suelo/tierra vegetal en la franja exterior de la vereda, nunca sobre el asfalto.
- **Despeje estricto**: cada instancia verifica `SpatialOccupancy` y `not road_system.is_on_road(pos, 1.1)` (cero invasiones en calzada y cero choques con postes/letreros).
- **Visibilidad cívica**: no se plantan árboles altos en el eje visual directo frente a la fachada norte de La Moneda ni frente a los portales de la Catedral.
- **MultiMesh**: todas las especies se instancian mediante `MultiMeshInstance3D` (1 draw call por especie, sin texturas, colores por vértice).
