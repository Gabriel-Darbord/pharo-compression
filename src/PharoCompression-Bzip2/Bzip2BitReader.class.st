"
I read numbers and symbols bit by bit, the highest bit of each byte first.

	reader := Bzip2BitReader on: (CompressionInput onBytes: #[ 2r10110000 ]).
	reader nextBits: 1. ""1""
	reader nextBits: 3. ""3""

I take a byte only when I need a bit of it. The lowest `bitCount` bits of `bits` are those that are left. Higher ones can be old.
"
Class {
	#name : 'Bzip2BitReader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'bits',
		'bitCount'
	],
	#category : 'PharoCompression-Bzip2-Reading',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
Bzip2BitReader class >> on: aCompressionInput [

	^ self new setInput: aCompressionInput
]

{ #category : 'accessing' }
Bzip2BitReader >> bitPosition [

	^ input position * 8 - bitCount
]

{ #category : 'accessing' }
Bzip2BitReader >> input [

	^ input
]

{ #category : 'reading' }
Bzip2BitReader >> nextBit [

	bitCount = 0 ifTrue: [
			bits := input nextByte.
			bitCount := 8 ].
	bitCount := bitCount - 1.
	^ (bits bitShift: 0 - bitCount) bitAnd: 1
]

{ #category : 'reading' }
Bzip2BitReader >> nextBits: count [
	"Read a number of at most 48 bits."

	bits := bits bitAnd: (1 bitShift: bitCount) - 1.
	[ bitCount < count ] whileTrue: [
			bits := (bits bitShift: 8) + input nextByte.
			bitCount := bitCount + 8 ].
	bitCount := bitCount - count.
	^ bits bitShift: 0 - bitCount
]

{ #category : 'reading' }
Bzip2BitReader >> nextSymbol: aReadCode [
	"Read bit by bit, so that no byte is taken that the code does not need."

	| code |
	code := 0.
	1 to: Bzip2ReadCode maximumLength do: [ :length |
			code := (code bitShift: 1) + self nextBit.
			(aReadCode symbolFor: code length: length) ifNotNil: [ :symbol | ^ symbol ] ].
	^ self signalNoCode
]

{ #category : 'reading' }
Bzip2BitReader >> nextSymbols: aReadCode upTo: lastSymbol into: anArray [
	"Fill the array, or stop after the last symbol. 50 symbols need at most 125 bytes, and the fast way takes up to 6 more before it gives them back. Near the end of what is there, go bit by bit rather than ask the source for bytes that nobody may need."

	input available < 136 ifFalse: [ ^ self quicklyNextSymbols: aReadCode upTo: lastSymbol into: anArray ].
	1 to: anArray size do: [ :place |
			| symbol |
			symbol := self nextSymbol: aReadCode.
			anArray at: place put: symbol.
			symbol = lastSymbol ifTrue: [ ^ self ] ]
]

{ #category : 'reading' }
Bzip2BitReader >> quicklyNextSymbols: aReadCode upTo: lastSymbol into: anArray [
	"Have at least 20 bits before each symbol, because no code is longer. Give the bytes back at the end that are not used."

	| buffer index word count table place symbol |
	buffer := input buffer.
	index := input index.
	word := bits bitAnd: (1 bitShift: bitCount) - 1.
	count := bitCount.
	table := aReadCode table.
	place := 0.
	symbol := -1.
	[ place < 50 and: [ symbol ~= lastSymbol ] ] whileTrue: [
			| entry |
			count < 20 ifTrue: [
					word := (word bitShift: 32) + ((buffer at: index + 1) bitShift: 24) + ((buffer at: index + 2) bitShift: 16)
					        + ((buffer at: index + 3) bitShift: 8) + (buffer at: index + 4).
					index := index + 4.
					count := count + 32 ].
			entry := table at: (word bitShift: 10 - count) + 1.
			entry = 0 ifTrue: [
					entry := aReadCode entryForBits: (word bitShift: 20 - count).
					entry = 0 ifTrue: [ self signalNoCode ] ].
			count := count - (entry bitAnd: 31).
			word := word bitAnd: (1 bitShift: count) - 1.
			symbol := entry bitShift: -5.
			place := place + 1.
			anArray at: place put: symbol ].
	input index: index - (count bitShift: -3).
	bitCount := count bitAnd: 7.
	bits := word bitShift: bitCount - count
]

{ #category : 'initialization' }
Bzip2BitReader >> setInput: aCompressionInput [

	input := aCompressionInput.
	self skipToByte
]

{ #category : 'errors' }
Bzip2BitReader >> signalNoCode [

	^ input signalError: 'The data has a Huffman code that does not exist'
]

{ #category : 'reading' }
Bzip2BitReader >> skipToByte [
	"Forget the bits that are left of the last byte."

	bits := 0.
	bitCount := 0
]
