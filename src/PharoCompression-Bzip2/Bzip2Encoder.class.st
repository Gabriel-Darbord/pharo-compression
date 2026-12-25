"
I write a bzip2 file. The level, from 1 to 9, is the largest size of a block in 100 000 bytes. Larger blocks give smaller files and take more memory, here and in the reader.

A block can end only at the end of all data or when it is full. So `flush` ends the whole stream, and what follows begins a new one. Readers must know files of several streams, and those of bzip2 do.

I make runs shorter while I collect the bytes of a block: after four equal bytes, the next byte tells how many more of them there are.
"
Class {
	#name : 'Bzip2Encoder',
	#superclass : 'CompressionEncoder',
	#instVars : [
		'writer',
		'level',
		'block',
		'size',
		'limit',
		'previous',
		'runLength',
		'register',
		'checksum',
		'isStreamOpen',
		'isEmpty'
	],
	#category : 'PharoCompression-Bzip2-Writing',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Writing'
}

{ #category : 'writing' }
Bzip2Encoder >> collect: aByteArray from: start to: end [
	"Answer the place of the first byte that the block has no room for, or the one after the end."

	| crc table target last run written next |
	crc := register.
	table := Bzip2Checksum table.
	target := block.
	last := previous.
	run := runLength.
	written := size.
	next := start.
	[ next <= end and: [ written < limit or: [ run < 255 and: [ (aByteArray at: next) = last ] ] ] ] whileTrue: [
			| byte |
			byte := aByteArray at: next.
			next := next + 1.
			crc := ((crc bitAnd: 16rFFFFFF) bitShift: 8) bitXor: (table at: ((crc bitShift: -24) bitXor: byte) + 1).
			(byte = last and: [ run < 255 ])
				ifTrue: [
						run := run + 1.
						run > 4
							ifTrue: [ target at: written put: run - 4 ]
							ifFalse: [
									target at: (written := written + 1) put: byte.
									run = 4 ifTrue: [ target at: (written := written + 1) put: 0 ] ] ]
				ifFalse: [
						last := byte.
						run := 1.
						target at: (written := written + 1) put: byte ] ].
	register := crc.
	previous := last.
	runLength := run.
	size := written.
	^ next
]

{ #category : 'initialization' }
Bzip2Encoder >> initialize [

	super initialize.
	writer := Bzip2BitWriter on: output.
	size := 0.
	isStreamOpen := false.
	isEmpty := true
]

{ #category : 'options' }
Bzip2Encoder >> level: anInteger [
	"A run can make a block five bytes longer than the limit. Stay as far below the size of a block as bzip2 does."

	level := anInteger.
	limit := anInteger * 100000 - 19.
	block := ByteArray new: anInteger * 100000
]

{ #category : 'writing' }
Bzip2Encoder >> startBlock [

	size := 0.
	previous := -1.
	runLength := 0.
	register := 16rFFFFFFFF
]

{ #category : 'writing' }
Bzip2Encoder >> write: aByteArray from: start to: end [
	"Make runs shorter. `runLength` counts the equal bytes, and from the fourth on, the byte after them has the number of the others."

	| next |
	next := start.
	[ next <= end ] whileTrue: [
			isStreamOpen ifFalse: [ self writeStart ].
			next := self collect: aByteArray from: next to: end.
			next <= end ifTrue: [ self writeBlock ] ]
]

{ #category : 'writing' }
Bzip2Encoder >> writeBlock [

	| blockChecksum |
	blockChecksum := register bitXor: 16rFFFFFFFF.
	(Bzip2BlockWriter on: writer) write: block size: size checksum: blockChecksum.
	checksum := Bzip2Checksum combine: checksum with: blockChecksum.
	self startBlock
]

{ #category : 'writing' }
Bzip2Encoder >> writeEnd [
	"A file has at least one stream, which can be empty."

	isEmpty ifFalse: [ ^ self ].
	self writeStart.
	self writeWaiting
]

{ #category : 'writing' }
Bzip2Encoder >> writeStart [

	output nextPutAll: #[ 66 90 104 ].
	output nextPut: 48 + level.
	isStreamOpen := true.
	checksum := 0.
	self startBlock
]

{ #category : 'writing' }
Bzip2Encoder >> writeWaiting [
	"End the stream. The next byte begins another one."

	isStreamOpen ifFalse: [ ^ self ].
	size > 0 ifTrue: [ self writeBlock ].
	writer
		nextPutBits: 16r177245385090 count: 48;
		nextPutBits: checksum count: 32;
		fillByte.
	isStreamOpen := false.
	isEmpty := false
]
