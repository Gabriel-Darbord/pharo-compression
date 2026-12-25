"
I find matches through trees: all places with the same hash of four bytes are in a binary tree, sorted by the bytes that follow them. `links` has two places for each: a smaller one and a larger one. Each new place becomes the root, and the way down to sort the others gives the matches.

A few steps find the longest match, but each place needs these steps, also when nobody asks for its matches.

All data must be there from the beginning. Near the end, places are sorted by fewer bytes, so their order would be wrong if the data went on.

The search follows the one of XZ Utils, see `licenses/xz.txt`.
"
Class {
	#name : 'LzmaBinaryTrees',
	#superclass : 'LzmaMatchFinder',
	#category : 'PharoCompression-Xz-Writing',
	#package : 'PharoCompression-Xz',
	#tag : 'Writing'
}

{ #category : 'private' }
LzmaBinaryTrees >> link: here to: other [
	"The place must be sorted in, which is the same way as to look for matches."

	self
		search: other
		for: here
		longerThan: niceLength
		after: 0
		limit: (end - here + 1 min: niceLength)
]

{ #category : 'accessing' }
LzmaBinaryTrees >> linksForEachPlace [

	^ 2
]

{ #category : 'private' }
LzmaBinaryTrees >> search: first for: here longerThan: shortest after: found limit: limit [
	"Go down the tree. `smaller` and `larger` are the two free places in `links` where the rest of the tree must go. All bytes that both sides have in common need no second look."

	| candidate steps count longest mask bytes smaller larger commonSmaller commonLarger |
	bytes := data.
	mask := windowSize - 1.
	smaller := (here bitAnd: mask) * 2 + 1.
	larger := smaller + 1.
	commonSmaller := commonLarger := 0.
	candidate := first.
	steps := depth.
	count := found.
	longest := shortest.
	[ candidate > 0 and: [ steps > 0 and: [ here - candidate <= mask ] ] ] whileTrue: [
			| length node |
			node := (candidate bitAnd: mask) * 2 + 1.
			length := commonSmaller < commonLarger
				          ifTrue: [ commonSmaller ]
				          ifFalse: [ commonLarger ].
			[ length < limit and: [ (bytes at: candidate + length) = (bytes at: here + length) ] ] whileTrue: [ length := length + 1 ].
			length > longest ifTrue: [
					longest := length.
					count := count + 1.
					lengths at: count put: length.
					distances at: count put: here - candidate - 1 ].
			length = limit ifTrue: [
					links at: smaller put: (links at: node).
					links at: larger put: (links at: node + 1).
					^ count ].
			(bytes at: candidate + length) < (bytes at: here + length)
				ifTrue: [
						links at: smaller put: candidate.
						smaller := node + 1.
						candidate := links at: smaller.
						commonSmaller := length ]
				ifFalse: [
						links at: larger put: candidate.
						larger := node.
						candidate := links at: larger.
						commonLarger := length ].
			steps := steps - 1 ].
	links at: smaller put: 0.
	links at: larger put: 0.
	^ count
]
