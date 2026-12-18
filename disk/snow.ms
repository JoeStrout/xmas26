// snow.ms: falling snow, as a layer of sprites.  Use several layers
// (with different sizes and speeds) for parallax.

// Make a soft round flake image of the given diameter.
flakeImage = function(size)
	img = Image.create(size, size, color.clear)
	r = size / 2
	for y in range(0, size - 1)
		for x in range(0, size - 1)
			d = sqrt((x + 0.5 - r)^2 + (y + 0.5 - r)^2) / r
			if d >= 1 then continue
			a = round(255 * (1 - d^2))
			img.setPixel x, y, color.rgba(255, 255, 255, a)
		end for
	end for
	return img
end function

SnowLayer = {}
SnowLayer.wind = 0		// shared horizontal drift, in pixels/frame

// Make a snow layer on sprite display disp.
//	count: number of flakes;  size: flake image size
//	speed: [min, max] fall speed in pixels per frame
//	alpha: opacity (0-255);  floorY: flakes vanish below this
SnowLayer.make = function(disp, count, size, speed, alpha, floorY, windFactor=1)
	layer = new SnowLayer
	layer.disp = disp
	layer.floorY = floorY
	layer.windFactor = windFactor
	layer.flakes = []
	img = flakeImage(size)
	tint = color.rgba(235, 242, 255, alpha)
	for i in range(1, count)
		sp = new Sprite
		sp.image = img
		sp.tint = tint
		sp.x = rnd * 960
		sp.y = floorY + rnd * (680 - floorY)
		sp.vy = speed[0] + rnd * (speed[1] - speed[0])
		sp.phase = rnd * 2 * pi
		sp.swayRate = 0.01 + rnd * 0.03
		sp.sway = 0.2 + rnd * 0.5
		sp.scale = 0.7 + rnd * 0.5
		disp.sprites.push sp
		layer.flakes.push sp
	end for
	return layer
end function

SnowLayer.update = function
	wind = SnowLayer.wind * self.windFactor
	floorY = self.floorY
	for sp in self.flakes
		sp.phase += sp.swayRate
		sp.x += wind + sin(sp.phase) * sp.sway
		sp.y -= sp.vy
		if sp.y < floorY then
			sp.y = 650
			sp.x = rnd * 960
		end if
		if sp.x < -10 then
			sp.x += 980
		else if sp.x > 970 then
			sp.x -= 980
		end if
	end for
end function
