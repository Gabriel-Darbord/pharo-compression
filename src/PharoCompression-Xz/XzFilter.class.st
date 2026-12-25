"
I undo a filter of the format xz. A filter changes bytes before they are compressed, so that LZMA finds more matches. Its result is as long as its input.

	filter := XzDeltaFilter withProperties: #[ 0 ].
	filter take: #[ 1 1 1 1 ] from: 1 to: 4 isLast: true.
	filter buffer first: filter limit. ""#[ 1 2 3 4 ]""

`take:from:to:isLast:` gives me the next bytes. After it, `buffer` has the finished ones, up to `limit`. Some filters need several bytes together, so I keep the last few until more come. At the very end, they stay as they are.

A subclass implements `convert:`. It changes the first bytes of `buffer` in place, and answers how many are finished.
"
Class {
	#name : 'XzFilter',
	#superclass : 'Object',
	#instVars : [
		'buffer',
		'limit',
		'done',
		'position'
	],
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'testing' }
XzFilter class >> acceptsProperties: aByteArray [
	"Tell if a file may have these bytes for the options of the filter."

	^ self subclassResponsibility
]

{ #category : 'finding' }
XzFilter class >> classFor: anInteger [
	"Answer nil if no filter here has this number."

	^ self allSubclasses detect: [ :each | each filterId = anInteger ] ifNone: [ nil ]
]

{ #category : 'accessing' }
XzFilter class >> filterId [
	"The number that a file has for the filter, or nil if I am abstract."

	^ nil
]

{ #category : 'accessing' }
XzFilter class >> filterName [

	^ self subclassResponsibility
]

{ #category : 'testing' }
XzFilter class >> isAbstract [

	^ self == XzFilter
]

{ #category : 'instance creation' }
XzFilter class >> withProperties: aByteArray [

	^ self new
		  setProperties: aByteArray;
		  yourself
]

{ #category : 'accessing' }
XzFilter >> buffer [

	^ buffer
]

{ #category : 'converting' }
XzFilter >> convert: size [
	"Change the first bytes of the buffer in place. Answer how many are finished."

	self subclassResponsibility
]

{ #category : 'initialization' }
XzFilter >> initialize [

	super initialize.
	buffer := #[  ].
	limit := 0.
	done := 0.
	position := 0
]

{ #category : 'accessing' }
XzFilter >> limit [
	"The bytes of the buffer up to this place are finished."

	^ done
]

{ #category : 'initialization' }
XzFilter >> setProperties: aByteArray [

	self subclassResponsibility
]

{ #category : 'converting' }
XzFilter >> take: bytes from: start to: end isLast: isLast [
	"The finished bytes of the last time are used. Put the others in front, then the new ones."

	| kept size old |
	kept := limit - done.
	size := kept + end - start + 1.
	old := buffer.
	size > buffer size ifTrue: [ buffer := ByteArray new: size + 64 ].
	buffer
		replaceFrom: 1
		to: kept
		with: old
		startingAt: done + 1.
	buffer
		replaceFrom: kept + 1
		to: size
		with: bytes
		startingAt: start.
	limit := size.
	done := self convert: size.
	position := position + done bitAnd: 16rFFFFFFFF.
	isLast ifTrue: [ done := size ]
]
