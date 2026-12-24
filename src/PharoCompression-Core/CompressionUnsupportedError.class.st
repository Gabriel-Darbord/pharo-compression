"
The data uses something that this library does not have. The description says what is missing. Another program can perhaps read the data.

	[ Lzip decompress: #[ 16r4C 16r5A 16r49 16r50 99 12 ] ]
		on: CompressionUnsupportedError
		do: [ :error | error description ]
"
Class {
	#name : 'CompressionUnsupportedError',
	#superclass : 'CompressionError',
	#category : 'PharoCompression-Core-Errors',
	#package : 'PharoCompression-Core',
	#tag : 'Errors'
}
