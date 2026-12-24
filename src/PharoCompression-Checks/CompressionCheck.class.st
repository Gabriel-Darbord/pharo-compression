"
I compare Pharo with the native libraries on many inputs. The inputs and what the libraries make of them are in files that the scripts in the folder `checks` write. Read `docs/development.md` to run everything.

	(CompressionCheck for: Xz) read: 'packed.records' comparedTo: 'originals.records'

A file of records has many byte strings: four bytes for the size of each, the lowest one first, and then its bytes.

Each check answers a report, as a string. It ends with how many records are wrong. For damaged data, an error is always right, and bytes are right only if the library reads the same ones. `stricter` counts the errors where the library reads the data, and `limited` those that say that it would need more memory than allowed.
"
Class {
	#name : 'CompressionCheck',
	#superclass : 'Object',
	#instVars : [
		'format',
		'count',
		'wrong',
		'limited',
		'report',
		'stricter'
	],
	#category : 'PharoCompression-Checks',
	#package : 'PharoCompression-Checks'
}

{ #category : 'instance creation' }
CompressionCheck class >> for: aFormat [

	^ self new
		  setFormat: aFormat;
		  yourself
]

{ #category : 'accessing' }
CompressionCheck class >> largestResult [
	"The scripts have the same number."

	^ 1 << 26
]

{ #category : 'private' }
CompressionCheck >> addProblem: aString [

	wrong := wrong + 1.
	wrong > 20 ifTrue: [ ^ self ].
	report
		<< ('record {1}: {2}' format: {
						 count.
						 (aString truncateTo: 300) });
		lf
]

{ #category : 'private' }
CompressionCheck >> does: aStream signalAgain: anError [

	| description |
	description := [
		               aStream next: 100.
		               'no error' ]
		               on: CompressionError
		               do: [ :error | error description ].
	description = anError description ifFalse: [ self addProblem: 'After the error, reading again gives: ' , description ]
]

{ #category : 'private' }
CompressionCheck >> formatOfFile: aString [
	"A few test files of xz are in the older formats."

	^ (CompressionFormat formatOfFileNamed: aString) ifNil: [ format ]
]

{ #category : 'initialization' }
CompressionCheck >> initialize [

	super initialize.
	count := 0.
	wrong := 0.
	limited := 0.
	stricter := 0.
	report := WriteStream on: String new
]

{ #category : 'checks' }
CompressionCheck >> judge: damagedName comparedTo: verdictsName [
	"The verdict of the native library is empty if it refuses the data. Otherwise it is '1' and the bytes that it read."

	^ self
		  recordsOf: {
				  damagedName.
				  verdictsName }
		  do: [ :records |
		  self verdict: records second isRightFor: [ format decompress: records first maximumSize: self class largestResult ] ]
]

{ #category : 'checks' }
CompressionCheck >> judgeFiles: packedName comparedTo: verdictsName names: namesName [
	"The test files of the native libraries. The verdict '?' stands for a file that needs something that is missing here. The program bzip2 ignores other bytes after the end, and one of its files has some."

	^ self
		  recordsOf: {
				  packedName.
				  verdictsName.
				  namesName }
		  do: [ :records |
				  | name decoder result verdict |
				  name := records third utf8Decoded.
				  verdict := records second.
				  decoder := (self formatOfFile: name) decoderOnBytes: records first.
				  format formatName = 'bzip2' ifTrue: [ decoder allowsTrailingData: true ].
				  result := [ '1' asByteArray , decoder upToEnd ]
					            on: CompressionError
					            do: [ :error | self verdictOf: error for: verdict ].
				  result = verdict ifFalse: [ self addProblem: name , ' gives something else' ].
				  true ]
]

{ #category : 'checks' }
CompressionCheck >> judgeInPieces: damagedName comparedTo: verdictsName [
	"The same with a stream, and with somebody who reads on after an error. The same error must come again, and no more bytes."

	| random |
	random := Random seed: 1.
	^ self
		  recordsOf: {
				  damagedName.
				  verdictsName }
		  do: [ :records |
				  | stream size |
				  stream := format readStreamOn: records first readStream pieceSize: (random nextInteger: 300).
				  stream maximumSize: self class largestResult.
				  size := random nextInteger: 5000.
				  self verdict: records second isRightFor: [
						  [ ByteArray streamContents: [ :bytes | [ stream atEnd ] whileFalse: [ bytes nextPutAll: (stream next: size) ] ] ]
							  on: CompressionError
							  do: [ :error |
									  self does: stream signalAgain: error.
									  error pass ] ] ]
]

{ #category : 'private' }
CompressionCheck >> levelInTurn [

	| levels |
	levels := format levels.
	^ levels at: count \\ levels size + 1
]

{ #category : 'private' }
CompressionCheck >> nextRecordOf: aStream [

	^ aStream next: ((aStream next: 4) uint32AtOffset: 0)
]

{ #category : 'private' }
CompressionCheck >> note: aBlock [

	| isRight |
	isRight := aBlock
		           on: Error
		           do: [ :error |
				           self addProblem: error description.
				           true ].
	isRight ifFalse: [ self addProblem: 'the bytes are different' ].
	count := count + 1
]

{ #category : 'private' }
CompressionCheck >> noteError: anError for: aVerdict [

	aVerdict ifEmpty: [ ^ self ].
	anError class = CompressionLimitError
		ifTrue: [ limited := limited + 1 ]
		ifFalse: [ stricter := stricter + 1 ]
]

{ #category : 'checks' }
CompressionCheck >> read: packedName comparedTo: originalsName [
	"Each packed record must give its original."

	^ self
		  recordsOf: {
				  packedName.
				  originalsName }
		  do: [ :records | (format decompress: records first) = records second ]
]

{ #category : 'checks' }
CompressionCheck >> readInPieces: packedName comparedTo: originalsName [
	"The same with a stream. It takes pieces of different sizes, and gives pieces of other sizes."

	| random |
	random := Random seed: 1.
	^ self
		  recordsOf: {
				  packedName.
				  originalsName }
		  do: [ :records |
				  | original stream position isRight |
				  original := records second.
				  stream := format readStreamOn: records first readStream pieceSize: 1 << (random nextInteger: 17) - 1.
				  position := 0.
				  isRight := true.
				  [ isRight and: [ stream atEnd not ] ] whileTrue: [
						  | piece |
						  piece := stream next: (random nextInteger: 100000).
						  isRight := position + piece size <= original size and: [
							             piece = (original copyFrom: position + 1 to: position + piece size) ].
						  position := position + piece size ].
				  isRight and: [ position = original size ] ]
]

{ #category : 'private' }
CompressionCheck >> recordsOf: names do: aBlock [
	"The block gets an array with a record of each file, and tells if they are right together. The report has the slowest record and the largest growth of the memory, because damaged data must not cost much."

	| streams slowest before most |
	slowest := 0.
	Smalltalk garbageCollect.
	before := most := Smalltalk vm memorySize.
	streams := names collect: [ :name | name asFileReference binaryReadStream ].
	[
		[ streams first atEnd ] whileFalse: [
				| records |
				records := streams collect: [ :stream | self nextRecordOf: stream ].
				slowest := slowest max: [ self note: [ aBlock value: records ] ] millisecondsToRun.
				most := most max: Smalltalk vm memorySize ].
		(streams allSatisfy: [ :stream | stream atEnd ]) ifFalse: [ self addProblem: 'the files do not have the same number of records' ] ]
		ensure: [ streams do: [ :stream | stream close ] ].
	report
	<<
		('{1}: {2} records, the slowest took {3} ms, the memory grew by {4} MB, {5} over the limit of memory, {6} refused only here, {7} wrong'
			 format: {
					 format name.
					 count.
					 slowest.
					 (most - before // 1000000).
					 limited.
					 stricter.
					 wrong }).
	^ report contents
]

{ #category : 'initialization' }
CompressionCheck >> setFormat: aFormat [

	format := aFormat
]

{ #category : 'private' }
CompressionCheck >> verdict: aByteArray isRightFor: aBlock [
	"The block reads the data. An error is always right here. The other checks tell if good data gives one."

	^ [ '1' asByteArray , aBlock value = aByteArray ]
		  on: CompressionError
		  do: [ :error |
				  self noteError: error for: aByteArray.
				  true ]
]

{ #category : 'private' }
CompressionCheck >> verdictOf: anError for: aVerdict [
	"A bad file may have a mistake that looks like something new. The program xz says so of one file, too."

	^ (aVerdict isNotEmpty and: [ anError class = CompressionUnsupportedError ])
		  ifTrue: [ '?' asByteArray ]
		  ifFalse: [ #[  ] ]
]

{ #category : 'checks' }
CompressionCheck >> write: originalsName to: packedName [
	"All levels in turn. The scripts tell if the native library reads what Pharo writes here."

	^ self writeRecordsOf: originalsName to: packedName using: [ :original | format compress: original level: self levelInTurn ]
]

{ #category : 'checks' }
CompressionCheck >> writeInPieces: originalsName to: packedName [
	"The same with a stream that gets pieces of different sizes, and that is flushed now and then."

	| random |
	random := Random seed: 1.
	^ self writeRecordsOf: originalsName to: packedName using: [ :original |
			  ByteArray streamContents: [ :bytes |
					  | stream position |
					  stream := format writeStreamOn: bytes level: self levelInTurn.
					  position := 0.
					  [ position < original size ] whileTrue: [
							  | size |
							  size := (random nextInteger: 100000) min: original size - position.
							  stream next: size putAll: original startingAt: position + 1.
							  position := position + size.
							  (random nextInteger: 10) = 1 ifTrue: [ stream flush ] ].
					  stream finish ] ]
]

{ #category : 'private' }
CompressionCheck >> writeRecordsOf: originalsName to: packedName using: aBlock [
	"The block answers the bytes of the new record. After an error, that record is empty."

	packedName asFileReference ensureDelete.
	^ packedName asFileReference binaryWriteStreamDo: [ :output |
			  self recordsOf: { originalsName } do: [ :records |
					  | packed |
					  packed := [ aBlock value: records first ]
						            on: Error
						            do: [ :error |
								            self addProblem: error description.
								            #[  ] ].
					  CompressionOutput new
						  nextPutUint32: packed size;
						  nextPutAll: packed;
						  flushTo: output.
					  true ] ]
]
