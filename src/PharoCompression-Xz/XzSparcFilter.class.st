"
I undo the filter for SPARC: the instruction call, with a distance of up to 16 MB.
"
Class {
	#name : 'XzSparcFilter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzSparcFilter class >> alignment [

	^ 4
]

{ #category : 'accessing' }
XzSparcFilter class >> filterId [

	^ 9
]

{ #category : 'accessing' }
XzSparcFilter class >> filterName [

	^ 'SPARC'
]

{ #category : 'converting' }
XzSparcFilter >> convert: size [
	"The address counts instructions and has 23 bits with its sign."

	| bytes end |
	bytes := buffer.
	end := size bitAnd: -4.
	0 to: end - 4 by: 4 do: [ :index |
			| start |
			start := ((bytes at: index + 1) bitShift: 2) + ((bytes at: index + 2) bitShift: -6).
			(start = 16r100 or: [ start = 16r1FF ]) ifTrue: [
					| address |
					address := (bytes unsignedLongAt: index + 1 bigEndian: true) * 4 - position - index bitShift: -2.
					address := (address bitAnd: 16r3FFFFF) + ((address bitAnd: 16r400000) = 0
						            ifTrue: [ 16r40000000 ]
						            ifFalse: [ 16r7FC00000 ]).
					bytes unsignedLongAt: index + 1 put: address bigEndian: true ] ].
	^ end
]
