"
I pack the blocks of an Avro file with Snappy. After each block comes the CRC32 of the original, with the highest byte first, as the specification of Avro says.

	((AvroCodec named: 'snappy') pack: #[ 1 1 1 1 1 1 1 1 ]) size. ""9""
"
Class {
	#name : 'AvroSnappyCodec',
	#superclass : 'AvroCodec',
	#traits : 'TAvroCompressionCodec',
	#classTraits : 'TAvroCompressionCodec classTrait',
	#category : 'PharoCompression-Avro-Avro',
	#package : 'PharoCompression-Avro',
	#tag : 'Avro'
}

{ #category : 'accessing' }
AvroSnappyCodec class >> codecName [

	^ 'snappy'
]

{ #category : 'private' }
AvroSnappyCodec >> checksumOf: aByteArray [
	"The CRC32, with the highest byte first."

	^ (CompressionCrc32 new
		   updateWith: aByteArray;
		   bytes) reversed
]

{ #category : 'accessing' }
AvroSnappyCodec >> format [

	^ Snappy
]

{ #category : 'packing' }
AvroSnappyCodec >> pack: aByteArray [

	^ (self format compress: aByteArray) , (self checksumOf: aByteArray)
]

{ #category : 'packing' }
AvroSnappyCodec >> unpack: aByteArray maximumSize: anInteger [

	| original |
	aByteArray size < 4 ifTrue: [
		AvroDecodeError signal: 'a block of Snappy ends with a checksum of 4 bytes, and there are not so many' at: nil ].
	original := self decompress: (aByteArray allButLast: 4) maximumSize: anInteger.
	(aByteArray last: 4) = (self checksumOf: original) ifFalse: [
		AvroDecodeError signal: 'the checksum of a block of Snappy is wrong' at: nil ].
	^ original
]
