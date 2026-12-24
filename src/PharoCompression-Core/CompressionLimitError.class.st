"
The result would be larger, or the reader would need more memory, than it is allowed. The data itself can be right.

	[ Snappy decompress: (Snappy compress: (ByteArray new: 1000)) maximumSize: 999 ]
		on: CompressionLimitError
		do: [ :error | error description ]
"
Class {
	#name : 'CompressionLimitError',
	#superclass : 'CompressionError',
	#category : 'PharoCompression-Core-Errors',
	#package : 'PharoCompression-Core',
	#tag : 'Errors'
}
