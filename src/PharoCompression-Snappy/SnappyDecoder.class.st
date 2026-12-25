"
I read data that is one Snappy block, as Parquet and Avro have it. It has no mark at its end and no checksum: everything up to the end of the input is the block.

	(Snappy decoderOnBytes: #[ 3 8 1 2 3 ]) upToEnd. ""#[ 1 2 3 ]""

A copy can come from any place before it, so the whole block has to be in the memory. When I read from a stream, `maximumMemory:` counts the block and its original.
"
Class {
	#name : 'SnappyDecoder',
	#superclass : 'CompressionDecoder',
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'decoding' }
SnappyDecoder >> decodeMore [

	| reader end size |
	self startPart: 'block' at: input position.
	self loadInput.
	end := input limit.
	reader := SnappyBlockReader on: input.
	size := reader readSizeBefore: end.
	self checkSize: size.
	input source ifNotNil: [ self checkMemory: input buffer size + size ].
	self provide: (reader read: size before: end) from: 1 to: size.
	self finish
]

{ #category : 'decoding' }
SnappyDecoder >> loadInput [
	"Have everything up to the end in the buffer. Look at the limit before the buffer grows."

	input source ifNil: [ ^ self ].
	[
		self checkMemory: input memoryForNextPiece.
		input ensure: input available + 1 ] whileTrue
]
