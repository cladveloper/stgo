extends RefCounted
## GeographicDataImporter: carga los datos geográficos cacheados de OpenStreetMap
## para el sector Santiago Centro (data/osm/santiago_centro.json) y expone
## utilidades de conversión entre coordenadas geográficas (WGS84) y locales.
##
## Atribución: © OpenStreetMap contributors (ODbL).

const DATA_PATH := "res://data/osm/santiago_centro.json"

var raw_data: Dictionary = {}
var sector: Dictionary = {}
var bounds_local: Dictionary = {}
var roads: Array = []
var intersections: Array = []
var traffic_signals: Array = []
var crossings: Array = []
var bus_stops: Array = []
var street_furniture: Array = []
var trees: Array = []
var blocks: Array = []

var origin_lat := -33.4407
var origin_lon := -70.6533
var _meters_per_deg_lat := 110913.0
var _meters_per_deg_lon := 111320.0 * cos(deg_to_rad(-33.4407))


func load_cached(path := DATA_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[GeographicDataImporter] No se pudo abrir %s (err=%d)" % [path, FileAccess.get_open_error()])
		return false
	var text := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[GeographicDataImporter] JSON inválido en %s" % path)
		return false
	raw_data = parsed
	sector = raw_data.get("sector", {})
	bounds_local = sector.get("bounds_local", {})
	origin_lat = float(sector.get("origin_lat", origin_lat))
	origin_lon = float(sector.get("origin_lon", origin_lon))
	_meters_per_deg_lon = 111320.0 * cos(deg_to_rad(origin_lat))

	roads = raw_data.get("roads", [])
	intersections = raw_data.get("intersections", [])
	traffic_signals = raw_data.get("traffic_signals", [])
	crossings = raw_data.get("crossings", [])
	bus_stops = raw_data.get("bus_stops", [])
	street_furniture = raw_data.get("street_furniture", [])
	trees = raw_data.get("trees", [])
	blocks = raw_data.get("blocks", [])
	return true


func latlon_to_local(lat: float, lon: float) -> Vector3:
	var x := (lon - origin_lon) * _meters_per_deg_lon
	var z := -(lat - origin_lat) * _meters_per_deg_lat
	return Vector3(x, 0.0, z)


func local_to_latlon(pos: Vector3) -> Vector2:
	var lon := origin_lon + pos.x / _meters_per_deg_lon
	var lat := origin_lat - pos.z / _meters_per_deg_lat
	return Vector2(lat, lon)


func is_inside_sector(pos: Vector3, margin := 40.0) -> bool:
	var wx := float(bounds_local.get("west_x", -440.0)) - margin
	var ex := float(bounds_local.get("east_x", 480.0)) + margin
	var nz := float(bounds_local.get("north_z", -490.0)) - margin
	var sz := float(bounds_local.get("south_z", 425.0)) + margin
	return pos.x >= wx and pos.x <= ex and pos.z >= nz and pos.z <= sz
