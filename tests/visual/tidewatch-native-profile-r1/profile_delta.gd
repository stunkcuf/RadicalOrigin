extends RefCounted
## Diagnostic ONLY. Positive, smooth, terrain-conforming profile.
## Authoring trial, not approved shape or production mount.
static var center:=Vector2.ZERO
static var radii:=Vector2.ONE
static var amplitude:=0.
static func configure(p:Vector2,r:Vector2,h:float)->void:
	center=p
	radii=r
	amplitude=h
static func vertex(p:Vector3)->float:
	var q:Vector2=(Vector2(p.x,p.z)-center)/radii
	var d:=q.length_squared()
	return amplitude*pow(1.-d,2.) if d<1. else 0.
static func sample(p:Vector3)->float:
	# Match Godot's current 2m BasinGround triangulation exactly. Add identical
	# piecewise delta to actor/legacy-scatter sample and each actual terrain vertex.
	var base:=Vector3(floorf(p.x/2.)*2.,0,floorf(p.z/2.)*2.)
	var uv:=Vector2(p.x-base.x,p.z-base.z)*.5
	var b:=vertex(base+Vector3.RIGHT*2.)
	var c:=vertex(base+Vector3.BACK*2.)
	if uv.x+uv.y<=1.:return vertex(base)*(1.-uv.x-uv.y)+b*uv.x+c*uv.y
	return vertex(base+Vector3(2,0,2))*(uv.x+uv.y-1.)+b*(1.-uv.y)+c*(1.-uv.x)
