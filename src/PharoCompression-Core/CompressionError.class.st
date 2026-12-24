"
I say that compressed data is wrong, and where.

`position` is the number of bytes that the reader took before it saw the mistake. The byte that was damaged can be earlier.

	[ Snappy decompress: #[ 5 1 ] ]
		on: CompressionError
		do: [ :error | error position ]

My subclasses tell some cases apart: the data ends too early, it needs more than a limit allows, or it uses a part of a format that is not there.
"
Class {
	#name : 'CompressionError',
	#superclass : 'Error',
	#instVars : [
		'position'
	],
	#category : 'PharoCompression-Core-Errors',
	#package : 'PharoCompression-Core',
	#tag : 'Errors'
}

{ #category : 'signaling' }
CompressionError class >> signal: aString at: anInteger [

	^ self new
		  position: anInteger;
		  signal: aString
]

{ #category : 'signaling' }
CompressionError >> asUnsignaled [
	"Answer an error that says the same, and that does not hold the stack of the first one."

	^ self class new
		  position: position;
		  messageText: self messageText;
		  yourself
]

{ #category : 'accessing' }
CompressionError >> description [

	^ position ifNil: [ super description ] ifNotNil: [
			  '{1} (byte {2})' format: {
					  self messageText.
					  position } ]
]

{ #category : 'accessing' }
CompressionError >> position [
	"The number of bytes that the reader took before it saw the mistake, or nil if there is no such place."

	^ position
]

{ #category : 'accessing' }
CompressionError >> position: anInteger [

	position := anInteger
]
