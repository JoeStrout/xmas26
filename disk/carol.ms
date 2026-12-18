// carol.ms: "Carol of the Bells" (Leontovych's "Shchedryk"), metal
// arrangement in G major, 3/4.  One row = one 16th note; 12 rows per bar.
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
	snd.init 0.7, 65.41, [1, 0.8, 0.6, 0.4, 0], Sound.sawtoothWave
	return snd
end function

crashSynth = function
	snd = new Sound
	snd.init 1.8, 20, [1, 0.55, 0.3, 0.15, 0.06, 0], Sound.noiseWave
	return snd
end function

makeSong = function
	song = tracker.Song.make
	song.framesPerRow = 6
	song.rowsPerBar = 12

	//--- Instruments -------------------------------------------------
	// (the electric guitar sample is really a C3 power chord)
	song.addInstrument "gtr", S + "elecGuitarC4.wav", 48, 0.42
	song.addInstrument "mute", S + "elecGuitarC4.wav", 48, 0.36, 4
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

	// Drum kit letters (uppercase in a pattern = accent)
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
	song.addChannel "harm", "gtr", 0.35
	song.addChannel "rhyL", "mute", -0.7
	song.addChannel "rhyR", "gtr", 0.7
	song.addChannel "bass", "bass", 0
	song.addChannel "bells", "bells", 0.25
	song.addChannel "pad", "cello", -0.3
	song.addChannel "drums", "", 0, true

	//--- Patterns (12 rows per bar) -----------------------------------
	// Melody from Leontovych's "Shchedryk", recast in G major (the motif
	// is G F# G E, harmonized with major chords), an octave below the
	// usual vocal range (the guitar sample can't go above G4).
	p = song.patterns
	p.osti   = "G3 . . . F#3 . G3 . E3 . . ."		// the famous ostinato
	p.climb  = "B3 . . . A3 . B3 . G3 . . ."		// same, a third higher
	p.bridge = [
		"E4 . . . E4 . E4 . D4 . C4 .",
		"B3 . . . B3 . B3 . A3 . G3 .",
		"A3 . . . A3 . A3 . B3 . A3 .",
		"E3 . . . E3 . E3 . E3 . . ."]
	p.rise   = "B2 . C3 . D3 . E3 . F#3 . G3 . | A3 . B3 . A3 . . . G3 . . ."
	p.riseH  = "D3 . E3 . F#3 . G3 . A3 . B3 . | C4 . D4 . C4 . . . B3 . . ."
	p.bell   = "G5 . . . F#5/6 . G5/6 . E5/7 . . ."
	p.bellFade = [
		". . . . . . . . . . . .",
		"G5/7 . . . F#5/5 . G5/5 . E5/5 . . .",
		"G5/5 . . . F#5/4 . G5/4 . E5/4 . . .",
		"G5/4 . . . . . . . . . . ."]
	// Lead melody for the verses.  Like the altos' slow descent in the
	// original (bars 4-11), it walks down one step per bar, here a tenth
	// above the bass, with a little turn at the end of each bar.
	p.desc = [
		"B3 . . . . . . . C4 . B3 .",
		"A3 . . . . . . . B3 . A3 .",
		"G3 . . . . . . . A3 . G3 .",
		"F#3 . . . . . . . G3 . A3 .",
		"E3 . . . . . . . F#3 . E3 .",
		"D3 . . . . . . . E3 . D3 .",
		"C3 . . . . . . . D3 . E3 .",
		"D3 . . . . . . . . . . ."]
	p.descH = [		// a third below desc
		"G3 . . . . . . . A3 . G3 .",
		"F#3 . . . . . . . G3 . F#3 .",
		"E3 . . . . . . . F#3 . E3 .",
		"D3 . . . . . . . E3 . F#3 .",
		"C3 . . . . . . . D3 . C3 .",
		"B2 . . . . . . . C3 . B2 .",
		"A2 . . . . . . . B2 . C3 .",
		"A2 . . . . . . . . . . ."]
	// Verse 2 lead (over the original's bars 12-15 harmony, C Em Am Em):
	// the motif's shape on each chord, in thirds and fourths above the
	// ostinato, then a longer phrase that heads down into the climb.
	p.tune2 = [
		"E4 . . . D4 . E4 . C4 . . .",
		"B3 . . . A3 . B3 . G3 . . .",
		"C4 . . . B3 . C4 . A3 . . .",
		"B3 . . . . . . . . . . .",
		"E4 . . . D4 . E4 . G4 . . .",
		"G4 . . . F#4 . E4 . D4 . B3 .",
		"C4 . . . . . . . B3 . A3 .",
		"A3 . . . . . . . F#3 . A3 ."]
	// Cello lines from the original's tenor and alto parts
	p.tenV1   = [		// bars 8-11: enters halfway through the verse
		". . . . . . . . . . . .", ". . . . . . . . . . . .",
		". . . . . . . . . . . .", ". . . . . . . . . . . .",
		"C3 . . . . . . . . . . .", "B2 . . . . . . . . . . .",
		"A2 . . . . . . . . . . .", "A2 . . . . . . . . . . ."]
	p.tenV2   = "A2 . . . A2 . A2 . A2 . . . | B2 . . . B2 . B2 . B2 . . . | C3 . . . C3 . C3 . C3 . . . | B2 . . . B2 . B2 . B2 . . ."
	p.tenClimb = "B2 . . . . . . . . . . . | C3 . . . . . . . . . . . | D3 . . . C3 . . . B2 . . . | E3 . D3 . C3 . . . B2 . . ."
	p.tenBridge = [
		"B2 . . . C3 . C3 . B2 . A2 .",
		"B2 . . . B2 . B2 . B2 . . .",
		"C3 . . . C3 . C3 . D3 . C3 .",
		"B2 . . . B2 . B2 . B2 . . ."]
	p.altRise = "B2 . . . . . . . . . . . | C3 . . . D3 . . . E3 . . ."
	// Rhythm guitar (R = chord root) and bass (L = bass note of the chord)
	p.ring    = "R2 . . . . . . . . . . ."
	p.gallop  = "R2 . R2/6 R2/6 R2 . R2/6 R2/6 R2 . R2/6 R2/6"
	p.chug8   = "R2 . R2/6 . R2 . R2/6 . R2 . R2/6 ."
	p.brk     = "R2 . . R2 . . R2 . . . R2/6 R2/6 | R2 . . R2 . . R2 . . R2 . ."
	p.b8      = "L1 . L1/7 . L1 . L1/7 . L1 . L1/7 ."
	p.bGallop = "L1 . L1/6 L1/6 L1 . L1/6 L1/6 L1 . L1/6 L1/6"
	p.bRing   = "L1 . . . . . . . . . . ."
	p.bBrk    = "L1 . . L1 . . L1 . . . L1/6 L1/6 | L1 . . L1 . . L1 . . L1 . ."
	p.cel     = "G3 . . . . . . . . . . . | . . . . . . . . . . . ."
	p.celR    = "R3 . . . . . . . . . . . | . . . . . . . . . . . ."
	p.hit     = "R2 . . . . . . . . . . ."
	p.rest    = ". . . . . . . . . . . ."
	p.endG    = "G3 . . . . . . . . . . ."
	p.endB    = "B3 . . . . . . . . . . ."
	// Drums.  k kick, s snare, h hat, o open hat, c crash, t tom, f floor tom, j jingle
	p.tomQ    = "t . . . t . . . t . . ."
	p.tomRoll = "T t T t F f F f F F F F"
	p.gA      = "Kh . h . Sh . kh . Sh . h ."
	p.gAc     = "KCh . h . Sh . kh . Sh . h ."
	p.gB      = "Kh k kh k Sk k kh k Sk k kh k"
	p.gBc     = "KCh k kh k Sk k kh k Sk k kh k"
	p.gBj     = "Khj k khj k Skj k khj k Skj k khj k"
	p.gBjc    = "KChj k khj k Skj k khj k Skj k khj k"
	p.fill    = "Kh . h . S s s s T t F f"
	p.roll    = "s s s s S s s s S S S S"
	p.half    = "KCo . . . o . . . ko . . . | So . . . o . . . o . k k"
	p.endD    = "KCF . . . . . . . . . . ."

	//--- Sections ----------------------------------------------------
	// Descending bass under the ostinato (the motif's G fits every chord;
	// C/D is a suspended D that leads back to G)
	progV = "G G/F# Em G/D C G/B Am C/D"

	song.addSection "intro1", 4, "G", {
		"bells": "bell",
		"pad": "cel" }

	song.addSection "intro2", 4, "G", {
		"bells": "bell",
		"pad": "cel",
		"rhyR": "ring",
		"bass": "bRing",
		"drums": "tomQ*3 tomRoll" }

	// The melody enters; the ostinato moves to the bells
	song.addSection "verse1", 8, progV, {
		"lead": "desc",
		"bells": "bell",
		"pad": "tenV1",
		"rhyL": "gallop",
		"rhyR": "ring",
		"bass": "b8",
		"drums": "gAc gA*6 fill" }

	// The original's bars 12-15 harmony, twice; the ostinato is now on
	// the second guitar and the bells
	song.addSection "verse2", 8, "C Em Am Em C Em Am D", {
		"lead": "tune2",
		"harm": "osti",
		"pad": "tenV2",
		"rhyL": "gallop",
		"rhyR": "ring",
		"bass": "bGallop",
		"bells": "bell",
		"drums": "gBc gB*6 fill" }

	// Bars 17-20: the motif a third higher
	song.addSection "climb", 4, "G C G Em", {
		"lead": "climb",
		"harm": "osti",
		"pad": "tenClimb",
		"rhyL": "gallop",
		"rhyR": "ring",
		"bass": "bGallop",
		"bells": "climb+24",
		"drums": "gBc gB*2 fill" }

	// Bars 21-24
	song.addSection "bridge", 4, "C G Am Em", {
		"lead": "bridge",
		"harm": "bridge-12",
		"rhyL": "chug8",
		"rhyR": "ring",
		"bass": "osti-24",		// as in the original, the bass takes the ostinato
		"bells": "bridge+24",
		"pad": "tenBridge",
		"drums": "gAc gA*2 fill" }

	// Bars 25-28: the rising scale, twice
	song.addSection "rise", 4, "G Am G D", {
		"lead": "rise",
		"harm": "riseH",
		"pad": "altRise",
		"rhyL": "gallop",
		"rhyR": "ring",
		"bass": "bGallop",
		"drums": "gBc gB*2 roll" }

	song.addSection "brk", 8, "G G Em Em C C C/D C/D", {
		"rhyL": "brk",
		"bass": "bBrk",
		"bells": "bell",
		"drums": "half*3 roll*2" }

	song.addSection "verse3", 8, progV, {
		"lead": "desc",
		"harm": "descH",
		"rhyL": "gallop",
		"rhyR": "ring",
		"bass": "bGallop",
		"bells": "bell",
		"pad": "celR",
		"drums": "gBjc gBj*6 fill" }

	song.addSection "outro", 4, "G", {
		"lead": "endG rest*3",
		"harm": "endB rest*3",
		"rhyR": "hit rest*3",
		"bass": "bRing rest*3",
		"bells": "bellFade",
		"drums": "endD rest*3" }, 7

	song.order = ["intro1", "intro2", "verse1", "verse2", "climb", "bridge", "rise",
		"brk", "verse3", "climb", "bridge", "rise", "outro"]
	song.compile
	return song
end function

// Audition a pattern with this song's instruments (default "gtr"), e.g.
//	carol.play "B3 . . . A3 . B3 . G3 . . ."
//	carol.play "B5 . . . A5/6 . B5/6 . G5/7 . . .", "bells"
//	carol.play "Kh . h . Sh . kh . Sh . h .", "drums", 4
// See tracker.Song.playPattern for the other options.
cachedSong = null
play = function(pat, instName="gtr", count=1, chord="G")
	if outer.cachedSong == null then outer.cachedSong = makeSong
	outer.cachedSong.playPattern pat, instName, count, chord
end function
