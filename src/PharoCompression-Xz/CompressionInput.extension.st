Extension { #name : 'CompressionInput' }

{ #category : '*PharoCompression-Xz' }
CompressionInput >> nextXzNumber [
	"Seven bits in each byte, the lowest first. All bytes but the last have the highest bit set. There are at most nine bytes, and no more than needed."

	| byte value shift |
	byte := self nextByte.
	value := byte bitAnd: 127.
	shift := 0.
	[ byte >= 128 ] whileTrue: [
			shift := shift + 7.
			shift = 63 ifTrue: [ self signalError: 'A number has more than nine bytes' ].
			byte := self nextByte.
			byte = 0 ifTrue: [ self signalError: 'A number has more bytes than it needs' ].
			value := value + ((byte bitAnd: 127) bitShift: shift) ].
	^ value
]
