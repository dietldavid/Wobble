class_name Fahrt
extends Node3D
## Etwas, das Klecks führt: Stromschnelle, Walrücken, Strudel. Solange player.ride gesetzt ist,
## bestimmt drive() seine Bewegung; danach gelten wieder Laufen, Springen und Schwimmen.
## Kamera: level.camera.stage = Callable, siehe FollowCamera.

signal began
signal ended


func begin(p: Player) -> void:
	if p.ride == self:
		return
	if p.ride:
		(p.ride as Fahrt).finish(p)
	p.ride = self
	p.stomp = Player.Stomp.NONE
	began.emit()


## Klecks loslassen; push = Tempo, mit dem er weiterfliegt.
func finish(p: Player, push := Vector3.ZERO) -> void:
	if p.ride != self:
		return
	p.ride = null
	p.velocity = push
	p.visual.basis = Basis.IDENTITY
	p._leave_ground()
	ended.emit()


## Ein Physikschritt. false = Klecks bewegt sich in diesem Schritt normal.
func drive(_p: Player, _delta: float) -> bool:
	return false


## Haltung wie Form.pose().
func pose() -> Dictionary:
	return {}


## Blickrichtung (rad), INF = Klecks dreht sich selbst.
func facing() -> float:
	return INF
