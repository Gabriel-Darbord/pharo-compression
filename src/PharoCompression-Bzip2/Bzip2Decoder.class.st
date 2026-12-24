"
I read a bzip2 file: one stream or several, each with a header, blocks, and an end with the checksum of all its blocks.

	(Bzip2Decoder on: (CompressionInput onBytes: (Bzip2 compress: 'hello' asByteArray))) upToEnd asString. ""'hello'""

Blocks begin at any bit, not at a byte. The checksum of a block is known only at its end, so a stream over me gives the first bytes of a damaged block before the error.
"
Class {
	#name : 'Bzip2Decoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'reader',
		'blockReader',
		'level',
		'checksum'
	],
	#category : 'PharoCompression-Bzip2-Reading',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Reading'
}

{ #category : 'decoding' }
Bzip2Decoder >> decodeMore [

	level ifNil: [ ^ self readHeader ].
	(blockReader isNotNil and: [ blockReader atEnd not ])
		ifTrue: [ self providePiece ]
		ifFalse: [ self readNextPart ]
]

{ #category : 'reading' }
Bzip2Decoder >> providePiece [

	| size |
	size := blockReader nextPiece.
	self provide: blockReader piece from: 1 to: size.
	blockReader atEnd ifTrue: [ checksum := Bzip2Checksum combine: checksum with: blockReader checksum ]
]

{ #category : 'reading' }
Bzip2Decoder >> readEnd [
	"Another stream can follow. Look before taking a byte, because what follows may belong to somebody else."

	| next |
	(reader nextBits: 32) = checksum ifFalse: [ input signalError: 'The checksum of the stream is wrong' ].
	reader skipToByte.
	next := input peek: 4.
	next ifEmpty: [ ^ self finish ].
	(Bzip2 matches: next) ifTrue: [ ^ self readHeader ].
	allowsTrailingData ifTrue: [ ^ self finish ].
	input signalError: 'There are other bytes after the end'
]

{ #category : 'reading' }
Bzip2Decoder >> readHeader [

	| header |
	self startPart: 'header' at: input position.
	header := input next: 4.
	(header beginsWith: #[ 66 90 48 ]) ifTrue: [ input signalUnsupported: 'This is a file of the first bzip, not of bzip2' ].
	(Bzip2 matches: header) ifFalse: [ input signalError: 'This is not the format bzip2' ].
	self startStream: header last - 48.
	self describePart: [ 'blocks of up to {1} bytes' format: { (level * 100000) } ]
]

{ #category : 'reading' }
Bzip2Decoder >> readNextPart [
	"The numbers are the first digits of pi, and of its square root."

	| start mark |
	start := reader bitPosition / 8.
	mark := reader nextBits: 48.
	mark = 16r314159265359 ifTrue: [
			self startPart: 'block' at: start.
			blockReader read.
			self describePart: [ blockReader description ].
			^ self providePiece ].
	mark = 16r177245385090 ifTrue: [
			self startPart: 'end of the stream' at: start.
			^ self readEnd ].
	input signalError: 'There is no block where one should begin'
]

{ #category : 'initialization' }
Bzip2Decoder >> setInput: aCompressionInput [

	super setInput: aCompressionInput.
	reader := Bzip2BitReader on: aCompressionInput
]

{ #category : 'reading' }
Bzip2Decoder >> startStream: anInteger [

	| blockSize |
	blockSize := anInteger * 100000.
	self checkMemory: (Bzip2BlockReader memoryFor: blockSize).
	level = anInteger ifFalse: [ blockReader := Bzip2BlockReader on: reader maximumSize: blockSize ].
	level := anInteger.
	checksum := 0
]
