class_name Geo
extends RefCounted
## Rechnen auf der Kugel.

## Aufrecht auf der Kugel, Vorderseite (+Z) zeigt nach front
static func stand(up: Vector3, front: Vector3) -> Basis:
	var z := flat(front, up)
	return Basis(up.cross(z), up, z)


static func flat(v: Vector3, up: Vector3) -> Vector3:
	var f := v - up * v.dot(up)
	if f.length_squared() < 0.000001:
		f = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.UP)
	return f.normalized()


## Richtung, die von d aus x Meter nach Osten und y Meter nach Norden liegt
static func offset(d: Vector3, x: float, y: float) -> Vector3:
	var north := flat(Vector3.UP, d)
	var east := north.cross(d)
	return (d + (east * x + north * y) / Balance.RADIUS).normalized()


static func dist(a: Vector3, b: Vector3) -> float:
	return a.normalized().angle_to(b.normalized()) * Balance.RADIUS
