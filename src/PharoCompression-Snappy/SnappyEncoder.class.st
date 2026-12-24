"
I write data as one Snappy block.

	Snappy compress: #[ 1 2 3 ]. ""#[ 3 8 1 2 3 ]""

A block begins with the size of the original, so I keep all bytes in `waiting` until the end. A `flush` writes nothing. For a long stream, use the framed format.
"
Class {
	#name : 'SnappyEncoder',
	#superclass : 'CompressionEncoder',
	#instVars : [
		'waiting'
	],
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'initialization' }
SnappyEncoder >> initialize [

	super initialize.
	waiting := CompressionOutput new
]

{ #category : 'options' }
SnappyEncoder >> level: anInteger [
	"There is only one."

	
]

{ #category : 'writing' }
SnappyEncoder >> write: aByteArray from: start to: end [

	waiting next: end - start + 1 putAll: aByteArray startingAt: start
]

{ #category : 'writing' }
SnappyEncoder >> writeEnd [

	waiting size > 16rFFFFFFFF ifTrue: [ self error: 'A Snappy block has at most 4294967295 bytes' ].
	(SnappyBlockWriter on: output) write: waiting buffer from: 1 to: waiting size.
	waiting := nil
]

{ #category : 'writing' }
SnappyEncoder >> writeWaiting [
	"The size of the original comes first, so nothing can be written before the end."

	
]
