"
I test what only the writer of xz has: its blocks, its checks and its windows. `XzTest` has what it shares with the other formats.
"
Class {
	#name : 'XzEncoderTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'private' }
XzEncoderTest >> inputs [

	^ CompressionTestInputs seed: 5
]

{ #category : 'private' }
XzEncoderTest >> pack: aByteArray with: aBlock [
	"The block gets the encoder first."

	| encoder |
	encoder := Xz encoder.
	aBlock value: encoder.
	encoder next: aByteArray size putAll: aByteArray startingAt: 1.
	encoder finish.
	^ encoder output contents
]

{ #category : 'tests' }
XzEncoderTest >> testBlocks [
	"A reader can begin with any block."

	| text packed file |
	text := self inputs textOfSize: 10500.
	packed := self pack: text with: [ :encoder | encoder blockSize: 1000 ].
	self assert: (Xz decompress: packed) equals: text.
	file := XzFile onBytes: packed.
	self assert: file size equals: 10500.
	self assert: file blocks size equals: 11.
	self assert: (file copyFrom: 3990 to: 4010) equals: (text copyFrom: 3990 to: 4010).
	self
		should: [ Xz encoder blockSize: 0 ]
		raise: Error
		whoseDescriptionIncludes: 'at least one byte'
		description: 'a block cannot be empty'
]

{ #category : 'tests' }
XzEncoderTest >> testBlocksAndFlush [
	"The pieces, the blocks and the places of `flush` have nothing to do with each other."

	| text random |
	text := self inputs codeOfSize: 30000.
	random := Random seed: 3.
	Xz levels do: [ :level |
			| encoder place |
			encoder := Xz encoderWithLevel: level.
			encoder blockSize: 7000.
			place := 1.
			[ place <= text size ] whileTrue: [
					| count |
					count := (random nextInteger: 900) min: text size - place + 1.
					encoder next: count putAll: text startingAt: place.
					place := place + count.
					(random nextInteger: 4) = 1 ifTrue: [ encoder flush ] ].
			encoder finish.
			self assert: (Xz decompress: encoder output contents) equals: text ]
]

{ #category : 'tests' }
XzEncoderTest >> testChecks [

	| text |
	text := self inputs textOfSize: 3000.
	#( 0 1 4 10 ) do: [ :id |
			| packed |
			packed := self pack: text with: [ :encoder | encoder checkId: id ].
			self assert: (XzStreamFlags readHeaderFrom: (CompressionInput onBytes: packed)) checkId equals: id.
			self assert: (Xz decompress: packed) equals: text ].
	self
		should: [ Xz encoder checkId: 2 ]
		raise: Error
		whoseDescriptionIncludes: 'no check'
		description: 'the number 2 has no meaning'
]

{ #category : 'tests' }
XzEncoderTest >> testEmpty [
	"No block, and an index that says so. The program xz writes the same bytes."

	self assert: (Xz compress: #[  ]) equals: '/Td6WFoAAATm1rRGAAAAABzfRCEftvN9AQAAAAAEWVo=' base64Decoded
]

{ #category : 'tests' }
XzEncoderTest >> testMemory [
	"The window is not larger than the block, so a small file needs little memory to be read."

	| text decoder |
	text := self inputs textOfSize: 5000.
	decoder := Xz decoderOnBytes: (Xz compress: text).
	decoder maximumMemory: 200000.
	self assert: decoder upToEnd equals: text.
	decoder := Xz decoderOnBytes: (Xz compress: (ByteArray new: 1000000)).
	decoder maximumMemory: 200000.
	self should: [ decoder upToEnd ] raise: CompressionLimitError
]

{ #category : 'tests' }
XzEncoderTest >> testMemoryOfSeveralStreams [
	"Streams with dictionaries of different sizes need no more memory together than the largest one alone. One and a half times its dictionary, and a little more, is always enough."

	| sizes packed |
	sizes := #( 262144 524288 1048576 ).
	packed := sizes collect: [ :size | Xz compress: (ByteArray new: size) ].
	#( 1 2 3 ) permutationsDo: [ :order |
			| decoder |
			decoder := Xz decoderOnBytes:
				           (ByteArray streamContents: [ :stream | order do: [ :each | stream nextPutAll: (packed at: each) ] ]).
			decoder maximumMemory: 1900000.
			self assert: (decoder skip: SmallInteger maxVal) equals: sizes sum ]
]

{ #category : 'tests' }
XzEncoderTest >> testNoiseIsStored [
	"Bytes that LZMA cannot make smaller take three bytes more for each 64 KB. After them, the rest is compressed again."

	| noise mixed |
	noise := self inputs noiseOfSize: 200000.
	Xz levels do: [ :level | self assert: (Xz compress: noise level: level) size < 200100 ].
	mixed := noise , (self inputs textOfSize: 100000) , noise.
	Xz levels do: [ :level |
			| packed |
			packed := Xz compress: mixed level: level.
			self assert: (Xz decompress: packed) equals: mixed.
			self assert: packed size < 480000 ]
]

{ #category : 'tests' }
XzEncoderTest >> testSeveralStreams [

	| text |
	text := self inputs textOfSize: 2000.
	self assert: (Xz decompress: (Xz compress: text) , (Xz compress: #[  ]) , (Xz compress: text level: 1)) equals: text , text
]
