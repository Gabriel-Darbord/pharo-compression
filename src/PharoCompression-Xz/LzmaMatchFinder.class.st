"
I find where the next bytes were before. LZMA then writes only how far back that is, and how many bytes are equal.

`findAt:` looks at one place of `data`. It answers how many matches there are. Their `lengths` and `distances` both grow: each match is the nearest one of its length. A distance of 0 means the byte just before. A match is not longer than `niceLength`: whoever wants more goes on comparing.

Each place must be given to me once, in order, with `findAt:` or with `skipAt:`, which only remembers it.

`heads2`, `heads3` and `heads4` have the last place with the same two, three or four bytes, or 0. Places count from 1 there. For four bytes, different ones can share a number. How the older places are found is up to my subclasses, in `links`. I look at no more than `depth` of them, and not farther back than `windowSize`, which is a power of two.
"
Class {
	#name : 'LzmaMatchFinder',
	#superclass : 'Object',
	#instVars : [
		'data',
		'end',
		'windowSize',
		'heads2',
		'heads3',
		'heads4',
		'hashShift',
		'links',
		'depth',
		'niceLength',
		'lengths',
		'distances'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'accessing' }
LzmaMatchFinder >> data: aByteArray end: anInteger [
	"The data can grow between two places. What I know of its beginning stays right."

	data := aByteArray.
	end := anInteger
]

{ #category : 'accessing' }
LzmaMatchFinder >> distances [

	^ distances
]

{ #category : 'finding' }
LzmaMatchFinder >> findAt: place [
	"The place counts from 0. Answer the number of matches."

	| here two three hash last2 last3 last4 found longest |
	end - place < 4 ifTrue: [ ^ 0 ].
	here := place + 1.
	two := (data at: here) + ((data at: here + 1) bitShift: 8).
	three := two + ((data at: here + 2) bitShift: 16).
	last2 := heads2 at: two + 1.
	heads2 at: two + 1 put: here.
	hash := ((three * 165901211 bitShift: -12) bitAnd: 65535) + 1.
	last3 := heads3 at: hash.
	heads3 at: hash put: here.
	hash := (three + ((data at: here + 3) bitShift: 24) * 165901211 bitAnd: 16rFFFFFFFF) bitShift: hashShift.
	last4 := heads4 at: hash + 1.
	heads4 at: hash + 1 put: here.
	found := 0.
	longest := 1.
	(last2 > 0 and: [ here - last2 < windowSize ]) ifTrue: [
			found := 1.
			longest := 2.
			lengths at: 1 put: 2.
			distances at: 1 put: here - last2 - 1 ].
	(last3 > 0 and: [ here - last3 < windowSize and: [ self isSameByteTripleAt: last3 as: here ] ]) ifTrue: [
			(found = 1 and: [ last2 = last3 ]) ifFalse: [ found := found + 1 ].
			longest := 3.
			lengths at: found put: 3.
			distances at: found put: here - last3 - 1 ].
	^ self
		  search: last4
		  for: here
		  longerThan: longest
		  after: found
		  limit: (end - place min: niceLength)
]

{ #category : 'initialization' }
LzmaMatchFinder >> forgetAll [

	heads2 atAllPut: 0.
	heads3 atAllPut: 0.
	heads4 atAllPut: 0
]

{ #category : 'finding' }
LzmaMatchFinder >> isSameByteTripleAt: other as: here [

	^ (data at: other) = (data at: here) and: [
		  (data at: other + 1) = (data at: here + 1) and: [ (data at: other + 2) = (data at: here + 2) ] ]
]

{ #category : 'accessing' }
LzmaMatchFinder >> lengths [

	^ lengths
]

{ #category : 'private' }
LzmaMatchFinder >> link: here to: other [
	"Remember that the other place has the same hash. It is 0 if there is none."

	self subclassResponsibility
]

{ #category : 'accessing' }
LzmaMatchFinder >> linksForEachPlace [

	^ 1
]

{ #category : 'accessing' }
LzmaMatchFinder >> niceLength [

	^ niceLength
]

{ #category : 'private' }
LzmaMatchFinder >> search: first for: here longerThan: shortest after: found limit: limit [
	"Look at the places with the same hash, from the first on, and remember this one. Add the matches to the ones already found, and answer how many there are now. All places count from 1."

	self subclassResponsibility
]

{ #category : 'finding' }
LzmaMatchFinder >> skipAt: place [
	"Remember the place, but do not look for matches."

	| here two three hash last |
	end - place < 4 ifTrue: [ ^ self ].
	here := place + 1.
	two := (data at: here) + ((data at: here + 1) bitShift: 8).
	three := two + ((data at: here + 2) bitShift: 16).
	heads2 at: two + 1 put: here.
	heads3 at: ((three * 165901211 bitShift: -12) bitAnd: 65535) + 1 put: here.
	hash := (three + ((data at: here + 3) bitShift: 24) * 165901211 bitAnd: 16rFFFFFFFF) bitShift: hashShift.
	last := heads4 at: hash + 1.
	heads4 at: hash + 1 put: here.
	self link: here to: last
]

{ #category : 'initialization' }
LzmaMatchFinder >> windowSize: aPowerOfTwo depth: anInteger niceLength: aLength [

	| hashBits |
	windowSize := aPowerOfTwo.
	depth := anInteger.
	niceLength := aLength.
	hashBits := aPowerOfTwo highBit - 2 min: 22 max: 12.
	hashShift := hashBits - 32.
	heads2 := WordArray new: 65536.
	heads3 := WordArray new: 65536.
	heads4 := WordArray new: (1 bitShift: hashBits).
	links := WordArray new: aPowerOfTwo * self linksForEachPlace.
	lengths := Array new: aLength + 1 withAll: 0.
	distances := Array new: aLength + 1 withAll: 0
]
