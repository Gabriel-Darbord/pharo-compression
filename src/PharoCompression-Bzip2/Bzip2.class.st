"
I am the format of files that end with .bz2.

	Bzip2 decompress: (Bzip2 compress: 'hello' asByteArray). ""#[ 104 101 108 108 111 ]""
	(Bzip2 compress: 'hello' asByteArray level: 1) size. ""39""

There is no official description of the format. I follow what the program bzip2 1.0.8 reads and writes.
"
Class {
	#name : 'Bzip2',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Bzip2-Base',
	#package : 'PharoCompression-Bzip2',
	#tag : 'Base'
}

{ #category : 'accessing' }
Bzip2 class >> decoderClass [

	^ Bzip2Decoder
]

{ #category : 'accessing' }
Bzip2 class >> encoderClass [

	^ Bzip2Encoder
]

{ #category : 'accessing' }
Bzip2 class >> fileExtensions [

	^ #( 'bz2' 'bz' 'tbz2' 'tbz' )
]

{ #category : 'accessing' }
Bzip2 class >> formatName [

	^ 'bzip2'
]

{ #category : 'accessing' }
Bzip2 class >> levels [
	"The size of a block in 100 000 bytes."

	^ 1 to: 9
]

{ #category : 'testing' }
Bzip2 class >> matches: aByteArray [

	^ aByteArray size >= 4 and: [ (aByteArray beginsWith: #[ 66 90 104 ]) and: [ (aByteArray at: 4) between: 49 and: 57 ] ]
]
