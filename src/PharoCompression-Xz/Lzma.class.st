"
I am the format of files that end with .lzma, from before .xz. I can only read it.

	Lzma decompress: #[ 93 0 0 128 0 255 255 255 255 255 255 255 255 0 131 255 251 255 255 192 0 0 0 ]. ""#[ ]""

The format has no checksum, and no bytes at the beginning that are always the same. So `matches:` says yes only if the header has values that programs really write. `decompress:` takes all that the format allows.

At the end of the data, a stream over me can take up to 20 bytes more from its source than belong to me.
"
Class {
	#name : 'Lzma',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Xz-Base',
	#package : 'PharoCompression-Xz',
	#tag : 'Base'
}

{ #category : 'accessing' }
Lzma class >> decoderClass [

	^ LzmaDecoder
]

{ #category : 'accessing' }
Lzma class >> fileExtensions [

	^ #( 'lzma' 'tlz' )
]

{ #category : 'accessing' }
Lzma class >> formatName [

	^ 'lzma'
]

{ #category : 'testing' }
Lzma class >> isUsualDictionarySize: anInteger [
	"A power of two, or one and a half of it."

	| size |
	anInteger = 16rFFFFFFFF ifTrue: [ ^ true ].
	anInteger = 0 ifTrue: [ ^ false ].
	size := 1 bitShift: anInteger highBit - 1.
	^ anInteger = size or: [ anInteger = (size + (size bitShift: -1)) ]
]

{ #category : 'testing' }
Lzma class >> isUsualProperties: aByte [

	^ aByte < 225 and: [ aByte \\ 9 + (aByte // 9 \\ 5) <= 4 ]
]

{ #category : 'testing' }
Lzma class >> isUsualSize: bytes [
	"Not known, or less than 256 GB."

	| high |
	high := bytes uint32AtOffset: 4.
	^ high < 64 or: [ high = 16rFFFFFFFF and: [ (bytes uint32AtOffset: 0) = 16rFFFFFFFF ] ]
]

{ #category : 'testing' }
Lzma class >> matches: aByteArray [
	"The properties, the size of the dictionary and the size of the original must be such as programs write them."

	aByteArray size >= 13 ifFalse: [ ^ false ].
	^ (self isUsualProperties: aByteArray first) and: [
		  (self isUsualDictionarySize: (aByteArray uint32AtOffset: 1)) and: [ self isUsualSize: (aByteArray copyFrom: 6 to: 13) ] ]
]
