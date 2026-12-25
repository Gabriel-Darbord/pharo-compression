"
I undo the filter for IA-64 (Itanium). Its instructions come in bundles of 16 bytes: 5 bits for the kind of the bundle, and three instructions of 41 bits. `BranchSlots` tells for each kind which of the three can be a branch, one bit each.
"
Class {
	#name : 'XzIa64Filter',
	#superclass : 'XzCodeFilter',
	#classVars : [
		'BranchSlots'
	],
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzIa64Filter class >> alignment [

	^ 16
]

{ #category : 'accessing' }
XzIa64Filter class >> filterId [

	^ 6
]

{ #category : 'accessing' }
XzIa64Filter class >> filterName [

	^ 'IA-64'
]

{ #category : 'class initialization' }
XzIa64Filter class >> initialize [

	BranchSlots := #[ 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 4 4 6 6 0 0 7 7 4 4 0 0 4 4 0 0 ]
]

{ #category : 'converting' }
XzIa64Filter >> convert: size [

	| end |
	end := size bitAnd: -16.
	0 to: end - 16 by: 16 do: [ :index |
			| slots |
			slots := BranchSlots at: ((buffer at: index + 1) bitAnd: 31) + 1.
			0 to: 2 do: [ :slot | ((slots bitShift: 0 - slot) bitAnd: 1) = 1 ifTrue: [ self convertSlot: slot at: index ] ] ].
	^ end
]

{ #category : 'converting' }
XzIa64Filter >> convertSlot: slot at: index [
	"The instruction and the bits around it are in six bytes. Its address has 20 bits together and one apart, and counts bundles."

	| bit place rest instruction source address |
	bit := slot * 41 + 5.
	place := index + (bit bitShift: -3).
	bit := bit bitAnd: 7.
	instruction := (buffer uint32AtOffset: place) + ((buffer at: place + 5) bitShift: 32) + ((buffer at: place + 6) bitShift: 40).
	rest := instruction bitAnd: (1 bitShift: bit) - 1.
	instruction := instruction bitShift: 0 - bit.
	(((instruction bitShift: -37) bitAnd: 15) = 5 and: [ ((instruction bitShift: -9) bitAnd: 7) = 0 ]) ifFalse: [ ^ self ].
	source := ((instruction bitShift: -13) bitAnd: 16rFFFFF) + (((instruction bitShift: -36) bitAnd: 1) bitShift: 20).
	address := ((source bitShift: 4) - position - index bitAnd: 16rFFFFFFFF) bitShift: -4.
	instruction := (instruction bitClear: (16r8FFFFF bitShift: 13)) + ((address bitAnd: 16rFFFFF) bitShift: 13)
	               + ((address bitAnd: 16r100000) bitShift: 16).
	instruction := (instruction bitShift: bit) + rest.
	buffer uint32AtOffset: place put: (instruction bitAnd: 16rFFFFFFFF).
	buffer at: place + 5 put: ((instruction bitShift: -32) bitAnd: 255).
	buffer at: place + 6 put: ((instruction bitShift: -40) bitAnd: 255)
]
