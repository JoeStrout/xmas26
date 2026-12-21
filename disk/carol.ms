// carol.ms: "Carol of the Bells" (Leontovych's "Shchedryk"), in G minor,
// 3/4.  The notes are converted directly from a two-staff choral
// arrangement (Carol-of-the-Bells-flute.midi, made with LilyPond), one
// octave down, with each staff split into one-note-at-a-time voices:
//	upper staff -> lead (guitar), alto (organ)
//	lower staff -> tenor, bari (organ), bass (bass synth; only where the
//		lower staff has three notes at once)
// One row = one 16th note; 12 rows per bar.  The source has only 8ths
// and longer.  A "-" ends a note, so every note keeps its written length.
//
//	import "carol"
//	song = carol.makeSong		// returns a compiled tracker.Song

import "tracker"

S = "/sys/sounds/"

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
	song.framesPerRow = 5		// 180 bpm (the source says 170)
	song.rowsPerBar = 12

	//--- Instruments -------------------------------------------------
	// (the electric guitar sample is really a C3 power chord)
	song.addInstrument "gtr", S + "elecGuitarC4.wav", 48, 0.42
	song.addInstrument "mute", S + "elecGuitarC4.wav", 48, 0.36, 4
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
	song.addChannel "lead", "gtr", -0.2
	song.addChannel "alto", "organ", 0.3
	song.addChannel "tenor", "organ", -0.4
	song.addChannel "bari", "organ", 0.45
	song.addChannel "bass", "bass", 0
	song.addChannel "drums", "", 0, true

	//--- Patterns (generated from the MIDI file) ---------------------
	// Velocities: accented notes are full volume, the rest /7.
	p = song.patterns
	// intro: bars 1-4
	p.lead_intro = [
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	// verse: bars 37-44
	p.lead_verse = [
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	p.alto_verse = [
		"G3 . . . . . . . - . . .",
		"F3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"G3 . . . . . . . - . . .",
		"F3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.tenor_verse = [
		"- . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		". . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"C3 . . . . . . . . . . .",
		"G2 . . . . . . . . . . ."]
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
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"D4 . . . C4/7 . D4/7 . Bb3/7 . . .",
		"D4/7 . . . C4/7 . D4/7 . Bb3/7 . . .",
		"D4/7 . . . C4/7 . D4/7 . Bb3/7 . . .",
		"D4/7 . . . C4/7 . D4/7 . Bb3/7 . . ."]
	p.alto_chorus = [
		"G3 . . . G3/7 . G3/7 . - . . .",
		"G3 . . . G3/7 . G3/7 . - . . .",
		"G3 . . . G3/7 . G3/7 . - . . .",
		"G3 . . . G3/7 . G3/7 . - . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	p.tenor_chorus = [
		"C3 . . . C3/7 . C3/7 . C3/7 . . .",
		"D3 . . . D3/7 . D3/7 . D3/7 . . .",
		"Eb3 . . . Eb3/7 . Eb3/7 . Eb3/7 . . .",
		"D3 . . . D3/7 . D3/7 . D3/7 . . .",
		"D3/7 . . . D3/7 . D3/7 . D3/7 . . .",
		"E3/7 . . . E3/7 . E3/7 . E3/7 . . .",
		"F3/7 . . . Eb3/7 . Eb3/7 . D3/7 . . .",
		"G3/7 . F3/7 . Eb3/7 . Eb3/7 . D3/7 . . ."]
	p.bari_chorus = [
		"Eb2/7 . . . Eb2/7 . Eb2/7 . Eb2/7 . . .",
		"G2 . . . G2/7 . G2/7 . G2/7 . . .",
		"C3 . . . C3/7 . C3/7 . C3/7 . . .",
		"G2 . . . G2/7 . G2/7 . G2/7 . . .",
		"G2/7 . . . G2/7 . G2/7 . G2/7 . . .",
		"G2/7 . . . G2/7 . G2/7 . G2/7 . . .",
		"G2/7 . . . G2/7 . G2/7 . G2/7 . . .",
		"G2/7 . . . G2/7 . G2/7 . G2/7 . . ."]
	// high: bars 21-28
	p.lead_high = [
		"G4/7 . . . G4/7 . G4/7 . F4/7 . Eb4/7 .",
		"D4/7 . . . D4/7 . D4/7 . C4/7 . Bb3/7 .",
		"C4/7 . . . C4/7 . C4/7 . D4/7 . C4/7 .",
		"G3/7 . . . G3/7 . G3/7 . G3/7 . . .",
		"- . E3/7 . F#3/7 . G3/7 . A3/7 . Bb3/7 .",
		"C4/7 . D4/7 . C4/7 . . . Bb3/7 . . .",
		"- . E3/7 . F#3/7 . G3/7 . A3/7 . Bb3/7 .",
		"C4/7 . D4/7 . C4/7 . . . Bb3/7 . . ."]
	p.alto_high = [
		"Bb3 . . . Bb3/7 . Bb3/7 . Bb3/7 . . .",
		"G3 . . . G3/7 . G3/7 . G3/7 . . .",
		"G3 . . . G3/7 . G3/7 . G3/7 . . .",
		"- . . . . . . . . . . .",
		"D3/7 . . . . . . . . . . .",
		"E3/7 . . . F#3/7 . . . G3/7 . . .",
		"D3/7 . . . . . . . . . . .",
		"E3/7 . . . F#3/7 . . . G3/7 . . ."]
	p.tenor_high = [
		"D3/7 . . . D3/7 . D3/7 . D3/7 . . .",
		"D3/7 . . . D3/7 . C3/7 . D3/7 . . .",
		"D3/7 . . . C3/7 . D3/7 . Bb2/7 . . .",
		"D3/7 . . . C3/7 . D3/7 . Bb2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . ."]
	p.bari_high = [
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2/7 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"D2/7 . . . . . . . . . . .",
		"D2/7 . . . . . . . . . . .",
		"D2/7 . . . . . . . . . . .",
		"D2/7 . . . . . . . . . . ."]
	// calm: bars 29-36
	p.lead_calm = [
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . ."]
	p.alto_calm = [
		"D3 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . .",
		"F3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.tenor_calm = [
		"Bb2 . . . . . . . . . . .",
		"G2 . . . . . . . . . . .",
		"C3 . . . . . . . . . . .",
		"C3 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . ."]
	p.bari_calm = [
		"G2 . . . . . . . . . . .",
		"Eb2 . . . . . . . . . . .",
		"A2 . . . . . . . . . . .",
		"G2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . ."]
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
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"Bb3 . . . A3/7 . Bb3/7 . G3/7 . . .",
		"G3/7 . . . . . . . . . . .",
		"G3/7 . . . . . . . . . . .",
		"G3/7 . . . . . . . . . . .",
		"G3/7 . . . . . . . . . . ."]
	p.alto_calm2 = [
		"D3 . . . . . . . . . . .",
		"Bb2 . . . . . . . . . . .",
		"F3 . . . . . . . . . . .",
		"Eb3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . .",
		"D3 . . . . . . . . . . ."]
	p.tenor_calm2 = [
		"Bb2 . . . . . . . . . . .",
		"G2 . . . . . . . . . . .",
		"C3 . . . . . . . . . . .",
		"C3 . . . . . . . . . . .",
		"Bb2 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2 . . . A2/7 . Bb2/7 . G2/7 . . .",
		"Bb2 . . . A2/7 . Bb2/7 . G2/7 . . ."]
	p.bari_calm2 = [
		"G2 . . . . . . . . . . .",
		"Eb2 . . . . . . . . . . .",
		"A2 . . . . . . . . . . .",
		"G2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . .",
		"D2 . . . . . . . . . . ."]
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
		"D4 . . . C4 . D4 . G3 . . .",
		". . . . . . . . . . . ."]
	p.alto_ending = [
		"Bb3 . . . A3 . Bb3 . - . . .",
		". . . . . . . . . . . ."]
	p.tenor_ending = [
		"- . . . . . . . . . . .",
		"G2 . . . . . . . . . . ."]
	p.bari_ending = [
		"- . . . . . . . . . . .",
		"D2 . . . . . . . . . . ."]
	p.bass_ending = [
		"- . . . . . . . . . . .",
		"G1 . . . . . . . . . . ."]

	//--- Sections ----------------------------------------------------
	// Bars 37-64 of the source repeat bars 5-32, so verse, chorus and
	// high are played twice.  (The verse starts by stopping the lower
	// voices, which matters on its second time through.)
	chans = ["lead", "alto", "tenor", "bari", "bass"]
	addSec = function(name, bars)
		parts = {}
		for c in chans
			pname = c + "_" + name
			if p.hasIndex(pname) then parts[c] = pname
		end for
		song.addSection name, bars, "Gm", parts
	end function
	addSec "intro", 4		// bars 1-4
	addSec "verse", 8		// bars 5-12 and 37-44
	addSec "chorus", 8		// bars 13-20 and 45-52
	addSec "high", 8		// bars 21-28 and 53-60
	addSec "calm", 8		// bars 29-36
	addSec "calm2", 8		// bars 61-68
	addSec "ending", 2		// bars 69-70

	song.order = ["intro", "verse", "chorus", "high", "calm",
		"verse", "chorus", "high", "calm2", "ending"]
	song.compile
	return song
end function

// Audition a pattern with this song's instruments (default "gtr"), e.g.
//	carol.play "Bb3 . . . A3 . Bb3 . G3 . . ."
//	carol.play "D3 . . . . . . . . . . .", "organ"
//	carol.play "Kh . h . Sh . kh . Sh . h .", "drums", 4
// See tracker.Song.playPattern for the other options.
cachedSong = null
play = function(pat, instName="gtr", count=1, chord="Gm")
	if outer.cachedSong == null then outer.cachedSong = makeSong
	outer.cachedSong.playPattern pat, instName, count, chord
end function
