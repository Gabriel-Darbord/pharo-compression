"
I write LZMA2: LZMA data in chunks, as `Lzma2Reader` tells. Bytes that LZMA cannot make smaller are stored as they are.

`resetKind` is what the next chunk must make the reader forget: 3 all, 2 the properties and the state, 1 the state, 0 nothing. After a chunk that is stored, the state begins anew.
"
Class {
	#name : 'Lzma2Writer',
	#superclass : 'Object',
	#instVars : [
		'output',
		'writer',
		'parser',
		'step',
		'data',
		'place',
		'resetKind'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'accessing' }
Lzma2Writer class >> largestChunk [
	"The original bytes that a chunk can have."

	^ 1 bitShift: 21
]

{ #category : 'instance creation' }
Lzma2Writer class >> on: aCompressionOutput parserClass: aClass finder: aFinder [

	^ self new setOutput: aCompressionOutput parserClass: aClass finder: aFinder
]

{ #category : 'accessing' }
Lzma2Writer >> finder [

	^ parser finder
]

{ #category : 'initialization' }
Lzma2Writer >> setOutput: aCompressionOutput parserClass: aClass finder: aFinder [

	output := aCompressionOutput.
	writer := LzmaWriter new.
	parser := aClass finder: aFinder writer: writer
]

{ #category : 'writing' }
Lzma2Writer >> startBlock [
	"The next data has nothing to do with the last."

	place := 0.
	step := 0.
	resetKind := 3.
	parser startBlock
]

{ #category : 'writing' }
Lzma2Writer >> write: aByteArray to: end [
	"Write the bytes of the block that I have not written yet. The array has the block from its beginning."

	data := aByteArray.
	writer data: aByteArray.
	parser data: aByteArray end: end.
	[ place < end ] whileTrue: [ self writeChunkTo: end ]
]

{ #category : 'private' }
Lzma2Writer >> writeChunkTo: end [

	| start |
	start := place.
	resetKind > 0 ifTrue: [ writer reset ].
	writer startNumber.
	self writeStepsTo: (end min: start + self class largestChunk - 273).
	writer finishNumber.
	writer size < (place - start)
		ifTrue: [ self writePackedChunkFrom: start ]
		ifFalse: [ self writeStoredChunkFrom: start ]
]

{ #category : 'writing' }
Lzma2Writer >> writeEnd [

	output nextPut: 0
]

{ #category : 'private' }
Lzma2Writer >> writePackedChunkFrom: start [
	"The byte 93 says that the literals depend on three bits of the byte before, and the positions count by four."

	| original packed |
	original := place - start - 1.
	packed := writer size - 1.
	output
		nextPut: 128 + (resetKind bitShift: 5) + (original bitShift: -16);
		nextPut: ((original bitShift: -8) bitAnd: 255);
		nextPut: (original bitAnd: 255);
		nextPut: (packed bitShift: -8);
		nextPut: (packed bitAnd: 255).
	resetKind >= 2 ifTrue: [ output nextPut: 93 ].
	output next: writer size putAll: writer buffer startingAt: 1.
	resetKind := 0
]

{ #category : 'private' }
Lzma2Writer >> writeStepsTo: end [
	"Stop before the compressed bytes are more than a chunk can have. The writer can have some decisions that are not yet bytes: they become less than 500."

	| next |
	next := place.
	[ next < end and: [ writer size < 65000 ] ] whileTrue: [
			| length |
			step < parser stepCount ifFalse: [
					parser planFrom: next.
					step := 0 ].
			step := step + 1.
			length := parser lengthOfStep: step.
			writer writeStep: length distance: (parser distanceOfStep: step) at: next.
			next := next + length ].
	place := next
]

{ #category : 'private' }
Lzma2Writer >> writeStoredChunkFrom: start [

	| original |
	original := place - start - 1.
	output
		nextPut: (resetKind = 3
				 ifTrue: [ 1 ]
				 ifFalse: [ 2 ]);
		nextPut: (original bitShift: -8);
		nextPut: (original bitAnd: 255);
		next: original + 1 putAll: data startingAt: start + 1.
	resetKind := resetKind >= 2
		             ifTrue: [ 2 ]
		             ifFalse: [ 1 ]
]
