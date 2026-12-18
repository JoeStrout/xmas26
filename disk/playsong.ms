// playsong.ms: listen to the music, with a simple display.
//	Left/Right arrows: previous/next section
//	Space: pause/resume
//	Up/Down: channel cursor;  M: mute/unmute that channel;  S: solo it
//	Esc: quit
import "carol"

clear
text.color = color.silver
print "Building song..."
song = carol.makeSong
song.prewarm
player = song.player
chans = song.channels
noteNames = "C C# D Eb E F F# G G# A Bb B".split
noteName = function(n)
	if n == null then return "*"
	return noteNames[n % 12] + (floor(n/12) - 1)
end function

flash = [0] * chans.len		// frames of highlight left, per channel
lastNote = [""] * chans.len
cursor = 0
paused = false

drawStatic = function
	clear
	text.color = color.yellow
	text.row = 25; text.column = 2
	print "Carol of the Bells (metal) -- tracker test"
	text.color = color.gray
	text.row = 1; text.column = 2
	print "<- -> section   space pause   up/dn + M mute, S solo   esc quit"
end function

drawStatus = function
	text.color = color.white
	text.row = 22; text.column = 2
	s = "Section: " + player.section + "   bar " + (player.bar + 1) + "   beat " + (floor(player.rowInBar / 4) + 1) + "    "
	if paused then s += "[PAUSED]  " else s += "          "
	print s
	text.row = 21; text.column = 2
	print "Time: " + round(player.frame / 60, 1) + " s of ~" + round(song.totalFrames / 60) + " s     "
	for i in chans.indexes
		ch = chans[i]
		text.row = 18 - i; text.column = 2
		if i == cursor then text.color = color.aqua else text.color = color.gray
		mark = "  "
		if i == cursor then mark = "> "
		vol = "    "
		if ch.volume == 0 then vol = "MUTE"
		print mark + (ch.name + "      ")[:7] + vol + "  "
		text.row = 18 - i; text.column = 18
		if flash[i] > 0 then
			text.color = color.lerp(color.gray, color.orange, flash[i] / 8)
		else
			text.color = color.gray
		end if
		print (lastNote[i] + "        ")[:8]
		bar = ""
		if flash[i] > 0 then bar = "#" * flash[i]
		text.row = 18 - i; text.column = 28
		print (bar + "          ")[:10]
	end for
end function

// (for automated testing: stop after this many frames, if set)
testFrames = 0
if env.hasIndex("playsongTestFrames") then testFrames = env.playsongTestFrames

drawStatic
while true
	if testFrames and player.frame >= testFrames then break
	if key.available then
		k = key.get
		if k == char(27) then break
		if k == char(17) then player.seekSection player.markIdx - 1
		if k == char(18) then player.seekSection player.markIdx + 1
		if k == char(19) then cursor = (cursor + chans.len - 1) % chans.len
		if k == char(20) then cursor = (cursor + 1) % chans.len
		if k == " " then
			paused = not paused
			if paused then player.stopAll
		end if
		if k.upper == "M" then chans[cursor].volume = 1 - chans[cursor].volume
		if k.upper == "S" then
			soloed = true
			for i in chans.indexes
				if i != cursor and chans[i].volume > 0 then soloed = false
			end for
			for i in chans.indexes
				if soloed or i == cursor then chans[i].volume = 1 else chans[i].volume = 0
			end for
		end if
	end if
	if not paused then player.update
	for e in player.triggered
		flash[e[1]] = 8
		lastNote[e[1]] = noteName(e[6])
	end for
	for i in flash.indexes
		if flash[i] > 0 then flash[i] -= 1
	end for
	drawStatus
	if player.done then
		text.row = 3; text.column = 2; text.color = color.yellow
		print "(end of song -- press <- to replay the last section, Esc to quit)"
	end if
	yield
end while
player.stopAll
if not testFrames then
	text.color = color.orange
	clear
end if
