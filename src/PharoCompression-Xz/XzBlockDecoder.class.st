"
I read one block of an xz file, for an `XzFile`. My input begins at the block, and I end after it. The sizes of the block must be those of the index.
"
Class {
	#name : 'XzBlockDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'block',
		'reader'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzBlockDecoder class >> on: aCompressionInput block: aXzBlock [

	^ (self on: aCompressionInput)
		  setBlock: aXzBlock;
		  yourself
]

{ #category : 'decoding' }
XzBlockDecoder >> decodeMore [

	reader ifNil: [
			reader := XzBlockReader on: input owner: self.
			reader start: block flags ].
	reader nextPiece.
	self provide: reader piece from: reader pieceStart to: reader pieceEnd.
	reader atEnd ifFalse: [ ^ self ].
	(reader unpaddedSize = block unpaddedSize and: [ reader originalSize = block originalSize ]) ifFalse: [
		input signalError: 'A block has other sizes than the index says' ].
	self finish
]

{ #category : 'initialization' }
XzBlockDecoder >> setBlock: aXzBlock [

	block := aXzBlock
]
