"
I read an xz file: one stream or several, with zeros between them or not. A stream has a header, blocks, an index with their sizes, and a footer.

	(XzDecoder on: (CompressionInput onBytes: (Xz compress: 'hello' asByteArray))) upToEnd asString. ""'hello'""

The check of a block comes at its end, so a stream over me gives the first bytes of a damaged block before the error.
"
Class {
	#name : 'XzDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'flags',
		'blockReader',
		'digest'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'decoding' }
XzDecoder >> decodeMore [

	flags ifNil: [ ^ self readHeader ].
	blockReader atEnd ifFalse: [ ^ self providePiece ].
	input need: 1.
	(input buffer at: input index + 1) = 0 ifTrue: [ ^ self readIndex ].
	self startPart: 'block' at: input position.
	blockReader start: flags.
	self describePart: [ blockReader header description ]
]

{ #category : 'reading' }
XzDecoder >> providePiece [

	blockReader nextPiece.
	blockReader atEnd ifTrue: [ digest add: blockReader unpaddedSize with: blockReader originalSize ].
	self provide: blockReader piece from: blockReader pieceStart to: blockReader pieceEnd
]

{ #category : 'reading' }
XzDecoder >> readBetweenStreams [
	"Zeros may follow, four at a time, and another stream. Look before taking a byte, because what follows may belong to somebody else."

	| next |
	self skipZeros.
	next := input peek: 6.
	next ifEmpty: [ ^ self finish ].
	(Xz matches: next) ifTrue: [ ^ self ].
	allowsTrailingData ifTrue: [ ^ self finish ].
	input signalError: 'There are other bytes after the end'
]

{ #category : 'reading' }
XzDecoder >> readHeader [

	self startPart: 'header' at: input position.
	flags := XzStreamFlags readHeaderFrom: input.
	self describePart: [ 'check: ' , flags checkName ].
	digest := XzIndexDigest new
]

{ #category : 'reading' }
XzDecoder >> readIndex [
	"The index and the footer must agree with what came before."

	| reader found footer |
	self startPart: 'index and footer' at: input position.
	reader := XzIndexReader on: input.
	found := XzIndexDigest new.
	reader readCount = digest count ifTrue: [
		reader recordsDo: [ :unpaddedSize :originalSize | found add: unpaddedSize with: originalSize ] ].
	(found matches: digest) ifFalse: [ input signalError: 'The index has other blocks than the file' ].
	self describePart: [ 'blocks: ' , digest count printString ].
	footer := XzStreamFlags readFooterFrom: input.
	footer indexSize = reader size ifFalse: [ input signalError: 'The footer has another size for the index' ].
	(footer hasSameCheckAs: flags) ifFalse: [ input signalError: 'The footer has another check than the header' ].
	flags := nil.
	self readBetweenStreams
]

{ #category : 'initialization' }
XzDecoder >> setInput: aCompressionInput [

	super setInput: aCompressionInput.
	blockReader := XzBlockReader on: aCompressionInput owner: self
]

{ #category : 'reading' }
XzDecoder >> skipZeros [

	(input peek: 4) = #[ 0 0 0 0 ] ifFalse: [ ^ self ].
	self startPart: 'padding' at: input position.
	[ (input peek: 4) = #[ 0 0 0 0 ] ] whileTrue: [ input skip: 4 ]
]
