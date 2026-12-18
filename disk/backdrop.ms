// backdrop.ms: the static scenery.  Night sky, a dark pine forest along
// the horizon (and its reflection), and the frozen pond.
//
// Note: on a PixelDisplay, fillRect, line, fillPoly and setPixel all
// REPLACE pixels (alpha included); only drawImage blends.  So translucent
// washes here are done by stretching a 1x1 white image, tinted.

import "importUtil"
ensureImport "mathUtil"

// y of the pond surface (the horizon line)
pondY = 250

skyTop = "#02030A"
skyHorizon = "#1A2642"
pondTop = "#1E2B46"			// pond color at the far shore...
pondBottom = "#0A0F1C"		// ...and at the bottom of the screen
glintColor = "#BED2F0"

pondRows = []		// opaque pond color for each row y (0 to pondY-1)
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
			g.fillPoly [[x - hw, pondY - yb], [x + hw, pondY - yb], [x, pondY - yt]], c
		else
			g.fillPoly [[x - hw, pondY + yb], [x + hw, pondY + yb], [x, pondY + yt]], c
		end if
	end for
end function

// Draw the sky, stars, forest, and pond onto pixel display g.
drawBackground = function(g)
	g.clear color.black
	// sky above the horizon
	for y in range(pondY, 639)
		t = (y - pondY) / (639 - pondY)
		g.fillRect 0, y, 960, 1, color.lerp(skyHorizon, skyTop, t^0.7)
	end for
	// the pond: an opaque gradient; remember each row's color
	outer.pondRows = []
	for y in range(0, pondY - 1)
		t = (pondY - 1 - y) / (pondY - 1)		// 0 at the far shore, 1 at the bottom
		c = color.lerp(pondTop, pondBottom, t^0.8)
		pondRows.push c
		g.fillRect 0, y, 960, 1, c
	end for
	// stars
	for i in range(1, 160)
		x = floor(rnd * 960)
		y = pondY + 110 + floor(rnd * (640 - pondY - 110))
		c = color.lerp("#3C3C46", "#D2D2E0", rnd)
		if rnd < 0.1 then c = color.white
		g.setPixel x, y, c
	end for
	// forest: a far row (lighter), then a near row (darker), each with
	// its reflection
	rows = [{"col":"#101828", "hmin":30, "hmax":60, "step":14},
	        {"col":"#070A12", "hmin":40, "hmax":95, "step":22}]
	for row in rows
		x = -20
		while x < 990
			h = row.hmin + rnd * (row.hmax - row.hmin)
			drawPine g, x, h, row.col
			drawPine g, x, h, row.col, true
			x += row.step * (0.6 + rnd * 0.8)
		end while
	end for
	// wash the pond again, translucently, to soften the reflected trees
	// (more so farther from the shore)
	for y in range(0, pondY - 1)
		t = mathUtil.clamp((pondY - y) / 100)
		washRow g, y, withAlpha(pondRows[y], 60 + 160 * t)
	end for
	// streaks and glints in the ice
	outer.glints = []
	for i in range(1, 70)
		y = floor(rnd * (pondY - 4))
		x = floor(rnd * 960)
		len = 20 + floor(rnd * 140)
		c = color.lerp(pondRows[y], glintColor, 0.12 + rnd * 0.12)
		glints.push [x, y, len, c]
		g.fillRect x, y, len, 1, c
	end for
	// a faint snowy bank along the far shore, and a bright edge to the ice
	g.fillRect 0, pondY, 960, 2, "#2D3750"
	g.fillRect 0, pondY - 1, 960, 1, color.lerp(pondRows[-1], "#788CB4", 0.35)
end function

// Draw the reflection mask onto pixel display g, which goes in front of
// the scroller's reflections.  It's clear above surfaceY, then fades to
// fully opaque over fadeRows rows, using exactly the pond's own colors
// (from drawBackground), so it hides the reflected letters and nothing else.
drawReflectionMask = function(g, surfaceY, fadeRows=50)
	g.clear color.clear
	alphas = {}
	for y in range(0, floor(surfaceY), 1)
		if y >= pondRows.len then break
		t = mathUtil.clamp((surfaceY - y) / fadeRows)
		if t <= 0 then continue
		alphas[y] = mathUtil.lerp(100, 255, t)
		g.fillRect 0, y, 960, 1, withAlpha(pondRows[y], alphas[y])
	end for
	// the same glints, so they match the background exactly
	for gl in glints
		if alphas.hasIndex(gl[1]) then
			g.fillRect gl[0], gl[1], gl[2], 1, withAlpha(gl[3], alphas[gl[1]])
		end if
	end for
end function
