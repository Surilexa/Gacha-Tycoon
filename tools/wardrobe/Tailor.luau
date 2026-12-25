-- Tools for designing blocky clothes. A piece is drawn on a board, one for each body part, and tools/wardrobe/build.py turns the drawings
-- into meshes: cloth gets round edges and folds, and every detail stays a shape of its own, so nothing on it can get blurry.
-- Sizes are in studs and turns are in degrees. Everything faces -Z.
-- Most tools work on one side of the body part: "front", "back", "out" (away from the body), "in", or "right" and "left". There, x goes
-- to the wearer's right on the front, y goes up from the middle, and lift is how far something stands off the body.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local UPRIGHT = A(0, 0, rad(90))
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

local Tailor = {}

-- Shapes ----------------------------------------------------------------------------------------------------
function Tailor.block(list, width, height, depth, at, color, extra)
	local piece = { size = V(width, height, depth), at = at, color = color }
	for key, value in extra or {} do
		piece[key] = value
	end
	table.insert(list, piece)
	return list
end
local block = Tailor.block

local function shaped(kind, extra)
	extra = table.clone(extra or {})
	extra.shape = kind
	return extra
end

-- A flat round disc, and a round plate that faces the front.
function Tailor.disc(list, across, height, at, color, extra)
	return block(list, height, across, across, at * UPRIGHT, color, shaped("Cylinder", extra))
end

function Tailor.plate(list, across, depth, at, color, extra)
	return block(list, depth, across, across, at * A(0, rad(90), 0), color, shaped("Cylinder", extra))
end

function Tailor.ball(list, across, at, color, extra)
	return block(list, across, across, across, at, color, shaped("Ball", extra))
end

-- A flat triangle between three points, made of two wedges.
function Tailor.triangle(list, a, b, c, thick, color, extra)
	local ab, ac, bc = b - a, c - a, c - b
	-- The longest side has to be the one from b to c.
	if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then
		a, c = c, a
	elseif ac.Magnitude > bc.Magnitude then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	for index, side in { ab, ac } do
		local flip = if index == 1 then 1 else -1
		block(list, thick, math.abs(ab:Dot(up)), math.abs(side:Dot(back)), CFrame.fromMatrix(a + side / 2, right * flip, up, back * flip), color, shaped("Wedge", extra))
	end
end
local triangle = Tailor.triangle

-- A flat diamond that starts at at and points up from there, widest at a share of its length. Its lower and upper part can
-- have their own colours.
function Tailor.kite(list, at, long, wide, share, thick, low, high, extra)
	local left, right = at * V(-wide / 2, long * share, 0), at * V(wide / 2, long * share, 0)
	triangle(list, left, right, at * V(0, 0, 0), thick, low, extra)
	triangle(list, left, right, at * V(0, long, 0), thick, high or low, extra)
end

-- A straight bar between two points.
function Tailor.bar(list, from, to, wide, deep, color, extra)
	block(list, wide, deep, (to - from).Magnitude + wide * 0.4, CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs((to - from).Unit.Z) > 0.9 then V(0, 1, 0) else V(0, 0, 1)), color, extra)
end

-- count places on a flat circle, each facing outwards.
function Tailor.around(count, radius, height, place)
	for index = 1, count do
		local angle = index / count * 2 * math.pi
		place(C(0, height, 0) * A(0, angle, 0) * C(0, 0, -radius), index, angle)
	end
end

-- A rounded cap made of flat rings, from its base upwards. across is its width at the base.
function Tailor.dome(list, at, across, tall, rings, color)
	for index = 1, rings do
		local share = (index - 1) / rings
		Tailor.disc(list, across * math.sqrt(1 - share * share * 0.94), tall / rings + 0.03, at * C(0, (index - 0.5) * tall / rings, 0), color)
	end
end

-- Two loops, two tails and a knot, facing the front.
function Tailor.bow(list, at, size, color, knot, tails)
	Tailor.special(list, "bow", at, color, { size = size, knot = knot or color, tails = tails })
end
function Tailor.oldBow(list, at, size, color, knot)
	for _, side in { -1, 1 } do
		block(list, 0.5 * size, 0.34 * size, 0.14 * size, at * C(side * 0.29 * size, 0.03 * size, 0) * A(0, rad(side * 14), rad(side * 12)), color)
		block(list, 0.2 * size, 0.44 * size, 0.1 * size, at * C(side * 0.5 * size, 0.07 * size, -0.02) * A(0, rad(side * 14), rad(side * 12)), color)
		block(list, 0.16 * size, 0.42 * size, 0.06 * size, at * C(side * 0.15 * size, -0.28 * size, 0.02) * A(0, 0, rad(side * 24)), color)
	end
	block(list, 0.18 * size, 0.22 * size, 0.2 * size, at * C(0, 0, -0.03 * size), knot)
end

-- Five round petals and a heart, facing the front.
function Tailor.blossom(list, at, size, petals, heart)
	for index = 1, 5 do
		Tailor.plate(list, 0.42 * size, 0.07, at * A(0, 0, rad(index * 72)) * C(0, 0.29 * size, 0), petals)
	end
	Tailor.plate(list, 0.28 * size, 0.1, at * C(0, 0, -0.03), heart)
end

-- Badges that face the front ----------------------------------------------------------------------------------
function Tailor.heart(list, at, size, color, thick, extra)
	thick = thick or 0.05
	block(list, size * 0.52, size * 0.52, thick, at * C(0, -size * 0.04, 0) * A(0, 0, rad(45)), color, extra)
	for _, side in { -1, 1 } do
		Tailor.plate(list, size * 0.52, thick, at * C(side * size * 0.184, size * 0.144, 0), color, extra)
	end
end

-- points is how many rays it has, and slim how thin they are at the middle.
function Tailor.star(list, at, size, color, points, slim, thick, extra)
	points, slim, thick = points or 5, slim or 0.42, thick or 0.05
	local half = size / 2
	for index = 1, points do
		local turn = at * A(0, 0, rad((index - 1) * 360 / points))
		local wide = half * slim * 2 * math.sin(math.pi / points)
		triangle(list, turn * V(-wide / 2, half * slim * math.cos(math.pi / points), 0), turn * V(wide / 2, half * slim * math.cos(math.pi / points), 0), turn * V(0, half, 0), thick, color, extra)
	end
	Tailor.plate(list, size * slim * 0.98, thick, at, color, extra)
end

function Tailor.cross(list, at, size, color, thick, extra)
	thick = thick or 0.05
	block(list, size * 0.24, size, thick, at, color, extra)
	block(list, size * 0.66, size * 0.24, thick, at * C(0, size * 0.16, 0), color, extra)
end

function Tailor.paw(list, at, size, color, thick)
	thick = thick or 0.05
	Tailor.plate(list, size * 0.52, thick, at * C(0, -size * 0.12, 0), color)
	for index, x in { -0.33, -0.12, 0.12, 0.33 } do
		Tailor.plate(list, size * 0.2, thick, at * C(x * size, size * (if index == 1 or index == 4 then 0.17 else 0.32), 0), color)
	end
end

-- A cat's face with ears, eyes and cheeks.
function Tailor.cat(list, at, size, fur, line, blush, thick)
	thick = thick or 0.06
	block(list, size * 0.8, size * 0.5, thick, at, fur)
	block(list, size * 0.62, size * 0.62, thick, at, fur)
	for _, side in { -1, 1 } do
		Tailor.plate(list, size * 0.3, thick, at * C(side * size * 0.25, size * 0.1, 0), fur)
		triangle(list, at * V(side * size * 0.4, size * 0.1, 0), at * V(side * size * 0.36, size * 0.55, 0), at * V(side * size * 0.06, size * 0.3, 0), thick, fur)
		block(list, size * 0.08, size * 0.13, thick, at * C(side * size * 0.17, size * 0.03, -0.012), line)
		block(list, size * 0.12, size * 0.04, thick, at * C(side * size * 0.05, -size * 0.12, -0.012) * A(0, 0, rad(side * 30)), line)
		if blush then
			block(list, size * 0.12, size * 0.06, thick, at * C(side * size * 0.29, -size * 0.1, -0.012), blush)
		end
	end
end

-- Links from point to point.
function Tailor.chain(list, points, size, color, extra)
	extra = extra or { shine = 0.25 }
	local index = 0
	for step = 1, #points - 1 do
		local from, to = points[step], points[step + 1]
		local count = math.max(1, math.round((to - from).Magnitude / (size * 1.05)))
		for link = 1, count do
			index += 1
			local at = CFrame.lookAt(from:Lerp(to, (link - 0.5) / count), to, if math.abs((to - from).Unit.Y) > 0.9 then V(0, 0, 1) else V(0, 1, 0))
			block(list, size * (if index % 2 == 0 then 0.62 else 0.24), size * (if index % 2 == 0 then 0.24 else 0.62), size * 1.15, at, color, extra)
		end
	end
end

-- An animal ear that stands on at: a tall outer shell and a softer inside.
function Tailor.ear(list, at, tall, wide, outer, inner, tuft, bend)
	Tailor.special(list, "ear", at, outer, { tall = tall, wide = wide, inner = inner, tuft = tuft, bend = bend })
end

-- A round cap in six parts (line: its stitches), and the brim in front of it.
function Tailor.cap(list, at, across, tall, color, how)
	how = table.clone(how or {})
	how.across, how.tall = across, tall
	Tailor.special(list, "dome", at, color, how)
end
function Tailor.brim(list, at, wide, long, color, how)
	how = table.clone(how or {})
	how.wide, how.long = wide, long
	Tailor.special(list, "brim", at, color, how)
end

function Tailor.oldEar(list, at, tall, wide, outer, inner, tuft)
	for step = 0, 3 do
		local share = step / 4
		block(list, wide * (1 - share * 0.8), tall * 0.27, 0.16 - step * 0.025, at * C(0, tall * (share + 0.12), 0.02 * step), outer)
		if step < 3 then
			block(list, wide * (0.62 - share * 0.58), tall * 0.26, 0.05, at * C(0, tall * (share + 0.12), -0.075 + 0.02 * step), inner)
		end
	end
	block(list, wide * 0.16, tall * 0.16, 0.08, at * C(0, tall * 1.02, 0.08), outer)
	if tuft then
		for _, x in { -0.22, 0, 0.22 } do
			block(list, wide * 0.2, tall * 0.34, 0.05, at * C(x * wide, tall * 0.13, -0.11) * A(rad(-8), 0, rad(-x * 60)), tuft)
		end
	end
end

-- A row of blocks that follows points, for tails. wide(share) is how thick it is there, and color(share, index) its colour.
function Tailor.trail(list, points, wide, color, extra)
	for index = 1, #points - 1 do
		local from, to = points[index], points[index + 1]
		local share = (index - 0.5) / (#points - 1)
		local across = wide(share)
		block(list, across, across, (to - from).Magnitude + across * 0.34, CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs((to - from).Unit.Y) > 0.95 then V(0, 0, 1) else V(0, 1, 0)), color(share, index), extra)
	end
end

-- A round curve through points, with this many steps between two of them.
function Tailor.curve(points, steps)
	local result = {}
	for index = 1, #points - 1 do
		local p0, p1, p2, p3 = points[math.max(index - 1, 1)], points[index], points[index + 1], points[math.min(index + 2, #points)]
		for step = 0, steps - 1 do
			local t = step / steps
			table.insert(result, 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t))
		end
	end
	table.insert(result, points[#points])
	return result
end

-- The board --------------------------------------------------------------------------------------------------
local Board = {}
Board.__index = Board

local function dark(color, share)
	return color:Lerp(BLACK, share or 0.16)
end
local function light(color, share)
	return color:Lerp(WHITE, share or 0.16)
end
Tailor.dark, Tailor.light = dark, light

-- The middle of one side of the body part, facing away from it, and how wide that side is.
function Board:face(name)
	local side = if name == "out" then self.side elseif name == "in" then -self.side elseif name == "left" then -1 else 1
	if name == "front" then
		return C(0, 0, -self.size.Z / 2), self.size.X
	elseif name == "back" then
		return A(0, math.pi, 0) * C(0, 0, -self.size.Z / 2), self.size.X
	end
	return A(0, -side * math.pi / 2, 0) * C(0, 0, -self.size.X / 2), self.size.Z
end

-- A spot on a side, this far off the body.
function Board:at(name, x, y, lift, turn)
	return (self:face(name)) * C(x, y, -(lift or 0.06)) * A(0, 0, rad(turn or 0))
end

-- A shape that build.py has its own code for.
function Tailor.special(list, kind, at, color, data)
	table.insert(list, { size = V(0.1, 0.1, 0.1), at = at, color = color, special = kind, data = data or {} })
end
function Board:special(kind, at, color, data)
	Tailor.special(self.list, kind, at, color, data)
	return self
end

-- A round cord or tail through points { V(...), ... }. wide is its thickness, one number or one for each point. how: colors (one for each
-- point), fur (tufts of this length), flat (how flat it is), sides.
function Tailor.tube(list, points, wide, color, how)
	how = table.clone(how or {})
	how.points, how.wide = points, if type(wide) == "table" then wide else { wide, wide }
	Tailor.special(list, "tube", C(), color, how)
end
function Board:tube(points, wide, color, how)
	Tailor.tube(self.list, points, wide, color, how)
	return self
end

-- Cloth that hangs freely between two heights, like a skirt, a frill or the lower half of a coat. how: flare (how far the hem stands off
-- more), waves (how many around), deep (how deep they are at the hem), pleats (sharp instead of round), gap (open in front), lining,
-- bands ({ from the hem, how tall, colour }), points (the hem ends in points this long), start (how deep the waves are at the top).
function Board:drape(bottom, top, lift, color, how)
	how = table.clone(how or {})
	how.low = lift + (how.flare or 0.2)
	how.open = true
	return self:wrap(bottom, top, lift, color, how)
end

function Board:box(width, height, depth, at, color, extra)
	block(self.list, width, height, depth, at, color, extra)
	return self
end

-- Cloth all around, between two heights from the middle, standing off by lift. how: low (another lift at the bottom), belly (how much it
-- bulges in the middle), round (how round its upright edges are), gap (open in front, this wide), below (a second colour it fades to), open
-- (seen from the inside too), lining.
function Board:wrap(bottom, top, lift, color, how)
	local piece = { size = V(self.size.X + lift * 2, top - bottom, self.size.Z + lift * 2), at = C(0, (top + bottom) / 2, 0), color = color, cloth = true, lift = lift, folds = {} }
	for key, value in how or {} do
		piece[key] = value
	end
	table.insert(self.list, piece)
	self.last = piece
	return self
end

-- All of the body part.
function Board:cover(lift, color, how)
	return self:wrap(-self.size.Y / 2 - 0.02, self.size.Y / 2 + 0.02, lift, color, how)
end

-- A flat piece on one side. lift is where its outer face is, and deep how thick it is.
function Board:put(name, x, y, width, height, lift, color, turn, extra, deep)
	deep = deep or 0.05
	block(self.list, width, height, deep, self:at(name, x, y, lift - deep / 2, turn), color, extra)
	return self
end

-- A line along points { x, y, x, y, ... } on one side.
function Board:line(name, points, wide, lift, color, extra)
	for index = 1, #points - 3, 2 do
		local x1, y1, x2, y2 = points[index], points[index + 1], points[index + 2], points[index + 3]
		local long = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		self:put(name, (x1 + x2) / 2, (y1 + y2) / 2, wide, long + wide * 0.5, lift, color, -math.deg(math.atan2(x2 - x1, y2 - y1)), extra)
	end
	return self
end

-- Short stitches along the same kind of points.
function Board:stitch(name, points, lift, color, step, wide)
	step = step or 0.11
	for index = 1, #points - 3, 2 do
		local x1, y1, x2, y2 = points[index], points[index + 1], points[index + 2], points[index + 3]
		local long = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
		local count = math.max(1, math.round(long / step))
		for dash = 1, count do
			local share = (dash - 0.5) / count
			self:put(name, x1 + (x2 - x1) * share, y1 + (y2 - y1) * share, wide or 0.022, long / count * 0.58, lift, color, -math.deg(math.atan2(x2 - x1, y2 - y1)))
		end
	end
	return self
end

-- Creases where the last cloth is pushed together, between two heights. force is how deep they are, and way "down" makes them run down.
function Board:folds(bottom, top, step, force, seed, way)
	table.insert(self.last.folds, { bottom, top, step or 0.2, force or 0.03, seed or 1, way or "around" })
	return self
end

-- Single creases as separate shapes, for thick coats.
function Board:creases(bottom, top, count, lift, color, seed, faces)
	seed = seed or 1
	for number, name in faces or { "front", "back", "out", "in" } do
		local _, wide = self:face(name)
		for index = 1, count do
			local roll = math.sin((index * 7.3 + number * 3.1 + seed) * 12.9898) * 43758.5453
			roll -= math.floor(roll)
			local y = bottom + (top - bottom) * (index - 0.5 + (roll - 0.5) * 0.4) / count
			local long = (wide + lift * 2) * (0.5 + roll * 0.42)
			local x = (if (index + number) % 2 == 0 then 1 else -1) * ((wide + lift * 2) - long) / 2
			local turn = (if (index + number) % 2 == 0 then 1 else -1) * (4 + roll * 9)
			self:put(name, x, y, long, 0.055, lift + 0.028, light(color, 0.07), turn)
			self:put(name, x, y - 0.05, long * 0.94, 0.04, lift + 0.012, dark(color, 0.17), turn)
		end
	end
	return self
end

-- A knitted band all around: ribs count on each side.
function Board:ribs(bottom, top, lift, color, count, how)
	how = table.clone(how or {})
	how.ribs = (count or 6) * 2
	return self:wrap(bottom, top, lift, color, how)
end

-- A zip between two heights, with its slider at the top or where open says.
function Board:zip(name, x, bottom, top, lift, metal, tape, slider)
	self:put(name, x, (bottom + top) / 2, 0.11, top - bottom, lift, tape or dark(metal, 0.7))
	local count = math.round((top - bottom) / 0.075)
	for index = 1, count do
		self:put(name, x + (if index % 2 == 0 then 0.012 else -0.012), bottom + (index - 0.5) * (top - bottom) / count, 0.05, 0.036, lift + 0.015, metal, 0, { shine = 0.2 })
	end
	if slider ~= false then
		local y = slider or top - 0.06
		self:put(name, x, y, 0.085, 0.09, lift + 0.04, metal, 0, { shine = 0.3 })
		self:put(name, x, y - 0.12, 0.05, 0.15, lift + 0.05, metal, 0, { shine = 0.3 })
	end
	return self
end

-- A pocket that stands off the cloth. how: flap (its colour, or true), button, stitch, deep, turn.
function Board:pocket(name, x, y, width, height, lift, color, how)
	how = how or {}
	local deep, turn = how.deep or 0.07, how.turn or 0
	self:put(name, x, y, width, height, lift + deep, color, turn, nil, deep + 0.04)
	if how.stitch then
		local w, h = width / 2 - 0.035, height / 2 - 0.035
		self:stitch(name, { x - w, y + h, x - w, y - h, x + w, y - h, x + w, y + h }, lift + deep + 0.012, how.stitch, 0.09, 0.018)
	end
	if how.flap then
		local cloth = if how.flap == true then light(color, 0.06) else how.flap
		self:put(name, x, y + height * 0.36, width + 0.05, height * 0.34, lift + deep + 0.045, cloth, turn)
		self:put(name, x, y + height * 0.18, width + 0.03, 0.025, lift + deep + 0.02, dark(color, 0.35), turn)
		if how.stitch then
			self:stitch(name, { x - width / 2 + 0.02, y + height * 0.24, x + width / 2 - 0.02, y + height * 0.24 }, lift + deep + 0.055, how.stitch, 0.09, 0.018)
		end
	else
		self:put(name, x, y + height / 2 - 0.035, width + 0.02, 0.07, lift + deep + 0.018, light(color, 0.08), turn)
	end
	if how.button then
		Tailor.plate(self.list, 0.075, 0.03, self:at(name, x, y + height * 0.27, lift + deep + 0.055), how.button, { shine = 0.25 })
	end
	return self
end

-- A frame with a pin across it.
-- A collar around the neck. how: rise (how high it stands), drop (how far it is folded over, 0 to stand), wide, point (longer ends in
-- front), front (half of the opening), low (how low the ends start), lift (how far the top stands off), trim, trimWide, flare.
function Board:collar(color, how)
	return self:special("collar", C(), color, how or {})
end

-- A flat piece with any outline { x, y, x, y, ... } around a spot on a side. how: turn, deep, edge (its colour), flip (mirrored), size, back.
function Board:shape(name, x, y, outline, lift, color, how)
	how = table.clone(how or {})
	local size, points = how.size or 1, {}
	for index = 1, #outline, 2 do
		table.insert(points, outline[index] * size * (if how.flip then -1 else 1))
		table.insert(points, outline[index + 1] * size)
	end
	how.points, how.deep = points, how.deep or 0.05
	return self:special("shape", self:at(name, x, y, lift - how.deep / 2, how.turn), color, how)
end

-- A frill along { x, y, x, y, ... } on a side that reaches out to dx, dy. how: step (how far apart the waves are), deep, trim (its edge).
function Board:frill(name, points, dx, dy, wide, lift, color, how)
	how = table.clone(how or {})
	local face, line = self:face(name), {}
	for index = 1, #points, 2 do
		table.insert(line, self:at(name, points[index], points[index + 1], lift).Position)
	end
	how.points, how.wide = line, wide
	how.across, how.up = face:VectorToWorldSpace(V(dx, dy, how.out or -0.25)), face:VectorToWorldSpace(V(0, 0, -1))
	return self:special("ruffle", C(), color, how)
end

-- A frill all around at a height. lean is how much it stands off, side 1 or -1 turns it up or down.
function Board:frills(y, lift, wide, color, how)
	how = table.clone(how or {})
	local x, z, line = self.size.X / 2 + lift, self.size.Z / 2 + lift, {}
	for _, spot in { { 0, 1 }, { 0.8, 1 }, { 1, 0.8 }, { 1, 0 }, { 1, -0.8 }, { 0.8, -1 }, { 0, -1 }, { -0.8, -1 }, { -1, -0.8 }, { -1, 0 }, { -1, 0.8 }, { -0.8, 1 }, { 0, 1 } } do
		table.insert(line, V(spot[1] * x, y, spot[2] * z))
	end
	how.points, how.wide, how.round, how.up = line, wide, true, V(0, 1, 0)
	how.side = how.side or 1
	return self:special("ruffle", C(), color, how)
end

-- A spot on hanging cloth (see drape): share goes from 0 at its top to 1 at the hem.
function Board:onDrape(name, x, share, bottom, top, lift, flare, more)
	local lean = math.atan(flare / (top - bottom))
	return self:at(name, x, top + (bottom - top) * share, lift + flare * share + (more or 0.05)) * A(lean, 0, 0)
end

-- A lotus from the side: petals that open to both sides.
function Tailor.lotus(list, at, size, color, tip)
	for index, petal in { { -62, 0.72 }, { 62, 0.72 }, { -36, 0.86 }, { 36, 0.86 }, { -14, 0.95 }, { 14, 0.95 }, { 0, 1 } } do
		local long = petal[2] * size
		Tailor.special(list, "shape", at * C(0, 0, -0.008 * index) * A(0, 0, rad(petal[1])), if index % 2 == 0 then color else color:Lerp(tip, 0.35), {
			points = { 0, 0, long * 0.17, long * 0.3, long * 0.19, long * 0.55, 0, long, -long * 0.19, long * 0.55, -long * 0.17, long * 0.3 }, deep = 0.03, edge = tip, back = true,
		})
	end
end

-- Something thick that runs along a side in round drops: up from a line (or down, with a height below 0).
function Board:drips(name, y, low, high, lift, color, count, seed, how)
	how = how or {}
	local _, wide = self:face(name)
	wide = how.wide or wide + lift * 1.2
	local up = if high < 0 then -1 else 1
	local points = { wide / 2, 0, -wide / 2, 0 }
	for drop = 0, count - 1 do
		local roll = math.sin((drop * 7.3 + (seed or 1) * 3.7) * 12.9898) * 43758.5453
		roll -= math.floor(roll)
		for step = 0, 6 do
			local t = step / 7
			local bump = (0.5 - 0.5 * math.cos(t * 2 * math.pi)) ^ 0.7
			table.insert(points, -wide / 2 + (drop + t) / count * wide)
			table.insert(points, up * (low + bump * (math.abs(high) - low) * (0.45 + roll * 0.55)))
		end
	end
	return self:shape(name, how.x or 0, y, points, lift, color, { deep = how.deep or 0.07, edge = how.edge })
end

-- A soft cord that lies on a side and runs through { x, y, x, y, ... }.
function Board:cord(name, points, wide, lift, color, how)
	local line = {}
	for index = 1, #points, 2 do
		table.insert(line, self:at(name, points[index], points[index + 1], lift).Position)
	end
	return self:tube(line, wide, color, how or { sides = 6 })
end

-- A hole in the cloth with a pale edge, and threads across it.
function Board:rip(name, x, y, width, height, lift, skin, pale, turn)
	local at = self:at(name, x, y, lift, turn)
	local function oval(w, h, deep, color, off)
		table.insert(self.list, { size = V(0.02, h, w), at = at * C(0, 0, -deep) * A(0, rad(90), 0), color = color, shape = "Cylinder" })
	end
	oval(width + 0.07, height + 0.055, 0.004, pale)
	oval(width, height, 0.01, skin)
	local count = math.max(2, math.round(height / 0.05))
	for index = 1, count do
		local t = (index - 0.5) / count * 2 - 1
		local long = math.sqrt(math.max(0.05, 1 - t * t)) * width + 0.05
		block(self.list, long, 0.016, 0.02, at * C(0, t * height / 2, -0.028) * A(0, 0, rad((index * 37 % 11 - 5) * 1.1)), light(pale, 0.55))
	end
	for index = 1, 4 do -- loose ends below
		block(self.list, 0.014, 0.05 + index % 3 * 0.02, 0.014, at * C((index - 2.5) * width * 0.22, -height / 2 - 0.02, -0.026) * A(0, 0, rad(index * 23 % 17 - 8)), light(pale, 0.4))
	end
	return self
end

function Board:buckle(name, x, y, width, height, lift, metal, turn)
	local at = self:at(name, x, y, lift, turn)
	for _, side in { -1, 1 } do
		block(self.list, width * 0.2, height, 0.05, at * C(side * width * 0.4, 0, 0), metal, { shine = 0.3 })
		block(self.list, width, height * 0.2, 0.05, at * C(0, side * height * 0.4, 0), metal, { shine = 0.3 })
	end
	block(self.list, width * 0.6, height * 0.13, 0.06, at * C(width * 0.12, 0, -0.01), metal, { shine = 0.3 })
	return self
end

-- A strap all around, with a buckle on one side when there is metal.
function Board:strap(y, tall, lift, color, metal, name, x)
	self:wrap(y - tall / 2, y + tall / 2, lift, color, { round = 0.1 })
	if metal then
		self:buckle(name or "front", x or 0, y, tall * 1.5, tall * 1.35, lift + 0.025, metal)
	end
	return self
end

-- A strap that hangs down one side, with a clip on it.
function Board:hanging(name, x, top, long, wide, lift, color, clip, turn)
	self:put(name, x, top - long / 2, wide, long, lift, color, turn)
	if clip then
		self:put(name, x, top - long * 0.4, wide * 1.45, wide * 1.2, lift + 0.03, clip, turn, { shine = 0.2 })
		self:put(name, x, top - long, wide * 1.3, wide * 0.7, lift + 0.02, clip, turn, { shine = 0.2 })
	end
	return self
end

-- Two cords that hang from the neck of a hoodie.
function Board:cords(x, top, long, lift, color, tip, wide)
	wide = wide or 0.055
	for _, side in { -1, 1 } do
		local length = long * (if side == 1 then 1 else 0.86)
		Tailor.plate(self.list, wide * 2, 0.03, self:at("front", side * x, top + 0.03, lift + 0.005), tip, { shine = 0.2 })
		self:put("front", side * x, top - length / 2, wide, length, lift + 0.055, color, side * 3)
		self:put("front", side * (x + 0.02), top - length - 0.03, wide * 1.25, 0.12, lift + 0.065, tip, side * 3)
	end
	return self
end

-- Laces up the front between two heights.
function Board:laces(name, x, bottom, top, wide, lift, color, count, bow)
	count = count or 4
	for index = 1, count do
		local y = bottom + (top - bottom) * (index - 0.5) / count
		for _, side in { -1, 1 } do
			self:put(name, x, y, wide * 1.06, 0.045, lift + (if side == 1 then 0.012 else 0), color, side * 20)
			Tailor.plate(self.list, 0.05, 0.02, self:at(name, x + side * wide / 2, y + (top - bottom) / count * 0.3, lift + 0.01), light(color, 0.3), { shine = 0.3 })
		end
	end
	if bow then
		Tailor.bow(self.list, self:at(name, x, top + 0.02, lift + 0.05), bow, color, dark(color, 0.2))
	end
	return self
end

-- Round lace along an edge all around.
function Board:scallops(y, lift, color, across, step, faces)
	across, step = across or 0.17, step or 0.15
	for _, name in faces or { "front", "back", "out", "in" } do
		local _, wide = self:face(name)
		wide += lift * 2
		local count = math.round(wide / step)
		for index = 1, count do
			local x = ((index - 0.5) / count - 0.5) * wide
			Tailor.plate(self.list, across, 0.045, self:at(name, x, y, lift), color)
			self:put(name, x, y, across * 0.28, across * 0.28, lift + 0.03, dark(color, 0.2), 45)
		end
	end
	return self
end

-- Soft fur all around: tufts that lean different ways.
function Board:fur(y, tall, lift, color, faces)
	for number, name in faces or { "front", "back", "out", "in" } do
		local _, wide = self:face(name)
		wide += lift * 2
		local count = math.round(wide / 0.2)
		for index = 1, count do
			local x = ((index - 0.5) / count - 0.5) * wide
			local odd = (index + number) % 3
			block(self.list, 0.27, tall * (0.9 + odd * 0.12), 0.2, self:at(name, x, y + (odd - 1) * 0.02, lift - 0.02) * A(rad(-10 + odd * 14), 0, rad(-16 + odd * 17)), if odd == 0 then light(color, 0.3) elseif odd == 1 then color else dark(color, 0.07))
		end
	end
	return self
end

-- Points all around that hang from y: a torn or pointed hem.
function Board:jagged(y, long, lift, color, step, faces, seed)
	for number, name in faces or { "front", "back", "out", "in" } do
		local _, wide = self:face(name)
		wide += lift * 2
		local count = math.round(wide / (step or 0.22))
		for index = 1, count do
			local x, half = ((index - 0.5) / count - 0.5) * wide, wide / count / 2 + 0.01
			local at = self:at(name, 0, 0, lift - 0.025)
			local drop = long * (0.6 + 0.4 * math.abs(math.sin(index * 2.3 + number * 1.7 + (seed or 0))))
			triangle(self.list, at * V(x - half, y, 0), at * V(x + half, y, 0), at * V(x + half * 0.4 * math.sin(index * 5), y - drop, 0), 0.05, color)
		end
	end
	return self
end

-- A round button or stud.
function Board:button(name, x, y, across, lift, color, extra)
	Tailor.plate(self.list, across, 0.04, self:at(name, x, y, lift), color, extra or { shine = 0.2 })
	return self
end

-- Badges on a side.
for _, kind in { "heart", "star", "cross", "paw", "cat", "bow", "blossom" } do
	Board[kind] = function(self, name, x, y, lift, turn, ...)
		Tailor[kind](self.list, self:at(name, x, y, lift, turn), ...)
		return self
	end
end

-- Whole garments --------------------------------------------------------------------------------------------

-- The hood of a hoodie, lying on the shoulders and the back.
-- A hood that lies on the shoulders. how: long (how far it hangs down the back), wide (how thick it is), tip (pointed at the end).
function Board:hood(color, inside, rim, how)
	return self:special("hood", C(), color, { inside = inside, rim = rim or dark(color, 0.1), how = how or {} })
end

function Board:oldHood(color, inside, rim, lift)
	lift = lift or 0.06
	local w, h, back = self.size.X, self.size.Y, self.size.Z / 2 + lift
	for _, side in { -1, 1 } do
		self:box(w * 0.15, h * 0.2, self.size.Z + 0.26, C(side * w * 0.34, h * 0.47, 0.07) * A(0, 0, rad(-side * 18)), color)
		self:box(w * 0.05, h * 0.21, self.size.Z + 0.3, C(side * w * 0.265, h * 0.485, 0.06) * A(0, 0, rad(-side * 18)), rim or dark(color, 0.1))
		self:box(w * 0.12, h * 0.34, 0.3, C(side * w * 0.33, h * 0.36, back + 0.1) * A(rad(-14), 0, rad(side * 16)), color)
	end
	self:box(w * 0.62, h * 0.38, 0.32, C(0, h * 0.34, back + 0.13) * A(rad(-14), 0, 0), color)
	self:box(w * 0.46, h * 0.24, 0.24, C(0, h * 0.17, back + 0.21) * A(rad(-22), 0, 0), dark(color, 0.05))
	self:box(w * 0.26, h * 0.12, 0.16, C(0, h * 0.045, back + 0.24) * A(rad(-26), 0, 0), dark(color, 0.1))
	self:box(w * 0.5, 0.08, 0.24, C(0, h * 0.535, back + 0.1) * A(rad(-14), 0, 0), inside)
	self:box(w * 0.62, 0.06, 0.07, C(0, h * 0.545, back + 0.27) * A(rad(-14), 0, 0), rim or dark(color, 0.1))
	self:box(0.03, h * 0.5, 0.03, C(0, h * 0.27, back + 0.31) * A(rad(-15), 0, 0), dark(color, 0.22)) -- the seam in the middle
	return self
end

-- Pleats all around, hanging from the hips. how: long, lean, line (one stripe or more, each { height from the hem, tall, colour }), under.
function Board:pleats(cloth, other, how)
	how = how or {}
	local w, d, bottom = self.size.X, self.size.Z, -self.size.Y / 2
	local long, lean, step = how.long or 0.86, how.lean or 20, how.step or 0.34
	local top = bottom + (how.high or 0.24)
	local function pleat(at, wide, index)
		local fold = at * A(rad(lean), 0, 0) * C(0, -long / 2 + 0.01, if index % 2 == 0 then 0.025 else -0.025)
		block(self.list, wide + 0.06, long, 0.08, fold, if index % 2 == 0 then cloth else other)
		for _, line in how.lines or {} do
			block(self.list, wide + 0.07, line[2], 0.1, fold * C(0, -long / 2 + line[1], 0), line[3])
		end
		if how.each then
			how.each(self.list, fold * C(0, 0, -0.045), wide, index)
		end
	end
	for _, face in { { 0, w, d }, { 90, d, w }, { 180, w, d }, { 270, d, w } } do
		local count = math.max(math.round(face[2] / step), 1)
		local wide = (face[2] + 0.16) / count
		for index = 1, count do
			pleat(A(0, rad(face[1]), 0) * C((index - (count + 1) / 2) * wide, top, -face[3] / 2 - 0.08), wide, index)
		end
		pleat(A(0, rad(face[1]), 0) * C(face[2] / 2 + 0.08, top - 0.02, -face[3] / 2 - 0.08) * A(0, rad(-45), 0), 0.34 * long, 0) -- the corner
	end
	if how.under then
		self:wrap(bottom - 0.12, bottom + 0.2, 0.03, how.under)
	end
	return self
end

-- One hanging piece of a coat or a cape: from its top edge at down, leaning outwards. trim runs along its edges.
function Board:panel(at, wide, long, lean, color, how)
	how = how or {}
	local fold = at * A(rad(lean), 0, rad(how.roll or 0))
	local deep, foot = how.deep or 0.09, how.foot or wide
	-- It gets wider towards the hem in steps.
	local steps = if math.abs(foot - wide) > 0.05 then 4 else 1
	for step = 1, steps do
		local across = wide + (foot - wide) * (if steps == 1 then 0 else (step - 1) / (steps - 1))
		block(self.list, across, long / steps + 0.02, deep, fold * C(0, -long * (step - 0.5) / steps, 0), color)
		if how.lining then
			block(self.list, across - 0.04, long / steps + 0.02, 0.03, fold * C(0, -long * (step - 0.5) / steps, deep / 2 + 0.01), how.lining)
		end
		if how.trim then
			for _, side in how.sides or { -1, 1 } do
				block(self.list, how.trimWide or 0.07, long / steps + 0.02, deep + 0.03, fold * C(side * (across / 2 - 0.02), -long * (step - 0.5) / steps, 0), how.trim)
			end
		end
	end
	if how.trim then
		block(self.list, foot + 0.02, how.trimWide or 0.08, deep + 0.035, fold * C(0, -long + 0.03, 0), how.trim)
	end
	if how.point then -- the hem ends in a point
		triangle(self.list, fold * V(-foot / 2, -long, 0), fold * V(foot / 2, -long, 0), fold * V(foot * (how.pointAt or 0), -long - how.point, 0), deep, color)
		if how.trim then
			Tailor.bar(self.list, fold * V(-foot / 2, -long, -0.01), fold * V(foot * (how.pointAt or 0), -long - how.point, -0.01), 0.07, deep + 0.03, how.trim)
			Tailor.bar(self.list, fold * V(foot / 2, -long, -0.01), fold * V(foot * (how.pointAt or 0), -long - how.point, -0.01), 0.07, deep + 0.03, how.trim)
		end
	end
	return fold
end

-- A chunky shoe on the foot. how: sole, mid, upper, toe, heel, side, tongue, lace, tall, sole height (thick), tread, bow, stripes.
function Board:shoe(how)
	local w, d, bottom = self.size.X, self.size.Z, -self.size.Y / 2 - 0.03
	local thick, tall = how.thick or 0.17, how.tall or 0.46
	local function piece(width, height, depth, x, y, z, color, turn, extra)
		block(self.list, width + 0.08, height, depth, C(x * 1.06 + self.side * 0.045, bottom + y, z) * A(rad(turn or 0), 0, 0), color, extra)
	end
	local upper, up = how.upper, thick
	piece(w + 0.12, thick * 0.42, d + 0.66, 0, thick * 0.21, -0.14, how.tread or dark(how.sole, 0.12))
	piece(w + 0.1, thick * 0.62, d + 0.6, 0, thick * 0.7, -0.14, how.sole)
	if how.mid then
		piece(w + 0.13, thick * 0.2, d + 0.63, 0, thick * 0.74, -0.14, how.mid)
	end
	for index = -2, 2 do -- the tread shows in front
		piece(0.09, thick * 0.4, 0.05, index * w * 0.2, thick * 0.2, -d / 2 - 0.46, dark(how.sole, 0.3))
	end
	piece(w + 0.06, tall, d + 0.12, 0, up + tall / 2, 0.02, upper)
	piece(w + 0.05, tall * 0.56, 0.52, 0, up + tall * 0.28, -d / 2 - 0.13, upper)
	piece(w + 0.02, tall * 0.2, 0.42, 0, up + tall * 0.6, -d / 2 - 0.05, light(upper, 0.05), -16)
	piece(w + 0.08, tall * 0.4, 0.2, 0, up + tall * 0.2, -d / 2 - 0.33, how.toe or upper)
	piece(w + 0.02, tall * 0.16, 0.17, 0, up + tall * 0.46, -d / 2 - 0.29, how.toe or upper, -30)
	piece(w + 0.09, tall * 0.62, 0.26, 0, up + tall * 0.31, d / 2 - 0.03, how.heel or how.toe or upper)
	piece(0.3, tall * 0.3, 0.06, 0, up + tall * 0.82, d / 2 + 0.1, how.tab or how.heel or how.toe or upper)
	for _, side in { -1, 1 } do
		local x = side * (w / 2 + 0.04)
		piece(0.04, tall * 0.5, 0.3, x, up + tall * 0.6, -0.16, how.side or light(upper, 0.12), 24)
		if how.stripes then
			for index = 1, 2 do
				piece(0.05, tall * 0.62, 0.07, side * (w / 2 + 0.045), up + tall * 0.44, -0.3 + index * 0.17, how.stripes, 28)
			end
		end
	end
	piece(w * 0.46, 0.06, 0.6, 0, up + tall * 0.72, -d / 2 - 0.06, how.tongue or dark(upper, 0.2), -20)
	piece(w * 0.44, tall * 0.42, 0.07, 0, up + tall * 0.98, -d / 2 + 0.0, how.tongue or dark(upper, 0.2), 8)
	for index = 0, 3 do
		piece(w * 0.56, 0.05, 0.075, 0, up + tall * (0.7 + index * 0.1), -d / 2 - 0.28 + index * 0.115, how.lace)
	end
	if how.bow then
		Tailor.bow(self.list, C(0, bottom + up + tall * 1.02, -d / 2 - 0.08) * A(rad(-14), 0, 0), how.bow, how.lace, dark(how.lace, 0.2))
	end
	return self
end

-- A boot on the foot: its shaft goes on the lower leg with boot:wrap.
function Board:bootFoot(how)
	local w, d, bottom = self.size.X, self.size.Z, -self.size.Y / 2 - 0.03
	local thick, heel = how.thick or 0.12, how.heel or 0
	local function piece(width, height, depth, x, y, z, color, turn, extra)
		block(self.list, width + 0.08, height, depth, C(x * 1.06 + self.side * 0.045, bottom + y, z) * A(rad(turn or 0), 0, 0), color, extra)
	end
	piece(w + 0.1, thick, 0.86, 0, thick / 2, -d / 2 - 0.02, how.sole)
	piece(w + 0.06, thick + heel, 0.44, 0, (thick + heel) / 2, d / 2 - 0.16, how.sole)
	piece(w + 0.08, thick * 0.7, d + 0.5, 0, thick * 0.9 + heel * 0.5, -0.12, how.sole, heel * 40)
	piece(w + 0.06, 0.44, d + 0.12, 0, thick + 0.21, 0.02, how.upper)
	piece(w + 0.05, 0.26, 0.5, 0, thick + 0.12, -d / 2 - 0.13, how.upper)
	piece(w + 0.02, 0.1, 0.44, 0, thick + 0.27, -d / 2 - 0.06, light(how.upper, 0.06), -18)
	piece(w + 0.07, 0.18, 0.18, 0, thick + 0.09, -d / 2 - 0.33, how.toe or how.upper)
	if how.trim then
		piece(w + 0.09, 0.05, 0.5, 0, thick + 0.02, -d / 2 - 0.14, how.trim)
		piece(w + 0.09, 0.05, 0.3, 0, thick + 0.02, d / 2 - 0.06, how.trim)
	end
	return self
end

-- What a character wears -------------------------------------------------------------------------------------
Tailor.Sizes = {
	UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1), UpperArm = V(1, 1.17, 1), LowerArm = V(1, 1.05, 1), Hand = V(1, 0.3, 1), UpperLeg = V(1, 1.2, 1),
	LowerLeg = V(1, 1.2, 1), Foot = V(1, 0.3, 1), Head = V(1.2, 1.2, 1.2),
}

-- Runs a drawing for one body part. side is 1 for the right one, -1 for the left one and 0 for the middle.
function Tailor.draw(name, side, drawing)
	local board = setmetatable({ list = {}, size = Tailor.Sizes[name], side = if side == 0 then 1 else side }, Board)
	drawing(board, side)
	return board.list
end

return Tailor
