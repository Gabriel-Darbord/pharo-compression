"
I am what the header and the footer of an xz stream say: the kind of the check after each block. The footer also has the size of the index, so that a file can be read from its end.

	(XzStreamFlags readHeaderFrom: (CompressionInput onBytes: (Xz compress: #[ ]))) checkName. ""'CRC64'""
"
Class {
	#name : 'XzStreamFlags',
	#superclass : 'Object',
	#instVars : [
		'checkId',
		'indexSize'
	],
	#category : 'PharoCompression-Xz-Reading',
	#package : 'PharoCompression-Xz',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
XzStreamFlags class >> checkId: anInteger [

	^ self new setCheckId: anInteger
]

{ #category : 'accessing' }
XzStreamFlags class >> magic [
	"The first bytes of each xz stream."

	^ #[ 253 55 122 88 90 0 ]
]

{ #category : 'instance creation' }
XzStreamFlags class >> readFooterFrom: aCompressionInput [

	^ self new
		  readFooterFrom: aCompressionInput;
		  yourself
]

{ #category : 'instance creation' }
XzStreamFlags class >> readHeaderFrom: aCompressionInput [

	^ self new
		  readHeaderFrom: aCompressionInput;
		  yourself
]

{ #category : 'accessing' }
XzStreamFlags class >> size [
	"The header and the footer both have so many bytes."

	^ 12
]

{ #category : 'accessing' }
XzStreamFlags >> checkId [

	^ checkId
]

{ #category : 'accessing' }
XzStreamFlags >> checkName [

	^ self checksumClass ifNil: [ 'check ' , checkId printString ] ifNotNil: [ :class | class new name ]
]

{ #category : 'accessing' }
XzStreamFlags >> checkSize [
	"The format has sizes for all 16 numbers, also for those without a meaning yet."

	^ checkId = 0
		  ifTrue: [ 0 ]
		  ifFalse: [ 4 bitShift: checkId - 1 // 3 ]
]

{ #category : 'accessing' }
XzStreamFlags >> checksumClass [
	"Answer nil if this library does not know the check."

	checkId = 0 ifTrue: [ ^ CompressionNoChecksum ].
	checkId = 1 ifTrue: [ ^ CompressionCrc32 ].
	checkId = 4 ifTrue: [ ^ CompressionCrc64 ].
	checkId = 10 ifTrue: [ ^ CompressionSha256 ].
	^ nil
]

{ #category : 'reading' }
XzStreamFlags >> compareChecksumOf: bytes with: expected in: input [

	(CompressionCrc32 new
		 updateWith: bytes;
		 bytes) = expected ifFalse: [ input signalError: 'The checksum of the header or the footer is wrong' ]
]

{ #category : 'accessing' }
XzStreamFlags >> flagBytes [

	^ ByteArray with: 0 with: checkId
]

{ #category : 'comparing' }
XzStreamFlags >> hasSameCheckAs: otherFlags [

	^ checkId = otherFlags checkId
]

{ #category : 'accessing' }
XzStreamFlags >> indexSize [
	"Only a footer has it."

	^ indexSize
]

{ #category : 'accessing' }
XzStreamFlags >> newChecksumFor: input [

	| class |
	class := self checksumClass ifNil: [
			         input signalUnsupported:
				         ('The file has a check of kind {1}. Known are 0 (none), 1 (CRC32), 4 (CRC64) and 10 (SHA-256)' format: { checkId }) ].
	^ class new
]

{ #category : 'reading' }
XzStreamFlags >> readFooterFrom: input [

	| bytes |
	bytes := input next: 12.
	(bytes endsWith: #[ 89 90 ]) ifFalse: [ input signalError: 'The end of the footer is wrong' ].
	self compareChecksumOf: (bytes copyFrom: 5 to: 10) with: (bytes first: 4) in: input.
	self setFlags: (bytes copyFrom: 9 to: 10) from: input.
	indexSize := (bytes uint32AtOffset: 4) + 1 * 4
]

{ #category : 'reading' }
XzStreamFlags >> readHeaderFrom: input [

	| bytes |
	bytes := input next: 12.
	(bytes beginsWith: self class magic) ifFalse: [ input signalError: 'This is not the format xz' ].
	self compareChecksumOf: (bytes copyFrom: 7 to: 8) with: (bytes copyFrom: 9 to: 12) in: input.
	self setFlags: (bytes copyFrom: 7 to: 8) from: input
]

{ #category : 'initialization' }
XzStreamFlags >> setCheckId: anInteger [

	checkId := anInteger
]

{ #category : 'reading' }
XzStreamFlags >> setFlags: bytes from: input [

	(bytes first = 0 and: [ bytes second < 16 ]) ifFalse: [
		input signalUnsupported: 'The file needs a later version of the format xz' ].
	checkId := bytes second
]
