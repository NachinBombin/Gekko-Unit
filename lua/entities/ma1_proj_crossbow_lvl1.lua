DEFINE_BASECLASS("ma2_proj_tracking")
AddCSLuaFile()

ENT.Base 					= "ma2_proj_tracking"

ENT.Model 					= Model("models/mechassault_2/weapons/crossbow_rocket.mdl")

ENT.Damage 					= 45
ENT.BlastRadius 			= 256

ENT.Lifespan 				= 2.85
ENT.TurnRate 				= 45

ENT.Velocity 				= 3000
ENT.HullSize 				= 10

ENT.ParticleAttach 			= "gm_MA2_crossbow"

ENT.ImpactSound 			= Sound("MA2_Weapon.MissileHit")
ENT.FireSound 				= Sound("MA1_Weapon.Crossbow1")

ENT.AngOffset 				= Angle(180, 0, 0)

PrecacheParticleSystem("gm_MA2_crossbow")
PrecacheParticleSystem("astw2_scct_explosion_generic")

function ENT:Initialize()
	if SERVER then
	util.SpriteTrail( self, 0, Color(255,255,255,200), false, 32, 24, 0.6, 0.01, "trails/smoke" )
	end
	self:SetModel(self.Model)
	self:SetVel(self:GetForward() * self.Velocity)
	self.LastThink = CurTime()

	self.Hit = false

	if self.ParticleAttach then
		ParticleEffectAttach(self.ParticleAttach, PATTACH_ABSORIGIN_FOLLOW, self, 0)
	end

	if self.FireSound then
		self:EmitSound(self.FireSound)
	end

	if self.Lifespan then
		self:SetDietime(self:GetCreationTime() + self.Lifespan)
	end
end

function ENT:OnDie()
	self:OnHit({
		HitPos = self:GetPos()
	})
end

function ENT:OnHit(tr)
	if self.ImpactSound then
		self:EmitSound(self.ImpactSound)
	end

	ParticleEffect("astw2_scct_explosion_generic", tr.HitPos, angle_zero)

	if SERVER then
		local mech = self:GetOwner()

		if IsValid(mech) and IsValid(self.Player) then
			local dmg = DamageInfo()

			dmg:SetDamageType(DMG_BLAST)
			dmg:SetInflictor(mech)
			dmg:SetAttacker(self.Player)
			dmg:SetDamage(self.Damage)
			dmg:SetDamagePosition(self:GetPos())

			util.BlastDamageInfo(dmg, tr.HitPos, self.BlastRadius)
		end

		self:Remove()
	end
end
