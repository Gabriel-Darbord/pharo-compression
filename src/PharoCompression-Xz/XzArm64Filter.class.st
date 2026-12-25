"
I undo the filter for ARM with 64 bits: BL, and ADRP for a distance of up to 512 MB.
"
Class {
	#name : 'XzArm64Filter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzArm64Filter class >> alignment [

	^ 4
]

{ #category : 'accessing' }
XzArm64Filter class >> filterId [

	^ 10
]

{ #category : 'accessing' }
XzArm64Filter class >> filterName [

	^ 'ARM64'
]

{ #category : 'converting' }
XzArm64Filter >> convert: size [

	| bytes end |
	bytes := buffer.
	end := size bitAnd: -4.
	0 to: end - 4 by: 4 do: [ :index |
			| highByte |
			highByte := bytes at: index + 4.
			(highByte bitAnd: 16rFC) = 16r94 ifTrue: [ self convertCallAt: index ].
			(highByte bitAnd: 16r9F) = 16r90 ifTrue: [ self convertPageAt: index ] ].
	^ end
]

{ #category : 'converting' }
XzArm64Filter >> convertCallAt: index [
	"BL has a distance of 26 bits, which counts instructions."

	| address |
	address := (buffer uint32AtOffset: index) - (position + index bitShift: -2).
	buffer uint32AtOffset: index put: 16r94000000 + (address bitAnd: 16r3FFFFFF)
]

{ #category : 'converting' }
XzArm64Filter >> convertPageAt: index [
	"ADRP has a distance of 21 bits, which counts pages of 4096 bytes. Its two lowest bits are apart. Only distances of 18 bits with their sign are converted."

	| instruction address |
	instruction := buffer uint32AtOffset: index.
	address := ((instruction bitShift: -29) bitAnd: 3) + ((instruction bitShift: -3) bitAnd: 16r1FFFFC).
	(address + 16r20000 bitAnd: 16r1C0000) = 0 ifFalse: [ ^ self ].
	address := address - ((position + index bitAnd: 16rFFFFFFFF) bitShift: -12).
	instruction := (instruction bitAnd: 16r9000001F) + ((address bitAnd: 3) bitShift: 29) + ((address bitAnd: 16r3FFFC) bitShift: 3).
	(address bitAnd: 16r20000) = 0 ifFalse: [ instruction := instruction bitOr: 16rE00000 ].
	buffer uint32AtOffset: index put: instruction
]
