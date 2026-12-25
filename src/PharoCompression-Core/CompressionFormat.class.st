"
I am one way to use all compressed formats. Each format is a subclass, and understands these messages on its class side.

	packed := Snappy compress: 'A long page' utf8Encoded.
	(Snappy decompress: packed) utf8Decoded. ""'A long page'""

Some formats have levels, from fast to small. `levels` tells which ones.

	Xz compress: 'A long page' utf8Encoded level: 1.

If the data comes from strangers, say how large the result may be. A few bytes can become gigabytes.

	packed := Bzip2 compress: (ByteArray new: 1000).
	Bzip2 decompress: packed maximumSize: 1000000.

Wrong data signals a `CompressionError`. For data that does not fit into memory, use `readStreamOn:` and `writeStreamOn:`.

If you do not know the format, I can tell it from the first bytes:

	CompressionFormat formatOf: (Xz compress: #[ 1 2 3 ]). ""Xz""

A new subclass says its `decoderClass`, and `encoderClass` if it can write.
"
Class {
	#name : 'CompressionFormat',
	#superclass : 'Object',
	#category : 'PharoCompression-Core-Base',
	#package : 'PharoCompression-Core',
	#tag : 'Base'
}

{ #category : 'testing' }
CompressionFormat class >> canWrite [

	^ self encoderClass isNotNil
]

{ #category : 'writing' }
CompressionFormat class >> compress: aByteArray [
	"Answer the bytes in this format."

	^ self compress: aByteArray level: self defaultLevel
]

{ #category : 'writing' }
CompressionFormat class >> compress: aByteArray level: anInteger [
	"See `levels`."

	| encoder |
	encoder := self encoderWithLevel: anInteger.
	encoder next: aByteArray size putAll: aByteArray startingAt: 1.
	encoder finish.
	^ encoder output contents
]

{ #category : 'accessing' }
CompressionFormat class >> decoderClass [

	^ self subclassResponsibility
]

{ #category : 'reading' }
CompressionFormat class >> decoderOnBytes: aByteArray [

	^ self decoderClass on: (CompressionInput onBytes: aByteArray)
]

{ #category : 'reading' }
CompressionFormat class >> decompress: aByteArray [
	"Answer the original bytes. Signal a CompressionError if the data is wrong, or if there is something after its end."

	^ (self decoderOnBytes: aByteArray) upToEnd
]

{ #category : 'reading' }
CompressionFormat class >> decompress: aByteArray maximumSize: anInteger [
	"Signal a CompressionLimitError if the original has more than so many bytes."

	^ (self decoderOnBytes: aByteArray)
		  maximumSize: anInteger;
		  upToEnd
]

{ #category : 'accessing' }
CompressionFormat class >> defaultLevel [

	^ self levels last
]

{ #category : 'writing' }
CompressionFormat class >> encoder [

	^ self encoderWithLevel: self defaultLevel
]

{ #category : 'accessing' }
CompressionFormat class >> encoderClass [
	"Answer nil if this library only reads the format."

	^ nil
]

{ #category : 'writing' }
CompressionFormat class >> encoderWithLevel: anInteger [

	self canWrite ifFalse: [ CompressionUnsupportedError signal: self formatName , ' can only be read here' ].
	(self levels includes: anInteger) ifFalse: [
			self error: ('{1} has the levels {2} to {3}' format: {
						 self formatName.
						 self levels first.
						 self levels last }) ].
	^ self encoderClass new
		  level: anInteger;
		  yourself
]

{ #category : 'accessing' }
CompressionFormat class >> fileExtensions [
	"What the names of files with this format end with."

	^ #(  )
]

{ #category : 'accessing' }
CompressionFormat class >> formatName [
	"The name that people use for the format."

	^ self subclassResponsibility
]

{ #category : 'finding' }
CompressionFormat class >> formatOf: aByteArray [
	"Tell the format from the first bytes. Answer nil if no format here has such a beginning."

	^ self allSubclasses detect: [ :each | each matches: aByteArray ] ifNone: [ nil ]
]

{ #category : 'finding' }
CompressionFormat class >> formatOfFileNamed: aString [
	"Tell the format from the end of the name, or answer nil."

	| fileName |
	fileName := aString asLowercase.
	^ self allSubclasses
		  detect: [ :each | each fileExtensions anySatisfy: [ :extension | fileName endsWith: '.' , extension ] ]
		  ifNone: [ nil ]
]

{ #category : 'finding' }
CompressionFormat class >> formatOfInput: aCompressionInput [
	"Look at the first bytes without taking them."

	^ (self formatOf: (aCompressionInput peek: 13)) ifNil: [
			  aCompressionInput signalUnsupported: 'The first bytes are of no format that this image can find: '
				  , (', ' join: (self namesWhere: [ :each | each fileExtensions isNotEmpty ])) ]
]

{ #category : 'accessing' }
CompressionFormat class >> levels [
	"The levels for compress:level:, from fast to small."

	^ 1 to: 1
]

{ #category : 'testing' }
CompressionFormat class >> matches: aByteArray [
	"Tell if a file with these first bytes can have this format. There are up to 13 of them."

	^ false
]

{ #category : 'finding' }
CompressionFormat class >> namesWhere: aBlock [

	^ (self allSubclasses select: aBlock thenCollect: [ :each | each formatName ]) sorted
]

{ #category : 'reading' }
CompressionFormat class >> readStreamOn: aBinaryStream [

	^ self readStreamOn: aBinaryStream pieceSize: 65536
]

{ #category : 'reading' }
CompressionFormat class >> readStreamOn: aBinaryStream pieceSize: anInteger [
	"Take so many bytes at a time. With 1, no byte is taken before it is needed."

	| input |
	input := CompressionInput on: aBinaryStream pieceSize: anInteger.
	^ CompressionReadStream onInput: input decoder: (self decoderClass on: input)
]

{ #category : 'writing' }
CompressionFormat class >> writeStreamOn: aBinaryStream [

	^ self writeStreamOn: aBinaryStream level: self defaultLevel
]

{ #category : 'writing' }
CompressionFormat class >> writeStreamOn: aBinaryStream level: anInteger [

	^ CompressionWriteStream on: aBinaryStream encoder: (self encoderWithLevel: anInteger)
]
