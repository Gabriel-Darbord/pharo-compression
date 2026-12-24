"
I am the checksum CRC-32, as in gzip, Ethernet and .xz files.

	(CompressionCrc32 valueOf: '123456789' asByteArray) printStringHex. ""'CBF43926'""

I take four bytes at a time, with four tables of 256 numbers. My subclass has other tables.
"
Class {
	#name : 'CompressionCrc32',
	#superclass : 'CompressionChecksum',
	#instVars : [
		'register',
		'tables'
	],
	#classInstVars : [
		'tables'
	],
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'private' }
CompressionCrc32 class >> makeTables [

	| numbers |
	numbers := Array new: 1024.
	0 to: 255 do: [ :byte |
			| value |
			value := byte.
			8 timesRepeat: [
					value := (value bitAnd: 1) = 1
						         ifTrue: [ (value bitShift: -1) bitXor: self polynomial ]
						         ifFalse: [ value bitShift: -1 ] ].
			numbers at: byte + 1 put: value ].
	257 to: 1024 do: [ :place |
			| shorter |
			shorter := numbers at: place - 256.
			numbers at: place put: ((shorter bitShift: -8) bitXor: (numbers at: (shorter bitAnd: 255) + 1)) ].
	^ numbers
]

{ #category : 'accessing' }
CompressionCrc32 class >> polynomial [
	"The lowest bit is for the highest power."

	^ 16rEDB88320
]

{ #category : 'accessing' }
CompressionCrc32 class >> tables [
	"The number at (n * 256 + b + 1) is the checksum of the byte b with n zeros after it."

	^ tables ifNil: [ tables := self makeTables ]
]

{ #category : 'computing' }
CompressionCrc32 class >> valueOf: aByteArray [

	^ self valueOf: aByteArray from: 1 to: aByteArray size
]

{ #category : 'computing' }
CompressionCrc32 class >> valueOf: aByteArray from: start to: end [

	^ self new
		  update: aByteArray from: start to: end;
		  value
]

{ #category : 'accessing' }
CompressionCrc32 >> bytes [

	| bytes |
	bytes := ByteArray new: 4.
	bytes uint32AtOffset: 0 put: self value.
	^ bytes
]

{ #category : 'initialization' }
CompressionCrc32 >> initialize [

	super initialize.
	register := 16rFFFFFFFF.
	tables := self class tables
]

{ #category : 'accessing' }
CompressionCrc32 >> name [

	^ 'CRC32'
]

{ #category : 'computing' }
CompressionCrc32 >> update: aByteArray from: start to: end [

	| crc numbers offset |
	crc := register.
	numbers := tables.
	offset := start - 1.
	[ offset + 4 <= end ] whileTrue: [
			crc := crc bitXor: (aByteArray uint32AtOffset: offset).
			crc := (((numbers at: (crc bitAnd: 255) + 769) bitXor: (numbers at: ((crc bitShift: -8) bitAnd: 255) + 513)) bitXor:
				        (numbers at: ((crc bitShift: -16) bitAnd: 255) + 257)) bitXor: (numbers at: (crc bitShift: -24) + 1).
			offset := offset + 4 ].
	offset + 1 to: end do: [ :place |
	crc := (crc bitShift: -8) bitXor: (numbers at: ((crc bitXor: (aByteArray at: place)) bitAnd: 255) + 1) ].
	register := crc
]

{ #category : 'evaluating' }
CompressionCrc32 >> value [

	^ register bitXor: 16rFFFFFFFF
]
