// scene.ms: the main demo scene.  Sky, forest, frozen pond, snow in
// three layers, and the sine scroller with its reflection.
//
// Display layers (0 is frontmost):
//	0 sprites: near snow			4 sprites: middle snow
//	1 sprites: scroller (and tree)	5 sprites: main demo area
//	2 pixels:  pond (translucent)	6 sprites: far snow
//	3 sprites: reflections			7 pixels:  sky, forest, reflections

import "stringUtil"
import "backdrop"
import "snow"
import "scroller"
import "tree"
import "effects"
import "tracker"
import "carol"
import "wumpus"

// Fallback scroll text, used only if scrollText.txt can't be found.
defaultScrollText = "    MERRY CHRISTMAS FROM MINI MICRO!     "

// Load the scroll text from scrollText.txt (looked for in the current
// directory, then the import paths).  Lines are joined with a space;
// blank lines and lines starting with // are skipped.
loadScrollText = function
	for dir in [file.curdir] + env.importPaths
		lines = file.readLines(file.child(dir, "scrollText.txt"))
		if lines == null then continue
		for i in lines.indexes
			lines[i] = lines[i].rot13
		end for
		return lines.join(" ")
	end for
	return defaultScrollText
end function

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
	
	// for debugging, replace the near snow with a text display:
	//display(0).mode = displayMode.text; globals.text = display(0)
end function

setup = function
	setupDisplays
	backdrop.drawBackground bgDisp
	globals.xmasTree = tree.Tree.make(letterDisp, 74, 140)
	globals.scroll = scroller.Scroller.make(letterDisp, reflDisp, loadScrollText,
		"/sys/fonts/NotoSerifBold-24.bmf", 2)
	backdrop.drawReflectionMask pondDisp, bgDisp, scroll.surfaceY
	globals.demoArea = effects.Demo.make(demoDisp, 480, 455)
	y = backdrop.horizonY
	globals.snowLayers = [
		snow.SnowLayer.make(farSnowDisp, 90, 3, [0.25, 0.45], 140, y + 2, 0.4),
		snow.SnowLayer.make(midSnowDisp, 45, 6, [0.6, 1.0], 190, y - 4, 0.7),
		snow.SnowLayer.make(nearSnowDisp, 18, 12, [1.4, 2.2], 220, -20, 1.2)]
	globals.theWumpus = wumpus.Wumpus.make(farSnowDisp, bgDisp, backdrop)
	setupMusic
	globals.frame = 0
end function

// Build the song and its player, and work out the frame on which each
// section starts (so effect changes can fade out right on time).
setupMusic = function
	globals.song = carol.makeSong
	song.prewarm
	globals.player = song.player
	demoArea.player = player
	// tag each sound with its instrument name, so we can tell what played
	for ch in song.channels
		for name in ch.sounds.indexes
			ch.sounds[name].instName = name
		end for
	end for
	globals.leadChan = -1
	for i in song.channels.indexes
		if song.channels[i].name == "lead" then globals.leadChan = i
	end for
	// rowStart[r]: the player frame on which row r plays
	globals.rowStart = [1]
	for f in song.rowFrames
		rowStart.push rowStart[-1] + f
	end for
	globals.lastMark = 0
	globals.lastRow = -1
	globals.restartIn = 0
end function

// React to the notes the player just played.  The demo effects pulse on
// the beat (4 per bar), whatever the drums are doing.
musicVisuals = function
	if player.curRow != lastRow then
		globals.lastRow = player.curRow
		if player.rowInBar % (song.rowsPerBar / 3) == 0 then demoArea.kick 1
	end if
	for e in player.triggered
		snd = e[2]
		if not snd.hasIndex("instName") then continue
		name = snd.instName
		if name == "drum_c" then
			xmasTree.flash null, 1
			xmasTree.flashStar 1
		else if name == "bells" or name == "sleigh" then
			xmasTree.flashStar 0.8
		end if
		if e[1] == leadChan and e[6] != null then xmasTree.flash e[6] % 4, 1
	end for
end function

// Advance the music one frame; return frames until the next section.
updateMusic = function
	if player.done then
		// a short pause at the end, then start over
		if restartIn == 0 then globals.restartIn = 150
		globals.restartIn -= 1
		if restartIn == 0 then
			player.reset
			globals.lastMark = 0
			demoArea.next
			return null
		end if
		return restartIn
	end if
	player.update
	if player.markIdx != lastMark and player.markIdx >= 0 then
		globals.lastMark = player.markIdx
		demoArea.next
	end if
	musicVisuals
	marks = song.marks
	if lastMark + 1 < marks.len then
		return rowStart[marks[lastMark + 1].row] - player.frame
	end if
	return rowStart[-1] - player.frame + 150
end function

update = function
	globals.frame += 1
	remaining = updateMusic
	snow.SnowLayer.wind = 0.3 * sin(frame * 0.004) + 0.15 * sin(frame * 0.0137)
	for layer in snowLayers
		layer.update
	end for
	scroll.update
	xmasTree.update
	if theWumpus then theWumpus.update
	demoArea.update remaining
end function
