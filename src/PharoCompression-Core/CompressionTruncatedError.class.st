"
The compressed data ends before the result is complete. What came so far has no mistake.

	[ Xz decompress: ((Xz compress: #[ 1 2 3 ]) allButLast: 1) ]
		on: CompressionTruncatedError
		do: [ :error | error description ]
"
Class {
	#name : 'CompressionTruncatedError',
	#superclass : 'CompressionError',
	#category : 'PharoCompression-Core-Errors',
	#package : 'PharoCompression-Core',
	#tag : 'Errors'
}
