Class {
	#name : 'Bzip2Test',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'accessing' }
Bzip2Test >> format [

	^ Bzip2
]

{ #category : 'accessing' }
Bzip2Test >> randomised [
	"A block of the old kind, which this library cannot write. It was made with the rule in Bzip2BlockReader, and bzip2 1.0.8 reads it."

	^ 'QlpoMTFBWSZTWVh6AV+AA2gRgEAAZmOYACAAagpUgDAUqgD1NOUDrELJKcUU/JTGiUySmiUyoMbUnpKYSmkNYhGxdyRThQkFh6AV8A==' base64Decoded
]

{ #category : 'tests' }
Bzip2Test >> testEmpty [

	| empty |
	empty := #[ 66 90 104 57 23 114 69 56 80 144 0 0 0 0 ].
	self assert: (Bzip2 compress: #[  ]) equals: empty.
	self assert: (Bzip2 decompress: empty , empty) equals: #[  ]
]

{ #category : 'tests' }
Bzip2Test >> testFirstBzip [

	self should: [ Bzip2 decompress: 'BZ0 and more' asByteArray ] raise: CompressionUnsupportedError
]

{ #category : 'tests' }
Bzip2Test >> testManyLevels [
	"Streams with different levels share one block reader. A new one for each stream would make a small file cost much time."

	| decoder reader |
	decoder := Bzip2 decoderOnBytes: (ByteArray streamContents: [ :stream |
				            #( 1 9 1 5 9 ) do: [ :level |
						            stream
							            nextPutAll: (Bzip2 compress: self small level: level);
							            nextPutAll: (Bzip2 compress: #[  ] level: 10 - level) ] ]).
	reader := decoder instVarNamed: 'blockReader'.
	self assert: decoder upToEnd equals: (ByteArray streamContents: [ :stream | 5 timesRepeat: [ stream nextPutAll: self small ] ]).
	self assert: (decoder instVarNamed: 'blockReader') identicalTo: reader
]

{ #category : 'tests' }
Bzip2Test >> testMaximumMemory [
	"A block of level 9 needs 4 500 000 bytes."

	| stream |
	stream := Bzip2 readStreamOn: self packedSmall readStream.
	stream maximumMemory: 4499999.
	self assertLimitIn: [ stream upToEnd ].
	stream := Bzip2 readStreamOn: self packedSmall readStream.
	stream maximumMemory: 4500000.
	self assert: stream upToEnd equals: self small
]

{ #category : 'tests' }
Bzip2Test >> testRandomisedBlock [

	self
		assert: (Bzip2 decompress: self randomised)
		equals: (ByteArray streamContents: [ :stream | 180 timesRepeat: [ stream nextPutAll: 'randomised ' asByteArray ] ])
]

{ #category : 'tests' }
Bzip2Test >> testRunWithoutItsLength [
	"After four equal bytes, a block must have the number of the others. The checksums are right here, so only this can be wrong."

	| checksum packed |
	checksum := (Bzip2Checksum new
		             update: #[ 97 97 97 97 ] from: 1 to: 4;
		             yourself) value.
	packed := [ :size |
		          | output writer |
		          output := CompressionOutput new.
		          output nextPutAll: 'BZh1' asByteArray.
		          writer := Bzip2BitWriter on: output.
		          (Bzip2BlockWriter on: writer) write: #[ 97 97 97 97 0 ] size: size checksum: checksum.
		          writer
			          nextPutBits: 16r177245385090 count: 48;
			          nextPutBits: checksum count: 32;
			          fillByte.
		          output contents ].
	self assert: (Bzip2 decompress: (packed value: 5)) equals: #[ 97 97 97 97 ].
	self
		should: [ Bzip2 decompress: (packed value: 4) ]
		raise: CompressionError
		whoseDescriptionIncludes: 'length of its last run'
		description: 'The number is missing'
]

{ #category : 'tests' }
Bzip2Test >> testRunsOfEachLength [

	1 to: 600 do: [ :length |
			| original |
			original := #[ 7 ] , (ByteArray new: length withAll: 9) , #[ 7 ].
			self assert: (Bzip2 decompress: (Bzip2 compress: original level: 1)) equals: original ]
]

{ #category : 'tests' }
Bzip2Test >> testSeveralBlocks [
	"At level 1 a block has 100 000 bytes. The runs change how full it is."

	| inputs |
	inputs := CompressionTestInputs seed: 4.
	{
		(inputs textOfSize: 250000).
		(inputs runsOfSize: 400000).
		((inputs noiseOfSize: 99970) , (ByteArray new: 5000)).
		((inputs noiseOfSize: 99979) , (ByteArray new: 5000)).
		(ByteArray new: 6000000) } do: [ :original |
		self assert: (Bzip2 decompress: (Bzip2 compress: original level: 1)) equals: original ]
]

{ #category : 'tests' }
Bzip2Test >> testSeveralStreams [

	| packed |
	packed := (Bzip2 compress: self small level: 1) , (Bzip2 compress: #[  ] level: 5) , (Bzip2 compress: self small level: 9).
	self assert: (Bzip2 decompress: packed) equals: self small , self small
]

{ #category : 'tests' }
Bzip2Test >> testWrongChecksums [
	"The first four bytes after the mark of the block are its checksum. The last four bytes, moved by some bits, are the one of the stream."

	| packed |
	packed := Bzip2 compress: self small.
	packed at: 11 put: (packed at: 11) + 1 \\ 256.
	self
		should: [ Bzip2 decompress: packed ]
		raise: CompressionError
		whoseDescriptionIncludes: 'checksum of a block'
		description: 'The block is damaged'.
	packed := Bzip2 compress: self small.
	packed at: packed size - 2 put: (packed at: packed size - 2) + 1 \\ 256.
	self
		should: [ Bzip2 decompress: packed ]
		raise: CompressionError
		whoseDescriptionIncludes: 'checksum of the stream'
		description: 'The end is damaged'
]
