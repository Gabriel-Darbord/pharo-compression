"
I read one Snappy block. The [format](https://github.com/google/snappy/blob/main/format_description.txt) has the size of the original first, and then bytes to take as they are, and copies of bytes from before.

	reader := SnappyBlockReader on: (CompressionInput onBytes: #[ 3 8 1 2 3 ]).
	reader readSizeBefore: 5. ""3""
	(reader read: 3 before: 5) first: 3. ""#[ 1 2 3 ]""

A block says its size before its data. No element makes more than 64 bytes out of three, so I refuse a size that the data cannot reach, before I take memory for it.
"
Class {
	#name : 'SnappyBlockReader',
	#superclass : 'Object',
	#instVars : [
		'input'
	],
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'instance creation' }
SnappyBlockReader class >> on: aCompressionInput [

	^ self new setInput: aCompressionInput
]

{ #category : 'reading' }
SnappyBlockReader >> read: size before: end [
	"Answer an array that begins with the original, and has four more bytes, so that short copies can be done in steps of four bytes. The block ends at the index `end` of the input, whose buffer has all of it."

	| buffer index target written fast |
	buffer := input buffer.
	index := input index.
	target := ByteArray new: size + 4.
	written := 0.
	fast := end - 68.
	[ index < end ] whileTrue: [
			| tag length offset last |
			tag := buffer at: (index := index + 1).
			(tag bitAnd: 3) = 0
				ifTrue: [
						length := (tag bitShift: -2) + 1.
						length > 60 ifTrue: [
								| width |
								width := length - 60.
								index + width > end ifTrue: [ ^ self signalTruncatedAt: index ].
								length := 1.
								1 to: width do: [ :each | length := length + ((buffer at: index + each) bitShift: each - 1 * 8) ].
								index := index + width ].
						length > (end - index) ifTrue: [ ^ self signalTruncatedAt: index ].
						last := written + length.
						last > size ifTrue: [ ^ self signalTooLongAt: index ].
						(length <= 32 and: [ index < fast ])
							ifTrue: [
							0 to: length - 1 by: 4 do: [ :each | target uint32AtOffset: written + each put: (buffer uint32AtOffset: index + each) ] ]
							ifFalse: [
									target
										replaceFrom: written + 1
										to: last
										with: buffer
										startingAt: index + 1 ].
						index := index + length ]
				ifFalse: [
						index + (#( 1 2 4 ) at: (tag bitAnd: 3)) > end ifTrue: [ ^ self signalTruncatedAt: index ].
						(tag bitAnd: 3) = 1
							ifTrue: [
									length := ((tag bitShift: -2) bitAnd: 7) + 4.
									offset := ((tag bitShift: -5) bitShift: 8) + (buffer at: (index := index + 1)) ]
							ifFalse: [
									length := (tag bitShift: -2) + 1.
									offset := (buffer at: index + 1) + ((buffer at: index + 2) bitShift: 8).
									index := index + 2.
									(tag bitAnd: 3) = 3 ifTrue: [
											offset := offset + ((buffer at: index + 1) bitShift: 16) + ((buffer at: index + 2) bitShift: 24).
											index := index + 2 ] ].
						last := written + length.
						last > size ifTrue: [ ^ self signalTooLongAt: index ].
						(offset = 0 or: [ offset > written ]) ifTrue: [ ^ self signalOffset: offset at: index ].
						offset >= 4
							ifTrue: [
									| from |
									from := written - offset.
									0 to: length - 1 by: 4 do: [ :each | target uint32AtOffset: written + each put: (target uint32AtOffset: from + each) ] ]
							ifFalse: [ written + 1 to: last do: [ :place | target at: place put: (target at: place - offset) ] ] ].
			written := last ].
	input index: end.
	written = size ifFalse: [
			input signal: CompressionTruncatedError with: ('A Snappy block has {1} bytes and not {2}' format: {
						 written.
						 size }) ].
	^ target
]

{ #category : 'reading' }
SnappyBlockReader >> readSizeBefore: end [
	"Read how many bytes the original has. It has seven bits in each byte, the lowest first."

	| size shift byte |
	size := 0.
	shift := 0.
	[
		input index < end ifFalse: [ input signalTruncated ].
		byte := input nextByte.
		size := size + ((byte bitAnd: 127) bitShift: shift).
		shift := shift + 7.
		byte >= 128 and: [ shift < 35 ] ] whileTrue.
	(byte >= 128 or: [ size > 16rFFFFFFFF ]) ifTrue: [ input signalError: 'The size of a Snappy block has more than 32 bits' ].
	size > (end - input index * 64) ifTrue: [
		input signalError: ('A Snappy block says that it has {1} bytes, and its data is too short for that' format: { size }) ].
	^ size
]

{ #category : 'initialization' }
SnappyBlockReader >> setInput: aCompressionInput [

	input := aCompressionInput
]

{ #category : 'errors' }
SnappyBlockReader >> signalOffset: anInteger at: index [

	input index: index.
	input signalError: ('A copy in a Snappy block begins {1} bytes back, where nothing is' format: { anInteger })
]

{ #category : 'errors' }
SnappyBlockReader >> signalTooLongAt: index [

	input index: index.
	input signalError: 'A Snappy block has more bytes than it says'
]

{ #category : 'errors' }
SnappyBlockReader >> signalTruncatedAt: index [

	input index: index.
	input signalTruncated
]
