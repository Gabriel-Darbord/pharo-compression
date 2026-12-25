Class {
	#name : 'CompressionReportTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Inspector-Tests',
	#package : 'PharoCompression-Inspector-Tests'
}

{ #category : 'private' }
CompressionReportTest >> assertComplete: aReport [
	"The parts follow each other without a gap, from the first byte of the file to the last."

	| place |
	self assert: aReport error isNil.
	place := 0.
	aReport parts do: [ :part |
			self assert: part position equals: place.
			place := place + part packedSize ].
	self assert: place equals: aReport packedSize
]

{ #category : 'private' }
CompressionReportTest >> kindsOf: aReport [

	^ aReport parts collect: [ :part | part kind ] as: Array
]

{ #category : 'tests' }
CompressionReportTest >> testBzip2 [
	"A block begins at any bit."

	| report |
	report := CompressionReport onBytes: (Bzip2 compress: self text level: 1).
	self assertComplete: report.
	self assert: (self kindsOf: report) equals: #( 'header' 'block' 'block' 'block' 'end of the stream' ).
	self assert: (report parts anySatisfy: [ :part | part position isFraction ])
]

{ #category : 'tests' }
CompressionReportTest >> testEachFormat [

	CompressionFormat allSubclasses select: [ :format | format canWrite ] thenDo: [ :format |
			format levels do: [ :level |
					| report |
					report := CompressionReport onBytes: (format compress: self text level: level) format: format.
					self assertComplete: report.
					self assert: report size equals: self text size ] ]
]

{ #category : 'tests' }
CompressionReportTest >> testFilePane [
	"Only files of a small enough size and with the right name have the pane."

	| folder isActive |
	folder := FileSystem memory root.
	isActive := [ :name |
		            | context |
		            context := StInspectionContext new.
		            folder / name inspectionCompressionContext: context.
		            context isActive ].
	#( 'a.xz' 'a.txt' ) do: [ :name | folder / name binaryWriteStreamDo: [ :stream | stream nextPutAll: (Xz compress: #[ 1 2 3 ]) ] ].
	(folder / 'folder.xz') createDirectory.
	self assert: (isActive value: 'a.xz').
	self deny: (isActive value: 'a.txt').
	self deny: (isActive value: 'folder.xz').
	self assert: (folder / 'a.xz' inspectionCompression: SpPresenter new) layout children size equals: 2.
	self assert: (CompressionReport onFile: folder / 'a.txt') format equals: Xz
]

{ #category : 'tests' }
CompressionReportTest >> testFramedSnappy [

	| report |
	report := CompressionReport onBytes: (SnappyFramed compress: self text) , #[ 254 2 0 0 0 0 128 0 0 0 ].
	self assertComplete: report.
	self
		assert: (report parts collect: [ :part | part details ] as: Array)
		equals: #( 'name of the format' 'compressed' 'compressed' 'compressed' 'compressed' 'padding' 'type 128' )
]

{ #category : 'tests' }
CompressionReportTest >> testLzma [
	"What xz 5.8.5 writes, and the same data as a member of lzip."

	| report |
	report := CompressionReport onBytes: 'XQAAgAD//////////wA0GUnujelWCud5nS8MzzmWK8Garv/8gEAA' base64Decoded.
	self assertComplete: report.
	self assert: (self kindsOf: report) equals: #( 'header' 'data' ).
	self assert: report format equals: Lzma.
	self assert: report parts first details equals: 'lc: 3, lp: 0, pb: 2, dictionary: 8388608, size: not known'.
	self assert: report parts second originalSize equals: 38
]

{ #category : 'tests' }
CompressionReportTest >> testPane [

	| report presenter pane |
	report := CompressionReport onBytes: (Xz compress: self text).
	presenter := SpPresenter new.
	pane := report inspectionParts: presenter.
	self assert: pane layout children size equals: 2.
	self
		assert: (CompressionReport columns collect: [ :column | column value value: report parts first ])
		equals: { 'header'. 0. 12. 0. 'check: CRC64' }
]

{ #category : 'tests' }
CompressionReportTest >> testTooManyParts [
	"A file can have millions of chunks without any data."

	| packed report |
	packed := ByteArray streamContents: [ :stream |
			          stream nextPutAll: (SnappyFramed compress: #[  ]).
			          CompressionReport maximumParts timesRepeat: [ stream nextPutAll: #[ 254 0 0 0 ] ] ].
	report := CompressionReport onBytes: packed.
	self assert: report parts size equals: CompressionReport maximumParts.
	self assert: (report error includesSubstring: 'more parts')
]

{ #category : 'tests' }
CompressionReportTest >> testUnknownFormat [

	self should: [ CompressionReport onBytes: #[ 1 2 3 ] ] raise: CompressionUnsupportedError
]

{ #category : 'tests' }
CompressionReportTest >> testWrongData [
	"The parts before the wrong place stay."

	| packed report |
	packed := Bzip2 compress: self text level: 1.
	report := CompressionReport onBytes: (packed first: packed size // 2).
	self assert: (self kindsOf: report) equals: #( 'header' 'block' 'block' ).
	report parts do: [ :part | self assert: part packedSize > 0 ].
	self assert: (report summary includesSubstring: 'Not all of it was read').
	report := CompressionReport onBytes: #[  ] format: Xz.
	self assert: report error isNotNil
]

{ #category : 'tests' }
CompressionReportTest >> testXz [
	"The dictionary is no larger than the data needs."

	| packed report |
	packed := Xz compress: self text level: 1.
	report := CompressionReport onBytes: packed , (ByteArray new: 8) , packed.
	self assertComplete: report.
	self
		assert: (self kindsOf: report)
		equals: #( 'header' 'block' 'index and footer' 'padding' 'header' 'block' 'index and footer' ).
	self assert: report size equals: self text size * 2.
	self assert: report parts first details equals: 'check: CRC64'.
	self assert: report parts second details equals: 'LZMA2, dictionary: 262144'
]

{ #category : 'private' }
CompressionReportTest >> text [

	^ ByteArray streamContents: [ :stream | 1 to: 30000 do: [ :each | stream nextPutAll: (each * each) printString asByteArray ] ]
]
