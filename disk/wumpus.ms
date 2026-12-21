// wumpus.ms: an Easter egg.  Now and then, a pair of glowing eyes
// blinks among the dark trees along the horizon.  And once in a while,
// the Wumpus himself pops up from behind the trees, looks around, and
// ducks back down.
//
// The Wumpus is hidden behind the forest by an "occluder" sprite: a
// copy of the background around the spot where he appears, with only
// the trees (and the ground below the horizon) left opaque.  All three sprites go at the back of the far-snow display,
// just in front of the background.

import "importUtil"
ensureImport "mathUtil"

backdrop = null		// the backdrop module (passed to Wumpus.make)

scale = 0.4				// Wumpus sprite scale (the image is 128x128)
tint = "#A898C0"		// darken him a bit for the night scene
eyeColor = "#F0E890"

// frames between events (eyes or peek), and between peeks
eventGap = [600, 1500]
firstPeek = 2400
peekGap = [4800, 7200]

// Height of the forest's silhouette (above the horizon) at x.
silhouette = function(x)
	best = 0
	for t in backdrop.forestTrees
		dx = abs(x - t[0])
		h = t[1]
		if dx > h * 0.25 then continue
		for tier in [[0.0, 0.55, 1.0], [0.3, 0.8, 0.75], [0.55, 1.0, 0.5]]
			hw = h * 0.25 * tier[2]
			if dx >= hw then continue
			y = h * (tier[0] + (tier[1] - tier[0]) * (1 - dx / hw))
			if y > best then best = y
		end for
	end for
	return best
end function

// Highest point of the forest's silhouette over [x0, x1].
maxSilhouette = function(x0, x1)
	best = 0
	for x in range(x0, x1, 2)
		best = mathUtil.max(best, silhouette(x))
	end for
	return best
end function

// The image for a pair of glowing eyes.
eyesImage = function
	img = Image.create(9, 3, color.clear)
	for dx in [0, 6]
		for y in range(0, 2)
			for x in range(0, 2)
				a = 150
				if x == 1 and y == 1 then a = 255
				img.setPixel dx + x, y, color.rgba(255, 255, 255, a)
			end for
		end for
	end for
	return img
end function

Wumpus = {}

// Set up the Wumpus on sprite display disp, which must be just in front
// of pixel display bg (where backdropModule drew the forest).
Wumpus.make = function(disp, bg, backdropModule)
	outer.backdrop = backdropModule
	w = new Wumpus
	w.disp = disp
	w.size = 128 * scale
	w.img = file.loadImage("/sys/pics/Wumpus.png")
	if w.img == null then return null
	w.chooseSpots bg

	w.sp = new Sprite
	w.sp.image = w.img
	w.sp.scale = scale
	w.sp.tint = tint
	w.occ = new Sprite
	w.eyes = new Sprite
	w.eyes.image = eyesImage
	w.eyes.tint = color.clear
	w.hide
	disp.sprites.insert 0, w.eyes
	disp.sprites.insert 0, w.occ
	disp.sprites.insert 0, w.sp

	w.state = "idle"
	w.timer = eventGap[0] + floor(rnd * (eventGap[1] - eventGap[0]))
	w.nextPeek = firstPeek
	w.t = 0
	return w
end function

// Pick a few spots for the Wumpus to pop up: places where the trees
// dip low, away from the Christmas tree and the middle of the
// screen.  For each, make the occluder image.
Wumpus.chooseSpots = function(bg)
	half = ceil(self.size / 2)
	cands = []
	for x in range(180, 320, 6) + range(640, 900, 6)
		cands.push [maxSilhouette(x - self.size * 0.3, x + self.size * 0.3), x]
	end for
	cands.sort 0
	self.spots = []
	for c in cands
		ok = true
		for s in self.spots
			if abs(s.x - c[1]) < self.size * 1.5 then ok = false
		end for
		if not ok then continue
		self.spots.push self.makeSpot(bg, c[1], c[0])
		if self.spots.len >= 3 then break
	end for
end function

Wumpus.makeSpot = function(bg, x, sil)
	hy = backdrop.horizonY
	half = ceil(self.size / 2) + 4
	depth = ceil(self.size) + 2		// ground rows to keep (below the horizon)
	above = 100						// tree rows to keep (above it)
	left = x - half
	img = bg.getImage(left, hy - depth, half * 2, depth + above)
	treeCols = []
	for c in backdrop.forestColors
		treeCols.push color.fromList(color.toList(c))
	end for
	for py in range(depth, depth + above - 1)
		for px in range(0, half * 2 - 1)
			if treeCols.indexOf(img.pixel(px, py)) == null then img.setPixel px, py, color.clear
		end for
	end for
	spot = {}
	spot.x = x
	spot.occImg = img
	spot.occX = left + half
	spot.occY = hy - depth + (depth + above) / 2
	spot.lowY = hy - self.size / 2 - 1			// hidden below the horizon
	spot.peakY = hy + sil - self.size * 0.1		// eyes just above the trees
	spot.eyeY = hy + mathUtil.max(8, sil * 0.3)
	return spot
end function

Wumpus.hide = function
	self.sp.x = -200
	self.occ.x = -200
	self.eyes.tint = color.clear
end function

Wumpus.showEyes = function(x, y)
	self.eyes.x = round(x) + 0.5
	self.eyes.y = round(y) + 0.5
end function

// Eyes for t frames (0 to dur), with a blink partway; return true when done.
Wumpus.updateEyes = function(t, dur)
	if t >= dur then
		self.eyes.tint = color.clear
		return true
	end if
	a = mathUtil.clamp(mathUtil.min(t, dur - t) / 10) * 255
	blink = (t > dur * 0.45 and t < dur * 0.45 + 6)
	if blink then a = 0
	self.eyes.tint = color.rgba(240, 232, 144, round(a))
	return false
end function

Wumpus.update = function
	self.t += 1
	t = self.t
	if self.state == "idle" then
		self.timer -= 1
		self.nextPeek -= 1
		if self.timer > 0 then return
		self.timer = eventGap[0] + floor(rnd * (eventGap[1] - eventGap[0]))
		self.t = 0
		if self.nextPeek <= 0 then
			self.nextPeek = peekGap[0] + floor(rnd * (peekGap[1] - peekGap[0]))
			self.spot = self.spots[floor(rnd * self.spots.len)]
			self.occ.image = self.spot.occImg
			self.occ.x = self.spot.occX
			self.occ.y = self.spot.occY
			self.sp.x = self.spot.x
			self.sp.y = self.spot.lowY
			self.sp.scale = scale
			self.showEyes self.spot.x - 1, self.spot.eyeY
			self.state = "peekEyes"
		else
			// eyes at some random place in the forest
			for tries in range(1, 20)
				x = 20 + rnd * 920
				sil = silhouette(x)
				if sil > 30 then break
			end for
			self.showEyes x, backdrop.horizonY + 6 + rnd * (sil * 0.5 - 6)
			self.eyeDur = 70 + floor(rnd * 60)
			self.state = "eyes"
		end if
	else if self.state == "eyes" then
		if self.updateEyes(t, self.eyeDur) then self.state = "idle"
	else if self.state == "peekEyes" then
		if self.updateEyes(t, 90) then
			self.state = "peek"
			self.t = 0
		end if
	else if self.state == "peek" then
		sp = self.sp
		s = self.spot
		rise = 24; hold = 170; duck = 10
		if t < rise then
			k = t / rise
			k = 1 - (1 - k)^3		// ease out
			sp.y = mathUtil.lerp(s.lowY, s.peakY, k)
		else if t < rise + hold then
			th = t - rise
			sp.y = s.peakY + sin(th * 0.08) * 1.5
			// look one way, then the other
			if th == 50 then sp.scale = [-scale, scale]
			if th == 105 then sp.scale = scale
		else if t < rise + hold + duck then
			k = (t - rise - hold) / duck
			sp.y = mathUtil.lerp(s.peakY, s.lowY, k^2)
		else
			self.hide
			self.state = "idle"
		end if
	end if
end function
