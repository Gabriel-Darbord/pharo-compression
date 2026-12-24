"
I am a stream that writes compressed data to another binary stream. Ask a format for me.

	bytes := ByteArray streamContents: [ :binaryStream |
		(Xz writeStreamOn: binaryStream)
			nextPutAll: 'A long log' utf8Encoded;
			finish ].
	(Xz decompress: bytes) utf8Decoded. ""'A long log'""

`finish` writes the end, which must be there, and nothing can be written after it. `close` also closes the other stream. `flush` sends all bytes at once, so that a reader can give them already.
"
Class {
	#name : 'CompressionWriteStream',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'encoder'
	],
	#category : 'PharoCompression-Core-Writing',
	#package : 'PharoCompression-Core',
	#tag : 'Writing'
}

{ #category : 'instance creation' }
CompressionWriteStream class >> new [

	self error: 'Ask a format, as in: Xz writeStreamOn: aBinaryStream'
]

{ #category : 'instance creation' }
CompressionWriteStream class >> on: aBinaryStream encoder: aCompressionEncoder [

	^ self basicNew initialize setStream: aBinaryStream encoder: aCompressionEncoder
]

{ #category : 'open/close' }
CompressionWriteStream >> close [

	self finish.
	stream close
]

{ #category : 'open/close' }
CompressionWriteStream >> finish [
	"Write the end, but keep the other stream open. More bytes signal an error after this."

	encoder finish.
	encoder output flushTo: stream
]

{ #category : 'open/close' }
CompressionWriteStream >> flush [
	"Send all bytes, so that a reader can give them already. Each time costs a few bytes, and the data is packed less well."

	encoder flush.
	encoder output flushTo: stream.
	stream flush
]

{ #category : 'testing' }
CompressionWriteStream >> isBinary [

	^ true
]

{ #category : 'writing' }
CompressionWriteStream >> next: count putAll: aByteArray startingAt: start [

	encoder next: count putAll: aByteArray startingAt: start.
	encoder output flushTo: stream
]

{ #category : 'writing' }
CompressionWriteStream >> nextPut: aByte [

	self nextPutAll: (ByteArray with: aByte).
	^ aByte
]

{ #category : 'writing' }
CompressionWriteStream >> nextPutAll: aByteArray [

	self next: aByteArray size putAll: aByteArray startingAt: 1.
	^ aByteArray
]

{ #category : 'initialization' }
CompressionWriteStream >> setStream: aBinaryStream encoder: aCompressionEncoder [

	stream := aBinaryStream.
	encoder := aCompressionEncoder
]
