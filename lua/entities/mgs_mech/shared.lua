DEFINE_BASECLASS("ma2_mech")
STATE_INVALID = 0
STATE_OFFLINE = 1
STATE_POWERUP = 2
STATE_ACTIVE = 3
STATE_POWERDOWN = 4
STATE_EXPLODING = 5

AddCSLuaFile()

ENT.Type 					= "anim"
ENT.AutomaticFrameAdvance 	= true
ENT.Base 					= "ma2_mech"
ENT.Author 					= "TankNut"

ENT.PhysgunDisabled 		= false
ENT.m_tblToolsAllowed 		= nil

ENT.Radius 					= 140
ENT.Height 					= 420
ENT.StepHeight 				= 50
ENT.CanCrouch 				= true
ENT.Model 					= Model("models/mechassault_2/mechs/mad_dog.mdl")
ENT.Skin 					= 0

ENT.ViewOffset 				= Vector(-250, 0, 140)

ENT.Margin 					= 1.1
ENT.StandRate 				= 0.5

ENT.MaxHealth 				= 3571

ENT.HasSpotlights 			= true
ENT.Spotlights 				= {8}


ENT.WeaponTypes = {}
ENT.WeaponLoadout = {}

ENT.States = {}

include("weapons/weapon_crossbow_mgs4.lua")
include("weapons/weapon_machinegun_mgs4.lua")

function ENT:GetAnimationSpeeds()
	return 170, 165, 180
end

function ENT:GetSpeeds()
	return 200, 380, 150
end

function ENT:SwitchToExploding()
	self:EmitSound(table.Random({"mechassault_2/mechs/mech_explode1.ogg", "mechassault_2/mechs/mech_explode2.ogg"}), 511, 100, 2)
	sound.Play( "mgs4/gekko/se_stage_mg_shadowmoses_gek_alert.wav",  self:GetPos(), 100, 100 )
	self:ResetSequence("power_down")
	self:SetCycle(0)
	self:SetPlaybackRate(1)

	if self.CoreAttachment then
		for i=1,2 do
			ParticleEffectAttach("astw2_nightfire_explosion_generic", PATTACH_POINT_FOLLOW, self, self.CoreAttachment)
		end
	end

	self:SetStateTimer(CurTime() + 1.5)
end

function ENT:ExplodingTimer()
	ParticleEffect("astw2_nightfire_explosion_generic", self:GetPos(), self:GetAngles())
	self:EmitSound(table.Random({"weapons/mgs3/explosion_01.wav", "weapons/mgs3/explosion_02.wav"}), 511, 100, 2)
	local attacker = self

        if self.Owner:IsValid() then
            attacker = self.Owner
        end

    util.BlastDamage(self, attacker, self:GetPos(), 512, 256)
	if SERVER then
		SafeRemoveEntity(self)
	end
end

function ENT:EjectPlayer(safe)
	local ply = self:GetPlayer()

	if IsValid(ply) then
		ply:SetNWEntity("mechassault", NULL)

		if safe then -- Set them down gently
			ply:SetObserverMode(OBS_MODE_NONE)

			if SERVER then
				ply:ExitVehicle()
			end

			local ang = Angle(0, self:GetAngles().y, 0)

			ply:SetPos(self:GetPos()+self:GetForward()*64)
			ply:SetAngles(ang)
			ply:SetEyeAngles(ang)
		end
	end

	if CLIENT then
		self:SetPredictable(false)
	end

	self:SetPlayer(NULL)
end
 
if SERVER then
	function ENT:SpawnFunction(ply, tr, class)
		local ent = ents.Create(class)

		ent:SetAngles(Angle(0, ply:EyeAngles().y - 180, 0))

		ent:Spawn()
		ent:Activate()

		ent:SetPos(tr.HitPos)

		undo.Create(class)
			undo.AddEntity(ent)
			undo.SetPlayer(ply)
			undo.SetCustomUndoText("Undone " .. ent.PrintName)
		undo.Finish()

		return ent
	end
end

function ENT:Initialize()
	self:SetModel(self.Model)
	self:SetSkin(self.Skin)
	if CLIENT and self.HasSpotlights then
		self.SpotVis = {}
		self.SpotHandles = {}

		for k in ipairs(self.Spotlights) do
			self.SpotHandles[k] = util.GetPixelVisibleHandle()
			self.SpotVis[k] = 0
		end
	end
	if SERVER then
		self:SetLagCompensated(true)

		self:SetUseType(SIMPLE_USE)
		self:CreateBoneFollowers()
		self:UpdateBoneFollowers()

		local seat = ents.Create("prop_vehicle_prisoner_pod")

		seat:SetModel("models/props_lab/cactus.mdl")
		seat:SetPos(self:GetPos())
		seat:SetAngles(self:GetAngles())
		seat:SetKeyValue("limitview", 0, 0)
		seat:SetNoDraw(true)
		seat:SetOwner(self)
		seat:Spawn()

		seat.PhysgunDisabled = false
		seat.m_tblToolsAllowed = {}

		seat.MAMech = self

		local phys = seat:GetPhysicsObject()

		if IsValid(phys) then
			phys:EnableMotion(false)
		end

		self:DeleteOnRemove(seat)
		self:SetSeat(seat)

		timer.Simple(1, function()
			if not IsValid(self) then
				return
			end

			self:SetupAnimationLayers()
		end)
	end

	for k, v in ipairs(self.WeaponLoadout) do
		self["SetWeaponLevel" .. k](self, v.Level)

		local tab = self.WeaponTypes[v.Type]

		if tab.UseAmmo then
			self["SetWeaponAmmo" .. k](self, tab.MaxAmmo)
		end
	end

	self:SetForcedAngle(Angle(0, 0, 180))
	self:SetAimAngle(Angle(0, self:GetAngles().y, 0))
	self:SetThirdPerson(true)
	self:SetCurrentWeapon(1)

	self:SetMechHealth(self.MaxHealth)

	self:SetState(STATE_OFFLINE)
	
	
end

function ENT:SetupAnimationLayers()
	self:AddLayeredSequence(self:LookupSequence("jump"))
	self:SetLayerWeight(0, 0)
end

function ENT:SetupDataTables()
	self:NetworkVar("Entity", 0, "Player")
	self:NetworkVar("Entity", 1, "Seat")

	self:NetworkVar("Vector", 0, "MoveSpeed")

	self:NetworkVar("Angle", 0, "ForcedAngle")
	self:NetworkVar("Angle", 1, "AimAngle")

	self:NetworkVar("Bool", 0, "Running")
	self:NetworkVar("Bool", 1, "ThirdPerson")
	self:NetworkVar("Bool", 2, "FlippedMode")
	self:NetworkVar("Bool", 3, "UsingJets")

	self:NetworkVar("Float", 0, "StateTimer")
	self:NetworkVar("Float", 1, "WeaponTimer")
	self:NetworkVar("Float", 2, "FallTimer")
	self:NetworkVar("Bool", 4, "Crouching")
	self:NetworkVar("Bool", 5, "Lights")

	for k in ipairs(self.WeaponLoadout) do
		local name = "NextAttack" .. k

		self:NetworkVar("Float", k + 3, name)
	end

	self:NetworkVar("Int", 0, "CurrentWeapon")
	self:NetworkVar("Int", 1, "CurrentState")
	self:NetworkVar("Int", 2, "MechHealth")
	self:NetworkVar("Int", 3, "AttachmentIndex")

	local ints = {
		"WeaponLevel",
		"WeaponAmmo"
	}

	local i = 4

	for _, v in pairs(ints) do
		for k in ipairs(self.WeaponLoadout) do
			self:NetworkVar("Int", i, v .. k)

			i = i + 1
		end
	end
end

function ENT:Invoke(func, ...)
	if not func or not self[func] then
		return
	end

	return self[func](self, ...)
end

function ENT:Think()
	self:NextThink(CurTime())

	self:UpdateAnimation()
	self:UpdateState()

	local seat = self:GetSeat()

	if IsValid(seat) then
		if CLIENT then
			seat:SetRenderOrigin(self:LocalToWorld(Vector(0, 0, 100)))
			seat:SetRenderAngles(angle_zero)
		else
			seat:SetPos(self:LocalToWorld(Vector(0, 0, 100)))
			seat:SetAngles(angle_zero)
		end
	end
	
	if SERVER then
		self:UpdateBoneFollowers()
	end
	
	if CLIENT and self.HasSpotlights then
		for k, v in ipairs(self.Spotlights) do
			self.SpotVis[k] = util.PixelVisible(self:GetAttachment(v).Pos, 10, self.SpotHandles[k])
		end

		if self:GetLights() then
			self.Spotlight = IsValid(self.Spotlight) and self.Spotlight or self:CreateSpotlight()

			local pos = vector_origin
			local ang = vector_origin

			for _, v in ipairs(self.Spotlights) do
				local att = self:GetAttachment(v)

				pos = pos + att.Pos
				ang = ang + att.Ang:Forward()
			end

			pos = pos / #self.Spotlights
			ang = (ang / #self.Spotlights):Angle()

			self.Spotlight:SetPos(pos)
			self.Spotlight:SetAngles(ang)
			self.Spotlight:Update()
		else
			if IsValid(self.Spotlight) then
				self.Spotlight:Remove()
				self.Spotlight = nil
			end
		end
	end

	return true
end

function ENT:GetAimOrigin()
	return self:LocalToWorld(Vector(0, 0, self:OBBCenter().z + self.ViewOffset.z))
end

function ENT:GetAimTrace()
	local start = self:GetAimOrigin()

	local tr = util.TraceLine({
		start = start,
		endpos = start + self:GetAimAngle():Forward() * 32768,
		filter = function(ent)
			if ent == self or ent:GetOwner() == self then
				return false
			end

			return true
		end
	})

	return tr
end

function ENT:GetAimPos()
	return self:GetAimTrace().HitPos
end

function ENT:AllowInput()
	local state = self:GetStateTable()

	if state then
		return state.AllowInput or false
	end

	return false
end

function ENT:OnRemove()
	local ply = self:GetPlayer()
	self:SetSpotlights(false)
	if IsValid(self.Spotlight) then
				self.Spotlight:Remove()
				self.Spotlight = nil
			end
	if IsValid(ply) then
		ply:SetObserverMode(OBS_MODE_NONE)
	end
end

if CLIENT then
	function ENT:Draw(studio)
		self:SetupBones()
		self:DrawModel()
	end
else
	function ENT:OnTakeDamage(dmg)
		self:SetMechHealth(self:GetMechHealth() - dmg:GetDamage())

		if self:GetCurrentState() != STATE_EXPLODING and self:GetMechHealth() <= 0 then
			self:SetState(STATE_EXPLODING)
		end
	end
end

function ENT:CreateSpotlight()
	-- if CLIENT then
	-- local sprite = Material("sprites/light_glow02_add_noz")
	-- local beam = CreateMaterial("halo_spotlight", "UnlitGeneric", {
		-- ["$basetexture"] = "sprites/glow_test02",
		-- ["$additive"] = 1,
		-- ["$translucent"] = 1,
		-- ["$vertexcolor"] = 1
	-- })

	-- local color_black = Color(0, 0, 0)

	-- local beams = 60

	-- local min = 100
	-- local max = 200
	local light = ProjectedTexture()

	light:SetTexture("effects/flashlight/hard")
	light:SetColor(Color(255,0,0))

	light:SetFOV(70)

	light:SetNearZ(30)
	light:SetFarZ(2048)

	return light
	
end

-- function ENT:PhysicsCollide(data, physobj)
-- if IsValid(ply) and self:AllowInput() then
   -- if data.HitEntity:GetClass() != "worldspawn" or scripted_ents.IsBasedOn( data.HitEntity:GetClass(), "base_nextbot" ) or data.HitEntity:IsNPC() or data.HitEntity:IsPlayer() then
	-- local damage = DamageInfo()
                -- damage:SetAttacker( ply )
                -- damage:SetDamage( 100 )
                -- damage:SetDamageType( DMG_VEHICLE )
                -- damage:SetInflictor( self )
                -- data.HitEntity:TakeDamageInfo( damage )
-- end
-- end
-- end

function ENT:Trace(start, endpos)
	local mins = Vector(-self.Radius, -self.Radius, 0)
	local maxs = Vector(self.Radius, self.Radius, self.Height)
	local tr = util.TraceHull({
		start = start,
		endpos = endpos,
		mins = mins,
		maxs = maxs,
		filter = function(ent)
			if ent == self or ent:GetOwner() == self then
				return false
			end
			local play = self:GetPlayer() or ply or self
			
				if SERVER then
			   -- local play = self:GetPlayer()
				if (play:KeyDown(IN_FORWARD) or play:KeyDown(IN_BACK) or play:KeyDown(IN_MOVELEFT) or play:KeyDown(IN_MOVERIGHT)) then
					if ent:GetClass() != "worldspawn" and (scripted_ents.IsBasedOn( ent:GetClass(), "base_nextbot" ) or scripted_ents.IsBasedOn( ent:GetClass(), "gmod_sent_vehicle_fphysics_base" ) or ent:IsNPC() or ent:IsPlayer() or ent:IsVehicle()) then
						if play != ent then
							local damage = DamageInfo()
							damage:SetAttacker( play )
							damage:SetDamage( 3 )
							damage:SetDamageType( DMG_VEHICLE )
							damage:SetInflictor( self )
							ent:TakeDamageInfo( damage )
							print("ent = "..tostring(ent).."")
						end
					end
					
				end
			end
			

			return not scripted_ents.IsTypeOf(ent:GetClass(), "ma2_salvage")
		end
	})

	debugoverlay.SweptBox(tr.StartPos, tr.HitPos, mins, maxs, angle_zero, debugTime, color_white)

	return tr
end

function ENT:StopDriving()
	BaseClass.StopDriving(self)

	self:SetCrouching(false)
	self:SetSpotlights(false)
end

function ENT:SetSpotlights(bool)
	if self:GetLights() == bool then
		return
	end

	self:SetLights(bool)
	self:EmitSound("mgs4.flashlight")
end

function ENT:Move(mv)
	if mv:KeyPressed(IN_RELOAD) then
		self:EmitSound("mgs4.gekko_embark")
	end
	if self.CanCrouch and mv:KeyPressed(IN_DUCK) then

		self:SetCrouching(not self:GetCrouching())
		self:EmitSound("mgs4.mantis_crouch")
	end
	
	if self:GetCrouching() then 
		self.Height					= 150
		self.ViewOffset				=	Vector(-215, 0, 100)
	else
		self.Height					= 235
		self.ViewOffset				=	Vector(-215, 0, 140)
	end

	if self.HasSpotlights and mv:GetImpulseCommand() == 100 then
		self:SetSpotlights(not self:GetLights())
	end

	BaseClass.Move(self, mv)
end

function ENT:GetSpeedData(mv)
	local length = mv:GetVelocity():Length()

	local walk, run, crouch = self:GetSpeeds()

	local speed = 0
	local accel = 0

	if self:HasMoveInput(mv) then
		local crouching = self:GetCrouching()
		local sprinting = mv:KeyDown(IN_SPEED) or self:GetFallTimer() != 0

		speed = walk
		accel = (length > walk * self.Margin and run or walk)

		if crouching then
			speed = crouch
			accel = (length > crouch * self.Margin and walk or crouch)
		elseif sprinting then
			speed = run
			accel = run
		end
	else
		speed = 0
		accel = self:GetRunning() and run or walk
	end

	return speed, accel + 1000
end

function ENT:UpdateAnimation()
	local ply = self:GetPlayer()
	local sequence

	if IsValid(ply) and self:AllowInput() then
		sequence = self:GetRunning() and "run" or "walk"

		local crouching = self:GetCrouching()

		if crouching then
			sequence = "c_walk"
		end

		local walk, run, crouch = self:GetSpeeds()
		local awalk, arun, acrouch = self:GetAnimationSpeeds()
		local vel = self:GetMoveSpeed():Length()

		local running = self:GetRunning()
		local arate, mrate

		if crouching then
			arate = vel / acrouch
			mrate = vel / crouch
		elseif running then
			arate = vel / arun
			mrate = vel / run
		else
			arate = vel / awalk
			mrate = vel / walk
		end

		self:SetPoseParameter("move_x", self:GetFallTimer() != 0 and 0 or mrate)
		self:SetPlaybackRate(self:GetFallTimer() != 0 and 0 or arate)

		if self:GetFallTimer() != 0 then
			self:SetLayerWeight(0, 1)
		else
			self:SetLayerWeight(0, 0)
		end

		if sequence != self:GetSequenceName(self:GetSequence()) then
			self:ResetSequence(sequence)
		end
	end

	self:UpdateAimAngle()
end

function ENT:UpdateAimAngle()
	local ply = self:GetPlayer()

	if IsValid(ply) and self:AllowInput() then
		local bone = self:LookupBone("b_spine4")
		local matrix = self:GetBoneMatrix(bone)
		local pos = matrix:GetTranslation()

		local ang = (self:GetAimPos() - pos):Angle()
		local remap = Angle(-ang.y + self:GetAngles().y, 0, ang.p)

		self:ManipulateBoneAngles(bone, remap, false)
	end
end

function ENT:HandleJumpJets(mv)
	local flying = false
	local start = mv:GetOrigin()

	if mv:KeyDown(IN_JUMP) then
		flying = true

		start = mv:GetOrigin() + Vector(0, 0, self:GetSpeeds()) * FrameTime()

		if not self:GetUsingJets() then
			self:SetUsingJets(true)

			for _, v in pairs(self.MainJets) do
				ParticleEffectAttach("gm_MA2_JumpJets_Small", PATTACH_POINT_FOLLOW, self, v)
			end

			if SERVER then
				self:EmitSound("MA2_Mech.JJStart")
				self:EmitSound("MA2_Mech.JJLoop")
			end
		end
	elseif self:GetUsingJets() then
		self:SetUsingJets(false)

		if SERVER then
			net.Start("nMAStopEffect")
				net.WriteEntity(self)
				net.WriteString("gm_MA2_JumpJets_Small")
			net.Broadcast()

			self:StopSound("MA2_Mech.JJLoop")
			self:EmitSound("MA2_Mech.JJEnd")
		end
	end

	return flying, start
end


if CLIENT then
	local sprite = Material("effects/redflare")
	local beam = CreateMaterial("halo_spotlight", "UnlitGeneric", {
		["$basetexture"] = "sprites/glow_test02",
		["$additive"] = 1,
		["$translucent"] = 1,
		["$vertexcolor"] = 1
	})

	local color_black = Color(0, 0, 0)

	local beams = 60

	local min = 100
	local max = 200

	function ENT:DrawTranslucent()
		self:DrawModel()
		if not self.HasSpotlights or not self:GetLights() then
			return
		end

		for k, v in pairs(self.Spotlights) do
			local att = self:GetAttachment(8)

			render.SetMaterial(beam)

			render.StartBeam(2)
				render.AddBeam(att.Pos, beams, 0, Color(255,0,0))
				render.AddBeam(att.Pos + att.Ang:Forward() * beams, beams, 0.99, color_black)
			render.EndBeam()

			render.SetMaterial(sprite)

			local dot = (EyePos() - att.Pos):GetNormalized():Dot(att.Ang:Forward())
			local alpha = self.SpotVis[1] * 255

			local size = math.Clamp(math.Remap(dot, 0.75, 1, min, max), min, max)

			render.DrawSprite(att.Pos, size, size, Color(alpha, alpha, alpha))
		end
	end
end

