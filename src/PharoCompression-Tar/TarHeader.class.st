"
I read the fields of one header in an archive of tar: a block of 512 bytes with text, and numbers written in octal digits.

`extensions` has what the entries before me say in place of my fields, for names and numbers that are too long for them. The keys are those of pax, such as `path` and `size`.

`position` is where I end in the archive. My errors say it.
"
Class {
	#name : 'TarHeader',
	#superclass : 'Object',
	#instVars : [
		'block',
		'extensions',
		'position'
	],
	#category : 'PharoCompression-Tar',
	#package : 'PharoCompression-Tar'
}

{ #category : 'instance creation' }
TarHeader class >> block: aByteArray position: anInteger [

	^ self new setBlock: aByteArray position: anInteger
]

{ #category : 'accessing' }
TarHeader class >> blockSize [
	"An archive is made of such blocks."

	^ 512
]

{ #category : 'accessing' }
TarHeader class >> kinds [
	"What GNU tar adds are the label of an archive, and a directory with a list of its files."

	^ Dictionary new
		  at: $1 put: #hardLink;
		  at: $2 put: #symbolicLink;
		  at: $3 put: #characterDevice;
		  at: $4 put: #blockDevice;
		  at: $5 put: #directory;
		  at: $6 put: #pipe;
		  at: $D put: #directory;
		  at: $V put: #label;
		  yourself
]

{ #category : 'converting' }
TarHeader class >> textOf: aByteArray [
	"Most names are in UTF-8. Older archives do not say what theirs are in."

	^ [ aByteArray utf8Decoded ]
		  on: ZnCharacterEncodingError
		  do: [ aByteArray asString ]
]

{ #category : 'private' }
TarHeader >> binaryNumberAt: start size: size [
	"The bit after the highest one is the sign."

	| number |
	number := (block at: start) bitAnd: 127.
	start + 1 to: start + size - 1 do: [ :index | number := (number bitShift: 8) + (block at: index) ].
	^ (number bitAt: size * 8 - 1) = 1
		  ifTrue: [ number - (1 bitShift: size * 8 - 1) ]
		  ifFalse: [ number ]
]

{ #category : 'private' }
TarHeader >> decimal: aString [
	"Digits, and for a time also a sign and a fraction."

	| parts number |
	parts := $. split: (aString withoutPrefix: '-').
	(aString size < 50 and: [ parts size <= 2 and: [ parts noneSatisfy: [ :part | part isEmpty ] ] ]) ifFalse: [ ^ self signalNumber ].
	(parts allSatisfy: [ :part | part allSatisfy: [ :each | each between: $0 and: $9 ] ]) ifFalse: [ ^ self signalNumber ].
	number := parts first asInteger.
	parts size = 2 ifTrue: [ number := parts last asInteger / (10 raisedTo: parts last size) + number ].
	^ (aString beginsWith: '-')
		  ifTrue: [ number negated ]
		  ifFalse: [ number ]
]

{ #category : 'accessing' }
TarHeader >> extensions: aDictionary [

	extensions := aDictionary
]

{ #category : 'accessing' }
TarHeader >> groupName [

	^ extensions at: 'gname' ifAbsent: [ self textAt: 298 size: 32 ]
]

{ #category : 'testing' }
TarHeader >> hasMoreHoles [
	"After an old header for a file with holes, more blocks can tell where these are."

	^ self type = $S and: [ (block at: 483) ~= 0 ]
]

{ #category : 'testing' }
TarHeader >> hasRightChecksum [
	"The sum of all bytes, with spaces in the place of the checksum. Some old programs took the bytes for signed numbers."

	| sum signed checksum |
	sum := signed := 8 * 32.
	block withIndexDo: [ :byte :index |
			(index between: 149 and: 156) ifFalse: [
					sum := sum + byte.
					signed := signed + (byte > 127
						           ifTrue: [ byte - 256 ]
						           ifFalse: [ byte ]) ] ].
	checksum := [ self numberAt: 149 size: 8 ]
		            on: CompressionError
		            do: [ ^ false ].
	^ checksum = sum or: [ checksum = signed ]
]

{ #category : 'initialization' }
TarHeader >> initialize [

	super initialize.
	extensions := Dictionary new
]

{ #category : 'testing' }
TarHeader >> isEmpty [
	"Such a block marks the end of the archive."

	^ block allSatisfy: [ :each | each = 0 ]
]

{ #category : 'testing' }
TarHeader >> isOldDirectory [
	"The first format of tar had no character for the kind. A directory was a name with / at its end."

	^ self type codePoint = 0 and: [ self name endsWith: '/' ]
]

{ #category : 'testing' }
TarHeader >> isSparse [
	"GNU tar can leave out the holes of a file, in four formats. What follows is then not the file."

	^ self type = $S or: [ extensions keys anySatisfy: [ :key | key beginsWith: 'GNU.sparse.' ] ]
]

{ #category : 'testing' }
TarHeader >> isUstar [
	"GNU tar writes two spaces after the word, and has other things in the place of the prefix."

	^ (block copyFrom: 258 to: 263) = #[ 117 115 116 97 114 0 ]
]

{ #category : 'accessing' }
TarHeader >> kind [
	"A character that nobody knows stands for a file, as POSIX says."

	self isOldDirectory ifTrue: [ ^ #directory ].
	^ self class kinds at: self type ifAbsent: [ #file ]
]

{ #category : 'accessing' }
TarHeader >> linkTarget [

	^ extensions at: 'linkpath' ifAbsent: [ self textAt: 158 size: 100 ]
]

{ #category : 'accessing' }
TarHeader >> modificationTime [

	| seconds |
	seconds := extensions at: 'mtime' ifPresent: [ :text | self decimal: text ] ifAbsent: [ self numberAt: 137 size: 12 ].
	^ DateAndTime unixEpoch + (Duration seconds: seconds)
]

{ #category : 'accessing' }
TarHeader >> name [

	^ extensions at: 'GNU.sparse.name' ifAbsent: [
			  extensions at: 'path' ifAbsent: [
					  | prefix name |
					  name := self textAt: 1 size: 100.
					  prefix := self isUstar
						            ifTrue: [ self textAt: 346 size: 155 ]
						            ifFalse: [ '' ].
					  prefix ifEmpty: [ name ] ifNotEmpty: [ prefix , '/' , name ] ] ]
]

{ #category : 'private' }
TarHeader >> numberAt: start size: size [
	"Octal digits, with spaces or a zero around them. Large numbers are written as bytes, and then the highest bit is set."

	| digits |
	(block at: start) >= 128 ifTrue: [ ^ self binaryNumberAt: start size: size ].
	digits := ((block copyFrom: start to: start + size - 1) copyUpTo: 0) asString trimBoth.
	(digits allSatisfy: [ :each | each between: $0 and: $7 ]) ifFalse: [ ^ self signalNumber ].
	^ digits inject: 0 into: [ :sum :each | sum * 8 + each digitValue ]
]

{ #category : 'accessing' }
TarHeader >> permissions [

	^ (self numberAt: 101 size: 8) bitAnd: 8r7777
]

{ #category : 'initialization' }
TarHeader >> setBlock: aByteArray position: anInteger [

	block := aByteArray.
	position := anInteger
]

{ #category : 'private' }
TarHeader >> signalError: aString [

	^ CompressionError signal: aString at: position
]

{ #category : 'private' }
TarHeader >> signalNumber [

	^ self signalError: 'A number in a header is wrong'
]

{ #category : 'accessing' }
TarHeader >> size [
	"The size of the file, also if some of it is left out."

	self type = $S ifTrue: [ ^ self numberAt: 484 size: 12 ].
	#( 'GNU.sparse.realsize' 'GNU.sparse.size' ) do: [ :key | extensions at: key ifPresent: [ :text | ^ self decimal: text ] ].
	^ self storedSize
]

{ #category : 'accessing' }
TarHeader >> storedSize [
	"The number of bytes that come after me. For a link or a directory, the size in the header has another meaning."

	| size |
	((self type between: $1 and: $6) or: [ self isOldDirectory ]) ifTrue: [ ^ 0 ].
	size := extensions at: 'size' ifPresent: [ :text | self decimal: text ] ifAbsent: [ self numberAt: 125 size: 12 ].
	(size isInteger and: [ size >= 0 ]) ifFalse: [ self signalError: 'The size of a file is wrong' ].
	^ size
]

{ #category : 'private' }
TarHeader >> textAt: start size: size [

	^ self class textOf: ((block copyFrom: start to: start + size - 1) copyUpTo: 0)
]

{ #category : 'accessing' }
TarHeader >> type [
	"One character tells what comes after me."

	^ (block at: 157) asCharacter
]

{ #category : 'accessing' }
TarHeader >> userName [

	^ extensions at: 'uname' ifAbsent: [ self textAt: 266 size: 32 ]
]
