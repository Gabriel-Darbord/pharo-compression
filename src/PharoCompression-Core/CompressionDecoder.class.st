"
I turn compressed bytes into the original ones, one piece after the other. Each format has a subclass.

	(Snappy decoderOnBytes: (Snappy compress: #[ 1 2 3 ])) upToEnd. ""#[ 1 2 3 ]""

A subclass implements `decodeMore`. It reads from `input` and sends `provide:from:to:` with the next piece, or `finish` at the end. A piece is in `output`, after `outputIndex` and up to `outputLimit`.

I have the two limits for data from strangers. `maximumSize:` is the largest result. `maximumMemory:` is what I may need for my own work, without the pieces that you keep. If you do not say it, it is `defaultMaximumMemory`.

After a mistake I cannot go on. Each later read signals the same error again.
"
Class {
	#name : 'CompressionDecoder',
	#superclass : 'Object',
	#instVars : [
		'input',
		'output',
		'outputIndex',
		'outputLimit',
		'produced',
		'finished',
		'failure',
		'isBusy',
		'maximumSize',
		'maximumMemory',
		'allowsTrailingData',
		'parts'
	],
	#category : 'PharoCompression-Core-Reading',
	#package : 'PharoCompression-Core',
	#tag : 'Reading'
}

{ #category : 'accessing' }
CompressionDecoder class >> defaultMaximumMemory [
	"128 MB. That is enough for each level of the program xz. The best one has a dictionary of 64 MB. One and a half times this, and a little more, is enough while the window grows."

	^ 134217728
]

{ #category : 'instance creation' }
CompressionDecoder class >> on: aCompressionInput [

	^ self new setInput: aCompressionInput
]

{ #category : 'options' }
CompressionDecoder >> allowsTrailingData: aBoolean [
	"By default, bytes after the compressed data are an error. With true, they are ignored, as the native programs for bzip2 and lzip do. A damaged second part of a file can then get lost without a word."

	allowsTrailingData := aBoolean
]

{ #category : 'reading' }
CompressionDecoder >> atEnd [

	^ self fillOutput not
]

{ #category : 'limits' }
CompressionDecoder >> checkMemory: anInteger [
	"Signal an error if I may not have so many bytes for my own work."

	anInteger > maximumMemory ifTrue: [
			input signalLimit: ('Reading this needs {1} bytes of memory, and only {2} are allowed' format: {
						 anInteger.
						 maximumMemory }) ]
]

{ #category : 'limits' }
CompressionDecoder >> checkSize: anInteger [
	"Signal an error if so many more bytes make the original too large."

	(maximumSize isNotNil and: [ produced + anInteger > maximumSize ]) ifTrue: [
		input signalLimit: ('The original has more than the {1} bytes that are allowed' format: { maximumSize }) ]
]

{ #category : 'decoding' }
CompressionDecoder >> decodeMore [
	"Read some data. Send provide:from:to: with what comes out, if there is something, and finish at the end."

	self subclassResponsibility
]

{ #category : 'parts' }
CompressionDecoder >> describePart: aBlock [
	"The block answers a string about the last part. It is not asked if nobody wants the list."

	parts ifNotNil: [ parts last details: aBlock value ]
]

{ #category : 'parts' }
CompressionDecoder >> endLastPart [
	"The last part ends where I am. This is right at the end of the data, and good enough after an error."

	self endPartAt: input position
]

{ #category : 'parts' }
CompressionDecoder >> endPartAt: aNumber [

	parts ifEmpty: [ ^ self ].
	parts last endAt: aNumber original: produced
]

{ #category : 'reading' }
CompressionDecoder >> fillOutput [
	"Have at least one byte of the original, or answer false at the end."

	[ outputIndex < outputLimit ] whileFalse: [
			finished ifTrue: [ ^ false ].
			self step ].
	^ true
]

{ #category : 'decoding' }
CompressionDecoder >> finish [

	finished := true.
	parts ifNotNil: [ self endLastPart ]
]

{ #category : 'initialization' }
CompressionDecoder >> initialize [

	super initialize.
	output := #[  ].
	outputIndex := 0.
	outputLimit := 0.
	produced := 0.
	finished := false.
	isBusy := false.
	allowsTrailingData := false.
	maximumMemory := self class defaultMaximumMemory
]

{ #category : 'testing' }
CompressionDecoder >> isFinished [
	"Tell if all data was decoded. Some of it may still wait to be read from me."

	^ finished
]

{ #category : 'options' }
CompressionDecoder >> maximumMemory [

	^ maximumMemory
]

{ #category : 'options' }
CompressionDecoder >> maximumMemory: anInteger [
	"The number of bytes that I may need for my own work."

	maximumMemory := anInteger
]

{ #category : 'options' }
CompressionDecoder >> maximumSize: anInteger [
	"The largest number of bytes that the original may have."

	maximumSize := anInteger
]

{ #category : 'reading' }
CompressionDecoder >> next [
	"Answer the next byte, or nil at the end."

	outputIndex < outputLimit ifFalse: [ self fillOutput ifFalse: [ ^ nil ] ].
	^ output at: (outputIndex := outputIndex + 1)
]

{ #category : 'parts' }
CompressionDecoder >> parts [

	^ parts
]

{ #category : 'reading' }
CompressionDecoder >> peek [
	"Answer the next byte and stay before it, or nil at the end."

	^ self fillOutput ifTrue: [ output at: outputIndex + 1 ]
]

{ #category : 'reading' }
CompressionDecoder >> position [
	"The number of bytes that were read from me."

	^ produced - (outputLimit - outputIndex)
]

{ #category : 'decoding' }
CompressionDecoder >> provide: aByteArray from: start to: end [
	"These bytes of the original come next. They must stay as they are until I am asked for more."

	self checkSize: end - start + 1.
	produced := produced + end - start + 1.
	output := aByteArray.
	outputIndex := start - 1.
	outputLimit := end
]

{ #category : 'reading' }
CompressionDecoder >> readInto: aCollection startingAt: start count: count [
	"Answer how many bytes there were. It is less than `count` only at the end."

	| done |
	done := 0.
	[ done < count ] whileTrue: [
			| size |
			size := self readSomeInto: aCollection startingAt: start + done count: count - done.
			size = 0 ifTrue: [ ^ done ].
			done := done + size ].
	^ done
]

{ #category : 'reading' }
CompressionDecoder >> readSomeInto: aCollection startingAt: start count: count [
	"Answer how many bytes there were, at most `count`. The answer is 0 only at the end."

	| size |
	(count > 0 and: [ self fillOutput ]) ifFalse: [ ^ 0 ].
	size := count min: outputLimit - outputIndex.
	aCollection
		replaceFrom: start
		to: start + size - 1
		with: output
		startingAt: outputIndex + 1.
	outputIndex := outputIndex + size.
	^ size
]

{ #category : 'parts' }
CompressionDecoder >> recordParts [
	"Keep a list of the parts of the file from now on. Without this, nothing is kept."

	parts := OrderedCollection new
]

{ #category : 'initialization' }
CompressionDecoder >> setInput: aCompressionInput [

	input := aCompressionInput
]

{ #category : 'reading' }
CompressionDecoder >> skip: count [
	"Go on without so many bytes, or to the end if there are fewer. Answer how many there were."

	| left |
	left := count.
	[ left > 0 and: [ self fillOutput ] ] whileTrue: [
			| size |
			size := left min: outputLimit - outputIndex.
			outputIndex := outputIndex + size.
			left := left - size ].
	^ count - left
]

{ #category : 'parts' }
CompressionDecoder >> startPart: aString at: aNumber [
	"A part of the file begins there, and the one before it ends."

	parts ifNil: [ ^ self ].
	self endPartAt: aNumber.
	parts add: (CompressionPart kind: aString at: aNumber original: produced)
]

{ #category : 'reading' }
CompressionDecoder >> step [
	"Decode the next piece. If something stops this in the middle, such as an error of the source, the place in the data is lost, and nobody may go on from there."

	failure ifNotNil: [ failure asUnsignaled signal ].
	isBusy ifTrue: [ input signalError: 'An earlier read was interrupted' ].
	isBusy := true.
	[ self decodeMore ]
		on: CompressionError
		do: [ :error |
				failure := error asUnsignaled.
				error pass ].
	isBusy := false
]

{ #category : 'reading' }
CompressionDecoder >> upToEnd [
	"Answer all bytes that are left."

	^ ByteArray streamContents: [ :stream |
			  [ self fillOutput ] whileTrue: [
					  stream next: outputLimit - outputIndex putAll: output startingAt: outputIndex + 1.
					  outputIndex := outputLimit ] ]
]
