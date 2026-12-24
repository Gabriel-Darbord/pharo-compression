"
I compare the filters of xz with those of the program xz 5.8.5.

A filter can undo any bytes, also such as no filter would write. So each test takes bytes with many calls and jumps, and compares the MD5 of the result with the one of `xz --decompress --format=raw`.
"
Class {
	#name : 'XzFilterTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Parts',
	#package : 'PharoCompression-Tests',
	#tag : 'Parts'
}

{ #category : 'asserting' }
XzFilterTest >> assert: filterName properties: properties undoes: bytes to: md5 [
	"In one piece, and in small ones."

	{
		bytes size.
		1.
		777 } do: [ :pieceSize |
			| filter result |
			filter := (XzFilter allSubclasses detect: [ :each | each isAbstract not and: [ each filterName = filterName ] ])
				          withProperties: properties.
			result := ByteArray streamContents: [ :stream |
					          1 to: bytes size by: pieceSize do: [ :start |
							          | end |
							          end := start + pieceSize - 1 min: bytes size.
							          filter
								          take: bytes
								          from: start
								          to: end
								          isLast: end = bytes size.
							          stream next: filter limit putAll: filter buffer startingAt: 1 ] ].
			self assert: (MD5 hashMessage: result) hex equals: md5 ]
]

{ #category : 'accessing' }
XzFilterTest >> bundles [
	"Bytes for IA-64: bundles that can have a branch, and in most places one."

	| inputs |
	inputs := CompressionTestInputs seed: 9.
	^ ByteArray streamContents: [ :stream |
			  1000 timesRepeat: [
					  | bundle |
					  bundle := (inputs noiseOfSize: 16) asInteger bitClear: 31.
					  bundle := bundle + (#( 16 17 18 19 22 23 24 28 1 ) at: (inputs next: 9) + 1).
					  #( 5 46 87 ) do: [ :bit |
							  (inputs next: 4) = 0 ifFalse: [
									  bundle := bundle bitClear: ((15 bitShift: bit + 37) bitOr: (7 bitShift: bit + 9)).
									  bundle := bundle + (5 bitShift: bit + 37) ] ].
					  0 to: 15 do: [ :index | stream nextPut: ((bundle bitShift: -8 * index) bitAnd: 255) ] ] ]
]

{ #category : 'accessing' }
XzFilterTest >> code [

	^ (CompressionTestInputs seed: 8) codeOfSize: 20001
]

{ #category : 'accessing' }
XzFilterTest >> pairs [
	"Bytes for RISC-V: pairs with AUIPC, as programs and as the filter write them, and JAL."

	| inputs word |
	inputs := CompressionTestInputs seed: 10.
	^ ByteArray streamContents: [ :stream |
			  word := [ :value | stream nextPutAll: ((value bitAnd: 16rFFFFFFFF) asByteArrayOfSize: 4) reversed ].
			  3000 timesRepeat: [
					  | number register |
					  number := (inputs next: 65536) * 65536 + (inputs next: 65536).
					  register := #( 1 5 2 0 7 31 ) at: (inputs next: 6) + 1.
					  (inputs next: 4)
						  caseOf: {
								  ([ 0 ] -> [
									   word value: (number bitAnd: 16rFFFFF000) + (register bitShift: 7) + 16r17.
									   word value: ((number bitShift: 15) bitClear: 16rFF07F) + (register bitShift: 15) + 16r13 ]).
								  ([ 1 ] -> [
									   word value: (number bitClear: 16r3FFF) + 16r3117.
									   word value: number ]).
								  ([ 2 ] -> [ word value: (number bitAnd: 16rFFFFF000) + (register bitShift: 7) + 16r6F ]) }
						  otherwise: [ stream nextPutAll: (inputs noiseOfSize: 2) ] ] ]
]

{ #category : 'tests' }
XzFilterTest >> testArm [

	self
		assert: 'ARM'
		properties: #[  ]
		undoes: self code
		to: '4c8b192145ea57836acf8e2b93294ea7'
]

{ #category : 'tests' }
XzFilterTest >> testArm64 [

	self
		assert: 'ARM64'
		properties: #[  ]
		undoes: self code
		to: '574d32c68245059eb90fb6f24beb8341'
]

{ #category : 'tests' }
XzFilterTest >> testArmThumb [

	self
		assert: 'ARM Thumb'
		properties: #[  ]
		undoes: self code
		to: '5763cb7406d588dca69a5bda5f6de776'
]

{ #category : 'tests' }
XzFilterTest >> testDelta [

	self
		assert: 'delta'
		properties: #[ 0 ]
		undoes: self code
		to: '556e50b687bf403479340668adce20ce'.
	self
		assert: 'delta'
		properties: #[ 199 ]
		undoes: self code
		to: '04995f4c51d6fbaaf80eea4fd6ac69c0'
]

{ #category : 'tests' }
XzFilterTest >> testIa64 [

	self
		assert: 'IA-64'
		properties: #[  ]
		undoes: self bundles
		to: '0d028dd9e3617ab74389c0d3b2881d59'
]

{ #category : 'tests' }
XzFilterTest >> testPowerPc [

	self
		assert: 'PowerPC'
		properties: #[  ]
		undoes: self code
		to: '672115da480ba23863fd27b36960719b'
]

{ #category : 'tests' }
XzFilterTest >> testProperties [

	self assert: (XzX86Filter acceptsProperties: #[ 1 0 0 0 ]).
	self assert: (XzArmFilter acceptsProperties: #[ 4 0 0 0 ]).
	self deny: (XzArmFilter acceptsProperties: #[ 2 0 0 0 ]).
	self deny: (XzArmFilter acceptsProperties: #[ 0 0 0 ]).
	self deny: (XzDeltaFilter acceptsProperties: #[  ])
]

{ #category : 'tests' }
XzFilterTest >> testRiscV [

	self
		assert: 'RISC-V'
		properties: #[  ]
		undoes: self pairs
		to: '677fc8d1e80693e729f045bb8ac797fc'
]

{ #category : 'tests' }
XzFilterTest >> testSparc [

	self
		assert: 'SPARC'
		properties: #[  ]
		undoes: self code
		to: '8f16351369a9119b392824e557dea59c'
]

{ #category : 'tests' }
XzFilterTest >> testX86 [

	self
		assert: 'x86'
		properties: #[  ]
		undoes: self code
		to: 'da96ad8a48f9a41615ae8d11d76a8015'.
	self
		assert: 'x86'
		properties: #[ 0 16 0 0 ]
		undoes: self code
		to: '8f2c4a05f5b64259653e4204c6670a5a'
]
