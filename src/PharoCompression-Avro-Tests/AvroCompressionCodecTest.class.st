"
I test the codecs snappy, bzip2 and xz of Avro files. The files in `packedFiles` are written by the Python package fastavro 1.14.0.
"
Class {
	#name : 'AvroCompressionCodecTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Avro-Tests',
	#package : 'PharoCompression-Avro-Tests'
}

{ #category : 'accessing' }
AvroCompressionCodecTest >> packedFiles [
	"Eight arrays each: ten times 0, ten times 1, and so on up to 7. The schema is an array of int."

	^ Dictionary new
		  at: 'snappy'
		  put:
			  'T2JqAQQUYXZyby5jb2RlYwxzbmFwcHkWYXZyby5zY2hlbWFCeyJ0eXBlIjogImFycmF5IiwgIml0ZW1zIjogImludCJ9ADAxMjM0NTY3ODlhYmNkZWYQdmAEFAAZAQQUAhUBCAAUBBUBCAAUBhUBCAAUCBUBCAAUChUBCAAUDBUBMAAUDg4ODg4ODg4ODgAglZG6MDEyMzQ1Njc4OWFiY2RlZg=='
				  base64Decoded;
		  at: 'bzip2'
		  put:
			  'T2JqAQQUYXZyby5jb2RlYwpiemlwMhZhdnJvLnNjaGVtYUJ7InR5cGUiOiAiYXJyYXkiLCAiaXRlbXMiOiAiaW50In0AMDEyMzQ1Njc4OWFiY2RlZhB4QlpoOTFBWSZTWZGJ2MEAABfgAFXVBAAgADEAMCv0hqNqRGBViwl1ntlntZTExaJxcPi7kinChISMTsYIMDEyMzQ1Njc4OWFiY2RlZg=='
				  base64Decoded;
		  at: 'xz'
		  put:
			  'T2JqAQQUYXZyby5jb2RlYwR4ehZhdnJvLnNjaGVtYUJ7InR5cGUiOiAiYXJyYXkiLCAiaXRlbXMiOiAiaW50In0AMDEyMzQ1Njc4OWFiY2RlZhC4Af03elhaAAAE5ta0RgIAIQEWAAAAdC/lo+AAXwAdXQAKADVfpAg219TitjDbDKSu8B9zZq8Rn0YLMAVEAAAAAAAByAPl5qaoxwABOWDJWbBjH7bzfQEAAAAABFlaMDEyMzQ1Njc4OWFiY2RlZg=='
				  base64Decoded;
		  yourself
]

{ #category : 'tests' }
AvroCompressionCodecTest >> testDamagedBlocks [
	"Each block has a checksum, so no changed byte can give other numbers. Snappy has none, but Avro adds one."

	self packedFiles keysDo: [ :name |
			| codec original packed |
			codec := AvroCodec named: name.
			original := 'numbers and more numbers and more numbers' asByteArray.
			packed := codec pack: original.
			1 to: packed size do: [ :index |
					| damaged result |
					damaged := packed copy.
					damaged at: index put: ((damaged at: index) bitXor: 16).
					result := [ codec unpack: damaged maximumSize: 1000 ]
						          on: AvroDecodeError
						          do: [ original ].
					self assert: result equals: original.
					self should: [ codec unpack: (packed first: index - 1) maximumSize: 1000 ] raise: AvroDecodeError ] ]
]

{ #category : 'tests' }
AvroCompressionCodecTest >> testEmpty [

	self packedFiles keysDo: [ :name |
			| codec |
			codec := AvroCodec named: name.
			self assert: (codec unpack: (codec pack: #[  ]) maximumSize: 0) equals: #[  ] ]
]

{ #category : 'tests' }
AvroCompressionCodecTest >> testMaximumSize [

	self packedFiles keysDo: [ :name |
			| codec packed |
			codec := AvroCodec named: name.
			packed := codec pack: (ByteArray new: 100000).
			self assert: (codec unpack: packed maximumSize: 100000) size equals: 100000.
			self should: [ codec unpack: packed maximumSize: 99999 ] raise: AvroDecodeError ]
]

{ #category : 'tests' }
AvroCompressionCodecTest >> testReadFilesOfPython [

	self packedFiles keysAndValuesDo: [ :name :bytes |
			| reader |
			reader := AvroFileReader on: bytes readStream.
			self assert: reader codecName equals: name.
			self assert: reader upToEnd equals: ((0 to: 7) collect: [ :each | Array new: 10 withAll: each ]) ]
]

{ #category : 'tests' }
AvroCompressionCodecTest >> testWriteAndRead [

	self packedFiles keysDo: [ :name |
			| file |
			file := FileSystem memory / 'numbers.avro'.
			file avroWrite: (AvroSchema fromString: '"int"') do: [ :writer |
					writer codecName: name.
					writer nextPutAll: (1 to: 20000) ].
			self assert: (file avroReadDo: [ :reader | reader codecName ]) equals: name.
			self assert: (file avroReadDo: [ :reader | reader upToEnd ]) equals: (1 to: 20000) asArray ]
]
