Class {
	#name : 'CompressionChecksumTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'asserting' }
CompressionChecksumTest >> assertBytes: aHexString of: aChecksumClass [
	"The usual example, then in pieces of all sizes."

	| checksum bytes whole |
	self
		assert: (aChecksumClass new
				 updateWith: '123456789' asByteArray;
				 bytes) hex
		equals: aHexString.
	bytes := (CompressionTestInputs seed: 5) noiseOfSize: 3000.
	whole := aChecksumClass new
		         updateWith: bytes;
		         bytes.
	checksum := aChecksumClass new.
	(0 to: 76) inject: 1 into: [ :start :size |
			checksum update: bytes from: start to: start + size - 1.
			start + size ].
	checksum update: bytes from: 76 * 77 // 2 + 1 to: 3000.
	self assert: checksum bytes equals: whole
]

{ #category : 'tests' }
CompressionChecksumTest >> testBzip2 [

	self assertBytes: 'fc891918' of: Bzip2Checksum
]

{ #category : 'tests' }
CompressionChecksumTest >> testCrc32 [

	self assertBytes: '2639f4cb' of: CompressionCrc32
]

{ #category : 'tests' }
CompressionChecksumTest >> testCrc32c [

	self assertBytes: '839206e3' of: CompressionCrc32c
]

{ #category : 'tests' }
CompressionChecksumTest >> testCrc64 [

	self assertBytes: 'fa3919dfbbc95d99' of: CompressionCrc64
]

{ #category : 'tests' }
CompressionChecksumTest >> testSha256 [

	self assertBytes: '15e2b0d3c33891ebb0f1ef609ec419420c20e320ce94c65fbc8c3312448eb225' of: CompressionSha256
]

{ #category : 'tests' }
CompressionChecksumTest >> testSha256AsPharo [
	"All sizes around the size of a block."

	| inputs |
	inputs := CompressionTestInputs seed: 6.
	0 to: 200 do: [ :size |
			| bytes |
			bytes := inputs noiseOfSize: size.
			self
				assert: (CompressionSha256 new
						 updateWith: bytes;
						 bytes)
				equals: (SHA256 hashMessage: bytes) ]
]
