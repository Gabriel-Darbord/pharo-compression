"
I tell what is in a compressed file: its parts, such as headers and blocks, with their sizes.

	(CompressionReport onBytes: (Xz compress: #[ 1 2 3 ])) parts size. ""3""

`onFile:` reads a file. `onBytes:format:` is for a format that has no mark at its beginning, such as `Snappy`.

Inspect me, or a file whose name ends with that of a format, such as `.xz`, to see this in a table.

When the data is wrong, I have the parts up to the wrong place, and `error` says what is wrong. I stop after 256 MB of the original, and after 100000 parts.

- `parts`: a `CompressionPart` for each part.
- `packedSize`: the size of the file. `size`: the size of the original, as far as I read it.
"
Class {
	#name : 'CompressionReport',
	#superclass : 'Object',
	#instVars : [
		'format',
		'parts',
		'packedSize',
		'error'
	],
	#category : 'PharoCompression-Inspector',
	#package : 'PharoCompression-Inspector'
}

{ #category : 'inspecting' }
CompressionReport class >> columns [
	"Titles of the table of parts, and what is in the column. A place can be inside a byte, and is then rounded."

	^ {
		  ('Part' -> [ :part | part kind ]).
		  ('At' -> [ :part | part position floor ]).
		  ('Packed' -> [ :part | part packedSize rounded ]).
		  ('Original' -> [ :part | part originalSize ]).
		  ('Details' -> [ :part | part details ]) }
]

{ #category : 'accessing' }
CompressionReport class >> maximumParts [

	^ 100000
]

{ #category : 'accessing' }
CompressionReport class >> maximumSize [

	^ 1 << 28
]

{ #category : 'instance creation' }
CompressionReport class >> onBytes: aByteArray [
	"Find the format from the first bytes. Signal a CompressionUnsupportedError if there is none."

	^ self onBytes: aByteArray format: (CompressionFormat formatOfInput: (CompressionInput onBytes: aByteArray))
]

{ #category : 'instance creation' }
CompressionReport class >> onBytes: aByteArray format: aFormat [

	^ self new
		  read: aByteArray format: aFormat;
		  yourself
]

{ #category : 'instance creation' }
CompressionReport class >> onFile: aFileReference [
	"The end of the name tells the format. If it does not, the first bytes do."

	| bytes |
	bytes := aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ].
	^ (CompressionFormat formatOfFileNamed: aFileReference basename)
		  ifNil: [ self onBytes: bytes ]
		  ifNotNil: [ :found | self onBytes: bytes format: found ]
]

{ #category : 'accessing' }
CompressionReport >> error [
	"Why I do not have the whole file, or nil."

	^ error
]

{ #category : 'accessing' }
CompressionReport >> format [

	^ format
]

{ #category : 'inspecting' }
CompressionReport >> inspectionParts: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Parts'>
	| table |
	table := aBuilder newTable.
	self class columns with: #( 130 90 90 90 nil ) do: [ :column :width |
			table addColumn: (SpStringTableColumn new
					 title: column key;
					 evaluated: column value;
					 beSortable;
					 width: width;
					 yourself) ].
	table
		beResizable;
		items: parts.
	^ aBuilder newPresenter
		  layout: (SpBoxLayout newTopToBottom
				   spacing: 4;
				   add: (aBuilder newLabel label: self summary) expand: false;
				   add: table;
				   yourself);
		  yourself
]

{ #category : 'accessing' }
CompressionReport >> packedSize [

	^ packedSize
]

{ #category : 'accessing' }
CompressionReport >> parts [

	^ parts
]

{ #category : 'printing' }
CompressionReport >> printOn: aStream [

	super printOn: aStream.
	aStream << '(' << self summary << ')'
]

{ #category : 'initialization' }
CompressionReport >> read: aByteArray format: aFormat [

	| decoder |
	format := aFormat.
	packedSize := aByteArray size.
	decoder := aFormat decoderOnBytes: aByteArray.
	decoder
		maximumSize: self class maximumSize;
		recordParts.
	parts := decoder parts.
	[ [ decoder isFinished or: [ parts size >= self class maximumParts ] ] whileFalse: [ decoder step ] ]
		on: CompressionError
		do: [ :signal | error := signal description ].
	decoder isFinished ifTrue: [ ^ self ].
	decoder endLastPart.
	error ifNil: [ error := 'There are more parts than I show' ]
]

{ #category : 'accessing' }
CompressionReport >> size [

	^ parts sumNumbers: [ :part | part originalSize ]
]

{ #category : 'printing' }
CompressionReport >> summary [

	^ String streamContents: [ :stream |
			  stream
				  << format formatName;
				  << ': ';
				  print: packedSize;
				  << ' bytes give ';
				  print: self size;
				  << ', in ';
				  print: parts size;
				  << (parts size = 1
						   ifTrue: [ ' part' ]
						   ifFalse: [ ' parts' ]).
			  error ifNotNil: [ stream << '. Not all of it was read: ' << error ] ]
]
