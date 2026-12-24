Class {
	#name : 'LzmaTest',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'accessing' }
LzmaTest >> format [

	^ Lzma
]

{ #category : 'accessing' }
LzmaTest >> hasChecksum [

	^ false
]

{ #category : 'accessing' }
LzmaTest >> packedSmall [
	"What xz 5.8.5 writes: the size is not known, and there is a mark at the end."

	^ 'XQAAgAD//////////wA0GUnujelWCud5nS8MzzmWK8Garv/8gEAA' base64Decoded
]

{ #category : 'tests' }
LzmaTest >> testCannotWrite [

	self should: [ Lzma compress: self small ] raise: CompressionUnsupportedError
]

{ #category : 'tests' }
LzmaTest >> testDamageAtTheEndComesAfterTheLastPiece [
	"All bytes can be read first, then each read signals the error."

	| stream |
	stream := Lzma readStreamOn: (self packedSmall , #[ 1 ]) readStream.
	self assert: (stream next: self small size) equals: self small.
	2 timesRepeat: [ self should: [ stream next ] raise: CompressionError ]
]

{ #category : 'tests' }
LzmaTest >> testKnownSize [
	"The size in the header must be the right one, with the mark at the end."

	| packed |
	packed := self packedSmall.
	packed
		replaceFrom: 6
		to: 13
		with: #[ 38 0 0 0 0 0 0 0 ]
		startingAt: 1.
	self assert: (Lzma decompress: packed) equals: self small.
	packed at: 6 put: 37.
	self should: [ Lzma decompress: packed ] raise: CompressionError.
	packed at: 6 put: 39.
	self should: [ Lzma decompress: packed ] raise: CompressionError
]

{ #category : 'tests' }
LzmaTest >> testMatches [

	self assert: (Lzma matches: self packedSmall).
	self deny: (Lzma matches: #[ 93 0 0 128 0 ]).
	self deny: (Lzma matches: 'any text of some length' asByteArray)
]
