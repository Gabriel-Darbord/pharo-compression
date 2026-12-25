"
I am a Huffman code of a bzip2 block, made for writing. I am made from the number of times that each symbol comes. Symbols count from 0.

	code := Bzip2WriteCode frequencies: #( 10 3 1 ).
	code lengths. ""#( 1 2 2 )""
	code entries. ""#( 1 66 98 )""

`entries` has for each symbol 32 times its code plus the length of the code: the 98 above is the code 2r11 with two bits.

Each symbol gets a code, also one that never comes, because the format has no way to say that a symbol has none. No code is longer than 17 bits. The format allows 20, but a reader of an old version of bzip2 may count on 17.
"
Class {
	#name : 'Bzip2WriteCode',
	#superclass : 'Object',
	#instVars : [
		'lengths'
	],
	#category : 'PharoCompression-Bzip2-Writing',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
Bzip2WriteCode class >> frequencies: anArray [

	^ self new setFrequencies: anArray
]

{ #category : 'instance creation' }
Bzip2WriteCode class >> lengths: anArray [

	^ self new setLengths: anArray
]

{ #category : 'accessing' }
Bzip2WriteCode class >> maximumLength [

	^ 17
]

{ #category : 'accessing' }
Bzip2WriteCode >> entries [
	"Codes of the same length follow each other in the order of their symbols."

	| code entries |
	code := 0.
	entries := Array new: lengths size.
	1 to: lengths max do: [ :length |
			code := code * 2.
			lengths withIndexDo: [ :each :index |
					each = length ifTrue: [
							entries at: index put: (code bitShift: 5) + length.
							code := code + 1 ] ] ].
	^ entries
]

{ #category : 'accessing' }
Bzip2WriteCode >> lengths [

	^ lengths
]

{ #category : 'initialization' }
Bzip2WriteCode >> lengthsForWeights: weights [
	"Join the two lightest nodes until there is only one. The symbols are sorted once, and joined nodes come out in order by themselves, so the lightest is always first in one of two rows. `parents` has the parent of each node, and the last node is the root."

	| count symbols nodeWeights parents depths nextSymbol nextJoined takeLightest result |
	count := weights size.
	symbols := (1 to: count) asArray sort: [ :one :other |
		           (weights at: one) < (weights at: other) or: [ (weights at: one) = (weights at: other) and: [ one < other ] ] ].
	nodeWeights := (symbols collect: [ :symbol | weights at: symbol ]) , (Array new: count - 1).
	parents := Array new: 2 * count - 1.
	nextSymbol := 1.
	nextJoined := count + 1.
	takeLightest := [ :parent |
		                | lightest |
		                lightest := (nextJoined >= parent or: [
			                             nextSymbol <= count and: [ (nodeWeights at: nextSymbol) <= (nodeWeights at: nextJoined) ] ])
			                            ifTrue: [ (nextSymbol := nextSymbol + 1) - 1 ]
			                            ifFalse: [ (nextJoined := nextJoined + 1) - 1 ].
		                parents at: lightest put: parent.
		                nodeWeights at: lightest ].
	count + 1 to: 2 * count - 1 do: [ :parent |
	nodeWeights at: parent put: (takeLightest value: parent) + (takeLightest value: parent) ].
	depths := Array new: parents size withAll: 0.
	depths size - 1 to: 1 by: -1 do: [ :node | depths at: node put: (depths at: (parents at: node)) + 1 ].
	result := Array new: count.
	symbols withIndexDo: [ :symbol :node | result at: symbol put: (depths at: node) ].
	^ result
]

{ #category : 'initialization' }
Bzip2WriteCode >> setFrequencies: anArray [
	"If a code gets too long, make the frequencies more alike and try again."

	| weights |
	weights := anArray collect: [ :each | each max: 1 ].
	[
		lengths := self lengthsForWeights: weights.
		lengths max > self class maximumLength ] whileTrue: [ weights := weights collect: [ :each | each + 1 // 2 ] ]
]

{ #category : 'initialization' }
Bzip2WriteCode >> setLengths: anArray [

	lengths := anArray
]
