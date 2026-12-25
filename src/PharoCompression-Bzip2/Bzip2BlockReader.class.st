"
I read one block of a bzip2 file after the other. A block has up to 900 000 bytes, and the writer did this with them:

1. It made runs shorter: after four equal bytes, one byte tells how many more there are.
2. It sorted all rotations of the block and kept the last byte of each (the Burrows-Wheeler transform). `startRow` is the row that has the block itself.
3. It wrote each byte as its place in a list where the last used byte moves to the front, and runs of zeros as numbers of two digits.
4. It gave these symbols up to six Huffman codes. Another one can come after each 50 symbols, and `selectors` tells which.

I undo that from the last step to the first. `read` does all but the first. Then `nextPiece` answers how many bytes there are in `piece`, until it is 0, because a small block can become very long.

`links` has a number for each row: the byte that the row begins with, and 256 times the row that comes next in the block.

Old versions of bzip2 changed some bytes of blocks that were slow to sort (`isRandomised`). The places come from a table of 512 numbers that everybody has to copy. Mine is from the file randtable.c of bzip2 1.0.8, which is copyright (C) 1996-2019 Julian R Seward. The licence of bzip2 is in the folder licenses of my repository.
"
Class {
	#name : 'Bzip2BlockReader',
	#superclass : 'Object',
	#instVars : [
		'reader',
		'maximumSize',
		'isRandomised',
		'startRow',
		'byteValues',
		'codes',
		'selectors',
		'block',
		'size',
		'counts',
		'links',
		'position',
		'piece',
		'previous',
		'runLength',
		'checksum',
		'expectedChecksum'
	],
	#classVars : [
		'RandomNumbers'
	],
	#category : 'PharoCompression-Bzip2-Reading',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Reading'
}

{ #category : 'accessing' }
Bzip2BlockReader class >> memoryFor: maximumSize [
	"A byte and four more of a link for each byte of the block."

	^ maximumSize * 5
]

{ #category : 'instance creation' }
Bzip2BlockReader class >> on: aBitReader [
	"Send me maximumSize: before the first block."

	^ self new setReader: aBitReader
]

{ #category : 'accessing' }
Bzip2BlockReader class >> randomNumbers [
	"From randtable.c of bzip2 1.0.8. See the class comment."

	^ RandomNumbers ifNil: [
			  RandomNumbers := #( 619 720 127 481 931 816 813 233 566 247 985 724 205 454 863 491 741 242 949 214 733 859 335 708 621 574
			                      73 654 730 472 419 436 278 496 867 210 399 680 480 51 878 465 811 169 869 675 611 697 867 561 862 687 507
			                      283 482 129 807 591 733 623 150 238 59 379 684 877 625 169 643 105 170 607 520 932 727 476 693 425 174
			                      647 73 122 335 530 442 853 695 249 445 515 909 545 703 919 874 474 882 500 594 612 641 801 220 162 819
			                      984 589 513 495 799 161 604 958 533 221 400 386 867 600 782 382 596 414 171 516 375 682 485 911 276 98 553
			                      163 354 666 933 424 341 533 870 227 730 475 186 263 647 537 686 600 224 469 68 770 919 190 373 294 822
			                      808 206 184 943 795 384 383 461 404 758 839 887 715 67 618 276 204 918 873 777 604 560 951 160 578 722
			                      79 804 96 409 713 940 652 934 970 447 318 353 859 672 112 785 645 863 803 350 139 93 354 99 820 908 609
			                      772 154 274 580 184 79 626 630 742 653 282 762 623 680 81 927 626 789 125 411 521 938 300 821 78 343 175
			                      128 250 170 774 972 275 999 639 495 78 352 126 857 956 358 619 580 124 737 594 701 612 669 112 134 694
			                      363 992 809 743 168 974 944 375 748 52 600 747 642 182 862 81 344 805 988 739 511 655 814 334 249 515 897
			                      955 664 981 649 113 974 459 893 228 433 837 553 268 926 240 102 654 459 51 686 754 806 760 493 403 415
			                      394 687 700 946 670 656 610 738 392 760 799 887 653 978 321 576 617 626 502 894 679 243 440 680 879 194
			                      572 640 724 926 56 204 700 707 151 457 449 797 195 791 558 945 679 297 59 87 824 713 663 412 693 342 606
			                      134 108 571 364 631 212 174 643 304 329 343 97 430 751 497 314 983 374 822 928 140 206 73 263 980 736 876
			                      478 430 305 170 514 364 692 829 82 855 953 676 246 369 970 294 750 807 827 150 790 288 923 804 378 215
			                      828 592 281 565 555 710 82 896 831 547 261 524 462 293 465 502 56 661 821 976 991 658 869 905 758 745 193
			                      768 550 608 933 378 286 215 979 792 961 61 688 793 644 986 403 106 366 905 644 372 567 466 434 645 210
			                      389 550 919 135 780 773 635 389 707 100 626 958 165 504 920 176 193 713 857 265 203 50 668 108 645 990
			                      626 197 510 357 358 850 858 364 936 638 ) ]
]

{ #category : 'testing' }
Bzip2BlockReader >> atEnd [
	"Tell if all bytes of the block came out."

	^ position = size
]

{ #category : 'undoing' }
Bzip2BlockReader >> changeBytesBack [
	"Each number of the table tells how far it is to the next byte whose lowest bit was changed."

	| index numbers place |
	numbers := self class randomNumbers.
	index := 1.
	place := numbers first - 1.
	[ place <= size ] whileTrue: [
			block at: place put: ((block at: place) bitXor: 1).
			index := index \\ numbers size + 1.
			place := place + (numbers at: index) ]
]

{ #category : 'undoing' }
Bzip2BlockReader >> checkEnd [

	runLength = 4 ifTrue: [ self signalError: 'A block ends before the length of its last run' ].
	self checksum = expectedChecksum ifFalse: [ self signalError: 'The checksum of a block is wrong' ]
]

{ #category : 'accessing' }
Bzip2BlockReader >> checksum [

	^ checksum bitXor: 16rFFFFFFFF
]

{ #category : 'printing' }
Bzip2BlockReader >> description [
	"For somebody who looks at the parts of a file."

	^ String streamContents: [ :stream |
			  stream
				  << 'sorted bytes: ';
				  print: size;
				  << ', codes: ';
				  print: codes size.
			  isRandomised ifTrue: [ stream << ', randomised' ] ]
]

{ #category : 'undoing' }
Bzip2BlockReader >> followLinks [

	| link source target |
	source := links.
	target := block.
	link := startRow + 1 bitShift: 8.
	1 to: size do: [ :index |
			link := source at: (link bitShift: -8).
			target at: index put: (link bitAnd: 255) ]
]

{ #category : 'undoing' }
Bzip2BlockReader >> linkRows [
	"`block` has the last byte of each row. The rows are sorted, so the first bytes are the same bytes in order, and the n-th 'e' at the end is the n-th 'e' at the beginning. The row that begins with the last byte of row r is the one before r in the block. So its link goes to r."

	| next target source places |
	links size < size ifTrue: [ links := WordArray new: (size * 2 min: maximumSize) ].
	target := links.
	source := block.
	places := Array new: 256.
	next := 1.
	counts withIndexDo: [ :count :index |
			places at: index put: next.
			next := next + count ].
	1 to: size do: [ :row |
			| byte place |
			byte := source at: row.
			place := places at: byte + 1.
			places at: byte + 1 put: place + 1.
			target at: place put: (row bitShift: 8) + byte ]
]

{ #category : 'initialization' }
Bzip2BlockReader >> maximumSize: anInteger [
	"No block may be larger from now on. Keep what I have if it is large enough, because a file can have many small streams with different levels."

	maximumSize := anInteger.
	block size < anInteger ifTrue: [ block := ByteArray new: anInteger ]
]

{ #category : 'undoing' }
Bzip2BlockReader >> nextPiece [
	"Make the runs of the block long again, for at most 65536 bytes and one run. Answer how many bytes of `piece` are used, or 0 if the block has no more."

	| crc table source target last run read written |
	crc := checksum.
	table := Bzip2Checksum table.
	source := block.
	target := piece.
	last := previous.
	run := runLength.
	read := position.
	written := 0.
	[ read < size and: [ written < 65536 ] ] whileTrue: [
			| byte |
			read := read + 1.
			byte := source at: read.
			run = 4
				ifTrue: [
						written + 1 to: written + byte do: [ :place |
								target at: place put: last.
								crc := ((crc bitAnd: 16rFFFFFF) bitShift: 8) bitXor: (table at: ((crc bitShift: -24) bitXor: last) + 1) ].
						written := written + byte.
						run := 0 ]
				ifFalse: [
						byte = last
							ifTrue: [ run := run + 1 ]
							ifFalse: [
									last := byte.
									run := 1 ].
						written := written + 1.
						target at: written put: byte.
						crc := ((crc bitAnd: 16rFFFFFF) bitShift: 8) bitXor: (table at: ((crc bitShift: -24) bitXor: byte) + 1) ] ].
	checksum := crc.
	previous := last.
	runLength := run.
	position := read.
	position = size ifTrue: [ self checkEnd ].
	^ written
]

{ #category : 'accessing' }
Bzip2BlockReader >> piece [

	^ piece
]

{ #category : 'reading' }
Bzip2BlockReader >> read [
	"Read a block after the six bytes that it begins with."

	expectedChecksum := reader nextBits: 32.
	isRandomised := (reader nextBits: 1) = 1.
	startRow := reader nextBits: 24.
	self
		readByteValues;
		readSelectors;
		readCodes;
		readSymbols.
	startRow < size ifFalse: [ self signalError: 'A block begins in a row that it does not have' ].
	self
		linkRows;
		followLinks.
	isRandomised ifTrue: [ self changeBytesBack ].
	position := 0.
	previous := -1.
	runLength := 0.
	checksum := 16rFFFFFFFF
]

{ #category : 'reading' }
Bzip2BlockReader >> readByteValues [
	"Sixteen bits tell which groups of sixteen values the block has, and then sixteen bits for each such group tell which values."

	| groups |
	groups := reader nextBits: 16.
	byteValues := Array streamContents: [ :stream |
			              0 to: 15 do: [ :group |
					              (groups bitAt: 16 - group) = 1 ifTrue: [
							              | values |
							              values := reader nextBits: 16.
							              0 to: 15 do: [ :each | (values bitAt: 16 - each) = 1 ifTrue: [ stream nextPut: group * 16 + each ] ] ] ] ].
	byteValues ifEmpty: [ self signalError: 'A block has no bytes' ]
]

{ #category : 'reading' }
Bzip2BlockReader >> readCodes [

	1 to: codes size do: [ :index |
			| code |
			code := Bzip2ReadCode lengths: self readLengths.
			code isPossible ifFalse: [ self signalError: 'A Huffman code has more symbols than its lengths allow' ].
			codes at: index put: code ]
]

{ #category : 'reading' }
Bzip2BlockReader >> readLengths [
	"The first length has five bits. Each symbol then changes it up or down until a bit is 0."

	| length |
	length := reader nextBits: 5.
	^ (1 to: byteValues size + 2) collect: [ :each |
			  [
				  (length between: 1 and: Bzip2ReadCode maximumLength) ifFalse: [ self signalError: 'The length of a Huffman code is wrong' ].
				  reader nextBit = 1 ] whileTrue: [
					  length := reader nextBit = 0
						            ifTrue: [ length + 1 ]
						            ifFalse: [ length - 1 ] ].
			  length ]
]

{ #category : 'reading' }
Bzip2BlockReader >> readSelectors [
	"Each selector is written as its place in a list where the last used one moves to the front. A file can have more of them than it needs."

	| codeCount order selectorCount |
	codeCount := reader nextBits: 3.
	(codeCount between: 2 and: 6) ifFalse: [ self signalError: 'A block has a wrong number of codes' ].
	selectorCount := reader nextBits: 15.
	selectorCount = 0 ifTrue: [ self signalError: 'A block has no selectors' ].
	order := (1 to: codeCount) asOrderedCollection.
	selectors := ByteArray new: selectorCount.
	1 to: selectorCount do: [ :index |
			| place |
			place := 1.
			[ reader nextBit = 1 ] whileTrue: [
					place := place + 1.
					place > codeCount ifTrue: [ self signalError: 'A selector names a code that the block does not have' ] ].
			selectors at: index put: (order addFirst: (order removeAt: place)) ].
	codes := Array new: codeCount
]

{ #category : 'reading' }
Bzip2BlockReader >> readSymbols [
	"The symbols 0 and 1 are the digits of the length of a run of the first byte in the list, with the values 1 and 2 instead of 0 and 1, the lowest first. The others are places in the list, and the last symbol is the end."

	| symbols list lastSymbol run digit written value target |
	symbols := Array new: 50.
	list := byteValues copy.
	lastSymbol := byteValues size + 1.
	counts := Array new: 256 withAll: 0.
	target := block.
	run := 0.
	digit := 1.
	written := 0.
	value := list at: 1.
	1 to: selectors size do: [ :group |
			reader nextSymbols: (codes at: (selectors at: group)) upTo: lastSymbol into: symbols.
			1 to: 50 do: [ :index |
					| symbol |
					symbol := symbols at: index.
					symbol < 2
						ifTrue: [
								run := run + (digit bitShift: symbol).
								digit := digit + digit.
								run > maximumSize ifTrue: [ self signalTooLarge ] ]
						ifFalse: [
								run > 0 ifTrue: [
										written + run > maximumSize ifTrue: [ self signalTooLarge ].
										written + 1 to: written + run do: [ :each | target at: each put: value ].
										written := written + run.
										counts at: value + 1 put: (counts at: value + 1) + run.
										run := 0.
										digit := 1 ].
								symbol = lastSymbol ifTrue: [
										size := written.
										^ self ].
								written < maximumSize ifFalse: [ self signalTooLarge ].
								value := list at: symbol.
								symbol to: 2 by: -1 do: [ :place | list at: place put: (list at: place - 1) ].
								list at: 1 put: value.
								written := written + 1.
								target at: written put: value.
								counts at: value + 1 put: (counts at: value + 1) + 1 ] ] ].
	self signalError: 'A block has more symbols than selectors'
]

{ #category : 'initialization' }
Bzip2BlockReader >> setReader: aBitReader [

	reader := aBitReader.
	block := ByteArray new: 0.
	links := WordArray new: 0.
	piece := ByteArray new: 65536 + 256.
	size := 0.
	position := 0
]

{ #category : 'errors' }
Bzip2BlockReader >> signalError: aString [

	reader input signalError: aString
]

{ #category : 'errors' }
Bzip2BlockReader >> signalTooLarge [

	self signalError: 'A block is larger than the file allows'
]
