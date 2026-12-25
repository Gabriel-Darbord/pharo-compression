"
I undo the filter for RISC-V: JAL, and AUIPC together with the instruction after it.

The filter stores a pair with AUIPC in a form of its own: AUIPC with the register x2, 20 bits of the second instruction, then the address with the highest byte first. Data that already looks like this is changed too, in another way, so that nothing gets lost. This is why there are two ways back.

The filter came with version 5.6 of xz. Older versions do not know it.
"
Class {
	#name : 'XzRiscVFilter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzRiscVFilter class >> alignment [

	^ 2
]

{ #category : 'accessing' }
XzRiscVFilter class >> filterId [

	^ 11
]

{ #category : 'accessing' }
XzRiscVFilter class >> filterName [

	^ 'RISC-V'
]

{ #category : 'converting' }
XzRiscVFilter >> convert: size [
	"Instructions have two or four bytes."

	| index |
	index := 0.
	[ index <= (size - 8) ] whileTrue: [
			| byte |
			byte := buffer at: index + 1.
			index := index + (byte = 16rEF
				          ifTrue: [ self convertJumpAt: index ]
				          ifFalse: [
						          (byte bitAnd: 127) = 16r17
							          ifTrue: [ self convertPairAt: index ]
							          ifFalse: [ 2 ] ]) ].
	^ index
]

{ #category : 'converting' }
XzRiscVFilter >> convertFalsePair: first at: index [
	"A pair as programs have it. The filter does not leave such ones, so before it, this one looked like a stored pair. Give it this look again."

	| second |
	second := buffer uint32AtOffset: index + 4.
	(((first bitShift: 8) bitXor: second - 3) bitAnd: 16rF8003) = 0 ifFalse: [ ^ 6 ].
	buffer uint32AtOffset: index put: 16r117 + ((second bitShift: 12) bitAnd: 16rFFFFF000).
	buffer uint32AtOffset: index + 4 put: (first bitAnd: 16rFFFFF000) + (second bitShift: -20).
	^ 8
]

{ #category : 'converting' }
XzRiscVFilter >> convertJumpAt: index [
	"JAL, if it keeps the way back in x1 or x5. Its address has 20 bits, in an order of its own. The filter stores them in order, the highest first. Answer how far to go on."

	| byte address |
	byte := buffer at: index + 2.
	(byte bitAnd: 16r0D) = 0 ifFalse: [ ^ 2 ].
	address := ((byte bitAnd: 16rF0) bitShift: 13) + ((buffer at: index + 3) bitShift: 9) + ((buffer at: index + 4) bitShift: 1).
	address := address - position - index bitAnd: 16rFFFFFFFF.
	buffer at: index + 2 put: (byte bitAnd: 15) + ((address bitShift: -8) bitAnd: 16rF0).
	buffer
		at: index + 3
		put: ((address bitShift: -16) bitAnd: 15) + ((address bitShift: -7) bitAnd: 16) + ((address bitShift: 4) bitAnd: 16rE0).
	buffer at: index + 4 put: ((address bitShift: -4) bitAnd: 127) + ((address bitShift: -13) bitAnd: 128).
	^ 4
]

{ #category : 'converting' }
XzRiscVFilter >> convertPairAt: index [
	"AUIPC. Answer how far to go on."

	| first |
	first := buffer uint32AtOffset: index.
	^ (first bitAnd: 16rE80) = 0
		  ifTrue: [ self convertStoredPair: first at: index ]
		  ifFalse: [ self convertFalsePair: first at: index ]
]

{ #category : 'converting' }
XzRiscVFilter >> convertStoredPair: first at: index [
	"The second instruction has the 12 lowest bits of the distance, with a sign. The first one makes up for it."

	| register address |
	register := first bitShift: -27.
	((first bitAnd: 16r3FFF) = 16r3117 and: [ (register bitAnd: 16r1D) ~= 0 ]) ifFalse: [ ^ 4 ].
	address := (buffer unsignedLongAt: index + 5 bigEndian: true) - position - index bitAnd: 16rFFFFFFFF.
	buffer uint32AtOffset: index put: 16r17 + (register bitShift: 7) + (address + 16r800 bitAnd: 16rFFFFF000).
	buffer uint32AtOffset: index + 4 put: (first bitShift: -12) + ((address bitAnd: 16rFFF) bitShift: 20).
	^ 8
]
