"
I read a .lz file: one member or several. A member has a header of 6 bytes, LZMA data with a mark at its end, then the CRC32 and the size of the original, and since version 1 the size of the member.

`version` is nil between two members. `start` is where the member began.
"
Class {
	#name : 'LzipDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'reader',
		'version',
		'checksum',
		'originalSize',
		'start'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'decoding' }
LzipDecoder >> decodeMore [

	version ifNil: [ ^ self readHeader ].
	reader isEnded ifTrue: [ ^ self readTrailer ].
	reader startPiece.
	reader decodeStreamTo: (reader pieceEndFor: SmallInteger maxVal) end: SmallInteger maxVal.
	checksum update: reader window from: reader pieceStart to: reader written.
	originalSize := originalSize + reader written - reader pieceStart + 1.
	self provide: reader window from: reader pieceStart to: reader written
]

{ #category : 'initialization' }
LzipDecoder >> initialize [
	"Other than most formats, this one allows anything after the last member."

	super initialize.
	allowsTrailingData := true
]

{ #category : 'reading' }
LzipDecoder >> readBetweenMembers [
	"Look before taking a byte, because what follows may belong to somebody else."

	| next |
	next := input peek: 4.
	next ifEmpty: [ ^ self finish ].
	(Lzip matches: next) ifTrue: [ ^ self ].
	allowsTrailingData ifTrue: [ ^ self finish ].
	input signalError: 'There are other bytes after the end'
]

{ #category : 'reading' }
LzipDecoder >> readDictionarySize [
	"A power of two, less some sixteenths of it."

	| byte size |
	byte := input nextByte.
	size := 1 bitShift: (byte bitAnd: 31).
	size := size - (size // 16 * (byte bitShift: -5)).
	(size between: 4096 and: 536870912) ifFalse: [ input signalError: 'The size of the dictionary is not allowed' ].
	^ size
]

{ #category : 'reading' }
LzipDecoder >> readHeader [

	| header dictionarySize |
	start := input position.
	self startPart: 'header' at: start.
	header := input next: 5.
	(Lzip matches: header) ifFalse: [ input signalError: 'This is not the format lzip' ].
	header last > 1 ifTrue: [ input signalUnsupported: ('Version {1} of the format lzip is not known' format: { header last }) ].
	version := header last.
	checksum := CompressionCrc32 new.
	originalSize := 0.
	dictionarySize := self readDictionarySize.
	self describePart: [
			'version: {1}, dictionary: {2}' format: {
					version.
					dictionarySize } ].
	self startPart: 'data' at: input position.
	reader setProperties: 93.
	reader resetDictionary: dictionarySize.
	reader resetState.
	reader startStream
]

{ #category : 'reading' }
LzipDecoder >> readSize [

	^ input nextUint32 + (input nextUint32 bitShift: 32)
]

{ #category : 'reading' }
LzipDecoder >> readTrailer [

	reader finishStream.
	self startPart: 'checksum and sizes' at: input position.
	(input next: 4) = checksum bytes ifFalse: [ input signalError: 'The CRC32 is wrong' ].
	self readSize = originalSize ifFalse: [ input signalError: 'The original has another size than the file says' ].
	version = 0 ifFalse: [
		self readSize = (input position - start) ifFalse: [ input signalError: 'The member has another size than the file says' ] ].
	version := nil.
	self readBetweenMembers
]

{ #category : 'initialization' }
LzipDecoder >> setInput: aCompressionInput [

	super setInput: aCompressionInput.
	reader := LzmaReader on: aCompressionInput owner: self
]
