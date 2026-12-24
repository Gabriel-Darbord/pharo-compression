"
I am a file, a directory or a link in an archive of tar. A `TarReader` gives me.

	packed := 'QlpoOTFBWSZTWdwkkv0AAHbfgMoCQAF3gABAAIBrZ59ACAggAHQak8U0BoGJoNDagkoRpoAABoD7qA1CDKRCEOjXMOsZKgQxMOOYlkr2IfBoBEwIGVebUg+AJLLQ01QYPq1pKaS7OQ9EZkLyHlFX6i7PYxgH4u5IpwoSG4SSX6A=' base64Decoded.
	entry := (TarReader onCompressed: packed readStream) next.
	entry contents utf8Decoded. ""'Hello from an archive'""

The name comes from the archive as it is. It can start with `/` or have `..` in it, so check it before you use it to write a file.
"
Class {
	#name : 'TarEntry',
	#superclass : 'Object',
	#instVars : [
		'header',
		'decoder'
	],
	#category : 'PharoCompression-Tar',
	#package : 'PharoCompression-Tar'
}

{ #category : 'reading' }
TarEntry >> contents [
	"All bytes of the file that were not read yet. Look at `size` first if the archive comes from a stranger."

	^ self readStream upToEnd
]

{ #category : 'accessing' }
TarEntry >> groupName [

	^ header groupName
]

{ #category : 'testing' }
TarEntry >> isDirectory [

	^ self kind = #directory
]

{ #category : 'testing' }
TarEntry >> isFile [

	^ self kind = #file
]

{ #category : 'accessing' }
TarEntry >> kind [
	"One of #file, #directory, #symbolicLink, #hardLink, #characterDevice, #blockDevice, #pipe and #label."

	^ header kind
]

{ #category : 'reading' }
TarEntry >> leave [

	decoder leave
]

{ #category : 'accessing' }
TarEntry >> linkTarget [
	"The name that a link leads to. For a hard link it is the name of an earlier entry."

	^ header linkTarget
]

{ #category : 'accessing' }
TarEntry >> modificationTime [

	^ header modificationTime
]

{ #category : 'accessing' }
TarEntry >> name [
	"The path in the archive, with / between its parts."

	^ header name
]

{ #category : 'accessing' }
TarEntry >> permissions [
	"The bits of Unix, such as 8r644."

	^ header permissions
]

{ #category : 'printing' }
TarEntry >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self kind;
		space;
		print: self name;
		nextPut: $)
]

{ #category : 'reading' }
TarEntry >> readStream [
	"A stream of the bytes. It works until the reader goes on to the next entry."

	header isSparse ifTrue: [
			CompressionUnsupportedError signal:
				('The file {1} is stored without its holes, which this reader does not put back' format: { self name }) ].
	^ CompressionReadStream onDecoder: decoder
]

{ #category : 'initialization' }
TarEntry >> setHeader: aTarHeader decoder: aTarEntryDecoder [

	header := aTarHeader.
	decoder := aTarEntryDecoder
]

{ #category : 'accessing' }
TarEntry >> size [
	"The number of bytes of the file."

	^ header size
]

{ #category : 'accessing' }
TarEntry >> userName [

	^ header userName
]
