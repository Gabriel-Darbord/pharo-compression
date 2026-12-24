"
I undo the filter for ARM Thumb: BL, which is a pair of instructions of 16 bits.
"
Class {
	#name : 'XzArmThumbFilter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzArmThumbFilter class >> alignment [

	^ 2
]

{ #category : 'accessing' }
XzArmThumbFilter class >> filterId [

	^ 8
]

{ #category : 'accessing' }
XzArmThumbFilter class >> filterName [

	^ 'ARM Thumb'
]

{ #category : 'converting' }
XzArmThumbFilter >> convert: size [

	| index |
	index := 0.
	[ index <= (size - 4) ] whileTrue: [
			(((buffer at: index + 2) bitAnd: 16rF8) = 16rF0 and: [ ((buffer at: index + 4) bitAnd: 16rF8) = 16rF8 ]) ifTrue: [
					self convertPairAt: index.
					index := index + 2 ].
			index := index + 2 ].
	^ index
]

{ #category : 'converting' }
XzArmThumbFilter >> convertPairAt: index [
	"Each half has 11 bits of the address, the high ones first. The address counts from four bytes after the first half."

	| pair address |
	pair := buffer uint32AtOffset: index.
	address := ((pair bitAnd: 16r7FF) bitShift: 11) + ((pair bitShift: -16) bitAnd: 16r7FF).
	address := address * 2 - position - index - 4 bitShift: -1.
	buffer
		uint32AtOffset: index
		put: 16rF800F000 + ((address bitShift: -11) bitAnd: 16r7FF) + ((address bitAnd: 16r7FF) bitShift: 16)
]
