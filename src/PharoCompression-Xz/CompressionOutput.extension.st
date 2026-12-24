Extension { #name : 'CompressionOutput' }

{ #category : '*PharoCompression-Xz' }
CompressionOutput >> nextPutXzNumber: anInteger [
	"Seven bits in each byte, the lowest first. The highest bit of a byte says that another one follows."

	| rest |
	rest := anInteger.
	[ rest >= 128 ] whileTrue: [
			self nextPut: (rest bitAnd: 127) + 128.
			rest := rest bitShift: -7 ].
	self nextPut: rest
]
