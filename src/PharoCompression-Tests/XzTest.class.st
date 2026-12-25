Class {
	#name : 'XzTest',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'asserting' }
XzTest >> assert: aFileName with: aBase64String signals: anErrorClass [

	| format bytes |
	format := CompressionFormat formatOfFileNamed: aFileName.
	bytes := aBase64String base64Decoded.
	self should: [ format decompress: bytes ] raise: anErrorClass description: aFileName.
	self should: [ (format readStreamOn: bytes readStream pieceSize: 1) upToEnd ] raise: anErrorClass description: aFileName
]

{ #category : 'accessing' }
XzTest >> format [

	^ Xz
]

{ #category : 'accessing' }
XzTest >> packedSmall [
	"What xz 5.8.5 writes."

	^ '/Td6WFoAAATm1rRGAgAhARYAAAB0L+Wj4AAlABRdADQZSe6N6VYK53mdLwzPOZYi1KtgAP6vK2OucxyHAAEwJiUGzS0ftvN9AQAAAAAEWVo=' base64Decoded
]

{ #category : 'tests' }
XzTest >> testBadFiles [
	"The test files of XZ Utils."

	XzTestFiles bad pairsDo: [ :fileName :packed | self assert: fileName with: packed signals: CompressionError ]
]

{ #category : 'tests' }
XzTest >> testGoodFiles [
	"The test files of XZ Utils."

	XzTestFiles goodDo: [ :fileName :packed :md5 |
			| format stream |
			format := CompressionFormat formatOfFileNamed: fileName.
			self assert: (MD5 hashMessage: (format decompress: packed)) hex equals: md5.
			stream := format readStreamOn: packed readStream pieceSize: 1.
			self assert: (MD5 hashMessage: stream upToEnd) hex equals: md5 ]
]

{ #category : 'tests' }
XzTest >> testUnsupportedFiles [
	"The test files of XZ Utils."

	XzTestFiles unsupported pairsDo: [ :fileName :packed | self assert: fileName with: packed signals: CompressionUnsupportedError ]
]

{ #category : 'tests' }
XzTest >> testUnsupportedSaysWhat [

	#( 'unsupported-check.xz' 'check of kind 2' 'unsupported-filter_flags-1.xz' 'filter with the number 127' ) pairsDo: [
			:fileName
			:words |
			| packed |
			packed := XzTestFiles unsupported at: (XzTestFiles unsupported indexOf: fileName) + 1.
			self
				should: [ Xz decompress: packed base64Decoded ]
				raise: CompressionUnsupportedError
				whoseDescriptionIncludes: words
				description: fileName ]
]

{ #category : 'tests' }
XzTest >> testZerosAfterTheEnd [
	"They come in groups of four."

	| packed |
	packed := self packedSmall.
	self assert: (Xz decompress: packed , (ByteArray new: 8)) equals: self small.
	self should: [ Xz decompress: packed , (ByteArray new: 6) ] raise: CompressionError.
	self should: [ Xz decompress: (ByteArray new: 4) , packed ] raise: CompressionError
]
