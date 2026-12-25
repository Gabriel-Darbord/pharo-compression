"
I take the longest match, with a few simple rules. A match at one of the last distances may be a little shorter. A short match must not be far. If the match that begins one byte later is better, I write a byte first.

`isAhead` tells if the finder has already seen the next place.

The rules are those of the fast mode of XZ Utils, see `licenses/xz.txt`.
"
Class {
	#name : 'LzmaFastParser',
	#superclass : 'LzmaParser',
	#instVars : [
		'matchCount',
		'isAhead'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'private' }
LzmaFastParser >> hasRepeatOf: length at: place [
	"Tell if so many bytes are equal at one of the last distances."

	^ (self repeatedAt: place distance: writer distance0) >= length or: [
			  (self repeatedAt: place distance: writer distance1) >= length or: [
				  (self repeatedAt: place distance: writer distance2) >= length or: [
					  (self repeatedAt: place distance: writer distance3) >= length ] ] ]
]

{ #category : 'private' }
LzmaFastParser >> is: distance muchNearerThan: otherDistance [

	^ distance < (otherDistance bitShift: -7)
]

{ #category : 'private' }
LzmaFastParser >> isNextBetterThan: length distance: distance at: place [
	"Tell if it is worth a byte to take the match that begins at this place, one after that of the other match."

	| nextLength nextDistance |
	matchCount > 0 ifTrue: [
			nextLength := finder lengths at: matchCount.
			nextDistance := finder distances at: matchCount.
			nextLength > (length + 1) ifTrue: [ ^ true ].
			(nextLength >= length and: [ nextDistance < distance ]) ifTrue: [ ^ true ].
			(nextLength = (length + 1) and: [ (self is: distance muchNearerThan: nextDistance) not ]) ifTrue: [ ^ true ].
			(nextLength + 1 >= length and: [ length >= 3 and: [ self is: nextDistance muchNearerThan: distance ] ]) ifTrue: [ ^ true ] ].
	^ self hasRepeatOf: (length - 1 max: 2) at: place
]

{ #category : 'private' }
LzmaFastParser >> isRepeat: repeatLength betterThan: length distance: distance [
	"It costs less than another match, and much less than a far one."

	repeatLength + 1 >= length ifTrue: [ ^ true ].
	repeatLength + 2 >= length ifTrue: [ ^ distance > 512 ].
	^ repeatLength + 3 >= length and: [ distance > 32768 ]
]

{ #category : 'accessing' }
LzmaFastParser >> longestPlan [

	^ 1
]

{ #category : 'private' }
LzmaFastParser >> longestRepeatAt: place [
	"Answer the one of the last distances with the most equal bytes, or -1."

	| best longest |
	best := -1.
	longest := 1.
	{
		writer distance0.
		writer distance1.
		writer distance2.
		writer distance3 } do: [ :distance |
			| length |
			length := self repeatedAt: place distance: distance.
			length > longest ifTrue: [
					longest := length.
					best := distance ] ].
	^ best
]

{ #category : 'planning' }
LzmaFastParser >> planFrom: place [

	| repeat repeatLength length distance |
	isAhead ifFalse: [ matchCount := finder findAt: place ].
	isAhead := false.
	stepCount := 1.
	repeat := self longestRepeatAt: place.
	repeatLength := repeat < 0
		                ifTrue: [ 0 ]
		                ifFalse: [ self lengthAt: place distance: repeat from: 2 ].
	repeatLength >= niceLength ifTrue: [
			^ self
				  take: repeatLength
				  distance: repeat
				  at: place
				  seen: 1 ].
	length := matchCount = 0
		          ifTrue: [ 0 ]
		          ifFalse: [ finder lengths at: matchCount ].
	length >= niceLength ifTrue: [
			distance := finder distances at: matchCount.
			^ self
				  take: (self lengthAt: place distance: distance from: length)
				  distance: distance
				  at: place
				  seen: 1 ].
	self preferNearMatches.
	matchCount > 0 ifTrue: [
			length := finder lengths at: matchCount.
			distance := finder distances at: matchCount.
			(length = 2 and: [ distance >= 128 ]) ifTrue: [ length := 0 ] ].
	(repeatLength >= 2 and: [ self isRepeat: repeatLength betterThan: length distance: distance ]) ifTrue: [
			^ self
				  take: repeatLength
				  distance: repeat
				  at: place
				  seen: 1 ].
	(length < 2 or: [ end - place <= 2 ]) ifTrue: [ ^ self takeByte ].
	matchCount := finder findAt: place + 1.
	isAhead := true.
	(self isNextBetterThan: length distance: distance at: place + 1) ifTrue: [ ^ self takeByte ].
	isAhead := false.
	self
		take: length
		distance: distance
		at: place
		seen: 2
]

{ #category : 'private' }
LzmaFastParser >> preferNearMatches [
	"One more byte is not worth a distance that is much larger."

	| lengths distances |
	lengths := finder lengths.
	distances := finder distances.
	[
		matchCount > 1 and: [
				(lengths at: matchCount) = ((lengths at: matchCount - 1) + 1) and: [
					self is: (distances at: matchCount - 1) muchNearerThan: (distances at: matchCount) ] ] ] whileTrue: [
		matchCount := matchCount - 1 ]
]

{ #category : 'private' }
LzmaFastParser >> repeatedAt: place distance: distance [
	"The number of equal bytes, or 0 if there are fewer than two."

	(distance < place and: [ end - place >= 2 ]) ifFalse: [ ^ 0 ].
	(data at: place + 1) = (data at: place - distance) ifFalse: [ ^ 0 ].
	(data at: place + 2) = (data at: place + 1 - distance) ifFalse: [ ^ 0 ].
	^ self lengthAt: place distance: distance from: 2
]

{ #category : 'initialization' }
LzmaFastParser >> startBlock [

	super startBlock.
	isAhead := false
]

{ #category : 'private' }
LzmaFastParser >> take: length distance: distance at: place seen: count [
	"The finder knows the first places of the match, and must hear of the others."

	stepLengths at: 1 put: length.
	stepDistances at: 1 put: distance.
	self skipFrom: place + count to: place + length - 1
]

{ #category : 'private' }
LzmaFastParser >> takeByte [

	stepLengths at: 1 put: 1.
	stepDistances at: 1 put: -1
]
