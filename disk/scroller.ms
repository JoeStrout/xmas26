// scroller.ms: a sine-wave scroller with a reflection in the pond.
// Each letter is a sprite, rotated to follow the slope of the wave;
// each has a flipped twin on the reflection layer (behind the pond).
//
// The text may contain effect tags in curly braces:
//	{red} {green} {gold} {white} {blue} {silver} {pink}	fixed color
//	{#FF8040} or {color:FF8040}	fixed color, by hex RGB
//	{rainbow}		back to the cycling palette (the default)
//	{speed:2}		scroll speed, in pixels per frame (default 4)
//	{amp:10}		wave height, in pixels (default 38; 0 is flat)
//	{pause:120}		stop scrolling for this many frames
//	{reset}			default speed, wave and color
//	{{				a literal "{"
// Color tags apply to the letters that follow.  Speed, wave and pause
// tags take effect when their spot in the text reaches the right edge of
// the screen, i.e. once the text before them has scrolled fully into
// view (so put spaces before a pause to move the text further left).
// Speed and wave changes ease in smoothly.

import "bmfFonts"
import "stringUtil"

Scroller = {}
Scroller.speed = 4			// pixels per frame
Scroller.amplitude = 38		// wave height, in pixels
Scroller.wavelength = 420	// wave length, in pixels
Scroller.waveSpeed = 0.035	// how fast the wave moves, radians per frame
Scroller.surfaceY = 100		// pond surface (mirror line)
Scroller.gap = 3			// closest the baseline gets to the surface
Scroller.colorSpeed = 0.6	// palette steps per frame
Scroller.spacing = 1		// extra space between letters (unscaled pixels)
Scroller.easing = 0.04		// fraction of the way to a new speed/amp per frame
Scroller.triggerX = 960		// where speed/amp/pause tags take effect

namedColors = {"gold":"#FFCE00FF"}
for kv in color
	if @kv.value isa string and kv.value[0] == "#" then namedColors[kv.key] = kv.value
end for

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

// Parse one tag (the text between the braces) into an action map,
// or return null if it's not a tag we know.
parseTag = function(s)
	s = s.trim
	if s.len > 1 and s[0] == "#" then s = "color:" + s[1:]
	colon = s.indexOf(":")
	if colon == null then
		name = s.lower; arg = ""
	else
		name = s[:colon].trim.lower; arg = s[colon+1:].trim
	end if
	if namedColors.hasIndex(name) then return {"kind":"color", "value":namedColors[name]}
	if name == "rainbow" then return {"kind":"color", "value":null}
	if name == "reset" then return {"kind":"reset"}
	if name == "color" or name == "c" then
		if arg and arg[0] == "#" then arg = arg[1:]
		if arg.len == 6 or arg.len == 8 then return {"kind":"color", "value":"#" + arg.upper}
		return null
	end if
	if name == "speed" or name == "amp" or name == "pause" then
		return {"kind":name, "value":val(arg)}
	end if
	return null
end function

// Split text into a list of items: single characters (strings), and
// tag actions (maps).  Unknown tags are left in as plain text.
parseText = function(text)
	items = []
	i = 0
	n = text.len
	while i < n
		c = text[i]
		if c == "{" then
			if i + 1 < n and text[i+1] == "{" then
				items.push c
				i += 2
				continue
			end if
			j = text.indexOf("}", i)
			if j != null then
				tag = parseTag(text[i+1:j])
				if tag != null then
					items.push tag
					i = j + 1
					continue
				end if
			end if
		end if
		items.push c
		i += 1
	end while
	return items
end function

// Make a scroller.  letterDisp and reflDisp are sprite displays.
Scroller.make = function(letterDisp, reflDisp, text, fontPath, scale=2)
	s = new Scroller
	s.letterDisp = letterDisp
	s.reflDisp = reflDisp
	s.items = parseText(text)
	s.textPos = 0
	s.curColor = null	// null means rainbow
	s.curSpeed = Scroller.speed; s.targetSpeed = Scroller.speed
	s.amp = Scroller.amplitude; s.targetAmp = Scroller.amplitude
	s.pauseFrames = 0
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
	for c in s.items
		if c isa string then s.glyph c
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
			g.image = img
			g.dx = (d.relX + d.width / 2) * sc
			g.dy = (self.baseRef - d.relY - d.height / 2) * sc
		end if
		g.advance = (d.shift + self.font.addSpace + self.spacing) * sc
	end if
	self.glyphs[c] = g
	return g
end function

// Add the next character of the text at pen position x.
// Color tags are applied right away; others ride along on the letter,
// to be applied when it reaches triggerX.
Scroller.addLetter = function(x)
	actions = null
	n = self.items.len
	for tries in range(0, n)
		c = self.items[self.textPos]
		self.textPos = (self.textPos + 1) % n
		if c isa string then break
		if c.kind == "color" then
			self.curColor = c.value
		else
			if c.kind == "reset" then self.curColor = null
			if actions == null then actions = []
			actions.push c
		end if
		c = " "		// (in case the text is all tags)
	end for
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
	L.tint = self.curColor
	L.actions = actions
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

// Apply a speed/amp/pause/reset action.
Scroller.doAction = function(a)
	if a.kind == "speed" then
		self.targetSpeed = a.value
	else if a.kind == "amp" then
		self.targetAmp = a.value
	else if a.kind == "pause" then
		self.pauseFrames = a.value
	else if a.kind == "reset" then
		self.targetSpeed = Scroller.speed
		self.targetAmp = Scroller.amplitude
	end if
end function

Scroller.update = function
	self.phase += self.waveSpeed
	self.colorPhase += self.colorSpeed
	e = self.easing
	self.amp += (self.targetAmp - self.amp) * e
	// scroll (unless paused), and add/remove letters at the ends
	if self.pauseFrames > 0 then
		self.pauseFrames -= 1
		self.curSpeed = 0
	else
		self.curSpeed += (self.targetSpeed - self.curSpeed) * e
		if abs(self.curSpeed - self.targetSpeed) < 0.01 then self.curSpeed = self.targetSpeed
		speed = self.curSpeed
		trig = self.triggerX
		for L in self.letters
			L.x -= speed
			if L.actions != null and L.x <= trig then
				for a in L.actions
					self.doAction a
				end for
				L.actions = null
			end if
		end for
	end if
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
	amp = self.amp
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
		tint = L.tint
		if tint == null then tint = pal[floor(L.idx * 3 + self.colorPhase) % np]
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
