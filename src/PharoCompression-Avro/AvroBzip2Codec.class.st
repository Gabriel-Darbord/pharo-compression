"
I pack the blocks of an Avro file with bzip2.

	((AvroCodec named: 'bzip2') pack: #[ 1 1 1 1 1 1 1 1 ]) size. ""37""
"
Class {
	#name : 'AvroBzip2Codec',
	#superclass : 'AvroCodec',
	#traits : 'TAvroCompressionCodec',
	#classTraits : 'TAvroCompressionCodec classTrait',
	#category : 'PharoCompression-Avro-Avro',
	#package : 'PharoCompression-Avro',
	#tag : 'Avro'
}

{ #category : 'accessing' }
AvroBzip2Codec class >> codecName [

	^ 'bzip2'
]

{ #category : 'accessing' }
AvroBzip2Codec >> format [

	^ Bzip2
]
