"
I write the framed format of Snappy, in chunks of 65536 bytes with a checksum each.

	SnappyFramed compress: #[ 1 2 3 ].

A chunk that Snappy does not make at least an eighth smaller is written as it is, so that a reader can take it quickly.
"
Class {
	#name : 'SnappyFramedEncoder',
	#superclass : 'CompressionEncoder',
	#instVars : [
		'writer',
		'block',
		'waiting',
		'waitingSize'
	],
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'initialization' }
SnappyFramedEncoder >> initialize [

	super initialize.
	block := CompressionOutput new.
	writer := SnappyBlockWriter on: block.
	waiting := ByteArray new: 65536.
	waitingSize := 0.
	output nextPutAll: #[ 255 6 0 0 ].
	output nextPutAll: 'sNaPpY' asByteArray
]

{ #category : 'options' }
SnappyFramedEncoder >> level: anInteger [
	"There is only one."

	
]

{ #category : 'writing' }
SnappyFramedEncoder >> write: aByteArray from: start to: end [

	| next |
	next := start.
	[ next <= end ] whileTrue: [
			| size |
			size := waiting size - waitingSize min: end - next + 1.
			waiting
				replaceFrom: waitingSize + 1
				to: waitingSize + size
				with: aByteArray
				startingAt: next.
			waitingSize := waitingSize + size.
			next := next + size.
			waitingSize = waiting size ifTrue: [ self writeWaiting ] ]
]

{ #category : 'writing' }
SnappyFramedEncoder >> writeChunk: type with: aByteArray size: size checksum: checksum [

	output nextPutUint32: (size + 4 bitShift: 8) + type.
	output nextPutUint32: checksum.
	output next: size putAll: aByteArray startingAt: 1
]

{ #category : 'writing' }
SnappyFramedEncoder >> writeEnd [
	"The format has no end."

	
]

{ #category : 'writing' }
SnappyFramedEncoder >> writeWaiting [

	| checksum |
	waitingSize = 0 ifTrue: [ ^ self ].
	checksum := SnappyFramed checksumOf: waiting from: 1 to: waitingSize.
	block size: 0.
	writer write: waiting from: 1 to: waitingSize.
	block size < (waitingSize - (waitingSize // 8))
		ifTrue: [
				self
					writeChunk: 0
					with: block buffer
					size: block size
					checksum: checksum ]
		ifFalse: [
				self
					writeChunk: 1
					with: waiting
					size: waitingSize
					checksum: checksum ].
	waitingSize := 0
]
