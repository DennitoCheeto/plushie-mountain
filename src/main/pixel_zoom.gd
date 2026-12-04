class_name PixelZoom
extends RefCounted
## The zoom stops of spec 05 (§3). Up close, every art pixel is a whole square of screen pixels:
## 4, 3, 2 and 1 on a 1920x1080 screen; on other screens the closest stop is the biggest whole number
## that shows at least as much as 4 does on 1920x1080. Further out than 1 is the far view, in a few
## more stops down to the whole world. The view rests only on these stops; between them it slides.

## Screen pixels per art pixel at the closest stop on a 1920x1080 screen.
const CLOSEST_PIXELS: int = 4
## Each far stop shows this share of the one before.
const FAR_STEP: float = 0.6
## A far stop this close to the whole world is left out (the whole world is the last stop).
const FAR_MARGIN: float = 1.2
## How long a slide from one stop to the next takes.
const SLIDE_SECONDS: float = 0.2

## Screen pixels per view unit (the game's view is 1920x1080, scaled to the window).
var screen_scale: float
## The zoom at which the whole world fits on the screen.
var farthest: float


func _init(new_screen_scale: float, new_farthest: float) -> void:
	screen_scale = new_screen_scale if new_screen_scale > 0.0 else 1.0
	farthest = new_farthest


## Screen pixels per art pixel at the closest stop.
func closest_pixels() -> int:
	return maxi(1, floori(CLOSEST_PIXELS * screen_scale + 0.001))


## The zoom at which one art pixel is `pixels` screen pixels wide.
func zoom_of(pixels: int) -> float:
	return pixels / (PixelArt.ART * screen_scale)


## True when the view is close enough for pixel art (at least one screen pixel per art pixel).
func is_near(zoom: float) -> bool:
	return zoom >= zoom_of(1) * 0.999


## Every stop, closest first.
func stops() -> PackedFloat32Array:
	var result: PackedFloat32Array = []
	for pixels: int in range(closest_pixels(), 0, -1):
		result.append(zoom_of(pixels))
	var zoom: float = zoom_of(1) * FAR_STEP
	while zoom > farthest * FAR_MARGIN:
		result.append(zoom)
		zoom *= FAR_STEP
	if farthest < result[result.size() - 1]:
		result.append(farthest)
	return result


## The stop nearest to `zoom` (compared as ratios, so 0.3 is as near to 0.6 as 1.2 is).
func nearest(zoom: float) -> float:
	var best: float = 1.0
	var off: float = INF
	for stop: float in stops():
		var ratio: float = absf(log(maxf(zoom, 0.0001) / stop))
		if ratio < off:
			off = ratio
			best = stop
	return best


## The next stop out from `zoom` (or in, when `outwards` is false); stays at the last one.
func next(zoom: float, outwards: bool) -> float:
	var all: PackedFloat32Array = stops()
	var at: int = all.find(nearest(zoom))
	return all[clampi(at + (1 if outwards else -1), 0, all.size() - 1)]
