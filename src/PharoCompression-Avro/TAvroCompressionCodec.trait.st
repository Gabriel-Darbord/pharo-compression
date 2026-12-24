"
I let a codec of Avro pack the blocks of a file with a format of this library. The class that uses me says which `format`.

What is unpacked can come from a stranger. Avro gives the largest size, and each mistake becomes an `AvroDecodeError`.
"
Trait {
	#name : 'TAvroCompressionCodec',
	#category : 'PharoCompression-Avro-Avro',
	#package : 'PharoCompression-Avro',
	#tag : 'Avro'
}

{ #category : 'private' }
TAvroCompressionCodec >> decompress: aByteArray maximumSize: anInteger [

	^ [ self format decompress: aByteArray maximumSize: anInteger ]
		  on: CompressionError
		  do: [ :error | AvroDecodeError signal: 'the data of the block: ' , error description at: nil ]
]

{ #category : 'accessing' }
TAvroCompressionCodec >> format [
	"Answer the format that packs a block."

	^ self explicitRequirement
]

{ #category : 'packing' }
TAvroCompressionCodec >> pack: aByteArray [

	^ self format compress: aByteArray
]

{ #category : 'packing' }
TAvroCompressionCodec >> unpack: aByteArray maximumSize: anInteger [

	^ self decompress: aByteArray maximumSize: anInteger
]
