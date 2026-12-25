"
I am what the index of an xz file says about one block: where it is in the file (`position`, `unpaddedSize`) and in the original (`start`, `originalSize`). Both places count from 0. `flags` tell its check.
"
Class {
	#name : 'XzBlock',
	#superclass : 'Object',
	#instVars : [
		'flags',
		'position',
		'unpaddedSize',
		'start',
		'originalSize'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzBlock class >> flags: aXzStreamFlags position: anInteger unpaddedSize: aSize originalSize: anotherSize [

	^ self new
		  setFlags: aXzStreamFlags
		  position: anInteger
		  unpaddedSize: aSize
		  originalSize: anotherSize
]

{ #category : 'accessing' }
XzBlock >> end [
	"The place after the last byte in the original."

	^ start + originalSize
]

{ #category : 'accessing' }
XzBlock >> flags [

	^ flags
]

{ #category : 'accessing' }
XzBlock >> moveBy: anInteger [
	"The place in the file is known only when the whole index is read."

	position := position + anInteger
]

{ #category : 'accessing' }
XzBlock >> originalSize [

	^ originalSize
]

{ #category : 'accessing' }
XzBlock >> paddedEnd [
	"The place in the file after the zeros that follow the block."

	^ position + (unpaddedSize + 3 bitAnd: -4)
]

{ #category : 'accessing' }
XzBlock >> position [

	^ position
]

{ #category : 'printing' }
XzBlock >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: unpaddedSize;
		nextPutAll: ' -> ';
		print: originalSize;
		nextPut: $)
]

{ #category : 'initialization' }
XzBlock >> setFlags: aXzStreamFlags position: anInteger unpaddedSize: aSize originalSize: anotherSize [

	flags := aXzStreamFlags.
	position := anInteger.
	unpaddedSize := aSize.
	originalSize := anotherSize
]

{ #category : 'accessing' }
XzBlock >> start [

	^ start
]

{ #category : 'accessing' }
XzBlock >> start: anInteger [

	start := anInteger
]

{ #category : 'accessing' }
XzBlock >> unpaddedSize [
	"What the block takes in the file, without the zeros after it."

	^ unpaddedSize
]
