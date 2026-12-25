"
I am a part of a compressed file, such as a header or a block. A decoder keeps a list of us if somebody sends it `recordParts`.

	decoder := Xz decoderOnBytes: (Xz compress: #[ 1 2 3 ]).
	decoder recordParts; upToEnd.
	(decoder parts collect: [ :each | each kind ]) asArray. ""#('header' 'block' 'index and footer')""

My places count from 0. In a bzip2 file, a block can begin at any bit, so its place and its size can be fractions of a byte.
"
Class {
	#name : 'CompressionPart',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'details',
		'packedStart',
		'packedEnd',
		'originalStart',
		'originalEnd'
	],
	#category : 'PharoCompression-Core-Reading',
	#package : 'PharoCompression-Core',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
CompressionPart class >> kind: aString at: packedPlace original: originalPlace [

	^ self new setKind: aString at: packedPlace original: originalPlace
]

{ #category : 'accessing' }
CompressionPart >> details [
	"What else the file says about this part, as a string."

	^ details
]

{ #category : 'accessing' }
CompressionPart >> details: aString [

	details := aString
]

{ #category : 'accessing' }
CompressionPart >> endAt: packedPlace original: originalPlace [

	packedEnd := packedPlace.
	originalEnd := originalPlace
]

{ #category : 'accessing' }
CompressionPart >> kind [

	^ kind
]

{ #category : 'accessing' }
CompressionPart >> originalSize [
	"The number of bytes that this part gives."

	^ originalEnd - originalStart
]

{ #category : 'accessing' }
CompressionPart >> packedSize [
	"The number of bytes in the file."

	^ packedEnd - packedStart
]

{ #category : 'accessing' }
CompressionPart >> position [
	"The place in the file."

	^ packedStart
]

{ #category : 'initialization' }
CompressionPart >> setKind: aString at: packedPlace original: originalPlace [

	kind := aString.
	details := ''.
	packedStart := packedPlace.
	originalStart := originalPlace.
	self endAt: packedPlace original: originalPlace
]
