"
I undo the filter for ARM with 32 bits: the instruction BL without a condition.
"
Class {
	#name : 'XzArmFilter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzArmFilter class >> alignment [

	^ 4
]

{ #category : 'accessing' }
XzArmFilter class >> filterId [

	^ 7
]

{ #category : 'accessing' }
XzArmFilter class >> filterName [

	^ 'ARM'
]

{ #category : 'converting' }
XzArmFilter >> convert: size [
	"The address counts instructions, from two after this one."

	| bytes end |
	bytes := buffer.
	end := size bitAnd: -4.
	0 to: end - 4 by: 4 do: [ :index |
			(bytes at: index + 4) = 16rEB ifTrue: [
					| address |
					address := ((bytes uint32AtOffset: index) bitAnd: 16rFFFFFF) * 4 - position - index - 8.
					bytes uint32AtOffset: index put: 16rEB000000 + ((address bitShift: -2) bitAnd: 16rFFFFFF) ] ].
	^ end
]
