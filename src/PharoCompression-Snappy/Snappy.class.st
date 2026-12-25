"
I read and write the block format of Snappy, which is made for speed. Parquet and Avro use it.

	packed := Snappy compress: 'A long page' utf8Encoded.
	(Snappy decompress: packed) utf8Decoded. ""'A long page'""

A block has no checksum and no mark that tells what it is. It must be in the memory as a whole. For files and streams there is `SnappyFramed`.
"
Class {
	#name : 'Snappy',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Snappy',
	#package : 'PharoCompression-Snappy'
}

{ #category : 'accessing' }
Snappy class >> decoderClass [

	^ SnappyDecoder
]

{ #category : 'accessing' }
Snappy class >> encoderClass [

	^ SnappyEncoder
]

{ #category : 'accessing' }
Snappy class >> formatName [

	^ 'Snappy'
]
