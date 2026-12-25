-- Attacks and clothes shared by the companions in the tests/build-*.luau files.
-- Weapons are built pointing down the right arm, so raising the arm aims them.
local Figure = require("./figure")
local with, AIR, PLANTED, GUARD = Figure.with, Figure.AIR, Figure.PLANTED, Figure.GUARD
local Moves = {}

-- Clothes -----------------------------------------------------------------------------------------------

-- A long robe: front panels move with the legs, the sides hang from the hips and the back swings.
function Moves.robe(f, main, lining, trim)
	f:both("LegR", "LegL", "RobeFront", 0.62, 1.5, 0.14, f.leg + 0.04, 2.24, -0.4, main, { 3, 0, 4 })
	f:both("LegR", "LegL", "RobeFrontHem", 0.66, 0.12, 0.18, f.leg + 0.1, 1.48, -0.44, trim, { 3, 0, 4 })
	f:both("Body", "Body", "RobeSide", 0.14, 1.9, 0.78, 0.76, 2.1, 0.04, main, { 0, 0, 9 })
	f:both("Body", "Body", "RobeSideHem", 0.18, 0.12, 0.82, 0.91, 1.18, 0.04, trim, { 0, 0, 9 })
	f:add("Cape2", "RobeBack", 1.44, 2.1, 0.12, 0, 1.94, 0.66, main, { -7, 0, 0 })
	f:add("Cape2", "RobeLining", 1.3, 2.0, 0.06, 0, 1.96, 0.58, lining, { -7, 0, 0 })
	f:add("Cape2", "RobeBackHem", 1.5, 0.14, 0.18, 0, 0.92, 0.78, trim, { -7, 0, 0 })
end
-- Wide sleeves that open towards the hand.
function Moves.sleeves(f, main, trim)
	f:both("ForeR", "ForeL", "Sleeve", 0.62, 0.5, 0.7, f.arm, 3.2, 0.06, main)
	f:both("ForeR", "ForeL", "SleeveDrop", 0.5, 0.56, 0.24, f.arm, 2.92, 0.4, main, { 12, 0, 0 })
	f:both("ForeR", "ForeL", "SleeveTrim", 0.68, 0.1, 0.76, f.arm, 2.96, 0.06, trim)
end

-- Melee -------------------------------------------------------------------------------------------------

local function leap(f, arms)
	f:keys("Leap", 1, 2, with(AIR, arms), { { 0, {} }, { 0.5, { Cape2 = { -30, 0, 0 } } } })
end

-- Two hands, over the head and down.
function Moves.chop(f)
	local high = { ArmR = { 158, 0, -14 }, ForeR = { 34, 0, -10 }, Weapon = { 30, 0, 0 }, ArmL = { 150, 0, 18 }, ForeL = { 40, 0, 24 } }
	leap(f, high)
	local low = { ArmR = { 48, 0, -22 }, ForeR = { 16, 0, -10 }, Weapon = { 8, 0, 0 }, ArmL = { 50, 0, 24 }, ForeL = { 20, 0, 22 } }
	f:keys("Attack", 1, 24, PLANTED, {
		{ 0, with(high, { Body = { 8, 0, 0, 0, 0.05, 0.1 }, Chest = { 12, 0, 0 }, Head = { -10, 0, 0 } }) },
		{ 0.14, with(low, { Body = { -16, 0, 0, 0, -0.28, -0.35 }, Chest = { -22, 0, 0 }, Head = { 22, 0, 0 }, Cape1 = { -46, 0, 0 }, Cape2 = { -30, 0, 0 }, Hair1 = { -34, 0, 0 }, Hair2 = { -20, 0, 0 } }) },
		{ 0.42, with(low, { Body = { -13, 0, 0, 0, -0.24, -0.3 }, Chest = { -18, 0, 0 }, Head = { 18, 0, 0 } }) },
		{ 0.78, with(high, { ArmR = { 120, 0, -10 }, ArmL = { 112, 0, 16 }, Body = { 0, 0, 0, 0, -0.05, 0 }, Chest = { 2, 0, 0 }, Head = { 0, 0, 0 } }) },
	})
end

-- A wide level swing from one side to the other and back.
function Moves.sweep(f)
	local right = { ArmR = { 84, 0, 34 }, ForeR = { 12, 0, 6 }, Weapon = { -4, 0, 12 }, ArmL = { 74, 0, 40 }, ForeL = { 16, 0, 40 } }
	leap(f, with(right, { Chest = { -4, -50, 0 }, Head = { 14, 46, 0 } }))
	local left = { ArmR = { 82, 0, -46 }, ForeR = { 10, 0, -16 }, Weapon = { -2, 0, -14 }, ArmL = { 40, 0, -30 }, ForeL = { 44, 0, 6 } }
	local fromRight = with(right, { Body = { -6, -26, 0, 0, -0.12, 0.05 }, Chest = { 0, -46, 0 }, Head = { 6, 66, 0 } })
	local toLeft = with(left, { Body = { -10, 26, 0, 0, -0.18, -0.25 }, Chest = { -4, 40, 0 }, Head = { 10, -60, 0 }, Cape1 = { -26, 0, 24 }, Cape2 = { -12, 0, 20 }, Hair1 = { -18, 0, 24 }, Hair2 = { -8, 0, 20 } })
	f:keys("Attack", 1, 24, PLANTED, { { 0, fromRight }, { 0.16, toLeft }, { 0.4, toLeft }, { 0.58, fromRight }, { 0.85, fromRight } })
end

-- Two level cuts that cross in a wide X: from high on the right to low on the left, then from high on the left to low on
-- the right. The sword turns over in between, so its edge always leads. Spirits without legs use the poses too.
local FROM_RIGHT = { ArmR = { 106, 0, 36 }, ForeR = { 14, 0, 6 }, Weapon = { 0, -76, 0 }, ArmL = { 60, 0, -30 }, ForeL = { 50, 0, 10 }, Body = { -4, -26, 0, 0, -0.1, 0.05 }, Chest = { 2, -46, 0 }, Head = { 4, 66, 0 } }
local TO_LEFT = { ArmR = { 64, 0, -48 }, ForeR = { 10, 0, -16 }, Weapon = { 0, -76, 0 }, ArmL = { -24, 0, -46 }, ForeL = { 34, 0, 0 }, Body = { -10, 26, 0, 0, -0.2, -0.25 }, Chest = { -6, 42, 0 }, Head = { 12, -62, 0 }, Cape1 = { -26, 0, 24 }, Cape2 = { -12, 0, 20 }, Hair1 = { -18, 0, 24 }, Hair2 = { -8, 0, 20 } }
local FROM_LEFT = { ArmR = { 112, 0, -50 }, ForeR = { 30, 0, -14 }, Weapon = { 0, 68, 0 }, ArmL = { 20, 0, -50 }, ForeL = { 50, 0, 0 }, Body = { -4, 24, 0, 0, -0.1, 0 }, Chest = { 2, 44, 0 }, Head = { 4, -62, 0 } }
local TO_RIGHT = { ArmR = { 66, 0, 44 }, ForeR = { 6, 0, 4 }, Weapon = { 0, 68, 0 }, ArmL = { 50, 0, -36 }, ForeL = { 60, 0, 10 }, Body = { -10, -24, 0, 0, -0.2, -0.25 }, Chest = { -6, -40, 0 }, Head = { 12, 58, 0 }, Cape1 = { -26, 0, -24 }, Cape2 = { -12, 0, -20 }, Hair1 = { -18, 0, -24 }, Hair2 = { -8, 0, -20 } }
Moves.CROSS = { FROM_RIGHT, TO_LEFT, FROM_LEFT, TO_RIGHT }
function Moves.cross(f, base, extra)
	if not base then
		leap(f, with(FROM_RIGHT, { Chest = { -4, -50, 0 }, Head = { 14, 46, 0 } }))
	end
	f:keys("Attack", 1, 24, base or PLANTED, { { 0, FROM_RIGHT }, { 0.14, TO_LEFT }, { 0.24, TO_LEFT }, { 0.38, FROM_LEFT }, { 0.42, FROM_LEFT }, { 0.56, TO_RIGHT }, { 0.68, TO_RIGHT }, { 0.88, FROM_RIGHT } }, extra)
end

-- Two steep cuts that draw an X: from over the right shoulder down to the left, then from over the left shoulder down to the
-- right. For a weapon that went through Figure.turnWeapon. It leans over in each cut, so its edge leads.
function Moves.cleave(f, extra)
	local highRight = { ArmR = { 148, 0, 30 }, ForeR = { 26, 0, 0 }, Weapon = { 14, -34, 0 }, ArmL = { 122, 0, 30 }, ForeL = { 40, 0, 30 }, Body = { 6, -14, 0, 0, 0.02, 0.1 }, Chest = { 10, -22, 0 }, Head = { -8, 30, 0 } }
	local lowLeft = { ArmR = { 32, 0, -44 }, ForeR = { 12, 0, -8 }, Weapon = { 4, -40, 0 }, ArmL = { 30, 0, -26 }, ForeL = { 40, 0, 0 }, Body = { -14, 16, 0, 0, -0.28, -0.35 }, Chest = { -16, 24, 0 }, Head = { 20, -36, 0 }, Cape1 = { -40, 0, 14 }, Cape2 = { -24, 0, 12 }, Hair1 = { -30, 0, 14 }, Hair2 = { -16, 0, 12 } }
	local highLeft = { ArmR = { 138, 0, -52 }, ForeR = { 20, 0, -26 }, Weapon = { 0, 34, 0 }, ArmL = { 116, 0, -14 }, ForeL = { 44, 0, 20 }, Body = { 6, 14, 0, 0, 0.02, 0.05 }, Chest = { 10, 24, 0 }, Head = { -8, -34, 0 } }
	local lowRight = { ArmR = { 36, 0, 32 }, ForeR = { 8, 0, 4 }, Weapon = { 4, 40, 0 }, ArmL = { 50, 0, -20 }, ForeL = { 56, 0, 14 }, Body = { -14, -14, 0, 0, -0.28, -0.35 }, Chest = { -16, -22, 0 }, Head = { 20, 32, 0 }, Cape1 = { -40, 0, -14 }, Cape2 = { -24, 0, -12 }, Hair1 = { -30, 0, -14 }, Hair2 = { -16, 0, -12 } }
	leap(f, highRight)
	f:keys("Attack", 1, 24, PLANTED, { { 0, highRight }, { 0.13, lowLeft }, { 0.22, lowLeft }, { 0.38, highLeft }, { 0.42, highLeft }, { 0.55, lowRight }, { 0.68, lowRight }, { 0.9, highRight } }, extra)
end

-- A spear in both hands: two pokes, then two short cuts with the head of the spear.
function Moves.spear(f)
	local back = { ArmR = { -30, 0, 12 }, ForeR = { 112, 0, 0 }, Weapon = { 6, 0, 0 }, ArmL = { 58, 0, 22 }, ForeL = { 24, 0, 34 }, Body = { -4, -10, 0, 0, -0.14, 0.12 }, Chest = { 0, -26, 0 }, Head = { 4, 34, 0 } }
	local out = { ArmR = { 74, 0, -16 }, ForeR = { 14, 0, -4 }, Weapon = { 2, 0, 0 }, ArmL = { 66, 0, 6 }, ForeL = { 20, 0, 20 }, Body = { -12, 14, 0, 0, -0.26, -0.45 }, Chest = { -6, 16, 0 }, Head = { 14, -28, 0 }, Hair1 = { -18, 0, 6 }, Hair2 = { -12, 0, 8 }, Cape1 = { -28, 0, 0 }, Cape2 = { -14, 0, 0 } }
	local cutFrom = with(out, { ArmR = { 100, 0, 8 }, ForeR = { 24, 0, 0 }, Weapon = { 10, -40, 0 }, Chest = { 2, -10, 0 }, Head = { 6, 0, 0 } })
	local cutTo = with(out, { ArmR = { 62, 0, -30 }, ForeR = { 14, 0, -6 }, Weapon = { -4, -40, 0 }, Chest = { -8, 22, 0 } })
	local otherFrom = with(cutFrom, { ArmR = { 98, 0, -34 }, Weapon = { 10, 40, 0 }, Chest = { 2, 18, 0 }, Head = { 6, -28, 0 } })
	local otherTo = with(cutTo, { ArmR = { 62, 0, 10 }, Weapon = { -4, 40, 0 }, Chest = { -8, -10, 0 }, Head = { 14, 0, 0 } })
	leap(f, with(back, { ArmR = { 10, 0, 10 }, ForeR = { 80, 0, 0 } }))
	f:keys("Attack", 1, 30, PLANTED, {
		{ 0, back }, { 0.09, out }, { 0.18, back }, { 0.27, with(out, { ArmR = { 86, 0, -12 } }) }, { 0.36, cutFrom },
		{ 0.46, cutTo }, { 0.54, otherFrom }, { 0.64, otherTo }, { 0.76, otherTo }, { 0.92, back },
	})
end

-- Three quick thrusts at arm's length.
function Moves.thrust(f)
	local back = { ArmR = { -28, 0, 10 }, ForeR = { 112, 0, 0 }, Weapon = { 4, 0, 0 }, ArmL = { 60, 0, -30 }, ForeL = { 60, 0, 0 }, Body = { -4, 8, 0, 0, -0.12, 0.1 }, Chest = { 0, -12, 0 }, Head = { 4, 6, 0 } }
	local out = { ArmR = { 86, 0, -20 }, ForeR = { 6, 0, -4 }, Weapon = { 0, 0, 0 }, ArmL = { -40, 0, -34 }, ForeL = { 30, 0, 0 }, Body = { -10, 20, 0, 0, -0.22, -0.35 }, Chest = { -4, 14, 0 }, Head = { 12, -34, 0 }, Hair1 = { -16, 0, 6 }, Hair2 = { -12, 0, 8 }, Cape1 = { -24, 0, 0 } }
	leap(f, { ArmR = { 60, 0, 6 }, ForeR = { 40, 0, 0 }, Weapon = { -14, 0, 0 }, ArmL = { -30, 0, -40 }, ForeL = { 30, 0, 0 } })
	f:keys("Attack", 1, 24, PLANTED, {
		{ 0, back }, { 0.1, out }, { 0.2, back }, { 0.3, with(out, { ArmR = { 98, 0, -14 } }) }, { 0.42, back },
		{ 0.54, with(out, { ArmR = { 80, 0, -26 }, Body = { -14, 24, 0, 0, -0.28, -0.5 } }) }, { 0.74, with(out, { ArmR = { 80, 0, -26 }, Body = { -13, 24, 0, 0, -0.28, -0.48 } }) },
	})
end

-- Right, left, then a rising right.
function Moves.punches(f)
	local right = { ArmR = { 88, 0, -24 }, ForeR = { 4, 0, 0 }, ArmL = { 40, 0, 2 }, ForeL = { 96, 0, 24 }, Body = { -8, 20, 0, 0, -0.14, -0.2 }, Chest = { -4, 22, 0 }, Head = { 10, -42, 0 } }
	local left = { ArmR = { 34, 0, -2 }, ForeR = { 100, 0, -24 }, ArmL = { 88, 0, 24 }, ForeL = { 4, 0, 0 }, Body = { -8, -20, 0, 0, -0.14, -0.2 }, Chest = { -4, -22, 0 }, Head = { 10, 42, 0 } }
	local rise = { ArmR = { 128, 0, -18 }, ForeR = { 26, 0, 0 }, ArmL = { 10, 0, -10 }, ForeL = { 80, 0, 10 }, Body = { 6, 26, 0, 0, 0.16, -0.15 }, Chest = { 8, 20, 0 }, Head = { -8, -40, 0 }, Cape1 = { -30, 0, 14 }, Cape2 = { -20, 0, 14 } }
	leap(f, { ArmR = { -30, 0, 14 }, ForeR = { 116, 0, 0 }, ArmL = { 76, 0, 10 }, ForeL = { 20, 0, 0 } })
	local ready = with(GUARD, { Weapon = {}, Body = { -5, 0, 0, 0, -0.16, 0 }, Chest = { -2, 0, 0 }, Head = { 5, 0, 0 } })
	f:keys("Attack", 1, 24, PLANTED, { { 0, ready }, { 0.1, right }, { 0.26, left }, { 0.4, with(ready, { ArmR = { -10, 0, 8 } }) }, { 0.52, rise }, { 0.72, rise } })
end

-- Ranged ---------------------------------------------------------------------------------------------
-- A spell leaves on the first pose, once a second, so each cast starts at the end of its wind-up.

-- The staff swings down to point at the enemy.
function Moves.point(f, extra)
	local aim = { ArmR = { 84, 0, -8 }, ForeR = { 6, 0, 0 }, Weapon = { 12, 0, 0 }, ArmL = { 34, 0, -40 }, ForeL = { 40, 0, 10 }, Body = { -7, 8, 0, 0, -0.14, -0.1 }, Chest = { -3, 10, 0 }, Head = { 8, -16, 0 } }
	local up = { ArmR = { 118, 0, 10 }, ForeR = { 34, 0, 0 }, Weapon = { 36, 0, 0 }, ArmL = { 50, 0, -26 }, ForeL = { 60, 0, 16 }, Body = { 3, -8, 0, 0, -0.08, 0.08 }, Chest = { 5, -10, 0 }, Head = { -4, 16, 0 } }
	f:keys("Attack", 1, 20, PLANTED, { { 0, aim }, { 0.12, with(aim, { ArmR = { 94, 0, -8 }, Cape1 = { -24, 0, 0 }, Hair1 = { -16, 0, 0 }, Hair2 = { -12, 0, 0 } }) }, { 0.4, aim }, { 0.76, up }, { 0.9, up } }, extra)
end
-- The staff is lifted high and both arms open: a spell that lands around the enemy.
function Moves.raise(f, extra)
	local high = { ArmR = { 156, 0, 12 }, ForeR = { 14, 0, 0 }, Weapon = { 8, 0, 0 }, ArmL = { 122, 0, -36 }, ForeL = { 30, 0, -10 }, Body = { 5, 0, 0, 0, 0.12, 0 }, Chest = { 8, 0, 0 }, Head = { 2, 0, 0 }, Cape1 = { -26, 0, 0 }, Cape2 = { -14, 0, 0 }, Hair1 = { -20, 0, 0 }, Hair2 = { -14, 0, 0 } }
	local low = { ArmR = { 104, 0, 8 }, ForeR = { 44, 0, 0 }, Weapon = { 24, 0, 0 }, ArmL = { 60, 0, -14 }, ForeL = { 50, 0, 10 }, Body = { -6, 0, 0, 0, -0.16, 0 }, Chest = { -4, 0, 0 }, Head = { 8, 0, 0 } }
	f:keys("Attack", 1, 20, PLANTED, { { 0, high }, { 0.14, high }, { 0.4, with(high, { ArmR = { 148, 0, 12 } }) }, { 0.72, low }, { 0.86, low } }, extra)
end
-- An overarm throw from the bare right hand.
function Moves.throw(f, extra)
	local out = { ArmR = { 92, 0, -18 }, ForeR = { 4, 0, 0 }, Weapon = {}, ArmL = { -30, 0, -30 }, ForeL = { 34, 0, 0 }, Body = { -12, 24, 0, 0, -0.18, -0.25 }, Chest = { -6, 26, 0 }, Head = { 14, -48, 0 }, Hair1 = { -18, 0, 10 }, Hair2 = { -12, 0, 10 }, Cape1 = { -24, 0, 8 } }
	local back = { ArmR = { 128, 0, 34 }, ForeR = { 74, 0, 0 }, Weapon = {}, ArmL = { 74, 0, 12 }, ForeL = { 16, 0, 0 }, Body = { 6, -20, 0, 0, -0.08, 0.15 }, Chest = { 6, -24, 0 }, Head = { -6, 42, 0 } }
	f:keys("Attack", 1, 20, PLANTED, { { 0, out }, { 0.14, with(out, { ArmR = { 66, 0, -26 } }) }, { 0.36, with(out, { ArmR = { 60, 0, -24 } }) }, { 0.74, back }, { 0.9, back } }, extra)
end

-- A ring blade thrown from the hip with a turn of the whole body, and caught again when it comes back.
function Moves.hurl(f, extra)
	local out = { ArmR = { 88, 0, 26 }, ForeR = { 4, 0, 0 }, Weapon = { 0, 0, 0 }, ArmL = { -26, 0, -44 }, ForeL = { 40, 0, 0 }, Body = { -10, 18, 0, 0, -0.2, -0.25 }, Chest = { -6, 24, 0 }, Head = { 12, -40, 0 }, Hair1 = { -20, 0, 14 }, Hair2 = { -14, 0, 14 }, Cape1 = { -26, 0, 12 }, Cape2 = { -14, 0, 12 } }
	local open = with(out, { ArmR = { 96, 0, 40 }, ForeR = { 20, 0, 0 }, Body = { -4, 0, 0, 0, -0.12, 0 }, Chest = { 0, -4, 0 }, Head = { 4, 2, 0 } })
	local caught = { ArmR = { 70, 0, 50 }, ForeR = { 40, 0, 0 }, Weapon = { 0, 0, 0 }, ArmL = { 40, 0, -30 }, ForeL = { 40, 0, 10 }, Body = { 4, -20, 0, 0, -0.1, 0.12 }, Chest = { 4, -26, 0 }, Head = { -4, 42, 0 } }
	local back = { ArmR = { 64, 0, -56 }, ForeR = { 60, 0, -30 }, Weapon = { 0, 0, 0 }, ArmL = { 60, 0, -10 }, ForeL = { 30, 0, 0 }, Body = { -4, 26, 0, 0, -0.2, 0.05 }, Chest = { -2, 34, 0 }, Head = { 6, -54, 0 } }
	f:keys("Attack", 1, 24, PLANTED, { { 0, out }, { 0.12, with(out, { ArmR = { 90, 0, 44 } }) }, { 0.34, open }, { 0.62, open }, { 0.72, caught }, { 0.88, back }, { 0.94, back } }, extra)
end

-- A gun held level in both hands. It kicks once a second.
function Moves.aim(f, extra)
	local aim = { Body = { 0, -24, 0, 0, -0.1, 0 }, Chest = { 0, -8, 0 }, Head = { 0, 30, 0 }, ArmR = { 60, 0, -20 }, ForeR = { 29, 0, -12 }, Weapon = {}, ArmL = { 78, 0, 26 }, ForeL = { 12, 0, 4 } }
	local kick = with(aim, { Body = { 2, -24, 0, 0, -0.1, 0.14 }, Chest = { 3, -13, 0 }, Head = { -3, 35, 0 }, ArmR = { 68, 0, -20 }, ForeR = { 34, 0, -12 }, ArmL = { 85, 0, 26 }, Cape1 = { -20, 0, 0 }, Hair1 = { -14, 0, 0 } })
	f:keys("Attack", 1, 20, PLANTED, { { 0, aim }, { 0.06, kick }, { 0.4, aim }, { 0.8, aim } }, extra)
end

-- A pistol held straight out in front in one hand, with the body turned side on. The arm turns back by as much as the body
-- and chest turn away, so it points at the enemy.
function Moves.pistol(f, extra)
	local aim = { Body = { -2, 40, 0, 0, -0.08, 0 }, Chest = { 0, 14, 0 }, Head = { 0, -52, 0 }, ArmR = { 86, 0, 54 }, ForeR = { 6, 0, 0 }, Weapon = {}, ArmL = { -14, 0, -18 }, ForeL = { 14, 0, 0 } }
	local kick = with(aim, { ArmR = { 96, 0, 48 }, ForeR = { 14, 0, 0 }, Chest = { 4, 8, 0 }, Head = { -2, -46, 0 }, Cape1 = { -20, 0, 0 } })
	f:keys("Attack", 1, 20, PLANTED, { { 0, aim }, { 0.06, kick }, { 0.36, aim }, { 0.85, aim } }, extra)
end

-- A gun in each hand, fired one after the other.
function Moves.twin(f, extra)
	local both = { Body = { -4, 0, 0, 0, -0.12, 0 }, Chest = {}, Head = { 4, 0, 0 }, ArmR = { 84, 0, -6 }, ForeR = { 6, 0, 0 }, Weapon = {}, ArmL = { 84, 0, 6 }, ForeL = { 6, 0, 0 } }
	local right = with(both, { ArmR = { 96, 0, -6 }, ForeR = { 18, 0, 0 }, Chest = { 0, -8, 0 }, Head = { 4, 8, 0 }, Hair1 = { -12, 0, 6 } })
	local left = with(both, { ArmL = { 96, 0, 6 }, ForeL = { 18, 0, 0 }, Chest = { 0, 8, 0 }, Head = { 4, -8, 0 }, Hair1 = { -12, 0, -6 } })
	f:keys("Attack", 1, 20, PLANTED, { { 0, both }, { 0.05, right }, { 0.18, left }, { 0.4, both }, { 0.85, both } }, extra)
end

return Moves
