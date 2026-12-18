// scene.ms: the main demo scene.  Sky, forest, frozen pond, snow in
// three layers, and the sine scroller with its reflection.
//
// Display layers (0 is frontmost):
//	0 sprites: near snow			4 sprites: middle snow
//	1 sprites: scroller (and tree)	5 sprites: main demo area
//	2 pixels:  pond (translucent)	6 sprites: far snow
//	3 sprites: reflections			7 pixels:  sky, forest, reflections

import "backdrop"
import "snow"
import "scroller"

scrollText = "    MERRY CHRISTMAS FROM MINI MICRO!     " +
  "THIS IS JUST PLACEHOLDER TEXT, TO SEE HOW THE SCROLLER LOOKS AS IT " +
  "WAVES ITS WAY ACROSS THE FROZEN POND...     " +
  "GREETINGS TO EVERYONE IN THE MINISCRIPT COMMUNITY!     "

setupDisplays = function
	for i in range(0, 7)
		if i == 2 or i == 7 then
			display(i).mode = displayMode.pixel
		else
			display(i).mode = displayMode.sprite
			display(i).sprites = []
		end if
		display(i).clear
	end for
	globals.nearSnowDisp = display(0)
	globals.letterDisp = display(1)
	globals.pondDisp = display(2)
	globals.reflDisp = display(3)
	globals.midSnowDisp = display(4)
	globals.demoDisp = display(5)
	globals.farSnowDisp = display(6)
	globals.bgDisp = display(7)
end function

setup = function
	setupDisplays
	backdrop.drawBackground bgDisp
	globals.scroll = scroller.Scroller.make(letterDisp, reflDisp, scrollText,
		"/sys/fonts/NotoSerifBold-24.bmf", 2)
	backdrop.drawReflectionMask pondDisp, scroll.surfaceY
	y = backdrop.pondY
	globals.snowLayers = [
		snow.SnowLayer.make(farSnowDisp, 90, 3, [0.25, 0.45], 140, y + 2, 0.4),
		snow.SnowLayer.make(midSnowDisp, 45, 6, [0.6, 1.0], 190, y - 4, 0.7),
		snow.SnowLayer.make(nearSnowDisp, 18, 12, [1.4, 2.2], 220, -20, 1.2)]
	globals.frame = 0
end function

update = function
	globals.frame += 1
	snow.SnowLayer.wind = 0.3 * sin(frame * 0.004) + 0.15 * sin(frame * 0.0137)
	for layer in snowLayers
		layer.update
	end for
	scroll.update
end function
