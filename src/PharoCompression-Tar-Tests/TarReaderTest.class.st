"
I test the reader of tar. The module `tarfile` of Python 3.15 wrote my packed archives. My other archives are made here, header by header.
"
Class {
	#name : 'TarReaderTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tar-Tests',
	#package : 'PharoCompression-Tar-Tests'
}

{ #category : 'helpers' }
TarReaderTest >> assertEntriesOf: aByteArray named: aString link: aLinkTarget [
	"The three archives of Python have the same entries, but not each name fits into the format ustar."

	| entries |
	entries := OrderedCollection new.
	(TarReader onCompressed: aByteArray readStream) do: [ :entry |
			self assert: entry userName equals: 'anna'.
			self assert: entry groupName equals: 'staff'.
			entries add: {
					entry name.
					entry kind.
					entry size.
					entry permissions.
					entry linkTarget.
					entry contents } ].
	self assert: entries asArray equals: {
			{
				'docs/'.
				#directory.
				0.
				8r755.
				''.
				#[  ] }.
			{
				'docs/a.txt'.
				#file.
				15.
				8r644.
				''.
				('The first file' asByteArray copyWith: 10) }.
			{
				'docs/empty'.
				#file.
				0.
				8r644.
				''.
				#[  ] }.
			{
				self longName.
				#file.
				512.
				8r644.
				''.
				(ByteArray new: 512 withAll: $x asInteger) }.
			{
				aString.
				#file.
				513.
				8r644.
				''.
				(ByteArray new: 513 withAll: $y asInteger) }.
			{
				'link'.
				#symbolicLink.
				0.
				8r644.
				aLinkTarget.
				#[  ] }.
			{
				'hard'.
				#hardLink.
				0.
				8r644.
				'docs/a.txt'.
				#[  ] } }
]

{ #category : 'helpers' }
TarReaderTest >> block: aString type: aCharacter size: anInteger [
	"A header in the format ustar."

	^ self
		  block: aString
		  type: aCharacter
		  size: anInteger
		  with: [ :block |  ]
]

{ #category : 'helpers' }
TarReaderTest >> block: aString type: aCharacter size: anInteger with: aBlock [
	"The block can change the header before its checksum is made."

	| block sum |
	block := ByteArray new: 512.
	self put: aString in: block at: 1.
	self put: '0000644' in: block at: 101.
	self put: ((anInteger printStringBase: 8) padLeftTo: 11 with: $0) in: block at: 125.
	self put: '14524441100' in: block at: 137.
	self put: '        ' in: block at: 149.
	block at: 157 put: aCharacter codePoint.
	self put: 'ustar' in: block at: 258.
	self put: '00' in: block at: 264.
	aBlock value: block.
	sum := block inject: 0 into: [ :total :each | total + each ].
	self put: ((sum printStringBase: 8) padLeftTo: 6 with: $0) in: block at: 149.
	block at: 155 put: 0.
	^ block
]

{ #category : 'helpers' }
TarReaderTest >> entriesOf: aByteArray [
	"Answer the name and the contents of each entry."

	| entries |
	entries := OrderedCollection new.
	(TarReader on: aByteArray readStream) do: [ :entry | entries add: entry name -> entry contents asString ].
	^ entries asArray
]

{ #category : 'helpers' }
TarReaderTest >> extension: aCharacter with: aCollection [
	"An entry of pax. Each record starts with its own size, which counts its digits, too."

	| text |
	text := String streamContents: [ :stream |
			        aCollection do: [ :each |
					        | size |
					        size := each size + 4.
					        size > 99 ifTrue: [ size := size + 1 ].
					        stream
						        nextPutAll: (size < 10
								         ifTrue: [ '0' , size asString ]
								         ifFalse: [ size asString ]);
						        space;
						        nextPutAll: each;
						        lf ] ].
	^ (self block: 'x' type: aCharacter size: text size) , (self filled: text asByteArray)
]

{ #category : 'helpers' }
TarReaderTest >> filled: aByteArray [

	^ aByteArray , (ByteArray new: aByteArray size negated \\ 512)
]

{ #category : 'accessing' }
TarReaderTest >> germanName [
	"A name with two letters that are not in ASCII."

	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: 'docs/Gr';
				  nextPut: (Character value: 252);
				  nextPut: (Character value: 223);
				  nextPutAll: 'e.txt' ]
]

{ #category : 'accessing' }
TarReaderTest >> longName [
	"More than 200 characters, in two parts, because ustar has no room for it in one."

	^ String streamContents: [ :stream |
			  stream nextPutAll: 'docs/'.
			  25 timesRepeat: [ stream nextPutAll: 'long-' ].
			  stream nextPut: $/.
			  12 timesRepeat: [ stream nextPutAll: 'long-' ].
			  stream nextPutAll: 'name.txt' ]
]

{ #category : 'accessing' }
TarReaderTest >> packedGnu [

	^ '/Td6WFoAAATm1rRGAgAhARwAAAAQz1jM4Cf/ASNdADIbyI500Y+BQ+69ycpJxo/f0/CG8bjdt5nE5PIMpORzhJbdt7upMRF+LHgWCyGCpCOX+2QqjGrYJUU6OqqmjsgNM2DkW/6gkaScdHZo4qW4ngnIVA5Ny/HN8TfYZ+CqtRETsJWgRLHzp3ecPMZSXvcrnwrD7mIlxfNVoOSQxPWmLMbSGU1m5FxRhoUCM8Vi6tk4dcDFIfgXl9tXQAtGHxFKlWSaKilk+oiB7YQFvhSNAUQhDHKXgNiHgVjD8FFlGgoI1hGIVqPzEAwdRIn1/10S3nJcYLL18g+viJKGG5+ENoboarhQZ027X/zJd517dO/ObNqnmv9c0OErAoySyyE33qAxIXsNdju7e/hx34eQpy3g7ID8+ItH7kFg8G4iN+QKAAAAS/PB1YcbcPYAAb8CgFAAAJa+7NOxxGf7AgAAAAAEWVo='
		  base64Decoded
]

{ #category : 'accessing' }
TarReaderTest >> packedPax [

	^ '/Td6WFoAAATm1rRGAgAhARwAAAAQz1jM4Cf/AVpdADIbyI500Y+BQ+69ycpJxo/f0/CG8bjdt5nE5PIMpORz3CS/bV6hFeh1dtSyZa+csw8evd6uJPlgrZlXZyo1x6psU55NvK/oN385HfvWcCLexW/QNrO8y214lLmGA8+Y16LhK2llXm3siq7/9/ifLwgb0BqWXXmKQOLVEDKuq3VgxITNWxr11sbeogy4aHbWgddLqETJu0s3Oad7VaIgUyQ2+alSJ+4McFACTCGrFPXk3wk6uAO3Oqp+no4wePp+KM+f/QTaSClZd5zJwxPyfqe3FPybS3jMjHKv7XcqrJiTDL5P+KYgxWmPgf0SwHGU56A1wStCBW8DlTqKH/dHtMOLh2cxW8OA2XG4TNpf+JmoIhZ79NcFdy5R1vhihTuA6XCbJAybS90kxmhKTQO5a2Z9kRdEFcCXUMaGYk0bkI7f1laWQFtABw8VGiG6ariGtbARqLhFkb4QNAAAAADZeckypcSKxwAB9gKAUAAAMuW7+7HEZ/sCAAAAAARZWg=='
		  base64Decoded
]

{ #category : 'accessing' }
TarReaderTest >> packedUstar [

	^ '/Td6WFoAAATm1rRGAgAhARwAAAAQz1jM4Cf/AO5dADIbyI500Y+BQ+69ycpJxo/f0/CG8bjdt5nE5PIMpORz3CS/bV6hFeh1dtSyZa+csw8evd6uJPlgrZlXZyo1x6psU55NvK/oN385HfvWcCLexW/QNrO8y214lLmGA8+Y16LhK2llXm3siq7/9/ifLwgb0BqWXXmKQXypiCDCjgnthu4woMFkx9Gojw+mbBE7bHlbgijkLLd/Rip5ej79fQmG/qaS5IWZ4fiNZP9M4j8Tfk45xBucqhg2uvAMDC9EgpZfY9oSk4aW+l/ykSdjNniECZsM0C30OJN5EK0KqgVOZOT3tVl0blp/cou2UgAAAABlH1Oc4RuhTgABigKAUAAAiChbh7HEZ/sCAAAAAARZWg=='
		  base64Decoded
]

{ #category : 'helpers' }
TarReaderTest >> put: aString in: aByteArray at: start [

	aByteArray
		replaceFrom: start
		to: start + aString size - 1
		with: aString asByteArray
		startingAt: 1
]

{ #category : 'tests' }
TarReaderTest >> testCompressedFileInAnArchive [
	"The stream of an entry is a source like any other. Closing it does not close the archive."

	| packed archive entry stream |
	packed := Xz compress: 'inside' asByteArray.
	archive := (self block: 'a.xz' type: $0 size: packed size) , (self filled: packed).
	entry := (TarReader on: archive readStream) next.
	stream := Xz readStreamOn: entry readStream.
	self assert: stream upToEnd asString equals: 'inside'.
	stream close.
	self assert: entry contents equals: #[  ]
]

{ #category : 'tests' }
TarReaderTest >> testCutArchive [

	| archive |
	archive := (self block: 'a' type: $0 size: 3) , (self filled: 'one' asByteArray).
	#( 1 511 513 1000 1023 ) do: [ :size | self should: [ self entriesOf: (archive first: size) ] raise: CompressionTruncatedError ].
	self should: [ self entriesOf: (self extension: $x with: #( 'path=a' )) ] raise: CompressionTruncatedError
]

{ #category : 'tests' }
TarReaderTest >> testDamageAtTheEndOfThePackedFile [
	"The archive is complete before the last checksum of xz comes."

	| packed |
	packed := self packedUstar.
	packed at: packed size - 40 put: (packed at: packed size - 40) + 1.
	self should: [ (TarReader onCompressed: packed readStream) do: [ :entry | entry size ] ] raise: CompressionError
]

{ #category : 'tests' }
TarReaderTest >> testDamagedHeader [

	| header archive reader |
	self
		should: [ self entriesOf: (ByteArray new: 512 withAll: 65) ]
		raise: CompressionError
		whoseDescriptionIncludes: 'not an archive'
		description: 'This has no header'.
	header := self block: 'b' type: $0 size: 0.
	header at: 1 put: 99.
	archive := (self block: 'a' type: $0 size: 0) , header , (self block: 'c' type: $0 size: 0).
	reader := TarReader on: archive readStream.
	self assert: reader next name equals: 'a'.
	2 timesRepeat: [
			self
				should: [ reader next ]
				raise: CompressionError
				whoseDescriptionIncludes: 'checksum'
				description: 'The name was changed' ]
]

{ #category : 'tests' }
TarReaderTest >> testEnd [
	"The archive ends with an empty block, or without one. What comes after it is only filling."

	| file |
	file := (self block: 'a' type: $0 size: 3) , (self filled: 'one' asByteArray).
	self assert: (self entriesOf: file) equals: { ('a' -> 'one') }.
	self assert: (self entriesOf: file , (ByteArray new: 1024)) equals: { ('a' -> 'one') }.
	self assert: (self entriesOf: file , (ByteArray new: 1024) , file) equals: { ('a' -> 'one') }.
	self assert: (self entriesOf: (ByteArray new: 10240)) equals: #(  )
]

{ #category : 'tests' }
TarReaderTest >> testGnu [

	self assertEntriesOf: self packedGnu named: self germanName link: self longName
]

{ #category : 'tests' }
TarReaderTest >> testHoles [
	"Two ways of GNU tar. The name and the real size are there, but not the contents, and the next entry comes at the right place."

	| old new |
	old := (self block: 'holes' type: $S size: 3 with: [ :block |
		        self put: '00000003000' in: block at: 484.
		        block at: 483 put: 1 ]) , ((ByteArray new: 512)
		        at: 505 put: 1;
		        yourself) , (ByteArray new: 512).
	new := (self extension: $x with: #( 'GNU.sparse.name=holes' 'GNU.sparse.realsize=1536' )) , (self block: 'GNUSparseFile.1/holes' type: $0 size: 3).
	{ old. new } do: [ :start |
			| archive reader entry |
			archive := start , (self filled: 'one' asByteArray) , (self block: 'next' type: $0 size: 0).
			reader := TarReader on: archive readStream.
			entry := reader next.
			self assert: entry name equals: 'holes'.
			self assert: entry size equals: 1536.
			self assert: entry isFile.
			self should: [ entry contents ] raise: CompressionUnsupportedError.
			self assert: reader next name equals: 'next' ]
]

{ #category : 'tests' }
TarReaderTest >> testLargeNumbers [
	"GNU tar writes numbers of more than 11 octal digits as bytes. A time before 1970 is negative."

	| header entry |
	header := self
		          block: 'a'
		          type: $0
		          size: 0
		          with: [ :block |
				          block
					          replaceFrom: 125
					          to: 136
					          with: #[ 128 0 0 0 0 0 0 3 0 0 0 1 ]
					          startingAt: 1.
				          block
					          replaceFrom: 137
					          to: 148
					          with: #[ 255 255 255 255 255 255 255 255 255 255 255 255 ]
					          startingAt: 1 ].
	entry := (TarReader on: header readStream) next.
	self assert: entry size equals: 3 * (1 bitShift: 32) + 1.
	self assert: entry modificationTime equals: DateAndTime unixEpoch - 1 second
]

{ #category : 'tests' }
TarReaderTest >> testLongExtensionIsRefused [

	| archive |
	archive := self block: 'x' type: $L size: 1 << 30.
	self should: [ self entriesOf: archive ] raise: CompressionLimitError
]

{ #category : 'tests' }
TarReaderTest >> testModificationTime [
	"Only pax has parts of a second."

	| times |
	times := OrderedCollection new.
	(TarReader onCompressed: self packedPax readStream) do: [ :entry | times add: entry modificationTime ].
	self assert: times first equals: (DateAndTime fromUnixTime: 1700000000).
	self assert: (times at: 5) equals: (DateAndTime fromUnixTime: 1700000000) + 500 milliSeconds
]

{ #category : 'tests' }
TarReaderTest >> testNamesOutsideUtf8 [

	self
		assert: (self entriesOf: (self
					  block: 'a'
					  type: $0
					  size: 0
					  with: [ :block | block at: 2 put: 252 ])) first key
		equals: 'a' , (Character value: 252) asString
]

{ #category : 'tests' }
TarReaderTest >> testOldFormat [
	"No character tells the kind, no word tells the format."

	| old |
	old := [ :name :size |
		       self
			       block: name
			       type: (Character value: 0)
			       size: size
			       with: [ :block |
					       block
						       replaceFrom: 258
						       to: 265
						       with: (ByteArray new: 8)
						       startingAt: 1 ] ].
	self assert: (self entriesOf: (old value: 'd/' value: 9) , (old value: 'd/a' value: 1) , (self filled: #[ 65 ])) equals: {
			('d/' -> '').
			('d/a' -> 'A') }.
	self assert: (TarReader on: (old value: 'd/' value: 9) readStream) next isDirectory
]

{ #category : 'tests' }
TarReaderTest >> testOnlyTheLastEntryCanBeRead [

	| archive reader first stream second |
	archive := (self block: 'a' type: $0 size: 600) , (self filled: (ByteArray new: 600 withAll: 7))
	           , (self block: 'b' type: $0 size: 3) , (self filled: 'two' asByteArray).
	reader := TarReader on: archive readStream.
	first := reader next.
	stream := first readStream.
	self assert: (stream next: 5) equals: #[ 7 7 7 7 7 ].
	second := reader next.
	self should: [ stream next ] raise: CompressionError.
	self should: [ first contents ] raise: CompressionError.
	self assert: second contents asString equals: 'two'.
	self assert: second contents equals: #[  ].
	self assert: reader next isNil.
	self should: [ second contents ] raise: CompressionError.
	self assert: reader next isNil
]

{ #category : 'tests' }
TarReaderTest >> testPax [

	self assertEntriesOf: self packedPax named: self germanName link: self longName
]

{ #category : 'tests' }
TarReaderTest >> testRecordsOfPax [
	"A global record holds for all entries after it, a local one for the next, and an empty value takes a record back."

	| archive entries |
	archive := (self extension: $g with: #( 'uname=anna' )) , (self block: 'a' type: $0 size: 0)
	           , (self extension: $x with: #( 'uname=bob' 'size=3' )) , (self block: 'b' type: $0 size: 9)
	           , (self filled: 'two' asByteArray) , (self extension: $x with: #( 'uname=' )) , (self block: 'c' type: $0 size: 0).
	entries := OrderedCollection new.
	(TarReader on: archive readStream) do: [ :entry |
			entries add: {
					entry name.
					entry userName.
					entry size } ].
	self assert: entries asArray equals: #( #( 'a' 'anna' 0 ) #( 'b' 'bob' 3 ) #( 'c' '' 0 ) )
]

{ #category : 'tests' }
TarReaderTest >> testUstar [

	self assertEntriesOf: self packedUstar named: 'docs/b.txt' link: 'docs/a.txt'
]

{ #category : 'tests' }
TarReaderTest >> testWrongRecordsOfPax [

	#( '13 path=a' '9 path=a' '10 patha*' '-1 a=b*' ' a=b*' '99999999999999 a=b*' '0 a=b*' '10 size=x*' '11 size=-1*' '12 size=1.5*'
	   '08 size=*x' ) do: [ :each |
			| record archive |
			record := each copyReplaceAll: '*' with: String lf.
			archive := (self block: 'x' type: $x size: record size) , (self filled: record asByteArray)
			           , (self block: 'a' type: $0 size: 0).
			self should: [ self entriesOf: archive ] raise: CompressionError ]
]
