"
I measure sizes and times of a file with each format and level, beside gzip in Pharo.

	CompressionBenchmark tableFor: 'page.html' asFileReference

Each number is the best of three runs. Nothing else should run at the same time.
"
Class {
	#name : 'CompressionBenchmark',
	#superclass : 'Object',
	#instVars : [
		'bytes'
	],
	#category : 'PharoCompression-Checks',
	#package : 'PharoCompression-Checks'
}

{ #category : 'measuring' }
CompressionBenchmark class >> tableFor: aFileReference [

	^ (self new
		   setBytes: (aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ]);
		   yourself) table
]

{ #category : 'private' }
CompressionBenchmark >> gzip [

	^ ByteArray streamContents: [ :stream |
			  | gzip |
			  gzip := GZipWriteStream on: stream.
			  gzip
				  nextPutAll: bytes;
				  close ]
]

{ #category : 'initialization' }
CompressionBenchmark >> setBytes: aByteArray [

	bytes := aByteArray
]

{ #category : 'measuring' }
CompressionBenchmark >> table [
	"A table in Markdown, with the first and the last level of each format."

	^ String streamContents: [ :stream |
			  stream
				  << '| Writer | Bytes | Write, ms | Read, ms |';
				  lf;
				  << '| --- | ---: | ---: | ---: |';
				  lf.
			  self
				  writeRow: 'gzip in Pharo'
				  packing: [ self gzip ]
				  unpacking: [ :packed | (GZipReadStream on: packed) upToEnd ]
				  on: stream.
			  {
				  Snappy.
				  SnappyFramed.
				  Bzip2.
				  Xz } do: [ :format | self writeRowsOf: format on: stream ] ]
]

{ #category : 'private' }
CompressionBenchmark >> timeToRun: aBlock [

	^ (1 to: 3) inject: SmallInteger maxVal into: [ :best :each |
			  Smalltalk garbageCollect.
			  best min: aBlock millisecondsToRun ]
]

{ #category : 'private' }
CompressionBenchmark >> writeRow: aString packing: packBlock unpacking: unpackBlock on: aStream [

	| packed writeTime readTime |
	writeTime := self timeToRun: [ packed := packBlock value ].
	readTime := self timeToRun: [ (unpackBlock value: packed) asByteArray = bytes ifFalse: [ self error: 'The bytes are different' ] ].
	aStream
		<< ('| {1} | {2} | {3} | {4} |' format: {
						 aString.
						 packed size.
						 writeTime.
						 readTime });
		lf
]

{ #category : 'private' }
CompressionBenchmark >> writeRowsOf: aFormat on: aStream [

	{
		aFormat levels first.
		aFormat levels last } asSet sorted do: [ :level |
			self
				writeRow: ('{1}, level {2}' format: {
							 aFormat formatName.
							 level })
				packing: [ aFormat compress: bytes level: level ]
				unpacking: [ :packed | aFormat decompress: packed ]
				on: aStream ]
]
