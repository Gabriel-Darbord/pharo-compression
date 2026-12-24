Class {
	#name : 'SnappyFramedTest',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'accessing' }
SnappyFramedTest >> bitsThatHideData [
	"The highest bit of the type of a chunk. It makes a chunk with data one that readers must skip."

	^ #( 87 )
]

{ #category : 'accessing' }
SnappyFramedTest >> chunkWithType: type bytes: aByteArray [

	^ (ByteArray
		   with: type
		   with: aByteArray size \\ 256
		   with: aByteArray size // 256
		   with: 0) , aByteArray
]

{ #category : 'accessing' }
SnappyFramedTest >> format [

	^ SnappyFramed
]

{ #category : 'tests' }
SnappyFramedTest >> testChunkTypes [
	"A reader skips the types from 128 on, but not those below."

	| start |
	start := SnappyFramed compress: #[  ].
	self
		assert:
		(SnappyFramed decompress: start , (self chunkWithType: 254 bytes: #[ 0 0 0 ]) , (self chunkWithType: 128 bytes: #[ 1 2 ]))
		equals: #[  ].
	self should: [ SnappyFramed decompress: start , (self chunkWithType: 2 bytes: #[ 1 2 ]) ] raise: CompressionUnsupportedError.
	self should: [ SnappyFramed decompress: start , (self chunkWithType: 127 bytes: #[ 1 2 ]) ] raise: CompressionUnsupportedError.
	self should: [ SnappyFramed decompress: (self chunkWithType: 254 bytes: #[ 1 ]) , start ] raise: CompressionError
]

{ #category : 'tests' }
SnappyFramedTest >> testEveryEarlyEnd [
	"The format does not say where it ends, so the end of a chunk can be the end of the data."

	| packed |
	packed := self packedSmall.
	(0 to: packed size - 1) do: [ :size |
			size = 10
				ifTrue: [ self assertEmpty: (self format decompress: (packed first: size)) ]
				ifFalse: [ self should: [ self format decompress: (packed first: size) ] raise: CompressionTruncatedError ] ]
]

{ #category : 'tests' }
SnappyFramedTest >> testHeaderComesAgain [

	self assert: (SnappyFramed decompress: self packedSmall , self packedSmall) equals: self small , self small
]

{ #category : 'tests' }
SnappyFramedTest >> testKnownBytes [
	"The module cramjam 2.15.1 for Python writes the same bytes."

	self
		assert: (SnappyFramed compress: '123456789' asByteArray)
		equals: (ByteArray readHexFrom: 'ff060000734e61507059010d0000e5b08ac7313233343536373839')
]

{ #category : 'tests' }
SnappyFramedTest >> testNoiseIsNotPacked [

	| noise |
	noise := (CompressionTestInputs seed: 3) noiseOfSize: 65536.
	self assert: (SnappyFramed compress: noise) size equals: 10 + 8 + 65536
]

{ #category : 'tests' }
SnappyFramedTest >> testOtherBytesAfterTheEnd [
	"All bytes belong to the format."

	self should: [ self format decompress: self packedSmall , 'other bytes' asByteArray ] raise: CompressionError
]
