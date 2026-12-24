"
I am a source of bytes that fails once, as a network can: when it comes to `place`, it signals an error, and the next time it goes on.

	(CompressionFailingSource on: #[ 1 2 3 ] failingAt: 2)
		readInto: (ByteArray new: 1) startingAt: 1 count: 1. ""1""
"
Class {
	#name : 'CompressionFailingSource',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'place'
	],
	#category : 'PharoCompression-Tests-Resources',
	#package : 'PharoCompression-Tests',
	#tag : 'Resources'
}

{ #category : 'instance creation' }
CompressionFailingSource class >> on: aByteArray failingAt: anInteger [

	^ self new setBytes: aByteArray failingAt: anInteger
]

{ #category : 'reading' }
CompressionFailingSource >> readInto: aCollection startingAt: start count: count [

	stream position >= place ifTrue: [
			place := SmallInteger maxVal.
			self error: 'The connection is lost' ].
	^ stream readInto: aCollection startingAt: start count: count
]

{ #category : 'initialization' }
CompressionFailingSource >> setBytes: aByteArray failingAt: anInteger [

	stream := aByteArray readStream.
	place := anInteger
]
