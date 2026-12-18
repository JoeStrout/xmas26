// tracker.ms: a small frame-based music tracker for Mini Micro.
//
// A song is a set of channels, a library of patterns (text, one token per
// row), and an order of sections.  Each section says, for each channel,
// which patterns to play; patterns loop to fill the section.
//
// Timing is counted in frames, not seconds: the song advances one row
// every framesPerRow frames.  If the frame rate wanders a little, the
// tempo wanders a little too, but notes never land early or late
// relative to one another.  Call player.update exactly once per frame.
//
// Pattern tokens (separated by spaces; "|" is ignored, for readability):
//	.		nothing happens on this row
//	-		stop the channel's current note
//	G3		play a note (F#3, Bb2 etc. also work; C4 = MIDI 60)
//	R2		play the root of the current bar's chord, in octave 2
//	L1		play the bass note of the current bar's chord (the part
//			after the slash, as in "D/F#"; else the root), in octave 1
//	G3/6	any note can end in /1 to /9 for volume (9 = full)
// On a drum channel, each token is a group of kit letters, played
// together: "Kh" = kick + hihat.  Uppercase means accented.
//
// Section part entries are space-separated items:  name[+N|-N][*count][@inst]
//	"osti+3*2" = pattern osti, transposed up 3 semitones, twice.
//	"osti@bells" = pattern osti, played with instrument bells.

pitchClass = {"C":0, "D":2, "E":4, "F":5, "G":7, "A":9, "B":11}

// Parse a note name: "G4" -> 67 (MIDI number), or with no octave,
// "Eb" -> 3 (pitch class).  Returns null if it isn't a note.
parseNote = function(s)
	if not s or not pitchClass.hasIndex(s[0]) then return null
	n = pitchClass[s[0]]
	s = s[1:]
	if s and s[0] == "#" then
		n += 1
		s = s[1:]
	else if s and s[0] == "b" then
		n -= 1
		s = s[1:]
	end if
	if s == "" then return (n + 12) % 12
	return n + 12 * (s.val + 1)
end function

// Speed (playback rate) for a note, relative to an instrument's base note.
speedFor = function(note, base)
	return 2 ^ ((note - base) / 12)
end function

//----------------------------------------------------------------------
// Instrument: a sample file, or a synth function, plus how to play it.
//----------------------------------------------------------------------
Instrument = {}
Instrument.name = ""
Instrument.base = 60		// MIDI note the sound plays at when speed = 1
Instrument.gain = 1			// volume multiplier
Instrument.cut = 0			// if > 0, stop each note after this many frames
Instrument.speed = 1		// fixed speed, for unpitched (drum) instruments
Instrument.path = ""		// sound file to load...
Instrument.synth = null		// ...or a function that returns a new Sound

// Make a new copy of this instrument's sound.  Every channel gets its
// own copy, because playing a Sound again stops it if it's playing.
Instrument.newSound = function
	if @self.synth != null then return self.synth
	snd = file.loadSound(self.path)
	if snd == null then print "tracker: can't load " + self.path
	return snd
end function

//----------------------------------------------------------------------
// Channel: one voice.  A new note stops the channel's previous note,
// except on a poly (drum) channel.
//----------------------------------------------------------------------
Channel = {}
Channel.name = ""
Channel.inst = null		// default Instrument
Channel.pan = 0
Channel.poly = false
Channel.volume = 1		// can be changed while playing (e.g. to mute)

Channel.soundFor = function(inst)
	if not self.sounds.hasIndex(inst.name) then
		self.sounds[inst.name] = inst.newSound
	end if
	return self.sounds[inst.name]
end function

// Event kinds, stored in event lists: [kind, chanIdx, sound, vol, speed, cut, note]
PLAY = 1
STOP = 0

//----------------------------------------------------------------------
// Song
//----------------------------------------------------------------------
Song = {}
Song.framesPerRow = 6
Song.rowsPerBar = 12
Song.loopTo = null		// section name to loop back to at the end, or null

Song.make = function
	s = new Song
	s.instruments = {}
	s.kit = {}			// drum letter -> Instrument
	s.patterns = {}
	s.channels = []
	s.sections = {}
	s.order = []
	return s
end function

Song.addInstrument = function(name, path, base=60, gain=1, cut=0)
	inst = new Instrument
	inst.name = name
	inst.path = path
	inst.base = base
	inst.gain = gain
	inst.cut = cut
	self.instruments[name] = inst
	return inst
end function

Song.addSynth = function(name, synthFunc, base=60, gain=1, cut=0)
	inst = self.addInstrument(name, "", base, gain, cut)
	inst.synth = @synthFunc
	return inst
end function

// Add a drum to the kit: letter is the (lowercase) letter used in patterns.
Song.addDrum = function(letter, inst, speed=1, gain=null)
	d = new inst
	d.name = "drum_" + letter
	d.speed = speed
	if gain != null then d.gain = gain
	self.kit[letter] = d
end function

Song.addChannel = function(name, instName, pan=0, poly=false)
	ch = new Channel
	ch.name = name
	if instName then ch.inst = self.instruments[instName]
	ch.pan = pan
	ch.poly = poly
	ch.sounds = {}
	ch.cur = null
	ch.cutAt = 0
	self.channels.push ch
	return ch
end function

// Add a section.  prog is a string of chords, one per bar (looping),
// e.g. "G D/F# Em C".  Only the roots matter (R tokens), plus the bass
// note after a slash (L tokens); "m" and the like are just for reading.
// parts maps channel name -> part entry string.
Song.addSection = function(name, bars, prog, parts, framesPerRow=null)
	sec = {}
	sec.name = name
	sec.bars = bars
	sec.chords = []		// list of [root, bass] pitch classes
	for c in prog.split
		names = c.split("/")
		accidental = names[0][1:2]
		if accidental != "#" and accidental != "b" then accidental = ""
		root = parseNote(names[0][:1] + accidental)
		bass = root
		if names.len > 1 then bass = parseNote(names[1])
		sec.chords.push [root, bass]
	end for
	sec.parts = parts
	sec.framesPerRow = framesPerRow
	self.sections[name] = sec
	return sec
end function

Song.patternTokens = function(name)
	p = self.patterns[name]
	if p isa list then p = p.join(" ")
	result = []
	for t in p.split
		if t != "" and t != "|" then result.push t
	end for
	return result
end function

// Expand a part entry into a list of [token, transpose, inst] items.
Song.expand = function(entry, defaultInst)
	result = []
	for item in entry.split
		if item == "" then continue
		inst = defaultInst
		count = 1
		trans = 0
		parts = item.split("@")
		if parts.len > 1 then inst = self.instruments[parts[1]]
		parts = parts[0].split("*")
		if parts.len > 1 then count = parts[1].val
		name = parts[0]
		pos = name.indexOf("+")
		if pos == null then pos = name.indexOf("-")
		if pos != null then
			trans = name[pos:].val
			name = name[:pos]
		end if
		if not self.patterns.hasIndex(name) then
			print "tracker: no pattern named " + name
			continue
		end if
		toks = self.patternTokens(name)
		for i in range(1, count, 1)
			for t in toks
				result.push [t, trans, inst]
			end for
		end for
	end for
	return result
end function

// Turn one token into a list of events (or null).
Song.tokenEvents = function(ci, item, chord)
	tok = item[0]
	if tok == "." then return null
	ch = self.channels[ci]
	if tok == "-" then return [[STOP, ci]]
	if ch.poly then
		evs = []
		for c in tok
			lc = c.lower
			if not self.kit.hasIndex(lc) then
				print "tracker: unknown drum " + c
				continue
			end if
			d = self.kit[lc]
			vol = 0.65
			if c != lc then vol = 1
			evs.push [PLAY, ci, ch.soundFor(d), vol * d.gain, d.speed, 0, null]
		end for
		return evs
	end if
	vol = 1
	slash = tok.indexOf("/")
	if slash != null then
		vol = tok[slash+1:].val / 9
		tok = tok[:slash]
	end if
	if tok[0] == "R" then
		note = chord[0] + 12 * (tok[1:].val + 1)
	else if tok[0] == "L" then
		note = chord[1] + 12 * (tok[1:].val + 1)
	else
		note = parseNote(tok)
	end if
	if note == null then
		print "tracker: bad token " + item[0]
		return null
	end if
	note += item[1]
	inst = item[2]
	speed = speedFor(note, inst.base)
	if speed > 3 or speed < 0.1 then
		print "tracker: " + inst.name + " can't play note " + note + " (speed " + round(speed, 2) + ")"
	end if
	return [[PLAY, ci, ch.soundFor(inst), vol * inst.gain, speed, inst.cut, note]]
end function

// Build the full list of rows from the order and sections.
Song.compile = function
	self.rows = []		// each entry: list of events, or null
	self.rowFrames = []	// frames to wait after each row
	self.marks = []		// [{row, name, bars}] for each section in the order
	for secName in self.order
		sec = self.sections[secName]
		nRows = sec.bars * self.rowsPerBar
		fpr = sec.framesPerRow
		if fpr == null then fpr = self.framesPerRow
		start = self.rows.len
		self.marks.push {"row":start, "name":secName, "bars":sec.bars}
		for r in range(1, nRows, 1)
			self.rows.push null
			self.rowFrames.push fpr
		end for
		for ci in self.channels.indexes
			ch = self.channels[ci]
			if not sec.parts.hasIndex(ch.name) then continue
			items = self.expand(sec.parts[ch.name], ch.inst)
			if not items then continue
			for r in range(0, nRows - 1, 1)
				item = items[r % items.len]
				chord = sec.chords[floor(r / self.rowsPerBar) % sec.chords.len]
				evs = self.tokenEvents(ci, item, chord)
				if not evs then continue
				if self.rows[start + r] == null then
					self.rows[start + r] = evs
				else
					self.rows[start + r] += evs
				end if
			end for
		end for
	end for
	self.loopRow = null
	for m in self.marks
		if m.name == self.loopTo then
			self.loopRow = m.row
			break
		end if
	end for
end function

// Play every sound once at zero volume, so synth sounds get generated
// now rather than on their first real note.
Song.prewarm = function
	for ch in self.channels
		for snd in ch.sounds.values
			snd.play 0
			snd.stop
		end for
	end for
end function

// Total length in frames.
Song.totalFrames = function
	return self.rowFrames.sum
end function

//----------------------------------------------------------------------
// Player
//----------------------------------------------------------------------
Player = {}
Player.volume = 1

Song.player = function
	p = new Player
	p.song = self
	p.reset
	return p
end function

Player.reset = function
	self.row = 0			// next row to play
	self.frame = 0
	self.countdown = 1
	self.done = false
	self.triggered = []		// events played this frame (for visuals)
	self.markIdx = -1
	self.section = ""		// name of current section
	self.sectionRow = 0		// row where the current section started
	self.curRow = -1		// row most recently played
end function

// Bar number within the current section (0-based), and row within bar.
Player.bar = function
	return floor((self.curRow - self.sectionRow) / self.song.rowsPerBar)
end function
Player.rowInBar = function
	return (self.curRow - self.sectionRow) % self.song.rowsPerBar
end function

// Jump to the start of the section at the given index in song.marks.
Player.seekSection = function(idx)
	marks = self.song.marks
	idx = (idx + marks.len) % marks.len
	self.stopAll
	self.row = marks[idx].row
	self.markIdx = idx - 1
	self.countdown = 1
	self.done = false
end function

Player.stopAll = function
	for ch in self.song.channels
		for snd in ch.sounds.values
			snd.stop
		end for
		ch.cur = null
		ch.cutAt = 0
	end for
end function

// Call this exactly once per frame.
Player.update = function
	self.triggered = []
	if self.done then return
	self.frame += 1
	song = self.song
	for ch in song.channels
		if ch.cutAt and self.frame >= ch.cutAt then
			ch.cur.stop
			ch.cutAt = 0
		end if
	end for
	self.countdown -= 1
	if self.countdown > 0 then return
	if self.row >= song.rows.len then
		if song.loopRow == null then
			self.done = true
			return
		end if
		self.row = song.loopRow
		self.markIdx = -1
	end if
	// Track which section we're in
	marks = song.marks
	while self.markIdx + 1 < marks.len and marks[self.markIdx + 1].row <= self.row
		self.markIdx += 1
	end while
	self.section = marks[self.markIdx].name
	self.sectionRow = marks[self.markIdx].row
	// Play the row
	evs = song.rows[self.row]
	if evs then
		for e in evs
			self.doEvent e
		end for
	end if
	self.curRow = self.row
	self.countdown = song.rowFrames[self.row]
	self.row += 1
end function

Player.doEvent = function(e)
	ch = self.song.channels[e[1]]
	if e[0] == STOP then
		if ch.cur != null then ch.cur.stop
		ch.cur = null
		ch.cutAt = 0
		return
	end if
	snd = e[2]
	if not ch.poly and ch.cur != null and not refEquals(ch.cur, snd) then ch.cur.stop
	snd.play e[3] * ch.volume * self.volume, ch.pan, e[4]
	ch.cur = snd
	if e[5] then
		ch.cutAt = self.frame + e[5]
	else
		ch.cutAt = 0
	end if
	self.triggered.push e
end function

//----------------------------------------------------------------------
// Audition one pattern, for trying things out.
//----------------------------------------------------------------------

// Play a pattern string (same tokens as song patterns, e.g.
// "B3 . . . A3 . B3 . G3 . . ."), using this song's instruments.
//	instName: instrument to use (default: the first channel's); give
//		"drums" to play a drum pattern with the song's kit.
//	count: how many times to play it through.
//	chord: chord for R and L tokens (one chord per bar, looping).
// Waits until it's done; press any key to stop early.
Song.playPattern = function(pat, instName=null, count=1, chord="G")
	s = Song.make
	s.instruments = self.instruments
	s.kit = self.kit
	s.framesPerRow = self.framesPerRow
	s.rowsPerBar = self.rowsPerBar
	s.patterns.p = pat
	if instName == "drums" then
		s.addChannel "x", "", 0, true
	else
		if instName == null then instName = self.channels[0].inst.name
		if not self.instruments.hasIndex(instName) then
			print "tracker: no instrument named " + instName
			return
		end if
		s.addChannel "x", instName
	end if
	nRows = s.patternTokens("p").len * count
	if nRows == 0 then return
	// one section of whole bars, then cut it down to just nRows rows
	s.addSection "p", ceil(nRows / s.rowsPerBar), chord, {"x": "p*" + count}
	s.order = ["p"]
	s.compile
	s.rows = s.rows[:nRows]
	s.rowFrames = s.rowFrames[:nRows]
	s.prewarm
	p = s.player
	while not p.done
		if key.available then
			key.get
			p.stopAll
			return
		end if
		p.update
		yield
	end while
end function
