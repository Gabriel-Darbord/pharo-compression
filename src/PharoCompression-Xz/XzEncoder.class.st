"
I write an xz file of one stream. Its blocks do not know each other, so that a reader can begin with any of them. `blockSize:` changes how many bytes a block has: small blocks help to read parts of a file, and make it larger.

	encoder := Xz encoder.
	encoder blockSize: 1000000.
	encoder next: 5 putAll: 'hello' asByteArray startingAt: 1.
	encoder finish.
	(Xz decompress: encoder output contents) asString. ""'hello'""

I collect the bytes of a block and compress them when it is full. `flush` compresses those that are there, and the block goes on after them.
"
Class {
	#name : 'XzEncoder',
	#superclass : 'CompressionEncoder',
	#instVars : [
		'level',
		'blockSize',
		'flags',
		'block',
		'size',
		'written',
		'chunks',
		'checksum',
		'records',
		'windowSize',
		'packedSize'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'options' }
XzEncoder >> blockSize: anInteger [
	"The original bytes of a block. Choose it before the first byte. I need this much memory."

	anInteger < 1 ifTrue: [ self error: 'A block has at least one byte' ].
	blockSize := anInteger
]

{ #category : 'options' }
XzEncoder >> checkId: anInteger [
	"The kind of the check after each block: 0 none, 1 CRC32, 4 CRC64, 10 SHA-256. Choose it before the first byte."

	flags := XzStreamFlags checkId: anInteger.
	flags checksumClass ifNil: [ self error: 'There is no check with the number ' , anInteger printString ]
]

{ #category : 'private' }
XzEncoder >> checksumOf: aByteArray [

	^ CompressionCrc32 new
		  updateWith: aByteArray;
		  bytes
]

{ #category : 'private' }
XzEncoder >> chooseWindowFor: count finder: aClass [
	"A window larger than the block would only take memory, here and in the reader. What I have from the last block can serve again."

	| wanted |
	wanted := (1 bitShift: (count - 1) highBit) min: self largestWindow max: 4096.
	(wanted = windowSize and: [ chunks finder class = aClass ]) ifTrue: [ ^ self ].
	windowSize := wanted.
	chunks := Lzma2Writer
		          on: output
		          parserClass: self parserClass
		          finder: (aClass new windowSize: windowSize depth: self depth niceLength: 64)
]

{ #category : 'private' }
XzEncoder >> countPacked: aBlock [
	"Whoever uses me can empty the output between two messages, so its size alone does not tell how long the block is."

	| before |
	before := output size.
	aBlock value.
	packedSize := packedSize + output size - before
]

{ #category : 'private' }
XzEncoder >> depth [

	^ level = 1
		  ifTrue: [ 16 ]
		  ifFalse: [ 48 ]
]

{ #category : 'private' }
XzEncoder >> ensureRoom: count [

	size + count <= block size ifTrue: [ ^ self ].
	block := (ByteArray new: (size + count max: (block size * 2 min: blockSize)))
		         replaceFrom: 1
		         to: size
		         with: block
		         startingAt: 1;
		         yourself
]

{ #category : 'private' }
XzEncoder >> finderClass [

	^ level = 1
		  ifTrue: [ LzmaHashChains ]
		  ifFalse: [ LzmaBinaryTrees ]
]

{ #category : 'writing' }
XzEncoder >> finish [
	"The last block is known to be complete, so its window can be small."

	(isFinished not and: [ size > 0 ]) ifTrue: [ self writeBlock ].
	super finish
]

{ #category : 'initialization' }
XzEncoder >> initialize [

	super initialize.
	flags := XzStreamFlags checkId: 4.
	block := ByteArray new: 0.
	size := 0.
	written := 0.
	windowSize := 0
]

{ #category : 'private' }
XzEncoder >> largestWindow [

	^ level = 1
		  ifTrue: [ 1 bitShift: 20 ]
		  ifFalse: [ 1 bitShift: 23 ]
]

{ #category : 'options' }
XzEncoder >> level: anInteger [
	"Each level has a window: how far back a match can be. A block has three of them, so that most of its bytes have a full window before them."

	level := anInteger.
	self blockSize: self largestWindow * 3
]

{ #category : 'private' }
XzEncoder >> parserClass [

	^ level = 1
		  ifTrue: [ LzmaFastParser ]
		  ifFalse: [ LzmaBestParser ]
]

{ #category : 'private' }
XzEncoder >> startBlockOf: count finder: aClass [

	self chooseWindowFor: count finder: aClass.
	checksum := flags checksumClass new.
	packedSize := 0.
	self countPacked: [ self writeBlockHeader ].
	chunks startBlock
]

{ #category : 'writing' }
XzEncoder >> write: aByteArray from: start to: end [

	| next |
	next := start.
	[ next <= end ] whileTrue: [
			| count |
			count := end - next + 1 min: blockSize - size.
			self ensureRoom: count.
			block
				replaceFrom: size + 1
				to: size + count
				with: aByteArray
				startingAt: next.
			size := size + count.
			next := next + count.
			size = blockSize ifTrue: [ self writeBlock ] ]
]

{ #category : 'private' }
XzEncoder >> writeBlock [

	self writeHeader.
	checksum ifNil: [ self startBlockOf: size finder: self finderClass ].
	self writeChunks.
	self countPacked: [ chunks writeEnd ].
	output next: 4 - (packedSize \\ 4) \\ 4 putAll: #[ 0 0 0 ] startingAt: 1.
	output nextPutAll: checksum bytes.
	records add: packedSize + flags checkSize -> size.
	checksum := nil.
	size := 0.
	written := 0
]

{ #category : 'private' }
XzEncoder >> writeBlockHeader [
	"Twelve bytes: the size, no options, the filter 33 with one byte that tells the window, three zeros and a checksum."

	| bytes |
	bytes := ByteArray new: 8.
	bytes
		at: 1 put: 2;
		at: 3 put: 33;
		at: 4 put: 1;
		at: 5 put: windowSize highBit - 13 * 2.
	output
		nextPutAll: bytes;
		nextPutAll: (self checksumOf: bytes)
]

{ #category : 'private' }
XzEncoder >> writeChunks [

	checksum update: block from: written + 1 to: size.
	self countPacked: [ chunks write: block to: size ].
	written := size
]

{ #category : 'writing' }
XzEncoder >> writeEnd [

	self writeIndex
]

{ #category : 'private' }
XzEncoder >> writeHeader [
	"Once, before anything else."

	| flagBytes |
	records ifNotNil: [ ^ self ].
	records := OrderedCollection new.
	flagBytes := flags flagBytes.
	output
		nextPutAll: XzStreamFlags magic;
		nextPutAll: flagBytes;
		nextPutAll: (self checksumOf: flagBytes)
]

{ #category : 'private' }
XzEncoder >> writeIndex [
	"The sizes of all blocks, and the footer, which tells how long the index is."

	| index footer |
	index := CompressionOutput new.
	index
		nextPut: 0;
		nextPutXzNumber: records size.
	records do: [ :each |
			index
				nextPutXzNumber: each key;
				nextPutXzNumber: each value ].
	0 - index size \\ 4 timesRepeat: [ index nextPut: 0 ].
	output
		nextPutAll: index contents;
		nextPutAll: (self checksumOf: index contents).
	footer := CompressionOutput new.
	footer
		nextPutUint32: index size // 4;
		nextPutAll: flags flagBytes.
	output
		nextPutAll: (self checksumOf: footer contents);
		nextPutAll: footer contents;
		nextPutAll: #[ 89 90 ]
]

{ #category : 'writing' }
XzEncoder >> writeWaiting [
	"The block can go on after this. Its window must be large enough for all of it. The trees do not work with data that grows, so chains find the matches of this block."

	self writeHeader.
	size > written ifFalse: [ ^ self ].
	checksum ifNil: [ self startBlockOf: blockSize finder: LzmaHashChains ].
	self writeChunks
]
