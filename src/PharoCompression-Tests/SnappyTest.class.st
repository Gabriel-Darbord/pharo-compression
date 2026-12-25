Class {
	#name : 'SnappyTest',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'accessing' }
SnappyTest >> canFlush [
	"The size of the original comes first, so all bytes must be known."

	^ false
]

{ #category : 'accessing' }
SnappyTest >> format [

	^ Snappy
]

{ #category : 'accessing' }
SnappyTest >> hasChecksum [

	^ false
]

{ #category : 'accessing' }
SnappyTest >> hasEnd [

	^ false
]

{ #category : 'tests' }
SnappyTest >> testDocumentedElements [
	"One of each kind that the description of the format names."

	self assert: (Snappy decompress: #[ 0 ]) equals: #[  ].
	self assert: (Snappy decompress: #[ 3 8 1 2 3 ]) equals: #[ 1 2 3 ].
	self assert: (Snappy decompress: #[ 3 240 2 1 2 3 ]) equals: #[ 1 2 3 ].
	self assert: (Snappy decompress: #[ 3 244 2 0 1 2 3 ]) equals: #[ 1 2 3 ].
	self assert: (Snappy decompress: #[ 3 248 2 0 0 1 2 3 ]) equals: #[ 1 2 3 ].
	self assert: (Snappy decompress: #[ 3 252 2 0 0 0 1 2 3 ]) equals: #[ 1 2 3 ].
	self assert: (Snappy decompress: #[ 7 8 1 2 3 1 3 ]) equals: #[ 1 2 3 1 2 3 1 ].
	self assert: (Snappy decompress: #[ 5 8 1 2 3 6 1 0 ]) equals: #[ 1 2 3 3 3 ].
	self assert: (Snappy decompress: #[ 5 8 1 2 3 7 2 0 0 0 ]) equals: #[ 1 2 3 2 3 ]
]

{ #category : 'tests' }
SnappyTest >> testMaximumMemory [

	| stream |
	stream := Snappy readStreamOn: (Snappy compress: (CompressionTestInputs new
				            setSeed: 1;
				            noiseOfSize: 10000)) readStream.
	stream maximumMemory: 5000.
	self assertLimitIn: [ stream upToEnd ]
]

{ #category : 'tests' }
SnappyTest >> testMemoryIsCheckedBeforeItIsTaken [
	"A block from a stream does not say how long it is, so the buffer grows with it. It must not become larger than the limit first."

	| packed input decoder |
	packed := Snappy compress: ((CompressionTestInputs seed: 1) noiseOfSize: 300000).
	input := CompressionInput on: packed readStream pieceSize: 1024.
	decoder := SnappyDecoder on: input.
	decoder maximumMemory: 200000.
	self assertLimitIn: [ decoder upToEnd ].
	self assert: input buffer size <= 200000.
	decoder := SnappyDecoder on: (CompressionInput on: packed readStream pieceSize: 1024).
	decoder maximumMemory: 900000.
	self assert: (decoder skip: SmallInteger maxVal) equals: 300000
]

{ #category : 'tests' }
SnappyTest >> testSizeIsCheckedBeforeMemoryIsTaken [
	"The block says that it has 4 GB. So few bytes cannot give that, and with more bytes the limit stops it."

	| packed |
	self should: [ Snappy decompress: #[ 255 255 255 255 15 0 1 ] ] raise: CompressionError.
	packed := Snappy compress: (ByteArray new: 1000000).
	self assertLimitIn: [ Snappy decompress: packed maximumSize: 999999 ]
]

{ #category : 'tests' }
SnappyTest >> testWrongElements [

	{
		#[  ].
		#[ 128 ].
		#[ 255 255 255 255 31 0 ].
		#[ 128 128 128 128 128 1 0 ].
		#[ 3 8 1 2 ].
		#[ 4 8 1 2 3 ].
		#[ 2 8 1 2 3 ].
		#[ 3 8 1 2 3 0 9 ].
		#[ 7 8 1 2 3 1 0 ].
		#[ 7 8 1 2 3 1 4 ].
		#[ 5 8 1 2 3 1 3 ].
		#[ 5 8 1 2 3 6 1 ].
		#[ 5 8 1 2 3 7 2 0 0 128 ] } do: [ :each | self should: [ Snappy decompress: each maximumSize: 1000 ] raise: CompressionError ]
]
