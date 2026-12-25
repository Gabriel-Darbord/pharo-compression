"
I undo LZMA2, the form of LZMA in .xz files. The data is a row of chunks. The first byte of each tells its kind:

- 0: there are no more chunks.
- 1 and 2: up to 64 KB that are not compressed. 1 also empties the dictionary.
- from 128 on: up to 2 MB, compressed with LZMA to at most 64 KB. The byte also tells how much of the state to forget: nothing, the probabilities, the properties too, or the dictionary too.

`nextPiece` puts the next bytes of the original into the window of `lzma`, and answers false at the end. `left` is what is still to come of the chunk.
"
Class {
	#name : 'Lzma2Reader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'lzma',
		'dictionarySize',
		'left',
		'isPacked',
		'needsDictionary',
		'needsProperties',
		'isEnded'
	],
	#category : 'PharoCompression-Xz-Lzma',
	#package : 'PharoCompression-Xz',
	#tag : 'Lzma'
}

{ #category : 'instance creation' }
Lzma2Reader class >> on: aCompressionInput owner: aCompressionDecoder [

	^ self new setInput: aCompressionInput owner: aCompressionDecoder
]

{ #category : 'accessing' }
Lzma2Reader >> lzma [

	^ lzma
]

{ #category : 'reading' }
Lzma2Reader >> nextPiece [

	left = 0 ifTrue: [ self startChunk ].
	isEnded ifTrue: [ ^ false ].
	lzma startPiece.
	isPacked
		ifTrue: [ lzma decodeChunk: left ]
		ifFalse: [ lzma copy: left ].
	left := left - (lzma written - lzma pieceStart + 1).
	(isPacked and: [ left = 0 ]) ifTrue: [ lzma finishChunk ].
	^ true
]

{ #category : 'reading' }
Lzma2Reader >> nextSize [
	"Two bytes, the highest first, for a number from 1 on."

	^ (input nextByte bitShift: 8) + input nextByte + 1
]

{ #category : 'reading' }
Lzma2Reader >> readProperties [
	"LZMA2 allows less than LZMA: both numbers for the context of a byte together are at most 4."

	| byte |
	byte := input nextByte.
	(byte < 225 and: [ byte \\ 9 + (byte // 9 \\ 5) <= 4 ]) ifFalse: [ input signalError: 'The properties of a chunk are wrong' ].
	lzma setProperties: byte.
	needsProperties := false
]

{ #category : 'initialization' }
Lzma2Reader >> setInput: aCompressionInput owner: aCompressionDecoder [

	input := aCompressionInput.
	lzma := LzmaReader on: aCompressionInput owner: aCompressionDecoder
]

{ #category : 'reading' }
Lzma2Reader >> start: aDictionarySize [
	"Another row of chunks begins."

	dictionarySize := aDictionarySize.
	left := 0.
	needsDictionary := true.
	needsProperties := true.
	isEnded := false
]

{ #category : 'reading' }
Lzma2Reader >> startChunk [

	| control |
	control := input nextByte.
	control = 0 ifTrue: [
			isEnded := true.
			^ self ].
	(control = 1 or: [ control >= 224 ])
		ifTrue: [
				lzma resetDictionary: dictionarySize.
				needsDictionary := false.
				needsProperties := true ]
		ifFalse: [ needsDictionary ifTrue: [ input signalError: 'The first chunk does not empty the dictionary' ] ].
	isPacked := control >= 128.
	isPacked ifTrue: [ ^ self startPackedChunk: control ].
	control > 2 ifTrue: [ input signalError: 'A chunk has a kind that does not exist' ].
	left := self nextSize
]

{ #category : 'reading' }
Lzma2Reader >> startPackedChunk: control [

	| packedSize |
	left := ((control bitAnd: 31) bitShift: 16) + self nextSize.
	packedSize := self nextSize.
	control >= 192
		ifTrue: [
				self readProperties.
				lzma resetState ]
		ifFalse: [
				needsProperties ifTrue: [ input signalError: 'The first LZMA chunk has no properties' ].
				control >= 160 ifTrue: [ lzma resetState ] ].
	lzma startChunk: packedSize
]
