"
I am a stream of the original bytes, and I read compressed data from another binary stream.

	file := FileSystem memory / 'log.xz'.
	file binaryWriteStreamDo: [ :stream | stream nextPutAll: (Xz compress: 'A long log' utf8Encoded) ].
	file binaryReadStreamDo: [ :stream |
		(CompressionReadStream on: stream) upToEnd utf8Decoded ]. ""'A long log'""

`on:` finds the format from the first bytes. If you know the format, ask it for a stream: `Xz readStreamOn:`. The blocks of Snappy say nothing about their format, so `Snappy readStreamOn:` is the only way for them.

I keep only what the format needs, so a file can be much larger than the memory.

For data from strangers, set the limits before the first read. More bytes than `maximumSize:` signal a `CompressionLimitError`. `maximumMemory:` limits what I need myself.

	(Bzip2 readStreamOn: (Bzip2 compress: #[ 1 2 3 ]) readStream)
		maximumSize: 1000000;
		upToEnd. ""#[ 1 2 3 ]""

I take bytes from the other stream in pieces, so I can take more than the compressed data has.
"
Class {
	#name : 'CompressionReadStream',
	#superclass : 'Stream',
	#instVars : [
		'source',
		'decoder'
	],
	#category : 'PharoCompression-Core-Reading',
	#package : 'PharoCompression-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
CompressionReadStream class >> on: aBinaryStream [
	"Find the format from the first bytes."

	^ self onInput: (CompressionInput on: aBinaryStream)
]

{ #category : 'instance creation' }
CompressionReadStream class >> onBytes: aByteArray [
	"Find the format from the first bytes."

	^ self onInput: (CompressionInput onBytes: aByteArray)
]

{ #category : 'instance creation' }
CompressionReadStream class >> onDecoder: aCompressionDecoder [
	"The stream has nothing to close."

	^ self basicNew setSource: nil decoder: aCompressionDecoder
]

{ #category : 'instance creation' }
CompressionReadStream class >> onInput: aCompressionInput [

	^ self
		  onInput: aCompressionInput
		  decoder: ((CompressionFormat formatOfInput: aCompressionInput) decoderClass on: aCompressionInput)
]

{ #category : 'instance creation' }
CompressionReadStream class >> onInput: aCompressionInput decoder: aCompressionDecoder [

	^ self basicNew setSource: aCompressionInput source decoder: aCompressionDecoder
]

{ #category : 'options' }
CompressionReadStream >> allowsTrailingData: aBoolean [
	"With true, bytes after the compressed data are ignored. By default they are an error."

	decoder allowsTrailingData: aBoolean
]

{ #category : 'testing' }
CompressionReadStream >> atEnd [
	"This can wait for the source, because only the data tells where it ends."

	^ decoder atEnd
]

{ #category : 'open/close' }
CompressionReadStream >> close [

	source ifNotNil: [ source close ]
]

{ #category : 'testing' }
CompressionReadStream >> closed [

	^ source isNotNil and: [ source closed ]
]

{ #category : 'accessing' }
CompressionReadStream >> collectionSpecies [

	^ ByteArray
]

{ #category : 'testing' }
CompressionReadStream >> isBinary [

	^ true
]

{ #category : 'options' }
CompressionReadStream >> maximumMemory: anInteger [
	"Signal a CompressionLimitError before the decoder needs more bytes for its own work."

	decoder maximumMemory: anInteger
]

{ #category : 'options' }
CompressionReadStream >> maximumSize: anInteger [
	"Signal a CompressionLimitError before the original gets more than so many bytes."

	decoder maximumSize: anInteger
]

{ #category : 'accessing' }
CompressionReadStream >> next [
	"Answer the next byte, or nil at the end."

	^ decoder next
]

{ #category : 'accessing' }
CompressionReadStream >> next: count [
	"Answer so many bytes, or all that are left if there are fewer."

	^ self next: count into: (ByteArray new: count)
]

{ #category : 'accessing' }
CompressionReadStream >> next: count into: aCollection [
	"Fill the collection, and answer it, or only its first part at the end."

	^ self next: count into: aCollection startingAt: 1
]

{ #category : 'accessing' }
CompressionReadStream >> next: count into: aCollection startingAt: start [

	| size |
	size := self readInto: aCollection startingAt: start count: count.
	^ size = count
		  ifTrue: [ aCollection ]
		  ifFalse: [ aCollection copyFrom: 1 to: start + size - 1 ]
]

{ #category : 'accessing' }
CompressionReadStream >> peek [
	"Answer the next byte but do not go on, or nil at the end."

	^ decoder peek
]

{ #category : 'accessing' }
CompressionReadStream >> position [
	"The number of bytes read from me."

	^ decoder position
]

{ #category : 'accessing' }
CompressionReadStream >> readInto: aCollection startingAt: start count: count [
	"Answer how many bytes there were. It is less than `count` only at the end."

	^ decoder readInto: aCollection startingAt: start count: count
]

{ #category : 'accessing' }
CompressionReadStream >> readSomeInto: aCollection startingAt: start count: count [
	"Answer how many bytes there were, at most `count`. Wait only for the first one. The answer is 0 only at the end."

	^ decoder readSomeInto: aCollection startingAt: start count: count
]

{ #category : 'initialization' }
CompressionReadStream >> setSource: aBinaryStream decoder: aCompressionDecoder [

	self initialize.
	source := aBinaryStream.
	decoder := aCompressionDecoder
]

{ #category : 'accessing' }
CompressionReadStream >> skip: count [

	decoder skip: count
]

{ #category : 'accessing' }
CompressionReadStream >> upToEnd [

	^ decoder upToEnd
]

{ #category : 'accessing' }
CompressionReadStream >> wrappedStream [

	^ source
]
