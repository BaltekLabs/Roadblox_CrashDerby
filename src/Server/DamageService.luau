-- The destruction system. Impacts are judged by relative closing speed
-- between two parts (not just "touched"), so gentle bumps don't hurt but a
-- ram at speed does real damage. Damage response is layered:
--   1. the hit panel visually crumples (shrinks + darkens in place)
--   2. a hard enough single hit blows a bumper clean off as physics debris
--   3. low health adds smoke; zero health wrecks the car
-- Panels are plain Parts (not MeshParts), so crumpling is done by shrinking
-- Size and darkening Color rather than true vertex deformation - that keeps
-- it correct on every Roblox version instead of depending on the newer
-- EditableMesh API, which would be the natural next step for real dents.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local DamageService = {}
DamageService._lastHit = {}
DamageService._onWrecked = nil
DamageService._dataService = nil

local CAR_TAG = "DerbyCar"
local BREAKABLE_TAG = "BreakablePanel"

local rng = Random.new()

local function pairKey(a, b)
	local ida, idb = a:GetDebugId(), b:GetDebugId()
	if ida < idb then
		return ida .. ":" .. idb
	end
	return idb .. ":" .. ida
end

local function findCarModel(part)
	local model = part:FindFirstAncestorOfClass("Model")
	if model and CollectionService:HasTag(model, CAR_TAG) then
		return model
	end
	return nil
end

local function applyDent(part, severity)
	local shrink = math.clamp(severity * 0.008, 0, 1.5)
	local size = part.Size
	part.Size = Vector3.new(
		math.max(size.X - shrink * 0.2, size.X * 0.5),
		math.max(size.Y - shrink * 0.2, size.Y * 0.5),
		math.max(size.Z - shrink, size.Z * 0.5)
	)
	part.Color = part.Color:Lerp(Color3.fromRGB(25, 25, 25), math.clamp(severity * 0.01, 0, 0.4))
end

local function maybeDetachPanel(model, severity)
	if severity < Constants.DAMAGE.PART_DETACH_THRESHOLD then
		return
	end
	for _, child in model:GetChildren() do
		if CollectionService:HasTag(child, BREAKABLE_TAG) then
			local weld = child:FindFirstChildOfClass("WeldConstraint")
			if weld then
				weld:Destroy()
				child:SetNetworkOwnershipAuto()
				child.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(4, 10), rng:NextNumber(-8, 8))
				Debris:AddItem(child, 8)
				return
			end
		end
	end
end

local function updateWreckVisuals(model, healthPct)
	local chassis = model.PrimaryPart
	if not chassis then
		return
	end
	local smoke = chassis:FindFirstChild("DamageSmoke")
	if healthPct <= Constants.DAMAGE.WRECK_SMOKE_HEALTH_PCT then
		if not smoke then
			smoke = Instance.new("ParticleEmitter")
			smoke.Name = "DamageSmoke"
			smoke.Color = ColorSequence.new(Color3.fromRGB(40, 40, 40))
			smoke.Lifetime = NumberRange.new(1, 2)
			smoke.Speed = NumberRange.new(2, 4)
			smoke.Size = NumberSequence.new(1.5)
			smoke.Parent = chassis
		end
		smoke.Rate = 25 * (1 - healthPct / Constants.DAMAGE.WRECK_SMOKE_HEALTH_PCT)
	elseif smoke then
		smoke:Destroy()
	end
end

function DamageService:RegisterCar(model, maxHealth, damageReduction)
	model:SetAttribute("Health", maxHealth)
	model:SetAttribute("MaxHealth", maxHealth)
	model:SetAttribute("DamageReduction", damageReduction)
	model:SetAttribute("Wrecked", false)
	CollectionService:AddTag(model, CAR_TAG)

	local chassis = model.PrimaryPart
	local connection
	connection = chassis.Touched:Connect(function(otherPart)
		self:_onTouch(model, chassis, otherPart)
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			connection:Disconnect()
		end
	end)
end

function DamageService:_rewardAttacker(otherModel, damage)
	if not otherModel or not self._dataService then
		return
	end
	local attackerUserId = otherModel:GetAttribute("OwnerUserId")
	local attacker = attackerUserId and Players:GetPlayerByUserId(attackerUserId)
	if not attacker then
		return
	end
	local profile = self._dataService:Get(attacker)
	if not profile then
		return
	end
	profile.Currency += math.floor(damage * Constants.CURRENCY.DAMAGE_DEALT_RATE)
	profile.Stats.DamageDealt += damage
	Remotes.CurrencyUpdate:FireClient(attacker, profile.Currency)
end

function DamageService:_onTouch(model, chassis, otherPart)
	if model:GetAttribute("Wrecked") then
		return
	end
	local otherModel = findCarModel(otherPart)
	if otherModel == model then
		return
	end

	local key = pairKey(chassis, otherPart)
	local now = os.clock()
	if self._lastHit[key] and now - self._lastHit[key] < Constants.DAMAGE.HIT_COOLDOWN then
		return
	end
	self._lastHit[key] = now

	local relativeSpeed = (chassis.AssemblyLinearVelocity - otherPart.AssemblyLinearVelocity).Magnitude
	if relativeSpeed < Constants.DAMAGE.MIN_IMPACT_SPEED then
		return
	end

	local rawDamage = (relativeSpeed - Constants.DAMAGE.MIN_IMPACT_SPEED) * Constants.DAMAGE.IMPACT_DAMAGE_SCALE
	local reduction = model:GetAttribute("DamageReduction") or 0
	local damage = rawDamage * (1 - reduction)

	local health = math.max((model:GetAttribute("Health") or 0) - damage, 0)
	model:SetAttribute("Health", health)

	applyDent(chassis, damage)
	maybeDetachPanel(model, damage)
	updateWreckVisuals(model, health / (model:GetAttribute("MaxHealth") or 1))
	self:_rewardAttacker(otherModel, damage)

	Remotes.DamageUpdate:FireAllClients(model, health, model:GetAttribute("MaxHealth"))

	local ownerUserId = model:GetAttribute("OwnerUserId")
	local owner = ownerUserId and Players:GetPlayerByUserId(ownerUserId)
	if owner then
		Remotes.CameraShake:FireClient(owner, math.clamp(damage / 40, 0.1, 1.5))
	end

	if health <= 0 and not model:GetAttribute("Wrecked") then
		model:SetAttribute("Wrecked", true)
		Remotes.VehicleWrecked:FireAllClients(model)
		if self._onWrecked then
			self._onWrecked(model)
		end
	end
end

function DamageService:OnWrecked(callback)
	self._onWrecked = callback
end

function DamageService:Init(dataService)
	self._dataService = dataService
end

return DamageService
