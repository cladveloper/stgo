#!/bin/sh
# Hojas de contacto para la revisión visual y la biblia visual (docs/art/).
# Regenerarlas después de cualquier cambio en los kits o en las fichas y MIRARLAS:
# la validación automática no reemplaza el ojo. Uso: tools/qa/contact_sheets.sh [carpeta]
cd "$(dirname "$0")/../.."
OUT="${1:-docs/art}"
mkdir -p "$OUT"
S=tools/qa/studio.sh
$S "$OUT/protagonistas.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=16 --size=1300x1100
$S "$OUT/protagonistas-espalda.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=200 --size=1300x1100
$S "$OUT/ranas-hombres.png" --asset=chr-frog-office-01 --variants=0-4 --yaw=14 --size=2000x1000
$S "$OUT/ranas-mujeres.png" --asset=chr-frog-office-01 --variants=5-9 --yaw=14 --size=2000x1000
$S "$OUT/ratas-mujeres.png" --asset=chr-rat-zombie-01 --variants=0-4 --yaw=14 --size=2000x1000
$S "$OUT/ratas-hombres.png" --asset=chr-rat-zombie-01 --variants=5-9 --yaw=14 --size=2000x1000
$S "$OUT/especies.png" --asset=chr-bernardo-01,chr-frog-office-01,chr-rat-zombie-01 --yaw=16 --size=1800x1100
$S "$OUT/caras.png" --asset=chr-bernardo-01,chr-eloisa-01,chr-frog-office-01,chr-rat-zombie-01 --yaw=12 --view=head --size=2200x800
$S "$OUT/pose-caminar.png" --asset=chr-bernardo-01,chr-eloisa-01,chr-frog-office-01,chr-rat-zombie-01 --yaw=-30 --anim=walk --t=0.2 --size=2000x1000
$S "$OUT/pose-golpe.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=-30 --anim=punch_right --t=0.14 --size=1300x1000
$S "$OUT/pose-conducir.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=70 --anim=drive_sit --t=0.5 --size=1300x1000
$S "$OUT/taxis.png" --asset=veh-taxi-compact-01,veh-taxi-midsize-01,veh-taxi-old-01 --yaw=-42 --cam=34 --bg=light --size=2200x800 --spacing=1.4
$S "$OUT/carabineros.png" --asset=veh-carabineros-suv-01,veh-carabineros-sedan-01,veh-carabineros-pickup-01,veh-carabineros-camaro-01 --yaw=-42 --cam=34 --bg=light --size=2400x800 --spacing=1.6
for v in veh-bus-red-01 veh-bus-red-electric-01 veh-bus-red-articulated-01; do
	$S "$OUT/$v.png" --asset=$v --yaw=0 --cam=34r --bg=light --size=1600x800
done
$S "$OUT/carabineros-atras.png" --asset=veh-carabineros-suv-01,veh-carabineros-camaro-01 --yaw=140 --cam=34 --bg=light --size=1800x800 --spacing=1.6
$S "$OUT/personajes-santiago.png" --asset=chr-player-01,chr-gabriel-01,chr-sebastian-01,chr-michelle-01,chr-salvador-01 --yaw=16 --size=2400x1000
$S "$OUT/carabineros-familia.png" --asset=chr-carabinero-01 --variants=0-11 --yaw=14 --bg=light --size=3000x1100
$S "$OUT/carabineros-caras.png" --asset=chr-carabinero-01 --variants=0-11 --yaw=12 --view=head --size=3600x800
$S "$OUT/carabinero-guardia.png" --asset=chr-carabinero-guard-01 --anim=attention --t=1 --yaw=16 --size=900x1100
$S "$OUT/ranas-objetos.png" --asset=chr-frog-office-01 --variants=1,7,0,5,6 --yaw=30 --view=torso --size=2400x900
$S "$OUT/ratas-armas.png" --asset=chr-rat-zombie-01 --variants=0,3,2,4,8,9 --yaw=25 --size=2600x1000
$S "$OUT/pose-golpes-fuertes.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=-40 --anim=roundhouse --t=0.29 --size=1400x1000
$S "$OUT/pose-festejo.png" --asset=chr-bernardo-01,chr-eloisa-01 --yaw=15 --anim=kk_cheer --t=0.5 --size=1400x1000
$S "$OUT/edificios.png" --asset=bld-entel-tower-01,bld-universidad-de-chile-01 --yaw=25 --cam=34 --bg=light --size=2200x1200 --spacing=20
ls "$OUT"
