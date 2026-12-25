"
I remember the sizes of all blocks in a few bytes, to compare them with the index at the end. A file can have so many blocks that a list of their sizes needs much memory. I keep a SHA-256 of them instead.
"
Class {
	#name : 'XzIndexDigest',
	#superclass : 'Object',
	#instVars : [
		'count',
		'checksum',
		'record'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'adding' }
XzIndexDigest >> add: unpaddedSize with: originalSize [

	self put: unpaddedSize at: 0.
	self put: originalSize at: 8.
	checksum updateWith: record.
	count := count + 1
]

{ #category : 'accessing' }
XzIndexDigest >> bytes [

	^ checksum bytes
]

{ #category : 'accessing' }
XzIndexDigest >> count [

	^ count
]

{ #category : 'initialization' }
XzIndexDigest >> initialize [

	super initialize.
	count := 0.
	record := ByteArray new: 16.
	checksum := CompressionSha256 new
]

{ #category : 'testing' }
XzIndexDigest >> matches: anotherDigest [

	^ count = anotherDigest count and: [ self bytes = anotherDigest bytes ]
]

{ #category : 'adding' }
XzIndexDigest >> put: aSize at: offset [

	record uint32AtOffset: offset put: (aSize bitAnd: 16rFFFFFFFF).
	record uint32AtOffset: offset + 4 put: (aSize bitShift: -32)
]
