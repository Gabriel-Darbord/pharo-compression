"
I am the format of files that end with .lz, which the program lzip writes. It is LZMA with a small header, a CRC32 and the sizes. I can only read it, versions 0 and 1.

	Lzip fileExtensions first. ""'lz'""

A file has one member or several. As lzip does, I take the original of all.
"
Class {
	#name : 'Lzip',
	#superclass : 'CompressionFormat',
	#category : 'PharoCompression-Xz-Base',
	#package : 'PharoCompression-Xz',
	#tag : 'Base'
}

{ #category : 'accessing' }
Lzip class >> decoderClass [

	^ LzipDecoder
]

{ #category : 'accessing' }
Lzip class >> fileExtensions [

	^ #( 'lz' )
]

{ #category : 'accessing' }
Lzip class >> formatName [

	^ 'lzip'
]

{ #category : 'accessing' }
Lzip class >> magic [
	"The letters LZIP."

	^ #[ 76 90 73 80 ]
]

{ #category : 'testing' }
Lzip class >> matches: aByteArray [

	^ aByteArray beginsWith: self magic
]
