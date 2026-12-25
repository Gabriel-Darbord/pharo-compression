"
I write one Snappy block.

	output := CompressionOutput new.
	(SnappyBlockWriter on: output) write: #[ 7 7 7 7 7 7 7 7 7 7 ] from: 1 to: 10.
	output contents. ""#[ 10 0 7 21 1 ]""

I look for four bytes that were there before, among the last 65535 bytes. `places` has the last place for each hash of four bytes. When I find nothing for a while, I go on in larger and larger steps, so data without repeats costs little time. The reference implementation works in the same way.
"
Class {
	#name : 'SnappyBlockWriter',
	#superclass : 'Object',
	#instVars : [
		'output',
		'places'
	],
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'accessing' }
SnappyBlockWriter class >> largestSizeFor: anInteger [
	"No writer makes a larger block from so many bytes, unless it wastes space."

	^ 32 + anInteger + (anInteger // 6)
]

{ #category : 'instance creation' }
SnappyBlockWriter class >> on: aCompressionOutput [

	^ self new setOutput: aCompressionOutput
]

{ #category : 'initialization' }
SnappyBlockWriter >> setOutput: aCompressionOutput [

	output := aCompressionOutput.
	places := Array new: 16384
]

{ #category : 'writing' }
SnappyBlockWriter >> write: aByteArray from: start to: end [

	output ensureRoom: (self class largestSizeFor: end - start + 1).
	self writeSize: end - start + 1.
	output size: (self writeElementsOf: aByteArray from: start - 1 to: end)
]

{ #category : 'writing' }
SnappyBlockWriter >> writeCopyOf: size offset: offset in: buffer after: position [
	"A copy has at most 64 bytes. Do not leave less than four for the last one, because then the short form cannot be used. Answer the new end."

	| length place |
	length := size.
	place := position.
	[ length > 11 or: [ offset > 2047 and: [ length > 0 ] ] ] whileTrue: [
			| part |
			part := length >= 68
				        ifTrue: [ 64 ]
				        ifFalse: [
						        length > 64
							        ifTrue: [ 60 ]
							        ifFalse: [ length ] ].
			buffer at: place + 1 put: (part - 1 bitShift: 2) + 2.
			buffer at: place + 2 put: (offset bitAnd: 255).
			buffer at: place + 3 put: (offset bitShift: -8).
			place := place + 3.
			length := length - part ].
	length > 0 ifTrue: [
			buffer at: place + 1 put: ((offset bitShift: -8) bitShift: 5) + (length - 4 bitShift: 2) + 1.
			buffer at: place + 2 put: (offset bitAnd: 255).
			place := place + 2 ].
	^ place
]

{ #category : 'writing' }
SnappyBlockWriter >> writeElementsOf: bytes from: start to: end [
	"All places count from 0. Answer the new end of the output."

	| buffer written index literalStart table lastStart step |
	buffer := output buffer.
	written := output size.
	table := places.
	table atAllPut: -1.
	lastStart := end - 4.
	literalStart := start.
	index := start.
	step := 32.
	[ index <= lastStart ] whileTrue: [
			| word hash candidate |
			word := bytes uint32AtOffset: index.
			hash := ((word * 506832829 bitAnd: 16rFFFFFFFF) bitShift: -18) + 1.
			candidate := table at: hash.
			table at: hash put: index.
			(candidate >= 0 and: [ index - candidate < 65536 and: [ (bytes uint32AtOffset: candidate) = word ] ])
				ifTrue: [
						| from to |
						index > literalStart ifTrue: [
								written := self
									           writeLiteralOf: bytes
									           from: literalStart
									           to: index
									           in: buffer
									           after: written ].
						from := candidate + 4.
						to := index + 4.
						[ to <= lastStart and: [ (bytes uint32AtOffset: from) = (bytes uint32AtOffset: to) ] ] whileTrue: [
								from := from + 4.
								to := to + 4 ].
						[ to < end and: [ (bytes at: from + 1) = (bytes at: to + 1) ] ] whileTrue: [
								from := from + 1.
								to := to + 1 ].
						written := self
							           writeCopyOf: to - index
							           offset: index - candidate
							           in: buffer
							           after: written.
						index := to.
						literalStart := to.
						step := 32.
						to <= lastStart ifTrue: [
								word := bytes uint32AtOffset: to - 1.
								table at: ((word * 506832829 bitAnd: 16rFFFFFFFF) bitShift: -18) + 1 put: to - 1 ] ]
				ifFalse: [
						index := index + (step bitShift: -5).
						step := step + 1 ] ].
	literalStart < end ifTrue: [
			written := self
				           writeLiteralOf: bytes
				           from: literalStart
				           to: end
				           in: buffer
				           after: written ].
	^ written
]

{ #category : 'writing' }
SnappyBlockWriter >> writeLiteralOf: bytes from: start to: end in: buffer after: position [
	"Answer the new end."

	| length place |
	length := end - start - 1.
	place := position + 1.
	length < 60
		ifTrue: [ buffer at: place put: (length bitShift: 2) ]
		ifFalse: [
				| width |
				width := length highBit + 7 // 8.
				buffer at: place put: (59 + width bitShift: 2).
				0 to: width - 1 do: [ :each | buffer at: place + each + 1 put: ((length bitShift: -8 * each) bitAnd: 255) ].
				place := place + width ].
	buffer
		replaceFrom: place + 1
		to: place + length + 1
		with: bytes
		startingAt: start + 1.
	^ place + length + 1
]

{ #category : 'writing' }
SnappyBlockWriter >> writeSize: anInteger [

	| rest |
	rest := anInteger.
	[ rest > 127 ] whileTrue: [
			output nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	output nextPut: rest
]
