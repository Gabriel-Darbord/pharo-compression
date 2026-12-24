"
I read a part of an xz file without the rest. I find the blocks through the index at the end of the file, and decompress only those that have a byte of the part.

	file := XzFile onBytes: (Xz compress: 'a file with many words' asByteArray).
	(file copyFrom: 8 to: 11) asString. ""'with'""

`copyFrom:to:` counts from 1, as a collection does. For a part that is too large for the memory, use `from:to:do:`.

I work on bytes, or on a binary stream that knows its size and can go to a position, such as the one of a file. A block is always decompressed from its beginning. So I help only if the file has many blocks: the program xz makes them with several threads or with `--block-size`, but its older versions write one block for all.

The check of a block is compared only if the part goes to its end.
"
Class {
	#name : 'XzFile',
	#superclass : 'Object',
	#instVars : [
		'source',
		'blocks',
		'maximumMemory'
	],
	#category : 'PharoCompression-Xz-Base',
	#package : 'PharoCompression-Xz',
	#tag : 'Base'
}

{ #category : 'instance creation' }
XzFile class >> on: aBinaryStream [
	"I go to other places in the stream, and do not close it."

	^ self new setSource: aBinaryStream
]

{ #category : 'instance creation' }
XzFile class >> onBytes: aByteArray [

	^ self on: aByteArray readStream
]

{ #category : 'accessing' }
XzFile >> blocks [

	^ blocks ifNil: [ blocks := self readBlocks ]
]

{ #category : 'reading' }
XzFile >> checkCount: anInteger in: input [
	"A block of the index becomes an object of about 100 bytes."

	anInteger * 100 > maximumMemory ifTrue: [
		input signalLimit: ('An index with {1} blocks needs too much memory' format: { anInteger }) ]
]

{ #category : 'reading' }
XzFile >> compare: footer withHeaderAt: position [

	| input |
	input := self inputAt: position.
	((XzStreamFlags readHeaderFrom: input) hasSameCheckAs: footer) ifFalse: [
		input signalError: 'The footer has another check than the header' ]
]

{ #category : 'copying' }
XzFile >> copyFrom: first to: last [

	^ ByteArray streamContents: [ :stream |
		  self from: first to: last do: [ :bytes :count | stream next: count putAll: bytes startingAt: 1 ] ]
]

{ #category : 'enumerating' }
XzFile >> from: first to: last do: aBlock [
	"Give the part in pieces: a byte array, and how many of its first bytes count. The next piece can come in the same array."

	last < first ifTrue: [ ^ self ].
	first < 1 ifTrue: [ self errorSubscriptBounds: first ].
	last > self size ifTrue: [ self errorSubscriptBounds: last ].
	self blocks do: [ :each |
			(each start < last and: [ each end >= first ]) ifTrue: [
					self
						read: each
						from: (first - 1 - each start max: 0)
						to: (last - each start min: each originalSize)
						do: aBlock ] ]
]

{ #category : 'initialization' }
XzFile >> initialize [

	super initialize.
	maximumMemory := CompressionDecoder defaultMaximumMemory
]

{ #category : 'private' }
XzFile >> inputAt: position [

	^ self inputAt: position pieceSize: 65536
]

{ #category : 'private' }
XzFile >> inputAt: position pieceSize: anInteger [

	source position: position.
	^ (CompressionInput on: source pieceSize: anInteger)
		  startPosition: position;
		  yourself
]

{ #category : 'accessing' }
XzFile >> maximumMemory: anInteger [
	"The number of bytes that I may need for my own work."

	maximumMemory := anInteger
]

{ #category : 'private' }
XzFile >> read: aXzBlock from: start to: end do: aBlock [
	"The places are in the block, and count from 0."

	| decoder buffer left |
	decoder := XzBlockDecoder on: (self inputAt: aXzBlock position) block: aXzBlock.
	decoder maximumMemory: maximumMemory.
	decoder skip: start.
	left := end - start.
	buffer := ByteArray new: (left min: 65536).
	[ left > 0 ] whileTrue: [
			| count |
			count := decoder readInto: buffer startingAt: 1 count: (left min: buffer size).
			aBlock value: buffer value: count.
			left := left - count ].
	end = aXzBlock originalSize ifTrue: [ decoder skip: 1 ]
]

{ #category : 'reading' }
XzFile >> readBlocks [
	"The streams of the file, from the last to the first."

	| result end |
	result := OrderedCollection new.
	end := source size.
	[
		end := self readStreamBefore: (self skipZerosBefore: end) into: result.
		end > 0 ] whileTrue.
	result inject: 0 into: [ :place :each |
			each start: place.
			each end ].
	^ result asArray
]

{ #category : 'reading' }
XzFile >> readIndexAt: position for: footer besides: count [
	"Answer the blocks. Their places count from the beginning of the stream. I have so many others already."

	| input reader found next |
	input := self inputAt: position.
	reader := XzIndexReader on: input.
	self checkCount: reader readCount + count in: input.
	found := OrderedCollection new.
	next := 12.
	reader recordsDo: [ :unpaddedSize :originalSize |
			found add: (XzBlock
					 flags: footer
					 position: next
					 unpaddedSize: unpaddedSize
					 originalSize: originalSize).
			next := found last paddedEnd ].
	reader size = footer indexSize ifFalse: [ input signalError: 'The footer has another size for the index' ].
	^ found
]

{ #category : 'reading' }
XzFile >> readStreamBefore: end into: aCollection [
	"Put the blocks of a stream before those that I have. Answer where the stream begins."

	| footer indexStart found begin |
	(end >= 32 and: [ end \\ 4 = 0 ]) ifFalse: [ (self inputAt: end) signalError: 'There is no whole xz stream before this place' ].
	footer := XzStreamFlags readFooterFrom: (self inputAt: end - 12 pieceSize: 12).
	indexStart := end - 12 - footer indexSize.
	indexStart < 12 ifTrue: [ (self inputAt: end) signalError: 'The footer has a wrong size for the index' ].
	found := self readIndexAt: indexStart for: footer besides: aCollection size.
	begin := indexStart - (found ifEmpty: [ 12 ] ifNotEmpty: [ found last paddedEnd ]).
	begin < 0 ifTrue: [ (self inputAt: indexStart) signalError: 'The blocks of the index are larger than the file' ].
	self compare: footer withHeaderAt: begin.
	found do: [ :each | each moveBy: begin ].
	aCollection addAllFirst: found.
	^ begin
]

{ #category : 'initialization' }
XzFile >> setSource: aBinaryStream [

	source := aBinaryStream
]

{ #category : 'accessing' }
XzFile >> size [
	"The size of the original."

	^ self blocks isEmpty
		  ifTrue: [ 0 ]
		  ifFalse: [ self blocks last end ]
]

{ #category : 'reading' }
XzFile >> skipZerosBefore: end [

	| place |
	place := end.
	[ place >= 4 and: [ ((self inputAt: place - 4 pieceSize: 4) next: 4) = #[ 0 0 0 0 ] ] ] whileTrue: [ place := place - 4 ].
	^ place
]
