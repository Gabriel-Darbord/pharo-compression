"
I am the checksum CRC-32C (Castagnoli), as in iSCSI and in Snappy files.

	(CompressionCrc32c valueOf: '123456789' asByteArray) printStringHex. ""'E3069283'""
"
Class {
	#name : 'CompressionCrc32c',
	#superclass : 'CompressionCrc32',
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'accessing' }
CompressionCrc32c class >> polynomial [

	^ 16r82F63B78
]

{ #category : 'accessing' }
CompressionCrc32c >> name [

	^ 'CRC32C'
]
