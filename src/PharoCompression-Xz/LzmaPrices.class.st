"
I know what a match costs with the present probabilities. A price of 16 is one bit.

The tables take some time to compute and change slowly, so `update` runs only from time to time. They are flat arrays:

- `matchLengths`, `repeatLengths`: `longest` + 1 prices for each of the four positions
- `slots`: 64 prices for each of the four classes of lengths. The bits that are as likely 0 as 1 are included.
- `nearDistances`: the whole price of the distances under 128, for each class
- `lowBits`: the lowest four bits of a far distance

`BitPrices` has the price of a yes or no by its probability, in steps of 16.
"
Class {
	#name : 'LzmaPrices',
	#superclass : 'Object',
	#instVars : [
		'probabilities',
		'longest',
		'matchLengths',
		'repeatLengths',
		'slots',
		'nearDistances',
		'lowBits',
		'nodes'
	],
	#classVars : [
		'BitPrices'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
LzmaPrices class >> for: probabilities longest: aLength [

	^ self new setProbabilities: probabilities longest: aLength
]

{ #category : 'class initialization' }
LzmaPrices class >> initialize [

	BitPrices := (0 to: 127) collect: [ :step | (step * 16 + 8 / 2048.0 log: 2) * -16.0 ] as: Array.
	BitPrices := BitPrices collect: [ :each | each rounded ]
]

{ #category : 'accessing' }
LzmaPrices class >> slotOf: distance [
	"Twice the place of the highest bit, plus the next bit."

	| highest |
	distance < 4 ifTrue: [ ^ distance ].
	highest := distance highBit - 1.
	^ highest + highest + ((distance bitShift: 1 - highest) bitAnd: 1)
]

{ #category : 'accessing' }
LzmaPrices >> bitPrices [

	^ BitPrices
]

{ #category : 'accessing' }
LzmaPrices >> lowBits [

	^ lowBits
]

{ #category : 'accessing' }
LzmaPrices >> matchLengths [

	^ matchLengths
]

{ #category : 'accessing' }
LzmaPrices >> nearDistances [

	^ nearDistances
]

{ #category : 'computing' }
LzmaPrices >> priceOf: bit at: place [

	| probability |
	probability := probabilities at: place.
	^ BitPrices at: ((bit = 0
			    ifTrue: [ probability ]
			    ifFalse: [ 2048 - probability ]) bitShift: -4) + 1
]

{ #category : 'computing' }
LzmaPrices >> priceOfReversed: value bits: bits base: base [

	| symbol rest price |
	symbol := 1.
	rest := value.
	price := 0.
	bits timesRepeat: [
			| bit |
			bit := rest bitAnd: 1.
			rest := rest bitShift: -1.
			price := price + (self priceOf: bit at: base + symbol).
			symbol := symbol + symbol + bit ].
	^ price
]

{ #category : 'computing' }
LzmaPrices >> priceTree: base bits: bits from: start [
	"Put the price of each node of a tree into `nodes`. The values are in its second half."

	nodes at: 1 put: start.
	1 to: (1 bitShift: bits) - 1 do: [ :node |
			| price probability |
			price := nodes at: node.
			probability := probabilities at: base + node.
			nodes at: node + node put: price + (BitPrices at: (probability bitShift: -4) + 1).
			nodes at: node + node + 1 put: price + (BitPrices at: (2048 - probability bitShift: -4) + 1) ]
]

{ #category : 'accessing' }
LzmaPrices >> repeatLengths [

	^ repeatLengths
]

{ #category : 'initialization' }
LzmaPrices >> setProbabilities: anArray longest: aLength [

	probabilities := anArray.
	longest := aLength.
	matchLengths := Array new: aLength + 1 * 4 withAll: 0.
	repeatLengths := Array new: aLength + 1 * 4 withAll: 0.
	slots := Array new: 256 withAll: 0.
	nearDistances := Array new: 512 withAll: 0.
	lowBits := Array new: 16 withAll: 0.
	nodes := Array new: 512 withAll: 0
]

{ #category : 'accessing' }
LzmaPrices >> slots [

	^ slots
]

{ #category : 'computing' }
LzmaPrices >> update [

	self updateLengths: matchLengths base: 833.
	self updateLengths: repeatLengths base: 1347.
	0 to: 3 do: [ :lengthClass | self updateSlots: lengthClass ].
	self updateNearDistances.
	0 to: 15 do: [ :value | lowBits at: value + 1 put: (self priceOfReversed: value bits: 4 base: 817) ]
]

{ #category : 'computing' }
LzmaPrices >> updateLengths: table base: base [
	"The three trees are for the lengths from 2, from 10 and from 18 on."

	| short middle long |
	short := self priceOf: 0 at: base.
	middle := (self priceOf: 1 at: base) + (self priceOf: 0 at: base + 1).
	long := (self priceOf: 1 at: base) + (self priceOf: 1 at: base + 1).
	self priceTree: base + 258 bits: 8 from: long.
	0 to: 3 do: [ :position |
	18 to: longest do: [ :length | table at: longest + 1 * position + length + 1 put: (nodes at: 256 + length - 18) ] ].
	0 to: 3 do: [ :position |
			| start |
			start := longest + 1 * position + 1.
			self priceTree: base + 2 + (position bitShift: 3) bits: 3 from: short.
			2 to: 9 do: [ :length | table at: start + length put: (nodes at: 6 + length) ].
			self priceTree: base + 130 + (position bitShift: 3) bits: 3 from: middle.
			10 to: 17 do: [ :length | table at: start + length put: (nodes at: length - 2) ] ]
]

{ #category : 'computing' }
LzmaPrices >> updateNearDistances [

	0 to: 127 do: [ :distance |
			| slot rest |
			slot := self class slotOf: distance.
			rest := slot < 4
				        ifTrue: [ 0 ]
				        ifFalse: [
						        | bits base |
						        bits := (slot bitShift: -1) - 1.
						        base := 2 + (slot bitAnd: 1) bitShift: bits.
						        self priceOfReversed: distance - base bits: bits base: 688 + base - slot ].
			0 to: 3 do: [ :lengthClass |
			nearDistances at: lengthClass * 128 + distance + 1 put: (slots at: lengthClass * 64 + slot + 1) + rest ] ]
]

{ #category : 'computing' }
LzmaPrices >> updateSlots: lengthClass [
	"From the slot 14 on, a distance has bits between the slot and the lowest four that cost 16 each."

	self priceTree: 433 + (lengthClass bitShift: 6) bits: 6 from: 0.
	0 to: 63 do: [ :slot |
			slots at: lengthClass * 64 + slot + 1 put: (nodes at: 64 + slot) + (slot < 14
					 ifTrue: [ 0 ]
					 ifFalse: [ (slot bitShift: -1) - 5 * 16 ]) ]
]
