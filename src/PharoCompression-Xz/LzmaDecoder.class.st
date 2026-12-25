"
I read a .lzma file. Its header has 13 bytes: the properties, the size of the dictionary, and the size of the original or -1 if the writer did not know it. In this case a mark in the data tells the end. If the size is known, the mark may be there too.

`left` is how many bytes are still to come, or nil if the size is not known.
"
Class {
	#name : 'LzmaDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'reader',
		'left'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'reading' }
LzmaDecoder >> countPiece [

	left ifNil: [ ^ self ].
	left := left - (reader written - reader pieceStart + 1).
	(reader isEnded and: [ left > 0 ]) ifTrue: [ input signalError: 'The data ends before the size that the header says' ]
]

{ #category : 'decoding' }
LzmaDecoder >> decodeMore [
	"The end is checked in a step of its own. An error in the step of a piece would come before the piece is read."

	reader isEnded ifNil: [ ^ self readHeader ].
	(reader isEnded or: [ left = 0 ]) ifTrue: [ ^ self readEnd ].
	reader startPiece.
	left
		ifNil: [ reader decodeStreamTo: (reader pieceEndFor: SmallInteger maxVal) end: SmallInteger maxVal ]
		ifNotNil: [ reader decodeStreamTo: (reader pieceEndFor: left) end: reader written + left ].
	self countPiece.
	self provide: reader window from: reader pieceStart to: reader written
]

{ #category : 'reading' }
LzmaDecoder >> readEnd [
	"All bytes are there. If the header told the size, the mark for the end can still come."

	(reader isEnded or: [ reader isAtNumberEnd ]) ifFalse: [ reader readEndMark ].
	reader finishStream.
	(allowsTrailingData or: [ input atEnd ]) ifFalse: [ input signalError: 'There are other bytes after the end' ].
	self finish
]

{ #category : 'reading' }
LzmaDecoder >> readHeader [

	| properties dictionarySize size |
	self startPart: 'header' at: input position.
	properties := input nextByte.
	properties < 225 ifFalse: [ input signalError: 'This is not the format lzma' ].
	dictionarySize := input nextUint32.
	size := input nextUint32 + (input nextUint32 bitShift: 32).
	left := size = 16rFFFFFFFFFFFFFFFF ifFalse: [ size ].
	self describePart: [
			'lc: {1}, lp: {2}, pb: {3}, dictionary: {4}, size: {5}' format: {
					(properties \\ 9).
					(properties // 9 \\ 5).
					(properties // 45).
					dictionarySize.
					(left ifNil: [ 'not known' ]) } ].
	self startPart: 'data' at: input position.
	reader setProperties: properties.
	reader resetDictionary: dictionarySize.
	reader resetState.
	reader startStream
]

{ #category : 'initialization' }
LzmaDecoder >> setInput: aCompressionInput [

	super setInput: aCompressionInput.
	reader := LzmaReader on: aCompressionInput owner: self
]
