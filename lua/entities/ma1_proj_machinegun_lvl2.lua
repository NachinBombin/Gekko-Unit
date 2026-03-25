DEFINE_BASECLASS("ma2_proj_machinegun_lvl1")
AddCSLuaFile()

ENT.Base 					= "ma1_proj_machinegun_lvl1"

ENT.Damage 					= 10

ENT.ParticleAttach 			= "gm_MA2_machinegun_lvl2"

ENT.FireSound 				= Sound("MA1_Weapon.Machinegun2")

PrecacheParticleSystem("gm_MA2_machinegun_lvl2")

function ENT:Initialize()
	if SERVER then
	util.SpriteTrail( self, 0, Color(255,185,45,175), false, 96, 32, 0.1, 0.01, "trails/laser" )
	end
	BaseClass.Initialize(self)

	self:DrawShadow(false)
end