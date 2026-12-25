Class {
	#name : 'Bzip2PartsTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'private' }
Bzip2PartsTest >> does: aByteArray comeBefore: another [

	aByteArray
		with: (another first: (aByteArray size min: another size)) , (aByteArray allButFirst: (aByteArray size min: another size))
		do: [ :byte :otherByte | byte = otherByte ifFalse: [ ^ byte < otherByte ] ].
	^ aByteArray size < another size
]

{ #category : 'private' }
Bzip2PartsTest >> sortedEndsOf: aByteArray [
	"The slow way: compare the ends."

	^ (1 to: aByteArray size) asArray sort: [ :one :other |
		  self does: (aByteArray allButFirst: one - 1) comeBefore: (aByteArray allButFirst: other - 1) ]
]

{ #category : 'tests' }
Bzip2PartsTest >> testFastAndSlowReading [
	"With all bytes there, symbols are read fast. With pieces of one byte, bit by bit."

	| packed |
	packed := Bzip2 compress: ((CompressionTestInputs seed: 8) textOfSize: 20000).
	self assert: (Bzip2 readStreamOn: packed readStream pieceSize: 1) upToEnd equals: (Bzip2 decompress: packed)
]

{ #category : 'tests' }
Bzip2PartsTest >> testReadCode [

	| code reader |
	code := Bzip2ReadCode lengths: #( 2 1 3 12 ).
	self assert: code isPossible.
	self assert: (code symbolFor: 2r0 length: 1) equals: 1.
	self assert: (code symbolFor: 2r10 length: 2) equals: 0.
	self assert: (code symbolFor: 2r110 length: 3) equals: 2.
	self assert: (code symbolFor: 2r111 length: 3) equals: nil.
	self assert: (code symbolFor: 2r111000000000 length: 12) equals: 3.
	self assert: (code entryForBits: 2r11100000000000000000) equals: 3 * 32 + 12.
	reader := Bzip2BitReader on: (CompressionInput onBytes: #[ 2r11111111 255 255 ]).
	self should: [ reader nextSymbol: code ] raise: CompressionError
]

{ #category : 'tests' }
Bzip2PartsTest >> testShortTextsInAllOrders [
	"All texts of up to seven bytes with two values. Many of them are one piece again and again."

	0 to: 7 do: [ :size |
			0 to: (1 bitShift: size) - 1 do: [ :bits |
					| text |
					text := (1 to: size) collect: [ :each | bits bitAt: each ] as: ByteArray.
					self assert: (Bzip2 decompress: (Bzip2 compress: text)) equals: text ] ]
]

{ #category : 'tests' }
Bzip2PartsTest >> testSuffixSorter [

	| inputs |
	inputs := CompressionTestInputs seed: 7.
	1 to: 400 do: [ :each |
			| text |
			text := inputs noiseOfSize: (inputs next: 40) values: 1 + (inputs next: 4).
			self assert: (Bzip2SuffixSorter sort: text size: text size values: 256) asArray equals: (self sortedEndsOf: text) ]
]

{ #category : 'tests' }
Bzip2PartsTest >> testTooManyCodes [

	self deny: (Bzip2ReadCode lengths: #( 1 1 1 )) isPossible.
	self deny: (Bzip2ReadCode lengths: #( 1 2 2 20 )) isPossible.
	self assert: (Bzip2ReadCode lengths: #( 1 2 2 )) isPossible
]

{ #category : 'tests' }
Bzip2PartsTest >> testWriteCodeIsNotTooLong [
	"With these numbers, each code would be one bit longer than the one before."

	| frequencies lengths |
	frequencies := OrderedCollection with: 1 with: 1.
	40 timesRepeat: [ frequencies add: frequencies last + (frequencies at: frequencies size - 1) ].
	lengths := (Bzip2WriteCode frequencies: frequencies asArray) lengths.
	self assert: lengths max <= 17.
	self assert: (lengths inject: 0 into: [ :sum :length | sum + (1 / (1 bitShift: length)) ]) equals: 1
]
