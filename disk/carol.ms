// carol.ms: "Carol of the Bells" (Leontovych's "Shchedryk"), in G minor,
// 3/4.  The notes are converted directly from a two-staff choral
// arrangement (Carol-of-the-Bells-flute.midi, made with LilyPond), at
// its written pitch, with each staff split into one-note-at-a-time voices:
//	upper staff -> lead (guitar), alto (organ)
//	lower staff -> tenor, bari (organ), bass (bass synth, an octave down;
//		only where the lower staff has three notes at once)
// Added: rhythm guitars (rhyL, rhyR) playing power chords on each bar's
// root, taken from the score's lowest note on the downbeat; and the intro
// is on clean guitar, with sleigh bells for 4 bars before and after.
// One row = one 16th note; 12 rows per bar.  The source has only 8ths
// and longer.  A "-" ends a note, so every note keeps its written length.
//
//	import "carol"
//	song = carol.makeSong		// returns a compiled tracker.Song

import "tracker"

S = "/sys/sounds/"

// Our own samples are in sounds/ on the demo disk.  The app runs with the
// disk as the current directory; tests mount it elsewhere, so also look
// along the import paths.
soundPath = function(name)
	for dir in [file.curdir] + env.importPaths
		path = file.child(file.child(dir, "sounds"), name)
		if file.info(path) != null then return path
	end for
	print "carol: can't find sounds/" + name
	return name
end function

// Synthesized sounds (no sample files needed).
kickSynth = function
	snd = new Sound
	snd.init 0.3, [150, 60, 45, 40], [1, 0.8, 0.4, 0], Sound.sineWave
	return snd
end function

bassSynth = function
	snd = new Sound
	snd.init 1.6, 65.41, [1, 0.9, 0.8, 0.7, 0.6, 0.5, 0], Sound.sawtoothWave
	return snd
end function

crashSynth = function
	snd = new Sound
	snd.init 1.8, 20, [1, 0.55, 0.3, 0.15, 0.06, 0], Sound.noiseWave
	return snd
end function

// A drawbar-style organ: a sum of sine harmonics, held at full volume
// (each note is ended by a "-" or by the channel's next note).
organWave = null
organSynth = function
	if outer.organWave == null then
		harm = [[1, 1], [2, 0.7], [3, 0.5], [4, 0.35], [6, 0.2], [8, 0.15]]
		w = []
		for i in range(0, 127)
			x = 2 * pi * i / 128
			v = 0
			for h in harm
				v += h[1] * sin(h[0] * x)
			end for
			w.push v
		end for
		peak = 0
		for v in w
			if abs(v) > peak then peak = abs(v)
		end for
		for i in w.indexes
			w[i] /= peak
		end for
		outer.organWave = w
	end if
	snd = new Sound
	snd.init 2.5, 261.63, [1, 1, 1, 1, 1, 0.8, 0], organWave
	return snd
end function

makeSong = function
	song = tracker.Song.make
	song.framesPerRow = 6
	song.rowsPerBar = 12

	//--- Instruments -------------------------------------------------
	// Our samples, in sounds/:
	//	leadA4, chordD2: from RJ Pasin's free guitar samples
	//	cleanG4, powerF2: FreePats "Electric Guitar FSBS" (CC0); powerF2
	//		is its F2 note plus a fifth, run through our own distortion
	// "chugF"/"chugD" cut the power chord short; "ringF"/"ringD" let it ring.
	song.addInstrument "lead", soundPath("leadA4.ogg"), 69, 0.3
	song.addInstrument "clean", soundPath("cleanG4.ogg"), 67, 0.3
	song.addInstrument "sleigh", soundPath("sleigh-bell.ogg"), 60, 0.45
	song.addInstrument "chugF", soundPath("powerF2.ogg"), 41, 0.3, 6
	song.addInstrument "ringF", soundPath("powerF2.ogg"), 41, 0.35
	song.addInstrument "chugD", soundPath("chordD2.ogg"), 38, 0.3, 6
	song.addInstrument "ringD", soundPath("chordD2.ogg"), 38, 0.35
	// (the /sys electric guitar sample is really a C3 power chord)
	song.addInstrument "gtr", S + "elecGuitarC4.wav", 48, 0.42
	song.addSynth "organ", @organSynth, 60, 0.18
	song.addSynth "bass", @bassSynth, 36, 0.32
	song.addInstrument "bells", S + "ting.wav", 81, 0.55
	song.addInstrument "cello", S + "celloLongC4.wav", 60, 1
	song.addSynth "kick", @kickSynth, 60, 0.9
	song.addInstrument "snare", S + "snare.wav", 60, 0.55
	song.addInstrument "hat", S + "hihat2.wav", 60, 0.25
	song.addInstrument "ohat", S + "hihat.wav", 60, 0.28
	song.addSynth "crash", @crashSynth, 60, 0.3
	song.addInstrument "tom", S + "tom.wav", 60, 0.6
	song.addInstrument "jingle", S + "tinkle-ring.wav", 60, 0.3

	// Drum kit letters (uppercase in a pattern = accent); not used yet
	song.addDrum "k", song.instruments.kick
	song.addDrum "s", song.instruments.snare
	song.addDrum "h", song.instruments.hat
	song.addDrum "o", song.instruments.ohat
	song.addDrum "c", song.instruments.crash
	song.addDrum "t", song.instruments.tom, 1.15
	song.addDrum "f", song.instruments.tom, 0.7
	song.addDrum "j", song.instruments.jingle

	//--- Channels ----------------------------------------------------
	song.addChannel "lead", "lead", -0.1
	song.addChannel "rhyL", "chugF", -0.7
	song.addChannel "rhyR", "chugD", 0.7
	song.addChannel "alto", "organ", 0.3
	song.addChannel "tenor", "organ", -0.4
	song.addChannel "bari", "organ", 0.45
	song.addChannel "bass", "bass", 0
	song.addChannel "sleigh", "sleigh", 0.2
	song.addChannel "drums", "", 0, true

	//--- Patterns (generated from the MIDI file) ---------------------
	// Velocities: accented notes are full volume, the rest /7.
	p = song.patterns
	p.chug = "R2 . R2/6 . R2 . R2/6 . R2 . R2/6 ."		// eighth-note chugs
	
	p.ring = "R2 . . . . . . . . . . ."
	// Sleigh bells on the beat, accenting beat 1 (they're unpitched; C4
	// plays the sample as recorded)
	p.sleigh = "C4 . . . C4/6 . . . C4/6 . . ."
	p.sleighEnd = [		// starts with the final chord, then fades away
		". . . . . . . . . . . .",
		"C4 . . . C4/6 . . . C4/6 . . ."]
	p.sleighFade = [
		"C4/8 . . . C4/5 . . . C4/5 . . .",
		"C4/7 . . . C4/4 . . . C4/4 . . .",
		"C4/5 . . . C4/3 . . . C4/3 . . .",
		"C4/4 . . . C4/2 . . . . . . ."]
	// intro: bars 1-4
	p.lead_intro = [
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . ."]
	// verse: bars 37-44
	p.lead_verse = [
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . ."]
	p.alto_verse = [
		"G4 . . . . . . . - . . .",
		"F4 . . . . . . . . . . .",
		"Eb4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"G4 . . . . . . . - . . .",
		"F4 . . . . . . . . . . .",
		"Eb4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . ."]
	p.tenor_verse = [
		"- . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		"Eb4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"C4 . . . . . . . . . . .",
		"G3 . . . . . . . . . . ."]
	p.bari_verse = [
		"- . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . ."]
	p.bass_verse = [
		"- . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . ."]
	// chorus: bars 13-20
	p.lead_chorus = [
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"D5 . . . C5/7 . D5/7 . Bb4/7 . . .",
		"D5/7 . . . C5/7 . D5/7 . Bb4/7 . . .",
		"D5/7 . . . C5/7 . D5/7 . Bb4/7 . . .",
		"D5/7 . . . C5/7 . D5/7 . Bb4/7 . . ."]
	p.alto_chorus = [
		"G4 . . . G4/7 . G4/7 . - . . .",
		"G4 . . . G4/7 . G4/7 . - . . .",
		"G4 . . . G4/7 . G4/7 . - . . .",
		"G4 . . . G4/7 . G4/7 . - . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . ."]
	p.tenor_chorus = [
		"C4 . . . C4/7 . C4/7 . C4/7 . . .",
		"D4 . . . D4/7 . D4/7 . D4/7 . . .",
		"Eb4 . . . Eb4/7 . Eb4/7 . Eb4/7 . . .",
		"D4 . . . D4/7 . D4/7 . D4/7 . . .",
		"D4/7 . . . D4/7 . D4/7 . D4/7 . . .",
		"E4/7 . . . E4/7 . E4/7 . E4/7 . . .",
		"F4/7 . . . Eb4/7 . Eb4/7 . D4/7 . . .",
		"G4/7 . F4/7 . Eb4/7 . Eb4/7 . D4/7 . . ."]
	p.bari_chorus = [
		"Eb3/7 . . . Eb3/7 . Eb3/7 . Eb3/7 . . .",
		"G3 . . . G3/7 . G3/7 . G3/7 . . .",
		"C4 . . . C4/7 . C4/7 . C4/7 . . .",
		"G3 . . . G3/7 . G3/7 . G3/7 . . .",
		"G3/7 . . . G3/7 . G3/7 . G3/7 . . .",
		"G3/7 . . . G3/7 . G3/7 . G3/7 . . .",
		"G3/7 . . . G3/7 . G3/7 . G3/7 . . .",
		"G3/7 . . . G3/7 . G3/7 . G3/7 . . ."]
	// high: bars 21-28
	p.lead_high = [
		"G5/7 . . . G5/7 . G5/7 . F5/7 . Eb5/7 .",
		"D5/7 . . . D5/7 . D5/7 . C5/7 . Bb4/7 .",
		"C5/7 . . . C5/7 . C5/7 . D5/7 . C5/7 .",
		"G4/7 . . . G4/7 . G4/7 . G4/7 . . .",
		"- . E4/7 . F#4/7 . G4/7 . A4/7 . Bb4/7 .",
		"C5/7 . D5/7 . C5/7 . . . Bb4/7 . . .",
		"- . E4/7 . F#4/7 . G4/7 . A4/7 . Bb4/7 .",
		"C5/7 . D5/7 . C5/7 . . . Bb4/7 . . ."]
	p.alto_high = [
		"Bb4 . . . Bb4/7 . Bb4/7 . Bb4/7 . . .",
		"G4 . . . G4/7 . G4/7 . G4/7 . . .",
		"G4 . . . G4/7 . G4/7 . G4/7 . . .",
		"- . . . . . . . . . . .",
		"D4/7 . . . . . . . . . . .",
		"E4/7 . . . F#4/7 . . . G4/7 . . .",
		"D4/7 . . . . . . . . . . .",
		"E4/7 . . . F#4/7 . . . G4/7 . . ."]
	p.tenor_high = [
		"D4/7 . . . D4/7 . D4/7 . D4/7 . . .",
		"D4/7 . . . D4/7 . C4/7 . D4/7 . . .",
		"D4/7 . . . C4/7 . D4/7 . Bb3/7 . . .",
		"D4/7 . . . C4/7 . D4/7 . Bb3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	p.bari_high = [
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3/7 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"D3/7 . . . . . . . . . . .",
		"D3/7 . . . . . . . . . . .",
		"D3/7 . . . . . . . . . . .",
		"D3/7 . . . . . . . . . . ."]
	// calm: bars 29-36
	p.lead_calm = [
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . ."]
	p.alto_calm = [
		"D4 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . .",
		"F4 . . . . . . . . . . .",
		"Eb4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . ."]
	p.tenor_calm = [
		"Bb3 . . . . . . . . . . .",
		"G3 . . . . . . . . . . .",
		"C4 . . . . . . . . . . .",
		"C4 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . ."]
	p.bari_calm = [
		"G3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"A3 . . . . . . . . . . .",
		"G3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.bass_calm = [
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"C2 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . ."]
	// calm2: bars 61-68
	p.lead_calm2 = [
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"Bb4 . . . A4/7 . Bb4/7 . G4/7 . . .",
		"G4/7 . . . . . . . . . . .",
		"G4/7 . . . . . . . . . . .",
		"G4/7 . . . . . . . . . . .",
		"G4/7 . . . . . . . . . . ."]
	p.alto_calm2 = [
		"D4 . . . . . . . . . . .",
		"Bb3 . . . . . . . . . . .",
		"F4 . . . . . . . . . . .",
		"Eb4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . .",
		"D4 . . . . . . . . . . ."]
	p.tenor_calm2 = [
		"Bb3 . . . . . . . . . . .",
		"G3 . . . . . . . . . . .",
		"C4 . . . . . . . . . . .",
		"C4 . . . . . . . . . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	p.bari_calm2 = [
		"G3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"A3 . . . . . . . . . . .",
		"G3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.bass_calm2 = [
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"C2 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . .",
		"G1 . . . . . . . . . . ."]
	// ending: bars 69-70
	p.lead_ending = [
		"D5 . . . C5 . D5 . G4 . . .",
		". . . . . . . . . . . ."]
	p.alto_ending = [
		"Bb4 . . . A4 . Bb4 . - . . .",
		". . . . . . . . . . . ."]
	p.tenor_ending = [
		"- . . . . . . . . . . .",
		"G3 . . . . . . . . . . ."]
	p.bari_ending = [
		"- . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.bass_ending = [
		"- . . . . . . . . . . .",
		"G1 . . . . . . . . . . ."]

	//--- Sections ----------------------------------------------------
	// Bars 37-64 of the source repeat bars 5-32, so verse, chorus and
	// high are played twice.  (The verse starts by stopping the lower
	// voices, which matters on its second time through.)
	// prog: each bar's chord root, for the rhythm guitars (R2 tokens);
	// rhythm: their pattern for the section (rhyL plays the F2 chord, rhyR the D2).
	chans = ["lead", "alto", "tenor", "bari", "bass"]
	addSec = function(name, bars, prog="G", rhythm=null)
		parts = {}
		for c in chans
			pname = c + "_" + name
			if p.hasIndex(pname) then parts[c] = pname
		end for
		if rhythm == "chug" then
			parts.rhyL = "chug"
			parts.rhyR = "chug"
		else if rhythm == "ring" then
			parts.rhyL = "ring@ringF"
			parts.rhyR = "ring@ringD"
		end if
		song.addSection name, bars, prog, parts
	end function
	song.addSection "bells", 4, "G", {"sleigh": "sleigh"}	// before bar 1
	addSec "intro", 4		// bars 1-4
	song.sections.intro.parts.lead = "lead_intro@clean"	// clean until the verse
	addSec "verse", 8, "G F Eb D Eb D C G", "chug"		// bars 5-12, 37-44
	addSec "chorus", 8, "Eb G C G G G G G", "chug"		// bars 13-20, 45-52
	addSec "high", 8, "Bb Bb Bb Bb D D D D", "chug"		// bars 21-28, 53-60
	addSec "calm", 8, "G Eb D C G G G G", "ring"		// bars 29-36
	addSec "calm2", 8, "G Eb D C G G G G", "ring"		// bars 61-68
	addSec "ending", 2, "Bb G", "ring"					// bars 69-70
	song.sections.ending.parts.sleigh = "sleighEnd"
	song.addSection "outro", 4, "G", {"sleigh": "sleighFade"}	// after bar 70

	song.order = ["bells", "intro", "verse", "chorus", "high", "calm",
		"verse", "chorus", "high", "calm2", "ending", "outro"]
	song.compile
	return song
end function

// Audition a pattern with this song's instruments (default "lead"), e.g.
//	carol.play "Bb4 . . . A4 . Bb4 . G4 . . ."
//	carol.play "R2 . R2/6 . R2 . R2/6 . R2 . R2/6 .", "chugF", 2, "G F"
//	carol.play "D3 . . . . . . . . . . .", "organ"
//	carol.play "Kh . h . Sh . kh . Sh . h .", "drums", 4
// See tracker.Song.playPattern for the other options.
cachedSong = null
play = function(pat, instName="lead", count=1, chord="Gm")
	if outer.cachedSong == null then outer.cachedSong = makeSong
	outer.cachedSong.playPattern pat, instName, count, chord
end function
