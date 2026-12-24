"
I am the checksum of a bzip2 block. It is a CRC-32 like the one of gzip, but the highest bit goes first, so its values are others.

	(Bzip2Checksum new
		updateWith: '123456789' asByteArray;
		value) printStringHex. ""'FC891918'""
"
Class {
	#name : 'Bzip2Checksum',
	#superclass : 'CompressionChecksum',
	#instVars : [
		'register'
	],
	#classVars : [
		'Table'
	],
	#category : 'PharoCompression-Bzip2-Base',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Base'
}

{ #category : 'computing' }
Bzip2Checksum class >> combine: aChecksum with: aBlockChecksum [
	"The checksum at the end of a stream is made from those of the blocks."

	^ ((aChecksum bitShift: 1) bitAnd: 16rFFFFFFFF) + (aChecksum bitShift: -31) bitXor: aBlockChecksum
]

{ #category : 'class initialization' }
Bzip2Checksum class >> initialize [

	Table := (0 to: 255)
		         collect: [ :byte |
				         | value |
				         value := byte bitShift: 24.
				         8 timesRepeat: [
						         value := value >= 16r80000000
							                  ifTrue: [ ((value bitShift: 1) bitXor: 16r04C11DB7) bitAnd: 16rFFFFFFFF ]
							                  ifFalse: [ value bitShift: 1 ] ].
				         value ]
		         as: Array
]

{ #category : 'accessing' }
Bzip2Checksum class >> table [

	^ Table
]

{ #category : 'accessing' }
Bzip2Checksum >> bytes [
	"The highest first, as in the file."

	^ (0 to: 3) collect: [ :each | (self value bitShift: each - 3 * 8) bitAnd: 255 ] as: ByteArray
]

{ #category : 'initialization' }
Bzip2Checksum >> initialize [

	super initialize.
	register := 16rFFFFFFFF
]

{ #category : 'accessing' }
Bzip2Checksum >> name [

	^ 'CRC32 of bzip2'
]

{ #category : 'computing' }
Bzip2Checksum >> update: aByteArray from: start to: end [

	| crc table |
	crc := register.
	table := Table.
	start to: end do: [ :place |
		crc := ((crc bitAnd: 16rFFFFFF) bitShift: 8) bitXor: (table at: ((crc bitShift: -24) bitXor: (aByteArray at: place)) + 1) ].
	register := crc
]

{ #category : 'evaluating' }
Bzip2Checksum >> value [

	^ register bitXor: 16rFFFFFFFF
]
