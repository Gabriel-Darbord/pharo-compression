"
I read and write the framed format of Snappy, for files and streams. It has a checksum for every 65536 bytes.

	packed := SnappyFramed compress: 'A long page' utf8Encoded.
	(SnappyFramed decompress: packed) utf8Decoded. ""'A long page'""

The names of such files often end with `.sz`.
"
Class {
	#name : 'SnappyFramed',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'accessing' }
SnappyFramed class >> checksumOf: aByteArray from: start to: end [
	"The format turns and shifts the checksum, because data that has its own checksum in it would be hard to check."

	| crc |
	crc := CompressionCrc32c valueOf: aByteArray from: start to: end.
	^ (crc bitShift: -15) + ((crc bitAnd: 16r7FFF) bitShift: 17) + 16rA282EAD8 bitAnd: 16rFFFFFFFF
]

{ #category : 'accessing' }
SnappyFramed class >> decoderClass [

	^ SnappyFramedDecoder
]

{ #category : 'accessing' }
SnappyFramed class >> encoderClass [

	^ SnappyFramedEncoder
]

{ #category : 'accessing' }
SnappyFramed class >> fileExtensions [

	^ #( 'sz' )
]

{ #category : 'accessing' }
SnappyFramed class >> formatName [

	^ 'framed Snappy'
]

{ #category : 'testing' }
SnappyFramed class >> matches: aByteArray [

	^ aByteArray beginsWith: #[ 255 6 0 0 115 78 97 80 112 89 ]
]
