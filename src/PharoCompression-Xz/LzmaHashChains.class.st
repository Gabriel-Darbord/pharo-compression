"
I find matches through chains: `links` has for each place the one before it with the same hash of four bytes. To remember a place is fast, but to look at a long chain is not.
"
Class {
	#name : 'LzmaHashChains',
	#superclass : 'LzmaMatchFinder',
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'private' }
LzmaHashChains >> link: here to: other [

	links at: (here bitAnd: windowSize - 1) + 1 put: other
]

{ #category : 'private' }
LzmaHashChains >> search: first for: here longerThan: shortest after: found limit: limit [

	| candidate steps count longest mask bytes |
	bytes := data.
	mask := windowSize - 1.
	links at: (here bitAnd: mask) + 1 put: first.
	candidate := first.
	steps := depth.
	count := found.
	longest := shortest.
	longest >= limit ifTrue: [ ^ count ].
	[ candidate > 0 and: [ steps > 0 and: [ here - candidate <= mask ] ] ] whileTrue: [
			(bytes at: candidate + longest) = (bytes at: here + longest) ifTrue: [
					| length |
					length := 0.
					[ length < limit and: [ (bytes at: candidate + length) = (bytes at: here + length) ] ] whileTrue: [ length := length + 1 ].
					length > longest ifTrue: [
							longest := length.
							count := count + 1.
							lengths at: count put: length.
							distances at: count put: here - candidate - 1.
							length = limit ifTrue: [ ^ count ] ] ].
			candidate := links at: (candidate bitAnd: mask) + 1.
			steps := steps - 1 ].
	^ count
]
