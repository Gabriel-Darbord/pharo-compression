"
I read the header of an xz block. It names the filters of the block and their options, and can have its two sizes. `packedSize` and `originalSize` are nil if they are not there.

`filters` has new filters in the order in which a reader applies them, without LZMA2, which must come first. Of LZMA2, I know the `dictionarySize`.

A header of a later version of the format, or with a filter that I do not know, signals a `CompressionUnsupportedError`.
"
Class {
	#name : 'XzBlockHeader',
	#superclass : 'Object',
	#instVars : [
		'size',
		'packedSize',
		'originalSize',
		'filters',
		'dictionarySize',
		'input'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzBlockHeader class >> readFrom: aCompressionInput [

	^ self new
		  readFrom: aCompressionInput;
		  yourself
]

{ #category : 'printing' }
XzBlockHeader >> description [
	"The filters in the order of the writer, for somebody who looks at the parts of a file."

	^ String streamContents: [ :stream |
			  filters reverseDo: [ :each | stream << each class filterName << ', ' ].
			  stream << 'LZMA2, dictionary: '.
			  stream print: dictionarySize.
			  packedSize ifNotNil: [ stream << ', the header has the size in the file' ].
			  originalSize ifNotNil: [ stream << ', the header has the size of the original' ] ]
]

{ #category : 'accessing' }
XzBlockHeader >> dictionarySize [

	^ dictionarySize
]

{ #category : 'reading' }
XzBlockHeader >> dictionarySizeFor: aByte [
	"2 or 3, times a power of two."

	^ aByte = 40
		  ifTrue: [ 16rFFFFFFFF ]
		  ifFalse: [ 2 + (aByte bitAnd: 1) bitShift: aByte // 2 + 11 ]
]

{ #category : 'accessing' }
XzBlockHeader >> filters [

	^ filters
]

{ #category : 'accessing' }
XzBlockHeader >> originalSize [

	^ originalSize
]

{ #category : 'accessing' }
XzBlockHeader >> packedSize [

	^ packedSize
]

{ #category : 'reading' }
XzBlockHeader >> readBytesFrom: aCompressionInput [
	"The first byte tells the size. The last four are a checksum. What is between them is read later, from an input of its own, so that it cannot go over the end."

	| bytes |
	size := aCompressionInput nextByte + 1 * 4.
	bytes := (ByteArray with: size // 4 - 1) , (aCompressionInput next: size - 1).
	input := CompressionInput onBytes: (bytes first: size - 4).
	(CompressionCrc32 new
		 updateWith: input buffer;
		 bytes) = (bytes last: 4) ifFalse: [ aCompressionInput signalError: 'The checksum of a block header is wrong' ]
]

{ #category : 'reading' }
XzBlockHeader >> readFilter [
	"The last filter of the writer is the first one of the reader."

	| id properties filterClass |
	id := input nextXzNumber.
	properties := input next: input nextXzNumber.
	id = 33 ifTrue: [ input signalUnsupported: 'LZMA2 is only possible as the last filter of a block' ].
	filterClass := (XzFilter classFor: id) ifNil: [ self signalUnknownFilter: id ].
	(filterClass acceptsProperties: properties) ifFalse: [ self signalOptionsOf: filterClass filterName ].
	filters addFirst: (filterClass withProperties: properties)
]

{ #category : 'reading' }
XzBlockHeader >> readFrom: aCompressionInput [

	| start |
	start := aCompressionInput position.
	self readBytesFrom: aCompressionInput.
	input startPosition: start.
	self readParts.
	input := nil
]

{ #category : 'reading' }
XzBlockHeader >> readLastFilter [

	| id properties |
	id := input nextXzNumber.
	properties := input next: input nextXzNumber.
	id = 33 ifFalse: [ self signalLastFilter: id ].
	(properties size = 1 and: [ properties first <= 40 ]) ifFalse: [ self signalOptionsOf: 'LZMA2' ].
	dictionarySize := self dictionarySizeFor: properties first
]

{ #category : 'reading' }
XzBlockHeader >> readPackedSize [

	packedSize := input nextXzNumber.
	packedSize = 0 ifTrue: [ input signalError: 'A block says that it has no data' ].
	packedSize + size + 64 >= (1 bitShift: 63) ifTrue: [ input signalError: 'A block says that it is too large' ]
]

{ #category : 'reading' }
XzBlockHeader >> readPadding [

	(input next: input available) do: [ :each |
			each = 0 ifFalse: [
				input signalUnsupported: 'A block header has something after its filters. It needs a later version of the format xz' ] ]
]

{ #category : 'reading' }
XzBlockHeader >> readParts [

	| kinds count |
	input skip: 1.
	kinds := input nextByte.
	(kinds bitAnd: 16r3C) = 0 ifFalse: [ input signalUnsupported: 'The block needs a later version of the format xz' ].
	(kinds bitAnd: 16r40) = 0 ifFalse: [ self readPackedSize ].
	(kinds bitAnd: 16r80) = 0 ifFalse: [ originalSize := input nextXzNumber ].
	filters := OrderedCollection new.
	count := kinds bitAnd: 3.
	count timesRepeat: [ self readFilter ].
	self readLastFilter.
	self readPadding
]

{ #category : 'errors' }
XzBlockHeader >> signalLastFilter: id [

	(XzFilter classFor: id) ifNil: [ self signalUnknownFilter: id ].
	input signalUnsupported: 'The last filter of a block must be LZMA2'
]

{ #category : 'errors' }
XzBlockHeader >> signalOptionsOf: aString [

	input signalUnsupported: ('The options of the filter {1} are not known' format: { aString })
]

{ #category : 'errors' }
XzBlockHeader >> signalUnknownFilter: id [

	input signalUnsupported: ('The filter with the number {1} is not known' format: { id })
]

{ #category : 'accessing' }
XzBlockHeader >> size [

	^ size
]
