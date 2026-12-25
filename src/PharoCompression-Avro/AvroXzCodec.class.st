"
I pack the blocks of an Avro file with xz. Each block is a small .xz file.

	((AvroCodec named: 'xz') pack: #[ 1 1 1 1 1 1 1 1 ]) size. ""68""
"
Class {
	#name : 'AvroXzCodec',
	#superclass : 'AvroCodec',
	#traits : 'TAvroCompressionCodec',
	#classTraits : 'TAvroCompressionCodec classTrait',
	#category : 'PharoCompression-Avro-Avro',
	#package : 'PharoCompression-Avro',
	#tag : 'Avro'
}

{ #category : 'accessing' }
AvroXzCodec class >> codecName [

	^ 'xz'
]

{ #category : 'accessing' }
AvroXzCodec >> format [

	^ Xz
]
