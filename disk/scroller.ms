// scroller.ms: a sine-wave scroller with a reflection in the pond.
// Each letter is a sprite, rotated to follow the slope of the wave;
// each has a flipped twin on the reflection layer (behind the pond).

import "bmfFonts"

Scroller = {}
Scroller.speed = 4			// pixels per frame
Scroller.amplitude = 38		// wave height, in pixels
Scroller.wavelength = 420	// wave length, in pixels
Scroller.waveSpeed = 0.035	// how fast the wave moves, radians per frame
Scroller.surfaceY = 150		// pond surface (mirror line)
Scroller.gap = 3			// closest the baseline gets to the surface
Scroller.colorSpeed = 0.6	// palette steps per frame
Scroller.spacing = 1		// extra space between letters (unscaled pixels)

// Make a white copy of an image, keeping its alpha, so tints work.
whiten = function(img)
	result = Image.create(img.width, img.height, color.clear)
	for y in range(0, img.height - 1)
		for x in range(0, img.width - 1)
			a = img.pixel(x, y)[7:9]
			if a != "00" then result.setPixel x, y, "#FFFFFF" + a
		end for
	end for
	return result
end function

// A smooth looping palette: candy-cane red, gold, white, green...
makePalette = function(n=64)
	keys = [[255, 60, 60], [255, 200, 60], [255, 255, 255], [80, 230, 110], [120, 200, 255], [255, 60, 60]]
	pal = []
	for i in range(0, n - 1)
		t = i / n * (keys.len - 1)
		k = floor(t)
		f = t - k
		a = keys[k]; b = keys[k + 1]
		pal.push color.rgb(round(a[0] + (b[0]-a[0])*f), round(a[1] + (b[1]-a[1])*f), round(a[2] + (b[2]-a[2])*f))
	end for
	return pal
end function

// Make a scroller.  letterDisp and reflDisp are sprite displays.
Scroller.make = function(letterDisp, reflDisp, text, fontPath, scale=2)
	s = new Scroller
	s.letterDisp = letterDisp
	s.reflDisp = reflDisp
	s.text = text
	s.textPos = 0
	s.scale = scale
	s.font = bmfFonts.Font.load(fontPath)
	s.glyphs = {}
	s.letters = []		// active letters, left to right
	s.pool = []			// recycled letters
	s.phase = 0
	s.colorPhase = 0
	s.palette = makePalette
	s.k = 2 * pi / s.wavelength
	// Baseline reference: the bottom of "H"
	h = s.font.charData("H")
	s.baseRef = h.relY + h.height
	s.blank = Image.create(1, 1, color.clear)
	// Prepare glyphs for every character in the text
	for c in text
		s.glyph c
	end for
	return s
end function

// Get (and cache) the info for one character: white image, advance,
// and the offset from its baseline-left point to the sprite center.
Scroller.glyph = function(c)
	if self.glyphs.hasIndex(c) then return self.glyphs[c]
	g = {}
	d = self.font.charData(c)
	sc = self.scale
	if d == null then d = self.font.charData(" ")
	if d == null then
		g.image = self.blank
		g.advance = 10 * sc
		g.dx = 0; g.dy = 0
	else
		img = self.font.getCharImage(c)
		if img == null or d.width == 0 then
			g.image = self.blank
			g.dx = 0; g.dy = 0
		else
			g.image = img // not necessary: whiten(img)
			g.dx = (d.relX + d.width / 2) * sc
			g.dy = (self.baseRef - d.relY - d.height / 2) * sc
		end if
		g.advance = (d.shift + self.font.addSpace + self.spacing) * sc
	end if
	self.glyphs[c] = g
	return g
end function

// Add the next character of the text at pen position x.
Scroller.addLetter = function(x)
	c = self.text[self.textPos]
	self.textPos = (self.textPos + 1) % self.text.len
	g = self.glyph(c)
	if self.pool then
		L = self.pool.pop
	else
		L = {}
		L.sp = new Sprite
		L.sp.scale = self.scale
		L.rf = new Sprite
		L.rf.scale = [self.scale, -self.scale]
		self.letterDisp.sprites.push L.sp
		self.reflDisp.sprites.push L.rf
	end if
	L.sp.image = g.image
	L.rf.image = g.image
	L.x = x
	L.g = g
	L.idx = self.textPos
	self.letters.push L
end function

// Letters that scroll off the left are recycled (their sprites stay in
// the display, parked off-screen), rather than removed.
Scroller.removeFirst = function
	L = self.letters.pull
	L.sp.x = -999
	L.rf.x = -999
	self.pool.push L
end function

Scroller.update = function
	self.phase += self.waveSpeed
	self.colorPhase += self.colorSpeed
	// scroll, and add/remove letters at the ends
	for L in self.letters
		L.x -= self.speed
	end for
	while self.letters and self.letters[0].x + self.letters[0].g.advance < -40
		self.removeFirst
	end while
	if self.letters then
		nextX = self.letters[-1].x + self.letters[-1].g.advance
	else
		nextX = 960
	end if
	while nextX < 1000
		self.addLetter nextX
		nextX += self.letters[-1].g.advance
	end while
	// position each letter on the wave
	k = self.k
	amp = self.amplitude
	midY = self.surfaceY + self.gap + amp
	surf2 = self.surfaceY * 2
	pal = self.palette
	np = pal.len
	degPerRad = 180 / pi
	for L in self.letters
		g = L.g
		cx = L.x + g.dx
		a = k * cx - self.phase
		by = midY + amp * sin(a)
		ang = atan(amp * k * cos(a))
		ca = cos(ang); sa = sin(ang)
		x = cx - sa * g.dy
		y = by + ca * g.dy
		tint = pal[floor(L.idx * 3 + self.colorPhase) % np]
		sp = L.sp
		sp.x = x; sp.y = y
		sp.rotation = ang * degPerRad
		sp.tint = tint
		rf = L.rf
		rf.x = x; rf.y = surf2 - y
		rf.rotation = -ang * degPerRad
		rf.tint = tint
	end for
end function
