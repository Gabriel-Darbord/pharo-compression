"
I write numbers bit by bit, the highest bit of each byte first.

	output := CompressionOutput new.
	(Bzip2BitWriter on: output)
		nextPutBits: 2r101 count: 3;
		fillByte.
	output contents. ""#[ 160 ]""

I keep fewer than eight bits, which wait for a whole byte.
"
Class {
	#name : 'Bzip2BitWriter',
	#superclass : 'Object',
	#instVars : [
		'output',
		'bits',
		'bitCount'
	],
	#category : 'PharoCompression-Bzip2-Writing',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
Bzip2BitWriter class >> on: aCompressionOutput [

	^ self new setOutput: aCompressionOutput
]

{ #category : 'writing' }
Bzip2BitWriter >> fillByte [
	"Write zeros up to the next whole byte."

	bitCount > 0 ifTrue: [ self nextPutBits: 0 count: 8 - bitCount ]
]

{ #category : 'writing' }
Bzip2BitWriter >> nextPutBits: anInteger count: count [
	"Write a number of at most 48 bits."

	bits := (bits bitShift: count) + anInteger.
	bitCount := bitCount + count.
	[ bitCount >= 8 ] whileTrue: [
			bitCount := bitCount - 8.
			output nextPut: (bits bitShift: 0 - bitCount).
			bits := bits bitAnd: (1 bitShift: bitCount) - 1 ]
]

{ #category : 'writing' }
Bzip2BitWriter >> nextPutSymbols: aWordArray from: start to: end code: anArray [
	"At most 50 symbols. The array has 32 times the code plus its length for each of them."

	| buffer size word count |
	output ensureRoom: 128.
	buffer := output buffer.
	size := output size.
	word := bits.
	count := bitCount.
	start to: end do: [ :place |
			| entry length |
			entry := anArray at: (aWordArray at: place) + 1.
			length := entry bitAnd: 31.
			word := (word bitShift: length) + (entry bitShift: -5).
			count := count + length.
			count >= 32 ifTrue: [
					| bytes |
					count := count - 32.
					bytes := word bitShift: 0 - count.
					word := word bitAnd: (1 bitShift: count) - 1.
					buffer at: size + 1 put: (bytes bitShift: -24).
					buffer at: size + 2 put: ((bytes bitShift: -16) bitAnd: 255).
					buffer at: size + 3 put: ((bytes bitShift: -8) bitAnd: 255).
					buffer at: size + 4 put: (bytes bitAnd: 255).
					size := size + 4 ] ].
	output size: size.
	bits := word.
	bitCount := count.
	self nextPutBits: 0 count: 0
]

{ #category : 'initialization' }
Bzip2BitWriter >> setOutput: aCompressionOutput [

	output := aCompressionOutput.
	bits := 0.
	bitCount := 0
]
