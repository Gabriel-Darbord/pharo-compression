"
I sort all ends (suffixes) of a text. My answer has the places where they begin, the smallest end first. An end that another one begins with is smaller than it.

	(Bzip2SuffixSorter sort: 'banana' asByteArray size: 6 values: 256) asArray. ""#( 6 4 2 1 5 3 )""

I follow the algorithm SA-IS, from """"Two Efficient Algorithms for Linear Time Suffix Array Construction"""" by Ge Nong, Sen Zhang and Wai Hong Chan, 2011. My time grows with the size of the text only, so no text is a bad one, as some are for sorting by comparing.

An end is of type S if it is smaller than the end one byte later, else of type L. A place of type S after one of type L is a """"low point"""". `places` has the low points in the order of the text.

1. Sort the pieces from one low point to the next, by placing the low points anywhere among the ends with the same first byte, and then the others from left to right (type L) and from right to left (type S).
2. Give each different piece a number. If two pieces are equal, sort the text of these numbers in the same way: it has at most half the size.
3. Now the order of the low points is right (`sortedPlaces`). Place the others again as in step 1.
"
Class {
	#name : 'Bzip2SuffixSorter',
	#superclass : 'Object',
	#instVars : [
		'text',
		'size',
		'counts',
		'sorted',
		'places',
		'sortedPlaces'
	],
	#category : 'PharoCompression-Bzip2-Writing',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Writing'
}

{ #category : 'sorting' }
Bzip2SuffixSorter class >> sort: aText size: size values: valueCount [
	"Take the first `size` numbers of the text. All must be from 0 to `valueCount` - 1."

	^ (self new setText: aText size: size values: valueCount) sort
]

{ #category : 'accessing' }
Bzip2SuffixSorter >> bucketEnds [
	"For each value, the last place in `sorted` of the ends that begin with it."

	| end |
	end := 0.
	^ counts collect: [ :count | end := end + count ]
]

{ #category : 'accessing' }
Bzip2SuffixSorter >> bucketStarts [

	| start |
	start := 1.
	^ counts collect: [ :count |
			  start := start + count.
			  start - count ]
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> findLowPoints [
	"Go from right to left, and count how often each value comes."

	| isSmaller next found free source valueCounts |
	source := text.
	valueCounts := counts.
	found := WordArray new: size // 2.
	free := found size.
	isSmaller := false.
	next := source at: size.
	valueCounts at: next + 1 put: 1.
	size - 1 to: 1 by: -1 do: [ :place |
			| value |
			value := source at: place.
			valueCounts at: value + 1 put: (valueCounts at: value + 1) + 1.
			value < next
				ifTrue: [ isSmaller := true ]
				ifFalse: [
						value > next ifTrue: [
								isSmaller ifTrue: [
										found at: free put: place + 1.
										free := free - 1 ].
								isSmaller := false ] ].
			next := value ].
	places := found copyFrom: free + 1 to: found size.
	sortedPlaces := WordArray new: places size
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> isPiece: index equalTo: otherIndex [
	"A piece goes from a low point to the next one, with that one. The last piece goes to the end of the text, and is like no other."

	| place other length |
	(index = places size or: [ otherIndex = places size ]) ifTrue: [ ^ false ].
	place := places at: index.
	other := places at: otherIndex.
	length := (places at: index + 1) - place.
	length = ((places at: otherIndex + 1) - other) ifFalse: [ ^ false ].
	0 to: length do: [ :each | (text at: place + each) = (text at: other + each) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> placeLowPoints: aWordArray [
	"Put them last among the ends with the same first value, and keep their order."

	| ends source |
	ends := self bucketEnds.
	source := text.
	aWordArray size to: 1 by: -1 do: [ :index |
			| place value |
			place := aWordArray at: index.
			value := (source at: place) + 1.
			sorted at: (ends at: value) put: place.
			ends at: value put: (ends at: value) - 1 ]
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> placeOthers [
	"An end of type L comes after the end one place later, so going from left to right finds each one in time. Then the same from right to left for type S. There, an end is of type S if it is after the free places of its first value. Collect the low points in their new order."

	| starts ends source target value free low |
	source := text.
	target := sorted.
	starts := self bucketStarts.
	value := (source at: size) + 1.
	target at: (starts at: value) put: size.
	starts at: value put: (starts at: value) + 1.
	1 to: size do: [ :index |
			| place |
			place := target at: index.
			place > 1 ifTrue: [
					| before |
					before := source at: place - 1.
					before >= (source at: place) ifTrue: [
							free := starts at: before + 1.
							target at: free put: place - 1.
							starts at: before + 1 put: free + 1 ] ] ].
	ends := self bucketEnds.
	low := places size.
	size to: 1 by: -1 do: [ :index |
			| place |
			place := target at: index.
			place > 1 ifTrue: [
					| before |
					before := source at: place - 1.
					value := source at: place.
					(before < value or: [ index > (ends at: value + 1) ]) ifTrue: [
							before > value
								ifTrue: [
										sortedPlaces at: low put: place.
										low := low - 1 ]
								ifFalse: [
										free := ends at: before + 1.
										target at: free put: place - 1.
										ends at: before + 1 put: free - 1 ] ] ] ]
]

{ #category : 'initialization' }
Bzip2SuffixSorter >> setText: aText size: anInteger values: valueCount [

	text := aText.
	size := anInteger.
	counts := Array new: valueCount withAll: 0
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> sort [

	sorted := WordArray new: size.
	size = 0 ifTrue: [ ^ sorted ].
	self findLowPoints.
	self placeLowPoints: places.
	self placeOthers.
	places size > 1 ifTrue: [
			self sortLowPoints.
			sorted atAllPut: 0.
			self placeLowPoints: sortedPlaces.
			self placeOthers ].
	^ sorted
]

{ #category : 'sorting' }
Bzip2SuffixSorter >> sortLowPoints [
	"The pieces are sorted. Give them numbers, and if some are equal, sort the text of the numbers."

	| indexes names name last |
	indexes := WordArray new: size // 2 + 1.
	places withIndexDo: [ :place :index | indexes at: (place bitShift: -1) + 1 put: index ].
	names := WordArray new: places size.
	name := -1.
	last := 0.
	sortedPlaces do: [ :place |
			| index |
			index := indexes at: (place bitShift: -1) + 1.
			(last > 0 and: [ self isPiece: last equalTo: index ]) ifFalse: [ name := name + 1 ].
			names at: index put: name.
			last := index ].
	name + 1 = places size ifTrue: [ ^ self ].
	(self class sort: names size: names size values: name + 1) withIndexDo: [ :index :rank |
		sortedPlaces at: rank put: (places at: index) ]
]
