"
I compute a checksum of bytes that come in pieces. A format keeps it beside the data, so that a reader can see damage.

	CompressionCrc32 new
		updateWith: #[ 1 2 3 ];
		bytes. ""#[ 29 128 188 85 ]""

`bytes` has the checksum in the order in which .xz files keep it.
"
Class {
	#name : 'CompressionChecksum',
	#superclass : 'Object',
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'accessing' }
CompressionChecksum >> bytes [
	"Answer the checksum of all bytes so far."

	self subclassResponsibility
]

{ #category : 'accessing' }
CompressionChecksum >> name [

	self subclassResponsibility
]

{ #category : 'computing' }
CompressionChecksum >> update: aByteArray from: start to: end [

	self subclassResponsibility
]

{ #category : 'computing' }
CompressionChecksum >> updateWith: aByteArray [

	self update: aByteArray from: 1 to: aByteArray size
]
