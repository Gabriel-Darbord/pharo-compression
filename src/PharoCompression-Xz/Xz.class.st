"
I am the format of files that end with .xz.

	(Xz decompress: (Xz compress: 'hello' asByteArray)) asString. ""'hello'""

Level 1 is fast, level 2 is slower and makes smaller files.

To read only a part of a file, see `XzFile`. For the older formats with the same compression, see `Lzma` and `Lzip`.

I follow version 1.2.1 of the description of the format, https://tukaani.org/xz/xz-file-format.txt.
"
Class {
	#name : 'Xz',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Xz-Base',
	#package : 'PharoCompression-Xz',
	#tag : 'Base'
}

{ #category : 'accessing' }
Xz class >> decoderClass [

	^ XzDecoder
]

{ #category : 'accessing' }
Xz class >> encoderClass [

	^ XzEncoder
]

{ #category : 'accessing' }
Xz class >> fileExtensions [

	^ #( 'xz' 'txz' )
]

{ #category : 'accessing' }
Xz class >> formatName [

	^ 'xz'
]

{ #category : 'accessing' }
Xz class >> levels [

	^ 1 to: 2
]

{ #category : 'testing' }
Xz class >> matches: aByteArray [

	^ aByteArray beginsWith: XzStreamFlags magic
]
