"
I undo LZMA, which is the main part of the formats .xz, .lzma and .lz. My users tell me where a piece of LZMA data begins and ends, because each format says it in another way.

LZMA data is one long number. Each yes or no of the writer cut a `range` into two parts, larger for the more likely answer, and `code` is the place in this range. An answer makes its probability move by 1/32 towards it. Probabilities go from 0 to 2048 and all begin at 1024. The answers tell if a byte or a match comes, then the byte, or the length and the distance of the match.

`window` has the last bytes of the original, and matches copy from it. The first `origin` cells do not belong to it: before the first byte, there is one zero. It grows when bytes really come, not when the data says how large its dictionary is. When it is full, its last `dictionarySize` bytes move to the front.

`probabilities` is one array for speed. It has, from these places on:

- 1: is it a match (12 states, 16 positions)
- 193: is it one of the last four distances (12 states). 205, 217, 229: which one
- 241: is it longer than one byte (12 states, 16 positions)
- 433: the size of a distance (4 trees of 64). 689: its lowest bits, if it is small. 817: its lowest four bits, if it is large
- 833: the length of a match. 1347: the length of a match with one of the last distances
- 1861: the bytes, 768 for each context

A length has two answers for its size, then 16 trees of 8 for a short one, 16 trees of 8 for a middle one, and a tree of 256 for a long one.

The states tell what came last: 0 to 6 after a byte, 7 to 11 after a match.

I found no complete description of LZMA by its authors but the text and the code of the LZMA SDK, which is in the public domain. I am not a translation of it.
"
Class {
	#name : 'LzmaReader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'owner',
		'window',
		'written',
		'origin',
		'alignment',
		'pieceStart',
		'dictionarySize',
		'probabilities',
		'literalContextBits',
		'literalPositionMask',
		'positionMask',
		'state',
		'distance0',
		'distance1',
		'distance2',
		'distance3',
		'range',
		'code',
		'chunk',
		'isEnded',
		'chunkIndex',
		'dataEnd'
	],
	#category : 'PharoCompression-Xz-Lzma',
	#package : 'PharoCompression-Xz',
	#tag : 'Lzma'
}

{ #category : 'accessing' }
LzmaReader class >> longestMatch [

	^ 273
]

{ #category : 'accessing' }
LzmaReader class >> longestSymbol [
	"The largest number of bytes that one byte or match of the original takes in the data."

	^ 20
]

{ #category : 'instance creation' }
LzmaReader class >> on: aCompressionInput owner: aCompressionDecoder [
	"The owner knows how much memory I may have."

	^ self new setInput: aCompressionInput owner: aCompressionDecoder
]

{ #category : 'accessing' }
LzmaReader class >> pieceSize [
	"The number of bytes that I give at once. The last match can add a few."

	^ 65536
]

{ #category : 'errors' }
LzmaReader >> checkEndBefore: index [
	"If zeros after the end were read, the end is the mistake, and not what came out of them."

	index > dataEnd ifTrue: [ input signalTruncated ]
]

{ #category : 'reading' }
LzmaReader >> copy: size [
	"Take bytes that are not compressed."

	| left |
	left := size.
	[ left > 0 ] whileTrue: [
			| count |
			input need: 1.
			count := left min: input available.
			window
				replaceFrom: written + 1
				to: written + count
				with: input buffer
				startingAt: input index + 1.
			input index: input index + count.
			written := written + count.
			left := left - count ]
]

{ #category : 'reading' }
LzmaReader >> decode: bytes from: start to: lastIndex upTo: target end: end [
	"Write into the window until `written` is at least `target`, or until the bytes at `lastIndex` are used. A match may go over `target`, but not over `end`. Answer how many bytes are used.

	This is one long method because a send for each bit takes most of the time. The same lines read a bit in each place: they fill `range` up, cut it, compare, and correct the probability `p`."

	| index out place range2 code2 probs p prob bound shift positionBits states rep0 rep1 rep2 rep3 available lengthBase length symbol limit distance |
	index := start.
	out := window.
	place := written.
	range2 := range.
	code2 := code.
	probs := probabilities.
	shift := alignment.
	positionBits := positionMask.
	states := state.
	rep0 := distance0.
	rep1 := distance1.
	rep2 := distance2.
	rep3 := distance3.
	[ place < target and: [ index <= lastIndex ] ] whileTrue: [
		| position |
		position := place + shift.
		p := (states bitShift: 4) + (position bitAnd: positionBits) + 1.
		prob := probs at: p.
		range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
		bound := (range2 bitShift: -11) * prob.
		code2 < bound
			ifTrue: [ "A byte"
				| base |
				range2 := bound.
				probs at: p put: prob + (2048 - prob bitShift: -5).
				base := 1861 + (((position bitAnd: literalPositionMask) bitShift: literalContextBits) + ((out at: place) bitShift: literalContextBits - 8) * 768).
				symbol := 1.
				states >= 7
					ifTrue: [ "After a match, the byte that would continue it tells something about this one, up to the first bit that differs."
						| expected offset expectedBit |
						expected := out at: place - rep0.
						offset := 256.
						[ symbol < 256 ] whileTrue: [
							expected := expected bitShift: 1.
							expectedBit := expected bitAnd: offset.
							p := base + offset + expectedBit + symbol.
							prob := probs at: p.
							range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
							bound := (range2 bitShift: -11) * prob.
							code2 < bound
								ifTrue: [ range2 := bound. probs at: p put: prob + (2048 - prob bitShift: -5). symbol := symbol + symbol. offset := offset - expectedBit ]
								ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p put: prob - (prob bitShift: -5). symbol := symbol + symbol + 1. offset := expectedBit ] ] ]
					ifFalse: [
						[ symbol < 256 ] whileTrue: [
							p := base + symbol.
							prob := probs at: p.
							range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
							bound := (range2 bitShift: -11) * prob.
							code2 < bound
								ifTrue: [ range2 := bound. probs at: p put: prob + (2048 - prob bitShift: -5). symbol := symbol + symbol ]
								ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p put: prob - (prob bitShift: -5). symbol := symbol + symbol + 1 ] ] ].
				place := place + 1.
				out at: place put: symbol - 256.
				states := states < 4 ifTrue: [ 0 ] ifFalse: [ states - (states < 10 ifTrue: [ 3 ] ifFalse: [ 6 ]) ] ]
			ifFalse: [
				range2 := range2 - bound.
				code2 := code2 - bound.
				probs at: p put: prob - (prob bitShift: -5).
				length := 0.
				p := 193 + states.
				prob := probs at: p.
				range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
				bound := (range2 bitShift: -11) * prob.
				code2 < bound
					ifTrue: [ "A match with a new distance"
						range2 := bound.
						probs at: p put: prob + (2048 - prob bitShift: -5).
						rep3 := rep2.
						rep2 := rep1.
						rep1 := rep0.
						lengthBase := 833.
						states := states < 7 ifTrue: [ 7 ] ifFalse: [ 10 ] ]
					ifFalse: [ "A match with one of the last four distances"
						range2 := range2 - bound.
						code2 := code2 - bound.
						probs at: p put: prob - (prob bitShift: -5).
						lengthBase := 1347.
						p := 205 + states.
						prob := probs at: p.
						range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
						bound := (range2 bitShift: -11) * prob.
						code2 < bound
							ifTrue: [
								range2 := bound.
								probs at: p put: prob + (2048 - prob bitShift: -5).
								p := 241 + (states bitShift: 4) + (position bitAnd: positionBits).
								prob := probs at: p.
								range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
								bound := (range2 bitShift: -11) * prob.
								code2 < bound
									ifTrue: [
										range2 := bound.
										probs at: p put: prob + (2048 - prob bitShift: -5).
										length := 1.
										states := states < 7 ifTrue: [ 9 ] ifFalse: [ 11 ] ]
									ifFalse: [
										range2 := range2 - bound.
										code2 := code2 - bound.
										probs at: p put: prob - (prob bitShift: -5) ] ]
							ifFalse: [
								range2 := range2 - bound.
								code2 := code2 - bound.
								probs at: p put: prob - (prob bitShift: -5).
								p := 217 + states.
								prob := probs at: p.
								range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
								bound := (range2 bitShift: -11) * prob.
								code2 < bound
									ifTrue: [ range2 := bound. probs at: p put: prob + (2048 - prob bitShift: -5). distance := rep1 ]
									ifFalse: [
										range2 := range2 - bound.
										code2 := code2 - bound.
										probs at: p put: prob - (prob bitShift: -5).
										p := 229 + states.
										prob := probs at: p.
										range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
										bound := (range2 bitShift: -11) * prob.
										code2 < bound
											ifTrue: [ range2 := bound. probs at: p put: prob + (2048 - prob bitShift: -5). distance := rep2 ]
											ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p put: prob - (prob bitShift: -5). distance := rep3. rep3 := rep2 ].
										rep2 := rep1 ].
								rep1 := rep0.
								rep0 := distance ].
						length = 0 ifTrue: [ states := states < 7 ifTrue: [ 8 ] ifFalse: [ 11 ] ] ].
				length = 0 ifTrue: [
					"The length: first find the tree, then go through it."
					prob := probs at: lengthBase.
					range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
					bound := (range2 bitShift: -11) * prob.
					code2 < bound
						ifTrue: [
							range2 := bound.
							probs at: lengthBase put: prob + (2048 - prob bitShift: -5).
							p := lengthBase + 2 + ((position bitAnd: positionBits) bitShift: 3).
							limit := 8.
							length := -6 ]
						ifFalse: [
							range2 := range2 - bound.
							code2 := code2 - bound.
							probs at: lengthBase put: prob - (prob bitShift: -5).
							prob := probs at: lengthBase + 1.
							range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
							bound := (range2 bitShift: -11) * prob.
							code2 < bound
								ifTrue: [
									range2 := bound.
									probs at: lengthBase + 1 put: prob + (2048 - prob bitShift: -5).
									p := lengthBase + 130 + ((position bitAnd: positionBits) bitShift: 3).
									limit := 8.
									length := 2 ]
								ifFalse: [
									range2 := range2 - bound.
									code2 := code2 - bound.
									probs at: lengthBase + 1 put: prob - (prob bitShift: -5).
									p := lengthBase + 258.
									limit := 256.
									length := -238 ] ].
					symbol := 1.
					[ symbol < limit ] whileTrue: [
						prob := probs at: p + symbol.
						range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
						bound := (range2 bitShift: -11) * prob.
						code2 < bound
							ifTrue: [ range2 := bound. probs at: p + symbol put: prob + (2048 - prob bitShift: -5). symbol := symbol + symbol ]
							ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p + symbol put: prob - (prob bitShift: -5). symbol := symbol + symbol + 1 ] ].
					length := length + symbol.
					lengthBase = 833 ifTrue: [
						"The distance: first its size and its two highest bits, then the others."
						p := 433 + ((length < 6 ifTrue: [ length - 2 ] ifFalse: [ 3 ]) bitShift: 6).
						symbol := 1.
						[ symbol < 64 ] whileTrue: [
							prob := probs at: p + symbol.
							range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
							bound := (range2 bitShift: -11) * prob.
							code2 < bound
								ifTrue: [ range2 := bound. probs at: p + symbol put: prob + (2048 - prob bitShift: -5). symbol := symbol + symbol ]
								ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p + symbol put: prob - (prob bitShift: -5). symbol := symbol + symbol + 1 ] ].
						symbol := symbol - 64.
						symbol < 4
							ifTrue: [ rep0 := symbol ]
							ifFalse: [
								| count bit |
								count := (symbol bitShift: -1) - 1.
								rep0 := 2 + (symbol bitAnd: 1).
								symbol < 14
									ifTrue: [
										rep0 := rep0 bitShift: count.
										p := 688 + rep0 - symbol ]
									ifFalse: [
										count - 4 timesRepeat: [
											range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
											range2 := range2 bitShift: -1.
											rep0 := rep0 + rep0.
											code2 >= range2 ifTrue: [ code2 := code2 - range2. rep0 := rep0 + 1 ] ].
										rep0 := rep0 bitShift: 4.
										count := 4.
										p := 817 ].
								"These trees begin with the lowest bit."
								symbol := 1.
								bit := 1.
								count timesRepeat: [
									prob := probs at: p + symbol.
									range2 < 16r1000000 ifTrue: [ range2 := range2 bitShift: 8. code2 := (code2 bitShift: 8) + (bytes at: (index := index + 1)) ].
									bound := (range2 bitShift: -11) * prob.
									code2 < bound
										ifTrue: [ range2 := bound. probs at: p + symbol put: prob + (2048 - prob bitShift: -5). symbol := symbol + symbol ]
										ifFalse: [ range2 := range2 - bound. code2 := code2 - bound. probs at: p + symbol put: prob - (prob bitShift: -5). symbol := symbol + symbol + 1. rep0 := rep0 + bit ].
									bit := bit + bit ] ] ] ].
				rep0 = 16rFFFFFFFF
					ifTrue: [
						isEnded := true.
						range := range2.
						code := code2.
						written := place.
						^ index ].
				available := place - origin.
				(rep0 >= available or: [ rep0 >= dictionarySize ]) ifTrue: [ ^ self signalDistanceAt: index ].
				place + length > end ifTrue: [ ^ self signalTooLongAt: index ].
				(length > 40 and: [ rep0 >= length ])
					ifTrue: [ out replaceFrom: place + 1 to: place + length with: out startingAt: place - rep0 ]
					ifFalse: [
						| source |
						source := place - rep0.
						place + 1 to: place + length do: [ :each |
							out at: each put: (out at: source).
							source := source + 1 ] ].
				place := place + length ] ].
	written := place.
	range := range2.
	code := code2.
	state := states.
	distance0 := rep0.
	distance1 := rep1.
	distance2 := rep2.
	distance3 := rep3.
	^ index
]

{ #category : 'reading' }
LzmaReader >> decodeChunk: left [
	"Give the next piece of the chunk, which has so many bytes left."

	chunkIndex := self
		              decode: chunk
		              from: chunkIndex
		              to: dataEnd
		              upTo: (self pieceEndFor: left)
		              end: written + left.
	isEnded ifTrue: [ input signalError: 'A chunk has the mark for the end, which is not allowed there' ].
	chunkIndex > dataEnd ifTrue: [ input signalError: 'A chunk of LZMA data is too short' ]
]

{ #category : 'reading' }
LzmaReader >> decodeLastBytesTo: target end: end [

	| bytes index |
	dataEnd := input available.
	bytes := (input peek: dataEnd) , (ByteArray new: self class longestSymbol).
	index := self
		         decode: bytes
		         from: 0
		         to: dataEnd
		         upTo: target
		         end: end.
	input index: input index + (index min: dataEnd).
	index > dataEnd ifTrue: [ input signalTruncated ]
]

{ #category : 'reading' }
LzmaReader >> decodeStreamTo: target end: end [
	"The size of the data is not known. As long as there are enough bytes for one more byte or match, read from the buffer of the input. Put zeros after the last bytes."

	[ written < target and: [ isEnded not ] ] whileTrue: [
			(input ensure: self class longestSymbol + 1)
				ifTrue: [
						dataEnd := input limit.
						input index: (self
								 decode: input buffer
								 from: input index
								 to: input limit - self class longestSymbol
								 upTo: target
								 end: end) ]
				ifFalse: [ self decodeLastBytesTo: target end: end ] ]
]

{ #category : 'reading' }
LzmaReader >> finishChunk [
	"All bytes of the chunk must be used, and nothing be left in the number."

	range < 16r1000000 ifTrue: [
			code := (code bitShift: 8) + (chunk at: chunkIndex + 1).
			chunkIndex := chunkIndex + 1 ].
	(chunkIndex = dataEnd and: [ code = 0 ]) ifFalse: [ input signalError: 'A chunk of LZMA data does not end as it should' ]
]

{ #category : 'reading' }
LzmaReader >> finishStream [

	range < 16r1000000 ifTrue: [
			range := range bitShift: 8.
			code := (code bitShift: 8) + input nextByte ].
	code = 0 ifFalse: [ input signalError: 'LZMA data does not end as it should' ]
]

{ #category : 'window' }
LzmaReader >> growWindow: needed limit: largest [
	"The old window and the new one exist together until the bytes are copied, so both count."

	| size old |
	size := window size * 2 max: needed.
	size * 2 > largest ifTrue: [ size := largest ].
	owner checkMemory: size + window size + (probabilities size * 8).
	old := window.
	window := ByteArray new: size.
	window
		replaceFrom: 1
		to: written
		with: old
		startingAt: 1
]

{ #category : 'reading' }
LzmaReader >> isAtNumberEnd [
	"Tell if nothing is left in the number, so that the data can end here without a mark."

	range < 16r1000000 ifTrue: [
			range := range bitShift: 8.
			code := (code bitShift: 8) + input nextByte ].
	^ code = 0
]

{ #category : 'accessing' }
LzmaReader >> isEnded [
	"Tell if the mark for the end came."

	^ isEnded
]

{ #category : 'window' }
LzmaReader >> largestWindow [
	"The longer the window is, the less often its bytes must move. But a third of the memory must be left for the window before, while it grows, and a little for the rest. The window before is never larger than half of the largest one, see growWindow:limit: and resetDictionary:."

	| smallest allowed |
	smallest := dictionarySize + self class pieceSize + self class longestMatch + 1.
	allowed := owner maximumMemory - 262144 - (probabilities size * 8) // 3 * 2.
	^ dictionarySize + (dictionarySize // 2) min: allowed max: smallest
]

{ #category : 'window' }
LzmaReader >> moveWindow [

	| shift |
	shift := written - dictionarySize.
	window
		replaceFrom: 1
		to: dictionarySize
		with: window
		startingAt: shift + 1.
	written := dictionarySize.
	origin := 0.
	alignment := alignment + shift bitAnd: 15
]

{ #category : 'accessing' }
LzmaReader >> pieceEndFor: size [
	"The place in the window for the end of the next piece, if so many bytes are still to come."

	^ written + (size min: self class pieceSize)
]

{ #category : 'accessing' }
LzmaReader >> pieceStart [
	"The bytes of the window from here to `written` are new."

	^ pieceStart
]

{ #category : 'reading' }
LzmaReader >> readEndMark [
	"Only the mark for the end can come here."

	self decodeStreamTo: written + 1 end: written.
	isEnded ifFalse: [ input signalError: 'There is more data than the header says' ]
]

{ #category : 'resetting' }
LzmaReader >> resetDictionary: size [
	"Forget all bytes. Nobody reads the old ones any more. A window that grew for a dictionary of another size can be too large to exist together with the next one, so begin with a small one again."

	| newSize |
	newSize := size max: 4096.
	newSize = dictionarySize ifFalse: [ window := ByteArray new: 1024 ].
	dictionarySize := newSize.
	window at: 1 put: 0.
	written := 1.
	origin := 1.
	alignment := 15.
	pieceStart := 2.
	isEnded := false
]

{ #category : 'resetting' }
LzmaReader >> resetState [

	probabilities atAllPut: 1024.
	state := 0.
	distance0 := distance1 := distance2 := distance3 := 0
]

{ #category : 'initialization' }
LzmaReader >> setInput: aCompressionInput owner: aCompressionDecoder [

	input := aCompressionInput.
	owner := aCompressionDecoder.
	window := ByteArray new: 1024.
	written := 0.
	pieceStart := 1.
	probabilities := #(  ).
	chunk := ByteArray new: 0
]

{ #category : 'resetting' }
LzmaReader >> setProperties: aByte [
	"Three numbers: how many bits of the last byte, and of the position, choose the context for a byte, and how many bits of the position count for the others. The caller has checked that the byte is less than 225."

	| literalPositionBits size |
	literalContextBits := aByte \\ 9.
	literalPositionBits := aByte // 9 \\ 5.
	literalPositionMask := (1 bitShift: literalPositionBits) - 1.
	positionMask := (1 bitShift: aByte // 45) - 1.
	size := 1860 + (768 bitShift: literalContextBits + literalPositionBits).
	probabilities size = size ifTrue: [ ^ self ].
	owner checkMemory: size * 8.
	probabilities := Array new: size
]

{ #category : 'errors' }
LzmaReader >> signalDistanceAt: index [

	self checkEndBefore: index.
	input signalError: 'A match begins before the first byte, or outside the dictionary'
]

{ #category : 'errors' }
LzmaReader >> signalTooLongAt: index [

	self checkEndBefore: index.
	input signalError: 'A match is longer than the data may be'
]

{ #category : 'reading' }
LzmaReader >> startChunk: size [
	"Take a chunk of known size. Zeros after it stop a damaged one from going on into other bytes."

	size < 5 ifTrue: [ input signalError: 'A chunk of LZMA data is too short' ].
	input need: size.
	chunk size < (size + self class longestSymbol) ifTrue: [ chunk := ByteArray new: 65536 + self class longestSymbol ].
	chunk
		replaceFrom: 1
		to: size
		with: input buffer
		startingAt: input index + 1.
	chunk from: size + 1 to: size + self class longestSymbol put: 0.
	input index: input index + size.
	dataEnd := size.
	chunkIndex := self startRange: chunk at: 0
]

{ #category : 'window' }
LzmaReader >> startPiece [
	"The bytes of the last piece are used. Have room for the next one, and for a match that goes over its end."

	| needed |
	needed := self class pieceSize + self class longestMatch.
	written + needed > window size ifTrue: [
			| largest |
			largest := self largestWindow.
			written + needed > largest ifTrue: [ self moveWindow ].
			written + needed > window size ifTrue: [ self growWindow: written + needed limit: largest ] ].
	pieceStart := written + 1
]

{ #category : 'resetting' }
LzmaReader >> startRange: bytes at: index [
	"Take the first five bytes. The first one is always 0. Answer the new index."

	(bytes at: index + 1) = 0 ifFalse: [ input signalError: 'LZMA data does not begin with a zero' ].
	range := 16rFFFFFFFF.
	code := bytes unsignedLongAt: index + 2 bigEndian: true.
	code = range ifTrue: [ input signalError: 'LZMA data begins with an impossible number' ].
	^ index + 5
]

{ #category : 'reading' }
LzmaReader >> startStream [

	input need: 5.
	input index: (self startRange: input buffer at: input index)
]

{ #category : 'accessing' }
LzmaReader >> window [

	^ window
]

{ #category : 'accessing' }
LzmaReader >> written [

	^ written
]
