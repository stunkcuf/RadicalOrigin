extends RefCounted
## A reliable, optional compatibility announcement, not a new save or RPC.
## A legacy authority never sends this packet; never guess its build number.
const BUILD=3069
const VERSION="0.30.69"
const FEATURE=370151

static func packet()->PackedInt32Array:
	return PackedInt32Array([FEATURE,BUILD])

static func read(packet_:PackedInt32Array)->int:
	if packet_.size()!=2 or packet_[0]!=FEATURE or packet_[1]<3000 or packet_[1]>999999999: return -1
	return packet_[1]

static func status(realm_build:int)->String:
	return "Client %d  •  Realm %s"%[BUILD,"unreported" if realm_build<0 else str(realm_build)]

static func services(trail:bool,local:bool)->String:
	return ("%s  •  Trail services %s"%["Local" if local else "Shared realm","ready" if trail else "unavailable"])
