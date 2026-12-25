"
I test what all formats have in common: both ways, in pieces, with limits, and with damaged data. Each format has a subclass of me.

A subclass answers its `format`. If the format cannot write, it also answers `packedSmall`, which are the bytes of `small` in its format.
"
Class {
	#name : 'CompressionFormatTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'testing' }
CompressionFormatTest class >> isAbstract [

	^ self == CompressionFormatTest
]

{ #category : 'asserting' }
CompressionFormatTest >> assertLimitIn: aBlock [

	self should: aBlock raise: CompressionLimitError
]

{ #category : 'accessing' }
CompressionFormatTest >> bitsThatHideData [
	"The bits of `packedSmall` that can make data disappear without an error, counted from 0. A good format has none."

	^ #(  )
]

{ #category : 'accessing' }
CompressionFormatTest >> canFlush [

	^ true
]

{ #category : 'accessing' }
CompressionFormatTest >> format [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
CompressionFormatTest >> hasChecksum [
	"Tell if the format finds each damaged byte."

	^ true
]

{ #category : 'accessing' }
CompressionFormatTest >> hasEnd [
	"Tell if the format says where its data ends."

	^ true
]

{ #category : 'accessing' }
CompressionFormatTest >> packedSmall [

	^ self format compress: self small
]

{ #category : 'accessing' }
CompressionFormatTest >> samples [

	| inputs |
	inputs := CompressionTestInputs seed: 95.
	^ {
		  #[  ].
		  #[ 0 ].
		  self small.
		  (ByteArray new: 100000).
		  (inputs textOfSize: 70000).
		  (inputs noiseOfSize: 66000).
		  (inputs noiseOfSize: 20000 values: 2).
		  (inputs runsOfSize: 30000).
		  (inputs codeOfSize: 30000).
		  ((inputs textOfSize: 5000) , (inputs noiseOfSize: 5000) , (inputs textOfSize: 5000)) }
]

{ #category : 'running' }
CompressionFormatTest >> skipUnlessItWrites [

	self format canWrite ifFalse: [ self skip ]
]

{ #category : 'accessing' }
CompressionFormatTest >> small [

	^ 'hello hello hello hello, wooooooooorld' asByteArray
]

{ #category : 'tests' }
CompressionFormatTest >> testBothWays [

	self skipUnlessItWrites.
	self format levels do: [ :level |
			self samples do: [ :original |
					| packed |
					packed := self format compress: original level: level.
					self assert: (self format decompress: packed) equals: original ] ]
]

{ #category : 'tests' }
CompressionFormatTest >> testErrorComesAgain [
	"Who goes on after an error must not take the rest for good data."

	| packed stream |
	packed := self packedSmall.
	stream := self format readStreamOn: (packed first: packed size // 2) readStream.
	3 timesRepeat: [ self should: [ stream upToEnd ] raise: CompressionError ].
	self should: [ stream next ] raise: CompressionError.
	self should: [ stream atEnd ] raise: CompressionError
]

{ #category : 'tests' }
CompressionFormatTest >> testEveryChangedBit [
	"Each change of one bit gives an error, or it changes nothing. Without a checksum, it can give other bytes, but not more than allowed."

	| packed |
	packed := self packedSmall.
	0 to: packed size * 8 - 1 do: [ :bit |
			| changed result |
			changed := packed copy.
			changed at: bit // 8 + 1 put: ((changed at: bit // 8 + 1) bitXor: (1 bitShift: bit \\ 8)).
			result := [ self format decompress: changed maximumSize: 1000 ]
				          on: CompressionError
				          do: [ nil ].
			result ifNotNil: [
					(self hasChecksum and: [ (self bitsThatHideData includes: bit) not ])
						ifTrue: [ self assert: result equals: self small ]
						ifFalse: [ self assert: result size <= 1000 ] ] ]
]

{ #category : 'tests' }
CompressionFormatTest >> testEveryEarlyEnd [

	| packed |
	self hasEnd ifFalse: [ ^ self skip ].
	packed := self packedSmall.
	0 to: packed size - 1 do: [ :size |
	self should: [ self format decompress: (packed first: size) ] raise: CompressionTruncatedError ]
]

{ #category : 'tests' }
CompressionFormatTest >> testFinish [

	| target stream size |
	self skipUnlessItWrites.
	target := WriteStream on: ByteArray new.
	stream := self format writeStreamOn: target.
	stream nextPutAll: self small.
	stream finish.
	size := target position.
	stream finish.
	self assert: target position equals: size.
	self
		should: [ stream nextPut: 1 ]
		raise: Error
		whoseDescriptionIncludes: 'nothing can follow'
		description: 'the end is written'.
	self assert: target position equals: size
]

{ #category : 'tests' }
CompressionFormatTest >> testFlush [
	"What was written before a flush can be read before the end is there."

	| target stream reader |
	self skipUnlessItWrites.
	self canFlush ifFalse: [ ^ self skip ].
	target := WriteStream on: ByteArray new.
	stream := self format writeStreamOn: target.
	stream nextPutAll: self small.
	stream flush.
	reader := self format readStreamOn: target contents readStream.
	self assert: (reader next: self small size) equals: self small.
	stream flush.
	stream nextPutAll: self small.
	stream finish.
	self assert: (self format decompress: target contents) equals: self small , self small
]

{ #category : 'tests' }
CompressionFormatTest >> testLevels [

	self skipUnlessItWrites.
	self assert: (self format levels includes: self format defaultLevel).
	self
		should: [ self format compress: #[  ] level: self format levels last + 1 ]
		raise: Error
		whoseDescriptionIncludes: 'has the levels'
		description: 'there is no such level'
]

{ #category : 'tests' }
CompressionFormatTest >> testMaximumSize [

	| size stream |
	size := self small size.
	self assert: (self format decompress: self packedSmall maximumSize: size) equals: self small.
	self assertLimitIn: [ self format decompress: self packedSmall maximumSize: size - 1 ].
	self assertLimitIn: [ self format decompress: self packedSmall maximumSize: 0 ].
	stream := self format readStreamOn: self packedSmall readStream.
	stream maximumSize: size - 1.
	self assertLimitIn: [ stream upToEnd ]
]

{ #category : 'tests' }
CompressionFormatTest >> testOtherBytesAfterTheEnd [

	| packed stream |
	self hasEnd ifFalse: [ ^ self skip ].
	packed := self packedSmall , 'other bytes' asByteArray.
	self should: [ self format decompress: packed ] raise: CompressionError.
	stream := self format readStreamOn: packed readStream.
	stream allowsTrailingData: true.
	self assert: stream upToEnd equals: self small
]

{ #category : 'tests' }
CompressionFormatTest >> testReadInPieces [

	self skipUnlessItWrites.
	#( 1 100 ) do: [ :pieceSize |
			self samples do: [ :original |
					| stream got |
					stream := self format readStreamOn: (self format compress: original) readStream pieceSize: pieceSize.
					got := ByteArray streamContents: [ :target | [ stream atEnd ] whileFalse: [ target nextPutAll: (stream next: 777) ] ].
					self assert: got equals: original ] ]
]

{ #category : 'tests' }
CompressionFormatTest >> testReadProtocol [

	| stream small |
	small := self small.
	stream := self format readStreamOn: self packedSmall readStream.
	self assert: stream isBinary.
	self assert: stream position equals: 0.
	self assert: stream peek equals: small first.
	self assert: stream next equals: small first.
	self assert: (stream next: 4) equals: (small copyFrom: 2 to: 5).
	stream skip: 3.
	self assert: stream position equals: 8.
	self assert: stream next equals: (small at: 9).
	self deny: stream atEnd.
	self assert: stream upToEnd equals: (small allButFirst: 9).
	self assert: stream atEnd.
	self assert: stream next equals: nil.
	self assert: stream peek equals: nil.
	self assert: (stream next: 3) equals: #[  ].
	self assert: stream upToEnd equals: #[  ].
	self assert: stream position equals: small size
]

{ #category : 'tests' }
CompressionFormatTest >> testWriteInPieces [

	self skipUnlessItWrites.
	#( 1 7 4096 ) do: [ :pieceSize |
			self samples do: [ :original |
					| target stream |
					target := WriteStream on: ByteArray new.
					stream := self format writeStreamOn: target level: self format levels first.
					1 to: original size by: pieceSize do: [ :start |
					stream next: (pieceSize min: original size - start + 1) putAll: original startingAt: start ].
					stream finish.
					self assert: (self format decompress: target contents) equals: original ] ]
]
