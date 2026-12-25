Class {
	#name : 'CompressionStreamTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Base',
	#package : 'PharoCompression-Tests',
	#tag : 'Base'
}

{ #category : 'tests' }
CompressionStreamTest >> testFiles [

	| file |
	file := FileSystem memory / 'log.bz2'.
	file binaryWriteStreamDo: [ :target |
			(Bzip2 writeStreamOn: target)
				nextPutAll: #[ 1 2 3 ];
				nextPut: 4;
				finish ].
	file binaryReadStreamDo: [ :source |
			self assert: (CompressionReadStream on: source) upToEnd equals: #[ 1 2 3 4 ].
			self deny: source closed ]
]

{ #category : 'tests' }
CompressionStreamTest >> testFindFormat [

	{
		SnappyFramed.
		Bzip2 } do: [ :format |
			| packed |
			packed := format compress: #[ 1 2 3 ].
			self assert: (CompressionFormat formatOf: packed) equals: format.
			self assert: (CompressionReadStream on: packed readStream) upToEnd equals: #[ 1 2 3 ].
			self assert: (CompressionReadStream onBytes: packed) upToEnd equals: #[ 1 2 3 ] ]
]

{ #category : 'tests' }
CompressionStreamTest >> testFormatOfFileNamed [

	self assert: (CompressionFormat formatOfFileNamed: 'sources.tar.bz2') equals: Bzip2.
	self assert: (CompressionFormat formatOfFileNamed: 'SOURCES.TBZ2') equals: Bzip2.
	self assert: (CompressionFormat formatOfFileNamed: 'log.sz') equals: SnappyFramed.
	self assert: (CompressionFormat formatOfFileNamed: 'readme.txt') equals: nil
]

{ #category : 'tests' }
CompressionStreamTest >> testInterruptedRead [
	"An error of the source is not one of the data. But nobody can go on after it, because a part of the data is lost."

	| packed stream |
	packed := Bzip2 compress: ((CompressionTestInputs seed: 1) noiseOfSize: 1000).
	stream := Bzip2 readStreamOn: (CompressionFailingSource on: packed failingAt: 100) pieceSize: 10.
	self
		should: [ stream upToEnd ]
		raise: Error
		whoseDescriptionIncludes: 'connection'
		description: 'The error of the source comes through'.
	self
		should: [ stream upToEnd ]
		raise: CompressionError
		whoseDescriptionIncludes: 'interrupted'
		description: 'The place is lost'
]

{ #category : 'tests' }
CompressionStreamTest >> testUnknownFormat [

	{
		'something else' asByteArray.
		#[  ].
		#[ 66 90 ] } do: [ :bytes |
			self assert: (CompressionFormat formatOf: bytes) equals: nil.
			self should: [ CompressionReadStream on: bytes readStream ] raise: CompressionUnsupportedError ]
]

{ #category : 'tests' }
CompressionStreamTest >> testWriteStreamHasNoNew [

	self
		should: [ CompressionWriteStream new ]
		raise: Error
		whoseDescriptionIncludes: 'writeStreamOn:'
		description: 'It tells what to send'
]
