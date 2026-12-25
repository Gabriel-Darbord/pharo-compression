"
I am the checksum SHA-256 (FIPS 180-4), for bytes that come in pieces.

	(CompressionSha256 new
		updateWith: 'abc' asByteArray;
		bytes) hex. ""'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'""

The class `SHA256` of Pharo wants all bytes at once, or a stream that it can read to the end.
"
Class {
	#name : 'CompressionSha256',
	#superclass : 'CompressionChecksum',
	#instVars : [
		'state',
		'schedule',
		'waiting',
		'waitingSize',
		'total'
	],
	#classVars : [
		'Constants'
	],
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'private' }
CompressionSha256 class >> firstState [

	^ ((Integer primesUpTo: 20) first: 8) collect: [ :prime | self fractionOfRoot: 2 of: prime ] as: Array
]

{ #category : 'private' }
CompressionSha256 class >> fractionOfRoot: degree of: anInteger [
	"Answer 32 bits after the point, without any rounding."

	^ ((anInteger bitShift: 32 * degree) nthRootTruncated: degree) bitAnd: 16rFFFFFFFF
]

{ #category : 'class initialization' }
CompressionSha256 class >> initialize [
	"The first bits after the point of the cube roots of the first 64 prime numbers."

	Constants := ((Integer primesUpTo: 312) first: 64) collect: [ :prime | self fractionOfRoot: 3 of: prime ] as: Array
]

{ #category : 'accessing' }
CompressionSha256 >> bytes [
	"Fill the last block of a copy, so that more bytes can follow here."

	^ self copy finalBytes
]

{ #category : 'private' }
CompressionSha256 >> finalBytes [

	| tail bits bytes |
	bits := total * 8.
	tail := ByteArray new: 55 - total \\ 64 + 9.
	tail at: 1 put: 128.
	0 to: 7 do: [ :each | tail at: tail size - each put: ((bits bitShift: -8 * each) bitAnd: 255) ].
	self updateWith: tail.
	bytes := ByteArray new: 32.
	state withIndexDo: [ :word :index |
		0 to: 3 do: [ :each | bytes at: index * 4 - each put: ((word bitShift: -8 * each) bitAnd: 255) ] ].
	^ bytes
]

{ #category : 'initialization' }
CompressionSha256 >> initialize [

	super initialize.
	state := self class firstState.
	schedule := Array new: 64.
	waiting := ByteArray new: 64.
	waitingSize := 0.
	total := 0
]

{ #category : 'accessing' }
CompressionSha256 >> name [

	^ 'SHA-256'
]

{ #category : 'copying' }
CompressionSha256 >> postCopy [

	super postCopy.
	state := state copy.
	schedule := schedule copy.
	waiting := waiting copy
]

{ #category : 'computing' }
CompressionSha256 >> update: aByteArray from: start to: end [

	| next |
	total := total + end - start + 1.
	next := start.
	waitingSize > 0 ifTrue: [
			| taken |
			taken := 64 - waitingSize min: end - start + 1.
			waiting
				replaceFrom: waitingSize + 1
				to: waitingSize + taken
				with: aByteArray
				startingAt: start.
			waitingSize := waitingSize + taken.
			waitingSize < 64 ifTrue: [ ^ self ].
			self updateBlock: waiting after: 0.
			next := start + taken ].
	[ next + 63 <= end ] whileTrue: [
			self updateBlock: aByteArray after: next - 1.
			next := next + 64 ].
	waitingSize := end - next + 1.
	waiting
		replaceFrom: 1
		to: waitingSize
		with: aByteArray
		startingAt: next
]

{ #category : 'computing' }
CompressionSha256 >> updateBlock: aByteArray after: offset [
	"The names are those of the standard. A rotation takes its bits from a word that is there twice, so the high half has to be cut off at the end."

	| w k a b c d e f g h |
	w := schedule.
	k := Constants.
	1 to: 16 do: [ :t |
			| place |
			place := offset + (t * 4).
			w
				at: t
				put:
					((aByteArray at: place - 3) bitShift: 24) + ((aByteArray at: place - 2) bitShift: 16)
					+ ((aByteArray at: place - 1) bitShift: 8) + (aByteArray at: place) ].
	17 to: 64 do: [ :t |
			| x y |
			x := w at: t - 15.
			x := x + ((x bitAnd: 16r3FFFF) bitShift: 32).
			x := ((x bitShift: -7) bitXor: (x bitShift: -18)) bitXor: ((x bitAnd: 16rFFFFFFFF) bitShift: -3).
			y := w at: t - 2.
			y := y + ((y bitAnd: 16r7FFFF) bitShift: 32).
			y := ((y bitShift: -17) bitXor: (y bitShift: -19)) bitXor: ((y bitAnd: 16rFFFFFFFF) bitShift: -10).
			w at: t put: ((w at: t - 16) + (x bitAnd: 16rFFFFFFFF) + (w at: t - 7) + (y bitAnd: 16rFFFFFFFF) bitAnd: 16rFFFFFFFF) ].
	a := state at: 1.
	b := state at: 2.
	c := state at: 3.
	d := state at: 4.
	e := state at: 5.
	f := state at: 6.
	g := state at: 7.
	h := state at: 8.
	1 to: 64 do: [ :t |
			| x first second |
			x := e + ((e bitAnd: 16r1FFFFFF) bitShift: 32).
			first := h + ((((x bitShift: -6) bitXor: (x bitShift: -11)) bitXor: (x bitShift: -25)) bitAnd: 16rFFFFFFFF)
			         + (g bitXor: (e bitAnd: (f bitXor: g))) + (k at: t) + (w at: t).
			x := a + ((a bitAnd: 16r3FFFFF) bitShift: 32).
			second := ((((x bitShift: -2) bitXor: (x bitShift: -13)) bitXor: (x bitShift: -22)) bitAnd: 16rFFFFFFFF)
			          + ((a bitAnd: b) bitXor: (c bitAnd: (a bitXor: b))).
			h := g.
			g := f.
			f := e.
			e := d + first bitAnd: 16rFFFFFFFF.
			d := c.
			c := b.
			b := a.
			a := first + second bitAnd: 16rFFFFFFFF ].
	state at: 1 put: ((state at: 1) + a bitAnd: 16rFFFFFFFF).
	state at: 2 put: ((state at: 2) + b bitAnd: 16rFFFFFFFF).
	state at: 3 put: ((state at: 3) + c bitAnd: 16rFFFFFFFF).
	state at: 4 put: ((state at: 4) + d bitAnd: 16rFFFFFFFF).
	state at: 5 put: ((state at: 5) + e bitAnd: 16rFFFFFFFF).
	state at: 6 put: ((state at: 6) + f bitAnd: 16rFFFFFFFF).
	state at: 7 put: ((state at: 7) + g bitAnd: 16rFFFFFFFF).
	state at: 8 put: ((state at: 8) + h bitAnd: 16rFFFFFFFF)
]
