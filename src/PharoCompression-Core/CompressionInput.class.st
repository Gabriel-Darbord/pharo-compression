"
I give compressed bytes to a decoder. They come from a byte array, or in pieces from a binary stream.

	input := CompressionInput onBytes: #[ 1 2 0 0 0 ].
	input nextByte. ""1""
	input nextUint32. ""2""
	input atEnd. ""true""

The bytes that I have are in `buffer`, after `index` and up to `limit`. A decoder that is in a hurry sends `ensure:`, then reads the buffer itself, and tells me with `index:` how far it came.

I ask the source for `pieceSize` bytes at a time, and for more only if a decoder needs them. With a piece size of 1, I never take a byte that nobody asked for.
"
Class {
	#name : 'CompressionInput',
	#superclass : 'Object',
	#instVars : [
		'source',
		'buffer',
		'index',
		'limit',
		'base',
		'pieceSize'
	],
	#category : 'PharoCompression-Core-Reading',
	#package : 'PharoCompression-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
CompressionInput class >> on: aBinaryStream [

	^ self on: aBinaryStream pieceSize: 65536
]

{ #category : 'instance creation' }
CompressionInput class >> on: aBinaryStream pieceSize: anInteger [

	^ self new setStream: aBinaryStream pieceSize: anInteger
]

{ #category : 'instance creation' }
CompressionInput class >> onBytes: aByteArray [
	"Answer an input that has these bytes, and nothing after them."

	^ self new setBytes: aByteArray
]

{ #category : 'testing' }
CompressionInput >> atEnd [
	"This can wait for the source."

	^ (self ensure: 1) not
]

{ #category : 'accessing' }
CompressionInput >> available [
	"The number of bytes that are there without asking the source."

	^ limit - index
]

{ #category : 'accessing' }
CompressionInput >> buffer [

	^ buffer
]

{ #category : 'filling' }
CompressionInput >> ensure: count [
	"Try to have so many bytes in the buffer after `index`. Answer false if the data ends before that."

	[ limit - index < count ] whileTrue: [ (self fill: count) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'filling' }
CompressionInput >> fill: count [
	"Get the next piece. Move the bytes that are not read yet to the front, and make the buffer larger only as bytes really come."

	| kept wanted got target |
	source ifNil: [ ^ false ].
	kept := limit - index.
	wanted := (count - kept min: (kept max: 65536)) max: pieceSize.
	target := kept + wanted > buffer size
		          ifTrue: [ ByteArray new: kept + wanted ]
		          ifFalse: [ buffer ].
	target
		replaceFrom: 1
		to: kept
		with: buffer
		startingAt: index + 1.
	base := base + index.
	buffer := target.
	index := 0.
	limit := kept.
	got := source readInto: buffer startingAt: kept + 1 count: wanted.
	limit := kept + got.
	^ got > 0
]

{ #category : 'accessing' }
CompressionInput >> index [
	"The bytes of the buffer up to this place are read."

	^ index
]

{ #category : 'accessing' }
CompressionInput >> index: anInteger [

	index := anInteger
]

{ #category : 'initialization' }
CompressionInput >> initialize [

	super initialize.
	index := 0.
	limit := 0.
	base := 0.
	pieceSize := 0
]

{ #category : 'accessing' }
CompressionInput >> limit [

	^ limit
]

{ #category : 'reading' }
CompressionInput >> need: count [
	"Have so many bytes in the buffer, or signal that the data ends too early."

	limit - index < count ifFalse: [ ^ self ].
	(self ensure: count) ifFalse: [
			index := limit.
			self signalTruncated ]
]

{ #category : 'reading' }
CompressionInput >> next: count [
	"Answer a copy of the next bytes."

	| bytes |
	self need: count.
	bytes := buffer copyFrom: index + 1 to: index + count.
	index := index + count.
	^ bytes
]

{ #category : 'reading' }
CompressionInput >> nextByte [

	index < limit ifFalse: [ self need: 1 ].
	^ buffer at: (index := index + 1)
]

{ #category : 'reading' }
CompressionInput >> nextUint32 [
	"Four bytes, the lowest first."

	| value |
	self need: 4.
	value := buffer uint32AtOffset: index.
	index := index + 4.
	^ value
]

{ #category : 'reading' }
CompressionInput >> peek: count [
	"Answer a copy of the next bytes and stay before them. There are fewer if the data ends."

	self ensure: count.
	^ buffer copyFrom: index + 1 to: (index + count min: limit)
]

{ #category : 'accessing' }
CompressionInput >> position [
	"The number of bytes read so far."

	^ base + index
]

{ #category : 'initialization' }
CompressionInput >> setBytes: aByteArray [

	buffer := aByteArray.
	limit := aByteArray size
]

{ #category : 'initialization' }
CompressionInput >> setStream: aBinaryStream pieceSize: anInteger [

	source := aBinaryStream.
	pieceSize := anInteger.
	buffer := ByteArray new: (anInteger max: 32)
]

{ #category : 'errors' }
CompressionInput >> signal: anErrorClass with: aString [
	"All mistakes in compressed data are signalled here."

	^ anErrorClass signal: aString at: self position
]

{ #category : 'errors' }
CompressionInput >> signalError: aString [

	^ self signal: CompressionError with: aString
]

{ #category : 'errors' }
CompressionInput >> signalLimit: aString [

	^ self signal: CompressionLimitError with: aString
]

{ #category : 'errors' }
CompressionInput >> signalTruncated [

	^ self signal: CompressionTruncatedError with: 'The data ends too early'
]

{ #category : 'errors' }
CompressionInput >> signalUnsupported: aString [

	^ self signal: CompressionUnsupportedError with: aString
]

{ #category : 'reading' }
CompressionInput >> skip: count [
	"Go on without so many bytes, and do not keep them."

	| left |
	left := count.
	[ left > 0 ] whileTrue: [
			| size |
			self need: 1.
			size := left min: limit - index.
			index := index + size.
			left := left - size ]
]

{ #category : 'accessing' }
CompressionInput >> source [
	"The stream that the bytes come from, or nil if they were all there from the start."

	^ source
]

{ #category : 'accessing' }
CompressionInput >> startPosition: anInteger [
	"Say where my first byte is in something larger, so that errors have the right position."

	base := anInteger
]
