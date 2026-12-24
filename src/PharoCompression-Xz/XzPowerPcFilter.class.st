"
I undo the filter for PowerPC with the highest byte first: the instruction bl.
"
Class {
	#name : 'XzPowerPcFilter',
	#superclass : 'XzCodeFilter',
	#category : 'PharoCompression-Xz-Filters',
	#package : 'PharoCompression-Xz',
	#tag : 'Filters'
}

{ #category : 'accessing' }
XzPowerPcFilter class >> alignment [

	^ 4
]

{ #category : 'accessing' }
XzPowerPcFilter class >> filterId [

	^ 5
]

{ #category : 'accessing' }
XzPowerPcFilter class >> filterName [

	^ 'PowerPC'
]

{ #category : 'converting' }
XzPowerPcFilter >> convert: size [

	| bytes end |
	bytes := buffer.
	end := size bitAnd: -4.
	0 to: end - 4 by: 4 do: [ :index |
			(((bytes at: index + 1) bitAnd: 16rFC) = 16r48 and: [ ((bytes at: index + 4) bitAnd: 3) = 1 ]) ifTrue: [
					| address |
					address := (bytes unsignedLongAt: index + 1 bigEndian: true) - 1 - position - index bitAnd: 16r3FFFFFC.
					bytes unsignedLongAt: index + 1 put: 16r48000001 + address bigEndian: true ] ].
	^ end
]
