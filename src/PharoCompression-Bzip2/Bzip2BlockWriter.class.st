"
I write one block of a bzip2 file. Bzip2BlockReader tells what a block is made of.

To sort the rotations of a block, I turn it so that it begins with its smallest rotation. Then the order of the rotations is the order of the ends of the text, and Bzip2SuffixSorter finds that in a time that grows with the size only.

To find good Huffman codes, I follow the idea of bzip2 by Julian Seward: begin with codes that each fit a part of the symbols, give each group of 50 symbols the code that makes it shortest, make each code again from the groups that took it, and do that a few times.
"
Class {
	#name : 'Bzip2BlockWriter',
	#superclass : 'Object',
	#instVars : [
		'writer',
		'text',
		'size',
		'startRow',
		'lastBytes',
		'byteValues',
		'symbols',
		'symbolCount',
		'frequencies',
		'codes',
		'selectors'
	],
	#category : 'PharoCompression-Bzip2-Writing',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
Bzip2BlockWriter class >> on: aBitWriter [

	^ self new setWriter: aBitWriter
]

{ #category : 'codes' }
Bzip2BlockWriter >> chooseCodes [

	codes := self firstCodes.
	selectors := ByteArray new: symbolCount + 49 // 50.
	4 timesRepeat: [
			self chooseSelectors.
			codes := frequencies collect: [ :each | Bzip2WriteCode frequencies: each ] ]
]

{ #category : 'codes' }
Bzip2BlockWriter >> chooseSelectors [
	"Give each group of 50 symbols the code that makes it shortest, and count the symbols of each code. To find the lengths of a group in all codes at once, one number has the lengths of a symbol in all of them, ten bits for each: 50 lengths of at most 17 bits stay below 1024."

	| packedLengths source |
	source := symbols.
	packedLengths := Array new: byteValues size + 2 withAll: 0.
	codes withIndexDo: [ :code :index |
			code lengths withIndexDo: [ :length :symbol |
				packedLengths at: symbol put: (packedLengths at: symbol) + (length bitShift: index - 1 * 10) ] ].
	frequencies := codes collect: [ :code | Array new: packedLengths size withAll: 0 ].
	1 to: selectors size do: [ :group |
			| start end sums shortest best counts |
			start := group - 1 * 50 + 1.
			end := start + 49 min: symbolCount.
			sums := 0.
			start to: end do: [ :index | sums := sums + (packedLengths at: (source at: index) + 1) ].
			shortest := 1024.
			1 to: codes size do: [ :index |
					(sums bitAnd: 1023) < shortest ifTrue: [
							shortest := sums bitAnd: 1023.
							best := index ].
					sums := sums bitShift: -10 ].
			selectors at: group put: best.
			counts := frequencies at: best.
			start to: end do: [ :index |
					| symbol |
					symbol := (source at: index) + 1.
					counts at: symbol put: (counts at: symbol) + 1 ] ]
]

{ #category : 'codes' }
Bzip2BlockWriter >> codeCount [
	"More codes fit the data better, but each takes its place in the file. The limits are those of bzip2."

	^ #( 200 600 1200 2400 ) inject: 2 into: [ :count :limit |
			  symbolCount < limit
				  ifTrue: [ count ]
				  ifFalse: [ count + 1 ] ]
]

{ #category : 'codes' }
Bzip2BlockWriter >> firstCodes [
	"Cut the symbols into as many parts as there are codes, so that each part comes about equally often. The first codes are made up: short for the symbols of one part, long for the others."

	| counts left next |
	counts := Array new: byteValues size + 2 withAll: 0.
	1 to: symbolCount do: [ :index |
			| symbol |
			symbol := (symbols at: index) + 1.
			counts at: symbol put: (counts at: symbol) + 1 ].
	left := symbolCount.
	next := 1.
	^ (self codeCount to: 1 by: -1) collect: [ :codesLeft |
			  | lengths goal sum |
			  lengths := Array new: counts size withAll: 15.
			  goal := left // codesLeft.
			  sum := 0.
			  [ next <= counts size and: [ sum < goal ] ] whileTrue: [
					  sum := sum + (counts at: next).
					  lengths at: next put: 0.
					  next := next + 1 ].
			  left := left - sum.
			  Bzip2WriteCode lengths: lengths ]
]

{ #category : 'symbols' }
Bzip2BlockWriter >> makeSymbols [
	"Write each byte as its place in a list where the last used byte moves to the front, and runs of the first byte as numbers. Bzip2BlockReader>>#readSymbols tells more."

	| list isUsed source target count run |
	source := lastBytes.
	isUsed := Array new: 256 withAll: false.
	source do: [ :byte | isUsed at: byte + 1 put: true ].
	byteValues := (0 to: 255) select: [ :byte | isUsed at: byte + 1 ].
	list := byteValues copy.
	target := WordArray new: size + 1.
	count := 0.
	run := 0.
	source do: [ :byte |
			byte = (list at: 1)
				ifTrue: [ run := run + 1 ]
				ifFalse: [
						| place moved |
						[ run > 0 ] whileTrue: [
								run := run - 1.
								target at: (count := count + 1) put: (run bitAnd: 1).
								run := run bitShift: -1 ].
						place := 1.
						moved := list at: 1.
						[ moved = byte ] whileFalse: [
								| next |
								place := place + 1.
								next := list at: place.
								list at: place put: moved.
								moved := next ].
						list at: 1 put: byte.
						target at: (count := count + 1) put: place ] ].
	[ run > 0 ] whileTrue: [
			run := run - 1.
			target at: (count := count + 1) put: (run bitAnd: 1).
			run := run bitShift: -1 ].
	target at: (count := count + 1) put: byteValues size + 1.
	symbols := target.
	symbolCount := count
]

{ #category : 'initialization' }
Bzip2BlockWriter >> setWriter: aBitWriter [

	writer := aBitWriter
]

{ #category : 'sorting' }
Bzip2BlockWriter >> smallestRotation [
	"Answer how many bytes come before the smallest rotation. Compare two candidates. After `same` equal bytes, a larger byte rules out one of them, and all that begin among its equal bytes too."

	| source one other same |
	source := text.
	one := 0.
	other := 1.
	same := 0.
	[ one < size and: [ other < size and: [ same < size ] ] ] whileTrue: [
			| place byte otherByte |
			place := one + same.
			place >= size ifTrue: [ place := place - size ].
			byte := source at: place + 1.
			place := other + same.
			place >= size ifTrue: [ place := place - size ].
			otherByte := source at: place + 1.
			byte = otherByte
				ifTrue: [ same := same + 1 ]
				ifFalse: [
						byte > otherByte
							ifTrue: [ one := one + same + 1 ]
							ifFalse: [ other := other + same + 1 ].
						one = other ifTrue: [ other := other + 1 ].
						same := 0 ] ].
	^ one min: other
]

{ #category : 'sorting' }
Bzip2BlockWriter >> sortRotations [
	"Have in `lastBytes` the last byte of each rotation, in the order of the rotations."

	| shift turned sorted source target first |
	shift := self smallestRotation.
	turned := ByteArray new: size.
	turned
		replaceFrom: 1
		to: size - shift
		with: text
		startingAt: shift + 1.
	turned
		replaceFrom: size - shift + 1
		to: size
		with: text
		startingAt: 1.
	sorted := Bzip2SuffixSorter sort: turned size: size values: 256.
	first := shift = 0
		         ifTrue: [ 1 ]
		         ifFalse: [ size - shift + 1 ].
	source := turned.
	target := ByteArray new: size.
	1 to: size do: [ :row |
			| place |
			place := sorted at: row.
			place = first ifTrue: [ startRow := row - 1 ].
			target at: row put: (source at: (place = 1
						  ifTrue: [ size ]
						  ifFalse: [ place - 1 ])) ].
	lastBytes := target
]

{ #category : 'writing' }
Bzip2BlockWriter >> write: aByteArray size: anInteger checksum: aChecksum [
	"The checksum is that of the bytes before their runs were made shorter."

	text := aByteArray.
	size := anInteger.
	self
		sortRotations;
		makeSymbols;
		chooseCodes.
	writer
		nextPutBits: 16r314159265359 count: 48;
		nextPutBits: aChecksum count: 32;
		nextPutBits: 0 count: 1;
		nextPutBits: startRow count: 24.
	self
		writeByteValues;
		writeSelectors;
		writeLengths;
		writeSymbols
]

{ #category : 'writing' }
Bzip2BlockWriter >> writeByteValues [

	| groups |
	groups := Array new: 16 withAll: 0.
	byteValues do: [ :byte | groups at: byte // 16 + 1 put: (groups at: byte // 16 + 1) + (1 bitShift: 15 - (byte \\ 16)) ].
	groups do: [ :group | writer nextPutBits: group sign count: 1 ].
	groups do: [ :group | group > 0 ifTrue: [ writer nextPutBits: group count: 16 ] ]
]

{ #category : 'writing' }
Bzip2BlockWriter >> writeLengths [

	codes do: [ :code |
			| last |
			last := code lengths first.
			writer nextPutBits: last count: 5.
			code lengths do: [ :length |
					last + 1 to: length do: [ :each | writer nextPutBits: 2r10 count: 2 ].
					length + 1 to: last do: [ :each | writer nextPutBits: 2r11 count: 2 ].
					writer nextPutBits: 0 count: 1.
					last := length ] ]
]

{ #category : 'writing' }
Bzip2BlockWriter >> writeSelectors [

	| order |
	writer nextPutBits: codes size count: 3.
	writer nextPutBits: selectors size count: 15.
	order := (1 to: codes size) asOrderedCollection.
	selectors do: [ :selector |
			| place |
			place := order indexOf: selector.
			order addFirst: (order removeAt: place).
			writer nextPutBits: (1 bitShift: place) - 2 count: place ]
]

{ #category : 'writing' }
Bzip2BlockWriter >> writeSymbols [

	| entries |
	entries := codes collect: [ :code | code entries ].
	selectors withIndexDo: [ :selector :group |
			writer
				nextPutSymbols: symbols
				from: group - 1 * 50 + 1
				to: (group * 50 min: symbolCount)
				code: (entries at: selector) ]
]
