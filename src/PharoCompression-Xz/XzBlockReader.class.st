"
I read one block of an xz file after the other: the header, the compressed data, zeros up to a multiple of four bytes, and the check.

`start:` reads a header. Each `nextPiece` then puts some bytes of the original into `piece`, from `pieceStart` to `pieceEnd`. There can be none, if a filter needs more bytes first. After the last piece, the sizes and the check are compared, and `atEnd` is true. `unpaddedSize` and `originalSize` are then what the index of the file must have.
"
Class {
	#name : 'XzBlockReader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'chunks',
		'header',
		'checksum',
		'checkSize',
		'dataStart',
		'unpaddedSize',
		'originalSize',
		'atEnd',
		'piece',
		'pieceStart',
		'pieceEnd'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzBlockReader class >> on: aCompressionInput owner: aCompressionDecoder [
	"The owner knows how much memory I may have."

	^ self new setInput: aCompressionInput owner: aCompressionDecoder
]

{ #category : 'testing' }
XzBlockReader >> atEnd [

	^ atEnd
]

{ #category : 'reading' }
XzBlockReader >> compare: found with: expected [

	expected ifNil: [ ^ self ].
	(found = expected or: [ found < expected and: [ atEnd not ] ]) ifFalse: [
		input signalError: 'A block has another size than its header says' ]
]

{ #category : 'reading' }
XzBlockReader >> compareSizes [
	"What is too large is found before the end."

	self compare: input position - dataStart with: header packedSize.
	self compare: originalSize with: header originalSize
]

{ #category : 'accessing' }
XzBlockReader >> header [

	^ header
]

{ #category : 'reading' }
XzBlockReader >> nextPiece [
	"The filters get their last bytes when the chunks have ended."

	atEnd := chunks nextPiece not.
	piece := chunks lzma window.
	pieceStart := chunks lzma pieceStart.
	pieceEnd := atEnd
		            ifTrue: [ pieceStart - 1 ]
		            ifFalse: [ chunks lzma written ].
	header filters do: [ :each |
			each
				take: piece
				from: pieceStart
				to: pieceEnd
				isLast: atEnd.
			piece := each buffer.
			pieceStart := 1.
			pieceEnd := each limit ].
	checksum update: piece from: pieceStart to: pieceEnd.
	originalSize := originalSize + pieceEnd - pieceStart + 1.
	self compareSizes.
	atEnd ifTrue: [ self readEnd ]
]

{ #category : 'accessing' }
XzBlockReader >> originalSize [

	^ originalSize
]

{ #category : 'accessing' }
XzBlockReader >> piece [

	^ piece
]

{ #category : 'accessing' }
XzBlockReader >> pieceEnd [

	^ pieceEnd
]

{ #category : 'accessing' }
XzBlockReader >> pieceStart [

	^ pieceStart
]

{ #category : 'reading' }
XzBlockReader >> readEnd [

	unpaddedSize := header size + input position - dataStart + checkSize.
	(input next: dataStart - input position \\ 4) do: [ :each |
		each = 0 ifFalse: [ input signalError: 'There are other bytes than zeros after a block' ] ].
	(input next: checkSize) = checksum bytes ifFalse: [ input signalError: ('The {1} of a block is wrong' format: { checksum name }) ]
]

{ #category : 'initialization' }
XzBlockReader >> setInput: aCompressionInput owner: aCompressionDecoder [

	input := aCompressionInput.
	chunks := Lzma2Reader on: aCompressionInput owner: aCompressionDecoder.
	atEnd := true
]

{ #category : 'reading' }
XzBlockReader >> start: aXzStreamFlags [

	checksum := aXzStreamFlags newChecksumFor: input.
	checkSize := aXzStreamFlags checkSize.
	header := XzBlockHeader readFrom: input.
	chunks start: header dictionarySize.
	dataStart := input position.
	originalSize := 0.
	atEnd := false
]

{ #category : 'accessing' }
XzBlockReader >> unpaddedSize [

	^ unpaddedSize
]
