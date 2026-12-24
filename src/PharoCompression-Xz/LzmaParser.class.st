"
I choose how to write the next bytes: which matches to take, and where to write a byte as it is.

`planFrom:` makes a few steps. A step has a length, and the distance of its match or -1 for a byte. A length of 1 with a distance is a byte that is equal to the one at the last distance, which LZMA can write in a short form.
"
Class {
	#name : 'LzmaParser',
	#superclass : 'Object',
	#instVars : [
		'data',
		'end',
		'finder',
		'writer',
		'niceLength',
		'stepLengths',
		'stepDistances',
		'stepCount'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
LzmaParser class >> finder: aFinder writer: aWriter [

	^ self new
		  setFinder: aFinder writer: aWriter;
		  yourself
]

{ #category : 'accessing' }
LzmaParser >> data: aByteArray end: anInteger [

	data := aByteArray.
	end := anInteger.
	finder data: aByteArray end: anInteger
]

{ #category : 'accessing' }
LzmaParser >> distanceOfStep: anInteger [

	^ stepDistances at: anInteger
]

{ #category : 'accessing' }
LzmaParser >> finder [

	^ finder
]

{ #category : 'private' }
LzmaParser >> lengthAt: place distance: distance from: start [
	"The number of bytes that are equal to those at the distance, if the first ones are known to be."

	| length limit |
	length := start.
	limit := end - place min: 273.
	[ length < limit and: [ (data at: place + length + 1) = (data at: place + length - distance) ] ] whileTrue: [
		length := length + 1 ].
	^ length
]

{ #category : 'accessing' }
LzmaParser >> lengthOfStep: anInteger [

	^ stepLengths at: anInteger
]

{ #category : 'accessing' }
LzmaParser >> longestPlan [
	"The largest number of steps in a plan."

	^ self subclassResponsibility
]

{ #category : 'planning' }
LzmaParser >> planFrom: place [
	"Fill the steps for the next bytes. The place counts from 0."

	self subclassResponsibility
]

{ #category : 'initialization' }
LzmaParser >> setFinder: aFinder writer: aWriter [

	finder := aFinder.
	writer := aWriter.
	niceLength := aFinder niceLength.
	stepLengths := Array new: self longestPlan withAll: 0.
	stepDistances := Array new: self longestPlan withAll: 0.
	stepCount := 0
]

{ #category : 'private' }
LzmaParser >> skipFrom: start to: last [

	start to: last do: [ :each | finder skipAt: each ]
]

{ #category : 'initialization' }
LzmaParser >> startBlock [
	"The next bytes have nothing to do with those before."

	stepCount := 0.
	finder forgetAll
]

{ #category : 'accessing' }
LzmaParser >> stepCount [

	^ stepCount
]
