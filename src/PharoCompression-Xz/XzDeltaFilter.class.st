"
I undo the delta filter: each byte is stored as its difference to the one `distance` places before it. It helps for sounds, pictures without compression, and tables of numbers.

`history` has the last `distance` bytes of the original.
"
Class {
	#name : 'XzDeltaFilter',
	#superclass : 'XzFilter',
	#instVars : [
		'distance',
		'history'
	],
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'testing' }
XzDeltaFilter class >> acceptsProperties: aByteArray [

	^ aByteArray size = 1
]

{ #category : 'accessing' }
XzDeltaFilter class >> filterId [

	^ 3
]

{ #category : 'accessing' }
XzDeltaFilter class >> filterName [

	^ 'delta'
]

{ #category : 'converting' }
XzDeltaFilter >> convert: size [

	| bytes |
	bytes := buffer.
	1 to: (size min: distance) do: [ :index | bytes at: index put: ((bytes at: index) + (history at: index) bitAnd: 255) ].
	distance + 1 to: size do: [ :index | bytes at: index put: ((bytes at: index) + (bytes at: index - distance) bitAnd: 255) ].
	self remember: size.
	^ size
]

{ #category : 'accessing' }
XzDeltaFilter >> distance [

	^ distance
]

{ #category : 'converting' }
XzDeltaFilter >> remember: size [

	| kept |
	kept := distance - size max: 0.
	history
		replaceFrom: 1
		to: kept
		with: history
		startingAt: size + 1.
	history
		replaceFrom: kept + 1
		to: distance
		with: buffer
		startingAt: size - (distance - kept) + 1
]

{ #category : 'initialization' }
XzDeltaFilter >> setProperties: aByteArray [

	distance := aByteArray first + 1.
	history := ByteArray new: distance
]
