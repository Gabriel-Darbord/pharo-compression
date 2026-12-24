"
I write bytes and matches as LZMA data. `LzmaReader` tells how the format works, and how `probabilities` is laid out.

A byte or a match becomes a row of yes or no decisions. I first collect them in `decisions`: twice the place of the probability, plus 1 for yes. A place of 0 stands for a bit that is as likely 0 as 1. Then `encode` makes a number of them, in one fast loop.

The number is between `low` and `low + range`. Its highest byte goes to `buffer` as soon as only a carry can still change it.

I always use the same properties, which are those of xz: the three highest bits of the last byte choose the context of a byte, and the two lowest of the position count for the other decisions.
"
Class {
	#name : 'LzmaWriter',
	#superclass : 'Object',
	#instVars : [
		'data',
		'probabilities',
		'state',
		'distance0',
		'distance1',
		'distance2',
		'distance3',
		'decisions',
		'count',
		'buffer',
		'size',
		'low',
		'range'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'private' }
LzmaWriter >> add: place bit: bit [

	decisions at: (count := count + 1) put: place + place + bit
]

{ #category : 'accessing' }
LzmaWriter >> buffer [

	^ buffer
]

{ #category : 'private' }
LzmaWriter >> carry: lastIndex [
	"Add 1 to the bytes that are already written. There is always one that is not 255 before the first byte."

	| index |
	index := lastIndex.
	[ (buffer at: index) = 255 ] whileTrue: [
			buffer at: index put: 0.
			index := index - 1 ].
	buffer at: index put: (buffer at: index) + 1
]

{ #category : 'accessing' }
LzmaWriter >> data: aByteArray [

	data := aByteArray
]

{ #category : 'accessing' }
LzmaWriter >> distance0 [

	^ distance0
]

{ #category : 'accessing' }
LzmaWriter >> distance1 [

	^ distance1
]

{ #category : 'accessing' }
LzmaWriter >> distance2 [

	^ distance2
]

{ #category : 'accessing' }
LzmaWriter >> distance3 [

	^ distance3
]

{ #category : 'writing' }
LzmaWriter >> encode [
	"Turn the waiting decisions into bytes, and correct the probabilities as a reader does."

	| probs range2 low2 out index |
	probs := probabilities.
	range2 := range.
	low2 := low.
	out := buffer.
	index := size.
	1 to: count do: [ :each |
			| decision p |
			decision := decisions at: each.
			range2 < 16r1000000 ifTrue: [
					range2 := range2 bitShift: 8.
					low2 > 16rFFFFFFFF ifTrue: [ self carry: index ].
					index := index + 1.
					out at: index put: ((low2 bitShift: -24) bitAnd: 255).
					low2 := (low2 bitAnd: 16rFFFFFF) bitShift: 8 ].
			p := decision bitShift: -1.
			p = 0
				ifTrue: [
						range2 := range2 bitShift: -1.
						decision = 1 ifTrue: [ low2 := low2 + range2 ] ]
				ifFalse: [
						| probability bound |
						probability := probs at: p.
						bound := (range2 bitShift: -11) * probability.
						(decision bitAnd: 1) = 0
							ifTrue: [
									range2 := bound.
									probs at: p put: probability + (2048 - probability bitShift: -5) ]
							ifFalse: [
									range2 := range2 - bound.
									low2 := low2 + bound.
									probs at: p put: probability - (probability bitShift: -5) ] ] ].
	count := 0.
	range := range2.
	low := low2.
	size := index
]

{ #category : 'writing' }
LzmaWriter >> finishNumber [
	"The last bytes make the number exact, so that nothing is left in the reader."

	self encode.
	range < 16r1000000 ifTrue: [ self writeHighByte ].
	4 timesRepeat: [ self writeHighByte ]
]

{ #category : 'private' }
LzmaWriter >> finishRepeat: length at: place [

	self writeLength: length base: 1347 at: place.
	state := state < 7
		         ifTrue: [ 8 ]
		         ifFalse: [ 11 ]
]

{ #category : 'initialization' }
LzmaWriter >> initialize [

	super initialize.
	probabilities := Array new: 1860 + (768 * 8).
	decisions := Array new: 2048 withAll: 0.
	count := 0.
	buffer := ByteArray new: 65536 + 1024.
	self reset
]

{ #category : 'accessing' }
LzmaWriter >> probabilities [

	^ probabilities
]

{ #category : 'initialization' }
LzmaWriter >> reset [
	"Forget what the data was like."

	probabilities atAllPut: 1024.
	state := 0.
	distance0 := distance1 := distance2 := distance3 := 0
]

{ #category : 'accessing' }
LzmaWriter >> size [
	"The number of bytes in the buffer."

	^ size
]

{ #category : 'writing' }
LzmaWriter >> startNumber [
	"The first byte of LZMA data is always 0."

	low := 0.
	range := 16rFFFFFFFF.
	buffer at: 1 put: 0.
	size := 1
]

{ #category : 'accessing' }
LzmaWriter >> state [

	^ state
]

{ #category : 'private' }
LzmaWriter >> useDistance: distance [
	"Put it before the others. If it was one of them, those after it stay."

	distance = distance1 ifFalse: [
			distance = distance2 ifFalse: [ distance3 := distance2 ].
			distance2 := distance1 ].
	distance1 := distance0.
	distance0 := distance
]

{ #category : 'private' }
LzmaWriter >> writeByteAt: place [

	| byte base symbol |
	self add: 1 + (state bitShift: 4) + (place bitAnd: 3) bit: 0.
	byte := data at: place + 1.
	base := 1861.
	place > 0 ifTrue: [ base := base + (((data at: place) bitShift: -5) * 768) ].
	symbol := byte + 256.
	state < 7
		ifTrue: [
				-7 to: 0 do: [ :shift |
				decisions at: (count := count + 1) put: base + (symbol bitShift: shift - 1) * 2 + ((symbol bitShift: shift) bitAnd: 1) ] ]
		ifFalse: [ self writeSymbol: symbol besides: (data at: place - distance0) base: base ].
	state := state < 4
		         ifTrue: [ 0 ]
		         ifFalse: [
				         state - (state < 10
					          ifTrue: [ 3 ]
					          ifFalse: [ 6 ]) ]
]

{ #category : 'private' }
LzmaWriter >> writeDistance: distance class: lengthClass [
	"The slot has the size and the two highest bits."

	| slot count2 base |
	slot := LzmaPrices slotOf: distance.
	self writeTree: slot bits: 6 base: 433 + (lengthClass bitShift: 6).
	slot < 4 ifTrue: [ ^ self ].
	count2 := (slot bitShift: -1) - 1.
	base := 2 + (slot bitAnd: 1) bitShift: count2.
	slot < 14 ifTrue: [ ^ self writeReversed: distance - base bits: count2 base: 688 + base - slot ].
	1 - count2 to: -4 do: [ :shift | self add: 0 bit: ((distance bitShift: shift) bitAnd: 1) ].
	self writeReversed: (distance bitAnd: 15) bits: 4 base: 817
]

{ #category : 'private' }
LzmaWriter >> writeHighByte [

	low > 16rFFFFFFFF ifTrue: [ self carry: size ].
	buffer at: (size := size + 1) put: ((low bitShift: -24) bitAnd: 255).
	low := (low bitAnd: 16rFFFFFF) bitShift: 8
]

{ #category : 'private' }
LzmaWriter >> writeLength: length base: base at: place [

	length < 10 ifTrue: [
			self add: base bit: 0.
			^ self writeTree: length - 2 bits: 3 base: base + 2 + ((place bitAnd: 3) bitShift: 3) ].
	self add: base bit: 1.
	length < 18 ifTrue: [
			self add: base + 1 bit: 0.
			^ self writeTree: length - 10 bits: 3 base: base + 130 + ((place bitAnd: 3) bitShift: 3) ].
	self add: base + 1 bit: 1.
	self writeTree: length - 18 bits: 8 base: base + 258
]

{ #category : 'private' }
LzmaWriter >> writeMatch: length distance: distance at: place [

	self add: 193 + state bit: 0.
	self writeLength: length base: 833 at: place.
	self writeDistance: distance class: (length - 2 min: 3).
	distance3 := distance2.
	distance2 := distance1.
	distance1 := distance0.
	distance0 := distance.
	state := state < 7
		         ifTrue: [ 7 ]
		         ifFalse: [ 10 ]
]

{ #category : 'private' }
LzmaWriter >> writeRepeat0: length at: place [

	self add: 193 + state bit: 1.
	self add: 205 + state bit: 0.
	self add: 241 + (state bitShift: 4) + (place bitAnd: 3) bit: 1.
	self finishRepeat: length at: place
]

{ #category : 'private' }
LzmaWriter >> writeRepeat1: length at: place [

	self add: 193 + state bit: 1.
	self add: 205 + state bit: 1.
	self add: 217 + state bit: 0.
	self useDistance: distance1.
	self finishRepeat: length at: place
]

{ #category : 'private' }
LzmaWriter >> writeRepeat2: length at: place [

	self add: 193 + state bit: 1.
	self add: 205 + state bit: 1.
	self add: 217 + state bit: 1.
	self add: 229 + state bit: 0.
	self useDistance: distance2.
	self finishRepeat: length at: place
]

{ #category : 'private' }
LzmaWriter >> writeRepeat3: length at: place [

	self add: 193 + state bit: 1.
	self add: 205 + state bit: 1.
	self add: 217 + state bit: 1.
	self add: 229 + state bit: 1.
	self useDistance: distance3.
	self finishRepeat: length at: place
]

{ #category : 'private' }
LzmaWriter >> writeReversed: value bits: bits base: base [
	"The lowest bit first."

	| symbol |
	symbol := 1.
	0 to: bits - 1 do: [ :shift |
			| bit |
			bit := (value bitShift: 0 - shift) bitAnd: 1.
			self add: base + symbol bit: bit.
			symbol := symbol + symbol + bit ]
]

{ #category : 'private' }
LzmaWriter >> writeShortRepeatAt: place [

	self add: 1 + (state bitShift: 4) + (place bitAnd: 3) bit: 1.
	self add: 193 + state bit: 1.
	self add: 205 + state bit: 0.
	self add: 241 + (state bitShift: 4) + (place bitAnd: 3) bit: 0.
	state := state < 7
		         ifTrue: [ 9 ]
		         ifFalse: [ 11 ]
]

{ #category : 'writing' }
LzmaWriter >> writeStep: length distance: distance at: place [
	"The place counts from 0, and is the one of the next byte. If my state was reset, the distance may no longer be one of the last ones. The step is still right."

	count > 512 ifTrue: [ self encode ].
	distance < 0 ifTrue: [ ^ self writeByteAt: place ].
	length = 1 ifTrue: [
			^ distance = distance0
				  ifTrue: [ self writeShortRepeatAt: place ]
				  ifFalse: [ self writeByteAt: place ] ].
	self add: 1 + (state bitShift: 4) + (place bitAnd: 3) bit: 1.
	distance = distance0 ifTrue: [ ^ self writeRepeat0: length at: place ].
	distance = distance1 ifTrue: [ ^ self writeRepeat1: length at: place ].
	distance = distance2 ifTrue: [ ^ self writeRepeat2: length at: place ].
	distance = distance3 ifTrue: [ ^ self writeRepeat3: length at: place ].
	self writeMatch: length distance: distance at: place
]

{ #category : 'private' }
LzmaWriter >> writeSymbol: symbol besides: expected base: base [
	"The byte that would continue the last match says something about this one, up to the first bit that differs."

	| offset match |
	offset := 256.
	match := expected.
	-7 to: 0 do: [ :shift |
			| bit expectedBit |
			match := match bitShift: 1.
			expectedBit := match bitAnd: offset.
			bit := (symbol bitShift: shift) bitAnd: 1.
			decisions at: (count := count + 1) put: base + offset + expectedBit + (symbol bitShift: shift - 1) * 2 + bit.
			offset := bit = 0
				          ifTrue: [ offset - expectedBit ]
				          ifFalse: [ expectedBit ] ]
]

{ #category : 'private' }
LzmaWriter >> writeTree: value bits: bits base: base [
	"The highest bit first."

	| symbol |
	symbol := value + (1 bitShift: bits).
	1 - bits to: 0 do: [ :shift | self add: base + (symbol bitShift: shift - 1) bit: ((symbol bitShift: shift) bitAnd: 1) ]
]
