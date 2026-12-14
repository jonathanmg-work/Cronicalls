class_name W

# Conversión entre "píxeles de diseño" (los números originales del juego) y metros 3D.
# El juego sigue pensándose en píxeles (velocidad 120, alcance 24...) y W los pasa a metros.
# El eje X del mundo 2D es X en 3D; el eje Y del mundo 2D (hacia abajo) es Z en 3D.

const S := 1.0 / 32.0        # 1 píxel de diseño = 1/32 de metro
const PX := 0.5 * S          # tamaño de un píxel de textura (el arte está dibujado al doble)

# Cámara 2.5D
const PITCH := 24.0          # inclinación (grados) de la cámara hacia el suelo
const FOV := 50.0            # campo de visión (poco = aspecto más "plano")
const DIST := 11.5           # distancia de la cámara al punto que sigue
const STRETCH := 1.06         # los sprites verticales se estiran para compensar la inclinación

static func to3(v: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(v.x * S, y, v.y * S)

static func xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z) / S

# Distancia en el plano del suelo, en píxeles de diseño.
static func dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length() / S
