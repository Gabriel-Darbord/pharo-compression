"
I collect the bytes that an encoder makes, until they go to a stream.

	CompressionOutput new
		nextPut: 1;
		nextPutUint32: 2;
		contents. ""#[ 1 2 0 0 0 ]""

An encoder that is in a hurry sends `ensureRoom:`, then writes into `buffer` itself after `size`, and tells me with `size:` how far it came.
"
Class {
	#name : 'CompressionOutput',
	#superclass : 'Object',
	#instVars : [
		'buffer',
		'size'
	],
	#category : 'PharoCompression-Core-Writing',
	#package : 'PharoCompression-Core',
	#tag : 'Writing'
}

{ #category : 'accessing' }
CompressionOutput >> buffer [

	^ buffer
]

{ #category : 'accessing' }
CompressionOutput >> contents [
	"Answer a copy of the bytes that I hold."

	^ buffer copyFrom: 1 to: size
]

{ #category : 'writing' }
CompressionOutput >> ensureRoom: count [
	"Have a buffer with place for so many more bytes."

	size + count <= buffer size ifTrue: [ ^ self ].
	buffer := (ByteArray new: (size + count max: buffer size * 2))
		          replaceFrom: 1
		          to: size
		          with: buffer
		          startingAt: 1;
		          yourself
]

{ #category : 'writing' }
CompressionOutput >> flushTo: aBinaryStream [
	"Give all bytes to the stream, and be empty."

	size = 0 ifTrue: [ ^ self ].
	aBinaryStream next: size putAll: buffer startingAt: 1.
	size := 0
]

{ #category : 'initialization' }
CompressionOutput >> initialize [

	super initialize.
	buffer := ByteArray new: 256.
	size := 0
]

{ #category : 'writing' }
CompressionOutput >> next: count putAll: aByteArray startingAt: start [

	self ensureRoom: count.
	buffer
		replaceFrom: size + 1
		to: size + count
		with: aByteArray
		startingAt: start.
	size := size + count
]

{ #category : 'writing' }
CompressionOutput >> nextPut: aByte [

	size < buffer size ifFalse: [ self ensureRoom: 1 ].
	buffer at: (size := size + 1) put: aByte
]

{ #category : 'writing' }
CompressionOutput >> nextPutAll: aByteArray [

	self next: aByteArray size putAll: aByteArray startingAt: 1
]

{ #category : 'writing' }
CompressionOutput >> nextPutUint32: anInteger [
	"Four bytes, the lowest first."

	0 to: 24 by: 8 do: [ :shift | self nextPut: ((anInteger bitShift: 0 - shift) bitAnd: 255) ]
]

{ #category : 'accessing' }
CompressionOutput >> size [

	^ size
]

{ #category : 'accessing' }
CompressionOutput >> size: anInteger [

	size := anInteger
]
