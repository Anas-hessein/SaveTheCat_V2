extends Node

signal player_health_chnaged(current: int, max_hp:int)
signal player_died

var playerBody: Player = null

const LAYER_PLAYER_HITBOX := 3
const LAYER_PLAYER_HURTBOX := 4
const LAYER_ENEMY_HITBOX := 5
const LAYER_ENEMY_HURTBOX := 6
