"
I read the index at the end of an xz stream. It has two sizes for each block: how many bytes it takes in the file, without the zeros after it, and how many bytes its original has.

`readCount` answers how many blocks there are. `recordsDo:` then gives the sizes to a block with two arguments, and compares the checksum. `size` is then the size of the index.
"
Class {
	#name : 'XzIndexReader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'checksum',
		'count',
		'size',
		'start'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzIndexReader class >> on: aCompressionInput [

	^ self new setInput: aCompressionInput
]

{ #category : 'reading' }
XzIndexReader >> checked: aBlock [
	"The bytes that the block reads count for the checksum. There are at most nine, and an index always has more bytes after them."

	| before result |
	input ensure: 9.
	before := input index.
	result := aBlock value.
	checksum update: input buffer from: before + 1 to: input index.
	^ result
]

{ #category : 'reading' }
XzIndexReader >> nextNumber [

	^ self checked: [ input nextXzNumber ]
]

{ #category : 'reading' }
XzIndexReader >> readCount [
	"The index begins with a zero, where a block would have the size of its header."

	start := input position.
	(self checked: [ input nextByte ]) = 0 ifFalse: [ input signalError: 'There is no index where it should begin' ].
	count := self nextNumber.
	^ count
]

{ #category : 'reading' }
XzIndexReader >> readEnd [

	start - input position \\ 4 timesRepeat: [
		(self checked: [ input nextByte ]) = 0 ifFalse: [ input signalError: 'There are other bytes than zeros after the index' ] ].
	(input next: 4) = checksum bytes ifFalse: [ input signalError: 'The checksum of the index is wrong' ].
	size := input position - start
]

{ #category : 'reading' }
XzIndexReader >> recordsDo: aBlock [

	count timesRepeat: [
			| unpaddedSize |
			unpaddedSize := self nextNumber.
			unpaddedSize < 5 ifTrue: [ input signalError: 'The index has a block that is too small' ].
			aBlock value: unpaddedSize value: self nextNumber ].
	self readEnd
]

{ #category : 'initialization' }
XzIndexReader >> setInput: aCompressionInput [

	input := aCompressionInput.
	checksum := CompressionCrc32 new
]

{ #category : 'accessing' }
XzIndexReader >> size [

	^ size
]
