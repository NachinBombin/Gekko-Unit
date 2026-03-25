DEFINE_BASECLASS("halo_mech")
AddCSLuaFile()

ENT.Base 					= "mgs_mech"

ENT.PrintName 				= "Gekko"

ENT.Category				= "Metal Gear Solid 4"
ENT.Spawnable 				= true

ENT.Model 					= Model("models/metal_gear_solid_4/enemies/gekko.mdl")
ENT.Skin 					= 1
ENT.BodyGroups 				= "01110100"

ENT.Radius 					= 64
ENT.Height 					= 256
ENT.MaxHealth 				= 1250
ENT.CanCrouch 				= true
ENT.CoreAttachment 			= 1
ENT.HasSpotlights 			= true
ENT.Spotlights 				= {8}
ENT.Jumpjets 				= true
ENT.MainJets 				= {4, 5}
ENT.AuxJets 				= {4, 5}

ENT.WeaponLoadout = {
	{Type = "BrowningMGS4", Level = 1, Attachments = {3}},
	{Type = "BGM71TOW", Level = 1, Attachments = {9,10}}
}
