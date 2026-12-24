"
I give the bytes of one file in an archive of tar. Nothing is packed there, but as a decoder I have the streams and the limits of this library.

`left` is how many bytes of the file are still in the archive.
"
Class {
	#name : 'TarEntryDecoder',
	#superclass : 'CompressionDecoder',
	#instVars : [
		'left'
	],
	#category : 'PharoCompression-Tar',
	#package : 'PharoCompression-Tar'
}

{ #category : 'decoding' }
TarEntryDecoder >> decodeMore [

	| size start |
	left = 0 ifTrue: [ ^ self finish ].
	input need: 1.
	size := left min: input available.
	start := input index.
	input index: start + size.
	left := left - size.
	self provide: input buffer from: start + 1 to: start + size
]

{ #category : 'reading' }
TarEntryDecoder >> leave [
	"Go behind the file. From now on, nobody may read it: the archive goes on in the same buffer."

	input skip: left.
	left := 0.
	outputLimit := outputIndex.
	finished := false.
	failure := CompressionError new
		           position: input position;
		           messageText: 'The reader of the archive has left this file';
		           yourself
]

{ #category : 'initialization' }
TarEntryDecoder >> left: anInteger [

	left := anInteger
]
