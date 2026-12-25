"
I read an archive of tar, one file after the other. I only read, and I write nothing to the disk.

	packed := 'QlpoOTFBWSZTWdwkkv0AAHbfgMoCQAF3gABAAIBrZ59ACAggAHQak8U0BoGJoNDagkoRpoAABoD7qA1CDKRCEOjXMOsZKgQxMOOYlkr2IfBoBEwIGVebUg+AJLLQ01QYPq1pKaS7OQ9EZkLyHlFX6i7PYxgH4u5IpwoSG4SSX6A=' base64Decoded.
	names := OrderedCollection new.
	(TarReader onCompressed: packed readStream) do: [ :entry | names add: entry name ].
	names asArray. ""#('hello.txt')""

`onCompressed:` finds the format from the first bytes. `on:` reads an archive that is not packed, or any stream that gives the bytes of one, such as a `GZipReadStream` for .tar.gz.

An entry gives its contents only while it is the last one that I read, because the archive is read once, from its beginning to its end. I go through all of it, so that the checksums of the packed file are compared.

I know the formats ustar, pax and GNU, with their long names and large files, and the first format of tar. For a file with holes, which GNU tar calls sparse, I give the name and the size, and an error instead of the contents.

`defaults` has what a header of pax says for all entries after it. After an error I cannot go on, and each later `next` signals it again.
"
Class {
	#name : 'TarReader',
	#superclass : 'Object',
	#instVars : [
		'input',
		'entry',
		'isEnded',
		'defaults',
		'failure'
	],
	#category : 'PharoCompression-Tar',
	#package : 'PharoCompression-Tar'
}

{ #category : 'accessing' }
TarReader class >> maximumExtensionSize [
	"The largest entry that only says more about the next one, such as its long name. It is kept in memory."

	^ 1048576
]

{ #category : 'instance creation' }
TarReader class >> on: aBinaryStream [
	"The stream gives the archive itself."

	^ self new setInput: (CompressionInput on: aBinaryStream)
]

{ #category : 'instance creation' }
TarReader class >> onCompressed: aBinaryStream [
	"The stream gives a packed archive, such as a file .tar.xz or .tar.bz2. The first bytes tell the format."

	^ self on: (CompressionReadStream on: aBinaryStream)
]

{ #category : 'reading' }
TarReader >> do: aBlock [
	"Give all entries that are left to the block, one after the other."

	| each |
	[ (each := self next) isNil ] whileFalse: [ aBlock value: each ]
]

{ #category : 'private' }
TarReader >> finish [
	"Read the rest, which is only filling. At its end, the packed file compares its checksums."

	isEnded := true.
	[ input atEnd ] whileFalse: [ input skip: input available ].
	^ nil
]

{ #category : 'initialization' }
TarReader >> initialize [

	super initialize.
	isEnded := false.
	defaults := Dictionary new
]

{ #category : 'private' }
TarReader >> leaveEntry [

	entry ifNil: [ ^ self ].
	entry leave.
	entry := nil.
	self skipPadding
]

{ #category : 'reading' }
TarReader >> next [
	"Answer the next entry, or nil at the end of the archive. The entry before it can no longer be read."

	failure ifNotNil: [ failure asUnsignaled signal ].
	^ [ self readNext ]
		  on: CompressionError
		  do: [ :error |
				  failure := error asUnsignaled.
				  error pass ]
]

{ #category : 'private' }
TarReader >> nextBlock [

	^ input next: TarHeader blockSize
]

{ #category : 'private' }
TarReader >> readData: aTarHeader [

	| size bytes |
	size := aTarHeader storedSize.
	size > self class maximumExtensionSize ifTrue: [
		input signalLimit: ('An entry that describes the next one has {1} bytes' format: { size }) ].
	bytes := input next: size.
	self skipPadding.
	^ bytes
]

{ #category : 'private' }
TarReader >> readExtension: aTarHeader into: aDictionary [
	"Answer false if this is an entry of its own."

	aTarHeader type
		caseOf: {
				([ $x ] -> [ aDictionary addAll: (self readRecords: aTarHeader) ]).
				([ $g ] -> [ defaults addAll: (self readRecords: aTarHeader) ]).
				([ $L ] -> [ aDictionary at: 'path' put: (self readLongName: aTarHeader) ]).
				([ $K ] -> [ aDictionary at: 'linkpath' put: (self readLongName: aTarHeader) ]) }
		otherwise: [ ^ false ].
	^ true
]

{ #category : 'private' }
TarReader >> readHeader [
	"Answer nil at the end. Some programs do not write the empty blocks that mark it."

	| header |
	input atEnd ifTrue: [ ^ self finish ].
	header := TarHeader block: self nextBlock position: input position.
	header isEmpty ifTrue: [ ^ self finish ].
	header hasRightChecksum ifFalse: [
			input signalError: (input position = TarHeader blockSize
					 ifTrue: [ 'This is not an archive of tar' ]
					 ifFalse: [ 'The checksum of a header is wrong' ]) ].
	^ header
]

{ #category : 'private' }
TarReader >> readLongName: aTarHeader [

	^ TarHeader textOf: ((self readData: aTarHeader) copyUpTo: 0)
]

{ #category : 'private' }
TarReader >> readNext [
	"Some entries only say more about the one after them."

	| extensions header |
	isEnded ifTrue: [ ^ nil ].
	self leaveEntry.
	extensions := Dictionary new.
	[ (header := self readHeader) isNotNil and: [ self readExtension: header into: extensions ] ] whileTrue.
	header ifNil: [
			extensions ifNotEmpty: [ input signalTruncated ].
			^ nil ].
	header extensions: (self withDefaults: extensions).
	header hasMoreHoles ifTrue: [ self skipHoles ].
	^ entry := TarEntry new
		           setHeader: header decoder: ((TarEntryDecoder on: input) left: header storedSize);
		           yourself
]

{ #category : 'private' }
TarReader >> readRecords: aTarHeader [
	"The format pax. A record is '17 path=a/b.txt' and a line feed, and it starts with its own size."

	| stream records |
	stream := (self readData: aTarHeader) readStream.
	records := Dictionary new.
	[ stream atEnd ] whileFalse: [
			| start digits size record |
			start := stream position.
			digits := (stream upTo: 32) asString.
			size := (digits size between: 1 and: 7) & (digits allSatisfy: [ :each | each between: $0 and: $9 ])
				        ifTrue: [ digits asInteger - digits size - 1 ]
				        ifFalse: [ 0 ].
			record := stream next: (size max: 0).
			(size > 2 and: [ stream position = (start + digits asInteger) and: [ record last = 10 and: [ record includes: 61 ] ] ])
				ifFalse: [ input signalError: 'A record of the format pax is wrong' ].
			records at: (TarHeader textOf: (record copyUpTo: 61)) put: (TarHeader textOf: ((record copyAfter: 61) allButLast: 1)) ].
	^ records
]

{ #category : 'initialization' }
TarReader >> setInput: aCompressionInput [

	input := aCompressionInput
]

{ #category : 'private' }
TarReader >> skipHoles [
	"Each block has the places of more holes, and tells if there is another one."

	[ (self nextBlock at: 505) = 0 ] whileFalse
]

{ #category : 'private' }
TarReader >> skipPadding [
	"Each header begins at a multiple of the size of a block."

	input skip: input position negated \\ TarHeader blockSize
]

{ #category : 'private' }
TarReader >> withDefaults: aDictionary [
	"An empty value takes back what was said before."

	^ defaults copy
		  addAll: aDictionary;
		  reject: [ :value | value isEmpty ]
]
