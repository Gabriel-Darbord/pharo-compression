"
I make bytes for the tests: texts, noise, long runs and others. The same seed gives the same bytes in each version of Pharo, because I do not use its class Random.

	(CompressionTestInputs seed: 1) textOfSize: 100.
"
Class {
	#name : 'CompressionTestInputs',
	#superclass : 'Object',
	#instVars : [
		'state'
	],
	#category : 'PharoCompression-Tests-Resources',
	#package : 'PharoCompression-Tests',
	#tag : 'Resources'
}

{ #category : 'instance creation' }
CompressionTestInputs class >> seed: anInteger [

	^ self new setSeed: anInteger
]

{ #category : 'bytes' }
CompressionTestInputs >> codeOfSize: size [
	"Bytes like those of programs for several machines: calls and jumps to near places, between other bytes."

	^ (ByteArray streamContents: [ :stream |
			   [ stream position < size ] whileTrue: [
					   | opcode |
					   opcode := #( 16rE8 16rE9 16rEB 16r4B 16r48 16r94 16r97 16rF0 16r40 16r7F 16r17 16rEF ) at: (self next: 12) + 1.
					   stream nextPut: (self next: 256).
					   stream nextPut: opcode.
					   stream nextPutAll: (self noiseOfSize: 3).
					   stream nextPut: (self next: 2) * 255 ] ]) copyFrom: 1 to: size
]

{ #category : 'numbers' }
CompressionTestInputs >> next: anInteger [
	"Answer a number from 0 to anInteger - 1."

	state := state * 1103515245 + 12345 bitAnd: 16r7FFFFFFF.
	^ (state bitShift: -8) \\ anInteger
]

{ #category : 'bytes' }
CompressionTestInputs >> noiseOfSize: size [

	^ self noiseOfSize: size values: 256
]

{ #category : 'bytes' }
CompressionTestInputs >> noiseOfSize: size values: count [

	| bytes |
	bytes := ByteArray new: size.
	1 to: size do: [ :index | bytes at: index put: (self next: count) ].
	^ bytes
]

{ #category : 'bytes' }
CompressionTestInputs >> runsOfSize: size [
	"Runs of equal bytes. Their lengths are near the numbers where a format changes how it writes them."

	^ (ByteArray streamContents: [ :stream |
			   [ stream position < size ] whileTrue: [
					   | length |
					   length := (#( 1 2 3 4 5 11 60 64 254 255 256 259 260 1000 ) at: (self next: 14) + 1) + (self next: 3) - 1.
					   stream next: length put: (self next: 3) ] ]) copyFrom: 1 to: size
]

{ #category : 'initialization' }
CompressionTestInputs >> setSeed: anInteger [

	state := anInteger
]

{ #category : 'bytes' }
CompressionTestInputs >> textOfSize: size [
	"Words of a small list, the first ones more often."

	| words |
	words := (1 to: 300) collect: [ :each |
			         | word |
			         word := self noiseOfSize: 2 + (self next: 7) values: 26.
			         (word collect: [ :byte | byte + 97 ]) , #[ 32 ] ].
	^ (ByteArray streamContents: [ :stream |
		   [ stream position < size ] whileTrue: [ stream nextPutAll: (words at: (self next: (self next: 300) + 1) + 1) ] ])
		  copyFrom: 1
		  to: size
]
