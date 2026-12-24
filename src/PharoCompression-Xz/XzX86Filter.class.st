"
I undo the filter for x86 and x86-64: CALL and JMP with a distance of 32 bits, if it is less than 16 MB.

Instructions can begin at any byte, and other bytes can look like one. `skipped` has a bit for each of the last places that looked like an instruction and was left as it is.
"
Class {
	#name : 'XzX86Filter',
	#superclass : 'XzCodeFilter',
	#instVars : [
		'skipped'
	],
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzX86Filter class >> alignment [

	^ 1
]

{ #category : 'accessing' }
XzX86Filter class >> filterId [

	^ 4
]

{ #category : 'accessing' }
XzX86Filter class >> filterName [

	^ 'x86'
]

{ #category : 'converting' }
XzX86Filter >> convert: size [
	"An instruction is one byte and an address of four, the lowest byte first. The address counts from the end of the instruction."

	| bytes index last mask |
	size <= 4 ifTrue: [ ^ 0 ].
	bytes := buffer.
	mask := skipped.
	last := 0.
	index := 0.
	[ index < (size - 4) ] whileTrue: [
			((bytes at: index + 1) bitAnd: 16rFE) = 16rE8 ifTrue: [
					mask := mask bitShift: last - index.
					last := index.
					(self isAddressAt: index after: mask)
						ifTrue: [
								self convertAddressAt: index after: mask.
								index := index + 4 ]
						ifFalse: [ mask := mask bitOr: 8 ] ].
			index := index + 1 ].
	skipped := mask bitShift: last - index.
	^ index
]

{ #category : 'converting' }
XzX86Filter >> convertAddressAt: index after: mask [

	| place address |
	place := position + index + 5.
	address := (buffer uint32AtOffset: index + 1) - place bitAnd: 16rFFFFFFFF.
	mask = 0 ifFalse: [
			| shift |
			shift := (mask bitAnd: 6) bitShift: 2.
			(self isHighByte: ((address bitShift: 0 - shift) bitAnd: 255)) ifTrue: [
				address := (address bitXor: (256 bitShift: shift) - 1) - place ] ].
	address := address bitAnd: 16r1FFFFFF.
	(address bitAnd: 16r1000000) = 0 ifFalse: [ address := address + 16rFE000000 ].
	buffer uint32AtOffset: index + 1 put: address
]

{ #category : 'initialization' }
XzX86Filter >> initialize [

	super initialize.
	skipped := 0
]

{ #category : 'testing' }
XzX86Filter >> isAddressAt: index after: mask [
	"Tell if the bytes after this place have been converted by the filter."

	(self isHighByte: (buffer at: index + 5)) ifFalse: [ ^ false ].
	mask = 0 ifTrue: [ ^ true ].
	^ mask <= 4 and: [ mask ~= 3 and: [ (self isHighByte: (buffer at: index + 2 + (mask bitShift: -1))) not ] ]
]

{ #category : 'testing' }
XzX86Filter >> isHighByte: aByte [
	"The highest byte of a distance that is less than 16 MB, forwards or backwards."

	^ aByte = 0 or: [ aByte = 255 ]
]
