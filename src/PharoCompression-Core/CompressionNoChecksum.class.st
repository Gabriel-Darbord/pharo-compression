"
I am for data that has no checksum. I have no bytes.

	CompressionNoChecksum new
		updateWith: #[ 1 2 3 ];
		bytes. ""#[  ]""
"
Class {
	#name : 'CompressionNoChecksum',
	#superclass : 'CompressionChecksum',
	#category : 'PharoCompression-Core-Checksums',
	#package : 'PharoCompression-Core',
	#tag : 'Checksums'
}

{ #category : 'accessing' }
CompressionNoChecksum >> bytes [

	^ #[  ]
]

{ #category : 'accessing' }
CompressionNoChecksum >> name [

	^ 'None'
]

{ #category : 'computing' }
CompressionNoChecksum >> update: aByteArray from: start to: end [
	"Nothing to compute."

	
]
