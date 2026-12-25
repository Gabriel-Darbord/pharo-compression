Class {
	#name : 'LzipTest',
	#superclass : 'CompressionFormatTest',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'accessing' }
LzipTest >> format [

	^ Lzip
]

{ #category : 'accessing' }
LzipTest >> packedSmall [

	^ 'TFpJUAEXADQZSe6N6VYK53mdLwzPOZYrwZqu//yAQACKCXMSJgAAAAAAAAA0AAAAAAAAAA==' base64Decoded
]

{ #category : 'tests' }
LzipTest >> testOtherBytesAfterTheEnd [
	"The format allows them."

	| packed stream |
	packed := self packedSmall , 'other bytes' asByteArray.
	self assert: (Lzip decompress: packed) equals: self small.
	stream := Lzip readStreamOn: packed readStream.
	stream allowsTrailingData: false.
	self should: [ stream upToEnd ] raise: CompressionError
]

{ #category : 'tests' }
LzipTest >> testSeveralMembers [

	self assert: (Lzip decompress: self packedSmall , self packedSmall) equals: self small , self small
]
