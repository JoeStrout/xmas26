// tree.ms: a small decorated Christmas tree, with lights (and a star)
// that can be flashed in time with the music.
//
// The tree itself is one sprite; each light is a soft glow sprite on top.
// Lights are in groups by color (0 red, 1 gold, 2 blue, 3 green), so
// you can flash one color at a time, or all of them.

import "importUtil"
ensureImport "mathUtil"

lightColors = ["#FF3828", "#FFC838", "#3890FF", "#40F060"]
W = 140; H = 215		// size of the tree image
tiers = [[18, 100, 66], [62, 140, 52], [104, 176, 38], [144, 206, 24]]	// [baseY, topY, halfWidth]

// a soft round glow, bright in the middle
glowImage = function(size)
	img = Image.create(size, size, color.clear)
	r = size / 2
	for y in range(0, size - 1)
		for x in range(0, size - 1)
			d = sqrt((x + 0.5 - r)^2 + (y + 0.5 - r)^2) / r
			if d >= 1 then continue
			a = 255 * (1 - d)^2
			if d < 0.25 then a = 255
			img.setPixel x, y, color.rgba(255, 255, 255, round(a))
		end for
	end for
	return img
end function

starImage = function(size)
	g = new PixelDisplay
	g.clear color.clear, size, size
	c = size / 2
	pts = []
	for i in range(0, 9)
		a = pi/2 + i * pi / 5
		r = c * (1 - 0.58 * (i % 2))
		pts.push [c + r * cos(a), c + r * sin(a)]
	end for
	g.fillPoly pts, color.white
	return g.getImage
end function

// Is local point (x, y) inside tier tr?
inTier = function(tr, x, y)
	if y < tr[0] or y > tr[1] then return false
	return abs(x - W/2) < tr[2] * (tr[1] - y) / (tr[1] - tr[0])
end function

treeImage = function
	g = new PixelDisplay
	g.clear color.clear, W, H
	cx = W / 2
	// trunk
	g.fillRect cx - 8, 0, 16, 24, "#2A1A0E"
	g.fillRect cx - 8, 0, 4, 24, "#3E2716"
	for tr in tiers
		// the tier itself, with a scalloped lower edge
		g.fillPoly [[cx - tr[2], tr[0]], [cx + tr[2], tr[0]], [cx, tr[1]]], "#0A2E1C"
		for x in range(cx - tr[2] + 5, cx + tr[2] - 5, 9)
			g.fillEllipse x - 5, tr[0] - 3, 10, 7, "#0A2E1C"
		end for
		// needles: short strokes in lighter and darker greens
		for i in range(1, tr[2] * 2)
			x = cx - tr[2] + rnd * tr[2] * 2
			y = tr[0] + rnd * (tr[1] - tr[0])
			if not inTier(tr, x, y) then continue
			c = ["#124A2C", "#06200F", "#165836"][floor(rnd * 3)]
			dx = 4 * sign(x - cx)
			g.line x, y, x + dx, y - 4, c
		end for
		// snow resting along the lower edge
		for x in range(cx - tr[2] + 4, cx + tr[2] - 4, 3)
			if rnd < 0.35 then continue
			y = tr[0] + 1 + rnd * 4
			g.fillEllipse x - 3, y, 6, 3, color.lerp("#5A6886", "#8A98B8", rnd)
		end for
	end for
	// a few baubles (unlit)
	n = 0
	while n < 12
		tr = tiers[floor(rnd * 3)]
		x = cx - tr[2] + rnd * tr[2] * 2
		y = tr[0] + 6 + rnd * (tr[1] - tr[0]) * 0.6
		if not inTier(tr, x + 3, y + 3) or not inTier(tr, x - 3, y - 3) then continue
		c = ["#7A1418", "#8A6A18", "#1A3A7A", "#6A1A6A"][n % 4]
		g.fillEllipse x - 3, y - 3, 7, 7, c
		g.setPixel x - 1, y + 1, color.lerp(c, "#FFFFFF", 0.5)
		n += 1
	end while
	return g.getImage
end function

Light = {}
Light.level = 0

Tree = {}
Tree.baseLevel = 0.3
Tree.decay = 0.88

// Make a tree on sprite display disp, with its trunk's bottom at
// (x, baseY), and scaled by scale.
Tree.make = function(disp, x, baseY, scale=1)
	t = new Tree
	t.lights = []
	t.groups = [[], [], [], []]
	sp = new Sprite
	sp.image = treeImage
	sp.scale = scale
	sp.x = x
	sp.y = baseY + H/2 * scale
	disp.sprites.push sp
	t.sprite = sp
	// lights, on sagging strands across each tier
	glow = glowImage(16)
	strands = [[0, 0.14], [0, 0.5], [1, 0.16], [1, 0.55], [2, 0.2], [2, 0.6], [3, 0.3]]
	k = 0
	for s in strands
		tr = tiers[s[0]]
		yb = tr[0] + (tr[1] - tr[0]) * s[1]
		hw = tr[2] * (1 - s[1]) * 0.85
		n = mathUtil.max(2, round(hw * 2 / 13))
		for i in range(0, n - 1)
			f = i / (n - 1)
			lx = W/2 - hw + 2 * hw * f
			ly = yb + 7 * (2*f - 1)^2 + (s[1] > 0.3) * 4 * (f - 0.5)
			L = new Light
			L.group = k % 4
			L.color = lightColors[L.group]
			L.sp = new Sprite
			L.sp.image = glow
			L.sp.scale = scale
			L.sp.x = x + (lx - W/2) * scale
			L.sp.y = baseY + ly * scale
			L.level = rnd
			disp.sprites.push L.sp
			t.lights.push L
			t.groups[L.group].push L
			k += 1
		end for
	end for
	// the star on top, with its own glow behind it
	t.starGlow = new Sprite
	t.starGlow.image = glow
	t.starGlow.scale = 3 * scale
	t.starGlow.x = x
	t.starGlow.y = baseY + (tiers[-1][1] + 2) * scale
	disp.sprites.push t.starGlow
	t.star = new Sprite
	t.star.image = starImage(22)
	t.star.scale = scale
	t.star.x = t.starGlow.x
	t.star.y = t.starGlow.y
	t.star.tint = "#FFD860"
	disp.sprites.push t.star
	t.starLevel = 0
	t.update
	return t
end function

// Flash the lights of one group (0-3), or all of them if group is null.
Tree.flash = function(group=null, amount=1)
	if group == null then lights = self.lights else lights = self.groups[group % 4]
	for L in lights
		if amount > L.level then L.level = amount
	end for
end function

Tree.flashStar = function(amount=1)
	if amount > self.starLevel then self.starLevel = amount
end function

// Call once per frame: fade the lights back toward their resting level.
Tree.update = function
	base = self.baseLevel
	for L in self.lights
		L.level = base + (L.level - base) * self.decay
		a = 70 + 185 * L.level
		c = color.lerp(L.color, "#FFFFFF", 0.45 * L.level^2)
		L.sp.tint = c[:7] + hex2(a)
	end for
	self.starLevel = 0.4 + (self.starLevel - 0.4) * 0.95
	self.starGlow.tint = "#FFE080" + hex2(40 + 120 * self.starLevel)
end function

hex2 = function(n)
	n = round(mathUtil.clamp(n, 0, 255))
	return "0123456789ABCDEF"[floor(n/16)] + "0123456789ABCDEF"[n%16]
end function
