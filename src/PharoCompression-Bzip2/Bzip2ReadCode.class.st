"
I am a Huffman code of a bzip2 block, made for reading. I am made from the length of the code of each symbol. Symbols count from 0.

	code := Bzip2ReadCode lengths: #( 1 2 2 ).
	code symbolFor: 2r10 length: 2. ""1""

Codes with the same length follow each other in the order of their symbols, and longer codes come after shorter ones. So for each length it is enough to know the first code (`firstCodes`), the one after the last (`endCodes`), and where its symbols begin in `symbols` (`firstPlaces`).

`table` is a shortcut for codes of at most ten bits. At the next ten bits of the data, plus one, it has the symbol times 32 plus the length, or 0 if the code is longer or does not exist.

Some writers leave codes out that no symbol has, and that is allowed. More codes than there is place for are an error.
"
Class {
	#name : 'Bzip2ReadCode',
	#superclass : 'Object',
	#instVars : [
		'table',
		'firstCodes',
		'endCodes',
		'firstPlaces',
		'symbols'
	],
	#category : 'PharoCompression-Bzip2-Reading',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Reading'
}

{ #category : 'instance creation' }
Bzip2ReadCode class >> lengths: anArray [

	^ self new setLengths: anArray
]

{ #category : 'accessing' }
Bzip2ReadCode class >> maximumLength [

	^ 20
]

{ #category : 'accessing' }
Bzip2ReadCode >> entryForBits: bits [
	"Answer the symbol times 32 plus the length, for the code at the beginning of these 20 bits, or 0 if there is none. Shorter codes than 11 bits are in the table."

	11 to: 20 do: [ :length |
	(self symbolFor: (bits bitShift: length - 20) length: length) ifNotNil: [ :symbol | ^ (symbol bitShift: 5) + length ] ].
	^ 0
]

{ #category : 'initialization' }
Bzip2ReadCode >> fillTable [

	table := Array new: 1024 withAll: 0.
	self isPossible ifFalse: [ ^ self ].
	1 to: 10 do: [ :length |
			| copies |
			copies := 1 bitShift: 10 - length.
			(firstCodes at: length) to: (endCodes at: length) - 1 do: [ :code |
					| entry |
					entry := ((self symbolFor: code length: length) bitShift: 5) + length.
					table from: code * copies + 1 to: code + 1 * copies put: entry ] ]
]

{ #category : 'testing' }
Bzip2ReadCode >> isPossible [
	"Answer false if there are more codes than bits can tell apart."

	^ (1 to: endCodes size) allSatisfy: [ :length | (endCodes at: length) <= (1 bitShift: length) ]
]

{ #category : 'initialization' }
Bzip2ReadCode >> setLengths: lengths [

	| code counts place nextPlaces |
	counts := Array new: self class maximumLength withAll: 0.
	lengths do: [ :length | counts at: length put: (counts at: length) + 1 ].
	firstCodes := Array new: counts size.
	endCodes := Array new: counts size.
	firstPlaces := Array new: counts size.
	code := 0.
	place := 1.
	counts withIndexDo: [ :count :length |
			code := code bitShift: 1.
			firstCodes at: length put: code.
			firstPlaces at: length put: place.
			code := code + count.
			place := place + count.
			endCodes at: length put: code ].
	nextPlaces := firstPlaces copy.
	symbols := Array new: lengths size.
	lengths withIndexDo: [ :length :index |
			symbols at: (nextPlaces at: length) put: index - 1.
			nextPlaces at: length put: (nextPlaces at: length) + 1 ].
	self fillTable
]

{ #category : 'accessing' }
Bzip2ReadCode >> symbolFor: code length: length [
	"Answer nil if there is no such code."

	^ (code >= (firstCodes at: length) and: [ code < (endCodes at: length) ]) ifTrue: [
		  symbols at: (firstPlaces at: length) + code - (firstCodes at: length) ]
]

{ #category : 'accessing' }
Bzip2ReadCode >> table [

	^ table
]
