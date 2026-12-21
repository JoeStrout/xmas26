// effects.ms: the main demo area (top-center of the screen).
// A little sequencer cycles through several effects, fading each one in
// and out.  Each effect owns all the sprites of the demo display while
// it runs.
//
// To sync to the music, call demo.kick (a beat pulse, which effects use
// to throb or brighten).

import "importUtil"
ensureImport "mathUtil"
ensureImport "snow"

dotImage = snow.flakeImage(12)

// Return HTML color c with its alpha scaled to a (0-1).
fadeColor = function(c, a)
	return c[:7] + hex2(255 * a)
end function

// Make n dot sprites on disp.
makeDots = function(disp, n, img)
	dots = []
	for i in range(0, n - 1, 1)
		sp = new Sprite
		sp.image = img
		disp.sprites.push sp
		dots.push sp
	end for
	return dots
end function

// Rotate point p ([x,y,z]) about the x, y and z axes (by sines and
// cosines already computed in r: [sx, cx, sy, cy, sz, cz]).
rotate = function(p, r)
	x = p[0]; y = p[1]; z = p[2]
	// about x
	y1 = y * r[1] - z * r[0]
	z1 = y * r[0] + z * r[1]
	// about y
	x2 = x * r[3] + z1 * r[2]
	z2 = -x * r[2] + z1 * r[3]
	// about z
	x3 = x2 * r[5] - y1 * r[4]
	y3 = x2 * r[4] + y1 * r[5]
	return [x3, y3, z2]
end function

rotSines = function(ax, ay, az)
	return [sin(ax), cos(ax), sin(ay), cos(ay), sin(az), cos(az)]
end function

//----------------------------------------------------------------------
Effect = {}
Effect.duration = 720		// frames
Effect.prepare = function; end function		// one-time setup, at load
Effect.start = function(demo); end function
Effect.update = function(demo, t, fade); end function

//----------------------------------------------------------------------
// Lissajous knot: a ring of glowing dots tracing a 3D Lissajous figure,
// turning slowly, in shifting rainbow colors.
Lissajous = new Effect
Lissajous.a = 3
Lissajous.b = 2
Lissajous.c = 5
Lissajous.n = 160
Lissajous.start = function(demo)
	self.dots = makeDots(demo.disp, self.n, dotImage)
end function
Lissajous.update = function(demo, t, fade)
	n = self.n
	r = rotSines(0.4 + 0.3 * sin(t * 0.007), t * 0.012, 0)
	p = t * 0.015
	size = 105 * (1 + 0.08 * demo.pulse)
	for i in range(0, n - 1)
		s = 2 * pi * i / n
		pt = rotate([sin(self.a * s + p), sin(self.b * s), sin(self.c * s + p * 0.5) * 0.8], r)
		k = 3 / (3.5 - pt[2])		// perspective
		sp = self.dots[i]
		sp.x = demo.cx + pt[0] * size * 1.35 * k
		sp.y = demo.cy + pt[1] * size * k
		sp.scale = 0.7 * k + 0.3 * demo.pulse
		c = color.hsv((i * 3 * 255 / n + t * 2) % 255, 140, 255)
		sp.tint = fadeColor(c, fade * mathUtil.clamp(0.35 + 0.65 * k))
	end for
end function

//----------------------------------------------------------------------
// A dot snowflake, tumbling in 3D.
Snowflake = new Effect
Snowflake.start = function(demo)
	pts = [[0, 0, 0]]
	for arm in range(0, 5)
		a = arm * pi / 3
		// the spine of the arm
		for d in range(1, 10)
			r = d / 10
			pts.push [r * cos(a), r * sin(a), 0]
		end for
		// two pairs of branches
		for br in [[0.45, 0.3], [0.7, 0.2]]
			for side in [-1, 1]
				b = a + side * pi / 3
				for d in range(1, 3)
					r = br[1] * d / 3
					pts.push [br[0] * cos(a) + r * cos(b), br[0] * sin(a) + r * sin(b), 0]
				end for
			end for
		end for
	end for
	// a small hexagon around the middle
	for i in range(0, 5)
		a = i * pi / 3 + pi / 6
		pts.push [0.2 * cos(a), 0.2 * sin(a), 0]
	end for
	self.pts = pts
	self.dots = makeDots(demo.disp, pts.len, dotImage)
end function
Snowflake.update = function(demo, t, fade)
	r = rotSines(0.7 * sin(t * 0.017), 0.8 * sin(t * 0.011), t * 0.012)
	size = 135 * (1 + 0.1 * demo.pulse)
	for i in range(0, self.pts.len - 1)
		pt = rotate(self.pts[i], r)
		k = 3 / (3.2 - pt[2])
		sp = self.dots[i]
		sp.x = demo.cx + pt[0] * size * k
		sp.y = demo.cy + pt[1] * size * k
		sp.scale = 0.9 * k
		c = color.lerp("#5090FF", "#FFFFFF", mathUtil.clamp((k - 0.75) * 2 + 0.4 * demo.pulse))
		sp.tint = fadeColor(c, fade * mathUtil.clamp(0.4 + 0.6 * k))
	end for
end function

//----------------------------------------------------------------------
// A spinning, bouncing gift box: six sprites with setCorners, giving
// a perspective-correct textured cube.
GiftBox = new Effect

// Faces: corner indices into the cube vertices, counterclockwise as seen
// from outside, starting bottom-left (the order setCorners wants).
GiftBox.faces = [
	[[-1,-1, 1], [ 1,-1, 1], [ 1, 1, 1], [-1, 1, 1]],	// +z
	[[ 1,-1,-1], [-1,-1,-1], [-1, 1,-1], [ 1, 1,-1]],	// -z
	[[ 1,-1, 1], [ 1,-1,-1], [ 1, 1,-1], [ 1, 1, 1]],	// +x
	[[-1,-1,-1], [-1,-1, 1], [-1, 1, 1], [-1, 1,-1]],	// -x
	[[-1, 1, 1], [ 1, 1, 1], [ 1, 1,-1], [-1, 1,-1]],	// +y
	[[-1,-1,-1], [ 1,-1,-1], [ 1,-1, 1], [-1,-1, 1]]]	// -y

GiftBox.texture = function
	g = new PixelDisplay
	sz = 64
	g.clear "#A01420", sz, sz
	// a little diagonal pattern in the paper
	for i in range(-sz, sz, 8)
		g.line i, 0, i + sz, sz, "#B8202C"
	end for
	// ribbon, both ways
	g.fillRect 0, 26, sz, 12, "#E8B830"
	g.fillRect 26, 0, 12, sz, "#E8B830"
	g.fillRect 0, 30, sz, 2, "#FFE080"
	g.fillRect 30, 0, 2, sz, "#FFE080"
	// darker edges
	g.drawRect 0, 0, sz, sz, "#600A12", 2
	return g.getImage
end function

GiftBox.start = function(demo)
	img = self.texture
	self.sprites = []
	for f in self.faces
		sp = new Sprite
		sp.image = img
		sp.x = demo.cx
		sp.y = demo.cy
		demo.disp.sprites.push sp
		self.sprites.push sp
	end for
	self.bounceV = 0
	self.bounceY = 0
end function

GiftBox.update = function(demo, t, fade)
	// bounce: a hop on each beat, landing just before the next one
	if demo.pulse == 1 then
		self.bounceV = 6.5
		self.bounceY = 0
	end if
	self.bounceV -= 0.75
	self.bounceY += self.bounceV
	if self.bounceY < 0 then
		self.bounceY = 0
		self.bounceV = 0
	end if
	r = rotSines(0.5 + 0.35 * sin(t * 0.013), t * 0.021, 0.25 * sin(t * 0.009))
	size = 58
	cy = demo.cy - 20 + self.bounceY
	for fi in range(0, 5)
		face = self.faces[fi]
		sp = self.sprites[fi]
		pts = []
		nz = 0
		for v in face
			p = rotate(v, r)
			nz += p[2]
			k = 4 / (4 - p[2])
			pts.push [demo.cx + p[0] * size * k, cy + p[1] * size * k]
		end for
		// signed area tells us whether we're seeing the face's front
		area = 0
		for i in range(0, 3)
			j = (i + 1) % 4
			area += pts[i][0] * pts[j][1] - pts[j][0] * pts[i][1]
		end for
		if area <= 0 then
			sp.tint = "#00000000"
			continue
		end if
		sp.x = demo.cx
		sp.y = cy
		sp.setCorners pts
		light = mathUtil.clamp(0.3 + 0.7 * nz / 4)		// nz/4 is the face normal's z
		sp.tint = fadeColor(color.lerp("#202030", "#FFFFFF", light), fade)
	end for
end function

//----------------------------------------------------------------------
// Candy-cane bars: striped, shaded bars circling a horizontal cylinder,
// the classic "copper bars", with stripes that scroll along them.
CandyBars = new Effect
CandyBars.n = 6
CandyBars.barW = 460
CandyBars.barH = 28
CandyBars.period = 16		// stripe period (pixels); also the number of frames

white1x1 = Image.create(1, 1, color.white)

// Make the animation frames for one bar: stripes of color c on white,
// shaded like a cylinder, fading out at both ends.
CandyBars.makeFrames = function(c)
	W = self.barW; H = self.barH; P = self.period
	g = new PixelDisplay
	g.clear c, W + P, H
	for x in range(-H, W + P, P)
		g.fillPoly [[x, 0], [x + P/2, 0], [x + P/2 + H, H], [x + H, H]], "#F4F0F0"
	end for
	for y in range(0, H - 1)
		s = sin(pi * (y + 0.5) / H)
		g.drawImage white1x1, 0, y, W + P, 1, 0, 0, 1, 1, "#000000" + hex2(220 * (1 - s)^1.5)
		hl = mathUtil.clamp(1 - abs(y - H * 0.68) / 3)
		if hl > 0 then g.drawImage white1x1, 0, y, W + P, 1, 0, 0, 1, 1, "#FFFFFF" + hex2(110 * hl)
	end for
	wide = g.getImage
	frames = []
	fadeW = 70; step = 2
	tmp = new PixelDisplay
	for o in range(0, P - 1)
		win = wide.getImage(o, 0, W, H)
		tmp.clear color.clear, W, H
		tmp.drawImage win, fadeW, 0, W - 2*fadeW, H, fadeW, 0, W - 2*fadeW, H
		for x in range(0, fadeW - 1, step)
			a = "#FFFFFF" + hex2(255 * ((x + 1) / fadeW)^1.5)
			tmp.drawImage win, x, 0, step, H, x, 0, step, H, a
			tmp.drawImage win, W - x - step, 0, step, H, W - x - step, 0, step, H, a
		end for
		frames.push tmp.getImage
	end for
	return frames
end function

CandyBars.prepare = function
	self.redFrames = self.makeFrames("#C81E28")
	self.greenFrames = self.makeFrames("#1E9A3C")
end function

CandyBars.start = function(demo)
	self.bars = []
	for i in range(0, self.n - 1)
		b = {}
		b.sp = new Sprite
		b.sp.x = demo.cx
		if i % 2 then b.frames = self.greenFrames else b.frames = self.redFrames
		b.sp.image = b.frames[0]
		b.z = 0
		self.bars.push b
	end for
end function

CandyBars.update = function(demo, t, fade)
	n = self.n
	spin = t * 0.03
	spread = 1 + 0.25 * sin(t * 0.011)		// bars bunch together and spread apart
	tilt = 7 * sin(t * 0.008)
	for i in range(0, n - 1)
		b = self.bars[i]
		a = spin + spread * i * 2 * pi / n
		b.z = cos(a)
		near = (b.z + 1) / 2
		b.sp.y = demo.cy + 125 * sin(a) + 14 * demo.pulse * near
		b.sp.x = demo.cx + 30 * sin(t * 0.02 + i * 0.5)
		b.sp.scale = [0.8 + 0.2 * near, 0.6 + 0.6 * near]
		b.sp.rotation = tilt
		frame = floor(t * (1 + i % 3 * 0.5)) % self.period
		if i % 2 then frame = self.period - 1 - frame		// alternate directions
		b.sp.image = b.frames[frame]
		b.sp.tint = fadeColor(color.lerp("#303038", "#FFFFFF", 0.25 + 0.75 * near), fade)
	end for
	// draw the far bars first
	self.bars.sort "z"
	sprites = []
	for b in self.bars
		sprites.push b.sp
	end for
	demo.disp.sprites = sprites
end function

//----------------------------------------------------------------------
// Spinning 3D text: each character is a stack of perspective sprites
// (setCorners), giving it solid, extruded depth.
SpinText = new Effect
SpinText.text = "2026"
SpinText.fontPath = "/sys/fonts/ArialBlack22.bmf"
SpinText.scale = 4
SpinText.slices = 12
SpinText.depth = 26
SpinText.colors = ["#FF4848", "#FFD040", "#50E070", "#70C0FF"]

SpinText.prepare = function
	ensureImport "bmfFonts"
	font = bmfFonts.Font.load(self.fontPath)
	sc = self.scale
	// lay out the characters, centered
	chars = []
	x = 0
	for c in self.text
		d = font.charData(c)
		ch = {"image": font.getCharImage(c), "w": d.width * sc, "h": d.height * sc}
		ch.x = x + (d.relX + d.width / 2) * sc
		x += (d.shift + font.addSpace + 4) * sc
		chars.push ch
	end for
	for ch in chars
		ch.x -= x / 2
	end for
	self.chars = chars
end function

SpinText.start = function(demo)
	chars = self.chars
	self.cards = []
	S = self.slices
	for i in range(0, chars.len - 1)
		ch = chars[i]
		for j in range(0, S - 1)
			card = {}
			card.ch = ch
			card.i = i
			card.zOff = self.depth * (0.5 - j / (S - 1))
			card.face = (j == 0 or j == S - 1)
			card.sp = new Sprite
			card.sp.image = ch.image
			card.sp.x = demo.cx
			card.sp.y = demo.cy
			card.z = 0
			self.cards.push card
		end for
	end for
end function

SpinText.update = function(demo, t, fade)
	r = rotSines(0.25 * sin(t * 0.013), t * 0.022, 0.08 * sin(t * 0.017))
	D = 700
	light = abs(rotate([0, 0, 1], r)[2])
	pop = 1 + 0.12 * demo.pulse
	for card in self.cards
		ch = card.ch
		hw = ch.w / 2 * pop; hh = ch.h / 2 * pop
		bob = 18 * sin(t * 0.07 + card.i * 1.1)
		z = card.zOff
		pts = []
		zs = 0
		for corner in [[-1, -1], [1, -1], [1, 1], [-1, 1]]
			p = rotate([ch.x * pop + corner[0] * hw, bob + corner[1] * hh, z], r)
			k = D / (D - p[2])
			pts.push [demo.cx + p[0] * k, demo.cy + p[1] * k]
			zs += p[2]
		end for
		card.z = zs
		card.sp.setCorners pts
		c = self.colors[card.i % self.colors.len]
		if card.face then
			c = color.lerp(color.lerp(c, "#000000", 0.5), c, 0.3 + 0.7 * light)
			c = color.lerp(c, "#FFFFFF", 0.35 * demo.pulse)
		else
			c = color.lerp(c, "#000000", 0.55 + 0.25 * light)
		end if
		card.sp.tint = fadeColor(c, fade)
	end for
	self.cards.sort "z"
	sprites = []
	for card in self.cards
		sprites.push card.sp
	end for
	demo.disp.sprites = sprites
end function

//----------------------------------------------------------------------
// VU meters: six meters arranged like the arms of a snowflake, tumbling
// gently in 3D.  Each shows the louder of two music channels.  A meter
// is two sprites with the same bar image: one tinted dark, always whole,
// and one tinted bright, cut off (by setCorners and setUVs) at the
// current level.  A third sprite marks the recent peak.
VUMeters = new Effect
// (channel names from carol.ms; missing names are just ignored)
VUMeters.pairs = [["lead", "sleigh"], ["rhyL", "bass"], ["alto", "drums"],
	["tenor", "lead"], ["rhyR", "bass"], ["bari", "alto"]]
VUMeters.nBars = 10
VUMeters.barH = 6		// bar thickness, in image pixels
VUMeters.gap = 4		// space between bars
VUMeters.barW = 28		// bar width (across the meter)
VUMeters.inner = 22		// distance from center to the bottom of a meter
VUMeters.darkColor = "#2E8A3C"
VUMeters.litColor = "#FF2828"
VUMeters.peakColor = "#FFFFFF"

VUMeters.prepare = function
	pitch = self.barH + self.gap
	self.len = self.nBars * pitch - self.gap
	g = new PixelDisplay
	g.clear color.clear, self.barW, self.len
	for i in range(0, self.nBars - 1)
		g.fillRect 0, i * pitch, self.barW, self.barH, color.white
	end for
	self.image = g.getImage
	self.barImage = self.image.getImage(0, 0, self.barW, self.barH)
end function

VUMeters.start = function(demo)
	self.meters = []
	sprites = []
	for i in range(0, 5)
		m = {"level":0, "peak":0, "hold":0}
		m.dark = new Sprite; m.dark.image = self.image
		m.lit = new Sprite; m.lit.image = self.image
		m.top = new Sprite; m.top.image = self.barImage
		sprites += [m.dark, m.lit, m.top]
		self.meters.push m
	end for
	demo.disp.sprites = sprites
	self.chanLevels = {}		// channel name -> current loudness (0-1)
	self.chanMax = {}		// channel name -> loudest volume seen so far
	self.hub = new Sprite
	self.hub.image = dotImage
	self.hub.x = demo.cx; self.hub.y = demo.cy
	demo.disp.sprites.push self.hub
end function

// Update our estimate of how loud each channel is.  (We can't measure
// the sound itself, so we model it: a note jumps to its volume, sags
// slowly while it rings, and drops quickly once it's stopped.)
VUMeters.updateLevels = function(demo, t)
	player = demo.player
	if player == null then
		// no music: make something up, for testing
		for p in self.pairs
			for name in p
				self.chanLevels[name] = abs(sin(t * 0.05 * (1 + name.len / 3) + name.code))
			end for
		end for
		return
	end if
	chans = player.song.channels
	for e in player.triggered
		name = chans[e[1]].name
		vol = e[3]
		if not self.chanMax.hasIndex(name) or vol > self.chanMax[name] then self.chanMax[name] = vol
		if self.chanMax[name] > 0 then self.chanLevels[name] = vol / self.chanMax[name]
	end for
	for ch in chans
		if not self.chanLevels.hasIndex(ch.name) then continue
		if ch.cur != null and ch.cur.isPlaying then
			self.chanLevels[ch.name] *= 0.992
		else
			self.chanLevels[ch.name] *= 0.8
		end if
	end for
end function

VUMeters.update = function(demo, t, fade)
	self.updateLevels demo, t
	r = rotSines(0.45 * sin(t * 0.013), 0.35 * sin(t * 0.0093), t * 0.006)
	D = 700
	pop = 1 + 0.08 * demo.pulse
	n = self.nBars
	pitch = self.barH + self.gap
	hw = self.barW / 2
	dark = fadeColor(self.darkColor, fade)
	lit = fadeColor(color.lerp(self.litColor, "#FFFFFF", 0.3 * demo.pulse), fade)
	peakC = fadeColor(self.peakColor, fade)
	// project a point at distance d along the arm (direction c, s), and
	// offset w across it, into screen coordinates
	rot = @rotate		// (a nested function sees our locals, not module globals)
	proj = function(c, s, d, w)
		p = rot([d * c - w * s, d * s + w * c, 0], r)
		k = D / (D - p[2])
		return [demo.cx + p[0] * k, demo.cy + p[1] * k]
	end function
	for i in range(0, 5)
		m = self.meters[i]
		// the meter's level: the louder of its two channels, with a
		// little flicker, rising fast and falling smoothly
		target = 0
		for name in self.pairs[i]
			if self.chanLevels.hasIndex(name) then target = mathUtil.max(target, self.chanLevels[name])
		end for
		target *= 0.9 + 0.1 * rnd
		m.level = mathUtil.max(target, m.level * 0.9)
		lvl = round(m.level * n)
		if lvl >= m.peak then
			m.peak = lvl; m.hold = 30
		else if m.hold > 0 then
			m.hold -= 1
		else if t % 4 == 0 then
			m.peak -= 1
		end if
		// lay out the three sprites
		a = i * pi / 3
		c = cos(a); s = sin(a)
		d0 = self.inner * pop
		sc = pop		// image pixels -> world units
		m.dark.setCorners [proj(c,s, d0, -hw), proj(c,s, d0, hw),
			proj(c,s, d0 + self.len * sc, hw), proj(c,s, d0 + self.len * sc, -hw)]
		m.dark.tint = dark
		if lvl > 0 then
			f = (lvl * pitch - self.gap) / self.len
			d1 = d0 + self.len * sc * f
			m.lit.setCorners [proj(c,s, d0, -hw), proj(c,s, d0, hw),
				proj(c,s, d1, hw), proj(c,s, d1, -hw)]
			m.lit.setUVs [[0, 0], [1, 0], [1, f], [0, f]]
			m.lit.tint = lit
		else
			m.lit.tint = color.clear
		end if
		if m.peak > lvl then
			d1 = d0 + (m.peak - 1) * pitch * sc
			d2 = d1 + self.barH * sc
			m.top.setCorners [proj(c,s, d1, -hw), proj(c,s, d1, hw),
				proj(c,s, d2, hw), proj(c,s, d2, -hw)]
			m.top.tint = peakC
		else
			m.top.tint = color.clear
		end if
	end for
	self.hub.scale = 1.4 + 0.8 * demo.pulse
	self.hub.tint = fadeColor(color.lerp(self.darkColor, "#FFFFFF", 0.4 + 0.6 * demo.pulse), fade)
end function

//----------------------------------------------------------------------
// The sequencer.
Demo = {}
Demo.fadeFrames = 60
Demo.player = null		// music player, if any (for effects that react to it)

Demo.make = function(disp, cx, cy)
	d = new Demo
	d.disp = disp
	d.cx = cx
	d.cy = cy
	d.pulse = 0
	k32 = new Lissajous
	k32.a = 2; k32.b = 3; k32.c = 4
	d.effects = [new Lissajous, new CandyBars, new VUMeters, new Snowflake, new SpinText, new GiftBox, k32]
	// For debugging, assign just one: d.effects = [new GiftBox]
	for e in d.effects
		e.prepare
	end for
	d.index = -1
	d.next
	return d
end function

Demo.next = function
	if self.index >= 0 and self.effects.len < 2 then return
	self.disp.sprites = []
	self.index = (self.index + 1) % self.effects.len
	self.effect = self.effects[self.index]
	self.t = 0
	self.effect.start self
end function

Demo.kick = function(amount=1)
	if amount > self.pulse then self.pulse = amount
end function

// Call once per frame.  If remaining is given, it's the number of frames
// until the next effect will be started (by calling next), so we can
// fade out in time; otherwise each effect runs for its own duration.
Demo.update = function(remaining=null)
	e = self.effect
	if remaining == null then
		if self.t >= e.duration then
			self.next
			e = self.effect
		end if
		remaining = e.duration - self.t
	end if
	fade = mathUtil.clamp(mathUtil.min(self.t, remaining) / self.fadeFrames)
	e.update self, self.t, fade
	self.t += 1
	self.pulse *= 0.9
	if self.pulse < 0.01 then self.pulse = 0
end function
