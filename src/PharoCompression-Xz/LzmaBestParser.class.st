"
I look for the cheapest way to write the next bytes, as if places were towns and each byte or match a road between two of them.

For each place I keep the lowest cost to get there, and the last step of this way: `costs`, `lengths` and `distances`. From a place, I try a byte, a match at each of the last four distances, and all matches of the finder, in each length. What the steps cost comes from `LzmaPrices`. The state of LZMA and its last four distances depend on the way, so they are kept for each place too.

A plan ends where all ways meet, or at a match that is long enough to take it without looking further.

The node 1 stands for the first place of a plan, and the others for the places after it. `last` is the farthest node that has a way.
"
Class {
	#name : 'LzmaBestParser',
	#superclass : 'LzmaParser',
	#instVars : [
		'prices',
		'pricedPlace',
		'costs',
		'lengths',
		'distances',
		'states',
		'distances0',
		'distances1',
		'distances2',
		'distances3',
		'last'
	],
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'private' }
LzmaBestParser >> arriveAt: node [
	"The best way to this node is known now. Set the state and the last distances that it leads to."

	| length distance from state first second third |
	length := lengths at: node.
	distance := distances at: node.
	from := node - length.
	state := states at: from.
	first := distances0 at: from.
	second := distances1 at: from.
	third := distances2 at: from.
	(distance < 0 or: [ distance = first ]) ifTrue: [
			states at: node put: (distance < 0
					 ifTrue: [ self stateAfterByte: state ]
					 ifFalse: [
							 state < 7
								 ifTrue: [
										 length = 1
											 ifTrue: [ 9 ]
											 ifFalse: [ 8 ] ]
								 ifFalse: [ 11 ] ]).
			distances0 at: node put: first.
			distances1 at: node put: second.
			distances2 at: node put: third.
			distances3 at: node put: (distances3 at: from).
			^ self ].
	distances0 at: node put: distance.
	distances1 at: node put: first.
	distance = second
		ifTrue: [
				distances2 at: node put: third.
				distances3 at: node put: (distances3 at: from) ]
		ifFalse: [
				distances2 at: node put: second.
				distances3 at: node put: (distance = third
						 ifTrue: [ distances3 at: from ]
						 ifFalse: [ third ]) ].
	states at: node put: ((distance = second or: [ distance = third or: [ distance = (distances3 at: from) ] ])
			 ifTrue: [
					 state < 7
						 ifTrue: [ 8 ]
						 ifFalse: [ 11 ] ]
			 ifFalse: [
					 state < 7
						 ifTrue: [ 7 ]
						 ifFalse: [ 10 ] ])
]

{ #category : 'private' }
LzmaBestParser >> collectStepsTo: anInteger [
	"Go back from this node to the first, then put the steps the right way round."

	| node count |
	count := 0.
	node := anInteger.
	[ node > 1 ] whileTrue: [
			count := count + 1.
			node := node - (lengths at: node) ].
	stepCount := count.
	node := anInteger.
	[ node > 1 ] whileTrue: [
			stepLengths at: count put: (lengths at: node).
			stepDistances at: count put: (distances at: node).
			count := count - 1.
			node := node - (lengths at: node) ]
]

{ #category : 'private' }
LzmaBestParser >> isLongRepeat: distance at: here [

	^ distance < here and: [
		  (data at: here + 1) = (data at: here - distance) and: [ (self lengthAt: here distance: distance from: 1) >= niceLength ] ]
]

{ #category : 'private' }
LzmaBestParser >> leave: node at: here count: count [
	"Try each step from this node."

	| state position base cost distance byteCost matchCost repeated |
	state := states at: node.
	position := here bitAnd: 3.
	base := 1 + (state bitShift: 4) + position.
	cost := costs at: node.
	distance := distances0 at: node.
	self reach: node + 1.
	byteCost := cost + (prices priceOf: 0 at: base) + (self priceOfByteAt: here node: node).
	byteCost < (costs at: node + 1) ifTrue: [
			self
				setNode: node + 1
				cost: byteCost
				length: 1
				distance: -1 ].
	matchCost := cost + (prices priceOf: 1 at: base).
	(distance < here and: [ (data at: here + 1) = (data at: here - distance) ]) ifTrue: [
			byteCost := matchCost + (prices priceOf: 1 at: 193 + state) + (prices priceOf: 0 at: 205 + state)
			            + (prices priceOf: 0 at: 240 + base).
			byteCost < (costs at: node + 1) ifTrue: [
					self
						setNode: node + 1
						cost: byteCost
						length: 1
						distance: distance ] ].
	end - here < 2 ifTrue: [ ^ self ].
	repeated := self tryRepeatsFrom: node at: here cost: matchCost + (prices priceOf: 1 at: 193 + state).
	count = 0 ifTrue: [ ^ self ].
	self
		tryMatches: count
		from: node
		longerThan: (repeated max: 1)
		cost: matchCost + (prices priceOf: 0 at: 193 + state)
		position: position
]

{ #category : 'private' }
LzmaBestParser >> longRepeatAt: here node: node [
	"Answer one of the last distances with a match that is long enough, or -1."

	| distance |
	end - here < niceLength ifTrue: [ ^ -1 ].
	distance := distances0 at: node.
	(self isLongRepeat: distance at: here) ifTrue: [ ^ distance ].
	distance := distances1 at: node.
	(self isLongRepeat: distance at: here) ifTrue: [ ^ distance ].
	distance := distances2 at: node.
	(self isLongRepeat: distance at: here) ifTrue: [ ^ distance ].
	distance := distances3 at: node.
	(self isLongRepeat: distance at: here) ifTrue: [ ^ distance ].
	^ -1
]

{ #category : 'accessing' }
LzmaBestParser >> longestPlan [

	^ 4096
]

{ #category : 'planning' }
LzmaBestParser >> planFrom: place [

	| node |
	self updatePricesAt: place.
	self setFirstNode.
	node := last := 1.
	[
		| here count |
		here := place + node - 1.
		node > 1 ifTrue: [ self arriveAt: node ].
		count := finder findAt: here.
		(self takesLongMatchAt: here node: node count: count) ifTrue: [ ^ self ].
		self leave: node at: here count: count.
		node := node + 1.
		node < last and: [ node < self longestPlan ] ] whileTrue.
	self collectStepsTo: node
]

{ #category : 'private' }
LzmaBestParser >> priceOfByteAt: here node: node [
	"What the byte costs without the decision that it is one."

	| probabilities bitPrices symbol base price |
	probabilities := writer probabilities.
	bitPrices := prices bitPrices.
	base := 1861.
	here > 0 ifTrue: [ base := base + (((data at: here) bitShift: -5) * 768) ].
	symbol := (data at: here + 1) + 256.
	price := 0.
	(states at: node) < 7
		ifTrue: [
				[ symbol > 1 ] whileTrue: [
						| bit |
						bit := symbol bitAnd: 1.
						symbol := symbol bitShift: -1.
						price := price + (bitPrices at: ((2048 * bit - (probabilities at: base + symbol)) abs bitShift: -4) + 1) ] ]
		ifFalse: [
				| offset match |
				offset := 256.
				match := data at: here - (distances0 at: node).
				-7 to: 0 do: [ :shift |
						| bit expected probability |
						match := match bitShift: 1.
						expected := match bitAnd: offset.
						probability := probabilities at: base + offset + expected + (symbol bitShift: shift - 1).
						bit := (symbol bitShift: shift) bitAnd: 1.
						bit = 0
							ifTrue: [ offset := offset - expected ]
							ifFalse: [
									offset := expected.
									probability := 2048 - probability ].
						price := price + (bitPrices at: (probability bitShift: -4) + 1) ] ].
	^ price
]

{ #category : 'private' }
LzmaBestParser >> reach: node [
	"Prepare the nodes up to this one, if they have no way yet."

	[ last < node ] whileTrue: [
			last := last + 1.
			costs at: last put: 1073741823 ]
]

{ #category : 'initialization' }
LzmaBestParser >> setFinder: aFinder writer: aWriter [

	| count |
	super setFinder: aFinder writer: aWriter.
	prices := LzmaPrices for: writer probabilities longest: niceLength.
	count := self longestPlan + niceLength + 1.
	costs := Array new: count withAll: 0.
	lengths := Array new: count withAll: 0.
	distances := Array new: count withAll: 0.
	states := Array new: count withAll: 0.
	distances0 := Array new: count withAll: 0.
	distances1 := Array new: count withAll: 0.
	distances2 := Array new: count withAll: 0.
	distances3 := Array new: count withAll: 0
]

{ #category : 'private' }
LzmaBestParser >> setFirstNode [

	costs at: 1 put: 0.
	states at: 1 put: writer state.
	distances0 at: 1 put: writer distance0.
	distances1 at: 1 put: writer distance1.
	distances2 at: 1 put: writer distance2.
	distances3 at: 1 put: writer distance3
]

{ #category : 'private' }
LzmaBestParser >> setNode: node cost: cost length: length distance: distance [

	costs at: node put: cost.
	lengths at: node put: length.
	distances at: node put: distance
]

{ #category : 'initialization' }
LzmaBestParser >> startBlock [

	super startBlock.
	pricedPlace := SmallInteger minVal
]

{ #category : 'private' }
LzmaBestParser >> stateAfterByte: state [

	state < 4 ifTrue: [ ^ 0 ].
	^ state - (state < 10
		   ifTrue: [ 3 ]
		   ifFalse: [ 6 ])
]

{ #category : 'private' }
LzmaBestParser >> takesLongMatchAt: here node: node count: count [
	"A match that is long enough ends the plan."

	| distance length |
	distance := self longRepeatAt: here node: node.
	distance < 0 ifTrue: [
			(count > 0 and: [ (finder lengths at: count) >= niceLength ]) ifFalse: [ ^ false ].
			distance := finder distances at: count ].
	length := self lengthAt: here distance: distance from: niceLength.
	self collectStepsTo: node.
	stepCount := stepCount + 1.
	stepLengths at: stepCount put: length.
	stepDistances at: stepCount put: distance.
	self skipFrom: here + 1 to: here + length - 1.
	^ true
]

{ #category : 'private' }
LzmaBestParser >> tryMatches: count from: node longerThan: shortest cost: cost position: position [
	"Each match serves the lengths that the nearer ones do not reach."

	| table base slots nearDistances lowBits next |
	table := prices matchLengths.
	slots := prices slots.
	nearDistances := prices nearDistances.
	lowBits := prices lowBits.
	base := niceLength + 1 * position + 1.
	self reach: node + (finder lengths at: count).
	next := shortest + 1.
	1 to: count do: [ :index |
			| longest |
			longest := finder lengths at: index.
			longest < next ifFalse: [
					| distance place step fixed |
					distance := finder distances at: index.
					distance < 128
						ifTrue: [
								place := distance + 1.
								step := 128.
								fixed := cost ]
						ifFalse: [
								place := (LzmaPrices slotOf: distance) + 1.
								step := 64.
								fixed := cost + (lowBits at: (distance bitAnd: 15) + 1) ].
					next to: longest do: [ :length |
							| total offset |
							offset := (length < 5
								           ifTrue: [ length - 2 ]
								           ifFalse: [ 3 ]) * step + place.
							total := fixed + (table at: base + length) + (distance < 128
								          ifTrue: [ nearDistances at: offset ]
								          ifFalse: [ slots at: offset ]).
							total < (costs at: node + length) ifTrue: [
									costs at: node + length put: total.
									lengths at: node + length put: length.
									distances at: node + length put: distance ] ].
					next := longest + 1 ] ]
]

{ #category : 'private' }
LzmaBestParser >> tryRepeat: distance from: node at: here cost: cost [
	"Try all lengths of the match at this distance. Answer the longest one, or 0."

	| length table base |
	distance < here ifFalse: [ ^ 0 ].
	(data at: here + 1) = (data at: here - distance) ifFalse: [ ^ 0 ].
	(data at: here + 2) = (data at: here + 1 - distance) ifFalse: [ ^ 0 ].
	length := (self lengthAt: here distance: distance from: 2) min: niceLength.
	self reach: node + length.
	table := prices repeatLengths.
	base := niceLength + 1 * (here bitAnd: 3) + 1.
	2 to: length do: [ :each |
			| total |
			total := cost + (table at: base + each).
			total < (costs at: node + each) ifTrue: [
					costs at: node + each put: total.
					lengths at: node + each put: each.
					distances at: node + each put: distance ] ].
	^ length
]

{ #category : 'private' }
LzmaBestParser >> tryRepeatsFrom: node at: here cost: cost [
	"Try the last four distances. Answer how many bytes are equal at the first one."

	| state equal rest |
	state := states at: node.
	equal := self
		         tryRepeat: (distances0 at: node)
		         from: node
		         at: here
		         cost: cost + (prices priceOf: 0 at: 205 + state) + (prices priceOf: 1 at: 241 + (state bitShift: 4) + (here bitAnd: 3)).
	rest := cost + (prices priceOf: 1 at: 205 + state).
	self
		tryRepeat: (distances1 at: node)
		from: node
		at: here
		cost: rest + (prices priceOf: 0 at: 217 + state).
	rest := rest + (prices priceOf: 1 at: 217 + state).
	self
		tryRepeat: (distances2 at: node)
		from: node
		at: here
		cost: rest + (prices priceOf: 0 at: 229 + state).
	self
		tryRepeat: (distances3 at: node)
		from: node
		at: here
		cost: rest + (prices priceOf: 1 at: 229 + state).
	^ equal
]

{ #category : 'private' }
LzmaBestParser >> updatePricesAt: place [

	place - pricedPlace < 4096 ifTrue: [ ^ self ].
	pricedPlace := place.
	prices update
]
