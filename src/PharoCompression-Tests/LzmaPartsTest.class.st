"
I test the parts of the writer of LZMA: both ways to find matches, the prices, and the numbers.
"
Class {
	#name : 'LzmaPartsTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'private' }
LzmaPartsTest >> matchesIn: data at: place window: windowSize longest: longest [
	"Look at all places before this one. Answer the nearest distance for each length from 4 on that some place reaches and no nearer one does."

	| matches best |
	matches := OrderedCollection new.
	best := 3.
	0 to: (place min: windowSize - 1) - 1 do: [ :distance |
			| length |
			length := 0.
			[
			length < longest and: [
				place + length < data size and: [ (data at: place + length + 1) = (data at: place + length - distance) ] ] ] whileTrue: [
				length := length + 1 ].
			length > best ifTrue: [
					best := length.
					matches add: length -> distance ] ].
	^ matches asArray
]

{ #category : 'tests' }
LzmaPartsTest >> testCarry [
	"A sum can reach back over all bytes that are 255."

	| writer |
	writer := LzmaWriter new.
	writer startNumber.
	writer buffer replaceFrom: 2 to: 5 with: #[ 7 255 255 255 ].
	writer carry: 5.
	self assert: (writer buffer first: 5) equals: #[ 0 8 0 0 0 ]
]

{ #category : 'tests' }
LzmaPartsTest >> testFindersFindAllMatches [
	"With no limit to the depth, both must find what a slow search finds. Every seventh place is only remembered. The window is smaller than the data."

	| inputs |
	inputs := CompressionTestInputs seed: 11.
	{
		(inputs textOfSize: 2500).
		(inputs noiseOfSize: 2500 values: 2).
		(inputs runsOfSize: 2500) } do: [ :data |
			{
				LzmaHashChains.
				LzmaBinaryTrees } do: [ :class |
					| finder |
					finder := class new windowSize: 1024 depth: 5000 niceLength: 20.
					finder data: data end: data size.
					0 to: data size - 1 do: [ :place |
							place \\ 7 = 0
								ifTrue: [ finder skipAt: place ]
								ifFalse: [
										| count found |
										count := finder findAt: place.
										found := ((1 to: count) collect: [ :each | (finder lengths at: each) -> (finder distances at: each) ]) select: [ :each |
											         each key >= 4 ].
										self assert: found equals: (self
												 matchesIn: data
												 at: place
												 window: 1024
												 longest: 20) ] ] ] ]
]

{ #category : 'tests' }
LzmaPartsTest >> testPrices [
	"At the beginning each yes or no is one bit, so a price is 16 times the number of them."

	| prices |
	prices := LzmaPrices for: LzmaWriter new probabilities longest: 64.
	prices update.
	self assert: (prices matchLengths at: 2 + 1) equals: 4 * 16.
	self assert: (prices matchLengths at: 65 + 10 + 1) equals: 5 * 16.
	self assert: (prices repeatLengths at: 64 + 1) equals: 10 * 16.
	self assert: (prices slots at: 64 + 20 + 1) equals: 6 + 5 * 16.
	self assert: (prices nearDistances at: 3 * 128 + 127 + 1) equals: 6 + 5 * 16.
	prices lowBits do: [ :each | self assert: each equals: 64 ]
]

{ #category : 'tests' }
LzmaPartsTest >> testShortMatches [
	"Two and three equal bytes are found through tables of their own."

	| finder |
	finder := LzmaBinaryTrees new windowSize: 4096 depth: 10 niceLength: 20.
	finder data: 'abcdXabYabcZabce' asByteArray end: 16.
	0 to: 4 do: [ :place | self assert: (finder findAt: place) equals: 0 ].
	self assert: (finder findAt: 5) equals: 1.
	self assert: finder lengths first equals: 2.
	self assert: finder distances first equals: 4.
	finder
		skipAt: 6;
		skipAt: 7.
	self assert: (finder findAt: 8) equals: 2.
	self assert: (finder lengths first: 2) equals: #( 2 3 ).
	self assert: (finder distances first: 2) equals: #( 2 7 )
]

{ #category : 'tests' }
LzmaPartsTest >> testSlots [
	"The table of the format: the slots 4 and 5 have one more bit, 6 and 7 have two, and so on."

	self assert: ((0 to: 8) collect: [ :each | LzmaPrices slotOf: each ]) equals: #( 0 1 2 3 4 4 5 5 6 ).
	self assert: (LzmaPrices slotOf: 127) equals: 13.
	self assert: (LzmaPrices slotOf: 128) equals: 14.
	self assert: (LzmaPrices slotOf: 1 << 32 - 1) equals: 63
]
