Class {
	#name : 'CompressionInputTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'tests' }
CompressionInputTest >> testBufferGrowsSeldom [
	"A decoder that needs everything at once must not copy it for each small piece. A buffer twice as large each time is enough."

	| input buffers |
	input := CompressionInput on: (ByteArray new: 10000 withAll: 7) readStream pieceSize: 1.
	buffers := IdentitySet new.
	[ input ensure: input available + 1 ] whileTrue: [ buffers add: input buffer ].
	self assert: input available equals: 10000.
	self assert: buffers size < 12.
	self assert: (input next: 10000) equals: (ByteArray new: 10000 withAll: 7)
]

{ #category : 'tests' }
CompressionInputTest >> testEarlyEnd [

	| input |
	input := CompressionInput onBytes: #[ 1 2 3 ].
	self should: [ input next: 4 ] raise: CompressionTruncatedError.
	self should: [ input nextByte ] raise: CompressionTruncatedError.
	self should: [ (CompressionInput onBytes: #[ 1 2 3 ]) nextUint32 ] raise: CompressionTruncatedError.
	self should: [ (CompressionInput onBytes: #[ 1 2 3 ]) skip: 4 ] raise: CompressionTruncatedError
]

{ #category : 'tests' }
CompressionInputTest >> testErrorKnowsThePlace [

	| input |
	input := CompressionInput on: #[ 1 2 3 4 5 ] readStream pieceSize: 2.
	input skip: 3.
	[ input signalError: 'Wrong' ]
		on: CompressionError
		do: [ :error |
				self assert: error position equals: 3.
				self assert: (error description includesSubstring: 'Wrong') ]
]

{ #category : 'tests' }
CompressionInputTest >> testPeek [

	| input |
	input := CompressionInput on: #[ 1 2 3 4 5 ] readStream pieceSize: 2.
	self assert: (input peek: 3) equals: #[ 1 2 3 ].
	self assert: input position equals: 0.
	self assert: (input next: 3) equals: #[ 1 2 3 ].
	self assert: (input peek: 9) equals: #[ 4 5 ]
]

{ #category : 'tests' }
CompressionInputTest >> testReadsNoMoreThanAPiece [
	"With pieces of one byte, the source stays exactly after what was read."

	| source input |
	source := #[ 1 2 3 4 5 6 7 8 ] readStream.
	input := CompressionInput on: source pieceSize: 1.
	self assert: input nextByte equals: 1.
	self assert: source position equals: 1.
	self assert: (input next: 2) equals: #[ 2 3 ].
	self assert: source position equals: 3.
	self assert: input nextUint32 equals: 16r07060504.
	self assert: input position equals: 7.
	self deny: input atEnd.
	self assert: input nextByte equals: 8.
	self assert: input atEnd
]
