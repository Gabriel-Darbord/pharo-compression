"
I read the framed format of Snappy: chunks with a type, a size, and a checksum of the original.

	(SnappyFramed decoderOnBytes: (SnappyFramed compress: #[ 1 2 3 ])) upToEnd. ""#[ 1 2 3 ]""

A chunk has at most 65536 bytes of the original, so I need little memory, however long the data is. The format has no mark at its end. If data is cut between two chunks, nobody can see it.
"
Class {
	#name : 'SnappyFramedDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'reader'
	],
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'decoding' }
SnappyFramedDecoder >> decodeMore [
	"The first chunk must be the one that names the format. It can come again later, where files were put together."

	| isFirst type size |
	isFirst := input position = 0.
	(isFirst not and: [ input atEnd ]) ifTrue: [ ^ self finish ].
	self startPart: 'chunk' at: input position.
	type := input nextByte.
	self describePart: [ self descriptionOf: type ].
	(isFirst and: [ type ~= 255 ]) ifTrue: [ input signalError: 'This is not the framed format of Snappy' ].
	size := input nextByte + (input nextByte bitShift: 8) + (input nextByte bitShift: 16).
	type = 0 ifTrue: [ ^ self readCompressed: size ].
	type = 1 ifTrue: [ ^ self readUncompressed: size ].
	type = 255 ifTrue: [ ^ self readIdentifier: size ].
	type < 128 ifTrue: [ input signalUnsupported: ('A chunk has the type {1}, which nobody may skip' format: { type }) ].
	input skip: size
]

{ #category : 'decoding' }
SnappyFramedDecoder >> descriptionOf: aType [

	aType = 0 ifTrue: [ ^ 'compressed' ].
	aType = 1 ifTrue: [ ^ 'stored' ].
	aType = 254 ifTrue: [ ^ 'padding' ].
	aType = 255 ifTrue: [ ^ 'name of the format' ].
	^ 'type ' , aType printString
]

{ #category : 'decoding' }
SnappyFramedDecoder >> maximumChunkSize [

	^ 65536
]

{ #category : 'decoding' }
SnappyFramedDecoder >> provide: aByteArray from: start to: end checking: aChecksum [

	(SnappyFramed checksumOf: aByteArray from: start to: end) = aChecksum ifFalse: [
		input signalError: 'The checksum of a chunk is wrong' ].
	self provide: aByteArray from: start to: end
]

{ #category : 'decoding' }
SnappyFramedDecoder >> readCompressed: size [

	| end originalSize checksum |
	(size < 5 or: [ size > ((SnappyBlockWriter largestSizeFor: self maximumChunkSize) + 4) ]) ifTrue: [
		input signalError: 'The size of a chunk is wrong' ].
	input need: size.
	end := input index + size.
	checksum := input nextUint32.
	originalSize := reader readSizeBefore: end.
	originalSize > self maximumChunkSize ifTrue: [ input signalError: 'A chunk has more than 65536 bytes' ].
	self checkSize: originalSize.
	self
		provide: (reader read: originalSize before: end)
		from: 1
		to: originalSize
		checking: checksum
]

{ #category : 'decoding' }
SnappyFramedDecoder >> readIdentifier: size [

	(size = 6 and: [ (input next: 6) = 'sNaPpY' asByteArray ]) ifFalse: [
		input signalError: 'This is not the framed format of Snappy' ]
]

{ #category : 'decoding' }
SnappyFramedDecoder >> readUncompressed: size [

	| checksum |
	(size < 4 or: [ size > (self maximumChunkSize + 4) ]) ifTrue: [ input signalError: 'The size of a chunk is wrong' ].
	self checkSize: size - 4.
	checksum := input nextUint32.
	self
		provide: (input next: size - 4)
		from: 1
		to: size - 4
		checking: checksum
]

{ #category : 'initialization' }
SnappyFramedDecoder >> setInput: aCompressionInput [

	super setInput: aCompressionInput.
	reader := SnappyBlockReader on: aCompressionInput
]
