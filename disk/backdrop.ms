// backdrop.ms: the static scenery.  Night sky, a dark pine forest along
// the horizon, snowy ground, and a round frozen pond (which reflects
// the forest).
//
// Note: on a PixelDisplay, fillRect, line, fillPoly and setPixel all
// REPLACE pixels (alpha included); only drawImage blends.  So translucent
// washes here are done by stretching a 1x1 white image, tinted.

import "importUtil"
ensureImport "mathUtil"

// y of the horizon (the base of the forest)
horizonY = 250

// The pond is an ellipse, centered below the bottom of the screen.
pondCX = 480
pondCY = -132
pondRX = 550
pondRY = 360
pondTop = pondCY + pondRY		// y of the far shore (228)

skyTop = "#02030A"
skyHorizon = "#1A2642"
pondFar = "#1E2B46"			// ice color at the far shore...
pondNear = "#0A0F1C"		// ...and at the bottom of the screen
snowFar = "#222B40"			// snow color at the horizon...
snowNear = "#3C4862"		// ...and at the bottom of the screen
glintColor = "#BED2F0"
bankColor = "#C0D0F0"

pondRows = []		// opaque ice color for each row y (0 to horizonY-1)
forestTrees = []		// [x, height] of every tree in the forest (both rows)
forestColors = ["#101828", "#070A12"]		// far row, near row
glints = []			// streaks in the ice: [x, y, length, color]

white1x1 = Image.create(1, 1, color.white)

// Return color c (an HTML color string) with the given alpha (0-255).
withAlpha = function(c, alpha)
	a = mathUtil.clamp(round(alpha), 0, 255)
	return c[:7] + "0123456789ABCDEF"[floor(a/16)] + "0123456789ABCDEF"[a%16]
end function

// Blend a translucent color over row y of pixel display g.
washRow = function(g, y, c)
	g.drawImage white1x1, 0, y, 960, 1, 0, 0, 1, 1, c
end function

// Return the [left, right] x extent of the pond at row y,
// or null if that row doesn't cross the pond.
pondSpan = function(y)
	t = (y + 0.5 - pondCY) / pondRY
	if t >= 1 then return null
	hw = pondRX * sqrt(1 - t*t)
	return [round(pondCX - hw), round(pondCX + hw)]
end function

// One pine tree: three stacked triangles.  If mirror, draw it upside
// down below the horizon, as a reflection.
drawPine = function(g, x, h, c, mirror=false)
	w = h * 0.5
	tiers = [[0.0, 0.55, 1.0], [0.3, 0.8, 0.75], [0.55, 1.0, 0.5]]
	for t in tiers
		yb = h * t[0]
		yt = h * t[1]
		hw = w * t[2] / 2
		if mirror then
			g.fillPoly [[x - hw, horizonY - yb], [x + hw, horizonY - yb], [x, horizonY - yt]], c
		else
			g.fillPoly [[x - hw, horizonY + yb], [x + hw, horizonY + yb], [x, horizonY + yt]], c
		end if
	end for
end function

// Make a white filled ellipse image (used to brighten the snow bank).
ellipseImage = function(w, h)
	tmp = new PixelDisplay
	tmp.clear color.clear, w, h
	tmp.fillEllipse 0, 0, w, h, color.white
	return tmp.getImage
end function

// Draw the sky, stars, forest, snowy ground and pond onto pixel display g.
drawBackground = function(g)
	g.clear color.black
	// sky above the horizon
	for y in range(horizonY, 639)
		t = (y - horizonY) / (639 - horizonY)
		g.fillRect 0, y, 960, 1, color.lerp(skyHorizon, skyTop, t^0.7)
	end for
	// stars
	for i in range(1, 160)
		x = floor(rnd * 960)
		y = horizonY + 110 + floor(rnd * (640 - horizonY - 110))
		c = color.lerp("#3C3C46", "#D2D2E0", rnd)
		if rnd < 0.1 then c = color.white
		g.setPixel x, y, c
	end for
	// First, the whole ground as ice: an opaque gradient (remembering
	// each row's color), with the forest reflected in it.
	outer.pondRows = []
	for y in range(0, horizonY - 1)
		t = (horizonY - 1 - y) / (horizonY - 1)	// 0 at the horizon, 1 at the bottom
		c = color.lerp(pondFar, pondNear, t^0.8)
		pondRows.push c
		g.fillRect 0, y, 960, 1, c
	end for
	// forest: a far row (lighter), then a near row (darker), each with
	// its reflection
	rows = [{"col":forestColors[0], "hmin":30, "hmax":60, "step":14},
	        {"col":forestColors[1], "hmin":40, "hmax":95, "step":22}]
	outer.forestTrees = []
	for row in rows
		x = -20
		while x < 990
			h = row.hmin + rnd * (row.hmax - row.hmin)
			drawPine g, x, h, row.col
			drawPine g, x, h, row.col, true
			forestTrees.push [x, h]
			x += row.step * (0.6 + rnd * 0.8)
		end while
	end for
	// wash the ice again, translucently, to soften the reflected trees
	// (more so farther from the shore)
	for y in range(0, horizonY - 1)
		t = mathUtil.clamp((horizonY - y) / 100)
		washRow g, y, withAlpha(pondRows[y], 60 + 160 * t)
	end for
	iceImg = g.getImage(0, 0, 960, horizonY)
	// Now cover the ground with snow...
	for y in range(0, horizonY - 1)
		t = (horizonY - 1 - y) / (horizonY - 1)
		g.fillRect 0, y, 960, 1, color.lerp(snowFar, snowNear, t^1.2)
	end for
	// ...with a faint brighter bank around the pond...
	ell = ellipseImage(256, 256)
	kMax = mathUtil.min(1.05, (horizonY - 3 - pondCY) / pondRY)
	for i in range(0, 5)
		k = 1 + (kMax - 1) * (1 - i/5)
		g.drawImage ell, pondCX - pondRX * k, pondCY - pondRY * k,
			2 * pondRX * k, 2 * pondRY * k, 0, 0, 256, 256, withAlpha(bankColor, 6)
	end for
	// ...and some sparkles.
	for i in range(1, 400)
		y = floor(rnd * (horizonY - 3))
		x = floor(rnd * 960)
		if pondSpan(y) and x > pondSpan(y)[0] - 4 and x < pondSpan(y)[1] + 4 then continue
		base = g.pixel(x, y)
		g.setPixel x, y, color.lerp(base, "#C8D4F0", 0.15 + 0.35 * rnd^2)
	end for
	// Then put the ice back, inside the pond.
	for y in range(0, pondTop, 1)
		span = pondSpan(y)
		if span == null then continue
		w = span[1] - span[0]
		g.drawImage iceImg, span[0], y, w, 1, span[0], y, w, 1
	end for
	// streaks and glints in the ice (kept inside the pond)
	outer.glints = []
	while glints.len < 50
		y = floor(rnd * (pondTop - 6))
		span = pondSpan(y)
		x = span[0] + 6 + floor(rnd * (span[1] - span[0] - 12))
		len = 20 + floor(rnd * 140)
		len = mathUtil.min(len, span[1] - 6 - x)
		if len < 10 then continue
		c = color.lerp(pondRows[y], glintColor, 0.12 + rnd * 0.12)
		glints.push [x, y, len, c]
		g.fillRect x, y, len, 1, c
	end while
	// the rim of the pond, where the ice meets the snow
	n = 900
	for i in range(0, n)
		a = pi * i / n
		x = pondCX + pondRX * cos(a)
		y = pondCY + pondRY * sin(a)
		if y < 0 then continue
		t = (horizonY - 1 - y) / (horizonY - 1)
		rim = color.lerp(color.lerp(snowFar, snowNear, t), "#8898B8", 0.35)
		g.fillRect round(x) - 1, round(y) - 1, 2, 2, rim
	end for
end function

// Draw the reflection mask onto pixel display g, which goes in front of
// the scroller's reflections.  Outside the pond (and above surfaceY) it's
// an exact copy of the background bg, so reflections never show on the
// snow.  Inside the pond, it's clear at surfaceY, then fades to fully
// opaque over fadeRows rows, using exactly the pond's own colors (from
// drawBackground), so it hides the reflected letters and nothing else.
drawReflectionMask = function(g, bg, surfaceY, fadeRows=50)
	g.clear color.clear
	top = mathUtil.min(floor(surfaceY) + 1, horizonY)
	g.drawImage bg.getImage(0, 0, 960, top), 0, 0
	inset = 3		// leave the rim opaque
	spans = {}
	for y in range(0, top - 1, 1)
		span = pondSpan(y)
		if span == null then continue
		t = mathUtil.clamp((surfaceY - y) / fadeRows)
		alpha = mathUtil.lerp(100, 255, t)
		if t <= 0 then alpha = 0
		x0 = span[0] + inset
		x1 = span[1] - inset
		g.fillRect x0, y, x1 - x0, 1, withAlpha(pondRows[y], alpha)
		spans[y] = alpha
	end for
	// the same glints, so they match the background exactly
	for gl in glints
		if spans.hasIndex(gl[1]) then
			g.fillRect gl[0], gl[1], gl[2], 1, withAlpha(gl[3], spans[gl[1]])
		end if
	end for
end function
