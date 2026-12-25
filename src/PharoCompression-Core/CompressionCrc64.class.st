"
I am the checksum CRC-64 of ECMA-182, which the program xz uses by default.

	(CompressionCrc64 new
		updateWith: '123456789' asByteArray;
		value) printStringHex. ""'995DC9BBDF1939FA'""

A number of 64 bits is a slow one in Pharo, so I keep it in two halves of 32 bits.
"
Class {
	#name : 'CompressionCrc64',
	#superclass : 'CompressionChecksum',
	#instVars : [
		'low',
		'high'
	],
	#classVars : [
		'HighTable',
		'LowTable'
	],
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'class initialization' }
CompressionCrc64 class >> initialize [

	LowTable := Array new: 256.
	HighTable := Array new: 256.
	0 to: 255 do: [ :byte |
			| value |
			value := byte.
			8 timesRepeat: [
					value := value odd
						         ifTrue: [ (value bitShift: -1) bitXor: 16rC96C5795D7870F42 ]
						         ifFalse: [ value bitShift: -1 ] ].
			LowTable at: byte + 1 put: (value bitAnd: 16rFFFFFFFF).
			HighTable at: byte + 1 put: (value bitShift: -32) ]
]

{ #category : 'accessing' }
CompressionCrc64 >> bytes [

	| bytes |
	bytes := ByteArray new: 8.
	bytes
		uint32AtOffset: 0 put: (low bitXor: 16rFFFFFFFF);
		uint32AtOffset: 4 put: (high bitXor: 16rFFFFFFFF).
	^ bytes
]

{ #category : 'initialization' }
CompressionCrc64 >> initialize [

	super initialize.
	low := 16rFFFFFFFF.
	high := 16rFFFFFFFF
]

{ #category : 'accessing' }
CompressionCrc64 >> name [

	^ 'CRC64'
]

{ #category : 'computing' }
CompressionCrc64 >> update: aByteArray from: start to: end [

	| lower upper lowTable highTable |
	lower := low.
	upper := high.
	lowTable := LowTable.
	highTable := HighTable.
	start to: end do: [ :place |
			| entry |
			entry := ((lower bitXor: (aByteArray at: place)) bitAnd: 255) + 1.
			lower := (lower bitShift: -8) + ((upper bitAnd: 255) bitShift: 24) bitXor: (lowTable at: entry).
			upper := (upper bitShift: -8) bitXor: (highTable at: entry) ].
	low := lower.
	high := upper
]

{ #category : 'evaluating' }
CompressionCrc64 >> value [

	^ (high bitShift: 32) + low bitXor: 16rFFFFFFFFFFFFFFFF
]
