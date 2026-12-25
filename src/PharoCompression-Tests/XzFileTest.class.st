Class {
	#name : 'XzFileTest',
	#superclass : 'TestCase',
	#category : 'PharoCompression-Tests-Formats',
	#package : 'PharoCompression-Tests',
	#tag : 'Formats'
}

{ #category : 'tests' }
XzFileTest >> testTestFiles [
	"A whole file through its index gives the same as from its beginning."

	XzTestFiles goodDo: [ :fileName :packed :md5 |
			(fileName endsWith: '.xz') ifTrue: [
					| file |
					file := XzFile onBytes: packed.
					self assert: (MD5 hashMessage: (file copyFrom: 1 to: file size)) hex equals: md5 ] ].
	XzTestFiles bad pairsDo: [ :fileName :packed |
			(fileName endsWith: '.xz') ifTrue: [
					| file |
					file := XzFile onBytes: packed base64Decoded.
					self should: [ file copyFrom: 1 to: file size ] raise: CompressionError description: fileName ] ]
]
